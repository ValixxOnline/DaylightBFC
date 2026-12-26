-- Welcome window shared by separately installed Valixx plugins.
-- Each plugin loads this file. The newest MINOR draws the window, so one
-- login never opens four copies. Saved in ValixxHubDB on the account.

local ADDON = ...
local MINOR = 5

local lib = _G.ValixxWelcome
if type(lib) ~= "table" then
    lib = { minor = 0 }
    _G.ValixxWelcome = lib
end
lib.state = lib.state or {}

if (lib.minor or 0) >= MINOR then return end
lib.minor = MINOR

local S = lib.state
if S.frame then S.frame:Hide() end
if S.link then S.link:Hide() end
S.frame, S.link, S.rows = nil, nil, nil
S.wired = nil

local WELCOME = 1
local DISCORD = "https://discord.gg/WJc6VRuTct"
local WIDTH, HEIGHT = 500, 392
local PAD, ROW_H, BTN_W = 16, 44, 118
local LOGIN_DELAY = 2

local PLUGINS = {
    {
        folder = "DaylightNames",
        title = "Names",
        page = "DaylightNames.main",
        url = "https://www.curseforge.com/wow/addons/daylight-names-daylightui-plugin",
        link = "curse",
    },
    {
        folder = "DaylightPolestar",
        title = "Polestar",
        page = "DaylightPolestar.main",
        url = "https://www.curseforge.com/wow/addons/daylight-polestar-daylightui-plugin",
        link = "curse",
        needs = { { folder = "Polestar", title = "Polestar" } },
    },
    {
        folder = "DaylightBFC",
        title = "BFC",
        page = "DaylightBFC.main",
        url = "https://www.curseforge.com/wow/addons/daylight-bfc-daylightui-plugin",
        link = "curse",
        needs = { { folder = "BetterForeverChat", title = "Better Forever Chat" } },
    },
    {
        folder = "DaylightQoL",
        title = "QoL",
        page = "DaylightQoL.main",
        url = "https://github.com/ValixxOnline/DaylightQoL",
        link = "github",
    },
}

local DE = GetLocale() == "deDE"
local function L(en, de)
    if DE and de then return de end
    return en
end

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

local function exists(name)
    return C_AddOns and C_AddOns.DoesAddOnExist and C_AddOns.DoesAddOnExist(name) == true
end

local function loaded(name)
    if not (C_AddOns and C_AddOns.IsAddOnLoaded) then return false end
    local loading, isLoaded = C_AddOns.IsAddOnLoaded(name)
    if isLoaded == nil then return loading == true end
    return isLoaded == true
end

-- Installed means the folder is there and the addon is ticked, even when it
-- has not loaded yet (out of date, or a missing dependency of its own).
local function installed(name)
    return exists(name) and enabled(name)
end

local function enabled(name)
    if not exists(name) then return false end
    if not (C_AddOns and C_AddOns.GetAddOnEnableState) then return true end
    local state = C_AddOns.GetAddOnEnableState(name)
    local none = Enum and Enum.AddOnEnableState and Enum.AddOnEnableState.None or 0
    return state ~= none
end

local function versionOf(name)
    if not exists(name) then return nil end
    if not (C_AddOns and C_AddOns.GetAddOnMetadata) then return nil end
    local version = C_AddOns.GetAddOnMetadata(name, "Version")
    if type(version) ~= "string" or version == "" then return nil end
    return version
end

local function companionStatus(entry)
    local needs = entry.needs
    if type(needs) ~= "table" then return nil end
    for i = 1, #needs do
        local need = needs[i]
        if not exists(need.folder) then
            return "need", L("Needs ", "Braucht ") .. need.title, "WARN"
        end
        if not enabled(need.folder) then
            return "need", need.title .. L(" disabled", " deaktiviert"), "WARN"
        end
        if not loaded(need.folder) then
            return "ready", need.title .. L(" installed", " installiert"), "GOOD"
        end
    end
    return nil
end

local function statusOf(entry)
    if not exists(entry.folder) then
        return "missing", L("Not installed", "Nicht installiert"), "BAD"
    end
    if loaded(entry.folder) or installed(entry.folder) then
        local state, label, tone = companionStatus(entry)
        if state then return state, label, tone end
        if loaded(entry.folder) then
            return "ready", L("Installed", "Installiert"), "GOOD"
        end
    end
    if not enabled(entry.folder) then
        return "off", L("Disabled", "Deaktiviert"), "WARN"
    end
    return "idle", L("Not loaded", "Nicht geladen"), "WARN"
end

