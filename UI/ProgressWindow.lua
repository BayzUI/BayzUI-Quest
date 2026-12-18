local _, ns = ...
local P, UI = ns.Progress, ns.UIKit
local panel, tab, mode, target, notice, locationMessage
local filter, page, searchQuery = "all", 1, ""
local PAGE_SIZE = 20
local gearRole, gearScanToken = 1, 0
local HOME, WIDTH, HEIGHT = "today", 940, 628
local GUIDE_WIDTH, GUIDE_SIDE, GUIDE_GAP = WIDTH - 55, 324, 8
local LIST_LEFT, LIST_WIDTH, ROW_GAP = 221, 686, 4
local modes = { "PROCEED", "PREPARE", "REWARDS", "STEPS" }
local filters = {
    { "all", "INV_Misc_Book_11" }, { "action", "INV_Misc_Note_01" },
    { "dungeons", "INV_Sword_27" }, { "pvp", "INV_BannerPVP_02" },
    { "events", "INV_Misc_Coin_01" }, { "plan", "INV_Misc_Note_02" },
    { "favorites", "INV_Misc_Gem_Pearl_04" },
}
local white = { .96, .94, .90 }
local muted = { .73, .77, .80 }
local gold = { .98, .79, .49 }
local border = { .24, .31, .39 }
local surface = { .052, .075, .112, .99 }
local cardColor = { .074, .111, .160, .99 }
local buttonColor = { .105, .153, .210, 1 }
local chosenColor = { .235, .184, .115, 1 }
local paper = { .91, .823, .663, 1 }
local ink = { .18, .117, .075 }
local inkSoft = { .36, .254, .154 }
local statuses = {
    TURN_IN = { .50, .88, .66 }, ACTIVE = { .52, .79, 1 }, READY = { .54, .88, .70 },
    ACCEPT = { .97, .81, .50 }, PREPARE = { .85, .73, .55 }, UPCOMING = { .77, .72, 1 },
    CHECK = muted, DONE = { .63, .75, .69 }, LOG_FULL = { .96, .70, .50 },
}

local function L(key) return ns:L("PROGRESS_" .. key) end
local function chainTarget() return target or P.FollowedChain() or P.SelectedQuest() end

local function colorText(label, tint)
    label:SetTextColor(tint[1], tint[2], tint[3])
end

local function fill(parent, layer, tint)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetColorTexture(tint[1], tint[2], tint[3], tint[4] or 1)
    return texture
end

local function setSize(font, pixels)
    local path, _, flags = font:GetFont()
    if path then font:SetFont(path, pixels, flags) end
    return font
end

local function label(parent, template, x, y, tint, pixels)
    local font = UI:CreateLabel(parent, template, "TOPLEFT", x, y, nil, nil, tint)
    return pixels and setSize(font, pixels) or font
end

local function button(parent, width, height, onClick)
    local control = CreateFrame("Button", nil, parent, "BackdropTemplate")
    control:SetSize(width, height)
    UI:ApplySurface(control, buttonColor, border)
    if ns.Skin then ns.Skin.Button(control) end
    control.label = UI:CreateLabel(control, "GameFontHighlight", "CENTER", control, "CENTER", 0, 0, white)
    setSize(control.label, 13)
    local highlight = fill(control, "HIGHLIGHT", { .97, .83, .59, .08 })
    highlight:SetAllPoints()
    control:SetScript("OnClick", onClick)
    return control
end

local function buttonState(control, title, active, disabled)
    control.label:SetText(title)
    control:SetEnabled(not disabled)
    UI:ApplySurface(control, active and chosenColor or buttonColor, active and gold or border)
    if ns.Skin then ns.Skin.Select(control, active) end
    colorText(control.label, disabled and muted or (active and gold or white))
end

local function makeIcon(parent, size, x, y)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetPoint("TOPLEFT", x, y)
    icon:SetTexCoord(.08, .92, .08, .92)
    return icon
end

local function setIcon(icon, name)
    icon:SetTexture("Interface\\Icons\\" .. (name or "INV_Misc_QuestionMark"))
end

local function makeScroll(parent, top, bottom, left)
    left = left or 22
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", left, -top)
    scroll:SetPoint("BOTTOMRIGHT", -33, bottom)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - left - 33, 1)
    scroll:SetScrollChild(content)
    return scroll, content
end

local function makeMeter(parent, width, x, y)
    local background = fill(parent, "ARTWORK", border)
    background:SetSize(width, 3)
    background:SetPoint("TOPLEFT", x, y)
    local meter = fill(parent, "OVERLAY", gold)
    meter:SetPoint("TOPLEFT", background)
    meter:SetSize(1, 3)
    return {background = background, meter = meter, width = width}
end

local function showMeter(bar, progress, tint)
    local fraction = progress and progress.total > 0 and progress.count / progress.total
    bar.background:SetShown(fraction ~= nil and fraction ~= false)
    bar.meter:SetShown(fraction and fraction > 0 or false)
    if fraction then
        bar.meter:SetWidth(math.max(1, math.min(1, fraction) * bar.width))
        bar.meter:SetColorTexture(tint[1], tint[2], tint[3])
    end
end

local refresh
local requestGearScan

local function choose(key, questID)
    if key == "chain" and questID then target = questID end
    tab, mode, notice, locationMessage, page = key, nil, nil, nil, 1
    panel.detail:SetVerticalScroll(0)
    panel.stepScroll:SetVerticalScroll(0)
    if key == "raids" then P.RequestRaidInfo() end
    if key == "gear" then requestGearScan() else refresh() end
end

local function openMap(step)
    local marked
    locationMessage, marked = P.ShowLocation(P.Goal(tab, chainTarget()), step)
    if marked and WorldMapFrame and WorldMapFrame:IsShown() then
        panel:Hide()
        return
    end
    refresh()
end

local function makeCard(parent)
    local card = button(parent, LIST_WIDTH - 1, 48, function(self) choose(self.key, self.questID) end)
    UI:ApplySurface(card, cardColor, border)
    if ns.Skin then ns.Skin.Card(card) end
    card.edge = fill(card, "ARTWORK", gold)
    card.edge:SetPoint("TOPLEFT", 1, -1)
    card.edge:SetPoint("BOTTOMLEFT", 1, 1)
    card.edge:SetWidth(2)
    card.icon = makeIcon(card, 32, 12, -9)
    card.heading = label(card, "GameFontNormal", 54, -7, white, 15)
    card.heading:SetWidth(LIST_WIDTH - 225)
    card.heading:SetJustifyH("LEFT")
    card.heading:SetWordWrap(false)
    card.status = UI:CreateLabel(card, "GameFontHighlightSmall", "TOPRIGHT", card, "TOPRIGHT", -34, -9, gold)
    setSize(card.status, 12)
    local arrow = UI:CreateLabel(card, "GameFontNormal", "RIGHT", card, "RIGHT", -13, 0, muted)
    arrow:SetText("›")
    card.summary = label(card, "GameFontHighlight", 54, -25, white, 12)
    card.summary:SetWidth(LIST_WIDTH - 222)
    card.summary:SetJustifyH("LEFT")
    card.summary:SetWordWrap(true)
    card.context = label(card, "GameFontHighlight", 54, -42, muted, 11)
    card.context:ClearAllPoints()
    card.context:SetPoint("TOPLEFT", card.summary, "BOTTOMLEFT", 0, -3)
    card.context:SetWidth(LIST_WIDTH - 222)
    card.context:SetJustifyH("LEFT")
    card.context:SetWordWrap(true)
    card.bar = makeMeter(card, 101, LIST_WIDTH - 135, -42)
    card.fraction = UI:CreateLabel(card, "GameFontHighlightSmall", "TOPRIGHT", card, "TOPRIGHT", -34, -25, muted)
    return card
end

local function drawCard(card, goal)
    local tint = statuses[goal.state]
    card.key = goal.key
    card.questID = goal.key == "chain" and goal.target or nil
    card.heading:SetText((goal.favorite and "|cfff5cc82★|r  " or "") .. (goal.title or L(goal.label)))
    card.status:SetText(P.StatusLabel(goal.state))
    colorText(card.status, tint)
    card.edge:SetColorTexture(tint[1], tint[2], tint[3], .8)
    local action, place = P.NextAction(goal)
    card.summary:SetText(action or goal.lines[1] or "")
    local context = place and place ~= action and place or ""
    local deadline = goal.reset and goal.reset.when
    if deadline then context = context ~= "" and (context .. " · " .. deadline) or deadline end
    card.context:SetText(context)
    card.context:SetShown(context ~= "")
    local height = 31 + card.summary:GetStringHeight()
    if context ~= "" then height = height + card.context:GetStringHeight() + 3 end
    height = math.max(48, height)
    card:SetHeight(height)
    setIcon(card.icon, goal.icon)
    local progress = goal.progress
    card.fraction:SetText(progress and string.format(L("PROGRESS_FRACTION"), progress.count, progress.total) or "")
    showMeter(card.bar, progress, tint)
    card:Show()
    return height
end

