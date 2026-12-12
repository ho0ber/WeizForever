---------------------------------------------------------------------------------------------------
--|> OPTIONS TABLE           ---------------三喵：做了接近完全的汉化，如有遗漏请告知我-----------------
---------------------------------------------------------------------------------------------------
local ADDON_NAME, NS = ...

--: 🆙 Upvalues :----------------------
local collectgarbage = collectgarbage
local GetCVarDefault = GetCVarDefault
local SecondsToTime = SecondsToTime
local SetCVar = SetCVar
local time = time
local tostring = tostring
local pairs = pairs
local type = type
local next = next
local tonumber = tonumber
local BreakUpLargeNumbers = BreakUpLargeNumbers
local Round = Round
local C_CVar_GetCVar = C_CVar.GetCVar
local C_Timer_After = C_Timer.After

--: Libs :-----------------------------
local SM = LibStub("LibSharedMedia-3.0")
local sounds = SM:List("sound")
local fonts = SM:List("font")
local statusBarTextures = SM:List("statusbar")
local AceGUI = LibStub("AceGUI-3.0")  --三喵：添加
local AceConfigDialog = LibStub("AceConfigDialog-3.0")  --三喵：添加

--: Localize
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--: Locals :---------------------------
local cVarVolumeLUT = {
  ["Master"] = "Sound_MasterVolume",
  ["SFX"] = "Sound_SFXVolume",
  ["Music"] = "Sound_MusicVolume",
  ["Ambience"] = "Sound_AmbienceVolume",
  ["Dialog"] = "Sound_DialogVolume"
}

--> Get Changelog Content <------------------------------------------
local GetChangelogContent = function()
    -- 直接读取全局变量 WorldPVP_ChangelogContent
    -- 这个变量在 changelog.lua 中定义
    local changelogContent = ""
    
    if WorldPVP_ChangelogContent then
        changelogContent = WorldPVP_ChangelogContent
    else
        changelogContent = L["更新历史加载失败\n请检查 changelog.lua 文件"]
    end
    
    -- 检查内容是否为空
    if changelogContent == "" then
        return L["|cffff4444更新历史内容为空|r"]
    end
    
    -- 格式化显示内容，添加颜色和格式
    local formattedContent = changelogContent:gsub("([^\n]+)\n", function(line)
        -- 版本标题行（包含版本号）
        if line:match("^[vV]%d+") or line:match("WorldPVP%.v%d+") or line:match("WorldPVP%.[%w]+%.v%d+") or line:match("^[%w%.]+%.v%d+") then
            return "|cffffa012" .. line .. "|r\n"
        -- 项目列表行（以数字开头）
        elseif line:match("^%d+\.") or line:match("^%- ") then
            return "  |cffffffff" .. line .. "|r\n"
        -- 分隔线
        elseif line:match("^%-+") then
            return "|cff888888" .. line .. "|r\n"
        -- 其他文本行
        else
            return "|cffcccccc" .. line .. "|r\n"
        end
    end)
    
    -- 处理gsub返回nil的情况
    if not formattedContent then
        return L["|cffff4444更新历史格式化失败|r"]
    end
    
    return formattedContent
end

---------------------------------------------------------------------------------------------------
--|> LOCAL FUNCTIONS <|----------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------

--> Get Sound Channel Volume <---------------------------------------
local GetSoundChannelVolume = function(channel)
    if channel and cVarVolumeLUT[channel] then
        if Round(C_CVar_GetCVar(cVarVolumeLUT[channel]) * 100) == 0 then
            return "  |cffff4444(0%, muted)|r"
        else
            return "  |cff4fe9ff" .. Round(C_CVar_GetCVar(cVarVolumeLUT[channel]) * 100) .. "|r |cff70edff%|r"
        end
    end
end

--> Validate option input <------------------------------------------
local ValidateNumeric = function(_, val)
    if val ~= nil and val ~= "" and not tonumber(val) then
        return false
    end
    return true
end

---------------------------------------------------------------------------------------------------
--|> INTERFACE OPTIONS / ACE3 OPTIONS TABLE <|-----------------------------------------------------
---------------------------------------------------------------------------------------------------

--> GENERAL GROUP <--------------------
---------------------------------------
local generalGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/general.tga:16|t  |cffffffff" .. L["总览"] .. "|r",
  type = "group",
  order = 1,
  args = {
    introGeneral = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/general.tga:20|t  |cffffffff" .. L["总览"] .. "|r",
      type = "header",
      order = 1,
      width = "full"
    },
    --: Options
    minimapIcon = {
      name = " |TInterface/Addons/WeizForever/Media/Icons/minimap_icon.tga:16|t  " .. L["显示小地图图标"],
      desc = L["显示或隐藏小地图图标"],
      type = "toggle",
      width = "full",
      order = 2,
      get = function()
          return NS.Options.LDB.minimap
      end,
      set = function(_, value)
          if value then
              LibStub("LibDBIcon-1.0"):Show(ADDON_NAME)
          else
              LibStub("LibDBIcon-1.0"):Hide(ADDON_NAME)
          end
          NS.Options.LDB.minimap = value
      end
    },
    spacer1 = {
      name = "",
      type = "description",
      order = 3,
      width = "full"
    },
    EnableBGs = {
      name = " |TInterface/Addons/WeizForever/Media/Icons/battlegrounds.tga:16|t  " .. L["在战场中启用"],
      desc = L["在战场中启用WorldPVP\n"] ..
          NS.ColorsLUT["info"]:WrapTextInColorCode(L["(本插件不是为战场而设计，但在战场中仍有效)"]),
      type = "toggle",
      order = 4,
      width = "full",
      get = function()
          return NS.Options.Addon.EnabledInBattlegrounds
      end,
      set = function(_, value)
          --: Double check that we were already disabled. If so, initialize addon again.
          NS.Options.Addon.EnabledInBattlegrounds = value
          NS.GetPVPZone()
      end
    },
    EnableArenas = {
      name = " |TInterface/Addons/WeizForever/Media/Icons/arena.tga:16|t  " .. L["在竞技场中启用"],
      desc = L["在竞技场中启用WorldPVP\n"] ..
          NS.ColorsLUT["info"]:WrapTextInColorCode(L["(本插件不是为竞技场而设计，但在竞技场中仍有效)"]),
      type = "toggle",
      order = 5,
      width = "full",
      get = function()
          return NS.Options.Addon.EnabledInArena
      end,
      set = function(_, value)
          --: Double check that we were already disabled. If so, initialize addon again.
          NS.Options.Addon.EnabledInArena = value
          NS.GetPVPZone()
      end
    },
    spacer2 = {
      name = "",
      type = "description",
      order = 6,
      width = "full"
    },
    DisabledInSanctuary = {
      name = " |TInterface/Addons/WeizForever/Media/Icons/sanctuary.tga:16|t  " .. L["在安全区中禁用"],
      desc = L["在安全区中禁用本插件的主要功能"],
      type = "toggle",
      width = "full",
      order = 7,
      get = function()
          return NS.Options.Addon.DisabledInSanctuary
      end,
      set = function(_, value)
          NS.Options.Addon.DisabledInSanctuary = value
          NS.GetPVPZone()
      end
    },
    spacer3 = {
      name = "\n",
      type = "description",
      order = 8,
      width = "full"
    },

