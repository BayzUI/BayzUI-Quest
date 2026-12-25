local _, ns = ...
local P, UI = ns.Progress, ns.UIKit
local panel, tab, mode, target, notice, locationMessage
local filter, page, searchQuery = "all", 1, ""
local PAGE_SIZE = 20
local gearRole, gearScanToken = 1, 0
local undermineFilter, expandedDungeons, undermineResetConfirm, undermineResetTimer = "all", {}, false, nil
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
local ivory = { .94, .92, .86 }
local skyMuted = { .68, .77, .85 }
local muted = { .73, .77, .80 }
local gold = { .98, .79, .49 }
local border = { .24, .31, .39 }
local surface = { .052, .075, .112, .99 }
local cardColor = { .074, .111, .160, .99 }
local heroColor = { .092, .138, .206, .99 }
local heroHover = { .112, .165, .242, .99 }
local heroBorder = { .78, .61, .31, .95 }
local heroHoverBorder = { 1, .84, .48, 1 }
local buttonColor = { .105, .153, .210, 1 }
local chosenColor = { .235, .184, .115, 1 }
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
    local look = rawget(_G, "BayzUILook")
    local path, _, flags = font:GetFont()
    if look and look.Text then
        local kind = (flags and flags:find("OUTLINE", 1, true)) and "outline" or "none"
        look.Text(font, kind, { height = pixels })
    elseif path then
        font:SetFont(path, pixels, flags)
    end
    return font
end

local function label(parent, template, x, y, tint, pixels)
    local font = UI:CreateLabel(parent, template, "TOPLEFT", x, y, nil, nil, tint)
    return pixels and setSize(font, pixels) or font
end

local function button(parent, width, height, onClick, tone)
    local control = CreateFrame("Button", nil, parent, "BackdropTemplate")
    control:SetSize(width, height)
    control.label = UI:CreateLabel(control, "GameFontHighlight", "CENTER", control, "CENTER", 0, 0, white)
    setSize(control.label, 13)
    UI:ApplySurface(control, buttonColor, border)
    if ns.Skin then ns.Skin.Button(control, tone) end
    if not ns.Skin then
        local highlight = fill(control, "HIGHLIGHT", { .97, .83, .59, .08 })
        highlight:SetAllPoints()
    end
    if onClick then control:SetScript("OnClick", onClick) end
    return control
end

local function styleStatusBadge(badge, labelFS, textStr, tint, minW, maxW)
    tint = tint or muted
    labelFS:SetText(textStr or "")
    colorText(labelFS, tint)
    local textW = (labelFS.GetUnboundedStringWidth and labelFS:GetUnboundedStringWidth()) or labelFS:GetStringWidth() or 48
    local w = math.max(minW or 66, math.min(maxW or 124, math.ceil(textW + 16)))
    badge:SetWidth(w)
    UI:ApplySurface(badge,
        { tint[1] * 0.16 + 0.04, tint[2] * 0.16 + 0.04, tint[3] * 0.16 + 0.04, 0.94 },
        { tint[1], tint[2], tint[3], 0.85 })
end

local function attachHoverRim(frame, color)
    color = color or gold
    local edges = {}
    local function mk(a, b, horiz)
        local t = frame:CreateTexture(nil, "OVERLAY", nil, 5)
        t:SetColorTexture(color[1], color[2], color[3], color[4] or 0.78)
        t:SetPoint(a, frame, a, 0, 0)
        t:SetPoint(b, frame, b, 0, 0)
        if horiz then t:SetHeight(1) else t:SetWidth(1) end
        t:Hide()
        edges[#edges + 1] = t
    end
    mk("TOPLEFT", "TOPRIGHT", true)
    mk("BOTTOMLEFT", "BOTTOMRIGHT", true)
    mk("TOPLEFT", "BOTTOMLEFT", false)
    mk("TOPRIGHT", "BOTTOMRIGHT", false)
    frame:HookScript("OnEnter", function()
        for i = 1, #edges do edges[i]:Show() end
    end)
    frame:HookScript("OnLeave", function()
        for i = 1, #edges do edges[i]:Hide() end
    end)
    return edges
end

local function buttonState(control, title, active, disabled)
    control.label:SetText(title)
    control:SetEnabled(not disabled)
    UI:ApplySurface(control, active and chosenColor or buttonColor, active and gold or border)
    if ns.Skin then ns.Skin.Select(control, active) end
    colorText(control.label, disabled and muted or (active and gold or white))
end

local function safeTextWidth(fs, fallback)
    if not fs then return fallback or 40 end
    local w = (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or (fs.GetStringWidth and fs:GetStringWidth()) or nil
    if type(w) == "number" and w > 0 then return w end
    return fallback or 40
end

local function setSingleLine(fs)
    fs:SetWordWrap(false)
    if fs.SetMaxLines then pcall(fs.SetMaxLines, fs, 1) end
    return fs
end

local function toneColor(tone)
    if tone == "GOLD" then return gold end
    return statuses[tone] or muted
end

local function setToneButton(control, title, tone, disabled)
    control.label:SetText(title or "")
    control:SetEnabled(not disabled)
    local skinTone = (tone == "gold" or tone == "green" or tone == "red" or tone == "blue") and tone or "steel"
    local bg, bd, fg = buttonColor, border, white
    if skinTone == "gold" then
        bg, bd, fg = { .22, .17, .09, .98 }, { .90, .69, .29, .95 }, { 1, .89, .62 }
    elseif skinTone == "green" then
        bg, bd, fg = { .11, .21, .165, .98 }, { .34, .78, .59, .95 }, { .70, .96, .82 }
    elseif skinTone == "red" then
        bg, bd, fg = { .227, .110, .118, .98 }, { .878, .388, .361, .95 }, { 1, .92, .91 }
    elseif skinTone == "blue" then
        bg, bd, fg = { .114, .188, .235, .98 }, { .294, .784, .910, .95 }, { .80, .94, 1 }
    end
    UI:ApplySurface(control, bg, bd)
    if ns.Skin and ns.Skin.Button then ns.Skin.Button(control, skinTone) end
    colorText(control.label, disabled and muted or fg)
    if control.SetAlpha then control:SetAlpha(disabled and 0.6 or 1) end
end

local function fitButtonWidth(control, minW, maxW, pad)
    local w = math.max(minW or 60, math.min(maxW or 180, math.ceil(safeTextWidth(control.label, 40) + (pad or 24))))
    control:SetWidth(w)
    return w
end

local function getItemIcon(itemID)
    if not itemID then return nil end
    if C_Item and C_Item.GetItemIconByID then
        local ok, tex = pcall(C_Item.GetItemIconByID, itemID)
        if ok and tex then return tex end
    end
    if type(GetItemIcon) == "function" then
        local ok, tex = pcall(GetItemIcon, itemID)
        if ok and tex then return tex end
    end
    return nil
end

local function cancelUndermineResetConfirm()
    undermineResetConfirm = false
    if undermineResetTimer then
        if undermineResetTimer.Cancel then pcall(undermineResetTimer.Cancel, undermineResetTimer) end
        undermineResetTimer = nil
    end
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
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetPoint("TOPLEFT", left, -top)
    scroll:SetPoint("BOTTOMRIGHT", -33, bottom)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - left - 33, 1)
    scroll:SetScrollChild(content)

    local track = CreateFrame("Button", nil, scroll, BackdropTemplateMixin and "BackdropTemplate" or nil)
    track:SetWidth(8)
    track:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -1)
    track:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 1)
    track:SetFrameLevel((scroll:GetFrameLevel() or 1) + 10)
    UI:ApplySurface(track, { .047, .067, .090, .92 }, { border[1], border[2], border[3], .72 })
    local trackBg = fill(track, "BACKGROUND", { .055, .078, .105, .90 })
    trackBg:SetPoint("TOPLEFT", 1, -1)
    trackBg:SetPoint("BOTTOMRIGHT", -1, 1)
    track:EnableMouse(true)
    track:EnableMouseWheel(true)
    track:Hide()

    local thumb = CreateFrame("Button", nil, track)
    thumb:SetHeight(28)
    thumb:SetPoint("TOPLEFT", track, "TOPLEFT", 1, -1)
    thumb:SetPoint("TOPRIGHT", track, "TOPRIGHT", -1, -1)
    thumb:EnableMouse(true)
    thumb:EnableMouseWheel(true)
    local thumbTex = fill(thumb, "ARTWORK", { border[1] * 1.4, border[2] * 1.4, border[3] * 1.4, .92 })
    thumbTex:SetAllPoints(thumb)
    thumb.tex = thumbTex

    if ns.Skin and type(ns.Skin.Scroll) == "function" then
        pcall(ns.Skin.Scroll, trackBg, thumbTex)
        trackBg:ClearAllPoints()
        trackBg:SetPoint("TOPLEFT", track, "TOPLEFT", 1, -1)
        trackBg:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", -1, 1)
        thumbTex:ClearAllPoints()
        thumbTex:SetAllPoints(thumb)
        thumbTex:SetAlpha(.72)
    end

    local origSetVerticalScroll = scroll.SetVerticalScroll
    local currentOffset = 0

    local function maxScrollRange()
        local viewH = (scroll.GetHeight and scroll:GetHeight()) or 0
        local contentH = (content.GetHeight and content:GetHeight()) or 0
        local range = math.max(0, contentH - viewH)
        if range <= 0 and scroll.GetVerticalScrollRange then
            local ok, r = pcall(scroll.GetVerticalScrollRange, scroll)
            if ok and type(r) == "number" and r > 0 then range = r end
        end
        return range, viewH, math.max(contentH, viewH + range)
    end

    local function syncScrollBar()
        local maxRange, viewH, contentH = maxScrollRange()
        if maxRange <= 1 then
            currentOffset = 0
            if origSetVerticalScroll then pcall(origSetVerticalScroll, scroll, 0) end
            track:Hide()
            return
        end
        if currentOffset < 0 then currentOffset = 0 elseif currentOffset > maxRange then currentOffset = maxRange end
        if origSetVerticalScroll then pcall(origSetVerticalScroll, scroll, currentOffset) end
        track:Show()
        local trackH = math.max(24, (track.GetHeight and track:GetHeight()) or viewH)
        local usableH = math.max(20, trackH - 2)
        local thumbH = math.max(22, math.min(usableH, math.floor((math.max(1, viewH) / math.max(1, contentH)) * usableH + 0.5)))
        thumb:SetHeight(thumbH)
        local travel = math.max(0, usableH - thumbH)
        local yOff = -1 - math.floor((currentOffset / maxRange) * travel + 0.5)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPLEFT", track, "TOPLEFT", 1, yOff)
        thumb:SetPoint("TOPRIGHT", track, "TOPRIGHT", -1, yOff)
    end

    local function setScroll(offset)
        local maxRange = maxScrollRange()
        offset = tonumber(offset) or 0
        if offset < 0 then offset = 0 elseif offset > maxRange then offset = maxRange end
        currentOffset = offset
        if origSetVerticalScroll then pcall(origSetVerticalScroll, scroll, offset) end
        syncScrollBar()
    end

    local function onWheel(_, delta)
        local maxRange = maxScrollRange()
        if maxRange <= 1 then return end
        setScroll(currentOffset - (delta > 0 and 44 or -44))
    end

    scroll.SetVerticalScroll = function(_, offset) setScroll(offset) end
    if scroll.GetVerticalScroll then
        local origGet = scroll.GetVerticalScroll
        scroll.GetVerticalScroll = function(self)
            local ok, v = pcall(origGet, self)
            if ok and type(v) == "number" then return v end
            return currentOffset
        end
    else
        scroll.GetVerticalScroll = function() return currentOffset end
    end

    local origContentSetHeight = content.SetHeight
    if type(origContentSetHeight) == "function" then
        content.SetHeight = function(self, h)
            origContentSetHeight(self, h)
            syncScrollBar()
        end
    end

    scroll:SetScript("OnMouseWheel", onWheel)
    scroll:SetScript("OnSizeChanged", syncScrollBar)
    scroll:SetScript("OnShow", syncScrollBar)
    if scroll.HasScript and scroll:HasScript("OnScrollRangeChanged") then
        scroll:SetScript("OnScrollRangeChanged", syncScrollBar)
    end

    track:SetScript("OnMouseWheel", onWheel)
    track:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" then return end
        local maxRange, viewH = maxScrollRange()
        if maxRange <= 1 or type(GetCursorPosition) ~= "function" then return end
        local _, cy = GetCursorPosition()
        local eff = (self.GetEffectiveScale and self:GetEffectiveScale()) or 1
        if eff <= 0 then eff = 1 end
        local localY = cy / eff
        local thumbTop = (thumb.GetTop and thumb:GetTop()) or 0
        local thumbBot = (thumb.GetBottom and thumb:GetBottom()) or 0
        local pageStep = math.max(48, viewH * 0.8)
        if localY > thumbTop then
            setScroll(currentOffset - pageStep)
        elseif localY < thumbBot then
            setScroll(currentOffset + pageStep)
        end
    end)

    thumb:SetScript("OnMouseWheel", onWheel)
    thumb:SetScript("OnEnter", function()
        thumbTex:SetAlpha(1)
        if not (ns.Skin and type(ns.Skin.Scroll) == "function") then
            thumbTex:SetColorTexture(gold[1], gold[2], gold[3], 1)
        end
    end)
    thumb:SetScript("OnLeave", function(self)
        if self.isDragging then return end
        if ns.Skin and type(ns.Skin.Scroll) == "function" then
            thumbTex:SetAlpha(.72)
        else
            thumbTex:SetColorTexture(border[1] * 1.4, border[2] * 1.4, border[3] * 1.4, .92)
        end
    end)
    thumb:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" or type(GetCursorPosition) ~= "function" then return end
        local maxRange = maxScrollRange()
        if maxRange <= 1 then return end
        self.isDragging = true
        thumbTex:SetAlpha(1)
        local _, startY = GetCursorPosition()
        local startOff = currentOffset
        local eff = (self.GetEffectiveScale and self:GetEffectiveScale()) or 1
        if eff <= 0 then eff = 1 end
        self:SetScript("OnUpdate", function(me)
            local _, curY = GetCursorPosition()
            local dy = (startY - curY) / eff
            local r = maxScrollRange()
            local trackH = (track.GetHeight and track:GetHeight()) or 100
            local thumbH = (me.GetHeight and me:GetHeight()) or 24
            local travel = math.max(1, trackH - thumbH - 2)
            setScroll(startOff + (dy / travel) * r)
        end)
    end)
    local function stopDrag(self)
        self.isDragging = false
        self:SetScript("OnUpdate", nil)
        if ns.Skin and type(ns.Skin.Scroll) == "function" then
            thumbTex:SetAlpha(.72)
        else
            thumbTex:SetColorTexture(border[1] * 1.4, border[2] * 1.4, border[3] * 1.4, .92)
        end
    end
    thumb:SetScript("OnMouseUp", function(self, btn)
        if btn == "LeftButton" then stopDrag(self) end
    end)
    thumb:SetScript("OnHide", stopDrag)

    scroll.scrollBar = track
    scroll.scrollThumb = thumb
    scroll.syncScrollBar = syncScrollBar
    return scroll, content
