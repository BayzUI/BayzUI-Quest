local _, ns = ...
local type, ipairs, pcall, next = type, ipairs, pcall, next

local FORMAT_VERSION = 2
local QUEST_TABLES = { "quests", "itemDrops", "itemObjects", "turnIns", "givers", "eventSpots" }

local function inCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() and true or false
end

local function api()
    local D = _G.BayzUI_Data
    if type(D) ~= "table" or D.formatVersion ~= FORMAT_VERSION then return nil end
    for _, fn in ipairs({ "Load", "IsAvailable", "Peek", "OnModuleLoaded" }) do
        if type(D[fn]) ~= "function" then return nil end
    end
    return D
end

local function useQuestMap(m)
    if type(m) ~= "table" or m.formatVersion ~= FORMAT_VERSION then return end
    if type(m.quests) ~= "table" or next(m.quests) == nil then return end
    local view = {}
    for _, key in ipairs(QUEST_TABLES) do
        if type(m[key]) == "table" then view[key] = m[key] end
    end
    ns.SharedQuestData = view
end

local function useShared()
    local D = api()
    if not D then return end

    local builtInLevels = type(ns.QuestLevels) == "table" and next(ns.QuestLevels) ~= nil
    local mapFinderData = type(_G.BayzUIMapFinderQuestRequirements) == "table"
    if not (builtInLevels and mapFinderData) then
        local ok, available = pcall(D.IsAvailable, "QuestLevels")
        if not (ok and available) and not inCombat() then
            pcall(D.Load, "QuestLevels")
        end
        local isOk, m = pcall(D.Peek, "QuestLevels")
        if isOk and type(m) == "table" and m.formatVersion == FORMAT_VERSION
            and type(m.levels) == "table" and next(m.levels) ~= nil then
            if not builtInLevels then ns.QuestLevels = m.levels end

            if type(m.requirements) == "table" and next(m.requirements) ~= nil then
                ns.SharedQuestRequirements = m.requirements
            end
        end
    end

    pcall(D.OnModuleLoaded, "QuestMap", function(_, module) useQuestMap(module) end)
end

pcall(useShared)
