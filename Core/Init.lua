local ADDON_NAME, ns = ...
local type, pairs, ipairs, tonumber, tostring, pcall = type, pairs, ipairs, tonumber, tostring, pcall

ns.ADDON_NAME = ADDON_NAME or "BayzUI-Quest"
ns.VERSION = "1.0.0"

ns.Theme = {
    accent = { 0.478, 0.635, 0.969, 1.00 },
    text   = { 0.929, 0.957, 0.969, 1.00 },
    muted  = { 0.655, 0.725, 0.773, 1.00 },
    warn   = { 0.906, 0.486, 0.439, 1.00 },
}

ns.DEFAULTS = {
    lang = "Auto",

    enableMove = true,
    requireCtrl = false,
    enableScale = true,
    quickReset = true,
    clampToScreen = true,

    enableTracker = true,
    todayIcon = true,
    hideDefaultTracker = true,
    trackerTrackAll = true,
    trackerShowZone = true,
    trackerShowBg = true,
    trackerSortByDistance = false,
    trackerShowRadar = true,
    trackerRadarExpanded = true,
    trackerOpacity = 1.0,
    trackerLocked = false,
    npcQuestTooltip = true,
    trackerExpanded = true,
    trackerWidth = 270,
    trackerHeight = 360,
    trackerCollapsedZones = {},
    trackerCollapsedQuests = {},
    trackerHiddenQuests = {},
    trackerHiddenByChar = {},
    trackerWatchedQuests = {},

    questAutoAccept = false,
    questAutoComplete = false,
    questSkipRisky = true,
    questSkipItems = false,
    questPartyAnnounce = true,
    questMarkBest = true,

    questAutoShare = false,
    trackerPartyStatus = true,

    questLogPins = true,
    questLogPinsAll = false,
    questGiverPins = true,
    questVendorItems = true,
    questObjectivePins = true,
    questEngineRings = true,

    questDropSources = {},
    questStarters = {},
    questEnders = {},
    questEventSpots = {},
    questDropItems = {},
    questEventShared = {},
    questGivers = {},

    xpWindow = true,
    xpQuestTags = true,
    xpDingAlert = true,
    xpLevelSummary = true,
    xpChars = {},
    hcSoloAlert = true,
    hcDoneElites = {},
    bgTimerBar = true,

    questShareData = true,
    questShareChannel = true,
    questShareInbox = {},
}

local FRAME_MOVER_KEYS = {
    "lang", "enableMove", "requireCtrl", "enableScale", "quickReset", "clampToScreen",
    "enableTracker", "hideDefaultTracker", "trackerTrackAll", "trackerShowZone", "trackerShowBg",
    "trackerExpanded", "trackerWidth", "trackerHeight", "trackerPos", "trackerScale",
    "trackerCollapsedZones", "trackerCollapsedQuests", "trackerHiddenQuests", "trackerWatchedQuests",
    "questAutoAccept", "questAutoComplete", "questSkipRisky", "questSkipItems",
    "questPartyAnnounce", "questMarkBest",
}
local MAP_FINDER_KEYS = {
    "questLogPins", "questLogPinsAll", "questObjectivePins", "questEngineRings",
    "questDropSources", "questStarters",
}

