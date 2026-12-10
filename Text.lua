-- Every piece of text in MapWise's window in Daylight UI's font and colours.
--
-- MapWise sets fonts and colours in many places of its own, so instead of
-- following each one, a light pass looks over its window a few times a
-- second while the map is open. For each text it finds:
--   * the font becomes the player's Daylight font, with Daylight's outline and
--     shadow, at the size MapWise picked (left alone on a Russian client, where
--     MapWise picks a font with Cyrillic letters);
--   * MapWise's warm palette becomes Daylight's: gold headings white, cream
--     text soft white, tan and grey labels Daylight's tan, faded text "off".
--     Colours that mean something (red, green, blue, quality and class
--     colours, very dark text on paper) are left as they are, and so are the
--     labels of MapWise's buttons, which the painter in Controls.lua colours.
-- Only MapWise's own window is looked at: never the map canvas, never the
-- game's protected frames.

local _, ns = ...

local Text = {}
ns.Text = Text

local API = DaylightUI and DaylightUI.API

local INTERVAL = 0.4                      -- seconds between passes
local SHADOW_X, SHADOW_Y, SHADOW_A = 1, -1, 0.6

local dressed = setmetatable({}, { __mode = "k" }) -- text -> the font it had after we set ours
local painted = setmetatable({}, { __mode = "k" }) -- text -> the colour we last gave it
local ink = {}

local function russian()
    local mw = _G.MapWiseAPI
    return type(mw) == "table" and type(mw.Locale) == "table" and mw.Locale.code == "ruRU"
end

local function outline()
    local o = API.GetSetting("general", "textOutline")
    return type(o) == "string" and o or "OUTLINE"
end

---------------------------------------------------------------------------
-- Font
---------------------------------------------------------------------------

-- The player's Daylight font, outline and shadow on a font string or edit
-- box, keeping its size. Cheap when it already has them.
function Text.Dress(fs)
    if type(fs) ~= "table" or type(fs.GetFont) ~= "function" or russian() then return end
    local file, size, flags = fs:GetFont()
    if not file or not size or ns.IsSecret(file) or ns.IsSecret(size) then return end
    local want, o = API.Font(), outline()
    if not want then return end
    local wantKey = want .. "|" .. o
    local now = file .. "|" .. tostring(size) .. "|" .. tostring(flags)
    local last = dressed[fs]
    if last and last.want == wantKey and last.got == now then return end
    if file == want and (flags or "") == o then
        dressed[fs] = { want = wantKey, got = now }
        return
    end
    fs:SetFont(want, size, o)
    fs:SetShadowOffset(SHADOW_X, SHADOW_Y)
    fs:SetShadowColor(0, 0, 0, SHADOW_A)
    local f2, s2, o2 = fs:GetFont()
    dressed[fs] = { want = wantKey, got = tostring(f2) .. "|" .. tostring(s2) .. "|" .. tostring(o2) }
end

---------------------------------------------------------------------------
-- Colour
---------------------------------------------------------------------------

-- Hue (0-360), saturation and brightness of a colour.
local function hsv(r, g, b)
    local hi, lo = math.max(r, g, b), math.min(r, g, b)
    if hi <= 0 then return 0, 0, 0 end
    local d = hi - lo
    local h = 0
    if d > 0 then
        if hi == r then h = ((g - b) / d) % 6
        elseif hi == g then h = (b - r) / d + 2
        else h = (r - g) / d + 4 end
        h = h * 60
    end
    return h, d / hi, hi
end

-- The name of Daylight's colour (a key of API.Colors()) for one of
-- MapWise's, or nil to leave it. A name, so a theme change can repaint it.
local function daylightInk(r, g, b)
    local h, s, v = hsv(r, g, b)
    if v < 0.3 then return nil end                -- dark text, written for a light background
    local warm = h >= 25 and h <= 55
    if s < 0.15 then                              -- white and greys, MapWise's bluish greys too
        if v >= 0.97 then return nil end          -- white is already Daylight's title colour
        if v >= 0.85 then return "TEXT" end
        if v >= 0.6 then return "LABEL" end
        return "OFF"
    end
    if not warm then return nil end               -- a colour that means something
    if s >= 0.4 then                              -- gold: headings and names
        return v >= 0.85 and "TITLE" or "LABEL"
    end
    if v >= 0.85 then return "TEXT" end           -- cream
    if v >= 0.6 then return "LABEL" end           -- tan
    return "OFF"
