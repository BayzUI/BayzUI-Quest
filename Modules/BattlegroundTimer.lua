local _, ns = ...

local type, ipairs, pairs, tonumber, tostring, pcall = type, ipairs, pairs, tonumber, tostring, pcall
local floor, max = math.floor, math.max
local tsort, format = table.sort, string.format

local BattlegroundTimer = ns.BattlegroundTimer or {}
ns.BattlegroundTimer = BattlegroundTimer

local ACCENT_BG = { 0.48, 0.64, 0.97 }
local RES_WAVE_SEC = 30
local CAP_AB_SEC = 60
local CAP_AV_SEC = 240

local activeNodes = {}
local spiritNextAt = 0
local barFrame = nil
local ticker = nil
local previewOn = false

local function isSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) == true
end

local function nowSec()
    if type(BattlegroundTimer._nowFn) == "function" then return BattlegroundTimer._nowFn() end
    return type(GetTime) == "function" and GetTime() or 0
end

local function isEnabled()
    local db = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
    return not (type(db) == "table" and db.bgTimerBar == false)
end

function BattlegroundTimer.InBattleground()
    if BattlegroundTimer._forceBG ~= nil then return BattlegroundTimer._forceBG == true end
    if previewOn then return true end
    if type(IsInInstance) == "function" then
        local ok, inInst, instType = pcall(IsInInstance)
        if ok and inInst and instType == "pvp" then return true end
    end
    return false
end

local function isAVContext(msg)
    if type(GetInstanceInfo) == "function" then
        local ok, _, _, _, _, _, _, _, instID = pcall(GetInstanceInfo)
        if ok and instID == 30 then return true end
    end
    local lower = msg:lower()
    if lower:find("tower", 1, true) or lower:find("bunker", 1, true) or lower:find("graveyard", 1, true)
        or msg:find("보초탑", 1, true) or msg:find("참호", 1, true) or msg:find("무덤", 1, true) then
        return true
    end
    return false
end