local function copyValue(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = copyValue(v) end
    return out
end

-- First install only: accounts that already have saved settings keep theirs (db.firstLayout marks the new ones).
ns.FIRST_LAYOUT = {
    trackerWidth = 322, trackerHeight = 560,
    trackerPos = { point = "TOPRIGHT", relPoint = "TOPRIGHT", x = -146, y = -255 },
    xpPos = { 407, -342 },
}
function ns.FirstLayout(db, ...)
    if not db.firstLayout then return end
    for index = 1, select("#", ...) do
        local key = select(index, ...)
        db[key] = copyValue(ns.FIRST_LAYOUT[key])
    end
end

function ns:InitializeDatabase()
    if self.db and self.db == _G.BayzUI_QuestDB then
        return self.db
    end
    if type(_G.BayzUI_QuestDB) ~= "table" then
        _G.BayzUI_QuestDB = { firstLayout = 1 }
        ns.FirstLayout(_G.BayzUI_QuestDB, "trackerWidth", "trackerHeight", "trackerPos", "xpPos")
    end
    local savedDB = _G.BayzUI_QuestDB

    do
        local function validQuestId(k)
            local n = type(k) == "number" and k or (type(k) == "string" and tonumber(k)) or nil
            if n and n >= 1 and n <= 2147483647 and n % 1 == 0 then return n end
            return nil
        end
        local playerGuid = (type(UnitGUID) == "function" and UnitGUID("player")) or nil
        local legacy = type(savedDB.legacy) == "table" and savedDB.legacy or nil
        local specs = {
            { from = "starters",  to = "questStarters",          isText = true },
            { from = "collapsed", to = "trackerCollapsedQuests", isText = false },
            { from = "hidden",    to = "trackerHiddenQuests",    isText = false },
            { from = "watched",   to = "trackerWatchedQuests",   isText = false },
        }
        for _, spec in ipairs(specs) do
            local flat = {}
            local function absorb(tbl)
                if type(tbl) ~= "table" then return end
                for k, v in pairs(tbl) do
                    local qid = validQuestId(k)
                    if qid then
                        if spec.isText then
                            if type(v) == "string" and v ~= "" then flat[qid] = v end
                        elseif v then
                            flat[qid] = true
                        end
                    end
                end
            end
            if legacy and type(legacy[spec.from]) == "table" then
                absorb(legacy[spec.from])
            end
            local cur = savedDB[spec.to]
            if type(cur) == "table" then
                absorb(cur)
                for k, v in pairs(cur) do
                    if type(k) == "string" and k ~= playerGuid and type(v) == "table" then
                        absorb(v)
                    end
                end
                if playerGuid and type(cur[playerGuid]) == "table" then
                    absorb(cur[playerGuid])
                end
            end
            savedDB[spec.to] = flat
        end
        if savedDB.questSkipRisky == nil and type(savedDB.autoKinds) == "table" and type(savedDB.autoKinds.accept) == "table" then
            savedDB.questSkipRisky = not (savedDB.autoKinds.accept.repeatable == true and savedDB.autoKinds.accept.trivial == true)
        end
        savedDB.legacy = nil
        savedDB.dbVersion = nil
    end

    if self.Share and self.Share.AttachQuestDB then self.Share.AttachQuestDB(savedDB) end
    for key, value in pairs(self.DEFAULTS) do
        if savedDB[key] == nil then
            savedDB[key] = copyValue(value)
        end
    end
    self.db = savedDB
    self.DB = savedDB
    return savedDB
end

-- The quests hidden in the tracker, one list for each character. trackerHiddenQuests is the older list that all
-- characters shared: a character starts from a copy of it.
function ns:HiddenQuests()
    local savedDB = self:InitializeDatabase()
    if type(savedDB.trackerHiddenQuests) ~= "table" then savedDB.trackerHiddenQuests = {} end
    local guid = type(UnitGUID) == "function" and UnitGUID("player") or nil
    if (issecretvalue and issecretvalue(guid)) or type(guid) ~= "string" or guid == "" then
        return savedDB.trackerHiddenQuests
    end
    if type(savedDB.trackerHiddenByChar) ~= "table" then savedDB.trackerHiddenByChar = {} end
    local list = savedDB.trackerHiddenByChar[guid]
    if type(list) ~= "table" then
        list = copyValue(savedDB.trackerHiddenQuests)
        savedDB.trackerHiddenByChar[guid] = list
    end
    return list
end

function ns:ClearHiddenQuests()
    local list = self:HiddenQuests()
    for questID in pairs(list) do list[questID] = nil end
end

function ns:MigrateOldSettings()
    local savedDB = self:InitializeDatabase()
    if savedDB.migrationDone then return false end
    savedDB.migrationDone = true
    local copied = false
    local function take(source, keys)
        if type(source) ~= "table" then return end
        for _, key in ipairs(keys) do
            local value = source[key]
            if value ~= nil then
                savedDB[key] = copyValue(value)
                copied = true
            end
        end
    end
    take(_G.BayzUI_FrameMoverDB, FRAME_MOVER_KEYS)
    take(_G.BayzUI_MapFinderDB, MAP_FINDER_KEYS)

    if savedDB.lang == "auto" then savedDB.lang = "Auto" end
    return copied
end

function ns:PrintMsg(msg)
    if not msg or msg == "" then return end
    local prefix = "|cff7aa2f7[BayzUI-Quest]|r "
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(prefix .. tostring(msg))
    else
        print(prefix .. tostring(msg))
    end
end

function ns.IsGamePadUI()
    return ns.GamePad and ns.GamePad.IsActive() or false
end

ns.CombatQueue = {}

function ns:EnqueuePostCombatCallback(func, ...)
    self.CombatQueue[#self.CombatQueue + 1] = { func = func, args = { ... } }
end

function ns:FlushPostCombatCallbackQueue()
    if (InCombatLockdown and InCombatLockdown()) or #self.CombatQueue == 0 then return end
    local pending = self.CombatQueue
    self.CombatQueue = {}
    for index = 1, #pending do
        local item = pending[index]
        if item and item.func then
            local ok, err = pcall(item.func, unpack(item.args))
            if not ok and type(geterrorhandler) == "function" then
                geterrorhandler()(err)
            end
        end
    end
end

local EMPTY = {}

local function isAddOnLoaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, loaded = pcall(fn, name)
    return ok and loaded and true or false
end

function ns.MapAPI()
    local api = _G.BayzUIMapFinderAPI
    if type(api) ~= "table" then return nil end
    if not isAddOnLoaded("BayzUI-MapFinder") then return nil end
    return api
end

function ns.HasMapFinder()
    return ns.MapAPI() ~= nil
end

function ns.MapData()
    local api = ns.MapAPI()
    local data = api and type(api.GetData) == "function" and api.GetData()
    return type(data) == "table" and data or EMPTY
end

function ns.MapEntityIndex()
    local api = ns.MapAPI()
    local idx = api and type(api.EntityIndex) == "function" and api.EntityIndex()
    return type(idx) == "table" and idx or nil
end

function ns.MapTranslations()
    local api = ns.MapAPI()
    local t = api and type(api.GetTranslations) == "function" and api.GetTranslations()
    return type(t) == "table" and t or nil
end

function ns.QuestRequirements()
    local api = ns.MapAPI()
    local r = api and type(api.GetQuestRequirements) == "function" and api.GetQuestRequirements()
    if type(r) == "table" and next(r) ~= nil then return r end
    if type(ns.SharedQuestRequirements) == "table" then return ns.SharedQuestRequirements end
    return type(r) == "table" and r or nil
end

function ns.QuestData()
    local api = ns.MapAPI()
    local q = api and type(api.GetQuestData) == "function" and api.GetQuestData()
    if type(q) == "table" and type(q.quests) == "table" and next(q.quests) ~= nil then return q end
    if api and type(ns.SharedQuestData) == "table" then return ns.SharedQuestData end
    return type(q) == "table" and q or nil
end

function ns.MapProjector()
    local api = ns.MapAPI()
    return api and type(api.ProjectSpawn) == "function" and api.ProjectSpawn or nil
end

function ns.SetWaypointArrowLabel(text)
    local arrow = _G.BayzUI_WaypointArrow
    if type(arrow) == "table" and type(arrow.SetLabel) == "function" then
        pcall(arrow.SetLabel, text, "BayzUI - Quest")
    end
end

function ns.ApplyWaypointForSpawn(spawn, labelText)
    local api = ns.MapAPI()
    if api and type(api.ApplyWaypoint) == "function" then api.ApplyWaypoint(spawn, labelText or "", "BayzUI - Quest") end
end

function ns.PassMapRightClicks(frame)
    local api = ns.MapAPI()
    if api and type(api.PassMapRightClicks) == "function" then api.PassMapRightClicks(frame) end
end

function ns.GetLocalizedEntityName(entry)
    local api = ns.MapAPI()
    if api and type(api.LocalizedName) == "function" then return api.LocalizedName(entry) end
    return nil
end

function ns.IsAutoWaypoint()
    local api = ns.MapAPI()
    if api and type(api.IsAutoWaypoint) == "function" then return api.IsAutoWaypoint() and true or false end
    return true
end

local migratedNote = false
local events = CreateFrame("Frame")
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_REGEN_ENABLED" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME then return end
        ns:InitializeDatabase()
        migratedNote = ns:MigrateOldSettings()
        if ns.InitUI then ns:InitUI() end
    elseif event == "PLAYER_LOGIN" then
        ns:InitializeDatabase()
        if migratedNote then
            migratedNote = false
            ns:PrintMsg(ns:L("MSG_MIGRATED"))
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        ns:FlushPostCombatCallbackQueue()
    end
end)