local function rememberEscape(name)
    if type(UISpecialFrames) ~= "table" then return end
    for i = 1, #UISpecialFrames do
        if UISpecialFrames[i] == name then return end
    end
    UISpecialFrames[#UISpecialFrames + 1] = name
end

local function markSeen()
    db().welcome = WELCOME
end

local function hideLink()
    if S.link then S.link:Hide() end
end

local function showLink(title, url)
    local API = api()
    if not API or type(url) ~= "string" or url == "" then return end
    local link = S.link
    if not link then
        link = CreateFrame("Frame", "ValixxWelcomeLink", UIParent)
        link:SetSize(460, 148)
        link:SetPoint("CENTER", 0, 40)
        link:SetClampedToScreen(true)
        link:SetFrameStrata("DIALOG")
        link:EnableMouse(true)
        link:SetMovable(true)
        link:RegisterForDrag("LeftButton")
        link:SetScript("OnDragStart", link.StartMoving)
        link:SetScript("OnDragStop", link.StopMovingOrSizing)
        API.Skin(link, { window = true })
        rememberEscape("ValixxWelcomeLink")

        link.title = API.Text(link, "head")
        link.title:SetPoint("TOPLEFT", PAD, -14)
        paint(link.title, "TITLE")

        link.close = API.Close(link, hideLink)
        link.close:SetPoint("TOPRIGHT", -10, -10)

        link.hint = API.Text(link, "small")
        link.hint:SetPoint("TOPLEFT", PAD, -42)
        link.hint:SetPoint("RIGHT", link, "RIGHT", -PAD, 0)
        link.hint:SetText(L(
            "Press Ctrl+C to copy the link, then paste it in your browser.",
            "Strg+C kopiert den Link. Danach im Browser einfügen."))
        paint(link.hint, "TEXT")

        link.box = API.Input(link, { height = 26 })
        link.box:SetPoint("TOPLEFT", PAD, -72)
        link.box:SetPoint("RIGHT", link, "RIGHT", -PAD, 0)
        link.box:SetScript("OnEditFocusGained", function(box)
            box:HighlightText()
        end)

        link.ok = API.Button(link, L("Close", "Schließen"), 24)
        link.ok:SetPoint("BOTTOMRIGHT", -PAD, PAD)
        link.ok.FitWidth(100)
        link.ok:SetScript("OnClick", hideLink)

        S.link = link
    end

    link.title:SetText(title or L("Link", "Link"))
    if link.box.Lock then
        link.box.Lock(url)
    else
        link.box:SetText(url)
    end
    link:Show()
    link.box:SetFocus()
    link.box:HighlightText()
end

local function openSettings(entry)
    local API = api()
    if not API or not API.OpenOptions then return end
    hideLink()
    if S.frame then S.frame:Hide() end
    API.OpenOptions(entry.page)
end

local function fillRow(row, entry)
    local state, label, tone = statusOf(entry)
    local version = versionOf(entry.folder)
    row.name:SetText(entry.title)
    row.version:SetText(version and ("v" .. version) or "—")
    row.status:SetText(label)
    paint(row.name, state == "missing" and "OFF" or "VALUE")
    paint(row.version, "LABEL")
    paint(row.status, tone)

    if state == "ready" or state == "need" then
        row.action:Show()
        row.action.text:SetText(L("Settings", "Einstellungen"))
        row.action.FitWidth(BTN_W)
        row.action:SetScript("OnClick", function()
            openSettings(entry)
        end)
        return
    end
    if state == "missing" then
        row.action:Show()
        row.action.text:SetText(entry.link == "github" and "GitHub" or "CurseForge")
        row.action.FitWidth(BTN_W)
        row.action:SetScript("OnClick", function()
            showLink(entry.title, entry.url)
        end)
        return
    end
    row.action:Hide()
end

local function refresh()
    if not S.rows then return end
    for i = 1, #PLUGINS do
        fillRow(S.rows[i], PLUGINS[i])
    end
end

local function build()
    if S.frame then return S.frame end
    local API = api()
    if not API then return nil end

    local frame = CreateFrame("Frame", "ValixxWelcomeFrame", UIParent)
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
    rememberEscape("ValixxWelcomeFrame")

    frame.title = API.Text(frame, "title")
    frame.title:SetPoint("TOPLEFT", PAD, -14)
    frame.title:SetText(L("Valixx's plugins", "Valixx's Plugins"))
    paint(frame.title, "TITLE")

    frame.close = API.Close(frame, function()
        frame:Hide()
    end)
    frame.close:SetPoint("TOPRIGHT", -10, -10)

    frame.intro = API.Text(frame, "small")
    frame.intro:SetPoint("TOPLEFT", PAD, -42)
    frame.intro:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)
    frame.intro:SetText(L(
        "Installed plugins open their settings. Missing ones show a link to copy.",
        "Installierte Plugins öffnen ihre Einstellungen. Fehlende zeigen einen Link zum Kopieren."))
    paint(frame.intro, "TEXT")

    S.rows = {}
    for i = 1, #PLUGINS do
        local row = CreateFrame("Frame", nil, frame)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", PAD, -70 - (i - 1) * ROW_H)
        row:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)

        row.name = API.Text(row, "body")
        row.name:SetPoint("TOPLEFT", 0, -4)

        row.version = API.Text(row, "body")
        row.version:SetPoint("TOPLEFT", 150, -4)
        row.version:SetWidth(64)

        row.status = API.Text(row, "small")
        row.status:SetPoint("BOTTOMLEFT", 0, 6)

        row.action = API.Button(row, L("Settings", "Einstellungen"), 24)
        row.action:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        row.action.FitWidth(BTN_W)

        if API.Rule then
            row.rule = API.Rule(row)
            row.rule:SetPoint("BOTTOMLEFT", 0, 0)
            row.rule:SetPoint("BOTTOMRIGHT", 0, 0)
        end
        S.rows[i] = row
    end

    frame.discordHint = API.Text(frame, "small")
    frame.discordHint:SetPoint("BOTTOMLEFT", PAD, 78)
    frame.discordHint:SetText(L("Support on Discord", "Support auf Discord"))
    paint(frame.discordHint, "LABEL")

    frame.discord = API.Button(frame, "Discord", 24)
    frame.discord:SetPoint("BOTTOMLEFT", PAD, 46)
    frame.discord.FitWidth(100)
    frame.discord:SetScript("OnClick", function()
        showLink("Discord", DISCORD)
    end)

    frame.slash = API.Text(frame, "tiny")
    frame.slash:SetPoint("BOTTOMLEFT", PAD, 18)
    frame.slash:SetText(L("/valixx opens this window again. /valixx news opens what's new.", "/valixx öffnet dieses Fenster wieder. /valixx news öffnet die Neuigkeiten."))
    paint(frame.slash, "LABEL")

    frame.done = API.Button(frame, L("Close", "Schließen"), 24)
    frame.done:SetPoint("BOTTOMRIGHT", -PAD, 16)
    frame.done.FitWidth(100)
    frame.done:SetScript("OnClick", function()
        frame:Hide()
    end)

    frame:SetScript("OnShow", refresh)
    frame:SetScript("OnHide", function()
        hideLink()
        markSeen()
        local news = _G.ValixxNews
        if news and news.TryAuto then news.TryAuto() end
    end)

    S.frame = frame
    return frame
