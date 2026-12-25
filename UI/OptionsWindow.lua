local _, ns = ...
local ipairs, pairs, pcall, rawget, tonumber, tostring, type =
    ipairs, pairs, pcall, rawget, tonumber, tostring, type
local format = string.format

local SettingsDialog = ns.SettingsDialog or {}
ns.SettingsDialog = SettingsDialog

local ICON_PATH = "Interface\\AddOns\\BayzUI-Quest\\Media\\Icon"
local SETTINGS_NAME = "BayzUIQuestSettings"
local DONATE_URL = "https://buymeacoffee.com/qqhrqqhr2"

local STYLE = {
    bgMain  = { 0.071, 0.094, 0.122, 0.96 },
    border  = { 0.204, 0.298, 0.357, 1.00 },
    accent  = { 0.478, 0.635, 0.969, 1.00 },
    text    = { 0.929, 0.957, 0.969, 1.00 },
}

local FLAT_BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
    insets = { left = 0, right = 0, top = 0, bottom = 0 },
}

function SettingsDialog.assignSolidColor(tex, r, g, b, a)
    if not tex then return end
    if tex.SetColorTexture then
        tex:SetColorTexture(r, g, b, a or 1)
    elseif tex.SetTexture then
        tex:SetTexture(r, g, b, a or 1)
    end
end

function SettingsDialog.commitFlatBackdrop(frame, bg, border)
    if not frame or not frame.SetBackdrop then return end
    frame:SetBackdrop(FLAT_BACKDROP)
    local b = bg or STYLE.bgMain
    local e = border or STYLE.border
    frame:SetBackdropColor(b[1], b[2], b[3], b[4] or 1)
    frame:SetBackdropBorderColor(e[1], e[2], e[3], e[4] or 1)
end

local function refreshMapMarks()
    if ns.RefreshQuestLogPins then pcall(ns.RefreshQuestLogPins) end
    if ns.RefreshQuestObjectivePins then pcall(ns.RefreshQuestObjectivePins) end
end

local toastFrame

function ns:ShowScaleToast(frameName, scalePct)
    if not toastFrame then
        toastFrame = CreateFrame("Frame", "BayzUIQuestToast", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        toastFrame:SetSize(250, 32)
        toastFrame:SetPoint("TOP", UIParent, "TOP", 0, -140)
        toastFrame:SetFrameStrata("TOOLTIP")
        local look = rawget(_G, "BayzUILook")
        if look and look.Panel then
            toastFrame.lookPanel = look.Panel(toastFrame, "window")
            if look.WindowRim then
                toastFrame.lookRim = look.WindowRim(toastFrame, STYLE.accent)
            end
        else
            SettingsDialog.commitFlatBackdrop(toastFrame, STYLE.bgMain, STYLE.accent)
        end

        local bar = toastFrame:CreateTexture(nil, "ARTWORK")
        bar:SetHeight(2)
        bar:SetPoint("BOTTOMLEFT", toastFrame, "BOTTOMLEFT", 1, 1)
        bar:SetPoint("BOTTOMRIGHT", toastFrame, "BOTTOMRIGHT", -1, 1)
        SettingsDialog.assignSolidColor(bar, unpack(STYLE.accent))

        local displayText = toastFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        displayText:SetPoint("CENTER", 0, 1)
        displayText:SetTextColor(unpack(STYLE.text))
        if look and look.Text then look.Text(displayText, "outline") end
        toastFrame.txt = displayText

        toastFrame:SetScript("OnUpdate", function(self, elapsed)
            self.timer = (self.timer or 0) - elapsed
            if self.timer <= 0 then
                self:Hide()
            elseif self.timer < 0.35 then
                self:SetAlpha(self.timer / 0.35)
            else
                self:SetAlpha(1)
            end
            self:EnableMouse(self.timer > 0.1)
        end)
        toastFrame:Hide()
    end

    toastFrame.txt:SetText(format(self:L("TOAST_SCALE"), tostring(frameName), scalePct or 100))
    local boxWidth = (toastFrame.txt:GetStringWidth() or 180) + 36
    if boxWidth < 200 then boxWidth = 200 end
    toastFrame:SetWidth(boxWidth)
    toastFrame.timer = 1.35
    toastFrame:SetAlpha(1)
    toastFrame:Show()
end

local settingsWin, canvasHandle

local function tr(ko, en)
    local lang = ns:InitializeDatabase().lang or "Auto"
    if lang == "Auto" then
        return (GetLocale and GetLocale() == "koKR") and ko or en
    end
    return (lang == "koKR" or lang == "ko") and ko or en
end

function ns:ShowDonate()
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.OpenDonate) == "function" then
        lib.OpenDonate({
            url = DONATE_URL,
            icon = ICON_PATH,
            text = tr,
        })
    end