end

local function makeMeter(parent, width, x, y)
    local background = fill(parent, "ARTWORK", { 0.045, 0.068, 0.098, 0.95 })
    background:SetSize(width, 4)
    background:SetPoint("TOPLEFT", x, y)
    local sheen = fill(parent, "ARTWORK", { 1, 1, 1, 0.07 })
    sheen:SetPoint("TOPLEFT", background, "TOPLEFT", 0, 0)
    sheen:SetPoint("TOPRIGHT", background, "TOPRIGHT", 0, 0)
    sheen:SetHeight(1)
    local meter = parent:CreateTexture(nil, "OVERLAY")
    local look = rawget(_G, "BayzUILook")
    local textured = look and look.FILL and true or false
    if textured then
        meter:SetTexture(look.FILL)
        meter:SetVertexColor(gold[1], gold[2], gold[3], 1)
    else
        meter:SetColorTexture(gold[1], gold[2], gold[3], 1)
    end
    meter:SetPoint("TOPLEFT", background)
    meter:SetSize(1, 4)
    return { background = background, sheen = sheen, meter = meter, width = width, textured = textured }
end

local function showMeter(bar, progress, tint)
    local fraction = progress and progress.total > 0 and progress.count / progress.total
    local visible = fraction ~= nil and fraction ~= false
    bar.background:SetShown(visible)
    if bar.sheen then bar.sheen:SetShown(visible) end
    bar.meter:SetShown(fraction and fraction > 0 or false)
    if fraction then
        bar.meter:SetWidth(math.max(1, math.min(1, fraction) * bar.width))
        if bar.textured then
            bar.meter:SetVertexColor(tint[1], tint[2], tint[3], 1)
        else
            bar.meter:SetColorTexture(tint[1], tint[2], tint[3], 1)
        end
    end
end

local refresh
local requestGearScan
local toggleCratePopup

local function runActionResult(fn)
    if type(fn) ~= "function" then return end
    local hide, msg = fn()
    if hide then
        panel:Hide()
        return
    end
    if msg and msg ~= "" then notice = msg end
    refresh()
end

local function fallbackQuickActions(goal)
    local list = {}
    if P.CanShowLocation and P.CanShowLocation(goal) then
        list[#list + 1] = {
            id = "map",
            label = L("LOCATION_BUTTON"),
            tone = "gold",
            run = function()
                local msg, marked = P.ShowLocation(goal)
                locationMessage = msg
                if marked and WorldMapFrame and WorldMapFrame:IsShown() then return true end
                return false, msg
            end,
        }
    end
    if goal.key == "undermine" then
        list[#list + 1] = {
            id = "crate_popup",
            label = L("UNDERMINE_CRATE_BTN"),
            tone = "default",
            kind = "crate_popup",
        }
    end
    if goal.key == "professions" and P.HasProfessionsAddon and P.HasProfessionsAddon() then
        list[#list + 1] = {
            id = "prof",
            label = L("PROF_OPEN_BTN"),
            tone = "green",
            run = function()
                if P.OpenProfessions and P.OpenProfessions() then return true end
                return false, L("PROF_ADDON_HINT")
            end,
        }
    end
    return list
end

local function choose(key, questID)
    if key == "chain" and questID then target = questID end
    cancelUndermineResetConfirm()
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
    local card = CreateFrame("Button", nil, parent, "BackdropTemplate")
    card:SetSize(LIST_WIDTH - 1, 58)
    UI:ApplySurface(card, cardColor, border)
    if ns.Skin then ns.Skin.Card(card) end
    local hl = fill(card, "HIGHLIGHT", { .98, .79, .49, 0.05 })
    hl:SetAllPoints()
    attachHoverRim(card, { .92, .75, .44, 0.72 })
    card:SetScript("OnClick", function(self) choose(self.key, self.questID) end)
    card.edge = fill(card, "ARTWORK", gold)
    card.edge:SetPoint("TOPLEFT", 1, -1)
    card.edge:SetPoint("BOTTOMLEFT", 1, 1)
    card.edge:SetWidth(3)
    card.icon = makeIcon(card, 32, 12, -10)
    card.heading = label(card, "GameFontNormal", 54, -8, white, 14)
    card.heading:SetWidth(456)
    card.heading:SetJustifyH("LEFT")
    card.heading:SetWordWrap(false)
    card.statusBadge = CreateFrame("Frame", nil, card, "BackdropTemplate")
    card.statusBadge:SetSize(76, 19)
    card.statusBadge:SetPoint("TOPRIGHT", card, "TOPRIGHT", -26, -7)
    card.status = UI:CreateLabel(card.statusBadge, "GameFontHighlightSmall", "CENTER", card.statusBadge, "CENTER", 0, 0, gold)
    setSize(card.status, 11)
    local arrow = UI:CreateLabel(card, "GameFontNormal", "RIGHT", card, "RIGHT", -10, 0, muted)
    arrow:SetText("›")
    card.summary = label(card, "GameFontHighlight", 54, -27, ivory, 12)
    card.summary:SetWidth(460)
    card.summary:SetJustifyH("LEFT")
    card.summary:SetWordWrap(true)
    card.context = label(card, "GameFontHighlight", 54, -44, muted, 11)
    card.context:ClearAllPoints()
    card.context:SetPoint("TOPLEFT", card.summary, "BOTTOMLEFT", 0, -3)
    card.context:SetWidth(460)
    card.context:SetJustifyH("LEFT")
    card.context:SetWordWrap(true)
    card.bar = makeMeter(card, 76, 0, 0)
    card.bar.background:ClearAllPoints()
    card.bar.background:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -80, 9)
    card.fraction = UI:CreateLabel(card, "GameFontHighlightSmall", "BOTTOMRIGHT", card, "BOTTOMRIGHT", -80, 16, muted)
    setSize(card.fraction, 10)
    card.fraction:SetJustifyH("RIGHT")

    local baseLevel = (card:GetFrameLevel() or 1) + 3
    local favBtn = button(card, 22, 20, function(self)
        if not self.key then return end
        P.ToggleFavorite(self.key)
        refresh()
    end)
    favBtn:SetFrameLevel(baseLevel)
    favBtn:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -52, 7)
    setSize(favBtn.label, 12)
    favBtn:HookScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L(self.isFav and "CARD_FAV_REMOVE_TIP" or "CARD_FAV_ADD_TIP"), gold[1], gold[2], gold[3])
        GameTooltip:Show()
    end)
    favBtn:HookScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    card.favBtn = favBtn

    local planBtn = button(card, 22, 20, function(self)
        if not self.key then return end
        P.TogglePlan(self.key, self.questID)
        refresh()
    end)
    planBtn:SetFrameLevel(baseLevel)
    planBtn:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -26, 7)
    setSize(planBtn.label, 12)
    planBtn:HookScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L(self.isPlanned and "CARD_PLAN_REMOVE_TIP" or "CARD_PLAN_ADD_TIP"), gold[1], gold[2], gold[3])
        GameTooltip:Show()
    end)
    planBtn:HookScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    card.planBtn = planBtn
    return card
end

local function drawCard(card, goal)
    local tint = statuses[goal.state] or muted
    card.key = goal.key
    card.questID = goal.key == "chain" and goal.target or nil
    card.heading:SetText((goal.favorite and "|cfff5cc82★|r  " or "") .. (goal.title or L(goal.label)))
    styleStatusBadge(card.statusBadge, card.status, P.StatusLabel(goal.state), tint, 66, 120)
    card.edge:SetColorTexture(tint[1], tint[2], tint[3], .85)
    local action, place = P.NextAction(goal)
    card.summary:SetText(action or goal.lines[1] or "")
    local context = place and place ~= action and place or ""
    local deadline = goal.reset and goal.reset.when
    if deadline then context = context ~= "" and (context .. " · " .. deadline) or deadline end
    card.context:SetText(context)
    card.context:SetShown(context ~= "")
    local height = 34 + (card.summary:GetStringHeight() or 14)
    if context ~= "" then height = height + (card.context:GetStringHeight() or 12) + 4 end
    height = math.max(58, height)
    card:SetHeight(height)
    setIcon(card.icon, goal.icon)
    local progress = goal.progress
    card.fraction:SetText(progress and string.format(L("PROGRESS_FRACTION"), progress.count, progress.total) or "")
    showMeter(card.bar, progress, tint)

    card.favBtn.key = goal.key
    card.favBtn.isFav = goal.favorite == true
    buttonState(card.favBtn, goal.favorite and "★" or "☆", goal.favorite == true)
    colorText(card.favBtn.label, goal.favorite and gold or muted)

    local canPlan = not (goal.key == "chain" and not goal.target)
    card.planBtn.key = goal.key
    card.planBtn.questID = card.questID
    card.planBtn.isPlanned = goal.planned == true
    card.planBtn:SetShown(canPlan)
    if canPlan then
        buttonState(card.planBtn, goal.planned and "✓" or "+", goal.planned == true)
        colorText(card.planBtn.label, goal.planned and statuses.READY or muted)
    end

    card:Show()
    return height