--三喵：以下由区域性选项部分移入
    introMain = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/region.tga:20|t  |cffffffff" .. L["区域性选项"] .. "|r",
      type = "header",
      width = "full",
      order = 9
    },
    ConvertRussianDesc = {
      name = "|cffffa012 " .. L["转换字母：转换俄文字母为罗马字母"] .. "|r",
      type = "description",
      order = 10,
      width = "full"
    },
    ConvertRussianNames = {
      name = L["转换玩家名字"],
      desc = L["转换玩家名字中的俄文字母为罗马字母"],
      type = "toggle",
      order = 11,
      width = "full",
      get = function()
          return NS.Options.Region.ConvertRussianNames
      end,
      set = function(_, value)
          NS.Options.Region.ConvertRussianNames = value
      end
    },
    ConvertRussianGuilds = {
      name = L["转换公会名字"],
      desc = L["转换公会名字中的俄文字母为罗马字母"],
      type = "toggle",
      order = 12,
      width = "full",
      get = function()
          return NS.Options.Region.ConvertRussianGuilds
      end,
      set = function(_, value)
          NS.Options.Region.ConvertRussianGuilds = value
      end
    },
    spacer4 = {
      name = "\n",
      type = "description",
      order = 12.5,
      width = "full"
    },
    introPerformance = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/restart.tga:20|t  |cffffffff" .. L["性能优化选项"] .. "|r",
      type = "header",
      width = "full",
      order = 12.8
    },
    DisableRealTimeHealth = {
      name = " " .. L["关闭实时血量显示"],
      desc = L["关闭玩家条上的实时血量更新"] .. "\n" ..
          NS.ColorsLUT["info"]:WrapTextInColorCode(L["(可减轻性能负担)"]),
      type = "toggle",
      order = 13,
      width = "full",
      get = function()
          return NS.Options.Bars.DisableRealTimeHealth
      end,
      set = function(_, value)
          NS.Options.Bars.DisableRealTimeHealth = value
          if value then
              for _, barNum in pairs(NS.PlayersOnBars) do
                  if NS.CoreUI.Bar[barNum] then
                      NS.CoreUI.Bar[barNum]:SetValue(100)
                  end
              end
          end
      end
    },
    ClearPlayerDBOnClearList = {
      name = " " .. L["点击\"清空列表\"按钮时也清除历史玩家数据"],
      desc = L["点击\"清空列表\"按钮时同时清除所有历史玩家数据"] .. "\n" ..
          NS.ColorsLUT["warning"]:WrapTextInColorCode(L["(KOS列表数据不会被清除)"]),
      type = "toggle",
      order = 14,
      width = "full",
      get = function()
          return NS.Options.Bars.ClearPlayerDBOnClearList
      end,
      set = function(_, value)
          NS.Options.Bars.ClearPlayerDBOnClearList = value
      end
    },
    DisablePlayerDBPersistence = {
      name = " " .. L["禁用历史数据存储+开启动态内存管理"],
      desc = L["禁用历史玩家数据的持久化存储并开启动态内存管理，大幅提升大规模长时间PVP战斗性能"] .. "\n" ..
          L["(玩家条颜色、等级、公会、职业统计等功能不受影响)"] .. "\n" ..
          NS.ColorsLUT["info"]:WrapTextInColorCode(L["(KOS列表数据始终会被持久化保存)"]) .. "\n" ..
          NS.ColorsLUT["warning"]:WrapTextInColorCode(L["(切换此选项需要重载界面才能生效)"]),
      type = "toggle",
      order = 14.5,
      width = "full",
      get = function()
          return NS.Options.Database.DisablePersistence
      end,
      set = function(_, value)
          NS.Options.Database.DisablePersistence = value
      end
    },
    spacer5 = {
      name = "\n",
      type = "description",
      order = 15,
      width = "full"
    },
    introOther = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/toolbox.tga:20|t  |cffffffff" .. L["其他"] .. "|r",
      type = "header",
      width = "full",
      order = 16
    },
    ShowRadar = {
      name = " " .. L["启用 雷达"],
      type = "toggle",
      order = 18,
      width = "full",
      get = function()
          return NS.Options.Bars.ShowRadar
      end,
      set = function(_, value)
          NS.Options.Bars.ShowRadar = value
          if WorldPVPRadar then
              if value then
                  -- 从数据库中读取保存的参数
                  local savedRange = WorldPVPRadarDB and WorldPVPRadarDB.Range or 43
                  local savedThreshold = WorldPVPRadarDB and WorldPVPRadarDB.RedCircleNumPlayers or 1
                  WorldPVPRadar:Show(savedRange, nil, true, savedThreshold)
              else
                  WorldPVPRadar:Hide(true)
              end
          end
      end
    },

    spacer6 = {
      name = "\n",
      type = "description",
      order = 19,
      width = "full"
    },



    -----------------三喵：适配WLK

    --[[DisabledWhenWarmodeOff = {
      name = " |TInterface/Addons/WeizForever/Media/Icons/warmode.tga:16|t  Disable addon when War Mode is turned off",
      desc = "Disables the addon's main functions when you have War Mode off",
      type = "toggle",
      order = 40,
      width = "full",
      get = function()
          return NS.Options.Addon.DisabledWhenWarmodeOff
      end,
      set = function(_, value)
          NS.Options.Addon.DisabledWhenWarmodeOff = value
          NS.GetPVPZone()
      end
    },
    WarModeSpecifics = {
      name = "War Mode Specifics",
      type = "group",
      inline = true,
      order = 50,
      args = {
        -- Disable in Sanctuaries
        DisabledWhenWarmodeOffSanctuaries = {
          name = " Remain disabled in Sanctuaries while WM of off",
          desc = "Disables the addon's main functions when you have War Mode off in Sanctuaries as well as PVP World Zones",
          type = "toggle",
          order = 1,
          width = "full",
          get = function()
              return NS.Options.Addon.DisabledWhenWarmodeOffSanctuaries
          end,
          set = function(_, value)
              NS.Options.Addon.DisabledWhenWarmodeOffSanctuaries = value
              NS.GetPVPZone()
          end,
          disabled = function()
              return not NS.Options.Addon.DisabledWhenWarmodeOff
          end
        }
      }
    }]]
  }
}

--> MAIN WINDOW GROUP <----------------
---------------------------------------
local numBars = nil
local MainWindowGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/mainWindow.tga:16|t  |cffffffff" .. L["窗口"] .. "|r",
  type = "group",
  order = 10,
  args = {
    introMain = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/mainWindow.tga:20|t  |cffffffff" .. L["窗口"] .. "|r",
      type = "header",
      order = 1,
      width = "full"
    },
    Visible = {
      name = " " .. L["显示主窗口"],
      desc = L["显示主窗口"],
      type = "toggle",
      order = 2,
      width = "full",
      get = function()
          return NS.Options.Window.Visible
      end,
      set = function(_, value)
          NS.Options.Window.Visible = value
          NS.SetWindowSettings()
      end
    },
    AutoResize = {
      name = " " .. L["自动调整窗口尺寸"],
      desc = L["根据侦测到的玩家数量自动调整窗口尺寸"],
      type = "toggle",
      order = 3,
      width = "full",
      get = function()
          return NS.Options.Frames.AutoResize
      end,
      set = function(_, value)
          NS.Options.Frames.AutoResize = value
          if value then
              NS.AutoResize()
          end
      end
    },
    ShowPlayerTooltips = {
      name = " " .. L["玩家鼠标提示"],
      desc = L["当鼠标悬停在列表中的玩家上时，显示鼠标提示，为你提供更多的信息"],
      type = "toggle",
      order = 4,
      width = "full",
      get = function()
          return NS.Options.Frames.PlayerTooltips
      end,
      set = function(_, value)
          NS.Options.Frames.PlayerTooltips = value
      end
    },

--  }
--}

