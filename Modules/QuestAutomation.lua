local ADDON_NAME, ns = ...
local type, ipairs, pcall, tonumber, tostring = type, ipairs, pcall, tonumber, tostring

local QuestAutomation = {}
ns.QuestAutomation = QuestAutomation

local function db()
    return ns:InitializeDatabase()
end

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e = pcall(fn, ...)
    if ok then return a, b, c, d, e end
    return nil
end

local function plain(value)
    if type(_G.issecretvalue) == "function" then
        local ok, secret = pcall(_G.issecretvalue, value)
        if ok and secret then return nil end
    end
    return value
end

local function paused()
    return IsShiftKeyDown and IsShiftKeyDown() and true or false
end

local logFull = false

local function isLogFullError(message)
    message = plain(message)
    if type(message) ~= "string" or message == "" then return false end
    local full = plain(_G.ERR_QUEST_LOG_FULL)
    if type(full) == "string" and full ~= "" and message == full then return true end
    local lower = message:lower()
    return lower:find("quest log is full", 1, true) ~= nil or message:find("퀘스트 목록이 가득", 1, true) ~= nil
end

local function acceptOn() return db().questAutoAccept == true and not paused() and not logFull end
local function completeOn() return db().questAutoComplete == true and not paused() end
local function skipRisky() return db().questSkipRisky ~= false end
local function skipItems() return db().questSkipItems == true end

local RISKY_WORDS = { "unlearn", "reset", "bind", "초기화", "귀환", "잊" }

local ESCORT_QUEST_IDS = {
    [155] = true,   [219] = true,   [309] = true,   [435] = true,   [648] = true,
    [660] = true,   [665] = true,   [731] = true,   [836] = true,   [863] = true,
    [898] = true,   [938] = true,   [945] = true,   [976] = true,   [994] = true,
    [995] = true,   [1144] = true,  [1222] = true,  [1249] = true,  [1270] = true,
    [1273] = true,  [1324] = true,  [1393] = true,  [1440] = true,  [1560] = true,
    [1651] = true,  [2742] = true,  [2767] = true,  [2845] = true,  [2904] = true,
    [2969] = true,  [3367] = true,  [3382] = true,  [3525] = true,  [3982] = true,
    [4121] = true,  [4245] = true,  [4261] = true,  [4295] = true,  [4322] = true,
    [4491] = true,  [4506] = true,  [4770] = true,  [4901] = true,  [4904] = true,
    [4966] = true,  [5203] = true,  [5321] = true,  [5713] = true,  [5821] = true,
    [5943] = true,  [5944] = true,  [6132] = true,  [6402] = true,  [6403] = true,
    [6482] = true,  [6523] = true,  [6544] = true,  [6641] = true,  [7046] = true,
    [7461] = true,  [8447] = true,  [86620] = true, [94556] = true, [94992] = true,
    [97331] = true, [99435] = true,
}

local lastEscortNoticeId, lastEscortNoticeAt = nil, 0

local function isEscortQuest(questID)
    local qid = tonumber(plain(questID))
    return qid ~= nil and ESCORT_QUEST_IDS[qid] == true
end
QuestAutomation.IsEscortQuest = isEscortQuest
QuestAutomation.ESCORT_QUEST_IDS = ESCORT_QUEST_IDS

local function announceEscortSkipped(questID)
    local qid = tonumber(plain(questID))
    if not qid then return end
    local now = (type(GetTime) == "function" and GetTime()) or 0
    if lastEscortNoticeId == qid and (now - lastEscortNoticeAt) < 5 then return end
    lastEscortNoticeId, lastEscortNoticeAt = qid, now
    if type(ns.PrintMsg) == "function" then
        ns:PrintMsg(string.format(ns:L("AUTO_ESCORT_SKIPPED"), qid))
    end
end

local function optionAvailable(option)
    local status = plain(option.status)
    local statuses = Enum and Enum.GossipOptionStatus
    if type(statuses) == "table" and statuses.Available ~= nil then
        return status == nil or status == statuses.Available
    end
    return (tonumber(status) or 0) == 0
end

local function riskyOption(option)
    if not optionAvailable(option) then return true end
    local name = plain(option.name)
    if type(name) ~= "string" then return true end
    local lower = name:lower()
    for _, word in ipairs(RISKY_WORDS) do
        if lower:find(word, 1, true) then return true end
    end
    return false
end

local pickedOptions = {}
local PICK_MEMORY = 5

local function forgetOldPicks()
    local now = GetTime()
    for key, at in pairs(pickedOptions) do
        if now - at >= PICK_MEMORY then pickedOptions[key] = nil end
    end
