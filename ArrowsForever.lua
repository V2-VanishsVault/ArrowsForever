----------------------------------------------------------------------
--  Arrows Forever 2.0.0                                        --
--  Dream Arrows Classic, for WoW retail, Forever and Classic       --
----------------------------------------------------------------------
--                                                                  --
--  01:SetUp    02:Minimap    03:World Map    04:Commands    05:Events
--                                                                  --
----------------------------------------------------------------------

----------------------------------------------------------------------
--  AF01: SetUp                                                    --
----------------------------------------------------------------------
local addonName, ns = ... -- ns is shared with the integration files
local TEXTURE_ROOT = "Interface\\AddOns\\" .. addonName .. "\\arrows\\"

local COLORS = { "amethyst", "aquamarine", "citrine", "gold", "jade", "obsidian", "ruby", "silver" }
local STYLES = { "arrow", "hollow", "orb", "tear", "3d" }
local MIN_SIZE, MAX_SIZE = 1, 40

-- Art sets, one folder each under arrows\. The Classic set is the original
-- .blp art (no extension in the path); the others are .png.
local THEMES = { "classic", "blizzard", "ellesmere" }
local THEME_EXT = { classic = "", blizzard = ".png", ellesmere = ".png" }
local THEME_NAMES = { classic = "Classic/Forever", blizzard = "Blizzard (retail)", ellesmere = "EllesmereUI" }

local DEFAULTS = {
    theme = "auto",     -- "auto" follows EllesmereUI's style, else one of THEMES
    color = "silver",
    style = "orb",
    size = 20,          -- minimap arrow
    wsize = 30,         -- world map arrow
    showWorldArrow = true,
}

-- Every arrow texture is a 256x256 canvas with the arrow drawn at one of
-- 40 scales, so the on-screen box stays fixed and the texture picks the size.
-- Used only by the minimap overlay fallback; tune in game if needed.
local MINIMAP_OVERLAY_SIZE = 64

local db -- ArrowsForeverDB, set on ADDON_LOADED

local function Print(msg)
    print("|cFF0099FFArrows Forever:|r " .. msg)
end

local function Contains(list, value)
    for _, v in ipairs(list) do
        if v == value then return true end
    end
    return false
end

-- EllesmereUI looks ("eui", "blizzard", "classic", "forever") to our themes.
local EUI_LOOK_TO_THEME = {
    eui = "ellesmere",
    blizzard = "blizzard",
    classic = "classic",
    forever = "classic",
}

-- The look EllesmereUI renders, or nil when it is not loaded or can't say.
local function EllesmereLook()
    local EUI = _G.EllesmereUI
    if type(EUI) ~= "table" then return nil end

    -- Public: one look for every styled surface, false when they differ.
    if type(EUI.RenderedLook) == "function" then
        local ok, look = pcall(EUI.RenderedLook)
        if ok and type(look) == "string" then return look end
    end

    -- Mixed looks: follow EllesmereUI's minimap, since that's where our
    -- arrow lives. These are internal names, so guard every step.
    local reg = EUI._ModuleNS
    local minimapNS = type(reg) == "table" and reg.EllesmereUIMinimap
    local getStyle = type(minimapNS) == "table" and minimapNS.MinimapStyle
    if type(getStyle) == "function" then
        local ok, look = pcall(getStyle)
        if ok and look == "blizzard" and EUI.IS_FOREVER and type(minimapNS.MinimapForever) == "function" then
            local okF, fv = pcall(minimapNS.MinimapForever)
            if okF and fv then look = "forever" end
        end
        if ok and type(look) == "string" then
            if look ~= "blizzard" and look ~= "classic" and look ~= "forever" then look = "eui" end
            return look
        end
    end
    return nil
end