end

local function refreshHome()
    local goals, counts = {}, {}
    local hideLocked = P.HideLocked and P.HideLocked() or false
    local actionCount, doneCount, lockedCount = 0, 0, 0
    for _, goal in ipairs(P.Today(chainTarget())) do
        if P.IsActionable(goal) then actionCount = actionCount + 1 end
        if goal.state == "DONE" then doneCount = doneCount + 1 end
        local isLocked = P.IsLockedForLevel and P.IsLockedForLevel(goal) or false
        if isLocked then lockedCount = lockedCount + 1 end
        if (not hideLocked or not isLocked) and P.MatchesActivity(goal, searchQuery) then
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
        local tint = statuses[featured.state] or gold
        card.key = featured.key
        card.questID = featured.key == "chain" and featured.target or nil
        setIcon(card.icon, featured.icon)
        card.kicker:SetText(featured.reason or L(P.IsActionable(featured) and "FEATURE_ACTION" or "FEATURE_PLAN"))
        card.heading:SetText((featured.favorite and "|cfff5cc82★|r  " or "") .. (featured.title or L(featured.label)))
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
        card:SetHeight(math.max(92, 58 + (card.summary:GetStringHeight() or 16)
            + (where ~= "" and ((card.where:GetStringHeight() or 13) + 4) or 0)
            + (deadline ~= "" and ((card.resetDate:GetStringHeight() or 13) + 4) or 0)))
        styleStatusBadge(card.statusBadge, card.status, P.StatusLabel(featured.state), tint, 72, 132)
        card.open:SetText(L("OPEN_GOAL_SHORT"))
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
        local isSelected = key == filter
        buttonState(control, L("FILTER_" .. string.upper(key)), isSelected)
        if control.activeBar then control.activeBar:SetShown(isSelected) end
        control.count:SetText(tostring(counts[key] or 0))
    end
    if panel.levelFilterBtn then
        local btn = panel.levelFilterBtn
        btn.hiddenCount = hideLocked and lockedCount or 0
        btn.lockedTotal = lockedCount
        buttonState(btn, L("LEVEL_FILTER"), hideLocked)
        if btn.activeBar then btn.activeBar:SetShown(hideLocked) end
        if btn.tag then
            btn.tag:SetText(hideLocked and "ON" or "OFF")
            colorText(btn.tag, hideLocked and gold or muted)
        end
    end
    if panel.railSummary then
        panel.railSummary.counts:SetText(string.format(L("RAIL_SUMMARY_COUNTS"), actionCount, doneCount))
        panel.railSummary.resetLabel:SetText(L("RAIL_RESET_LABEL"))
        local resetInfo = P.WeeklyResetInfo and P.WeeklyResetInfo() or nil
        panel.railSummary.resetTime:SetText((resetInfo and resetInfo.remaining) or L("RESET_UNAVAILABLE"))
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
    card.edge = edge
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
    row.hoverBg = fill(row, "ARTWORK", { .98, .79, .49, 0.10 })
    row.hoverBg:SetPoint("TOPLEFT", 1, -1)
    row.hoverBg:SetPoint("BOTTOMRIGHT", -1, 1)
    row.hoverBg:Hide()
    row:HookScript("OnEnter", function(self)
        if not self.undermineBossKey then return end
        self.hoverBg:Show()
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.title and self.title:GetText() or "", gold[1], gold[2], gold[3])
            GameTooltip:AddLine(L("UNDERMINE_BOSS_TOGGLE_TIP"), white[1], white[2], white[3], true)
            GameTooltip:Show()
        end
    end)
    row:HookScript("OnLeave", function(self)
        self.hoverBg:Hide()
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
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
        if row.hoverBg then row.hoverBg:Hide() end
        row.title:SetText(entry.title)
        local hint = entry.hint or ""
        row.hint:SetText(hint)
        local counted = entry.required ~= nil and entry.count ~= nil
        local missing = counted and math.max(0, entry.required - entry.count) or 0
        if counted then
            row.status:SetText(string.format(L("GUIDE_COUNT"), entry.count, entry.required))
        elseif entry.undermineBossKey then
            row.status:SetText(entry.ready and ("✓ " .. L("DONE")) or ("○ " .. L("GUIDE_OPEN_BOSS")))
        else
            row.status:SetText(entry.ready and ("✓ " .. L("GUIDE_READY")) or L("GUIDE_CHECK"))
        end
        local badgeTint = entry.ready and statuses.READY or gold
        colorText(row.status, badgeTint)
        UI:ApplySurface(row.badge,
            entry.ready and { .09, .21, .16, 0.96 } or { .21, .16, .10, 0.96 },
            { badgeTint[1], badgeTint[2], badgeTint[3], 0.72 })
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

local function makeSectionRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row:EnableMouse(true)
    row.bg = fill(row, "BACKGROUND", { .050, .076, .112, .95 })
    row.bg:SetAllPoints()
    row.hover = fill(row, "ARTWORK", { .98, .79, .49, .08 })
    row.hover:SetAllPoints()
    row.hover:Hide()
    row.edge = fill(row, "ARTWORK", gold)
    row.edge:SetPoint("TOPLEFT", 0, 0)
    row.edge:SetPoint("BOTTOMLEFT", 0, 0)
    row.edge:SetWidth(3)
    row.sep = fill(row, "BORDER", { border[1], border[2], border[3], .28 })
    row.sep:SetPoint("BOTTOMLEFT", 0, 0)
    row.sep:SetPoint("BOTTOMRIGHT", 0, 0)
    row.sep:SetHeight(1)

    local rowLvl = row:GetFrameLevel() or 1
    row.itemBtn = CreateFrame("Button", nil, row, "BackdropTemplate")
    row.itemBtn:SetSize(22, 22)
    row.itemBtn:SetPoint("LEFT", 9, 0)
    row.itemBtn:SetFrameLevel(rowLvl + 2)
    UI:ApplySurface(row.itemBtn, chosenColor, border)
    row.itemIcon = makeIcon(row.itemBtn, 18, 2, -2)
    row.itemBtn:SetScript("OnEnter", function(self)
        if GameTooltip and GameTooltip.SetItemByID and self.itemID then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(self.itemID)
            GameTooltip:Show()
        end
    end)
    row.itemBtn:SetScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    row.itemBtn:Hide()

    row.title = label(row, "GameFontNormal", 12, -6, white, 13)
    row.title:SetJustifyH("LEFT")
    setSingleLine(row.title)
    row.sub = label(row, "GameFontHighlight", 12, -22, muted, 11)
    row.sub:SetJustifyH("LEFT")
    setSingleLine(row.sub)

    row.badgeFrame = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.badgeFrame:SetSize(64, 19)
    row.badgeFrame:SetPoint("RIGHT", -8, 0)
    row.badgeFrame:SetFrameLevel(rowLvl + 1)
    row.badgeLabel = UI:CreateLabel(row.badgeFrame, "GameFontHighlightSmall", "CENTER", row.badgeFrame, "CENTER", 0, 0, white)
    setSize(row.badgeLabel, 11)
    setSingleLine(row.badgeLabel)

    row.miniBtn = button(row, 54, 21, function(self)
        runActionResult(self.onAction)
    end)
    row.miniBtn:SetFrameLevel(rowLvl + 3)
    setSize(row.miniBtn.label, 11)
    setSingleLine(row.miniBtn.label)
    row.miniBtn:HookScript("OnEnter", function(self)
        if self.actionTip and self.actionTip ~= "" and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.label and self.label:GetText() or "", gold[1], gold[2], gold[3])
            GameTooltip:AddLine(self.actionTip, white[1], white[2], white[3], true)
            GameTooltip:Show()
        end
    end)
    row.miniBtn:HookScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    row.miniBtn:Hide()

    row:SetScript("OnEnter", function(self)
        self.hover:Show()
        if self.toggleBossKey and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.title:GetText() or "", gold[1], gold[2], gold[3])
            GameTooltip:AddLine(L("UNDERMINE_BOSS_TOGGLE_TIP"), white[1], white[2], white[3], true)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        self.hover:Hide()
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    row:SetScript("OnClick", function(self)
        if self.toggleBossKey and P.ToggleUndermineBoss then
            P.ToggleUndermineBoss(self.toggleBossKey)
            refresh()
        end
    end)
    return row
end

local function makeSectionCard(parent)
    local card = guideCard(parent, gold)
    setSize(card.heading, 13)
    card.heading:SetJustifyH("LEFT")
    setSingleLine(card.heading)
    card.note = guideText(card, 12, -28, muted, 11)
    card.rows = {}
    return card
end

local function drawRowsSection(card, width, section)
    local edgeTint = toneColor(section.tone or "GOLD")
    card:SetWidth(width)
    if card.edge then card.edge:SetColorTexture(edgeTint[1], edgeTint[2], edgeTint[3], 0.92) end
    card.heading:SetText(section.title or "")
    card.heading:SetWidth(math.max(120, width - 26))
    colorText(card.heading, edgeTint)
    local offset = 30
    local note = section.note
    if note and note ~= "" then
        card.note:Show()
        card.note:ClearAllPoints()
        card.note:SetPoint("TOPLEFT", 12, -28)
        card.note:SetWidth(math.max(120, width - 24))
        card.note:SetText(note)
        offset = 30 + (card.note:GetStringHeight() or 12) + 6
    else
        card.note:Hide()
    end
    local innerW = math.max(180, width - 16)
    local rows = section.rows or {}
    for idx, entry in ipairs(rows) do
        local row = card.rows[idx]
        if not row then
            row = makeSectionRow(card)
            card.rows[idx] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 8, -offset)
        row:SetWidth(innerW)
        row.hover:Hide()
        row.toggleBossKey = entry.toggleBossKey

        local altBg = (idx % 2 == 0) and { .062, .092, .134, .95 } or { .048, .072, .106, .95 }
        row.bg:SetColorTexture(altBg[1], altBg[2], altBg[3], altBg[4])
        local rowTint = entry.badgeTone and toneColor(entry.badgeTone)
            or (entry.ready == true and statuses.READY)
            or (entry.ready == false and gold)
            or edgeTint
        row.edge:SetColorTexture(rowTint[1], rowTint[2], rowTint[3], entry.ready == true and 0.95 or 0.72)

        local hasItem = entry.itemID ~= nil
        row.itemBtn:SetShown(hasItem)
        row.itemBtn.itemID = entry.itemID
        if hasItem then
            local tex = getItemIcon(entry.itemID)
            if tex then row.itemIcon:SetTexture(tex) else setIcon(row.itemIcon, "INV_Misc_QuestionMark") end
        end

        local rightReserved = 8
        local hasAction = entry.actionLabel and entry.actionLabel ~= "" and type(entry.onAction) == "function"
        row.miniBtn:SetShown(hasAction == true)
        row.miniBtn.onAction = hasAction and entry.onAction or nil
        row.miniBtn.actionTip = hasAction and entry.actionTip or nil
        if hasAction then
            setToneButton(row.miniBtn, entry.actionLabel, entry.actionTone or "default", false)
            local bw = fitButtonWidth(row.miniBtn, 54, 112, 16)
            row.miniBtn:ClearAllPoints()
            row.miniBtn:SetPoint("RIGHT", row, "RIGHT", -rightReserved, 0)
            rightReserved = rightReserved + bw + 6
        end

        local hasBadge = entry.badge and entry.badge ~= ""
        row.badgeFrame:SetShown(hasBadge == true)
        if hasBadge then
            styleStatusBadge(row.badgeFrame, row.badgeLabel, entry.badge, rowTint, 54, 116)
            local bgw = row.badgeFrame:GetWidth() or 60
            row.badgeFrame:ClearAllPoints()
            row.badgeFrame:SetPoint("RIGHT", row, "RIGHT", -rightReserved, 0)
            rightReserved = rightReserved + bgw + 8
        end

        local textLeft = hasItem and 38 or 12
        local textW = math.max(96, innerW - textLeft - rightReserved)
        local sub = entry.sub or ""
        local hasSub = sub ~= ""
        row.title:ClearAllPoints()
        row.title:SetWidth(textW)
        row.title:SetText(entry.title or "")
        colorText(row.title, entry.ready == true and ivory or white)
        row.sub:SetShown(hasSub)
        local rowH = 30
        if hasSub then
            row.title:SetPoint("TOPLEFT", textLeft, -5)
            row.sub:ClearAllPoints()
            row.sub:SetPoint("TOPLEFT", textLeft, -21)
            row.sub:SetWidth(textW)
            row.sub:SetText(sub)
            rowH = 39
        else
            row.title:SetPoint("LEFT", textLeft, 0)
        end
        row:SetHeight(rowH)
        row.sep:SetShown(idx < #rows)
        row:Show()
        offset = offset + rowH + 2
    end
    for idx = #rows + 1, #card.rows do
        local row = card.rows[idx]
        row:Hide()
        row.toggleBossKey = nil
        row.itemBtn.itemID = nil
        row.miniBtn.onAction = nil
        row.miniBtn.actionTip = nil
    end
    local h = math.max(46, offset + 7)
    card:SetHeight(h)
    card:Show()
    return h
end

local function makeBossPill(parent)
    local pill = CreateFrame("Button", nil, parent, "BackdropTemplate")
    pill:SetHeight(24)
    UI:ApplySurface(pill, { .065, .095, .140, .95 }, { .22, .29, .38, .85 })
    pill.hl = fill(pill, "HIGHLIGHT", { .98, .79, .49, .10 })
    pill.hl:SetAllPoints()
    pill.text = UI:CreateLabel(pill, "GameFontHighlightSmall", "LEFT", pill, "LEFT", 8, 0, ivory)
    pill.text:SetPoint("RIGHT", pill, "RIGHT", -6, 0)
    pill.text:SetJustifyH("LEFT")
    setSize(pill.text, 11)
    setSingleLine(pill.text)
    pill:SetScript("OnClick", function(self)
        if self.bossKey and P.ToggleUndermineBoss then
            P.ToggleUndermineBoss(self.bossKey)
            refresh()
        end
    end)
    pill:SetScript("OnEnter", function(self)
        if not GameTooltip or not self.bossName then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.bossName, self.isFinal and gold[1] or white[1], self.isFinal and gold[2] or white[2], self.isFinal and gold[3] or white[3])
        GameTooltip:AddLine(L(self.isFinal and "UNDERMINE_FINAL_TIP" or "UNDERMINE_BOSS_TOGGLE_TIP"), muted[1], muted[2], muted[3], true)
        GameTooltip:Show()
    end)
    pill:SetScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    return pill
