--|> INIT
-- 📌 Loads saved options or applies defaults.
-- 📌 Checks for database changes and applies updates when needed.
-- 📌 Loads player data.
---------------------------------------------------------------------------------------------------
local ADDON_NAME, NS = ...

-- ⬆️ Upvalues
local GetUnitName = GetUnitName
local GetRealmName = GetRealmName
local UnitFactionGroup = UnitFactionGroup
local GetAddOnMetadata = GetAddOnMetadata
local UnitGUID = UnitGUID
local UnitLevel = UnitLevel
local gsub = gsub
local select = select

-- ⬆️ AceLocale support
local AceLocale = LibStub("AceLocale-3.0")

--: Build Addon Global
_G.WorldPVP = _G.WorldPVP or LibStub("AceAddon-3.0"):NewAddon("WorldPVP", "AceConsole-3.0", "AceEvent-3.0", "AceTimer-3.0")
WorldPVP.NS = NS -- WeizForever: lets companion addons reach the internals

--|> 📚 LIB SHARED MEDIA
---------------------------------------------------------------------------------------------------
local SM = LibStub:GetLibrary("LibSharedMedia-3.0")

--: Status Bars
SM:Register("STATUSBAR", "WorldPVP: StatusBar", [[Interface\Addons\WeizForever\Media\Textures\bar-default.tga]])
SM:Register("STATUSBAR", "WorldPVP: SolidStatus", [[Interface\BUTTONS\WHITE8X8]])

--: Backgrounds
SM:Register("BACKGROUND", "WorldPVP: #FFFFFF", [[Interface\BUTTONS\WHITE8X8]])
SM:Register("BACKGROUND", "WorldPVP: Bar-BG", [[Interface\Addons\WeizForever\Media\Textures\bar-default.tga]])

--: Borders
SM:Register("BORDER", "WorldPVP: Border", [[Interface\BUTTONS\WHITE8X8]])

--: Fonts
SM:Register("FONT", "Roboto Condensed", [[Interface\Addons\WeizForever\Media\Fonts\RobotoCondensed.ttf]])
SM:Register("FONT", "Roboto Condensed Bold", [[Interface\Addons\WeizForever\Media\Fonts\RobotoCondensed-Bold.ttf]])
SM:Register("FONT", "Roboto Condensed BoldItalic", [[Interface\Addons\WeizForever\Media\Fonts\RobotoCondensed-BoldItalic.ttf]])
SM:Register("FONT", "Accidental Presidency", [[Interface\Addons\WeizForever\Media\Fonts\AccidentalPresidency.ttf]])
SM:Register("FONT", "Accidental Presidency Italic", [[Interface\Addons\WeizForever\Media\Fonts\AccidentalPresidency-Italic.ttf]])

--: Sounds
SM:Register("SOUND", "WorldPVP: MLG Air Horn 1", [[Interface\Addons\WeizForever\Media\Sounds\airhorn-1.ogg]])
SM:Register("SOUND", "WorldPVP: Beep 1", [[Interface\Addons\WeizForever\Media\Sounds\beep-1.ogg]])
SM:Register("SOUND", "WorldPVP: Beep 2", [[Interface\Addons\WeizForever\Media\Sounds\beep-2.ogg]])
SM:Register("SOUND", "WorldPVP: Error 1", [[Interface\Addons\WeizForever\Media\Sounds\error-1.ogg]])
SM:Register("SOUND", "WorldPVP: Notice 1", [[Interface\Addons\WeizForever\Media\Sounds\notice-1.ogg]])
SM:Register("SOUND", "WorldPVP: Notice 2", [[Interface\Addons\WeizForever\Media\Sounds\notice-2.ogg]])
SM:Register("SOUND", "WorldPVP: Notice 3", [[Interface\Addons\WeizForever\Media\Sounds\notice-3.ogg]])
SM:Register("SOUND", "WorldPVP: Warning 1", [[Interface\Addons\WeizForever\Media\Sounds\warning-1.ogg]])
SM:Register("SOUND", "WorldPVP: Warning 2", [[Interface\Addons\WeizForever\Media\Sounds\warning-2.ogg]])
SM:Register("SOUND", "WorldPVP: Warning 3", [[Interface\Addons\WeizForever\Media\Sounds\warning-3.ogg]])
SM:Register("SOUND", "WorldPVP: Warning 4", [[Interface\Addons\WeizForever\Media\Sounds\warning-4.ogg]])

-- ⬅️ Get Player Info
----------------------------------------------------------------
local function GetPlayerInfo()
    NS.Player = NS.Player or {}
    NS.Player.GUID = UnitGUID("player")
    NS.Player.Name = GetUnitName("player")
    NS.Player.Faction = select(1, UnitFactionGroup("player"))
    NS.Player.Level = UnitLevel("player")
    NS.Player.FromRealm = GetRealmName()
    NS.Player.FromSubRealm = gsub(NS.Player.FromRealm, "[%s%-]", "")
    NS.PlayerRealm = NS.Player.FromSubRealm
end

-- ⬅️ Get Addon Info
----------------------------------------------------------------
local function SetAddonInfo()
    -- 从 Database.lua 获取数据库版本号
    WorldPVP.Database_Version = NS.DATABASE_VERSION
    WorldPVP.Addon_Version = GetAddOnMetadata(ADDON_NAME, "Version")
end

-- ✨ Initialize
----------------------------------------------------------------
function WorldPVP.OnInitialize()
    -- Initialization starting
    NS.addonInitializing = true

    -- Player and Addon settings loading
    GetPlayerInfo()
    SetAddonInfo()



    -- Database (需要先加载数据库,因为CreateInterfaceOptions依赖NS.profileDB)
    NS.LoadDB()

    -- Bindings and Interface Options
    NS.SetupBindings()
    NS.CreateInterfaceOptions()
    
    -- 初始化字体
    if WorldPVP_InitializeFonts then
        WorldPVP_InitializeFonts()
    end
    
    -- 初始化本地化（在插件完全初始化后）
    NS.L = AceLocale:GetLocale("WorldPVP")
    
    NS.InitializeAlerts()

    if NS.Options.Crosshair.Enabled then
        NS.Crosshair.Enable()
    else
        NS.Crosshair.Disable()
    end

    -- 初始化KOS功能
    if NS.KOS then
        NS.KOS.Enable()
    end
    
    -- 初始化GameTooltip KOS功能
    if NS.KOSGameTooltipInit then
        NS.KOSGameTooltipInit()
    end
    
    -- 初始化胜负功能（仅当选项开启时注册事件）
    if NS.WinLose and NS.Options.KOS.WinLoseEnabled then
        NS.WinLose.Enable()
    end
    
    -- 初始化雷达功能
    if WorldPVPRadar then
        if not WorldPVPRadar.initialized then
            WorldPVPRadar:Initialize()
            WorldPVPRadar.initialized = true
        end
        if NS.Options.Bars.ShowRadar then
            -- 从数据库中读取保存的参数
            local savedRange = WorldPVPRadarDB and WorldPVPRadarDB.Range or 43
            local savedThreshold = WorldPVPRadarDB and WorldPVPRadarDB.RedCircleNumPlayers or 1
            WorldPVPRadar:Show(savedRange, nil, true, savedThreshold)
        else
            WorldPVPRadar:Hide(true)
        end
    end
end
