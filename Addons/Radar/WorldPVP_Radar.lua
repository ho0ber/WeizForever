-- World PVP 雷达
-- 来自DBM雷达

local addonName, addon = ...
local WorldPVPRadar = CreateFrame("Frame", "WorldPVPRadar")
addon.core = WorldPVPRadar
_G.WorldPVPRadar = WorldPVPRadar

-- 游戏版本检测
local isRetail = WOW_PROJECT_ID == (WOW_PROJECT_MAINLINE or 1)
local isWrath = WOW_PROJECT_ID == (WOW_PROJECT_WRATH_CLASSIC or 11)
local isClassic = WOW_PROJECT_ID == (WOW_PROJECT_CLASSIC or 2)

-- 本地引用以提高性能
local UnitPosition, UnitExists, UnitIsUnit, UnitIsDeadOrGhost, UnitIsConnected = UnitPosition, UnitExists, UnitIsUnit, UnitIsDeadOrGhost, UnitIsConnected
local UnitInRange, GetPlayerFacing, UnitClass, IsInRaid, GetNumGroupMembers = UnitInRange, GetPlayerFacing, UnitClass, IsInRaid, GetNumGroupMembers
local GetRaidTargetIndex, GetBestMapForUnit, GetTime = GetRaidTargetIndex, C_Map.GetBestMapForUnit, GetTime
-- 16001 名字体系：完整两段名用 GetUnitName（该服无服务器概念，不做跨服判定）
local GetUnitName, strmatch = GetUnitName, string.match
-- 【16001 暂停：跨服判定】恢复时取消下行注释
-- local UnitRealmRelationship, LE_REALM_RELATION_SAME, pcall = UnitRealmRelationship, LE_REALM_RELATION_SAME, pcall
local max, min, sin, cos, pi2 = math.max, math.min, math.sin, math.cos, math.pi * 2
local IsItemInRange = C_Item and C_Item.IsItemInRange or IsItemInRange
local RAID_CLASS_COLORS = _G["CUSTOM_CLASS_COLORS"] or RAID_CLASS_COLORS

-- 本地化
local L = {}
local locale = GetLocale()

if locale == "zhCN" then
    L["Options"] = "选项"
    L["Range Check (%dy)"] = "雷达(%d码)"
    L["Range Check (%dy-%dP)"] = "雷达(%d码-%d码)"
    L["Range Check (%dy-Unlimited)"] = "雷达(%d码-无限距离)"
    L["R-Range Check (%dy)"] = "反向距离检测(%d码)"
    L["R-Range Check (%dy-%dP)"] = "反向距离检测(%d码-%d码)"
    L["R-Range Check (%dy-Unlimited)"] = "反向距离检测(%d码-无限距离)"
    L["Set range"] = "设置距离"
    L["Set range to"] = "%d码"
    L["Set player threshold"] = "设置玩家数量阈值"
    L["Sounds"] = "音效"
    L["Sound when one player is in range"] = "当有1名玩家进入范围时播放声音"
    L["Sound when more than one player is in range"] = "当有多名玩家进入范围时播放声音"
    L["No sound"] = "无声音"
    L["Default sound"] = "默认声音"
    L["Annoying beep"] = "蜂鸣声"
    L["Frames"] = "窗口"
    L["Show radar frame"] = "显示雷达窗口"
    L["Show text frame"] = "显示文本窗口"
    L["Show both frames"] = "显示两个窗口"
    L["Hide"] = "隐藏"
    L["Lock frame"] = "锁定窗口"
    L["%d in range"] = "%d人在范围内"
    L["%s (%.1f yd)"] = "%s (%.1f码)"
    L["%d in range (closest: %.1f yd)"] = "%d人在范围内（最近: %.1f码）"
    L["Cannot check range while in an instance"] = "在副本中无法检测距离"
    L["Text only range check available in instances"] = "在副本中只能使用文本距离检测"
    L["Range"] = "雷达圈距离"
    L["Player Threshold"] = "玩家阈值"
    L["Display"] = "显示"
    L["Show only marked players"] = "只显示团队标"
    L["Max Distance"] = "最大显示距离"
    L["Show marked players list"] = "显示标记列表"
    L["Show radar title"] = "显示雷达标题"
    L["Show radar background"] = "显示雷达背景"
    L["%d yd"] = "%d码"
    L["Unlimited"] = "无限距离"
    L["Scale"] = "缩放比例"
    L["%d%%"] = "%d%%"
    L["Info"] = "说明"
    L["Info1"] = "1.修改自DBM雷达"
    L["Info2"] = "2.只能显示自己团队的玩家"
    L["Info3"] = "3.无限服不能显示团队标记"
elseif locale == "zhTW" then
    L["Options"] = "選項"
    L["Range Check (%dy)"] = "雷达(%d碼)"
    L["Range Check (%dy-%dP)"] = "雷达(%d碼-%d碼)"
    L["Range Check (%dy-Unlimited)"] = "雷达(%d碼-無限距離)"
    L["R-Range Check (%dy)"] = "反向距離檢測(%d碼)"
    L["R-Range Check (%dy-%dP)"] = "反向距離檢測(%d碼-%d碼)"
    L["R-Range Check (%dy-Unlimited)"] = "反向距離檢測(%d碼-無限距離)"
    L["Set range"] = "設置距離"
    L["Set range to"] = "%d碼"
    L["Set player threshold"] = "設置玩家數量閾值"
    L["Sounds"] = "音效"
    L["Sound when one player is in range"] = "當有1名玩家進入範圍時播放聲音"
    L["Sound when more than one player is in range"] = "當有多名玩家進入範圍時播放聲音"
    L["No sound"] = "無聲音"
    L["Default sound"] = "預設聲音"
    L["Annoying beep"] = "蜂鳴聲"
    L["Frames"] = "視窗"
    L["Show radar frame"] = "顯示雷達視窗"
    L["Show text frame"] = "顯示文字視窗"
    L["Show both frames"] = "顯示兩個視窗"
    L["Hide"] = "隱藏"
    L["Lock frame"] = "鎖定視窗"
    L["%d in range"] = "%d人在範圍內"
    L["%s (%.1f yd)"] = "%s (%.1f碼)"
    L["%d in range (closest: %.1f yd)"] = "%d人在範圍內（最近: %.1f碼）"
    L["Cannot check range while in an instance"] = "在副本中無法檢測距離"
    L["Text only range check available in instances"] = "在副本中只能使用文字距離檢測"
    L["Range"] = "雷达圈距離"
    L["Player Threshold"] = "玩家閾值"
    L["Display"] = "顯示"
    L["Show only marked players"] = "只顯示團隊標"
    L["Max Distance"] = "最大顯示距離"
    L["Show marked players list"] = "顯示標記列表"
    L["Show radar title"] = "顯示雷達標題"
    L["Show radar background"] = "顯示雷達背景"
    L["%d yd"] = "%d碼"
    L["Unlimited"] = "無限距離"
    L["Scale"] = "縮放比例"
    L["%d%%"] = "%d%%"
    L["Info"] = "說明"
    L["Info1"] = "1.修改自DBM雷達"
    L["Info2"] = "2.只能顯示自己团队的玩家"
    L["Info3"] = "3.永恒服不能顯示團隊標"