end

local function ensureWindow()
    if settingsWin then return settingsWin end
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) ~= "table" or type(lib.New) ~= "function" then return nil end

    local langOptions = function()
        local out = {}
        for i, item in ipairs(ns.SUPPORTED_LANGS or {}) do
            out[i] = { value = item.code, text = item.label }
        end
        return out
    end

    local function toggleRow(dbKey, labelKey, defaultOn, after, extra)
        local row = {
            kind = "toggle",
            key = dbKey,
            text = function() return ns:L(labelKey) end,
            get = function()
                local db = ns:InitializeDatabase()
                if db[dbKey] == nil then return defaultOn and true or false end
                return db[dbKey] and true or false
            end,
            set = function(on)
                local db = ns:InitializeDatabase()
                db[dbKey] = on and true or false
                if after then after(db[dbKey], db) end
            end,
        }
        if type(extra) == "table" then
            for k, v in pairs(extra) do row[k] = v end
        end
        return row
    end

    settingsWin = lib.New({
        name = SETTINGS_NAME,
        title = function() return ns:L("ADDON_TITLE") end,
        subtitle = function() return ns:L("ADDON_SUBTITLE") end,
        icon = ICON_PATH,
        accent = STYLE.accent,
        text = tr,
        place = function() return ns:InitializeDatabase().settingsPoint end,
        onMove = function(p, rp, x, y)
            ns:InitializeDatabase().settingsPoint = { p, rp, x, y }
        end,
        tabs = {
            {
                key = "tracker",
                text = { "추적기·자동화", "Tracker & Automation" },
                sections = {
                    {
                        column = 1,
                        text = function() return ns:L("SECTION_TRACKER") end,
                        rows = {
                            { kind = "choice", key = "lang", list = true,
                                text = function() return ns:L("OPT_LANGUAGE") end,
                                options = langOptions,
                                get = function() return ns:InitializeDatabase().lang or "Auto" end,
                                set = function(code)
                                    ns:InitializeDatabase().lang = code
                                    ns:RefreshSettingsUI()
                                    refreshMapMarks()
                                end },
                            toggleRow("enableTracker", "OPT_ENABLE_TRACKER", true, function()
                                if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                            end),
                            toggleRow("todayIcon", "OPT_TODAY_ICON", true, function()
                                if ns.UpdateTodayLauncher then ns:UpdateTodayLauncher() end
                            end),
                            toggleRow("hideDefaultTracker", "OPT_HIDE_DEFAULT_TRACKER", true, function()
                                if ns.ApplyDefaultTrackerVisibility then ns:ApplyDefaultTrackerVisibility() end
                            end, { enabled = function() return ns:InitializeDatabase().enableTracker ~= false end }),
                            toggleRow("trackerTrackAll", "OPT_TRACKER_ALL_QUESTS", true, function(on, db)
                                if on then db.trackerHiddenQuests = {} end
                                if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                            end, { enabled = function() return ns:InitializeDatabase().enableTracker ~= false end }),
                            toggleRow("trackerShowZone", "OPT_TRACKER_SHOW_ZONE", true, function()
                                if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                            end, { enabled = function() return ns:InitializeDatabase().enableTracker ~= false end }),
                            toggleRow("trackerShowBg", "OPT_TRACKER_SHOW_BG", true, function()
                                if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                            end, { enabled = function() return ns:InitializeDatabase().enableTracker ~= false end }),
                            { kind = "number", key = "trackerOpacity",
                                text = function() return ns:L("OPT_TRACKER_OPACITY") end,
                                min = 20, max = 100, step = 5, bigStep = 10,
                                enabled = function()
                                    local db = ns:InitializeDatabase()
                                    return db.enableTracker ~= false and db.trackerShowBg ~= false
                                end,
                                get = function()
                                    local op = tonumber(ns:InitializeDatabase().trackerOpacity) or 1
                                    return math.floor(math.max(0.2, math.min(1, op)) * 100 + 0.5)
                                end,
                                format = function(v) return tostring(v) .. "%" end,
                                set = function(v)
                                    ns:InitializeDatabase().trackerOpacity = math.max(0.2, math.min(1, (tonumber(v) or 100) / 100))
                                    if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                                end },
                            toggleRow("trackerSortByDistance", "OPT_TRACKER_SORT_DISTANCE", false, function()
                                if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                            end, { enabled = function() return ns:InitializeDatabase().enableTracker ~= false end }),
                            toggleRow("trackerShowRadar", "OPT_TRACKER_SHOW_RADAR", true, function()
                                if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                            end, { enabled = function() return ns:InitializeDatabase().enableTracker ~= false end }),
                        },
                    },
                    {
                        column = 2,
                        text = { "현재 상태", "Live Status" },
                        rows = {
                            { kind = "note", key = "questStatusSummary", lines = 2,
                                text = function()
                                    local active, ready = 0, 0
                                    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
                                        local n = C_QuestLog.GetNumQuestLogEntries() or 0
                                        for i = 1, n do
                                            local info = C_QuestLog.GetInfo(i)
                                            if info and not info.isHeader and info.questID and info.questID > 0 and not info.isBounty and not info.isTask then
                                                active = active + 1
                                                if C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID) then
                                                    ready = ready + 1
                                                end
                                            end
                                        end
                                    end
                                    local hasMF = ns.HasMapFinder and ns.HasMapFinder()
                                    local hasGF = type(rawget(_G, "BayzUI_GroupFinderAPI")) == "table"
                                    local shareOn = (ns.DataShare and type(ns.DataShare.isEnabled) == "function" and ns.DataShare.isEnabled())
                                        or (ns:InitializeDatabase().questShareData and true or false)
                                    local function badge(on)
                                        local lbl = ns:L(on and "OPT_STATUS_ON" or "OPT_STATUS_OFF")
                                        return (on and "|cff56c896" or "|cff7a8694") .. lbl .. "|r"
                                    end
                                    local l1 = format(ns:L("OPT_STATUS_ACTIVE"), active, ready)
                                    local l2 = format(ns:L("OPT_STATUS_LINKS"), badge(hasMF), badge(hasGF), badge(shareOn))
                                    return l1 .. "\n" .. l2
                                end },
                        },
                    },
                    {
                        column = 2,
                        text = function() return ns:L("SECTION_QUEST_AUTO") end,
                        rows = {
                            toggleRow("questAutoAccept", "OPT_QUEST_ACCEPT", false, function() if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end end),
                            toggleRow("questAutoComplete", "OPT_QUEST_COMPLETE", false, function() if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end end),
                            toggleRow("questSkipRisky", "OPT_QUEST_SKIP", true, function() if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end end),
                            toggleRow("questMarkBest", "OPT_QUEST_BEST", true, function() if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end end),
                            toggleRow("questSkipItems", "OPT_QUEST_SKIP_ITEMS", false, function() if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end end),
                            toggleRow("questPartyAnnounce", "OPT_QUEST_ANNOUNCE", false, function() if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end end),
                            toggleRow("questAutoShare", "OPT_QUEST_AUTO_SHARE", false, function() if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end end,
                                { tip = function() return ns:L("TIP_QUEST_AUTO_SHARE") end }),
                            toggleRow("trackerPartyStatus", "OPT_TRACKER_PARTY", true, function() if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end end,
                                { tip = function() return ns:L("TIP_TRACKER_PARTY") end }),
                        },
                    },
                },
            },
            {
                key = "map_xp",
                text = { "지도·경험치·지원", "Map, XP & Support" },
                sections = {
                    {
                        column = 1,
                        text = function() return ns:L("SECTION_MAP") .. " · " .. ns:L("SECTION_XP") end,
                        rows = {
                            { kind = "note", key = "mapNote", lines = 1,
                                hidden = function() return ns.HasMapFinder() end,
                                text = function() return ns:L("MAP_NEEDS_MAPFINDER") end },
                            toggleRow("questLogPins", "questLogPins", true, function() refreshMapMarks() end, {
                                enabled = function() return ns.HasMapFinder() end,
                                tip = function() return ns:L("TIP_QUEST_LOG_PINS") end,
                            }),
                            toggleRow("questLogPinsAll", "questLogPinsAll", false, function() refreshMapMarks() end, {
                                enabled = function() return ns.HasMapFinder() and ns:InitializeDatabase().questLogPins ~= false end,
                                tip = function() return ns:L("TIP_QUEST_LOG_PINS_ALL") end,
                            }),
                            toggleRow("questObjectivePins", "questObjectivePins", true, function() refreshMapMarks() end, {
                                enabled = function() return ns.HasMapFinder() end,
                                tip = function() return ns:L("TIP_QUEST_OBJECTIVE_PINS") end,
                            }),
                            toggleRow("questGiverPins", "questGiverPins", true, function() refreshMapMarks() end, {
                                enabled = function() return ns.HasMapFinder() end,
                                tip = function() return ns:L("TIP_QUEST_GIVER_PINS") end,
                            }),
                            toggleRow("questVendorItems", "questVendorItems", true, function() refreshMapMarks() end, {
                                enabled = function() return ns.HasMapFinder() end,
                                tip = function() return ns:L("TIP_QUEST_VENDOR_ITEMS") end,
                            }),
                            { kind = "toggle", key = "questShareData",
                                text = function() return ns:L("questShareData") end,
                                tip = function() return ns:L("TIP_QUEST_SHARE_DATA") end,
                                get = function()
                                    if ns.DataShare and type(ns.DataShare.isEnabled) == "function" then
                                        return ns.DataShare.isEnabled() and true or false
                                    end
                                    return ns:InitializeDatabase().questShareData and true or false
                                end,
                                set = function(on)
                                    ns:InitializeDatabase().questShareData = on and true or false
                                    if ns.DataShare and ns.DataShare.setEnabled then pcall(ns.DataShare.setEnabled) end
                                end },
                            toggleRow("xpWindow", "OPT_XP_WINDOW", true, function()
                                if ns.XP and ns.XP.update then pcall(ns.XP.update) end
                                if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                            end),
                            toggleRow("xpQuestTags", "OPT_XP_QUEST_TAGS", true, function()
                                if ns.XP and ns.XP.update then pcall(ns.XP.update) end
                                if ns.UpdateQuestTracker then ns:UpdateQuestTracker() end
                            end),
                            toggleRow("xpDingAlert", "OPT_XP_DING_ALERT", true, function()
                                if ns.XP and ns.XP.update then pcall(ns.XP.update) end
                            end),
                            toggleRow("xpLevelSummary", "OPT_XP_LEVEL_SUMMARY", true, function()
                                if ns.XP and ns.XP.update then pcall(ns.XP.update) end
                            end),
                            toggleRow("hcSoloAlert", "OPT_HC_SOLO_ALERT", true, function()
                                if ns.HardcoreAlert and ns.HardcoreAlert.Refresh then pcall(ns.HardcoreAlert.Refresh) end
                            end, { tip = function() return ns:L("TIP_HC_SOLO_ALERT") end }),
                            toggleRow("bgTimerBar", "OPT_BG_TIMER_BAR", true, function()
                                if ns.BattlegroundTimer and ns.BattlegroundTimer.RefreshUI then pcall(ns.BattlegroundTimer.RefreshUI) end
                            end, { tip = function() return ns:L("TIP_BG_TIMER_BAR") end }),
                        },
                    },
                    {
                        column = 2,
                        text = { "도구·초기화·후원", "Tools, Reset & Support" },
                        rows = {
                            { kind = "action", key = "openToday", tone = "green",
                                text = function() return ns:L("PROGRESS_TITLE") .. tr(" (/bzq 오늘)", " (/bzq today)") end,
                                run = function() if ns.Progress and ns.Progress.Open then ns.Progress.Open("today") end end },
                            { kind = "action", key = "resetTracker", tone = "steel",
                                text = function() return ns:L("BTN_RESET_TRACKER") end,
                                run = function(w)
                                    ns:InitializeDatabase().settingsPoint = nil
                                    if ns.ResetQuestTrackerPosition then ns:ResetQuestTrackerPosition(false) end
                                    if ns.HardcoreAlert and ns.HardcoreAlert.ResetPosition then ns.HardcoreAlert.ResetPosition() end
                                    if ns.BattlegroundTimer and ns.BattlegroundTimer.ResetPosition then ns.BattlegroundTimer.ResetPosition() end
                                    if w then w:ResetPlace() end
                                end },
                            { kind = "action", key = "resetDefaults", tone = "red",
                                text = function() return ns:L("BTN_RESET_DEFAULTS") end,
                                run = function() ns:ResetToDefaults() end },
                            { kind = "donate", key = "donate", run = function() ns:ShowDonate() end },
                        },
                    },
                },
            },
        },
    })
    return settingsWin
