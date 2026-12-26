-- What's-new window shared by separately installed Valixx plugins.
-- Each plugin loads this file. The newest MINOR draws the window, so one
-- login never opens four copies. Raise NEWS when the pages change.
-- Saved in ValixxHubDB on the account.

local ADDON = ...
local MINOR = 4
local NEWS = 2

local lib = _G.ValixxNews
if type(lib) ~= "table" then
    lib = { minor = 0 }
    _G.ValixxNews = lib
end
lib.state = lib.state or {}

if (lib.minor or 0) >= MINOR then return end
lib.minor = MINOR

local S = lib.state
if S.frame then S.frame:Hide() end
S.frame, S.tabs, S.pages = nil, nil, nil
S.wired = nil

local WIDTH, HEIGHT = 920, 680
local RAIL, PAD = 188, 18
local LOGIN_DELAY = 2.4
local BRAND = {
    { 0x1e, 0x90, 0xff }, { 0x4a, 0x7f, 0xf2 }, { 0x76, 0x6e, 0xe0 }, { 0xa2, 0x5e, 0xc7 },
    { 0xc9, 0x55, 0x9f }, { 0xe6, 0x5a, 0x72 }, { 0xf6, 0x7a, 0x44 }, { 0xff, 0x9a, 0x1f },
}

local DE = GetLocale() == "deDE"
local function L(en, de)
    if DE and de then return de end
    return en
end

local PLUGINS = {
    {
        folder = "DaylightNames",
        title = "Names",
        image = "Interface\\AddOns\\DaylightNames\\Media\\news.png",
        imageW = 1321,
        imageH = 738,
        pageTitle = L("Names", "Names"),
        pageDesc = L("Short names, where you pick the style.", "Kurze Namen, dort wo du den Stil wählst."),
        pageText = L(
            "Abbreviated keeps the last word and turns the words before it into initials. 4, 10, and 15 keep that many characters. Each frame has its own Name style.",
            "Abbreviated behält das letzte Wort und macht aus den Wörtern davor Initialen. 4, 10 und 15 behalten so viele Zeichen. Jedes Fenster hat seinen eigenen Namensstil."),
        notes = {
            L("What's new opens after an update, with the changelog and a page for each installed plugin.", "Nach einem Update öffnet sich What's new, mit dem Changelog und einer Seite je installiertem Plugin."),
        },
    },
    {
        folder = "DaylightPolestar",
        title = "Polestar",
        image = "Interface\\AddOns\\DaylightPolestar\\Media\\news.png",
        imageW = 473,
        imageH = 1151,
        pageTitle = L("Polestar", "Polestar"),
        pageDesc = L("The guide on the quest tracker.", "Der Guide auf dem Quest-Tracker."),
        pageText = L(
            "A long guide title uses at most two lines in the tracker header. The rest is cut off with an ellipsis. Click the header to fold the guide.",
            "Ein langer Guide-Titel nutzt in der Kopfzeile höchstens zwei Zeilen. Der Rest endet mit Auslassungspunkten. Ein Klick auf die Kopfzeile klappt den Guide ein."),
        notes = {
            L("A long guide title uses at most two lines in the tracker header. The rest is cut off with an ellipsis.", "Ein langer Guide-Titel nutzt in der Kopfzeile höchstens zwei Zeilen. Der Rest endet mit Auslassungspunkten."),
            L("What's new opens after an update, with the changelog and a page for each installed plugin.", "Nach einem Update öffnet sich What's new, mit dem Changelog und einer Seite je installiertem Plugin."),
        },
    },
    {
        folder = "DaylightBFC",
        title = "BFC",
        image = "Interface\\AddOns\\DaylightBFC\\Media\\news.png",
        imageW = 750,
        imageH = 475,
        pageTitle = L("BFC", "BFC"),
        pageDesc = L("Better Forever Chat in the Daylight chat.", "Better Forever Chat im Daylight-Chat."),
        pageText = L(
            "Daylight keeps its channel tags. Better Forever Chat supplies the icons, names, colours, and copy links. Options, Search, and Catch up stay available while Better Forever Chat is loaded.",
            "Daylight behält seine Kanalkürzel. Icons, Namen, Farben und Kopierlinks kommen von Better Forever Chat. Optionen, Suche und Nachholen bleiben da, solange Better Forever Chat geladen ist."),
        notes = {
            L("What's new opens after an update, with the changelog and a page for each installed plugin.", "Nach einem Update öffnet sich What's new, mit dem Changelog und einer Seite je installiertem Plugin."),
        },
    },
    {
        folder = "DaylightQoL",
        title = "QoL",
        image = "Interface\\AddOns\\DaylightQoL\\Media\\news.png",
        imageW = 1680,
        imageH = 734,
        pageTitle = L("QoL", "QoL"),
        pageDesc = L("Width and height, and the power bar.", "Breite und Höhe, und die Ressourcenleiste."),
        pageText = L(
            "Each buff and aura row can take its own width and height. Hide power bar border removes the line between health and power. Shadow behind power bar keeps the frame shadow behind a power line.",
            "Jede Buff- und Aura-Zeile kann eigene Breite und Höhe haben. Hide power bar border nimmt die Linie zwischen Leben und Ressource weg. Shadow behind power bar lässt den Rahmenschatten hinter einer Ressourcenlinie."),
        notes = {
            L("Buff and aura sizes sit on the Buffs page. Frames holds the power bar border and the shadow behind it.", "Buff- und Aura-Größen liegen auf der Seite Buffs. Frames hält den Rand der Ressourcenleiste und den Schatten dahinter."),
            L("What's new opens after an update, with the changelog and a page for each installed plugin.", "Nach einem Update öffnet sich What's new, mit dem Changelog und einer Seite je installiertem Plugin."),
        },
    },
}