end

local function makeDungeonCard(parent)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    UI:ApplySurface(card, { .048, .072, .106, .98 }, border)
    local baseLvl = card:GetFrameLevel() or 1

    local hdr = CreateFrame("Button", nil, card)
    hdr:SetPoint("TOPLEFT", 1, -1)
    hdr:SetPoint("TOPRIGHT", -1, -1)
    hdr:SetHeight(34)
    hdr:SetFrameLevel(baseLvl + 1)
    hdr.bg = fill(hdr, "BACKGROUND", { .068, .100, .148, .98 })
    hdr.bg:SetAllPoints()
    hdr.hl = fill(hdr, "HIGHLIGHT", { .98, .79, .49, .07 })
    hdr.hl:SetAllPoints()
    hdr:SetScript("OnClick", function(self)
        if not self.dungeonKey then return end
        expandedDungeons[self.dungeonKey] = not self.isExpanded
        refresh()
    end)
    hdr:SetScript("OnEnter", function(self)
        if not GameTooltip or not self.dungeonName then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.dungeonName, gold[1], gold[2], gold[3])
        GameTooltip:AddLine(L("UNDERMINE_DUNGEON_HINT"), muted[1], muted[2], muted[3], true)
        GameTooltip:Show()
    end)
    hdr:SetScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    card.hdr = hdr

    card.chevron = UI:CreateLabel(hdr, "GameFontNormal", "LEFT", hdr, "LEFT", 10, 0, gold)
    setSize(card.chevron, 12)
    card.name = UI:CreateLabel(hdr, "GameFontNormal", "LEFT", hdr, "LEFT", 26, 0, white)
    setSize(card.name, 13)
    setSingleLine(card.name)
    card.level = UI:CreateLabel(hdr, "GameFontHighlightSmall", "LEFT", card.name, "RIGHT", 8, 0, muted)
    setSize(card.level, 11)
    setSingleLine(card.level)
    card.reals = UI:CreateLabel(hdr, "GameFontHighlightSmall", "LEFT", card.level, "RIGHT", 8, 0, { .88, .76, .52 })
    setSize(card.reals, 11)
    setSingleLine(card.reals)

    card.badge = CreateFrame("Frame", nil, hdr, "BackdropTemplate")
    card.badge:SetSize(56, 19)
    card.badgeLabel = UI:CreateLabel(card.badge, "GameFontHighlightSmall", "CENTER", card.badge, "CENTER", 0, 0, gold)
    setSize(card.badgeLabel, 11)
    setSingleLine(card.badgeLabel)

    card.bar = makeMeter(hdr, 62, 0, 0)

    card.toggleAllBtn = button(card, 72, 21, function(self)
        if self.dungeonKey and P.ToggleUndermineDungeonAll then
            P.ToggleUndermineDungeonAll(self.dungeonKey)
            refresh()
        end
    end)
    card.toggleAllBtn:SetFrameLevel(baseLvl + 4)
    setSize(card.toggleAllBtn.label, 11)
    setSingleLine(card.toggleAllBtn.label)

    card.lfgBtn = button(card, 50, 21, function(self)
        local api = rawget(_G, "BayzUI_GroupFinderAPI")
        if api and type(api.OpenForDungeon) == "function" then
            if api.OpenForDungeon(self.dungeonKey, self.dungeonName) then
                panel:Hide()
            end
        end
    end)
    card.lfgBtn:SetFrameLevel(baseLvl + 4)
    setSize(card.lfgBtn.label, 11)
    setSingleLine(card.lfgBtn.label)

    card.bossWrap = CreateFrame("Frame", nil, card)
    card.bossWrap:SetPoint("TOPLEFT", 1, -35)
    card.bossWrap:SetPoint("TOPRIGHT", -1, -35)
    card.bossSep = fill(card.bossWrap, "BORDER", { border[1], border[2], border[3], .35 })
    card.bossSep:SetPoint("TOPLEFT", 0, 0)
    card.bossSep:SetPoint("TOPRIGHT", 0, 0)
    card.bossSep:SetHeight(1)
    card.bossPills = {}
    return card
end

local function ensureUndermineView(parent)
    local view = guideCard(parent, gold)
    setSize(view.heading, 13)
    view.heading:SetJustifyH("LEFT")
    setSingleLine(view.heading)

    view.totalBadge = CreateFrame("Frame", nil, view, "BackdropTemplate")
    view.totalBadge:SetSize(72, 19)
    view.totalBadge:SetPoint("TOPRIGHT", -12, -8)
    view.totalLabel = UI:CreateLabel(view.totalBadge, "GameFontHighlightSmall", "CENTER", view.totalBadge, "CENTER", 0, 0, gold)
    setSize(view.totalLabel, 11)
    setSingleLine(view.totalLabel)

    view.filterBtns = {}
    for _, key in ipairs({ "all", "open", "done" }) do
        local fKey = key
        local btn = button(view, 86, 22, function()
            undermineFilter = fKey
            refresh()
        end)
        setSize(btn.label, 11)
        setSingleLine(btn.label)
        view.filterBtns[fKey] = btn
    end

    view.midHint = UI:CreateLabel(view, "GameFontHighlightSmall", "LEFT", view, "TOPLEFT", 280, -43, muted)
    setSize(view.midHint, 11)
    setSingleLine(view.midHint)

    view.resetBtn = button(view, 98, 22, function()
        if not undermineResetConfirm then
            undermineResetConfirm = true
            if C_Timer and C_Timer.NewTimer then
                if undermineResetTimer and undermineResetTimer.Cancel then pcall(undermineResetTimer.Cancel, undermineResetTimer) end
                undermineResetTimer = C_Timer.NewTimer(4, function()
                    undermineResetTimer = nil
                    if undermineResetConfirm then
                        undermineResetConfirm = false
                        refresh()
                    end
                end)
            end
            refresh()
            return
        end
        cancelUndermineResetConfirm()
        if P.ResetUndermineDaily then P.ResetUndermineDaily() end
        notice = L("UNDERMINE_NOTICE_RESET")
        refresh()
    end, "red")
    view.resetBtn:SetPoint("TOPRIGHT", -12, -31)
    setSize(view.resetBtn.label, 11)
    setSingleLine(view.resetBtn.label)

    view.emptyText = label(view, "GameFontHighlight", 14, -68, muted, 12)
    view.emptyText:SetJustifyH("LEFT")
    view.dungeonCards = {}
    view:Hide()
    return view
end