local function cleanNodeName(raw)
    if type(raw) ~= "string" then return nil end
    local s = raw:gsub("^%s+", ""):gsub("%s+$", "")
    s = s:gsub("[%!%.%,]+$", "")
    s = s:gsub("^(the)%s+", "")
    s = s:gsub("(을|를|이|가|의)$", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" or #s > 48 then return nil end
    return s
end

local function extractNodeName(msg)
    local node =
        msg:match("assaulted%s+the%s+([^%!%.]+)") or
        msg:match("assaulted%s+([^%!%.]+)") or
        msg:match("claims%s+the%s+([^%!%.]+)") or
        msg:match("defended%s+the%s+([^%!%.]+)") or
        msg:match("defended%s+([^%!%.]+)") or
        msg:match("taken%s+the%s+([^%!%.]+)") or
        msg:match("captured%s+the%s+([^%!%.]+)") or
        msg:match("^([^%!%.]+)%s+is%s+under%s+attack") or
        msg:match("^([^%!%.]+)%s+was%s+destroyed") or
        msg:match("님이%s+([^%!%.]+)%s+공격했습니다") or
        msg:match("님이%s+([^%!%.]+)%s+방어했습니다") or
        msg:match("님이%s+([^%!%.]+)%s+점령했습니다") or
        msg:match("님이%s+([^%!%.]+)%s+탈환했습니다") or
        msg:match("^([^%!%.]-)[이가]%s+공격받고") or
        msg:match("^([^%!%.]-)[이가]%s+파괴되었습니다")
    return cleanNodeName(node)
end

function BattlegroundTimer.ParseBGMessage(msg, factionHint, now)
    if type(msg) ~= "string" or isSecret(msg) or msg == "" then return nil end
    now = tonumber(now) or nowSec()
    local lower = msg:lower()
    local isAssault = lower:find("assaulted", 1, true) ~= nil
        or lower:find("claims the", 1, true) ~= nil
        or lower:find("under attack", 1, true) ~= nil
        or msg:find("공격했습니다", 1, true) ~= nil
        or msg:find("공격받고", 1, true) ~= nil
    local isClear = lower:find("defended", 1, true) ~= nil
        or lower:find("has taken", 1, true) ~= nil
        or lower:find("captured", 1, true) ~= nil
        or lower:find("destroyed", 1, true) ~= nil
        or msg:find("방어했습니다", 1, true) ~= nil
        or msg:find("점령했습니다", 1, true) ~= nil
        or msg:find("탈환했습니다", 1, true) ~= nil
        or msg:find("파괴되었습니다", 1, true) ~= nil

    local node = extractNodeName(msg)
    if not node then return nil end
    local key = node:lower()

    if isClear then
        activeNodes[key] = nil
        BattlegroundTimer.RefreshUI()
        return { action = "clear", node = node }
    elseif isAssault then
        local dur = isAVContext(msg) and CAP_AV_SEC or CAP_AB_SEC
        local fac = factionHint
        if not fac then
            if lower:find("horde", 1, true) or msg:find("호드", 1, true) then fac = "Horde"
            elseif lower:find("alliance", 1, true) or msg:find("얼라이언스", 1, true) then fac = "Alliance"
            else fac = "Neutral" end
        end
        activeNodes[key] = {
            key = key,
            name = node,
            faction = fac,
            expiresAt = now + dur,
            duration = dur,
        }
        BattlegroundTimer.RefreshUI()
        return { action = "assault", node = node, faction = fac, duration = dur }
    end
    return nil
end

function BattlegroundTimer.UpdateSpiritTimer(now)
    now = tonumber(now) or nowSec()
    if type(GetAreaSpiritHealerTime) == "function" then
        local ok, sec = pcall(GetAreaSpiritHealerTime)
        if ok and type(sec) == "number" and not isSecret(sec) and sec > 0 and sec <= 60 then
            spiritNextAt = now + sec
        end
    end
    if spiritNextAt > 0 and spiritNextAt <= now then
        local elapsed = now - spiritNextAt
        local cycles = floor(elapsed / RES_WAVE_SEC) + 1
        spiritNextAt = spiritNextAt + cycles * RES_WAVE_SEC
    end
    if spiritNextAt > now then
        return max(0, floor((spiritNextAt - now) + 0.5))
    end
    return 0
end

function BattlegroundTimer.GetActiveTimers(now)
    now = tonumber(now) or nowSec()
    local out = {}
    for k, rec in pairs(activeNodes) do
        local rem = (rec.expiresAt or 0) - now
        if rem <= 0 then
            activeNodes[k] = nil
        else
            out[#out + 1] = {
                key = rec.key,
                name = rec.name,
                faction = rec.faction,
                remaining = floor(rem + 0.5),
            }
        end
    end
    tsort(out, function(a, b)
        if a.remaining ~= b.remaining then return a.remaining < b.remaining end
        return a.key < b.key
    end)
    return out
end

function BattlegroundTimer.ResetState()
    activeNodes = {}
    spiritNextAt = 0
end

local function stopTicker()
    if ticker and ticker.Cancel then pcall(ticker.Cancel, ticker) end
    ticker = nil
end

local function startTicker()
    if ticker or not (C_Timer and C_Timer.NewTicker) then return end
    ticker = C_Timer.NewTicker(1, function()
        if not BattlegroundTimer.InBattleground() or not isEnabled() then
            stopTicker()
            if barFrame then barFrame:Hide() end
            return
        end
        BattlegroundTimer.RefreshUI()
    end)
end

local function showTooltip(owner)
    if not GameTooltip or not owner then return end
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:SetText(ns:L("BG_TIMER_TITLE"), 0.55, 0.78, 1.0, 1, true)
    local rez = BattlegroundTimer.UpdateSpiritTimer()
    if rez > 0 then
        GameTooltip:AddDoubleLine(ns:L("BG_TIMER_REZ_LBL"), format("%ds", rez), 0.90, 0.94, 0.98, 0.55, 0.90, 0.72)
    end
    local nodes = BattlegroundTimer.GetActiveTimers()
    if #nodes == 0 then
        GameTooltip:AddLine(ns:L("BG_TIMER_IDLE"), 0.70, 0.76, 0.82, true)
    else
        for _, n in ipairs(nodes) do
            local r, g, b = 0.88, 0.90, 0.94
            if n.faction == "Horde" then r, g, b = 0.96, 0.36, 0.34
            elseif n.faction == "Alliance" then r, g, b = 0.42, 0.72, 1.0 end
            GameTooltip:AddDoubleLine(n.name, format("%ds", n.remaining), r, g, b, 1.0, 0.88, 0.45)
        end
    end
    GameTooltip:AddLine(" ", 1, 1, 1)
    GameTooltip:AddLine(ns:L("BG_TIMER_TIP"), 0.65, 0.72, 0.78, true)
    GameTooltip:Show()
end

local function ensureBar()
    if barFrame or type(CreateFrame) ~= "function" or not UIParent then return barFrame end
    local f = CreateFrame("Frame", "BayzUI_QuestBGTimer", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(250, 26)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetFrameStrata("MEDIUM")

    local db = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
    local pos = type(db) == "table" and db.bgTimerPos or nil
    if type(pos) == "table" and pos[1] then
        f:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
    else
        f:SetPoint("TOP", UIParent, "TOP", 0, -78)
    end

    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Panel) == "function" then
        look.Panel(f, "window")
        if type(look.WindowRim) == "function" then look.WindowRim(f, ACCENT_BG) end
    elseif f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        f:SetBackdropColor(0.06, 0.08, 0.12, 0.92)
        f:SetBackdropBorderColor(ACCENT_BG[1], ACCENT_BG[2], ACCENT_BG[3], 0.85)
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
            sdb.bgTimerPos = { p, rp, floor((x or 0) + 0.5), floor((y or 0) + 0.5) }
        end
    end)
    f:SetScript("OnMouseUp", function(_, btn)
        if btn == "RightButton" then
            previewOn = false
            f:Hide()
            stopTicker()
        end
    end)
    f:SetScript("OnEnter", function(self) showTooltip(self) end)
    f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    f:Hide()
    barFrame = f
    return f