end

local function pickKey(optionID)
    local text = plain(call(C_GossipInfo and C_GossipInfo.GetText))
    if type(text) ~= "string" then text = "" end
    return text .. "#" .. tostring(optionID)
end

local function handleGossip()
    local gossip = C_GossipInfo
    if type(gossip) ~= "table" then return end
    if completeOn() then
        for _, info in ipairs(call(gossip.GetActiveQuests) or {}) do
            if type(info) == "table" and plain(info.isComplete) == true and plain(info.questID) then
                call(gossip.SelectActiveQuest, info.questID)
                return
            end
        end
    end
    if acceptOn() then
        for _, info in ipairs(call(gossip.GetAvailableQuests) or {}) do
            if type(info) == "table" and plain(info.questID) then
                local qid = plain(info.questID)
                local escort = isEscortQuest(qid)
                local risky = escort or plain(info.isTrivial) == true or plain(info.repeatable) == true
                    or ((tonumber(plain(info.frequency)) or 0) > 0)
                if skipRisky() and escort then
                    announceEscortSkipped(qid)
                elseif not (skipRisky() and risky) then
                    call(gossip.SelectAvailableQuest, qid)
                    return
                end
            end
        end

        if IsInInstance and IsInInstance() then return end
        local active = call(gossip.GetActiveQuests) or {}
        local available = call(gossip.GetAvailableQuests) or {}
        if #active > 0 or #available > 0 then return end
        local options = call(gossip.GetOptions) or {}
        if #options ~= 1 then return end
        -- A lone dialog option can be permanent on Hardcore (it can end Self-Found), so the player picks it.
        if ns.HardcoreAlert and ns.HardcoreAlert.OnHardcoreRealm and ns.HardcoreAlert.OnHardcoreRealm() then return end
        local option = options[1]
        if type(option) ~= "table" or riskyOption(option) then return end

        if plain(option.selectOptionWhenOnlyOption) == true then return end
        local optionID = plain(option.gossipOptionID)
        if not optionID then return end
        local key = pickKey(optionID)
        local pickedAt = pickedOptions[key]
        if pickedAt and GetTime() - pickedAt < PICK_MEMORY then return end
        pickedOptions[key] = GetTime()
        call(gossip.SelectOption, optionID)
    end
end

local function handleGreeting()
    if completeOn() then
        for i = 1, (call(GetNumActiveQuests) or 0) do
            local _, isComplete = call(GetActiveTitle, i)
            if isComplete then
                call(SelectActiveQuest, i)
                return
            end
        end
    end
    if acceptOn() then
        for i = 1, (call(GetNumAvailableQuests) or 0) do
            local isTrivial, frequency, isRepeatable, _, questID
            if type(GetAvailableQuestInfo) == "function" then
                isTrivial, frequency, isRepeatable, _, questID = call(GetAvailableQuestInfo, i)
            end
            local escort = isEscortQuest(questID)
            local risky = escort or isTrivial == true or isRepeatable == true or ((tonumber(frequency) or 0) > 0)
            if skipRisky() and escort then
                announceEscortSkipped(questID)
            elseif not (skipRisky() and risky) then
                call(SelectAvailableQuest, i)
                return
            end
        end
    end
end

local function questTaken(questID)
    if not (C_QuestLog and C_QuestLog.GetLogIndexForQuestID) then return true end
    return call(C_QuestLog.GetLogIndexForQuestID, questID) ~= nil
end

local function handleDetail()
    if not acceptOn() then return end
    local detailID = tonumber(plain(call(GetQuestID)))
    if skipRisky() and isEscortQuest(detailID) then
        announceEscortSkipped(detailID)
        return
    end
    if skipRisky() and ((call(QuestIsDaily) == true) or (call(QuestIsWeekly) == true)) then return end

    if not (C_Timer and C_Timer.After) then
        call(AcceptQuest)
        return
    end
    local tries = 0
    local function try()
        tries = tries + 1
        if not acceptOn() or not (QuestFrame and QuestFrame:IsShown()) then return end
        local questID = tonumber(plain(call(GetQuestID)))
        if skipRisky() and isEscortQuest(questID) then
            announceEscortSkipped(questID)
            return
        end
        if questID and questID > 0 and questTaken(questID) then return end
        call(AcceptQuest)
        if tries < 4 then C_Timer.After(0.4, try) end
    end
    C_Timer.After(0.3, try)
end

