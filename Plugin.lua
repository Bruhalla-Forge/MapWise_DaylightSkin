-- Registers this addon as a DaylightUI plugin, with its own section in
-- DaylightUI's options window holding MapWise's settings, and points the gear
-- button on MapWise's map at that section.
--
-- The rows read and write MapWise's own saved settings (MapWiseAtlasDB)
-- through MapWise's own change function, so the map, MapWise's settings panel
-- and these pages always agree, and DaylightUI profiles don't touch them. Rows
-- with their own get and set are what DaylightUI's own pages use; the plugin
-- guide doesn't promise them, so if a DaylightUI update drops them it leaves
-- the rows out with one chat line. The About page keeps a button to MapWise's
-- own panel, and the gear goes back to that panel if our pages are gone.
--
-- The labels and descriptions are our own words (English). The names of the
-- game's map filters and MapWise's place types are read from MapWise as it
-- runs, in the player's language.

local ADDON, ns = ...

local Plugin = {}
ns.Plugin = Plugin

local DUI = _G.DaylightUI
local API = type(DUI) == "table" and DUI.API
local MODULE = "MapWiseDaylight"
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
-- The per-addon skin switch DaylightUI makes for me.RegisterSkin("MapWise").
local SKIN_SWITCH = ("addonSkins.plugin_" .. ADDON .. "_MapWise"):gsub("[^%w_.]", "_")

---------------------------------------------------------------------------
-- Reaching MapWise
---------------------------------------------------------------------------

-- MapWise, once it's set up.
local function mw()
    local A = _G.MapWiseAPI
    if type(A) == "table" and type(A.db) == "table" and not A.initializationError then return A end
end

-- MapWise takes no setting changes in a fight (and neither do we).
local function locked()
    local A = mw()
    if not A then return true end
    local O = A.Options
    if type(O) == "table" and type(O.Locked) == "function" then
        local ok, yes = pcall(O.Locked, O)
        return not ok or yes == true
    end
    return InCombatLockdown() == true
end

local function disabled() return locked() end

local warned = false
local function oops(err)
    if warned then return end
    warned = true
    ns.Print("a MapWise setting couldn't be read or changed: " .. tostring(err))
end

-- A row's get: never errors, falls back to `fallback`.
local function getter(fn, fallback)
    return function()
        local A = mw()
        if not A then return fallback end
        local ok, v = pcall(fn, A)
        if not ok then oops(v) return fallback end
        if v == nil then return fallback end
        return v
    end
end

-- A row's set: refused (false) in a fight or before MapWise is ready.
local function setter(fn)
    return function(v)
        local A = mw()
        if not A or locked() then return false end
        local ok, err = pcall(fn, A, v)
        if not ok then oops(err) return false end
        return true
    end
end

-- MapWise's own change function: saves the value and applies it.
local function change(A, key, value) A.Options:Changed(key, value) end

local function L(A, text)
    if type(A) == "table" and type(A.L) == "function" then
        local ok, s = pcall(A.L, text)
        if ok and type(s) == "string" and s ~= "" then return s end
    end
    return tostring(text)
end

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------

-- An on/off MapWise setting saved at A.db[key]. on = its value when never set.
local function toggle(key, label, desc, on)
    return {
        type = "toggle", key = "mw." .. key, label = label, desc = desc, disabled = disabled,
        get = getter(function(A)
            if on then return A.db[key] ~= false end
            return A.db[key] == true
        end, on == true),
        set = setter(function(A, v) change(A, key, v == true) end),
    }
end

local function dropdown(key, label, desc, values, fallback)
    return {
        type = "dropdown", key = "mw." .. key, label = label, desc = desc, values = values, disabled = disabled,
        get = getter(function(A) return A.db[key] end, fallback),
        set = setter(function(A, v)
            if values[v] == nil then error("unknown choice " .. tostring(v)) end
            change(A, key, v)
        end),
    }
end

-- Runs one of MapWise's map actions: opens the map first if needed, after
-- DaylightUI's options window steps out of the way.
local function closeOptions()
    local P = DUI.OptionsPanel
    if type(P) == "table" and type(P.IsShown) == "function" and type(P.Toggle) == "function" and P.IsShown() then
        pcall(P.Toggle)
    end
end

