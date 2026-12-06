---------------------------------------------------------------------------------------------------
--|> NEARBY LISTS
-- 📌 Manages the lists of players nearby
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: ⬆️ Upvalues :--
local CopyTable = CopyTable
local tinsert, sort, wipe = tinsert, sort, wipe
local pairs = pairs
local GetTime = GetTime
local select = select
local GetBuildInfo = GetBuildInfo

--: Localization :--
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--: NS Lists :-------------------------
NS.CurrentNameplates = {}
NS.CurrentNameplatesSize = {}

NS.Nearby = {}

NS.NearbyListSize = 0
NS.NearbyList = {}

NS.ActiveList = {}
NS.InactiveList = {}
NS.ActiveDeadList = {}
NS.InactiveDeadList = {}

NS.PlayersOnBars = {}
NS.PlayersOnBarsSize = {}



--> Manage List Timeouts <-------------------------------------------
function NS.ManageNearbyListTimeouts()
    local expired = false
    local removed = false
    local expiredCount = 0
    local count = 1
    local timestamp = GetTime()
    --: ACTIVE
    for player in pairs(NS.ActiveList) do
        if (timestamp - NS.ActiveList[player].TimeUpdated) > NS.Options.Sorting.NearbyActiveTimeout and
            NS.CurrentNameplates[player] == nil then
            NS.InactiveList[player] = NS.ActiveList[player]
            NS.InactiveList[player].TimeAdded = timestamp + (count * 0.001)
            NS.ActiveList[player] = nil
            count = count + 1
            expired = true
        end
    end
    count = 0
    --: ACTIVE DEAD
    timestamp = GetTime()
    for player in pairs(NS.ActiveDeadList) do
        if (timestamp - NS.ActiveDeadList[player].TimeUpdated) > NS.Options.Sorting.NearbyActiveTimeout then
            NS.InactiveDeadList[player] = NS.ActiveDeadList[player]
            NS.InactiveDeadList[player].TimeAdded = timestamp + (count * 0.001)
            NS.ActiveDeadList[player] = nil
            expired = true
            count = count + 1
        end
    end
    --: INACTIVE
    timestamp = GetTime()
    for player in pairs(NS.InactiveList) do
        if (timestamp - NS.InactiveList[player].TimeUpdated) > NS.Options.Sorting.NearbyInactiveTimeout then
            NS.InactiveList[player] = nil
            NS.NearbyList[player] = nil
            NS.PlayerActiveCache[player] = nil
            expiredCount = expiredCount + 1
            expired = true
            removed = true
        end
    end
    --: INACTIVE DEAD
    timestamp = GetTime()
    for player in pairs(NS.InactiveDeadList) do
        if (timestamp - NS.InactiveDeadList[player].TimeUpdated) > NS.Options.Sorting.NearbyInactiveTimeout then
            NS.InactiveDeadList[player] = nil
            NS.NearbyList[player] = nil
            NS.PlayerActiveCache[player] = nil
            expiredCount = expiredCount + 1
            expired = true
            removed = true
        end
    end
    if expired or removed then
        NS.NearbyListSize = NS.NearbyListSize - expiredCount
        NS.SortNearbyList()
        NS.UpdateNearbyCount()
        NS.RefreshCurrentList()
        NS.CoreUI.ChangeTargetIcon()
    end
    if removed then
        NS.ManageBarsDisplayed()
    end
end

