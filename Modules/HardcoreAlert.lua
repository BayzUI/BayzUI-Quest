local _, ns = ...

local type, ipairs, pairs, tonumber, tostring, pcall = type, ipairs, pairs, tonumber, tostring, pcall
local floor, max = math.floor, math.max
local format = string.format

local HardcoreAlert = ns.HardcoreAlert or {}
ns.HardcoreAlert = HardcoreAlert

local ACCENT_WARN = { 0.96, 0.42, 0.36 }

HardcoreAlert.SOLO_ELITES = {
    {
        key = "bangalash",
        cap = 40,
        open = 28,
        questID = 208,
        mapID = 1434,
        x = 0.382,
        y = 0.356,
        ko = "야수왕 뱅갈라시 (대단한 사냥꾼)",
        en = "King Bangalash (Big Game Hunter)",
        zoneKo = "가시덤불 골짜기",
        zoneEn = "Stranglethorn Vale",
    },
    {
        key = "kilgar",
        cap = 46,
        open = 38,
        questID = { 94890, 94768 },
        mapID = 2548,
        x = 0.262,
        y = 0.440,
        ko = "대군주 킬가르 (적의 숨통을 끊어라)",
        en = "Overlord Kilgar (Bring Me His Head)",
        zoneKo = "강물터 · 황혼의 장막",
        zoneEn = "Riverglades · Twilight's Shroud",
    },
    {
        key = "maltorius",
        cap = 48,
        open = 45,
        questID = 7701,
        mapID = 1427,
        x = 0.408,
        y = 0.358,
        ko = "감독관 말토류스 (현상수배)",
        en = "Overseer Maltorius (Death to the Overseer)",
        zoneKo = "이글거리는 협곡",
        zoneEn = "Searing Gorge",
    },
    {
        key = "myzrael",
        cap = 48,
        open = 30,
        questID = 656,
        mapID = 1417,
        x = 0.625,
        y = 0.338,
        ko = "미즈라엘 (공주 소환)",
        en = "Myzrael (Summoning the Princess)",
        zoneKo = "아라시 고원",
        zoneEn = "Arathi Highlands",
    },
    {
        key = "frostwyrm",
        cap = 58,
        open = 54,
        questID = 96558,
        mapID = 2482,
        x = 0.290,
        y = 0.527,
        ko = "유령 서리고룡 (병사의 위안)",
        en = "Spectral Frostwyrm (Soldier's Solace)",
        zoneKo = "하이잘 산",
        zoneEn = "Mount Hyjal",
    },
}

HardcoreAlert.DANGER_ZONES = {
    { key = "skullrock",   maxLv = 16, patterns = { "해골 바위굴", "skull rock" }, ko = "해골 바위굴 (밀집 흑마·소환수 주의)", en = "Skull Rock (dense casters & voidwalkers)" },
    { key = "silverpine",  maxLv = 26, patterns = { "은빛소나무 숲", "silverpine forest" }, ko = "은빛소나무 숲 (아루갈의 후예 정예 순찰 주의)", en = "Silverpine Forest (Son of Arugal roaming elite)" },
    { key = "duskwood",    maxLv = 36, patterns = { "그늘숲", "duskwood" }, ko = "그늘숲 (누더기·모르라딤 정예 순찰 주의)", en = "Duskwood (Stitches & Mor'Ladim roaming elites)" },
    { key = "ungoro",      maxLv = 58, patterns = { "운고로 분화구", "un'goro crater" }, ko = "운고로 분화구 (데빌사우루스 정예 순찰 주의)", en = "Un'Goro Crater (Devilsaur roaming elites)" },
    { key = "epl",         maxLv = 60, patterns = { "동부 역병지대", "eastern plaguelands" }, ko = "동부 역병지대 (붉은십자군 정예 순찰대 주의)", en = "Eastern Plaguelands (elite Scarlet patrols)" },
}

local alertFrame = nil
local dismissedSession = {}
local warnedZones = {}
local currentList = {}