else
    L["Options"] = "Options"
    L["Range Check (%dy)"] = "Radar(%dy)"
    L["Range Check (%dy-%dP)"] = "Radar(%dy-%dy)"
    L["Range Check (%dy-Unlimited)"] = "Radar(%dy-Unlimited)"
    L["R-Range Check (%dy)"] = "R-Range Check(%dy)"
    L["R-Range Check (%dy-%dP)"] = "R-Range Check(%dy-%dy)"
    L["R-Range Check (%dy-Unlimited)"] = "R-Range Check(%dy-Unlimited)"
    L["Set range"] = "Set range"
    L["Set range to"] = "%d y"
    L["Set player threshold"] = "Set player threshold"
    L["Sounds"] = "Sounds"
    L["Sound when one player is in range"] = "Sound when one player is in range"
    L["Sound when more than one player is in range"] = "Sound when more than one player is in range"
    L["No sound"] = "No sound"
    L["Default sound"] = "Default sound"
    L["Annoying beep"] = "Annoying beep"
    L["Frames"] = "Frames"
    L["Show radar frame"] = "Show radar frame"
    L["Show text frame"] = "Show text frame"
    L["Show both frames"] = "Show both frames"
    L["Hide"] = "Hide"
    L["Lock frame"] = "Lock frame"
    L["%d in range"] = "%d in range"
    L["%s (%.1f yd)"] = "%s (%.1f yd)"
    L["%d in range (closest: %.1f yd)"] = "%d in range (closest: %.1f yd)"
    L["Cannot check range while in an instance"] = "Cannot check range while in an instance"
    L["Text only range check available in instances"] = "Text only range check available in instances"
    L["Range"] = "Radar Circle Range"
    L["Player Threshold"] = "Player Threshold"
    L["Display"] = "Display"
    L["Show only marked players"] = "Show only raid target icons"
    L["Max Distance"] = "Max Display Distance"
    L["Show marked players list"] = "Show Marked list"
    L["Show radar title"] = "Show radar title"
    L["Show radar background"] = "Show radar background"
    L["%d yd"] = "%d yd"
    L["Unlimited"] = "Unlimited"
    L["Scale"] = "Scale"
    L["%d%%"] = "%d%%"
    L["Info"] = "Info"
    L["Info1"] = "1. Modified from DBM Radar"
    L["Info2"] = "2. Can only display players in your raid"
    L["Info3"] = "3. No Raid Marks displayed in WOW Forever"
end

WorldPVPRadar.L = L

-- 默认设置
local defaults = {
    RangeFrameLocked = false,
    RangeFrameFrames = "radar",
    RangeFrameSound1 = "none",
    RangeFrameSound2 = "none",
    RangeFramePoint = "CENTER",
    RangeFrameX = 50,
    RangeFrameY = -50,
    RangeFrameRadarPoint = "CENTER",
    RangeFrameRadarX = 100,
    RangeFrameRadarY = -100,
    DontShowRangeFrame = false,
    Range = 43,
    RedCircleNumPlayers = 1,
    ShowOnlyMarkedPlayers = true,
    MaxDistance = 100,
    Scale = 1,
    ShowMarkedPlayersList = true,
    ShowRadarTitle = true,
    ShowRadarBackground = true
}

-- 物品距离检测
local itemRanges = {
    [8] = 8149,
    [13] = 17626,
    [18] = 6450,
    [23] = 21519,
    [28] = 13289,
    [33] = 1180,
}

if not isClassic then
    itemRanges[6] = 16114
    itemRanges[43] = 34471
    itemRanges[48] = 32698
    itemRanges[60] = 32825
    itemRanges[80] = 35278
    itemRanges[100] = 41058
end

-- 添加100码的物品ID，确保经典版也能使用
itemRanges[100] = itemRanges[100] or 41058

-- 声音文件
local soundFiles = {
    ["none"] = nil,
    ["default"] = "Interface\\AddOns\\WeizForever\\Media\\Sounds\\beep-1.ogg",
    ["beep"] = "Interface\\AddOns\\WeizForever\\Media\\Sounds\\beep-2.ogg"
}

-- 本地变量
local textFrame, radarFrame
local mainFrame = CreateFrame("Frame")
local updater, anim
local soundUpdate = 0
local circleColor, rotation, pixelsperyard, activeDots = 0, 0, 0, 0
local prevRange, prevThreshold, prevNumClosePlayer, prevMarkedCount, prevColor, prevType = 0, 0, 0, 0, 0, 0
local unitList = {}

