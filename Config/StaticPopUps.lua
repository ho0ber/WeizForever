---------------------------------------------------------------------------------------------------
--|> STATIC POPUPS
-- 📌 Popup message dialogs for events that need user intervention
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local wipe = wipe
local Reload_UI = C_UI.Reload

--: Localize
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--> Reset All Popup <------------------------------------------------
StaticPopupDialogs["WorldPVP_CONFIRM_RESET_ALL"] = {
  text = L["确定要重置WorldPVP的全部选项设置并清除玩家数据？\n\n|cffff0000此操作需要重载界面。|r"],
  button1 = YES,
  button2 = NO,
  OnAccept = function()
      -- 使用AceDB的重置配置文件功能
      if NS.profileDB then
          NS.profileDB:ResetProfile()
      end
      wipe(NS.globalDB)
      wipe(NS.PlayerDB)
      wipe(NS.KosList)
      wipe(_WorldPVP_globaldb)

      -- 重置雷达数据
      if WorldPVPRadar and WorldPVPRadar.Reset then
          WorldPVPRadar:Reset()
      end

      Reload_UI()
  end,
  timeout = 0,
  whileDead = 1,
  hideOnEscape = 1,
  showAlert = 1,
  OnShow = function(self)
      self:SetFrameStrata("FULLSCREEN_DIALOG")
      self:SetFrameLevel(99)
  end
}

--> Reset Options <--------------------------------------------------
StaticPopupDialogs["WorldPVP_CONFIRM_RESET_OPTIONS"] = {
  text = L["确定要重置WorldPVP的全部选项设置？\n\n|cffff0000此操作需要重载界面。|r"],
  button1 = YES,
  button2 = NO,
  OnAccept = function()
      -- 使用AceDB的重置配置文件功能
      if NS.profileDB then
          NS.profileDB:ResetProfile()
      end
      NS.Options = nil
      
      -- 重置雷达数据
      if WorldPVPRadar and WorldPVPRadar.Reset then
          WorldPVPRadar:Reset()
      end
      
      Reload_UI()
  end,
  timeout = 0,
  whileDead = 1,
  hideOnEscape = 1,
  showAlert = 1,
  OnShow = function(self)
      self:SetFrameStrata("FULLSCREEN_DIALOG")
      self:SetFrameLevel(99)
  end
}

--> Reset Customizations <-------------------------------------------
StaticPopupDialogs["WorldPVP_CONFIRM_RESET_CUSTOMIZATIONS"] = {
  text = L["确定要重置WorldPVP的全部界面自定义选项和保存的默认设置？"],
  button1 = YES,
  button2 = NO,
  OnAccept = function()
      NS.ResetAllCustomizations()
      Reload_UI()  -- 三喵：20251224，17.16版本中增加
  end,
  timeout = 0,
  whileDead = 1,
  hideOnEscape = 1,
  showAlert = 1,
  OnShow = function(self)
      self:SetFrameStrata("FULLSCREEN_DIALOG")
      self:SetFrameLevel(99)
  end
}

--> Reset Player Database <------------------------------------------
StaticPopupDialogs["WorldPVP_CONFIRM_RESET_PLAYER_DB"] = {
  text = L["确定要清除玩家数据？"],
  button1 = YES,
  button2 = NO,
  OnAccept = function()
      wipe(NS.globalDB)
      wipe(NS.PlayerDB)
      wipe(NS.PlayerActiveCache)
      wipe(_WorldPVP_globaldb)
      NS.globalDB = LibStub("AceDB-3.0"):New("_WorldPVP_globaldb", {}, false)
      NS.PlayerDB = NS.globalDB.global
      NS.ClearListData()
  end,
  timeout = 0,
  whileDead = 1,
  hideOnEscape = 1,
  showAlert = 1,
  OnShow = function(self)
      self:SetFrameStrata("FULLSCREEN_DIALOG")
      self:SetFrameLevel(99)
  end
}

--> Version Update - Options and DB reset ---------------------------
StaticPopupDialogs["WorldPVP_UPGRADE_DB_RESET"] = {
  text = L["由于重要更新，WorldPVP需要执行一次完全重置\n重置后您可能需要重新设置插件"],
  button1 = OKAY,
  button2 = nil,
  OnAccept = function()
      -- 执行与 /wpvp resetall 相同的操作
      -- 使用AceDB的重置配置文件功能
      if NS.profileDB then
          NS.profileDB:ResetProfile()
      end
      wipe(NS.globalDB)
      wipe(NS.PlayerDB)
      wipe(_WorldPVP_globaldb)

      -- 重置雷达数据
      if WorldPVPRadar and WorldPVPRadar.Reset then
          WorldPVPRadar:Reset()
      end

      -- 更新版本号,防止重载后再次弹出升级弹窗
      if not NS.Options then
          NS.Options = {}
      end
      if not NS.Options.Database then
          NS.Options.Database = {}
      end
      NS.Options.Database.VERSION = WorldPVP.Database_Version

      Reload_UI()
  end,
  timeout = 0,
  whileDead = 1,
  hideOnEscape = nil,
  showAlert = 1,
  OnShow = function(self)
      self:SetFrameStrata("FULLSCREEN_DIALOG")
      self:SetFrameLevel(99)
  end
}

--> Clear KOS Player List <-----------------------------------------
StaticPopupDialogs["WorldPVP_CONFIRM_CLEAR_KOS_PLAYER_LIST"] = {
  text = L["确定要清空KOS玩家列表？"],
  button1 = YES,
  button2 = NO,
  OnAccept = function()
      wipe(NS.KosList)
      WorldPVP_KOS:Recalculate()
      NS.PrintAddonMessage("|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t |cff8fdaff" .. L["KOS玩家列表已清空"] .. "|r")
  end,
  timeout = 0,
  whileDead = 1,
  hideOnEscape = 1,
  showAlert = 1,
  OnShow = function(self)
      self:SetFrameStrata("FULLSCREEN_DIALOG")
      self:SetFrameLevel(99)
  end
}

--> Clear KOS Guild List <------------------------------------------
StaticPopupDialogs["WorldPVP_CONFIRM_CLEAR_KOS_GUILD_LIST"] = {
  text = L["确定要清空KOS公会列表？"],
  button1 = YES,
  button2 = NO,
  OnAccept = function()
      wipe(NS.KosGuildList)
      WorldPVP_KOS:RecalculateGuildList()
      NS.PrintAddonMessage("|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t |cff8fdaff" .. L["KOS公会列表已清空"] .. "|r")
  end,
  timeout = 0,
  whileDead = 1,
  hideOnEscape = 1,
  showAlert = 1,
  OnShow = function(self)
      self:SetFrameStrata("FULLSCREEN_DIALOG")
      self:SetFrameLevel(99)
  end
}