end

local function near(c, r, g, b)
    return math.abs(c[1] - r) < 0.01 and math.abs(c[2] - g) < 0.01 and math.abs(c[3] - b) < 0.01
end

local function recolor(fs)
    if type(fs.GetTextColor) ~= "function" then return end
    local r, g, b, a = fs:GetTextColor()
    if type(r) ~= "number" or ns.IsSecret(r) or ns.IsSecret(g) or ns.IsSecret(b) then return end
    local last = painted[fs]
    local key
    if last and near(last, r, g, b) then
        -- Still ours: only a theme change gives its colour name a new value.
        local c = ink[last.key]
        if type(c) ~= "table" or near(c, r, g, b) then return end
        key = last.key
    else
        key = daylightInk(r, g, b)
    end
    local c = key and ink[key]
    if type(c) == "table" then
        fs:SetTextColor(c[1], c[2], c[3], a or 1)
        painted[fs] = { c[1], c[2], c[3], key = key }
    else
        painted[fs] = nil
    end
end

---------------------------------------------------------------------------
-- The pass
---------------------------------------------------------------------------

local function visit(f)
    -- A MapWise button's label is coloured by the painter, by its state.
    local label = type(f.controlSkin) == "table" and f.label or nil
    if f:GetObjectType() == "EditBox" then
        Text.Dress(f)
        recolor(f)
    end
    for _, region in ipairs({ f:GetRegions() }) do
        if region:GetObjectType() == "FontString" then
            Text.Dress(region)
            if region ~= label then recolor(region) end
        end
    end
end

function Text.Sweep()
    local root = ns.Controls.Root()
    if not root or not root:IsVisible() then return end
    ink = API.Colors()
    ns.Controls.Walk(root, 0, visit, true)
end

-- When passes run: right as the window opens, on the frame after MapWise
-- repaints any of its controls (Text.Soon, from the painter: MapWise rebuilds a
-- panel by repainting its controls, then sets their text the same frame), and
-- every INTERVAL seconds as a backup for text set without a repaint. Many
-- repaints in one frame ask for a single pass.
local ticker = CreateFrame("Frame")
local elapsed, due = 0, false
local hookedRoot = setmetatable({}, { __mode = "k" })

local function safeSweep()
    if ns.dead then return end
    local ok, err = pcall(Text.Sweep)
    if not ok then ns.Fail(err) end
end

function Text.Soon()
    due = true
end

-- Hooks the window's OnShow once (MapWise makes the window after it loads,
-- so this is checked on each tick until the window is there).
local function watchRoot()
    local root = ns.Controls.Root()
    if not root or hookedRoot[root] or type(root.HookScript) ~= "function" then return end
    hookedRoot[root] = true
    root:HookScript("OnShow", function()
        if ns.dead then return end
        -- A look change while the window was shut repaints its controls now.
        local ok, err = pcall(ns.Controls.CatchUp)
        if not ok then return ns.Fail(err) end
        safeSweep()
        due = true -- and again next frame, for what MapWise fills in after showing
    end)
end

function Text.Start()
    due = true -- the first pass on the next frame
    ticker:SetScript("OnUpdate", function(self, dt)
        if ns.dead then
            self:SetScript("OnUpdate", nil)
            return
        end
        elapsed = elapsed + dt
        if not due and elapsed < INTERVAL then return end
        elapsed, due = 0, false
        local ok, err = pcall(watchRoot)
        if not ok then return ns.Fail(err) end
        safeSweep()
        ns.Fixes.Tick() -- the quest log fix (Fixes.lua), safe on its own
    end)
end
