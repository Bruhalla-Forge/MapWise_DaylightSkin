-- Daylight UI's window shell around MapWise's window.
--
-- MapWise's outer border (the 8 px strip around the map area, Controls.lua's
-- "ring") gets a frame of our own laid over it, dressed with API.Skin: the
-- player's shell style (shadow, rounded corners, border and band), without a
-- background so the map shows through. Along its top runs the accent line
-- Daylight UI's windows have. Both are on our frame, so the skin turning off
-- just hides it. Daylight's default border is 8 px thick, the strip's width;
-- with a thinner border the strip's Daylight window colour (Controls.lua)
-- shows inside it.

local _, ns = ...

local Shell = {}
ns.Shell = Shell

local API = DaylightUI and DaylightUI.API

local OPTS = { window = true, noBackground = true }
local LINE_X, LINE_Y, LINE_ALPHA = 6, 2, 0.7 -- in from the sides, down from the top

local hosts = setmetatable({}, { __mode = "k" }) -- MapWise's ring frame -> our frame
local watching = false

local function paintLine(host)
    API.PaintAccent(host.line, LINE_ALPHA)
end

local function dress(host)
    if ns.dead then return end
    API.Skin(host, OPTS)
    paintLine(host)
end

-- Lays our frame over MapWise's ring, once per ring.
function Shell.Attach(ring)
    if ns.dead or hosts[ring] then return end
    if not watching then
        watching = true
        ns.undo[#ns.undo + 1] = function()
            for _, h in pairs(hosts) do h:Hide() end
        end
    end
    local host = CreateFrame("Frame", nil, ring)
    host:SetAllPoints(ring)
    -- The shell sits one level under the frame it dresses: two above the ring
    -- puts the shell over the ring's own colour, and the line over the shell.
    host:SetFrameLevel(ring:GetFrameLevel() + 2)
    host:EnableMouse(false)
    hosts[ring] = host

    local line = host:CreateTexture(nil, "ARTWORK")
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetHeight(API.LINE or 2)
    line:SetPoint("TOPLEFT", host, "TOPLEFT", LINE_X, -LINE_Y)
    line:SetPoint("TOPRIGHT", host, "TOPRIGHT", -LINE_X, -LINE_Y)
    host.line = line

    dress(host)
    -- API.Skin is laid out again after each resize, as its notes ask.
    host:SetScript("OnSizeChanged", function(self)
        local ok, err = pcall(dress, self)
        if not ok then ns.Fail(err) end
    end)
end

-- The player changed a look setting: the shell and the line again.
function Shell.Restyle()
    for _, host in pairs(hosts) do dress(host) end
end
