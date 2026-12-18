local ADDON_NAME, ns = ...
local type, ipairs, pairs, pcall, tonumber, tostring, next = type, ipairs, pairs, pcall, tonumber, tostring, next

local QuestAnnounce = {}
ns.QuestAnnounce = QuestAnnounce

local function isSecret(value)
    if type(_G.issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(_G.issecretvalue, value)
    return ok and secret and true or false
end

local function enabled()
    local db = ns.InitializeDatabase and ns:InitializeDatabase()
    return db and db.questPartyAnnounce == true
end

local known = {}
local primed = false
local acceptedNow = {}
local QUIET, QUIET_MAX = 2, 20
local quietUntil, quietEnd = 0, 0

local function settling()
    return GetTime() < quietUntil
end

local function questTitle(questID)
    local title
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local ok, t = pcall(C_QuestLog.GetTitleForQuestID, questID)
        if ok and type(t) == "string" and not isSecret(t) then title = t end
    end
    return title
end

local function questDone(questID)
    if C_QuestLog then
        if C_QuestLog.ReadyForTurnIn then
            local ok, ready = pcall(C_QuestLog.ReadyForTurnIn, questID)
            if ok and not isSecret(ready) and ready then return true end
        end
        if C_QuestLog.IsComplete then
            local ok, done = pcall(C_QuestLog.IsComplete, questID)
            if ok and not isSecret(done) and done then return true end
        end
    end
    return false
end

local function readObjectives(questID)
    local list = {}
    if not (C_QuestLog and C_QuestLog.GetQuestObjectives) then return list end
    local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, questID)
    if not ok or type(objectives) ~= "table" then return list end
    for index, o in ipairs(objectives) do
        local have, need, text = o.numFulfilled, o.numRequired, o.text
        if not isSecret(have) and not isSecret(need) and not isSecret(text) then
            list[index] = { have = tonumber(have) or 0, need = tonumber(need) or 0, text = type(text) == "string" and text or "" }
        end
    end
    return list
end

local function logQuests()
    local ids = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return ids end
    local ok, count = pcall(C_QuestLog.GetNumQuestLogEntries)
    count = ok and tonumber(count) or 0
    for i = 1, count do
        local okInfo, info = pcall(C_QuestLog.GetInfo, i)
        if okInfo and type(info) == "table" and not info.isHeader and not info.isHidden then
            local id = info.questID
            if id and not isSecret(id) and id > 0 then ids[#ids + 1] = id end
        end
    end
    return ids
end

local queue, lastSent = {}, {}
local REPEAT_WINDOW = 10

local function groupChannel()
    if IsInRaid and IsInRaid() then return nil end
    local instanceCat = LE_PARTY_CATEGORY_INSTANCE
    if instanceCat and IsInGroup and IsInGroup(instanceCat) then return "INSTANCE_CHAT" end
    if IsInGroup and IsInGroup() then return "PARTY" end
    return nil
end

local function chatLocked()
    if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown) == "function" then
        local ok, locked = pcall(C_ChatInfo.InChatMessagingLockdown)
        if ok and not isSecret(locked) and locked then return true end
    end
    return false
end

local function send(text, channel)
    local fn = (C_ChatInfo and C_ChatInfo.SendChatMessage) or _G.SendChatMessage
    if type(fn) ~= "function" then return true end
    return pcall(fn, text, channel)
end

local function flush()
    if #queue == 0 then return end
    local channel = groupChannel()
    if not channel or not enabled() then
        queue = {}
        return
    end
    if chatLocked() then return end
    local pending = queue
    queue = {}
    for _, text in ipairs(pending) do send(text, channel) end
end

local function announce(text)
    if not text or text == "" then return end
    local now = GetTime()
    if lastSent[text] and now - lastSent[text] < REPEAT_WINDOW then return end
    lastSent[text] = now
    queue[#queue + 1] = text
    flush()
end

local function snapshot(questID, base)
    return { title = questTitle(questID), done = questDone(questID), objectives = readObjectives(questID), base = base }
end

local function unloaded(now, before)
    if next(now.objectives) == nil then return next(before.objectives) ~= nil end
    if now.done then return false end
    local had = false
    for index, o in pairs(now.objectives) do
        if o.have > 0 then return false end
        local b = before.objectives[index]
        if b and b.have > 0 then had = true end
    end
    return had
end

local function hadOpen(snap)
    for _, o in pairs(snap.objectives) do
        if o.need > 0 and o.have < o.need then return true end
    end
    return false
end

local function compare()
    local ids = logQuests()
    local present = {}
    local quiet = settling()
    local announceNow = primed and not quiet and enabled() and groupChannel() ~= nil
    for _, questID in ipairs(ids) do
        present[questID] = true
        local now = snapshot(questID, not quiet)
        local before = known[questID]

        if before and unloaded(now, before) then now = before end
        if before and before.base and announceNow and now ~= before then
            local title = now.title or before.title or ("#" .. questID)
            for index, o in pairs(now.objectives) do
                local old = before.objectives[index]
                if old and o.have > old.have and o.text ~= "" then
                    announce(ns:L("QUEST_ANNOUNCE_PROGRESS"):format(title, o.text))
                end
            end
            if now.done and not before.done and hadOpen(before) then
                announce(ns:L("QUEST_ANNOUNCE_DONE"):format(title))
            end
        elseif not before and announceNow and acceptedNow[questID] then
            local title = now.title or ("#" .. questID)
            announce(ns:L("QUEST_ANNOUNCE_ACCEPTED"):format(title))
        end
        known[questID] = now
    end

    if not quiet then
        for questID in pairs(known) do
            if not present[questID] then known[questID] = nil end
        end
    end
    acceptedNow = {}
    primed = true
end

local compareQueued = false
local function queueCompare()
    if compareQueued then return end
    compareQueued = true
    C_Timer.After(0.2, function()
        compareQueued = false
        pcall(compare)
    end)
end

local rebaseWaiting = false
local function rebaseLater()
    if rebaseWaiting then return end
    rebaseWaiting = true
    local function check()
        local left = quietUntil - GetTime()
        if left > 0 then
            C_Timer.After(left + 0.05, check)
            return
        end
        rebaseWaiting = false
        pcall(compare)
    end
    C_Timer.After(math.max(0.05, quietUntil - GetTime() + 0.05), check)
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN",
    "QUEST_REMOVED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE", "PLAYER_LEAVING_WORLD" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, arg1, arg2)
    local now = GetTime()
    if event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_ENTERING_WORLD" then

        quietEnd = now + QUIET_MAX
        quietUntil = now + QUIET
        rebaseLater()
    elseif event == "QUEST_LOG_UPDATE" and now < quietUntil then
        quietUntil = math.min(quietEnd, now + QUIET)
    end
    if event == "PLAYER_LEAVING_WORLD" then return end
    if event == "PLAYER_REGEN_ENABLED" or event == "GROUP_ROSTER_UPDATE" then
        flush()
        return
    end
    if event == "QUEST_ACCEPTED" then

        local id = tonumber(arg2) or tonumber(arg1)
        if id and id > 0 and not isSecret(id) then acceptedNow[id] = true end
    elseif event == "QUEST_TURNED_IN" then
        local id = tonumber(arg1)
        if id and not isSecret(id) and primed and enabled() and groupChannel() then
            local title = (known[id] and known[id].title) or questTitle(id) or ("#" .. id)
            announce(ns:L("QUEST_ANNOUNCE_TURNED_IN"):format(title))
        end
    end
    queueCompare()
end)

C_Timer.NewTicker(2, function()
    if #queue > 0 then flush() end
end)