end

local function setupOpen()
    local API = api()
    return API and API.IsSetupShown and API.IsSetupShown() == true
end

local function due()
    return (tonumber(db().welcome) or 0) < WELCOME
end

local function Show()
    local frame = build()
    if not frame then return false end
    hideLink()
    refresh()
    frame:Show()
    return true
end

local function tryAuto()
    if S.autoDone or not due() then return end
    if not IsLoggedIn or not IsLoggedIn() then return end
    if setupOpen() then
        S.waitSetup = true
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        S.waitCombat = true
        return
    end
    local news = _G.ValixxNews
    local newsFrame = news and news.state and news.state.frame
    if newsFrame and newsFrame.IsShown and newsFrame:IsShown() then
        S.waitNews = true
        return
    end
    S.waitSetup, S.waitCombat, S.waitNews = nil, nil, nil
    if Show() then S.autoDone = true end
end

local function wire()
    if S.wired then return end
    S.wired = true

    SLASH_VALIXXWELCOME1 = "/valixx"
    SlashCmdList.VALIXXWELCOME = function(msg)
        msg = strtrim and strtrim(msg or "") or (msg or "")
        msg = string.lower(msg)
        if msg == "news" or msg == "changelog" then
            local news = _G.ValixxNews
            if news and news.Show and news.Show() then return end
            DEFAULT_CHAT_FRAME:AddMessage(L("What's new could not open.", "What's new konnte nicht geöffnet werden."))
            return
        end
        Show()
    end

    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_LOGIN")
    watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    watcher:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then
            C_Timer.After(LOGIN_DELAY, tryAuto)
            return
        end
        if S.waitCombat or S.waitNews then tryAuto() end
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
wire()
