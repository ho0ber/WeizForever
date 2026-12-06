---------------------------------------------------------------------------------------------------
--|> CORE
---------------------------------------------------------------------------------------------------
local _, NS = ...
NS = NS or {}

--: 🆙 Upvalues
local CopyTable = CopyTable

--: Settings
WorldPVP.ENABLED = false
WorldPVP.TEST_MODE = false

--|> Addon Control Functions
---------------------------------------------------------------------------------------------------
--> Enable
function WorldPVP:OnEnable()
    if not WorldPVP.ENABLED then
        WorldPVP.ENABLED = true
        self:CancelAllTimers()
        NS.Options.Addon.Enabled = true
        NS.SetWindowSettings()
        NS.EnableEvents()
        self:ScheduleRepeatingTimer(NS.PulseEvent, 1)
    end
end

--> Disable <--------------------------------------------------------
function WorldPVP:OnDisable()
    if WorldPVP.ENABLED then
        WorldPVP.ENABLED = false
        self:CancelAllTimers()
        NS.DisableEvents()
        NS.ClearListData()
        NS.Options.Addon.Enabled = false
        NS.SetWindowSettings()
    end
end

-- ⚒️ Clear List Data
function WorldPVP_ClearListData()
    NS.ClearListData()
end

-- ⚒️ Toggle Window <--------------------------------------------------
function WorldPVP_ToggleWindows()
    if NS.Options.Addon.Enabled then
        NS.Options.Window.Visible = not NS.Options.Window.Visible
        NS.SetWindowSettings()
    end
end

-- ⚒️ Toggle Crosshair <-----------------------------------------------
function WorldPVP_ToggleCrosshair()
    NS.Crosshair.Toggle()
end

-- ⚒️ Reset All Customization <----------------------------------------
function NS.ResetAllCustomizations()
    NS.Options.Frames.Header = CopyTable(NS._DefaultOptions.profile.Options.Frames.Header)
    NS.Options.Frames.StatusPopUp = CopyTable(NS._DefaultOptions.profile.Options.Frames.StatusPopUp)
    NS.Options.Bars = CopyTable(NS._DefaultOptions.profile.Options.Bars)
    NS.Options.Frames.Scale = NS._DefaultOptions.profile.Options.Frames.Scale
    NS.Options.Frames.AutoScaleEnabled = NS._DefaultOptions.profile.Options.Frames.AutoScaleEnabled
    NS.Options.Frames.AutoScaleMultiplier = NS._DefaultOptions.profile.Options.Frames.AutoScaleMultiplier
    NS.Options.Frames.BackgroundColor = NS._DefaultOptions.profile.Options.Frames.BackgroundColor
    NS.Options.Frames.BorderColor = NS._DefaultOptions.profile.Options.Frames.BorderColor
    NS.CoreUI.Initialize()
end

-- ⚒️ Print Addon Message <--------------------------------------------
function NS.PrintAddonMessage(msg)
    (SELECTED_CHAT_FRAME or DEFAULT_CHAT_FRAME):AddMessage(
    "|TInterface/Addons/WeizForever/Media/WorldPVP_chat.tga:0|t " .. msg
    )
end

-- ⚒️ Test Mode Functions <-----------------------------------------------
function WorldPVP_ToggleTestMode()
    WorldPVP.TEST_MODE = not WorldPVP.TEST_MODE
    -- 切换瞬间清空友方统计：启用后友方将走敌方完整路径，禁用后避免残留计数
    NS.ClearFriendlyNearby()
    if WorldPVP.TEST_MODE then
        NS.PrintAddonMessage("测试模式 |cff37ff37已启用|r - 友方玩家将被视为敌方玩家")
    else
        NS.PrintAddonMessage("测试模式 |cffff3838已禁用|r")
    end
end

-- ⚒️ Bindings <-------------------------------------------------------
function NS.SetupBindings()
    local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")
    _G.BINDING_HEADER_WorldPVP = NS.Constants.AddonString
    _G.BINDING_NAME_WorldPVPTOGGLE = L["WorldPVP切换主窗口可见性（显示/隐藏）"]
    _G.BINDING_NAME_WorldPVPCLEARPLAYERLIST = L["WorldPVP清空玩家列表"]
    _G.BINDING_NAME_WorldPVPTOGGLECROSSHAIR = L["WorldPVP开/关目标姓名版标记"]
    _G.BINDING_NAME_WorldPVPTOGGLEKOSLIST = "Toggle KOS list"
end