local function isSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) == true
end

local function isKorean()
    if ns.GetLanguageCode then return ns:GetLanguageCode() == "koKR" end
    return type(GetLocale) == "function" and GetLocale() == "koKR"
end

local function charKey()
    local name = (type(UnitName) == "function" and UnitName("player")) or "Player"
    if isSecret(name) or type(name) ~= "string" then name = "Player" end
    local realm = (type(GetRealmName) == "function" and GetRealmName()) or ""
    if isSecret(realm) or type(realm) ~= "string" then realm = "" end
    return name .. "-" .. realm
end

local function doneMap()
    local db = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
    if type(db) ~= "table" then return {} end
    if type(db.hcDoneElites) ~= "table" then db.hcDoneElites = {} end
    local ck = charKey()
    if type(db.hcDoneElites[ck]) ~= "table" then db.hcDoneElites[ck] = {} end
    return db.hcDoneElites[ck]
end

function HardcoreAlert.OnHardcoreRealm()
    if HardcoreAlert._forceHardcore ~= nil then
        return HardcoreAlert._forceHardcore == true
    end
    if type(C_GameRules) == "table" and type(C_GameRules.IsHardcoreActive) == "function" then
        local ok, active = pcall(C_GameRules.IsHardcoreActive)
        if ok and active == true then return true end
    end
    if type(IsHardcoreRealm) == "function" then
        local ok, active = pcall(IsHardcoreRealm)
        if ok and active == true then return true end
    end
    return false
end

function HardcoreAlert.IsHardcoreActive()
    if HardcoreAlert._forceHardcore == nil and type(ns.db) == "table" and ns.db.hcForcePreview == true then
        return true
    end
    return HardcoreAlert.OnHardcoreRealm()
end

local isQuestCompleted
function isQuestCompleted(questID)
    if type(questID) == "table" then
        for _, id in ipairs(questID) do
            if isQuestCompleted(id) then return true end
        end
        return false
    end
    if type(questID) ~= "number" or questID <= 0 then return false end
    if type(C_QuestLog) == "table" and type(C_QuestLog.IsQuestFlaggedCompleted) == "function" then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
        if ok and done == true then return true end
    elseif type(IsQuestFlaggedCompleted) == "function" then
        local ok, done = pcall(IsQuestFlaggedCompleted, questID)
        if ok and done == true then return true end
    end
    return false
end

function HardcoreAlert.GetUpcomingWarnings(level)
    level = tonumber(level) or (type(UnitLevel) == "function" and UnitLevel("player")) or 1
    if isSecret(level) or type(level) ~= "number" then return {} end
    local done = doneMap()
    local out = {}
    for _, e in ipairs(HardcoreAlert.SOLO_ELITES) do
        local left = e.cap - level
        if left >= 1 and left <= 2 and not done[e.key] and not dismissedSession[e.key] and not isQuestCompleted(e.questID) then
            out[#out + 1] = {
                entry = e,
                levelsLeft = left,
                label = isKorean() and e.ko or e.en,
                zone = isKorean() and e.zoneKo or e.zoneEn,
            }
        end
    end
    return out
end

function HardcoreAlert.MatchDangerZone(zoneText, subzoneText, level)
    level = tonumber(level) or (type(UnitLevel) == "function" and UnitLevel("player")) or 60
    if isSecret(level) or type(level) ~= "number" then return nil end
    local hay = ""
    if type(zoneText) == "string" and not isSecret(zoneText) then hay = hay .. " " .. zoneText:lower() end
    if type(subzoneText) == "string" and not isSecret(subzoneText) then hay = hay .. " " .. subzoneText:lower() end
    if hay == "" then return nil end
    for _, dz in ipairs(HardcoreAlert.DANGER_ZONES) do
        if level <= dz.maxLv then
            for _, pat in ipairs(dz.patterns) do
                if hay:find(pat, 1, true) then
                    return dz
                end
            end
        end
    end
    return nil
