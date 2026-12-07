----------------------------------------------------------------------
--  Arrows Forever: TomTom                                          --
--  Adds an "Arrows Forever" theme to TomTom's waypoint arrow       --
--  (the Crazy Arrow). Pick it in TomTom's options: /tomtom, then   --
--  Waypoint Arrow > Themes.                                        --
----------------------------------------------------------------------
-- TomTom 4.x keeps its arrow themes in TomTom.CrazyArrowThemeHandler.
-- TomTom's README lists that table as internal, so every use is guarded:
-- if a TomTom update changes it, this file does nothing instead of
-- breaking TomTom.

local _, ns = ...

local TomTom = _G.TomTom
local handler = type(TomTom) == "table" and TomTom.CrazyArrowThemeHandler
if type(handler) ~= "table" or type(handler.RegisterCrazyArrowTheme) ~= "function" then
    return -- TomTom isn't loaded, or is too old/new for this integration
end

local THEME_KEY = "arrowsforever"
local THEME_NAME = "Arrows Forever"
local ARROW_SIZE = 40      -- largest art; TomTom's own scale option sizes it
local FRAME_SIZE = 80      -- the size TomTom's own themes give the arrow
local BOB_HEIGHT = 8       -- arrival arrow bounce, in pixels
local BOB_SPEED = 4

local theme = {}
local button        -- TomTom's arrow frame
local arriving = false
local bobTime = 0

local function Anchor(offsetY)
    local t = theme.arrowTexture
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", button, "TOPLEFT", 0, offsetY)
    t:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, offsetY)
end

local function ApplyTexture()
    local path = ns.TexturePath(ARROW_SIZE)
    if theme.arrowTexture and path then
        theme.arrowTexture:SetTexture(path)
        theme.arrowTexture:SetTexCoord(0, 1, 0, 1)
    end
end

-- TomTom calls these. Angles are in radians, counterclockwise, with 0
-- straight ahead, the same way TomTom's own themes get them.

function theme:ApplyTheme(frame)
    button = frame
    frame:SetSize(FRAME_SIZE, FRAME_SIZE)
    if not self.arrowTexture then
        self.arrowTexture = frame:CreateTexture(nil, "OVERLAY")
    end
    ApplyTexture()
    Anchor(0)
    self.arrowTexture:SetRotation(0)
    self.arrowTexture:Show()
end

function theme:RemoveTheme()
    if self.arrowTexture then
        self.arrowTexture:ClearAllPoints()
        self.arrowTexture:Hide()
    end
end

-- At the waypoint: the arrow turns to point down and bounces over it.
function theme:SwitchToArrivalArrow()
    arriving = true
    bobTime = 0
    if self.arrowTexture then self.arrowTexture:SetRotation(math.pi) end
end

function theme:ArrivalArrow_OnUpdate(elapsed)
    if not (self.arrowTexture and button) then return end
    bobTime = bobTime + elapsed
    Anchor(-math.abs(math.sin(bobTime * BOB_SPEED)) * BOB_HEIGHT)
end

function theme:SwitchToNavigationArrow()
    if arriving and self.arrowTexture and button then Anchor(0) end
    arriving = false
end

function theme:NavigationArrow_OnUpdate(_, angle)
    if self.arrowTexture and angle then self.arrowTexture:SetRotation(angle) end
end

function theme:SetDirection(angle)
    if self.arrowTexture and angle then self.arrowTexture:SetRotation(angle) end
end

-- Addons that take over ("hijack") the arrow can tint it.
function theme:SetColor(r, g, b, a)
    if self.arrowTexture then self.arrowTexture:SetVertexColor(r, g, b, a) end
end

function theme:ResetColor()
    if self.arrowTexture then self.arrowTexture:SetVertexColor(1, 1, 1, 1) end
end

local ok, err = pcall(handler.RegisterCrazyArrowTheme, handler, THEME_KEY, THEME_NAME, theme)
if not ok then
    geterrorhandler()(err)
    return
end

-- Re-texture the arrow when the Arrows Forever theme, style or color changes.
table.insert(ns.updaters, function()
    if handler.activeKey == THEME_KEY then ApplyTexture() end
end)
