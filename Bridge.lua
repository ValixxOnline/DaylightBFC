-- Daylight's chat box copies a line inside AddMessage. Better Forever Chat rewrites
-- that same line afterwards with TransformMessages, which does not fire AddMessage
-- again, so the box keeps the unformatted copy. Filtered lines are removed the
-- same way, after the box has already kept them. Reading the game window once
-- the rewrite has settled is what puts the formatted line, or the removal, into
-- the box.

local _, ns = ...

local ADDON_BFC = "BetterForeverChat"
local TAIL = 40
local HOLD_TRIES = 8
local HOLD_WAIT = 0.25
local COLOR_STEP = 0.02
local SEEN_MAX = 500

local hooked = {}
local seen, seenOrder, seenCount = {}, {}, 0
local source, sourceOrder, sourceCount = {}, {}, 0
local batch, touched, held = {}, {}, {}
local scheduled, started, removed
local schedule

local function secret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) or false
end

local function clear(t)
    for k in pairs(t) do t[k] = nil end
end

function ns.Running(name)
    if not (C_AddOns and C_AddOns.IsAddOnLoaded) then return false end
    local loading, isLoaded = C_AddOns.IsAddOnLoaded(name)
    if isLoaded == nil then return loading == true end
    return isLoaded == true
end

function ns.Box()
    local dui = _G.DaylightUI
    local mod = dui and dui.GetModule and dui:GetModule("Chat")
    local box = mod and mod.ns and mod.ns.Box
    if type(box) ~= "table" or type(box.Log) ~= "function" then return nil end
    return box
end

function ns.Passing()
    local m = ns.mod
    if not m or m.enabled == false then return false end
    if m.db and m.db.handoff == false then return false end
    if not ns.Running(ADDON_BFC) then return false end
    return ns.Box() ~= nil
end

function ns.Command(command)
    local fn = SlashCmdList and SlashCmdList.BETTERFOREVERCHAT
    if type(fn) == "function" then fn(command or "") end
end

local function lineId(args)
    if type(args) ~= "table" or secret(args) then return nil end
    if type(canaccesstable) == "function" and not canaccesstable(args) then return nil end
    local id = args[11]
    if secret(id) or type(id) ~= "number" then return nil end
    if id <= 0 or id ~= id or id == math.huge then return nil end
    return id
end

local function number(v)
    return type(v) == "number" and not secret(v) and v == v and v ~= math.huge and v ~= -math.huge
end

local function snap(text, r, g, b)
    return { text = text, r = r, g = g, b = b }
end

local function colorFar(base, r, g, b)
    if not (number(r) and number(g) and number(b) and number(base.r) and number(base.g) and number(base.b)) then
        return false
    end
    return math.abs(base.r - r) > COLOR_STEP or math.abs(base.g - g) > COLOR_STEP or math.abs(base.b - b) > COLOR_STEP
end