-- 职业纹理坐标
local BLIP_TEX_COORDS = {
    ["WARRIOR"] = { 0, 0.125, 0, 0.25 },
    ["PALADIN"] = { 0.125, 0.25, 0, 0.25 },
    ["HUNTER"] = { 0.25, 0.375, 0, 0.25 },
    ["ROGUE"] = { 0.375, 0.5, 0, 0.25 },
    ["PRIEST"] = { 0.5, 0.625, 0, 0.25 },
    ["DEATHKNIGHT"] = { 0.625, 0.75, 0, 0.25 },
    ["SHAMAN"] = { 0.75, 0.875, 0, 0.25 },
    ["MAGE"] = { 0.875, 1, 0, 0.25 },
    ["WARLOCK"] = { 0, 0.125, 0.25, 0.5 },
    ["DRUID"] = { 0.25, 0.375, 0.25, 0.5 },
    ["MONK"] = { 0.125, 0.25, 0.25, 0.5 },
    ["DEMONHUNTER"] = { 0.375, 0.5, 0.25, 0.5 },
    ["EVOKER"] = { 0, 0.125, 0, 0.25 },
}

-- 工具函数
local function UnitPhaseReasonHack(uId)
    -- 简化的相位检测：假设所有单位都在同一相位
    -- 这是一个基本实现，可能需要进一步完善
    return true
end

local function GetUnitFullName(uId)
    -- 16001：UnitName 第二返回值是"姓氏"而非服务器名，不能用来拼接
    -- 完整两段名（"名 姓"，空格分隔）必须用 GetUnitName 获取
    local name = GetUnitName(uId)
    -- 16001：secret string 清洗，secret 时按"未获取到"处理
    if not name or issecretvalue and issecretvalue(name) or name == "" then
        return nil
    end
    -- 该服无服务器概念（RealmRelationship 只有 1/2 没有 0），所有玩家按同服处理，
    -- 返回不带服务器后缀的完整两段名
    -- 【16001 暂停：跨服判定】恢复服务器概念后取消注释即可启用
    -- local ok, rel = pcall(UnitRealmRelationship, uId)
    -- if ok and rel and rel ~= (LE_REALM_RELATION_SAME or 0) then
    --     return name .. "-*"
    -- end
    return strmatch(name, "^(.-)%-") or name
end

local function GetShortServerName(fullName)
    if not fullName then return nil end
    local name, server = strsplit("-", fullName)
    if server and server ~= "" then
        return name .. "-*"
    end
    return name
end

local function PlaySound(soundPath)
    if soundPath then
        PlaySoundFile(soundPath, "Master")
    end
end

local function HasMapRestrictions()
    if isRetail then
        local _, instanceType = GetInstanceInfo()
        return instanceType == "party" or instanceType == "raid" or instanceType == "scenario"
    end
    return false
end

local function GetNumRealGroupMembers()
    if IsInRaid() then
        return GetNumGroupMembers()
    elseif IsInGroup() then
        return GetNumGroupMembers() - 1
    end
    return 0
end