end

function BattlegroundTimer.ResetPosition()
    local db = ns.InitializeDatabase and ns:InitializeDatabase() or ns.db
    if type(db) == "table" then db.bgTimerPos = nil end
    if barFrame and UIParent then
        barFrame:ClearAllPoints()
        barFrame:SetPoint("TOP", UIParent, "TOP", 0, -78)
    end
end

function BattlegroundTimer.RefreshUI()
    if not isEnabled() or not BattlegroundTimer.InBattleground() then
        if barFrame then barFrame:Hide() end
        stopTicker()
        return
    end
    local rez = BattlegroundTimer.UpdateSpiritTimer()
    local nodes = BattlegroundTimer.GetActiveTimers()
    if rez == 0 and #nodes == 0 and not previewOn then
        if barFrame then barFrame:Hide() end
        return
    end
    local f = ensureBar()
    if not f then return end

    local parts = {}
    if rez > 0 then
        parts[#parts + 1] = format("|cff7ddc96%s %ds|r", ns:L("BG_TIMER_REZ_SHORT"), rez)
    end
    for i = 1, math.min(3, #nodes) do
        local n = nodes[i]
        local hex = (n.faction == "Horde" and "|cffff665c") or (n.faction == "Alliance" and "|cff68b5ff") or "|cfff5d27a"
        parts[#parts + 1] = format("%s%s %ds|r", hex, n.name, n.remaining)
    end
    if #parts == 0 then
        parts[1] = "|cff9db0c4" .. ns:L("BG_TIMER_IDLE") .. "|r"
    end
    f.txt:SetText(table.concat(parts, "  ·  "))
    local wantW = max(190, floor((f.txt.GetStringWidth and f.txt:GetStringWidth() or 180) + 26))
    f:SetWidth(wantW)
    f:Show()
    startTicker()
end

function BattlegroundTimer.TogglePreview()
    previewOn = not previewOn
    if previewOn then
        local now = nowSec()
        activeNodes["preview"] = { key = "preview", name = ns:L("BG_TIMER_SAMPLE_NODE"), faction = "Horde", expiresAt = now + 45, duration = 60 }
        spiritNextAt = now + 18
    else
        activeNodes["preview"] = nil
        if not BattlegroundTimer.InBattleground() then spiritNextAt = 0 end
    end
    BattlegroundTimer.RefreshUI()
end

local ef = type(CreateFrame) == "function" and CreateFrame("Frame") or nil
if ef then
    pcall(ef.RegisterEvent, ef, "PLAYER_ENTERING_WORLD")
    pcall(ef.RegisterEvent, ef, "ZONE_CHANGED_NEW_AREA")
    pcall(ef.RegisterEvent, ef, "PLAYER_DEAD")
    pcall(ef.RegisterEvent, ef, "PLAYER_UNGHOST")
    pcall(ef.RegisterEvent, ef, "AREA_SPIRIT_HEALER_IN_RANGE")
    pcall(ef.RegisterEvent, ef, "CHAT_MSG_BG_SYSTEM_HORDE")
    pcall(ef.RegisterEvent, ef, "CHAT_MSG_BG_SYSTEM_ALLIANCE")
    pcall(ef.RegisterEvent, ef, "CHAT_MSG_BG_SYSTEM_NEUTRAL")
    ef:SetScript("OnEvent", function(_, ev, msg)
        if ev == "PLAYER_ENTERING_WORLD" or ev == "ZONE_CHANGED_NEW_AREA" then
            if not BattlegroundTimer.InBattleground() then
                BattlegroundTimer.ResetState()
            end
            BattlegroundTimer.RefreshUI()
        elseif ev == "CHAT_MSG_BG_SYSTEM_HORDE" then
            if BattlegroundTimer.InBattleground() then BattlegroundTimer.ParseBGMessage(msg, "Horde") end
        elseif ev == "CHAT_MSG_BG_SYSTEM_ALLIANCE" then
            if BattlegroundTimer.InBattleground() then BattlegroundTimer.ParseBGMessage(msg, "Alliance") end
        elseif ev == "CHAT_MSG_BG_SYSTEM_NEUTRAL" then
            if BattlegroundTimer.InBattleground() then BattlegroundTimer.ParseBGMessage(msg, nil) end
        else
            if BattlegroundTimer.InBattleground() then
                BattlegroundTimer.UpdateSpiritTimer()
                BattlegroundTimer.RefreshUI()
            end
        end
    end)
end