local function handleProgress()
    if not completeOn() then return end
    if not call(IsQuestCompletable) then return end

    if skipItems() and (tonumber(call(GetNumQuestItems)) or 0) > 0 then return end
    if (tonumber(call(GetQuestMoneyToGet)) or 0) > 0 then return end
    call(CompleteQuest)
end

local bestMark

local function hideBestMark()
    if bestMark then bestMark:Hide() end
end

local upgradeMark
local function hideUpgradeMark()
    if upgradeMark then upgradeMark:Hide() end
end

local function placeUpgradeMark(button)
    if not upgradeMark then
        upgradeMark = CreateFrame("Frame", nil, UIParent)
        upgradeMark:SetSize(36, 14)
        local bg = upgradeMark:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.08, 0.38, 0.14, 0.92)
        upgradeMark.text = upgradeMark:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        upgradeMark.text:SetPoint("CENTER")
        upgradeMark.text:SetText("|cff4eff68BEST|r")
    end
    upgradeMark:SetParent(button)
    upgradeMark:SetFrameLevel(button:GetFrameLevel() + 6)
    upgradeMark:ClearAllPoints()
    upgradeMark:SetPoint("TOPRIGHT", button, "TOPRIGHT", 4, 4)
    upgradeMark:Show()
end

local function placeBestMark(button)
    if not bestMark then
        bestMark = CreateFrame("Frame", nil, UIParent)
        bestMark:SetSize(18, 18)
        bestMark.icon = bestMark:CreateTexture(nil, "OVERLAY")
        bestMark.icon:SetAllPoints()
        bestMark.icon:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
    end
    bestMark:SetParent(button)
    bestMark:SetFrameLevel(button:GetFrameLevel() + 5)
    bestMark:ClearAllPoints()
    bestMark:SetPoint("TOPLEFT", button, "TOPLEFT", -4, 4)
    bestMark:Show()
end

local function sellPrice(link)
    local getInfo = (C_Item and type(C_Item.GetItemInfo) == "function" and C_Item.GetItemInfo)
        or (type(GetItemInfo) == "function" and GetItemInfo)
    if not getInfo then return 0 end
    local ok, name, _, _, _, _, _, _, _, _, _, price = pcall(getInfo, link)
    if not ok then return 0 end
    if name == nil then return nil end
    return tonumber(plain(price)) or 0
end

local function requestItem(link)
    if not (C_Item and type(C_Item.RequestLoadItemDataByID) == "function") then return end
    local itemID
    if type(C_Item.GetItemInfoInstant) == "function" then
        itemID = call(C_Item.GetItemInfoInstant, link)
    end
    itemID = tonumber(plain(itemID)) or tonumber(tostring(link):match("item:(%d+)"))
    if itemID then call(C_Item.RequestLoadItemDataByID, itemID) end
end

local function choiceItem(fromLog, index)
    local link, count
    if fromLog then
        link = call(GetQuestLogItemLink, "choice", index)
        local _, _, numItems = call(GetQuestLogChoiceInfo, index)
        count = numItems
    else
        link = call(GetQuestItemLink, "choice", index)
        local _, _, numItems = call(GetQuestItemInfo, "choice", index)
        count = numItems
    end
    count = tonumber(plain(count)) or 1
    if count < 1 then count = 1 end
    return plain(link), count
end

local rewardWaiting, rewardRetries = false, 0
local MAX_REWARD_RETRIES = 5

local function rewardsShown()
    local rewards = QuestInfoFrame and QuestInfoFrame.rewardsFrame
    return rewards and rewards.IsVisible and rewards:IsVisible() and rewards or nil
end

local function updateBestReward()
    hideBestMark()
    hideUpgradeMark()
    rewardWaiting = false
    if db().questMarkBest == false then return end
    local rewards = rewardsShown()
    local buttons = rewards and rewards.RewardButtons
    if type(buttons) ~= "table" then return end
    local fromLog = QuestInfoFrame.questLog and true or false
    local bgf = rawget(_G, "BayzUI_BestGear")
    local peek = type(bgf) == "table" and type(bgf.PeekTooltipComparison) == "function" and bgf.PeekTooltipComparison or nil
    local choices, bestButton, bestValue = 0, nil, 0
    local upgradeButton, upgradeDelta = nil, 0
    for _, button in ipairs(buttons) do
        if button:IsShown() and button.type == "choice" and button.objectType == "item" then
            choices = choices + 1
            local index = button:GetID()
            local link, count = choiceItem(fromLog, index)
            if link then
                local price = sellPrice(link)
                if price == nil then
                    rewardWaiting = true
                    requestItem(link)
                elseif price * count > bestValue then
                    bestButton, bestValue = button, price * count
                end
                if peek then
                    local okU, cmp = pcall(peek, link)
                    if okU and type(cmp) == "table" and cmp.ready and type(cmp.best) == "table" and (cmp.best.delta or 0) > upgradeDelta then
                        upgradeButton, upgradeDelta = button, cmp.best.delta
                    end
                end
            end
        end
    end
    if choices <= 1 then
        rewardWaiting = false
        return
    end

    if rewardWaiting and rewardRetries < MAX_REWARD_RETRIES then return end
    rewardWaiting = false
    if bestButton then placeBestMark(bestButton) end
    if upgradeButton then placeUpgradeMark(upgradeButton) end
