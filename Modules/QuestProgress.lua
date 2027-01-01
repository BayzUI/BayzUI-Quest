local _, ns = ...
local P = {}
ns.Progress = P
local data = ns.ProgressData

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
    return nil
end

local function num(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return type(value) == "number" and value or nil
end

local function text(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return type(value) == "string" and value ~= "" and value or nil
end

local function L(key)
    if key == "SHADOWFORGE_FIRST" and P.OnHardcoreRealm() then key = "SHADOWFORGE_FIRST_HC" end
    if (key == "BARROW_MAT_ARCANITE" or key == "BARROW_MAT_ESSENCE") and P.NoAuctions() then key = key .. "_SF" end
    return ns:L("PROGRESS_" .. key)
end
local function format(key, ...) return string.format(L(key), ...) end
local function ko() return ns:L("PROGRESS_LANGUAGE") == "ko" end
local function localized(korean, english) return ko() and korean or english end

local function inLog(id)
    return call(C_QuestLog and C_QuestLog.IsOnQuest, id) == true
end

local function done(id)
    return call(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, id) == true
end

local function questState(id)
    if inLog(id) then
        return call(C_QuestLog.IsComplete, id) == true and "TURN_IN" or "ACTIVE"
    end
    return done(id) and "DONE" or "ACCEPT"
end

local function mapName(kind, id)
    local translations = ns.MapTranslations()
    local names = translations and translations[ns:GetActiveLocaleCode()]
    local entries = names and names[kind]
    return entries and text(entries[id])
end

local requestedTitles = {}
local function questTitle(id)
    local name = mapName("quest", id) or text(call(C_QuestLog and C_QuestLog.GetTitleForQuestID, id))
    if name then return name end
    local weekly = data.weekly[id]
    if weekly then return localized(weekly[1], weekly[2]) end
    if not requestedTitles[id] and C_QuestLog and type(C_QuestLog.RequestLoadQuestByID) == "function" then
        requestedTitles[id] = true
        call(C_QuestLog.RequestLoadQuestByID, id)
    end
    return "#" .. tostring(id)
end

local requestedItems = {}
local function clientLocale()
    local locale = GetLocale and GetLocale() or "enUS"
    return locale == "enGB" and "enUS" or locale == "esMX" and "esES" or locale
end

local function itemName(id)
    local active = ns:GetActiveLocaleCode()
    local live = text(call(C_Item and C_Item.GetItemNameByID, id))
    if not live and not requestedItems[id] then
        requestedItems[id] = true
        call(C_Item and C_Item.RequestLoadItemDataByID, id)
    end
    if live and active == clientLocale() then return live end
    local embedded = ns.ItemNames and ns.ItemNames[active]
    return mapName("item", id) or (embedded and text(embedded[id])) or live or "#" .. tostring(id)
end

local function itemCount(id, bank)
    local live = num(call(C_Item and C_Item.GetItemCount, id, bank == true)) or 0
    if bank == true then
        local bagsAPI = rawget(_G, "BayzUI_BagsAPI")
        if type(bagsAPI) == "table" and type(bagsAPI.GetTotalItemCount) == "function" then
            local ok, total, breakdown = pcall(bagsAPI.GetTotalItemCount, id)
            if ok then
                if type(breakdown) == "table" then
                    local own = (num(breakdown.bags) or 0) + (num(breakdown.bank) or 0)
                        + (num(breakdown.mail) or 0) + (num(breakdown.equipped) or 0)
                    if own > live then return own end
                elseif num(total) and num(total) > live then
                    return num(total)
                end
            end
        end
    end
    return live
end

local function level()
    return num(call(UnitLevel, "player")) or 0
end

local function faction()
    return text(call(UnitFactionGroup, "player"))
end

local function playerClass()
    if type(UnitClass) ~= "function" then return nil end
    local ok, _, cls = pcall(UnitClass, "player")
    if ok and text(cls) then return cls end
    return nil
end

local function questData()
    return ns.QuestData() or {}
end

local function recordFor(id)
    local records = questData().quests
    return records and records[id]
end

local function objectives(id)
    local values = call(C_QuestLog and C_QuestLog.GetQuestObjectives, id)
    return type(values) == "table" and values or {}
end

local function objectiveText(objective)
    local label = text(objective.text)
    local current, total = num(objective.numFulfilled), num(objective.numRequired)
    if label and current and total and total > 1 and not label:find("%d+%s*/%s*%d+") then
        return label .. " · " .. current .. "/" .. total
    end
    return label
end

local function currency(id)
    local info = call(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, id)
    return type(info) == "table" and num(info.quantity) or nil
end

local function rep(id)
    local info = call(C_Reputation and C_Reputation.GetFactionDataByID, id)
    return type(info) == "table" and info or nil
end

local function repLabel(info)
    if not info then return L("UNKNOWN") end
    local standing = num(info.currentStanding)
    local floor = num(info.currentReactionThreshold)
    local cap = num(info.nextReactionThreshold)
    local reaction = num(info.reaction)
    local label = reaction and _G["FACTION_STANDING_LABEL" .. reaction] or text(info.name) or L("UNKNOWN")
    if standing and floor and cap and cap > floor then
        label = label .. " · " .. (standing - floor) .. "/" .. (cap - floor)
    end
    return label
end

local function add(lines, value)
    if value and value ~= "" then lines[#lines + 1] = value end
end

local function supplyRows(lines, items, includeBank)
    for _, row in ipairs(items or {}) do
        local count = itemCount(row[1], includeBank == true)
        local line = format("SUPPLY_COUNT", itemName(row[1]), count, row[2])
        add(lines, row[3] and (line .. " · " .. L(row[3])) or line)
    end
end

local function questLocation(lines, id, state)
    local q = questData()
    local rows = state == "TURN_IN" and q.turnIns or q.givers
    local row = rows and rows[id]
    if type(row) == "table" and row[1] == "npc" and type(row[2]) == "number" then
        local name = mapName("npc", row[2])
        if name then add(lines, format("NPC", name)) end
    end
end

local function showQuest(lines, id, state)
    local record = recordFor(id)
    add(lines, L(state) .. " · " .. questTitle(id))
    if state == "ACCEPT" and record and type(record.min) == "number" and level() < record.min then
        add(lines, format("LEVEL_NEEDED", record.min))
    end
    if state == "TURN_IN" or state == "ACCEPT" then questLocation(lines, id, state) end
    if state == "ACTIVE" then
        for _, objective in ipairs(objectives(id)) do
            if not objective.finished then add(lines, objectiveText(objective)) end
        end
    end
end

local weeklyOrder = { 96075, 96076, 96087, 96088 }

local function weeklyReset()
    local seconds = num(call(C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset))
    local now = num(call(GetServerTime))
    if not seconds or seconds <= 0 or seconds > 8 * 86400 then return end
    return now and now + seconds, seconds
end

local resetWeekdays = {
    ko = {"일", "월", "화", "수", "목", "금", "토"},
    en = {"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"},
}

local function weeklyResetDisplay()
    local reset, seconds = weeklyReset()
    local display = {}
    local deadline = reset and call(date, "*t", math.ceil(reset))
    if type(deadline) == "table" then
        local weekdays = resetWeekdays[ko() and "ko" or "en"]
        display.when = format("RESET_DATE", deadline.year, deadline.month, deadline.day,
            weekdays[deadline.wday], deadline.hour, deadline.min)
    end
    if seconds then
        local minutes = math.ceil(seconds / 60)
        local hours = math.floor(minutes / 60)
        if hours >= 24 then
            display.remaining = format("RESET_REMAINING_DAYS", math.floor(hours / 24), hours % 24, minutes % 60)
        else
            display.remaining = format("RESET_REMAINING", hours, minutes % 60)
        end
    end
    return display
end

local function characterWeek()
    local guid = text(call(UnitGUID, "player"))
    local reset = weeklyReset()
    if not guid or not reset then return nil end
    local db = ns:InitializeDatabase()
    db.progressWeeks = db.progressWeeks or {}
    local week = db.progressWeeks[guid]
    if type(week) ~= "table" or type(week.reset) ~= "number" or math.abs(week.reset - reset) > 120 then
        week = { reset = reset }
        db.progressWeeks[guid] = week
    end
    return week
end

local function isWeeklyNPC()
    local guid = text(call(UnitGUID, "npc")) or text(call(UnitGUID, "questnpc"))
    if not guid then return false end
    local kind, npcID = guid:match("^([^-]+)%-[^%-]+%-[^%-]+%-[^%-]+%-[^%-]+%-(%d+)%-")
    return kind == "Creature" and tonumber(npcID) == data.weeklyNPC
end

local function findWeeklyDone()
    for _, id in ipairs(weeklyOrder) do
        if done(id) then return id end
    end
    return nil
end

local function matchWeeklyTitle(title)
    if not title then return nil end
    for _, id in ipairs(weeklyOrder) do
        local row = data.weekly[id]
        if title == questTitle(id) or (row and (title == row[1] or title == row[2])) then
            return id
        end
    end
    return nil
end

local function anyWeeklyActive()
    for _, id in ipairs(weeklyOrder) do
        if inLog(id) then return true end
    end
    local active = call(C_GossipInfo and C_GossipInfo.GetActiveQuests)
    if type(active) == "table" then
        for _, q in ipairs(active) do
            local id = type(q) == "table" and num(q.questID)
            if id and data.weekly[id] then return true end
        end
    end
    local activeCount = num(call(GetNumActiveQuests))
    if activeCount and activeCount > 0 then
        for i = 1, activeCount do
            local title = text(call(GetActiveTitle, i))
            if matchWeeklyTitle(title) then return true end
        end
    end
    return false
end

function P.ObserveWeekly()
    if not isWeeklyNPC() then return end
    local week = characterWeek()
    if not week then return end
    local sawList, offered = false, nil
    local offers = call(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
    if type(offers) == "table" then
        sawList = true
        for _, offer in ipairs(offers) do
            local id = type(offer) == "table" and num(offer.questID)
            if id and data.weekly[id] then offered = id; break end
        end
    end
    if not offered and type(GetNumAvailableQuests) == "function" then
        local availCount = num(call(GetNumAvailableQuests))
        if availCount then
            sawList = true
            for i = 1, availCount do
                local id
                if type(GetAvailableQuestInfo) == "function" then
                    local ok, _, _, _, _, qid = pcall(GetAvailableQuestInfo, i)
                    if ok then id = num(qid) end
                end
                if not id and type(GetAvailableTitle) == "function" then
                    id = matchWeeklyTitle(text(call(GetAvailableTitle, i)))
                end
                if id and data.weekly[id] then offered = id; break end
            end
        end
    end
    if not sawList then return end
    if offered then
        week.offer = offered
        week.done = nil
        return
    end
    week.offer = nil
    local completedID = findWeeklyDone()
    if completedID then
        week.done = completedID
        return
    end
    if level() >= 60 and not anyWeeklyActive() then
        week.done = week.done or true
    end
end

function P.MarkWeeklyTurnIn(id)
    if not id or not data.weekly[id] then return end
    local week = characterWeek()
    if week then week.done = id; week.offer = nil end
end

function P.Weekly()
    local lines = {}
    local where = L("WEEKLY_LOCATION")
    if level() > 0 and level() < 60 then return { format("LEVEL_NEEDED", 60), where }, nil, "PREPARE" end
    for _, id in ipairs(weeklyOrder) do
        if inLog(id) then
            local state = questState(id)
            add(lines, L(state) .. " · " .. questTitle(id))
            local rows = data.weekly[id][3]
            if state == "TURN_IN" then
                return { lines[1], where, L("WEEKLY_REWARD") }, id, state, {count = #rows, total = #rows}
            end
            local live, completed = objectives(id), 0
            for index, row in ipairs(rows) do
                local entry = live[index]
                local count = entry and num(entry.numFulfilled) or itemCount(row[1])
                local total = entry and num(entry.numRequired) or 1
                local label = localized(row[2], row[3])
                if count >= total then completed = completed + 1 end
                add(lines, label .. " · " .. math.min(count, total) .. "/" .. total)
            end
            add(lines, L("WEEKLY_REWARD"))
            return lines, id, state, {count = completed, total = #rows}
        end
    end
    local week = characterWeek()
    local completedID = findWeeklyDone()
    if completedID then
        if week then week.done = completedID; week.offer = nil end
        return { L("WEEK_DONE"), questTitle(completedID) }, completedID, "DONE"
    end
    if week and type(week.done) == "number" and data.weekly[week.done] then
        return { L("WEEK_DONE"), questTitle(week.done) }, week.done, "DONE"
    end
    if week and week.done == true then
        return { L("WEEK_DONE"), where }, nil, "DONE"
    end
    if week and week.offer and data.weekly[week.offer] then
        return { L("ACCEPT") .. " · " .. questTitle(week.offer), where, L("WEEKLY_REWARD") }, week.offer, "ACCEPT"
    end
    return { L("WEEKLY_CHECK"), where, L("WEEKLY_REWARD") }, nil, "CHECK"
end

local function calendarDate(value)
    if type(value) ~= "table" then return nil end
    local year, month, day = num(value.year), num(value.month), num(value.monthDay)
    if not (year and month and day) then return nil end
    return year * 100000000 + month * 1000000 + day * 10000 + (num(value.hour) or 0) * 100 + (num(value.minute) or 0)
end

local holidayNames = { "darkmoon faire", "다크문 축제", "dunkelmond", "foire de sombrelune",
    "feria de la luna negra", "ярмарка новолуния", "暗月马戏团", "暗月馬戲團" }

local function darkmoonTitle(event)
    if event.calendarType ~= "HOLIDAY" then return false end
    local title = text(event.title)
    if not title then return false end
    title = string.lower(title)
    for _, name in ipairs(holidayNames) do
        if string.find(title, name, 1, true) then return true end
    end
    return false
end

local calendarCache
local function darkmoonEvent()
    local calendar, clock = C_Calendar, C_DateAndTime
    if not (calendar and clock) then return nil end
    local today = call(clock.GetCurrentCalendarTime)
    local month = call(calendar.GetMonthInfo, 0)
    local now = calendarDate(today)
    if not (now and type(month) == "table" and num(month.month) and num(month.year)) then return nil end
    if calendarCache and calendarCache.now == now then return calendarCache.event end
    for delta = 0, 42 do
        local day = delta == 0 and today or call(clock.AdjustTimeByDays, today, delta)
        if calendarDate(day) then
            local offset = (day.year - month.year) * 12 + day.month - month.month
            local count = num(call(calendar.GetNumDayEvents, offset, day.monthDay)) or 0
            for index = 1, count do
                local event = call(calendar.GetDayEvent, offset, day.monthDay, index)
                if type(event) == "table" and darkmoonTitle(event) then
                    local startAt, endAt = calendarDate(event.startTime), calendarDate(event.endTime)
                    if startAt and endAt and now <= endAt then
                        local view = { active = startAt <= now, date = event.startTime, title = event.title }
                        local holiday = call(calendar.GetHolidayInfo, offset, day.monthDay, index)
                        if type(holiday) == "table" then view.description = text(holiday.description) end
                        calendarCache = { now = now, event = view }
                        return view
                    end
                end
            end
        end
    end
    calendarCache = { now = now }
    return nil
end

local function darkmoonVenue(event)
    local description = string.lower((text(event.title) or "") .. " " .. (event.description or ""))
    if description:find("mulgore", 1, true) or description:find("멀고어", 1, true) then return L("MULGORE") end
    if description:find("elwynn", 1, true) or description:find("엘윈", 1, true) then return L("ELWYNN") end
    return nil
end

local function eligibleDarkmoonTurnIns()
    local info = rep(909)
    local reaction = info and num(info.reaction)
    local standing = info and num(info.currentStanding)
    local rows = {}
    if not standing or (reaction ~= 4 and reaction ~= 5) then return rows end
    local neutralBase = (num(info.currentReactionThreshold) or (reaction == 5 and 3000 or 0))
        - (reaction == 5 and 3000 or 0)
    local progress = standing - neutralBase
    local playerLevel, vendor = level(), 1
    for index, row in ipairs(data.darkmoonItems) do
        local tier = data.darkmoonTiers[row[3]]
        local supplier = data.darkmoonVendors[vendor]
        if playerLevel >= tier[1] and progress < tier[2] then
            rows[#rows + 1] = {item=row[1], needed=row[2], count=itemCount(row[1], true),
                vendor=localized(supplier[2], supplier[3]), tickets=tier[3]}
        end
        if index == supplier[1] then vendor = vendor + 1 end
    end
    return rows
end

local function bestDarkmoonTurnIn(options)
    local best, deficiency
    for _, option in ipairs(options) do
        local missing = math.max(0, option.needed - option.count)
        if option.count > 0 and (not deficiency or missing < deficiency) then
            best, deficiency = option, missing
        end
    end
    return best, deficiency
end

function P.Darkmoon()
    local lines = {}
    local event = darkmoonEvent()
    if event then
        add(lines, event.active and L("FAIRE_OPEN") or format("FAIRE_NEXT", event.date.month, event.date.monthDay))
        add(lines, darkmoonVenue(event) or L("FAIRE_LOCATION"))
    else
        add(lines, L("FAIRE_CALENDAR"))
    end
    local info = rep(909)
    add(lines, format("TICKETS", currency(515) or L("UNKNOWN"), repLabel(info)))
    local state = event and (event.active and "ACTIVE" or "PREPARE") or "CHECK"
    local best, deficiency = bestDarkmoonTurnIn(eligibleDarkmoonTurnIns())
    if best then
        add(lines, format(deficiency == 0 and "MATERIALS_READY" or "MATERIALS_NEEDED",
            itemName(best.item), best.count, best.needed))
        if event and event.active and deficiency == 0 then state = "TURN_IN" end
    else
        add(lines, L("FAIRE_TURN_INS"))
    end
    return lines, nil, state
end

function P.Favor()
    local goals = data.favorFactions[faction()]
    if not goals then return { L("UNKNOWN") } end
    local lines = {
        format("FAVOR_AMOUNT", currency(3402) or L("UNKNOWN"), repLabel(rep(goals[1]))),
        localized(goals[2], goals[3]),
    }
    local provider = _G.BayzUI_Professions
    local crates = provider and provider.FavorCrates and provider.FavorCrates.crates
    local filled, checked, pending = {}, {}, nil
    for _, crate in ipairs(crates or {}) do
        local sealed = crate[3]
        if not checked[sealed] then
            checked[sealed] = true
            local count = itemCount(sealed)
            if count > 0 then
                add(lines, format("FAVOR_RETURN", itemName(sealed), count))
                filled[#filled + 1] = {id = sealed, count = count}
            end
        end
        if not pending and itemCount(crate[1]) > 0 then pending = crate end
    end
    local found = #filled > 0
    if not found and pending then
        add(lines, format("FAVOR_FILL", itemName(pending[1])))
        local bundle, held, missing
        for _, group in ipairs(pending[7]) do
            local count = itemCount(group[1])
            local deficit = math.max(0, group[2] - count)
            if not missing or deficit < missing then
                bundle, held, missing = group, count, deficit
            end
        end
        if bundle then
            add(lines, format(missing == 0 and "MATERIALS_READY" or "MATERIALS_NEEDED",
                localized(bundle[3], bundle[4]), held, bundle[2]))
        end
    elseif not found then
        add(lines, L("FAVOR_CRATES"))
    end
    local id = inLog(goals[4]) and goals[4] or nil
    local state = id and questState(id) or (found and "TURN_IN" or "PREPARE")
    if id then showQuest(lines, id, state) end
    add(lines, L("FAVOR_WRITS"))
    return lines, id, state, nil, {filled = filled, pending = pending}
end

function P.ResolvePrerequisite(id, requirements)
    local visiting = {}
    local function find(target)
        if visiting[target] then return target, nil, true end
        if inLog(target) or done(target) then return target end
        visiting[target] = true
        local row = requirements and requirements[target] or {}
        for _, previous in ipairs(row[8] or {}) do
            if done(previous) or inLog(previous) then return target, nil, true end
        end
        for _, previous in ipairs(row[5] or {}) do
            if not done(previous) then return find(previous) end
        end
        for slot = 6, 7 do
            local choices, satisfied, active = {}, false, nil
            for _, previous in ipairs(row[slot] or {}) do
                if (slot == 6 and done(previous)) or (slot == 7 and inLog(previous)) then
                    satisfied = true
                    break
                end
                if slot == 6 and inLog(previous) then active = previous end
                choices[#choices + 1] = previous
            end
            if not satisfied and active then return active end
            if not satisfied and #choices == 1 then return find(choices[1]) end
            if not satisfied and #choices > 1 then return target, choices end
        end
        return target
    end
    return find(id)
end

function P.SelectedQuest()
    local selected = num(call(C_QuestLog and C_QuestLog.GetSelectedQuest))
    if selected and selected > 0 then return selected end
    local tracked = num(call(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID))
    if tracked and tracked > 0 then return tracked end
end

local linkedQuests

local function nextQuest(id)
    local row = recordFor(id)
    if row and type(row.next) == "number" and row.next > 0 and row.next ~= id then return row.next end
    local _, successors = linkedQuests()
    local found, count, active
    for candidate, relation in pairs(successors[id] or {}) do
        if inLog(candidate) then
            if active then return nil end
            active = candidate
        end
        found, count = candidate, (count or 0) + 1
        if relation ~= 5 then found = nil end
    end
    return active or (count == 1 and found or nil)
end

function P.Chain(target)
    if not target then return { L("CHAIN_PICK") }, nil, "CHECK" end
    if not inLog(target) and not done(target) and not recordFor(target)
        and not (ns.QuestRequirements() or {})[target]
        and not text(call(C_QuestLog and C_QuestLog.GetTitleForQuestID, target)) then
        return { L("CHAIN_DATA_UNKNOWN") }, nil, "CHECK"
    end
    local visited = {}
    local steps = 0
    while done(target) and not inLog(target) and not visited[target] do
        visited[target] = true
        local following = nextQuest(target)
        if not following or visited[following] then break end
        target = following
        steps = steps + 1
    end
    local lines = { format("CHAIN_TARGET", questTitle(target)) }
    local id, choices, blocked = P.ResolvePrerequisite(target, ns.QuestRequirements())
    if blocked then
        add(lines, L("CHAIN_BLOCKED"))
        return lines, nil, "PREPARE"
    end
    if choices then
        add(lines, L("CHAIN_ALTERNATIVES"))
        for _, choice in ipairs(choices) do add(lines, questTitle(choice)) end
        return lines, nil, "PREPARE"
    end
    local state = questState(id)
    showQuest(lines, id, state)
    if steps > 0 then add(lines, format("CHAIN_STEPS_DONE", steps)) end
    return lines, id, state
end

local function onyxiaStep(step)
    if type(step) == "number" then return step, questState(step) end
    local pending, active, turnIn, completed
    for _, id in ipairs(step.any or step.all) do
        local state = questState(id)
        if state == "DONE" then completed = id
        elseif state == "TURN_IN" then turnIn = turnIn or id
        elseif state == "ACTIVE" then active = active or id
        else pending = pending or id end
    end
    if step.any and completed then return completed, "DONE" end
    if turnIn then return turnIn, "TURN_IN" end
    if active then return active, "ACTIVE" end
    if pending then return pending, "ACCEPT" end
    return completed, "DONE"
end

function P.Onyxia()
    local chain = data.onyxia[faction()]
    local inBag, includingBank = itemCount(16309), itemCount(16309, true)
    local lines = { L("ONYXIA_AMULET") .. " · " .. (inBag > 0 and L("IN_BAG")
        or (includingBank > 0 and L("IN_BANK") or L("MISSING"))) }
    if level() > 0 and level() < 60 then add(lines, format("LEVEL_NEEDED", 60)) end
    local progress = chain and {count=0, total=#chain}
    if inBag > 0 or includingBank > 0 then
        if progress then progress.count = progress.total end
        if inBag > 0 then return lines, nil, level() >= 60 and "DONE" or "PREPARE", progress end
        add(lines, L("ONYXIA_BANK"))
        return lines, nil, "PREPARE", progress
    end
    if not chain then return lines, nil, "CHECK" end

    local latestDone, active, activeIndex, activeState = 0
    for index, step in ipairs(chain) do
        local id, state = onyxiaStep(step)
        if state == "DONE" then
            latestDone = index
        elseif state == "ACTIVE" or state == "TURN_IN" then
            active, activeIndex, activeState = id, index, state
        end
    end

    if latestDone == #chain then
        progress.count = progress.total
        add(lines, L("ONYXIA_RESTORE"))
        return lines, nil, "PREPARE", progress
    end
    if not activeIndex or activeIndex <= latestDone then
        activeIndex = latestDone + 1
        active, activeState = onyxiaStep(chain[activeIndex])
    end
    progress.count, progress.stage = activeIndex - 1, activeIndex
    showQuest(lines, active, activeState)
    return lines, active, activeState, progress
end

function P.Blackmaw()
    local active, latestDone, total = nil, 0, #data.blackmaw
    for idx, row in ipairs(data.blackmaw) do
        local state = questState(row[1])
        if state == "DONE" then
            latestDone = idx
        elseif state == "ACTIVE" or state == "TURN_IN" then
            active = row
        end
    end
    local completed = latestDone
    local progress = { count = completed, total = total }
    local final = data.blackmaw[total]
    if done(final[1]) and not inLog(final[1]) then
        return { L("BLACKMAW_DONE") }, final[1], "DONE", { count = total, total = total }
    end
    local row = active or data.blackmaw[latestDone + 1]
    if not active and completed == 0 then
        for _, intro in ipairs(data.blackmawIntro) do
            if questState(intro[1]) ~= "DONE" then
                row = intro
                break
            end
        end
    end
    if not row then return { L("BLACKMAW_DONE") }, final[1], "DONE", progress end
    local id, state = row[1], questState(row[1])
    local lines = {localized(row[2], row[3])}
    if state == "ACCEPT" and level() > 0 and level() < 47 then
        add(lines, format("LEVEL_NEEDED", 47))
        return lines, id, "PREPARE", progress
    end
    if state == "ACCEPT" then
        add(lines, localized(row[4], row[5]))
    else
        showQuest(lines, id, state)
    end
    if id == final[1] then add(lines, L("BLACKMAW_OBJECTIVE")) end
    return lines, id, state, progress
end

local function undermineDayKey()
    local now = num(call(GetServerTime)) or (type(time) == "function" and time() or 0)
    local untilReset = num(call(C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset))
    if untilReset and untilReset > 0 and untilReset <= 86400 and now > 0 then
        return math.floor((now + untilReset + 60) / 86400)
    end
    return math.floor(now / 86400)
end

local function undermineDailyRecord()
    local guid = text(call(UnitGUID, "player")) or "default"
    local db = ns:InitializeDatabase()
    db.undermineDaily = db.undermineDaily or {}
    local day = undermineDayKey()
    local rec = db.undermineDaily[guid]
    if type(rec) ~= "table" or rec.day ~= day then
        rec = { day = day, bosses = {} }
        db.undermineDaily[guid] = rec
    end
    if type(rec.bosses) ~= "table" then rec.bosses = {} end
    return rec
end

function P.UndermineDailyCleared()
    local rec = undermineDailyRecord()
    local total = #(data.undermine.dailyBosses or {})
    local count = 0
    for _, boss in ipairs(data.undermine.dailyBosses or {}) do
        if rec.bosses[boss.key] then count = count + 1 end
    end
    return rec.bosses, count, total
end

function P.ToggleUndermineBoss(key)
    if type(key) ~= "string" or key == "" then return false end
    local rec = undermineDailyRecord()
    rec.bosses[key] = not rec.bosses[key] or nil
    return rec.bosses[key] == true
end

function P.MarkUndermineBossByName(name)
    name = text(name)
    if not name then return false end
    local lower = string.lower(name)
    for _, boss in ipairs(data.undermine.dailyBosses or {}) do
        for _, pat in ipairs(boss.match or {}) do
            if lower:find(string.lower(pat), 1, true) then
                local rec = undermineDailyRecord()
                rec.bosses[boss.key] = true
                return true
            end
        end
    end
    return false
end

function P.ResetUndermineDaily()
    local rec = undermineDailyRecord()
    rec.bosses = {}
    return true
end

function P.ToggleUndermineDungeonAll(dungeonKey)
    if type(dungeonKey) ~= "string" or dungeonKey == "" then return false end
    local target
    for _, dg in ipairs(data.undermine.dungeons or {}) do
        if dg.key == dungeonKey then target = dg; break end
    end
    if not target or not target.bosses or #target.bosses == 0 then return false end
    local rec = undermineDailyRecord()
    local allDone = true
    for _, boss in ipairs(target.bosses) do
        if not rec.bosses[boss.key] then allDone = false; break end
    end
    local newVal = not allDone
    for _, boss in ipairs(target.bosses) do
        rec.bosses[boss.key] = newVal or nil
    end
    return newVal
end

function P.UndermineDungeonProgress()
    local cleared = P.UndermineDailyCleared()
    local result = {}
    for _, dg in ipairs(data.undermine.dungeons or {}) do
        local bosses, doneCount = {}, 0
        for _, boss in ipairs(dg.bosses or {}) do
            local isDone = cleared[boss.key] == true
            if isDone then doneCount = doneCount + 1 end
            bosses[#bosses + 1] = {
                key = boss.key,
                ko = boss.ko,
                en = boss.en,
                name = localized(boss.ko, boss.en),
                final = boss.final == true,
                done = isDone,
            }
        end
        local totalCount = #bosses
        result[#result + 1] = {
            key = dg.key,
            gfKey = dg.key,
            ko = dg.ko,
            en = dg.en,
            name = localized(dg.ko, dg.en),
            min = dg.min,
            realsHint = localized(dg.realsHint or "", dg.realsHintEn or dg.realsHint or ""),
            map = dg.map,
            doneCount = doneCount,
            totalCount = totalCount,
            allDone = totalCount > 0 and doneCount >= totalCount,
            bosses = bosses,
        }
    end
    return result
end

function P.UndermineCrateDrops()
    return data.undermine.crateDrops or {}
end

function P.Undermine()
    local info = call(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, data.undermine.currencyID)
    local count = type(info) == "table" and num(info.quantity) or nil
    if count == nil and data.undermine.itemID then
        local bagOrBank = itemCount(data.undermine.itemID, true)
        if bagOrBank > 0 then count = bagOrBank end
    end
    local cap = type(info) == "table" and num(info.maxQuantity) or nil
    if not cap or cap <= 0 then cap = data.undermine.cap end
    local summary = count and format("REAL_WALLET", count, cap) or L("REAL_UNKNOWN")
    local cleared, dailyDone, dailyTotal = P.UndermineDailyCleared()
    local lines = {
        summary,
        format("UNDERMINE_DAILY", dailyDone, dailyTotal),
        L("WEEKLY_LOCATION"),
    }
    if count and count >= cap then add(lines, L("REAL_AT_CAP")) end
    local canSpend = count and (count >= cap or (level() >= 60 and count >= 50))
    local state = count and (canSpend and "READY" or "PREPARE") or "CHECK"
    return lines, nil, state, count and {count = count, total = cap}, {
        dailyCleared = cleared,
        dailyDone = dailyDone,
        dailyTotal = dailyTotal,
    }
end

local raidInfoLoaded, raidInfoAskedAt = false, 0
local namedFactionCache, namedFactionAt = {}, 0

local function findNamedFaction(keywords)
    local now = num(call(GetTime)) or 0
    if now - namedFactionAt > 15 then
        namedFactionCache, namedFactionAt = {}, now
        local repAPI = C_Reputation
        local total = num(call(repAPI and repAPI.GetNumFactions or GetNumFactions)) or 0
        for idx = 1, total do
            local fName, info
            if repAPI and type(repAPI.GetFactionDataByIndex) == "function" then
                local fd = call(repAPI.GetFactionDataByIndex, idx)
                if type(fd) == "table" and not fd.isHeader and text(fd.name) then
                    fName, info = fd.name, fd
                end
            elseif type(GetFactionInfo) == "function" then
                local ok, n, _, standingID, barMin, barMax, barVal, _, _, isHeader = pcall(GetFactionInfo, idx)
                if ok and not isHeader and text(n) then
                    fName = n
                    info = {
                        name = n,
                        reaction = num(standingID),
                        currentReactionThreshold = num(barMin),
                        nextReactionThreshold = num(barMax),
                        currentStanding = num(barVal),
                    }
                end
            end
            if fName and info then
                namedFactionCache[string.lower(fName)] = info
            end
        end
    end
    for _, kw in ipairs(keywords) do
        local needle = string.lower(kw)
        if namedFactionCache[needle] then return namedFactionCache[needle] end
        for fLower, info in pairs(namedFactionCache) do
            if fLower:find(needle, 1, true) then return info end
        end
    end
    return nil
end

local function holidayActive(patterns)
    local calendar, clock = C_Calendar, C_DateAndTime
    if not (calendar and clock) then return nil end
    local today = call(clock.GetCurrentCalendarTime)
    local month = call(calendar.GetMonthInfo, 0)
    local now = calendarDate(today)
    if not (now and type(month) == "table" and num(month.month) and num(month.year)) then return nil end
    local offset = (today.year - month.year) * 12 + today.month - month.month
    local count = num(call(calendar.GetNumDayEvents, offset, today.monthDay)) or 0
    for idx = 1, count do
        local ev = call(calendar.GetDayEvent, offset, today.monthDay, idx)
        if type(ev) == "table" and text(ev.title) then
            local startAt, endAt = calendarDate(ev.startTime), calendarDate(ev.endTime)
            if (not startAt or startAt <= now) and (not endAt or now <= endAt) then
                local lower = string.lower(ev.title)
                for _, pat in ipairs(patterns) do
                    if lower:find(string.lower(pat), 1, true) then return ev.title end
                end
            end
        end
    end
    return nil
end

local function formatResetShort(seconds)
    if not seconds or seconds <= 0 then return "" end
    local hours = math.floor(seconds / 3600)
    local mins = math.floor(seconds / 60) % 60
    if hours >= 24 then
        return format("RAID_RESET_DAYS", math.floor(hours / 24), hours % 24)
    end
    return format("RAID_RESET_IN", hours, mins)
end

local function savedRaid(index)
    if type(GetSavedInstanceInfo) ~= "function" then return end
    local ok, name, _, reset, _, locked, _, _, isRaid, maxPlayers, _, total, killed = pcall(GetSavedInstanceInfo, index)
    if ok and text(name) and not (issecretvalue and (issecretvalue(locked) or issecretvalue(isRaid)))
        and locked and isRaid then
        return name, num(reset), num(total), num(killed), num(maxPlayers)
    end
end

local function collectRaidLockouts()
    local byOpen, extras = {}, {}
    local instances = num(call(GetNumSavedInstances)) or 0
    for index = 1, instances do
        local name, reset, total, killed, maxPlayers = savedRaid(index)
        if name then
            local lower = string.lower(name)
            local matched
            for _, r in ipairs(data.openRaids or {}) do
                for _, pat in ipairs(r.match) do
                    if lower:find(string.lower(pat), 1, true) then
                        matched = r.key
                        break
                    end
                end
                if matched then break end
            end
            local entry = { name = name, reset = reset, total = total, killed = killed, players = maxPlayers }
            if matched and not byOpen[matched] then
                byOpen[matched] = entry
            else
                extras[#extras + 1] = entry
            end
        end
    end
    return byOpen, extras
end

function P.RequestRaidInfo()
    local now = num(call(GetTime)) or 0
    if now - raidInfoAskedAt < 3 then return end
    raidInfoAskedAt = now
    call(RequestRaidInfo)
end

local CAMP_BUFF_GROUPS = {
    { spells = { [1255250] = true, [1307229] = true, [1307243] = true, [1307397] = true }, names = { "캠핑 의자", "camp chair", "현장 안내서", "덫사냥꾼의 작업대" }, classSpells = { [24907] = true, [17007] = true, [24932] = true } },
    { spells = { [1255260] = true, [1307234] = true, [1307223] = true, [1307176] = true }, names = { "마력 깃든 류트", "enchanted lute", "비전 수거기", "비전 가열로" }, classSpells = { [1126] = true, [5232] = true, [6756] = true, [5234] = true, [8907] = true, [9884] = true, [9885] = true, [21849] = true, [21850] = true } },
    { spells = { [1255249] = true, [1307239] = true, [1307240] = true, [1307255] = true, [1307393] = true }, names = { "진영 깃발", "faction banner", "물레", "베틀" }, classSpells = { [14752] = true, [14818] = true, [14819] = true, [27841] = true, [27681] = true } },
    { spells = { [1255255] = true, [1307244] = true, [1307396] = true, [1307265] = true }, names = { "응급치료 도구", "first aid kit", "독소 연구대", "역병 의사의 실험실" }, classSpells = { [1243] = true, [1244] = true, [1245] = true, [2791] = true, [10937] = true, [10938] = true, [21562] = true, [21564] = true } },
    { spells = { [1255254] = true, [1307245] = true, [1307246] = true, [1307247] = true }, names = { "생선 그릇", "fish bowl", "낚시 선반", "낚시 오두막" }, classSpells = { [20217] = true, [25898] = true } },
    { spells = { [1255251] = true, [1307251] = true, [1307248] = true, [1307387] = true }, names = { "향기 나는 양초", "scented candle", "온실", "씨앗 교배기" }, classSpells = { [1459] = true, [1460] = true, [1461] = true, [10156] = true, [10157] = true, [23028] = true } },
    { spells = { [1255256] = true, [1307254] = true, [1307264] = true, [1307386] = true }, names = { "자철석", "lodestone", "바위 정원", "타오르는 주조소" }, classSpells = { [19740] = true, [19834] = true, [19835] = true, [19836] = true, [19837] = true, [19838] = true, [25291] = true, [25782] = true, [25916] = true } },
    { spells = { [1255259] = true, [1307259] = true, [1307242] = true, [1307172] = true }, names = { "마나 우물", "mana well", "발효조", "연금술 실험실" }, classSpells = { [19742] = true, [19850] = true, [19852] = true, [19853] = true, [19854] = true, [25290] = true, [25894] = true, [25918] = true } },
    { spells = { [1255257] = true, [1307392] = true, [1307261] = true, [1307175] = true }, names = { "연마 바퀴", "grindstone", "대가의 가열로", "모루" }, classSpells = { [8076] = true, [8162] = true, [8163] = true, [10441] = true, [25362] = true } },
}

local function campAuraZero(points)
    if type(points) ~= "table" or #points == 0 then return false end
    local anyNum = false
    for i = 1, #points do
        local v = num(points[i])
        if v ~= nil then
            anyNum = true
            if v ~= 0 then return false end
        end
    end
    return anyNum
end

function P.CampBuffSummary()
    local auras = {}
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function" then
        for i = 1, 64 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or a == nil then break end
            if type(a) == "table" and not (type(issecretvalue) == "function" and issecretvalue(a)) then
                auras[#auras + 1] = {
                    spellId = num(a.spellId),
                    name = text(a.name),
                    zero = campAuraZero(a.points),
                }
            end
        end
    elseif type(UnitBuff) == "function" then
        for i = 1, 64 do
            local ok, nm, _, _, _, _, _, _, _, _, sid = pcall(UnitBuff, "player", i)
            if not ok or nm == nil then break end
            auras[#auras + 1] = { spellId = num(sid), name = text(nm), zero = false }
        end
    end
    local activeCount, pausedCount = 0, 0
    for _, g in ipairs(CAMP_BUFF_GROUPS) do
        local hasCamp, isZero, hasClass = false, false, false
        for i = 1, #auras do
            local a = auras[i]
            local sid, nm = a.spellId, a.name
            if sid and g.spells[sid] then
                hasCamp, isZero = true, a.zero
            elseif not hasCamp and nm then
                local low = nm:lower()
                for j = 1, #g.names do
                    if low:find(g.names[j]:lower(), 1, true) then
                        hasCamp, isZero = true, a.zero
                        break
                    end
                end
            end
            if sid and g.classSpells[sid] then hasClass = true end
        end
        if hasCamp then
            if hasClass or isZero then pausedCount = pausedCount + 1 else activeCount = activeCount + 1 end
        end
    end
    local line
    if activeCount > 0 and pausedCount > 0 then
        line = format("CAMP_STATUS_BOTH", activeCount, pausedCount)
    elseif pausedCount > 0 then
        line = format("CAMP_STATUS_PAUSED", pausedCount)
    elseif activeCount > 0 then
        line = format("CAMP_STATUS_ACTIVE", activeCount)
    end
    return { active = activeCount, paused = pausedCount, line = line }
end

function P.Raids()
    local now = num(call(GetServerTime))
    local playerLevel = level()
    local lines = {}
    if now and now < data.raidOpening then
        local left = math.max(1, math.ceil((data.raidOpening - now) / 60))
        add(lines, format("RAID_OPENS_IN", math.floor(left / 60), left % 60))
        return lines, nil, "UPCOMING"
    end
    local byOpen, extras = collectRaidLockouts()
    local openRaids = data.openRaids or {}
    local savedCount = 0
    for _, r in ipairs(openRaids) do
        local raidName = localized(r.ko, r.en)
        local lock = byOpen[r.key]
        if lock then
            savedCount = savedCount + 1
            local bosses = (lock.total and lock.total > 0 and lock.killed)
                and format("RAID_BOSSES", lock.killed, lock.total) or ""
            local timer = (lock.reset and lock.reset > 0) and (" · " .. formatResetShort(lock.reset)) or ""
            add(lines, format("RAID_STATUS_SAVED", raidName, r.players) .. bosses .. timer)
        else
            add(lines, format("RAID_STATUS_OPEN", raidName, r.players))
        end
    end
    for _, lock in ipairs(extras) do
        local bosses = (lock.total and lock.total > 0 and lock.killed)
            and format("RAID_BOSSES", lock.killed, lock.total) or ""
        local timer = (lock.reset and lock.reset > 0) and (" · " .. formatResetShort(lock.reset)) or ""
        add(lines, lock.name .. bosses .. timer)
    end
    local watchers = findNamedFaction({ "감시자", "the watchers", "watchers" })
    if watchers then
        add(lines, format("RAID_REP_LINE", text(watchers.name) or localized("감시자", "The Watchers"), repLabel(watchers)))
    end
    local hyjalRep = findNamedFaction({ "하이잘의 수호자", "guardians of hyjal" })
    if hyjalRep then
        add(lines, format("RAID_REP_LINE", text(hyjalRep.name) or localized("하이잘의 수호자", "Guardians of Hyjal"), repLabel(hyjalRep)))
    end
    local camp = P.CampBuffSummary()
    if camp and camp.line then add(lines, camp.line) end
    if not raidInfoLoaded and savedCount == 0 and #extras == 0 then
        add(lines, L("RAID_CHECKING"))
    end
    local state = "PREPARE"
    if playerLevel >= 60 then
        state = savedCount >= #openRaids and #openRaids > 0 and "DONE" or "READY"
    else
        add(lines, format("LEVEL_NEEDED", 60))
    end
    return lines, nil, state, { count = savedCount, total = #openRaids }
end

local function evaluateRaidChain(chainDef, hasFinishedItem)
    local steps = chainDef.steps
    local rank, complete = 1, 0
    for i, step in ipairs(steps) do
        local st = questState(step.id)
        if st == "DONE" then
            rank = i + 1
        elseif st ~= "ACCEPT" then
            rank = i
        end
    end
    if hasFinishedItem then rank = #steps + 1 end
    complete = math.min(#steps, math.max(0, rank - 1))
    return rank, complete, #steps
end

function P.Barrow()
    local info = data.barrow
    local hasBrooch = itemCount(info.brooch, true) > 0
    local rank, complete, total = evaluateRaidChain(info, hasBrooch)
    local progress = { count = complete, total = total }
    local lines = {}
    local watchers = findNamedFaction({ "감시자", "the watchers" })
    if watchers then
        add(lines, format("RAID_REP_LINE", text(watchers.name) or localized("감시자", "The Watchers"), repLabel(watchers)))
    end
    if level() > 0 and level() < info.minimum then
        add(lines, format("LEVEL_NEEDED", info.minimum))
        add(lines, L("BARROW_GATE"))
        return lines, nil, "PREPARE", progress
    end
    if inLog(info.statue) and questState(info.statue) == "TURN_IN" then
        showQuest(lines, info.statue, "TURN_IN")
        add(lines, L("BARROW_CAMP"))
        return lines, info.statue, "TURN_IN", progress
    end
    if rank > total then
        add(lines, format("KEY_CARRIED", itemName(info.brooch)))
        add(lines, L("BARROW_STEP_3"))
        return lines, info.steps[total].id, "DONE", { count = total, total = total }
    end
    local step = info.steps[rank]
    local st = questState(step.id)
    if rank == 1 and st == "ACCEPT" and itemCount(info.gemstone, true) == 0 then
        local found = 0
        for _, shardID in ipairs(info.shards) do
            if itemCount(shardID, true) > 0 then found = found + 1 end
        end
        add(lines, found == #info.shards and L("BARROW_COMBINE") or L("RAID_DEEPS_FRAGMENTS"))
        add(lines, format("BARROW_SHARDS", found, #info.shards))
        add(lines, L("BARROW_GATE"))
        return lines, nil, found == #info.shards and "TURN_IN" or "READY", progress
    end
    add(lines, format("CURRENT_CHAIN_STAGE", rank, total) .. " · " .. localized(step.ko, step.en))
    showQuest(lines, step.id, st)
    add(lines, L("BARROW_CAMP"))
    if rank <= 2 then supplyRows(lines, info.materials, true) end
    return lines, step.id, st, progress
end

local function seedPodUnlocked()
    local qid = (data.tier1 and data.tier1.seedPodQuest) or (data.hyjal and data.hyjal.seedPodQuest) or 96411
    return done(qid)
end

function P.Hyjal()
    local info = data.hyjal
    local rank, complete, total = evaluateRaidChain(info, false)
    local progress = { count = complete, total = total }
    local lines = {}
    local hyjalRep = findNamedFaction({ "하이잘의 수호자", "guardians of hyjal" })
    if hyjalRep then
        add(lines, format("RAID_REP_LINE", text(hyjalRep.name) or localized("하이잘의 수호자", "Guardians of Hyjal"), repLabel(hyjalRep)))
    end
    if level() > 0 and level() < info.minimum then
        add(lines, format("LEVEL_NEEDED", info.minimum))
        add(lines, L("HYJAL_GATE"))
        return lines, nil, "PREPARE", progress
    end
    add(lines, L(seedPodUnlocked() and "TIER1_SEEDPOD_DONE" or "TIER1_SEEDPOD_OPEN"))
    if rank > total then
        add(lines, L("HYJAL_BAG"))
        return lines, info.steps[total].id, "DONE", { count = total, total = total }
    end
    local step = info.steps[rank]
    local st = questState(step.id)
    if rank == 1 and st == "ACCEPT" then
        add(lines, L("HYJAL_START"))
        add(lines, L("HYJAL_GATE"))
        return lines, nil, "READY", progress
    end
    add(lines, format("CURRENT_CHAIN_STAGE", rank, total) .. " · " .. localized(step.ko, step.en))
    showQuest(lines, step.id, st)
    add(lines, L(step.note))
    return lines, step.id, st, progress
end

local function readBattlefields()
    local active, confirm, queued = {}, {}, {}
    local maxID = num(call(GetMaxBattlefieldID)) or 3
    for idx = 1, maxID do
        if type(GetBattlefieldStatus) == "function" then
            local ok, status, mapNameStr = pcall(GetBattlefieldStatus, idx)
            if ok and text(status) and not (issecretvalue and issecretvalue(status)) then
                local label = text(mapNameStr) or ("#" .. idx)
                if status == "confirm" then
                    confirm[#confirm + 1] = label
                elseif status == "active" then
                    active[#active + 1] = label
                elseif status == "queued" then
                    queued[#queued + 1] = label
                end
            end
        end
    end
    return active, confirm, queued
end

function P.NoAuctions()
    return call(C_PlayerInfo and C_PlayerInfo.IsSelfFoundActive) == true
end

function P.OnHardcoreRealm()
    local HC = ns.HardcoreAlert
    return HC and HC.OnHardcoreRealm and HC.OnHardcoreRealm() or false
end

function P.PvP()
    if P.OnHardcoreRealm() then
        return { L("PVP_HARDCORE"), format("PVP_STATS", num(call(GetPVPSessionStats)) or 0, num(call(GetPVPLifetimeStats)) or 0) },
            nil, "CHECK", nil, { repRows = {} }
    end
    local info = data.pvp
    local playerLevel = level()
    local side = faction() or "Horde"
    local active, confirm, queued = readBattlefields()
    local lines = {}
    local state = (playerLevel == 0 or playerLevel >= info.minimum) and "READY" or "PREPARE"

    if #confirm > 0 then
        add(lines, format("PVP_CONFIRM", table.concat(confirm, ", ")))
        state = "TURN_IN"
    elseif #active > 0 then
        add(lines, format("PVP_ACTIVE", table.concat(active, ", ")))
        state = "ACTIVE"
    elseif #queued > 0 then
        add(lines, format("PVP_QUEUED", table.concat(queued, ", ")))
        state = "ACTIVE"
    else
        add(lines, L("PVP_IDLE"))
    end

    for _, bg in ipairs(info.battlegrounds) do
        if holidayActive(bg.holiday) then
            add(lines, format("PVP_HOLIDAY", localized(bg.ko, bg.en)))
            if state == "READY" and playerLevel >= bg.min then state = "ACTIVE" end
            break
        end
    end

    local rankProgress
    local majorInfo = info.rankMajorFaction and call(C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo, info.rankMajorFaction)
    if type(majorInfo) == "table" then
        local rLevel = num(majorInfo.renownLevel) or num(majorInfo.level) or 0
        local rEarned = num(majorInfo.renownReputationEarned) or num(majorInfo.reputationEarned) or 0
        local rMax = num(majorInfo.renownLevelThreshold) or num(majorInfo.levelThreshold) or 0
        local pct = rMax > 0 and math.min(1, math.max(0, rEarned / rMax)) or 0
        rankProgress = { rank = rLevel, earned = rEarned, threshold = rMax, pct = pct }
        add(lines, format("PVP_MAJOR_RANK", rLevel, rEarned, rMax, math.floor(pct * 100 + 0.5)))
    else
        local pvpRank = num(call(UnitPVPRank, "player"))
        if pvpRank and pvpRank >= 5 and type(GetPVPRankInfo) == "function" then
            local ok, rankName, rankNumber = pcall(GetPVPRankInfo, pvpRank)
            if ok and text(rankName) and num(rankNumber) and rankNumber > 0 then
                add(lines, format("PVP_RANK", rankNumber, rankName))
                rankProgress = { rank = rankNumber, earned = 0, threshold = 0, pct = 0 }
            end
        end
    end
    local sessionHK = num(call(GetPVPSessionStats)) or 0
    local lifetimeHK = num(call(GetPVPLifetimeStats)) or 0
    local honorCurr = currency(1792)
    local statLine = format("PVP_STATS", sessionHK, lifetimeHK)
    if honorCurr and honorCurr > 0 then
        statLine = format("PVP_HONOR_CURRENCY", honorCurr) .. " · " .. statLine
    end
    add(lines, statLine)

    local unlocked = 0
    local repRows = {}
    for _, bg in ipairs(info.battlegrounds) do
        if playerLevel >= bg.min then unlocked = unlocked + 1 end
        local facID = bg[side]
        local facInfo = facID and rep(facID) or nil
        if not facInfo and bg.art then
            facInfo = findNamedFaction({ "테라모어 원정대", "검은창 약탈대", "어둠창 군도", "검은창 섬",
                "theramore expeditionary", "darkspear raiders", "darkspear isles", "darkspear islands" })
        end
        if facInfo then
            add(lines, format("PVP_REP_ROW", localized(bg.ko, bg.en), bg.min, repLabel(facInfo)))
            repRows[#repRows + 1] = { bg = bg, info = facInfo }
        elseif bg.art then
            add(lines, L("PVP_DARKSPEAR"))
        elseif facID then
            add(lines, format("PVP_REP_ROW", localized(bg.ko, bg.en), bg.min, repLabel(nil)))
        end
    end
    if info.weeklyCatchUp then
        add(lines, localized(info.weeklyCatchUp.ko, info.weeklyCatchUp.en))
    end
    if info.premier then
        add(lines, localized(info.premier.ko, info.premier.en))
    end
    if info.legacyPointsTotal then
        add(lines, format("PVP_LEGACY", info.legacyPointsTotal))
    end
    if playerLevel > 0 and playerLevel < info.minimum then
        add(lines, format("LEVEL_NEEDED", info.minimum))
    end
    return lines, nil, state, { count = unlocked, total = #info.battlegrounds }, {
        rankProgress = rankProgress,
        legacyTotal = info.legacyPointsTotal or 12,
        repRows = repRows,
    }
end

local function tier05StepQuestState(spec)
    if type(spec) == "number" then return spec, questState(spec) end
    if type(spec) ~= "table" then return nil, "ACCEPT" end
    local turnInID, activeID, doneID
    for _, qid in ipairs(spec) do
        local st = questState(qid)
        if st == "TURN_IN" then turnInID = turnInID or qid
        elseif st == "ACTIVE" then activeID = activeID or qid
        elseif st == "DONE" then doneID = doneID or qid end
    end
    if turnInID then return turnInID, "TURN_IN" end
    if activeID then return activeID, "ACTIVE" end
    if doneID then return doneID, "DONE" end
    return spec[1], "ACCEPT"
end

local function tier05StageSubQuests(stage, side, cls)
    local info = data.tier05
    local list = {}
    for _, item in ipairs(stage.sub or {}) do
        list[#list + 1] = item
    end
    if stage.turnIn then
        local bySide = info.classTurnIns and info.classTurnIns[side]
        local classRow = bySide and cls and bySide[cls]
        local ids = classRow and classRow[stage.turnIn]
        if ids then
            list[#list + 1] = ids
        elseif bySide then
            local all = {}
            for _, row in pairs(bySide) do
                for _, qid in ipairs(row[stage.turnIn] or {}) do
                    all[#all + 1] = qid
                end
            end
            if #all > 0 then list[#list + 1] = all end
        end
    end
    if #list == 0 and stage.id then
        list[1] = stage.id
    end
    return list
end

local function tier05ChainForPlayer()
    local info = data.tier05
    local side = faction() or "Alliance"
    local cls = playerClass()
    if side == "Alliance" and cls == "SHAMAN" and info.chains.Alliance_SHAMAN then
        return info.chains.Alliance_SHAMAN, side, cls
    end
    if side == "Horde" and cls == "PALADIN" and info.chains.Horde_PALADIN then
        return info.chains.Horde_PALADIN, side, cls
    end
    return info.chains[side] or info.chains.Alliance, side, cls
end

local function evaluateTier05()
    local chain, side, cls = tier05ChainForPlayer()
    local stages = {}
    local highestDoneStage, highestTouchedStage = 0, 0
    for index, stage in ipairs(chain) do
        local subs = tier05StageSubQuests(stage, side, cls)
        local subStates = {}
        local lastDoneSub, activeSubIdx, activeSubID, activeSubState = 0, nil, nil, nil
        for sIdx, spec in ipairs(subs) do
            local qid, st = tier05StepQuestState(spec)
            subStates[sIdx] = { id = qid, state = st }
            if st == "DONE" then
                lastDoneSub = sIdx
            elseif st == "TURN_IN" or st == "ACTIVE" then
                if not activeSubIdx or st == "TURN_IN" then
                    activeSubIdx, activeSubID, activeSubState = sIdx, qid, st
                end
            end
        end
        local finalSub = subStates[#subStates]
        local stageDone = finalSub ~= nil and finalSub.state == "DONE"
        local stageTouched = stageDone or lastDoneSub > 0 or activeSubIdx ~= nil
        if stageDone then highestDoneStage = index end
        if stageTouched then highestTouchedStage = index end
        local pickID, pickState
        if stageDone then
            pickID, pickState = finalSub.id, "DONE"
        elseif activeSubIdx then
            pickID, pickState = activeSubID, activeSubState
        else
            local nextSub = subStates[math.min(#subStates, lastDoneSub + 1)]
            pickID = nextSub and nextSub.id or stage.id
            pickState = nextSub and nextSub.state or "ACCEPT"
        end
        stages[index] = {
            index = index,
            stage = stage,
            id = pickID,
            finalID = finalSub and finalSub.id or stage.id,
            state = pickState,
            done = stageDone,
            ko = stage.ko,
            en = stage.en,
        }
    end
    local completed = 0
    local currentStage = nil
    for index, st in ipairs(stages) do
        if index < highestTouchedStage or index <= highestDoneStage then
            st.done = true
            st.state = "DONE"
            st.id = st.finalID
        end
        if st.done then
            completed = completed + 1
        elseif not currentStage then
            currentStage = st
        end
    end
    return stages, completed, currentStage, side
end

function P.Tier05()
    local info = data.tier05
    local stages, completed, currentStage, side = evaluateTier05()
    local total = #stages
    local hub = info.hubs[side] or info.hubs.Alliance
    local lines = {}
    if level() > 0 and level() < info.minimum then
        add(lines, format("LEVEL_NEEDED", info.minimum))
        add(lines, localized(hub[4], hub[5]))
        add(lines, localized(info.specialNote.ko, info.specialNote.en))
        return lines, nil, "PREPARE", { count = completed, total = total }
    end
    if not currentStage then
        add(lines, localized("티어 0.5 전 단계 완료!", "All Tier 0.5 upgrade stages completed!"))
        add(lines, localized(info.specialNote.ko, info.specialNote.en))
        return lines, stages[total] and stages[total].finalID or nil, "DONE", { count = total, total = total }
    end
    add(lines, format("CURRENT_CHAIN_STAGE", currentStage.index, total) .. " · " .. localized(currentStage.ko, currentStage.en))
    add(lines, localized(hub[4], hub[5]))
    local ashCount = itemCount(info.ashItemID, true)
    add(lines, itemName(info.ashItemID) .. " · " .. ashCount)
    add(lines, localized(info.specialNote.ko, info.specialNote.en))
    return lines, currentStage.id, currentStage.state or "ACCEPT", { count = completed, total = total }
end

local function tier1GroupForClass(cls)
    for key, g in pairs(data.tier1.groups) do
        if cls and g.classes[cls] then return key, g end
    end
    return "warden", data.tier1.groups.warden
end

function P.Tier1()
    local info = data.tier1
    local cls = playerClass()
    local _, group = tier1GroupForClass(cls)
    local seedDone = seedPodUnlocked()
    local crafted = info.crafted
    local essenceID = (crafted and crafted.essenceItemID) or 274030
    local essenceCount = itemCount(essenceID, true)
    local lines = {
        localized(group.ko, group.en),
        localized(info.npc.ko, info.npc.en),
    }
    local hyjalRep = findNamedFaction({ "하이잘의 수호자", "guardians of hyjal" })
    if hyjalRep then
        add(lines, format("RAID_REP_LINE", text(hyjalRep.name) or localized("하이잘의 수호자", "Guardians of Hyjal"), repLabel(hyjalRep)))
    end
    add(lines, L(seedDone and "TIER1_SEEDPOD_DONE" or "TIER1_SEEDPOD_OPEN"))
    if crafted then
        add(lines, localized("제작 티어 1 · 유연한 자연의 정수 ", "Crafted Tier 1 · Malleable Nature Essence ") .. essenceCount)
    end
    for _, src in ipairs(info.tokenSources) do
        add(lines, localized(src.ko, src.en))
    end
    local state = (level() > 0 and level() < info.minimum) and "PREPARE" or "READY"
    if state == "PREPARE" then add(lines, format("LEVEL_NEEDED", info.minimum)) end
    return lines, nil, state, nil, {
        group = group,
        seedPodDone = seedDone,
        essenceCount = essenceCount,
        essenceItemID = essenceID,
        hyjalRep = hyjalRep,
    }
end

local function anyQuestCompleted(ids)
    for _, qid in ipairs(ids or {}) do
        if done(qid) then return true end
    end
    return false
end

local function anyQuestActive(ids)
    for _, qid in ipairs(ids or {}) do
        if inLog(qid) then return qid end
    end
    return nil
end

local function specialEntryInfo(item)
    local side = faction() or "Alliance"
    local cls = playerClass()
    local quests = item.quests
    if item.byClass and cls and item.byClass[cls] then
        quests = { item.byClass[cls] }
    elseif item.byFaction and item.byFaction[side] then
        quests = item.byFaction[side]
    end
    local doneQuests = item.doneQuests
    if item.doneByFaction and item.doneByFaction[side] then
        doneQuests = item.doneByFaction[side]
    elseif not doneQuests then
        doneQuests = quests
    end
    local isDone = (item.item and itemCount(item.item, true) > 0) or anyQuestCompleted(doneQuests)
    local inProgress = anyQuestActive(quests)
    local coords = item.maps and item.maps[side] or nil
    return {
        quests = quests,
        doneQuests = doneQuests,
        isDone = isDone,
        inProgress = inProgress,
        map = coords,
    }
end

local function filteredClassQuests(cls)
    local side = faction()
    local result = {}
    for _, entry in ipairs((data.classQuests and data.classQuests[cls]) or {}) do
        if not entry.side or not side or entry.side == side then
            result[#result + 1] = entry
        end
    end
    return result
end

function P.Specials()
    local entries = data.specials or {}
    local completed = 0
    local pendingLines, doneLines = {}, {}
    local activeID
    for _, item in ipairs(entries) do
        local info = specialEntryInfo(item)
        if info.inProgress and not activeID then activeID = info.inProgress end
        if info.isDone then completed = completed + 1 end
        local mark = info.isDone and L("DONE") or (info.inProgress and L("ACTIVE") or L("ACCEPT"))
        local line = localized(item.ko, item.en) .. " · " .. mark
        if info.isDone then add(doneLines, line) else add(pendingLines, line) end
    end
    local lines = {}
    for _, l in ipairs(pendingLines) do add(lines, l) end
    for _, l in ipairs(doneLines) do add(lines, l) end
    local camp = P.CampBuffSummary()
    if camp and camp.line then add(lines, camp.line) end
    local state = completed >= #entries and "DONE" or (activeID and "ACTIVE" or "READY")
    return lines, activeID, state, { count = completed, total = #entries }
end

function P.ClassQuests()
    local cls = playerClass() or "WARRIOR"
    local entries = filteredClassQuests(cls)
    local playerLevel = level()
    local completed, unlocked = 0, 0
    local pendingLines, doneLines = {}, {}
    local activeID
    for _, entry in ipairs(entries) do
        local isDone = anyQuestCompleted(entry.quests)
        local inProgress = anyQuestActive(entry.quests)
        if inProgress and not activeID then activeID = inProgress end
        if isDone then completed = completed + 1 end
        if playerLevel == 0 or playerLevel >= entry.min then unlocked = unlocked + 1 end
        local tag = isDone and L("DONE") or (inProgress and L("ACTIVE") or ((playerLevel > 0 and playerLevel < entry.min) and ("Lv." .. entry.min) or L("READY")))
        local line = "Lv." .. entry.min .. " · " .. localized(entry.ko, entry.en) .. " · " .. tag
        if isDone then add(doneLines, line) else add(pendingLines, line) end
    end
    local lines = {}
    for _, l in ipairs(pendingLines) do add(lines, l) end
    for _, l in ipairs(doneLines) do add(lines, l) end
    local state = (#entries > 0 and completed >= #entries) and "DONE"
        or (activeID and "ACTIVE" or (unlocked > completed and "READY" or "PREPARE"))
    return lines, activeID, state, { count = completed, total = #entries }
end

function P.LevelUpSummary(newLevel, classOverride, factionOverride)
    local lv = num(newLevel) or level()
    if not lv or lv <= 1 then return nil end
    local cls = classOverride or playerClass()
    local side = factionOverride or faction() or "Alliance"
    local parts = {}
    if cls and data.classQuests and data.classQuests[cls] then
        for _, entry in ipairs(data.classQuests[cls]) do
            if entry.min == lv then
                parts[#parts + 1] = localized("직업퀘: ", "Class: ") .. localized(entry.ko, entry.en)
            end
        end
    end
    for _, dg in ipairs(data.levelDungeons or {}) do
        if dg.min == lv then
            parts[#parts + 1] = localized("던전 개방: ", "Dungeon: ") .. localized(dg.ko, dg.en)
        end
    end
    local noBattlegrounds = P.OnHardcoreRealm()
    if lv == 30 and not noBattlegrounds then
        parts[#parts + 1] = localized("전장 개방: 검은창 섬 (15v15)", "BG Unlocked: Darkspear Islands (15v15)")
    elseif lv == 51 and not noBattlegrounds then
        parts[#parts + 1] = localized("전장 개방: 알터랙 계곡", "BG Unlocked: Alterac Valley")
    elseif lv == 60 then
        parts[#parts + 1] = localized("만렙 개방: 티어 0.5 · 티어 1 정화 · 언더마인 동전 · 무법항 주간퀘", "Max Level: Tier 0.5 · Tier 1 Cleansing · Undermine Reals · Weekly")
    end
    for _, z in ipairs((data.levelZones and data.levelZones[side]) or {}) do
        if z.min == lv then
            parts[#parts + 1] = localized("추천 사냥터: ", "Zones: ") .. localized(z.ko, z.en)
        end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, " | ")
end

local function winterVeilState()
    local cal = holidayActive({ "winter veil", "겨울맞이", "winterhauch", "voile d'hiver" })
    local now = num(call(GetServerTime)) or (type(time) == "function" and time() or nil)
    local d = now and call(date, "*t", now)
    -- Client holiday table: 15 December 06:00 for 18 days, so it ends 2 January 06:00 realm time.
    local hour = type(d) == "table" and (num(d.hour) or 0) or 0
    local inJanuary = type(d) == "table" and d.month == 1 and (d.day < 2 or (d.day == 2 and hour < 6))
    local inDate = inJanuary or (type(d) == "table" and d.month == 12 and (d.day > 15 or (d.day == 15 and hour >= 6)))
    local giftsOpen = inJanuary or (type(d) == "table" and d.month == 12 and d.day >= 25)
    return (cal ~= nil or inDate), giftsOpen
end

local function evalWinterQuest(entry)
    local hasExplicitDone = type(entry.done) == "table" and #entry.done > 0
    for _, qid in ipairs(entry.done or {}) do
        if done(qid) then return qid, "DONE" end
    end
    local activeID, turnInID, doneID, nextAcceptID
    for _, qid in ipairs(entry.any) do
        local st = questState(qid)
        if st == "TURN_IN" then turnInID = turnInID or qid
        elseif st == "ACTIVE" then activeID = activeID or qid
        elseif st == "DONE" then doneID = doneID or qid
        elseif not nextAcceptID then nextAcceptID = qid end
    end
    if turnInID then return turnInID, "TURN_IN" end
    if activeID then return activeID, "ACTIVE" end
    if not hasExplicitDone and doneID then return doneID, "DONE" end
    return nextAcceptID or entry.any[1], "ACCEPT"
end

function P.WinterVeil()
    local info = data.winterveil
    local side = faction() or "Horde"
    local activeFestival, giftsOpen = winterVeilState()
    local hub = info.hubs[side] or info.hubs.Horde
    local quests = info.quests[side] or info.quests.Horde
    local playerLevel = level()
    local lines = { L(activeFestival and "WINTERVEIL_OPEN" or "WINTERVEIL_UPCOMING"), L(hub[4]) }

    local completed, pickID, pickState = 0, nil, nil
    for _, q in ipairs(quests) do
        local qid, st = evalWinterQuest(q)
        local title = localized(q.ko, q.en)
        if st == "DONE" then
            completed = completed + 1
            add(lines, L("DONE") .. " · " .. title)
        elseif st == "TURN_IN" then
            if not pickID or pickState ~= "TURN_IN" then pickID, pickState = qid, "TURN_IN" end
            add(lines, L("TURN_IN") .. " · " .. title)
        elseif st == "ACTIVE" then
            if not pickID then pickID, pickState = qid, "ACTIVE" end
            add(lines, L("ACTIVE") .. " · " .. title)
        else
            if activeFestival and (playerLevel == 0 or playerLevel >= q.min) and not pickID then
                pickID, pickState = qid, "ACCEPT"
            end
            local lvlNote = (playerLevel > 0 and playerLevel < q.min) and (" (" .. format("LEVEL_NEEDED", q.min) .. ")") or ""
            add(lines, L("ACCEPT") .. " · " .. title .. lvlNote)
        end
    end

    local giftDone = false
    if giftsOpen then
        for _, gid in ipairs(info.gifts) do
            if done(gid) then giftDone = true; break end
        end
        if not giftDone then
            add(lines, L("WINTERVEIL_GIFTS_OPEN"))
        end
    elseif activeFestival then
        add(lines, L("WINTERVEIL_GIFTS_SOON"))
    end

    local state = "UPCOMING"
    if activeFestival then
        if pickState == "TURN_IN" then state = "TURN_IN"
        elseif pickState == "ACTIVE" then state = "ACTIVE"
        elseif completed >= #quests then state = (giftsOpen and not giftDone) and "READY" or "DONE"
        elseif pickState == "ACCEPT" then state = "READY"
        else state = "PREPARE" end
    end
    return lines, pickID, state, { count = completed, total = #quests }, { giftDone = giftDone, giftsOpen = giftsOpen }
end

local function formatTimeRemaining(seconds)
    seconds = num(seconds)
    if not seconds or seconds <= 0 then return format("TIME_MINS", 0) end
    local mins = math.max(1, math.ceil(seconds / 60))
    local hours = math.floor(mins / 60)
    if hours >= 24 then
        return format("TIME_DAYS_HOURS", math.floor(hours / 24), hours % 24)
    elseif hours >= 1 then
        return format("TIME_HOURS_MINS", hours, mins % 60)
    end
    return format("TIME_MINS", mins)
end

local function isForeverDungeon(dg)
    local label = dg and (dg.ko or dg.en) or ""
    return label:find("포에버", 1, true) ~= nil or label:find("Forever", 1, true) ~= nil
end

function P.Leveling()
    local lv = level()
    local side = faction() or "Alliance"
    local cls = playerClass()
    if lv >= 60 then
        return { L("LEVELING_MAX_DONE"), L("LEVELING_MAX_HINT") }, nil, "DONE", { count = 60, total = 60 }
    end
    local displayLv = lv > 0 and lv or 1
    local lines = {}
    local zoneEntry
    for _, z in ipairs((data.levelZones and data.levelZones[side]) or {}) do
        if displayLv >= z.min and displayLv <= z.max then
            zoneEntry = z
            break
        end
    end
    local zoneText = zoneEntry and localized(zoneEntry.ko, zoneEntry.en) or L("LEVELING_STARTER_ZONES")
    add(lines, format("LEVELING_ZONE_LINE", displayLv, zoneText))

    local curDungeons, nextDungeon = {}, nil
    for _, dg in ipairs(data.levelDungeons or {}) do
        if dg.min < 60 then
            if dg.min <= displayLv and dg.min >= math.max(1, displayLv - 10) then
                curDungeons[#curDungeons + 1] = dg
            elseif dg.min > displayLv and not nextDungeon then
                nextDungeon = dg
            end
        end
    end
    if #curDungeons > 0 then
        local names = {}
        local startIdx = math.max(1, #curDungeons - 2)
        for i = startIdx, #curDungeons do
            names[#names + 1] = localized(curDungeons[i].ko, curDungeons[i].en)
        end
        add(lines, format("LEVELING_DUNGEON_LINE", table.concat(names, " · ")))
    end
    if nextDungeon then
        add(lines, format("LEVELING_NEXT_DUNGEON", nextDungeon.min, localized(nextDungeon.ko, nextDungeon.en)))
    end
    if displayLv < 40 then
        add(lines, format("LEVELING_MOUNT_40", 40 - displayLv))
    else
        add(lines, format("LEVELING_MOUNT_60", 60 - displayLv))
    end

    local pendingClass = {}
    for _, entry in ipairs(cls and filteredClassQuests(cls) or {}) do
        if entry.min <= displayLv and not anyQuestCompleted(entry.quests) then
            pendingClass[#pendingClass + 1] = entry
        end
    end
    if #pendingClass > 0 then
        add(lines, format("LEVELING_CLASS_PENDING", #pendingClass, localized(pendingClass[1].ko, pendingClass[1].en)))
    end
    return lines, nil, "READY", { count = displayLv, total = 60 }, {
        curDungeons = curDungeons,
        nextDungeon = nextDungeon,
        pendingClass = pendingClass,
    }
end

local function readWorldBuffTimers()
    local share = rawget(_G, "BayzUI_Share")
    if type(share) ~= "table" or type(share.GetWorldBuffTimers) ~= "function" then return {} end
    local ok, timers = pcall(share.GetWorldBuffTimers)
    if ok and type(timers) == "table" and not (issecretvalue and issecretvalue(timers)) then
        return timers
    end
    return {}
end

local function collectServerEvents()
    local events = {}
    local wvActive = winterVeilState()
    if wvActive then
        events[#events + 1] = { key = "winterveil", label = L("WORLDBUFFS_EVENT_WINTER"), active = true }
    end
    local dmf = darkmoonEvent()
    if dmf and dmf.active then
        events[#events + 1] = { key = "darkmoon", label = L("WORLDBUFFS_EVENT_DMF"), active = true }
    end
    for _, bg in ipairs((data.pvp and data.pvp.battlegrounds) or {}) do
        if not P.OnHardcoreRealm() and holidayActive(bg.holiday) then
            events[#events + 1] = { key = "bg", label = format("WORLDBUFFS_EVENT_BG", localized(bg.ko, bg.en)), active = true }
            break
        end
    end
    return events
end

local function worldBuffLabel(def)
    if def and def.code == "REND" then
        local side = faction()
        if side == "Alliance" and def.koAlliance then
            return localized(def.koAlliance, def.enAlliance or def.en)
        elseif side == "Horde" and def.koHorde then
            return localized(def.koHorde, def.enHorde or def.en)
        end
    end
    return localized(def.ko, def.en)
end

function P.WorldBuffs()
    local timers = readWorldBuffTimers()
    local nowTs = (type(time) == "function" and num(call(time))) or num(call(GetServerTime)) or 0
    local events = collectServerEvents()
    local lines = {}
    local liveCount = 0
    for _, def in ipairs(data.worldBuffs or {}) do
        local entry = timers[def.code]
        if type(entry) == "table" and num(entry.droppedAt) then
            liveCount = liveCount + 1
            local droppedAt = num(entry.droppedAt) or nowTs
            local cd = num(entry.cooldown) or def.cd or 0
            local nextAt = num(entry.nextAt) or (cd > 0 and (droppedAt + cd) or 0)
            local elapsed = math.max(0, nowTs - droppedAt)
            local label = worldBuffLabel(def)
            if cd > 0 and nextAt > nowTs then
                add(lines, format("WORLDBUFFS_DROPPED_CD", label, formatTimeRemaining(elapsed), formatTimeRemaining(nextAt - nowTs)))
            else
                add(lines, format("WORLDBUFFS_DROPPED_READY", label, formatTimeRemaining(elapsed)))
            end
        end
    end
    for _, ev in ipairs(events) do
        add(lines, format("WORLDBUFFS_EVENT_ACTIVE", ev.label))
    end
    if liveCount == 0 and #events == 0 then
        add(lines, L("WORLDBUFFS_NO_LIVE"))
        for _, extra in ipairs(data.worldBuffExtras or {}) do
            add(lines, localized(extra.ko, extra.en))
        end
    end
    if data.raidRuleKo then
        add(lines, localized(data.raidRuleKo, data.raidRuleEn))
    end
    local state = (liveCount > 0 or #events > 0) and "READY" or "CHECK"
    return lines, nil, state, nil, { timers = timers, events = events, liveCount = liveCount }
end

local function isSpellKnownSafe(spellID)
    if C_SpellBook and type(C_SpellBook.IsSpellKnown) == "function" then
        if call(C_SpellBook.IsSpellKnown, spellID) == true then return true end
    end
    if type(IsPlayerSpell) == "function" then
        if call(IsPlayerSpell, spellID) == true then return true end
    end
    if type(IsSpellKnown) == "function" then
        if call(IsSpellKnown, spellID) == true then return true end
    end
    return false
end

local function spellCooldownSafe(spellID)
    local start, duration
    if C_Spell and type(C_Spell.GetSpellCooldown) == "function" then
        local info = call(C_Spell.GetSpellCooldown, spellID)
        if type(info) == "table" then
            start = num(info.startTime)
            duration = num(info.duration)
        end
    elseif type(GetSpellCooldown) == "function" then
        local ok, s, d = pcall(GetSpellCooldown, spellID)
        if ok then start, duration = num(s), num(d) end
    end
    if start and duration and start > 0 and duration > 1.5 then
        local nowTime = num(call(GetTime)) or 0
        local left = (start + duration) - nowTime
        return left > 0 and left or 0
    end
    return 0
end

local function itemCooldownSafe(itemID)
    local start, duration
    if C_Container and type(C_Container.GetItemCooldown) == "function" then
        local ok, s, d = pcall(C_Container.GetItemCooldown, itemID)
        if ok then start, duration = num(s), num(d) end
    elseif type(GetItemCooldown) == "function" then
        local ok, s, d = pcall(GetItemCooldown, itemID)
        if ok then start, duration = num(s), num(d) end
    end
    if start and duration and start > 0 and duration > 1.5 then
        local nowTime = num(call(GetTime)) or 0
        local left = (start + duration) - nowTime
        return left > 0 and left or 0
    end
    return 0
end

function P.HasProfessionsAddon()
    return type(rawget(_G, "BayzUI_Professions")) == "table"
        or (type(SlashCmdList) == "table" and type(SlashCmdList.BAYZUIPROFESSIONS) == "function")
end

function P.OpenProfessions()
    if type(SlashCmdList) == "table" and type(SlashCmdList.BAYZUIPROFESSIONS) == "function" then
        local ok = pcall(SlashCmdList.BAYZUIPROFESSIONS, "")
        if ok then return true end
    end
    local prof = rawget(_G, "BayzUI_Professions")
    if type(prof) == "table" and type(prof.ToggleSettings) == "function" then
        local ok = pcall(prof.ToggleSettings)
        if ok then return true end
    end
    return false
end

function P.WeeklyResetInfo()
    return weeklyResetDisplay()
end

function P.Professions()
    local defs = (data.professions and data.professions.cooldowns) or {}
    local entries = {}
    local learnedCount, readyCount, onCooldownCount = 0, 0, 0
    local lines = {}
    for _, def in ipairs(defs) do
        local known, remaining = false, 0
        if def.kind == "spell" then
            known = isSpellKnownSafe(def.id)
            if known then remaining = spellCooldownSafe(def.id) end
        elseif def.kind == "item" then
            local ownedID
            if itemCount(def.id, true) > 0 then ownedID = def.id
            elseif def.altID and itemCount(def.altID, true) > 0 then ownedID = def.altID end
            if ownedID then
                known = true
                remaining = itemCooldownSafe(ownedID)
            elseif def.spellID and isSpellKnownSafe(def.spellID) then
                known = true
                remaining = spellCooldownSafe(def.spellID)
            end
        end
        entries[#entries + 1] = { def = def, known = known, remaining = remaining }
        if known then
            learnedCount = learnedCount + 1
            local name = localized(def.ko, def.en)
            if remaining <= 0 then
                readyCount = readyCount + 1
                add(lines, name .. " · " .. L("PROF_READY_NOW"))
            else
                onCooldownCount = onCooldownCount + 1
                add(lines, name .. " · " .. format("PROF_COOLDOWN_LEFT", formatTimeRemaining(remaining)))
            end
        end
    end
    if learnedCount == 0 then
        add(lines, L("PROF_NO_COOLDOWNS"))
    end
    local goals = data.favorFactions and data.favorFactions[faction()]
    local favorAmt = currency(3402)
    if goals and favorAmt then
        add(lines, format("FAVOR_AMOUNT", favorAmt, repLabel(rep(goals[1]))))
    end
    add(lines, L("PROF_WRITS_HINT"))
    local state = readyCount > 0 and "READY" or (onCooldownCount > 0 and "ACTIVE" or "CHECK")
    local progress = learnedCount > 0 and { count = readyCount, total = learnedCount } or nil
    return lines, nil, state, progress, {
        entries = entries,
        learned = learnedCount,
        ready = readyCount,
        hasAddon = P.HasProfessionsAddon(),
    }
end

local function dungeonKey(key)
    local info = data.dungeonKeys[key]
    local item = itemName(info.reward)
    local carried = itemCount(info.reward) > 0 or call(IsEquippedItem, info.reward) == true
    if carried then
        return { format("KEY_CARRIED", item), L(info.usage) }, nil, "DONE"
    end
    if itemCount(info.reward, true) > 0 then
        return { format("KEY_BANK", item), L(info.usage) }, nil, "PREPARE"
    end
    local steps = info.steps
    local last = steps[#steps]
    if done(last.id) and not inLog(last.id) then
        return { format("KEY_CHECK_BAGS", item), L(info.usage) }, nil, "CHECK"
    end
    local firstPending, current, completed = nil, nil, 0
    for _, step in ipairs(steps) do
        if inLog(step.id) then current = step
        elseif done(step.id) then completed = completed + 1
        elseif not firstPending then firstPending = step end
    end
    current = current or firstPending or steps[1]
    local progress = { count = completed, total = #steps }
    local id, state = current.id, questState(current.id)
    if state == "ACCEPT" and level() > 0 and level() < info.minimum then
        return { format("LEVEL_NEEDED", info.minimum), L(info.place) }, id, "PREPARE", progress
    end
    if key == "seal" and id == steps[1].id and state == "ACCEPT" and itemCount(12219, true) == 0 then
        return { L("SEAL_GET_BASE"), L(info.place) }, id, "PREPARE", progress
    end
    local lines = {}
    showQuest(lines, id, state)
    add(lines, L(info.place))
    add(lines, L(current.note))
    if state ~= "TURN_IN" then supplyRows(lines, current.items, true) end
    return lines, id, state, progress
end

local function argentCamp()
    return data.argent.camps[faction()] or data.argent.camps.neutral
end

local function argentDawn()
    local info, camp = data.argent, argentCamp()
    local lines = {format("ARGENT_STANDING", repLabel(rep(info.faction))), L(camp[5])}
    if level() > 0 and level() < 50 then
        return {format("LEVEL_NEEDED", 50), L(camp[5])}, nil, "PREPARE"
    end
    local equipped, owned, introduction, introComplete
    for _, id in ipairs(info.trinkets) do
        equipped = equipped or call(IsEquippedItem, id) == true
        owned = owned or itemCount(id, true) > 0
    end
    for _, site in pairs(info.camps) do
        if inLog(site[1]) then introduction = site[1] end
        if done(site[1]) then introComplete = true end
    end
    local state = "PREPARE"
    if introduction then
        showQuest(lines, introduction, questState(introduction))
        state = questState(introduction)
    elseif not (owned or equipped or introComplete) then
        add(lines, L("ARGENT_ASK"))
        introduction, state = camp[1], "ACCEPT"
    else
        add(lines, L(equipped and "ARGENT_EQUIPPED" or (owned and "ARGENT_EQUIP" or "ARGENT_REPLACE")))
        for _, stone in ipairs(info.stones) do
            if itemCount(stone[1]) >= stone[2] then state = "TURN_IN"; break end
        end
    end
    supplyRows(lines, info.stones)
    return lines, introduction, state
end

local function gearProvider()
    local provider = _G.BayzUI_BestGear
    if type(provider) == "table" and type(provider.GetSpecList) == "function"
        and type(provider.EvaluateAllSlotCandidates) == "function" then return provider end
end

function P.GearRoles()
    local provider = gearProvider()
    return provider and not provider.viewClass and call(provider.GetSpecList, provider) or {}
end

function P.ScanGear()
    local provider = gearProvider()
    if not provider then return "GEAR_ADDON_MISSING" end
    if provider.viewClass then return "GEAR_OWN_CLASS" end
    if call(InCombatLockdown) then return "GEAR_COMBAT" end
    if provider.indexState == "empty" then return "GEAR_NO_DATA" end
    if provider.indexState ~= "done" then
        call(provider.EnsureIndex, provider)
        return "GEAR_LOADING"
    end
    local ok, pending = pcall(provider.EvaluateAllSlotCandidates, provider)
    if not ok or type(provider.views) ~= "table" then return "GEAR_NO_DATA" end
    return "GEAR_SORTED", num(pending)
end

local function gearSource(provider, record)
    local function eligible(source)
        if source.kind == "unknown" or not call(provider.IsDropSourceCategoryAllowed, source) then return false end
        if source.contentGate == "firstRaid" and (num(call(GetServerTime)) or 0) < data.raidOpening then return false end
        return source.kind ~= "quest" or (source.qid and not done(source.qid) and level() >= (num(source.ml) or 0))
    end
    local preferred = call(provider.PrimarySource, provider, record)
    if preferred and eligible(preferred) then return preferred end
    for _, source in ipairs(record.src or {}) do
        if eligible(source) then return source end
    end
end

function P.GearUpgrades(role)
    local provider = gearProvider()
    if not provider or provider.viewClass then return {} end
    local comparison = provider.views and provider.views[role]
    local ranked = provider.rankedLists and provider.rankedLists[role]
    if not comparison and not ranked then return {} end
    local rows, seen = {}, {}
    local playerLevel = level()
    for _, group in ipairs(provider.GROUPS or {}) do
        local candidates = comparison and comparison[group.key] or {}
        local base = candidates[1]
        local owned, toAcquire
        local function consider(candidate)
            if not candidate.upgrade or candidate.worn or seen[candidate.id]
                or (num(candidate.req) or 0) > playerLevel then return end
            local record = candidate.rec
            if type(record) ~= "table" or not call(provider.IsItemUsableByActiveClass, provider, record, candidate.id) then return end
            local source = gearSource(provider, record)
            local inBag = itemCount(candidate.id) > 0
            if not source and not inBag then return end
            local current = candidate.baseLink or (base and base.baseLink)
            local baseScore = num(candidate.baseScore) or (base and num(base.baseScore))
            local score = num(candidate.score)
            local delta = score and baseScore and score - baseScore
            local best = inBag and owned or (not inBag and toAcquire)
            if best and (score or 0) <= best.score then return end
            local entry = {
                id = candidate.id, link = text(candidate.link), current = text(current),
                slot = group.label, source = source, inBag = inBag, score = score or 0,
                compareNote = candidate.compareNote or (base and base.compareNote),
                delta = delta, relic = candidate.relic, weights = candidate.weights or (base and base.weights),
            }
            if inBag then owned = entry else toAcquire = entry end
        end
        for _, candidate in ipairs(candidates) do consider(candidate) end
        for _, candidate in ipairs(ranked and ranked[group.key] or {}) do consider(candidate) end
        for _, entry in ipairs({owned or false, toAcquire or false}) do
            if entry then
                if entry.weights and entry.link then
                    entry.stats = call(provider.FormatStatComparisonDelta, entry.link, entry.current, entry.weights, 3)
                end
                if entry.source then entry.acquisition = text(call(provider.FormatDetailedDropSource, provider, entry.source)) end
                rows[#rows + 1] = entry
                seen[entry.id] = true
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.inBag ~= b.inBag then return a.inBag end
        if (a.delta or 0) ~= (b.delta or 0) then return (a.delta or 0) > (b.delta or 0) end
        return a.id < b.id
    end)
    return rows
end

function P.OpenGearSource(row)
    local provider = gearProvider()
    if provider and row.source and not row.inBag then
        return call(provider.OpenInMapFinder, provider, row.id, {src = {row.source}}, row.link)
    end
end

function P.OpenGearAdvisor()
    local provider = gearProvider()
    if not provider then return false end
    if not provider.frame or not provider.frame:IsShown() then call(provider.ToggleMainGearWindow, provider) end
    return provider.frame and provider.frame:IsShown() or false
end

local gearRecCache, gearRecAt = nil, 0

function P.InvalidateGearCache()
    gearRecCache, gearRecAt = nil, 0
end

local function topGearRecommendations()
    local provider = gearProvider()
    if not provider or provider.viewClass then return nil end
    if provider.indexState ~= "done" then
        if provider.indexState ~= "empty" and not call(InCombatLockdown) then
            call(provider.EnsureIndex, provider)
        end
        return nil
    end
    local now = num(call(GetTime)) or 0
    if gearRecCache and now - gearRecAt < 8 then return gearRecCache end
    if type(provider.GetTopUpgradeRecommendations) == "function" then
        local ok, recs = pcall(provider.GetTopUpgradeRecommendations, provider, 3)
        if ok and type(recs) == "table" then
            gearRecCache, gearRecAt = recs, now
            return recs
        end
    end
    local roles = P.GearRoles()
    if #roles > 0 then
        local rows = P.GearUpgrades(1)
        gearRecCache, gearRecAt = rows, now
        return rows
    end
    return nil
end

local function gearGoal()
    local recs = topGearRecommendations()
    if type(recs) == "table" and #recs > 0 then
        local top = recs[1]
        local itemLabel = text(top.link) or text(top.name) or itemName(top.id)
        local slotLabel = text(top.slotLabel) or text(top.groupName) or text(top.slot) or ""
        local isInBag = top.inBag == true or top.owned == true
        local lines = {}
        if slotLabel ~= "" then
            add(lines, format(isInBag and "GEAR_REC_BAG" or "GEAR_REC_FARM", itemLabel, slotLabel))
        else
            local prefix = localized(isInBag and "가방 보유 상위 장비 · " or "추천 장비 파밍 · ",
                isInBag and "Upgrade in bags · " or "Recommended upgrade · ")
            add(lines, prefix .. itemLabel)
        end
        local src = text(top.sourceText) or text(top.acquisition) or (type(top.source) == "string" and text(top.source))
        if src then add(lines, src) end
        for i = 2, math.min(3, #recs) do
            local r = recs[i]
            local rItem = text(r.link) or text(r.name) or itemName(r.id)
            local rSlot = text(r.slotLabel) or text(r.groupName) or text(r.slot) or ""
            add(lines, (rSlot ~= "" and (rSlot .. " · ") or "") .. rItem)
        end
        return lines, nil, isInBag and "TURN_IN" or "READY", nil, { bagUpgrade = isInBag }
    end
    return {L("GEAR_HOME"), L("GEAR_PICK_ROLE")}, nil, "CHECK"
end

local sections = {
    { key = "leveling", label = "LEVELING", read = P.Leveling, icon = "INV_Misc_Map02", category = "dungeons" },
    { key = "weekly", label = "WEEKLY", read = P.Weekly, icon = "INV_Misc_ScrollUnrolled01", category = "dungeons" },
    { key = "raids", label = "RAIDS", read = P.Raids, icon = "INV_Sword_27", category = "dungeons" },
    { key = "barrow", label = "BARROW", read = P.Barrow, icon = "INV_Jewelry_Talisman_06", category = "dungeons" },
    { key = "hyjal", label = "HYJAL", read = P.Hyjal, icon = "Spell_Nature_ProtectionformNature", category = "dungeons" },
    { key = "onyxia", label = "ONYXIA", read = P.Onyxia, icon = "INV_Jewelry_Talisman_08", category = "dungeons" },
    { key = "tier05", label = "TIER05", read = P.Tier05, icon = "INV_Chest_Chain_07", category = "dungeons" },
    { key = "tier1", label = "TIER1", read = P.Tier1, icon = "INV_Helmet_25", category = "dungeons" },
    { key = "pvp", label = "PVP", read = P.PvP, icon = "INV_BannerPVP_02", category = "pvp" },
    { key = "worldbuffs", label = "WORLDBUFFS", read = P.WorldBuffs, icon = "INV_Misc_Head_Dragon_01", category = "events" },
    { key = "professions", label = "PROFESSIONS", read = P.Professions, icon = "Trade_BlackSmithing", category = "events" },
    { key = "specials", label = "SPECIALS", read = P.Specials, icon = "INV_Misc_Bag_10", category = "events" },
    { key = "classquests", label = "CLASSQUESTS", read = P.ClassQuests, icon = "INV_Misc_Book_09", category = "dungeons" },
    { key = "winterveil", label = "WINTERVEIL", read = P.WinterVeil, icon = "INV_Holiday_Christmas_Present_01", category = "events" },
    { key = "darkmoon", label = "DARKMOON", read = P.Darkmoon, icon = "INV_Misc_Ticket_Tarot_Maelstrom_01", category = "events" },
    { key = "favor", label = "FAVOR", read = P.Favor, icon = "INV_Crate_01", category = "events" },
    { key = "undermine", label = "UNDERMINE", read = P.Undermine, icon = "INV_Misc_Coin_02", category = "dungeons" },
    { key = "blackmaw", label = "BLACKMAW", read = P.Blackmaw, icon = "Ability_Druid_Maul", category = "dungeons" },
    { key = "seal", label = "SEAL", read = function() return dungeonKey("seal") end, icon = "INV_Jewelry_Ring_27", category = "dungeons" },
    { key = "shadowforge", label = "SHADOWFORGE", read = function() return dungeonKey("shadowforge") end, icon = "INV_Misc_Key_08", category = "dungeons" },
    { key = "argent", label = "ARGENT", read = argentDawn, icon = "INV_Jewelry_Talisman_07", category = "events" },
    { key = "gear", label = "GEAR", read = gearGoal, icon = "INV_Chest_Plate01" },
    { key = "chain", label = "CHAIN", read = P.Chain, icon = "INV_Misc_Map_01" },
}
P.Sections = sections

local function characterPreferences()
    local guid = text(call(UnitGUID, "player"))
    if not guid then return nil end
    local db = ns:InitializeDatabase()
    db.today = db.today or {}
    db.today[guid] = db.today[guid] or {}
    return db.today[guid]
end

function P.FollowedChain()
    local preferences = characterPreferences()
    return preferences and preferences.chain or nil
end

function P.StopFollowing()
    local preferences = characterPreferences()
    if preferences then preferences.chain = nil end
end

function P.IsFavorite(key)
    local preferences = characterPreferences()
    return preferences and preferences.favorites and preferences.favorites[key] == true or false
end

function P.ToggleFavorite(key)
    local preferences = characterPreferences()
    if not preferences then return end
    preferences.favorites = preferences.favorites or {}
    preferences.favorites[key] = not preferences.favorites[key] or nil
end

function P.IsPlanned(key, target)
    local preferences = characterPreferences()
    local plan = preferences and preferences.plan
    if not plan then return false end
    if key == "chain" then return target ~= nil and plan.chains and plan.chains[target] == true or false end
    return plan[key] == true
end

function P.TogglePlan(key, target)
    for _, section in ipairs(sections) do
        if section.key == key then
            local preferences = characterPreferences()
            if not preferences or (key == "chain" and not (num(target) and target > 0 and target % 1 == 0)) then return end
            preferences.plan = preferences.plan or {}
            local plan = preferences.plan
            if key == "chain" then
                plan.chains = plan.chains or {}
                plan.chains[target] = not plan.chains[target] or nil
            else
                plan[key] = not plan[key] or nil
            end
            return
        end
    end
end

local REQUIRED_LEVELS = {
    weekly = 60, raids = 60, barrow = 60, hyjal = 60, onyxia = 60,
    tier05 = 60, tier1 = 60, undermine = 60,
    seal = 57, argent = 50, shadowforge = 48, blackmaw = 47,
    pvp = 10,
}

function P.IsLockedForLevel(goal)
    if not goal or goal.state ~= "PREPARE" then return false end
    local lv = level()
    if lv <= 0 then return false end
    local req = REQUIRED_LEVELS[goal.key]
    if not req and goal.quest then
        local rec = recordFor(goal.quest)
        req = rec and num(rec.min) or nil
    end
    return req ~= nil and lv < req
end

function P.HideLocked()
    local preferences = characterPreferences()
    return preferences and preferences.hideLocked == true or false
end

function P.ToggleHideLocked()
    local preferences = characterPreferences()
    if not preferences then return false end
    preferences.hideLocked = not preferences.hideLocked or nil
    return preferences.hideLocked == true
end

local function questLogCapacity()
    local log = C_QuestLog
    if not (log and type(log.GetNumQuestLogEntries) == "function") then return end
    local limit = num(call(log.GetMaxNumQuestsCanAccept)) or num(_G.MAX_QUESTS)
    if not limit or limit <= 0 then return end
    local ok, _, quantity = pcall(log.GetNumQuestLogEntries)
    quantity = ok and num(quantity)
    if quantity then return quantity, limit end
end

function P.Goal(key, target)
    for index, section in ipairs(sections) do
        if section.key == key then
            local lines, id, state, progress, supplies = section.read(target)
            local record = id and recordFor(id)
            if state == "ACCEPT" then
                if record and type(record.min) == "number" and level() > 0 and level() < record.min then
                    state = "PREPARE"
                else
                    local count, limit = questLogCapacity()
                    if count and count >= limit then
                        state = "LOG_FULL"
                        add(lines, format("ACTION_LOG_COUNT", count, limit))
                    end
                end
            end
            return { key = key, label = section.label, lines = lines, quest = id,
                state = state or "CHECK", target = target, order = index, icon = section.icon,
                progress = progress, supplies = supplies, favorite = P.IsFavorite(key), category = section.category,
                planned = P.IsPlanned(key, target),
                title = key == "chain" and target and questTitle(target) or nil,
                reset = (key == "weekly" or key == "raids") and weeklyResetDisplay() or nil }
        end
    end
end

local priority = { TURN_IN = 1, ACTIVE = 2, READY = 3, ACCEPT = 4, LOG_FULL = 5, PREPARE = 6,
    UPCOMING = 7, CHECK = 8, DONE = 9 }

function P.IsActionable(goal)
    return priority[goal.state] <= priority.ACCEPT
end

function P.InActivityFilter(goal, filter)
    return not filter or filter == "all" or filter == goal.category
        or (filter == "action" and P.IsActionable(goal)) or (filter == "favorites" and goal.favorite)
        or (filter == "plan" and goal.planned)
end

function P.MatchesActivity(goal, query)
    if not query or query == "" then return true end
    local function contains(value)
        return value and string.find(string.lower(value), query, 1, true) ~= nil
    end
    if contains(L(goal.label)) or contains(goal.title) then return true end
    for _, line in ipairs(goal.lines) do
        if contains(line) then return true end
    end
    local action, where = P.NextAction(goal)
    return contains(action) or contains(where)
end

function P.RecommendationReason(goal)
    if not goal then return nil end
    if goal.key == "pvp" and goal.state == "TURN_IN" then return L("REC_REASON_PVP_POP") end
    if goal.key == "gear" and goal.supplies and goal.supplies.bagUpgrade then return L("REC_REASON_GEAR_BAG") end
    if goal.state == "TURN_IN" then return L("REC_REASON_TURNIN") end
    if goal.key == "leveling" and goal.state == "READY" and level() < 60 then return L("REC_REASON_LEVELING") end
    if goal.key == "classquests" and P.IsActionable(goal) and level() < 60 then return L("REC_REASON_CLASSQUESTS") end
    if goal.key == "weekly" and goal.state ~= "DONE" and level() >= 60 then return L("REC_REASON_WEEKLY") end
    if goal.key == "raids" and goal.state == "READY" then return L("REC_REASON_RAIDS") end
    if goal.key == "worldbuffs" and goal.state == "READY" then return L("REC_REASON_WORLDBUFFS") end
    if goal.key == "professions" and goal.state == "READY" then return L("REC_REASON_PROFESSIONS") end
    if goal.state == "ACTIVE" then return L("REC_REASON_ACTIVE") end
    if (goal.key == "winterveil" or goal.key == "darkmoon") and (goal.state == "READY" or goal.state == "ACTIVE") then
        return L("REC_REASON_FESTIVAL")
    end
    if (goal.key == "barrow" or goal.key == "hyjal" or goal.key == "onyxia" or goal.key == "blackmaw"
        or goal.key == "seal" or goal.key == "shadowforge") and P.IsActionable(goal) then
        return L("REC_REASON_KEY")
    end
    if goal.key == "gear" and goal.state == "READY" then return L("REC_REASON_GEAR") end
    return nil
end

local function recommendRank(goal)
    local base = (priority[goal.state] or 8) * 100
    local lv = level()
    if goal.key == "pvp" and goal.state == "TURN_IN" then return 50 end
    if goal.key == "gear" and goal.supplies and goal.supplies.bagUpgrade then return 75 end
    if lv >= 60 then
        if goal.key == "weekly" and goal.state ~= "DONE" then base = base - 25 end
        if goal.key == "raids" and goal.state == "READY" then base = base - 20 end
        if goal.key == "undermine" and goal.state == "READY" then base = base - 16 end
        if (goal.key == "tier05" or goal.key == "tier1") and goal.state ~= "DONE" then base = base - 14 end
        if (goal.key == "barrow" or goal.key == "hyjal" or goal.key == "onyxia") and goal.state ~= "DONE" then
            base = base - 12
        end
        if goal.key == "worldbuffs" and goal.state == "READY" then base = base - 10 end
        if goal.key == "professions" and goal.state == "READY" then base = base - 8 end
    else
        if goal.key == "leveling" and goal.state ~= "DONE" then base = base - 40 end
        if goal.key == "classquests" and P.IsActionable(goal) then base = base - 30 end
        if goal.key == "specials" and P.IsActionable(goal) then base = base - 22 end
        if (goal.key == "blackmaw" and lv >= 47) or (goal.key == "shadowforge" and lv >= 48)
            or (goal.key == "argent" and lv >= 50) or (goal.key == "seal" and lv >= 57) then
            if goal.state ~= "DONE" then base = base - 18 end
        end
        if goal.key == "gear" and goal.state == "READY" then base = base - 20 end
        if P.IsLockedForLevel(goal) then base = base + 120 end
    end
    if goal.key == "winterveil" and goal.state ~= "DONE" and goal.state ~= "UPCOMING" then
        base = base - 8
    end
    return base
end

function P.Today(target, filter)
    local goals = {}
    local planned = filter == "plan"
    local preferences = planned and characterPreferences()
    local plan = preferences and preferences.plan
    if planned and not plan then return goals end
    for _, section in ipairs(sections) do
        if planned and section.key == "chain" then
            for id, saved in pairs(plan.chains or {}) do
                if saved and num(id) and id > 0 then
                    local g = P.Goal("chain", id)
                    g.reason = P.RecommendationReason(g)
                    goals[#goals + 1] = g
                end
            end
        elseif not planned or plan[section.key] then
            local goal = P.Goal(section.key, target)
            goal.reason = P.RecommendationReason(goal)
            if P.InActivityFilter(goal, filter) then goals[#goals + 1] = goal end
        end
    end
    table.sort(goals, function(a, b)
        local left, right = recommendRank(a), recommendRank(b)
        if left ~= right then return left < right end
        if a.order ~= b.order then return a.order < b.order end
        return (a.target or 0) < (b.target or 0)
    end)
    return goals
end

function P.StatusBarSummary()
    local lv = level()
    local isLeveling = lv > 0 and lv < 60
    local pill1, pill2, pill3

    if isLeveling then
        local lvGoal = P.Goal("leveling")
        pill1 = {
            key = "leveling",
            icon = "INV_Misc_Map02",
            label = format("PILL_LEVELING", lv),
            state = lvGoal and lvGoal.state or "READY",
            title = L("LEVELING"),
            lines = lvGoal and lvGoal.lines or {},
        }

        local clsGoal = P.Goal("classquests")
        local clsProg = clsGoal and clsGoal.progress
        pill2 = {
            key = "classquests",
            icon = "INV_Misc_Book_09",
            label = format("PILL_CLASSQUESTS", clsProg and clsProg.count or 0, clsProg and clsProg.total or 0),
            state = clsGoal and clsGoal.state or "CHECK",
            title = L("CLASSQUESTS"),
            lines = clsGoal and clsGoal.lines or {},
        }

        local specGoal = P.Goal("specials")
        local specProg = specGoal and specGoal.progress
        pill3 = {
            key = "specials",
            icon = "INV_Misc_Bag_10",
            label = format("PILL_SPECIALS", specProg and specProg.count or 0, specProg and specProg.total or 4),
            state = specGoal and specGoal.state or "CHECK",
            title = L("SPECIALS"),
            lines = specGoal and specGoal.lines or {},
        }
    else
        local raidGoal = P.Goal("raids")
        local raidProg = raidGoal and raidGoal.progress
        pill1 = {
            key = "raids",
            icon = "INV_Sword_27",
            label = format("PILL_RAIDS_SHORT", raidProg and raidProg.count or 0, raidProg and raidProg.total or 3),
            state = raidGoal and raidGoal.state or "CHECK",
            title = L("RAIDS"),
            lines = raidGoal and raidGoal.lines or {},
        }

        local weeklyGoal = P.Goal("weekly")
        local weeklyLabel
        if weeklyGoal.state == "DONE" then
            weeklyLabel = L("PILL_WEEKLY_DONE")
        elseif weeklyGoal.progress then
            weeklyLabel = format("PILL_WEEKLY_PROG", weeklyGoal.progress.count, weeklyGoal.progress.total)
        elseif weeklyGoal.state == "TURN_IN" then
            weeklyLabel = format("PILL_WEEKLY_PROG", 3, 3)
        else
            weeklyLabel = L("PILL_WEEKLY_OPEN")
        end
        local weeklyTip = {}
        for _, line in ipairs(weeklyGoal and weeklyGoal.lines or {}) do add(weeklyTip, line) end
        if weeklyGoal and weeklyGoal.reset and weeklyGoal.reset.remaining then
            add(weeklyTip, weeklyGoal.reset.remaining)
        end
        pill2 = {
            key = "weekly",
            icon = "INV_Misc_ScrollUnrolled01",
            label = weeklyLabel,
            state = weeklyGoal and weeklyGoal.state or "CHECK",
            title = L("WEEKLY"),
            lines = weeklyTip,
        }

        local umGoal = P.Goal("undermine")
        local umProg = umGoal and umGoal.progress
        local umLabel = umProg and format("PILL_UNDERMINE", umProg.count, umProg.total) or L("PILL_UNDERMINE_UNKNOWN")
        local umTip = {}
        for _, line in ipairs(umGoal and umGoal.lines or {}) do add(umTip, line) end
        pill3 = {
            key = "undermine",
            icon = "INV_Misc_Coin_02",
            label = umLabel,
            state = umGoal and umGoal.state or "CHECK",
            title = L("UNDERMINE"),
            lines = umTip,
        }
    end

    local pvpGoal = P.Goal("pvp")
    local activeBG, confirmBG, queuedBG = readBattlefields()
    local pvpLabel
    if #confirmBG > 0 then
        pvpLabel = L("PILL_PVP_POP")
    elseif #activeBG > 0 then
        pvpLabel = L("PILL_PVP_ACTIVE")
    elseif #queuedBG > 0 then
        pvpLabel = format("PILL_PVP_QUEUE", #queuedBG)
    else
        local hk = num(call(GetPVPSessionStats)) or 0
        pvpLabel = format("PILL_PVP_IDLE", hk)
    end
    local pill4 = {
        key = "pvp",
        icon = "INV_BannerPVP_02",
        label = pvpLabel,
        state = pvpGoal and pvpGoal.state or "CHECK",
        title = L("PVP"),
        lines = pvpGoal and pvpGoal.lines or {},
    }

    return { pill1, pill2, pill3, pill4 }
end

local emptyLinks = {}
local linkRules, linkRecords, predecessors, successors

linkedQuests = function()
    local requirements = ns.QuestRequirements() or emptyLinks
    local records = questData().quests or emptyLinks
    if requirements == linkRules and records == linkRecords then return predecessors, successors end
    linkRules, linkRecords = requirements, records
    predecessors, successors = {}, {}
    local function edge(previous, id, relation)
        if type(previous) ~= "number" or previous <= 0 or type(id) ~= "number" or id <= 0 or previous == id then return end
        predecessors[id] = predecessors[id] or {}
        successors[previous] = successors[previous] or {}
        if not predecessors[id][previous] or relation < predecessors[id][previous] then
            predecessors[id][previous] = relation
            successors[previous][id] = relation
        end
    end
    for id, row in pairs(requirements) do
        if type(row) == "table" then
            for slot = 5, 7 do
                for _, previous in ipairs(row[slot] or emptyLinks) do edge(previous, id, slot) end
            end
        end
    end
    for id, row in pairs(records) do
        if type(row) == "table" then edge(id, row.next, 8) end
    end
    return predecessors, successors
end

local function orderedLinks(links)
    local ids = {}
    for id in pairs(links or emptyLinks) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
end

local function questChain(target)
    local backward, forward = linkedQuests()
    local order, visited, relations = {}, {}, {}
    local upcoming, reached = {target}, {[target] = true}
    local index = 1
    while index <= #upcoming do
        for _, id in ipairs(orderedLinks(forward[upcoming[index]])) do
            if not reached[id] then
                reached[id] = true
                upcoming[#upcoming + 1] = id
            end
        end
        index = index + 1
    end
    for _, id in ipairs(upcoming) do
        local stack = {{id=id}}
        while #stack > 0 do
            local entry = table.remove(stack)
            local quest = entry.id
            if entry.exiting then
                order[#order + 1] = quest
            elseif not visited[quest] then
                visited[quest] = true
                stack[#stack + 1] = {id=quest, exiting=true}
                local incoming = backward[quest]
                local before = orderedLinks(incoming)
                for pos = #before, 1, -1 do
                    local previous = before[pos]
                    local relation = incoming[previous]
                    if relation == 6 or relation == 7 then relations[previous] = relations[previous] or relation end
                    stack[#stack + 1] = {id=previous}
                end
            end
        end
    end
    return order, relations
end

local function stepState(id, goal)
    local state = questState(id)
    if id == goal.quest then return goal.state end
    return state == "ACCEPT" and "PENDING" or state
end

function P.HasSteps(key)
    return key == "chain" or key == "blackmaw" or key == "onyxia" or key == "barrow" or key == "hyjal"
        or key == "tier05" or data.dungeonKeys[key] ~= nil
end

function P.Steps(goal)
    local steps = {}
    local function append(id, number, relation, row, group, unused)
        local state = unused and "ALTERNATE" or stepState(id, goal)
        steps[#steps + 1] = {id=id, number=number, relation=relation, row=row, group=group, state=state,
            current=goal.quest == id and state ~= "DONE"}
    end
    if goal.key == "tier05" then
        local stages = evaluateTier05()
        for index, st in ipairs(stages) do
            local state = st.done and "DONE" or (st.state == "ACCEPT" and (goal.quest == st.id and "ACCEPT" or "PENDING") or st.state)
            steps[#steps + 1] = {
                id = st.id,
                number = index,
                row = { st.id, st.ko, st.en },
                state = state,
                current = goal.state ~= "DONE" and goal.quest == st.id and state ~= "DONE",
            }
        end
    elseif goal.key == "barrow" or goal.key == "hyjal" then
        local info = data[goal.key]
        local rank = evaluateRaidChain(info, goal.key == "barrow" and itemCount(info.brooch, true) > 0)
        for index, step in ipairs(info.steps) do
            append(step.id, index, nil, { step.id, step.ko, step.en })
            steps[#steps].note = step.note
            if index < rank and steps[#steps].state == "PENDING" then
                steps[#steps].state = "DONE"
            elseif index == rank and goal.state ~= "DONE" then
                steps[#steps].current = true
            end
        end
    elseif goal.key == "blackmaw" then
        for index, row in ipairs(data.blackmawIntro) do
            append(row[1], index, nil, row, index == 1 and "BLACKMAW_INTRO")
        end
        for index, row in ipairs(data.blackmaw) do
            append(row[1], index, nil, row, index == 1 and "BLACKMAW_CHAIN_STEPS")
        end
    elseif goal.key == "onyxia" then
        for index, stage in ipairs(data.onyxia[faction()] or emptyLinks) do
            if type(stage) == "table" then
                local _, stageState = onyxiaStep(stage)
                for _, id in ipairs(stage.any or stage.all) do
                    append(id, index, stage.any and "STEP_EITHER" or "STEP_ALL", nil, nil,
                        stage.any and stageState == "DONE" and questState(id) == "ACCEPT")
                end
            else
                append(stage, index)
            end
        end
        local progress = goal.progress
        if progress then
            for _, step in ipairs(steps) do
                if step.number <= progress.count and step.state == "PENDING" then
                    step.state = step.relation == "STEP_EITHER" and "ALTERNATE" or "DONE"
                end
            end
        end
    elseif data.dungeonKeys[goal.key] then
        for index, step in ipairs(data.dungeonKeys[goal.key].steps) do
            append(step.id, index)
            steps[#steps].note = step.note
        end
    elseif goal.key == "chain" and goal.target and goal.state ~= "CHECK" then
        local order, alternatives = questChain(goal.target)
        for index, id in ipairs(order) do
            local relation = alternatives[id]
            append(id, index, relation == 6 and "STEP_EITHER" or (relation == 7 and "STEP_EITHER_ACTIVE"))
        end
    end
    return steps
end

local function mapLocation(mapID, x, y, name)
    if not (mapID and x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1) then return end
    local info = call(C_Map and C_Map.GetMapInfo, mapID)
    local zone = type(info) == "table" and text(info.name) or nil
    local coords = string.format("%.1f, %.1f", x * 100, y * 100)
    return {mapID=mapID, x=x, y=y, label=name or ((zone and zone .. " · " or "") .. coords)}
end

local function staticStep(row)
    local point = row and row[6]
    if point then return mapLocation(point[1], point[2], point[3], localized(row[4], row[5])) end
end

local function projectSpot(spot, name)
    if type(spot) ~= "table" then return end
    local project = ns.MapProjector and ns.MapProjector()
    if not project then return end
    local ok, mapID, x, y = pcall(project, spot, nil)
    if ok then
        local location = mapLocation(num(mapID), num(x), num(y))
        if location and name then location.label = name .. " · " .. location.label end
        return location
    end
end

local function questPoint(id, turnIn)
    local pins = ns.QuestLogPins
    if turnIn and pins and type(pins.turnInSpotsForQuest) == "function" then
        local ok, spots, names = pcall(pins.turnInSpotsForQuest, id)
        if ok and type(spots) == "table" and spots[1] then
            local name = text(call(pins.turnInNameAt, spots[1], names))
            local point = projectSpot(spots[1], name)
            if point then return point end
        end
    elseif not turnIn and ns.DB and type(ns.DB.questGivers) == "table" then
        local learned = ns.DB.questGivers[id]
        if type(learned) == "table" then
            local key = text(learned.key)
            local kind, entity
            if key then kind, entity = key:match("^(%a+):(%d+)$") end
            local point = projectSpot(learned.spot, entity and mapName(kind, tonumber(entity)))
            if point then return point end
        end
    end
    local q = questData()
    local locations = q.givers
    if turnIn then locations = q.turnIns end
    local row = locations and locations[id]
    if type(row) == "table" then
        return projectSpot({row[3], row[4], row[5]}, mapName(row[1], row[2]))
    end
end

local function dungeonKeyNote(id)
    for _, key in pairs(data.dungeonKeys) do
        for _, step in ipairs(key.steps) do
            if step.id == id then return step.note end
        end
    end
end

local function onyxiaInstruction(lines, id, state, showAll)
    local guide = data.onyxiaGuide[id]
    if not guide then return end
    if showAll or state == "ACCEPT" or state == "LOG_FULL" or state == "PREPARE" then
        if id == 99435 and not showAll then
            add(lines, L("ONYXIA_MARCH_CHOICE"))
        else
            add(lines, format("GUIDE_PICKUP_AT", localized(guide[1][1], guide[1][2])))
        end
    end
    if showAll or state ~= "TURN_IN" then
        add(lines, format("GUIDE_DO", localized(guide[2][1], guide[2][2])))
    end
    add(lines, format("GUIDE_HAND_IN_AT", localized(guide[3][1], guide[3][2])))
end

function P.StepDetails(step)
    local id, state = step.id, step.state
    local name = step.row and localized(step.row[2], step.row[3]) or questTitle(id)
    local turnIn = (state == "TURN_IN" or state == "DONE") and questPoint(id, true)
    local location = turnIn or staticStep(step.row) or questPoint(id, false)
    local info = {}
    if step.relation then add(info, L(step.relation)) end
    local note = step.note or dungeonKeyNote(id)
    if note then add(info, L(note)) end
    if data.onyxiaGuide[id] then
        onyxiaInstruction(info, id, state, true)
    elseif location then
        add(info, format(turnIn and "LOCATION_TURN_IN_AT" or "LOCATION_ACCEPT_AT", location.label))
    else
        questLocation(info, id, state == "TURN_IN" and state or "ACCEPT")
    end
    if state == "ACTIVE" then
        for _, objective in ipairs(objectives(id)) do
            if not objective.finished then add(info, objectiveText(objective)) end
        end
    end
    return name, table.concat(info, "\n")
end

local function findBlackmawRow(id)
    for _, group in ipairs({data.blackmawIntro, data.blackmaw}) do
        for _, row in ipairs(group) do if row[1] == id then return row end end
    end
end

local function activityPoint(goal, step)
    local id = step and step.id or goal.quest
    local state = step and step.state or goal.state
    if not step and (goal.key == "weekly" or goal.key == "undermine") then
        if goal.key == "undermine" or state ~= "ACTIVE" then
            return mapLocation(1434, .285, .758, L("WEEKLY_LOCATION"))
        end
    end
    if not step and goal.key == "argent" then
        local camp = argentCamp()
        for _, site in pairs(data.argent.camps) do
            if goal.quest == site[1] then camp = site; break end
        end
        return mapLocation(camp[2], camp[3], camp[4], L(camp[5]))
    end
    if not step and goal.key == "barrow" then
        local info = data.barrow
        if goal.quest then
            return mapLocation(info.camp[1], info.camp[2], info.camp[3], L("BARROW_CAMP"))
        end
        return mapLocation(info.map[1], info.map[2], info.map[3], L("BARROW_GATE"))
    end
    if not step and goal.key == "hyjal" then
        local info = data.hyjal
        return mapLocation(info.map[1], info.map[2], info.map[3], L("HYJAL_GATE"))
    end
    if not step and goal.key == "pvp" and not P.OnHardcoreRealm() then
        local hub = data.pvp.hubs[faction() or "Horde"] or data.pvp.hubs.Horde
        return mapLocation(hub[1], hub[2], hub[3], L(hub[4]))
    end
    if not step and goal.key == "tier05" then
        local hub = data.tier05.hubs[faction() or "Alliance"] or data.tier05.hubs.Alliance
        return mapLocation(hub[1], hub[2], hub[3], localized(hub[4], hub[5]))
    end
    if not step and goal.key == "tier1" then
        local npc = data.tier1.npc
        return mapLocation(npc.map[1], npc.map[2], npc.map[3], localized(npc.ko, npc.en))
    end
    if not step and goal.key == "favor" then
        local goals = data.favorFactions and data.favorFactions[faction() or "Alliance"]
        if goals and goals[5] then
            return mapLocation(goals[5][1], goals[5][2], goals[5][3], localized(goals[2], goals[3]))
        end
    end
    if not step and goal.key == "winterveil" then
        local hub = data.winterveil.hubs[faction() or "Horde"] or data.winterveil.hubs.Horde
        return mapLocation(hub[1], hub[2], hub[3], L(hub[4]))
    end
    if not step and goal.key == "darkmoon" then
        local event = darkmoonEvent()
        local venue = event and darkmoonVenue(event)
        if venue == L("MULGORE") then return mapLocation(1412, .37, .38, venue) end
        if venue == L("ELWYNN") then return mapLocation(1429, .42, .70, venue) end
    end
    if not id then return end
    if state == "TURN_IN" or state == "DONE" then return questPoint(id, true) end
    local row = step and step.row or (goal.key == "blackmaw" and findBlackmawRow(id))
    return staticStep(row) or questPoint(id, false)
end

function P.CanShowLocation(goal, step)
    local id = step and step.id or goal.quest
    local state = step and step.state or goal.state
    local guide = id and ns.QuestObjectivePins and type(ns.QuestObjectivePins.guideTo) == "function"
    if state == "ACTIVE" then return guide == true end
    return (state == "TURN_IN" and guide == true) or activityPoint(goal, step) ~= nil
end

function P.StatusLabel(state)
    return L(state == "PREPARE" and "STATUS_PREPARE" or state)
end

local actionKeys = {
    leveling = "ACTION_LEVELING", weekly = "ACTION_WEEKLY", darkmoon = "ACTION_DARKMOON", favor = "ACTION_FAVOR",
    undermine = "ACTION_UNDERMINE", raids = "ACTION_RAIDS", pvp = "ACTION_PVP",
    worldbuffs = "ACTION_WORLDBUFFS", professions = "ACTION_PROFESSIONS",
    winterveil = "ACTION_WINTERVEIL", tier05 = "ACTION_TIER05", tier1 = "ACTION_TIER1",
    specials = "ACTION_SPECIALS", classquests = "ACTION_CLASSQUESTS",
}

function P.NextAction(goal)
    local id, state = goal.quest, goal.state
    local location = state ~= "ACTIVE" and activityPoint(goal)
    if state == "LOG_FULL" then
        return L("ACTION_LOG_FULL"), questTitle(id)
    end
    if id and (state == "TURN_IN" or state == "ACTIVE" or state == "ACCEPT") then
        local row = goal.key == "blackmaw" and findBlackmawRow(id)
        local name = row and localized(row[2], row[3]) or questTitle(id)
        local detail = location and location.label
        if not detail and state ~= "ACTIVE" then
            local lines = {}
            questLocation(lines, id, state)
            detail = lines[1]
        end
        if state == "ACTIVE" then
            for _, objective in ipairs(objectives(id)) do
                local label = not objective.finished and objectiveText(objective)
                if label then
                    detail = label
                    break
                end
            end
        end
        if not detail and data.onyxiaGuide[id] then
            local guide = data.onyxiaGuide[id][state == "TURN_IN" and 3 or (state == "ACTIVE" and 2 or 1)]
            detail = localized(guide[1], guide[2])
        end
        local action = state == "TURN_IN" and "ACTION_TURN_IN" or (state == "ACTIVE" and "ACTION_ACTIVE" or "ACTION_ACCEPT")
        return format(action, name), detail
    end
    if goal.key == "argent" then
        if level() < 50 then return goal.lines[1], goal.lines[2] end
        return L(state == "TURN_IN" and "ARGENT_TURN_IN" or "ARGENT_FARM"), location and location.label
    end
    if goal.key == "undermine" and state == "READY" then
        return L("ACTION_UNDERMINE_READY"), (location and location.label) or goal.lines[1]
    end
    if goal.key == "raids" and level() >= 60 and goal.progress then
        local openLeft = math.max(0, (goal.progress.total or 3) - (goal.progress.count or 0))
        if openLeft > 0 then
            return format("ACTION_RAIDS_READY", openLeft, goal.progress.total or 3), goal.lines[1]
        end
        return L("ACTION_RAIDS_DONE"), goal.lines[1]
    end
    if (goal.key == "pvp" or goal.key == "gear" or goal.key == "barrow" or goal.key == "hyjal"
        or goal.key == "leveling" or goal.key == "worldbuffs" or goal.key == "professions")
        and goal.lines and goal.lines[1] then
        return goal.lines[1], (location and location.label) or goal.lines[2]
    end
    if actionKeys[goal.key] and state ~= "DONE" then
        return L(actionKeys[goal.key]), goal.lines[1]
    end
    return goal.lines[1], goal.lines[2]
end

local function followingStep(goal)
    if goal.key == "onyxia" then
        local chain = data.onyxia[faction()]
        for index, stage in ipairs(chain or {}) do
            local current = stage == goal.quest
            if type(stage) == "table" then
                for _, id in ipairs(stage.any or stage.all) do
                    if id == goal.quest then current = true; break end
                end
            end
            if current then
                if type(stage) == "table" and stage.all then
                    local remaining
                    for _, id in ipairs(stage.all) do
                        if id ~= goal.quest and not done(id) then
                            if remaining then return end
                            remaining = id
                        end
                    end
                    if remaining then return remaining end
                end
                for nextIndex = index + 1, #chain do
                    local following = chain[nextIndex]
                    local id, state = onyxiaStep(following)
                    if state ~= "DONE" then
                        if type(following) == "number" or state == "ACTIVE" or state == "TURN_IN" then return id end
                        return
                    end
                end
                return
            end
        end
    elseif goal.key == "blackmaw" then
        for _, chain in ipairs({data.blackmawIntro, data.blackmaw}) do
            for index, stage in ipairs(chain) do
                if stage[1] == goal.quest then
                    local following = chain[index + 1] or (chain == data.blackmawIntro and data.blackmaw[1])
                    if following then return following[1] end
                end
            end
        end
    elseif goal.key == "barrow" or goal.key == "hyjal" then
        local steps = data[goal.key].steps
        for idx, step in ipairs(steps) do
            if step.id == goal.quest and steps[idx + 1] then return steps[idx + 1].id end
        end
    elseif data.dungeonKeys[goal.key] then
        local steps = data.dungeonKeys[goal.key].steps
        if goal.quest == steps[1].id then return steps[2].id end
    elseif goal.key == "chain" then
        return nextQuest(goal.quest)
    end
end

local function raidEntryNotes(lines)
    for _, key in ipairs({"RAID_DEEPS_ENTRY", "RAID_DEEPS_FRAGMENTS", "RAID_DEEPS_DOOR",
        "RAID_DEEPS_SIDE", "RAID_HYJAL_ENTRY", "RAID_HYJAL_WINGS", "ONYXIA_ENTRY_STEP", "RAID_UPPER_SPIRE"}) do
        add(lines, L(key))
    end
end

function P.ProceedNotes(goal, showsNextStep)
    local lines = {}
    if goal.key == "onyxia" and goal.progress and goal.progress.stage then
        add(lines, format("CURRENT_CHAIN_STAGE", goal.progress.stage, goal.progress.total))
    elseif goal.key == "chain" and goal.quest then
        local steps = P.Steps(goal)
        for _, step in ipairs(steps) do
            if step.current then
                add(lines, format("CURRENT_CHAIN_STAGE", step.number, #steps))
                break
            end
        end
    end
    for _, line in ipairs(goal.lines) do add(lines, line) end
    if goal.quest and (goal.key == "onyxia" or goal.key == "chain") then
        onyxiaInstruction(lines, goal.quest, goal.state)
        local note = goal.key == "chain" and dungeonKeyNote(goal.quest)
        if note then add(lines, L(note)) end
        if goal.quest == 6402 then add(lines, L("ONYXIA_MARCH_CHOICE")) end
        if goal.quest == 6570 then add(lines, L("ONYXIA_SKULLS_NEXT")) end
    elseif goal.key == "raids" then
        raidEntryNotes(lines)
    end
    if goal.state == "TURN_IN" and P.HasSteps(goal.key) then
        local onyxia = goal.key == "onyxia" and data.onyxia[faction()]
        local following = followingStep(goal)
        if onyxia and goal.quest == onyxia[#onyxia] then
            add(lines, L("ACTION_ONYXIA_AFTER"))
        elseif following then
            if not showsNextStep then
                local key = data.dungeonKeys[goal.key]
                if key then add(lines, L(key.steps[2].note))
                else add(lines, format("ACTION_FOLLOWING_QUEST", questTitle(following))) end
            end
        elseif data.dungeonKeys[goal.key] then
            add(lines, L(data.dungeonKeys[goal.key].usage))
        else
            add(lines, L("ACTION_CHAIN_AFTER"))
        end
    elseif goal.key == "weekly" and goal.state == "CHECK" then
        add(lines, L("WEEKLY_ACCEPT_FIRST"))
    elseif goal.key == "undermine" then
        add(lines, L("REAL_LEVEL"))
        add(lines, L("ACTION_UNDERMINE_PRICE_HINT"))
    elseif goal.key == "chain" and not goal.target then
        add(lines, L("ACTION_CHAIN_PICK_HINT"))
    end
    return lines
end

function P.ShowLocation(goal, step)
    if call(InCombatLockdown) then return L("LOCATION_COMBAT") end
    local id = step and step.id or goal.quest
    local state = step and step.state or goal.state
    local guide = ns.QuestObjectivePins and ns.QuestObjectivePins.guideTo
    if id and (state == "ACTIVE" or state == "TURN_IN") and call(guide, id) then return L("LOCATION_MARKED"), true end
    if state == "ACTIVE" then return L("LOCATION_UNKNOWN") end
    local location = activityPoint(goal, step)
    if not (location and C_Map and UiMapPoint and type(C_Map.SetUserWaypoint) == "function") then
        return L("LOCATION_UNKNOWN")
    end
    local allowed = not C_Map.CanSetUserWaypointOnMap or call(C_Map.CanSetUserWaypointOnMap, location.mapID)
    local point = allowed and call(UiMapPoint.CreateFromCoordinates, location.mapID, location.x, location.y)
    if not point or not pcall(C_Map.SetUserWaypoint, point) then return L("LOCATION_UNKNOWN") end
    call(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint, true)
    call(ns.SetWaypointArrowLabel, location.label)
    if WorldMapFrame and type(WorldMapFrame.SetMapID) == "function" then
        pcall(WorldMapFrame.SetMapID, WorldMapFrame, location.mapID)
        if type(WorldMapFrame.Show) == "function" then pcall(WorldMapFrame.Show, WorldMapFrame) end
    end
    return L("LOCATION_MARKED"), true
end

local function route(lines, ...)
    for index = 1, select("#", ...) do
        local step = select(index, ...)
        add(lines, index .. ". " .. step)
    end
end

local relatedActivities = {
    leveling = { "classquests", "specials", "gear", "pvp" },
    weekly = { "undermine", "raids", "gear" },
    undermine = { "weekly", "gear" },
    raids = { "barrow", "hyjal", "onyxia", "tier1" },
    barrow = { "raids", "blackmaw", "hyjal" },
    hyjal = { "raids", "tier1", "barrow", "gear" },
    onyxia = { "raids", "seal" },
    blackmaw = { "raids", "barrow" },
    seal = { "onyxia", "weekly", "gear" },
    shadowforge = { "weekly", "gear" },
    pvp = { "gear", "weekly" },
    worldbuffs = { "raids", "darkmoon", "winterveil", "pvp" },
    professions = { "favor", "specials", "darkmoon", "gear" },
    tier05 = { "tier1", "undermine", "gear" },
    tier1 = { "raids", "hyjal", "barrow", "tier05" },
    specials = { "favor", "classquests", "gear" },
    classquests = { "specials", "leveling", "gear", "tier05" },
    winterveil = { "darkmoon", "favor" },
    darkmoon = { "winterveil", "worldbuffs", "gear" },
    favor = { "professions", "gear" },
    argent = { "weekly", "gear" },
    gear = { "weekly", "raids", "undermine" },
}

function P.RelatedActivities(goal)
    return relatedActivities[goal.key] or {}
end

function P.Prepare(goal, compact)
    local lines = {}
    local key = data.dungeonKeys[goal.key]
    if key then
        add(lines, format("LEVEL_NEEDED", key.minimum))
        add(lines, L(key.place))
        for index, step in ipairs(key.steps) do
            add(lines, index .. ". " .. L(step.note))
            if not compact and not done(step.id) then supplyRows(lines, step.items) end
        end
    elseif goal.key == "argent" then
        route(lines, L("ARGENT_ASK"), L("ARGENT_FARM"), L("ARGENT_TURN_IN"))
        add(lines, L(argentCamp()[5]))
        if not compact then supplyRows(lines, data.argent.stones) end
    elseif goal.key == "blackmaw" then
        add(lines, format("LEVEL_NEEDED", 47))
        local function addSteps(header, steps)
            add(lines, L(header))
            for index, row in ipairs(steps) do
                local state = questState(row[1])
                local label = state == "DONE" and L("DONE") or (goal.quest == row[1] and L(goal.state))
                add(lines, index .. ". " .. localized(row[2], row[3]) .. (label and (" · " .. label) or ""))
                add(lines, localized(row[4], row[5]))
            end
        end
        if not compact then addSteps("BLACKMAW_INTRO", data.blackmawIntro) end
        add(lines, L("BLACKMAW_START_HINT"))
        if not compact then addSteps("BLACKMAW_CHAIN_STEPS", data.blackmaw) end
        add(lines, L("BLACKMAW_OBJECTIVE"))
    elseif goal.key == "undermine" then
        route(lines, L("REAL_STEP_DUNGEON"), L("REAL_STEP_BOSSES"), L("WEEKLY_LOCATION"))
        add(lines, L("REAL_LEVEL"))
        add(lines, L("UNDERMINE_CRATE_HINT"))
        add(lines, goal.lines[1])
    elseif goal.key == "tier05" then
        add(lines, format("LEVEL_NEEDED", 60))
        add(lines, localized(data.tier05.specialNote.ko, data.tier05.specialNote.en))
        local stages = evaluateTier05()
        for index, st in ipairs(stages) do
            add(lines, index .. ". " .. localized(st.ko, st.en) .. " · " .. L(st.done and "DONE" or st.state))
        end
    elseif goal.key == "leveling" then
        local side = faction() or "Alliance"
        add(lines, L("LEVELING_PREP_ZONES"))
        for index, z in ipairs((data.levelZones and data.levelZones[side]) or {}) do
            add(lines, index .. ". Lv." .. z.min .. "-" .. z.max .. " · " .. localized(z.ko, z.en))
        end
        add(lines, L("LEVELING_PREP_DUNGEONS"))
        for _, dg in ipairs(data.levelDungeons or {}) do
            if isForeverDungeon(dg) then
                add(lines, "· Lv." .. dg.min .. "+ · " .. localized(dg.ko, dg.en))
            end
        end
    elseif goal.key == "worldbuffs" then
        route(lines, L("WORLDBUFFS_PREP_1"), L("WORLDBUFFS_PREP_2"))
        if data.raidRuleKo then add(lines, localized(data.raidRuleKo, data.raidRuleEn)) end
        for _, extra in ipairs(data.worldBuffExtras or {}) do
            add(lines, localized(extra.ko, extra.en))
        end
    elseif goal.key == "professions" then
        route(lines, L("PROF_PREP_1"), L("PROF_PREP_2"))
        add(lines, L("PROF_WRITS_HINT"))
    elseif goal.key == "tier1" then
        add(lines, format("LEVEL_NEEDED", 60))
        add(lines, localized(data.tier1.npc.ko, data.tier1.npc.en))
        add(lines, L(seedPodUnlocked() and "TIER1_SEEDPOD_DONE" or "TIER1_SEEDPOD_OPEN"))
        for index, trophy in ipairs(data.tier1.trophies) do
            add(lines, index .. ". " .. localized(trophy.ko, trophy.en))
        end
    elseif goal.key == "specials" then
        for index, item in ipairs(data.specials or {}) do
            add(lines, index .. ". " .. localized(item.ko, item.en))
            add(lines, localized(item.hintKo, item.hintEn))
        end
    elseif goal.key == "classquests" then
        local cls = playerClass() or "WARRIOR"
        for index, entry in ipairs(filteredClassQuests(cls)) do
            add(lines, index .. ". Lv." .. entry.min .. " · " .. localized(entry.ko, entry.en))
        end
    elseif goal.key == "barrow" then
        add(lines, format("LEVEL_NEEDED", 60))
        route(lines, L("RAID_DEEPS_ENTRY"), L("BARROW_STEP_1"), L("BARROW_STEP_2"), L("BARROW_STEP_3"))
        add(lines, L("BARROW_BONUS"))
        add(lines, L("BARROW_OWL"))
        if not compact then supplyRows(lines, data.barrow.materials) end
    elseif goal.key == "hyjal" then
        add(lines, format("LEVEL_NEEDED", 60))
        add(lines, L(seedPodUnlocked() and "TIER1_SEEDPOD_DONE" or "TIER1_SEEDPOD_OPEN"))
        route(lines, L("RAID_HYJAL_ENTRY"), L("HYJAL_START"), L("HYJAL_STEP_1"), L("HYJAL_STEP_2"), L("HYJAL_STEP_3"))
    elseif goal.key == "pvp" then
        add(lines, format("LEVEL_NEEDED", 10))
        for _, line in ipairs(goal.lines) do add(lines, line) end
    elseif goal.key == "winterveil" then
        for _, line in ipairs(goal.lines) do add(lines, line) end
        if not compact then supplyRows(lines, data.winterveil.treats) end
    elseif goal.key == "raids" then
        add(lines, format("LEVEL_NEEDED", 60))
        raidEntryNotes(lines)
        add(lines, L("RAID_OPEN_DATE"))
        add(lines, L("RAID_RESET_REGION"))
    elseif goal.key == "weekly" then
        route(lines, L("WEEKLY_LOCATION"), L("WEEKLY_ACCEPT_FIRST"), L("WEEKLY_RETURN_FIRST"))
        add(lines, format("LEVEL_NEEDED", 60))
        if not compact and goal.reset then
            add(lines, goal.reset.when)
            add(lines, goal.reset.remaining)
        end
        local weekly = goal.quest and data.weekly[goal.quest]
        if weekly and not compact then
            for _, row in ipairs(weekly[3]) do
                add(lines, localized(row[2], row[3]) .. " · " .. itemName(row[1]))
            end
        end
    elseif goal.key == "darkmoon" then
        route(lines, L("FAIRE_FIRST"), L("FAIRE_REAGENT_STEP"), L("FAIRE_REDEEM_STEP"))
        for _, line in ipairs(goal.lines) do add(lines, line) end
        if not compact then
            for _, option in ipairs(eligibleDarkmoonTurnIns()) do
                add(lines, format("FAIRE_TURN_IN_OPTION", option.vendor, itemName(option.item),
                    option.count, option.needed, option.tickets))
            end
        end
    elseif goal.key == "favor" then
        route(lines, L("FAVOR_SHIPPING_STEP"), L("FAVOR_CRATES_STEP"), L("FAVOR_WRITS_STEP"))
        for _, line in ipairs(goal.lines) do add(lines, line) end
    elseif goal.key == "onyxia" then
        route(lines, L("ONYXIA_CHAIN_STEP"), L("ONYXIA_BLOOD_STEP"), L("ONYXIA_ENTRY_STEP"))
        add(lines, format("LEVEL_NEEDED", 60))
        for _, line in ipairs(goal.lines) do add(lines, line) end
        local stages = data.onyxia[faction()]
        if stages and not compact then
            add(lines, L("ONYXIA_STEPS"))
            for index, stage in ipairs(stages) do
                local id, state = onyxiaStep(stage)
                local title = questTitle(id)
                if type(stage) == "table" and stage.all then
                    local parts = {}
                    for _, quest in ipairs(stage.all) do
                        parts[#parts + 1] = questTitle(quest) .. " (" .. L(questState(quest)) .. ")"
                    end
                    title = table.concat(parts, " / ")
                end
                local status = state == "DONE" and L("DONE") or (goal.quest == id and L(state) or nil)
                add(lines, index .. ". " .. title .. (status and (" · " .. status) or ""))
            end
        end
    else
        for _, line in ipairs(goal.lines) do add(lines, line) end
    end
    if not compact and (goal.key == "chain" or goal.key == "onyxia") and goal.quest then
        local record = recordFor(goal.quest)
        if record and type(record.obj) == "table" then
            for _, material in ipairs(record.obj) do
                if material[1] == "item" and type(material[2]) == "number" and type(material[3]) == "number" then
                    add(lines, itemName(material[2]) .. " · " .. itemCount(material[2]) .. "/" .. material[3])
                end
            end
        end
    end
    return lines
end

local function rewardRows(lines, id)
    local rewards = ns.ReadQuestRewards and ns.ReadQuestRewards(id, true)
    if rewards then
        if rewards.xp > 0 then add(lines, ns:L("TRACKER_TT_REWARD_XP") .. " " .. rewards.xp) end
        if rewards.money > 0 then
            local coins = text(call(GetCoinTextureString, rewards.money)) or text(call(GetMoneyString, rewards.money, true))
            if coins then add(lines, coins) end
        end
        for _, line in ipairs(rewards.items) do add(lines, line) end
        if #rewards.choices > 0 then
            add(lines, ns:L("TRACKER_TT_REWARD_CHOICE"))
            for _, line in ipairs(rewards.choices) do add(lines, line) end
        end
    end
    local currencies = call(C_QuestLog and C_QuestLog.GetQuestRewardCurrencies, id)
    if type(currencies) == "table" then
        for _, reward in ipairs(currencies) do
            local name = text(reward.name)
            local amount = num(reward.totalRewardAmount) or num(reward.baseRewardAmount)
            if name and amount and amount > 0 then add(lines, name .. " ×" .. amount) end
        end
    end
end

function P.Rewards(goal)
    local lines = {}
    local key = data.dungeonKeys[goal.key]
    if key then
        add(lines, format("FINAL_REWARD", itemName(key.reward)))
        add(lines, L(key.usage))
    elseif goal.key == "argent" then
        add(lines, L("ARGENT_TOKEN"))
        add(lines, L("ARGENT_REWARD_USE"))
    elseif goal.key == "gear" then
        add(lines, L("GEAR_ROUTE_DUNGEON"))
        add(lines, L("GEAR_ROUTE_QUEST"))
        add(lines, L("GEAR_ROUTE_CRAFT"))
        add(lines, L("GEAR_ROUTE_REAL"))
        if not P.OnHardcoreRealm() then add(lines, L("GEAR_ROUTE_PVP")) end
        local now = num(call(GetServerTime))
        if now and now < data.raidOpening then
            add(lines, L("RAID_OPEN_DATE"))
        else
            add(lines, L("GEAR_ROUTE_RAID"))
        end
    elseif goal.key == "undermine" then
        add(lines, goal.lines[1])
        local count = goal.progress and goal.progress.count
        for _, row in ipairs(data.undermine.prices) do
            local name = (row[3] and localized(row[3], row[4])) or L(row[1])
            local price = row[2]
            local detail = count and (count >= price and L("REAL_AFFORD") or format("REAL_SHORT", price - count))
            add(lines, format("REAL_PRICE", name, price) .. (detail and (" · " .. detail) or ""))
        end
        add(lines, L("UNDERMINE_CRATE_TITLE"))
        for _, drop in ipairs(data.undermine.crateDrops or {}) do
            local rateSuffix = drop.rate and (" (" .. drop.rate .. ")") or ""
            add(lines, "· " .. localized(drop.ko, drop.en) .. rateSuffix)
        end
        add(lines, L("REAL_LEVEL"))
        add(lines, L("WEEKLY_LOCATION"))
    elseif goal.key == "tier05" then
        add(lines, localized("티어 0.5 역할군 선택 보상 상자 (직업·특성별 다중 역할 세트)", "Tier 0.5 multi-role reward boxes (pick your spec's set)"))
        add(lines, localized(data.tier05.specialNote.ko, data.tier05.specialNote.en))
    elseif goal.key == "leveling" then
        add(lines, L("LEVELING_REWARD_1"))
        add(lines, L("LEVELING_REWARD_2"))
        add(lines, L("LEVELING_REWARD_3"))
    elseif goal.key == "worldbuffs" then
        add(lines, L("WORLDBUFFS_REWARD_1"))
        add(lines, L("WORLDBUFFS_REWARD_3"))
        add(lines, L("WORLDBUFFS_REWARD_4"))
    elseif goal.key == "professions" then
        add(lines, L("PROF_REWARD_1"))
        add(lines, L("PROF_REWARD_2"))
    elseif goal.key == "tier1" then
        add(lines, localized("포에버 티어 1 정화 6피스 세트 · 하이잘 산 로렌 레이븐록 교환", "Forever Tier 1 6-piece cleansed sets · Loren Ravenlock, Mount Hyjal"))
        add(lines, L(seedPodUnlocked() and "TIER1_SEEDPOD_DONE" or "TIER1_SEEDPOD_OPEN"))
        for _, src in ipairs(data.tier1.tokenSources) do
            add(lines, localized(src.ko, src.en))
        end
    elseif goal.key == "specials" then
        for _, item in ipairs(data.specials or {}) do
            add(lines, localized(item.ko, item.en))
        end
    elseif goal.key == "classquests" then
        local cls = playerClass() or "WARRIOR"
        for _, entry in ipairs(filteredClassQuests(cls)) do
            add(lines, "Lv." .. entry.min .. " · " .. localized(entry.ko, entry.en))
        end
    elseif goal.key == "barrow" then
        add(lines, format("FINAL_REWARD", itemName(data.barrow.brooch)))
        add(lines, L("BARROW_STEP_3"))
        add(lines, L("BARROW_OWL"))
    elseif goal.key == "hyjal" then
        add(lines, L("HYJAL_BAG"))
    elseif goal.key == "pvp" and P.OnHardcoreRealm() then
        add(lines, L("PVP_HARDCORE"))
    elseif goal.key == "pvp" then
        add(lines, L("PVP_REWARD_MARKS"))
        add(lines, L("PVP_REWARD_VENDORS"))
        if data.pvp.premier then add(lines, localized(data.pvp.premier.ko, data.pvp.premier.en)) end
        if data.pvp.weeklyCatchUp then add(lines, localized(data.pvp.weeklyCatchUp.ko, data.pvp.weeklyCatchUp.en)) end
        if data.pvp.legacyPointsTotal then add(lines, format("PVP_LEGACY", data.pvp.legacyPointsTotal)) end
    elseif goal.key == "winterveil" then
        add(lines, L("WINTERVEIL_REWARD_TREATS"))
        add(lines, L("WINTERVEIL_REWARD_GREENCH"))
        add(lines, L("WINTERVEIL_REWARD_TREE"))
    elseif goal.key == "raids" then
        add(lines, L("RAID_DEEPS"))
        add(lines, L("RAID_HYJAL"))
        add(lines, L("RAID_LOOT"))
    elseif goal.key == "weekly" then
        add(lines, L("WEEKLY_REWARD"))
        add(lines, L("WEEKLY_REWARD_CONTENTS"))
    elseif goal.key == "darkmoon" then
        add(lines, L("FAIRE_REDEEM_STEP"))
        add(lines, L("FAIRE_REWARD_BOX"))
        add(lines, L("FAIRE_REWARD_JEWELRY"))
        add(lines, format("TICKETS", currency(515) or L("UNKNOWN"), repLabel(rep(909))))
    elseif goal.key == "favor" then
        add(lines, L("FAVOR_REWARDS_CURRENCY"))
        add(lines, L("FAVOR_REWARDS_REPUTATION"))
        add(lines, L("FAVOR_DELIVERY_REWARDS"))
        add(lines, L("FAVOR_REWARDS_VENDOR"))
    elseif goal.key == "onyxia" then
        add(lines, format("FINAL_REWARD", L("ONYXIA_AMULET")))
        local chain = data.onyxia[faction()]
        if chain then add(lines, format("FINAL_REWARD_STEP", questTitle(chain[#chain]))) end
        add(lines, L("ONYXIA_ENTRY_STEP"))
    end
    if goal.quest and goal.key ~= "weekly" then
        local questLines = {}
        rewardRows(questLines, goal.quest)
        if #questLines > 0 then
            add(lines, questTitle(goal.quest))
            for _, line in ipairs(questLines) do add(lines, line) end
        end
    end
    if #lines == 0 then add(lines, L("REWARDS_UNKNOWN")) end
    return lines
end

local function checkedItem(rows, id, required, hint, count, includeBank)
    count = count or itemCount(id, includeBank == true)
    rows[#rows + 1] = {
        title = itemName(id), hint = hint, count = count, required = required, ready = count >= required,
    }
end

local function checkedCondition(rows, name, ready, hint)
    rows[#rows + 1] = {title = name, ready = ready, hint = hint}
end

function P.Checklist(goal, preparing)
    local rows, key, id = {}, goal.key, goal.quest
    local note
    local unlock = data.dungeonKeys[key]
    local requiredLevel = unlock and unlock.minimum
    if key == "weekly" or key == "onyxia" or key == "raids" or key == "barrow" or key == "hyjal" or key == "tier05" or key == "tier1" then requiredLevel = 60 end
    if key == "argent" then requiredLevel = 50 end
    if key == "blackmaw" then requiredLevel = 47 end
    if key == "pvp" then requiredLevel = 10 end
    local record = id and recordFor(id)
    if record and num(record.min) then requiredLevel = math.max(requiredLevel or 0, record.min) end
    local playerLevel = level()
    if requiredLevel and requiredLevel > 0 and playerLevel > 0 then
        checkedCondition(rows, format("LEVEL_NEEDED", requiredLevel), playerLevel >= requiredLevel,
            format("CHECK_LEVEL", playerLevel))
    end

    if key == "weekly" and id and data.weekly[id] then
        local live = objectives(id)
        for index, item in ipairs(data.weekly[id][3]) do
            local entry = live[index]
            local required = entry and num(entry.numRequired) or 1
            local count = (goal.state == "TURN_IN" or goal.state == "DONE") and required
                or (entry and num(entry.numFulfilled))
            checkedItem(rows, item[1], required, localized(item[2], item[3]), count)
        end
    elseif unlock and goal.state ~= "DONE" and id then
        for _, step in ipairs(unlock.steps) do
            if step.id == id then
                for _, item in ipairs(step.items or {}) do
                    local hint = item[3] and L(item[3]) or nil
                    local count = goal.state == "TURN_IN" and item[2] or nil
                    checkedItem(rows, item[1], item[2], hint, count, true)
                end
                break
            end
        end
    elseif key == "barrow" and goal.state ~= "DONE" then
        if itemCount(data.barrow.gemstone, true) == 0 and not done(96265) and not inLog(96265) then
            local found = 0
            for _, shardID in ipairs(data.barrow.shards) do
                if itemCount(shardID, true) > 0 then found = found + 1 end
            end
            checkedCondition(rows, format("BARROW_SHARDS", found, #data.barrow.shards), found == #data.barrow.shards, L("RAID_DEEPS_FRAGMENTS"))
        end
        for _, mat in ipairs(data.barrow.materials) do
            checkedItem(rows, mat[1], mat[2], L(mat[3]), nil, true)
        end
    elseif key == "undermine" then
        local cleared = P.UndermineDailyCleared()
        for _, boss in ipairs(data.undermine.dailyBosses or {}) do
            rows[#rows + 1] = {
                title = localized(boss.ko, boss.en),
                hint = "Lv." .. boss.min .. "+",
                ready = cleared[boss.key] == true,
                undermineBossKey = boss.key,
            }
        end
        note = L("UNDERMINE_CRATE_HINT")
    elseif key == "tier05" then
        local stages, completed = evaluateTier05()
        if completed < #stages then
            checkedItem(rows, data.tier05.ashItemID, 1, localized("불타는 평원 집행자 아샤렐", "Executor Asharell, Burning Steppes"), nil, true)
        end
        for _, st in ipairs(stages) do
            checkedCondition(rows, localized(st.ko, st.en), st.done)
        end
    elseif key == "leveling" then
        if playerLevel >= 60 then
            checkedCondition(rows, L("LEVELING_MAX_DONE"), true, L("LEVELING_MAX_HINT"))
        else
            local curLv = playerLevel > 0 and playerLevel or 1
            local supplies = goal.supplies or {}
            for _, dg in ipairs(supplies.curDungeons or {}) do
                checkedCondition(rows, "Lv." .. dg.min .. "+ · " .. localized(dg.ko, dg.en), true,
                    L(isForeverDungeon(dg) and "LEVELING_FOREVER_TAG" or "LEVELING_CLASSIC_TAG"))
            end
            if supplies.nextDungeon then
                local nd = supplies.nextDungeon
                checkedCondition(rows, "Lv." .. nd.min .. "+ · " .. localized(nd.ko, nd.en), false,
                    L(isForeverDungeon(nd) and "LEVELING_FOREVER_TAG" or "LEVELING_CLASSIC_TAG"))
            end
            checkedCondition(rows, localized("40레벨 탈것 마일스톤", "Lv.40 Mount Milestone"), curLv >= 40,
                curLv >= 40 and L("DONE") or format("LEVELING_MOUNT_40", 40 - curLv))
            local cls = playerClass()
            for _, entry in ipairs((cls and data.classQuests and data.classQuests[cls]) or {}) do
                if entry.min <= curLv then
                    checkedCondition(rows, "Lv." .. entry.min .. " · " .. localized(entry.ko, entry.en), anyQuestCompleted(entry.quests))
                end
            end
        end
    elseif key == "worldbuffs" then
        local supplies = goal.supplies or {}
        local timers = supplies.timers or readWorldBuffTimers()
        local nowTs = (type(time) == "function" and num(call(time))) or num(call(GetServerTime)) or 0
        for _, def in ipairs(data.worldBuffs or {}) do
            local entry = timers[def.code]
            if type(entry) == "table" and num(entry.droppedAt) then
                local droppedAt = num(entry.droppedAt) or nowTs
                local cd = num(entry.cooldown) or def.cd or 0
                local nextAt = num(entry.nextAt) or (cd > 0 and (droppedAt + cd) or 0)
                local ready = cd == 0 or nextAt <= nowTs
                local layerNum = num(entry.layer)
                local layerTag = (layerNum and layerNum > 0) and (" · " .. format("WORLDBUFFS_LAYER", layerNum)) or ""
                local hint = ready and L("PROF_READY_NOW") or format("PROF_COOLDOWN_LEFT", formatTimeRemaining(nextAt - nowTs))
                checkedCondition(rows, worldBuffLabel(def), ready, hint .. layerTag)
            else
                checkedCondition(rows, worldBuffLabel(def), false, L("WORLDBUFFS_UNSEEN"))
            end
        end
        local wvActive = winterVeilState()
        checkedCondition(rows, L("WORLDBUFFS_EVENT_WINTER"), wvActive == true)
        local dmf = darkmoonEvent()
        checkedCondition(rows, L("WORLDBUFFS_EVENT_DMF"), dmf and dmf.active == true)
    elseif key == "professions" then
        local supplies = goal.supplies or {}
        local entries = supplies.entries or {}
        local hasAnyLearned = (supplies.learned or 0) > 0
        for _, item in ipairs(entries) do
            if not hasAnyLearned or item.known then
                local hint
                if not item.known then
                    hint = L("PROF_NOT_LEARNED")
                elseif item.remaining <= 0 then
                    hint = L("PROF_READY_NOW")
                else
                    hint = format("PROF_COOLDOWN_LEFT", formatTimeRemaining(item.remaining))
                end
                checkedCondition(rows, localized(item.def.ko, item.def.en), item.known and item.remaining <= 0, hint)
            end
        end
        local favorGoals = data.favorFactions and data.favorFactions[faction()]
        local favorReady = favorGoals and inLog(favorGoals[4]) == true
        checkedCondition(rows, L("PROF_WRITS_CHECK"), favorReady, L("PROF_WRITS_HINT"))
    elseif key == "tier1" then
        local _, grp = tier1GroupForClass(playerClass())
        checkedCondition(rows, localized(grp.ko, grp.en), playerLevel >= 60, localized(data.tier1.npc.ko, data.tier1.npc.en))
        checkedCondition(rows, L("TIER1_SEEDPOD_CHECK"), seedPodUnlocked(), L("TIER1_SEEDPOD_HINT"))
        if data.tier1.crafted then
            checkedItem(rows, data.tier1.crafted.essenceItemID, 3, localized(data.tier1.crafted.costsKo, data.tier1.crafted.costsEn), nil, true)
        end
        for _, trophy in ipairs(data.tier1.trophies) do
            checkedCondition(rows, localized(trophy.ko, trophy.en), false)
        end
    elseif key == "hyjal" then
        checkedCondition(rows, L("TIER1_SEEDPOD_CHECK"), seedPodUnlocked(), L("TIER1_SEEDPOD_HINT"))
        for _, step in ipairs(data.hyjal.steps or {}) do
            checkedCondition(rows, localized(step.ko, step.en), done(step.id))
        end
    elseif key == "pvp" then
        local repRows = goal.supplies and goal.supplies.repRows or {}
        for _, entry in ipairs(repRows) do
            local bg, facInfo = entry.bg, entry.info
            local standing = num(facInfo.currentStanding)
            local floorVal = num(facInfo.currentReactionThreshold)
            local capVal = num(facInfo.nextReactionThreshold)
            local reaction = num(facInfo.reaction)
            if standing and floorVal and capVal and capVal > floorVal then
                rows[#rows + 1] = {
                    title = localized(bg.ko, bg.en),
                    hint = (reaction and _G["FACTION_STANDING_LABEL" .. reaction] or text(facInfo.name) or "") .. " · Lv." .. bg.min .. "+",
                    count = math.max(0, standing - floorVal),
                    required = capVal - floorVal,
                    ready = reaction ~= nil and reaction >= 8,
                }
            else
                checkedCondition(rows, localized(bg.ko, bg.en), playerLevel >= bg.min, repLabel(facInfo))
            end
        end
    elseif key == "specials" then
        for _, item in ipairs(data.specials or {}) do
            local info = specialEntryInfo(item)
            checkedCondition(rows, localized(item.ko, item.en), info.isDone, localized(item.hintKo, item.hintEn))
        end
    elseif key == "classquests" then
        local cls = playerClass() or "WARRIOR"
        for _, entry in ipairs(filteredClassQuests(cls)) do
            checkedCondition(rows, "Lv." .. entry.min .. " · " .. localized(entry.ko, entry.en), anyQuestCompleted(entry.quests))
        end
    elseif key == "raids" and playerLevel >= 60 then
        local byOpen = collectRaidLockouts()
        for _, r in ipairs(data.openRaids or {}) do
            local lock = byOpen[r.key]
            local hint
            if lock then
                local parts = {}
                if lock.total and lock.total > 0 and lock.killed then
                    parts[#parts + 1] = format("RAID_BOSSES_SHORT", lock.killed, lock.total)
                end
                local resetTxt = formatResetShort(lock.reset)
                if resetTxt ~= "" then parts[#parts + 1] = resetTxt end
                hint = #parts > 0 and table.concat(parts, " · ") or nil
            else
                hint = L("RAID_AVAILABLE_HINT")
            end
            checkedCondition(rows, localized(r.ko, r.en) .. " (" .. r.players .. ")", lock == nil, hint)
        end
    elseif key == "winterveil" then
        local side = faction() or "Horde"
        local treatsQuest = side == "Alliance" and 6962 or 7025
        if not done(treatsQuest) then
            for _, item in ipairs(data.winterveil.treats) do
                checkedItem(rows, item[1], item[2], nil, nil, true)
            end
        end
    elseif key == "onyxia" then
        local held = itemCount(16309)
        local bankHint = held == 0 and itemCount(16309, true) > 0 and L("ONYXIA_BANK") or nil
        checkedItem(rows, 16309, 1, bankHint, held)
    elseif key == "argent" and playerLevel >= 50 then
        local equipped, owned = false, false
        for _, item in ipairs(data.argent.trinkets) do
            equipped = equipped or call(IsEquippedItem, item) == true
            owned = owned or itemCount(item, true) > 0
        end
        local hint = not equipped and L(owned and "ARGENT_EQUIP" or "ARGENT_REPLACE") or nil
        checkedCondition(rows, L("CHECK_ARGENT_TRINKET"), equipped, hint)
        for _, item in ipairs(data.argent.stones) do checkedItem(rows, item[1], item[2], nil, nil, true) end
        note = L("CHECK_ARGENT_ONE_BUNDLE")
    elseif key == "darkmoon" then
        local event = darkmoonEvent()
        checkedCondition(rows, L("CHECK_FAIRE"), event and event.active == true, goal.lines[1])
        local choices = eligibleDarkmoonTurnIns()
        if not preparing then
            local best = bestDarkmoonTurnIn(choices)
            choices = best and {best} or {}
        end
        for _, option in ipairs(choices) do
            checkedItem(rows, option.item, option.needed,
                format("CHECK_FAIRE_VENDOR", option.vendor, option.tickets), option.count)
        end
        if #choices > 0 then note = L(preparing and "CHECK_FAIRE_ONE_BUNDLE" or "CHECK_FAIRE_MORE") end
    elseif key == "favor" and goal.supplies then
        local supplies = goal.supplies
        for _, crate in ipairs(supplies.filled) do
            checkedItem(rows, crate.id, 1, goal.lines[2], crate.count)
        end
        if #supplies.filled == 0 and supplies.pending then
            local crate = supplies.pending
            checkedCondition(rows, itemName(crate[1]), true, L("CHECK_FAVOR_CRATE"))
            for _, option in ipairs(crate[7]) do checkedItem(rows, option[1], option[2], nil) end
            note = L("CHECK_FAVOR_ONE_BUNDLE")
        end
    elseif id and goal.state == "ACTIVE" then
        for _, objective in ipairs(objectives(id)) do
            local name = text(objective.text)
            if name then
                local count, required = num(objective.numFulfilled), num(objective.numRequired)
                local ready = objective.finished == true or (count and required and count >= required)
                checkedCondition(rows, name, ready == true)
            end
        end
    end
    if record and (key == "onyxia" or key == "chain") and goal.state ~= "DONE" and goal.state ~= "TURN_IN" then
        for _, material in ipairs(type(record.obj) == "table" and record.obj or {}) do
            if material[1] == "item" and num(material[2]) and num(material[3]) then
                checkedItem(rows, material[2], material[3], nil)
            end
        end
    end
    return rows, note
end

function P.NextStep(goal)
    if not goal.quest or (goal.state ~= "TURN_IN" and goal.state ~= "ACTIVE") then return end
    local id = followingStep(goal)
    if not id or id == goal.quest or done(id) then return end
    local step = {id=id, state="PENDING"}
    if goal.key == "blackmaw" then step.row = findBlackmawRow(id) end
    local unlock = data.dungeonKeys[goal.key]
    if unlock then step.note = unlock.steps[2].note end
    local name, detail = P.StepDetails(step)
    if unlock and not activityPoint(goal, step) then detail = L(unlock.place) .. "\n" .. detail end
    return { step = step, name = name, detail = detail }
end

function P.RewardPreview(goal)
    local unlock = data.dungeonKeys[goal.key]
    if unlock then
        return {item = unlock.reward, name = itemName(unlock.reward), use = L(unlock.usage)}
    end
    if goal.key == "onyxia" then
        return {item = 16309, name = L("ONYXIA_AMULET"), use = L("ONYXIA_ENTRY_STEP")}
    end
    if goal.key == "barrow" then
        return {item = data.barrow.brooch, name = itemName(data.barrow.brooch), use = L("BARROW_STEP_3")}
    end
end

local function watchQuest(id, focus)
    if not id or not inLog(id) or call(InCombatLockdown) then return false end
    if not call(C_QuestLog.GetQuestWatchType, id) and not call(C_QuestLog.AddQuestWatch, id)
        and not call(C_QuestLog.GetQuestWatchType, id) then return false end
    if focus and C_SuperTrack then call(C_SuperTrack.SetSuperTrackedQuestID, id) end
    return true
end

function P.Proceed(goal)
    if goal.key == "chain" and goal.target then
        local preferences = characterPreferences()
        if preferences then preferences.chain = goal.target end
    end
    if watchQuest(goal.quest, true) then return L("NOW_TRACKED") end
    if goal.key == "chain" and goal.target then return L("CHAIN_FOLLOW_ENABLED") end
end

local function continueTrackedChain(accepted)
    local target = P.FollowedChain()
    if not target then return end
    local _, id, state = P.Chain(target)
    if (not accepted or accepted == id) and (state == "ACTIVE" or state == "TURN_IN") then
        watchQuest(id, false)
    end
end

local function pinCoords(coords, label)
    if call(InCombatLockdown) then return false, L("LOCATION_COMBAT") end
    if type(coords) ~= "table" or not coords[1] or not coords[2] or not coords[3] then
        return false, L("LOCATION_UNKNOWN")
    end
    if not (C_Map and UiMapPoint and type(C_Map.SetUserWaypoint) == "function") then
        return false, L("LOCATION_UNKNOWN")
    end
    local allowed = not C_Map.CanSetUserWaypointOnMap or call(C_Map.CanSetUserWaypointOnMap, coords[1])
    local point = allowed and call(UiMapPoint.CreateFromCoordinates, coords[1], coords[2], coords[3])
    if not point or not pcall(C_Map.SetUserWaypoint, point) then return false, L("LOCATION_UNKNOWN") end
    call(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint, true)
    call(ns.SetWaypointArrowLabel, label)
    if WorldMapFrame and type(WorldMapFrame.SetMapID) == "function" then
        pcall(WorldMapFrame.SetMapID, WorldMapFrame, coords[1])
        if type(WorldMapFrame.Show) == "function" then pcall(WorldMapFrame.Show, WorldMapFrame) end
    end
    return true, L("LOCATION_MARKED")
end

local function hasGroupFinder()
    local gf = rawget(_G, "BayzUI_GroupFinderAPI")
    return type(gf) == "table" and (type(gf.OpenForDungeon) == "function" or type(gf.OpenForQuest) == "function")
end

local function openGroupFinderDungeon(gfKey, name)
    local gf = rawget(_G, "BayzUI_GroupFinderAPI")
    if type(gf) ~= "table" or type(gf.OpenForDungeon) ~= "function" then
        return false, localized("BayzUI - Group Finder 애드온이 필요합니다.", "Requires BayzUI - Group Finder.")
    end
    local ok, opened = pcall(gf.OpenForDungeon, gfKey, name)
    if ok and opened ~= false then
        return true, localized("파티 찾기를 열었습니다.", "Opened Group Finder.")
    end
    return false, localized("파티 찾기를 열 수 없습니다.", "Could not open Group Finder.")
end

local function openGroupFinderQuest(questID, title)
    local gf = rawget(_G, "BayzUI_GroupFinderAPI")
    if type(gf) ~= "table" or type(gf.OpenForQuest) ~= "function" then
        return false, localized("BayzUI - Group Finder 애드온이 필요합니다.", "Requires BayzUI - Group Finder.")
    end
    local ok, opened = pcall(gf.OpenForQuest, questID, title)
    if ok and opened ~= false then
        return true, localized("파티 찾기를 열었습니다.", "Opened Group Finder.")
    end
    return false, localized("파티 찾기를 열 수 없습니다.", "Could not open Group Finder.")
end

local function hasDungeonGuide()
    local dg = rawget(_G, "BayzUI_DungeonGuide")
    if type(dg) == "table" and type(dg.ToggleMap) == "function" then return true end
    return type(SlashCmdList) == "table" and type(SlashCmdList.BAYZUIDUNGEONGUIDE) == "function"
end

local function openDungeonGuide()
    local dg = rawget(_G, "BayzUI_DungeonGuide")
    if type(dg) == "table" and type(dg.ToggleMap) == "function" then
        if pcall(dg.ToggleMap) then return true, localized("던전 지도를 열었습니다.", "Opened Dungeon Guide.") end
    end
    if type(SlashCmdList) == "table" and type(SlashCmdList.BAYZUIDUNGEONGUIDE) == "function" then
        if pcall(SlashCmdList.BAYZUIDUNGEONGUIDE, "") then return true, localized("던전 지도를 열었습니다.", "Opened Dungeon Guide.") end
    end
    return false, localized("BayzUI - Dungeon Guide 애드온이 필요합니다.", "Requires BayzUI - Dungeon Guide.")
end

local function hasBagsCart()
    if P.NoAuctions() then return false end
    local bags = rawget(_G, "BayzUI_BagsAPI")
    return type(bags) == "table" and type(bags.AddToAuctionCart) == "function"
end

local function missingCartItems(goal)
    if not goal then return {} end
    local items = {}
    local src = L(goal.label)
    local function pushIfMissing(id, needed, includeBank)
        local have = itemCount(id, includeBank == true)
        if have < needed then
            items[#items + 1] = { itemID = id, count = needed - have, name = itemName(id), source = src }
        end
    end
    if goal.key == "barrow" and goal.state ~= "DONE" then
        for _, mat in ipairs(data.barrow.materials or {}) do
            if mat[1] ~= 277153 then pushIfMissing(mat[1], mat[2], true) end
        end
    elseif goal.key == "darkmoon" then
        local best = bestDarkmoonTurnIn(eligibleDarkmoonTurnIns())
        if best and best.count < best.needed then
            items[#items + 1] = { itemID = best.item, count = best.needed - best.count, name = itemName(best.item), source = src }
        end
    elseif goal.key == "favor" and goal.supplies and goal.supplies.pending then
        local crate = goal.supplies.pending
        for _, option in ipairs(crate[7] or {}) do
            pushIfMissing(option[1], option[2], true)
        end
    elseif goal.key == "winterveil" then
        local side = faction() or "Horde"
        if not done(side == "Alliance" and 6962 or 7025) then
            for _, row in ipairs(data.winterveil.treats or {}) do
                pushIfMissing(row[1], row[2], true)
            end
        end
    end
    return items
end

local function shortStanding(info)
    if not info then return localized("미확인", "Unknown") end
    local reaction = num(info.reaction)
    local label = reaction and _G["FACTION_STANDING_LABEL" .. reaction] or text(info.name) or localized("미확인", "Unknown")
    return label
end

local function kpi(label, value, tone)
    return { label = label, value = tostring(value), tone = tone or "BLUE" }
end

local function mkRow(title, sub, badge, badgeTone, ready, itemID, actionLabel, onAction, actionTone, actionTip)
    return {
        title = title,
        sub = sub,
        badge = badge,
        badgeTone = badgeTone,
        ready = ready,
        itemID = itemID,
        actionLabel = actionLabel,
        onAction = onAction,
        actionTone = actionTone,
        actionTip = actionTip,
    }
end

local function mkSection(title, tone, rows, note)
    return { kind = "rows", title = title, tone = tone or "BLUE", note = note, rows = rows or {} }
end

local function stateTone(st)
    if st == "DONE" or st == "TURN_IN" then return "GREEN" end
    if st == "ACTIVE" or st == "READY" then return "GOLD" end
    if st == "ACCEPT" then return "BLUE" end
    if st == "LOG_FULL" then return "RED" end
    return "MUTED"
end

local function defaultGroupFinderForGoal(goal)
    if not goal then return nil, nil end
    if goal.key == "onyxia" then return "onyxia", localized("오닉시아의 둥지", "Onyxia's Lair") end
    if goal.key == "hyjal" then return "hyjal-summit", localized("하이잘 정상", "Hyjal Summit") end
    if goal.key == "barrow" then return "barrow-deeps", localized("지하 심굴", "Barrow Deeps") end
    if goal.key == "blackmaw" then return "blackmaw", localized("검은아귀 요새", "Blackmaw Hold") end
    if goal.key == "seal" then return "lbrs", localized("검은바위 첨탑 하층", "Lower Blackrock Spire") end
    if goal.key == "shadowforge" then return "brd", localized("검은바위 나락", "Blackrock Depths") end
    if goal.key == "weekly" and goal.quest == 96075 then return "brd", localized("검은바위 나락", "Blackrock Depths") end
    if goal.key == "weekly" and goal.quest == 96076 then return "dmaul", localized("혈투의 전장", "Dire Maul") end
    if goal.key == "weekly" and goal.quest == 96087 then return "strat", localized("스트라솔름", "Stratholme") end
    if goal.key == "weekly" and goal.quest == 96088 then return "st", localized("가라앉은 사원", "Sunken Temple") end
    if goal.key == "raids" then return "hyjal-summit", localized("하이잘 정상", "Hyjal Summit") end
    if goal.key == "undermine" then return "brd", localized("검은바위 나락", "Blackrock Depths") end
    if goal.key == "tier05" then return "stratud", localized("스트라솔름 후문", "Stratholme - Service Entrance") end
    return nil, nil
end

function P.DetailKPIs(goal)
    if not goal then return {} end
    local key, prog, sup = goal.key, goal.progress, goal.supplies or {}
    local lv = level()
    if key == "undermine" then
        local count = prog and prog.count
        local cap = (prog and prog.total) or data.undermine.cap
        local dailyDone = sup.dailyDone or 0
        local dailyTotal = sup.dailyTotal or #(data.undermine.dailyBosses or {})
        local boxes = count and math.floor(count / (data.undermine.crateCost or 5)) or 0
        return {
            kpi(localized("보유 주화", "Reals"), count and (count .. " / " .. cap) or localized("미확인", "Unknown"),
                count and (count >= cap and "RED" or (count >= 50 and "GOLD" or "BLUE")) or "MUTED"),
            kpi(localized("오늘 처치", "Cleared Today"), dailyDone .. " / " .. dailyTotal, dailyDone > 0 and "GREEN" or "MUTED"),
            kpi(localized("보급품 상자", "Supply Crates"), count and (boxes .. localized("개", "")) or "-", boxes > 0 and "GOLD" or "MUTED"),
        }
    elseif key == "raids" then
        local saved = prog and prog.count or 0
        local total = prog and prog.total or #(data.openRaids or {})
        local open = math.max(0, total - saved)
        local resetTxt = goal.reset and goal.reset.remaining or localized("목요일 08:00", "Weekly")
        return {
            kpi(localized("입장 가능", "Open Raids"), open .. " / " .. total, open > 0 and "GREEN" or "MUTED"),
            kpi(localized("귀속 완료", "Saved"), saved .. " / " .. total, saved > 0 and "GOLD" or "MUTED"),
            kpi(localized("초기화", "Reset"), resetTxt, "BLUE"),
        }
    elseif key == "weekly" then
        local statusTxt = goal.state == "DONE" and localized("완료", "Done")
            or (prog and (prog.count .. " / " .. prog.total) or P.StatusLabel(goal.state))
        return {
            kpi(localized("주간 진행", "Weekly"), statusTxt, stateTone(goal.state)),
            kpi(localized("초기화", "Reset"), (goal.reset and goal.reset.remaining) or localized("매주 목요일", "Weekly"), "BLUE"),
            kpi(localized("보상", "Reward"), localized("언더마인 가방", "Satchel"), "GOLD"),
        }
    elseif key == "pvp" then
        local rp = sup.rankProgress
        local rankTxt = rp and (localized("계급 ", "Rank ") .. rp.rank .. (rp.threshold > 0 and (" (" .. math.floor(rp.pct * 100 + 0.5) .. "%)") or ""))
            or localized("미확인", "Unranked")
        local honor = currency(1792) or 0
        local ses = num(call(GetPVPSessionStats)) or 0
        local life = num(call(GetPVPLifetimeStats)) or 0
        return {
            kpi(localized("명예 계급", "Honor Rank"), rankTxt, "GOLD"),
            kpi(localized("명예 점수", "Honor"), tostring(honor), honor > 0 and "BLUE" or "MUTED"),
            kpi(localized("명예 승수", "HKs"), ses .. " / " .. life, ses > 0 and "GREEN" or "MUTED"),
        }
    elseif key == "tier05" then
        local ash = itemCount(data.tier05.ashItemID, true)
        return {
            kpi(localized("단계", "Stage"), (prog and (prog.count .. " / " .. prog.total)) or "-", stateTone(goal.state)),
            kpi(localized("아샤렐의 재", "Ash of Asharell"), ash .. localized("개", ""), ash > 0 and "GREEN" or "MUTED"),
            kpi(localized("요구 레벨", "Level"), "Lv.60", lv >= 60 and "GREEN" or "MUTED"),
        }
    elseif key == "tier1" then
        local _, grp = tier1GroupForClass(playerClass())
        local grpShort = grp and (localized(grp.ko, grp.en):match("^(.-)%s*토큰") or localized(grp.ko, grp.en):match("^(.-)%s*Token") or localized(grp.ko, grp.en)) or "-"
        local essence = sup.essenceCount or itemCount((data.tier1.crafted and data.tier1.crafted.essenceItemID) or 274030, true)
        local seed = sup.seedPodDone == true or seedPodUnlocked()
        return {
            kpi(localized("토큰 계열", "Token Group"), grpShort, "GOLD"),
            kpi(localized("자연의 정수", "Nature Essence"), essence .. localized("개", ""), essence >= 3 and "GREEN" or "BLUE"),
            kpi(localized("씨앗 꼬투리", "Seed Pod"), seed and localized("2부위 해금", "2 Slots") or localized("1부위 제한", "1 Slot"), seed and "GREEN" or "MUTED"),
        }
    elseif key == "barrow" then
        local hasBrooch = itemCount(data.barrow.brooch, true) > 0
        local watchers = findNamedFaction({ "감시자", "the watchers" })
        return {
            kpi(localized("진행", "Stage"), (prog and (prog.count .. " / " .. prog.total)) or "-", stateTone(goal.state)),
            kpi(localized("감시관 브로치", "Brooch"), hasBrooch and localized("보유", "Owned") or localized("미보유", "Missing"), hasBrooch and "GREEN" or "MUTED"),
            kpi(localized("감시자 평판", "Watchers"), shortStanding(watchers), watchers and "BLUE" or "MUTED"),
        }
    elseif key == "hyjal" then
        local hyjalRep = findNamedFaction({ "하이잘의 수호자", "guardians of hyjal" })
        local seed = seedPodUnlocked()
        return {
            kpi(localized("진행", "Stage"), (prog and (prog.count .. " / " .. prog.total)) or "-", stateTone(goal.state)),
            kpi(localized("하이잘 평판", "Guardians"), shortStanding(hyjalRep), hyjalRep and "BLUE" or "MUTED"),
            kpi(localized("씨앗 꼬투리", "Seed Pod"), seed and localized("완료", "Done") or localized("미완료", "Open"), seed and "GREEN" or "MUTED"),
        }
    elseif key == "onyxia" then
        local bag = itemCount(16309) > 0
        local bank = itemCount(16309, true) > 0
        local amulet = bag and localized("가방 보유", "In Bags") or (bank and localized("은행 보관", "In Bank") or localized("미보유", "Missing"))
        return {
            kpi(localized("진행", "Stage"), (prog and (prog.count .. " / " .. prog.total)) or "-", stateTone(goal.state)),
            kpi(localized("비룡불꽃 아뮬렛", "Amulet"), amulet, bag and "GREEN" or (bank and "GOLD" or "MUTED")),
            kpi(localized("요구 레벨", "Level"), "Lv.60", lv >= 60 and "GREEN" or "MUTED"),
        }
    elseif key == "blackmaw" then
        return {
            kpi(localized("진행", "Stage"), (prog and (prog.count .. " / " .. prog.total)) or "-", stateTone(goal.state)),
            kpi(localized("권장 레벨", "Level"), "Lv.47+", lv >= 47 and "GREEN" or "MUTED"),
            kpi(localized("연계 보상", "Reward"), localized("뿌리 터널", "Root Tunnels"), "BLUE"),
        }
    elseif key == "professions" then
        local learned = sup.learned or 0
        local ready = sup.ready or 0
        local favor = currency(3402)
        return {
            kpi(localized("제작 쿨기", "Cooldowns"), learned > 0 and (ready .. " / " .. learned) or localized("미습득", "None"), ready > 0 and "GREEN" or "MUTED"),
            kpi(localized("상인의 호의", "Favor"), favor and tostring(favor) or "-", favor and favor > 0 and "GOLD" or "MUTED"),
            kpi(localized("상태", "Status"), P.StatusLabel(goal.state), stateTone(goal.state)),
        }
    elseif key == "favor" then
        local goals = data.favorFactions and data.favorFactions[faction()]
        local amt = currency(3402)
        local filledCount = sup.filled and #sup.filled or 0
        return {
            kpi(localized("상인의 호의", "Favor"), amt and tostring(amt) or "-", amt and amt > 0 and "GOLD" or "BLUE"),
            kpi(localized("진영 평판", "Standing"), goals and shortStanding(rep(goals[1])) or "-", "BLUE"),
            kpi(localized("봉인 상자", "Sealed Crates"), filledCount .. localized("개", ""), filledCount > 0 and "GREEN" or "MUTED"),
        }
    elseif key == "darkmoon" then
        local event = darkmoonEvent()
        local tickets = currency(515)
        return {
            kpi(localized("축제 상태", "Faire"), event and (event.active and localized("진행 중", "Open") or localized("개최 예정", "Soon")) or localized("달력 확인", "Check"),
                event and event.active and "GREEN" or "MUTED"),
            kpi(localized("경품권", "Tickets"), tickets and tostring(tickets) or "-", tickets and tickets > 0 and "GOLD" or "MUTED"),
            kpi(localized("평판", "Standing"), shortStanding(rep(909)), "BLUE"),
        }
    elseif key == "worldbuffs" then
        local live = sup.liveCount or 0
        local evs = sup.events and #sup.events or 0
        return {
            kpi(localized("라이브 타이머", "Live Timers"), live .. localized("개", ""), live > 0 and "GREEN" or "MUTED"),
            kpi(localized("활성 이벤트", "Events"), evs .. localized("개", ""), evs > 0 and "GOLD" or "MUTED"),
            kpi(localized("적용 범위", "Scope"), localized("필드·5인 전용", "World/5-man"), "RED"),
        }
    elseif key == "specials" then
        local bag = itemCount(211527, true) > 0 or done(79976)
        local bookDone = false
        for _, it in ipairs(data.specials or {}) do
            if it.key == "library_books" then bookDone = specialEntryInfo(it).isDone; break end
        end
        return {
            kpi(localized("완료", "Completed"), (prog and (prog.count .. " / " .. prog.total)) or "-", stateTone(goal.state)),
            kpi(localized("아늑한 침낭", "Sleeping Bag"), bag and localized("완료", "Done") or localized("미완료", "Open"), bag and "GREEN" or "MUTED"),
            kpi(localized("직업 고서", "Class Book"), bookDone and localized("완료", "Done") or localized("진행 가능", "Open"), bookDone and "GREEN" or "BLUE"),
        }
    elseif key == "classquests" then
        return {
            kpi(localized("완료", "Completed"), (prog and (prog.count .. " / " .. prog.total)) or "-", stateTone(goal.state)),
            kpi(localized("현재 레벨", "Level"), "Lv." .. (lv > 0 and lv or 1), "BLUE"),
            kpi(localized("상태", "Status"), P.StatusLabel(goal.state), stateTone(goal.state)),
        }
    elseif key == "leveling" then
        local displayLv = lv > 0 and lv or 1
        local nextMount = displayLv < 40 and ("Lv.40 (-" .. (40 - displayLv) .. ")") or (displayLv < 60 and ("Lv.60 (-" .. (60 - displayLv) .. ")") or localized("완료", "Done"))
        local pending = sup.pendingClass and #sup.pendingClass or 0
        return {
            kpi(localized("레벨", "Level"), "Lv." .. displayLv .. " / 60", displayLv >= 60 and "GREEN" or "GOLD"),
            kpi(localized("다음 탈것", "Mount Goal"), nextMount, displayLv >= 40 and "GREEN" or "BLUE"),
            kpi(localized("직업 퀘스트", "Class Quests"), pending .. localized("개 대기", " open"), pending > 0 and "GOLD" or "MUTED"),
        }
    elseif key == "winterveil" then
        local active, giftsOpen = winterVeilState()
        local giftDone = sup.giftDone == true
        return {
            kpi(localized("퀘스트", "Quests"), (prog and (prog.count .. " / " .. prog.total)) or "-", stateTone(goal.state)),
            kpi(localized("축제", "Festival"), active and localized("진행 중", "Open") or localized("예정", "Upcoming"), active and "GREEN" or "MUTED"),
            kpi(localized("트리 선물", "Tree Gifts"), giftsOpen and (giftDone and localized("수령 완료", "Opened") or localized("오픈!", "Open!")) or "12/25",
                giftsOpen and not giftDone and "GOLD" or "MUTED"),
        }
    elseif key == "seal" or key == "shadowforge" then
        local def = data.dungeonKeys[key]
        local carried = itemCount(def.reward) > 0 or call(IsEquippedItem, def.reward) == true
        local bank = itemCount(def.reward, true) > 0
        return {
            kpi(localized("단계", "Stage"), (prog and (prog.count .. " / " .. prog.total)) or (carried and localized("완료", "Done") or "-"), stateTone(goal.state)),
            kpi(localized("열쇠 상태", "Key"), carried and localized("보유", "Carried") or (bank and localized("은행", "In Bank") or localized("미보유", "Missing")),
                carried and "GREEN" or (bank and "GOLD" or "MUTED")),
            kpi(localized("요구 레벨", "Level"), "Lv." .. def.minimum .. "+", lv >= def.minimum and "GREEN" or "MUTED"),
        }
    elseif key == "argent" then
        local equipped, owned = false, false
        for _, id in ipairs(data.argent.trinkets) do
            equipped = equipped or call(IsEquippedItem, id) == true
            owned = owned or itemCount(id, true) > 0
        end
        return {
            kpi(localized("은빛 여명회", "Argent Dawn"), shortStanding(rep(data.argent.faction)), "BLUE"),
            kpi(localized("장신구", "Trinket"), equipped and localized("장착 중", "Equipped") or (owned and localized("보유", "Owned") or localized("미보유", "Missing")),
                equipped and "GREEN" or (owned and "GOLD" or "MUTED")),
            kpi(localized("요구 레벨", "Level"), "Lv.50+", lv >= 50 and "GREEN" or "MUTED"),
        }
    elseif key == "gear" then
        local bagUp = sup.bagUpgrade == true
        local roles = P.GearRoles()
        return {
            kpi(localized("추천 상태", "Status"), bagUp and localized("가방 보유", "In Bags") or P.StatusLabel(goal.state), bagUp and "GREEN" or stateTone(goal.state)),
            kpi(localized("역할군", "Roles"), #roles > 0 and (#roles .. localized("개", "")) or "-", #roles > 0 and "BLUE" or "MUTED"),
        }
    end
    return {
        kpi(localized("상태", "Status"), P.StatusLabel(goal.state), stateTone(goal.state)),
        kpi(localized("연계 목표", "Target"), goal.target and ("#" .. tostring(goal.target)) or localized("선택 대기", "Pick one"), "BLUE"),
    }
end

function P.QuickActions(goal)
    if not goal then return {} end
    local actions, key = {}, goal.key
    local function push(id, label, tone, run, kind)
        if #actions >= 5 then return end
        actions[#actions + 1] = { id = id, label = label, tone = tone or "BLUE", kind = kind, run = run }
    end
    -- 전투 중에는 애드온이 게임 창을 열 수 없다. 막히는 대신 이유를 알려 준다.
    local function outOfCombat(run)
        return function()
            if call(InCombatLockdown) then
                return false, ERR_NOT_IN_COMBAT or localized("전투 중에는 할 수 없습니다.", "You can't do that while in combat.")
            end
            return run()
        end
    end

    if key == "undermine" then
        push("crate", localized("보급품 상자", "Supply Crate"), "GOLD", function()
            return false, nil
        end, "crate_popup")
    end

    if P.CanShowLocation(goal) then
        push("map", localized("지도 핀", "Map Pin"), "BLUE", function()
            local msg, ok = P.ShowLocation(goal)
            return ok == true, msg
        end)
    end

    if goal.quest and (goal.state == "ACTIVE" or goal.state == "TURN_IN") then
        push("track", localized("퀘스트 추적", "Track Quest"), "GREEN", function()
            local msg = P.Proceed(goal)
            return false, msg or L("NOW_TRACKED")
        end)
    end

    local partyKeys = {
        weekly = true, raids = true, undermine = true, barrow = true, hyjal = true,
        onyxia = true, blackmaw = true, tier05 = true, seal = true, shadowforge = true,
    }
    if partyKeys[key] and hasGroupFinder() then
        local gfKey, gfName = defaultGroupFinderForGoal(goal)
        if gfKey then
            push("party", localized("파티 찾기", "Group Finder"), "BLUE", function()
                local ok, msg = openGroupFinderDungeon(gfKey, gfName)
                return ok, msg
            end)
        elseif goal.quest then
            push("party", localized("파티 찾기", "Group Finder"), "BLUE", function()
                local ok, msg = openGroupFinderQuest(goal.quest, questTitle(goal.quest))
                return ok, msg
            end)
        end
    end

    if (key == "barrow" or key == "darkmoon" or key == "favor" or key == "winterveil") and hasBagsCart() then
        local missing = missingCartItems(goal)
        if #missing > 0 then
            push("cart", localized("부족 재료 담기", "Add Missing"), "GOLD", function()
                local ok, added = pcall(_G.BayzUI_BagsAPI.AddToAuctionCart, missing)
                if ok and num(added) and num(added) > 0 then
                    return false, localized(num(added) .. "종 재료를 경매 장바구니에 담았습니다.", "Added " .. num(added) .. " item(s) to cart.")
                end
                return false, localized("장바구니에 담을 항목이 없습니다.", "No items added to cart.")
            end)
        end
    end

    if (key == "professions" or key == "favor" or key == "darkmoon" or key == "undermine" or key == "tier1")
        and P.HasProfessionsAddon() then
        push("professions", localized("화폐·제작", "Professions"), "GOLD", function()
            if P.OpenProfessions() then return false, L("PROF_OPENED") end
            return false, L("PROF_ADDON_HINT")
        end)
    end

    if (key == "gear" or key == "tier05" or key == "tier1" or key == "undermine" or key == "pvp")
        and gearProvider() then
        push("gear", localized("장비 추천", "Best Gear"), "GOLD", function()
            local ok = P.OpenGearAdvisor()
            return ok, ok and localized("장비 추천 창을 열었습니다.", "Opened Gear Advisor.") or nil
        end)
    end

    if (key == "undermine" or key == "raids" or key == "barrow" or key == "hyjal" or key == "onyxia"
        or key == "blackmaw" or key == "seal" or key == "shadowforge") and hasDungeonGuide() then
        push("dungeonguide", localized("던전 지도", "Dungeon Map"), "MUTED", function()
            local ok, msg = openDungeonGuide()
            return ok, msg
        end)
    end

    if key == "pvp" and not P.OnHardcoreRealm() then
        push("pvp_frame", localized("전장 창", "PvP Frame"), "BLUE", outOfCombat(function()
            if type(TogglePVPFrame) == "function" then
                pcall(TogglePVPFrame); return false, nil
            elseif type(ToggleCharacter) == "function" then
                pcall(ToggleCharacter, "HonorFrame"); return false, nil
            end
            return false, localized("전장 창을 열 수 없습니다.", "Could not open PvP Frame.")
        end))
    end

    if key == "favor" or key == "argent" or key == "raids" or key == "tier1" or key == "barrow" or key == "hyjal" then
        push("rep_frame", localized("평판 창", "Reputation"), "MUTED", outOfCombat(function()
            if type(ToggleCharacter) == "function" then
                pcall(ToggleCharacter, "ReputationFrame"); return false, nil
            end
            return false, localized("평판 창을 열 수 없습니다.", "Could not open Reputation.")
        end))
    end

    if key == "darkmoon" or key == "winterveil" or key == "worldbuffs" then
        push("calendar", localized("달력", "Calendar"), "MUTED", outOfCombat(function()
            if C_Calendar and type(C_Calendar.OpenCalendar) == "function" then
                pcall(C_Calendar.OpenCalendar); return false, nil
            elseif type(ToggleCalendar) == "function" then
                pcall(ToggleCalendar); return false, nil
            end
            return false, localized("달력을 열 수 없습니다.", "Could not open Calendar.")
        end))
    end

    if #actions == 0 and (key == "chain" or key == "classquests" or key == "specials") then
        push("quest_log", localized("퀘스트 창", "Quest Log"), "MUTED", outOfCombat(function()
            if type(ToggleQuestLog) == "function" then
                pcall(ToggleQuestLog); return false, nil
            end
            return false, nil
        end))
    end

    return actions
end

local function makePinAction(coords, label)
    if not coords then return nil, nil end
    return localized("지도", "Map"), function()
        local ok, msg = pinCoords(coords, label)
        return ok, msg
    end
end

local function makeQuestPinAction(qid, label, fallbackCoords, turnIn, actionText)
    local pt = qid and questPoint(qid, turnIn) or nil
    if not pt and qid and turnIn then pt = questPoint(qid, false) end
    local coords = pt and { pt.mapID, pt.x, pt.y } or fallbackCoords
    if type(coords) ~= "table" or not coords[1] or not coords[2] or not coords[3] then
        return nil, nil, nil
    end
    local pinLabel = (pt and pt.label) or label
    local tip = localized("클릭: 퀘스트 위치 지도 핀 & 화살표 안내", "Click: Pin quest location on map & show arrow")
    if pt and pt.label and pt.label ~= "" then
        tip = pt.label .. "\n" .. tip
    end
    return actionText or localized("지도", "Map"), function()
        local ok, msg = pinCoords(coords, pinLabel)
        return ok, msg
    end, tip
end

local function questActionTone(st)
    if st == "TURN_IN" then return "green" end
    if st == "ACTIVE" then return "gold" end
    return "blue"
end

local function makeGFAction(gfKey, name)
    if not gfKey or not hasGroupFinder() then return nil, nil end
    return localized("파티", "LFG"), function()
        local ok, msg = openGroupFinderDungeon(gfKey, name)
        return ok, msg
    end
end

function P.DetailSections(goal, currentMode)
    if not goal then return {} end
    local mode = currentMode or "PROCEED"
    local key, sup = goal.key, goal.supplies or {}
    local side = faction() or "Alliance"
    local out = {}

    if key == "undermine" then
        if mode == "PROCEED" then
            local cleared, dailyDone, dailyTotal = P.UndermineDailyCleared()
            local dgs = P.UndermineDungeonProgress()
            out[#out + 1] = {
                kind = "undermine_dungeons",
                title = localized("던전별 우두머리 체크 (중간+막넴)", "Dungeon Boss Checklist (Mid + Final)"),
                tone = "GOLD",
                totalDone = dailyDone,
                totalBosses = dailyTotal,
                dungeons = dgs,
                cleared = cleared,
            }
            local count = goal.progress and goal.progress.count
            local cap = (goal.progress and goal.progress.total) or data.undermine.cap
            local mapLbl, mapFn = makePinAction(data.undermine.vendorMap, L("WEEKLY_LOCATION"))
            local sumRows = {
                mkRow(localized("손상된 언더마인 주화", "Tarnished Undermine Reals"),
                    count and format("REAL_WALLET", count, cap) or L("REAL_UNKNOWN"),
                    count and (count >= cap and localized("상한!", "CAP") or (count >= 50 and localized("교환 가능", "Spend") or localized("수집 중", "Farm"))) or nil,
                    count and (count >= cap and "RED" or (count >= 50 and "GOLD" or "BLUE")) or "MUTED",
                    count and count >= 50 or false, data.undermine.itemID),
                mkRow(localized("픽스 시직스 · 무법항 교환처", "Pix Xizzix · Booty Bay Vendor"),
                    localized("가시덤불 골짜기 28.5, 75.8 · Lv.60 장비 & 보급품 상자", "Stranglethorn Vale 28.5, 75.8 · Lv.60 gear & crate"),
                    nil, "BLUE", nil, nil, mapLbl, mapFn),
                mkRow(localized("무법항 주간 퀘스트 연동", "Booty Bay Weekly Synergy"),
                    localized("주간 퀘스트 처치 대상과 동선 병행 (언더마인 가방 골드 보상)", "Combine with weekly dungeon kills (gold from Satchel)"),
                    localized("주간", "Weekly"), "GOLD"),
            }
            out[#out + 1] = mkSection(localized("요약 및 교환처", "Summary & Vendor"), "BLUE", sumRows)
        elseif mode == "PREPARE" then
            local rows = {
                mkRow("1. " .. localized("50+ 던전 선택", "Pick a Lv.50+ Dungeon"), L("REAL_STEP_DUNGEON"), nil, "BLUE"),
                mkRow("2. " .. localized("중간+막넴 처치", "Clear Mid & Final Bosses"),
                    localized("ENCOUNTER_END / BOSS_KILL 자동 체크 · 수동 토글 지원", "Auto-tracks boss kills; click rows to toggle"), nil, "GREEN"),
                mkRow("3. " .. localized("보급품·장비 교환", "Redeem with Pix Xizzix"), L("REAL_LEVEL"), nil, "GOLD"),
            }
            out[#out + 1] = mkSection(localized("수집 및 교환 순서", "Collection Route"), "BLUE", rows, L("UNDERMINE_CRATE_HINT"))
        else
            local count = goal.progress and goal.progress.count
            local priceRows = {}
            for _, row in ipairs(data.undermine.prices or {}) do
                local name = (row[3] and localized(row[3], row[4])) or L(row[1])
                local price = row[2]
                local afford = count and count >= price
                local badge = count and (afford and localized("구매 가능", "Afford") or (localized("-", "-") .. (price - count))) or (price .. localized("개", ""))
                priceRows[#priceRows + 1] = mkRow(name, price .. localized(" 주화", " Reals"), badge, afford and "GREEN" or "MUTED", afford)
            end
            out[#out + 1] = mkSection(localized("픽스 시직스 교환 시세", "Pix Xizzix Prices"), "GOLD", priceRows)
            local dropRows = {}
            for _, drop in ipairs(data.undermine.crateDrops or {}) do
                dropRows[#dropRows + 1] = mkRow(localized(drop.ko, drop.en), nil, localized("상자", "Crate"), "BLUE", nil, data.undermine.crateItemID)
            end
            out[#out + 1] = mkSection(localized("손상된 언더마인 보급품 상자 (5개)", "Supply Crate Contents (5 Reals)"), "BLUE", dropRows)
        end
        return out
    end

    if key == "raids" then
        if mode == "PROCEED" then
            local byOpen = collectRaidLockouts()
            local raidRows = {}
            for _, r in ipairs(data.openRaids or {}) do
                local rName = localized(r.ko, r.en) .. " (" .. r.players .. localized("인", "p") .. ")"
                local lock = byOpen[r.key]
                local badge, bTone, sub
                if lock then
                    local killed, total = lock.killed or 0, lock.total or 0
                    local timer = (lock.reset and lock.reset > 0) and formatResetShort(lock.reset) or ""
                    badge = localized("귀속", "Saved") .. (total > 0 and (" " .. killed .. "/" .. total) or "")
                    bTone = "MUTED"
                    sub = (timer ~= "" and (timer .. " · ") or "") .. localized(r.entryKo or "", r.entryEn or "")
                else
                    badge = localized("미귀속", "Open")
                    bTone = "GREEN"
                    sub = localized(r.entryKo or "", r.entryEn or "")
                end
                local aLbl, aFn = makeGFAction(r.gfKey, localized(r.ko, r.en))
                if not aLbl then aLbl, aFn = makePinAction(r.map, localized(r.ko, r.en)) end
                raidRows[#raidRows + 1] = mkRow(rName, sub, badge, bTone, lock == nil, nil, aLbl, aFn)
            end
            out[#out + 1] = mkSection(localized("개방 공격대 귀속 현황", "Open Raid Lockouts"), "GOLD", raidRows)
            local watchers = findNamedFaction({ "감시자", "the watchers" })
            local hyjalRep = findNamedFaction({ "하이잘의 수호자", "guardians of hyjal" })
            local infoRows = {
                mkRow(localized("오닉시아의 둥지 (40인)", "Onyxia's Lair (40p)"),
                    localized("비룡불꽃 아뮬렛 필수 (가방 지참)", "Requires Drakefire Amulet in bags"),
                    itemCount(16309) > 0 and localized("입장 가능", "Ready") or localized("연계 필요", "Attune"),
                    itemCount(16309) > 0 and "GREEN" or "GOLD"),
                mkRow(localized("하이잘 정상 (20인)", "Hyjal Summit (20p)"),
                    localized("하이잘의 수호자 · ", "Guardians of Hyjal · ") .. shortStanding(hyjalRep),
                    localized("입장 퀘 없음", "No Key"), "GREEN"),
                mkRow(localized("지하 심굴 (10인)", "Barrow Deeps (10p)"),
                    localized("감시자 · ", "The Watchers · ") .. shortStanding(watchers),
                    localized("브로치 문 해금", "Brooch Door"), "BLUE"),
            }
            out[#out + 1] = mkSection(localized("핵심 입장 조건 요약", "Entry Summary"), "BLUE", infoRows)
        elseif mode == "PREPARE" then
            local rows = {
                mkRow(localized("오닉시아 · 비룡불꽃 아뮬렛", "Onyxia · Drakefire Amulet"), localized("연계 완료 후 가방에 소지 (상층 문은 승천의 인장)", "Keep amulet in bags; UBRS needs Seal of Ascension"), nil, "GOLD"),
                mkRow(localized("지하 심굴 · 감시관의 브로치", "Barrow Deeps · Brooch of the Wardens"), localized("파티 내 1인 보유 시 동쪽 문 개방 (파편 5개 시작)", "One party member opens the east prison door"), nil, "BLUE"),
                mkRow(localized("하이잘 정상 · 야생왕 연계", "Hyjal Summit · Wild King Chain"), localized("입장 퀘 없음 · 반달라 처치 후 3개 날개 개방", "No attunement; kill Bandalar to unlock 3 wings"), nil, "GREEN"),
                mkRow(localized("초기화 일정", "Reset Schedule"), L("RAID_RESET_REGION"), goal.reset and goal.reset.remaining or nil, "MUTED"),
            }
            out[#out + 1] = mkSection(localized("공격대 준비 요약", "Raid Preparation"), "BLUE", rows)
        else
            out[#out + 1] = mkSection(localized("공격대 핵심 보상", "Raid Rewards"), "GOLD", {
                mkRow(localized("티어 1 정화 토큰", "Tier 1 Cleansing Tokens"), localized("오닉시아(투구) · 하이잘 정상 · 지하 심굴 드랍", "Drops in Onyxia, Hyjal Summit & Barrow Deeps"), nil, "GOLD"),
                mkRow(localized("22칸 큰 장신구 가방", "22-slot Big Bauble Bag"), localized("하이잘 정상 야생왕 연계 최종 보상", "Final reward from Hyjal Summit chain"), nil, "GREEN"),
                mkRow(localized("감시자 · 하이잘 평판 보상", "Watchers & Guardians Rep"), localized("우호 달성 시 씨앗 꼬투리(장인 티어 2부위) 해금", "Honored unlocks Rousing Seed Pod (2nd crafted piece)"), nil, "BLUE"),
            })
        end
        return out
    end

    if key == "tier1" then
        local _, grp = tier1GroupForClass(playerClass())
        local hyjalRep = sup.hyjalRep or findNamedFaction({ "하이잘의 수호자", "guardians of hyjal" })
        local seed = sup.seedPodDone == true or seedPodUnlocked()
        local crafted = data.tier1.crafted
        local essenceID = (crafted and crafted.essenceItemID) or 274030
        local essenceCount = sup.essenceCount or itemCount(essenceID, true)
        if mode == "PROCEED" then
            local lorenLbl, lorenFn = makePinAction(data.tier1.npc.map, localized(data.tier1.npc.ko, data.tier1.npc.en))
            local coreRows = {
                mkRow(localized(grp.ko, grp.en), localized(data.tier1.npc.ko, data.tier1.npc.en), localized("내 직업", "Class"), "GOLD", true, nil, lorenLbl, lorenFn),
                mkRow(localized("하이잘의 수호자 평판", "Guardians of Hyjal Rep"), shortStanding(hyjalRep),
                    seed and localized("씨앗 꼬투리 완료", "Seed Pod Done") or localized("우호↑ 목표", "Honored Goal"),
                    seed and "GREEN" or "BLUE", seed),
            }
            out[#out + 1] = mkSection(localized("토큰 계열 및 평판", "Token Group & Standing"), "GOLD", coreRows)
            if crafted then
                local vLbl, vFn = makePinAction(crafted.vendor.map, localized(crafted.vendor.ko, crafted.vendor.en))
                local craftRows = {
                    mkRow(localized("유연한 자연의 정수", "Malleable Nature Essence"),
                        localized(crafted.costsKo, crafted.costsEn),
                        essenceCount .. localized("개 보유", " owned"), essenceCount >= 3 and "GREEN" or "BLUE", essenceCount >= 3, essenceID),
                    mkRow(localized(crafted.vendor.ko, crafted.vendor.en),
                        localized(crafted.limitKo, crafted.limitEn),
                        seed and localized("2부위 가능", "2 Slots") or localized("1부위 기본", "1 Slot"),
                        seed and "GREEN" or "GOLD", seed, nil, vLbl, vFn),
                }
                out[#out + 1] = mkSection(localized("제작 티어 1 (장인 등급)", "Crafted Tier 1 (Artisan's Tier)"), "GREEN", craftRows)
            end
            local srcRows = {}
            for _, src in ipairs(data.tier1.tokenSources or {}) do
                srcRows[#srcRows + 1] = mkRow(localized(src.ko, src.en), nil, localized("토큰", "Token"), "GOLD")
            end
            out[#out + 1] = mkSection(localized("공격대 토큰 드랍처", "Raid Token Sources"), "BLUE", srcRows)
        elseif mode == "PREPARE" then
            local rows = {}
            for _, trophy in ipairs(data.tier1.trophies or {}) do
                rows[#rows + 1] = mkRow(localized(trophy.ko, trophy.en), nil, localized("전리품", "Trophy"), "BLUE")
            end
            out[#out + 1] = mkSection(localized("5인 던전 정화 전리품", "5-Man Cleansing Trophies"), "BLUE", rows)
        else
            out[#out + 1] = mkSection(localized("티어 1 보상 구성", "Tier 1 Rewards"), "GOLD", {
                mkRow(localized("정화 티어 1 (6피스)", "Cleansed Tier 1 (6-piece)"), localized("하이잘 산 로렌 레이븐록 교환", "Loren Ravenlock · Mount Hyjal 68.6, 47.6"), nil, "GOLD"),
                mkRow(localized("제작 티어 1 (장인 등급)", "Crafted Tier 1 (Artisan's)"), localized("아이사라 나이트메도우 · 도안 6~8 / 부위 3~5 정수", "Aisarra Nightmeadow · 6-8 patterns / 3-5 slots"), nil, "GREEN"),
            })
        end
        return out
    end

    if key == "pvp" and P.OnHardcoreRealm() then
        out[#out + 1] = mkSection(L("PVP"), "MUTED", { mkRow(L("PVP_HARDCORE"), goal.lines and goal.lines[2]) })
        return out
    end

    if key == "pvp" then
        if mode == "PROCEED" then
            local rp = sup.rankProgress
            local honor = currency(1792) or 0
            local ses = num(call(GetPVPSessionStats)) or 0
            local life = num(call(GetPVPLifetimeStats)) or 0
            local hub = data.pvp.hubs[side] or data.pvp.hubs.Horde
            local hubLbl, hubFn = makePinAction({ hub[1], hub[2], hub[3] }, L(hub[4]))
            local wLbl, wFn = makePinAction(data.pvp.weeklyCatchUp.map, localized(data.pvp.weeklyCatchUp.ko, data.pvp.weeklyCatchUp.en))
            out[#out + 1] = mkSection(localized("명예 및 주간 따라잡기", "Honor & Catch-Up"), "GOLD", {
                mkRow(rp and (localized("명예 계급 ", "Honor Rank ") .. rp.rank) or localized("명예 계급", "Honor Rank"),
                    rp and (rp.earned .. " / " .. rp.threshold .. " (" .. math.floor(rp.pct * 100 + 0.5) .. "%)") or localized("명예 ", "Honor ") .. honor,
                    ses .. " / " .. life .. " HK", "GOLD"),
                mkRow(localized(data.pvp.weeklyCatchUp.ko, data.pvp.weeklyCatchUp.en),
                    localized("주간 명예 따라잡기 퀘스트", "Weekly Honor catch-up quest"), localized("가젯잔", "Gadgetzan"), "BLUE", nil, nil, wLbl, wFn),
                mkRow(L(hub[4]), localized("장비 교환 · 전투모병관", "PvP vendors & battlemasters"), nil, "BLUE", nil, nil, hubLbl, hubFn),
            })
            local bgRows = {}
            for _, bg in ipairs(data.pvp.battlegrounds or {}) do
                local facID = bg[side]
                local facInfo = facID and rep(facID) or nil
                if not facInfo and bg.art then
                    facInfo = findNamedFaction({ "테라모어 원정대", "검은창 약탈대", "어둠창 군도", "검은창 섬",
                        "theramore expeditionary", "darkspear raiders", "darkspear isles", "darkspear islands" })
                end
                local unlocked = level() == 0 or level() >= bg.min
                bgRows[#bgRows + 1] = mkRow(localized(bg.ko, bg.en) .. " (" .. (bg.players or "") .. ")",
                    "Lv." .. bg.min .. "+ · " .. repLabel(facInfo),
                    unlocked and localized("입장 가능", "Open") or ("Lv." .. bg.min),
                    unlocked and "GREEN" or "MUTED", unlocked)
            end
            out[#out + 1] = mkSection(localized("전장 평판", "Battleground Reputation"), "BLUE", bgRows)
            out[#out + 1] = mkSection(localized("프리미어 장비 & 유산", "Premier Gear & Legacy"), "MUTED", {
                mkRow(localized("프리미어 장비 업그레이드", "Premier Gear Upgrade"), localized(data.pvp.premier.ko, data.pvp.premier.en), "Lv.60", "GOLD"),
                mkRow(localized("PvP 유산 포인트", "PvP Legacy Points"), format("PVP_LEGACY", data.pvp.legacyPointsTotal or 12), nil, "BLUE"),
            })
        elseif mode == "PREPARE" then
            local rows = {}
            for _, bg in ipairs(data.pvp.battlegrounds or {}) do
                rows[#rows + 1] = mkRow(localized(bg.ko, bg.en), "Lv." .. bg.min .. "+ · " .. (bg.players or ""), nil, "BLUE")
            end
            out[#out + 1] = mkSection(localized("전장 개방 구간", "Battleground Brackets"), "BLUE", rows)
        else
            out[#out + 1] = mkSection(localized("PvP 보상 안내", "PvP Rewards"), "GOLD", {
                mkRow(localized("훈장 & 명예 점수", "Marks & Honor"), L("PVP_REWARD_MARKS"), nil, "GOLD"),
                mkRow(localized("프리미어 강화 장비", "Premier Gear"), localized(data.pvp.premier.ko, data.pvp.premier.en), nil, "GREEN"),
                mkRow(localized("유산 마일스톤", "Legacy Milestones"), format("PVP_LEGACY", data.pvp.legacyPointsTotal or 12), nil, "BLUE"),
            })
        end
        return out
    end

    if key == "worldbuffs" then
        if mode == "PROCEED" then
            local timers = sup.timers or readWorldBuffTimers()
            local nowTs = (type(time) == "function" and num(call(time))) or num(call(GetServerTime)) or 0
            local rows = {}
            for _, def in ipairs(data.worldBuffs or {}) do
                local entry = timers[def.code]
                local label = worldBuffLabel(def)
                if type(entry) == "table" and num(entry.droppedAt) then
                    local droppedAt = num(entry.droppedAt) or nowTs
                    local cd = num(entry.cooldown) or def.cd or 0
                    local nextAt = num(entry.nextAt) or (cd > 0 and (droppedAt + cd) or 0)
                    local ready = cd == 0 or nextAt <= nowTs
                    rows[#rows + 1] = mkRow(label,
                        ready and L("PROF_READY_NOW") or format("PROF_COOLDOWN_LEFT", formatTimeRemaining(nextAt - nowTs)),
                        ready and localized("대기 완료", "Ready") or localized("쿨다운", "CD"),
                        ready and "GREEN" or "GOLD", ready)
                else
                    rows[#rows + 1] = mkRow(label, L("WORLDBUFFS_UNSEEN"), localized("미감지", "Unseen"), "MUTED", false)
                end
            end
            for _, ev in ipairs(sup.events or {}) do
                rows[#rows + 1] = mkRow(ev.label, localized("진행 중인 서버 이벤트", "Active server event"), localized("진행 중", "Live"), "GREEN", true)
            end
            out[#out + 1] = mkSection(localized("라이브 월드 버프 (포에버 1.60.1)", "Live World Buffs (Forever 1.60.1)"), "GOLD", rows,
                localized(data.raidRuleKo, data.raidRuleEn))
        elseif mode == "PREPARE" then
            local rows = {
                mkRow(localized("공격대 제한 규칙", "Raid Rule"), localized(data.raidRuleKo, data.raidRuleEn), localized("필드·5인", "5-man"), "RED"),
            }
            for _, extra in ipairs(data.worldBuffExtras or {}) do
                rows[#rows + 1] = mkRow(localized(extra.ko, extra.en), nil, localized("추가 버프", "Extra"), "BLUE")
            end
            out[#out + 1] = mkSection(localized("추가 버프 & 유의사항", "Extras & Rules"), "BLUE", rows)
        else
            out[#out + 1] = mkSection(localized("버프 효과", "Buff Effects"), "GOLD", {
                mkRow(localized("용사냥꾼 재집결의 외침", "Rallying Cry of the Dragonslayer"), localized("치명타 +5% · 주문 치명 +10% · 전투력 +140", "+5% Crit, +10% Spell Crit, +140 AP"), "2h", "GOLD"),
                mkRow(localized("대족장의 축복 / 스톰윈드의 힘", "Warchief's Blessing / Might of Stormwind"), localized("생명력 +300 · 근접 가속 +15% · MP5 +10", "+300 HP, +15% Haste, +10 MP5"), "1h", "GREEN"),
                mkRow(localized("노래꽃 세레나데 / 세이지", "Songflower / Darkmoon Sayge"), localized("치명 +5%·올스탯 +15 / 피해·스탯 +10%", "+5% Crit/+15 Stats / +10% Damage"), nil, "BLUE"),
            })
        end
        return out
    end

    if key == "professions" then
        if mode == "PROCEED" then
            local rows = {}
            for _, item in ipairs(sup.entries or {}) do
                local badge, bTone, sub
                if not item.known then
                    badge, bTone, sub = localized("미습득", "Unlearned"), "MUTED", L("PROF_NOT_LEARNED")
                elseif item.remaining <= 0 then
                    badge, bTone, sub = localized("제작 가능", "Ready"), "GREEN", L("PROF_READY_NOW")
                else
                    badge, bTone, sub = formatTimeRemaining(item.remaining), "GOLD", format("PROF_COOLDOWN_LEFT", formatTimeRemaining(item.remaining))
                end
                rows[#rows + 1] = mkRow(localized(item.def.ko, item.def.en), sub, badge, bTone, item.known and item.remaining <= 0,
                    item.def.kind == "item" and item.def.id or nil)
            end
            local goals = data.favorFactions and data.favorFactions[side]
            local favorAmt = currency(3402)
            if goals then
                local fLbl, fFn = makePinAction(goals[5], localized(goals[2], goals[3]))
                rows[#rows + 1] = mkRow(localized("상인의 호의 · 장인 계약서", "Merchant's Favor · Writs"),
                    (favorAmt and (favorAmt .. " · ") or "") .. shortStanding(rep(goals[1])),
                    inLog(goals[4]) and localized("진행 중", "Active") or localized("확인", "Check"),
                    inLog(goals[4]) and "GREEN" or "BLUE", inLog(goals[4]), nil, fLbl, fFn)
            end
            out[#out + 1] = mkSection(localized("전문기술 재사용 대기시간", "Crafting Cooldowns"), "GOLD", rows)
        elseif mode == "PREPARE" then
            out[#out + 1] = mkSection(localized("준비 및 팁", "Preparation"), "BLUE", {
                mkRow(localized("주요 쿨기 주기", "Cooldown Timers"), localized("달빛 옷감 95h · 아케이나이트 47h · 불사→물 23h · 소금 정제기 71h", "Mooncloth 95h · Arcanite 47h · Undeath→Water 23h · Salt Shaker 71h"), nil, "BLUE"),
                mkRow(localized("장인 계약서 병행", "Combine with Writs"), L("PROF_WRITS_HINT"), nil, "GOLD"),
            })
        else
            out[#out + 1] = mkSection(localized("수익 및 보상", "Rewards"), "GOLD", {
                mkRow(localized("고가 제작 재료", "High-value Reagents"), L("PROF_REWARD_1"), nil, "GOLD"),
                mkRow(localized("평판 & 도안", "Reputation & Patterns"), L("PROF_REWARD_2"), nil, "GREEN"),
            })
        end
        return out
    end

    if key == "specials" then
        if mode == "PROCEED" then
            local rows = {}
            for _, item in ipairs(data.specials or {}) do
                local info = specialEntryInfo(item)
                local badge = info.isDone and L("DONE") or (info.inProgress and L("ACTIVE") or L("ACCEPT"))
                local bTone = info.isDone and "GREEN" or (info.inProgress and "GOLD" or "BLUE")
                local aLbl, aFn = makePinAction(info.map, localized(item.ko, item.en))
                rows[#rows + 1] = mkRow(localized(item.ko, item.en), localized(item.hintKo, item.hintEn), badge, bTone, info.isDone, item.item, aLbl, aFn)
            end
            out[#out + 1] = mkSection(localized("특수 보상 및 수집 요소", "Special Rewards & Collectibles"), "GOLD", rows)
        else
            local rows = {}
            for _, item in ipairs(data.specials or {}) do
                rows[#rows + 1] = mkRow(localized(item.ko, item.en), localized(item.hintKo, item.hintEn), nil, "BLUE", nil, item.item)
            end
            out[#out + 1] = mkSection(mode == "PREPARE" and localized("진행 힌트", "How to Start") or localized("보상 목록", "Rewards"), "BLUE", rows)
        end
        return out
    end

    if key == "classquests" then
        local cls = playerClass() or "WARRIOR"
        local rows = {}
        local lv = level()
        for _, entry in ipairs(filteredClassQuests(cls)) do
            local isDone = anyQuestCompleted(entry.quests)
            local inProg = anyQuestActive(entry.quests)
            local locked = lv > 0 and lv < entry.min
            local badge = isDone and L("DONE") or (inProg and L("ACTIVE") or (locked and ("Lv." .. entry.min) or L("READY")))
            local bTone = isDone and "GREEN" or (inProg and "GOLD" or (locked and "MUTED" or "BLUE"))
            local aLbl, aFn, aTip, aTone
            if not isDone and not locked and type(entry.quests) == "table" and entry.quests[1] then
                aLbl, aFn, aTip = makeQuestPinAction(entry.quests[1], localized(entry.ko, entry.en), nil, false, badge)
                aTone = inProg and "gold" or "blue"
            end
            rows[#rows + 1] = mkRow(localized(entry.ko, entry.en), "Lv." .. entry.min .. "+", aFn and nil or badge, bTone, isDone, nil, aLbl, aFn, aTone, aTip)
        end
        out[#out + 1] = mkSection(localized("직업 핵심 마일스톤", "Class Milestones"), "GOLD", rows)
        return out
    end

    if key == "tier05" then
        local stages, _, _, hubSide = evaluateTier05()
        local hub = data.tier05.hubs[hubSide] or data.tier05.hubs.Alliance
        local hLbl, hFn = makePinAction({ hub[1], hub[2], hub[3] }, localized(hub[4], hub[5]))
        if mode == "PROCEED" then
            local ashCount = itemCount(data.tier05.ashItemID, true)
            out[#out + 1] = mkSection(localized("진행 요약", "Summary"), "GOLD", {
                mkRow(itemName(data.tier05.ashItemID), localized("불타는 평원 집행자 아샤렐 드랍", "Executor Asharell, Burning Steppes"),
                    ashCount .. localized("개", ""), ashCount > 0 and "GREEN" or "MUTED", ashCount > 0, data.tier05.ashItemID),
                mkRow(localized(hub[4], hub[5]), localized(data.tier05.specialNote.ko, data.tier05.specialNote.en), nil, "BLUE", nil, nil, hLbl, hFn),
            })
            local sRows = {}
            for i, st in ipairs(stages) do
                local badge = st.done and L("DONE") or (goal.quest == st.id and P.StatusLabel(st.state) or L("PENDING"))
                local bTone = st.done and "GREEN" or (goal.quest == st.id and "GOLD" or "MUTED")
                local aLbl, aFn, aTip, aTone
                if not st.done and goal.quest == st.id then
                    aLbl, aFn, aTip = makeQuestPinAction(st.id, localized(st.ko, st.en), { hub[1], hub[2], hub[3] }, st.state == "TURN_IN", badge)
                    aTone = questActionTone(st.state)
                end
                sRows[#sRows + 1] = mkRow(i .. ". " .. localized(st.ko, st.en), nil, aFn and nil or badge, bTone, st.done, nil, aLbl, aFn, aTone, aTip)
            end
            out[#out + 1] = mkSection(localized("업그레이드 단계", "Upgrade Stages"), "BLUE", sRows)
        elseif mode == "PREPARE" then
            out[#out + 1] = mkSection(localized("티어 0.5 준비", "Preparation"), "BLUE", {
                mkRow(localized("추가 재료", "Forever Reagent"), localized(data.tier05.specialNote.ko, data.tier05.specialNote.en), nil, "GOLD"),
                mkRow(localized(hub[4], hub[5]), localized("시작 NPC 위치", "Starting NPC"), nil, "BLUE", nil, nil, hLbl, hFn),
            })
        else
            out[#out + 1] = mkSection(localized("티어 0.5 보상", "Rewards"), "GOLD", {
                mkRow(localized("다중 역할군 세트 선택 상자", "Multi-role Reward Boxes"), localized("특성에 맞는 세트 선택 가능", "Pick the set matching your spec"), nil, "GOLD"),
            })
        end
        return out
    end

    if key == "weekly" then
        local mapLbl, mapFn = makePinAction(data.undermine.vendorMap, L("WEEKLY_LOCATION"))
        if mode == "PROCEED" then
            local rows = {}
            local id = goal.quest
            if id and data.weekly[id] then
                local live = objectives(id)
                for idx, entry in ipairs(data.weekly[id][3]) do
                    local cur = live[idx] and num(live[idx].numFulfilled) or itemCount(entry[1])
                    local req = live[idx] and num(live[idx].numRequired) or 1
                    local ready = (goal.state == "DONE" or goal.state == "TURN_IN") or cur >= req
                    rows[#rows + 1] = mkRow(localized(entry[2], entry[3]), itemName(entry[1]), math.min(cur, req) .. "/" .. req, ready and "GREEN" or "BLUE", ready, entry[1])
                end
            else
                local wLbl, wFn, wTip
                if goal.state ~= "DONE" then
                    wLbl, wFn, wTip = makeQuestPinAction(nil, L("WEEKLY_LOCATION"), data.undermine.vendorMap, false, P.StatusLabel(goal.state))
                end
                rows[#rows + 1] = mkRow(goal.lines[1] or L("WEEKLY_CHECK"), L("WEEKLY_REWARD"), wFn and nil or P.StatusLabel(goal.state), stateTone(goal.state), nil, nil, wLbl, wFn, questActionTone(goal.state), wTip)
            end
            rows[#rows + 1] = mkRow(L("WEEKLY_LOCATION"), goal.reset and goal.reset.remaining or nil, nil, "BLUE", nil, nil, mapLbl, mapFn)
            out[#out + 1] = mkSection(localized("이번 주 무법항 주간", "Booty Bay Weekly"), "GOLD", rows)
            return out
        end
    end

    if key == "favor" then
        local goals = data.favorFactions and data.favorFactions[side]
        if goals and mode == "PROCEED" then
            local fLbl, fFn = makePinAction(goals[5], localized(goals[2], goals[3]))
            local amt = currency(3402)
            local rows = {
                mkRow(localized("상인의 호의", "Merchant's Favor"), repLabel(rep(goals[1])), amt and tostring(amt) or "-", "GOLD"),
                mkRow(localized(goals[2], goals[3]), localized("보급 상자 납품처", "Crate turn-in vendor"), nil, "BLUE", nil, nil, fLbl, fFn),
            }
            for _, crate in ipairs(sup.filled or {}) do
                rows[#rows + 1] = mkRow(itemName(crate.id), localized("납품 대기", "Ready to turn in"), "×" .. crate.count, "GREEN", true, crate.id)
            end
            if (not sup.filled or #sup.filled == 0) and sup.pending then
                rows[#rows + 1] = mkRow(itemName(sup.pending[1]), L("CHECK_FAVOR_CRATE"), localized("채우기", "Fill"), "GOLD", false, sup.pending[1])
            end
            out[#out + 1] = mkSection(localized("상인의 호의 현황", "Merchant's Favor"), "GOLD", rows)
            return out
        end
    end

    if key == "winterveil" and mode == "PROCEED" then
        local info = data.winterveil
        local hub = info.hubs[side] or info.hubs.Horde
        local hubCoords = { hub[1], hub[2], hub[3] }
        local hLbl, hFn = makePinAction(hubCoords, L(hub[4]))
        local rows = {}
        for _, q in ipairs(info.quests[side] or info.quests.Horde) do
            local qid, st = evalWinterQuest(q)
            local qTitle = localized(q.ko, q.en)
            local aLbl, aFn, aTip, aTone
            if st ~= "DONE" then
                aLbl, aFn, aTip = makeQuestPinAction(qid, qTitle, hubCoords, st == "TURN_IN", P.StatusLabel(st))
                aTone = questActionTone(st)
            end
            rows[#rows + 1] = mkRow(qTitle, "Lv." .. q.min .. "+", aFn and nil or P.StatusLabel(st), stateTone(st), st == "DONE", nil, aLbl, aFn, aTone, aTip)
        end
        rows[#rows + 1] = mkRow(L(hub[4]), sup.giftsOpen and (sup.giftDone and localized("트리 선물 수령 완료", "Gifts opened") or L("WINTERVEIL_GIFTS_OPEN")) or L("WINTERVEIL_GIFTS_SOON"),
            sup.giftDone and L("DONE") or nil, sup.giftsOpen and not sup.giftDone and "GOLD" or "BLUE", sup.giftDone, nil, hLbl, hFn)
        out[#out + 1] = mkSection(localized("겨울맞이 축제 진행", "Winter Veil Quests"), "GOLD", rows)
        return out
    end

    -- Generic structured fallback for all remaining activities & modes (no prose walls!)
    local srcLines
    if mode == "PREPARE" then
        srcLines = P.Prepare(goal, false)
    elseif mode == "REWARDS" then
        srcLines = P.Rewards(goal)
    else
        srcLines = goal.lines or {}
    end
    local rows = {}
    for _, line in ipairs(srcLines or {}) do
        if line and line ~= "" then
            local aLbl, aFn
            if #rows == 0 and mode == "PROCEED" then
                if key == "barrow" then aLbl, aFn = makePinAction(data.barrow.map, L("BARROW_GATE"))
                elseif key == "hyjal" then aLbl, aFn = makePinAction(data.hyjal.map, L("HYJAL_GATE"))
                elseif key == "onyxia" then aLbl, aFn = makePinAction({ 1445, .529, .776 }, localized("오닉시아의 둥지", "Onyxia's Lair"))
                elseif key == "argent" then
                    local camp = argentCamp()
                    aLbl, aFn = makePinAction({ camp[2], camp[3], camp[4] }, L(camp[5]))
                elseif key == "darkmoon" then
                    local pt = activityPoint(goal)
                    if pt then aLbl, aFn = makePinAction({ pt.mapID, pt.x, pt.y }, pt.label) end
                end
            end
            rows[#rows + 1] = mkRow(line, nil, nil, stateTone(goal.state), nil, nil, aLbl, aFn)
        end
    end
    local title = mode == "PREPARE" and L("GUIDE_PREPARE") or (mode == "REWARDS" and L("GUIDE_REWARDS") or L(goal.label))
    out[#out + 1] = mkSection(title, stateTone(goal.state), rows)
    return out
end

function P.GameEvent(event, id, arg2, arg3, arg4, arg5)
    if event == "GOSSIP_SHOW" or event == "QUEST_GREETING" then
        P.ObserveWeekly()
    elseif event == "BOSS_KILL" then
        P.MarkUndermineBossByName(arg2)
    elseif event == "ENCOUNTER_END" then
        if arg5 == 1 or arg5 == true then
            P.MarkUndermineBossByName(arg2)
        end
    elseif event == "QUEST_TURNED_IN" or event == "QUEST_ACCEPTED" then
        if event == "QUEST_TURNED_IN" then P.MarkWeeklyTurnIn(num(id)) end
        if P.FollowedChain() then
            local accepted = event == "QUEST_ACCEPTED" and num(id)
            if C_Timer and C_Timer.After then
                C_Timer.After(.2, function() continueTrackedChain(accepted) end)
            else
                continueTrackedChain(accepted)
            end
        end
    elseif event == "UPDATE_INSTANCE_INFO" then
        raidInfoLoaded = true
    elseif event == "CALENDAR_UPDATE_EVENT_LIST" then
        calendarCache = nil
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED"
        or event == "PLAYER_LEVEL_UP" or event == "PLAYER_TALENT_UPDATE" then
        P.InvalidateGearCache()
    end
end

if type(CreateFrame) == "function" then
    local weeklyGreetingFrame = CreateFrame("Frame")
    pcall(weeklyGreetingFrame.RegisterEvent, weeklyGreetingFrame, "QUEST_GREETING")
    weeklyGreetingFrame:SetScript("OnEvent", function()
        P.ObserveWeekly()
    end)
end
