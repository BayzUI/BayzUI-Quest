local _, ns = ...

local function bzMapOn(sharedOnly)
    local share = _G.BayzUI_Share
    local fn = type(share) == "table" and share[sharedOnly and "SharedMarksOn" or "MapMarksOn"]
    if type(fn) ~= "function" then return true end
    local ok, on = pcall(fn)
    return not ok or on ~= false
end

local function bzTipsOn()
    local share = _G.BayzUI_Share
    if type(share) ~= "table" or type(share.TooltipLinesOn) ~= "function" then return true end
    local ok, on = pcall(share.TooltipLinesOn)
    return not ok or on ~= false
end

local CreateFrame = (ns.GamePad and ns.GamePad.MakeFrame) or CreateFrame

if not (_G.BayzUITooltipTagSizer and (tonumber(_G.BayzUITooltipTagSizer.version) or 0) >= 4) then
    local sizer = {}
    sizer.version = 4
    _G.BayzUITooltipTagSizer = sizer
    local smallFont
    local original = setmetatable({}, { __mode = "k" })
    local function tagFont()
        if not smallFont and CreateFont then
            smallFont = _G.BayzUITooltipTagFont or CreateFont("BayzUITooltipTagFont")
            smallFont:CopyFontObject(GameTooltipTextSmall or GameTooltipText)
            local path, _, flags = smallFont:GetFont()
            if path then smallFont:SetFont(path, 8, flags) end
        end
        return smallFont
    end
    local function isTag(text)
        if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return false end
        return text:find("^BayzUI %- ") ~= nil
    end

    local function setSize(fs, font)
        if not (font and font.GetFont and fs.SetFont) then return end
        local path, size, flags = font:GetFont()
        if path and size then fs:SetFont(path, size, flags or "") end
    end
    local function fit(fs, tag)
        if not fs then return end
        if tag then
            if not original[fs] then original[fs] = fs:GetFontObject() or GameTooltipText end
            if tagFont() then
                fs:SetFontObject(smallFont)
                setSize(fs, smallFont)
            end
            fs:SetTextColor(0.5, 0.5, 0.5)
        elseif original[fs] then
            fs:SetFontObject(original[fs])
            setSize(fs, original[fs])
            original[fs] = nil
        end
    end
    function sizer.Refit(tip)
        local name = tip and tip.GetName and tip:GetName()
        if type(name) ~= "string" then return end
        local ok, count = pcall(tip.NumLines, tip)
        if not ok or type(count) ~= "number" or (issecretvalue and issecretvalue(count)) then return end
        for i = 1, count do
            local right = _G[name .. "TextRight" .. i]
            if right then fit(right, isTag(right:GetText())) end

            local left = _G[name .. "TextLeft" .. i]
            if left then fit(left, i > 1 and isTag(left:GetText())) end
        end
    end
    local function restore(tip)
        local name = tip and tip.GetName and tip:GetName()
        if type(name) ~= "string" then return end
        local rightPrefix, leftPrefix = name .. "TextRight", name .. "TextLeft"
        for fs, font in pairs(original) do
            local fsName = fs.GetName and fs:GetName()
            if type(fsName) == "string" and (fsName:find(rightPrefix, 1, true) == 1 or fsName:find(leftPrefix, 1, true) == 1) then
                fs:SetFontObject(font)
                setSize(fs, font)
                original[fs] = nil
            end
        end
    end
    for _, tip in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
        if tip then
            pcall(hooksecurefunc, tip, "Show", function(self) pcall(sizer.Refit, self) end)
            pcall(tip.HookScript, tip, "OnTooltipCleared", function(self) pcall(restore, self) end)
        end
    end
end

local pendingPropagate = {}
local propagateFrame
local function setPropagateClicks(frame, value)
    if not frame.SetPropagateMouseClicks then return end
    if InCombatLockdown and InCombatLockdown() then
        pendingPropagate[frame] = value
        if not propagateFrame then
            propagateFrame = CreateFrame("Frame")
            propagateFrame:SetScript("OnEvent", function()
                for f, v in pairs(pendingPropagate) do
                    pendingPropagate[f] = nil
                    f:SetPropagateMouseClicks(v)
                end
            end)
            pcall(propagateFrame.RegisterEvent, propagateFrame, "PLAYER_REGEN_ENABLED")
        end
        return
    end
    pendingPropagate[frame] = nil
    frame:SetPropagateMouseClicks(value)
end

local function mapPinFront()
    local f = _G.BayzUIMapPinFront
    if type(f) == "table" and (tonumber(f.v) or 0) >= 2 then return f end
    f = { v = 2 }
    local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6,
        FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
    function f.Restore(pin)
        if not pin then return end
        if pin.bzBaseLevel ~= nil then
            if pin.bzBaseStrata then pcall(pin.SetFrameStrata, pin, pin.bzBaseStrata) end

            if pin:GetFrameLevel() == pin.bzFrontLevel then pcall(pin.SetFrameLevel, pin, pin.bzBaseLevel) end
        end
        pin.bzBaseLevel, pin.bzBaseStrata, pin.bzFrontLevel = nil, nil, nil
        if f.pin == pin then f.pin = nil end
    end
    function f.Raise(pin)
        if not pin then return end
        if f.pin == pin then
            if pin:GetFrameLevel() == pin.bzFrontLevel then return end

            pin.bzBaseLevel = pin:GetFrameLevel()
        else
            if f.pin then f.Restore(f.pin) end
            pin.bzBaseLevel, pin.bzBaseStrata = pin:GetFrameLevel(), pin:GetFrameStrata()
            f.pin = pin
        end

        if (STRATA[pin.bzBaseStrata] or 0) < STRATA.HIGH then pcall(pin.SetFrameStrata, pin, "HIGH") end
        local parent = pin:GetParent()
        pcall(pin.SetFrameLevel, pin, ((parent and parent:GetFrameLevel()) or 0) + 1200)
        pin.bzFrontLevel = pin:GetFrameLevel()
    end
    _G.BayzUIMapPinFront = f
    return f
end
local function raisePin(self) mapPinFront().Raise(self) end

local function lowerPin() end

local function zoomGrow(cScale)
    local sc = WorldMapFrame and WorldMapFrame.ScrollContainer
    local minScale
    if sc and sc.GetScaleForMinZoom then
        local ok, v = pcall(sc.GetScaleForMinZoom, sc)
        if ok and type(v) == "number" and v > 0 then minScale = v end
    end
    if not minScale or not cScale or cScale <= minScale then return 1 end
    local f = (cScale / minScale) ^ 0.6
    if f > 3 then f = 3 end
    return f
end
local type, pairs, ipairs, tonumber, tostring, pcall = type, pairs, ipairs, tonumber, tostring, pcall

local QuestLogPins = ns.QuestLogPins or {}
ns.QuestLogPins = QuestLogPins

local Theme = ns.Theme

local ICON_READY = "Interface\\GossipFrame\\ActiveQuestIcon"
local ICON_ACTIVE = "Interface\\GossipFrame\\IncompleteQuestIcon"
local MERGE_PIXELS = 12

local pins = {}
local questIndex
local npcBySpot
local entryByKey
local indexState = { byKind = nil, usingEntity = false, data = nil, count = 0, spotCount = 0 }

local function isSecret(v) return issecretvalue and issecretvalue(v) end

local function spotKey(sp)
    if type(sp) ~= "table" or type(sp[2]) ~= "number" or type(sp[3]) ~= "number" then return nil end
    return tostring(sp[1]) .. ":" .. math.floor(sp[2] + 0.5) .. ":" .. math.floor(sp[3] + 0.5)
end

local function spotNumKey(m, x, y)
    if type(m) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then return nil end
    local rx = math.floor(x + 0.5) + 32768
    local ry = math.floor(y + 0.5) + 32768
    if m >= 0 and m < 65536 and rx >= 0 and rx < 65536 and ry >= 0 and ry < 65536 then
        return (m * 65536 + rx) * 65536 + ry
    end
    return tostring(m) .. ":" .. (rx - 32768) .. ":" .. (ry - 32768)
end

local function spotLookupKey(sp)
    if type(sp) ~= "table" then return nil end
    return spotNumKey(sp[1], sp[2], sp[3])
end

local function hasSpawnsField(e)
    if type(e) ~= "table" then return false end
    local v4 = rawget(e, 4)
    if type(v4) == "number" then return v4 > 0 end
    if type(v4) == "string" then return v4 ~= "" end
    return rawget(e, "packedSpawns") ~= nil or type(rawget(e, "spawns")) == "table"
end

local function entryPackedSpawns(e)
    local ps = rawget(e, "packedSpawns")
    if type(ps) == "string" then return ps end
    local v4 = rawget(e, 4)
    if type(v4) == "string" then return v4 end
    if type(v4) == "number" and v4 > 0 then return e.packedSpawns end
    return nil
end

function ns.QuestLevelPrefix(questID)
    local level
    if C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetInfo then
        local okIndex, index = pcall(C_QuestLog.GetLogIndexForQuestID, questID)
        if okIndex and type(index) == "number" and not isSecret(index) then
            local okInfo, info = pcall(C_QuestLog.GetInfo, index)
            if okInfo and type(info) == "table" then level = info.level end
        end
    end
    if (type(level) ~= "number" or level <= 0) and C_QuestLog and C_QuestLog.GetQuestDifficultyLevel then
        local ok, l = pcall(C_QuestLog.GetQuestDifficultyLevel, questID)
        if ok then level = l end
    end
    if type(level) ~= "number" or isSecret(level) or level <= 0 then return "" end

    local suffix = ""
    if C_QuestLog and C_QuestLog.GetQuestTagInfo then
        local okTag, tag = pcall(C_QuestLog.GetQuestTagInfo, questID)
        if okTag and type(tag) == "table" then
            local tagID, tagName = tag.tagID, tag.tagName
            if isSecret(tagID) then tagID = nil end
            if isSecret(tagName) then tagName = nil end
            if tagID == 81 or (tagName and tagName == _G.LFG_TYPE_DUNGEON) then
                suffix = "D"
            elseif tagID == 62 or (tagName and tagName == _G.LFG_TYPE_RAID) then
                suffix = "R"
            elseif tagID == 41 or (tagName and tagName == _G.PVP) then
                suffix = "P"
            elseif tagID or tagName then
                suffix = "+"
            end
        end
    end
    return "[" .. level .. suffix .. "] "
end

local function catchUpIndexes()
    local data = indexState.data
    if type(data) ~= "table" or not indexState.byKind then return end
    local n = #data
    if n <= indexState.count then return end
    if indexState.usingEntity then
        if ns.MapEntityIndex then ns.MapEntityIndex() end
    else
        local byKind = indexState.byKind
        for i = indexState.count + 1, n do
            local e = data[i]
            if type(e) == "table" and e.id then
                local k = e.kind
                if k == "quest" then
                    questIndex[e.id] = e
                elseif k == "npc" or k == "object" then
                    local bucket = byKind[k]
                    if bucket and not bucket[e.id] and hasSpawnsField(e) then bucket[e.id] = e end
                end
            end
        end
    end
    indexState.count = n
    if npcBySpot and n > indexState.spotCount then npcBySpot = nil end
end

local function entryOf(kind, id)
    local byKind = indexState.byKind
    if not (byKind and id) then return nil end
    local numId = type(id) == "number" and id or tonumber(id)
    if not numId then return nil end
    local bucket = byKind[kind]
    if not bucket then return nil end
    local e = bucket[numId]
    if e then return hasSpawnsField(e) and e or nil end
    catchUpIndexes()
    e = bucket[numId]
    return hasSpawnsField(e) and e or nil
end

local entryByKeyMT = {
    __index = function(_, key)
        if type(key) ~= "string" then return nil end
        local kind, id = key:match("^(%a+):(%d+)$")
        return kind and entryOf(kind, tonumber(id)) or nil
    end,
}

local function ensureNpcBySpot()
    if npcBySpot then
        if type(indexState.data) == "table" and #indexState.data > indexState.spotCount then
            npcBySpot = nil
        else
            return npcBySpot
        end
    end
    if not questIndex then return nil end
    local data = indexState.data or ns.MapData()
    local questSpots, questRawToKey = {}, {}
    local hasUnpackedQuest = false
    for _, e in pairs(questIndex) do
        local ps = entryPackedSpawns(e)
        if type(ps) == "string" then
            for m, x, y in ps:gmatch("{([^,]+),([^,]+),([^,]+),[^}]+}") do
                local k = spotNumKey(tonumber(m), tonumber(x), tonumber(y))
                if k then
                    questSpots[k] = true
                    questRawToKey[m .. "," .. x .. "," .. y] = k
                end
            end
        else
            local spList = rawget(e, "spawns")
            if type(spList) == "table" then
                for i = 1, #spList do
                    local k = spotLookupKey(spList[i])
                    if k then
                        questSpots[k] = true
                        hasUnpackedQuest = true
                    end
                end
            end
        end
    end
    local bySpot = {}
    if next(questSpots) ~= nil then
        local find, sub = string.find, string.sub
        local function scanNpc(e)
            local ps = entryPackedSpawns(e)
            if type(ps) == "string" then
                if not hasUnpackedQuest then
                    local pos, len = 1, #ps
                    while pos <= len do
                        local open = find(ps, "{", pos, true)
                        if not open then break end
                        local c1 = find(ps, ",", open + 1, true)
                        local c2 = c1 and find(ps, ",", c1 + 1, true)
                        local c3 = c2 and find(ps, ",", c2 + 1, true)
                        local close = c3 and find(ps, "}", c3 + 1, true)
                        if not close then break end
                        local k = questRawToKey[sub(ps, open + 1, c3 - 1)]
                        if k and not bySpot[k] then bySpot[k] = e end
                        pos = close + 1
                    end
                else
                    for m, x, y in ps:gmatch("{([^,]+),([^,]+),([^,]+),[^}]+}") do
                        local k = spotNumKey(tonumber(m), tonumber(x), tonumber(y))
                        if k and questSpots[k] and not bySpot[k] then bySpot[k] = e end
                    end
                end
            else
                local spList = rawget(e, "spawns")
                if type(spList) == "table" then
                    for j = 1, #spList do
                        local k = spotLookupKey(spList[j])
                        if k and questSpots[k] and not bySpot[k] then bySpot[k] = e end
                    end
                end
            end
        end
        local npcBucket = indexState.byKind and indexState.byKind.npc
        if npcBucket then
            for _, e in pairs(npcBucket) do scanNpc(e) end
        else
            for i = 1, #data do
                local e = data[i]
                if type(e) == "table" and (rawget(e, 2) or rawget(e, "kind")) == "npc" then
                    scanNpc(e)
                end
            end
        end
    end
    npcBySpot = bySpot
    indexState.spotCount = #data
    return bySpot