--> CUSTOMIZE GROUP <------------------
---------------------------------------
--[[local customizeGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/theme.tga:16|t  |cffffffff界面自定义|r",
  type = "group",
  order = 11,
  childGroups = "tab",
  args = {]]
    intro = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/theme.tga:20|t  |cffffffff" .. L["界面自定义"] .. "|r",
      type = "header",
      order = 5,
      width = "full"
    },
    ResetCustomization = {
      type = "execute",
      name = L["重置"],
      desc = L["重置所有自定义选项为默认值"],
      width = "full",
      order = 6,
      func = function()
          StaticPopup_Show("WorldPVP_CONFIRM_RESET_CUSTOMIZATIONS")
      end
    },
    --> Scale -13
    --[[ScaleGroup = {
      name = "缩放比例",
      type = "group",
      order = 13,
      args = {]]
    ManualScale = {
      name = L["主窗口缩放比例|cffffffff(使用后窗口尺寸可能会有问题，慎用)|r"],
      desc = L["手动调节主窗口的比例"],
      type = "range",
      order = 7,
      width = "full",
      min = 0.1,
      max = 8,
      step = 0.01,
      validate = ValidateNumeric,
      get = function()
          return NS.Options.Frames.Scale
      end,
      set = function(_, value)
          NS.Options.Frames.Scale = value
          NS.ScaleMainWindow()
      end
    --    }
    --  }
    },
    --> Bars -12
    --[[BarsGroup = {
      name = "玩家条",
      type = "group",
      order = 12,
      args = {]]
    BarHeight = {
      name = L["玩家条高"],
      desc = L["更改玩家条的高度"],
      width = "full",
      type = "range",
      order = 8,
      min = 4,
      max = 96,
      step = 1,
      validate = ValidateNumeric,
      get = function()
          return NS.Options.Bars.RowHeight
      end,
      set = function(_, value)
          NS.Options.Bars.RowHeight = value
          NS.CoreUI.Initialize()
      end
    },
    BarTexture = {
      type = "select",
      name = L["玩家条材质"],
      desc = L["更改玩家条的材质"],
      values = statusBarTextures,
      width = "full",
      order = 9,
      get = function()
          for i, v in next, statusBarTextures do
              if v == NS.Options.Bars.Texture then
                  return i
              end
          end
      end,
      set = function(_, value)
          NS.Options.Bars.Texture = statusBarTextures[value]
          NS.CoreUI.Initialize()
      end,
      itemControl = "DDI-Statusbar"
    },
    --> spacer
    spacer_1 = {
      name = "\n\n",
      type = "description",
      width = "full",
      order = 10
    },
    fontsGroup = {
      name = L["字体"],
      type = "group",
      inline = true,
      order = 11,
      args = {
        PlayerNameFont = {
          type = "select",
          name = L["名字字体"],
          desc = L["更改玩家条上玩家名字的字体"],
          values = fonts,
          width = "full",
          order = 12,
          get = function()
              for i, v in next, fonts do
                  if v == NS.Options.Bars.NameFont then
                      return i
                  end
              end
          end,
          set = function(_, value)
              NS.Options.Bars.NameFont = fonts[value]
              NS.CoreUI.Initialize()
          end,
          itemControl = "DDI-Font"
        },
        PlayerNameFontSize = {
          type = "range",
          name = L["名字字号"],
          desc = L["更改玩家条上玩家名字的字号\n|cff42dcf4(最大不超过条高)|r"],
          width = "full",
          order = 13,
          min = 4,
          max = 96,
          step = 1,
          validate = ValidateNumeric,
          get = function()
              return NS.Options.Bars.NameFontSize
          end,
          set = function(_, value)
              if value > NS.Options.Bars.RowHeight then
                  value = NS.Options.Bars.RowHeight
              end
              NS.Options.Bars.NameFontSize = value
              NS.CoreUI.Initialize()
          end
        },
        PlayerLevelFont = {
          type = "select",
          name = L["等级字体"],
          desc = L["更改玩家条上玩家等级的字体"],
          values = fonts,
          width = "full",
          order = 14,
          get = function()
              for i, v in next, fonts do
                  if v == NS.Options.Bars.LevelFont then
                      return i
                  end
              end
          end,
          set = function(_, value)
              NS.Options.Bars.LevelFont = fonts[value]
              NS.CoreUI.Initialize()
          end,
          itemControl = "DDI-Font"
        },
        PlayerLevelFontSize = {
          type = "range",
          name = L["等级字号"],
          desc = L["更改玩家条上玩家等级的字号\n|cff42dcf4(最大不超过条高)|r"],
          width = "full",
          order = 15,
          min = 4,
          max = 96,
          step = 1,
          validate = ValidateNumeric,
          get = function()
              return NS.Options.Bars.LevelFontSize
          end,
          set = function(_, value)
              if value > NS.Options.Bars.RowHeight then
                  value = NS.Options.Bars.RowHeight
              end
              NS.Options.Bars.LevelFontSize = value
              NS.CoreUI.Initialize()
          end
        },
        PlayerGuildFont = {
          type = "select",
          name = L["公会字体"],
          desc = L["更改玩家条上玩家公会的字体"],
          values = fonts,
          width = "full",
          order = 16,
          get = function()
              for i, v in next, fonts do
                  if v == NS.Options.Bars.GuildFont then
                      return i
                  end
              end
          end,
          set = function(_, value)
              NS.Options.Bars.GuildFont = fonts[value]
              NS.CoreUI.Initialize()
          end,
          itemControl = "DDI-Font"
        },
        PlayerGuildFontSize = {
          type = "range",
          name = L["公会字号"],
          desc = L["更改玩家条上玩家公会的字号\n|cff42dcf4(最大不超过条高)|r"],
          width = "full",
          order = 17,
          min = 4,
          max = 96,
          step = 1,
          validate = ValidateNumeric,
          get = function()
              return NS.Options.Bars.GuildFontSize
          end,
          set = function(_, value)
              if value > NS.Options.Bars.RowHeight then
                  value = NS.Options.Bars.RowHeight
              end
              NS.Options.Bars.GuildFontSize = value
              NS.CoreUI.Initialize()
          end
        }
      }
--        }
--      }
    }, 
    --> Main Window -11
    --[[MainWindow = {
      name = "主窗口",
      type = "group",
      order = 11,
      args = {]]
    TitleBarHeight = {
      name = L["标题栏高度"],
      desc = L["更改标题栏高度"],
      width = "full",
      type = "range",
      order = 7,
      min = 4,
      max = 96,
      step = 1,
      validate = ValidateNumeric,
      get = function()
          -- return NS.Options.Frames.Header.Height
          return 20 -- 变为不可更改，固定为20
      end,
      set = function(_, value)
          -- NS.Options.Frames.Header.Height = value -- 原来的代码，现在已固定为20
          -- NS.CoreUI.Initialize() -- 原来的代码，现在已固定为20
          NS.PrintAddonMessage(L["标题栏高度已固定为20，无法修改"])
      end,
      --disabled = true -- 禁用此选项

      -- 在Database.lua的NS.LoadDB()中增加强制设置标题栏高度为20的代码

    },
    TitleBarBGColor = {
      name = "  " .. L["标题栏：背景颜色"],
      desc = L["更改标题栏的背景颜色"],
      width = "full",
      type = "color",
      hasAlpha = true,
      order = 7,
      get = function()
          return NS.Options.Frames.Header.BackgroundColor.r, NS.Options.Frames.Header.BackgroundColor.g, NS.Options.Frames.Header.BackgroundColor.b, NS.Options.Frames.Header.BackgroundColor.a
      end,
      set = function(_, r, g, b, a)
          NS.Options.Frames.Header.BackgroundColor = {
          ["r"] = r,
          ["g"] = g,
          ["b"] = b,
          ["a"] = a
          }
          WorldPVP_CoreBar.BG:SetVertexColor(
          NS.Options.Frames.Header.BackgroundColor.r,
              NS.Options.Frames.Header.BackgroundColor.g,
              NS.Options.Frames.Header.BackgroundColor.b
          )
          WorldPVP_CoreBar.BG:SetAlpha(NS.Options.Frames.Header.BackgroundColor.a)
      end
    },
    MainWindowBGColor = {
      name = "  " .. L["主窗口：背景颜色"],
      desc = L["更改主窗口的背景颜色；玩家条下层的背景颜色"],
      width = "full",
      type = "color",
      hasAlpha = true,
      order = 7,
      get = function()
          return NS.Options.Frames.BackgroundColor.r, NS.Options.Frames.BackgroundColor.g, NS.Options.Frames.BackgroundColor.b, NS.Options.Frames.BackgroundColor.a
      end,
      set = function(_, r, g, b, a)
          NS.Options.Frames.BackgroundColor = {
          ["r"] = r,
          ["g"] = g,
          ["b"] = b,
          ["a"] = a
          }
          WorldPVP_CoreFrame.ScrollFrame.BG:SetVertexColor(
          NS.Options.Frames.BackgroundColor.r,
              NS.Options.Frames.BackgroundColor.g,
              NS.Options.Frames.BackgroundColor.b
          )
          WorldPVP_CoreFrame.ScrollFrame.BG:SetAlpha(NS.Options.Frames.BackgroundColor.a)
      end
    },
    BorderColor = {
      name = "  " .. L["边框：颜色"],
      desc = L["更改主窗口和标题栏的边框颜色"],
      width = "full",
      type = "color",
      hasAlpha = true,
      order = 7,
      get = function()
          return NS.Options.Frames.BorderColor.r, NS.Options.Frames.BorderColor.g, NS.Options.Frames.BorderColor.b, NS.Options.Frames.BorderColor.a
      end,
      set = function(_, r, g, b, a)
          NS.Options.Frames.BorderColor = {
          ["r"] = r,
          ["g"] = g,
          ["b"] = b,
          ["a"] = a
          }
          NS.CoreUI.UpdateBorderColor()
      end
    }
--      }
--    }
  }
}

