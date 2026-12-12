---------------------------------------------------------------------------------------------------
--|> DATABASE
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local time = time
local pairs = pairs
local wipe = wipe

--: Constants :------------------------
local SECOND_IN_DAY = 86400
NS.DATABASE_VERSION = 4
local DATABASE_VERSION = NS.DATABASE_VERSION

--> Optimize Database <----------------------------------------------
local function OptimizeDatabase(currentTime, days)
    NS.Options.Database.LastCleaned = currentTime
    NS.Options.Database.VERSION = DATABASE_VERSION
    local additionalTime = days * SECOND_IN_DAY

    for player, k in pairs(NS.PlayerDB) do
        --* v2 -  clean old db leftovers (Name)
        if NS.PlayerDB[player].Role then
            NS.PlayerDB[player].RL = NS.PlayerDB[player].Role
            NS.PlayerDB[player].Role = nil
        end
        if NS.PlayerDB[player].Race then
            NS.PlayerDB[player].RC = NS.PlayerDB[player].Race
            NS.PlayerDB[player].Race = nil
        end
        if NS.PlayerDB[player].Guild then
            NS.PlayerDB[player].G = NS.PlayerDB[player].Guild
            NS.PlayerDB[player].Guild = nil
        end
        if NS.PlayerDB[player].Class then
            NS.PlayerDB[player].C = NS.PlayerDB[player].Class
            NS.PlayerDB[player].Class = nil
        end
        if NS.PlayerDB[player].Timestamp then
            NS.PlayerDB[player].T = NS.PlayerDB[player].Timestamp
            NS.PlayerDB[player].Timestamp = nil
        end
        if NS.PlayerDB[player].Level then
            NS.PlayerDB[player].L = NS.PlayerDB[player].Level
            NS.PlayerDB[player].Level = nil
        end
        if NS.PlayerDB[player].Estimated ~= nil then
            NS.PlayerDB[player].E = NS.PlayerDB[player].Estimated
            NS.PlayerDB[player].Estimated = nil
        end
        if NS.PlayerDB[player].E == false then
            NS.PlayerDB[player].E = nil
        end

        --* v1 -  clean old db leftovers (Name)
        if NS.PlayerDB[player].Name then
            NS.PlayerDB[player].Name = nil
        end

        --* v0 - Clean out players not seen since x days
        if k.T and k.T + additionalTime < currentTime then
            wipe(NS.PlayerDB[player])
            NS.PlayerDB[player] = nil
        end
    end
end

--> CLEAN DB: Specific Days <----------------------------------------
function NS.CleanDB_SpecificDays(days)
    days = days or NS.Options.Database.CleanTime
    local currentTime = time()
    if NS.Options.Database.VERSION ~= DATABASE_VERSION then
        OptimizeDatabase(currentTime, days)
    elseif NS.Options.Database.LastCleaned + SECOND_IN_DAY < currentTime then -- only update once a day
        OptimizeDatabase(currentTime, days)
    end
end

