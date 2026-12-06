---------------------------------------------------------------------------------------------------
--|> Pulse
-- 📌 PulseEvent occurs every 1 second
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local UnitExists = UnitExists
local UnitIsPlayer = UnitIsPlayer
local C_NamePlate = C_NamePlate
local next = next

--> Pulse Timeouts <-------------------------------------------------
local pulseTimeoutCount = 1
local pulseTargetCount = 1
local function PulseTimeoutUpdate()
    if pulseTimeoutCount == 2 then
        pulseTimeoutCount = 1
        if (NS.NearbyCount and NS.NearbyCount > 0) or next(NS.FriendlyNearby) then
            NS.ManageListTimeouts()
        end
    else
        pulseTimeoutCount = pulseTimeoutCount + 1
    end
    if pulseTargetCount == 5 then
        pulseTargetCount = 1
        if UnitExists("target") then
            NS.GetUnitData("target")
        end
    else
        pulseTargetCount = pulseTargetCount + 1
    end
end

--> Dynamic Processing <---------------------------------------------
local dpCounter = 0
local function DynamicProcessingTicker()
    if dpCounter == 5 then
        NS.DynamicProcessing()
        dpCounter = 0
    else
        dpCounter = dpCounter + 1
    end
end

--> Refresh All NamePlates <--------------------------------------------
-- 名称板补漏扫描：每 2 秒遍历所有当前名称板，兜底采集
-- 事件（NAME_PLATE_UNIT_ADDED 等）可能漏掉的单位（如切换区域、名称板复用时）
local scanCounter = 0
local function RefreshAllNamePlates()
    local namePlates = C_NamePlate.GetNamePlates()
    for _, namePlate in ipairs(namePlates) do
        local unit = namePlate.namePlateUnitToken
        if unit and UnitIsPlayer(unit) and NS.IsUnitValidForTracking(unit) then
            NS.GetUnitData(unit)
        end
    end
end

--> Update pulsed functions <----------------------------------------
function NS.PulseEvent()
    PulseTimeoutUpdate()
    if NS.Options.Lab.DynamicProcessing then
        DynamicProcessingTicker()
    end
    
    -- 每2秒执行一次名称板补漏扫描（脉冲周期1秒，计数到2即2秒）
    if scanCounter == 2 then
        RefreshAllNamePlates()
        scanCounter = 0
    else
        scanCounter = scanCounter + 1
    end
end

-- ===================================================================
-- Dynamic Memory Management
-- ===================================================================
-- 定时器句柄
local cleanupTimer = nil

-- 启动内存清理定时器
function NS.StartMemoryCleanupTimer()
    if cleanupTimer then return end
    
    -- 每10秒执行一次清理
    cleanupTimer = C_Timer.NewTicker(10, function()
        if NS.Options and NS.Options.Database and NS.Options.Database.DisablePersistence then
            NS.CleanPlayerDB()
        end
    end)
end

-- 停止内存清理定时器
function NS.StopMemoryCleanupTimer()
    if cleanupTimer then
        cleanupTimer:Cancel()
        cleanupTimer = nil
    end
end

-- 核心清理函数：清理不在NearbyList中且超过超时时间的玩家数据
function NS.CleanPlayerDB()
    local currentTime = time()
    -- 兜底值 = 活跃超时 + 5（基准值统一维护在 Config/Defaults.lua 的 NS.SortingActiveTimeout）
    local inactiveTimeout = (NS.SortingActiveTimeout or 25) + 5
    if NS.Options and NS.Options.Sorting then
        inactiveTimeout = NS.Options.Sorting.NearbyInactiveTimeout or ((NS.SortingActiveTimeout or 25) + 5)
    end
    local gracePeriod = 8  -- 额外宽限期8秒
    local cleanupThreshold = inactiveTimeout + gracePeriod
    
    -- 创建附近玩家名称集合（用于快速查找）
    local nearbyNames = {}
    if NS.NearbyList and NS.PlayerActiveCache then
        for GUID, _ in pairs(NS.NearbyList) do
            local name = NS.PlayerActiveCache[GUID] and NS.PlayerActiveCache[GUID].Name
            if name then
                nearbyNames[name] = true
            end
        end
    end
    
    -- 执行清理
    if NS.PlayerDB then
        for playerName, data in pairs(NS.PlayerDB) do
            -- 检查：data 有效 + data.T 有效 + 不在附近列表中 + 超过清理阈值
            if data and type(data.T) == "number" and data.T > 0 and not nearbyNames[playerName] then
                if currentTime - data.T > cleanupThreshold then
                    NS.PlayerDB[playerName] = nil
                end
            end
        end
    end
end