-- The art set in use: the user's pick, or with "auto" the one matching
-- EllesmereUI (Classic when EllesmereUI isn't installed).
local function ActiveTheme()
    if db.theme ~= "auto" then return db.theme end
    return EUI_LOOK_TO_THEME[EllesmereLook() or ""] or "classic"
end

local function TexturePath(size)
    local theme = ActiveTheme()
    return TEXTURE_ROOT .. theme .. "\\" .. db.style .. "\\" .. db.color .. "\\arrow" .. size .. THEME_EXT[theme]
end

----------------------------------------------------------------------
--  AF02: Minimap                                                  --
----------------------------------------------------------------------
-- Minimap:SetPlayerTexture was removed from the modern client (Patch
-- 12.0.7), which retail and WoW: Forever run on; Classic clients still have
-- it. Use it where it exists; otherwise draw our own arrow over the minimap
-- and turn it with the player's facing.
local HAS_SET_PLAYER_TEXTURE = Minimap and Minimap.SetPlayerTexture ~= nil

local overlayFrame, overlayTexture

local function IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

local function UpdateOverlayRotation()
    if not overlayTexture then return end

    local rotating = GetCVar and GetCVar("rotateMinimap") == "1"
    if rotating then
        -- With a rotating minimap the player always faces up.
        overlayTexture:SetRotation(0)
        overlayTexture:Show()
        return
    end

    local facing = GetPlayerFacing()
    if facing == nil or IsSecret(facing) then
        -- Facing is unavailable here (some instances and encounters).
        -- Hide ours so only the default arrow shows.
        overlayTexture:Hide()
        return
    end

    overlayTexture:SetRotation(facing)
    overlayTexture:Show()
end

local function CreateOverlay()
    if overlayFrame then return end

    overlayFrame = CreateFrame("Frame", nil, Minimap)
    overlayFrame:SetAllPoints(Minimap)
    overlayFrame:SetFrameLevel(Minimap:GetFrameLevel() + 10)

    overlayTexture = overlayFrame:CreateTexture(nil, "OVERLAY")
    overlayTexture:SetSize(MINIMAP_OVERLAY_SIZE, MINIMAP_OVERLAY_SIZE)
    overlayTexture:SetPoint("CENTER", Minimap, "CENTER", 0, 0)

    overlayFrame:SetScript("OnUpdate", UpdateOverlayRotation)
end

local function UpdateMinimapArrow()
    if not db then return end

    if HAS_SET_PLAYER_TEXTURE then
        Minimap:SetPlayerTexture(TexturePath(db.size))
        return
    end

    CreateOverlay()
    overlayTexture:SetTexture(TexturePath(db.size))
    UpdateOverlayRotation()
end

----------------------------------------------------------------------
--  AF03: World Map                                                --
----------------------------------------------------------------------
local playerPin -- the world map's UnitPositionFrame

local function FindPlayerPin()
    if playerPin then return playerPin end
    if not (WorldMapFrame and WorldMapFrame.dataProviders) then return nil end

    for dataProvider in pairs(WorldMapFrame.dataProviders) do
        local pin = dataProvider.pin
        if dataProvider.SetUnitPinSize and pin and pin.GetObjectType
            and pin:GetObjectType() == "UnitPositionFrame" then
            playerPin = pin
            break
        end
    end
    return playerPin
end

local function UpdateWorldMapArrow()
    if not db then return end

    local pin = FindPlayerPin()
    if not pin then return end -- map not ready yet; retried when it opens

    if pin.SetPinTexture then
        pin:SetPinTexture("player", TexturePath(db.wsize))
    end
    pin:SetAlpha(db.showWorldArrow and 1 or 0)
end

local worldMapHooked = false

local function HookWorldMap()
    if worldMapHooked or not WorldMapFrame then return end
    -- The map can rebuild its pins, so re-apply each time it opens.
    WorldMapFrame:HookScript("OnShow", UpdateWorldMapArrow)
    worldMapHooked = true
end

-- Integrations (TomTom, Zygor) add a function here to re-apply their
-- arrows when the theme, style or color changes.
ns.updaters = {}

local function UpdateAll()
    UpdateMinimapArrow()
    UpdateWorldMapArrow()
    if not db then return end
    for _, update in ipairs(ns.updaters) do
        local ok, err = pcall(update)
        if not ok then geterrorhandler()(err) end
    end
end

-- For the integration files, which load after this one.
ns.Print = Print
ns.TexturePath = function(size) return db and TexturePath(size) end
ns.UpdateAll = UpdateAll

-- The client can reset the arrows a few seconds after login, so apply
-- them again shortly after.
local function UpdateAllSoon()
    UpdateAll()
    C_Timer.After(1, UpdateAll)
    C_Timer.After(5, UpdateAll)
    C_Timer.After(10, UpdateAll)
end

----------------------------------------------------------------------
--  AF04: Commands                                                 --
----------------------------------------------------------------------
local USAGE = {
    help   = " /af help - show this help message",
    theme  = " /af theme [auto, " .. table.concat(THEMES, ", ") .. "] - pick the art set (auto follows EllesmereUI)",
    color  = " /af color [" .. table.concat(COLORS, ", ") .. "] - set the color of the arrows",
    size   = " /af size [1-40] - set the size of the minimap arrow (e.g. /af size 20)",
    style  = " /af style [" .. table.concat(STYLES, ", ") .. "] - set the style of the arrows",
    wsize  = " /af wsize [1-40] - set the size of the world map arrow (e.g. /af wsize 30)",
    toggle = " /af toggle [0-1] - show or hide the world map arrow (e.g. /af toggle 0 hides it)",
    flush  = " /af flush - re-apply the arrow textures",
    reset  = " /af reset - reset to the addon defaults",
}
local USAGE_ORDER = { "help", "theme", "color", "size", "style", "wsize", "toggle", "flush", "reset" }

local function Usage()
    Print("usage:")
    for _, key in ipairs(USAGE_ORDER) do
        print(USAGE[key])
    end
end

local function ParseSize(value, key)
    local n = tonumber(value)
    if value == nil then
        Print("missing required [" .. key .. "] parameter")
    elseif n == nil or n ~= math.floor(n) or n < MIN_SIZE or n > MAX_SIZE then
        Print(key .. " must be a whole number between " .. MIN_SIZE .. " and " .. MAX_SIZE)
    else
        return n
    end
    print(USAGE[key])
    return nil
end

local Commands = {}

function Commands.theme(value)
    if value == nil then
        local active = ActiveTheme()
        Print("theme is " .. db.theme .. (db.theme == "auto" and (", using " .. THEME_NAMES[active]) or ""))
        print(USAGE.theme)
        return
    end
    if value ~= "auto" and not Contains(THEMES, value) then
        Print("unknown theme '" .. tostring(value) .. "'")
        print(USAGE.theme)
        return
    end
    db.theme = value
    Print("theme set to " .. value .. " (" .. THEME_NAMES[ActiveTheme()] .. ")")
    UpdateAll()
end

function Commands.color(value)
    if not Contains(COLORS, value) then
        Print("unknown color '" .. tostring(value) .. "'")
        print(USAGE.color)
        return
    end
    db.color = value
    Print("arrow color set to " .. value)
    UpdateAll()
end

function Commands.style(value)
    if not Contains(STYLES, value) then
        Print("unknown style '" .. tostring(value) .. "'")
        print(USAGE.style)
        return
    end
    db.style = value
    Print("arrow style set to " .. value)
    UpdateAll()
end

function Commands.size(value)
    local n = ParseSize(value, "size")
    if not n then return end
    db.size = n
    Print("minimap arrow size set to " .. n)
    UpdateMinimapArrow()
end

function Commands.wsize(value)
    local n = ParseSize(value, "wsize")
    if not n then return end
    db.wsize = n
    Print("world map arrow size set to " .. n)
    UpdateWorldMapArrow()
end

function Commands.toggle(value)
    if value ~= "0" and value ~= "1" then
        Print("toggle value must be 0 or 1")
        print(USAGE.toggle)
        return
    end
    db.showWorldArrow = value == "1"
    Print("world map arrow " .. (db.showWorldArrow and "shown" or "hidden"))
    UpdateWorldMapArrow()
end

function Commands.flush()
    UpdateAll()
    Print("arrow textures re-applied")
end

function Commands.reset()
    for key, value in pairs(DEFAULTS) do
        db[key] = value
    end
    UpdateAllSoon()
    Print("reset to defaults")
end

local function SlashHandler(msg)
    local command, value = strsplit(" ", strtrim(msg or ""):lower(), 2)
    if value then value = strtrim(value) end

    local handler = Commands[command]
    if handler then
        handler(value)
    else
        Usage()
    end
end

SLASH_ARROWSFOREVER1 = "/af"
SLASH_ARROWSFOREVER2 = "/arrowsforever"
SlashCmdList["ARROWSFOREVER"] = SlashHandler

----------------------------------------------------------------------
--  AF05: Events                                                   --
----------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        if type(ArrowsForeverDB) ~= "table" then
            ArrowsForeverDB = {}
            Print("first run, using default settings. Type /af for options.")
        end
        db = ArrowsForeverDB
        for key, value in pairs(DEFAULTS) do
            if db[key] == nil then db[key] = value end
        end
        -- Repair anything a hand-edited or older file might hold.
        if not Contains(COLORS, db.color) then db.color = DEFAULTS.color end
        if not Contains(STYLES, db.style) then db.style = DEFAULTS.style end
        if db.theme ~= "auto" and not Contains(THEMES, db.theme) then db.theme = DEFAULTS.theme end
        for _, key in ipairs({ "size", "wsize" }) do
            local n = tonumber(db[key])
            if not n or n < MIN_SIZE or n > MAX_SIZE then db[key] = DEFAULTS[key] end
        end
    elseif event == "ADDON_LOADED" and arg1 == "Blizzard_WorldMap" then
        -- In case the world map loads on demand after login.
        HookWorldMap()
        UpdateWorldMapArrow()
    elseif event == "PLAYER_LOGIN" then
        HookWorldMap()
        UpdateAllSoon()
    end
end)
