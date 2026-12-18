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

local function onChanged(kinds)
    if type(kinds) == "table" and not (kinds.quest or kinds.Q) then

        if kinds.N and ns.QuestLogPins and ns.QuestLogPins.resetGiverSpots then
            pcall(ns.QuestLogPins.resetGiverSpots)
        end
        return
    end
    if ns.QuestLogPins and ns.QuestLogPins.resetNpcQuests then pcall(ns.QuestLogPins.resetNpcQuests) end
    if ns.QuestObjectivePins and ns.QuestObjectivePins.refreshAll then pcall(ns.QuestObjectivePins.refreshAll) end
    if ns.RefreshQuestLogPins then pcall(ns.RefreshQuestLogPins) end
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