local function GetGroupMembers()
    local members = {}
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            members[#members + 1] = "raid" .. i
        end
    elseif IsInGroup() then
        for i = 1, GetNumGroupMembers() - 1 do
            members[#members + 1] = "party" .. i
        end
    end
    return members
end

-- 距离检测函数
local function setCompatibleRestrictedRange(range)
    if range <= 4 and isRetail then
        return 4
    elseif range <= 8 then
        return 8
    elseif range <= 13 then
        return 13
    elseif range <= 18 then
        return 18
    elseif range <= 23 then
        return 23
    elseif range <= 28 then
        return 28
    elseif range <= 33 then
        return 33
    elseif range <= 43 then
        return 43
    elseif range <= 48 and not isClassic then
        return 48
    elseif range <= 60 and not isClassic then
        return 60
    elseif range <= 80 and not isClassic then
        return 80
    elseif range <= 100 then
        return 100
    else
        return 100
    end
end

local function itsBCAgain(uId, checkrange)
    if checkrange then
        if not isRetail and checkrange == 43 then
            return UnitInRange(uId) and checkrange or 1000
        elseif itemRanges[checkrange] then
            return IsItemInRange(itemRanges[checkrange], uId) and checkrange or 1000
        else
            return 1000
        end
    else
        if isRetail and IsItemInRange(90175, uId) then return 4
        elseif not isClassic and IsItemInRange(16114, uId) then return 6
        elseif IsItemInRange(8149, uId) then return 8
        elseif IsItemInRange(isClassic and 17626 or 32321, uId) then return 13
        elseif IsItemInRange(6450, uId) then return 18
        elseif IsItemInRange(21519, uId) then return 23
        elseif IsItemInRange(13289, uId) then return 28
        elseif IsItemInRange(1180, uId) then return 33
        elseif UnitInRange and UnitInRange(uId) then return 43
        elseif not isClassic and IsItemInRange(32698, uId) then return 48
        elseif not isClassic and IsItemInRange(32825, uId) then return 60
        elseif not isClassic and IsItemInRange(35278, uId) then return 80
        elseif not isClassic and IsItemInRange(41058, uId) then return 100
        else return 1000 end
    end
end

local function itsDFBaby(uId)
    local inRange, checkedRange = UnitInRange(uId)
    if inRange and checkedRange then
        return 43
    else
        return 1000
    end
end

local function getDistanceBetweenAll(checkrange)
    local restrictionsActive = HasMapRestrictions()
    checkrange = restrictionsActive and 43 or checkrange
    for _, uId in ipairs(GetGroupMembers()) do
        if UnitExists(uId) and not UnitIsUnit(uId, "player") and not UnitIsDeadOrGhost(uId) and UnitIsConnected(uId) and UnitPhaseReasonHack(uId) then
            local range = HasMapRestrictions() and itsDFBaby(uId) or UnitDistanceSquared(uId) * 0.5
            if checkrange < (range + 0.5) then
                return true
            end
        end
    end
    return false
end

local function getDistanceBetween(uId, x, y)
    local restrictionsActive = HasMapRestrictions()
    if not x then
        return restrictionsActive and (itsDFBaby(uId)) or UnitDistanceSquared(uId) ^ 0.5
    end
    if type(x) == "string" and UnitExists(x) then
        if UnitIsUnit("player", uId) then
            return restrictionsActive and itsDFBaby(x) or UnitDistanceSquared(x) ^ 0.5
        elseif UnitIsUnit("player", x) then
            return restrictionsActive and itsDFBaby(uId) or UnitDistanceSquared(uId) ^ 0.5
        else
            if restrictionsActive then
                return 1000
            end
            local uId2 = x
            x, y = UnitPosition(uId2)
            if not x then
                return nil
            end
        end
    end
    if restrictionsActive then
        return 1000
    end
    local startX, startY = UnitPosition(uId)
    local dX = startX - x
    local dY = startY - y
    return (dX * dX + dY * dY) ^ 0.5
end

-- 声音函数
local function updateSound(num)
    if not UnitAffectingCombat("player") or (GetTime() - soundUpdate) < 5 then
        return
    end
    soundUpdate = GetTime()
    local db = WorldPVPRadarDB
    if num == 1 then
        if db.RangeFrameSound1 ~= "none" then
            PlaySound(soundFiles[db.RangeFrameSound1])
        end
    elseif num > 1 then
        if db.RangeFrameSound2 ~= "none" then
            PlaySound(soundFiles[db.RangeFrameSound2])
        end
    end
end

-- 框架创建函数
local function createTextFrame()
    textFrame = CreateFrame("Frame", "WorldPVPRadarText", UIParent, "BackdropTemplate")
    textFrame:SetFrameStrata("DIALOG")
    textFrame.backdropInfo = {
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        tile = true,
        tileSize = 16
    }
    textFrame:ApplyBackdrop()
    
    local db = WorldPVPRadarDB
    textFrame:SetPoint(db.RangeFramePoint, UIParent, db.RangeFramePoint, db.RangeFrameX, db.RangeFrameY)
    textFrame:SetSize(128, 12)
    textFrame:SetClampedToScreen(true)
    textFrame:EnableMouse(true)
    textFrame:SetToplevel(true)
    textFrame:SetMovable(true)
    textFrame:RegisterForDrag("LeftButton")
    
    textFrame:SetScript("OnDragStart", function(self)
        if not WorldPVPRadarDB.RangeFrameLocked then
            self:StartMoving()
        end
    end)
    
    textFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, _, x, y = self:GetPoint(1)
        WorldPVPRadarDB.RangeFrameX = x
        WorldPVPRadarDB.RangeFrameY = y
        WorldPVPRadarDB.RangeFramePoint = point
    end)
    
    textFrame:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" then
            WorldPVPRadar:ShowContextMenu(textFrame)
        end
    end)
    
    local titleText = textFrame:CreateFontString(nil, "OVERLAY", "GameTooltipText")
    titleText:SetSize(128, 15)
    titleText:SetPoint("BOTTOMLEFT", textFrame, "TOPLEFT")
    titleText:SetTextColor(1, 1, 1, 1)
    titleText:Show()
    textFrame.text = titleText
    
    local inRangeText = textFrame:CreateFontString(nil, "OVERLAY", "GameTooltipText")
    inRangeText:SetSize(128, 15)
    inRangeText:SetPoint("TOPLEFT", textFrame, "BOTTOMLEFT")
    inRangeText:SetTextColor(1, 1, 1, 1)
    inRangeText:Hide()
    textFrame.inRangeText = inRangeText
    
    textFrame.lines = {}
    for i = 1, 5 do
        local line = textFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        line:SetSize(128, 12)
        line:SetJustifyH("LEFT")
        if i == 1 then
            line:SetPoint("TOPLEFT", textFrame, "TOPLEFT", 6, -6)
        else
            line:SetPoint("TOPLEFT", textFrame.lines[i - 1], "LEFT", 0, -6)
        end
        textFrame.lines[i] = line
    end
    
    textFrame:Hide()
end

local function createRadarFrame()
    radarFrame = CreateFrame("Frame", "WorldPVPRadarRadar", UIParent)
    radarFrame:SetFrameStrata("DIALOG")
    
    local db = WorldPVPRadarDB
    radarFrame:SetPoint(db.RangeFrameRadarPoint, UIParent, db.RangeFrameRadarPoint, db.RangeFrameRadarX, db.RangeFrameRadarY)
    radarFrame:SetSize(128, 128)
    radarFrame:SetClampedToScreen(true)
    radarFrame:EnableMouse(true)
    radarFrame:SetToplevel(true)
    radarFrame:SetMovable(true)
    radarFrame:RegisterForDrag("LeftButton")
    radarFrame:SetScale(db.Scale or 1)
    
    radarFrame:SetScript("OnDragStart", function(self)
        if not WorldPVPRadarDB.RangeFrameLocked then
            self:StartMoving()
        end
    end)
    
    radarFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, _, x, y = self:GetPoint(1)
        WorldPVPRadarDB.RangeFrameRadarX = x
        WorldPVPRadarDB.RangeFrameRadarY = y
        WorldPVPRadarDB.RangeFrameRadarPoint = point
    end)
    
    radarFrame:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" then
            WorldPVPRadar:ShowContextMenu(radarFrame)
        end
    end)
    
    local bg = radarFrame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(radarFrame)
    bg:SetBlendMode("BLEND")
    bg:SetColorTexture(0, 0, 0, 0.3)
    bg:SetShown(WorldPVPRadarDB.ShowRadarBackground)
    radarFrame.background = bg
    
    local circle = radarFrame:CreateTexture(nil, "ARTWORK")
    circle:SetSize(85, 85)
    circle:SetPoint("CENTER")
    circle:SetTexture("Interface\\AddOns\\WeizForever\\Addons\\Radar\\radar_circle.blp")
    circle:SetVertexColor(0, 1, 0)
    circle:SetBlendMode("ADD")
    radarFrame.circle = circle
    
    local player = radarFrame:CreateTexture(nil, "OVERLAY")
    player:SetSize(32, 32)
    player:SetTexture(136431)
    player:SetBlendMode("ADD")
    player:SetPoint("CENTER")
    
    local text = radarFrame:CreateFontString(nil, "OVERLAY", "GameTooltipText")
    text:SetSize(0, 15)
    text:SetPoint("BOTTOMLEFT", radarFrame, "TOPLEFT")
    text:SetTextColor(1, 1, 1, 1)
    text:SetWordWrap(false)
    text:Show()
    radarFrame.text = text
    
    -- 创建多行文本用于显示有标记的玩家列表
    radarFrame.markedLines = {}
    for i = 1, 8 do
        local line = radarFrame:CreateFontString(nil, "OVERLAY", "GameTooltipText")
        line:SetSize(0, 15)
        line:SetPoint("TOPLEFT", radarFrame, "BOTTOMLEFT", 0, -((i - 1) * 14))
        line:SetTextColor(1, 1, 1, 1)
        line:SetWordWrap(false)
        line:Hide()
        radarFrame.markedLines[i] = line
    end
    
    radarFrame.dots = {}
    for i = 1, 40 do
        local dot = radarFrame:CreateTexture(nil, "OVERLAY")
        dot:SetSize(24, 24)
        dot:SetTexture(249183)
        dot:Hide()
        radarFrame.dots[i] = dot
    end
    
    radarFrame:Hide()