end

function HardcoreAlert.MarkDone(key)
    if type(key) ~= "string" or key == "" then return end
    local done = doneMap()
    done[key] = true
    HardcoreAlert.Refresh()
end

function HardcoreAlert.SetWaypoint(entry)
    if type(entry) ~= "table" or not entry.mapID or not entry.x or not entry.y then return false end
    if type(C_Map) == "table" and type(C_Map.SetUserWaypoint) == "function" and type(UiMapPoint) == "table"
        and type(UiMapPoint.CreateFromCoordinates) == "function" then
        local ok, pt = pcall(UiMapPoint.CreateFromCoordinates, entry.mapID, entry.x, entry.y)
        if ok and pt then
            pcall(C_Map.SetUserWaypoint, pt)
            if type(C_SuperTrack) == "table" and type(C_SuperTrack.SetSuperTrackedUserWaypoint) == "function" then
                pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
            end
            local arrow = rawget(_G, "BayzUI_WaypointArrow")
            if type(arrow) == "table" and type(arrow.Refresh) == "function" then
                pcall(arrow.Refresh)
            end
            return true
        end
    end
    return false
end

local function isEnabled()
    local db = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
    return not (type(db) == "table" and db.hcSoloAlert == false)
end

local function showTooltip(owner)
    if not GameTooltip or not owner then return end
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:SetText(ns:L("HC_ALERT_TITLE"), 1.0, 0.48, 0.42, 1, true)
    for _, item in ipairs(currentList) do
        GameTooltip:AddDoubleLine(
            format("%s (<%d)", item.label, item.entry.cap),
            format(ns:L("HC_ALERT_LEFT_FMT"), item.levelsLeft, item.zone),
            0.98, 0.88, 0.56,
            0.85, 0.90, 0.95
        )
    end
    GameTooltip:AddLine(" ", 1, 1, 1)
    GameTooltip:AddLine(ns:L("HC_ALERT_TIP"), 0.55, 0.88, 0.72, true)
    GameTooltip:Show()
end

local function ensureFrame()
    if alertFrame or type(CreateFrame) ~= "function" or not UIParent then return alertFrame end
    local f = CreateFrame("Frame", "BayzUI_QuestHCAlert", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(280, 28)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetFrameStrata("MEDIUM")

    local db = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
    local pos = type(db) == "table" and db.hcAlertPos or nil
    if type(pos) == "table" and pos[1] then
        f:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
    else
        f:SetPoint("TOP", UIParent, "TOP", 0, -112)
    end

    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Panel) == "function" then
        look.Panel(f, "window")
        if type(look.WindowRim) == "function" then look.WindowRim(f, ACCENT_WARN) end
    elseif f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        f:SetBackdropColor(0.11, 0.05, 0.06, 0.94)
        f:SetBackdropBorderColor(ACCENT_WARN[1], ACCENT_WARN[2], ACCENT_WARN[3], 0.90)
    end

    local txt = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    txt:SetPoint("LEFT", f, "LEFT", 10, 0)
    txt:SetPoint("RIGHT", f, "RIGHT", -10, 0)
    txt:SetJustifyH("CENTER")
    if txt.SetWordWrap then txt:SetWordWrap(false) end
    f.txt = txt

    f:SetScript("OnDragStart", function(self)
        if not (InCombatLockdown and InCombatLockdown()) then self:StartMoving() end
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        local sdb = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
        if type(sdb) == "table" then
            sdb.hcAlertPos = { p, rp, floor((x or 0) + 0.5), floor((y or 0) + 0.5) }
        end
    end)
    f:SetScript("OnMouseUp", function(_, btn)
        local first = currentList[1]
        if not first then return end
        if btn == "LeftButton" then
            if HardcoreAlert.SetWaypoint(first.entry) and ns.PrintMsg then
                ns:PrintMsg(format(ns:L("HC_ALERT_PINNED"), first.label, first.zone))
            end
        elseif btn == "RightButton" then
            if IsShiftKeyDown and IsShiftKeyDown() then
                HardcoreAlert.MarkDone(first.entry.key)
            else
                dismissedSession[first.entry.key] = true
                HardcoreAlert.Refresh()
            end
        end
    end)
    f:SetScript("OnEnter", function(self) showTooltip(self) end)
    f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    f:Hide()
    alertFrame = f
    return f
