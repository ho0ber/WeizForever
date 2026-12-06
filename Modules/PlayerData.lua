---------------------------------------------------------------------------------------------------
-- |> DATA PROCESSING
-- 📌 Functions that help acquire and manage data involving the PlayerDB
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
-- ⚠️ 16001 客户端注意：UnitName(unit) 的第二返回值是"姓氏"而不是服务器名，
--    任何把 UnitName 第二返回值当服务器拼接的逻辑都会导致名字截断 + 误判跨服。
--    完整两段名（"名 姓"，空格分隔）必须用 GetUnitName(unit) 获取，
--    跨服判定必须用 UnitRealmRelationship(unit) ~= LE_REALM_RELATION_SAME。
local UnitRealmRelationship = UnitRealmRelationship
local LE_REALM_RELATION_SAME = LE_REALM_RELATION_SAME
local GetGuildInfo = GetGuildInfo
local UnitCanAttack = UnitCanAttack
local UnitExists = UnitExists
local UnitClass = UnitClass
local UnitRace = UnitRace
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local UnitOnTaxi = UnitOnTaxi
local UnitIsPlayer = UnitIsPlayer
local GetUnitName = GetUnitName
local UnitLevel = UnitLevel
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitIsEnemy = UnitIsEnemy
local UnitGUID = UnitGUID
local UnitFactionGroup = UnitFactionGroup
local select = select
local gsub = gsub
local strmatch = strmatch
local pcall = pcall
local time = time
local GetTime = GetTime

--> Friendly Tracking <----------------------------------------------
-- 友方轻量统计：仅以 GUID 为键记录数量，不写 PlayerDB / PlayerActiveCache /
-- 各敌方列表，避免污染姓名板条、tooltip、KOS 等展示层。
-- 名字仅作调试预留字段，不参与匹配；条目由 ManageListTimeouts 按与敌方
-- 相同的 NearbyActiveTimeout 衰减规则清理，无持续积累。
NS.FriendlyNearby = NS.FriendlyNearby or {}

-- 友方数据采集：GUID 去重（名字板/target/mouseover 多触发点自然合并）
function NS.GetFriendlyUnitData(unit)
  local GUID = UnitGUID(unit)
  -- 16001：secret GUID 不能做表键，跳过本次（下次未污染执行补上）
  if not GUID or issecretvalue and issecretvalue(GUID) then
    return
  end
  local entry = NS.FriendlyNearby[GUID]
  if entry then
    entry.TimeUpdated = GetTime()
  else
    NS.FriendlyNearby[GUID] = { Name = GetUnitName(unit), TimeUpdated = GetTime() }
    NS.UpdateNearbyCount()
  end
end

-- 清空友方统计（TEST_MODE 切换 / 清空列表 / 换图重置时调用）
function NS.ClearFriendlyNearby()
  NS.FriendlyNearby = {}
  NS.UpdateNearbyCount()
end

--> AddNewPlayer <---------------------------------------------------
-- : Updates data in the PlayerActiveCache
-- : Sends data off the Lists to be processed
local function AddNewPlayer(GUID, name)
  -- Update PlayerCache info
  NS.PlayerActiveCache[GUID] = NS.PlayerActiveCache[GUID] or {}
  NS.PlayerActiveCache[GUID].GUID = GUID
  -- NAME
  NS.PlayerActiveCache[GUID].Name = name

  -- DISPLAY NAME
  if NS.Options.Region.ConvertRussianNames == true then
    NS.PlayerActiveCache[GUID].displayName = NS.ConvertString_CyrillicToRomanian(gsub(name, "-(.*)", ""))
  else
    NS.PlayerActiveCache[GUID].displayName = gsub(name, "-(.*)", "")
  end

  -- DISPLAY GUILD
  if NS.Options.Region.ConvertRussianGuilds then
    NS.PlayerActiveCache[GUID].displayGuild = NS.ConvertString_CyrillicToRomanian(NS.PlayerDB[name].G)
  else
    NS.PlayerActiveCache[GUID].displayGuild = NS.PlayerDB[name].G
  end

  -- LEVEL
  NS.PlayerActiveCache[GUID].L = NS.PlayerDB[name].L
  NS.PlayerActiveCache[GUID].E = NS.PlayerDB[name].E
end