end

-- 更新函数
local function setDot(id, sinTheta, cosTheta)
    local dot = radarFrame.dots[id]
    -- 解除距离限制，总是显示所有团队标记的单位
    dot:ClearAllPoints()
    dot:SetPoint("CENTER", radarFrame, "CENTER", ((dot.x * cosTheta) - (-dot.y * sinTheta)) * pixelsperyard, ((dot.x * sinTheta) + (-dot.y * cosTheta)) * pixelsperyard)
    dot:Show()
end

local function updateIcon()
    local numPlayers = GetNumGroupMembers() or 0
    local isRaid = IsInRaid()
    local members = GetGroupMembers()
    local memberCount = #members

    for i = 1, 40 do
        local dot = radarFrame.dots[i]
        if dot then
            if i > memberCount then
                dot:Hide()
                dot.icon = nil
            else
                unitList[i] = isRaid and "raid" .. i or "party" .. i
                local _, class = UnitClass(unitList[i])
                local icon = GetRaidTargetIndex(unitList[i])
                dot.class = class
                -- 16001: 污染执行下该 API 返回 secret 值，任何比较/运算都会抛错，按无标记处理
                if icon and not issecretvalue(icon) and icon >= 1 and icon < 9 then
                    dot.icon = icon
                    dot:SetTexture(13700 .. icon)
                    dot:SetTexCoord(0, 1, 0, 1)
                    dot:SetSize(16, 16)
                    dot:SetDrawLayer("OVERLAY", 1)
                else
                    dot.icon = nil
                    class = class or "PRIEST"
                    dot:SetTexture(249183)
                    local coords = BLIP_TEX_COORDS[class]
                    if coords then
                        dot:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
                    end
                    dot:SetSize(24, 24)
                    dot:SetDrawLayer("OVERLAY", 0)
                end
            end
        end
    end
    activeDots = memberCount
end

