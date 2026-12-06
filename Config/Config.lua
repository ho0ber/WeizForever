---------------------------------------------------------------------------------------------------
--|> CONFIG
-- 📌 Slash Commands and Interface Options
---------------------------------------------------------------------------------------------------
local ADDON_NAME, NS = ...

--: ⬆️ Upvalues :--
local Settings_OpenToCategory = Settings.OpenToCategory
local SettingsPanel_CategoryList_ScrollBar = SettingsPanel.CategoryList.ScrollBar
local wipe = wipe

--|> CONFIG FUNCTIONS
--> RESET ALL
-----------------------------------------------------------
function NS.ResetAll()
    StaticPopup_Show("WorldPVP_CONFIRM_RESET_ALL")
end

--> RESET OPTIONS
-----------------------------------------------------------
function NS.ResetOptions()
    StaticPopup_Show("WorldPVP_CONFIRM_RESET_OPTIONS")
end

--> RESET PLAYER DB
-----------------------------------------------------------
function NS.ResetPlayerDB()
    StaticPopup_Show("WorldPVP_CONFIRM_RESET_PLAYER_DB")
end

--> TOGGLE OPTIONS
-----------------------------------------------------------
function NS.ToggleOptions()

    local AceConfigDialog = LibStub("AceConfigDialog-3.0")
    
    -- 检查AceConfigDialog窗口是否已打开
    if AceConfigDialog.OpenFrames[ADDON_NAME] then
        AceConfigDialog:Close(ADDON_NAME)
        return
    end
    
    if SettingsPanel:IsShown() then
        --SettingsPanel:Hide()
        HideUIPanel(GameMenuFrame)   --三喵：修复右键UI bug
        HideUIPanel(SettingsPanel)
    else
        if InCombatLockdown() then
            -- 战斗中无法使用Settings_OpenToCategory（受保护函数），直接使用AceConfigDialog打开菜单
            AceConfigDialog:SetDefaultSize(ADDON_NAME, 720, 640)
            AceConfigDialog:Open(ADDON_NAME)
        else
            -- 非战斗状态下优先使用Settings_OpenToCategory，如果失败则使用AceConfigDialog打开菜单
            local success = pcall(function()
                Settings_OpenToCategory("|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:16|tWeizForever")
            end)
            if not success then
                AceConfigDialog:SetDefaultSize(ADDON_NAME, 720, 640)
                AceConfigDialog:Open(ADDON_NAME)
            end
        end
        
        --InterfaceOptionsFrame_OpenToCategory("|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:16|tWeizForever") -- open options to ADDON_NAME
        --TODO: fix below -Meso
        --local _, max = SettingsPanel_CategoryList_ScrollBar:GetMinMaxValues() -- Get scrollbar min/max
        --SettingsPanel_CategoryList_ScrollBar:SetValue(max) -- Set scrollbar to max (top)
        --Settings_OpenToCategory(ADDON_NAME) -- open options again (wow bug workaround)  --三喵：尝试只打开一次，未出错
    end
end

-- addon compartment - toggle settings
function WorldPVP_AddonCompartmentOnClick(addonName, buttonName)
	NS.ToggleOptions()
end

--> VERSION UPGRADE CHECK
-----------------------------------------------------------
function NS.VersionUpgradeCheck()
    local currentVersion = WorldPVP.Database_Version
    local savedVersion = NS.Options.Database.VERSION

    -- 检查数据库版本是否需要升级
    if savedVersion and savedVersion ~= currentVersion then
        -- 版本升级：弹出重置对话框
        StaticPopup_Show("WorldPVP_UPGRADE_DB_RESET")
    elseif not savedVersion then
        -- 首次安装：savedVersion 为 nil
        -- 不需要做任何操作，CleanDB_SpecificDays 会自动初始化
    end

    -- 版本号会在 CleanDB_SpecificDays 中自动更新
end