--> UpdatePlayerActiveCache <----------------------------------------
local newPlayerOnList = false
function NS.UpdatePlayerActiveCache(name, stealth, dead, role, GUID)
  -- Verify GUID exists
  if not GUID or not name then
    return
  end

  -- : Check for player already in cache

  if not NS.PlayerActiveCache[GUID] then
    AddNewPlayer(GUID, name)
    newPlayerOnList = true
  end

  -- : STEALTH
  if stealth ~= nil then
    NS.PlayerActiveCache[GUID].Stealth = stealth
  end

  -- : DEAD
  if dead ~= nil then
    NS.PlayerActiveCache[GUID].Dead = dead
    if dead then
      NS.PlayerActiveCache[GUID].Health = 0
    elseif not dead and NS.PlayerActiveCache[GUID].Health == 0 then
      NS.PlayerActiveCache[GUID].Health = 1
    end
  end

  -- : Formatted Guild
  if (not NS.PlayerActiveCache[GUID].displayGuild) and NS.PlayerDB[name].G then
    NS.PlayerActiveCache[GUID].displayGuild = NS.ConvertString_CyrillicToRomanian(NS.PlayerDB[name].G)
  end

  -- : ROLE
  if role ~= nil then
    NS.PlayerActiveCache[GUID].RL = role
    NS.PlayerDB[name].RL = role
  end

  NS.AddPlayerDataToNearby(GUID, newPlayerOnList)

  newPlayerOnList = false
end

--> Role Inference <-------------------------------------------------
-- 替代原 CLEU 的法术ID角色判定（GetRoleFromSpellId）
-- 60 级版本无其他可靠信号（能量类型）：任何德鲁伊都可变形、牧师/萨满恒为法力，
-- 故只保留固定输出职业的静态判定，其余职业不判角色。
function NS.GetUnitRole(class)
  if class == "ROGUE" or class == "MAGE" or class == "WARLOCK" or class == "HUNTER" then
    return "DAMAGER"
  end
  return nil
end

--> Get Unit Data <--------------------------------------------------
local currentTime
local fullName
local getGUID
local unitUpdateThreshold = 120 -- 2 minutes between guild/race/level/role checks
function NS.GetUnitData(unit)
  if not unit then
    return
  end
  -- 三态分类：true=敌方（或 TEST_MODE 下所有玩家），"friendly"=友方，false/nil=忽略
  local trackClass = NS.IsUnitValidForTracking(unit)
  if UnitExists(unit) and trackClass then
    -- 友方走轻量计数分支（普通模式），不进入敌方完整数据路径
    if trackClass == "friendly" then
      return NS.GetFriendlyUnitData(unit)
    end
    currentTime = time()
    fullName = NS.GetFullNameOfUnit(unit) or nil
    getGUID = UnitGUID(unit) or nil
    -- 16001：污染执行下 UnitGUID 返回 secret string，用它做表键会抛错，secret 时按未获取处理
    if issecretvalue and issecretvalue(getGUID) then
      getGUID = nil
    end
    if fullName and getGUID then
      -- : Add player to DB if not found（C 缺失时也补填，secret 跳过后下次可补上）
      if not NS.PlayerDB[fullName] or not NS.PlayerDB[fullName].C then
        NS.PlayerDB[fullName] = NS.PlayerDB[fullName] or {}
        local _, classToken = UnitClass(unit)
        if classToken and not (issecretvalue and issecretvalue(classToken)) then
          NS.PlayerDB[fullName].C = classToken
          NS.PlayerDB[fullName].RL = NS.GetUnitRole(classToken)
        end
      end

      NS.PlayerDB[fullName].T = currentTime

      -- : Update player info if estimated or past update threshold
      if NS.PlayerDB[fullName].T + unitUpdateThreshold > currentTime or NS.PlayerDB[fullName].E then
        -- 16001：GetGuildInfo 可能返回 secret string，下游 KOS/tooltip 会拼接，
        -- secret 时跳过入库（下次未污染执行补上）
        local guildName = GetGuildInfo(unit)
        if not (issecretvalue and issecretvalue(guildName)) then
          NS.PlayerDB[fullName].G = guildName
        end
        -- 16001：UnitLevel 可能返回 secret number，而下游 FormatLevelString 会对等级做
        -- 比较（<、>、==）和字符串拼接，任何一种都会抛 secret 错误，这里先清洗
        local unitLevel = UnitLevel(unit)
        if issecretvalue and issecretvalue(unitLevel) then
          unitLevel = nil
        end
        NS.PlayerDB[fullName].L = unitLevel
        NS.PlayerDB[fullName].RC = UnitRace(unit)
      end

      -- : Player On Bars?
      if NS.PlayersOnBars[getGUID] and NS.PlayerActiveCache[getGUID] then
        NS.PlayerActiveCache[getGUID].OnTaxi = UnitOnTaxi(unit) or nil
        NS:UnitHealthEvent(unit)
      end

      NS.PlayerDB[fullName].E = nil
      if NS.KosList[fullName] then
        NS.KOS.SyncInfo(fullName) -- WeizForever: keep KOS details current
      end
      NS.UpdatePlayerActiveCache(fullName, nil, nil, nil, getGUID) -- (name, stealth, dead, role, GUID)
    end
  end
