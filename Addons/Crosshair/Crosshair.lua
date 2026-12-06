---------------------------------------------------------------------------------------------------
--|> CROSSHAIR
-- 📌 Places a crosshair on a nameplate.
-- 📌 Filtered for player targets that are hostile player with support for icons, text etc attachments
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: Libraries :------------------------
local RC = LibStub("LibRangeCheck-3.0")

--: NAMESPACE :------------------------
NS.Crosshair = {}
NS.Crosshair.Enabled = false
--: LOCALS :---------------------------
NS.Crosshair = {}
NS.Crosshair.Enabled = false
local eventFrame = CreateFrame("frame")
local RangeCheckTicker

--: 🆙 Upvalues :----------------------
local RAID_CLASS_COLORS = RAID_CLASS_COLORS
local issecretvalue = issecretvalue
local UIFrameFadeIn = UIFrameFadeIn
local InCombatLockdown = InCombatLockdown
local IsItemInRange = IsItemInRange
local UnitIsUnit = UnitIsUnit
local C_NamePlate = C_NamePlate
local UnitClass = UnitClass
local UnitIsConnected = UnitIsConnected
local IsFlying = IsFlying
local IsUsableItem = IsUsableItem
local select = select
local C_Timer_NewTicker = C_Timer.NewTicker
local UnitIsPlayer = UnitIsPlayer
local UnitCanAttack = UnitCanAttack
local UnitIsEnemy = UnitIsEnemy

--> Hide <-----------------------------------------------------------
local function HideCrosshair()
    WorldPVP_CrosshairFrame:Hide()
    WorldPVP_CrosshairFrame.active = nil
end

--> Show <-----------------------------------------------------------
local function ShowCrosshair()
    if NS.Options.Crosshair.Enabled then
        UIFrameFadeIn(WorldPVP_CrosshairFrame, 0.1, 0, NS.Options.Crosshair.Alpha)
        WorldPVP_CrosshairFrame:Show()
        WorldPVP_CrosshairFrame.active = true
    else
        NS.Crosshair.Disable()
    end
end

function NS.HideCrosshair()
    HideCrosshair()
end

function NS.ShowCrosshair()
    ShowCrosshair()
end

--> CONFIGURE RANGE <------------------------------------------------
local function ConfigureRange()
    if NS.Options.Crosshair.ShowRange then
        WorldPVP_CrosshairFrame.RangeText:Show()
    else
        WorldPVP_CrosshairFrame.RangeText:Hide()
    end
end

