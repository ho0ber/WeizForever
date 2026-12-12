---------------------------------------------------------------------------------------------------
--|> Defaults
---------------------------------------------------------------------------------------------------
local _, NS = ...

NS._DefaultOptions = {}

--: Create Default Options
---------------------------------------
local Options = {}

--: Addon
---------------------------------------
Options.Addon = {
  Enabled = true,
  EnabledInBattlegrounds = true,
  EnabledInArena = false,
  --DisabledWhenWarmodeOff = false,
  --DisabledWhenWarmodeOffSanctuaries = true,  --------适配WLK
  DisabledInSanctuary = false,
  Debug = false
}

--: Region
---------------------------------------
Options.Region = {
  ConvertRussianNames = false,
  ConvertRussianGuilds = false
}

--: Lab
---------------------------------------
Options.Lab = {
  DynamicProcessing = false
}

--: Database
---------------------------------------
Options.Database = {
  CleanTime = 7,
  LastCleaned = 0,
  DisablePersistence = true
}

--: Window
---------------------------------------
Options.Window = {
  Locked = false,
  Pinned = false,
  Collapsed = false,
  Visible = true
}

--: LDB
---------------------------------------
Options.LDB = {
  minimapPos = 222,
  minimap = true
}

--: Alerts
---------------------------------------
Options.Alerts = {
  PhasingChat = false
}

--: Audio Alerts
---------------------------------------
Options.AudioAlerts = {
  DetectedPlayerSound = true,
  SoundChannel = "Master",
  DetectedPlayerSoundBGDisabled = false,
  DisableInSanctuary = true,
  DetectedPlayerSoundFile = "WorldPVP: Notice 1"
}

--: Bars
---------------------------------------
Options.Bars = {
  MaxNumBars = 80,
  AlphaDead = 0.8,
  AlphaInactive = 0.6,
  AlphaDefault = 1,
  RowHeight = 17,
  VerticalSpacing = 1,
  Texture = "WorldPVP: StatusBar",
  BarTexture = "WorldPVP: Bar-BG",
  BarSolid = "WorldPVP: SolidStatus",
  NameFont = "Accidental Presidency",
  NameFontSize = 14,
  LevelFont = "Accidental Presidency Italic",
  LevelFontSize = 15,
  GuildFont = "Accidental Presidency",
  GuildFontSize = 13,
  ShowUnattackable = false,
  DisableRealTimeHealth = true,
  ClearPlayerDBOnClearList = true,
  ShowRadar = false,
  ShowUnattackableColor = {
    ["r"] = NS.ColorsLUT["unattackableLight"].r,
    ["g"] = NS.ColorsLUT["unattackableLight"].g,
    ["b"] = NS.ColorsLUT["unattackableLight"].b,
    ["hex"] = NS.ColorsLUT["unattackableLight"].hex
  }
}

--: Sorting
---------------------------------------
-- 单一维护点：附近玩家活跃超时（秒）；不活跃超时 = 活跃超时 + 5
-- Database.lua 的强制设置和 Pulse.lua 的兜底值均引用 NS.SortingActiveTimeout
NS.SortingActiveTimeout = 55
-- WeizForever: players stay listed for two minutes after they were last detected. The status
-- dot before the name shows how fresh that detection is: green, then amber, then grey.
NS.SortingInactiveTimeout = 120
NS.StatusAmberAfter = 40
NS.StatusGreyAfter = 80
Options.Sorting = {
  NearbyActiveTimeout = NS.SortingActiveTimeout,
  NearbyInactiveTimeout = NS.SortingInactiveTimeout
}

--: Frames
---------------------------------------
Options.Frames = {
  BackgroundColor = {
    ["r"] = 0.039,
    ["g"] = 0.039,
    ["b"] = 0.039,
    ["a"] = 0.47
  },
  BorderColor = {
    ["r"] = 0,
    ["g"] = 0,
    ["b"] = 0,
    ["a"] = 1
  },
  PlayerTooltips = true,
  KOSGameTooltip = true,
  AutoResize = false,
  Width = 400,
  -- v17.5修复：将默认高度从247调整为217
  -- 匹配用户习惯的11行玩家列表显示，避免窗口显示为正方形
  Height = 217,
  X = nil,
  Y = nil,
  Scale = 1,
  Point = "CENTER",
  BorderSize = 1,
  --: Scroll Frame
  Scroll = {
    Height = 0
  },
  --: List Frame
  List = {
    Height = 0
  },
  --: Header Frame
  Header = {
    Height = 20,
    BackgroundColor = {
      ["r"] = 0.039,
      ["g"] = 0.039,
      ["b"] = 0.039,
      ["a"] = 0.9
    },
    Font = "Roboto Condensed BoldItalic"
  },
  --: StatusPopUp Frame
  StatusPopUp = {
    Height = 24,
    Font = "Accidental Presidency",
    FontOutline = "OUTLINE",
    BackgroundColor = {
      ["r"] = 1,
      ["g"] = 1,
      ["b"] = 1,
      ["a"] = 0.8
    },
    BorderColor = {
      ["r"] = 0,
      ["g"] = 0,
      ["b"] = 0,
      ["a"] = 1
    }
  }
}

--: Stealth Alert
---------------------------------------
--: KOS
---------------------------------------
Options.KOS = {
  AudioAlert = true,
  SoundChannel = "Master",
  AudioAlertFile = "WorldPVP: Notice 3",
  ChatAlert = true,
  TaskbarAlert = true,
  GuildAlert = true,
  ShowCurrentRealmOnlyPlayer = true,
  ShowCurrentRealmOnlyGuild = true,
  DisableInSanctuary = true,
  WinLoseEnabled = true,      -- KOS胜负功能（默认开启）
  WinLoseShowTooltip = true,  -- KOS胜负鼠标提示（默认开启）
  WinLoseAccountWide = false  -- KOS胜负全账号模式（默认关闭）
}

--: Crosshair
---------------------------------------
Options.Crosshair = {
  Enabled = true,
  FriendlyCrosshairs = false,
  EnableNonPVPTargets = true,
  Alpha = 1,
  YOffset = 0, --: 垂直位置偏移（负值上移，正值下移）
  Scale = 1,
  ShowBountyOverlay = false,
  NameEnabled = false,
  GuildEnabled = false,
  ShowRange = true,
  LineThickness = 1,
  LineAlpha = 0.4
}

-- ace3 wildcard
Options["*"] = {}

-- ⚒️ Calculate additional sizes based on the dimensions of other elements
---------------------------------------
--: Dynamic values adjusted from other values needed during initial frame construction
Options.Frames.List.Height = Options.Bars.RowHeight + Options.Bars.VerticalSpacing
-- v17.5修复：计算滚动区域高度，精确匹配217像素的窗口高度
-- 公式：11行玩家列表高度 + 垂直间距 + 标题栏高度 - 1像素调整
Options.Frames.Scroll.Height = (Options.Frames.List.Height * 11) + Options.Bars.VerticalSpacing + Options.Frames.Header.Height - 1  -- 匹配217高度
-- 设置窗口总高度为滚动区域高度
Options.Frames.Height = Options.Frames.Scroll.Height
-- 计算列表总高度（最大玩家数）
Options.Frames.List.Height = Options.Frames.List.Height * Options.Bars.MaxNumBars

-- ➡️ Apply Defaults
---------------------------------------
NS._DefaultOptions = {
  profile = {
    -- 选项配置数据现在存储在profile层,支持配置文件功能
    Options = Options
  },
  char = {
    -- 单角色数据,不参与配置文件共享
    PlayerData = {}
  }
}
