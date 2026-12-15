-- One rail entry, "Valixx's", shared by separately installed plugins.
-- Each plugin loads this file and calls Hub.Join. The newest copy of the file
-- provides the code. A plugin's own settings stay its own; only its pages move.
-- A section with no pages is left off the rail, so the plugin's own entry disappears.

local ADDON, ns = ...
local MINOR = 1

local lib = _G.ValixxHub
if type(lib) ~= "table" then
    lib = { minor = 0 }
    _G.ValixxHub = lib
end
lib.state = lib.state or {}

if (lib.minor or 0) < MINOR then
lib.minor = MINOR
lib.impl = (function()
    local S = lib.state
    S.joined = S.joined or {}
    local I = {}
    local PLUGIN = "ValixxHub"
    local SECTION = "plugin:ValixxHub"

    local function Refresh()
        local P = _G.DaylightUI and rawget(_G.DaylightUI, "OptionsPanel")
        if type(P) == "table" and type(P.IsShown) == "function" and type(P.Refresh) == "function" then
            pcall(function() if P:IsShown() then P:Refresh() end end)
        end
    end

    local function Show(addon, pageId)
        S.open = addon
        local P = _G.DaylightUI and rawget(_G.DaylightUI, "OptionsPanel")
        if type(P) == "table" and type(P.Show) == "function" then
            pcall(P.Show, addon .. "." .. tostring(pageId))
        end
    end

    local function Section(D, spec)
        if S.made then return true end
        local ok, err = pcall(D.RegisterPlugin, D, PLUGIN, {
            title = "Valixx's",
            author = "Valixx",
            needs = { 1, 3 },
            icon = spec.hubIcon,
            color = { 0.91, 0.55, 0.22 },
            short = "Valixx's",
            blurb = "Valixx's plugins.",
        })
        if not ok then
            geterrorhandler()(err)
            return false
        end
        S.made = true
        return true
    end

    local function Fold(spec, rank)
        if not Section(spec.dui, spec) then return false end
        local addon, mod = spec.addon, spec.module
        local opts = mod.options
        local plugin = spec.plugin or {}
        if not S.open then S.open = addon end
        local items = {}
        for _, p in ipairs(opts.pages) do
            local id, label = p.id, p.label
            items[#items + 1] = {
                type = "button",
                label = label,
                text = "Open",
                hidden = p.hidden,
                func = function() Show(addon, id) end,
            }
        end
        local pages = {
            {
                id = "hub",
                label = plugin.short or plugin.title or addon,
                desc = plugin.blurb,
                groups = { { label = plugin.title or addon, items = items } },
                onShow = function()
                    if S.open == addon then return end
                    S.open = addon
                    C_Timer.After(0, Refresh)
                end,
            },
        }
        for _, p in ipairs(opts.pages) do
            local own, show = p.hidden, p.onShow
            local q = {}
            for k, v in pairs(p) do q[k] = v end
            q.label = "   " .. tostring(p.label or p.id)
            q.hidden = function(get)
                if own and own(get) == true then return true end
                return S.open ~= addon
            end
            q.onShow = function(...)
                S.open = addon
                if show then return show(...) end
            end
            pages[#pages + 1] = q
        end
        mod.options = { pages = pages }
        mod.section = SECTION
        mod.pageOrder = rank * 1000
        return true
    end

    function I.Join(spec)
        local D = spec.dui
        local plugin = D:RegisterPlugin(spec.addon, spec.plugin)
        local opts = spec.module and spec.module.options
        if plugin and not plugin.off and type(opts) == "table" and type(opts.pages) == "table" and #opts.pages > 0 then
            S.joined[#S.joined + 1] = spec
            Fold(spec, #S.joined)
        end
        if plugin and not plugin.off then D:RegisterModule(spec.addon, spec.module) end
        return plugin
    end

    return I
end)()
end

ns.Hub = setmetatable({}, { __index = function(_, k) return lib.impl[k] end })
