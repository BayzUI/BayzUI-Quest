local _, ns = ...

local QuestSources = {}
ns.QuestSources = QuestSources

local type, ipairs, tonumber, pcall = type, ipairs, tonumber, pcall
local floor = math.floor

local function isSecret(v) return issecretvalue and issecretvalue(v) end

local function store(key)
    if not ns.DB then return nil end
    if type(ns.DB[key]) ~= "table" then ns.DB[key] = {} end
    return ns.DB[key]
end

local function playerSpot()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition and C_Map.GetWorldPosFromMapPos) then return nil end
    local okMap, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if not okMap or type(mapID) ~= "number" or isSecret(mapID) then return nil end
    local okPos, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not okPos or not pos then return nil end
    local okWorld, continent, world = pcall(C_Map.GetWorldPosFromMapPos, mapID, pos)
    if not okWorld or type(continent) ~= "number" or isSecret(continent) or type(world) ~= "table" then return nil end
    local x, y = world.x, world.y
    if type(x) ~= "number" or type(y) ~= "number" or isSecret(x) or isSecret(y) then return nil end
    return { continent, floor(x * 10 + 0.5) / 10, floor(y * 10 + 0.5) / 10 }
end

QuestSources.playerSpot = playerSpot

local function guidKey(guid)
    if type(guid) ~= "string" or isSecret(guid) then return nil end
    local unitType, _, _, _, _, id = strsplit("-", guid)
    id = tonumber(id)
    if not id then return nil end
    if unitType == "Creature" or unitType == "Vehicle" then return "npc:" .. id end
    if unitType == "GameObject" then return "object:" .. id end
    return nil
end

local function questPartnerKey()
    for _, unit in ipairs({ "questnpc", "npc" }) do
        local ok, guid = pcall(UnitGUID, unit)
        if ok then
            local key = guidKey(guid)
            if key then return key end
        end
    end
    return nil
end

local ownByKind, ownData, ownCount

local function hasSpawns(e)
    if type(e) ~= "table" then return false end
    local v4 = rawget(e, 4)
    if type(v4) == "number" then return v4 > 0 end
    if type(v4) == "string" then return v4 ~= "" end
    local ps = rawget(e, "packedSpawns")
    if type(ps) == "string" then return ps ~= "" end
    local sp = rawget(e, "spawns")
    return type(sp) == "table" and #sp > 0
end

local function ownEntry(kind, id)
    if kind ~= "npc" and kind ~= "object" then return nil end
    local entityIdx = ns.MapEntityIndex and ns.MapEntityIndex()
    if type(entityIdx) == "table" and type(entityIdx[kind]) == "table" then
        local e = entityIdx[kind][id]
        return hasSpawns(e) and e or nil
    end
    if not ownByKind then
        if not (ns.HasMapFinder and ns.HasMapFinder()) then return nil end
        ownByKind, ownData, ownCount = { npc = {}, object = {} }, ns.MapData(), 0
    end
    local n = #ownData
    if n > ownCount then
        for i = ownCount + 1, n do
            local e = ownData[i]
            local ek = type(e) == "table" and e.kind
            local bucket = (ek == "npc" or ek == "object") and ownByKind[ek]
            if bucket and e.id and not bucket[e.id] and hasSpawns(e) then
                bucket[e.id] = e
            end
        end
        ownCount = n
    end
    return ownByKind[kind][id]
end

local function entryFor(kind, id)
    if type(id) ~= "number" or id <= 0 then return nil end
    return ownEntry(kind, id)
end
QuestSources.entryFor = entryFor

local function nameOf(e)
    if not e or e.kind == "spot" then return nil end
    local name
    if ns.GetLocalizedEntityName then
        local ok, n = pcall(ns.GetLocalizedEntityName, e)
        if ok and type(n) == "string" and n ~= "" and not isSecret(n) then name = n end
    end
    if not name and e.names then name = e.names.enUS end

    if name == tostring(e.id) then name = nil end
    return name
end
QuestSources.nameOf = nameOf

local function builtInQuestData()
    local qd = (type(ns.QuestData) == "function" and ns.QuestData()) or _G.BayzUIMapFinderQuestData
    return type(qd) == "table" and qd or nil
end

local function isSpot(spot)
    return type(spot) == "table" and type(spot[1]) == "number" and type(spot[2]) == "number" and type(spot[3]) == "number"
end

local function turnInFrom(kind, id, spot)
    id = tonumber(id)
    local e = kind and id and entryFor(kind, id)
    if e then return { e } end
    if isSpot(spot) then
        return { { kind = kind or "npc", id = id, spawns = { spot }, learned = true } }
    end
    return nil
end

function QuestSources.altStore(key)
    local t = ns.DB and ns.DB[key]
    if type(t) ~= "table" then
        local share = ns.Share
        local ok, data = false, nil
        if share and type(share.Data) == "function" then ok, data = pcall(share.Data) end
        t = ok and type(data) == "table" and type(data.quest) == "table" and data.quest[key] or nil
    end
    return type(t) == "table" and t or nil
end

