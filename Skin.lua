-- Registers the skin with DaylightUI. DaylightUI runs it once MapWise has
-- loaded, out of combat, and gives players an on/off switch for it under
-- Extras > Game window skins > Other addons (turning it off takes a /reload).

local ADDON, ns = ...

local API = DaylightUI and DaylightUI.API
local NEEDS = 22 -- skin switches came in API 1.22; CardColors and the rest in 1.18

if type(API) ~= "table" or API.major ~= 1 or (tonumber(API.minor) or 0) < NEEDS then
    ns.Print("needs DaylightUI with plugin API 1." .. NEEDS .. " or newer, so the skin is off.")
    return
end

local me = type(API.For) == "function" and API.For(ADDON)
if type(me) ~= "table" or type(me.RegisterSkin) ~= "function" then
    ns.Print("DaylightUI didn't accept this plugin, so the skin is off.")
    return
end

-- DaylightUI's map grip steps aside while MapWise runs the map (Fixes.lua).
-- At load, as DaylightUI asks of wraps, and whether or not the skin is on.
ns.Fixes.StandDownMapGrip(me)

local registered = me.RegisterSkin("MapWise", function()
    if ns.dead then return end
    local missing = ns.Controls.Check()
    if missing then
        ns.dead = true
        ns.Print("this MapWise or DaylightUI version has no " .. missing .. ", so the skin is off.")
        return
    end
    local ok, err = pcall(ns.Controls.Install)
    if not ok then return ns.Fail(err) end
    -- The player changed a look setting (accent, theme, shell style, font...):
    -- the window's shell, MapWise's colours, its controls and its text follow.
    -- Many changes in one frame (a slider being dragged) do the work once.
    local queued = false
    me.On("StyleChanged", function()
        if ns.dead or queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            if ns.dead then return end
            local fine, why = pcall(ns.Shell.Restyle)
            if fine then fine, why = pcall(ns.Controls.Restyle) end
            if not fine then ns.Fail(why) end
        end)
    end)
end)

if registered == false then
    ns.Print("DaylightUI's Skins module is off, so the skin is too.")
end
