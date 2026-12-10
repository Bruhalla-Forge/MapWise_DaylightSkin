-- MapWise's buttons, inputs, list rows, tabs, panels and headers in Daylight
-- UI's look.
--
-- MapWise draws every control through one painter, MapWiseAPI.ControlSkin. Each
-- control holds nine textures (controlSkin.parts) that MapWise fills from its
-- iron atlas. We replace the painter's Set, Resize and Paint with our own, which
-- fill the same nine textures with flat Daylight colours instead: part 5 is the
-- surface and the eight around it a one-pixel outline. The map canvas is never
-- touched.
--
-- One exception, the ring: MapWise's outer border sits 8 px outside the map
-- area. Its four edge parts are filled in Daylight's window colour across the
-- whole strip, and Shell.lua lays Daylight's window shell over it. The corner
-- parts stay clear, so the shell's rounded corners aren't squared off.
--
-- MapWise's own text colours (MapWiseAPI.ModernSkin.colors) are swapped for
-- Daylight's, and new MapWise text gets the player's Daylight font (Text.lua).

local _, ns = ...

local Controls = {}
ns.Controls = Controls

local API = DaylightUI and DaylightUI.API
local A, S, T
local ink, card = {}, {} -- Daylight's text colours and surface colours

-- The nine parts, numbered as MapWise lays them out: row by row from the top left.
local TOPLEFT, TOP, TOPRIGHT, LEFT, CENTER, RIGHT, BOTTOMLEFT, BOTTOM, BOTTOMRIGHT = 1, 2, 3, 4, 5, 6, 7, 8, 9

-- What this needs from MapWise and Daylight UI. Returns the name of the first
-- missing piece, or nil when everything is there.
function Controls.Check()
    if type(API) ~= "table" then return "DaylightUI.API" end
    for _, name in ipairs({ "Accent", "Colors", "CardColors", "Font", "GetSetting", "Skin", "PaintAccent" }) do
        if type(API[name]) ~= "function" then return "DaylightUI.API." .. name end
    end
    local mw = _G.MapWiseAPI
    if type(mw) ~= "table" then return "MapWiseAPI" end
    local skin = mw.ControlSkin
    if type(skin) ~= "table" then return "MapWiseAPI.ControlSkin" end
    for _, name in ipairs({ "Set", "Resize", "Paint" }) do
        if type(skin[name]) ~= "function" then return "ControlSkin:" .. name end
    end
    if type(mw.Theme) ~= "table" or type(mw.Theme.Text) ~= "function" then return "Theme:Text" end
    local colors = type(mw.ModernSkin) == "table" and mw.ModernSkin.colors
    if type(colors) ~= "table" then return "ModernSkin.colors" end
    for _, name in ipairs({ "background", "panel", "gold", "heading", "text", "muted", "border" }) do
        if type(colors[name]) ~= "table" then return "ModernSkin.colors." .. name end
    end
    return nil
end

---------------------------------------------------------------------------
-- Colours
---------------------------------------------------------------------------

local function refreshPalette()
    ink = API.Colors()
    card = API.CardColors()
end

local function rgba(c, a)
    return { c[1], c[2], c[3], a or c[4] or 1 }
end

local function accent(a)
    local r, g, b = API.Accent()
    return { r, g, b, a or 1 }
end

-- c moved toward the accent by t (0 = c, 1 = the accent), fully opaque.
local function towardAccent(c, t)
    local r, g, b = API.Accent()
    return { c[1] + (r - c[1]) * t, c[2] + (g - c[2]) * t, c[3] + (b - c[3]) * t, 1 }
end

-- The role MapWise gave a surface. Read from the fields MapWise sets on its
-- own controls: controlSkin.hollow, classicRole, label, skinNormal.
local function kindOf(f)
    local skin = f.controlSkin
    if A and A.UI and f == A.UI.classicOuterBorder then return "ring" end
    if skin and skin.hollow then return "outer" end
    if type(f.classicRole) == "string" then return f.classicRole end
    if f.label then return f.skinNormal == "row" and "list" or "secondary" end
    if skin and skin.state == "input" then return "input" end
    return "panel"