--> REGIONAL GROUP <-------------------   三喵：移到GENERAL GROUP
---------------------------------------
--[[local regionalGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/region.tga:16|t  |cffffffff区域性选项|r",
  type = "group",
  order = 12,
  args = {
    introMain = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/region.tga:20|t  |cffffffff区域性选项|r",
      type = "header",
      width = "full",
      order = 1
    },
    ConvertRussianGroup = {
      name = "转换字母：转换俄文字母为罗马字母",
      type = "group",
      inline = true,
      order = 2,
      args = {
        name = {
          name = "转换玩家名字",
          desc = "转换玩家名字中的俄文字母为罗马字母",
          type = "toggle",
          order = 1,
          width = "full",
          get = function()
              return NS.Options.Region.ConvertRussianNames
          end,
          set = function(_, value)
              NS.Options.Region.ConvertRussianNames = value
          end
        },
        guild = {
          name = "转换公会名字",
          desc = "转换公会名字中的俄文字母为罗马字母",
          type = "toggle",
          order = 2,
          width = "full",
          get = function()
              return NS.Options.Region.ConvertRussianGuilds
          end,
          set = function(_, value)
              NS.Options.Region.ConvertRussianGuilds = value
          end
        }
      }
    }
  }
}]]

--> ALERTS GROUP <---------------------------
---------------------------------------
local alertsGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/alert.tga:16|t  |cffffffff" .. L["警报"] .. "|r",
  type = "group",
  order = 20,
  args = {
    introAlerts = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/alert.tga:20|t  |cffffffff" .. L["警报"] .. "|r",
      type = "header",
      order = 1,
      width = "full"
    },
    AlertDetectedSection = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/Speaker.tga:16|t  " .. L["新玩家声音警报"],
      type = "group",
      inline = true,
      order = 1,
      args = {
        AlertDetectedPlayer = {
          name = " " .. L["启用"],--|cffff0000 (三喵：改为默认不开启，减少世界PVP卡顿)|r"],
          desc = L["侦测到列表中没有的玩家时播放声音"],
          type = "toggle",
          width = "full",
          order = 1,
          get = function()
              return NS.Options.AudioAlerts.DetectedPlayerSound
          end,
          set = function(_, value)
              NS.Options.AudioAlerts.DetectedPlayerSound = value
          end
        },
        AlertDetectedPlayerSoundFile = {
          type = "select",
          name = " " .. L["侦测到新玩家的声音"],
          desc = L["侦测到新玩家时播放的声音"],
          values = sounds,
          width = "full",
          order = 2,
          get = function()
              for i, v in next, sounds do
                  if v == NS.Options.AudioAlerts.DetectedPlayerSoundFile then
                      return i
                  end
              end
          end,
          set = function(_, value)
              NS.Options.AudioAlerts.DetectedPlayerSoundFile = sounds[value]
          end,
          itemControl = "DDI-Sound",
          disabled = function()
              return not NS.Options.AudioAlerts.DetectedPlayerSound
          end
        },
        SoundChannel = {
          name = L["音轨"],
          type = "select",
          order = 3,
          values = {
            ["Master"] = L["主音量"] .. " |cff888888:|r " .. tostring(GetSoundChannelVolume("Master")),
            ["SFX"] = L["效果"] .. " |cff888888:|r " .. tostring(GetSoundChannelVolume("SFX")),
            ["Music"] = L["音乐"] .. " |cff888888:|r " .. tostring(GetSoundChannelVolume("Music")),
            ["Ambience"] = L["环境音"] .. " |cff888888:|r " .. tostring(GetSoundChannelVolume("Ambience")),
            ["Dialog"] = L["对话"] .. " |cff888888:|r " .. tostring(GetSoundChannelVolume("Dialog"))
          },
          get = function()
              return NS.Options.AudioAlerts.SoundChannel
          end,
          set = function(_, value)
              NS.Options.AudioAlerts.SoundChannel = value
          end,
          disabled = function()
              return not NS.Options.AudioAlerts.DetectedPlayerSound
          end
        },
        AlertDetectedBGDisabled = {
          name = L["在特定PVP中禁用"],
          desc = L["在特定PVP中禁用新玩家声音警报\n"] ..
              L["(战场，竞技场，决斗，等)"],
          type = "toggle",
          width = "full",
          order = 4,
          get = function()
              return NS.Options.AudioAlerts.DetectedPlayerSoundBGDisabled
          end,
          set = function(_, value)
              NS.Options.AudioAlerts.DetectedPlayerSoundBGDisabled = value
          end,
          disabled = function()
              return not NS.Options.AudioAlerts.DetectedPlayerSound
          end
        },
        AlertDetectedSanctuaryDisabled = {
          name = L["在安全区中禁用"],
          desc = L["在安全区中禁用新玩家声音警报"],
          type = "toggle",
          width = "full",
          order = 5,
          get = function()
              return NS.Options.AudioAlerts.DisableInSanctuary
          end,
          set = function(_, value)
              NS.Options.AudioAlerts.DisableInSanctuary = value
          end,
          disabled = function()
              return not NS.Options.AudioAlerts.DetectedPlayerSound
          end
        }
      }
    },
  }
}

--> DATABASE GROUP <-------------------
---------------------------------------

local dbCleanTimesTable = {
  [7] = L["1周"] .. " |cff00f7ff(" .. L["7天"] .. ")|r",
  [30] = L["1个月"] .. " |cff00f7ff(" .. L["30天"] .. ")|r",
  [60] = L["2个月"] .. " |cff00f7ff(" .. L["60天"] .. ")|r",
  [90] = L["3个月"] .. " |cff00f7ff(" .. L["90天"] .. ")|r",
  [180] = L["6个月"] .. " |cff00f7ff(" .. L["180天"] .. ")|r"
}

local databaseGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/database.tga:16|t  |cffffffff" .. L["数据"] .. "|r",
  type = "group",
  order = 30,
  -- hidden = function()
  --     return NS.Options and NS.Options.Database and NS.Options.Database.DisablePersistence
  -- end,
  args = {
    intro = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/database.tga:20|t  |cffffffff" .. L["数据"] .. "|r",
      type = "header",
      order = 1,
      width = "full"
    },
    --> Maintenance
    maintenanceGroup = {
      name = L["数据维护"],
      type = "group",
      inline = true,
      order = 2,
      args = {
        maintenanceText1 = {
          name = L["超过以下时长没再侦测到过的玩家将被从数据库中移除"],
          type = "description",
          order = 1,
          width = "full"
        },
        maintenance = {
          name = " ",
          desc = L["超过设定时长没再侦测到过的玩家将被从数据库中移除\n"] ..
              L["登录后每24小时运行不超过1次"],
          type = "select",
          values = dbCleanTimesTable,
          width = "full",
          order = 2,
          get = function()
              return NS.Options.Database.CleanTime
          end,
          set = function(_, value)
              NS.Options.Database.CleanTime = value
          end
        },
        maintenanceText2 = {
          name = " ",
          type = "description",
          order = 3,
          width = "full"
        },
        applyNow = {
          name = L["手动运行数据维护"],
          type = "execute",
          width = "full",
          order = 4,
          func = function()
              WorldPVP:OnDisable()
              NS.ClearListData()
              NS.CleanDB_SpecificDays(NS.Options.Database.CleanTime)
              NS.Options.Database.LastCleaned = time()
              WorldPVP:OnEnable()
              NS.GetPVPZone()
              NS.PrintAddonMessage(L["数据库维护完成"])
              collectgarbage()
              C_Timer_After(2, function() collectgarbage() end)
          end
        },
        stats = {
          name = function()
              local guilds = {}
              local numGuilds = 0
              local timeAgo = time() - NS.Options.Database.LastCleaned
              if timeAgo < 1 then
                  timeAgo = 1
              end
              local lastUpdated = SecondsToTime(timeAgo)
              local statsText
              local numPlayers = 0
              for _, k in pairs(NS.PlayerDB) do
                  if k.G and not guilds[k.G] then
                      guilds[k.G] = true
                      numGuilds = numGuilds + 1
                  end
                  numPlayers = numPlayers + 1
              end

              statsText = "\n" .. L["上一次维护：  "] .. NS.ColorsLUT["lightBlue"]:WrapTextInColorCode(lastUpdated) .. " " .. L["前"]
              return statsText
          end,
          type = "description",
          width = "full",
          fontSize = "medium",
          order = 5
        }
      }
    },
    statsGroup = {
      name = L["统计"],
      type = "group",
      inline = true,
      order = 3,
      args = {
        stats = {
          name = function()
              local guilds = {}
              local numGuilds = 0
              local statsText
              local numPlayers = 0
              for _, k in pairs(NS.PlayerDB) do
                  if k.G and not guilds[k.G] then
                      guilds[k.G] = true
                      numGuilds = numGuilds + 1
                  end
                  numPlayers = numPlayers + 1
              end

              statsText = NS.ColorsLUT["info"]:WrapTextInColorCode(L["玩家数量：   "]) ..
                  BreakUpLargeNumbers(numPlayers) ..
                  "\n" ..
                  NS.ColorsLUT["green"]:WrapTextInColorCode(L["公会数量：   "]) .. BreakUpLargeNumbers(numGuilds)
              statsText = statsText .. "\n"
              return statsText
          end,
          type = "description",
          width = "full",
          fontSize = "medium",
          order = 1
        }
      }
    }
  }
}