local function remember(id, text, r, g, b)
    if not seen[id] then
        seenCount = seenCount + 1
        seenOrder[#seenOrder + 1] = id
        if seenCount > SEEN_MAX then
            local drop = table.remove(seenOrder, 1)
            seen[drop] = nil
            seenCount = seenCount - 1
        end
    end
    seen[id] = snap(text, r, g, b)
end

local function message(frame, index)
    if type(frame.GetMessageInfo) ~= "function" then return nil end
    local ok, text, r, g, b, _, _, _, _, args = pcall(frame.GetMessageInfo, frame, index)
    if not ok then return nil end
    return text, r, g, b, args
end

local function usableFrame(frame)
    return type(frame) == "table" and frame ~= _G.ChatFrame2 and type(frame.GetNumMessages) == "function"
end

-- The formatted line as a game window holds it now.
-- The fourth result is true when a window could not be read, so a missing id
-- is not treated as a removal.
local function locate(id)
    local blocked = false
    for _, name in ipairs(CHAT_FRAMES or {}) do
        local frame = _G[name]
        if usableFrame(frame) then
            local n = frame:GetNumMessages()
            if secret(n) or type(n) ~= "number" then
                blocked = true
            else
                for i = n, 1, -1 do
                    local text, r, g, b, args = message(frame, i)
                    if secret(text) or secret(args) then
                        blocked = true
                    elseif lineId(args) == id then
                        return text, r, g, b, false
                    end
                end
            end
        end
    end
    return nil, nil, nil, nil, blocked
end

-- The original line, before Better Forever Chat rewrites it. Daylight's short
-- tag is read from this, because the rewritten "[1. Gen]" is not a channel
-- Daylight knows, and it would shorten that to "[1]".
local function rememberSource(id, text, event)
    if source[id] or secret(text) or type(text) ~= "string" then return end
    sourceCount = sourceCount + 1
    sourceOrder[#sourceOrder + 1] = id
    source[id] = { text = text, event = (type(event) == "string" and not secret(event)) and event or nil }
    if sourceCount > SEEN_MAX then
        local dropId = table.remove(sourceOrder, 1)
        source[dropId] = nil
        sourceCount = sourceCount - 1
    end
end

local function daylightShape(text, event)
    local dui = _G.DaylightUI
    local mod = dui and dui.GetModule and dui:GetModule("Chat")
    local Tags = mod and mod.ns and mod.ns.Tags
    if type(text) ~= "string" or not Tags or type(Tags.Shape) ~= "function" then return nil end
    local ok, shaped = pcall(Tags.Shape, text, event)
    if not ok or secret(shaped) or type(shaped) ~= "string" then return nil end
    return shaped
end

-- Bracket text of the first channel link. Colour codes may sit around it:
-- |h|cffffffff[1. General]|r|h
local function channelLabel(text)
    if type(text) ~= "string" or secret(text) then return nil end
    local player = string.find(text, "|Hplayer:", 1, true) or string.find(text, "|HBNplayer:", 1, true)
    local s = string.find(text, "|Hchannel:", 1, true)
    if not s or (player and s > player) then return nil end
    local openEnd = string.find(text, "|h", s + 2, true)
    local close = openEnd and string.find(text, "|h", openEnd + 2, true)
    if not openEnd or not close or (player and close > player) then return nil end
    local inner = string.sub(text, openEnd + 2, close - 1)
    local _, _, label = string.find(inner, "(%b[])")
    if not label or string.find(label, "|", 1, true) then return nil end
    return label
end

-- Icons, a level and leftover colour sit between a short tag and the speaker.
local function headerHead(text)
    local player = string.find(text, "|Hplayer:", 1, true) or string.find(text, "|HBNplayer:", 1, true)
    if not player then return nil end
    local head = string.sub(text, 1, player - 1)
    local prev
    repeat
        prev = head
        head = string.gsub(head, "|c%x%x%x%x%x%x%x%x%[%d+%]|r%s*$", "")
        head = string.gsub(head, "%[%d+%]%s*$", "")
        head = string.gsub(head, "|T.-|t%s*$", "")
        head = string.gsub(head, "|A.-|a%s*$", "")
        head = string.gsub(head, "|r%s*$", "")
        head = string.match(head, "^(.-)%s*$") or head
    until head == prev
    return head
end

-- [S], [Y], [W] and the other short tags Daylight put in front of the speaker.
-- A level is [60] and is not one of them.
local function speechAt(text)
    local head = headerHead(text)
    if not head then return nil end
    local tag = string.match(head, "(%b[])$")
    if not tag or string.find(tag, "|", 1, true) or string.match(tag, "^%[%d+%]$") or #tag > 10 then return nil end
    return tag, #head - #tag + 1
end

-- Puts Daylight's channel tag onto Better Forever Chat's line, and drops the
-- compact name ([1. Gen]) so it is not shown beside the tag.
local function keepDaylight(text, daylight)
    if type(text) ~= "string" or type(daylight) ~= "string" or secret(daylight) then return text end
    local label = channelLabel(daylight)
    if label then
        local player = string.find(text, "|Hplayer:", 1, true) or string.find(text, "|HBNplayer:", 1, true)
        local limit = player or (#text + 1)
        local s = string.find(text, "|Hchannel:", 1, true)
        local wrote = false
        if s and s < limit then
            local openEnd = string.find(text, "|h", s + 2, true)
            local close = openEnd and string.find(text, "|h", openEnd + 2, true)
            if openEnd and close and close < limit then
                local inner = string.sub(text, openEnd + 2, close - 1)
                local ls, le = string.find(inner, "%b[]")
                if ls and not string.find(string.sub(inner, ls, le), "|", 1, true) then
                    text = string.sub(text, 1, openEnd + 1 + ls - 1) .. label .. string.sub(text, openEnd + 1 + le + 1)
                    wrote = true
                    player = string.find(text, "|Hplayer:", 1, true) or string.find(text, "|HBNplayer:", 1, true)
                    limit = player or (#text + 1)
                end
            end
        end
        local head, tail = string.sub(text, 1, limit - 1), string.sub(text, limit)
        head = string.gsub(head, "%[%d+%.%s[^%]]+%]", function(found)
            if found == label then return found end
            if wrote then return "" end
            wrote = true
            return label
        end, 1)
        text = (string.gsub(head, "%s%s+", " ")) .. tail
    end
    local want = speechAt(daylight)
    local have, at = speechAt(text)
    if want and have and want ~= have and at then
        text = string.sub(text, 1, at - 1) .. want .. string.sub(text, at + #have)
    end
    return text
end

local function paint(id, text, r, g, b)
    local box = ns.Box()
    if not box then return nil end
    local log = box.Log()
    if type(log) ~= "table" then return nil end
    for i = #log, 1, -1 do
        local e = log[i]
        if type(e) == "table" and e.line == id then
            local hit = false
            if not secret(text) and type(text) == "string" then
                local src = source[id]
                local shaped = src and daylightShape(src.text, src.event)
                if shaped then
                    text = keepDaylight(text, shaped)
                elseif type(e[1]) == "string" and not secret(e[1]) then
                    text = keepDaylight(text, e[1])
                end
                if e[1] ~= text then
                    e[1] = text
                    hit = true
                end
            end
            if number(r) and number(g) and number(b) then
                if not number(e[2]) or math.abs(e[2] - r) > COLOR_STEP then e[2] = r; hit = true end
                if not number(e[3]) or math.abs(e[3] - g) > COLOR_STEP then e[3] = g; hit = true end
                if not number(e[4]) or math.abs(e[4] - b) > COLOR_STEP then e[4] = b; hit = true end
            end
            return hit
        end
    end
end

local function drop(id)
    local box = ns.Box()
    if not box then return false end
    local log = box.Log()
    if type(log) ~= "table" then return false end
    for i = #log, 1, -1 do
        local e = log[i]
        if type(e) == "table" and e.line == id then
            table.remove(log, i)
            return true
        end
    end
    return false
end

local function refill()
    local box = ns.Box()
    if not box or type(box.On) ~= "function" or not box.On() then return end
    if type(box.Panes) ~= "function" or type(box.Refill) ~= "function" then return end
    for _, pane in ipairs(box.Panes()) do
        if type(pane) == "table" and pane.frame then box.Refill(pane, true) end
    end
end

-- true: the log changed. "wait": the box has not copied the line yet.
local function consider(id, text, r, g, b)
    if secret(text) or type(text) ~= "string" then return false end
    local pending = held[id]
    local base = seen[id] or batch[id] or (pending and pending.base)
    if not base then
        remember(id, text, r, g, b)
        return false
    end
    if base.text == text and not colorFar(base, r, g, b) then
        remember(id, text, r, g, b)
        held[id] = nil
        return false
    end
    local hit = paint(id, text, r, g, b)
    if hit == nil then
        local n = pending and pending.n or 0
        if n < HOLD_TRIES then
            held[id] = { base = base, n = n + 1 }
            return "wait"
        end
        remember(id, text, r, g, b)
        held[id] = nil
        return false
    end
    remember(id, text, r, g, b)
    held[id] = nil
    return hit == true
end

-- A blocked or secret read is tried again a few times. An id that is simply
-- gone is removed only after Better Forever Chat deleted a line this pass.
local function retry(id)
    local pending = held[id]
    local n = pending and pending.n or 0
    if n >= HOLD_TRIES then
        held[id] = nil
        return false
    end
    local base = (pending and pending.base) or batch[id] or seen[id]
    held[id] = { base = base, n = n + 1 }
    return true
end

local function applyFound(id, text, r, g, b, blocked)
    if secret(text) or (blocked and type(text) ~= "string") then return false, retry(id) end
    if type(text) == "string" then
        local result = consider(id, text, r, g, b)
        return result == true, result == "wait"
    end
    if not removed then
        held[id] = nil
        return false, false
    end
    held[id] = nil
    return drop(id), false
end

local function flush()
    scheduled = false
    local pulling = removed
    removed = false
    if not ns.Passing() then
        clear(batch)
        clear(touched)
        clear(held)
        return
    end
    removed = pulling
    local changed, again = false, false
    local seenNow = {}
    for frame in pairs(touched) do
        if usableFrame(frame) then
            local n = frame:GetNumMessages()
            if type(n) == "number" then
                for i = n, math.max(1, n - TAIL), -1 do
                    local text, r, g, b, args = message(frame, i)
                    local id = lineId(args)
                    if id and not seenNow[id] then
                        seenNow[id] = true
                        local result = consider(id, text, r, g, b)
                        if result == true then changed = true
                        elseif result == "wait" then again = true end
                    end
                end
            end
        end
    end
    for id in pairs(batch) do
        if not seenNow[id] then
            local did, wait = applyFound(id, locate(id))
            if did then changed = true end
            if wait then again = true end
        end
    end
    local pendingIds = {}
    for id in pairs(held) do pendingIds[#pendingIds + 1] = id end
    for _, id in ipairs(pendingIds) do
        if not seenNow[id] and not batch[id] then
            local did, wait = applyFound(id, locate(id))
            if did then changed = true end
            if wait then again = true end
        end
    end
    clear(batch)
    clear(touched)
    removed = false
    if changed then refill() end
    if again then schedule(HOLD_WAIT) end
end

schedule = function(delay)
    if scheduled then return end
    scheduled = true
    if C_Timer and C_Timer.After then
        C_Timer.After(delay or 0, flush)
    else
        flush()
    end
end

local function watch(frame)
    touched[frame] = true
    schedule(0)
end

local function hookFrame(frame)
    if hooked[frame] or not usableFrame(frame) then return end
    if type(frame.AddMessage) ~= "function" or type(frame.GetMessageInfo) ~= "function" then return end
    if frame.IsForbidden and frame:IsForbidden() then return end
    hooked[frame] = true
    hooksecurefunc(frame, "AddMessage", function(self, text, r, g, b, _, _, _, event, args)
        if not ns.Passing() then return end
        local id = lineId(args)
        if not id or secret(text) or type(text) ~= "string" then return end
        batch[id] = snap(text, r, g, b)
        rememberSource(id, text, event)
        watch(self)
    end)
    if type(frame.TransformMessages) == "function" then
        hooksecurefunc(frame, "TransformMessages", function(self)
            if ns.Passing() then watch(self) end
        end)
    end
    if type(frame.RemoveMessagesByPredicate) == "function" then
        hooksecurefunc(frame, "RemoveMessagesByPredicate", function(self)
            if not ns.Passing() then return end
            removed = true
            watch(self)
        end)
    end
end

local function hookAll()
    for _, name in ipairs(CHAT_FRAMES or {}) do hookFrame(_G[name]) end
end

local function layoutRows()
    local widgets = _G.DaylightUI and _G.DaylightUI.Widgets
    local rows = widgets and widgets.IconRows and widgets.IconRows.chat
    if type(rows) ~= "table" then return false end
    local seated = false
    for _, row in ipairs(rows) do
        if type(row) == "table" and type(row.Add) == "function" and type(row.icons) == "table" then
            if not row.icons.bfc then
                pcall(row.Add, row, "bfc", {
                    icon = "ui-search.png",
                    tip = "Search chat",
                    desc = "Better Forever Chat's search, for this chat's saved lines.",
                    onClick = function() ns.Command("search") end,
                    wanted = function()
                        local ok, on = pcall(function()
                            local box = ns.Box()
                            return ns.Passing() and box and type(box.On) == "function" and box.On()
                        end)
                        return ok and on or false
                    end,
                }, true)
            end
            if type(row.Layout) == "function" then pcall(row.Layout, row) end
            seated = row.icons.bfc ~= nil
        end
    end
    return seated
end

function ns.Relayout()
    layoutRows()
end

function ns.Start()
    if started then
        hookAll()
        layoutRows()
        return
    end
    started = true
    hookAll()
    if type(hooksecurefunc) == "function" then
        if type(FCF_OpenNewWindow) == "function" then hooksecurefunc("FCF_OpenNewWindow", hookAll) end
        if type(FCF_OpenTemporaryWindow) == "function" then hooksecurefunc("FCF_OpenTemporaryWindow", hookAll) end
    end
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function()
        hookAll()
        layoutRows()
    end)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() hookAll(); layoutRows() end)
        C_Timer.After(1, layoutRows)
        C_Timer.After(3, layoutRows)
    end
end