--> Sort Nearby List <-----------------------------------------------
local tempCurrentList = {}
local tempActiveList = {}
local tempActiveDeadList = {}
local tempInactiveList = {}
local tempInactiveDeadList = {}
function NS.SortNearbyList()
    --: ActiveList
    for player in pairs(NS.ActiveList) do
        if NS.NearbyList[player] then
            if NS.NearbyList[player].TimeAdded then
                tinsert(tempActiveList, { player = player, time = NS.NearbyList[player].TimeAdded })
            end
        end
    end
    --: ActiveDeadList
    for player in pairs(NS.ActiveDeadList) do
        if NS.NearbyList[player] then
            if NS.NearbyList[player].TimeAdded then
                tinsert(tempActiveDeadList, { player = player, time = NS.NearbyList[player].TimeAdded })
            end
        end
    end
    --: InactiveDeadList
    for player in pairs(NS.InactiveDeadList) do
        if NS.NearbyList[player] then
            if NS.NearbyList[player].TimeAdded then
                tinsert(tempInactiveDeadList, { player = player, time = NS.NearbyList[player].TimeAdded })
            end
        end
    end
    --: InactiveList
    for player in pairs(NS.InactiveList) do
        if NS.NearbyList[player] then
            if NS.NearbyList[player].TimeAdded then
                tinsert(tempInactiveList, { player = player, time = NS.NearbyList[player].TimeAdded })
            end
        end
    end
    --: sorts
    sort(
    tempActiveList,
        function(a, b)
            return a.time < b.time
        end
    )
    sort(
    tempActiveDeadList,
        function(a, b)
            return a.time < b.time
        end
    )
    sort(
    tempInactiveList,
        function(a, b)
            return a.time < b.time
        end
    )
    sort(
    tempInactiveDeadList,
        function(a, b)
            return a.time < b.time
        end
    )
    --: create player list
    for player in pairs(tempActiveList) do
        if NS.PlayerActiveCache[tempActiveList[player].player] then
            -- GetEntry：精确未命中时剥离服务器名按名字前缀匹配（16001 服务器名可能不一致）
            if NS.KOS.GetEntry(NS.PlayerActiveCache[tempActiveList[player].player].Name) then
                tinsert(tempCurrentList, tempActiveList[player])
                tempActiveList[player] = nil
            end
        end
    end
    for player in pairs(tempActiveList) do
        if NS.PlayerActiveCache[tempActiveList[player].player] then
            local guildName = NS.PlayerActiveCache[tempActiveList[player].player].displayGuild
            local playerName = NS.PlayerActiveCache[tempActiveList[player].player].Name
            local _, serverName = strsplit("-", playerName)
            if guildName and NS.KOS.Guild.IsGuildInKOSList(guildName, serverName) then
                tinsert(tempCurrentList, tempActiveList[player])
                tempActiveList[player] = nil
            end
        end
    end
    for player in pairs(tempActiveList) do
        tinsert(tempCurrentList, tempActiveList[player])
    end
    for player in pairs(tempActiveDeadList) do
        if NS.PlayerActiveCache[tempActiveDeadList[player].player] then
            local guildName = NS.PlayerActiveCache[tempActiveDeadList[player].player].displayGuild
            local playerName = NS.PlayerActiveCache[tempActiveDeadList[player].player].Name
            local _, serverName = strsplit("-", playerName)
            if guildName and NS.KOS.Guild.IsGuildInKOSList(guildName, serverName) then
                tinsert(tempCurrentList, tempActiveDeadList[player])
                tempActiveDeadList[player] = nil
            end
        end
    end
    for player in pairs(tempActiveDeadList) do
        tinsert(tempCurrentList, tempActiveDeadList[player])
    end
    for player in pairs(tempInactiveList) do
        if NS.PlayerActiveCache[tempInactiveList[player].player] then
            local guildName = NS.PlayerActiveCache[tempInactiveList[player].player].displayGuild
            local playerName = NS.PlayerActiveCache[tempInactiveList[player].player].Name
            local _, serverName = strsplit("-", playerName)
            if guildName and NS.KOS.Guild.IsGuildInKOSList(guildName, serverName) then
                tinsert(tempCurrentList, tempInactiveList[player])
                tempInactiveList[player] = nil
            end
        end
    end
    for player in pairs(tempInactiveList) do
        tinsert(tempCurrentList, tempInactiveList[player])
    end
    for player in pairs(tempInactiveDeadList) do
        if NS.PlayerActiveCache[tempInactiveDeadList[player].player] then
            local guildName = NS.PlayerActiveCache[tempInactiveDeadList[player].player].displayGuild
            local playerName = NS.PlayerActiveCache[tempInactiveDeadList[player].player].Name
            local _, serverName = strsplit("-", playerName)
            if guildName and NS.KOS.Guild.IsGuildInKOSList(guildName, serverName) then
                tinsert(tempCurrentList, tempInactiveDeadList[player])
                tempInactiveDeadList[player] = nil
            end
        end
    end
    for player in pairs(tempInactiveDeadList) do
        tinsert(tempCurrentList, tempInactiveDeadList[player])
    end
    NS.CurrentList = CopyTable(tempCurrentList)
    wipe(tempCurrentList)
    wipe(tempActiveList)
    wipe(tempActiveDeadList)
    wipe(tempInactiveList)
    wipe(tempInactiveDeadList)