-->  SET CLASS COLORS <----------------------------------------------
-- 16001：污染执行下 UnitClass 返回 secret string，索引 RAID_CLASS_COLORS 会报错，
-- secret 时回退为默认色（DEFAULT_CLASS_COLOR），下次未污染执行恢复职业色
local DEFAULT_CLASS_COLOR = { r = 0.78, g = 0.61, b = 0.43 } --: 战士职业色 (#C69C6E)
local targetClassColor = {}
local function SetCrosshairColors()
    local _, classToken = UnitClass("target")
    if classToken and not issecretvalue(classToken) and UnitIsConnected("target") then
        targetClassColor = RAID_CLASS_COLORS[classToken]
    else
        targetClassColor = DEFAULT_CLASS_COLOR
    end
    --: CORE
    WorldPVP_CrosshairFrame.Core:SetVertexColor(targetClassColor.r, targetClassColor.g, targetClassColor.b, 0.3)
    WorldPVP_CrosshairFrame.Core_ADD:SetVertexColor(targetClassColor.r, targetClassColor.g, targetClassColor.b, 0.8)
    --: LINES
    WorldPVP_CrosshairFrame.TopLine:SetVertexColor(
    targetClassColor.r,
        targetClassColor.g,
        targetClassColor.b,
        NS.Options.Crosshair.LineAlpha
    )
    WorldPVP_CrosshairFrame.BottomLine:SetVertexColor(
    targetClassColor.r,
        targetClassColor.g,
        targetClassColor.b,
        NS.Options.Crosshair.LineAlpha
    )
    WorldPVP_CrosshairFrame.LeftLine:SetVertexColor(
    targetClassColor.r,
        targetClassColor.g,
        targetClassColor.b,
        NS.Options.Crosshair.LineAlpha
    )
    WorldPVP_CrosshairFrame.RightLine:SetVertexColor(
    targetClassColor.r,
        targetClassColor.g,
        targetClassColor.b,
        NS.Options.Crosshair.LineAlpha
    )
    WorldPVP_CrosshairFrame.TargetFX:SetVertexColor(targetClassColor.r, targetClassColor.g, targetClassColor.b, 0.8)
    NS.Crosshair.SetAlpha()
    --: NAME TEXT
    if NS.Options.Crosshair.NameEnabled then
        WorldPVP_CrosshairFrame.NameText:SetTextColor(targetClassColor.r, targetClassColor.g, targetClassColor.b)
    end
end

-->  RANGE CHECK <---------------------------------------------------
-- 16001 客户端：UnitGUID 返回 secret 字符串，RC:GetRange 内部用 GUID 做缓存键
-- 会抛 "attempted to index a table that cannot be indexed with secret keys"。
-- 不修改库文件，绕过 getCachedRange，改用库公开的 checker 迭代器（只接触
-- unit token，不碰 GUID）自行二分求距离，逻辑复刻库内 getRangeWithCheckerList。
local rcRanges, rcCheckers = {}, {} -- 复用数组，避免每次脉冲产生 GC 压力
local function buildCheckerList(unit)
    local canAssist = UnitCanAssist("player", unit)
    local inCombat = InCombatLockdown() and not UnitCanAttack("player", unit)
    local iterator
    if UnitIsDeadOrGhost(unit) then
        iterator = (canAssist and RC.GetFriendCheckers or RC.GetMiscCheckers)(RC, inCombat)
    elseif UnitCanAttack("player", unit) then
        iterator = RC:GetHarmCheckers(inCombat)
    else
        iterator = ((UnitIsUnit("pet", unit) or canAssist) and RC.GetFriendCheckers or RC.GetMiscCheckers)(RC, inCombat)
    end
    local n = 0
    for range, checker in iterator do
        n = n + 1
        rcRanges[n], rcCheckers[n] = range, checker
    end
    -- 迭代器按距离降序产出，翻转为升序供二分使用
    for i = 1, math.floor(n / 2) do
        rcRanges[i], rcRanges[n + 1 - i] = rcRanges[n + 1 - i], rcRanges[i]
        rcCheckers[i], rcCheckers[n + 1 - i] = rcCheckers[n + 1 - i], rcCheckers[i]
    end
    return n
end

local function getRangeSafe(unit)
    local n = buildCheckerList(unit)
    if n == 0 then return nil end
    local lo, hi = 1, n
    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        if rcCheckers[mid](unit, true) then lo = mid + 1 else hi = mid - 1 end
    end
    if lo > n then
        return 0, rcRanges[n]
    elseif lo <= 1 then
        return rcRanges[1], nil
    else
        return rcRanges[lo], rcRanges[lo - 1]
    end
end

local function getRangeInfo()
    local minRange, _ = getRangeSafe("target")
    local outputAlpha = 1
    if minRange then
        outputAlpha = 1
        -- 三喵：不做透明度随距离变化，原来的代码保留
        -- if minRange < 20 then
        --     outputAlpha = 0.5
        -- elseif minRange < 30 then
        --     outputAlpha = 0.5
        -- elseif minRange < 40 then
        --     outputAlpha = 0.8
        -- end
    end
    if minRange == 200 then
        minRange = "200+"
    elseif not minRange then
        minRange = "|cffffff00--|r"
    end
    return minRange, outputAlpha
end

--> NET <------------------------------------------------------------
local function ShowNet5000()
    WorldPVP_CrosshairFrame.NetOMatic.BG.Pulse:Play()
    WorldPVP_CrosshairFrame.NetOMatic:SetAlpha(1)
end

local function HideNet5000()
    WorldPVP_CrosshairFrame.NetOMatic.BG.Pulse:Stop()
    WorldPVP_CrosshairFrame.NetOMatic:SetAlpha(0)
end

local function IsNetUsable()
    if (InCombatLockdown() == true) then return false end
    return (IsFlying("target") and IsItemInRange("Net-o-Matic 5000", "target") and IsUsableItem("Net-o-Matic 5000"))
end

--> Target Changed <-------------------------------------------------
local function TargetRangeCheck()
    --: Net-o-Matic 5000 Check
    if IsNetUsable() then
        ShowNet5000()
    else
        HideNet5000()
    end
    --: Range Check
    local rText, rAlpha = getRangeInfo()
    if WorldPVP_CrosshairFrame.RangeText:GetText() ~= rText then
        WorldPVP_CrosshairFrame.RangeText:SetText(rText)
    end
    if WorldPVP_CrosshairFrame.RangeText:GetAlpha() ~= rAlpha then
        WorldPVP_CrosshairFrame.RangeText:SetAlpha(rAlpha)
    end
end

--> Range Check Pulse <----------------------------------------------
local function RangeCheckPulse()
    if WorldPVP_CrosshairFrame.active then
        TargetRangeCheck()
    end
end

-- KOS已恢复
--> Check KOS <------------------------------------------------------
local function CheckKOS()
    -- 16001：GetGuildInfo 可能返回 secret string，
    -- secret 时按无公会处理，只走玩家 KOS 判定
    local guildName = select(1, GetGuildInfo("target"))
    if issecretvalue(guildName) then
        guildName = nil
    end
    
    -- GetEntry：只按名字段匹配，忽略服务器名（16001 服务器名可能不一致）
    if NS.KOS.GetEntry(NS.GetFullNameOfUnit("target")) then
        WorldPVP_CrosshairFrame.FourArrowsKOS.FadeIn:Play()
        WorldPVP_CrosshairFrame.FourArrowsKOS.Rotate:Play()
        WorldPVP_CrosshairFrame.FourArrows:Hide()
        WorldPVP_CrosshairFrame.FourArrowsKOSGuild:Hide()
        WorldPVP_CrosshairFrame.FourArrowsKOS:Show()
        return true
    elseif guildName and NS.KOS.Guild.GetEntry(guildName) then
        WorldPVP_CrosshairFrame.FourArrowsKOSGuild.FadeIn:Play()
        WorldPVP_CrosshairFrame.FourArrowsKOSGuild.Rotate:Play()
        WorldPVP_CrosshairFrame.FourArrows:Hide()
        WorldPVP_CrosshairFrame.FourArrowsKOS:Hide()
        WorldPVP_CrosshairFrame.FourArrowsKOSGuild:Show()
        return true
    else
        WorldPVP_CrosshairFrame.FourArrows.FadeIn:Play()
        WorldPVP_CrosshairFrame.FourArrows.Rotate:Play()
        WorldPVP_CrosshairFrame.FourArrows:Show()
        WorldPVP_CrosshairFrame.FourArrowsKOS:Hide()
        WorldPVP_CrosshairFrame.FourArrowsKOSGuild:Hide()
        return false
    end
end

--> STACKING BOUNDS FIX <--------------------------------------------
--: 修复：新版客户端开启"堆叠姓名板"时，C++ 堆叠算法会测量姓名板的整个子树区域，
--: 准星的 2560px 全屏线会把测量范围撑爆，导致选中目标后所有姓名板被推离单位模型。
--: 解决方式：向 C++ 显式声明一个与姓名板自身等大的边界帧（SetStackingBoundsFrame），
--: 使堆叠间距与原生行为保持一致，准星区域不再参与测量。
local function ApplyStackingBoundsFix(nameplate)
    --: 旧客户端没有该 API，也没有子树测量机制，直接跳过
    if not nameplate.SetStackingBoundsFrame then
        return
    end
    --: 姓名板已被其他姓名板插件接管（对方有自己的堆叠边界管理）时不干预，避免覆盖对方配置
    --: Plater：全局表 Plater，接管所有姓名板
    --: GF_Nameplates：全局表 GFNP_DB，接管所有姓名板
    if Plater or GFNP_DB then
        return
    end
    --: 惰性创建边界帧，每个姓名板只创建一次；SetAllPoints 使其始终等于姓名板自身矩形，
    --: 姓名板随距离缩放时自动同步，无需 OnUpdate 维护
    local boundsFrame = nameplate.WorldPVPStackBounds
    if not boundsFrame then
        boundsFrame = CreateFrame("Frame", nil, nameplate)
        boundsFrame:SetAllPoints(nameplate)
        nameplate.WorldPVPStackBounds = boundsFrame
    end
    --: pcall 保护调用，API 行为异常时不污染错误流
    pcall(nameplate.SetStackingBoundsFrame, nameplate, boundsFrame)
end

--> FOUR ARROWS OFFSET <---------------------------------------------
--: 不同姓名板插件的基帧宽度与可见血条宽度比例不同，箭头环需要不同的边距才能视觉贴合。
--: 键为插件文件夹名，值为边距大小（正负号在下方应用时生成）。
local ARROW_OFFSET_DEFAULT = 30
local ARROW_OFFSET_BY_ADDON = {
    Plater = 15,
    GF_Nameplates = 20,
    TidyPlates_ThreatPlates = 30,
}

--: 按游戏版本号进一步细分（版本号 = TOC 编号的千位，即数字范围：
--: 10000~10999 → 10（10.x 系），16000~16999 → 16（16.x 系，无限服 16001 等），
--: 20000~20999 → 20（20.x 系），30000~30999 → 30（30.x 系），50000~50999 → 50（50.x 系），
--: 以此类推，不写死具体补丁号）。
--: 每个版本号表中：插件名 → 该版本下的插件专用值；Default → 该版本下的全局默认值。
--: 未列出的版本号直接使用上方通用值。
local ARROW_OFFSET_BY_ADDON_VERSION = {
    [10] = { Default = 20, Plater = 18, GF_Nameplates = 20, TidyPlates_ThreatPlates = 30 }, --: 10.x 系
    [16] = { Default = 30, Plater = 15, GF_Nameplates = 20, TidyPlates_ThreatPlates = 30 }, --: 16.x 系（16000~16999，新版本先复制 1 系，待调）
    [20] = { Default = 20, Plater = 18, GF_Nameplates = 20, TidyPlates_ThreatPlates = 30 }, --: 20.x 系
    [30] = { Default = 30, Plater = 15, GF_Nameplates = 20, TidyPlates_ThreatPlates = 30 }, --: 30.x 系
    [50] = { Default = 20, Plater = 28, GF_Nameplates = 20, TidyPlates_ThreatPlates = 30 }, --: 50.x 系
}

local cachedArrowOffset

local function GetArrowOffset()
    if cachedArrowOffset then
        return cachedArrowOffset
    end
    --: 当前版本
    local toc = select(4, GetBuildInfo())
    local generation = toc and math.floor(toc / 1000) or 0
    local versionTable = ARROW_OFFSET_BY_ADDON_VERSION[generation]
    --: 找出当前已加载的姓名板插件（首次选中目标时所有插件均已加载完毕，检测结果可靠）
    local loadedAddon
    for addonName in pairs(ARROW_OFFSET_BY_ADDON) do
        --: IsAddOnLoaded 只返回一个布尔值（加载状态）
        if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(addonName) then
            loadedAddon = addonName
            break
        end
    end
    --: 取值优先级：版本插件值 → 版本 Default → 插件通用值 → 全局默认值
    cachedArrowOffset =
        (versionTable and loadedAddon and versionTable[loadedAddon])
        or (versionTable and versionTable.Default)
        or (loadedAddon and ARROW_OFFSET_BY_ADDON[loadedAddon])
        or ARROW_OFFSET_DEFAULT
    return cachedArrowOffset
end

local function ApplyArrowOffset()
    local offset = GetArrowOffset()
    local core = WorldPVP_CrosshairFrame.Core
    --: 同时应用于普通 / KOS / 公会KOS 三种箭头环
    for _, arrows in ipairs({
        WorldPVP_CrosshairFrame.FourArrows,
        WorldPVP_CrosshairFrame.FourArrowsKOS,
        WorldPVP_CrosshairFrame.FourArrowsKOSGuild,
    }) do
        arrows:ClearAllPoints()
        arrows:SetPoint("TOPLEFT", core, "TOPLEFT", -offset, offset)
        arrows:SetPoint("BOTTOMRIGHT", core, "BOTTOMRIGHT", offset, -offset)
    end
end

--> Setup Crosshair On Nameplate <-----------------------------------
local function SetupCrosshairOnNameplate(nameplate)
    if not nameplate then
        return
    end
    --: Set on same level as nameplate
    WorldPVP_CrosshairFrame.Core:SetWidth(nameplate:GetWidth())
    WorldPVP_CrosshairFrame.Core:SetHeight(WorldPVP_CrosshairFrame.Core:GetWidth())
    --: 按当前姓名板插件调整箭头环边距（仅首次实际生效，后续为缓存值）
    ApplyArrowOffset()
    WorldPVP_CrosshairFrame:ClearAllPoints()
    WorldPVP_CrosshairFrame:SetParent(nameplate)
    --: 应用垂直位置偏移（YOffset 为正下移，负上移）
    WorldPVP_CrosshairFrame:SetPoint("CENTER", nameplate, "CENTER", 0, NS.Options.Crosshair.YOffset or 0)
    --: 堆叠姓名板兼容：声明堆叠边界帧，防止准星区域被 C++ 计入堆叠测量
    ApplyStackingBoundsFix(nameplate)
    --: Alpha
    if not WorldPVP_CrosshairFrame:IsShown() then
        NS.Crosshair.SetAlpha()
        ShowCrosshair()
    end
    --: Animations
    WorldPVP_CrosshairFrame:StopAnimating()
    WorldPVP_CrosshairFrame.TargetFX:Show()
    WorldPVP_CrosshairFrame.TargetFX.Splash:Play()
    --: KOS Check   -- KOS已恢复
    CheckKOS()    
    SetCrosshairColors()
end

--> Refresh Name Text -----------------------------------------------三喵：变更名字获取方式/参数，修复友方CrossHair不可用的问题
local function RefreshNameText()
    if NS.Options.Crosshair.NameEnabled then
        --[[local displayName = NS.FormatPlayerNameOnly(NS.GetFullNameOfUnit("target"))
        WorldPVP_CrosshairFrame.NameText:SetText(displayName)]]
        WorldPVP_CrosshairFrame.NameText:SetText(NS.GetCHNameOfUnit("target"))
        WorldPVP_CrosshairFrame.NameText:Show()
    else
        WorldPVP_CrosshairFrame.NameText:Hide()
    end
end

--> Refresh Guild Text <---------------------------------------------
local function RefreshGuildText()
    if NS.Options.Crosshair.GuildEnabled then
        if select(1, GetGuildInfo("target")) then
            WorldPVP_CrosshairFrame.GuildText:SetText(--[["|cffcccccc" .. ]](select(1, GetGuildInfo("target")) or "") .. "|r")  --修改公会名灰色为白色
            WorldPVP_CrosshairFrame.GuildGradient:Show()
            WorldPVP_CrosshairFrame.GuildTextBG:Show()
            WorldPVP_CrosshairFrame.GuildText:Show()
        else
            WorldPVP_CrosshairFrame.GuildGradient:Hide()
            WorldPVP_CrosshairFrame.GuildTextBG:Hide()
            WorldPVP_CrosshairFrame.GuildText:Hide()
        end
    else
        WorldPVP_CrosshairFrame.GuildGradient:Hide()
        WorldPVP_CrosshairFrame.GuildText:Hide()
        WorldPVP_CrosshairFrame.GuildTextBG:Hide()
    end
end

--> VALID UNIT TARGETED <--------------------------------------------
local function ValidUnitTargeted()
    if not (C_NamePlate.GetNamePlateForUnit("target") and true or nil) then
        HideCrosshair()
        return
    end
    TargetRangeCheck()
    RefreshNameText()
    RefreshGuildText()
    ShowCrosshair()
    SetupCrosshairOnNameplate(C_NamePlate.GetNamePlateForUnit("target"))
end

--|> CROSSHAIR ALLOWED?
local function IsCrosshairAllowed(unit)
  -- 重载界面时 NS.Options.Crosshair 可能尚未初始化，需要防御性检查
  if not NS.Options.Crosshair then
    return false
  end
  if UnitIsPlayer(unit) then
    if UnitCanAttack("player", unit) or UnitIsEnemy("player", unit) then
      return true
    else
      return NS.Options.Crosshair.FriendlyCrosshairs == true
    end
  else
    return NS.Options.Crosshair.EnableNonPVPTargets == true
  end
end

--|> EVENTS
-----------------------------------------------------------
-->  NAMEPLATE ADDED <-----------------------------------------------
local function NameplateAdded(unit)
    if UnitIsUnit("target", unit) then
        if not IsCrosshairAllowed("target") then
            HideCrosshair()
            return
        end
        ValidUnitTargeted()
    end
end

--> NAMEPLATE REMOVED <----------------------------------------------
local function NameplateRemoved(unit)
    if UnitIsUnit("target", unit) then
        HideCrosshair()
    end
end

--> NEW TARGET <-----------------------------------------------------
function NS.Crosshair.NewTarget()
    if IsCrosshairAllowed("target") then
        ValidUnitTargeted()
        NameplateAdded("target")
        if RangeCheckTicker then
            RangeCheckTicker:Cancel()
            RangeCheckTicker = nil
        end
        RangeCheckTicker = C_Timer_NewTicker(0.5, RangeCheckPulse)
        eventFrame:RegisterEvent "NAME_PLATE_UNIT_REMOVED"
    else
        NS.Crosshair.Reset()
        eventFrame:UnregisterEvent "NAME_PLATE_UNIT_REMOVED"
    end
end

--|> FUNCTIONS: SETTINGS + CONFIG
--> SET ALPHA <------------------------------------------------------
function NS.Crosshair.SetAlpha()
    WorldPVP_CrosshairFrame:SetAlpha(NS.Options.Crosshair.Alpha)
    WorldPVP_CrosshairFrame.TopLine:SetAlpha(NS.Options.Crosshair.LineAlpha)
    WorldPVP_CrosshairFrame.BottomLine:SetAlpha(NS.Options.Crosshair.LineAlpha)
    WorldPVP_CrosshairFrame.LeftLine:SetAlpha(NS.Options.Crosshair.LineAlpha)
    WorldPVP_CrosshairFrame.RightLine:SetAlpha(NS.Options.Crosshair.LineAlpha)
end

--> SET LINE THICKNESS <---------------------------------------------
function NS.Crosshair.SetLineThickness()
    WorldPVP_CrosshairFrame.TopLine:SetIgnoreParentScale(true)
    WorldPVP_CrosshairFrame.BottomLine:SetIgnoreParentScale(true)
    WorldPVP_CrosshairFrame.LeftLine:SetIgnoreParentScale(true)
    WorldPVP_CrosshairFrame.RightLine:SetIgnoreParentScale(true)

    PixelUtil.SetWidth(WorldPVP_CrosshairFrame.TopLine, NS.Options.Crosshair.LineThickness, 1)
    PixelUtil.SetWidth(WorldPVP_CrosshairFrame.BottomLine, NS.Options.Crosshair.LineThickness, 1)
    PixelUtil.SetHeight(WorldPVP_CrosshairFrame.LeftLine, NS.Options.Crosshair.LineThickness, 1)
    PixelUtil.SetHeight(WorldPVP_CrosshairFrame.RightLine, NS.Options.Crosshair.LineThickness, 1)
end

--> SET SCALE <------------------------------------------------------
function NS.Crosshair.SetScale()
    WorldPVP_CrosshairFrame:SetScale(NS.Options.Crosshair.Scale)
end

--> SET VERTICAL OFFSET <--------------------------------------------
--: 调整准星在姓名版上的垂直位置偏移，需要重新挂载到当前姓名版
function NS.Crosshair.SetVerticalOffset()
    local parent = WorldPVP_CrosshairFrame:GetParent()
    if parent then
        WorldPVP_CrosshairFrame:SetPoint("CENTER", parent, "CENTER", 0, NS.Options.Crosshair.YOffset or 0)
    end
end

--> RESET <----------------------------------------------------------
function NS.Crosshair.Reset()
    HideCrosshair()
    WorldPVP_CrosshairFrame:ClearAllPoints()
    targetClassColor = {}
    if RangeCheckTicker then
        RangeCheckTicker:Cancel()
        RangeCheckTicker = nil
    end
end

--> ENABLE <---------------------------------------------------------
function NS.Crosshair.Enable()
    if not NS.Options.Crosshair.Enabled then
        return
    end
    NS.Crosshair.Reset()
    NS.Crosshair.SetLineThickness()
    NS.Crosshair.SetScale()
    NS.Crosshair.SetAlpha()
    ConfigureRange()
    -- 设置本地化字体
    if WorldPVP_CrosshairFrame.NameText then
        WorldPVP_CrosshairFrame.NameText:SetFont(NS.Constants.GetLocalizedFont(), 28, "OUTLINE")
    end
    if WorldPVP_CrosshairFrame.GuildText then
        WorldPVP_CrosshairFrame.GuildText:SetFont(NS.Constants.GetLocalizedFont(), 16, "OUTLINE")
    end
    if WorldPVP_CrosshairFrame.RangeText then
        WorldPVP_CrosshairFrame.RangeText:SetFont(NS.Constants.GetLocalizedFont(), 12, "OUTLINE")
    end
    if WorldPVP_CrosshairFrame.RangeText then
        WorldPVP_CrosshairFrame.RangeText:SetFont(NS.Constants.GetLocalizedFont(), 12, "OUTLINE")
    end
    eventFrame:RegisterEvent "NAME_PLATE_UNIT_ADDED"
    eventFrame:RegisterEvent "NAME_PLATE_UNIT_REMOVED"
    -- 三喵：20260220 v21.12 增加4个事件
    eventFrame:RegisterEvent "PLAYER_TARGET_CHANGED"
    --eventFrame:RegisterEvent "UNIT_FLAGS"  -- 三喵：20260302 不是必要的，而且可能会导致性能问题
    eventFrame:RegisterEvent "PLAYER_ENTERING_WORLD"
    eventFrame:RegisterEvent "ZONE_CHANGED_NEW_AREA"
    WorldPVP_CrosshairFrame.NetOMatic:Show()
    --NS.ResizeFrameToUiScale(WorldPVP_CrosshairFrame)  --暂时注释掉，观察有没有影响
    NS.Crosshair.Enabled = true
    NS.Crosshair.NewTarget()
end

--> DISABLE <--------------------------------------------------------
function NS.Crosshair.Disable()
    NS.Crosshair.Reset()
    NS.Crosshair.Enabled = nil
    NS.Crosshair.active = nil
    eventFrame:UnregisterEvent "NAME_PLATE_UNIT_ADDED"
    eventFrame:UnregisterEvent "NAME_PLATE_UNIT_REMOVED"
    -- 三喵：20260220 v21.12 增加4个事件
    eventFrame:UnregisterEvent "PLAYER_TARGET_CHANGED"
    --eventFrame:UnregisterEvent "UNIT_FLAGS"  -- 三喵：20260302 不是必要的，而且可能会导致性能问题
    eventFrame:UnregisterEvent "PLAYER_ENTERING_WORLD"
    eventFrame:UnregisterEvent "ZONE_CHANGED_NEW_AREA"
    if RangeCheckTicker then
        RangeCheckTicker:Cancel()
        RangeCheckTicker = nil
    end
end

--> TOGGLE <---------------------------------------------------------
function NS.Crosshair.Toggle()
    if NS.Crosshair.Enabled then
        NS.Crosshair.Reset()
        NS.Crosshair.Enabled = false
        eventFrame:UnregisterEvent "NAME_PLATE_UNIT_ADDED"
        eventFrame:UnregisterEvent "NAME_PLATE_UNIT_REMOVED"
        -- 三喵：20260220 v21.12 增加4个事件
        eventFrame:UnregisterEvent "PLAYER_TARGET_CHANGED"
        --eventFrame:UnregisterEvent "UNIT_FLAGS"  -- 三喵：20260302 不是必要的，而且可能会导致性能问题
        eventFrame:UnregisterEvent "PLAYER_ENTERING_WORLD"
        eventFrame:UnregisterEvent "ZONE_CHANGED_NEW_AREA"
    else
        NS.Crosshair.Enable()
        NS.Crosshair.Enabled = true
    end
end

--> OnLoad <---------------------------------------------------------
function NS.Crosshair.OnLoad()
    NS.Crosshair.Reset()
    -- 设置本地化字体
    if WorldPVP_CrosshairFrame.NameText then
        WorldPVP_CrosshairFrame.NameText:SetFont(NS.Constants.GetLocalizedFont(), 28, "OUTLINE")
    end
    if WorldPVP_CrosshairFrame.GuildText then
        WorldPVP_CrosshairFrame.GuildText:SetFont(NS.Constants.GetLocalizedFont(), 16, "OUTLINE")
    end
    if WorldPVP_CrosshairFrame.RangeText then
        WorldPVP_CrosshairFrame.RangeText:SetFont(NS.Constants.GetLocalizedFont(), 12, "OUTLINE")
    end
    if WorldPVP_CrosshairFrame.RangeText then
        WorldPVP_CrosshairFrame.RangeText:SetFont(NS.Constants.GetLocalizedFont(), 12, "OUTLINE")
    end
end

eventFrame:SetScript(
"OnEvent",
    function(_, event, ...)
        if eventFrame[event] then
            return eventFrame[event](eventFrame, event, ...)
        end
    end
)

--> NAME_PLATE_UNIT_ADDED <------------------------------------------
function eventFrame.NAME_PLATE_UNIT_ADDED(_, _, unit)
    if IsCrosshairAllowed(unit) then
        NameplateAdded(unit)
    end
end

--> NAME_PLATE_UNIT_REMOVED <----------------------------------------
function eventFrame.NAME_PLATE_UNIT_REMOVED(_, _, unit)
    if IsCrosshairAllowed(unit) then
        NameplateRemoved(unit)
    end
end

-- 三喵：20260220 v21.12 增加4个事件
--> PLAYER_TARGET_CHANGED <----------------------------------------
function eventFrame.PLAYER_TARGET_CHANGED()
    NS.Crosshair.NewTarget()
end

-- 三喵：20260302 不是必要的，而且可能会导致性能问题
-- --> UNIT_FLAGS <---------------------------------------------------
-- function eventFrame.UNIT_FLAGS(_, unit)
--     if UnitIsUnit(unit, "target") or UnitIsUnit(unit, "mouseover") then
--         NS.Crosshair.NewTarget()
--     end
-- end

--> PLAYER_ENTERING_WORLD <----------------------------------------
function eventFrame.PLAYER_ENTERING_WORLD()
    NS.Crosshair.NewTarget()
end

--> ZONE_CHANGED_NEW_AREA <----------------------------------------
function eventFrame.ZONE_CHANGED_NEW_AREA()
    NS.Crosshair.NewTarget()
end