local function mapButton(label, desc, action)
    return {
        type = "button", label = label, desc = desc, disabled = disabled,
        func = function()
            local A = mw()
            if not A or locked() or type(A.Options.MapAction) ~= "function" then return end
            closeOptions()
            local ok, err = pcall(A.Options.MapAction, A.Options, function()
                local fine, why = pcall(action, A)
                if not fine then oops(why) end
            end)
            if not ok then oops(err) end
        end,
    }
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------

local function mapPage()
    return { id = "map", label = "Map", desc = "How MapWise's map looks and behaves.", groups = {
        { label = "View", items = {
            dropdown("mode", "Map mode", "Which view the map shows: the game's drawn map or the terrain.",
                { paper = "WoW map", terrain = "Terrain" }, "paper"),
            dropdown("paperMapBehavior", "WoW map style",
                "Movable joins the maps into one you can pan and zoom freely. Static keeps the game's separate continent and zone maps.",
                { movable = "Movable", static = "Static" }, "movable"),
            toggle("keepMapZoom", "Keep zoom when opening", "The map opens at the zoom you left it at.", true),
            {
                type = "slider", key = "mw.wheelZoomPercent", label = "Zoom per wheel step", min = 0.1, max = 0.5, step = 0.05, unit = "%",
                desc = "How far one turn of the mouse wheel zooms toward the pointer.", disabled = disabled,
                get = getter(function(A) return (tonumber(A.db.wheelZoomPercent) or 30) / 100 end, 0.3),
                set = setter(function(A, v)
                    local pct = math.floor((tonumber(v) or 0.3) * 20 + 0.5) * 5
                    change(A, "wheelZoomPercent", math.max(10, math.min(50, pct)))
                end),
            },
        } },
        { label = "Opening the map", items = {
            toggle("preferOtherWorldMap", "Another map addon opens first",
                "With another map addon installed, the map key opens that one. /mapwise still opens MapWise.", false),
            toggle("preferOtherDungeonMap", "Another map addon in dungeons",
                "The same, for the map in dungeons and raids.", false),
        } },
        { label = "On the map", items = {
            toggle("fadeMapWhileMoving", "Fade while moving",
                "The map turns see-through while you move, and clear again under the mouse.", true),
            toggle("showCoordinates", "Coordinates", "Map coordinates under the map.", true),
            toggle("boundaries", "Zone borders", "Lines where one zone meets the next.", false),
            toggle("animate", "Animations", "The whirlpool and the ship moving on the map.", true),
            toggle("revealMap", "Reveal the whole map",
                "Parts you haven't explored show too. Your exploration and achievements don't change.", false),
        } },
    } }
end

local function iconSlider(key, surface, kind, label, desc, min)
    return {
        type = "slider", key = "mw." .. key, label = label, desc = desc, min = min, max = 1, step = 0.05, unit = "%",
        disabled = disabled,
        get = getter(function(A) return tonumber(A.db[key]) or 1 end, 1),
        set = setter(function(A, v)
            local pct = math.floor((tonumber(v) or 1) * 20 + 0.5) * 5
            if A.IconAppearance:Set(surface, kind, pct) then A.Options:UpdatePreviews() end
        end),
    }
end

local function iconsPage()
    local SIZE = "Bigger or smaller icons. Where they point doesn't move."
    local ALPHA = "Lower makes the icons more see-through."
    return { id = "icons", label = "Icons", desc = "MapWise's icons on the map and the minimap.", groups = {
        { label = "Map icons", items = {
            iconSlider("mapIconScale", "map", "size", "Size", SIZE, 0.5),
            iconSlider("mapIconAlpha", "map", "alpha", "Opacity", ALPHA, 0.3),
        } },
        { label = "Minimap icons", items = {
            iconSlider("minimapIconScale", "mini", "size", "Size", SIZE, 0.5),
            iconSlider("minimapIconAlpha", "mini", "alpha", "Opacity", ALPHA, 0.3),
            { type = "button", label = "Reset icons", desc = "Size and opacity back to 100% on the map and the minimap.",
              disabled = disabled,
              func = setter(function(A)
                  A.IconAppearance:Reset()
                  A.Options:Notify()
                  API.RefreshOptions()
              end) },
        } },
    } }
end

-- The game's own world map filter of that name, and the frame that owns it.
local function nativeFilter(A, key)
    local filters, owner = A.AtlasNavigation:NativeFilters()
    local f = type(filters) == "table" and filters[key]
    if type(f) == "table" and type(f.Get) == "function" and type(f.Set) == "function" then return f, owner end
