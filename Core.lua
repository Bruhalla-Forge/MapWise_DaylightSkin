-- MapWise Daylight Skin (DaylightUI Plugin)
-- Copyright (C) 2026 ExGadris
--
-- This program is free software: you can redistribute it and/or modify it
-- under the terms of the GNU General Public License as published by the Free
-- Software Foundation, either version 3 of the License, or (at your option)
-- any later version.
--
-- This program is distributed in the hope that it will be useful, but WITHOUT
-- ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
-- FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for
-- more details.
--
-- You should have received a copy of the GNU General Public License along
-- with this program (the LICENSE file). If not, see
-- <https://www.gnu.org/licenses/>.
--
-- Shared pieces: chat messages and the safety switch. Every MapWise function
-- this addon replaces goes through ns.Replace. If one of ours errors, the skin
-- turns itself off: MapWise gets all its own functions and colours back, and
-- chat gets one line saying why. MapWise keeps working either way.

local ADDON, ns = ...

ns.ADDON = ADDON
ns.dead = false
ns.undo = {} -- functions that hand a piece back to MapWise, newest last

function ns.Print(msg)
    print("|cff8fb8ffMapWise Daylight Skin|r: " .. tostring(msg))
end

function ns.IsSecret(x)
    return type(issecretvalue) == "function" and issecretvalue(x) == true
end

local function pack(...)
    return { n = select("#", ...), ... }
end

-- Turns the skin off for this session and gives MapWise its look back.
function ns.Fail(why)
    if ns.dead then return end
    ns.dead = true
    for i = #ns.undo, 1, -1 do pcall(ns.undo[i]) end
    ns.undo = {}
    if ns.Controls and ns.Controls.RepaintAll then pcall(ns.Controls.RepaintAll) end
    ns.Print("turned off for this session, MapWise keeps its own look. Reason: " .. tostring(why))
end

-- Puts fn in place of owner[key]. fn is called as fn(original, ...).
-- While the skin is off, or right after fn errors, MapWise's own function runs.
function ns.Replace(owner, key, fn)
    local original = owner[key]
    if type(original) ~= "function" then return false end
    local mine
    mine = function(...)
        if ns.dead then return original(...) end
        local result = pack(pcall(fn, original, ...))
        if result[1] then return unpack(result, 2, result.n) end
        ns.Fail(result[2])
        return original(...)
    end
    owner[key] = mine
    ns.undo[#ns.undo + 1] = function()
        -- Only if nobody replaced it after us.
        if owner[key] == mine then owner[key] = original end
    end
    return true
end