local function refreshHome()
    local goals, counts = {}, {}
    for _, goal in ipairs(P.Today(chainTarget())) do
        if P.MatchesActivity(goal, searchQuery) then
            for _, entry in ipairs(filters) do
                local key = entry[1]
                if key ~= "plan" and P.InActivityFilter(goal, key) then counts[key] = (counts[key] or 0) + 1 end
            end
            if filter ~= "plan" and P.InActivityFilter(goal, filter) then goals[#goals + 1] = goal end
        end
    end
    local completed = 0
    for _, goal in ipairs(P.Today(chainTarget(), "plan")) do
        if P.MatchesActivity(goal, searchQuery) then
            counts.plan = (counts.plan or 0) + 1
            if goal.state == "DONE" then completed = completed + 1 end
            if filter == "plan" then goals[#goals + 1] = goal end
        end
    end
    local searching = searchQuery ~= ""
    local featured = not searching and (filter == "all" or filter == "action") and goals[1] or nil
    local featuredCount = featured and 1 or 0
    local rowCount = #goals - featuredCount
    panel.searchHint:SetText(searching and "" or L("HOME_SEARCH"))
    buttonState(panel.searchClear, L("HOME_SEARCH_CLEAR"), false, not searching)
    local summary = searching and string.format(L("HOME_RESULTS"), #goals) or ""
    if filter == "plan" then summary = string.format(L("PLAN_OVERVIEW"), #goals, completed) end
    panel.searchCount:SetText(summary)
    panel.feature:SetShown(featured ~= nil)
    panel.empty:SetShown(#goals == 0)
    panel.listTitle:SetText(string.format(L("OTHER_GOALS"), rowCount))
    panel.listTitle:SetShown(featured ~= nil and rowCount > 0)
    panel.grid:SetShown(rowCount > 0)
    panel.grid:ClearAllPoints()
    panel.grid:SetPoint("TOPLEFT", featured and panel.listTitle or panel.search, "BOTTOMLEFT", 0, -6)
    panel.grid:SetPoint("BOTTOMRIGHT", -33, 16)
    if featured then
        local card = panel.feature
        card.key = featured.key
        card.questID = featured.key == "chain" and featured.target or nil
        setIcon(card.icon, featured.icon)
        card.kicker:SetText(featured.reason or L(P.IsActionable(featured) and "FEATURE_ACTION" or "FEATURE_PLAN"))
        card.heading:SetText((featured.favorite and "★  " or "") .. (featured.title or L(featured.label)))
        local action, place = P.NextAction(featured)
        card.summary:SetText(action or "")
        local where = place and place ~= action and place or ""
        local deadline = featured.reset and featured.reset.when or ""
        card.where:SetText(where)
        card.where:SetShown(where ~= "")
        card.resetDate:ClearAllPoints()
        card.resetDate:SetPoint("TOPLEFT", where ~= "" and card.where or card.summary, "BOTTOMLEFT", 0, -3)
        card.resetDate:SetText(deadline)
        card.resetDate:SetShown(deadline ~= "")
        card:SetHeight(math.max(82, 60 + card.summary:GetStringHeight()
            + (where ~= "" and card.where:GetStringHeight() + 3 or 0)
            + (deadline ~= "" and card.resetDate:GetStringHeight() + 3 or 0)))
        card.status:SetText(P.StatusLabel(featured.state))
        card.open:SetText(L("OPEN_GOAL"))
    elseif rowCount == 0 then
        local key = filter == "favorites" and "EMPTY_FAVORITES" or (filter == "action" and "EMPTY_ACTION" or "EMPTY_CATEGORY")
        if filter == "plan" then key = "PLAN_EMPTY" end
        panel.empty:SetText(L(searching and "HOME_SEARCH_EMPTY" or key))
    end
    local offset = 0
    for index = 1, rowCount do
        local card = panel.cards[index]
        if not card then
            card = makeCard(panel.gridContent)
            panel.cards[index] = card
        end
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", 0, -offset)
        offset = offset + drawCard(card, goals[index + featuredCount]) + ROW_GAP
    end
    for index = rowCount + 1, #panel.cards do
        panel.cards[index]:Hide()
        panel.cards[index].key = nil
    end
    panel.gridContent:SetHeight(math.max(1, offset - ROW_GAP))
    panel.navTitle:SetText(L("NAV_TITLE"))
    buttonState(panel.gearShortcut, L("GEAR"))
    for _, entry in ipairs(filters) do
        local key = entry[1]
        local control = panel.filters[key]
        buttonState(control, L("FILTER_" .. string.upper(key)), key == filter)
        control.count:SetText(tostring(counts[key] or 0))
    end
end

local function guideCard(parent, tint, background)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    UI:ApplySurface(card, background or cardColor, border)
    if ns.Skin then ns.Skin.Card(card) end
    local edge = fill(card, "ARTWORK", tint)
    edge:SetPoint("TOPLEFT", 1, -1)
    edge:SetPoint("BOTTOMLEFT", 1, 1)
    edge:SetWidth(2)
    card.heading = label(card, "GameFontNormal", 13, -10, tint, 14)
    return card
end

local function guideText(parent, x, y, tint, size)
    local font = label(parent, "GameFontHighlight", x, y, tint, size)
    font:SetJustifyH("LEFT")
    font:SetJustifyV("TOP")
    font:SetWordWrap(true)
    font:SetSpacing(3)
    return font
end

local function makeCheckRow(parent)
    local row = CreateFrame("Button", nil, parent, "BackdropTemplate")
    row:SetWidth(GUIDE_SIDE - 26)
    UI:ApplySurface(row, { .053, .084, .128, 1 }, border)
    if ns.Skin then ns.Skin.Card(row) end
    row:SetScript("OnClick", function(self)
        if self.undermineBossKey and P.ToggleUndermineBoss then
            P.ToggleUndermineBoss(self.undermineBossKey)
            refresh()
        end
    end)
    row.title = guideText(row, 9, -6, white, 13)
    row.title:SetWidth(GUIDE_SIDE - 148)
    row.hint = guideText(row, 10, 0, muted, 11)
    row.hint:ClearAllPoints()
    row.hint:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
    row.hint:SetWidth(GUIDE_SIDE - 148)
    row.badge = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.badge:SetSize(91, 18)
    row.badge:SetPoint("TOPRIGHT", -7, -6)
    row.status = UI:CreateLabel(row.badge, "GameFontHighlightSmall", "CENTER", row.badge, "CENTER", 0, 0, white)
    setSize(row.status, 11)
    row.shortage = UI:CreateLabel(row, "GameFontHighlightSmall", "TOP", row.badge, "BOTTOM", 0, -2, gold)
    setSize(row.shortage, 11)
    return row
end

local function drawChecklist(card, entries, note)
    card.heading:SetText(L("GUIDE_CHECKLIST"))
    local offset = 31
    for index, entry in ipairs(entries) do
        local row = card.rows[index]
        if not row then
            row = makeCheckRow(card)
            card.rows[index] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 13, -offset)
        row.undermineBossKey = entry.undermineBossKey
        row.title:SetText(entry.title)
        local hint = entry.hint or ""
        row.hint:SetText(hint)
        local counted = entry.required ~= nil and entry.count ~= nil
        local missing = counted and math.max(0, entry.required - entry.count) or 0
        row.status:SetText(counted and string.format(L("GUIDE_COUNT"), entry.count, entry.required)
            or L(entry.ready and "GUIDE_READY" or "GUIDE_CHECK"))
        colorText(row.status, entry.ready and statuses.READY or gold)
        UI:ApplySurface(row.badge, entry.ready and { .10, .22, .18, 1 } or chosenColor, border)
        row.shortage:SetText(missing > 0 and string.format(L("GUIDE_MISSING"), missing) or "")
        local height = row.title:GetStringHeight() + 12
        if hint ~= "" then height = height + row.hint:GetStringHeight() + 3 end
        height = math.max(height, missing > 0 and 41 or 30)
        row:SetHeight(height)
        row:Show()
        offset = offset + height + 4
    end
    for index = #entries + 1, #card.rows do card.rows[index]:Hide() end
    card.note:SetShown(note ~= nil)
    if note then
        card.note:ClearAllPoints()
        card.note:SetPoint("TOPLEFT", 13, -offset - 2)
        card.note:SetText(note)
        offset = offset + card.note:GetStringHeight() + 3
    end
    return offset + 5
end

local function makeRouteStep(parent)
    local step = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    UI:ApplySurface(step, buttonColor, border)
    local badge = CreateFrame("Frame", nil, step, "BackdropTemplate")
    badge:SetSize(21, 21)
    badge:SetPoint("TOPLEFT", 6, -6)
    UI:ApplySurface(badge, chosenColor, border)
    step.number = UI:CreateLabel(badge, "GameFontNormal", "CENTER", badge, "CENTER", 0, 0, gold)
    step.text = guideText(step, 36, -7, white, 13)
    return step
end

local function drawGuideText(guide, width, lines, message)
    local notes = {}
    local offset, count = 33, 0
    if message then notes[#notes + 1] = "|cff92deab" .. message .. "|r" end
    for _, line in ipairs(lines) do
        local number, instruction = line:match("^(%d+)%. (.*)$")
        if number then
            count = count + 1
            local step = guide.steps[count]
            if not step then
                step = makeRouteStep(guide)
                guide.steps[count] = step
            end
            step:ClearAllPoints()
            step:SetPoint("TOPLEFT", 12, -offset)
            step:SetWidth(width - 24)
            step.number:SetText(number)
            step.text:SetText(instruction)
            step.text:SetWidth(width - 69)
            local height = math.max(32, step.text:GetStringHeight() + 14)
            step:SetHeight(height)
            step:Show()
            offset = offset + height + 4
        else
            notes[#notes + 1] = line
        end
    end
    for index = count + 1, #guide.steps do guide.steps[index]:Hide() end
    guide.body:ClearAllPoints()
    guide.body:SetPoint("TOPLEFT", 13, -offset)
    guide.body:SetWidth(width - 28)
    guide.body:SetText(table.concat(notes, "\n"))
    return math.max(64, offset + (#notes > 0 and guide.body:GetStringHeight() or 0) + 10)
end

local function makeGuide(parent)
    local guide = guideCard(parent, gold)
    guide:SetPoint("TOPLEFT", parent)
    guide.body = guideText(guide, 13, -33, white, 14)
    guide.body:SetSpacing(7)
    guide.steps = {}

    local checklist = guideCard(parent, statuses.READY)
    checklist:SetWidth(GUIDE_SIDE)
    checklist.rows = {}
    checklist.note = guideText(checklist, 14, 0, muted, 12)
    checklist.note:SetWidth(GUIDE_SIDE - 28)

    local nextCard = guideCard(parent, statuses.ACTIVE, { .075, .129, .191, 1 })
    nextCard:SetWidth(GUIDE_SIDE)
    nextCard.title = guideText(nextCard, 13, -32, white, 14)
    nextCard.title:SetWidth(GUIDE_SIDE - 30)
    nextCard.meta = guideText(nextCard, 15, -60, muted, 12)
    nextCard.meta:ClearAllPoints()
    nextCard.meta:SetPoint("TOPLEFT", nextCard.title, "BOTTOMLEFT", 0, -4)
    nextCard.meta:SetWidth(GUIDE_SIDE - 30)
    nextCard.map = button(nextCard, 100, 24, function() openMap(nextCard.step) end)
    nextCard.map:SetPoint("BOTTOMLEFT", 13, 8)

    local reward = guideCard(parent, gold, { .135, .112, .087, 1 })
    reward:SetWidth(GUIDE_SIDE)
    reward.item = CreateFrame("Button", nil, reward, "BackdropTemplate")
    reward.item:SetSize(38, 38)
    reward.item:SetPoint("TOPLEFT", 13, -32)
    UI:ApplySurface(reward.item, chosenColor, border)
    reward.icon = makeIcon(reward.item, 32, 3, -3)
    reward.item:SetScript("OnEnter", function(self)
        if GameTooltip and GameTooltip.SetItemByID and self.itemID then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(self.itemID)
            GameTooltip:Show()
        end
    end)
    reward.item:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    reward.title = guideText(reward, 62, -33, white, 14)
    reward.title:SetWidth(GUIDE_SIDE - 79)
    reward.usage = guideText(reward, 64, -61, muted, 12)
    reward.usage:ClearAllPoints()
    reward.usage:SetPoint("TOPLEFT", reward.title, "BOTTOMLEFT", 0, -4)
    reward.usage:SetWidth(GUIDE_SIDE - 79)

    local related = guideCard(parent, statuses.ACTIVE)
    related:SetWidth(GUIDE_SIDE)
    related.links = {}
    return guide, checklist, nextCard, reward, related
end

local function drawGuide(goal, currentMode)
    local preparing, rewards = currentMode == "PREPARE", currentMode == "REWARDS"
    local rows, note
    if not rewards then rows, note = P.Checklist(goal, preparing) end
    local upcoming = currentMode == "PROCEED" and P.NextStep(goal)
    local preview = P.RewardPreview(goal)
    local guide, checklist, nextCard, reward = panel.guide, panel.checklist, panel.nextCard, panel.rewardCard
    local related = panel.relatedCard
    local links = not preparing and goal.key ~= "gear" and P.RelatedActivities(goal) or {}
    local showChecklist = rows and #rows > 0 or false
    local showSide = showChecklist or upcoming or preview or #links > 0
    checklist:SetShown(showChecklist)
    nextCard:SetShown(upcoming ~= nil and upcoming ~= false)
    reward:SetShown(preview ~= nil)
    related:SetShown(#links > 0)

    local sideY = 0
    local function place(card, height)
        card:ClearAllPoints()
        card:SetPoint("TOPRIGHT", panel.detailContent, "TOPRIGHT", 0, -sideY)
        card:SetHeight(height)
        sideY = sideY + height + GUIDE_GAP
    end
    if showChecklist and goal.state ~= "TURN_IN" then place(checklist, drawChecklist(checklist, rows, note)) end
    if upcoming then
        nextCard.step = upcoming.step
        nextCard.heading:SetText(L("GUIDE_NEXT"))
        nextCard.title:SetText(upcoming.name)
        local meta = upcoming.detail or ""
        nextCard.meta:SetText(meta)
        local showMap = P.CanShowLocation(goal, upcoming.step)
        nextCard.map:SetShown(showMap)
        buttonState(nextCard.map, L("LOCATION_BUTTON"))
        local height = 40 + nextCard.title:GetStringHeight()
        if meta ~= "" then height = height + nextCard.meta:GetStringHeight() + 4 end
        place(nextCard, height + (showMap and 28 or 0))
    end
    if showChecklist and goal.state == "TURN_IN" then place(checklist, drawChecklist(checklist, rows, note)) end
    if preview then
        reward.heading:SetText(L("GUIDE_FINAL_REWARD"))
        reward.title:SetText(preview.name)
        reward.usage:SetText(preview.use)
        reward.item.itemID = preview.item
        local texture = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(preview.item)
        if texture then
            reward.icon:SetTexture(texture)
        else
            setIcon(reward.icon, goal.icon)
        end
        place(reward, math.max(78, 48 + reward.title:GetStringHeight() + reward.usage:GetStringHeight()))
    end

    if #links > 0 then
        related.heading:SetText(L("GUIDE_RELATED"))
        for index, key in ipairs(links) do
            local control = related.links[index]
            if not control then
                control = button(related, GUIDE_SIDE - 26, 24, function(self) choose(self.key) end)
                control:SetPoint("TOPLEFT", 13, -31 - (index - 1) * 28)
                related.links[index] = control
            end
            control.key = key
            local linkedGoal = P.Goal(key, chainTarget())
            buttonState(control, L(linkedGoal.label) .. "  ›")
            control:Show()
        end
        for index = #links + 1, #related.links do related.links[index]:Hide() end
        place(related, 35 + #links * 28)
    end
    local width = showSide and (GUIDE_WIDTH - GUIDE_SIDE - GUIDE_GAP) or GUIDE_WIDTH
    guide:SetWidth(width)
    local heading = preparing and "GUIDE_PREPARE" or (rewards and "GUIDE_REWARDS" or "GUIDE_PROCEED")
    if currentMode == "PROCEED" then
        local headings = { TURN_IN = "GUIDE_TURN_IN", ACCEPT = "GUIDE_ACCEPT", DONE = "GUIDE_FINISHED" }
        heading = headings[goal.state] or heading
        if goal.key == "raids" then heading = "GUIDE_RAID_PREP" end
    end
    guide.heading:SetText(L(goal.key == "gear" and "GEAR_ROUTES" or heading))
    local lines = preparing and P.Prepare(goal, true) or (rewards and P.Rewards(goal) or P.ProceedNotes(goal, upcoming))
    local guideHeight = drawGuideText(guide, width, lines, currentMode == "PROCEED" and notice)
    guide:SetHeight(guideHeight)
    panel.detailContent:SetHeight(math.max(guideHeight, sideY - GUIDE_GAP) + 4)
end

local function gearItem(parent, x, y)
    local item = CreateFrame("Button", nil, parent, "BackdropTemplate")
    item:SetSize(37, 37)
    item:SetPoint("TOPLEFT", x, y)
    UI:ApplySurface(item, buttonColor, border)
    item.icon = makeIcon(item, 31, 3, -3)
    item:SetScript("OnEnter", function(self)
        if not GameTooltip or not self.link then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.link)
        GameTooltip:Show()
    end)
    item:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    return item
end

local function setGearItem(button, id, link)
    button.link = link
    button:SetShown(link ~= nil)
    if id and C_Item and C_Item.GetItemIconByID then
        local texture = C_Item.GetItemIconByID(id)
        if texture then button.icon:SetTexture(texture); return end
    end
    setIcon(button.icon)
end

local function makeGearRow(parent)
    local row = guideCard(parent, statuses.READY)
    row:SetWidth(GUIDE_WIDTH)
    row.upgrade = gearItem(row, 13, -31)
    row.worn = gearItem(row, 428, -31)
    row.title = guideText(row, 60, -34, white, 15)
    row.title:SetWidth(350)
    row.current = guideText(row, 475, -34, muted, 12)
    row.current:SetWidth(GUIDE_WIDTH - 490)
    row.source = guideText(row, 60, -73, gold, 13)
    row.source:SetWidth(GUIDE_WIDTH - 214)
    row.stats = guideText(row, 60, -90, muted, 11)
    row.stats:SetWidth(GUIDE_WIDTH - 214)
    row.stats:ClearAllPoints()
    row.stats:SetPoint("TOPLEFT", row.source, "BOTTOMLEFT", 0, -4)
    row.gain = UI:CreateLabel(row, "GameFontNormal", "TOPRIGHT", row, "TOPRIGHT", -13, -11, statuses.READY)
    row.map = button(row, 123, 27, function()
        if P.OpenGearSource(row.entry) then
            panel:Hide()
        else
            panel.gearPane.message:SetText(L("GEAR_SOURCE_MISSING"))
        end
    end)
    row.map:SetPoint("BOTTOMRIGHT", -13, 8)
    return row
end

local function drawGear()
    local gear = panel.gearPane
    local status = panel.gearStatus or "GEAR_LOADING"
    local roles = P.GearRoles()
    gearRole = math.max(1, math.min(gearRole, #roles))
    for index, spec in ipairs(roles) do
        if not gear.roles[index] then
            local role = button(gear, 133, 24, function()
                gearRole = index
                panel.detail:SetVerticalScroll(0)
                refresh()
            end)
            role:SetPoint("TOPLEFT", 1 + (index - 1) * 141, -4)
            gear.roles[index] = role
        end
        gear.roles[index]:Show()
        buttonState(gear.roles[index], spec.name or spec.nameKo, index == gearRole)
    end
    for index = #roles + 1, #gear.roles do gear.roles[index]:Hide() end
    buttonState(gear.scan, L("GEAR_REFRESH"), false, status == "GEAR_LOADING" or status == "GEAR_COMBAT")
    buttonState(gear.open, L("GEAR_OPEN_ADVISOR"), false, status == "GEAR_ADDON_MISSING")
    local rows = status == "GEAR_SORTED" and P.GearUpgrades(gearRole) or {}
    local message = status
    if status == "GEAR_SORTED" then
        if panel.gearPartial then message = "GEAR_PARTIAL"
        elseif #rows == 0 then message = "GEAR_EMPTY" end
    end
    gear.message:SetText(L(message))
    gear.help:SetShown(status == "GEAR_SORTED" and #rows > 0)
    gear.help:SetText(L("GEAR_SCORE_HELP"))
    local helpHeight = status == "GEAR_SORTED" and #rows > 0 and gear.help:GetStringHeight() + 5 or 0
    local offset = 36 + gear.message:GetStringHeight() + helpHeight + 6
    for index, entry in ipairs(rows) do
        local row = gear.rows[index]
        if not row then row = makeGearRow(gear); gear.rows[index] = row end
        row.entry = entry
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -offset)
        row.heading:SetText(entry.slot)
        row.title:SetText(entry.link or ("#" .. entry.id))
        local source = entry.inBag and L("GEAR_IN_BAG") or entry.acquisition or ""
        row.source:SetText(source)
        local worn = entry.current or entry.compareNote or L("GEAR_SLOT_EMPTY")
        row.current:SetText(string.format(L("GEAR_FROM"), worn))
        local stats = type(entry.stats) == "string" and entry.stats or ""
        row.stats:SetText(stats)
        if entry.relic then
            row.gain:SetText(L("GEAR_RELIC"))
        elseif entry.delta and entry.delta > 0 then
            row.gain:SetText(string.format(L("GEAR_GAIN"), entry.delta))
        else
            row.gain:SetText("")
        end
        local currentID = entry.current and tonumber(entry.current:match("item:(%d+)"))
        setGearItem(row.upgrade, entry.id, entry.link)
        setGearItem(row.worn, currentID, entry.current)
        row.map:SetShown(entry.source ~= nil and not entry.inBag)
        buttonState(row.map, L("GEAR_FIND_SOURCE"))
        local sourceTop = math.max(69, 38 + row.title:GetStringHeight(), 38 + row.current:GetStringHeight())
        row.source:ClearAllPoints()
        row.source:SetPoint("TOPLEFT", 60, -sourceTop)
        local height = sourceTop + row.source:GetStringHeight() + 8
        if stats ~= "" then height = height + row.stats:GetStringHeight() + 4 end
        row:SetHeight(height)
        row:Show()
        offset = offset + height + 5
    end
    for index = #rows + 1, #gear.rows do gear.rows[index]:Hide() end
    gear:SetHeight(offset + 4)
    panel.detailContent:SetHeight(offset + 4)
end

requestGearScan = function()
    gearScanToken = gearScanToken + 1
    local token, waited, scans = gearScanToken, 0, 0
    panel.gearStatus, panel.gearPartial = "GEAR_LOADING", false
    refresh()
    local function update()
        if token ~= gearScanToken or tab ~= "gear" or mode == "REWARDS" or not panel:IsShown() then return end
        local status, pending = P.ScanGear()
        if status == "GEAR_LOADING" then waited = waited + 1 end
        if status == "GEAR_SORTED" then scans = scans + 1 end
        if status == "GEAR_LOADING" and waited == 24 then status = "GEAR_NO_DATA" end
        panel.gearStatus, panel.gearPartial = status, pending and pending > 0 or false
        refresh()
        if C_Timer and C_Timer.After then
            if status == "GEAR_LOADING" then C_Timer.After(.65, update)
            elseif status == "GEAR_SORTED" and panel.gearPartial and scans < 3 then C_Timer.After(2.5, update) end
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, update) else update() end
end

local function stepCard(parent)
    local row = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    row:SetWidth(WIDTH - 59)
    local edge = fill(row, "ARTWORK", gold)
    edge:SetPoint("TOPLEFT")
    edge:SetPoint("BOTTOMLEFT")
    edge:SetWidth(3)
    row.edge = edge
    local badge = CreateFrame("Frame", nil, row, "BackdropTemplate")
    badge:SetPoint("LEFT", 11, 0)
    badge:SetSize(30, 23)
    UI:ApplySurface(badge, buttonColor, border)
    row.index = UI:CreateLabel(badge, "GameFontNormal", "CENTER", badge, "CENTER", 0, 0, gold)
    row.title = label(row, "GameFontNormal", 53, -7, white, 14)
    row.title:SetWidth(WIDTH - 286)
    row.title:SetJustifyH("LEFT")
    row.meta = label(row, "GameFontHighlight", 53, -26, muted, 12)
    row.meta:SetWidth(WIDTH - 286)
    row.meta:SetJustifyH("LEFT")
    row.meta:SetSpacing(2)
    row.status = UI:CreateLabel(row, "GameFontHighlightSmall", "TOPRIGHT", row, "TOPRIGHT", -13, -11, muted)
    row.map = button(row, 88, 22, function() openMap(row.step) end)
    row.map:SetPoint("RIGHT", -9, 0)
    row.group = label(parent, "GameFontNormal", 3, 0, gold)
    return row
end

local function drawSteps(goal)
    local steps = P.Steps(goal)
    local lastPage = math.max(1, math.ceil(#steps / PAGE_SIZE))
    local currentIndex
    for index, step in ipairs(steps) do
        if step.current then currentIndex = index; break end
    end
    panel.jump:SetShown(currentIndex ~= nil)
    buttonState(panel.jump, L("STEP_JUMP"))
    if panel.jumpRequested and currentIndex then page = math.ceil(currentIndex / PAGE_SIZE) end
    page = math.min(lastPage, page)
    panel.pager:SetShown(lastPage > 1)
    panel.pageText:SetText(string.format(L("STEP_PAGE"), page, lastPage))
    buttonState(panel.previous, L("STEP_PREVIOUS"), false, page == 1)
    buttonState(panel.next, L("STEP_NEXT"), false, page == lastPage)
    local start = (page - 1) * PAGE_SIZE + 1
    local offset, currentOffset = 0, nil
    for index = 1, PAGE_SIZE do
        local step = steps[start + index - 1]
        local row = panel.steps[index]
        if step then
            if not row then
                row = stepCard(panel.stepsContent)
                panel.steps[index] = row
            end
            row.step = step
            if step.group then
                row.group:ClearAllPoints()
                row.group:SetPoint("TOPLEFT", 3, -offset - 3)
                row.group:SetText(L(step.group))
                row.group:Show()
                offset = offset + 19
            else
                row.group:Hide()
            end
            local name, meta = P.StepDetails(step)
            local tint = statuses[step.state] or muted
            row.index:SetText(tostring(step.number))
            row.title:SetText(name)
            row.status:SetText((step.current and L("STEP_CURRENT") .. " · " or "") .. P.StatusLabel(step.state))
            colorText(row.status, tint)
            row.edge:SetColorTexture(tint[1], tint[2], tint[3], step.current and 1 or .55)
            row.meta:ClearAllPoints()
            row.meta:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
            row.meta:SetText(meta)
            local hasMap = P.CanShowLocation(goal, step)
            row.map:SetShown(hasMap)
            row.status:ClearAllPoints()
            row.status:SetPoint("TOPRIGHT", hasMap and -106 or -13, -10)
            buttonState(row.map, L("LOCATION_BUTTON"))
            UI:ApplySurface(row, step.current and chosenColor or cardColor, step.current and gold or border)
            local height = row.title:GetStringHeight() + 14
            if meta ~= "" then height = height + row.meta:GetStringHeight() + 3 end
            height = math.max(39, height)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 1, -offset)
            if step.current then currentOffset = offset end
            row:SetHeight(height)
            row:Show()
            offset = offset + height + 4
        elseif row then
            row.group:Hide()
            row:Hide()
        end
    end
    if #steps == 0 then
        panel.emptySteps:SetText(goal.lines[1] or L("CHAIN_DATA_UNKNOWN"))
        panel.emptySteps:Show()
    else
        panel.emptySteps:Hide()
    end
    panel.stepsContent:SetHeight(math.max(45, offset))
    if panel.jumpRequested and currentOffset then
        panel.stepScroll:UpdateScrollChildRect()
        local limit = math.max(0, offset - panel.stepScroll:GetHeight())
        panel.stepScroll:SetVerticalScroll(math.min(currentOffset, limit))
    end
    panel.jumpRequested = nil
end

local function refreshDetail()
    local goal = P.Goal(tab, chainTarget())
    local tint = statuses[goal.state]
    panel.detailTitle:SetText(goal.title or L(goal.label))
    panel.detailStatus:SetText(P.StatusLabel(goal.state))
    colorText(panel.detailStatus, tint)
    local action, place = P.NextAction(goal)
    panel.actionLabel:SetText(action or "")
    local destination = locationMessage or place or ""
    panel.locationHint:SetText(destination)
    local headerHeight = panel.actionLabel:GetStringHeight() + 52
    if destination ~= "" then headerHeight = headerHeight + panel.locationHint:GetStringHeight() + 3 end
    local reset = goal.reset
    panel.resetBar:SetShown(reset ~= nil)
    if reset then
        panel.resetBar.when:SetText(reset.when or L("RESET_UNAVAILABLE"))
        panel.resetBar.remaining:SetText(reset.remaining or "")
    end
    panel.overview:SetHeight(math.max(81, headerHeight) + (reset and 25 or 0))
    setIcon(panel.detailIcon, goal.icon)
    local progress = goal.progress
    panel.fraction:SetText(progress and string.format(L("PROGRESS_FRACTION"), progress.count, progress.total) or "")
    showMeter(panel.detailBar, progress, tint)
    panel.location:SetShown(P.CanShowLocation(goal))
    buttonState(panel.location, L("LOCATION_BUTTON"))
    if panel.crateBtn then
        local showCrate = goal.key == "undermine"
        panel.crateBtn:SetShown(showCrate)
        if showCrate then buttonState(panel.crateBtn, L("UNDERMINE_CRATE_BTN")) end
    end
    if panel.pvpRankRing then
        local rp = goal.key == "pvp" and goal.supplies and goal.supplies.rankProgress or nil
        panel.pvpRankRing:SetShown(rp ~= nil)
        if rp then
            panel.pvpRankRing.rankText:SetText("R" .. tostring(rp.rank or 0))
            panel.pvpRankRing.pctText:SetText(tostring(math.floor((rp.pct or 0) * 100 + 0.5)) .. "%")
            if panel.pvpRankRing.cd and type(CooldownFrame_SetDisplayAsPercentage) == "function" then
                pcall(CooldownFrame_SetDisplayAsPercentage, panel.pvpRankRing.cd, rp.pct or 0)
            end
        end
    end
    buttonState(panel.back, L("BACK_TODAY"))
    buttonState(panel.favorite, L(goal.favorite and "FAVORITE_REMOVE" or "FAVORITE_ADD"), goal.favorite)
    local needsChain = goal.key == "chain" and not goal.target
    local planLabel = needsChain and "PLAN_PICK_CHAIN" or (goal.planned and "PLAN_REMOVE" or "PLAN_ADD")
    buttonState(panel.plan, L(planLabel), goal.planned, needsChain)
    panel.plan:ClearAllPoints()
    panel.plan:SetPoint("TOPRIGHT", goal.key == "chain" and -417 or -161, -59)
    buttonState(panel.selected, L("CHAIN_SELECTED"))
    buttonState(panel.stop, L("CHAIN_STOP"), false, not P.FollowedChain())
    local isGear = goal.key == "gear"
    local hasSteps = P.HasSteps(goal.key)
    local currentMode = mode or "PROCEED"
    panel.actions.STEPS:SetShown(hasSteps)
    panel.actions.PREPARE:SetShown(not isGear)
    panel.actions.REWARDS:ClearAllPoints()
    panel.actions.REWARDS:SetPoint("TOPLEFT", panel.overview, "BOTTOMLEFT", isGear and 135 or 270, -7)
    for _, key in ipairs(modes) do
        local labelKey = key
        if isGear and key == "PROCEED" then labelKey = "GEAR_COMPARE" end
        if isGear and key == "REWARDS" then labelKey = "GEAR_ROUTES" end
        buttonState(panel.actions[key], L(labelKey), key == currentMode)
    end
    local compareGear = isGear and currentMode == "PROCEED"
    panel.gearPane:SetShown(compareGear)
    panel.guide:SetShown(not compareGear)
    panel.gearRouteButtons:SetShown(isGear and currentMode == "REWARDS")
    for key, control in pairs(panel.gearRouteButtons.links) do buttonState(control, L(key)) end
    panel.stepScroll:SetShown(currentMode == "STEPS")
    panel.detail:SetShown(currentMode ~= "STEPS")
    if currentMode == "STEPS" then
        drawSteps(goal)
        return
    end
    panel.pager:Hide()
    panel.jump:Hide()
    if compareGear then
        panel.checklist:Hide()
        panel.nextCard:Hide()
        panel.rewardCard:Hide()
        panel.relatedCard:Hide()
        drawGear()
    else
        drawGuide(goal, currentMode)
        if isGear then
            panel.gearRouteButtons:ClearAllPoints()
            panel.gearRouteButtons:SetPoint("TOPLEFT", panel.guide, "BOTTOMLEFT", 0, -8)
            panel.detailContent:SetHeight(panel.guide:GetHeight() + 41)
        end
    end
end

refresh = function()
    if not panel or not panel:IsShown() then return end
    local isHome = tab == HOME
    panel.homePane:SetShown(isHome)
    panel.detailPane:SetShown(not isHome)
    panel.chainControls:SetShown(tab == "chain")
    panel.title:SetText(L("TITLE"))
    if panel.statusPills and type(P.StatusBarSummary) == "function" then
        local summaries = P.StatusBarSummary()
        for idx, info in ipairs(summaries) do
            local pill = panel.statusPills[idx]
            if pill then
                pill.info = info
                pill.key = info.key
                local active = tab == info.key
                local tint = statuses[info.state] or muted
                pill.label:SetText(info.label)
                UI:ApplySurface(pill, active and chosenColor or buttonColor, active and gold or border)
                if ns.Skin then ns.Skin.Select(pill, active) end
                colorText(pill.label, active and gold or tint)
                pill.dot:SetColorTexture(tint[1], tint[2], tint[3], 1)
                pill:Show()
            end
        end
    end
    if isHome then refreshHome() else refreshDetail() end
end

local function createPanel()
    local frame = CreateFrame("Frame", "BayzUIQuestProgressWindow", UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    UI:ApplySurface(frame, surface, border)
    if ns.Skin then ns.Skin.Window(frame) end
    ns.GamePad.KeepOnScreen(frame)

    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(54)
    UI:ApplySurface(header, { .087, .134, .203, 1 }, border)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    local accent = fill(header, "ARTWORK", gold)
    accent:SetPoint("TOPLEFT")
    accent:SetPoint("TOPRIGHT")
    accent:SetHeight(3)
    if ns.Skin then ns.Skin.Header(header, accent) end
    setIcon(makeIcon(header, 34, 21, -11), "INV_Misc_Book_11")
    frame.title = label(header, "GameFontNormalLarge", 69, -12, gold, 23)
    local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    close:SetPoint("RIGHT", -7, 0)
    close:SetScript("OnClick", function() frame:Hide() end)
    if type(UISpecialFrames) == "table" then UISpecialFrames[#UISpecialFrames + 1] = frame:GetName() end

    frame.statusPills = {}
    local pillIcons = { "INV_Sword_27", "INV_Misc_ScrollUnrolled01", "INV_BannerPVP_02" }
    for idx = 1, 3 do
        local pill = button(header, 168, 26, function(self)
            if self.key then choose(self.key) end
        end)
        pill:SetPoint("RIGHT", header, "RIGHT", -44 - (3 - idx) * 174, 0)
        setIcon(makeIcon(pill, 16, 8, -5), pillIcons[idx])
        pill.dot = fill(pill, "OVERLAY", gold)
        pill.dot:SetSize(5, 5)
        pill.dot:SetPoint("RIGHT", pill, "RIGHT", -8, 0)
        pill.label:ClearAllPoints()
        pill.label:SetPoint("LEFT", 28, 0)
        pill.label:SetPoint("RIGHT", -16, 0)
        pill.label:SetJustifyH("LEFT")
        pill.label:SetWordWrap(false)
        setSize(pill.label, 11)
        pill:SetScript("OnEnter", function(self)
            if not GameTooltip or not self.info then return end
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(self.info.title or self.info.label or "", gold[1], gold[2], gold[3])
            for _, line in ipairs(self.info.lines or {}) do
                GameTooltip:AddLine(line, white[1], white[2], white[3], true)
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L("PILL_CLICK_HINT"), muted[1], muted[2], muted[3], true)
            GameTooltip:Show()
        end)
        pill:SetScript("OnLeave", function(self)
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        frame.statusPills[idx] = pill
    end

    local home = CreateFrame("Frame", nil, frame)
    home:SetAllPoints()
    frame.homePane = home
    frame.filters = {}
    local rail = CreateFrame("Frame", nil, home, "BackdropTemplate")
    rail:SetPoint("TOPLEFT", 18, -70)
    rail:SetPoint("BOTTOMLEFT", 18, 16)
    rail:SetWidth(185)
    UI:ApplySurface(rail, cardColor, border)
    if ns.Skin then ns.Skin.Card(rail) end
    frame.navTitle = label(rail, "GameFontNormal", 13, -12, gold, 14)
    for index, entry in ipairs(filters) do
        local key = entry[1]
        local control = button(rail, 161, 34, function()
            filter = key
            frame.grid:SetVerticalScroll(0)
            refresh()
        end)
        control:SetPoint("TOPLEFT", 12, -36 - (index - 1) * 39)
        control.label:ClearAllPoints()
        control.label:SetPoint("LEFT", 38, 0)
        control.label:SetPoint("RIGHT", -28, 0)
        control.label:SetJustifyH("LEFT")
        control.label:SetWordWrap(false)
        setSize(control.label, 12)
        control.count = UI:CreateLabel(control, "GameFontHighlightSmall", "RIGHT", control, "RIGHT", -7, 0, muted)
        setIcon(makeIcon(control, 18, 11, -8), entry[2])
        frame.filters[key] = control
    end
    frame.gearShortcut = button(rail, 161, 34, function() choose("gear") end)
    frame.gearShortcut:SetPoint("TOPLEFT", 12, -44 - #filters * 39)
    frame.gearShortcut.label:ClearAllPoints()
    frame.gearShortcut.label:SetPoint("LEFT", 42, 0)
    setIcon(makeIcon(frame.gearShortcut, 20, 11, -7), "INV_Chest_Plate01")

    local search = CreateFrame("EditBox", nil, home, "BackdropTemplate")
    search:SetPoint("TOPLEFT", LIST_LEFT, -70)
    search:SetSize(474, 29)
    search:SetFontObject(GameFontHighlight)
    search:SetTextInsets(12, 12, 0, 0)
    search:SetAutoFocus(false)
    search:SetMaxLetters(64)
    UI:ApplySurface(search, buttonColor, border)
    if ns.Skin then ns.Skin.Input(search) end
    frame.searchHint = label(search, "GameFontHighlight", 12, -7, muted, 12)
    frame.searchClear = button(home, 66, 29, function() search:SetText(""); search:ClearFocus() end)
    frame.searchClear:SetPoint("LEFT", search, "RIGHT", 6, 0)
    frame.searchCount = UI:CreateLabel(home, "GameFontHighlightSmall", "RIGHT", frame.searchClear, "RIGHT", 153, 0, muted)
    search:SetScript("OnTextChanged", function(self)
        searchQuery = string.lower((self:GetText() or ""):match("^%s*(.-)%s*$"))
        frame.grid:SetVerticalScroll(0)
        refresh()
    end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame.search = search

    local feature = button(home, LIST_WIDTH, 90, function(self) choose(self.key, self.questID) end)
    UI:ApplySurface(feature, paper, { .83, .65, .38 })
    feature:SetPoint("TOPLEFT", LIST_LEFT, -106)
    local plaque = CreateFrame("Frame", nil, feature, "BackdropTemplate")
    plaque:SetSize(49, 49)
    plaque:SetPoint("TOPLEFT", 12, -13)
    UI:ApplySurface(plaque, { .17, .125, .081, 1 }, { .59, .42, .23 })
    feature.icon = makeIcon(plaque, 43, 3, -3)
    feature.kicker = label(feature, "GameFontNormal", 71, -8, inkSoft, 13)
    feature.heading = label(feature, "GameFontNormalLarge", 71, -23, ink, 21)
    feature.heading:SetWidth(LIST_WIDTH - 218)
    feature.heading:SetJustifyH("LEFT")
    feature.heading:SetWordWrap(false)
    feature.summary = label(feature, "GameFontHighlight", 71, -48, ink, 15)
    feature.where = label(feature, "GameFontHighlight", 71, -65, inkSoft, 12)
    feature.where:ClearAllPoints()
    feature.where:SetPoint("TOPLEFT", feature.summary, "BOTTOMLEFT", 0, -3)
    feature.resetDate = label(feature, "GameFontHighlight", 71, -81, ink, 12)
    feature.resetDate:SetWidth(450)
    feature.resetDate:SetJustifyH("LEFT")
    feature.resetDate:SetWordWrap(false)
    feature.summary:SetWidth(LIST_WIDTH - 194)
    feature.where:SetWidth(LIST_WIDTH - 194)
    feature.summary:SetJustifyH("LEFT")
    feature.where:SetJustifyH("LEFT")
    feature.summary:SetWordWrap(true)
    feature.where:SetWordWrap(true)
    feature.status = UI:CreateLabel(feature, "GameFontNormal", "TOPRIGHT", feature, "TOPRIGHT", -13, -10, inkSoft)
    setSize(feature.status, 13)
    feature.open = UI:CreateLabel(feature, "GameFontNormal", "BOTTOMRIGHT", feature, "BOTTOMRIGHT", -13, 9, ink)
    setSize(feature.open, 13)
    frame.feature = feature
    frame.empty = label(home, "GameFontHighlight", LIST_LEFT, -115, muted, 15)
    frame.empty:SetWidth(LIST_WIDTH)
    frame.empty:SetJustifyH("LEFT")
    frame.listTitle = label(home, "GameFontNormal", LIST_LEFT, -275, gold, 14)
    frame.listTitle:ClearAllPoints()
    frame.listTitle:SetPoint("TOPLEFT", feature, "BOTTOMLEFT", 0, -7)
    frame.grid, frame.gridContent = makeScroll(home, 108, 16, LIST_LEFT)
    frame.cards = {}

    local detail = CreateFrame("Frame", nil, frame)
    detail:SetAllPoints()
    frame.detailPane = detail
    frame.back = button(detail, 123, 26, function() choose(HOME) end)
    frame.back:SetPoint("TOPLEFT", 18, -59)
    frame.favorite = button(detail, 136, 26, function() P.ToggleFavorite(tab); refresh() end)
    frame.favorite:SetPoint("TOPRIGHT", -18, -59)
    frame.plan = button(detail, 177, 26, function() P.TogglePlan(tab, chainTarget()); refresh() end)
    local overview = CreateFrame("Frame", nil, detail, "BackdropTemplate")
    overview:SetPoint("TOPLEFT", 18, -91)
    overview:SetPoint("TOPRIGHT", -18, -91)
    overview:SetHeight(81)
    frame.overview = overview
    UI:ApplySurface(overview, cardColor, border)
    if ns.Skin then ns.Skin.Card(overview) end
    frame.detailIcon = makeIcon(overview, 32, 13, -9)
    frame.detailTitle = label(overview, "GameFontNormalLarge", 57, -9, white, 18)
    frame.detailTitle:SetWidth(WIDTH - 348)
    frame.detailTitle:SetJustifyH("LEFT")
    frame.detailTitle:SetWordWrap(false)
    frame.detailStatus = UI:CreateLabel(overview, "GameFontHighlight", "TOPRIGHT", overview, "TOPRIGHT", -126, -10, gold)
    setSize(frame.detailStatus, 13)
    frame.fraction = UI:CreateLabel(overview, "GameFontHighlightSmall", "TOPRIGHT", overview, "TOPRIGHT", -126, -28, white)
    frame.detailBar = makeMeter(overview, WIDTH - 120, 57, -75)
    frame.detailBar.background:ClearAllPoints()
    frame.detailBar.background:SetPoint("BOTTOMLEFT", 57, 7)
    frame.actionLabel = guideText(overview, 57, -34, gold, 15)
    frame.actionLabel:SetWidth(WIDTH - 246)
    frame.locationHint = guideText(overview, 57, -53, muted, 12)
    frame.locationHint:ClearAllPoints()
    frame.locationHint:SetPoint("TOPLEFT", frame.actionLabel, "BOTTOMLEFT", 0, -3)
    frame.locationHint:SetWidth(WIDTH - 132)
    frame.location = button(overview, 101, 25, function() openMap() end)
    frame.location:SetPoint("TOPRIGHT", -12, -8)

    local cratePopup
    local function toggleCratePopup()
        if not cratePopup then
            cratePopup = CreateFrame("Frame", "BayzUIQuestSupplyCratePopup", frame, "BackdropTemplate")
            cratePopup:SetSize(460, 220)
            cratePopup:SetPoint("CENTER", frame, "CENTER", 0, 10)
            cratePopup:SetFrameStrata("FULLSCREEN_DIALOG")
            cratePopup:EnableMouse(true)
            UI:ApplySurface(cratePopup, surface, gold)
            if ns.Skin then ns.Skin.Window(cratePopup) end
            cratePopup.title = label(cratePopup, "GameFontNormal", 14, -12, gold, 14)
            local closeBtn = CreateFrame("Button", nil, cratePopup, "UIPanelCloseButton")
            closeBtn:SetPoint("TOPRIGHT", -4, -4)
            closeBtn:SetScript("OnClick", function() cratePopup:Hide() end)
            cratePopup.rows = {}
            cratePopup:Hide()
        end
        if cratePopup:IsShown() then cratePopup:Hide(); return end
        cratePopup.title:SetText(L("UNDERMINE_CRATE_TITLE"))
        local drops = P.UndermineCrateDrops and P.UndermineCrateDrops() or {}
        local isKo = ns:L("PROGRESS_LANGUAGE") == "ko"
        local y = -42
        for i, d in ipairs(drops) do
            local r = cratePopup.rows[i]
            if not r then
                r = label(cratePopup, "GameFontHighlight", 16, y, white, 12)
                r:SetWidth(428)
                r:SetJustifyH("LEFT")
                r:SetWordWrap(true)
                cratePopup.rows[i] = r
            end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 16, y)
            r:SetText("|cfff5cc82" .. (d.rate or "") .. "|r  " .. (isKo and d.ko or d.en))
            r:Show()
            y = y - 36
        end
        for i = #drops + 1, #cratePopup.rows do cratePopup.rows[i]:Hide() end
        cratePopup:SetHeight(math.max(160, -y + 18))
        cratePopup:Show()
    end
    frame.crateBtn = button(overview, 134, 25, toggleCratePopup)
    frame.crateBtn:SetPoint("TOPRIGHT", frame.location, "BOTTOMRIGHT", 0, -4)
    frame.crateBtn:Hide()

    local pvpRing = CreateFrame("Frame", nil, overview, "BackdropTemplate")
    pvpRing:SetSize(42, 42)
    pvpRing:SetPoint("TOPRIGHT", frame.location, "TOPLEFT", -10, -2)
    UI:ApplySurface(pvpRing, chosenColor, gold)
    local okCd, cd = pcall(CreateFrame, "Cooldown", nil, pvpRing, "CooldownFrameTemplate")
    if okCd and cd then
        cd:SetAllPoints(pvpRing)
        if cd.SetDrawEdge then pcall(cd.SetDrawEdge, cd, false) end
        pvpRing.cd = cd
    end
    pvpRing.rankText = UI:CreateLabel(pvpRing, "GameFontNormal", "CENTER", pvpRing, "CENTER", 0, 5, gold)
    setSize(pvpRing.rankText, 12)
    pvpRing.pctText = UI:CreateLabel(pvpRing, "GameFontHighlightSmall", "CENTER", pvpRing, "CENTER", 0, -9, white)
    setSize(pvpRing.pctText, 10)
    pvpRing:Hide()
    frame.pvpRankRing = pvpRing

    local resetBar = CreateFrame("Frame", nil, overview, "BackdropTemplate")
    resetBar:SetPoint("BOTTOMLEFT", 57, 12)
    resetBar:SetPoint("BOTTOMRIGHT", -13, 12)
    resetBar:SetHeight(21)
    UI:ApplySurface(resetBar, chosenColor, { .42, .33, .22 })
    if ns.Skin then ns.Skin.Input(resetBar) end
    resetBar.when = UI:CreateLabel(resetBar, "GameFontHighlight", "LEFT", resetBar, "LEFT", 10, 0, gold)
    resetBar.remaining = UI:CreateLabel(resetBar, "GameFontHighlightSmall", "RIGHT", resetBar, "RIGHT", -10, 0, white)
    setSize(resetBar.when, 12)
    setSize(resetBar.remaining, 11)
    frame.resetBar = resetBar

    frame.actions = {}
    for index, key in ipairs(modes) do
        local control = button(detail, 126, 27, function()
            notice = key == "PROCEED" and tab ~= "gear" and P.Proceed(P.Goal(tab, chainTarget())) or nil
            mode, locationMessage = key, nil
            frame.detail:SetVerticalScroll(0)
            frame.stepScroll:SetVerticalScroll(0)
            if tab == "gear" and key == "PROCEED" then requestGearScan() else refresh() end
        end)
        control:SetPoint("TOPLEFT", overview, "BOTTOMLEFT", (index - 1) * 135, -7)
        frame.actions[key] = control
    end
    frame.chainControls = CreateFrame("Frame", nil, detail)
    frame.chainControls:SetPoint("TOPRIGHT", -165, -59)
    frame.chainControls:SetSize(243, 27)
    frame.selected = button(frame.chainControls, 141, 27, function()
        target = P.SelectedQuest()
        notice, mode, locationMessage, page = nil, nil, nil, 1
        frame.detail:SetVerticalScroll(0)
        frame.stepScroll:SetVerticalScroll(0)
        refresh()
    end)
    frame.selected:SetPoint("LEFT")
    frame.stop = button(frame.chainControls, 94, 27, function() P.StopFollowing(); notice = nil; refresh() end)
    frame.stop:SetPoint("RIGHT")

    frame.detail, frame.detailContent = makeScroll(detail, 251, 16)
    frame.detail:ClearAllPoints()
    frame.detail:SetPoint("TOPLEFT", frame.actions.PROCEED, "BOTTOMLEFT", 4, -7)
    frame.detail:SetPoint("BOTTOMRIGHT", -33, 16)
    frame.guide, frame.checklist, frame.nextCard, frame.rewardCard, frame.relatedCard = makeGuide(frame.detailContent)

    local gear = CreateFrame("Frame", nil, frame.detailContent)
    gear:SetPoint("TOPLEFT")
    gear:SetSize(GUIDE_WIDTH, 1)
    gear.roles, gear.rows = {}, {}
    gear.scan = button(gear, 124, 25, requestGearScan)
    gear.scan:SetPoint("TOPRIGHT", -144, -4)
    gear.open = button(gear, 132, 25, function()
        if P.OpenGearAdvisor() then frame:Hide() end
    end)
    gear.open:SetPoint("TOPRIGHT", 0, -4)
    gear.message = guideText(gear, 2, -33, muted, 12)
    gear.message:SetWidth(GUIDE_WIDTH - 4)
    gear.help = guideText(gear, 2, -57, muted, 12)
    gear.help:ClearAllPoints()
    gear.help:SetPoint("TOPLEFT", gear.message, "BOTTOMLEFT", 0, -5)
    gear.help:SetWidth(GUIDE_WIDTH - 4)
    frame.gearPane = gear

    local routes = CreateFrame("Frame", nil, frame.detailContent)
    routes:SetSize(GUIDE_WIDTH, 28)
    routes.links = {}
    for index, entry in ipairs({{"weekly", "WEEKLY"}, {"undermine", "UNDERMINE"}, {"raids", "RAIDS"}}) do
        local targetKey = entry[1]
        local control = button(routes, 165, 26, function() choose(targetKey) end)
        control:SetPoint("TOPLEFT", (index - 1) * 174, 0)
        routes.links[entry[2]] = control
    end
    frame.gearRouteButtons = routes

    frame.jump = button(detail, 124, 27, function()
        frame.jumpRequested = true
        refresh()
    end)
    frame.jump:SetPoint("TOPRIGHT", overview, "BOTTOMRIGHT", 0, -7)
    frame.stepScroll, frame.stepsContent = makeScroll(detail, 249, 47)
    frame.stepScroll:ClearAllPoints()
    frame.stepScroll:SetPoint("TOPLEFT", frame.actions.PROCEED, "BOTTOMLEFT", 4, -7)
    frame.stepScroll:SetPoint("BOTTOMRIGHT", -33, 47)
    frame.steps = {}
    frame.emptySteps = label(frame.stepsContent, "GameFontHighlight", 8, -9, muted)
    local pager = CreateFrame("Frame", nil, detail)
    pager:SetPoint("BOTTOMLEFT", 18, 11)
    pager:SetPoint("BOTTOMRIGHT", -32, 11)
    pager:SetHeight(26)
    frame.pager = pager
    frame.pageText = UI:CreateLabel(pager, "GameFontHighlightSmall", "CENTER", pager, "CENTER", 0, 0, muted)
    frame.previous = button(pager, 100, 26, function()
        page = math.max(1, page - 1)
        frame.stepScroll:SetVerticalScroll(0)
        refresh()
    end)
    frame.previous:SetPoint("LEFT")
    frame.next = button(pager, 100, 26, function()
        page = page + 1
        frame.stepScroll:SetVerticalScroll(0)
        refresh()
    end)
    frame.next:SetPoint("RIGHT")

    if C_Timer and C_Timer.NewTicker then
        local timer
        frame:SetScript("OnShow", function() timer = C_Timer.NewTicker(30, refresh) end)
        frame:SetScript("OnHide", function()
            if timer then timer:Cancel(); timer = nil end
        end)
    end
    return frame
end

function P.Open(section, questID)
    if not panel then panel = createPanel() end
    if panel:IsShown() and not section then panel:Hide(); return end
    if section == "chain" then target = questID or P.FollowedChain() or P.SelectedQuest() end
    tab, mode, notice, locationMessage, page = section or HOME, nil, nil, nil, 1
    panel.grid:SetVerticalScroll(0)
    panel.detail:SetVerticalScroll(0)
    panel.stepScroll:SetVerticalScroll(0)
    panel:Show()
    P.RequestRaidInfo()
    if tab == "gear" then requestGearScan() else refresh() end
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "BAG_UPDATE_DELAYED", "QUEST_LOG_UPDATE", "QUEST_DATA_LOAD_RESULT", "QUEST_ACCEPTED", "QUEST_TURNED_IN",
    "UPDATE_FACTION", "CURRENCY_DISPLAY_UPDATE", "PLAYER_LEVEL_UP", "GOSSIP_SHOW", "CALENDAR_UPDATE_EVENT_LIST",
    "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "UPDATE_INSTANCE_INFO", "PLAYER_EQUIPMENT_CHANGED",
    "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "PLAYER_REGEN_ENABLED",
    "UPDATE_BATTLEFIELD_STATUS", "PLAYER_PVP_KILLS_CHANGED", "PLAYER_PVP_RANK_CHANGED", "PLAYER_ENTERING_WORLD",
    "BOSS_KILL", "ENCOUNTER_END",
}) do
    pcall(events.RegisterEvent, events, event)
end
local refreshPending
events:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_ENTERING_WORLD" then P.RequestRaidInfo() end
    P.GameEvent(event, ...)
    if not (panel and panel:IsShown()) then return end
    if tab == "gear" and mode ~= "REWARDS" then
        if event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_LEVEL_UP"
            or event == "PLAYER_TALENT_UPDATE" or event == "CHARACTER_POINTS_CHANGED"
            or (event == "PLAYER_REGEN_ENABLED" and panel.gearStatus == "GEAR_COMBAT") then
            requestGearScan()
            return
        end
        if event == "ITEM_DATA_LOAD_RESULT" or event == "GET_ITEM_INFO_RECEIVED" then return end
    end
    if refreshPending then return end
    if not (C_Timer and C_Timer.After) then refresh(); return end
    refreshPending = true
    C_Timer.After(.1, function()
        refreshPending = nil
        refresh()
    end)
end)

do
    local LAUNCHER_ICON = "Interface\\AddOns\\BayzUI-Quest\\Media\\Icon"
    local LAUNCHER_SIZE = 36
    local launcherBtn
    local grabDX, grabDY = 0, 0

    local function placeLauncher()
        if not launcherBtn or launcherBtn.dragging then return end
        local savedDB = ns:InitializeDatabase()
        local gp = _G.BayzUI_GamePad or ns.GamePad
        launcherBtn:SetScale(1)
        launcherBtn:ClearAllPoints()
        local pos = savedDB and savedDB.todayIconPos
        local uiW = (UIParent and UIParent:GetWidth()) or 1920
        local uiH = (UIParent and UIParent:GetHeight()) or 1080
        if uiW < 100 then uiW = 1920 end
        if uiH < 100 then uiH = 1080 end
        local half = LAUNCHER_SIZE * 0.5
        if type(pos) == "table" then
            if type(pos[1]) == "number" and type(pos[2]) == "number" then
                if gp and gp.MarkLauncherCustom then gp.MarkLauncherCustom(launcherBtn) end
                local x = math.max(half, math.min(uiW - half, pos[1]))
                local y = math.max(half, math.min(uiH - half, pos[2]))
                launcherBtn:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
                return
            elseif type(pos[1]) == "string" and type(pos[3]) == "number" and type(pos[4]) == "number" then
                if gp and gp.MarkLauncherCustom then gp.MarkLauncherCustom(launcherBtn) end
                local ok = pcall(launcherBtn.SetPoint, launcherBtn, pos[1], UIParent, type(pos[2]) == "string" and pos[2] or pos[1], pos[3], pos[4])
                if ok then return end
            end
        end
        if gp and gp.PlaceLauncherDefault then
            gp.PlaceLauncherDefault(launcherBtn)
            return
        end
        launcherBtn:SetPoint("RIGHT", UIParent, "RIGHT", -260, 160)
    end

    local function saveLauncherPos(self)
        local savedDB = ns:InitializeDatabase()
        local cx, cy = self:GetCenter()
        if cx and cy then
            cx, cy = math.floor(cx + 0.5), math.floor(cy + 0.5)
            local gp = _G.BayzUI_GamePad or ns.GamePad
            if gp and gp.SnapLauncher then cx, cy = gp.SnapLauncher(self, cx, cy) end
            cx, cy = math.floor(cx + 0.5), math.floor(cy + 0.5)
            self:ClearAllPoints()
            self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
            savedDB.todayIconPos = { cx, cy }
        end
    end

    local function ensureLauncher()
        if launcherBtn then return launcherBtn end
        launcherBtn = CreateFrame("Button", "BayzUIQuestTodayIcon", UIParent)
        launcherBtn:SetSize(LAUNCHER_SIZE, LAUNCHER_SIZE)
        launcherBtn:SetScale(1)
        launcherBtn:SetFrameStrata("MEDIUM")
        launcherBtn:SetFrameLevel(20)
        launcherBtn:SetClampedToScreen(true)
        launcherBtn:SetMovable(true)
        launcherBtn:EnableMouse(true)
        launcherBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        launcherBtn:RegisterForDrag("LeftButton")

        local icon = launcherBtn:CreateTexture(nil, "ARTWORK")
        icon:SetTexture(LAUNCHER_ICON)
        icon:SetAllPoints()
        launcherBtn.icon = icon

        local hl = launcherBtn:CreateTexture(nil, "HIGHLIGHT")
        hl:SetTexture(LAUNCHER_ICON)
        hl:SetAllPoints()
        hl:SetBlendMode("ADD")
        hl:SetAlpha(0.35)
        launcherBtn.hl = hl
        local gpInit = _G.BayzUI_GamePad or ns.GamePad
        if gpInit and gpInit.RegisterLauncher then
            gpInit.RegisterLauncher(launcherBtn, 1, {
                save = function(x, y)
                    local savedDB = ns:InitializeDatabase()
                    savedDB.todayIconPos = { x, y }
                end,
                reset = function()
                    local savedDB = ns:InitializeDatabase()
                    savedDB.todayIconPos = nil
                end,
            })
        end

        launcherBtn:SetScript("OnDragStart", function(self)
            local gp = _G.BayzUI_GamePad or ns.GamePad
            if gp and gp.BeginLauncherDrag then
                gp.BeginLauncherDrag(self)
            end
        end)
        launcherBtn:SetScript("OnDragStop", function(self)
            local gp = _G.BayzUI_GamePad or ns.GamePad
            if gp and gp.EndLauncherDrag then
                gp.EndLauncherDrag(self)
            end
        end)
        launcherBtn:SetScript("OnHide", function(self)
            if not self.dragging then return end
            local gp = _G.BayzUI_GamePad or ns.GamePad
            if gp and gp.EndLauncherDrag then
                gp.EndLauncherDrag(self)
            end
        end)
        launcherBtn:SetScript("OnClick", function(self, buttonName)
            if self.dragging then return end
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            if buttonName == "RightButton" then
                if ns.ToggleSettings then ns:ToggleSettings() end
            else
                P.Open()
            end
        end)
        launcherBtn:SetScript("OnEnter", function(self)
            if self.dragging or not GameTooltip then return end
            local cx = self:GetCenter() or 0
            local sw = (UIParent and UIParent:GetWidth()) or 1920
            GameTooltip:SetOwner(self, cx < (sw * 0.5) and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
            GameTooltip:SetText("BayzUI - Quest", ns.Theme.accent[1], ns.Theme.accent[2], ns.Theme.accent[3])
            GameTooltip:AddLine(ns:L("TT_TODAY_ICON_LCLICK"), ns.Theme.text[1], ns.Theme.text[2], ns.Theme.text[3], true)
            GameTooltip:AddLine(ns:L("TRACKER_TT_HEADER_RCLICK"), ns.Theme.muted[1], ns.Theme.muted[2], ns.Theme.muted[3], true)
            GameTooltip:AddLine(ns:L("TT_DRAG_MOVE"), ns.Theme.muted[1], ns.Theme.muted[2], ns.Theme.muted[3], true)
            GameTooltip:Show()
        end)
        launcherBtn:SetScript("OnLeave", function(self)
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        return launcherBtn
    end

    function ns:UpdateTodayLauncher()
        local savedDB = self:InitializeDatabase()
        if savedDB.todayIcon == false then
            if launcherBtn then
                if GameTooltip and GameTooltip:IsOwned(launcherBtn) then GameTooltip:Hide() end
                launcherBtn:Hide()
            end
            return
        end
        ensureLauncher()
        placeLauncher()
        launcherBtn:Show()
    end

    function ns:ResetTodayLauncherPosition()
        local savedDB = self:InitializeDatabase()
        savedDB.todayIconPos = nil
        if launcherBtn then placeLauncher() end
    end

    local launcherInit = CreateFrame("Frame")
    launcherInit:RegisterEvent("PLAYER_LOGIN")
    launcherInit:RegisterEvent("PLAYER_ENTERING_WORLD")
    launcherInit:SetScript("OnEvent", function()
        ns:UpdateTodayLauncher()
    end)
end
