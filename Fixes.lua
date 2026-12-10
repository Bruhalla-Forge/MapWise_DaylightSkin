-- Fixes for clashes between MapWise and DaylightUI that aren't about the look.
--
-- 1. DaylightUI's map grip. DaylightUI_Skins puts a grip in the world map's
-- corner and a drag strip along its top (MapMove.lua). The grip scales the
-- whole map window and DaylightUI saves that scale, while MapWise sizes and
-- places the same window itself: scaled behind MapWise's back, the text grows
-- and the docks spill out of the frame. DaylightUI already stands its grip,
-- strip, saved scale and spot down for the OpenMap addon, asking
-- DaylightUI.OpenMap.Loaded(). With me.Wrap (DaylightUI's plugin hook, no
-- DaylightUI file changed) that also answers yes while MapWise runs the map.
-- When MapWise gives the map back to Blizzard (PvP, the controller map),
-- DaylightUI's grip works as before. This stays on with the skin switched off:
-- it's a fix, not part of the look.
--
-- 2. The blank quest log, below.
--
-- The blank quest log. DaylightUI_Quests lays its own quest journal over the
-- game's quest log (QuestMapFrame) and sets the game's rows to alpha 0. Its
-- journal sits in a holder frame that only checks whether to show when the
-- whole map opens or closes (and stops checking while hidden). MapWise's Quests
-- tab hides and shows the quest log by itself, without the map opening or
-- closing, so after switching tabs and back the holder stayed hidden: a blank
-- panel, its invisible rows still showing their tooltips.
-- The fix: while the quest log is on screen and the journal's holder isn't, ask
-- the journal to catch up (Journal.Follow, the same check DaylightUI runs when
-- the map opens). It decides for itself whether to show (journal switched off,
-- another tab picked, another panel covering it), so nothing is forced.
--
-- This reaches into DaylightUI's internals, which aren't promised and can
-- change in any update: DaylightUI:GetModule("Quests").ns.Journal, its Follow
-- and its holder. Each is checked first; if any is missing the fix just does
-- nothing. If it errors, it turns itself off with one line in chat and the rest
-- of the skin keeps going.

local _, ns = ...

local Fixes = {}
ns.Fixes = Fixes

---------------------------------------------------------------------------
-- 1. DaylightUI's map grip
---------------------------------------------------------------------------

-- MapWise is set up and running the world map, not handing it to Blizzard.
local function mapwiseRunsMap()
    local A = _G.MapWiseAPI
    if type(A) ~= "table" or type(A.db) ~= "table" or A.initializationError then return false end
    for _, guard in ipairs({ A.PvPGuard, A.ControllerMap }) do
        if type(guard) == "table" and type(guard.Blocked) == "function" and guard:Blocked() then return false end
    end
    return true
end

-- Called once, at this addon's load (Skin.lua), with the plugin's `me`.
function Fixes.StandDownMapGrip(me)
    local DUI = _G.DaylightUI
    local OM = type(DUI) == "table" and DUI.OpenMap
    if type(OM) ~= "table" or type(OM.Loaded) ~= "function" or type(me.Wrap) ~= "function" then
        ns.Print("couldn't find DaylightUI's map grip switch, so its grip stays on MapWise's map.")
        return
    end
    -- A Wrap that errors falls back to DaylightUI's own function.
    local handle = me.Wrap(OM, "Loaded", function(original, ...)
        if original(...) then return true end
        local ok, yes = pcall(mapwiseRunsMap)
        return ok and yes == true
    end)
    if not handle then
        ns.Print("DaylightUI refused the map grip fix, so its grip stays on MapWise's map.")
    end
end

---------------------------------------------------------------------------
-- 2. The blank quest log
---------------------------------------------------------------------------

local off = false

-- DaylightUI's quest journal, or nil when it isn't there (module off, a
-- DaylightUI version where it moved).
local function journal()
    local DUI = _G.DaylightUI
    if type(DUI) ~= "table" or type(DUI.GetModule) ~= "function" then return nil end
    local module = DUI:GetModule("Quests")
    local mns = type(module) == "table" and module.ns
    local J = type(mns) == "table" and mns.Journal
    if type(J) == "table" and type(J.Follow) == "function" and type(J.holder) == "table" then return J end
    return nil
end

local function questLogUp()
    local qm = _G.QuestMapFrame
    if type(qm) ~= "table" or type(qm.IsVisible) ~= "function" then return false end
    if qm.IsForbidden and qm:IsForbidden() then return false end
    return qm:IsVisible() == true
end

local function wakeJournal()
    if not questLogUp() then return end
    local J = journal()
    if not J or J.holder:IsShown() then return end
    J.Follow()
end

-- Run from the skin's ticker: the frame after MapWise repaints its controls
-- (a tab click does), and every few tenths of a second besides.
function Fixes.Tick()
    if off then return end
    local ok, err = pcall(wakeJournal)
    if not ok then
        off = true
        ns.Print("the quest log fix turned itself off (" .. tostring(err) .. "). The skin keeps going.")
    end
end
