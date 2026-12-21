local _, ns = ...

local DataShare = {}
ns.DataShare = DataShare

local pcall = pcall

local function share() return ns.Share end

function DataShare.isEnabled()
    local s = share()
    return s and s.IsEnabled() or false
end

function DataShare.setEnabled()
    local s = share()
    if not (s and ns.DB) then return end
    s.SetEnabled(ns.DB.questShareData ~= false, ns.DB.questShareChannel ~= false)
end

local pendingQuest, pendingNpc = false, false
local flushScheduled = false
local lastFullFlushAt = -1000
local lastNpcFlushAt = -1000
local MIN_FULL_GAP = 45
local MIN_NPC_GAP = 30
local QUIET_DELAY = 5

local function applyPending()
    flushScheduled = false
    if not (pendingQuest or pendingNpc) then return end
    if InCombatLockdown and InCombatLockdown() then
        if C_Timer and C_Timer.After then
            flushScheduled = true
            C_Timer.After(5, applyPending)
        end
        return
    end
    local doQuest = pendingQuest
    local doNpc = pendingNpc
    pendingQuest, pendingNpc = false, false
    local now = (type(GetTime) == "function" and GetTime()) or 0
    if doQuest then
        lastFullFlushAt = now
        lastNpcFlushAt = now
        if ns.QuestLogPins and ns.QuestLogPins.resetNpcQuests then pcall(ns.QuestLogPins.resetNpcQuests) end
        if ns.QuestObjectivePins and ns.QuestObjectivePins.refreshAll then pcall(ns.QuestObjectivePins.refreshAll) end
        if WorldMapFrame and WorldMapFrame.IsShown and WorldMapFrame:IsShown() and ns.RefreshQuestLogPins then
            pcall(ns.RefreshQuestLogPins)
        end
    elseif doNpc then
        lastNpcFlushAt = now
        if ns.QuestLogPins and ns.QuestLogPins.resetGiverSpots then
            pcall(ns.QuestLogPins.resetGiverSpots)
        end
    end
end

local function onChanged(kinds)
    local isQuest = not (type(kinds) == "table" and not (kinds.quest or kinds.Q))
    local isNpc = type(kinds) == "table" and kinds.N and true or false
    if not isQuest and not isNpc then return end
    if isQuest then pendingQuest = true end
    if isNpc then pendingNpc = true end
    if not (C_Timer and C_Timer.After) then
        applyPending()
        return
    end
    if flushScheduled then return end
    flushScheduled = true
    local now = (type(GetTime) == "function" and GetTime()) or 0
    local delay = QUIET_DELAY
    if pendingQuest and lastFullFlushAt > 0 then
        local remain = (lastFullFlushAt + MIN_FULL_GAP) - now
        if remain > delay then delay = remain end
    elseif pendingNpc and lastNpcFlushAt > 0 then
        local remain = (lastNpcFlushAt + MIN_NPC_GAP) - now
        if remain > delay then delay = remain end
    end
    C_Timer.After(delay, applyPending)
end
DataShare.onChanged = onChanged

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    local s = share()
    if not s then return end
    s.RegisterCallback("BayzUI-Quest", onChanged)

    if ns.DB and not ns.DB.shareSettingMoved then
        ns.DB.shareSettingMoved = true
        if ns.DB.questShareData == false or ns.DB.questShareChannel == false then
            s.SetEnabled(ns.DB.questShareData ~= false, ns.DB.questShareChannel ~= false)
        end
    end
end)