--> CROSSHAIR GROUP <------------------
---------------------------------------
local crosshairTips =
NS.ColorsLUT["info"]:WrapTextInColorCode(
L["玩家姓名版开启时才能显示目标姓名版标记！"]
)
local crosshairGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/crosshair.tga:16|t  |cffffffff" .. L["标记"] .. "|r",
  type = "group",
  order = 25,
  args = {
    intro = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/crosshair.tga:20|t  |cffffffff" .. L["目标姓名版标记"] .. "|r",
      type = "header",
      order = 1,
      width = "full"
    },
    --> tips
    tips = {
      name = " \n |TInterface/Addons/WeizForever/Media/Icons/warning.tga:0|t  " .. crosshairTips .. "  \n\n",
      fontSize = "small",
      type = "description",
      width = "full",
      order = 2
    },
    --> Options
    Enabled = {
      name = " " .. L["启用 目标姓名版标记"],
      desc = L["开/关目标姓名版标记"],
      type = "toggle",
      width = "full",
      order = 2,
      get = function()
          return NS.Options.Crosshair.Enabled
      end,
      set = function(_, value)
          if value then
              NS.Options.Crosshair.Enabled = true
              NS.Crosshair.Enable()
          else
              NS.Options.Crosshair.Enabled = false
              NS.Crosshair.Disable()
          end
      end
    },
    FriendlyCrosshairs = {
      name = " " .. L["启用 友方目标姓名版标记"],
      desc = L["开/关友方目标姓名版标记"] .. "\n" .. L["(需要打开友方姓名版)"],
      type = "toggle",
      width = "full",
      order = 3,
      get = function()
          return NS.Options.Crosshair.FriendlyCrosshairs
      end,
      set = function(_, value)
          if value then
              NS.Options.Crosshair.FriendlyCrosshairs = true
          else
              NS.Options.Crosshair.FriendlyCrosshairs = false
          end
      end
    },
    ShowRange = {
      name = " " .. L["启用 距离显示"],
      desc = L["目标姓名版标记启用时，显示目标的大概距离。30码以内文本淡出。"],
      type = "toggle",
      width = "full",
      order = 10,
      get = function()
          return NS.Options.Crosshair.ShowRange
      end,
      set = function(_, value)
          if value then
              NS.Options.Crosshair.ShowRange = true
              _G.WorldPVP_CrosshairFrame.RangeText:Show()
              NS.Crosshair.Enable()
          else
              NS.Options.Crosshair.ShowRange = false
              _G.WorldPVP_CrosshairFrame.RangeText:Hide()
              NS.Crosshair.Enable()
          end
      end,
      disabled = function()
          return not NS.Options.Crosshair.Enabled
      end
    },
    --> GUILD AND NAME TEXT
    NameEnabled = {
      name = " " .. L["启用 名字显示"],
      desc = L["在目标姓名版标记上显示目标的名字"],
      type = "toggle",
      width = "full",
      order = 11,
      get = function()
          return NS.Options.Crosshair.NameEnabled
      end,
      set = function(_, value)
          NS.Options.Crosshair.NameEnabled = value
          NS.Crosshair.Reset()
          NS.Crosshair.NewTarget()
      end,
      disabled = function()
          return not NS.Options.Crosshair.Enabled
      end
    },
    GuildEnabled = {
      name = " " .. L["启用 公会显示"],
      desc = L["在目标姓名版标记上显示目标的公会名"],
      type = "toggle",
      width = "full",
      order = 12,
      get = function()
          return NS.Options.Crosshair.GuildEnabled
      end,
      set = function(_, value)
          NS.Options.Crosshair.GuildEnabled = value
          NS.Crosshair.Reset()
          NS.Crosshair.NewTarget()
      end,
      disabled = function()
          return not NS.Options.Crosshair.Enabled
      end
    },
    EnableNonPVPTargets = {
      name = " " .. L["启用 非玩家目标"],
      desc = L["对非玩家目标（NPC、怪物等）启用crosshair标记，在任何区域都生效"],
      type = "toggle",
      width = "full",
      order = 13,
      get = function()
          return NS.Options.Crosshair.EnableNonPVPTargets
      end,
      set = function(_, value)
          NS.Options.Crosshair.EnableNonPVPTargets = value
          NS.Crosshair.Reset()
          NS.Crosshair.NewTarget()
      end,
      disabled = function()
          return not NS.Options.Crosshair.Enabled
      end
    },
    Customize = {
      name = L["自定义"],
      type = "group",
      inline = true,
      order = 14,
      args = {
        YOffset = {
          name = " " .. L["垂直位置"],
          desc = L["调节目标姓名版标记的垂直位置。负值向上移动，正值向下移动"],
          type = "range",
          min = -100,
          max = 100,
          width = "full",
          validate = ValidateNumeric,
          step = 1,
          order = 19,
          get = function()
              if type(NS.Options.Crosshair.YOffset) == "number" then
                  return NS.Options.Crosshair.YOffset
              else
                  return 0
              end
          end,
          set = function(_, value)
              if type(NS.Options.Crosshair.YOffset) == "number" then
                  NS.Options.Crosshair.YOffset = value
                  NS.Crosshair.SetVerticalOffset()
              else
                  NS.Options.Crosshair.YOffset = 0
                  NS.Crosshair.SetVerticalOffset()
              end
          end,
          disabled = function()
              return not NS.Options.Crosshair.Enabled
          end
        },
        Alpha = {
          name = " " .. L["透明度"],
          desc = L["调节目标姓名版标记的透明度。 0 = 透明, 1.0 = 完全不透明"],
          type = "range",
          min = 0,
          max = 1,
          width = "full",
          validate = ValidateNumeric,
          step = 0.05,
          order = 20,
          get = function()
              if type(NS.Options.Crosshair.Alpha) == "number" then
                  return NS.Options.Crosshair.Alpha
              else
                  return 1
              end
          end,
          set = function(_, value)
              if type(NS.Options.Crosshair.Alpha) == "number" then
                  NS.Options.Crosshair.Alpha = value
                  NS.Crosshair.SetAlpha()
              else
                  NS.Options.Crosshair.Alpha = 1
                  NS.Crosshair.SetAlpha()
              end
          end,
          disabled = function()
              return not NS.Options.Crosshair.Enabled
          end
        },
        Scale = {
          name = " " .. L["缩放比例"],
          desc = L["调节目标姓名版标记的缩放比例"],
          type = "range",
          min = 0.1,
          max = 4,
          width = "full",
          validate = ValidateNumeric,
          step = 0.1,
          order = 21,
          get = function()
              if type(NS.Options.Crosshair.Scale) == "number" then
                  return NS.Options.Crosshair.Scale
              else
                  return 1
              end
          end,
          set = function(_, value)
              if type(NS.Options.Crosshair.Scale) == "number" then
                  NS.Options.Crosshair.Scale = value
                  NS.Crosshair.SetScale(value)
              else
                  NS.Options.Crosshair.Scale = 1
                  NS.Crosshair.SetScale(1)
              end
          end,
          disabled = function()
              return not NS.Options.Crosshair.Enabled
          end
        },
        LineThickness = {
          name = " " .. L["线宽"],
          desc = L["改变线宽"],
          type = "range",
          min = 1,
          max = 12,
          width = "full",
          step = 1,
          order = 22,
          get = function()
              return NS.Options.Crosshair.LineThickness
          end,
          set = function(_, value)
              NS.Options.Crosshair.LineThickness = value
              NS.Crosshair.SetLineThickness(value)
          end,
          disabled = function()
              return not NS.Options.Crosshair.Enabled
          end
        },
        LineAlpha = {
          name = " " .. L["线透明度"],
          desc = L["改变线透明度值"],
          type = "range",
          min = 0,
          max = 1,
          width = "full",
          step = 0.01,
          order = 23,
          get = function()
              return NS.Options.Crosshair.LineAlpha
          end,
          set = function(_, value)
              NS.Options.Crosshair.LineAlpha = value
              NS.Crosshair.SetAlpha()
          end,
          disabled = function()
              return not NS.Options.Crosshair.Enabled
          end
        }
      }
    },
    --> CVars header
    CVars = {
      name = L["姓名版CVars值"],
      type = "group",
      inline = true,
      order = 20,
      args = {
        clampTargetNameplateToScreen = {
          type = "toggle",
          name = "|cff42dcf4" .. L["保持目标姓名版在屏幕以内"] .. "|r (|cff37ff37" .. L["推荐启用"] .. "|r)",
          desc = L["保持目标姓名版在屏幕以内，即使目标已经在屏幕以外(在你身后.等)"],
          width = "full",
          order = 1,
          get = function()
              return C_CVar_GetCVar("clampTargetNameplateToScreen") == "1" and true or false
          end,
          set = function(_, value)
              if value then
                  SetCVar("clampTargetNameplateToScreen", "1")
              else
                  SetCVar("clampTargetNameplateToScreen", "0")
              end
          end
        },
        nameplateTargetRadialPosition = {
          type = "toggle",
          name = "|cff42dcf4" .. L["目标姓名版雷达样位置显示"] .. "|r (|cff37ff37" .. L["推荐启用"] .. "|r)",
          desc = L["当目标在屏幕外时，使它的姓名版在屏幕的侧面和底部雷达样显示"],
          width = "full",
          order = 2,
          get = function()
              return C_CVar_GetCVar("nameplateTargetRadialPosition") == "1" and true or false
          end,
          set = function(_, value)
              if value then
                  SetCVar("nameplateTargetRadialPosition", "1")
              else
                  SetCVar("nameplateTargetRadialPosition", "0")
              end
          end
        },
        nameplateTargetBehindMaxDistance = {
          type = "range",
          name = "|cff42dcf4" .. L["目标姓名版在身后的最大距离"] .. "|r |cffffffff(|r|cff37ff37" .. L["推荐最大(WLK限制最大41)"] .. "|r|cffffffff)|r",
          desc = L["当目标在你身后时，显示目标姓名版的最大距离"],
          width = "full",
          min = 15,
          max = 60,
          validate = ValidateNumeric,
          step = 1,
          order = 3,
          get = function()
              return tonumber(C_CVar_GetCVar("nameplateTargetBehindMaxDistance"))
          end,
          set = function(_, value)
              SetCVar("nameplateTargetBehindMaxDistance", tostring(value))
          end
        },
        NamePlateHorizontalScale = {
          type = "range",
          name = "|cff42dcf4" .. L["姓名版水平比例"] .. "|r |cffffffff(|r|cff37ff37" .. L["默认为1，需要重载界面/reload"] .. "|r|cffffffff)|r",
          desc = L["目标姓名版标记的尺寸是基于姓名版尺寸的，其中姓名版宽度是决定性因素。将姓名版宽度由很大的默认值进行缩小可以使目标姓名版标记看起来更好、更合适。"],
          width = "full",
          min = 0.1,
          max = 2,
          validate = ValidateNumeric,
          step = 0.1,
          order = 4,
          get = function()
              return tonumber(C_CVar_GetCVar("NamePlateHorizontalScale"))
          end,
          set = function(_, value)
              SetCVar("NamePlateHorizontalScale", tostring(value))
          end
        },
        ResetCVars = {
          type = "execute",
          name = L["重置以上CVars值为默认数值"],
          desc = L["CVars值nameplateTargetRadialPosition, nameplateTargetBehindMaxDistance, 和nameplateMaxDistance将会重置为默认。"],
          width = "full",
          order = 5,
          func = function()
              SetCVar("nameplateTargetRadialPosition", GetCVarDefault("nameplateTargetRadialPosition"))
              SetCVar("nameplateTargetBehindMaxDistance", GetCVarDefault("nameplateTargetBehindMaxDistance"))
              SetCVar("NamePlateHorizontalScale", GetCVarDefault("NamePlateHorizontalScale"))
              NS.PrintAddonMessage("|cff27e817CVars reset|r :")
          end
        }
      }
    }
  }
}