end

function HardcoreAlert.ResetPosition()
    local db = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
    if type(db) == "table" then db.hcAlertPos = nil end
    if alertFrame and UIParent then
        alertFrame:ClearAllPoints()
        alertFrame:SetPoint("TOP", UIParent, "TOP", 0, -112)
    end
end

function HardcoreAlert.CheckDangerZone()
    if not isEnabled() or not HardcoreAlert.IsHardcoreActive() then return nil end
    local z = type(GetRealZoneText) == "function" and GetRealZoneText() or nil
    local sz = type(GetSubZoneText) == "function" and GetSubZoneText() or nil
    local hit = HardcoreAlert.MatchDangerZone(z, sz)
    if hit and not warnedZones[hit.key] then
        warnedZones[hit.key] = true
        local msg = format(ns:L("HC_DANGER_WARN"), isKorean() and hit.ko or hit.en)
        if ns.PrintMsg then ns:PrintMsg(msg) end
        if UIErrorsFrame and UIErrorsFrame.AddMessage then
            pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, msg, 1.0, 0.35, 0.30, 1.0)
        end
    end
    return hit
end

function HardcoreAlert.Refresh()
    if not isEnabled() or not HardcoreAlert.IsHardcoreActive() then
        currentList = {}
        if alertFrame then alertFrame:Hide() end
        return
    end
    currentList = HardcoreAlert.GetUpcomingWarnings()
    if #currentList == 0 then
        if alertFrame then alertFrame:Hide() end
        return
    end
    local f = ensureFrame()
    if not f then return end
    local first = currentList[1]
    local more = #currentList > 1 and (" +" .. tostring(#currentList - 1)) or ""
    f.txt:SetText(format(ns:L("HC_ALERT_BANNER_FMT"), first.label, first.entry.cap, first.levelsLeft) .. more)
    f.txt:SetTextColor(1.0, 0.78, 0.42)
    local wantW = max(250, floor((f.txt.GetStringWidth and f.txt:GetStringWidth() or 220) + 26))
    f:SetWidth(wantW)
    f:Show()
end

function HardcoreAlert.TogglePreview()
    local db = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
    if type(db) ~= "table" then return end
    db.hcForcePreview = not (db.hcForcePreview == true)
    dismissedSession = {}
    HardcoreAlert.Refresh()
    if ns.PrintMsg then
        ns:PrintMsg(db.hcForcePreview and ns:L("HC_PREVIEW_ON") or ns:L("HC_PREVIEW_OFF"))
    end
end

local ef = type(CreateFrame) == "function" and CreateFrame("Frame") or nil
if ef then
    pcall(ef.RegisterEvent, ef, "PLAYER_ENTERING_WORLD")
    pcall(ef.RegisterEvent, ef, "PLAYER_LEVEL_UP")
    pcall(ef.RegisterEvent, ef, "ZONE_CHANGED_NEW_AREA")
    pcall(ef.RegisterEvent, ef, "ZONE_CHANGED")
    pcall(ef.RegisterEvent, ef, "QUEST_TURNED_IN")
    ef:SetScript("OnEvent", function(_, ev)
        if not HardcoreAlert.IsHardcoreActive() then
            if alertFrame and alertFrame:IsShown() then alertFrame:Hide() end
            return
        end
        if ev == "ZONE_CHANGED_NEW_AREA" or ev == "ZONE_CHANGED" or ev == "PLAYER_ENTERING_WORLD" then
            HardcoreAlert.CheckDangerZone()
        end
        HardcoreAlert.Refresh()
    end)
end