local function updateRangeFrame()
    if mainFrame.hideTime > 0 and GetTime() > mainFrame.hideTime then
        WorldPVPRadar:Hide()
        return
    end
    
    local activeRange = mainFrame.range
    local restricted = mainFrame.restrictions or false
    local tEnabled = textFrame:IsShown()
    local rEnabled = radarFrame:IsShown()
    local reverse = mainFrame.reverse
    local warnThreshold = mainFrame.redCircleNumPlayers
    local db = WorldPVPRadarDB
    
    local maxDistance = WorldPVPRadarDB.MaxDistance or 100
    
    if tEnabled then
        for i = 1, 5 do
            textFrame.lines[i]:SetText("")
            textFrame.lines[i]:Hide()
        end
        if reverse then
            if maxDistance > 0 then
                textFrame.text:SetText(L["R-Range Check (%dy-%dP)"]:format(activeRange, maxDistance))
            else
                textFrame.text:SetText(L["R-Range Check (%dy-Unlimited)"]:format(activeRange))
            end
        else
            if maxDistance > 0 then
                textFrame.text:SetText(L["Range Check (%dy-%dP)"]:format(activeRange, maxDistance))
            else
                textFrame.text:SetText(L["Range Check (%dy-Unlimited)"]:format(activeRange))
            end
        end
    end
    
    if rEnabled and (prevRange ~= activeRange or prevThreshold ~= mainFrame.redCircleNumPlayers) then
        prevRange = activeRange
        pixelsperyard = min(radarFrame:GetWidth(), radarFrame:GetHeight()) / (activeRange * 3)
        radarFrame.circle:SetSize(activeRange * pixelsperyard * 2, activeRange * pixelsperyard * 2)
        if WorldPVPRadarDB.ShowRadarTitle then
            if reverse then
                if maxDistance > 0 then
                    radarFrame.text:SetText(L["R-Range Check (%dy-%dP)"]:format(activeRange, maxDistance))
                else
                    radarFrame.text:SetText(L["R-Range Check (%dy-Unlimited)"]:format(activeRange))
                end
            else
                if maxDistance > 0 then
                    radarFrame.text:SetText(L["Range Check (%dy-%dP)"]:format(activeRange, maxDistance))
                else
                    radarFrame.text:SetText(L["Range Check (%dy-Unlimited)"]:format(activeRange))
                end
            end
            radarFrame.text:Show()
        else
            radarFrame.text:Hide()
        end
    elseif rEnabled and not WorldPVPRadarDB.ShowRadarTitle then
        radarFrame.text:Hide()
    end
    
    local playerMapId = GetBestMapForUnit("player") or 0
    if not restricted then
        rotation = pi2 - (GetPlayerFacing() or 0)
    end
    local sinTheta = sin(rotation)
    local cosTheta = cos(rotation)
    local closePlayer = 0
    local markedPlayers = {}
    local filter = mainFrame.filter
    local pType = reverse and 2 or filter and 1 or 0
    local onlySummary = mainFrame.onlySummary
    
    local members = GetGroupMembers()
    for i = 1, #members do
        local uId = members[i]
        local dot = radarFrame.dots[i]
        local mapId = GetBestMapForUnit(uId) or 0
        local raidTargetIcon = GetRaidTargetIndex(uId)
        -- 16001: 污染执行下该 API 返回 secret 值，统一置 nil 防止比较抛错
        if raidTargetIcon and issecretvalue(raidTargetIcon) then raidTargetIcon = nil end
        if UnitExists(uId) and playerMapId == mapId and not UnitIsUnit(uId, "player") and not UnitIsDeadOrGhost(uId) and UnitIsConnected(uId) and UnitPhaseReasonHack(uId) and (not filter or filter(uId)) and (not WorldPVPRadarDB.ShowOnlyMarkedPlayers or (raidTargetIcon and raidTargetIcon >= 1 and raidTargetIcon <= 8)) then
            local range = restricted and itsBCAgain(uId, activeRange) or UnitDistanceSquared(uId) ^ 0.5
            local inRange = false

            -- 最大距离过滤：0表示无限距离
            if maxDistance == 0 or range <= maxDistance then
                -- 在最大距离内，记录有团队标记的玩家
                if raidTargetIcon and WorldPVPRadarDB.ShowMarkedPlayersList then
                    local playerName = GetUnitFullName(uId)
                    playerName = GetShortServerName(playerName)
                    table.insert(markedPlayers, {
                        name = playerName,
                        icon = raidTargetIcon,
                        range = range
                    })
                end
                
                if range < activeRange + 0.5 then
                    closePlayer = closePlayer + 1
                    inRange = true
                end
                
                if tEnabled and inRange and not onlySummary and closePlayer < 6 then
                    local playerName = GetUnitFullName(uId)
                    playerName = GetShortServerName(playerName)
                    local color = RAID_CLASS_COLORS[dot.class] or NORMAL_FONT_COLOR
                    textFrame.lines[closePlayer]:SetText(dot.icon and ("|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_%d:16:16|t %s"):format(dot.icon, playerName) or playerName)
                    textFrame.lines[closePlayer]:SetTextColor(color.r, color.g, color.b)
                    textFrame.lines[closePlayer]:Show()
                    textFrame:SetHeight((closePlayer * 12) + 12)
                end
                
                if rEnabled then
                    local playerX, playerY = UnitPosition("player")
                    local x, y = UnitPosition(uId)
                    if not x and not y then
                        WorldPVPRadar:Hide(true)
                        return
                    end
                    dot.y = -(x - playerX)
                    dot.x = -(y - playerY)
                    dot.range = range
                    setDot(i, sinTheta, cosTheta)
                end
            elseif rEnabled and dot:IsShown() then
                dot:Hide()
            end
        elseif rEnabled and dot:IsShown() then
            dot:Hide()
        end
    end
    
    if tEnabled then
        textFrame.inRangeText:SetText(L["%d in range"]:format(closePlayer))
        textFrame.inRangeText:Show()
        if (reverse and closePlayer >= warnThreshold) or (not reverse and closePlayer < warnThreshold) then
            textFrame.inRangeText:SetTextColor(0, 1, 0)
        else
            updateSound(closePlayer)
            textFrame.inRangeText:SetTextColor(1, 0, 0)
        end
        textFrame:Show()
    end
    
    if rEnabled then
        -- 每次都更新显示，确保距离实时变化
        if closePlayer >= warnThreshold then
            circleColor = reverse and 1 or 2
        else
            circleColor = reverse and 2 or 1
        end
        
        -- 显示有团队标记的玩家列表（基于最大距离）
        for i = 1, 8 do
            radarFrame.markedLines[i]:Hide()
        end
        
        if #markedPlayers > 0 and WorldPVPRadarDB.ShowMarkedPlayersList then
            -- 按距离排序
            table.sort(markedPlayers, function(a, b) return a.range < b.range end)
            
            local iconText = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_%d:16:16|t %s"
            for i, player in ipairs(markedPlayers) do
                if i <= 8 then
                    local nameWithIcon = iconText:format(player.icon, player.name)
                    radarFrame.markedLines[i]:SetText(L["%s (%.1f yd)"]:format(nameWithIcon, player.range))
                    radarFrame.markedLines[i]:Show()
                end
            end
        end
        
        prevNumClosePlayer = closePlayer
        prevMarkedCount = #markedPlayers
        prevType = pType
        
        if UnitIsDeadOrGhost("player") then
            circleColor = 3
        end
        
        -- 雷达圈颜色变化开关：true=启用颜色变化，false=禁用颜色变化（保持绿色）
        local ENABLE_CIRCLE_COLOR_CHANGE = false
        
        -- 根据开关决定是否改变雷达圈颜色
        if ENABLE_CIRCLE_COLOR_CHANGE then
            if prevColor ~= circleColor then
                if circleColor == 1 then
                    radarFrame.circle:SetVertexColor(0, 1, 0)
                elseif circleColor == 2 then
                    radarFrame.circle:SetVertexColor(1, 0, 0)
                else
                    radarFrame.circle:SetVertexColor(1, 1, 1)
                end
                prevColor = circleColor
            end
        else
            -- 禁用颜色变化时，保持绿色
            radarFrame.circle:SetVertexColor(0, 1, 0)
        end
        
        if circleColor == 2 then
            updateSound(closePlayer)
        end
    end
end