local function drawUndermineDungeons(view, width, section)
    view:SetWidth(width)
    local dungeons = section.dungeons or {}
    view.heading:SetText(section.title or "")
    view.heading:SetWidth(math.max(160, width - 110))
    local totalDone = tonumber(section.totalDone) or 0
    local totalBosses = tonumber(section.totalBosses) or 0
    local allTotalDone = totalBosses > 0 and totalDone >= totalBosses
    styleStatusBadge(view.totalBadge, view.totalLabel, string.format(L("PROGRESS_FRACTION"), totalDone, totalBosses),
        allTotalDone and statuses.READY or gold, 58, 96)

    local countAll, countOpen, countDone = #dungeons, 0, 0
    local anyExpandedDefault, firstPartialKey
    for _, d in ipairs(dungeons) do
        local isDone = (d.total or 0) > 0 and (d.done or 0) >= (d.total or 0)
        if isDone then countDone = countDone + 1 else countOpen = countOpen + 1 end
        if d.expandedDefault then anyExpandedDefault = true end
        if not firstPartialKey and (d.done or 0) > 0 and not isDone then firstPartialKey = d.key end
    end
    if next(expandedDungeons) == nil and #dungeons > 0 then
        if anyExpandedDefault then
            for _, d in ipairs(dungeons) do
                if d.expandedDefault then expandedDungeons[d.key] = true end
            end
        elseif firstPartialKey then
            expandedDungeons[firstPartialKey] = true
        else
            local brdFound = false
            for _, d in ipairs(dungeons) do
                if d.key == "brd" then expandedDungeons["brd"] = true; brdFound = true; break end
            end
            if not brdFound then expandedDungeons[dungeons[1].key] = true end
        end
    end

    local fx = 12
    local filterSpecs = {
        { "all", string.format(L("UNDERMINE_FILTER_ALL"), countAll) },
        { "open", string.format(L("UNDERMINE_FILTER_OPEN"), countOpen) },
        { "done", string.format(L("UNDERMINE_FILTER_DONE"), countDone) },
    }
    for _, spec in ipairs(filterSpecs) do
        local btn = view.filterBtns[spec[1]]
        buttonState(btn, spec[2], undermineFilter == spec[1])
        local bw = fitButtonWidth(btn, 68, 128, 20)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", view, "TOPLEFT", fx, -31)
        fx = fx + bw + 6
    end

    setToneButton(view.resetBtn, L(undermineResetConfirm and "UNDERMINE_RESET_CONFIRM" or "UNDERMINE_RESET_TODAY"), "red", false)
    local resetW = fitButtonWidth(view.resetBtn, 86, 134, 18)
    view.resetBtn:ClearAllPoints()
    view.resetBtn:SetPoint("TOPRIGHT", view, "TOPRIGHT", -12, -31)

    local hintAvail = width - fx - resetW - 30
    view.midHint:SetShown(hintAvail >= 120)
    if hintAvail >= 120 then
        view.midHint:ClearAllPoints()
        view.midHint:SetPoint("LEFT", view, "TOPLEFT", fx + 8, -42)
        view.midHint:SetWidth(hintAvail)
        view.midHint:SetText(L("UNDERMINE_MID_HINT"))
    end

    local gfApi = rawget(_G, "BayzUI_GroupFinderAPI")
    local hasLFG = gfApi and type(gfApi.OpenForDungeon) == "function" or false
    local innerW = math.max(260, width - 24)
    local gridW = math.max(220, innerW - 20)
    local cols = innerW >= 700 and 3 or 2
    local colGap = 6
    local pillW = math.floor((gridW - (cols - 1) * colGap) / cols)
    local pillH, rowGap = 24, 5

    local offset = 62
    local shownCount = 0
    for _, d in ipairs(dungeons) do
        local isDone = (d.total or 0) > 0 and (d.done or 0) >= (d.total or 0)
        local pass = (undermineFilter == "all")
            or (undermineFilter == "open" and not isDone)
            or (undermineFilter == "done" and isDone)
        if pass then
            shownCount = shownCount + 1
            local card = view.dungeonCards[shownCount]
            if not card then
                card = makeDungeonCard(view)
                view.dungeonCards[shownCount] = card
            end
            local isExpanded = expandedDungeons[d.key] == true
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", view, "TOPLEFT", 12, -offset)
            card:SetWidth(innerW)
            UI:ApplySurface(card, { .048, .072, .106, .98 },
                isDone and { .36, .74, .56, .88 } or (isExpanded and { .68, .54, .30, .85 } or border))
            card.hdr.bg:SetColorTexture(
                isDone and .072 or (isExpanded and .092 or .064),
                isDone and .145 or (isExpanded and .125 or .096),
                isDone and .120 or (isExpanded and .175 or .142), .98)
            card.hdr.dungeonKey = d.key
            card.hdr.dungeonName = d.name
            card.hdr.isExpanded = isExpanded

            card.chevron:SetText(isExpanded and "▾" or "▸")
            colorText(card.chevron, isExpanded and gold or muted)
            card.name:SetText(d.name or d.key)
            colorText(card.name, isDone and statuses.READY or (isExpanded and gold or white))
            card.level:SetText(d.level or "")
            card.reals:SetText(d.realsHint or "")

            local rightX = 8
            card.lfgBtn:SetShown(hasLFG)
            card.lfgBtn.dungeonKey = d.key
            card.lfgBtn.dungeonName = d.name
            if hasLFG then
                setToneButton(card.lfgBtn, L("UNDERMINE_LFG_BTN"), "blue", false)
                local lw = fitButtonWidth(card.lfgBtn, 46, 72, 16)
                card.lfgBtn:ClearAllPoints()
                card.lfgBtn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -rightX, -7)
                rightX = rightX + lw + 6
            end

            card.toggleAllBtn.dungeonKey = d.key
            setToneButton(card.toggleAllBtn, L(isDone and "UNDERMINE_CLEAR_ALL" or "UNDERMINE_TOGGLE_ALL"), isDone and "default" or "green", false)
            local tw = fitButtonWidth(card.toggleAllBtn, 62, 92, 16)
            card.toggleAllBtn:ClearAllPoints()
            card.toggleAllBtn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -rightX, -7)
            rightX = rightX + tw + 8

            local badgeTint = isDone and statuses.READY or ((d.done or 0) > 0 and gold or muted)
            styleStatusBadge(card.badge, card.badgeLabel, string.format(L("PROGRESS_FRACTION"), d.done or 0, d.total or 0), badgeTint, 50, 72)
            local bw = card.badge:GetWidth() or 54
            card.badge:ClearAllPoints()
            card.badge:SetPoint("RIGHT", card.hdr, "RIGHT", -rightX, 0)
            rightX = rightX + bw + 8

            card.bar.background:ClearAllPoints()
            card.bar.background:SetPoint("RIGHT", card.hdr, "RIGHT", -rightX, 0)
            showMeter(card.bar, { count = d.done or 0, total = d.total or 0 }, badgeTint)
            rightX = rightX + card.bar.width + 12

            local maxLeftW = math.max(140, innerW - 26 - rightX)
            card.name:SetWidth(maxLeftW)
            local nameW = math.min(safeTextWidth(card.name, 120), math.max(90, maxLeftW - 88))
            card.name:SetWidth(math.ceil(nameW) + 4)
            local lvlShow = (d.level and d.level ~= "") and (maxLeftW - nameW >= 54)
            card.level:SetShown(lvlShow)
            local realsShow = (d.realsHint and d.realsHint ~= "") and (maxLeftW - nameW - (lvlShow and 52 or 0) >= 52)
            card.reals:SetShown(realsShow)
            if realsShow then
                card.reals:ClearAllPoints()
                card.reals:SetPoint("LEFT", lvlShow and card.level or card.name, "RIGHT", 8, 0)
            end

            local cardH = 36
            local bosses = d.bosses or {}
            card.bossWrap:SetShown(isExpanded and #bosses > 0)
            if isExpanded and #bosses > 0 then
                for j, b in ipairs(bosses) do
                    local pill = card.bossPills[j]
                    if not pill then
                        pill = makeBossPill(card.bossWrap)
                        card.bossPills[j] = pill
                    end
                    local colIdx = (j - 1) % cols
                    local rowIdx = math.floor((j - 1) / cols)
                    pill:ClearAllPoints()
                    pill:SetPoint("TOPLEFT", card.bossWrap, "TOPLEFT", 10 + colIdx * (pillW + colGap), -8 - rowIdx * (pillH + rowGap))
                    pill:SetWidth(pillW)
                    pill.bossKey = b.key
                    pill.bossName = b.name
                    pill.isFinal = b.isFinal == true
                    local bDone = b.done == true
                    if b.isFinal then
                        UI:ApplySurface(pill,
                            bDone and { .095, .185, .135, .96 } or { .135, .112, .072, .96 },
                            bDone and { .62, .85, .56, .95 } or { .88, .69, .32, .95 })
                        pill.text:SetText((bDone and "✓ ★ " or "★ ") .. (b.name or ""))
                        colorText(pill.text, bDone and { .76, .95, .74 } or { 1, .86, .54 })
                    else
                        UI:ApplySurface(pill,
                            bDone and { .080, .180, .135, .95 } or { .065, .095, .140, .95 },
                            bDone and { .38, .78, .58, .85 } or { .22, .29, .38, .85 })
                        pill.text:SetText((bDone and "✓ " or "○ ") .. (b.name or ""))
                        colorText(pill.text, bDone and { .66, .92, .76 } or ivory)
                    end
                    pill:Show()
                end
                for j = #bosses + 1, #card.bossPills do
                    card.bossPills[j]:Hide()
                    card.bossPills[j].bossKey = nil
                end
                local numRows = math.ceil(#bosses / cols)
                local wrapH = 8 + numRows * pillH + math.max(0, numRows - 1) * rowGap + 8
                card.bossWrap:SetHeight(wrapH)
                cardH = 35 + wrapH + 1
            else
                for j = 1, #card.bossPills do
                    card.bossPills[j]:Hide()
                    card.bossPills[j].bossKey = nil
                end
            end
            card:SetHeight(cardH)
            card:Show()
            offset = offset + cardH + 5
        end
    end
    for idx = shownCount + 1, #view.dungeonCards do
        view.dungeonCards[idx]:Hide()
    end
    view.emptyText:SetShown(shownCount == 0)
    if shownCount == 0 then
        view.emptyText:SetText(L("UNDERMINE_EMPTY_FILTER"))
        view.emptyText:SetWidth(width - 28)
        offset = offset + 30
    end
    local totalH = math.max(96, offset + 6)
    view:SetHeight(totalH)
    view:Show()
    return totalH
end

local function ensureSectionsPane(parent)
    local pane = CreateFrame("Frame", nil, parent)
    pane:SetPoint("TOPLEFT", parent)
    pane.cards = {}
    pane.undermineView = ensureUndermineView(pane)
    local strip = guideCard(pane, statuses.ACTIVE)
    strip.heading:SetText(L("GUIDE_RELATED"))
    setSize(strip.heading, 12)
    strip.links = {}
    strip:Hide()
    pane.relatedStrip = strip
    pane:Hide()
    return pane
end

local function drawStructuredBody(pane, width, sections, horizontalLinks)
    pane:SetWidth(width)
    local offset, cardIdx, usedUndermine = 0, 0, false
    for _, section in ipairs(sections) do
        if section.kind == "undermine_dungeons" then
            usedUndermine = true
            local view = pane.undermineView
            view:ClearAllPoints()
            view:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -offset)
            offset = offset + drawUndermineDungeons(view, width, section) + GUIDE_GAP
        else
            cardIdx = cardIdx + 1
            local card = pane.cards[cardIdx]
            if not card then
                card = makeSectionCard(pane)
                pane.cards[cardIdx] = card
            end
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -offset)
            offset = offset + drawRowsSection(card, width, section) + GUIDE_GAP
        end
    end
    if not usedUndermine then pane.undermineView:Hide() end
    for idx = cardIdx + 1, #pane.cards do pane.cards[idx]:Hide() end

    if horizontalLinks and #horizontalLinks > 0 then
        local strip = pane.relatedStrip
        strip:ClearAllPoints()
        strip:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -offset)
        strip:SetWidth(width)
        strip.heading:SetText(L("GUIDE_RELATED"))
        local lx = 12
        for idx, key in ipairs(horizontalLinks) do
            local btn = strip.links[idx]
            if not btn then
                btn = button(strip, 140, 23, function(self) choose(self.key) end)
                setSize(btn.label, 11)
                setSingleLine(btn.label)
                strip.links[idx] = btn
            end
            btn.key = key
            local linkedGoal = P.Goal(key, chainTarget())
            buttonState(btn, L(linkedGoal.label) .. "  ›")
            local bw = fitButtonWidth(btn, 92, 220, 24)
            if lx + bw > width - 12 then break end
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", strip, "TOPLEFT", lx, -28)
            btn:Show()
            lx = lx + bw + 6
        end
        for idx = #horizontalLinks + 1, #strip.links do strip.links[idx]:Hide() end
        strip:SetHeight(60)
        strip:Show()
        offset = offset + 60 + GUIDE_GAP
    else
        pane.relatedStrip:Hide()
    end
    local totalH = math.max(1, offset - GUIDE_GAP)
    pane:SetHeight(totalH)
    pane:Show()
    return totalH
end