--> KOS GROUP <------------------------
---------------------------------------
local kosHelpText = "|cff00ff75" .. L["在主窗口添加或移除一名玩家"] .. "|r:\n      |cff42dcf4" .. L["右键点击"] .. "|r " .. L["玩家条"] .. 
--"\n\n|cff00ff75" .. L["在单位框体添加或移除一名玩家(例如目标或焦点等)"] .. "|r:\n      |cff42dcf4" .. L["右键点击"] .. "|r " .. L["单位框体 (例如目标或焦点等)"] .. 
"\n"
local kosGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:16|t  |cffffffff" .. L["KOS"] .. "|r",
  type = "group",
  order = 26,
  args = {
    introKOS = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:20|t  |cffffffff" .. L["KOS即视击杀"] .. "|r",
      type = "header",
      order = 1,
      width = "full"
    },
    sound = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/speaker.tga:16|t " .. L["警报声音"],
      type = "group",
      inline = true,
      order = 2,
      args = {
        AudioAlert = {
          name = " " .. L["启用"],
          desc = L["侦测到KOS列表中的玩家时播放声音"],
          type = "toggle",
          width = "full",
          order = 2,
          get = function()
              return NS.Options.KOS.AudioAlert
          end,
          set = function(_, value)
              NS.Options.KOS.AudioAlert = value
          end
        },
        AudioAlertFile = {
          type = "select",
          name = " " .. L["侦测警报声音"],
          desc = L["侦测到KOS列表中的玩家时播放的声音"],
          values = sounds,
          width = "full",
          order = 3,
          get = function()
              for i, v in next, sounds do
                  if v == NS.Options.KOS.AudioAlertFile then
                      return i
                  end
              end
          end,
          set = function(_, value)
              NS.Options.KOS.AudioAlertFile = sounds[value]
          end,
          itemControl = "DDI-Sound",
          disabled = function()
              return not NS.Options.KOS.AudioAlert
          end
        },
        SoundChannel = {
          name = L["音轨"],
          type = "select",
          order = 4,
          values = {
            ["Master"] = "主音量 |cff888888:|r " .. tostring(GetSoundChannelVolume("Master")),
            ["SFX"] = "效果 |cff888888:|r " .. tostring(GetSoundChannelVolume("SFX")),
            ["Music"] = "音乐 |cff888888:|r " .. tostring(GetSoundChannelVolume("Music")),
            ["Ambience"] = "环境音 |cff888888:|r " .. tostring(GetSoundChannelVolume("Ambience")),
            ["Dialog"] = "对话 |cff888888:|r " .. tostring(GetSoundChannelVolume("Dialog"))
          },
          get = function()
              return NS.Options.KOS.SoundChannel
          end,
          set = function(_, value)
              NS.Options.KOS.SoundChannel = value
          end,
          disabled = function()
              return not NS.Options.KOS.AudioAlert
          end
        }
      }
    },
    kosOtherGroup = {
      name = " ",
      type = "group",
      inline = true,
      order = 5,
      args = {
        ChatOutput = {
          type = "toggle",
          name = "|TInterface/Addons/WeizForever/Media/Icons/chat.tga:16|t " .. L["聊天栏警报"],
          desc = L["首次侦测到KOS列表中的玩家时在聊天栏输出一条信息(只有你自己能看到)"],
          width = "full",
          order = 5,
          get = function()
              return NS.Options.KOS.ChatAlert
          end,
          set = function(_, value)
              NS.Options.KOS.ChatAlert = value
          end
        },
        TaskbarAlert = {
          type = "toggle",
          name = "|TInterface/Addons/WeizForever/Media/Icons/flash.tga:16|t " .. L["侦测到KOS目标时闪动任务栏图标"],
          desc = L["侦测到KOS目标时闪动任务栏中的魔兽世界图标，当魔兽世界最小化或使用多显示器等情况下非常有用。"],
          width = "full",
          order = 6,
          get = function()
              return NS.Options.KOS.TaskbarAlert
          end,
          set = function(_, value)
              NS.Options.KOS.TaskbarAlert = value
          end
        },
        DisableInSanctuary = {
          type = "toggle",
          name = "|TInterface/Addons/WeizForever/Media/Icons/sanctuary.tga:16|t " .. L["在安全区中禁用"],
          desc = L["在安全区中禁用KOS警报功能（包括声音、聊天栏和任务栏图标）"],
          width = "full",
          order = 6.2,
          get = function()
              return NS.Options.KOS.DisableInSanctuary
          end,
          set = function(_, value)
              NS.Options.KOS.DisableInSanctuary = value
          end
        },
        ShowKOSGameTooltip = {
          name = "|TInterface/Addons/WeizForever/Media/Icons/warmode.tga:16|t " .. L["KOS鼠标提示"],
          desc = L["当鼠标悬停在KOS玩家或KOS公会玩家上时，在游戏鼠标提示中显示KOS标识"],
          type = "toggle",
          order = 6.5,
          width = "full",
          get = function()
              return NS.Options.Frames.KOSGameTooltip
          end,
          set = function(_, value)
              NS.Options.Frames.KOSGameTooltip = value
              if value then
                  NS.HookGameTooltip()
              end
          end
        },
      },
    },
    winLoseGroup = {
      name = " ", --L["KOS胜负功能"],
      type = "group",
      inline = true,
      order = 6.6,
      args = {
        WinLoseEnabled = {
          name = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:16|t " .. L["KOS胜负功能"],
          desc = L["启用后记录与玩家的击杀/死亡胜负数据，数据存储在账号下永不自动清除"],
          type = "toggle",
          width = "full",
          order = 6.6,
          get = function()
              return NS.Options.KOS.WinLoseEnabled
          end,
          set = function(_, value)
              NS.Options.KOS.WinLoseEnabled = value
              LibStub("AceConfigRegistry-3.0"):NotifyChange("WeizForever")
          end
        },
        WinLoseShowTooltip = {
          name = "|TInterface/Addons/WeizForever/Media/Icons/warmode.tga:16|t " .. L["KOS胜负鼠标提示"],
          desc = L["鼠标悬停时在游戏提示中显示与对方的胜负数据"],
          type = "toggle",
          width = "full",
          order = 6.7,
          disabled = function()
              return not NS.Options.KOS.WinLoseEnabled
          end,
          get = function()
              return NS.Options.KOS.WinLoseShowTooltip
          end,
          set = function(_, value)
              NS.Options.KOS.WinLoseShowTooltip = value
              if value then
                  NS.HookGameTooltip()
              end
          end
        },
        WinLoseAccountWide = {
          name = "|TInterface/Addons/WeizForever/Media/Icons/region.tga:16|t " .. L["KOS胜负全账号模式"],
          desc = L["开启后鼠标提示显示全账号累计胜负，关闭则只显示当前角色胜负"],
          type = "toggle",
          width = "full",
          order = 6.8,
          disabled = function()
              return not NS.Options.KOS.WinLoseEnabled
          end,
          get = function()
              return NS.Options.KOS.WinLoseAccountWide
          end,
          set = function(_, value)
              NS.Options.KOS.WinLoseAccountWide = value
          end
        },
      },
    },
    helpHeader = {
      name = " |TInterface/Addons/WeizForever/Media/Icons/help.tga:0|t |cfffdffd7" .. L["添加或移除玩家"] .. "|r",
      type = "description",
      fontSize = "large",
      width = "full",
      order = 7
    },
    help = {
      type = "description",
      name = kosHelpText,
      width = "full",
      order = 8
    },
    viewKosList = {
      type = "execute",
      name = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:16|t " .. L["查看KOS列表"] .. " |TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:16|t",
      desc = L["查看所有已添加到KOS列表的玩家和公会信息"],
      width = "full",
      order = 9,
      func = function()
          NS.KOS.ShowKOSPlayerList()
      end
    }
  }
}