end

-- The surface and outline colours for a kind in a state; nil = not drawn.
local function look(kind, state)
    local edge = rgba(card.cardEdge)
    if kind == "panel" then return rgba(card.window), edge end
    if kind == "header" then return rgba(card.sidebar), edge end
    if kind == "ring" then return nil, rgba(card.window) end
    if kind == "outer" or kind == "rim" then return nil, edge end
    if kind == "input" or kind == "inset" then return rgba(card.stage), edge end
    if kind == "link" then
        if state == "hover" then return accent(0.10), nil end
        if state == "selected" or state == "pressed" then return accent(0.16), nil end
        return nil, nil
    end
    if kind == "list" then
        if state == "selected" then return accent(0.16), accent(0.55) end
        if state == "pressed" then return { 1, 1, 1, 0.09 }, nil end
        if state == "hover" then return { 1, 1, 1, 0.06 }, nil end
        return nil, nil
    end
    -- Buttons: secondary, tab, primary, and any kind MapWise adds later.
    if state == "disabled" then return rgba(card.control, 0.5), rgba(card.cardEdge, 0.5) end
    if kind == "primary" then
        if state == "pressed" then return towardAccent(card.control, 0.25), accent() end
        if state == "hover" then return towardAccent(card.control, 0.5), accent() end
        return towardAccent(card.control, 0.35), accent()
    end
    if state == "selected" then return towardAccent(card.control, 0.28), accent() end
    if state == "pressed" then return rgba(card.card), accent() end
    if state == "hover" then return rgba(card.controlHover), accent() end
    return rgba(card.control), edge
end

local function labelColor(kind, state)
    if state == "disabled" then return ink.OFF end
    if kind == "link" then
        if state == "hover" or state == "selected" then return accent() end
        return ink.TEXT
    end
    if kind == "primary" or state == "selected" or state == "hover" or state == "pressed" then
        return ink.VALUE
    end
    return ink.TEXT
end

---------------------------------------------------------------------------
-- The painter
---------------------------------------------------------------------------

local function clearBackdrop(f)
    -- MapWise's base theme paints a backdrop under each control; its own skin
    -- clears it the same way on every paint.
    if f.SetBackdropColor then
        f:SetBackdropColor(0, 0, 0, 0)
        f:SetBackdropBorderColor(0, 0, 0, 0)
    end
end

local function pixel(f)
    if PixelUtil and PixelUtil.GetNearestPixelSize then
        local scale = f:GetEffectiveScale()
        if not ns.IsSecret(scale) and scale and scale > 0 then
            return PixelUtil.GetNearestPixelSize(1, scale, 1)
        end
    end
    return 1
end