local function drawGuide(goal, currentMode)
    local preparing, rewards = currentMode == "PREPARE", currentMode == "REWARDS"
    local sections = (type(P.DetailSections) == "function") and P.DetailSections(goal, currentMode) or nil
    local hasStructured = type(sections) == "table" and #sections > 0
    local hasUndermineDungeons = false
    if hasStructured then
        for _, sec in ipairs(sections) do
            if sec.kind == "undermine_dungeons" then hasUndermineDungeons = true; break end
        end
    end
    local rows, note
    if not rewards and goal.key ~= "undermine" and not hasUndermineDungeons then
        rows, note = P.Checklist(goal, preparing)
    end
    local upcoming = currentMode == "PROCEED" and not hasUndermineDungeons and P.NextStep(goal)
    local preview = not hasUndermineDungeons and P.RewardPreview(goal)
    local guide, checklist, nextCard, reward = panel.guide, panel.checklist, panel.nextCard, panel.rewardCard
    local related = panel.relatedCard
    local links = not preparing and goal.key ~= "gear" and P.RelatedActivities(goal) or {}
    local showChecklist = rows and #rows > 0 or false
    local showSide = (not hasUndermineDungeons) and (showChecklist or upcoming or preview or #links > 0)
    checklist:SetShown(showSide and showChecklist)
    nextCard:SetShown(showSide and upcoming ~= nil and upcoming ~= false)
    reward:SetShown(showSide and preview ~= nil)
    related:SetShown(showSide and #links > 0)

    local sideY = 0
    if showSide then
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
            local texture = getItemIcon(preview.item)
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
    end

    local width = showSide and (GUIDE_WIDTH - GUIDE_SIDE - GUIDE_GAP) or GUIDE_WIDTH
    local mainHeight
    if hasStructured then
        guide:Hide()
        mainHeight = drawStructuredBody(panel.sectionsPane, width, sections, hasUndermineDungeons and links or nil)
    else
        panel.sectionsPane:Hide()
        guide:Show()
        guide:SetWidth(width)
        local heading = preparing and "GUIDE_PREPARE" or (rewards and "GUIDE_REWARDS" or "GUIDE_PROCEED")
        if currentMode == "PROCEED" then
            local headings = { TURN_IN = "GUIDE_TURN_IN", ACCEPT = "GUIDE_ACCEPT", DONE = "GUIDE_FINISHED" }
            heading = headings[goal.state] or heading
            if goal.key == "raids" then heading = "GUIDE_RAID_PREP" end
        end
        guide.heading:SetText(L(goal.key == "gear" and "GEAR_ROUTES" or heading))
        local lines = preparing and P.Prepare(goal, true) or (rewards and P.Rewards(goal) or P.ProceedNotes(goal, upcoming))
        mainHeight = drawGuideText(guide, width, lines, currentMode == "PROCEED" and notice)
        guide:SetHeight(mainHeight)
    end
    panel.detailContent:SetHeight(math.max(mainHeight, showSide and (sideY - GUIDE_GAP) or 0) + 8)
    return hasStructured and panel.sectionsPane or guide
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
    local tint = statuses[goal.state] or muted
    panel.detailTitle:SetText(goal.title or L(goal.label))
    local action, place = P.NextAction(goal)
    panel.actionLabel:SetText(action or "")
    local destination = locationMessage or place or ""
    panel.locationHint:SetText(destination)
    panel.locationHint:SetShown(destination ~= "")

    local reset = goal.reset
    panel.resetBar:SetShown(reset ~= nil)
    if reset then
        panel.resetBar.when:SetText(reset.when or L("RESET_UNAVAILABLE"))
        panel.resetBar.remaining:SetText(reset.remaining or "")
    end
    panel.overview:SetHeight(reset and 96 or 76)
    setIcon(panel.detailIcon, goal.icon)
    local progress = goal.progress
    showMeter(panel.detailBar, progress, tint)

    local kpis = (type(P.DetailKPIs) == "function") and P.DetailKPIs(goal) or nil
    local hasKPIs = type(kpis) == "table" and #kpis > 0
    local rightUsedW = 0
    local kpiCount = hasKPIs and math.min(3, #kpis) or 0
    for i = 1, 3 do
        local card = panel.kpiCards[i]
        local entry = hasKPIs and kpis[i] or nil
        if entry then
            local kt = toneColor(entry.tone or "GOLD")
            card:ClearAllPoints()
            card:SetPoint("TOPRIGHT", panel.overview, "TOPRIGHT", -12 - (kpiCount - i) * 98, -11)
            card.topBar:SetColorTexture(kt[1], kt[2], kt[3], 0.95)
            card.lbl:SetText(entry.label or "")
            setSize(card.val, 13)
            card.val:SetText(entry.value or "")
            if safeTextWidth(card.val, 0) > 82 then setSize(card.val, 11) end
            colorText(card.val, entry.tone and kt or ivory)
            card:Show()
        else
            card:Hide()
        end
    end
    if kpiCount > 0 then rightUsedW = kpiCount * 92 + (kpiCount - 1) * 6 end

    local rp = goal.key == "pvp" and goal.supplies and goal.supplies.rankProgress or nil
    local showRing = rp ~= nil
    panel.pvpRankRing:SetShown(showRing)
    if showRing then
        panel.pvpRankRing:ClearAllPoints()
        panel.pvpRankRing:SetPoint("TOPRIGHT", panel.overview, "TOPRIGHT", -12 - (rightUsedW > 0 and (rightUsedW + 6) or 0), -12)
        panel.pvpRankRing.rankText:SetText("R" .. tostring(rp.rank or 0))
        panel.pvpRankRing.pctText:SetText(tostring(math.floor((rp.pct or 0) * 100 + 0.5)) .. "%")
        if panel.pvpRankRing.cd and type(CooldownFrame_SetDisplayAsPercentage) == "function" then
            pcall(CooldownFrame_SetDisplayAsPercentage, panel.pvpRankRing.cd, rp.pct or 0)
        end
        rightUsedW = rightUsedW + (rightUsedW > 0 and 6 or 0) + 44
    end

    panel.detailStatus:SetShown(not hasKPIs)
    panel.fraction:SetShown(not hasKPIs and progress ~= nil)
    if not hasKPIs then
        local statusOffsetX = -12 - (rightUsedW > 0 and (rightUsedW + 10) or 0)
        panel.detailStatus:SetText(P.StatusLabel(goal.state))
        colorText(panel.detailStatus, tint)
        panel.detailStatus:ClearAllPoints()
        panel.detailStatus:SetPoint("TOPRIGHT", panel.overview, "TOPRIGHT", statusOffsetX, -12)
        panel.fraction:SetText(progress and string.format(L("PROGRESS_FRACTION"), progress.count, progress.total) or "")
        panel.fraction:ClearAllPoints()
        panel.fraction:SetPoint("TOPRIGHT", panel.overview, "TOPRIGHT", statusOffsetX, -32)
        rightUsedW = rightUsedW + math.max(88, safeTextWidth(panel.detailStatus, 80) + 12)
    end

    local leftTextW = math.max(220, (WIDTH - 36) - 58 - 12 - rightUsedW - 14)
    panel.detailTitle:SetWidth(leftTextW)
    panel.actionLabel:SetWidth(leftTextW)
    panel.locationHint:SetWidth(leftTextW)

    local quickActions = (type(P.QuickActions) == "function") and P.QuickActions(goal) or nil
    if type(quickActions) ~= "table" or #quickActions == 0 then
        quickActions = fallbackQuickActions(goal)
    end
    local actionCount = math.min(5, #quickActions)
    local ax = 0
    for i = 1, 5 do
        local btn = panel.quickBtns[i]
        local act = i <= actionCount and quickActions[i] or nil
        if act and act.label and act.label ~= "" then
            btn.action = act
            setToneButton(btn, act.label, act.tone or "default", false)
            local bw = fitButtonWidth(btn, 78, 176, 24)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", panel.actionBar, "TOPLEFT", ax, -2)
            btn:Show()
            ax = ax + bw + 6
        else
            btn.action = nil
            btn:Hide()
        end
    end

    local hasNotice = notice ~= nil and notice ~= ""
    local availNoticeW = (WIDTH - 36) - ax - 10
    local showNotice = hasNotice and availNoticeW >= 110
    panel.actionNotice:SetShown(showNotice)
    if showNotice then
        panel.actionNotice.label:SetText(notice)
        local nw = math.max(110, math.min(availNoticeW, math.ceil(safeTextWidth(panel.actionNotice.label, 120) + 22)))
        panel.actionNotice:SetWidth(nw)
        panel.actionNotice.label:SetWidth(nw - 16)
    end

    local showActionBar = actionCount > 0 or showNotice
    panel.actionBar:SetShown(showActionBar)
    local tabsAnchor = showActionBar and panel.actionBar or panel.overview

    buttonState(panel.back, L("BACK_TODAY"))
    buttonState(panel.favorite, L(goal.favorite and "FAVORITE_REMOVE" or "FAVORITE_ADD"), goal.favorite)
    local needsChain = goal.key == "chain" and not goal.target
    local planLabel = needsChain and "PLAN_PICK_CHAIN" or (goal.planned and "PLAN_REMOVE" or "PLAN_ADD")
    buttonState(panel.plan, L(planLabel), goal.planned, needsChain)
    panel.plan:ClearAllPoints()
    panel.plan:SetPoint("TOPRIGHT", goal.key == "chain" and -417 or -161, -61)
    buttonState(panel.selected, L("CHAIN_SELECTED"))
    buttonState(panel.stop, L("CHAIN_STOP"), false, not P.FollowedChain())

    local isGear = goal.key == "gear"
    local hasSteps = P.HasSteps(goal.key)
    local currentMode = mode or "PROCEED"
    panel.actions.STEPS:SetShown(hasSteps)
    panel.actions.PREPARE:SetShown(not isGear)
    local tx = 0
    for _, key in ipairs(modes) do
        local control = panel.actions[key]
        if control:IsShown() then
            control:ClearAllPoints()
            control:SetPoint("TOPLEFT", tabsAnchor, "BOTTOMLEFT", tx, -6)
            tx = tx + 134
        end
        local labelKey = key
        if isGear and key == "PROCEED" then labelKey = "GEAR_COMPARE" end
        if isGear and key == "REWARDS" then labelKey = "GEAR_ROUTES" end
        buttonState(control, L(labelKey), key == currentMode)
    end
    panel.jump:ClearAllPoints()
    panel.jump:SetPoint("TOPRIGHT", tabsAnchor, "BOTTOMRIGHT", 0, -6)

    local compareGear = isGear and currentMode == "PROCEED"
    panel.gearPane:SetShown(compareGear)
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
        panel.guide:Hide()
        panel.sectionsPane:Hide()
        panel.checklist:Hide()
        panel.nextCard:Hide()
        panel.rewardCard:Hide()
        panel.relatedCard:Hide()
        drawGear()
    else
        local mainPane = drawGuide(goal, currentMode)
        if isGear then
            panel.gearRouteButtons:ClearAllPoints()
            panel.gearRouteButtons:SetPoint("TOPLEFT", mainPane, "BOTTOMLEFT", 0, -8)
            panel.detailContent:SetHeight(mainPane:GetHeight() + 44)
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
        for idx = 1, #panel.statusPills do
            local pill = panel.statusPills[idx]
            local info = summaries[idx]
            if pill and info then
                pill.info = info
                pill.key = info.key
                if pill.icon then setIcon(pill.icon, info.icon) end
                local active = tab == info.key
                local tint = statuses[info.state] or muted
                pill.label:SetText(info.label)
                UI:ApplySurface(pill, active and chosenColor or buttonColor, active and gold or border)
                if ns.Skin then ns.Skin.Select(pill, active) end
                colorText(pill.label, active and gold or tint)
                pill.dot:SetColorTexture(tint[1], tint[2], tint[3], 1)
                pill:Show()
            elseif pill then
                pill:Hide()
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
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(false)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    UI:ApplySurface(frame, surface, border)
    if ns.Skin then ns.Skin.Window(frame) end
    local look = rawget(_G, "BayzUILook")
    if look and look.WindowRim then look.WindowRim(frame, gold) end
    if look and look.ManageWindow then look.ManageWindow(frame) end
    ns.GamePad.KeepOnScreen(frame)

    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(56)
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
    setIcon(makeIcon(header, 32, 18, -12), "INV_Misc_Book_11")
    frame.title = UI:CreateLabel(header, "GameFontNormalLarge", "LEFT", header, "LEFT", 58, 0, gold)
    frame.title:SetWidth(205)
    frame.title:SetJustifyH("LEFT")
    frame.title:SetWordWrap(false)
    if look and look.Text then
        look.Text(frame.title, "outline", { height = 18 })
    else
        setSize(frame.title, 18)
    end

    local close = CreateFrame("Button", nil, header, "BackdropTemplate")
    close:SetSize(22, 22)
    close:SetPoint("RIGHT", -12, 0)
    close.label = UI:CreateLabel(close, "GameFontHighlightSmall", "CENTER", close, "CENTER", 0, 0, { 1, 1, 1 })
    close.label:SetText("X")
    close.label:SetTextColor(1, 1, 1)
    UI:ApplySurface(close, { 0.227, 0.110, 0.118, 0.96 }, { 0.878, 0.388, 0.361, 1 })
    if ns.Skin and ns.Skin.Button then ns.Skin.Button(close, "red") end
    if look and look.ControlIcon then look.ControlIcon(close, "close", 12, close.label, true) end
    close:HookScript("OnClick", function() frame:Hide() end)
    frame.closeButton = close
    if type(UISpecialFrames) == "table" then UISpecialFrames[#UISpecialFrames + 1] = frame:GetName() end

    frame.statusPills = {}
    local pillIcons = { "INV_Sword_27", "INV_Misc_ScrollUnrolled01", "INV_Misc_Coin_02", "INV_BannerPVP_02" }
    for idx = 1, 4 do
        local pill = button(header, 146, 26, function(self)
            if self.key then choose(self.key) end
        end)
        pill:SetPoint("RIGHT", header, "RIGHT", -44 - (4 - idx) * 152, 0)
        pill.icon = makeIcon(pill, 16, 7, -5)
        setIcon(pill.icon, pillIcons[idx])
        pill.dot = fill(pill, "OVERLAY", gold)
        pill.dot:SetSize(5, 5)
        pill.dot:SetPoint("RIGHT", pill, "RIGHT", -7, 0)
        pill.label:ClearAllPoints()
        pill.label:SetPoint("LEFT", 27, 0)
        pill.label:SetPoint("RIGHT", -15, 0)
        pill.label:SetJustifyH("LEFT")
        pill.label:SetWordWrap(false)
        setSize(pill.label, 11)
        pill:HookScript("OnEnter", function(self)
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
        pill:HookScript("OnLeave", function(self)
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        frame.statusPills[idx] = pill
    end

    local home = CreateFrame("Frame", nil, frame)
    home:SetAllPoints()
    frame.homePane = home
    frame.filters = {}
    local rail = CreateFrame("Frame", nil, home, "BackdropTemplate")
    rail:SetPoint("TOPLEFT", 18, -72)
    rail:SetPoint("BOTTOMLEFT", 18, 16)
    rail:SetWidth(185)
    UI:ApplySurface(rail, cardColor, border)
    if ns.Skin then ns.Skin.Card(rail) end
    frame.navTitle = label(rail, "GameFontNormal", 13, -12, gold, 14)
    for index, entry in ipairs(filters) do
        local key = entry[1]
        local control = button(rail, 161, 32, function()
            filter = key
            frame.grid:SetVerticalScroll(0)
            refresh()
        end)
        control:SetPoint("TOPLEFT", 12, -34 - (index - 1) * 36)
        control.activeBar = fill(control, "OVERLAY", gold)
        control.activeBar:SetPoint("TOPLEFT", 1, -1)
        control.activeBar:SetPoint("BOTTOMLEFT", 1, 1)
        control.activeBar:SetWidth(3)
        control.activeBar:Hide()
        control.label:ClearAllPoints()
        control.label:SetPoint("LEFT", 38, 0)
        control.label:SetPoint("RIGHT", -28, 0)
        control.label:SetJustifyH("LEFT")
        control.label:SetWordWrap(false)
        setSize(control.label, 12)
        control.count = UI:CreateLabel(control, "GameFontHighlightSmall", "RIGHT", control, "RIGHT", -7, 0, muted)
        setIcon(makeIcon(control, 18, 11, -7), entry[2])
        frame.filters[key] = control
    end
    local railDivider = fill(rail, "ARTWORK", { border[1], border[2], border[3], 0.55 })
    railDivider:SetPoint("TOPLEFT", 12, -38 - #filters * 36)
    railDivider:SetPoint("TOPRIGHT", -12, -38 - #filters * 36)
    railDivider:SetHeight(1)

    frame.gearShortcut = button(rail, 161, 32, function() choose("gear") end)
    frame.gearShortcut:SetPoint("TOPLEFT", 12, -46 - #filters * 36)
    frame.gearShortcut.label:ClearAllPoints()
    frame.gearShortcut.label:SetPoint("LEFT", 38, 0)
    frame.gearShortcut.label:SetPoint("RIGHT", -8, 0)
    frame.gearShortcut.label:SetJustifyH("LEFT")
    frame.gearShortcut.label:SetWordWrap(false)
    setSize(frame.gearShortcut.label, 12)
    setIcon(makeIcon(frame.gearShortcut, 18, 11, -7), "INV_Chest_Plate01")

    local levelFilterBtn = button(rail, 161, 30, function()
        if P.ToggleHideLocked then P.ToggleHideLocked() end
        frame.grid:SetVerticalScroll(0)
        refresh()
    end)
    levelFilterBtn:SetPoint("TOPLEFT", 12, -84 - #filters * 36)
    levelFilterBtn.activeBar = fill(levelFilterBtn, "OVERLAY", gold)
    levelFilterBtn.activeBar:SetPoint("TOPLEFT", 1, -1)
    levelFilterBtn.activeBar:SetPoint("BOTTOMLEFT", 1, 1)
    levelFilterBtn.activeBar:SetWidth(3)
    levelFilterBtn.activeBar:Hide()
    setIcon(makeIcon(levelFilterBtn, 16, 11, -7), "INV_Misc_Spyglass_02")
    levelFilterBtn.label:ClearAllPoints()
    levelFilterBtn.label:SetPoint("LEFT", 34, 0)
    levelFilterBtn.label:SetPoint("RIGHT", -32, 0)
    levelFilterBtn.label:SetJustifyH("LEFT")
    levelFilterBtn.label:SetWordWrap(false)
    setSize(levelFilterBtn.label, 11)
    levelFilterBtn.tag = UI:CreateLabel(levelFilterBtn, "GameFontHighlightSmall", "RIGHT", levelFilterBtn, "RIGHT", -7, 0, muted)
    setSize(levelFilterBtn.tag, 10)
    levelFilterBtn:HookScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L("LEVEL_FILTER"), gold[1], gold[2], gold[3])
        GameTooltip:AddLine(L("LEVEL_FILTER_TIP"), white[1], white[2], white[3], true)
        if (self.lockedTotal or 0) > 0 then
            GameTooltip:AddLine(string.format(L("LEVEL_FILTER_HIDDEN"), self.hiddenCount or 0), skyMuted[1], skyMuted[2], skyMuted[3], true)
        end
        GameTooltip:Show()
    end)
    levelFilterBtn:HookScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    frame.levelFilterBtn = levelFilterBtn

    local railSummary = CreateFrame("Frame", nil, rail, "BackdropTemplate")
    railSummary:SetPoint("BOTTOMLEFT", 10, 10)
    railSummary:SetPoint("BOTTOMRIGHT", -10, 10)
    railSummary:SetHeight(72)
    UI:ApplySurface(railSummary, { .048, .072, .106, 0.96 }, { border[1], border[2], border[3], 0.85 })
    local sumTop = fill(railSummary, "ARTWORK", { gold[1], gold[2], gold[3], 0.65 })
    sumTop:SetPoint("TOPLEFT", 1, -1)
    sumTop:SetPoint("TOPRIGHT", -1, -1)
    sumTop:SetHeight(2)
    railSummary.counts = label(railSummary, "GameFontNormal", 10, -10, ivory, 12)
    railSummary.counts:SetWidth(145)
    railSummary.counts:SetJustifyH("LEFT")
    railSummary.counts:SetWordWrap(false)
    railSummary.resetLabel = label(railSummary, "GameFontHighlightSmall", 10, -31, muted, 10)
    railSummary.resetLabel:SetWidth(145)
    railSummary.resetLabel:SetJustifyH("LEFT")
    railSummary.resetLabel:SetWordWrap(false)
    railSummary.resetTime = label(railSummary, "GameFontHighlight", 10, -47, gold, 11)
    railSummary.resetTime:SetWidth(145)
    railSummary.resetTime:SetJustifyH("LEFT")
    railSummary.resetTime:SetWordWrap(false)
    frame.railSummary = railSummary

    local search = CreateFrame("EditBox", nil, home, "BackdropTemplate")
    search:SetPoint("TOPLEFT", LIST_LEFT, -72)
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

    local feature = CreateFrame("Button", nil, home, "BackdropTemplate")
    feature:SetSize(LIST_WIDTH, 96)
    UI:ApplySurface(feature, heroColor, heroBorder)
    feature:SetPoint("TOPLEFT", LIST_LEFT, -108)
    feature:SetScript("OnClick", function(self) choose(self.key, self.questID) end)
    local heroHl = fill(feature, "HIGHLIGHT", { .98, .79, .49, 0.06 })
    heroHl:SetAllPoints()
    feature:HookScript("OnEnter", function(self)
        UI:ApplySurface(self, heroHover, heroHoverBorder)
    end)
    feature:HookScript("OnLeave", function(self)
        UI:ApplySurface(self, heroColor, heroBorder)
    end)
    local heroEdge = fill(feature, "ARTWORK", gold)
    heroEdge:SetPoint("TOPLEFT", 1, -1)
    heroEdge:SetPoint("BOTTOMLEFT", 1, 1)
    heroEdge:SetWidth(3)
    local heroShimmer = fill(feature, "ARTWORK", { gold[1], gold[2], gold[3], 0.35 })
    heroShimmer:SetPoint("TOPLEFT", 4, -1)
    heroShimmer:SetPoint("TOPRIGHT", -1, -1)
    heroShimmer:SetHeight(2)
    local plaque = CreateFrame("Frame", nil, feature, "BackdropTemplate")
    plaque:SetSize(48, 48)
    plaque:SetPoint("TOPLEFT", 14, -14)
    UI:ApplySurface(plaque, { .048, .072, .108, 1 }, heroBorder)
    feature.icon = makeIcon(plaque, 42, 3, -3)
    feature.kicker = label(feature, "GameFontNormal", 74, -10, gold, 12)
    feature.kicker:SetWidth(LIST_WIDTH - 216)
    feature.kicker:SetJustifyH("LEFT")
    feature.kicker:SetWordWrap(false)
    feature.heading = label(feature, "GameFontNormalLarge", 74, -26, white, 18)
    feature.heading:SetWidth(LIST_WIDTH - 220)
    feature.heading:SetJustifyH("LEFT")
    feature.heading:SetWordWrap(false)
    if look and look.Text then
        look.Text(feature.heading, "outline", { height = 18 })
    end
    feature.summary = label(feature, "GameFontHighlight", 74, -50, ivory, 13)
    feature.where = label(feature, "GameFontHighlight", 74, -68, skyMuted, 11)
    feature.where:ClearAllPoints()
    feature.where:SetPoint("TOPLEFT", feature.summary, "BOTTOMLEFT", 0, -3)
    feature.resetDate = label(feature, "GameFontHighlight", 74, -84, { .88, .77, .55 }, 11)
    feature.resetDate:SetWidth(LIST_WIDTH - 200)
    feature.resetDate:SetJustifyH("LEFT")
    feature.resetDate:SetWordWrap(false)
    feature.summary:SetWidth(LIST_WIDTH - 200)
    feature.where:SetWidth(LIST_WIDTH - 200)
    feature.summary:SetJustifyH("LEFT")
    feature.where:SetJustifyH("LEFT")
    feature.summary:SetWordWrap(true)
    feature.where:SetWordWrap(true)
    feature.statusBadge = CreateFrame("Frame", nil, feature, "BackdropTemplate")
    feature.statusBadge:SetSize(84, 20)
    feature.statusBadge:SetPoint("TOPRIGHT", feature, "TOPRIGHT", -12, -10)
    feature.status = UI:CreateLabel(feature.statusBadge, "GameFontHighlightSmall", "CENTER", feature.statusBadge, "CENTER", 0, 0, gold)
    setSize(feature.status, 11)
    feature.openBadge = CreateFrame("Frame", nil, feature, "BackdropTemplate")
    feature.openBadge:SetSize(78, 22)
    feature.openBadge:SetPoint("BOTTOMRIGHT", feature, "BOTTOMRIGHT", -12, 10)
    UI:ApplySurface(feature.openBadge, { .24, .185, .095, 0.96 }, { .92, .73, .38, 0.95 })
    feature.open = UI:CreateLabel(feature.openBadge, "GameFontNormal", "CENTER", feature.openBadge, "CENTER", 0, 0, { 1, .86, .56 })
    setSize(feature.open, 12)
    frame.feature = feature
    frame.empty = label(home, "GameFontHighlight", LIST_LEFT, -117, muted, 15)
    frame.empty:SetWidth(LIST_WIDTH)
    frame.empty:SetJustifyH("LEFT")
    frame.listTitle = label(home, "GameFontNormal", LIST_LEFT, -275, gold, 14)
    frame.listTitle:ClearAllPoints()
    frame.listTitle:SetPoint("TOPLEFT", feature, "BOTTOMLEFT", 0, -8)
    frame.grid, frame.gridContent = makeScroll(home, 110, 16, LIST_LEFT)
    frame.cards = {}

    local detail = CreateFrame("Frame", nil, frame)
    detail:SetAllPoints()
    frame.detailPane = detail
    frame.back = button(detail, 123, 26, function() choose(HOME) end)
    frame.back:SetPoint("TOPLEFT", 18, -61)
    frame.favorite = button(detail, 136, 26, function() P.ToggleFavorite(tab); refresh() end)
    frame.favorite:SetPoint("TOPRIGHT", -18, -61)
    frame.plan = button(detail, 177, 26, function() P.TogglePlan(tab, chainTarget()); refresh() end)
    local overview = CreateFrame("Frame", nil, detail, "BackdropTemplate")
    overview:SetPoint("TOPLEFT", 18, -93)
    overview:SetPoint("TOPRIGHT", -18, -93)
    overview:SetHeight(76)
    frame.overview = overview
    UI:ApplySurface(overview, cardColor, border)
    if ns.Skin then ns.Skin.Card(overview) end
    frame.detailIcon = makeIcon(overview, 34, 13, -11)
    frame.detailTitle = label(overview, "GameFontNormalLarge", 58, -9, white, 17)
    frame.detailTitle:SetWidth(WIDTH - 390)
    frame.detailTitle:SetJustifyH("LEFT")
    setSingleLine(frame.detailTitle)
    frame.detailStatus = UI:CreateLabel(overview, "GameFontHighlight", "TOPRIGHT", overview, "TOPRIGHT", -12, -12, gold)
    setSize(frame.detailStatus, 13)
    frame.fraction = UI:CreateLabel(overview, "GameFontHighlightSmall", "TOPRIGHT", overview, "TOPRIGHT", -12, -32, white)
    frame.detailBar = makeMeter(overview, WIDTH - 106, 58, -68)
    frame.detailBar.background:ClearAllPoints()
    frame.detailBar.background:SetPoint("BOTTOMLEFT", 58, 5)
    frame.actionLabel = label(overview, "GameFontHighlight", 58, -31, gold, 13)
    frame.actionLabel:SetWidth(WIDTH - 390)
    frame.actionLabel:SetJustifyH("LEFT")
    setSingleLine(frame.actionLabel)
    frame.locationHint = label(overview, "GameFontHighlight", 58, -49, muted, 11)
    frame.locationHint:SetWidth(WIDTH - 390)
    frame.locationHint:SetJustifyH("LEFT")
    setSingleLine(frame.locationHint)

    frame.kpiCards = {}
    for i = 1, 3 do
        local kpi = CreateFrame("Frame", nil, overview, "BackdropTemplate")
        kpi:SetSize(92, 46)
        UI:ApplySurface(kpi, { .042, .062, .092, .98 }, { .20, .27, .35, .92 })
        kpi.topBar = fill(kpi, "ARTWORK", gold)
        kpi.topBar:SetPoint("TOPLEFT", 1, -1)
        kpi.topBar:SetPoint("TOPRIGHT", -1, -1)
        kpi.topBar:SetHeight(2)
        kpi.lbl = UI:CreateLabel(kpi, "GameFontHighlightSmall", "TOP", kpi, "TOP", 0, -8, muted)
        kpi.lbl:SetWidth(82)
        kpi.lbl:SetJustifyH("CENTER")
        setSize(kpi.lbl, 10)
        setSingleLine(kpi.lbl)
        kpi.val = UI:CreateLabel(kpi, "GameFontNormal", "BOTTOM", kpi, "BOTTOM", 0, 8, ivory)
        kpi.val:SetWidth(84)
        kpi.val:SetJustifyH("CENTER")
        setSize(kpi.val, 13)
        setSingleLine(kpi.val)
        kpi:Hide()
        frame.kpiCards[i] = kpi
    end

    local cratePopup
    toggleCratePopup = function()
        if not cratePopup then
            cratePopup = CreateFrame("Frame", "BayzUIQuestSupplyCratePopup", frame, "BackdropTemplate")
            cratePopup:SetSize(460, 220)
            cratePopup:SetPoint("CENTER", frame, "CENTER", 0, 10)
            cratePopup:SetFrameStrata("FULLSCREEN_DIALOG")
            cratePopup:SetClampedToScreen(true)
            cratePopup:EnableMouse(true)
            UI:ApplySurface(cratePopup, surface, gold)
            if ns.Skin and ns.Skin.Window then ns.Skin.Window(cratePopup) end
            if type(UISpecialFrames) == "table" then
                local listed = false
                for i = 1, #UISpecialFrames do
                    if UISpecialFrames[i] == "BayzUIQuestSupplyCratePopup" then listed = true; break end
                end
                if not listed then UISpecialFrames[#UISpecialFrames + 1] = "BayzUIQuestSupplyCratePopup" end
            end

            local headerBand = fill(cratePopup, "BACKGROUND", { 0.090, 0.129, 0.165, 0.98 })
            headerBand:SetPoint("TOPLEFT", cratePopup, "TOPLEFT", 1, -1)
            headerBand:SetPoint("TOPRIGHT", cratePopup, "TOPRIGHT", -1, -1)
            headerBand:SetHeight(32)

            local headerLine = fill(cratePopup, "BORDER", { gold[1], gold[2], gold[3], 0.85 })
            headerLine:SetPoint("TOPLEFT", cratePopup, "TOPLEFT", 1, -33)
            headerLine:SetPoint("TOPRIGHT", cratePopup, "TOPRIGHT", -1, -33)
            headerLine:SetHeight(2)

            cratePopup.title = label(cratePopup, "GameFontNormal", 14, -10, gold, 14)
            if ns.Skin and ns.Skin.Header then ns.Skin.Header(cratePopup, headerLine, headerBand) end

            local closeBtn = CreateFrame("Button", nil, cratePopup, "BackdropTemplate")
            closeBtn:SetSize(22, 22)
            closeBtn:SetPoint("TOPRIGHT", -6, -6)
            closeBtn.label = UI:CreateLabel(closeBtn, "GameFontHighlightSmall", "CENTER", closeBtn, "CENTER", 0, 0, { 1, 1, 1 })
            closeBtn.label:SetText("X")
            closeBtn.label:SetTextColor(1, 1, 1)
            UI:ApplySurface(closeBtn, { 0.227, 0.110, 0.118, 0.96 }, { 0.878, 0.388, 0.361, 1 })
            if ns.Skin and ns.Skin.Button then ns.Skin.Button(closeBtn, "red") end
            local look = rawget(_G, "BayzUILook")
            if look and look.ControlIcon then look.ControlIcon(closeBtn, "close", 12, closeBtn.label, true) end
            closeBtn:HookScript("OnClick", function() cratePopup:Hide() end)
            cratePopup.closeBtn = closeBtn
            cratePopup.rows = {}
            cratePopup:Hide()
        end
        if cratePopup:IsShown() then cratePopup:Hide(); return end
        cratePopup.title:SetText(L("UNDERMINE_CRATE_TITLE"))
        local drops = P.UndermineCrateDrops and P.UndermineCrateDrops() or {}
        local isKo = ns:L("PROGRESS_LANGUAGE") == "ko"
        local y = -44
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
            local rh = math.max(22, math.ceil((r:GetStringHeight() or 14) + 10))
            y = y - rh
        end
        for i = #drops + 1, #cratePopup.rows do cratePopup.rows[i]:Hide() end
        cratePopup:SetHeight(math.max(160, -y + 18))
        cratePopup:Show()
    end

    local pvpRing = CreateFrame("Frame", nil, overview, "BackdropTemplate")
    pvpRing:SetSize(44, 44)
    pvpRing:SetPoint("TOPRIGHT", overview, "TOPRIGHT", -12, -12)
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
    resetBar:SetPoint("BOTTOMLEFT", 58, 12)
    resetBar:SetPoint("BOTTOMRIGHT", -12, 12)
    resetBar:SetHeight(18)
    UI:ApplySurface(resetBar, chosenColor, { .42, .33, .22 })
    if ns.Skin then ns.Skin.Input(resetBar) end
    resetBar.when = UI:CreateLabel(resetBar, "GameFontHighlight", "LEFT", resetBar, "LEFT", 10, 0, gold)
    resetBar.remaining = UI:CreateLabel(resetBar, "GameFontHighlightSmall", "RIGHT", resetBar, "RIGHT", -10, 0, white)
    setSize(resetBar.when, 11)
    setSize(resetBar.remaining, 11)
    frame.resetBar = resetBar

    local actionBar = CreateFrame("Frame", nil, detail)
    actionBar:SetPoint("TOPLEFT", overview, "BOTTOMLEFT", 0, -6)
    actionBar:SetPoint("TOPRIGHT", overview, "BOTTOMRIGHT", 0, -6)
    actionBar:SetHeight(28)
    local abLine = fill(actionBar, "ARTWORK", { border[1], border[2], border[3], .32 })
    abLine:SetPoint("BOTTOMLEFT", 0, 0)
    abLine:SetPoint("BOTTOMRIGHT", 0, 0)
    abLine:SetHeight(1)
    frame.actionBar = actionBar

    frame.quickBtns = {}
    for i = 1, 5 do
        local qb = button(actionBar, 94, 24, function(self)
            local act = self.action
            if not act then return end
            if act.kind == "crate_popup" then
                toggleCratePopup()
            else
                runActionResult(act.run)
            end
        end)
        setSize(qb.label, 12)
        setSingleLine(qb.label)
        qb:Hide()
        frame.quickBtns[i] = qb
    end

    local actionNotice = CreateFrame("Button", nil, actionBar, "BackdropTemplate")
    actionNotice:SetHeight(22)
    actionNotice:SetPoint("RIGHT", actionBar, "RIGHT", 0, 1)
    UI:ApplySurface(actionNotice, { .075, .175, .130, .95 }, { .34, .78, .59, .75 })
    actionNotice.label = UI:CreateLabel(actionNotice, "GameFontHighlightSmall", "CENTER", actionNotice, "CENTER", 0, 0, { .68, .96, .80 })
    setSize(actionNotice.label, 11)
    setSingleLine(actionNotice.label)
    actionNotice:SetScript("OnClick", function()
        notice = nil
        refresh()
    end)
    actionNotice:SetScript("OnEnter", function(self)
        if GameTooltip and notice and notice ~= "" then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(notice, .68, .96, .80, 1, true)
            GameTooltip:Show()
        end
    end)
    actionNotice:SetScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    actionNotice:Hide()
    frame.actionNotice = actionNotice

    frame.actions = {}
    for index, key in ipairs(modes) do
        local control = button(detail, 126, 26, function()
            mode, notice, locationMessage = key, nil, nil
            frame.detail:SetVerticalScroll(0)
            frame.stepScroll:SetVerticalScroll(0)
            if tab == "gear" and key == "PROCEED" then requestGearScan() else refresh() end
        end)
        control:SetPoint("TOPLEFT", actionBar, "BOTTOMLEFT", (index - 1) * 134, -6)
        setSize(control.label, 12)
        setSingleLine(control.label)
        frame.actions[key] = control
    end
    frame.chainControls = CreateFrame("Frame", nil, detail)
    frame.chainControls:SetPoint("TOPRIGHT", -165, -61)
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
    frame.sectionsPane = ensureSectionsPane(frame.detailContent)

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
        frame:SetScript("OnShow", function()
            if timer then timer:Cancel(); timer = nil end
            timer = C_Timer.NewTicker(30, refresh)
        end)
        frame:SetScript("OnHide", function()
            if timer then timer:Cancel(); timer = nil end
            cancelUndermineResetConfirm()
        end)
    else
        frame:SetScript("OnHide", function()
            cancelUndermineResetConfirm()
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
    "BOSS_KILL", "ENCOUNTER_END", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "LEARNED_SPELL_IN_TAB",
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
            gp.PlaceLauncherDefault(launcherBtn, savedDB and savedDB.firstLayout)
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
        launcherBtn:HookScript("OnHide", function(self)
            if self.dragging or self.moving then
                local gp = _G.BayzUI_GamePad or ns.GamePad
                if gp and gp.EndLauncherDrag then
                    gp.EndLauncherDrag(self)
                end
            end
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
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