end

--> Remove Friendly Player <-----------------------------------------
local removeFriendGUID
local function RemoveFriendlyPlayer(unit)
  removeFriendGUID = UnitGUID(unit) or nil
  -- 16001：secret GUID 不能做表键，跳过本次（下次未污染执行补上）
  if not removeFriendGUID or issecretvalue and issecretvalue(removeFriendGUID) then
    return
  end

  --: Remove from Cache
  NS.PlayerActiveCache[removeFriendGUID] = nil

  --: Remove player for lists
  -- Alive
  if NS.ActiveList[removeFriendGUID] then
    NS.ActiveList[removeFriendGUID].TimeAdded = 0
    NS.ActiveList[removeFriendGUID].TimeUpdated = 0
  elseif NS.ActiveDeadList[removeFriendGUID] then
    -- Dead
    NS.ActiveDeadList[removeFriendGUID].TimeAdded = 0
    NS.ActiveDeadList[removeFriendGUID].TimeUpdated = 0
  elseif NS.InactiveList[removeFriendGUID] then
    -- Inactive
    NS.InactiveList[removeFriendGUID].TimeAdded = 0
    NS.InactiveList[removeFriendGUID].TimeUpdated = 0
  elseif NS.InactiveDeadList[removeFriendGUID] then
    -- Inactive Dead
    NS.InactiveDeadList[removeFriendGUID].TimeAdded = 0
    NS.InactiveDeadList[removeFriendGUID].TimeUpdated = 0
  end

  --: Wipe from Current List
  if NS.CurrentNameplates[removeFriendGUID] then
    NS.CurrentNameplates[removeFriendGUID] = nil
  end

  --: Refresh list by re-checking timeouts (which we zeroed)
  NS.ManageListTimeouts()
end

--> Is Unit Valid For Tracking <-------------------------------------
function NS.IsUnitValidForTracking(unit)
  --: Is Player?
  if (not unit) or (not UnitIsPlayer(unit)) then -- input check
    return false
  end

  --: "Unknown" check
  -- (The name given to players in edge cases were blizzard does not yet have the name of the unit)
  -- 16001：secret string 清洗，secret 时按"名称未就绪"处理
  local checkName = GetUnitName(unit)
  if not checkName or issecretvalue and issecretvalue(checkName) or checkName == "Unknown" then
    return false
  end

  --: Test Mode - treat all players as enemies (including self)
  if WorldPVP.TEST_MODE then
    return true
  end

  --: Can we attack this unit?
  if UnitCanAttack("player", unit) or UnitIsEnemy("player", unit) then -- enemy player check
    return true
  end

  --: Check for previously mind-controlled friendly players
  -- （曾被当敌方追踪过的友方，从敌方列表中清除后本轮不计）
  local mcGUID = UnitGUID(unit)
  if not (issecretvalue and issecretvalue(mcGUID)) and NS.PlayerActiveCache[mcGUID] and select(1, UnitFactionGroup(unit)) == NS.Player.Faction then
    RemoveFriendlyPlayer(unit)
    return nil
  end

  --: Friendly player - 走轻量计数分支（GetUnitData 内分流）
  return "friendly"
end