-- 上下文菜单函数
function WorldPVPRadar:ShowContextMenu(parentFrame)
    -- 创建简化的扁平菜单结构，避免子菜单复杂性
    local menu = {}
    
    -- 选项
    table.insert(menu, {
        text = L["Options"],
        isTitle = true
    })
    -- -- 锁定框架选项
    -- table.insert(menu, {
    --     text = L["Lock frame"],
    --     checked = function() return WorldPVPRadarDB.RangeFrameLocked end,
    --     func = function()
    --         WorldPVPRadarDB.RangeFrameLocked = not WorldPVPRadarDB.RangeFrameLocked
    --     end
    -- })
    
    -- 只显示有团队标记的玩家选项
    table.insert(menu, {
        text = L["Show only marked players"],
        checked = function() return WorldPVPRadarDB.ShowOnlyMarkedPlayers end,
        func = function()
            WorldPVPRadarDB.ShowOnlyMarkedPlayers = not WorldPVPRadarDB.ShowOnlyMarkedPlayers
        end
    })
    
    -- 显示雷达标题选项
    table.insert(menu, {
        text = L["Show radar title"],
        checked = function() return WorldPVPRadarDB.ShowRadarTitle end,
        func = function()
            WorldPVPRadarDB.ShowRadarTitle = not WorldPVPRadarDB.ShowRadarTitle
        end
    })

    -- 显示有团队标记的玩家列表选项
    table.insert(menu, {
        text = L["Show marked players list"],
        checked = function() return WorldPVPRadarDB.ShowMarkedPlayersList end,
        func = function()
            WorldPVPRadarDB.ShowMarkedPlayersList = not WorldPVPRadarDB.ShowMarkedPlayersList
        end
    })
    
    -- 显示雷达背景选项
    table.insert(menu, {
        text = L["Show radar background"],
        checked = function() return WorldPVPRadarDB.ShowRadarBackground end,
        func = function()
            WorldPVPRadarDB.ShowRadarBackground = not WorldPVPRadarDB.ShowRadarBackground
            radarFrame.background:SetShown(WorldPVPRadarDB.ShowRadarBackground)
        end
    })
    
    -- 距离选项（扁平列表）
    table.insert(menu, {
        text = L["Range"],
        isTitle = true
    })
    
    --local ranges = not isClassic and { 6, 8, 13, 18, 23, 33, 43, 100 } or { 8, 13, 18, 23, 33, 43, 100 }
    local ranges = { 33, 43 }
    for _, v in ipairs(ranges) do
        table.insert(menu, {
            text = L["Set range to"]:format(v),
            func = function()
                WorldPVPRadarDB.Range = v
                WorldPVPRadar:Hide(true)
                WorldPVPRadar:Show(v, mainFrame.filter, true, mainFrame.redCircleNumPlayers or 1)
            end,
            checked = function() return mainFrame.range == v end
        })
    end
    
    -- 最大距离选项
    table.insert(menu, {
        text = L["Max Distance"],
        isTitle = true
    })
    
    local maxDistances = { 100, 200, 0 }
    local maxDistanceTexts = { [100] = L["%d yd"]:format(100), [200] = L["%d yd"]:format(200), [0] = L["Unlimited"] }
    for _, v in ipairs(maxDistances) do
        table.insert(menu, {
            text = maxDistanceTexts[v],
            func = function()
                WorldPVPRadarDB.MaxDistance = v
            end,
            checked = function() return WorldPVPRadarDB.MaxDistance == v end
        })
    end
    
    -- 缩放比例选项
    table.insert(menu, {
        text = L["Scale"],
        isTitle = true
    })
    
    local scales = { 0.75, 1, 1.5 }
    for _, v in ipairs(scales) do
        table.insert(menu, {
            text = L["%d%%"]:format(v * 100),
            func = function()
                WorldPVPRadarDB.Scale = v
                if radarFrame then
                    radarFrame:SetScale(v)
                end
            end,
            checked = function() return WorldPVPRadarDB.Scale == v end
        })
    end
    
    -- -- 玩家阈值选项（扁平列表）
    -- table.insert(menu, {
    --     text = L["Player Threshold"],
    --     isTitle = true
    -- })
    
    -- for _, v in ipairs({ 1, 2, 3, 4, 5, 6, 8 }) do
    --     table.insert(menu, {
    --         text = tostring(v),
    --         func = function()
    --             WorldPVPRadarDB.RedCircleNumPlayers = v
    --             WorldPVPRadar:Hide(true)
    --             WorldPVPRadar:Show(mainFrame.range, mainFrame.filter, true, v)
    --         end,
    --         checked = function() return mainFrame.redCircleNumPlayers == v end
    --     })
    -- end
    
    -- -- 声音选项（扁平列表）
    -- table.insert(menu, {
    --     text = L["Sounds"],
    --     isTitle = true
    -- })
    
    -- -- 当有一名玩家进入范围时的声音
    -- table.insert(menu, {
    --     text = L["Sound when one player is in range"],
    --     func = function()
    --         -- 在声音选项之间切换
    --         local current = WorldPVPRadarDB.RangeFrameSound1
    --         local newValue = current == "none" and "default" or "none"
    --         WorldPVPRadarDB.RangeFrameSound1 = newValue
    --         if newValue ~= "none" then
    --             PlaySound(soundFiles[newValue])
    --         end
    --     end,
    --     checked = function() return WorldPVPRadarDB.RangeFrameSound1 ~= "none" end
    -- })
    
    -- -- 当有多名玩家进入范围时的声音
    -- table.insert(menu, {
    --     text = L["Sound when more than one player is in range"],
    --     func = function()
    --         -- 在声音选项之间切换
    --         local current = WorldPVPRadarDB.RangeFrameSound2
    --         local newValue = current == "none" and "default" or "none"
    --         WorldPVPRadarDB.RangeFrameSound2 = newValue
    --         if newValue ~= "none" then
    --             PlaySound(soundFiles[newValue])
    --         end
    --     end,
    --     checked = function() return WorldPVPRadarDB.RangeFrameSound2 ~= "none" end
    -- })
    
    -- -- 框架显示选项（扁平列表）
    -- table.insert(menu, {
    --     text = L["Display"],
    --     isTitle = true
    -- })
    
    -- local frameOptions = {
    --     { text = L["Show text frame"], value = "text" },
    --     { text = L["Show radar frame"], value = "radar" },
    --     { text = L["Show both frames"], value = "both" }
    -- }
    
    -- for _, opt in ipairs(frameOptions) do
    --     table.insert(menu, {
    --         text = opt.text,
    --         func = function()
    --             WorldPVPRadarDB.RangeFrameFrames = opt.value
    --             WorldPVPRadar:Hide(true)
    --             WorldPVPRadar:Show(mainFrame.range, mainFrame.filter, true, mainFrame.redCircleNumPlayers or 1)
    --         end,
    --         checked = function() return WorldPVPRadarDB.RangeFrameFrames == opt.value end
    --     })
    -- end
    
    -- 插件说明
    table.insert(menu, {
        text = L["Info"],
        isTitle = true
    })
    table.insert(menu, {
        text = L["Info1"],
        isTitle = true
    })
    table.insert(menu, {
        text = L["Info2"],
        isTitle = true
    })
    table.insert(menu, {
        text = L["Info3"],
        isTitle = true
    })

    -- 使用WoW原生上下文菜单系统
    local dropdownFrame = CreateFrame("Frame", "WorldPVPRadarDropdown", parentFrame, "UIDropDownMenuTemplate")
    
    -- 导入UIDropDownMenu函数
    local UIDropDownMenu_Initialize = _G.UIDropDownMenu_Initialize
    local UIDropDownMenu_AddButton = _G.UIDropDownMenu_AddButton
    local UIDropDownMenu_CreateInfo = _G.UIDropDownMenu_CreateInfo
    local ToggleDropDownMenu = _G.ToggleDropDownMenu
    
    if not UIDropDownMenu_Initialize then
        -- 回退：使用简单的print进行调试
        print("WorldPVP_Radar: Context menu not available")
        return
    end
    
    -- 简单的菜单构建函数
    local function BuildMenu(frame, level)
        if not level then level = 1 end
        
        for _, item in ipairs(menu) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = item.text
            info.notCheckable = not item.checked
            info.isTitle = item.isTitle
            
            if item.checked then
                info.checked = item.checked()
                info.func = item.func
            elseif item.func then
                info.func = item.func
            end
            
            UIDropDownMenu_AddButton(info, level)
        end
    end
    
    -- 初始化下拉菜单
    UIDropDownMenu_Initialize(dropdownFrame, BuildMenu)
    
    -- 显示菜单
    ToggleDropDownMenu(1, nil, dropdownFrame, "cursor", 0, 0)