local function db()
    if type(ValixxHubDB) ~= "table" then ValixxHubDB = {} end
    return ValixxHubDB
end

local function api()
    local dui = _G.DaylightUI
    local API = dui and dui.API
    if type(API) ~= "table" or API.major ~= 1 then return nil end
    return API
end

local function paint(fs, key)
    local API = api()
    local colors = API and API.Colors and API.Colors()
    local rgb = colors and colors[key]
    if not rgb then
        fs:SetTextColor(0.86, 0.84, 0.78)
        return
    end
    fs:SetTextColor(rgb[1], rgb[2], rgb[3])
end

local function brandText(text)
    local chars = {}
    for ch in string.gmatch(text, "[%z\1-\127\194-\244][\128-\191]*") do
        chars[#chars + 1] = ch
    end
    local out = {}
    local last = #chars
    for i = 1, last do
        local t = last > 1 and (i - 1) / (last - 1) or 0
        local pos = t * (#BRAND - 1)
        local a = math.floor(pos) + 1
        local b = math.min(#BRAND, a + 1)
        local f = pos - (a - 1)
        local ca, cb = BRAND[a], BRAND[b]
        local r = ca[1] + (cb[1] - ca[1]) * f
        local g = ca[2] + (cb[2] - ca[2]) * f
        local bl = ca[3] + (cb[3] - ca[3]) * f
        out[#out + 1] = string.format("|cff%02x%02x%02x%s|r", math.floor(r + 0.5), math.floor(g + 0.5), math.floor(bl + 0.5), chars[i])
    end
    return table.concat(out)
end

local function exists(name)
    return C_AddOns and C_AddOns.DoesAddOnExist and C_AddOns.DoesAddOnExist(name) == true
end

local function enabled(name)
    if not exists(name) then return false end
    if not (C_AddOns and C_AddOns.GetAddOnEnableState) then return true end
    local state = C_AddOns.GetAddOnEnableState(name)
    local none = Enum and Enum.AddOnEnableState and Enum.AddOnEnableState.None or 0
    return state ~= none
end

local function versionOf(name)
    if not exists(name) or not (C_AddOns and C_AddOns.GetAddOnMetadata) then return nil end
    local version = C_AddOns.GetAddOnMetadata(name, "Version")
    if type(version) ~= "string" or version == "" then return nil end
    return version
end

local function changelogText()
    local lines = {
        L("These are the notes for the plugins installed now.", "Das sind die Hinweise zu den gerade installierten Plugins."),
        "",
    }
    local any = false
    for i = 1, #PLUGINS do
        local entry = PLUGINS[i]
        if enabled(entry.folder) then
            any = true
            local version = versionOf(entry.folder)
            lines[#lines + 1] = entry.title .. (version and ("  v" .. version) or "")
            for n = 1, #entry.notes do
                lines[#lines + 1] = "- " .. entry.notes[n]
            end
            lines[#lines + 1] = ""
        end
    end
    if not any then
        lines[#lines + 1] = L("No Valixx plugin is enabled.", "Kein Valixx-Plugin ist eingeschaltet.")
    end
    lines[#lines + 1] = L("/valixx news opens this again.", "/valixx news öffnet das wieder.")
    return table.concat(lines, "\n")
end

local function pages()
    local out = {
        {
            title = L("Changelog", "Changelog"),
            desc = L("What changed in the installed plugins.", "Was sich in den installierten Plugins geändert hat."),
            text = changelogText(),
        },
    }
    for i = 1, #PLUGINS do
        local entry = PLUGINS[i]
        if enabled(entry.folder) then
            out[#out + 1] = {
                title = entry.pageTitle,
                desc = entry.pageDesc,
                text = entry.pageText,
                image = entry.image,
                imageW = entry.imageW,
                imageH = entry.imageH,
            }
        end
    end
    return out
end

local function rememberEscape(name)
    if type(UISpecialFrames) ~= "table" then return end
    for i = 1, #UISpecialFrames do
        if UISpecialFrames[i] == name then return end
    end
    UISpecialFrames[#UISpecialFrames + 1] = name
end

local function markSeen()
    db().news = NEWS
end

local function due()
    return (tonumber(db().news) or 0) < NEWS
end

local function welcomeBusy()
    local welcome = _G.ValixxWelcome
    local frame = welcome and welcome.state and welcome.state.frame
    if frame and frame.IsShown and frame:IsShown() then return true end
    if (tonumber(db().welcome) or 0) < 1 then return true end
    return false
end

local function setupOpen()
    local API = api()
    return API and API.IsSetupShown and API.IsSetupShown() == true
end

local function showPage(index)
    local frame = S.frame
    local list = S.pages
    if not frame or not list or #list == 0 then return end
    if index < 1 then index = 1 end
    if index > #list then index = #list end
    S.index = index
    local page = list[index]
    frame.heading:SetText(page.title)
    frame.desc:SetText(page.desc or "")
    frame.body:SetText(page.text or "")
    paint(frame.heading, "TITLE")
    paint(frame.desc, "LABEL")
    paint(frame.body, "TEXT")

    local bodyH = frame.body:GetStringHeight() or 18
    frame.shot:ClearAllPoints()
    frame.shot:SetPoint("TOPLEFT", frame.body, "TOPLEFT", 0, -(bodyH + 14))
    if page.image and page.imageW and page.imageH then
        local maxW = frame.content:GetWidth() or (WIDTH - RAIL - PAD * 2)
        local maxH = 340
        local scale = math.min(maxW / page.imageW, maxH / page.imageH)
        frame.shot:SetTexture(page.image)
        frame.shot:SetSize(page.imageW * scale, page.imageH * scale)
        frame.shot:Show()
    else
        frame.shot:Hide()
    end

    for i = 1, #S.tabs do
        local tab = S.tabs[i]
        local on = i == index
        tab:SetShown(i <= #list)
        if i <= #list then
            tab.text:SetText(list[i].title)
            tab.Pick(on)
        end
    end
    frame.back:SetShown(index > 1)
    frame.next.text:SetText(index == #list and L("Close", "Schließen") or L("Next", "Weiter"))
    frame.next.FitWidth(100)
    frame.step:SetText(index .. " / " .. #list)
    paint(frame.step, "LABEL")
end

local function build()
    if S.frame then return S.frame end
    local API = api()
    if not API or not API.Tab then return nil end

    local frame = CreateFrame("Frame", "ValixxNewsFrame", UIParent)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    API.Skin(frame, { window = true })
    rememberEscape("ValixxNewsFrame")

    frame.brand = API.Text(frame, "title")
    frame.brand:SetPoint("TOPLEFT", PAD, -16)
    frame.brand:SetText(brandText(L("Valixx's Plugins", "Valixx's Plugins")))

    frame.close = API.Close(frame, function()
        frame:Hide()
    end)
    frame.close:SetPoint("TOPRIGHT", -10, -10)

    S.tabs = {}
    for i = 1, 1 + #PLUGINS do
        local tab = API.Tab(frame, "", { justify = "LEFT" })
        tab:SetPoint("TOPLEFT", PAD, -64 - (i - 1) * 32)
        tab:SetWidth(RAIL - PAD * 2)
        tab:SetScript("OnClick", function()
            showPage(i)
        end)
        S.tabs[i] = tab
    end

    frame.content = CreateFrame("Frame", nil, frame)
    frame.content:SetPoint("TOPLEFT", RAIL + PAD, -64)
    frame.content:SetPoint("BOTTOMRIGHT", -PAD, 64)

    frame.heading = API.Text(frame.content, "title")
    frame.heading:SetPoint("TOPLEFT", 0, 0)
    frame.heading:SetPoint("RIGHT", frame.content, "RIGHT", 0, 0)

    frame.desc = API.Text(frame.content, "small")
    frame.desc:SetPoint("TOPLEFT", frame.heading, "BOTTOMLEFT", 0, -4)
    frame.desc:SetPoint("RIGHT", frame.content, "RIGHT", 0, 0)

    frame.body = API.Text(frame.content, "body")
    frame.body:SetPoint("TOPLEFT", frame.desc, "BOTTOMLEFT", 0, -12)
    frame.body:SetPoint("RIGHT", frame.content, "RIGHT", 0, 0)
    frame.body:SetJustifyH("LEFT")
    frame.body:SetWordWrap(true)

    frame.shot = frame.content:CreateTexture(nil, "ARTWORK")
    frame.shot:SetPoint("TOPLEFT", frame.body, "BOTTOMLEFT", 0, -14)

    frame.back = API.Button(frame, L("Back", "Zurück"), 24)
    frame.back:SetPoint("BOTTOMRIGHT", -PAD - 112, 16)
    frame.back.FitWidth(100)
    frame.back:SetScript("OnClick", function()
        showPage((S.index or 1) - 1)
    end)

    frame.next = API.Button(frame, L("Next", "Weiter"), 24)
    frame.next:SetPoint("BOTTOMRIGHT", -PAD, 16)
    frame.next.FitWidth(100)
    if API.MainButton then API.MainButton(frame.next, true) end
    frame.next:SetScript("OnClick", function()
        if (S.index or 1) >= #(S.pages or {}) then
            frame:Hide()
            return
        end
        showPage((S.index or 1) + 1)
    end)

    frame.step = API.Text(frame, "tiny")
    frame.step:SetPoint("BOTTOMLEFT", RAIL + PAD, 22)

    frame:SetScript("OnHide", markSeen)

    S.frame = frame
    return frame
end

local function Show()
    local frame = build()
    if not frame then return false end
    S.pages = pages()
    frame:Show()
    showPage(1)
    return true
end

local function tryAuto()
    if S.autoDone or not due() then return end
    if not IsLoggedIn or not IsLoggedIn() then return end
    if setupOpen() then
        S.waitSetup = true
        return
    end
    if welcomeBusy() then
        S.waitWelcome = true
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        S.waitCombat = true
        return
    end
    S.waitSetup, S.waitWelcome, S.waitCombat = nil, nil, nil
    if Show() then S.autoDone = true end
end

local function wire()
    if S.wired then return end
    S.wired = true

    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_LOGIN")
    watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    watcher:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then
            C_Timer.After(LOGIN_DELAY, tryAuto)
            return
        end
        if S.waitCombat then tryAuto() end
    end)

    local API = api()
    if API and API.On then
        API.On("SetupClosed", function()
            if S.waitSetup or due() then
                C_Timer.After(0.4, tryAuto)
            end
        end, ADDON)
        API.On("Login", function()
            C_Timer.After(LOGIN_DELAY, tryAuto)
        end, ADDON)
    end
end

lib.Show = Show
lib.TryAuto = tryAuto
lib.NEWS = NEWS
wire()