-----三喵：实时显示职业数量模块开始   --代码：黯影乄八爷，修改为方块样式
--> Get Class Order By Version <-------------------------------------------
function NS.GetClassOrderByVersion()
    local classOrder = {}
    
    -- 根据当前游戏版本设置职业顺序
    -- 使用版本号识别游戏版本
    local buildVersion = select(4, GetBuildInfo()) or 0
    
    -- 熊猫人怀旧服 (50000)
    if buildVersion >= 50000 then
        classOrder = {"DEATHKNIGHT", "SHAMAN", "PRIEST", "MONK", "DRUID", "PALADIN", "ROGUE", "WARRIOR", "HUNTER", "WARLOCK", "MAGE"}
    -- 泰坦时光服 (30000-49999)
    elseif buildVersion >= 30000 then
        classOrder = {"DEATHKNIGHT", "DRUID", "PRIEST", "SHAMAN", "PALADIN", "MAGE", "HUNTER", "WARRIOR", "WARLOCK", "ROGUE"}
    -- 经典60怀旧服 (10000-29999)
    elseif buildVersion >= 10000 then
        classOrder = {"MAGE", "PRIEST", "SHAMAN", "PALADIN", "DRUID", "WARRIOR", "HUNTER", "WARLOCK", "ROGUE"}
    else
        -- 默认使用熊猫人怀旧服顺序作为后备
        classOrder = {"DEATHKNIGHT", "SHAMAN", "PRIEST", "MONK", "DRUID", "PALADIN", "ROGUE", "WARRIOR", "HUNTER", "WARLOCK", "MAGE"}
    end
    
    return classOrder