-- Lays out the nine parts: one-pixel corners, edges between them, and the
-- surface inside (or under the whole frame when there's no outline). Each
-- edge and the surface hang from two points, so they follow the frame's size
-- by themselves; this only reruns when the pixel size or the inset changes.
local function place(skin, f, e, inset)
    local p = skin.parts
    local function corner(t, point)
        t:ClearAllPoints()
        t:SetPoint(point, f, point, 0, 0)
        t:SetSize(e, e)
    end
    local function span(t, a1, x1, y1, a2, x2, y2)
        t:ClearAllPoints()
        t:SetPoint(a1, f, a1, x1, y1)
        t:SetPoint(a2, f, a2, x2, y2)
    end
    corner(p[TOPLEFT], "TOPLEFT")
    corner(p[TOPRIGHT], "TOPRIGHT")
    corner(p[BOTTOMLEFT], "BOTTOMLEFT")
    corner(p[BOTTOMRIGHT], "BOTTOMRIGHT")
    span(p[TOP], "TOPLEFT", e, 0, "TOPRIGHT", -e, 0);            p[TOP]:SetHeight(e)
    span(p[BOTTOM], "BOTTOMLEFT", e, 0, "BOTTOMRIGHT", -e, 0);   p[BOTTOM]:SetHeight(e)
    span(p[LEFT], "TOPLEFT", 0, -e, "BOTTOMLEFT", 0, e);         p[LEFT]:SetWidth(e)
    span(p[RIGHT], "TOPRIGHT", 0, -e, "BOTTOMRIGHT", 0, e);      p[RIGHT]:SetWidth(e)
    span(p[CENTER], "TOPLEFT", inset, -inset, "BOTTOMRIGHT", -inset, inset)
end

-- How far MapWise put the ring outside the map area (8 px today), read from
-- its first anchor's offset.
local function ringWidth(f)
    local _, _, _, x = f:GetPoint(1)
    if type(x) == "number" and not ns.IsSecret(x) then
        x = math.abs(x)
        if x >= 1 and x <= 32 then return x end
    end
    return 8
end

local CORNER = { [TOPLEFT] = true, [TOPRIGHT] = true, [BOTTOMLEFT] = true, [BOTTOMRIGHT] = true }

local set -- defined below; resize and set call each other

local function resize(_, _, f)
    local skin = f.controlSkin
    if type(skin) ~= "table" or type(skin.parts) ~= "table" or #skin.parts < 9 then return end
    if not skin.dlOwned or skin.dlKind ~= kindOf(f) then return set(nil, S, f, skin.state) end
    clearBackdrop(f)
    local px = pixel(f)
    local ring = skin.dlKind == "ring"
    local e = ring and ringWidth(f) or px
    local inset = skin.dlEdge and e or 0
    if skin.dlPixel ~= e or skin.dlInset ~= inset then
        skin.dlPixel, skin.dlInset = e, inset
        place(skin, f, e, inset)
    end
    local w, h = f:GetWidth(), f:GetHeight()
    local sized = not ns.IsSecret(w) and not ns.IsSecret(h) and w > 0 and h > 0
    for i, t in ipairs(skin.parts) do
        local want = sized and ((i == CENTER and skin.dlFill)
            or (i ~= CENTER and skin.dlEdge and not (ring and CORNER[i]))) and true or false
        if t:IsShown() ~= want then t:SetShown(want) end
    end
end

set = function(_, _, f, state)
    local skin = f.controlSkin
    if type(skin) ~= "table" or type(skin.parts) ~= "table" or #skin.parts < 9 then return end
    state = state or skin.state or "normal"
    skin.state = state
    -- MapWise remembers what it drew last so it can skip a repaint. Forget it,
    -- so MapWise repaints in full if the skin ever hands the control back.
    skin.materialReady, skin.appliedRole, skin.layoutRole, skin.layoutEdge = nil, nil, nil, nil
    skin.width, skin.height, skin.failed = nil, nil, false
    if not skin.dlOwned then
        skin.dlOwned, skin.dlPixel = true, nil
        for _, t in ipairs(skin.parts) do
            if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end
        end
    end
    clearBackdrop(f)
    local kind = kindOf(f)
    local fill, edge = look(kind, state)
    skin.dlKind, skin.dlFill, skin.dlEdge = kind, fill ~= nil, edge ~= nil
    -- Every part gets a colour, clear when it isn't drawn: some MapWise views
    -- show all nine parts themselves, and none may keep the iron art.
    for i, t in ipairs(skin.parts) do
        local c = (i == CENTER) and fill or edge
        t:SetTexCoord(0, 1, 0, 1)
        if c then t:SetColorTexture(c[1], c[2], c[3], c[4]) else t:SetColorTexture(0, 0, 0, 0) end
        t:SetVertexColor(1, 1, 1, 1)
    end
    resize(nil, S, f)
    if kind == "ring" then ns.Shell.Attach(f) end
    -- MapWise is (re)building something: give its text Daylight's look next frame.
    ns.Text.Soon()
end

local function paint(_, _, b)
    local state = b.skinNormal or "normal"
    if b.IsEnabled and not b:IsEnabled() then state = "disabled"
    elseif b.skinPressed then state = "pressed"
    elseif b.selected then state = "selected"
    elseif b.skinHovered then state = "hover" end
    S:Set(b, state) -- through the painter's table, so our safety wrapper runs
    if b.label and b.label.SetTextColor then
        local c = labelColor(kindOf(b), state)
        if c then b.label:SetTextColor(c[1], c[2], c[3], 1) end
    end
    if b.activeLine then b.activeLine:Hide() end
end

-- New MapWise text: MapWise makes it (with its colours, now Daylight's), then
-- it gets the player's Daylight font at the size MapWise asked for.
local function text(original, theme, parent, size, heading)
    local fs = original(theme, parent, size, heading)
    if fs then ns.Text.Dress(fs) end
    return fs
end

---------------------------------------------------------------------------
-- MapWise's colour table
---------------------------------------------------------------------------

local function put(dst, src)
    if type(src) ~= "table" then return end
    dst[1], dst[2], dst[3], dst[4] = src[1], src[2], src[3], 1
end

-- MapWise reads these tables each time it colours something, so changing
-- them in place reaches all of its code.
local function recolor(colors)
    put(colors.background, card.window)
    put(colors.panel, card.card)
    put(colors.border, card.cardEdge)
    put(colors.text, ink.TEXT)
    put(colors.heading, ink.TITLE or ink.VALUE)
    put(colors.muted, ink.LABEL)
    put(colors.gold, accent())
end

local function saveColors(colors)
    local saved = {}
    for name, c in pairs(colors) do
        if type(c) == "table" then saved[name] = { c[1], c[2], c[3], c[4] } end
    end
    ns.undo[#ns.undo + 1] = function()
        for name, c in pairs(saved) do
            local dst = colors[name]
            if type(dst) == "table" then dst[1], dst[2], dst[3], dst[4] = c[1], c[2], c[3], c[4] end
        end
    end
end

---------------------------------------------------------------------------
-- Controls made before the skin started
---------------------------------------------------------------------------

-- Visits frame and every frame under it. Stops at forbidden and protected
-- frames (the game's own secure pieces), and at hidden ones when shownOnly.
local function walk(frame, depth, visit, shownOnly)
    if depth > 20 or type(frame) ~= "table" or type(frame.GetChildren) ~= "function" then return end
    if frame.IsForbidden and frame:IsForbidden() then return end
    if frame.IsProtected and frame:IsProtected() then return end
    if shownOnly and not frame:IsShown() then return end
    visit(frame)
    for _, child in ipairs({ frame:GetChildren() }) do walk(child, depth + 1, visit, shownOnly) end
end
Controls.Walk = walk

-- MapWise's window: every panel, dock and control hangs from it. The map
-- canvas doesn't.
function Controls.Root()
    return A and A.UI and A.UI.frame
end

-- Repaints every MapWise control that already exists, through whichever
-- painter is in place (ours, or MapWise's after the skin turns off).
function Controls.RepaintAll()
    local root = Controls.Root()
    if not root then return end
    local painter = A.ControlSkin
    walk(root, 0, function(f)
        local skin = f.controlSkin
        if type(skin) ~= "table" then return end
        if f.label and f.IsEnabled then
            painter:Paint(f)
        else
            painter:Set(f, skin.state)
        end
    end)
end

---------------------------------------------------------------------------
-- DaylightUI's look changed (accent, theme, shell style...)
---------------------------------------------------------------------------

-- Controls still in the old colours, waiting for the window to open.
local stale = false

-- New colours for MapWise's colour table at once, and every control
-- repainted: now if the window is open, else as it next opens (CatchUp).
function Controls.Restyle()
    if not A then return end
    refreshPalette()
    recolor(A.ModernSkin.colors)
    local root = Controls.Root()
    if root and root:IsVisible() then
        stale = false
        Controls.RepaintAll()
        ns.Text.Soon()
    else
        stale = true
    end
end

-- From the window's OnShow (Text.lua).
function Controls.CatchUp()
    if not stale then return end
    stale = false
    Controls.RepaintAll()
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------

function Controls.Install()
    A = _G.MapWiseAPI
    S, T = A.ControlSkin, A.Theme
    refreshPalette()
    local colors = A.ModernSkin.colors
    saveColors(colors)
    recolor(colors)
    ns.Replace(S, "Set", set)
    ns.Replace(S, "Resize", resize)
    ns.Replace(S, "Paint", paint)
    ns.Replace(T, "Text", text)
    Controls.RepaintAll()
    ns.Text.Start()
end
