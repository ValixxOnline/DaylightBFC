-- Better Forever Chat's formatting, in Daylight UI's chat box.

local ADDON, ns = ...

local DUI = DaylightUI
local API = DUI and DUI.API
if not API or API.major ~= 1 or (API.minor or 0) < 7 then return end

local ICON = "Interface\\AddOns\\DaylightBFC\\Media\\icon.png"
local BFC = "BetterForeverChat"
local CHAT = "DaylightUI_Chat"

local function bfcOn()
    return ns.Running and ns.Running(BFC)
end

local function chatOn()
    return ns.Running and ns.Running(CHAT)
end

local function open(command)
    return function()
        if ns.Command then ns.Command(command) end
    end
end

local pluginSpec = {
    needs = { 1, 7 },
    icon = ICON,
    title = "Valixx's BFC",
    short = "BFC Bridge",
    blurb = "Better Forever Chat's formatting in the Daylight chat.",
}

local moduleSpec = {
    plugin = ADDON,
    label = "BFC Bridge",
    defaults = { handoff = true },
    options = { pages = { {
        id = "main",
        label = "BFC Bridge",
        groups = {
            {
                label = "Chat",
                items = {
                    {
                        type = "text",
                        label = function()
                            if not bfcOn() then
                                return "Enable Better Forever Chat. Nothing is passed across until it is on."
                            end
                            if not chatOn() then
                                return "Enable Daylight UI Chat. The game's own chat windows already show Better Forever Chat."
                            end
                            return "The bridge is only for the Daylight chat. Better Forever Chat already works in the default chat."
                        end,
                    },
                    {
                        type = "toggle",
                        key = "handoff",
                        label = "Show Better Forever Chat in the Daylight chat",
                        desc = "Daylight copies each line as it arrives. Better Forever Chat rewrites it after that: icons, names, colours, copy links. This puts that rewrite into the Daylight chat, and takes out a line Better Forever Chat filtered. Channel names and the other short tags stay as Daylight set them. Whisper tiles keep the message as it was sent. Leave Better Forever Chat's input-bar position off, or it moves the typing box.",
                        onSet = function() if ns.Relayout then ns.Relayout() end end,
                    },
                    {
                        type = "button",
                        label = "Better Forever Chat",
                        text = "Options",
                        desc = "Opens Better Forever Chat's own settings.",
                        disabled = function() return not bfcOn() end,
                        func = open(""),
                    },
                    {
                        type = "button",
                        label = "Search",
                        text = "Open",
                        desc = "Better Forever Chat's search. The magnifier in the chat header does the same while the chat style is Daylight.",
                        disabled = function() return not bfcOn() end,
                        func = open("search"),
                    },
                    {
                        type = "button",
                        label = "Catch up",
                        text = "Open",
                        desc = "Whispers, mentions and alerts Better Forever Chat kept this session.",
                        disabled = function() return not bfcOn() end,
                        func = open("catchup"),
                    },
                },
            },
        },
    } } },
    OnEnable = function(self)
        ns.mod = self
        if ns.Start then ns.Start() end
    end,
    OnSettingChanged = function(self)
        ns.mod = self
        if ns.Relayout then ns.Relayout() end
    end,
}

local plugin
if ns.Hub then
    plugin = ns.Hub.Join({
        addon = ADDON,
        dui = DUI,
        plugin = pluginSpec,
        module = moduleSpec,
        hubIcon = ICON,
    })
else
    plugin = DUI:RegisterPlugin(ADDON, pluginSpec)
    if plugin and not plugin.off then DUI:RegisterModule(ADDON, moduleSpec) end
end