--> HELP GROUP <-----------------------
---------------------------------------
local commandsText = "\n  " .. L["可以使用|r |cff42dcf4/wpvp|r 或 |cff42dcf4/WorldPVP|r 执行命令"] .. "\n" ..
"  |cff00ff75" .. L["显示主窗口|r:  |cff42dcf4/wpvp show|r"] .. "\n" ..
"  |cff00ff75" .. L["隐藏主窗口|r:  |cff42dcf4/wpvp hide|r"] .. "\n" ..
"  |cff00ff75" .. L["锁定/解锁主窗口|r:  |cff42dcf4/wpvp lock|r"] .. "\n" ..
"  |cff00ff75" .. L["固定/取消固定主窗口|r:  |cff42dcf4/wpvp pin|r"] .. "\n\n" ..
"  |cffff0000" .. L["重置命令"] .. " (" .. L["如果你遇到了问题"] .. ")" .. "\n" ..
"  |cffff0000" .. L["重置选项和保存的玩家数据库|r:  |cff42dcf4/wpvp resetall|r"] .. "\n" ..
"  |cffff0000" .. L["重置保存的玩家数据库|r:  |cff42dcf4/wpvp resetplayers|r"] .. "\n" ..
"  |cffff0000" .. L["重置选项|r:  |cff42dcf4/wpvp resetoptions|r"] .. "\n\n"

local interfaceTipsText = "\n  " .. L["打开/关闭选项设置界面 -  |cff42dcf4右键点击|r 小地图按钮"] .. "\n" ..
"  " .. L["显示/隐藏主窗口 -  |cff42dcf4左键点击|r 小地图按钮"] .. "\n" ..
"  " .. L["固定/取消固定主窗口的位置 -  |cff42dcf4右键点击|r 主窗口标题栏"] .. "\n" ..
"  " .. L["锁定/解锁主窗口的位置和尺寸 -  |cff42dcf4Ctrl+右键点击|r 主窗口标题栏"] .. "\n\n"
local bindingsTips = "\n  " .. L["在快捷键选项设置的插件分区中找到本插件的按键绑定"]
local helpGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/help.tga:16|t  |cffffffff" .. L["帮助"] .. "|r",
  type = "group",
  order = 70,
  args = {
    intro = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/help.tga:20|t  |cffffffff" .. L["帮助"] .. "|r",
      type = "header",
      order = 1,
      width = "full"
    },
    --> commands
    commandsHeader = {
      name = "\n|cffffa012" .. L["命令"] .. "|r",
      type = "description",
      fontSize = "large",
      width = "full",
      order = 2
    },
    commands = {
      type = "description",
      fontSize = "medium",
      name = commandsText,
      width = "full",
      order = 3
    },
    --> interface
    interfaceHeader = {
      name = "|cffffa012" .. L["界面"] .. "|r",
      type = "description",
      fontSize = "large",
      width = "full",
      order = 4
    },
    interfaceTips = {
      type = "description",
      fontSize = "medium",
      name = interfaceTipsText,
      width = "full",
      order = 5
    },
    -- KOS配置已删除
    --> bindings
    bindingsHeader = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/bindings.tga:0|t |cffffa012" .. L["按键绑定"] .. "|r",
      type = "description",
      fontSize = "large",
      width = "full",
      order = 8
    },
    bindingsHelp = {
      type = "description",
      fontSize = "medium",
      name = bindingsTips,
      width = "full",
      order = 9
    }
  }
}

--> SEPARATOR <------------------------
---------------------------------------
local separatorGroup1 = {
  name = "",
  desc = "",
  type = "group",
  disabled = true,
  order = 69,
  args = {}
}