function QuestSources.altPartners(key, questID)
    local out = {}
    local store = QuestSources.altStore(key)
    local row = store and store[questID]
    if type(row) ~= "table" then return out end
    for partner, rec in pairs(row) do
        local kind, id
        if type(partner) == "string" then kind, id = partner:match("^(%a+):(%d+)$") end
        id = tonumber(id)
        if (kind == "npc" or kind == "object") and id and id > 0 then
            local spot = type(rec) == "table" and rec.spot or nil
            out[#out + 1] = { kind = kind, id = id, spot = isSpot(spot) and spot or nil }
        end
    end

    table.sort(out, function(a, b)
        if a.kind ~= b.kind then return a.kind < b.kind end
        return a.id < b.id
    end)
    return out
end

function QuestSources.turnInEntries(questID)
    local list, mainKey

    local learned = ns.DB and type(ns.DB.questEnders) == "table" and ns.DB.questEnders[questID]
    if type(learned) == "table" then
        local kind, id
        if type(learned.key) == "string" then kind, id = learned.key:match("^(%a+):(%d+)$") end
        list = turnInFrom(kind, id, learned.spot)
        if list and kind and tonumber(id) then mainKey = kind .. ":" .. tonumber(id) end
    end

    if not list then
        local qd = builtInQuestData()
        local row = qd and type(qd.turnIns) == "table" and qd.turnIns[questID]
        if type(row) == "table" then
            list = turnInFrom(row[1], row[2], row[3] and { row[3], row[4], row[5] })
            if list then mainKey = tostring(row[1]) .. ":" .. tostring(tonumber(row[2])) end
        end
    end

    for _, alt in ipairs(QuestSources.altPartners("questEndersAlt", questID)) do
        if alt.kind .. ":" .. alt.id ~= mainKey then
            local more = turnInFrom(alt.kind, alt.id, alt.spot)
            if more then
                list = list or {}
                list[#list + 1] = more[1]
            end
        end
    end
    return list
end

function QuestSources.eventEntries(questID, objIndex)
    local saved = ns.DB and type(ns.DB.questEventSpots) == "table" and ns.DB.questEventSpots[questID]
    local spot = type(saved) == "table" and saved[objIndex]

    if isSpot(spot) and not spot.shared then
        return { { kind = "spot", spawns = { spot }, learned = true } }
    end

    local shared = ns.DB and type(ns.DB.questEventShared) == "table" and ns.DB.questEventShared[questID]
    local list = type(shared) == "table" and shared[objIndex]
    if type(list) == "table" then
        local spawns = {}
        for _, s in ipairs(list) do
            if isSpot(s) then spawns[#spawns + 1] = s end
        end
        if #spawns > 0 then return { { kind = "spot", spawns = spawns, learned = true } } end
    end

    if isSpot(spot) then
        return { { kind = "spot", spawns = { spot }, learned = true } }
    end

    local qd = builtInQuestData()
    local row = qd and type(qd.eventSpots) == "table" and qd.eventSpots[questID]
    if type(row) == "table" and isSpot(row[objIndex]) then
        return { { kind = "spot", spawns = { row[objIndex] }, learned = true } }
    end
    return nil
end

local pendingTurnIn
local eventState = {}

local function onQuestComplete()
    local rawID = type(GetQuestID) == "function" and GetQuestID() or nil
    if rawID == nil or isSecret(rawID) then pendingTurnIn = nil return end
    local questID = tonumber(rawID)
    if not questID or questID <= 0 then pendingTurnIn = nil return end
    local key = questPartnerKey()

    if not key then pendingTurnIn = nil return end
    pendingTurnIn = { questID = questID, key = key, spot = playerSpot() }
end

local function onQuestTurnedIn(rawID)
    local pending = pendingTurnIn
    pendingTurnIn = nil
    if rawID == nil or isSecret(rawID) then return end
    local questID = tonumber(rawID)
    if not questID or not pending or pending.questID ~= questID then return end
    local enders = store("questEnders")
    if not enders then return end
    enders[questID] = { key = pending.key, spot = pending.spot }
end

local function collectLogQuests()
    local ids = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return ids end
    local ok, count = pcall(C_QuestLog.GetNumQuestLogEntries)
    for index = 1, (ok and tonumber(count)) or 0 do
        local okInfo, info = pcall(C_QuestLog.GetInfo, index)
        if okInfo and type(info) == "table" and not info.isHeader and type(info.questID) == "number"
            and not isSecret(info.questID) then
            ids[#ids + 1] = info.questID
        end
    end
    return ids
end

local function checkEventObjectives()
    if not (C_QuestLog and C_QuestLog.GetQuestObjectives) then return end
    local learned = false
    for _, questID in ipairs(collectLogQuests()) do
        local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, questID)
        if ok and type(objectives) == "table" then
            for index, o in ipairs(objectives) do
                if type(o) == "table" and not isSecret(o.type) and o.type == "event" and not isSecret(o.finished) then
                    local key = questID .. ":" .. index
                    local finished = o.finished == true
                    if eventState[key] == false and finished then
                        local spots = store("questEventSpots")
                        local spot = playerSpot()
                        if spots and spot then
                            spots[questID] = spots[questID] or {}
                            local current = spots[questID][index]
                            if not current or current.shared then
                                spots[questID][index] = spot
                                learned = true
                            end
                        end
                    end
                    eventState[key] = finished
                end
            end
        end
    end
    if learned and ns.QuestObjectivePins and ns.QuestObjectivePins.refreshAll then
        pcall(ns.QuestObjectivePins.refreshAll)
    end
end

local checkQueued = false
local events = CreateFrame("Frame")
for _, event in ipairs({ "QUEST_COMPLETE", "QUEST_TURNED_IN", "QUEST_FINISHED", "QUEST_LOG_UPDATE", "PLAYER_LOGIN" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "QUEST_COMPLETE" then
        pcall(onQuestComplete)
    elseif event == "QUEST_TURNED_IN" then
        pcall(onQuestTurnedIn, arg1)
    elseif event == "QUEST_FINISHED" then

        if pendingTurnIn and C_Timer and C_Timer.After then
            local p = pendingTurnIn
            C_Timer.After(2, function() if pendingTurnIn == p then pendingTurnIn = nil end end)
        end
    else
        if checkQueued or not (C_Timer and C_Timer.After) then return end
        checkQueued = true
        C_Timer.After(0.5, function()
            checkQueued = false
            pcall(checkEventObjectives)
        end)
    end
end)
