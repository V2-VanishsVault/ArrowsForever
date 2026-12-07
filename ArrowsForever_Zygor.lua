----------------------------------------------------------------------
--  Arrows Forever: Zygor Guides                                    --
--  Adds an "Arrows Forever" skin to Zygor's waypoint arrow. Pick   --
--  it in Zygor's options, where you choose the arrow skin.         --
----------------------------------------------------------------------
-- Zygor registers its own arrow skins (Starlight, Stealth) with
-- ZGV.Pointer:AddArrowSkin and lists every registered skin in its options.
-- Zygor's skins draw the arrow from a sprite sheet of pre-turned frames;
-- this skin uses one Arrows Forever texture and turns it instead.
--
-- Checked against Zygor Guides Viewer retail 9.6 (ZygorGuidesViewer),
-- MoP Classic 8.1 (ZygorGuidesViewerClassicTBC) and Forever 1.6
-- (ZygorGuidesViewerForever): their Pointer.lua and Arrows\ code are the
-- same. Every Zygor name used here is checked first, so if a later Zygor
-- build differs this file does nothing instead of breaking Zygor. Zygor's
-- own files are never changed.

local _, ns = ...

local ZGV = _G.ZGV
local Pointer = type(ZGV) == "table" and ZGV.Pointer
local FrameBase = _G.ZygorGuidesViewerFrame_ArrowSkin_Mixin
local TEMPLATE = "ZygorGuidesViewerFrame_ArrowSkin_Template"

if type(Pointer) ~= "table" or type(Pointer.AddArrowSkin) ~= "function"
    or type(Pointer.ArrowSkins) ~= "table" or type(FrameBase) ~= "table"
    or type(FrameBase.ShowSpecial) ~= "function" then
    return -- Zygor isn't loaded, or is a build this file doesn't know
end

-- Zygor's options menu matches the saved skin id against skin names, so
-- the id and the name must be the same.
local SKIN_ID = "Arrows Forever"
local ARROW_SIZE = 40   -- largest art; Zygor's arrow scale option sizes it
local ARROW_FRAME = 50  -- Zygor's arrow frame is 50x50
local ARRIVED_SIZE = 40 -- Zygor's own "you're here" icon size

-- Zygor's skins also carry icons for other states (stairs, boat, flight,
-- waiting, error). Borrow those from Zygor's own Starlight skin.
local function BorrowIcons()
    local source = Pointer.ArrowSkins.Starlight
    if not (source and source.icons) then
        for _, other in pairs(Pointer.ArrowSkins) do
            if other.icons then source = other break end
        end
    end
    if not (source and source.icons) then return nil end
    local icons = {}
    for key, value in pairs(source.icons) do
        if type(value) == "table" then
            icons[key] = { value[1], value[2], value[3], value[4] }
        else
            icons[key] = value
        end
    end
    return icons
end

local icons = BorrowIcons()
if not icons then return end

-- The skin --------------------------------------------------------------
local skin = Pointer:AddArrowSkin(SKIN_ID, SKIN_ID)
skin.icons = icons
skin.features = { smooth = true } -- the turning texture suits Zygor's smoothing
-- No color gradient and no "precise" tint: the arrow keeps the art's colors.
skin.options = { template = TEMPLATE }

local function ArrowPath()
    return ns.TexturePath(ARROW_SIZE)
end

-- The arrow frame -------------------------------------------------------
-- Zygor's template gives the frame its parts (arrow, special icon, title
-- and distance text, animations); these methods replace the ones that
-- draw from a sprite sheet.
local FrameMixin = {}

function FrameMixin:SetupSprites()
    self.special:SetTexture(self.icons.file)
    self.special:Hide()
    self.arrow:Hide()
    self.arrow:SetSize(ARROW_FRAME, ARROW_FRAME)
    self.arrow.arrspecular:SetTexture(nil)
    self.arrow.arrspecular:Hide()
    self:ApplyArrowTexture()
end

function FrameMixin:ApplyArrowTexture()
    local path = ArrowPath()
    if not path then return end
    self.arrow.arr:SetTexture(path)
    self.arrow.arr:SetTexCoord(0, 1, 0, 1)
    if self.specialmode == "here" then
        self.special:SetTexture(path)
    end
end

-- angle_rad: 0 is straight ahead, counterclockwise, like GetPlayerFacing.
function FrameMixin:ShowTraveling(_, angle_rad)
    self.arrow:Show()
    self.special:Hide()
    self.title:Show()
    self.specialmode = nil
    self.arrow.arr:SetVertexColor(1, 1, 1) -- clears Zygor's red flash
    self.arrow.arr:SetRotation(angle_rad or 0)
end

function FrameMixin:ShowSpecial(spec)
    self.special:SetRotation(0)
    return FrameBase.ShowSpecial(self, spec)
end

-- At the waypoint: our arrow points down and bounces (Zygor's own
-- "here" animation) in place of Zygor's icon.
function FrameMixin:ShowArrived()
    self:ShowSpecial("here")
    local path = ArrowPath()
    if path and self.specialmode == "here" then
        self.special:SetTexture(path)
        self.special:SetTexCoord(0, 1, 0, 1)
        self.special:SetSize(ARRIVED_SIZE, ARRIVED_SIZE)
        self.special:SetRotation(math.pi)
    end
end

-- Zygor's "metal" option swaps in a specular sprite sheet; there is none here.
function FrameMixin:SetOption() end

-- Same as Zygor's own CreateFrame for skins, plus FrameMixin.
function skin:CreateFrame()
    if not self.frame then
        local frame = CreateFrame("BUTTON", nil, Pointer.ArrowFrameCtrl, TEMPLATE .. ",SecureHandlerStateTemplate")
        frame.skin_id = self.id
        frame.skin = self
        frame.options = self.options
        frame.icons = self.icons
        Mixin(frame, FrameMixin)
        frame:Setup()
        frame:SetAttribute("_onstate-combathide", "if newstate == 'show' then self:Show(); else self:Hide(); end")
        frame:SetSize(50, 50)
        self.frame = frame
    end
    return self.frame
end

-- Re-texture the arrow when the Arrows Forever theme, style or color changes.
table.insert(ns.updaters, function()
    if skin.frame then skin.frame:ApplyArrowTexture() end
end)