end

local function npcAtSpot(sp)
    local bySpot = ensureNpcBySpot()
    if not bySpot then return nil end
    local k = spotLookupKey(sp)
    return k and bySpot[k] or nil
end

function QuestLogPins.buildIndexes()
    if questIndex then
        catchUpIndexes()
        return
    end
    if not ns.HasMapFinder() then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local data = ns.MapData()
    local entityIdx = ns.MapEntityIndex and ns.MapEntityIndex()
    if type(entityIdx) == "table" and type(entityIdx.quest) == "table"
        and type(entityIdx.npc) == "table" and type(entityIdx.object) == "table" then
        questIndex = entityIdx.quest
        indexState.byKind = entityIdx
        indexState.usingEntity = true
    else
        local quests, npcs, objects = {}, {}, {}
        for i = 1, #data do
            local e = data[i]
            if type(e) == "table" and e.id then
                local k = e.kind
                if k == "quest" then
                    quests[e.id] = e
                elseif k == "npc" then
                    if not npcs[e.id] and hasSpawnsField(e) then npcs[e.id] = e end
                elseif k == "object" then
                    if not objects[e.id] and hasSpawnsField(e) then objects[e.id] = e end
                end
            end
        end
        questIndex = quests
        indexState.byKind = { npc = npcs, object = objects, quest = quests }
        indexState.usingEntity = false
    end
    npcBySpot = nil
    entryByKey = setmetatable({}, entryByKeyMT)
    indexState.data, indexState.count, indexState.spotCount = data, #data, 0
end

do
    local warm = CreateFrame("Frame")
    pcall(warm.RegisterEvent, warm, "PLAYER_ENTERING_WORLD")
    pcall(warm.RegisterEvent, warm, "PLAYER_REGEN_ENABLED")
    warm:SetScript("OnEvent", function()
        if questIndex or not (C_Timer and C_Timer.After) then return end
        C_Timer.After(3, function()
            if not questIndex and not (InCombatLockdown and InCombatLockdown()) then
                pcall(QuestLogPins.buildIndexes)
            end
        end)
    end)
end

local turnInCache = {}