end

-- 公共API
function WorldPVPRadar:Show(range, filter, forceshow, redCircleNumPlayers, reverse, hideTime, onlySummary)
    local db = WorldPVPRadarDB
    
    if (GetNumRealGroupMembers() < 2 or db.DontShowRangeFrame) and not forceshow then
        return
    end
    
    local restrictionsActive = HasMapRestrictions()
    if restrictionsActive then
        return
    end
    
    if type(range) == "function" then
        return self:Show(nil, range)
    end
    
    -- 如果没有提供参数，则从数据库中读取
    range = range or db.Range or 43
    redCircleNumPlayers = redCircleNumPlayers or db.RedCircleNumPlayers or 1
    
    if not textFrame then
        createTextFrame()
    end
    if not radarFrame then
        createRadarFrame()
    end
    
    if restrictionsActive then
        range = setCompatibleRestrictedRange(range)
    end
    
    if (db.RangeFrameFrames == "text" or db.RangeFrameFrames == "both" or restrictionsActive) and not textFrame:IsShown() then
        textFrame:Show()
    end
    
    if not restrictionsActive and (db.RangeFrameFrames == "radar" or db.RangeFrameFrames == "both") and not radarFrame:IsShown() then
        radarFrame:Show()
    end
    
    mainFrame.range = range
    mainFrame.filter = filter
    mainFrame.redCircleNumPlayers = redCircleNumPlayers
    mainFrame.reverse = reverse
    mainFrame.hideTime = hideTime and (GetTime() + hideTime) or 0
    mainFrame.restrictions = restrictionsActive
    mainFrame.onlySummary = onlySummary
    
    -- 保存参数到数据库
    db.Range = range
    db.RedCircleNumPlayers = redCircleNumPlayers
    
    if not mainFrame.eventRegistered then
        mainFrame.eventRegistered = true
        updateIcon()
        mainFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
        mainFrame:RegisterEvent("RAID_TARGET_UPDATE")
    end
    
    updater:SetScript("OnLoop", updateRangeFrame)
    updater:Play()
end

function WorldPVPRadar:Hide(force)
    updater:Stop()
    if mainFrame.eventRegistered then
        mainFrame.eventRegistered = nil
        mainFrame:UnregisterAllEvents()
    end
    if textFrame then
        textFrame:Hide()
    end
    if radarFrame then
        radarFrame:Hide()
    end
end

function WorldPVPRadar:IsShown()
    return textFrame and textFrame:IsShown() or radarFrame and radarFrame:IsShown()
end

function WorldPVPRadar:IsRadarShown()
    return radarFrame and radarFrame:IsShown()
end

function WorldPVPRadar:GetDistance(...)
    return getDistanceBetween(...)
end

function WorldPVPRadar:GetDistanceAll(checkrange)
    if HasMapRestrictions() then
        checkrange = setCompatibleRestrictedRange(checkrange)
    end
    return getDistanceBetweenAll(checkrange)
end

-- 重置雷达数据和设置
function WorldPVPRadar:Reset()
    -- 重置数据库
    if WorldPVPRadarDB then
        wipe(WorldPVPRadarDB)
        -- 重新初始化默认值
        for k, v in pairs(defaults) do
            WorldPVPRadarDB[k] = v
        end
    end
    
    -- 隐藏雷达
    WorldPVPRadar:Hide(true)
end

-- WorldPVP集成的初始化函数
function WorldPVPRadar:Initialize()
    if not WorldPVPRadarDB then
        WorldPVPRadarDB = {}
    end
    
    for k, v in pairs(defaults) do
        if WorldPVPRadarDB[k] == nil then
            WorldPVPRadarDB[k] = v
        end
    end
    
    -- 初始化动画系统
    updater = mainFrame:CreateAnimationGroup()
    anim = updater:CreateAnimation()
    updater:SetLooping("REPEAT")
    anim:SetDuration(0.05)
    
    mainFrame:SetSize(0, 0)
    mainFrame:SetScript("OnEvent", function(_, event2)
        if event2 == "GROUP_ROSTER_UPDATE" or event2 == "RAID_TARGET_UPDATE" then
            updateIcon()
        end
    end)
end

-- 注册到WorldPVP插件
if _G.WorldPVP and _G.NS then
    _G.NS.Radar = _G.NS.Radar or {}
    _G.NS.Radar = WorldPVPRadar
    WorldPVPRadar:Initialize()
end