end

function ns:CreateSettingsWindow()
    local w = ensureWindow()
    return w and (w:Frame() or w:Open()) or nil
end

function ns:RefreshSettingsUI()
    if settingsWin then settingsWin:Refresh() end
    if self.UpdateQuestTracker then
        self:UpdateQuestTracker()
    end
    if canvasHandle and canvasHandle.Refresh then
        canvasHandle.Refresh()
    end
end

local KEEP_ON_RESET = {
    questDropSources = true, questStarters = true, questEnders = true, questEventSpots = true,
    questDropItems = true, questEventShared = true, questGivers = true, lang = true, xpChars = true,
}

function ns:ResetToDefaults()
    local savedDB = self:InitializeDatabase()
    for key, value in pairs(self.DEFAULTS) do
        if not KEEP_ON_RESET[key] then
            if type(value) == "table" then
                savedDB[key] = {}
            else
                savedDB[key] = value
            end
        end
    end
    savedDB.settingsPoint = nil
    if self.ResetQuestTrackerPosition then
        self:ResetQuestTrackerPosition(true)
    end
    savedDB.todayIconPos = nil
    if self.UpdateTodayLauncher then
        self:UpdateTodayLauncher()
    end
    savedDB.xpPos, savedDB.xpScale = nil, nil
    ns.FirstLayout(savedDB, "xpPos")
    if self.HardcoreAlert and self.HardcoreAlert.ResetPosition then self.HardcoreAlert.ResetPosition() end
    if self.BattlegroundTimer and self.BattlegroundTimer.ResetPosition then self.BattlegroundTimer.ResetPosition() end
    if self.XP then
        if self.XP.applyPosition then pcall(self.XP.applyPosition) end
        if self.XP.update then pcall(self.XP.update) end
    end
    refreshMapMarks()
    if settingsWin then settingsWin:ResetPlace() end
    self:PrintMsg(self:L("MSG_DEFAULTS_RESET"))
    self:RefreshSettingsUI()
