-----------------------------------------------------------
--|> UNIT MENU
--: 在单位右键菜单（新版 Menu 体系）中添加 KOS 添加/移除选项
--: 16001 客户端使用 Menu.ModifyMenu + MENU_UNIT_<TYPE> 标签扩展菜单
-----------------------------------------------------------
local _, NS = ...

--> 需要追加 KOS 选项的菜单标签（目标框体对玩家目标按关系分派：
--: 可合作→PLAYER，敌对→ENEMY_PLAYER；TARGET 仅用于非玩家目标）
local MENU_TAGS = {
  "MENU_UNIT_PLAYER",
  "MENU_UNIT_ENEMY_PLAYER",
}

--> ShowMenu <--------------------------------------------------------
--: 向单个菜单描述追加 KOS 按钮；unit 不合法或不在 PlayerDB 时静默跳过
local function ShowMenu(rootDescription, contextData)
  local unit = contextData and contextData.unit
  if (not unit) or (not NS.IsUnitValidForTracking(unit)) then
    return
  end

  local playerName = NS.GetFullNameOfUnit(unit)
  if not playerName then
    return
  end

  -- 玩家可能尚未被名字板/target 扫描进 PlayerDB，菜单打开时手里就有 unit，
  -- 直接补录职业，保证 KOS 选项始终可用
  if not NS.PlayerDB[playerName] then
    local _, class = UnitClass(unit)
    local level, guild = UnitLevel(unit), GetGuildInfo(unit)
    NS.PlayerDB[playerName] = {
      C = class,
      L = (not issecretvalue(level)) and level or nil,
      G = (not issecretvalue(guild)) and guild or nil,
    }
  end
  if not NS.PlayerDB[playerName].C then -- confirm class exists in db
    return
  end

  local classColoredPlayerName = WrapTextInColorCode(playerName, select(4, GetClassColor(NS.PlayerDB[playerName].C)))

  -- KOS 玩家 / KOS 公会的菜单文本都依赖 menuPlayerName 拆服务器名，先设置
  NS.KOS.menuPlayerName = playerName

  rootDescription:CreateDivider()
  rootDescription:CreateTitle("|cffffffffWeiz|cffffa012Forever|r")
  rootDescription:CreateButton(NS.KOS.SetMenuText(playerName), function()
    NS.KOS.ChangeKosStatus(classColoredPlayerName)
  end)
  rootDescription:CreateButton(NS.KOS.ReasonMenuText(playerName), function()
    NS.KOS.menuPlayerName = playerName
    NS.KOS.AddPlayerWithReason(classColoredPlayerName)
  end)

  -- 有公会时追加 KOS 公会选项
  local guildName = GetGuildInfo(unit)
  if guildName and guildName ~= "" then
    rootDescription:CreateButton(NS.KOS.Guild.SetMenuText(guildName), function()
      NS.KOS.Guild.ChangeKosGuildStatus(guildName)
    end)
    rootDescription:CreateButton(NS.KOS.Guild.ReasonMenuText(guildName), function()
      NS.KOS.menuPlayerName = playerName
      NS.KOS.Guild.AddGuildWithReason(guildName)
    end)
  end
end

--> Register Menu Modifications <------------------------------------
for _, tag in ipairs(MENU_TAGS) do
  Menu.ModifyMenu(tag, function(owner, rootDescription, contextData)
    -- pcall 兜底：任何 secret 值污染都不能打断暴雪菜单构建
    pcall(ShowMenu, rootDescription, contextData)
  end)
end