--> Load Database <--------------------------------------------------
function NS.LoadDB()
    -- LOAD PROFILE DB (现在使用profile代替char,支持配置文件功能)
    NS.profileDB = LibStub("AceDB-3.0"):New("_WorldPVP_chardb", NS._DefaultOptions, "Default")
    NS.Options = NS.profileDB.profile.Options

    if NS.Options.Database and NS.Options.Database.LastCleaned == 0 then
        NS.Options.Database.LastCleaned = time()
    end

    -- LOAD CHARACTER DB (单角色数据,不参与配置文件共享)
    NS.charDB = LibStub("AceDB-3.0"):New("_WorldPVP_chardb_char", { char = { PlayerData = {} } }, true)

    -- 注册配置文件变更回调
    NS.profileDB:RegisterCallback("OnProfileChanged", NS.OnProfileChanged)
    NS.profileDB:RegisterCallback("OnProfileCopied", NS.OnProfileChanged)
    NS.profileDB:RegisterCallback("OnProfileReset", NS.OnProfileChanged)

    -- KOS列表迁移:从旧版角色的KOS列表迁移到全局列表
    if NS.KOS and NS.KOS.MigrateKosList then
        NS.KOS.MigrateKosList()
    end

    -- 强制设置标题栏高度为20
    if NS.Options.Frames then
        NS.Options.Frames.Header = NS.Options.Frames.Header or {}
        NS.Options.Frames.Header.Height = 20
    end

    -- 强制设置排序超时值（基准值统一维护在 Config/Defaults.lua 的 NS.SortingActiveTimeout）
    if NS.Options.Sorting then
        NS.Options.Sorting.NearbyActiveTimeout = NS.SortingActiveTimeout or 25
        NS.Options.Sorting.NearbyInactiveTimeout = NS.SortingInactiveTimeout or ((NS.SortingActiveTimeout or 25) + 5)
    end

  -- LOAD GLOBAL (ACCOUNT-WIDE) DB
  NS.globalDB = LibStub("AceDB-3.0"):New("_WorldPVP_globaldb", {}, false)

  -- 初始化KOS列表(全局账号共享) - 始终持久化
  NS.KosList = NS.globalDB.global.KosList or {}
  NS.globalDB.global.KosList = NS.KosList

  -- WeizForever: details kept with each KOS player (class, level, guild, added time, reason).
  -- PlayerDB cannot hold these: without persistence it is wiped seconds after a player leaves.
  NS.KosInfo = NS.globalDB.global.KosInfo or {}
  NS.globalDB.global.KosInfo = NS.KosInfo

  -- 初始化KOS公会列表(全局账号共享) - 始终持久化
  NS.KosGuildList = NS.globalDB.global.KosGuildList or {}
  NS.globalDB.global.KosGuildList = NS.KosGuildList

  -- 初始化胜负数据(全局账号共享) - 始终持久化，同KOS列表
  NS.WinLoseData = NS.globalDB.global.WinLoseData or {}
  NS.globalDB.global.WinLoseData = NS.WinLoseData

  -- 初始化KOS列表GUID索引(全局账号共享) - 用于服务器名变更时自动迁移
  NS.KosListGUIDIndex = NS.globalDB.global.KosListGUIDIndex or {}
  NS.globalDB.global.KosListGUIDIndex = NS.KosListGUIDIndex

  -- 根据选项决定是否使用持久化的PlayerDB
  if NS.Options.Database and NS.Options.Database.DisablePersistence then
      -- 禁用持久化：清理旧的持久化 PlayerDB 数据（保留KOS列表）
      -- 将 PlayerDB 字段从 AceDB 中完全移除，这样 AceDB 保存时不会包含历史数据
      NS.globalDB.global.PlayerDB = nil
      -- 使用完全独立的临时内存表，不关联到 AceDB
      NS.PlayerDB = {}
      
      -- 开启动态内存管理定时器
      if NS.StartMemoryCleanupTimer then
          NS.StartMemoryCleanupTimer()
      end
  else
      -- 启用持久化：使用AceDB管理的数据库
      NS.globalDB.global.PlayerDB = NS.globalDB.global.PlayerDB or {}
      NS.PlayerDB = NS.globalDB.global.PlayerDB
      
      -- 停止动态内存管理（如果运行中）
      if NS.StopMemoryCleanupTimer then
          NS.StopMemoryCleanupTimer()
      end
  end

  -- 检查版本升级(在 CleanDB_SpecificDays 之前执行)
  NS.VersionUpgradeCheck()

  -- MAINTAIN DB (仅在启用持久化时执行)
  if not (NS.Options.Database and NS.Options.Database.DisablePersistence) then
      NS.CleanDB_SpecificDays(NS.Options.Database.CleanTime)
  end
end

--> 配置文件变更回调函数
function NS.OnProfileChanged(event, database, newProfileKey)
    -- 重新加载选项
    NS.Options = database.profile.Options

    if NS.Options.Database and NS.Options.Database.LastCleaned == 0 then
        NS.Options.Database.LastCleaned = time()
    end

    -- 强制设置标题栏高度为20
    if NS.Options.Frames then
        NS.Options.Frames.Header = NS.Options.Frames.Header or {}
        NS.Options.Frames.Header.Height = 20
    end

    -- 强制设置排序超时值（基准值统一维护在 Config/Defaults.lua 的 NS.SortingActiveTimeout）
    if NS.Options.Sorting then
        NS.Options.Sorting.NearbyActiveTimeout = NS.SortingActiveTimeout or 25
        NS.Options.Sorting.NearbyInactiveTimeout = NS.SortingInactiveTimeout or ((NS.SortingActiveTimeout or 25) + 5)
    end

    -- 重新初始化UI
    if NS.CoreUI and NS.CoreUI.Initialize then
        NS.CoreUI.Initialize()
    end
end