end

local function refreshBestReward()
    local ok, err = pcall(updateBestReward)
    if not ok and type(geterrorhandler) == "function" then geterrorhandler()(err) end
end

local displayHooked = false
local function hookQuestInfoDisplay()
    if displayHooked or type(QuestInfo_Display) ~= "function" then return end
    displayHooked = true
    hooksecurefunc("QuestInfo_Display", function()
        rewardRetries = 0
        refreshBestReward()
    end)
end
hookQuestInfoDisplay()

local retryQueued = false
local function onItemInfoReceived()
    if not rewardWaiting or retryQueued then return end
    retryQueued = true

    C_Timer.After(0.1, function()
        retryQueued = false
        if not (rewardWaiting and rewardsShown()) then return end
        rewardRetries = rewardRetries + 1
        refreshBestReward()
    end)
end

local function handleReward()
    local choices = tonumber(call(GetNumQuestChoices)) or 0

    if choices > 1 then return end
    if not completeOn() then return end
    call(GetQuestReward, choices == 1 and 1 or 0)
end

local function handleAcceptConfirm()
    if not acceptOn() then return end
    if skipRisky() then
        local qid = tonumber(plain(call(GetQuestID)))
        if isEscortQuest(qid) then
            announceEscortSkipped(qid)
            return
        end
    end
    if type(ConfirmAcceptQuest) ~= "function" then return end
    call(ConfirmAcceptQuest)
    if type(StaticPopup_Hide) == "function" then
        C_Timer.After(0, function() call(StaticPopup_Hide, "QUEST_ACCEPT") end)
    end
end

local HANDLERS = {
    GOSSIP_SHOW = handleGossip,
    QUEST_GREETING = handleGreeting,
    QUEST_DETAIL = handleDetail,
    QUEST_PROGRESS = handleProgress,
    QUEST_COMPLETE = handleReward,
    QUEST_ACCEPT_CONFIRM = handleAcceptConfirm,
}

local eventFrame = CreateFrame("Frame")
for event in pairs(HANDLERS) do pcall(eventFrame.RegisterEvent, eventFrame, event) end
pcall(eventFrame.RegisterEvent, eventFrame, "QUEST_FINISHED")
pcall(eventFrame.RegisterEvent, eventFrame, "GOSSIP_CLOSED")
pcall(eventFrame.RegisterEvent, eventFrame, "GET_ITEM_INFO_RECEIVED")

pcall(eventFrame.RegisterEvent, eventFrame, "ITEM_DATA_LOAD_RESULT")

for _, event in ipairs({ "UI_ERROR_MESSAGE", "QUEST_REMOVED", "QUEST_TURNED_IN", "QUEST_ACCEPTED" }) do
    pcall(eventFrame.RegisterEvent, eventFrame, event)
end
if not displayHooked then pcall(eventFrame.RegisterEvent, eventFrame, "ADDON_LOADED") end
eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "UI_ERROR_MESSAGE" then

        local first, second = ...
        if isLogFullError(second) or isLogFullError(first) then logFull = true end
        return
    elseif event == "QUEST_REMOVED" or event == "QUEST_TURNED_IN" or event == "QUEST_ACCEPTED" then
        logFull = false
        return
    elseif event == "QUEST_FINISHED" then
        rewardWaiting = false
        hideBestMark()
        return
    elseif event == "GOSSIP_CLOSED" then
        forgetOldPicks()
        return
    elseif event == "ADDON_LOADED" then
        hookQuestInfoDisplay()
        if displayHooked then pcall(eventFrame.UnregisterEvent, eventFrame, "ADDON_LOADED") end
        return
    elseif event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
        onItemInfoReceived()
        return
    end
    local handler = HANDLERS[event]
    if handler then
        local ok, err = pcall(handler)
        if not ok and type(geterrorhandler) == "function" then geterrorhandler()(err) end
    end
end)