end

function ns:ToggleSettings()
    local w = ensureWindow()
    if w then w:Toggle() end
end

function ns:RegisterBlizzardCanvas()
    if canvasHandle then return end
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.RegisterCanvas) == "function" then
        canvasHandle = lib.RegisterCanvas({
            name = "BayzUI - Quest",
            frameName = "BayzUIQuestCanvasPanel",
            icon = ICON_PATH,
            accent = STYLE.accent,
            command = "/bzq",
            text = tr,
            desc = function() return ns:L("CANVAS_DESC") end,
            openText = function() return ns:L("CANVAS_OPEN_BTN") end,
            mainText = function() return ns:L("PROGRESS_TITLE") .. tr(" (/bzq 오늘)", " (/bzq today)") end,
            onOpen = function() ns:ToggleSettings() end,
            onMain = function() if ns.Progress and ns.Progress.Open then ns.Progress.Open("today") end end,
            hint = function() return ns:L("CANVAS_SLASH_INFO") end,
        })
        if canvasHandle and canvasHandle.Frame then
            local frame = canvasHandle.Frame()
            if frame then
                frame.RefreshTexts = function() canvasHandle.Refresh() end
                self.canvasPanel = frame
            end
        end
    end
end

function ns:InitUI()
    self:RegisterBlizzardCanvas()