function QuestLogPins.turnInSpawns(entry)
    local cached = turnInCache[entry]
    if cached then return cached end
    local spawns = entry.spawns

    if entry.kind == "quest" and type(entry.flags) == "number" and entry.flags % 2 == 1 then
        cached = { spawns = spawns, sure = true, noGiver = true }
        turnInCache[entry] = cached
        return cached
    end
    local n = #spawns
    local result = spawns
    if n >= 2 and n % 2 == 0 then
        local npcCount = 0
        for _, sp in ipairs(spawns) do
            if npcAtSpot(sp) then npcCount = npcCount + 1 end
        end
        local allNpc = npcCount == n
        local noNpc = npcCount == 0
        if allNpc or noNpc then
            result = {}
            for i = n / 2 + 1, n do result[#result + 1] = spawns[i] end
        end
    end

    local unique = {}
    for _, sp in ipairs(result) do unique[spotLookupKey(sp) or tostring(sp)] = true end
    local uniqueCount = 0
    for _ in pairs(unique) do uniqueCount = uniqueCount + 1 end
    cached = { spawns = result, sure = (result ~= spawns) or uniqueCount <= 1 }
    turnInCache[entry] = cached
    return cached
end

local function starterStore()
    if not ns.DB then return nil end
    if type(ns.DB.questStarters) ~= "table" then ns.DB.questStarters = {} end
    return ns.DB.questStarters
end

local function turnedInSet(create)
    if not ns.DB then return nil end
    local guid = UnitGUID and UnitGUID("player")
    if type(guid) ~= "string" or isSecret(guid) then return nil end
    if type(ns.DB.questTurnedIn) ~= "table" then
        if not create then return nil end
        ns.DB.questTurnedIn = {}
    end
    local set = ns.DB.questTurnedIn[guid]
    if not set and create then
        set = {}
        ns.DB.questTurnedIn[guid] = set
    end
    return set
end

local notesCleared = false
local function clearNotOfferedNotes()
    if notesCleared or not ns.DB then return end
    if type(IsLoggedIn) == "function" and not IsLoggedIn() then return end
    local okStore, store = false, nil
    if ns.Share and type(ns.Share.Store) == "function" then
        okStore, store = pcall(ns.Share.Store, "Q")
    end
    if not okStore or type(store) ~= "table" then return end
    notesCleared = true
    ns.DB.questNotOffered = nil
    ns.DB.questNotOfferedVersion = nil
    ns.DB.questOwnOfferVersion = nil
    local dropped = false
    for _, row in pairs(store) do
        local own = type(row) == "table" and row.own
        if type(own) == "table" and (own[1] == 0 or own[1] == 2) and own[5] ~= 1 then
            row.own = false
            if row.ownSpot == true then row.spot = false end
            row.ownSpot = false
            dropped = true
        end
    end
    return dropped
end

local OFFER_KIND = "Q"
local MAX_OFFER_PEERS = 20
local OFFER_NEEDED = 2

local function offerStore()
    local s = ns.Share
    if not (s and type(s.Store) == "function") then return nil end
    local ok, store = pcall(s.Store, OFFER_KIND)
    return ok and type(store) == "table" and store or nil
end

local OFFER_STATES = { [1] = true, [2] = true }

local TALK_ICON = "|TInterface\\GossipFrame\\GossipGossipIcon:0|t "

local function offerVoteList(npcId, questID)
    local key = npcId .. ":" .. questID
    local store = offerStore()
    local row = store and store[key]
    if type(row) ~= "table" then row = {} end
    local share = ns.Share
    local function isOwn(h)
        return share and type(share.IsOwnHash) == "function" and share.IsOwnHash(h)
    end
    local out = {}
    if type(row.own) == "table" and OFFER_STATES[row.own[1]] then
        out[#out + 1] = { row.own[1], row.own[3], row.own[4] }
    end
    local peers = type(row.peers) == "table" and row.peers or {}
    for h, v in pairs(peers) do

        if not isOwn(h) then
            if type(v) == "table" and OFFER_STATES[v[1]] then out[#out + 1] = v
            elseif OFFER_STATES[v] then out[#out + 1] = { v } end
        end
    end
    local seed = share and type(share.Seed) == "function" and share.Seed("offers")
    local shipped = seed and seed[key]
    if type(shipped) == "table" then
        for _, v in ipairs(shipped) do
            local h = type(v) == "table" and v[4]
            if OFFER_STATES[v[1]] and h and peers[h] == nil and not isOwn(h)

                and not (h == "own" and row.own ~= nil) then
                out[#out + 1] = { v[1], v[2], v[3] }
            end
        end
    end
    return out
end

local function offeredByTalk(npcId, questID)
    for _, v in ipairs(offerVoteList(npcId, questID)) do
        if v[1] == 2 then return true end
    end
    return false
end

local function offerVotes(npcId, questID)
    local yes, no = 0, 0
    for _, v in ipairs(offerVoteList(npcId, questID)) do
        if v[1] ~= 0 then yes = yes + 1 else no = no + 1 end
    end
    return yes, no
end

local function offerFromOthers(row)
    if type(row) ~= "table" then return false end
    if type(row.own) == "table" and OFFER_STATES[row.own[1]] then return false end
    local share = ns.Share
    local isOwn = share and type(share.IsOwnHash) == "function" and share.IsOwnHash or nil
    for h, v in pairs(type(row.peers) == "table" and row.peers or {}) do
        local state = type(v) == "table" and v[1] or v
        if OFFER_STATES[state] and not (isOwn and isOwn(h)) then return true end
    end
    return false
end

local function offerSaysNo(npcId, questID, me)
    local mine = { yes = 0, no = 0 }
    local race, class = { yes = 0, no = 0 }, { yes = 0, no = 0 }
    local all = { yes = 0, no = 0 }
    for _, v in ipairs(offerVoteList(npcId, questID)) do
        local k = v[1] ~= 0 and "yes" or "no"
        all[k] = all[k] + 1
        local sameRace = me and me.raceID and v[2] == me.raceID
        local sameClass = me and me.classID and v[3] == me.classID
        if sameRace then race[k] = race[k] + 1 end
        if sameClass then class[k] = class[k] + 1 end
        if sameRace and sameClass then mine[k] = mine[k] + 1 end
    end
    if mine.yes > 0 then return false end
    if mine.no > 0 then return true end
    if all.yes == 0 and all.no >= OFFER_NEEDED then return true end

    if all.yes > 0 and race.yes == 0 and race.no >= OFFER_NEEDED then return true end
    if all.yes > 0 and class.yes == 0 and class.no >= OFFER_NEEDED then return true end
    return false
end

local function noteOwnOffer(npcId, questID, state, me, spot)
    local store = offerStore()
    if not store then return false end
    local key = npcId .. ":" .. questID
    local row = type(store[key]) == "table" and store[key] or {}
    store[key] = row

    if spot and type(row.spot) ~= "table" then row.spot = spot; row.ownSpot = true end
    local old = row.own
    if type(old) == "table" and old[1] == state and old[2] == me.level and old[5] == 1 then return false end

    row.own = { state, me.level, me.raceID or 0, me.classID or 0, 1 }
    return true
end

local function playerSpot()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition and C_Map.GetWorldPosFromMapPos) then
        return nil
    end
    local okMap, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if not okMap or type(mapID) ~= "number" or isSecret(mapID) then return nil end
    local okPos, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not okPos or not pos then return nil end
    local okWorld, continent, world = pcall(C_Map.GetWorldPosFromMapPos, mapID, pos)
    if not okWorld or type(continent) ~= "number" or isSecret(continent) or type(world) ~= "table" then return nil end
    local x, y = world.x, world.y
    if type(x) ~= "number" or type(y) ~= "number" or isSecret(x) or isSecret(y) then return nil end
    return { continent, math.floor(x * 10 + 0.5) / 10, math.floor(y * 10 + 0.5) / 10, 0 }
end

local offerNpcSpots = {}

local giverRecordSpots = {}

local offerUsed = 0

local function validSpot(sp)
    return type(sp) == "table" and type(sp[1]) == "number" and type(sp[2]) == "number" and type(sp[3]) == "number"
end

local MAX_OBJECT_GIVER_SPOTS = 10

local function partnerSpawns(kind, id)
    local entry = entryOf(kind, id)
    if entry and type(entry.spawns) == "table" and #entry.spawns > 0 then return entry.spawns end
    local sp = (kind == "npc" and offerNpcSpots[id]) or giverRecordSpots[kind .. ":" .. id]
    return validSpot(sp) and { sp } or nil
end

local function partnerName(kind, id)
    local name
    if ns.GetLocalizedEntityName then
        local ok, n = pcall(ns.GetLocalizedEntityName, entryOf(kind, id) or { kind = kind, id = id })
        if ok and type(n) == "string" and not isSecret(n) then name = n end
    end
    if not name or name == "" or name == tostring(id) then return "#" .. tostring(id) end
    return name
end

local function guidToStarter(guid)
    if type(guid) ~= "string" or isSecret(guid) then return nil end
    local unitType, _, _, _, _, id = strsplit("-", guid)
    id = tonumber(id)
    if not id then return nil end
    if unitType == "Creature" or unitType == "Vehicle" then return "npc:" .. id end
    if unitType == "GameObject" then return "object:" .. id end
    return nil
end

local function currentStarter()
    for _, unit in ipairs({ "questnpc", "npc" }) do
        local ok, guid = pcall(UnitGUID, unit)
        if ok then
            local starter = guidToStarter(guid)
            if starter then return starter end
        end
    end
    return nil
end

local NO_SPOTS = {}

function QuestLogPins.spotsFor(entry, questID)
    local info = QuestLogPins.turnInSpawns(entry)
    if info.sure then return info.spawns end
    local store = starterStore()
    local starter = store and store[questID]
    local giver = type(starter) == "string" and entryByKey[starter]
    if not (giver and giver.spawns) then return NO_SPOTS end
    local giverSpots = {}
    for _, sp in ipairs(giver.spawns) do
        local key = spotKey(sp)
        if key then giverSpots[key] = true end
    end
    local kept = {}
    for _, sp in ipairs(info.spawns) do
        if not giverSpots[spotKey(sp) or ""] then kept[#kept + 1] = sp end
    end
    if #kept == 0 then return info.spawns end
    return kept
end

local function sourceTurnIn(questID)
    local sources = ns.QuestSources
    if not (sources and sources.turnInEntries) then return nil end
    local ok, entries = pcall(sources.turnInEntries, questID)
    if not ok or type(entries) ~= "table" then return nil end
    local spots, partnersBySpot = {}, {}
    for _, entry in ipairs(entries) do
        for _, sp in ipairs(entry.spawns or {}) do
            spots[#spots + 1] = sp
            local key = spotKey(sp)
            if key then
                local partners = partnersBySpot[key]
                if not partners then partners = {}; partnersBySpot[key] = partners end
                partners[#partners + 1] = entry
            end
        end
    end
    if #spots == 0 then return nil end
    if not sources.nameOf then return spots end
    local lookedUp = {}
    local names = setmetatable({}, {
        __index = function(cache, key)
            local partners = partnersBySpot[key]
            if not partners then return nil end
            for i = #partners, 1, -1 do
                local entry = partners[i]
                if lookedUp[entry] == nil then lookedUp[entry] = sources.nameOf(entry) or false end
                local name = lookedUp[entry]
                if name then
                    rawset(cache, key, name)
                    return name
                end
            end
        end,
    })
    return spots, names
end

function QuestLogPins.turnInSpotsForQuest(questID)
    QuestLogPins.buildIndexes()
    local spots, names = sourceTurnIn(questID)
    if spots then return spots, names end
    local entry = questIndex and questIndex[questID]
    if not (entry and entry.spawns) then return nil end
    return QuestLogPins.spotsFor(entry, questID)
end

function QuestLogPins.turnInNameAt(sp, spotNames)
    QuestLogPins.buildIndexes()
    local key = spotKey(sp)
    if not key then return nil end
    local npc = npcAtSpot(sp)
    local name = npc and ns.GetLocalizedEntityName and ns.GetLocalizedEntityName(npc)
    if type(name) == "string" and name ~= "" then return name end
    name = spotNames and spotNames[key]
    return type(name) == "string" and name ~= "" and name or nil
end

function QuestLogPins.questEntry(questID)
    QuestLogPins.buildIndexes()
    return questIndex and questIndex[questID] or nil
end

function QuestLogPins.questSpots(questID)
    QuestLogPins.buildIndexes()
    local entry = questIndex and questIndex[questID]
    return entry and entry.spawns or nil
end

function QuestLogPins.isQuestComplete(questID, legacyComplete)
    if C_QuestLog then
        if C_QuestLog.ReadyForTurnIn then
            local ok, ready = pcall(C_QuestLog.ReadyForTurnIn, questID)
            if ok and ready == true then return true end
        end
        if C_QuestLog.IsComplete then
            local ok, done = pcall(C_QuestLog.IsComplete, questID)
            if ok and type(done) == "boolean" then return done end
        end
    end
    return legacyComplete == 1 or legacyComplete == true
end

function QuestLogPins.collectQuests()
    local list = {}
    local seen = {}
    local function add(questID, title, legacyComplete)
        questID = tonumber(questID)
        if not questID or questID <= 0 or seen[questID] or isSecret(questID) then return end
        seen[questID] = true
        list[#list + 1] = { id = questID, title = title, complete = QuestLogPins.isQuestComplete(questID, legacyComplete) }
    end
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        local ok, count = pcall(C_QuestLog.GetNumQuestLogEntries)
        if ok and type(count) == "number" then
            for index = 1, count do
                local okInfo, info = pcall(C_QuestLog.GetInfo, index)
                if okInfo and type(info) == "table" and not info.isHeader and not info.isHidden then
                    add(info.questID, info.title)
                end
            end
            return list
        end
    end
    if type(GetNumQuestLogEntries) == "function" and type(GetQuestLogTitle) == "function" then
        local count = GetNumQuestLogEntries()
        for index = 1, tonumber(count) or 0 do
            local title, _, _, isHeader, _, isComplete, _, questID = GetQuestLogTitle(index)
            if not isHeader then add(questID, title, isComplete) end
        end
    end
    return list
end

function QuestLogPins.canvas()
    return (WorldMapFrame and WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas())
        or (_G.BayzUIWorldMapDock and _G.BayzUIWorldMapDock:GetCanvas())
        or WorldMapFrame
end

local lastPinSpawn
local function hasUserWaypoint()
    if not (C_Map and C_Map.HasUserWaypoint) then return false end
    local ok, has = pcall(C_Map.HasUserWaypoint)
    return ok and has == true
end

local function clearPinWaypoint(sp)
    if not (sp and lastPinSpawn == sp) then return false end
    lastPinSpawn = nil
    local api = _G.BayzUIMapFinderAPI
    local guided = api and type(api.HasPoint) == "function" and api.HasPoint() == true
    if not (guided or hasUserWaypoint()) then return false end
    if api and type(api.ClearPoint) == "function" then pcall(api.ClearPoint) end
    if C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
    return true
end

local function rememberPinWaypoint(sp)
    lastPinSpawn = sp
end

local function pointAtPin(sp, label)
    local api = _G.BayzUIMapFinderAPI
    if api and type(api.ClearPoint) == "function" then pcall(api.ClearPoint) end

    if api and type(api.PointAtSpawn) == "function" and not (InCombatLockdown and InCombatLockdown()) then
        local text = label or ""
        local shown = {
            kind = "npc",
            names = setmetatable({}, { __index = function() return text end }),
            spawns = { sp },
        }
        pcall(api.PointAtSpawn, shown, 1)
    end
    if ns.ApplyWaypointForSpawn then ns.ApplyWaypointForSpawn(sp, label or "") end
end

ns.MarkClick = {
    point = pointAtPin,
    clear = clearPinWaypoint,
    remember = rememberPinWaypoint,
}

function QuestLogPins.obtainPin(index)
    local pin = pins[index]
    if pin then return pin end
    local canvasFrame = QuestLogPins.canvas()
    pin = CreateFrame("Button", nil, canvasFrame)
    if ns.GamePad and ns.GamePad.MapMark then ns.GamePad.MapMark(pin) end
    pin:EnableMouse(true)
    pin:RegisterForClicks("LeftButtonUp")
    setPropagateClicks(pin, false)
    pin:SetSize(15, 15)
    pin:SetFrameStrata("HIGH")

    local disc = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
    pin.rim = pin:CreateTexture(nil, "BACKGROUND", nil, 0)
    pin.rim:SetTexture(disc)
    pin.rim:SetPoint("CENTER")
    pin.rim:SetSize(16, 16)
    pin.rim:SetVertexColor(0.95, 0.85, 0.45, 0.95)
    pin.back = pin:CreateTexture(nil, "BACKGROUND", nil, 1)
    pin.back:SetTexture(disc)
    pin.back:SetPoint("CENTER")
    pin.back:SetSize(14, 14)
    pin.back:SetVertexColor(0.08, 0.06, 0.04, 0.92)
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetPoint("CENTER")
    pin.icon:SetSize(12, 12)
    pin:SetScript("OnEnter", function(self)
        local group = self.group
        if not group then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(group.npcName or "BayzUI - Quest", unpack(Theme.accent))
        for _, quest in ipairs(group.quests) do
            local state = quest.complete and ("|cff40ff59" .. ns:L("questPinReady") .. "|r") or ("|cffa7b9c5" .. ns:L("questPinActive") .. "|r")
            local xpSuffix = ns.XP and ns.XP.questSuffix and ns.XP.questSuffix(quest.id) or ""
            GameTooltip:AddLine(ns.QuestLevelPrefix(quest.id) .. (quest.title or ("#" .. quest.id)) .. "  " .. state .. xpSuffix, 0.929, 0.957, 0.969, true)
        end
        GameTooltip:AddLine(ns:L("questPinHint"), Theme.muted[1], Theme.muted[2], Theme.muted[3], true)
        GameTooltip:AddDoubleLine(" ", "BayzUI - Quest", 0, 0, 0, 0.5, 0.5, 0.5)
        GameTooltip:Show()
        if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
    end)
    pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pin:HookScript("OnEnter", raisePin)
    pin:HookScript("OnLeave", lowerPin)
    pin:SetScript("OnClick", function(self)
        local group = self.group
        if not group then return end
        local sp = group.spawn
        if clearPinWaypoint(sp) then return end
        if sp then
            local quest = group.quests and group.quests[1]
            pointAtPin(sp, group.npcName or (quest and quest.title) or "")
            rememberPinWaypoint(sp)
        end
    end)
    ns.PassMapRightClicks(pin)
    pins[index] = pin
    return pin
end

function QuestLogPins.hideAll()
    for _, pin in ipairs(pins) do pin:Hide() end
    if QuestLogPins.hideGivers then QuestLogPins.hideGivers() end
end

function QuestLogPins.refresh()
    QuestLogPins.hideAll()
    if not bzMapOn() then return end
    if not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
    local project = ns.MapProjector()
    if not project then return end
    local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    if not mapID or isSecret(mapID) then return end
    local canvasFrame = QuestLogPins.canvas()
    local cw, ch = canvasFrame:GetWidth(), canvasFrame:GetHeight()
    if not cw or not ch or cw <= 0 or ch <= 0 then return end
    local cScale = (WorldMapFrame.GetCanvasScale and WorldMapFrame:GetCanvasScale()) or 1
    if not cScale or cScale <= 0 then cScale = 1 end

    QuestLogPins.buildIndexes()
    if not questIndex then return end
    if QuestLogPins.refreshGivers then
        pcall(QuestLogPins.refreshGivers, mapID, project, canvasFrame, cw, ch, cScale)
    end
    if not (ns.DB and ns.DB.questLogPins ~= false) then return end
    local showAll = ns.DB.questLogPinsAll == true
    local groups = {}
    for _, quest in ipairs(QuestLogPins.collectQuests()) do
        local spots, spotNames
        if quest.complete or showAll then
            spots, spotNames = QuestLogPins.turnInSpotsForQuest(quest.id)
        end
        if spots then
            local entry = questIndex[quest.id]
            if (not quest.title or isSecret(quest.title) or quest.title == "") and entry then
                quest.title = ns.GetLocalizedEntityName and ns.GetLocalizedEntityName(entry) or nil
            end
            local seenSpot = {}
            for _, sp in ipairs(spots) do
                local key = spotKey(sp) or tostring(sp)
                if not seenSpot[key] then
                    seenSpot[key] = true
                    local mapID2, mx, my = project(sp, mapID)
                    if mx and my and mapID2 == mapID then
                        local px, py = mx * cw, my * ch
                        local group
                        for _, g in ipairs(groups) do
                            if math.abs(g.px - px) * cScale < MERGE_PIXELS and math.abs(g.py - py) * cScale < MERGE_PIXELS then
                                group = g
                                break
                            end
                        end
                        if not group then
                            local npc = npcAtSpot(sp)
                            group = { px = px, py = py, cw = cw, ch = ch, spawn = sp, quests = {}, ids = {},
                                npcName = (npc and ns.GetLocalizedEntityName and ns.GetLocalizedEntityName(npc))
                                    or (spotNames and spotNames[key]) or nil }
                            groups[#groups + 1] = group
                        end
                        if not group.ids[quest.id] then
                            group.ids[quest.id] = true
                            group.quests[#group.quests + 1] = quest
                            if quest.complete then group.complete = true end
                        end
                    end
                end
            end
        end
    end

    for index, group in ipairs(groups) do
        local pin = QuestLogPins.obtainPin(index)
        pin:SetParent(canvasFrame)
        pin:SetFrameLevel((canvasFrame:GetFrameLevel() or 10) + (group.complete and 200 or 190))
        pin.group = group
        pin.icon:SetTexture(group.complete and ICON_READY or ICON_ACTIVE)
        QuestLogPins.anchorPin(pin, canvasFrame, cw, ch, cScale)
        pin:Show()
    end
end

function QuestLogPins.anchorPin(pin, canvasFrame, cw, ch, cScale)
    local group = pin.group
    local pinScale = zoomGrow(cScale) / cScale
    local px = group.px * (cw / (group.cw or cw))
    local py = group.py * (ch / (group.ch or ch))
    pin:SetScale(pinScale)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvasFrame, "TOPLEFT", px / pinScale, -py / pinScale)
end

local regroupPending = false
local lastRescaleAt = 0
local REGROUP_DELAY = 0.3

local function regroupWhenSettled()
    local waited = GetTime() - lastRescaleAt
    if waited < REGROUP_DELAY then
        C_Timer.After(REGROUP_DELAY - waited, regroupWhenSettled)
        return
    end
    regroupPending = false
    QuestLogPins.refresh()
end

function QuestLogPins.rescale()
    if not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
    local canvasFrame = QuestLogPins.canvas()
    local cw, ch = canvasFrame:GetWidth(), canvasFrame:GetHeight()
    if not cw or not ch or cw <= 0 or ch <= 0 then return end
    local cScale = (WorldMapFrame.GetCanvasScale and WorldMapFrame:GetCanvasScale()) or 1
    if not cScale or cScale <= 0 then cScale = 1 end
    local any = false
    for _, pin in ipairs(pins) do
        if pin:IsShown() and pin.group then
            QuestLogPins.anchorPin(pin, canvasFrame, cw, ch, cScale)
            any = true
        end
    end
    if QuestLogPins.rescaleGivers and QuestLogPins.rescaleGivers(canvasFrame, cw, ch, cScale) then any = true end
    if not any then return end
    lastRescaleAt = GetTime()
    if not regroupPending and C_Timer and C_Timer.After then
        regroupPending = true
        C_Timer.After(REGROUP_DELAY, regroupWhenSettled)
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP" }) do
    pcall(events.RegisterEvent, events, event)
end
pcall(events.RegisterEvent, events, "QUEST_DETAIL")
local queued = false
local detailQuest, detailStarter

local function rememberStarter(questID, starter)
    questID = tonumber(questID)
    if not questID or not starter or isSecret(questID) then return end
    local store = starterStore()
    if store then store[questID] = starter end

    if ns.DB then
        if type(ns.DB.questGivers) ~= "table" then ns.DB.questGivers = {} end
        local sources = ns.QuestSources
        local spot = sources and sources.playerSpot and sources.playerSpot()
        ns.DB.questGivers[questID] = { key = starter, spot = spot }
        if QuestLogPins.resetNpcQuests then QuestLogPins.resetNpcQuests() end
    end
end

local function onQuestEvent(event, ...)
    if event == "QUEST_DETAIL" then
        local questID = type(GetQuestID) == "function" and GetQuestID() or nil
        detailQuest, detailStarter = tonumber(questID), currentStarter()
        return true
    elseif event == "QUEST_ACCEPTED" then

        local a, b = ...
        local questID = tonumber(b) or tonumber(a)
        local starter = currentStarter()
        if not starter and questID == detailQuest then starter = detailStarter end
        rememberStarter(questID, starter)
    elseif event == "QUEST_TURNED_IN" then
        local questID = tonumber((...))
        local store = starterStore()
        if store and questID and not isSecret(questID) then store[questID] = nil end
        local turned = questID and not isSecret(questID) and turnedInSet(true)
        if turned then turned[questID] = true end
    end
    return false
end

events:SetScript("OnEvent", function(_, event, ...)
    local ok, skip = pcall(onQuestEvent, event, ...)
    if ok and skip then return end
    if queued or not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
    queued = true
    C_Timer.After(0.2, function()
        queued = false
        QuestLogPins.refresh()
    end)
end)

local CLASS_SORTS = {
    [-61] = "WARLOCK", [-81] = "WARRIOR", [-82] = "SHAMAN", [-141] = "PALADIN", [-161] = "MAGE",
    [-162] = "ROGUE", [-261] = "HUNTER", [-262] = "PRIEST", [-263] = "DRUID",
}
local MAX_NPC_LINES = 6
local LEVEL_AHEAD = 3
local npcGives, npcTakes, prevQuest
local objGives
local npcBuiltWithoutIndex = false
local staticNpcBase = nil

local function setAdd(map, key, value)
    local set = map[key]
    if not set then set = {}; map[key] = set end
    set[value] = true
end

local function setAddCow(map, baseMap, key, value)
    local set = map[key]
    if set and set[value] then return end
    if not set then
        set = {}
        map[key] = set
    elseif baseMap and set == baseMap[key] then
        local copy = {}
        for k, v in pairs(set) do copy[k] = v end
        map[key] = copy
        set = copy
    end
    set[value] = true
end

local function addGiverTo(npcMap, objMap, spotMap, kind, id, questID, spot, baseNpcMap, baseObjMap)
    id, questID = tonumber(id), tonumber(questID)
    if not (id and questID) or id <= 0 or questID <= 0 then return end
    local isNpc = (kind == "npc")
    local map = (isNpc and npcMap) or (kind == "object" and objMap) or nil
    if not map then return end
    if baseNpcMap or baseObjMap then
        setAddCow(map, isNpc and baseNpcMap or baseObjMap, id, questID)
    else
        setAdd(map, id, questID)
    end
    local key = kind .. ":" .. id
    if not spotMap[key] and validSpot(spot) then spotMap[key] = spot end
end

local function clientLoc()
    local loc = (GetLocale and GetLocale()) or "enUS"
    if loc == "esMX" then loc = "esES" elseif loc == "enGB" then loc = "enUS" end
    return loc
end

local function lowerName(s)
    if type(s) ~= "string" or isSecret(s) or s == "" then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
    s = s:gsub("%s+", "")
    if s == "" then return nil end
    return string.lower(s)
end

function QuestLogPins.vendorList()
    if not (ns.DB and ns.DB.questVendorItems ~= false) then return nil end
    local share = ns.Share
    if type(share) ~= "table" or type(share.Lookup) ~= "function" or type(share.GetVendors) ~= "function" then return nil end
    local ok, built = pcall(share.Lookup, "vendors")
    return ok and type(built) == "table" and built or nil
end

function QuestLogPins.addSoldQuests(gives, baseMap)
    QuestLogPins.soldBuilt = QuestLogPins.vendorList()
    QuestLogPins.soldAt, QuestLogPins.soldQuests = {}, {}
    if not QuestLogPins.soldBuilt then return end
    for itemID, row in pairs(ns.ItemQuests or {}) do
        local ok, vendors = pcall(ns.Share.GetVendors, itemID)
        for _, npcId in ipairs(ok and type(vendors) == "table" and vendors or {}) do
            local questID = row[1]
            if not (gives[npcId] and gives[npcId][questID]) then
                setAddCow(gives, baseMap, npcId, questID)
                QuestLogPins.soldAt[npcId] = QuestLogPins.soldAt[npcId] or {}
                QuestLogPins.soldAt[npcId][questID] = itemID
                QuestLogPins.soldQuests[questID] = row
            end
        end
    end
end

function QuestLogPins.soldItem(npcId, questID)
    local at = npcId and QuestLogPins.soldAt and QuestLogPins.soldAt[npcId]
    return at and at[questID] or nil
end

function QuestLogPins.withItemLevel(questID, q)
    local row = QuestLogPins.soldQuests and QuestLogPins.soldQuests[questID]
    if not row or (row[2] or 0) <= 1 or (q.min and (tonumber(q.lvl) or 0) > 0) then return q end
    local copy = {}
    for k, v in pairs(q) do copy[k] = v end
    copy.min = copy.min or row[2]
    if (tonumber(copy.lvl) or 0) <= 0 then copy.lvl = row[2] end
    return copy
end

function QuestLogPins.soldForClass(questID, me)
    local row = QuestLogPins.soldQuests and QuestLogPins.soldQuests[questID]
    local mask = row and row[3]
    if not mask or not me.classBit then return true end
    return math.floor(mask / me.classBit) % 2 == 1
end

function QuestLogPins.soldNote(npcId, questID)
    local itemID = QuestLogPins.soldItem(npcId, questID)
    if not itemID then return nil end
    local item = C_Item
    local okName, name = pcall(item and item.GetItemNameByID or function() end, itemID)
    if not okName or isSecret(name) or type(name) ~= "string" or name == "" then name = nil end
    local note = name and string.format(ns:L("NPC_TT_SOLD_ITEM"), name) or ns:L("NPC_TT_SOLD")
    local okCount, count = pcall(item and item.GetItemCount or function() end, itemID)
    if okCount and type(count) == "number" and not isSecret(count) and count > 0 then
        note = note .. ", " .. ns:L("NPC_TT_OWNED")
    end
    return note
end

local function buildNpcQuests()

    if clearNotOfferedNotes() and npcGives and QuestLogPins.resetNpcQuests then QuestLogPins.resetNpcQuests() end
    if npcGives and QuestLogPins.vendorList() ~= QuestLogPins.soldBuilt then QuestLogPins.resetNpcQuests() end

    if npcGives and not (npcBuiltWithoutIndex and questIndex) then return end
    QuestLogPins.buildIndexes()
    offerUsed = 0
    npcBuiltWithoutIndex = not questIndex
    if not questIndex then
        QuestLogPins.soldBuilt = QuestLogPins.vendorList()
        npcGives, npcTakes, prevQuest, objGives, giverRecordSpots = {}, {}, {}, {}, {}
        return
    end
    local qd = ns.QuestData and ns.QuestData()
    if not staticNpcBase or staticNpcBase.questIndex ~= questIndex or staticNpcBase.qd ~= qd then
        local bNpcGives, bNpcTakes, bPrevQuest, bObjGives, bGiverSpots = {}, {}, {}, {}, {}
        local bySpot = ensureNpcBySpot()
        local spotKeys = {}
        for questID, entry in pairs(questIndex) do
            local spawns = rawget(entry, "spawns")
            if type(spawns) == "table" and #spawns > 0 then
                local info = QuestLogPins.turnInSpawns(entry)
                local givers, takers = spawns, spawns
                local n, t = #spawns, #info.spawns
                if info.noGiver then
                    givers = {}
                elseif info.sure and t < n then
                    givers = {}
                    for i = 1, n - t do givers[i] = spawns[i] end
                    takers = info.spawns
                end
                for _, sp in ipairs(givers) do
                    local npc = npcAtSpot(sp)
                    if npc and npc.id then setAdd(bNpcGives, npc.id, questID) end
                end
                for _, sp in ipairs(takers) do
                    local npc = npcAtSpot(sp)
                    if npc and npc.id then setAdd(bNpcTakes, npc.id, questID) end
                end
            elseif bySpot then
                local ps = entryPackedSpawns(entry)
                if type(ps) == "string" and ps ~= "" then
                    local n = 0
                    for m, x, y in ps:gmatch("{([^,]+),([^,]+),([^,]+),[^}]*}") do
                        local k = spotNumKey(tonumber(m), tonumber(x), tonumber(y))
                        if k then
                            n = n + 1
                            spotKeys[n] = k
                        end
                    end
                    if n > 0 then
                        local flags = rawget(entry, 5) or rawget(entry, "flags") or 0
                        local noGiver = (rawget(entry, 2) or rawget(entry, "kind")) == "quest"
                            and type(flags) == "number" and flags % 2 == 1
                        local giverEnd, takerStart = n, 1
                        if noGiver then
                            giverEnd = 0
                        elseif n >= 2 and n % 2 == 0 then
                            local npcCount = 0
                            for i = 1, n do
                                if bySpot[spotKeys[i]] then npcCount = npcCount + 1 end
                            end
                            if npcCount == n or npcCount == 0 then
                                giverEnd = n / 2
                                takerStart = giverEnd + 1
                            end
                        end
                        for i = 1, giverEnd do
                            local npc = bySpot[spotKeys[i]]
                            if npc and npc.id then setAdd(bNpcGives, npc.id, questID) end
                        end
                        for i = takerStart, n do
                            local npc = bySpot[spotKeys[i]]
                            if npc and npc.id then setAdd(bNpcTakes, npc.id, questID) end
                        end
                    end
                end
            end
        end
        if qd and type(qd.quests) == "table" then
            for questID, q in pairs(qd.quests) do
                if type(q) == "table" and q.next then bPrevQuest[q.next] = questID end
            end
        end
        if qd and type(qd.givers) == "table" then
            for questID, row in pairs(qd.givers) do
                if type(row) == "table" then
                    local spot = type(row[3]) == "number" and { row[3], row[4], row[5] } or nil
                    addGiverTo(bNpcGives, bObjGives, bGiverSpots, row[1], row[2], questID, spot)
                end
            end
        end
        staticNpcBase = {
            questIndex = questIndex,
            qd = qd,
            npcGives = bNpcGives,
            npcTakes = bNpcTakes,
            prevQuest = bPrevQuest,
            objGives = bObjGives,
            giverRecordSpots = bGiverSpots,
        }
    end

    npcTakes = staticNpcBase.npcTakes
    prevQuest = staticNpcBase.prevQuest
    npcGives = {}
    for k, v in pairs(staticNpcBase.npcGives) do npcGives[k] = v end
    objGives = {}
    for k, v in pairs(staticNpcBase.objGives) do objGives[k] = v end
    giverRecordSpots = {}
    for k, v in pairs(staticNpcBase.giverRecordSpots) do giverRecordSpots[k] = v end

    local baseNpcMap, baseObjMap = staticNpcBase.npcGives, staticNpcBase.objGives
    local learned = ns.DB and type(ns.DB.questGivers) == "table" and ns.DB.questGivers
    for questID, rec in pairs(learned or {}) do
        if type(questID) == "number" and type(rec) == "table" and type(rec.key) == "string" then
            local kind, id = rec.key:match("^(%a+):(%d+)$")
            addGiverTo(npcGives, objGives, giverRecordSpots, kind, id, questID, rec.spot, baseNpcMap, baseObjMap)
        end
    end
    local sources = ns.QuestSources
    local alt = sources and sources.altStore and sources.altStore("questGiversAlt")
    for questID, row in pairs(alt or {}) do
        if type(questID) == "number" and type(row) == "table" then
            for key, rec in pairs(row) do
                local kind, id
                if type(key) == "string" then kind, id = key:match("^(%a+):(%d+)$") end
                addGiverTo(npcGives, objGives, giverRecordSpots, kind, id, questID, type(rec) == "table" and rec.spot or nil, baseNpcMap, baseObjMap)
            end
        end
    end

    offerNpcSpots = {}
    for key, row in pairs(offerStore() or {}) do
        local npcId, questID = tostring(key):match("^(%d+):(%d+)$")
        npcId, questID = tonumber(npcId), tonumber(questID)
        if npcId and questID and (offerVotes(npcId, questID)) > 0 then
            local known = npcGives[npcId] and npcGives[npcId][questID]
            setAddCow(npcGives, baseNpcMap, npcId, questID)
            if not known and offerFromOthers(row) then offerUsed = offerUsed + 1 end
            if type(row) == "table" and type(row.spot) == "table" and not entryOf("npc", npcId) then
                offerNpcSpots[npcId] = row.spot
            end
        end
    end
    QuestLogPins.addSoldQuests(npcGives, baseNpcMap)
end

local function questConditional(questID, npcId, me)
    local entry = questIndex and questIndex[questID]
    if entry and type(entry.flags) == "number" and math.floor(entry.flags / 2) % 2 == 1 then return true end
    if npcId and offerSaysNo(npcId, questID, me) then return true end
    return false
end

local NEARBY_YARDS = 300
local nearby = { at = 0 }
local function playerWorld()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition and C_Map.GetWorldPosFromMapPos) then return nil end
    local okMap, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if not okMap or type(mapID) ~= "number" or isSecret(mapID) then return nil end
    local okPos, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not okPos or not pos then return nil end
    local okWorld, continent, world = pcall(C_Map.GetWorldPosFromMapPos, mapID, pos)
    if not okWorld or type(continent) ~= "number" or type(world) ~= "table" then return nil end
    local x, y = world.x, world.y
    if type(x) ~= "number" or type(y) ~= "number" or isSecret(x) or isSecret(y) then return nil end
    return continent, x, y
end

local gameNpcNameCache = {}
local function gameNpcName(npcId)
    local cached = gameNpcNameCache[npcId]
    if cached ~= nil then return cached end
    if not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then return nil end
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, "unit:Creature-0-0-0-0-" .. npcId .. "-0")
    local line = ok and type(data) == "table" and data.lines and data.lines[1]
    local text = line and line.leftText
    if type(text) == "string" and not isSecret(text) and text ~= "" then
        gameNpcNameCache[npcId] = text
        return text
    end
    return nil
end

local NPC_GRID_CELL = NEARBY_YARDS
local function buildNpcContGrid(wantCont)
    local grid = {}
    local floor = math.floor
    local added = {}
    for _, map in ipairs({ npcGives, npcTakes }) do
        for npcId in pairs(map) do
            if not added[npcId] then
                added[npcId] = true
                local spawns = partnerSpawns("npc", npcId)
                if type(spawns) == "table" and #spawns > 0 then
                    for i = 1, #spawns do
                        local sp = spawns[i]
                        if type(sp) == "table" and sp[1] == wantCont and type(sp[2]) == "number" and type(sp[3]) == "number" then
                            local cx, cy = floor(sp[2] / NPC_GRID_CELL), floor(sp[3] / NPC_GRID_CELL)
                            local key = cx * 65536 + cy
                            local bucket = grid[key]
                            if not bucket then
                                bucket = {}
                                grid[key] = bucket
                            end
                            bucket[#bucket + 1] = { npcId, sp[2], sp[3] }
                        end
                    end
                end
            end
        end
    end
    return grid
end

local function nearbyByName()
    buildNpcQuests()
    if not (npcGives and npcTakes) then return {} end
    local now = GetTime and GetTime() or 0
    local continent, px, py = playerWorld()
    if not continent then return nearby.names or {} end
    if nearby.names and now - nearby.at < 15 and nearby.continent == continent
        and (px - nearby.x) ^ 2 + (py - nearby.y) ^ 2 < 40 * 40 then
        return nearby.names
    end
    local loc = clientLoc()
    local translations = ns.MapTranslations and ns.MapTranslations()
    local locNames = translations and translations[loc] and translations[loc].npc
    local names, checked = {}, {}
    local limit = NEARBY_YARDS * NEARBY_YARDS
    local liveLookups = 0

    local function registerNpc(npcId)
        local entry = entryOf("npc", npcId)
        local locName = locNames and locNames[npcId]
        local enName = entry and entry.names and entry.names.enUS
        local clientName = gameNpcNameCache[npcId]
        if not clientName then
            local hasKnown = (loc == "enUS" and enName) or (loc ~= "enUS" and locName)
            if not hasKnown and liveLookups < 6 then
                liveLookups = liveLookups + 1
                clientName = gameNpcName(npcId)
            end
        end
        local key1 = lowerName(clientName)
        if key1 then setAdd(names, key1, npcId) end
        local key2 = lowerName(locName)
        if key2 then setAdd(names, key2, npcId) end
        local key3 = lowerName(enName)
        if key3 then setAdd(names, key3, npcId) end
    end

    if nearby.npcGridGivesRef ~= npcGives or nearby.npcGridTakesRef ~= npcTakes or not nearby.npcGridByCont then
        nearby.npcGridByCont = {}
        nearby.npcGridGivesRef = npcGives
        nearby.npcGridTakesRef = npcTakes
    end
    local grid = nearby.npcGridByCont[continent]
    if not grid then
        grid = buildNpcContGrid(continent)
        nearby.npcGridByCont[continent] = grid
    end
    local floor = math.floor
    local cx0, cy0 = floor(px / NPC_GRID_CELL), floor(py / NPC_GRID_CELL)
    for cx = cx0 - 1, cx0 + 1 do
        local base = cx * 65536
        for cy = cy0 - 1, cy0 + 1 do
            local bucket = grid[base + cy]
            if bucket then
                for i = 1, #bucket do
                    local row = bucket[i]
                    local npcId = row[1]
                    if not checked[npcId] then
                        local dx, dy = row[2] - px, row[3] - py
                        if dx * dx + dy * dy < limit then
                            checked[npcId] = true
                            registerNpc(npcId)
                        end
                    end
                end
            end
        end
    end

    local function consider(npcId, spawns)
        if checked[npcId] or type(spawns) ~= "table" or #spawns == 0 then return end
        checked[npcId] = true
        for _, sp in ipairs(spawns) do
            if type(sp) == "table" and sp[1] == continent and type(sp[2]) == "number" and type(sp[3]) == "number"
                and (sp[2] - px) ^ 2 + (sp[3] - py) ^ 2 < limit then
                registerNpc(npcId)
                return
            end
        end
    end

    local sources = ns.QuestSources
    if sources and sources.turnInEntries then
        for _, quest in ipairs(QuestLogPins.collectQuests()) do
            if quest.complete then
                local ok, entries = pcall(sources.turnInEntries, quest.id)
                for _, e in ipairs(ok and type(entries) == "table" and entries or {}) do
                    if e.kind == "npc" and type(e.id) == "number" then consider(e.id, e.spawns) end
                end
            end
        end
    end
    nearby.names, nearby.at, nearby.continent, nearby.x, nearby.y = names, now, continent, px, py
    return names
end

local function questDone(questID)
    if not (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) then return false end
    local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
    return ok and done == true
end

local function repeatDone(questID)
    local set = turnedInSet(false)
    return set ~= nil and set[questID] == true and not questDone(questID)
end
QuestLogPins.repeatDone = repeatDone

local function questInLog(questID)
    if not (C_QuestLog and C_QuestLog.GetLogIndexForQuestID) then return false end
    local ok, index = pcall(C_QuestLog.GetLogIndexForQuestID, questID)
    return ok and type(index) == "number" and not isSecret(index) and index > 0
end

local function questName(questID)
    local translations = ns.MapTranslations and ns.MapTranslations()
    local t = translations and translations[clientLoc()]
    local name = t and t.quest and t.quest[questID]
    if type(name) == "string" and name ~= "" then return name end
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local ok, title = pcall(C_QuestLog.GetTitleForQuestID, questID)
        if ok and type(title) == "string" and not isSecret(title) and title ~= "" then return title end
    end
    local entry = questIndex and questIndex[questID]
    return entry and entry.names and entry.names.enUS or ("#" .. questID)
end

local SPECIAL_SORTS = {
    [-22] = true,
    [-41] = true,
    [-284] = true,
    [-364] = true,
    [-365] = true,
    [-366] = true,
    [-367] = true,
    [-368] = true,
    [-369] = true,
    [-370] = true,
    [-374] = true,
    [-375] = true,
    [-376] = true,
    [-666] = true,
    [-344] = true,
    [-641] = true, [-644] = true,

    [-1001] = true, [-1002] = true, [-1003] = true, [-1004] = true, [-1005] = true, [-1006] = true,

    [-25] = true, [2597] = true, [3277] = true, [3358] = true,
}

local SPECIAL_QUEST_IDS = {
    [8193] = true, [8194] = true,
    [8221] = true, [8224] = true, [8225] = true,
    [8228] = true, [8229] = true,
    [97065] = true, [97066] = true, [97067] = true,
}

local PROFESSION_SORTS = {
    [-181] = 171, [-121] = 164, [-304] = 185, [-201] = 202, [-324] = 129, [-101] = 356,
    [-24] = 182, [-182] = 165, [-264] = 197,
}
local SPECIAL_NAMES = {
    "donation of", "additional runecloth", "commendation signet", "^the horde needs", "^the alliance needs",
    "great%-?father winter", "winter veil", "hallow's end", "lunar", " the elder$", "darkmoon",
    "midsummer", "fire festival", "brewfest", "noblegarden", "love is in the air", "children's week",
    "wrapped present", "treats for", "^rare fish %-", "fishing flier",

    "saving the best for last", "^argent dawn ", "light's hope chapel", "blessed wizard oil",
    "major healing potion", "major mana potion", "the keeper's call", "investigate the scourge",
    "necrotic",
}
local specialCache = {}

local function specialQuest(questID, q)
    local cached = specialCache[questID]
    if cached ~= nil then return cached end
    local special = (SPECIAL_QUEST_IDS[questID]
        or (q and ((q.sort and SPECIAL_SORTS[q.sort]) or (q.cat and SPECIAL_SORTS[q.cat])))) and true or false
    if not special then
        local entry = questIndex and questIndex[questID]
        local name = entry and entry.names and entry.names.enUS
        if type(name) == "string" then
            name = string.lower(name)
            for _, pattern in ipairs(SPECIAL_NAMES) do
                if name:find(pattern) then special = true; break end
            end
        end
    end
    specialCache[questID] = special
    return special
end

local mergedQuests = {}
local function questInfo(questID)
    local merged = mergedQuests[questID]
    if merged ~= nil then return merged or nil end
    local qd = ns.QuestData and ns.QuestData()
    local q = qd and type(qd.quests) == "table" and qd.quests[questID] or nil
    local extra = ns.QuestLevels and ns.QuestLevels[questID]
    if extra then
        local copy = {}
        if q then for k, v in pairs(q) do copy[k] = v end end
        if not (tonumber(copy.lvl) and copy.lvl > 0) then copy.lvl, copy.min = extra[1], extra[2] end
        copy.side, copy.classMask = extra[3], extra[4]
        if not copy.sort or copy.sort == 0 then copy.sort = extra[5] end
        copy.cat = extra[5]
        copy.needDone, copy.needLog, copy.blockedBy = extra[6], extra[7], extra[8]
        q = copy
    end
    mergedQuests[questID] = q or false
    return q
end

local function requirementsOf(questID)
    local all = ns.QuestRequirements and ns.QuestRequirements()
    local r = all and all[questID]
    return type(r) == "table" and r or nil
end

local function maskHas(mask, b)
    if not (mask and mask > 0 and b and bit and bit.band) then return true end
    return bit.band(mask, b) ~= 0
end

local function questForMe(questID, me)
    local req = requirementsOf(questID)
    if req then
        if not maskHas(tonumber(req[1]), me.raceBit) then return false end
        if not maskHas(tonumber(req[2]), me.classBit) then return false end
    end
    local q = questInfo(questID)
    if not q then return true end
    if not req then
        if q.side == 1 and me.faction == "Horde" then return false end
        if q.side == 2 and me.faction == "Alliance" then return false end
        if q.classMask and q.classMask > 0 and me.classBit and bit and bit.band
            and bit.band(q.classMask, me.classBit) == 0 then return false end
    end
    if q.races and me.raceBit and bit and bit.band and bit.band(q.races, me.raceBit) == 0 then return false end
    return true
end

local function requirementMet(need, me)
    if type(need) == "number" then
        return questDone(need) or not questForMe(need, me)
    end
    if type(need) ~= "table" then return true end
    local anyForMe = false
    for _, id in ipairs(need) do
        if questDone(id) then return true end
        if questForMe(id, me) then anyForMe = true end
    end
    return not anyForMe
end

local function notBlocked(q, questID)
    local req = requirementsOf(questID)

    for _, list in ipairs({ (q and q.blockedBy) or false, (req and req[8]) or false }) do
        if type(list) == "table" then
            for _, id in ipairs(list) do
                if questDone(id) or questInLog(id) then return false end
            end
        end
    end
    return true
end

local function prerequisitesMet(q, me, questID)
    local req = requirementsOf(questID)
    if req then
        if type(req[5]) == "table" then
            for _, id in ipairs(req[5]) do
                if not requirementMet(id, me) then return false end
            end
        end
        if type(req[6]) == "table" and #req[6] > 0 and not requirementMet(req[6], me) then return false end
        if type(req[7]) == "table" and #req[7] > 0 then
            local any = false
            for _, id in ipairs(req[7]) do
                if questInLog(id) then any = true; break end
            end
            if not any then return false end
        end
    end
    if not q then return true end
    if type(q.needDone) == "table" then
        for _, need in ipairs(q.needDone) do
            if not requirementMet(need, me) then return false end
        end
    end
    if type(q.needLog) == "table" and #q.needLog > 0 then
        local any = false
        for _, id in ipairs(q.needLog) do
            if id > 0 and questInLog(id) then any = true; break end
            if id < 0 and (questInLog(-id) or questDone(-id)) then any = true; break end
        end
        if not any then return false end
    end
    return true
end

local CLOSED_QUEST_RANGES = {
    { 7782, 7782 }, { 7784, 7784 }, { 7787, 7787 },
    { 8041, 8113 }, { 8116, 8119 }, { 8141, 8148 }, { 8181, 8181 }, { 8183, 8183 }, { 8201, 8201 },
    { 8544, 8544 }, { 8559, 8562 }, { 8592, 8596 }, { 8602, 8603 }, { 8620, 8669 }, { 8689, 8712 },
    { 8729, 8730 }, { 8736, 8736 }, { 8745, 8745 }, { 8747, 8766 }, { 8789, 8791 }, { 8802, 8802 },
    { 9023, 9023 }, { 9034, 9050 }, { 9054, 9093 }, { 9095, 9118 }, { 9120, 9120 }, { 9230, 9230 },
    { 9232, 9232 }, { 9234, 9246 }, { 9257, 9257 }, { 9269, 9271 },
}

local function questAllowed(questID)
    if type(questID) ~= "number" or questID <= 0 then return false end
    local D = _G.BayzUI_Data
    if type(D) == "table" and type(D.Verdict) == "function" then
        local ok, verdict = pcall(D.Verdict, "quest", questID)
        if ok and verdict == "excluded" then
            if type(D.CanShow) == "function" then
                local okShow, show = pcall(D.CanShow, "quest", questID)
                if okShow and show == true then return true end
            end
            return false
        end
        return true
    end
    for i = 1, #CLOSED_QUEST_RANGES do
        local r = CLOSED_QUEST_RANGES[i]
        if questID >= r[1] and questID <= r[2] then return false end
    end
    return true
end
QuestLogPins.isQuestAllowed = questAllowed

local function takeable(questID, me)
    if questDone(questID) or questInLog(questID) then return nil end
    if not questAllowed(questID) then return nil end
    local q = questInfo(questID)
    if specialQuest(questID, q) then return nil end
    if not questForMe(questID, me) then return nil end
    if not q and not notBlocked(nil, questID) then return nil end
    if not QuestLogPins.soldForClass(questID, me) then return nil end
    if q then
        local skill = PROFESSION_SORTS[q.sort or 0] or PROFESSION_SORTS[q.cat or 0]
        if skill and me.skills and not me.skills[skill] then return nil end
        local req = requirementsOf(questID)
        local reqSkill = req and tonumber(req[3]) or 0
        if reqSkill > 0 and me.skills then
            local have = me.skills[reqSkill]
            if not have then return nil end
            local need = tonumber(req[4]) or 0

            if (type(have) == "number" and need > have) or (have == true and need > 1) then
                local copy = {}
                for k, v in pairs(q) do copy[k] = v end
                copy.needRank = need
                q = copy
            end
        end
        local class = CLASS_SORTS[q.sort or 0]
        if class and class ~= me.class then return nil end
        if (q.min or 0) > me.level + LEVEL_AHEAD then return nil end
        if not notBlocked(q, questID) then return nil end
    end

    local needPrev = not prerequisitesMet(q, me, questID)
    local prev = prevQuest[questID]
    if prev and not questDone(prev) then needPrev = true end
    if needPrev then
        local copy = {}
        for k, v in pairs(q or {}) do copy[k] = v end
        copy.needPrev = true
        return QuestLogPins.withItemLevel(questID, copy)
    end
    return QuestLogPins.withItemLevel(questID, q or {})
end

local knownSkills
local function readProfessions()
    if not (type(GetProfessions) == "function" and type(GetProfessionInfo) == "function") then return knownSkills end
    local results = { pcall(GetProfessions) }
    if not results[1] then return knownSkills end
    local fresh = {}
    for i = 2, 7 do
        local index = results[i]
        if type(index) == "number" and not isSecret(index) then
            local okInfo, _, _, rank, _, _, _, skillLine = pcall(GetProfessionInfo, index)
            if okInfo and type(skillLine) == "number" and not isSecret(skillLine) then
                if type(rank) == "number" and not isSecret(rank) then
                    fresh[skillLine] = rank
                else
                    local before = knownSkills and knownSkills[skillLine]
                    fresh[skillLine] = type(before) == "number" and before or true
                end
            end
        end
    end
    knownSkills = fresh
    return knownSkills
end

do
    local skillWatcher = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "TRADE_SKILL_LIST_UPDATE" }) do
        pcall(skillWatcher.RegisterEvent, skillWatcher, event)
    end
    skillWatcher:SetScript("OnEvent", function() pcall(readProfessions) end)
end

local function playerInfo()
    local level = (UnitLevel and UnitLevel("player")) or 1
    local _, class, classID = UnitClass("player")
    local raceID = select(3, UnitRace("player"))
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local okSkills, skills = pcall(readProfessions)
    if not okSkills then skills = knownSkills end
    return { level = tonumber(level) or 1, class = class, faction = faction, skills = skills,
        raceID = (type(raceID) == "number" and not isSecret(raceID)) and raceID or nil,
        classID = (type(classID) == "number" and not isSecret(classID)) and classID or nil,
        classBit = (type(classID) == "number" and classID >= 1 and classID <= 31) and 2 ^ (classID - 1) or nil,
        raceBit = (type(raceID) == "number" and raceID >= 1 and raceID <= 31) and 2 ^ (raceID - 1) or nil }
end

function QuestLogPins.npcQuestLines(npcId, me, nowOnly, kind, uncapped)
    buildNpcQuests()
    me = me or playerInfo()
    local isNpc = kind ~= "object"
    kind = isNpc and "npc" or "object"
    local found = {}

    local takes = {}
    if isNpc then
        for questID in pairs(npcTakes[npcId] or {}) do takes[questID] = true end
    end
    local sources = ns.QuestSources
    if sources and sources.turnInEntries then
        for _, quest in ipairs(QuestLogPins.collectQuests()) do
            if quest.complete and not takes[quest.id] then
                local ok, entries = pcall(sources.turnInEntries, quest.id)
                for _, e in ipairs(ok and type(entries) == "table" and entries or {}) do
                    if e.kind == kind and e.id == npcId then takes[quest.id] = true break end
                end
            end
        end
    end
    for questID in pairs(takes) do
        if questInLog(questID) and QuestLogPins.isQuestComplete(questID) then
            found[#found + 1] = { order = 0, level = 0, text = "? " .. questName(questID) .. " |cff8fd19e(" .. ns:L("NPC_TT_TURNIN") .. ")|r",
                r = 0.25, g = 1, b = 0.35 }
        end
    end

    local floorLevel = QuestLogPins.trivialFloor and QuestLogPins.trivialFloor(me.level) or (me.level - 5)
    local sameName = {}
    local gives = ((isNpc and npcGives or objGives) or {})[npcId]
    for questID in pairs(gives or {}) do
        local q = takeable(questID, me)
        local level = q and tonumber(q.lvl) or 0
        if q and (level <= 0 or level > floorLevel)
            and not (nowOnly and not (q.needPrev or q.needRank or (QuestLogPins.takeNow and QuestLogPins.takeNow(q, me, floorLevel)))) then
            local name = questName(questID)

            local tooHigh = (q.min or 0) > me.level or q.needPrev == true or q.needRank ~= nil
            local known = level > 0
            local prefix = known and ("[" .. level .. "] ") or ""
            local again = repeatDone(questID)

            if questConditional(questID, isNpc and npcId or nil, me) then
                name = ns:L("NPC_TT_CONDITION") .. " " .. name
            end
            if q.needPrev then name = ns:L("NPC_TT_PREREQ") .. " " .. name end

            if isNpc and offeredByTalk(npcId, questID) then name = TALK_ICON .. name end
            local text = (again and "? " or "! ") .. prefix .. name
            if (q.min or 0) > me.level then text = text .. " (" .. string.format(ns:L("NPC_TT_FROM_LEVEL"), q.min) .. ")" end
            if q.needRank then text = text .. " (" .. string.format(ns:L("NPC_TT_FROM_SKILL"), q.needRank) .. ")" end
            local sold = isNpc and QuestLogPins.soldNote(npcId, questID)
            if sold then text = text .. " |cff8fd19e(" .. sold .. ")|r" end
            if not sameName[text] then
                sameName[text] = true

                local r = tooHigh and 0.6 or known and 1 or 0.85
                local g = tooHigh and 0.6 or known and 0.82 or 0.78
                local b = tooHigh and 0.6 or known and 0 or 0.5
                if again and not tooHigh then r, g, b = 0.35, 0.7, 1 end
                found[#found + 1] = { order = tooHigh and 3 or known and 1 or 2, level = level, text = text,
                    r = r, g = g, b = b, qid = questID, next = tonumber(q.next), prev = prevQuest and prevQuest[questID] }
            end
        end
    end
    QuestLogPins.sortQuestLines(found)
    if uncapped then return found end
    return QuestLogPins.capQuestLines(found)
end

function QuestLogPins.pruneQuestLines(blocks)
    local listed = {}
    for _, lines in ipairs(blocks) do
        for _, l in ipairs(lines) do
            if l.qid then listed[l.qid] = true end
        end
    end
    local later = {}
    for _, lines in ipairs(blocks) do
        for _, l in ipairs(lines) do
            if l.qid then
                if l.next and listed[l.next] then later[l.next] = true end
                if l.prev and listed[l.prev] then later[l.qid] = true end
            end
        end
    end
    local seen = {}
    for i, lines in ipairs(blocks) do
        local kept = {}
        for _, l in ipairs(lines) do
            if not l.qid then
                kept[#kept + 1] = l
            elseif not seen[l.qid] and not later[l.qid] then
                seen[l.qid] = true
                kept[#kept + 1] = l
            end
        end
        blocks[i] = kept
    end
    return blocks
end

function QuestLogPins.sortQuestLines(lines)
    table.sort(lines, function(a, b)
        if (a.order or 9) ~= (b.order or 9) then return (a.order or 9) < (b.order or 9) end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
        return a.text < b.text
    end)
    return lines
end

function QuestLogPins.mergeQuestLines(lists)
    local merged, seen = {}, {}
    for _, lines in ipairs(lists) do
        for _, l in ipairs(lines) do
            if not seen[l.text] then
                seen[l.text] = true
                merged[#merged + 1] = l
            end
        end
    end
    return QuestLogPins.sortQuestLines(merged)
end

function QuestLogPins.capQuestLines(lines)
    if #lines > MAX_NPC_LINES then
        local more = #lines - (MAX_NPC_LINES - 1)
        for i = #lines, MAX_NPC_LINES, -1 do lines[i] = nil end
        lines[#lines + 1] = { text = string.format(ns:L("NPC_TT_MORE"), more), r = 0.6, g = 0.6, b = 0.6 }
    end
    return lines
end

function QuestLogPins.availableNowAt(npcId)
    buildNpcQuests()
    local me = playerInfo()
    local floorLevel = QuestLogPins.trivialFloor and QuestLogPins.trivialFloor(me.level) or (me.level - 5)
    local out = {}
    for questID in pairs((npcGives or {})[npcId] or {}) do
        local q = takeable(questID, me)
        local level = q and tonumber(q.lvl) or 0
        if q and (level <= 0 or level > floorLevel)
            and not ((q.min or 0) > me.level or q.needPrev or q.needRank)
            and not QuestLogPins.soldItem(npcId, questID) then
            out[#out + 1] = questID
        end
    end
    return out
end
do
    local devHook = CreateFrame("Frame")
    pcall(devHook.RegisterEvent, devHook, "PLAYER_LOGIN")
    devHook:SetScript("OnEvent", function()
        local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
        local ok, on = false, false
        if type(loaded) == "function" then ok, on = pcall(loaded, "BayzUI-DataDumper") end
        if ok and on then
            _G.BayzUI_QuestDev = {
                AvailableAt = function(npcId) return QuestLogPins.availableNowAt(npcId) end,

                AllGivers = function()
                    buildNpcQuests()
                    local out = {}
                    for npcId in pairs(npcGives or {}) do out[#out + 1] = npcId end
                    return out
                end,
            }
        end
    end)
end

local ICON_GIVER = "Interface\\GossipFrame\\AvailableQuestIcon"
local giverPins = {}
local giverSpotsByMap = {}

function QuestLogPins.resetNpcQuests()
    npcGives, npcTakes, prevQuest, objGives = nil, nil, nil, nil
    giverSpotsByMap = {}
    nearby.names = nil
    nearby.gridByCont = nil
    nearby.gridGivesRef = nil
    nearby.gridObjRef = nil
    nearby.npcGridByCont = nil
    nearby.npcGridGivesRef = nil
    nearby.npcGridTakesRef = nil
end

function QuestLogPins.resetGiverSpots()
    giverSpotsByMap = {}
    nearby.names = nil
    nearby.gridByCont = nil
    nearby.npcGridByCont = nil
end

local function plainValue(v)
    if v == nil or isSecret(v) then return nil end
    return v
end

function QuestLogPins.noteOffered(npcId, offeredIDs, offeredTitles, partial, talkIDs)
    if not npcId then return end
    clearNotOfferedNotes()
    buildNpcQuests()
    local me = playerInfo()
    local changed = false

    local known = entryOf("npc", npcId)
    local spot = not known and playerSpot() or nil
    local function offeredState(questID)
        return (talkIDs and talkIDs[questID]) and 2 or 1
    end
    for questID in pairs(offeredIDs) do
        if type(questID) == "number" and noteOwnOffer(npcId, questID, offeredState(questID), me, spot) then changed = true end
    end

    for questID in pairs(npcGives and npcGives[npcId] or {}) do
        if not offeredIDs[questID] and offeredTitles[questName(questID)] and not QuestLogPins.soldItem(npcId, questID) then
            if noteOwnOffer(npcId, questID, offeredState(questID), me, spot) then changed = true end
        end
    end
    if changed then QuestLogPins.resetNpcQuests() end
    if changed and ns.RefreshQuestLogPins then pcall(ns.RefreshQuestLogPins) end
end

local function unitNpcId(unit)
    local okGuid, guid = pcall(UnitGUID, unit)
    if not okGuid or isSecret(guid) then return nil, true end
    if guid == nil then return nil, nil end
    local key = guidToStarter(guid)
    local id = key and tonumber(key:match("^npc:(%d+)$"))
    if id then return id, false end
    return nil, true
end

local function talkingNpcId(event)
    local first, second = "questnpc", "npc"
    if event == "GOSSIP_SHOW" or event == "QUEST_GREETING" then first, second = "npc", "questnpc" end
    local id, other = unitNpcId(first)
    if other == nil then id, other = unitNpcId(second) end
    return id, other or false
end

if ns.Share and type(ns.Share.RegisterKind) == "function" then
    ns.Share.RegisterKind(OFFER_KIND, {
        budgetOwn = true,
        own = function(pause)
            clearNotOfferedNotes()
            local out = {}
            for key, row in pairs(offerStore() or {}) do
                local own = type(row) == "table" and row.own
                local npcId, questID = tostring(key):match("^(%d+):(%d+)$")
                if npcId and type(own) == "table" and OFFER_STATES[own[1]] then
                    local body = string.format("%d,%d,%d,%d,%d,%d", tonumber(npcId), tonumber(questID), own[1],
                        tonumber(own[2]) or 0, tonumber(own[3]) or 0, tonumber(own[4]) or 0)
                    local sp = row.ownSpot == true and row.spot
                    if type(sp) == "table" and tonumber(sp[1]) and tonumber(sp[2]) and tonumber(sp[3]) then
                        body = body .. string.format(",%d,%.1f,%.1f", sp[1], sp[2], sp[3])
                    end
                    out[#out + 1] = body
                end
                if pause then pause() end
            end
            return out
        end,
        receive = function(body, hash)
            local npcId, questID, state, level, rest = body:match("^(%d+),(%d+),([012]),(%d+),?(.*)$")
            if state == "0" then return false end
            npcId, questID, state, level = tonumber(npcId), tonumber(questID), tonumber(state), tonumber(level)
            if not (npcId and questID and state and level) or npcId < 1 or npcId > 10000000
                or questID < 1 or questID > 1000000 or level > 200 then return false end
            local raceID, classID, cont, x, y = (rest or ""):match("^(%d+),(%d+),?(%-?%d*),?(%-?[%d%.]*),?(%-?[%d%.]*)$")
            raceID, classID = tonumber(raceID) or 0, tonumber(classID) or 0
            if raceID > 100 or classID > 100 then return false end
            cont, x, y = tonumber(cont), tonumber(x), tonumber(y)
            local spot = (cont and x and y and cont >= 0 and cont < 10000 and math.abs(x) < 100000 and math.abs(y) < 100000)
                and { cont, x, y, 0 } or nil
            local store = offerStore()
            if not store then return false end
            local key = npcId .. ":" .. questID
            local row = type(store[key]) == "table" and store[key] or {}
            store[key] = row
            row.peers = type(row.peers) == "table" and row.peers or {}
            local h = tostring(hash or "?")
            if row.peers[h] == nil then
                local n = 0
                for _ in pairs(row.peers) do n = n + 1 end
                if n >= MAX_OFFER_PEERS then return false end
            elseif type(row.peers[h]) == "table" and row.peers[h][1] == state then
                return false
            end
            row.peers[h] = { state, raceID, classID }
            if spot and type(row.spot) ~= "table" then row.spot = spot end
            return true
        end,

        used = function()
            buildNpcQuests()
            return offerUsed
        end,
    })
end

local GOSSIP_TALK_ICON = 132053
local function hasTalkOption(gossip)
    if type(gossip.GetOptions) ~= "function" then return true end
    local okOpts, options = pcall(gossip.GetOptions)
    if not okOpts or type(options) ~= "table" then return true end
    for _, option in ipairs(options) do
        if type(option) == "table" then
            local icon = plainValue(option.icon)
            if icon == nil or icon == GOSSIP_TALK_ICON
                or (type(icon) == "string" and icon:lower():find("gossipgossipicon", 1, true)) then
                return true
            end
        end
    end
    return false
end

local offerEvents = CreateFrame("Frame")
local listSeenAt, listNpc = -100, nil

local listIDs, listTitles = {}, {}
local closedAt = -100
local endedAt = -100

local handOffAt = nil
local TALK_WINDOWS = { GOSSIP_SHOW = true, QUEST_GREETING = true, QUEST_DETAIL = true,
    QUEST_PROGRESS = true, QUEST_COMPLETE = true }

local function newTalk(npcId)
    if listNpc ~= npcId or GetTime() - listSeenAt > 60 then return true end

    return closedAt > listSeenAt and GetTime() - closedAt > 1
end

offerEvents:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "GOSSIP_CLOSED" then
        closedAt = GetTime()

        if arg1 ~= true then endedAt = closedAt; handOffAt = nil else handOffAt = closedAt end
        return
    elseif event == "QUEST_FINISHED" then
        endedAt = GetTime()
        handOffAt = nil
        return
    end
    if handOffAt then
        local since = GetTime() - handOffAt
        if since > 1 then

            if handOffAt > endedAt then endedAt = handOffAt end
            handOffAt = nil
        elseif TALK_WINDOWS[event] then
            handOffAt = nil
        end
    end
    local ok = pcall(function()
        local npcId, other = talkingNpcId(event)

        if not npcId then
            local now = GetTime()
            if other or event == "GOSSIP_SHOW" or not listNpc or now - listSeenAt >= 60
                or (endedAt > listSeenAt and now - endedAt > 1) then
                listNpc = nil
                return
            end
            npcId = listNpc
        elseif npcId ~= listNpc then

            listNpc = nil
        end
        local ids, titles = {}, {}
        local partial, talk = false, nil
        if event == "GOSSIP_SHOW" then
            local gossip = C_GossipInfo
            if type(gossip) ~= "table" or type(gossip.GetAvailableQuests) ~= "function" then return end
            local first = newTalk(npcId)
            listSeenAt, listNpc = GetTime(), npcId
            partial = hasTalkOption(gossip)
            for _, info in ipairs(gossip.GetAvailableQuests() or {}) do
                local id = type(info) == "table" and plainValue(info.questID)
                if type(id) == "number" then ids[id] = true end
                local title = type(info) == "table" and plainValue(info.title)
                if type(title) == "string" then titles[title] = true end
            end
            if first then
                listIDs, listTitles = ids, titles
            else

                partial = true
                for id in pairs(ids) do
                    if not listIDs[id] then
                        talk = talk or {}
                        talk[id] = true
                    end
                end
            end
        elseif event == "QUEST_GREETING" then
            if type(GetNumAvailableQuests) ~= "function" or type(GetAvailableTitle) ~= "function" then return end
            if newTalk(npcId) then listIDs, listTitles = ids, titles end
            listSeenAt, listNpc = GetTime(), npcId
            for i = 1, (plainValue(GetNumAvailableQuests()) or 0) do
                local title = plainValue(GetAvailableTitle(i))
                if type(title) == "string" then titles[title] = true end
            end
        elseif event == "QUEST_ACCEPTED" then

            if not (listNpc == npcId and GetTime() - listSeenAt < 60) then return end
            local id = plainValue(arg2) or plainValue(arg1)
            if type(arg2) ~= "number" then id = plainValue(arg1) end
            if type(id) ~= "number" or id <= 0 then return end
            partial = true
            ids[id] = true
            local title = questName(id)
            if not listIDs[id] and not (type(title) == "string" and listTitles[title]) then
                talk = { [id] = true }
            end
        elseif event == "QUEST_DETAIL" then

            partial = listNpc == npcId and GetTime() - listSeenAt < 60
            local id = type(GetQuestID) == "function" and plainValue(GetQuestID())
            if type(id) ~= "number" or id <= 0 then return end
            ids[id] = true

            local title = type(GetTitleText) == "function" and plainValue(GetTitleText())
            if partial and not listIDs[id] and not (type(title) == "string" and listTitles[title]) then
                talk = { [id] = true }
            end
        elseif event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE" then

            if listNpc == npcId and GetTime() - listSeenAt < 60 then return end
        end
        QuestLogPins.noteOffered(npcId, ids, titles, partial, talk)
    end)
    if not ok then return end
end)
for _, event in ipairs({ "GOSSIP_SHOW", "GOSSIP_CLOSED", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_ACCEPTED",
    "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED" }) do
    pcall(offerEvents.RegisterEvent, offerEvents, event)
end

local function giverSpotsFor(mapID, project)
    local cached = giverSpotsByMap[mapID]
    if cached then return cached end
    cached = {}
    for _, kind in ipairs({ "npc", "object" }) do
        for id in pairs((kind == "npc" and npcGives or objGives) or {}) do
            local spawns = partnerSpawns(kind, id) or {}
            if kind == "object" and #spawns > MAX_OBJECT_GIVER_SPOTS then spawns = {} end
            for _, sp in ipairs(spawns) do
                local mapID2, mx, my = project(sp, mapID)
                if mx and my and mapID2 == mapID then
                    cached[#cached + 1] = { kind = kind, id = id, sp = sp, mx = mx, my = my }
                end
            end
        end
    end
    giverSpotsByMap[mapID] = cached
    return cached
end

local function trivialBelow(level)
    if type(UnitQuestTrivialLevelRange) == "function" then
        local ok, range = pcall(UnitQuestTrivialLevelRange, "player")
        if ok and type(range) == "number" and not isSecret(range) and range > 0 then return level - range end
    end
    return level - 5
end
QuestLogPins.trivialFloor = trivialBelow

local STATE_RANK = { now = 3, ["repeat"] = 2.5, unknown = 2, soon = 1 }

local function takeNow(q, me, floorLevel)
    if q and (q.needPrev or q.needRank) then return false end
    local lvl = q and tonumber(q.lvl)
    return lvl and lvl > 0 and q.min and lvl > floorLevel and q.min <= me.level or false
end
QuestLogPins.takeNow = takeNow

local function giverState(kind, id, me)
    local floorLevel = trivialBelow(me.level)
    local state
    local npcId = kind == "npc" and id or nil
    for questID in pairs(((npcId and npcGives or objGives) or {})[id] or {}) do
        local q = takeable(questID, me)
        if takeNow(q, me, floorLevel) and questConditional(questID, npcId, me) then

            if not state then state = "soon" end
        elseif takeNow(q, me, floorLevel) then
            if not repeatDone(questID) then return "now" end
            state = "repeat"
        elseif q and (q.needPrev or q.needRank) and not state then

            local lvl = tonumber(q.lvl)
            if lvl and lvl > floorLevel then state = "soon" end
        end
    end
    return state
end

local function obtainGiverPin(index)
    local pin = giverPins[index]
    if pin then return pin end
    pin = CreateFrame("Button", nil, QuestLogPins.canvas())
    if ns.GamePad and ns.GamePad.MapMark then ns.GamePad.MapMark(pin) end
    pin:EnableMouse(true)
    pin:RegisterForClicks("LeftButtonUp")
    setPropagateClicks(pin, false)
    pin:SetSize(15, 15)
    pin:SetFrameStrata("HIGH")
    local disc = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
    pin.rim = pin:CreateTexture(nil, "BACKGROUND", nil, 0)
    pin.rim:SetTexture(disc)
    pin.rim:SetPoint("CENTER")
    pin.rim:SetSize(16, 16)
    pin.back = pin:CreateTexture(nil, "BACKGROUND", nil, 1)
    pin.back:SetTexture(disc)
    pin.back:SetPoint("CENTER")
    pin.back:SetSize(14, 14)
    pin.back:SetVertexColor(0.08, 0.06, 0.04, 0.92)
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetPoint("CENTER")
    pin.icon:SetSize(12, 12)
    pin.icon:SetTexture(ICON_GIVER)
    pin:SetScript("OnEnter", function(self)
        local group = self.group
        if not group then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local me = playerInfo()
        local first = true

        local names, blocks, byName = {}, {}, {}
        for _, giver in ipairs(group.givers) do
            local name = partnerName(giver.kind, giver.id)
            local i = byName[name]
            if not i then
                i = #names + 1
                byName[name], names[i], blocks[i] = i, name, {}
            end
            blocks[i][#blocks[i] + 1] = QuestLogPins.npcQuestLines(giver.id, me, true, giver.kind, true)
        end
        for i, lists in ipairs(blocks) do blocks[i] = QuestLogPins.mergeQuestLines(lists) end
        QuestLogPins.pruneQuestLines(blocks)
        for i, name in ipairs(names) do
            local lines = QuestLogPins.capQuestLines(blocks[i])
            if #lines > 0 then
                if first then GameTooltip:SetText(name, unpack(Theme.accent)) else GameTooltip:AddLine(name, unpack(Theme.accent)) end
                first = false
                for _, l in ipairs(lines) do GameTooltip:AddLine(l.text, l.r, l.g, l.b) end
            end
        end
        if first then GameTooltip:SetText("BayzUI - Quest", unpack(Theme.accent)) end
        GameTooltip:AddLine(ns:L("questGiverHint"), Theme.muted[1], Theme.muted[2], Theme.muted[3], true)
        GameTooltip:AddDoubleLine(" ", "BayzUI - Quest", 0, 0, 0, 0.5, 0.5, 0.5)
        GameTooltip:Show()
        if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
    end)
    pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pin:HookScript("OnEnter", raisePin)
    pin:HookScript("OnLeave", lowerPin)
    pin:SetScript("OnClick", function(self)
        local sp = self.group and self.group.spawn
        if clearPinWaypoint(sp) then return end
        if sp then
            local giver = self.group.givers and self.group.givers[1]
            local name = giver and partnerName(giver.kind, giver.id) or ""
            pointAtPin(sp, name)
            rememberPinWaypoint(sp)
        end
    end)
    ns.PassMapRightClicks(pin)
    giverPins[index] = pin
    return pin
end

function QuestLogPins.hideGivers()
    for _, pin in ipairs(giverPins) do pin:Hide() end
end

function QuestLogPins.refreshGivers(mapID, project, canvasFrame, cw, ch, cScale)
    QuestLogPins.hideGivers()
    if not (ns.DB and ns.DB.questGiverPins ~= false) then return end
    buildNpcQuests()
    local me = playerInfo()
    local states = {}
    local groups = {}
    for _, spot in ipairs(giverSpotsFor(mapID, project)) do
        local key = spot.kind .. ":" .. spot.id
        local state = states[key]
        if state == nil then
            state = giverState(spot.kind, spot.id, me) or false
            states[key] = state
        end
        if state then
            local px, py = spot.mx * cw, spot.my * ch
            local group
            for _, g in ipairs(groups) do
                if math.abs(g.px - px) * cScale < MERGE_PIXELS and math.abs(g.py - py) * cScale < MERGE_PIXELS then
                    group = g
                    break
                end
            end
            if not group then
                group = { px = px, py = py, cw = cw, ch = ch, spawn = spot.sp, givers = {}, seen = {} }
                groups[#groups + 1] = group
            end
            if not group.seen[key] then
                group.seen[key] = true
                group.givers[#group.givers + 1] = { kind = spot.kind, id = spot.id }
            end
            if not group.state or STATE_RANK[state] > STATE_RANK[group.state] then group.state = state end
        end
    end
    for index, group in ipairs(groups) do
        local pin = obtainGiverPin(index)
        local now, unknown = group.state == "now", group.state == "unknown"
        local again = group.state == "repeat"
        pin:SetParent(canvasFrame)
        pin:SetFrameLevel((canvasFrame:GetFrameLevel() or 10) + (now and 180 or again and 178 or unknown and 175 or 170))
        pin.group = group
        if again then

            pin.icon:SetTexture(ICON_READY)
            pin.icon:SetDesaturated(true)
            pin.icon:SetVertexColor(0.35, 0.7, 1)
            pin.icon:SetAlpha(1)
            pin.rim:SetVertexColor(0.35, 0.65, 1, 0.95)
        else

            pin.icon:SetTexture(ICON_GIVER)
            pin.icon:SetVertexColor(1, 1, 1)
            pin.icon:SetDesaturated(not (now or unknown))
            pin.icon:SetAlpha(now and 1 or unknown and 0.55 or 0.75)
            pin.rim:SetVertexColor(now and 0.95 or 0.6, now and 0.85 or 0.6, now and 0.45 or 0.6, now and 0.95 or 0.6)
        end
        QuestLogPins.anchorPin(pin, canvasFrame, cw, ch, cScale)
        pin:Show()
    end
end

function QuestLogPins.rescaleGivers(canvasFrame, cw, ch, cScale)
    local any = false
    for _, pin in ipairs(giverPins) do
        if pin:IsShown() and pin.group then
            QuestLogPins.anchorPin(pin, canvasFrame, cw, ch, cScale)
            any = true
        end
    end
    return any
end

local function npcTooltipOn()
    return ns.DB and ns.DB.npcQuestTooltip ~= false and ns.HasMapFinder()
end

local function npcIdOf(guid)
    if type(guid) ~= "string" or isSecret(guid) then return nil end
    local unitType, _, _, _, _, id = strsplit("-", guid)
    if unitType ~= "Creature" and unitType ~= "Vehicle" then return nil end
    return tonumber(id)
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
    and Enum.TooltipDataType.Unit then
    pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Unit, function(tooltip, data)
        if tooltip ~= GameTooltip or not npcTooltipOn() or not bzTipsOn() or type(data) ~= "table" then return end
        pcall(function()
            local id = npcIdOf(data.guid)
            if not id then return end
            local lines = QuestLogPins.pruneQuestLines({ QuestLogPins.npcQuestLines(id) })[1]
            if #lines == 0 then return end
            for _, l in ipairs(lines) do tooltip:AddLine(l.text, l.r, l.g, l.b) end
            tooltip:AddDoubleLine(" ", "BayzUI - Quest", 0, 0, 0, 0.5, 0.5, 0.5)
        end)
    end)
end

local addingToMinimap = false
local function minimapQuests(tooltip)
    local me = playerInfo()
    local byName = nearbyByName()
    local blocks = {}
    local seen = {}
    for i = 1, tooltip:NumLines() do
        local fs = _G[tooltip:GetName() .. "TextLeft" .. i]
        local text = fs and fs:GetText()
        if type(text) == "string" and not isSecret(text) then
            for part in text:gmatch("[^\n]+") do
                local key = lowerName(part)
                local ids = key and byName[key]
                if ids and not seen[key] then
                    seen[key] = true
                    local lists = {}
                    for id in pairs(ids) do lists[#lists + 1] = QuestLogPins.npcQuestLines(id, me, nil, nil, true) end
                    local lines = QuestLogPins.mergeQuestLines(lists)
                    if #lines > 0 then blocks[#blocks + 1] = { name = part, lines = lines } end
                end
            end
        end
    end
    if #blocks == 0 then return end
    local lists = {}
    for i, block in ipairs(blocks) do lists[i] = block.lines end
    QuestLogPins.pruneQuestLines(lists)
    local any = false
    for i, block in ipairs(blocks) do
        block.lines = QuestLogPins.capQuestLines(lists[i])
        if #block.lines > 0 then any = true end
    end
    if not any then return end
    for _, block in ipairs(blocks) do
        if #block.lines > 0 then
        tooltip:AddLine(" ")
        tooltip:AddLine(block.name, Theme.muted[1], Theme.muted[2], Theme.muted[3])
        for _, l in ipairs(block.lines) do tooltip:AddLine("  " .. l.text, l.r, l.g, l.b) end
        end
    end
    tooltip:AddDoubleLine(" ", "BayzUI - Quest", 0, 0, 0, 0.5, 0.5, 0.5)
    addingToMinimap = true
    tooltip:Show()
    addingToMinimap = false
end

if GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnShow", function(tooltip)
        if addingToMinimap or not npcTooltipOn() or not bzTipsOn() or not Minimap then return end
        if InCombatLockdown and InCombatLockdown() then return end
        local ok, owner = pcall(tooltip.GetOwner, tooltip)
        if not ok or owner ~= Minimap then return end
        buildNpcQuests()
        pcall(minimapQuests, tooltip)
    end)
end

local function logEntries()
    local list = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return list end
    local ok, count = pcall(C_QuestLog.GetNumQuestLogEntries)
    for index = 1, (ok and tonumber(count)) or 0 do
        local okInfo, info = pcall(C_QuestLog.GetInfo, index)
        if okInfo and type(info) == "table" then list[#list + 1] = { index = index, info = info } end
    end
    return list
end

local function headerCall(expand, index)
    local method = expand and "ExpandQuestHeader" or "CollapseQuestHeader"
    local fn = (C_QuestLog and C_QuestLog[method]) or _G[method]
    if type(fn) ~= "function" then return false end
    return pcall(fn, index)
end

local function anyCollapsed()
    for _, e in ipairs(logEntries()) do
        if e.info.isHeader and e.info.isCollapsed then return true end
    end
    return false
end

local function setAllHeaders(expand)
    local rows = logEntries()
    while #rows > 0 do
        local changed = false

        for i = #rows, 1, -1 do
            local e = rows[i]
            if e.info.isHeader and (e.info.isCollapsed == true) == expand then
                if headerCall(expand, e.index) then changed = true end
            end
        end
        if not (expand and changed) then return end
        local expanded = logEntries()
        if #expanded <= #rows then return end
        rows = expanded
    end
end

local function setAllWatched(watch)
    for _, e in ipairs(logEntries()) do
        local info = e.info
        local questID = info.questID
        if not info.isHeader and not info.isHidden and type(questID) == "number" and questID > 0 and not isSecret(questID) then
            if watch then
                if C_QuestLog.AddQuestWatch then pcall(C_QuestLog.AddQuestWatch, questID) end
            elseif C_QuestLog.RemoveQuestWatch then
                pcall(C_QuestLog.RemoveQuestWatch, questID)
            end
        end
    end
end

local function watchCounts()
    local watchedCount, unwatchedCount = 0, 0
    for _, e in ipairs(logEntries()) do
        local info = e.info
        local questID = info.questID
        if not info.isHeader and not info.isHidden and type(questID) == "number" and questID > 0 and not isSecret(questID) then
            local watched
            if C_QuestLog.GetQuestWatchType then
                local ok, kind = pcall(C_QuestLog.GetQuestWatchType, questID)
                watched = ok and kind ~= nil
            elseif type(IsQuestWatched) == "function" then
                local ok, v = pcall(IsQuestWatched, e.index)
                watched = ok and v and true or false
            end
            if watched then watchedCount = watchedCount + 1 else unwatchedCount = unwatchedCount + 1 end
        end
    end
    return watchedCount, unwatchedCount
end

local sessionWatchLimit
local function watchLimit()
    if sessionWatchLimit and sessionWatchLimit > 0 then return sessionWatchLimit end
    local c = Constants and Constants.QuestWatchConsts
    local max = c and tonumber(c.MAX_QUEST_WATCHES)
    return max and max > 0 and max or nil
end

local function canWatchMore()
    local watchedCount, unwatchedCount = watchCounts()
    if unwatchedCount == 0 then return false end
    local limit = watchLimit()
    return not (limit and watchedCount >= limit)
end

local function noteWatchLimit()
    local watchedCount, unwatchedCount = watchCounts()
    if unwatchedCount > 0 and watchedCount > (sessionWatchLimit or 0) then sessionWatchLimit = watchedCount end

    if ns.db then ns.db.questWatchLimit = nil end
end

local questLogBar
local function barButton(parent, width, onClick)
    local okTpl, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
    if not okTpl or not b then
        b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    end
    b:SetSize(width, 20)
    if b.SetMotionScriptsWhileDisabled then pcall(b.SetMotionScriptsWhileDisabled, b, true) end
    local fs = b.GetFontString and b:GetFontString() or nil
    if not fs then
        fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("CENTER")
    end
    b.text = fs
    b:SetScript("OnClick", onClick)

    b:HookScript("OnEnter", function(self)
        if not (GameTooltip and self.tipKey) then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText((self.GetText and self:GetText()) or (self.text and self.text:GetText()) or "", unpack(Theme.accent))
        GameTooltip:AddLine(ns:L(self.tipKey()), 1, 1, 1, true)
        GameTooltip:AddDoubleLine(" ", "BayzUI - Quest", 0, 0, 0, 0.5, 0.5, 0.5)
        GameTooltip:Show()
        if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
    end)
    b:HookScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    return b
end

local function refreshBar()
    if not questLogBar then return end
    local foldLabel = ns:L(anyCollapsed() and "QUESTLOG_EXPAND_ALL" or "QUESTLOG_COLLAPSE_ALL")
    local checkLabel = ns:L(canWatchMore() and "QUESTLOG_TRACK_ALL" or "QUESTLOG_UNTRACK_ALL")
    if questLogBar.fold.SetText then pcall(questLogBar.fold.SetText, questLogBar.fold, foldLabel) end
    if questLogBar.fold.text then questLogBar.fold.text:SetText(foldLabel) end
    if questLogBar.check.SetText then pcall(questLogBar.check.SetText, questLogBar.check, checkLabel) end
    if questLogBar.check.text then questLogBar.check.text:SetText(checkLabel) end

    for _, b in ipairs({ questLogBar.fold, questLogBar.check }) do
        if GameTooltip and GameTooltip:IsOwned(b) then
            local onEnter = b:GetScript("OnEnter")
            if type(onEnter) == "function" then onEnter(b) end
        end
    end
end

local function createQuestLogBar()
    local list = _G.QuestMapFrame
    if questLogBar or not (list and WorldMapFrame) then return end

    local bar = CreateFrame("Frame", nil, WorldMapFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    bar:SetSize(180, 30)
    bar:SetPoint("BOTTOMRIGHT", WorldMapFrame, "TOPRIGHT", -4, 2)
    bar:SetFrameStrata(WorldMapFrame:GetFrameStrata())
    bar:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 50)
    if bar.SetBackdrop then
        bar:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        bar:SetBackdropColor(0.09, 0.07, 0.055, 0.94)
        bar:SetBackdropBorderColor(0.78, 0.65, 0.38, 0.96)
    end
    bar.fold = barButton(bar, 82, function()
        setAllHeaders(anyCollapsed())
        refreshBar()
    end)
    bar.fold:SetPoint("LEFT", bar, "LEFT", 6, 0)
    bar.fold.tipKey = function() return anyCollapsed() and "QUESTLOG_EXPAND_TIP" or "QUESTLOG_COLLAPSE_TIP" end

    bar.check = barButton(bar, 82, function()
        local more = canWatchMore()
        setAllWatched(more)
        local function after()
            if more then noteWatchLimit() end
            refreshBar()
        end
        if C_Timer then C_Timer.After(0.2, after) else after() end
    end)
    bar.check:SetPoint("LEFT", bar.fold, "RIGHT", 4, 0)
    bar.check.tipKey = function() return canWatchMore() and "QUESTLOG_TRACK_TIP" or "QUESTLOG_UNTRACK_TIP" end
    questLogBar = bar
    local function sync() bar:SetShown(list:IsShown()); refreshBar() end
    list:HookScript("OnShow", sync)
    list:HookScript("OnHide", sync)
    sync()
end

local barEvents = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED" }) do
    pcall(barEvents.RegisterEvent, barEvents, event)
end
barEvents:SetScript("OnEvent", function(_, event)
    if event == "QUEST_LOG_UPDATE" or event == "QUEST_WATCH_LIST_CHANGED" then
        if questLogBar and questLogBar:IsShown() then refreshBar() end
        return
    end
    pcall(createQuestLogBar)
end)

ns.RefreshQuestLogPins = QuestLogPins.refresh
ns.RescaleQuestLogPins = QuestLogPins.rescale

do
    local GRID_CELL = 300

    local function buildContGrid(pCont)
        local grid = {}
        local contPref = "{" .. tostring(pCont) .. ","
        local contPat = "{" .. tostring(pCont) .. ",([^,]+),([^,]+),[^}]*}"
        local floor = math.floor

        local function addPoint(kind, id, x, y, questSet)
            local cx, cy = floor(x / GRID_CELL), floor(y / GRID_CELL)
            local row = grid[cx]
            if not row then
                row = {}
                grid[cx] = row
            end
            local bucket = row[cy]
            if not bucket then
                bucket = {}
                row[cy] = bucket
            end
            bucket[#bucket + 1] = { kind, id, x, y, questSet }
        end

        local function indexKind(kind, map)
            if type(map) ~= "table" then return end
            for id, questSet in pairs(map) do
                local entry = entryOf(kind, id)
                if entry then
                    local spList = rawget(entry, "spawns")
                    if type(spList) == "table" then
                        if not (kind == "object" and #spList > MAX_OBJECT_GIVER_SPOTS) then
                            for i = 1, #spList do
                                local sp = spList[i]
                                if type(sp) == "table" and sp[1] == pCont
                                    and type(sp[2]) == "number" and type(sp[3]) == "number" then
                                    addPoint(kind, id, sp[2], sp[3], questSet)
                                end
                            end
                        end
                    else
                        local ps = entryPackedSpawns(entry)
                        if type(ps) == "string" and ps ~= "" and ps:find(contPref, 1, true) then
                            local coords, count, skip = {}, 0, false
                            for sx, sy in ps:gmatch(contPat) do
                                count = count + 1
                                if kind == "object" and count > MAX_OBJECT_GIVER_SPOTS then
                                    skip = true
                                    break
                                end
                                local nx, ny = tonumber(sx), tonumber(sy)
                                if nx and ny then
                                    coords[#coords + 1] = nx
                                    coords[#coords + 1] = ny
                                end
                            end
                            if not skip then
                                for i = 1, #coords, 2 do
                                    addPoint(kind, id, coords[i], coords[i + 1], questSet)
                                end
                            end
                        end
                    end
                else
                    local sp = (kind == "npc" and offerNpcSpots[id]) or giverRecordSpots[kind .. ":" .. id]
                    if validSpot(sp) and sp[1] == pCont then
                        addPoint(kind, id, sp[2], sp[3], questSet)
                    end
                end
            end
        end

        indexKind("npc", npcGives)
        indexKind("object", objGives)
        return grid
    end

    function QuestLogPins.GetNearbyAvailableQuests(radiusYards, maxResults, pCont, pWx, pWy, pMapID)
        radiusYards = tonumber(radiusYards) or 300
        maxResults = tonumber(maxResults) or 12
        if not (pCont and pWx and pWy) then
            pCont, pWx, pWy = playerWorld()
        end
        if not (pCont and pWx and pWy) then return {} end
        if not pMapID and C_Map and C_Map.GetBestMapForUnit then
            local okM, m = pcall(C_Map.GetBestMapForUnit, "player")
            if okM and type(m) == "number" and not isSecret(m) then pMapID = m end
        end
        if not npcGives then
            if (InCombatLockdown and InCombatLockdown()) or not ns.HasMapFinder() then return {} end
            buildNpcQuests()
        end
        if not (npcGives or objGives) then return {} end

        if nearby.gridGivesRef ~= npcGives or nearby.gridObjRef ~= objGives or not nearby.gridByCont then
            nearby.gridByCont = {}
            nearby.gridGivesRef = npcGives
            nearby.gridObjRef = objGives
        end
        local grid = nearby.gridByCont[pCont]
        if not grid then
            if InCombatLockdown and InCombatLockdown() then return {} end
            grid = buildContGrid(pCont)
            nearby.gridByCont[pCont] = grid
        end

        local limitSq = radiusYards * radiusYards
        local floor = math.floor
        local cx0, cx1 = floor((pWx - radiusYards) / GRID_CELL), floor((pWx + radiusYards) / GRID_CELL)
        local cy0, cy1 = floor((pWy - radiusYards) / GRID_CELL), floor((pWy + radiusYards) / GRID_CELL)
        local me, floorLevel
        local byQuest = {}

        for cx = cx0, cx1 do
            local row = grid[cx]
            if row then
                for cy = cy0, cy1 do
                    local bucket = row[cy]
                    if bucket then
                        for i = 1, #bucket do
                            local rec = bucket[i]
                            local gx, gy = rec[3], rec[4]
                            local dx, dy = gx - pWx, gy - pWy
                            local dSq = dx * dx + dy * dy
                            if dSq <= limitSq then
                                local kind, id, questSet = rec[1], rec[2], rec[5]
                                if not me then
                                    me = playerInfo()
                                    floorLevel = trivialBelow(me.level)
                                end
                                local giverName
                                for questID in pairs(questSet) do
                                    local prev = byQuest[questID]
                                    if not prev or dSq < prev.distSq then
                                        local q = takeable(questID, me)
                                        if q and takeNow(q, me, floorLevel)
                                            and not questConditional(questID, kind == "npc" and id or nil, me)
                                            and not repeatDone(questID) then
                                            giverName = giverName or partnerName(kind, id)
                                            byQuest[questID] = {
                                                kind = "available",
                                                questID = questID,
                                                title = questName(questID),
                                                level = tonumber(q.lvl) or 0,
                                                giverKind = kind,
                                                giverId = id,
                                                giverName = giverName,
                                                distSq = dSq,
                                                dist = math.sqrt(dSq),
                                                spawn = { pCont, gx, gy, 0 },
                                                mapID = pMapID,
                                            }
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        local out = {}
        for _, item in pairs(byQuest) do out[#out + 1] = item end
        table.sort(out, function(a, b)
            if a.distSq ~= b.distSq then return a.distSq < b.distSq end
            return a.questID < b.questID
        end)
        if #out > maxResults then
            for i = #out, maxResults + 1, -1 do out[i] = nil end
        end
        local project = ns.MapProjector and ns.MapProjector()
        for i = 1, #out do
            local item = out[i]
            item.distSq = nil
            if project and item.spawn then
                local m, mx, my = project(item.spawn, pMapID)
                if m and mx and my then
                    item.mapID, item.mx, item.my = m, mx, my
                end
            end
        end
        return out
    end
end
