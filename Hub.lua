-- One rail entry, "Valixx's", shared by separately installed plugins.
-- Each plugin loads this file and calls Hub.Join. The newest copy of the file
-- provides the code. A plugin's own settings stay its own; only its pages move.
-- A section with no pages is left off the rail, so the plugin's own entry disappears.
-- Daylight UI 3.0 lists a plugin's pages under its section. The pages sit there
-- directly, one row each.

local ADDON, ns = ...
local MINOR = 2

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
        local mod = spec.module
        local plugin = spec.plugin or {}
        local pages = mod.options and mod.options.pages
        if type(pages) == "table" and #pages == 1 then
            pages[1].label = plugin.short or pages[1].label
        end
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