end

local function filtersPage(A)
    local game, places = {}, {}
    local nav = A.AtlasNavigation
    for _, key in ipairs(type(nav) == "table" and type(nav.filterOrder) == "table" and nav.filterOrder or {}) do
        local label = type(nav.filterLabels) == "table" and nav.filterLabels[key]
        if type(label) == "string" then
            game[#game + 1] = {
                type = "toggle", key = "mw.filter_" .. key, label = L(A, label), disabled = disabled,
                hidden = function()
                    local M = mw()
                    local ok, f = pcall(function() return M and nativeFilter(M, key) end)
                    return not (ok and f)
                end,
                get = getter(function(M) local f = nativeFilter(M, key) return f and f:Get() == true end, false),
                set = setter(function(M, v)
                    local f, owner = nativeFilter(M, key)
                    if not f then error("the map filter " .. key .. " is gone") end
                    f:Set(v == true)
                    local I = M.Integration
                    I:Call(owner, "RefreshFilterCounter")
                    I:Call(I.native, "RefreshAllDataProviders")
                end),
            }
        end
    end
    for _, key in ipairs(type(A.categories) == "table" and A.categories or {}) do
        local label = type(A.categoryLabels) == "table" and A.categoryLabels[key]
        if type(label) == "string" then
            places[#places + 1] = {
                type = "toggle", key = "mw.category_" .. key, label = label, disabled = disabled,
                get = getter(function(M) return type(M.db.categories) == "table" and M.db.categories[key] == true end, false),
                set = setter(function(M, v)
                    M.db.categories[key] = v == true
                    M.Map.dirty = true
                end),
            }
        end
    end
    local gathering = {}
    for _, e in ipairs({ { "herb", "Herbs" }, { "ore", "Ore" }, { "fish", "Fishing spots" } }) do
        local key = e[1]
        gathering[#gathering + 1] = {
            type = "toggle", key = "mw.resource_" .. key, label = e[2], disabled = disabled,
            get = getter(function(M) return type(M.db.resources) == "table" and M.db.resources[key] == true end, false),
            set = setter(function(M, v)
                M.db.resources[key] = v == true
                M.Map.dirty = true
                M.Minimap.dirty = true
            end),
        }
    end
    gathering[#gathering + 1] = toggle("collectMapButtons", "Gather other addons' map buttons",
        "Other addons' buttons on the map go into one menu.", true)
    local groups = {}
    if #game > 0 then groups[#groups + 1] = { label = "Game map filters", items = game } end
    if #places > 0 then groups[#groups + 1] = { label = "Places", items = places } end
    groups[#groups + 1] = { label = "Gathering", items = gathering }
    return { id = "filters", label = "Filters", desc = "What MapWise marks on the map.", groups = groups }
end

local function positionsPage()
    local DESC = "Shown on dungeon and raid maps."
    return { id = "positions", label = "Instance positions", desc = "Where you and your group are inside dungeons and raids.", groups = {
        { label = "Show", items = {
            toggle("instancePlayerPosition", "Your position", DESC, true),
            toggle("instancePartyPositions", "Party members", DESC, true),
            toggle("instanceRaidPositions", "Raid members", DESC, true),
        } },
    } }
end

local function navigationPage()
    return { id = "navigation", label = "Navigation", desc = "Following, routes and MapWise's guides.", groups = {
        { label = "Navigation", items = {
            toggle("followPlayer", "Follow your character", "The map keeps you in view as you move.", false),
            mapButton("Route planner", "Opens the map at MapWise's route planner.",
                function(A) A.ModernUI:Activate("route") end),
            mapButton("How routing works", "MapWise's short guide to routes.",
                function(A) A.FirstUseGuide:StartRouting() end),
        } },
        { label = "Help", items = {
            mapButton("Restart the guide", "MapWise's first-use guide, from the start.", function(A)
                local b = A.UI.guide
                local click = b and b:GetScript("OnClick")
                if click then click(b) end
            end),
            mapButton("Pick a zone", "Opens the map's zone list.", function(A) A.UI:Zones(A.UI.areaButton) end),
            mapButton("Dungeon and raid maps", "Opens the list of dungeon and raid maps.",
                function(A) A.Instances:Catalog(A.UI.areaButton, "dungeon") end),
            mapButton("PvP maps", "Opens the list of battleground maps.",
                function(A) A.Instances:Catalog(A.UI.areaButton, "pvp") end),
            mapButton("Other map addons", "Opens the menu of other addons' map buttons.",
                function(A) A.AddonMenu:Toggle() end),
        } },
    } }
end

local function aboutPage()
    return { id = "about", label = "About", desc = "Daylight UI's look on MapWise's map window.", groups = {
        { label = "MapWise Daylight Skin", items = {
            { type = "text", label = "These pages change MapWise's own settings, so the map and MapWise's own settings panel always agree. Daylight UI profiles don't change them." },
            { type = "button", label = "Skin on or off", desc = "The skin's switch, with Daylight UI's other window skins.",
              func = function()
                  if not API.OpenOptions("Skins.skins", SKIN_SWITCH) then API.OpenOptions("Skins.skins") end
              end },
            { type = "button", label = "MapWise's own settings", desc = "The same settings in the game's settings window.",
              func = function() Plugin.OpenMapWisePanel() end },
        } },
    } }
end

---------------------------------------------------------------------------
-- The gear button
---------------------------------------------------------------------------

-- MapWise's section names, as its settings opener takes them, to our pages.
local PAGES = { view = "map", icons = "icons", filters = "filters", positions = "positions",
                navigation = "navigation", help = "navigation" }

local originalOpen

function Plugin.OpenMapWisePanel()
    local A = _G.MapWiseAPI
    if originalOpen and type(A) == "table" and type(A.Options) == "table" then
        closeOptions()
        pcall(originalOpen, A.Options)
    end
end

-- The map closes first, the way MapWise's own close button does it: DaylightUI's
-- quest list rides on the map's layer, above DaylightUI's options window, and
-- would show through it. In a fight the game keeps the map as it is.
local function closeMap(A)
    local I = A.Integration
    if type(I) ~= "table" or type(I.CloseMapWise) ~= "function" then return end
    if type(I.Locked) == "function" and I:Locked() then return end
    local native = I.native
    if type(native) == "table" and native.IsShown and native:IsShown() then I:CloseMapWise() end
end

-- MapWise's gear calls A.Options:Open() when clicked, looked up then, so
-- swapping that one field sends every click to our section instead.
local function takeGear(A)
    local O = A.Options
    if type(O) ~= "table" or type(O.Open) ~= "function" or type(API.OpenOptions) ~= "function" then return end
    originalOpen = O.Open
    O.Open = function(self, section, ...)
        local ok, opened = pcall(function()
            local U = A.UI
            if type(U) == "table" and type(U.CloseMenus) == "function" then U:CloseMenus() end
            local page = MODULE .. "." .. (PAGES[section] or "map")
            -- Only once our page is there, so a failed open keeps the map for MapWise's panel.
            local Options = DUI.Options
            if type(Options) == "table" and type(Options.GetPage) == "function" and not Options.GetPage(page) then
                return false
            end
            pcall(closeMap, A)
            return API.OpenOptions(page)
        end)
        if ok and opened then return true end
        return originalOpen(self, section, ...)
    end
end

---------------------------------------------------------------------------
-- Registering
---------------------------------------------------------------------------

local function register()
    if type(API) ~= "table" or type(DUI.RegisterPlugin) ~= "function" or type(DUI.RegisterModule) ~= "function" then
        return "this DaylightUI has no plugin sections"
    end
    local A = _G.MapWiseAPI
    if type(A) ~= "table" or type(A.Options) ~= "table" or type(A.Options.Changed) ~= "function" then
        return "MapWise's settings weren't found"
    end
    local plugin = DUI:RegisterPlugin(ADDON, {
        needs = { 1, 23 },
        icon = MEDIA .. "icon.png",
        color = { 0.96, 0.58, 0.25 },
        short = "MapWise",
        blurb = "MapWise's settings, and Daylight UI's look on its map.",
    })
    if type(plugin) == "table" and plugin.off then return nil end -- DaylightUI said why in chat
    DUI:RegisterModule(MODULE, {
        plugin = ADDON,
        label = "MapWise",
        defaults = {},
        options = { pages = { mapPage(), iconsPage(), filtersPage(A), positionsPage(), navigationPage(), aboutPage() } },
    })
    takeGear(A)
end

local ok, why = pcall(register)
if not ok then
    ns.Print("couldn't add its section to Daylight UI's options: " .. tostring(why))
elseif why then
    ns.Print(why .. ", so MapWise's settings stay in its own panel.")
end
