--|> SLASH COMMANDS
---------------------------------------------------------------------------------------------------
local ADDON_NAME, NS = ...

-- ⬆️ Upvalues
-----------------------------------------------------------
local print = print

--: Localize
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

-- : SLASH COMMANDS TABLE
-----------------------------------------------------------
NS.SlashCommands = {
  name = L["斜线命令"],
  order = -3,
  type = "group",
  args = {
    intro = {
      name = L["WorldPVP斜线命令"],
      type = "description",
      order = 1,
      cmdHidden = true
    },
    -- Config
    config = {
      name = L["设置"],
      desc = L["打开选项设置菜单"],
      type = "execute",
      func = function()
          NS.ToggleOptions()
      end,
      guiHidden = true,
      order = 2
    },
    -- Show
    show = {
      name = L["显示"],
      desc = L["显示WorldPVP主窗口"],
      type = "execute",
      order = 3,
      func = function()
          NS.Options.Window.Visible = true
          NS.SetWindowSettings()
      end,
      dialogHidden = true
    },
    -- Hide
    hide = {
      name = L["隐藏"],
      desc = L["隐藏WorldPVP主窗口"],
      type = "execute",
      order = 4,
      func = function()
          NS.Options.Window.Visible = false
          NS.SetWindowSettings()
      end,
      dialogHidden = true
    },
    -- Lock
    lock = {
      name = L["锁定"],
      desc = L["锁定/解锁主窗口的位置和尺寸"],
      type = "execute",
      order = 5,
      func = function()
          NS.CoreUI.ToggleLock()
      end,
      dialogHidden = true
    },
    -- Pin
    pin = {
      name = L["固定"],
      desc = L["固定/取消固定主窗口的位置"],
      type = "execute",
      order = 6,
      func = function()
          if NS.Options.Window.Locked then
              NS.PrintAddonMessage(
              L["主窗口当前 |cffff3838已被锁定|r，解锁后才能固定窗口"]
              )
          else
              NS.CoreUI.TogglePin()
          end
      end,
      dialogHidden = true
    },
    -- Crosshairs
    ch = {
      name = L["目标姓名版标记"],
      desc = L["开/关目标姓名版标记"],
      type = "execute",
      order = 7,
      func = function()
          if not NS.Options.Crosshair.Enabled then
              NS.Options.Crosshair.Enabled = true
              NS.Crosshair.Enable()
              NS.PrintAddonMessage(L["目标姓名版标记 is |cff37ff37已启用|r."])
          else
              NS.Options.Crosshair.Enabled = false
              NS.Crosshair.Disable()
              NS.PrintAddonMessage(L["目标姓名版标记 is |cffff3838已禁用|r."])
          end
      end,
      dialogHidden = true
    },
    -- Enable
    enable = {
      name = L["启用"],
      desc = L["启用WorldPVP插件"],
      type = "execute",
      order = 10,
      func = function()
          if WorldPVP.ENABLED then
              NS.PrintAddonMessage(L["WorldPVP已处于启用状态!"])
              return
          end
          WorldPVP:OnEnable()
          --NS.WarModeChanged()                   ----适配怀旧，无战争模式
          NS.PrintAddonMessage(L["插件启用!"])
      end,
      dialogHidden = true
    },
    -- Disable
    disable = {
      name = L["禁用"],
      desc = L["禁用WorldPVP插件"],
      type = "execute",
      order = 11,
      func = function()
          if not WorldPVP.ENABLED then
              NS.PrintAddonMessage(L["WorldPVP已处于禁用状态!"])
              return
          end
          WorldPVP:OnDisable()
          NS.PrintAddonMessage(L["插件禁用!"])
      end,
      dialogHidden = true
    },
    --!! RESETALL: RESETS EVERYTHING TO DEFAULT
    resetall = {
      cmdHidden = true,
      name = L["重置全部"],
      desc = L["重置全部选项和保存的玩家数据"],
      type = "execute",
      order = 61,
      func = function()
          NS.ResetAll()
      end
    },
    --!! RESET OPTIONS
    resetoptions = {
      cmdHidden = true,
      name = L["重置选项"],
      desc = L["重置全部选项，但不重置玩家数据"],
      type = "execute",
      order = 63,
      func = function()
          NS.ResetOptions()
      end
    },
    --!! RESET PLAYER DB
    resetPlayers = {
      cmdHidden = true,
      name = L["重置玩家数据库"],
      desc = L["清空玩家数据库，但不重置选项"],
      type = "execute",
      order = 64,
      func = function()
          NS.ResetPlayerDB()
      end
    },
    --!! RESET PLAYER DB
    debug = {
      cmdHidden = true,
      name = "debug",
      desc = L["开关debug"],
      type = "execute",
      order = 99,
      func = function()
          -- NS.DebugToggle()
          print("DEBUG DISABLED")
      end
    },
    -- Test Mode
    test = {
      name = "测试",
      desc = "切换测试模式 - 将友方玩家视为敌方玩家进行统计",
      type = "execute",
      order = 12,
      func = function()
          WorldPVP_ToggleTestMode()
      end,
      dialogHidden = true
    }
  }
}

-- ✅ Register Command
LibStub("AceConfig-3.0"):RegisterOptionsTable(ADDON_NAME .. " 命令", NS.SlashCommands, { "wpvp", "WorldPVP" })
 
--三喵：v14中添加，辅助快速测试重载界面
WorldPVP:RegisterChatCommand("rl", "ReloadUI")
function WorldPVP:ReloadUI()
    ReloadUI()
end