-->  Get Full Name of Unit <-----------------------------------------
-- 16001（无服务器概念服）：返回 "名 姓-服务器" 格式的完整名。
-- 实测该服 UnitRealmRelationship 对所有玩家返回 1(VIRTUAL) 或 2(COALESCEd)，
-- 永远不存在 0(SAME)，因此不能用作跨服判定——所有玩家一律按同服处理。
function NS.GetFullNameOfUnit(unit)
  if not unit then -- check for unit
    return
  end

  -- 完整两段名（"名 姓"，空格分隔；不含服务器名）
  -- 16001：污染执行下 GetUnitName 可能返回 secret string，任何比较/拼接都会报错，
  -- secret 时静默跳过（无法还原为普通字符串）
  local name = GetUnitName(unit)
  if not name or issecretvalue and issecretvalue(name) or name == "" then
    return
  end

  -- 防御性剥离可能存在的 "-" 服务器后缀（如 "名-*"）
  name = strmatch(name, "^(.-)%-") or name

  -- 【16001 暂停：跨服判定】该服 RealmRelationship 只有 1/2 没有 0，无法判定跨服，
  -- 恢复服务器概念后取消注释即可启用
  -- local ok, rel = pcall(UnitRealmRelationship, unit)
  -- if ok and rel and rel ~= (LE_REALM_RELATION_SAME or 0) then
  --   -- 跨服：对端服务器名不可知，统一用 "-*" 标记
  --   return name .. "-*"
  -- end

  -- 同服：统一补上本服服务器名（16001 无真实跨服玩家）
  return name .. "-" .. NS.PlayerRealm
end


-->  三喵：复制一份，专为CrossHair取名字用
-- 16001：返回完整两段名（该服无服务器概念，所有玩家按同服处理，不加 *）
function NS.GetCHNameOfUnit(unit)
  if not unit then -- check for unit
    return
  end

  -- 完整两段名（"名 姓"，空格分隔；不含服务器名）
  -- 16001：secret string 清洗，同 GetFullNameOfUnit
  local CHname = GetUnitName(unit)
  if not CHname or issecretvalue and issecretvalue(CHname) or CHname == "" then
    return
  end

  -- 防御性剥离可能存在的 "-" 服务器后缀（如 "名-*"）
  CHname = strmatch(CHname, "^(.-)%-") or CHname

  -- 【16001 暂停：跨服判定】恢复服务器概念后取消注释即可启用
  -- local ok, rel = pcall(UnitRealmRelationship, unit)
  -- if ok and rel and rel ~= (LE_REALM_RELATION_SAME or 0) then
  --   return CHname .. "*"
  -- end

  return CHname
end

--> UnitHealthCheck <------------------------------------------------
-- 16001：UnitHealth/UnitHealthMax 可能返回 secret number，任何算术运算都会报错。
-- 读取时用 issecretvalue 清洗：secret 时返回 nil，血量百分比直接跳过刷新。
local function GetUnitHealthPercent(unit)
  local hp, hpMax = UnitHealth(unit), UnitHealthMax(unit)
  -- issecretvalue 由客户端提供（不存在时视为非 secret）
  if issecretvalue and (issecretvalue(hp) or issecretvalue(hpMax)) then
    return nil
  end
  if not hp or not hpMax or hpMax == 0 then
    return nil
  end
  return hp / hpMax * 100
end

local function UnitHealthCheck(unit, GUID)
  NS.PlayerActiveCache[GUID].Dead = UnitIsDeadOrGhost(unit)
  local pct = GetUnitHealthPercent(unit)
  if pct then
    NS.PlayerActiveCache[GUID].Health = pct
    NS.RefreshBarByGUID(GUID)
  end
end

--> ⚡ : UNIT_HEALTH ---------------------------------------
function NS.UnitHealthEvent(_, unit)
  -- 死亡判定不受 DisableRealTimeHealth 影响：先标记死亡状态
  local GUID = UnitGUID(unit)
  -- 16001：secret GUID 不能做表键，跳过本次（下次未污染执行补上）
  if not GUID or issecretvalue and issecretvalue(GUID) then
    return
  end
  if NS.IsUnitValidForTracking(unit) and NS.PlayersOnBars[GUID] then
    NS.PlayerActiveCache[GUID].Dead = UnitIsDeadOrGhost(unit)
    -- 选项关闭时只跳过实时血量刷新，死亡标记仍需生效
    if NS.Options.Bars.DisableRealTimeHealth then
      return
    end
    UnitHealthCheck(unit, GUID)
  end
end