end

    -- 创建职业颜色映射
    local classColors = {
        ["DEATHKNIGHT"] = {r = 0.8, g = 0, b = 0.2},     -- |cffcc0033
        ["DRUID"] = {r = 1.0, g = 0.38, b = 0},        -- |cffff6000
        ["PRIEST"] = {r = 1.0, g = 1.0, b = 1.0},      -- |cffffffff
        ["MAGE"] = {r = 0.2, g = 0.8, b = 1.0},        -- |cff33ccff
        ["PALADIN"] = {r = 1.0, g = 0.6, b = 0.8},      -- |cffff99cc
        ["WARRIOR"] = {r = 0.8, g = 0.6, b = 0.2},      -- |cffcc9933
        ["ROGUE"] = {r = 1.0, g = 1.0, b = 0.2},        -- |cffffff33
        ["HUNTER"] = {r = 0.6, g = 0.8, b = 0.4},       -- |cff99cc66
        ["WARLOCK"] = {r = 0.5, g = 0.5, b = 1.0},       -- |cff8080ff
        ["SHAMAN"] = {r = 0, g = 0.4, b = 0.8},         -- |cff0066cc
        ["MONK"] = {r = 0, g = 1.0, b = 0.59}            -- |cff00FF96
    }
    
    -- 创建职业缩写映射
    local classAbbr = {
        ["DEATHKNIGHT"] = L["死"] or "死",
        ["DRUID"] = L["德"] or "德",
        ["PRIEST"] = L["牧"] or "牧",
        ["MAGE"] = L["法"] or "法",
        ["PALADIN"] = L["骑"] or "骑",
        ["WARRIOR"] = L["战"] or "战",
        ["ROGUE"] = L["贼"] or "贼",
        ["HUNTER"] = L["猎"] or "猎",
        ["WARLOCK"] = L["术"] or "术",
        ["SHAMAN"] = L["萨"] or "萨",
        ["MONK"] = L["僧"] or "僧"
    }

    -- 清理之前的职业方块
    if WorldPVP_CoreBar.ClassIconFrames then
        for _, frame in pairs(WorldPVP_CoreBar.ClassIconFrames) do
            if frame then
                frame:Hide()
                frame:SetParent(nil)
            end
        end
    end
    WorldPVP_CoreBar.ClassIconFrames = {}

    -- 统计各职业数量
    local COUNTER = {}
    for class in pairs(classColors) do
        COUNTER[class] = 0
    end
    
    for k, data in pairs(NS.CurrentList) do
        local playerName = NS.PlayerActiveCache[data.player].Name or nil
        if playerName and NS.PlayerDB[playerName] and NS.PlayerDB[playerName].C then
            local class = NS.PlayerDB[playerName].C
            if COUNTER[class] then
                COUNTER[class] = COUNTER[class] + 1
            end
        end
    end

    -- 获取ClassCount按钮的尺寸作为方块基准尺寸
    local baseSize = WorldPVP_CoreBar.ClassCount:GetHeight() or 20
    local spacing = baseSize / 6  -- 间隔为X个方块尺寸  -- 还有coreframe中限制最小宽度的同参数
    local xOffset = 4  -- 当前X偏移
    
    -- 获取当前版本的职业顺序
    local classOrder = NS.GetClassOrderByVersion()
    
    for _, class in ipairs(classOrder) do
        local count = COUNTER[class]
        if count > 0 then
            -- 创建方块框架
            local classFrame = CreateFrame("Frame", nil, WorldPVP_CoreBar)
            classFrame:SetSize(baseSize * 0.9, baseSize * 0.9)
            
            -- 设置位置，从ClassCount按钮右侧开始排列
            classFrame:SetPoint("LEFT", WorldPVP_CoreBar.ClassCount, "RIGHT", xOffset, 1)
            
            -- 创建方块背景
            local bg = classFrame:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            local color = classColors[class]
            bg:SetColorTexture(color.r, color.g, color.b, 1.0)
            
            -- 创建职业缩写文字（白色）
            local abbrText = classFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            abbrText:SetText(classAbbr[class])
            abbrText:SetTextColor(1.0, 1.0, 1.0)  -- 白色
            abbrText:SetPoint("CENTER", classFrame, "CENTER", 0, 0)
            abbrText:SetFont(NS.Constants.GetLocalizedFont(), baseSize * 0.7, "OUTLINE")
            
            -- 创建数量文字（白色，在方块上方）
            local countText = classFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            countText:SetText(tostring(count))
            countText:SetTextColor(1.0, 1.0, 1.0)  -- 白色
            countText:SetPoint("BOTTOM", classFrame, "TOP", 0, 2)
            countText:SetFont(NS.Constants.GetLocalizedFont(), baseSize * 0.6, "OUTLINE")
            
            classFrame:Show()
            table.insert(WorldPVP_CoreBar.ClassIconFrames, classFrame)
            
            -- 更新下一个方块的X偏移
            xOffset = xOffset + baseSize + spacing
        end
    end
    
    -- 隐藏原来的ClassCountText
    if WorldPVP_CoreBar.ClassCountText then
        WorldPVP_CoreBar.ClassCountText:SetText("")
    end
-----三喵：实时显示职业数量模块结束
end

--> Clear List Data <------------------------------------------------
function NS.ClearNearbyListData()
    if NS.NearbyCount ~= 0 or next(NS.FriendlyNearby) then
        -- 清理职业方块
        if WorldPVP_CoreBar.ClassIconFrames then
            for _, frame in pairs(WorldPVP_CoreBar.ClassIconFrames) do
                if frame then
                    frame:Hide()
                    frame:SetParent(nil)
                end
            end
            WorldPVP_CoreBar.ClassIconFrames = {}
        end
        
        wipe(NS.CurrentList)
        wipe(NS.CurrentNameplates)
        wipe(NS.NearbyList)
        wipe(NS.ActiveList)
        wipe(NS.InactiveList)
        wipe(NS.ActiveDeadList)
        wipe(NS.InactiveDeadList)
        wipe(NS.PlayersOnBars)
        wipe(NS.PlayerActiveCache)
        wipe(NS.FriendlyNearby)
        NS.NearbyListSize = 0
        NS.SortNearbyList()
        NS.ManageBarsDisplayed()
        NS.RefreshCurrentList()
        NS.UpdateNearbyCount()
        WorldPVP_CoreFrame.ScrollFrame:SetVerticalScroll(0)
        NS:PlayerTargetEvent()
        NS.AutoResize()
        NS.CoreUI.ChangeTargetIcon()
    end
end