--> LAB GROUP <------------------------
---------------------------------------
local labGroup = {
  name = "|TInterface/Addons/WeizForever/Media/Icons/lab.tga:16|t  |cffffffff" .. L["高级"] .. "|r",
  desc = NS.ColorsLUT["info"]:WrapTextInColorCode(L["(试验功能)"]),
  type = "group",
  order = 60,
  args = {
    intro = {
      name = "|TInterface/Addons/WeizForever/Media/Icons/lab.tga:20|t  |cffffffff" .. L["高级"] .. "|r  " ..
          NS.ColorsLUT["info"]:WrapTextInColorCode(L["(试验功能)"]),
      type = "header",
      order = 1,
      width = "full"
    },
    intro2 = {
      type = "description",
      fontSize = "small",
      name = "\n|cffffa012" .. L["这部分是高级试验功能，可能会有bug。"] .. "|r\n\n" --[[ ..
          NS.ColorsLUT["yellow"]:WrapTextInColorCode(
          L["如果你有新功能的想法，请在WorldPVP的Curseforge项目页面上提交功能issue。"]
          ) ..
          "\n\n"]],    ------变更说明
      width = "full",
      order = 2
    },
    --> DynamicProcessing
    DynamicProcessingModeGroup = {
      name = NS.ColorsLUT["info"]:WrapTextInColorCode(L["动态进程"]),
      type = "group",
      inline = true,
      order = 10,
      args = {
        tips = {
          type = "description",
          fontSize = "small",
          name = L["动态进程选项会基于新的不同因素改变WorldPVP侦测玩家的方式。"] .. "\n" ..
              L["这个选项旨在减少选择性开关不同侦测方式的操作量。"] .. "\n\n",
          width = "full",
          order = 1
        },
        DynamicProcessing = {
          name = " " .. L["启用 动态进程"],
          type = "toggle",
          width = "full",
          order = 10,
          get = function()
              return NS.Options.Lab.DynamicProcessing
          end,
          set = function(_, value)
              NS.Options.Lab.DynamicProcessing = value
          end
        }
      }
    },
    SortingGroup = {
      name = NS.ColorsLUT["info"]:WrapTextInColorCode(L["排序和时间"]),
      type = "group",
      inline = true,
      order = 20,
      args = {
        ActiveTimeout = {
          name = L["活跃超时时长(秒)"],
          desc = L["玩家最后一次被侦测到后停留在活跃列表上的时长，以秒为单位。"] .. "\n" ..
              NS.ColorsLUT["info"]:WrapTextInColorCode(L["(默认 = 30)"]) ..
              "\n|cffff00bb" .. L["活跃超时时长必须小于不活跃超时时长!"] .. "|r",
          type = "range",
          order = 1,
          width = "full",
          min = 5,
          max = 60,
          step = 1,
          get = function()
              return NS.Options.Sorting.NearbyActiveTimeout
          end,
          set = function(_, value)
              if value < NS.Options.Sorting.NearbyInactiveTimeout then
                  NS.Options.Sorting.NearbyActiveTimeout = value
              end
          end
        },
        InactiveTimeout = {
          name = L["不活跃超时时长(秒)"],
          desc = L["玩家最后一次被侦测到后停留在列表上的总时长。"] .. "\n" ..
              NS.ColorsLUT["info"]:WrapTextInColorCode(L["(默认 = 60)"]) ..
              "\n|cffff00bb" .. L["活跃超时时长必须小于不活跃超时时长!"] .. "|r",
          type = "range",
          order = 2,
          width = "full",
          min = 10,
          max = 180,
          step = 1,
          get = function()
              return NS.Options.Sorting.NearbyInactiveTimeout
          end,
          set = function(_, value)
              if NS.Options.Sorting.NearbyActiveTimeout < value then
                  NS.Options.Sorting.NearbyInactiveTimeout = value
              end
          end
        }
      }
    },
    BarGroup = {
      name = NS.ColorsLUT["info"]:WrapTextInColorCode(L["玩家条数量"]),
      type = "group",
      inline = true,
      order = 30,
      args = {
        maxNumberBars = {
          name = " " .. L["显示的最大玩家条数量"],
          desc = L["更改显示的最大玩家条数量"] .. "\n" ..
              NS.ColorsLUT["info"]:WrapTextInColorCode(L["(默认 = 80)"]),
          type = "range",
          order = 1,
          width = "full",
          min = 4,
          max = 80,
          step = 1,
          get = function()
              if not numBars then
                  numBars = NS.Options.Bars.MaxNumBars
              end
              return numBars
          end,
          set = function(_, value)
              numBars = value
          end
        },
        Apply = {
          name = " " .. L["应用并刷新"],
          desc = L["想要保存玩家条选项需要按此按钮"] .. "\n" .. L["会清除玩家列表"],
          type = "execute",
          order = 2,
          width = "full",
          func = function()
              NS.Options.Bars.MaxNumBars = numBars
              NS.CoreUI.Initialize()
              WorldPVP_ClearListData()
              collectgarbage()
          end
        }
      }
    }
  }
}

--> SEPARATOR <------------------------增加
---------------------------------------
local separatorGroup2 = {
  name = "",
  desc = "",
  type = "group",
  disabled = true,
  order = 200,
  args = {}
}

--> zhCN GROUP <-----------------------增加
---------------------------------------
local zhCNGroup = {
  name = "|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:16|t  |cff00ff75" .. L["说明"] .. "|r",
  type = "group",
  order = 210,
  args = {
    intro = {
      name = "|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:16|t  |cff00ff75" .. L["说明"] .. "|r  ",
      type = "header",
      width = "full",
      order = 1
    },

    intro2 = {
      type = "description",
      fontSize = "Normal",
      name = "|cffffffffWeizForever is a WoW: Forever edition based on weizPVP.\n\n",
      width = "full",
      order = 2
    },

    intro3 = {
      name = "|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:16|t  |cff00ff75" .. L["更新历史 ChangeLog (only Chinese)"] .. "|r  ",
      type = "header",
      width = "full",
      order = 3

    },

    intro4 = {
      type = "description",
      fontSize = "Normal",
      name = GetChangelogContent(),
      width = "full",
      order = 4
    }
  }
}



--> Create Options Table <-------------------------------------------
function NS.CreateInterfaceOptions()
    local OptionsTable = {
    name = "|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:16|t " .. NS.Constants.AddonString .. "  -  " .. _G.WorldPVP.Addon_Version,
    handler = WorldPVP,
    type = "group",
    args = {
      generalGroup = generalGroup,
      MainWindowGroup = MainWindowGroup,
      --customizeGroup = customizeGroup,
      --regionalGroup = regionalGroup,
      alertsGroup = alertsGroup,
      databaseGroup = databaseGroup,
      crosshairGroup = crosshairGroup,
      kosGroup = kosGroup,
      --labGroup = labGroup, --隐藏
      --separatorGroup1 = separatorGroup1,
      helpGroup = helpGroup,
      separatorGroup2 = separatorGroup2,   ------------三喵：增加
      zhCNGroup = zhCNGroup    -----------三喵：增加
    }
    }

    -- 添加AceDBOptions配置文件管理功能
    if NS.profileDB then
        local profilesOptions = LibStub("AceDBOptions-3.0"):GetOptionsTable(NS.profileDB)
        OptionsTable.args.profiles = profilesOptions
        OptionsTable.args.profiles.name = "|TInterface/Addons/WeizForever/Media/Icons/profiles.tga:16|t  |cffffffff" .. L["配置"] .. "|r"
        OptionsTable.args.profiles.order = 65
    end

    LibStub("AceConfig-3.0"):RegisterOptionsTable(ADDON_NAME, OptionsTable)
    LibStub("AceConfigDialog-3.0"):AddToBlizOptions(ADDON_NAME, "|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:16|tWeizForever")  -------三喵：为菜单内插件名字加个前缀图标，后为了避免点击打开菜单的错误，又取消了

--[[
--三喵：创建独立窗口
    local configFrame = AceGUI:Create("Frame")
    configFrame:Hide()
    AceConfigDialog:SetDefaultSize(ADDON_NAME, 720, 600)
    AceConfigDialog:Open(ADDON_NAME, configFrame) -- load the options into configFrame
    configFrame:SetLayout("Fill")
    configFrame:EnableResize(true)
    configFrame:Hide()

    WorldPVPConfigFrame = configFrame
    table.insert(UISpecialFrames, "WorldPVPConfigFrame")
--三喵：创建独立窗口
]]

end