end

SLASH_BAYZUIQUEST1 = "/bzq"
SLASH_BAYZUIQUEST2 = "/퀘스트"

SlashCmdList["BAYZUIQUEST"] = function(msg)
    local cmd = string.lower(string.gsub(msg or "", "^%s*(.-)%s*$", "%1"))
    local chain = cmd:match("^chain%s+(.+)$") or cmd:match("^연계%s+(.+)$")
    if cmd == "today" or cmd == "오늘" or cmd == "progress" or cmd == "준비" then
        ns.Progress.Open()
    elseif chain or cmd == "chain" or cmd == "연계" then
        local id = chain and (tonumber(chain) or tonumber(chain:match("|hquest:(%d+)")))
        ns.Progress.Open("chain", id and id > 0 and id or nil)
    elseif cmd == "reset" or cmd == "초기화" then
        if ns.ResetQuestTrackerPosition then ns:ResetQuestTrackerPosition(false) end
    elseif cmd == "donate" or cmd == "후원" then
        ns:ShowDonate()
    elseif cmd == "xp" or cmd == "경험치" then
        if ns.XP and ns.XP.report then ns.XP.report() end
    elseif cmd == "xp reset" or cmd == "경험치 초기화" then
        if ns.XP and ns.XP.resetSession then ns.XP.resetSession() end
    elseif cmd == "hc" or cmd == "하드코어" then
        if ns.HardcoreAlert and ns.HardcoreAlert.TogglePreview then ns.HardcoreAlert.TogglePreview() end
    elseif cmd == "bg" or cmd == "전장타이머" then
        if ns.BattlegroundTimer and ns.BattlegroundTimer.TogglePreview then ns.BattlegroundTimer.TogglePreview() end
    elseif cmd == "help" or cmd == "?" or cmd == "도움말" then
        ns:PrintMsg(ns:L("MSG_HELP"))
    else
        ns:ToggleSettings()
    end
end
