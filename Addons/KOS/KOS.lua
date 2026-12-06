---------------------------------------------------------------------------------------------------
--|> KOS
-- 📌 Kill On Sight player tracking, notifications and visual indicators
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local select = select
local gsub = gsub
local strmatch = strmatch
local GetClassColor = GetClassColor
local WrapTextInColorCode = WrapTextInColorCode
local time = time

--: LOCALIZATION :------------------------
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--: NAMESPACE :------------------------
NS.KOS = {}
NS.KOS.Guild = {}

--> KOS Info (WeizForever) <-----------------------------------------
-- NS.KosInfo[fullName] = { C = class, L = level, G = guild, addedTime = time, reason = text }
function NS.KOS.GetInfo(fullName)
    local key = fullName and (NS.KosList[fullName] and fullName or NS.KOS.GetEntry(fullName))
    return key and NS.KosInfo[key] or nil
end

-- Copy what PlayerDB currently knows about a KOS player into the persistent record
function NS.KOS.SyncInfo(fullName)
    if not fullName or not NS.KosList[fullName] then
        return
    end
    local info = NS.KosInfo[fullName]
    if not info then
        info = {}
        NS.KosInfo[fullName] = info
    end
    local p = NS.PlayerDB[fullName]
    if p then
        info.C = p.C or info.C
        if type(p.L) == "number" and p.L > 0 then
            info.L = p.L
        end
        if p.C then
            info.G = p.G -- only trust "no guild" from a real sighting
        end
    end
    return info
end

function NS.KOS.SetReason(fullName, reason)
    local key = fullName and (NS.KosList[fullName] and fullName or NS.KOS.GetEntry(fullName))
    if not key then
        return
    end
    NS.KosInfo[key] = NS.KosInfo[key] or {}
    NS.KosInfo[key].reason = (reason and reason ~= "") and reason or nil
end

function NS.KOS.Guild.GetReason(guildName)
    local key = NS.KOS.Guild.GetEntry(guildName)
    return key and NS.KosGuildList[key].reason or nil
end

function NS.KOS.Guild.SetReason(guildName, reason)
    local key = NS.KOS.Guild.GetEntry(guildName)
    if key then
        NS.KosGuildList[key].reason = (reason and reason ~= "") and reason or nil
    end
end

local function RefreshKOSWindow()
    if WorldPVP_KOS and WorldPVP_KOS:IsShown() then
        WorldPVP_KOS:Recalculate()
        WorldPVP_KOS:RecalculateGuildList()
    end
end

-- Popup asking for a KOS reason. kind = "player" (target = fullName) or "guild" (target = guild name)
local function ReasonEditBox(popup)
    return popup.GetEditBox and popup:GetEditBox() or popup.EditBox or popup.editBox
end

local function SaveReason(popup, data)
    local text = strtrim(ReasonEditBox(popup):GetText() or "")
    if data.kind == "guild" then
        NS.KOS.Guild.SetReason(data.target, text)
    else
        NS.KOS.SetReason(data.target, text)
    end
    RefreshKOSWindow()
end

StaticPopupDialogs["WorldPVP_KOS_REASON"] = {
    text = "KOS reason for %s:",
    button1 = ACCEPT,
    button2 = CANCEL,
    hasEditBox = true,
    editBoxWidth = 260,
    maxLetters = 120,
    OnShow = function(self, data)
        local box = ReasonEditBox(self)
        local current
        if data.kind == "guild" then
            current = NS.KOS.Guild.GetReason(data.target)
        else
            local info = NS.KOS.GetInfo(data.target)
            current = info and info.reason
        end
        box:SetText(current or "")
        box:HighlightText()
        box:SetFocus()
    end,
    OnAccept = function(self, data)
        SaveReason(self, data)
    end,
    EditBoxOnEnterPressed = function(self, data)
        local popup = self:GetParent()
        SaveReason(popup, data or popup.data)
        popup:Hide()
    end,
    EditBoxOnEscapePressed = function(self)
        self:GetParent():Hide()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function NS.KOS.PromptReason(kind, target)
    if not target or target == "" then
        return
    end
    local label = kind == "guild" and ("[" .. target .. "]") or gsub(target, "-(.*)", "")
    StaticPopup_Show("WorldPVP_KOS_REASON", label, nil, { kind = kind, target = target })
end

-- "Add with reason": add (if not already KOS) and then ask why
function NS.KOS.AddPlayerWithReason(playerName)
    local unescapedName = NS.Unescape(playerName)
    if not NS.KOS.GetEntry(unescapedName) then
        NS.KOS.ChangeKosStatus(playerName)
    end
    NS.KOS.PromptReason("player", unescapedName)
end

function NS.KOS.Guild.AddGuildWithReason(guildName)
    if not NS.KOS.Guild.GetEntry(guildName) then
        NS.KOS.Guild.ChangeKosGuildStatus(guildName)
    end
    NS.KOS.PromptReason("guild", guildName)
end

-- Menu labels for the reason entries (nil = nothing to show)
function NS.KOS.ReasonMenuText(playerName)
    return NS.KOS.GetEntry(playerName) and "|cff8fdaffSet|r |cffff0037KOS player|r |cff8fdaffreason|r"
        or "|cff8fdaffAdd|r |cffff0037KOS player|r |cff8fdaffw/ reason|r"
end

function NS.KOS.Guild.ReasonMenuText(guildName)
    return NS.KOS.Guild.GetEntry(guildName) and "|cff8fdaffSet|r |cff00ff00KOS guild|r |cff8fdaffreason|r"
        or "|cff8fdaffAdd|r |cff00ff00KOS guild|r |cff8fdaffw/ reason|r"
end

--> Is Player Target <-----------------------------------------------
local function IsPlayerTarget()
    if NS.GetFullNameOfUnit("target") == NS.KOS.menuPlayerName then
        NS.Crosshair.Reset()
        NS.Crosshair.NewTarget()
    end
end

--> Change Kos Status <----------------------------------------------
function NS.KOS.ChangeKosStatus(playerName)
    if not playerName then
        return
    end
    local unescapedName = NS.Unescape(playerName)
    NS.KOS.menuPlayerName = unescapedName
    local printedName =
    WrapTextInColorCode(gsub(unescapedName, "-(.*)", ""), select(4, GetClassColor(NS.PlayerDB[unescapedName].C)))
    local printedRealm = gsub(unescapedName, "^(.*-)", "")
    -- 通过 GetEntry 匹配（服务器名不一致时也能命中已存条目），删除时用存储 key
    local kosEntry = NS.KOS.GetEntry(unescapedName)
    if kosEntry then
        NS.KOS.RemovePlayer(kosEntry)
        NS.PrintAddonMessage(
        "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t |cff8fdaff" .. L["移除"] .. "|r |cff666666:|r " ..
            printedName .. " |cffbbbbbb-|r " .. printedRealm
        )
    elseif NS.KOS.menuPlayerName then
        NS.KOS.AddPlayer(NS.KOS.menuPlayerName)
        NS.PrintAddonMessage(
        "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t |cff8fdaff" .. L["添加"] .. "|r |cff666666:|r " ..
            printedName .. " |cffbbbbbb-|r " .. printedRealm
        )
    end
    IsPlayerTarget()
    if WorldPVP_KOS and WorldPVP_KOS:IsShown() then
        WorldPVP_KOS:Recalculate()
    end
end

--> Set Menu Text <--------------------------------------------------
function NS.KOS.SetMenuText(playerName)
    return NS.KOS.GetEntry(playerName) and
        "|TInterface/Addons/WeizForever/Addons/KOS/Media/kos_icon_remove.tga:0|t |cff8fdaff" .. L["移除"] .. "|r |cffff0037" .. L["KOS玩家"] .. "|r" or
        "|TInterface/Addons/WeizForever/Addons/KOS/Media/kos_icon_add.tga:0|t |cff8fdaff" .. L["添加"] .. "|r |cffff0037" .. L["KOS玩家"] .. "|r"
end

--> Clear Stored List <----------------------------------------------
function NS.KOS.ClearStoredList()
    wipe(NS.KosList)
    wipe(NS.KosInfo)
end

--> GetEntry <--------------------------------------------------------
-- 按 fullName 查询 KOS 条目，返回存储 key（未命中返回 nil）
-- 双方都剥离 "-服务器名" 段后只比较名字段（16001 全服名字唯一，
-- 服务器名客户端可能携带不一致，直接忽略；存储端仍保留完整 key 不变）
-- 玩家名内不允许 "-"（手动添加时 %p 校验已拦截），按首个 "-" 拆分无歧义
function NS.KOS.GetEntry(fullName)
    if not fullName or fullName == "" then
        return nil
    end
    local namePart = strmatch(fullName, "^(.-)%-") or fullName
    if namePart == "" then
        return nil
    end
    for k in pairs(NS.KosList) do
        if (strmatch(k, "^(.-)%-") or k) == namePart then
            return k
        end
    end
    return nil
end

--> Enable <---------------------------------------------------------
function NS.KOS.Enable()
    IsPlayerTarget()
end

--> Disable <--------------------------------------------------------
function NS.KOS.Disable()
    IsPlayerTarget()
end

--> UpdateKosListName <-----------------------------------------------
-- 当服务器名变更时，自动迁移KOS列表中的条目到新服务器名
-- 在玩家数据更新时调用，传入当前玩家的fullName和GUID
function NS.KOS.UpdateKosListName(fullName, guid)
    if not guid or not fullName then
        return false
    end
    
    local oldName = NS.KosListGUIDIndex[guid]
    if oldName and oldName ~= fullName then
        -- 服务器名已变更，自动迁移到新名
        NS.KosList[fullName] = true
        NS.KosList[oldName] = nil
        NS.KosListGUIDIndex[guid] = fullName
        NS.KosInfo[fullName] = NS.KosInfo[oldName] or NS.KosInfo[fullName]
        NS.KosInfo[oldName] = nil
        -- 同步更新PlayerDB中的addedTime
        if NS.PlayerDB[oldName] and NS.PlayerDB[oldName].addedTime then
            if not NS.PlayerDB[fullName] then
                NS.PlayerDB[fullName] = {}
            end
            NS.PlayerDB[fullName].addedTime = NS.PlayerDB[oldName].addedTime
        end
        return true
    end
    return false
end

--> AddPlayer <------------------------------------------------------
function NS.KOS.AddPlayer(playerName)
    if not playerName then
        return
    end
    -- Add player to KOS list and refresh the core player list
    NS.KosList[playerName] = true
    if NS.PlayerDB[playerName] then
        NS.PlayerDB[playerName].addedTime = time()
    end
    NS.KosInfo[playerName] = NS.KosInfo[playerName] or {}
    NS.KosInfo[playerName].addedTime = time()
    NS.KOS.SyncInfo(playerName)
    
    -- 尝试获取GUID并记录索引
    for guid, info in pairs(NS.PlayerActiveCache) do
        if info.Name == playerName then
            NS.KosListGUIDIndex[guid] = playerName
            break
        end
    end
    
    NS.SortNearbyList()
    NS.RefreshCurrentList()
    -- Refresh Crosshair is targeting the added player
    if (NS.GetFullNameOfUnit("target") == playerName) and NS.Options.Crosshair.Enabled then
        NS.Crosshair.Reset()
        NS.Crosshair.NewTarget()
    end
end

--> RemovePlayer <---------------------------------------------------
function NS.KOS.RemovePlayer(playerName)
    -- Remove from KOS list and refresh list
    NS.KosList[playerName] = nil
    NS.KosInfo[playerName] = nil
    
    -- 清理GUID索引
    for guid, name in pairs(NS.KosListGUIDIndex) do
        if name == playerName then
            NS.KosListGUIDIndex[guid] = nil
            break
        end
    end
    
    NS.SortNearbyList()
    NS.RefreshCurrentList()
    -- Refresh Crosshair is targeting the added player
    if (NS.GetFullNameOfUnit("target") == playerName) and NS.Options.Crosshair.Enabled then
        NS.Crosshair.Reset()
        NS.Crosshair.NewTarget()
    end
end

--> AddPlayerManual <-----------------------------------------------
function NS.KOS.AddPlayerManual(playerName, serverName)
    if not playerName or playerName == "" then
        NS.PrintAddonMessage("|cffff0000" .. L["错误：玩家名不能为空"] .. "|r")
        return
    end
    
    -- 检查是否包含特殊符号（16001 为两段式名字，允许名字内部含空格，仅拒绝标点/控制符）
    if playerName:match("[%p%c]") then
        NS.PrintAddonMessage("|cffff0000" .. L["错误：玩家名不能包含空格或特殊符号"] .. "|r")
        return
    end
    
    -- 检查是否以数字开头（只检查ASCII数字，不影响中文）
    local firstChar = playerName:sub(1, 1)
    if firstChar:match("^[0-9]$") then
        NS.PrintAddonMessage("|cffff0000" .. L["错误：玩家名不能以数字开头"] .. "|r")
        return
    end
    
    -- 清理玩家名和服务器名中的空格和特殊字符
    playerName = gsub(playerName, "^%s+", "")
    playerName = gsub(playerName, "%s+$", "")
    
    -- 格式化玩家名：只对英文名字进行首字母大写，其他字母小写
    -- 检查是否为纯英文名字（只包含字母和空格，支持两段式名字）
    if playerName:match("^[a-zA-Z%s]+$") then
        playerName = playerName:gsub("(%a+)", function(w)
            return w:sub(1, 1):upper() .. w:sub(2):lower()
        end)
    end
    -- 中文名字和其他语言保持不变
    
    if serverName and serverName ~= "" then
        serverName = gsub(serverName, "^%s+", "")
        serverName = gsub(serverName, "%s+$", "")
        serverName = gsub(serverName, "[%s%-]", "")
    end
    
    -- 验证玩家名是否有效
    if not playerName or playerName == "" then
        NS.PrintAddonMessage("|cffff0000" .. L["错误：玩家名格式不正确"] .. "|r")
        return
    end
    
    -- 如果没有提供服务器名，使用当前服务器
    if not serverName or serverName == "" then
        serverName = NS.PlayerRealm
    end
    
    -- 组合成完整的玩家名
    local fullName = playerName .. "-" .. serverName
    
    -- 检查是否已经在KOS列表中（服务器名不一致时也能识别重复）
    if NS.KOS.GetEntry(fullName) then
        NS.PrintAddonMessage("|cffff0000" .. L["玩家"] .. " |cff8fdaff" .. playerName .. "|cffbbbbbb-|r" .. serverName .. " " .. L["已经在KOS列表中"] .. "|r")
        return
    end
    
    -- 添加到KOS列表
    NS.KOS.AddPlayer(fullName)
    
    -- 显示成功消息
    local printedName = playerName
    if NS.PlayerDB[fullName] then
        printedName = WrapTextInColorCode(playerName, select(4, GetClassColor(NS.PlayerDB[fullName].C)))
    end
    NS.PrintAddonMessage(
        "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t |cff8fdaff" .. L["添加"] .. "|r |cff666666:|r " ..
            printedName .. " |cffbbbbbb-|r " .. serverName
    )
    
    -- 如果KOS列表窗口打开，刷新显示
    if WorldPVP_KOS and WorldPVP_KOS:IsShown() then
        WorldPVP_KOS:Recalculate()
    end
end

--> Migrate character list to global KOS list
function NS.KOS.MigrateKosList()
    -- has old KOS?
    if (NS.oldKosList) then
        -- global not created?
        if (not NS.KosList) then
           -- initialize
           NS.KosList = {}
        end

        -- process all local KOS
        for k,v in pairs(NS.oldKosList) do
            -- not global KOS already?
            if (not NS.KosList[k]) then
                -- add player to global KOS list
                NS.KosList[k] = true

                -- remove player from local KOS list
                NS.oldKosList[k] = nil
            end
        end
        NS.charDB.profile.KosList = nil
        NS.oldKosList = nil
    end
end

--: GUILD KOS FUNCTIONS :------------------------

--> Is Player Target <-----------------------------------------------
local function IsPlayerTarget()
    if NS.GetFullNameOfUnit("target") == NS.KOS.menuPlayerName then
        NS.Crosshair.Reset()
        NS.Crosshair.NewTarget()
    end
end

--> Change Kos Guild Status <------------------------------------------
function NS.KOS.Guild.ChangeKosGuildStatus(guildName)
    if not guildName or guildName == "" then
        return
    end
    
    local playerName, serverName = NS.KOS.menuPlayerName:match("^(.-)%-(.+)$")

    -- 通过 GetEntry 匹配（服务器名不一致时也能命中已存条目）
    if NS.KOS.Guild.GetEntry(guildName) then
        NS.KOS.Guild.RemoveGuild(guildName, serverName)
        NS.PrintAddonMessage(
            "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t |cff8fdaff" .. L["移除"] .. "|r |cff666666:|r " .. 
            "|cff00ff00[" .. guildName .. "]|r"
        )
    else
        NS.KOS.Guild.AddGuild(guildName, serverName)
        NS.PrintAddonMessage(
            "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t |cff8fdaff" .. L["添加"] .. "|r |cff666666:|r " .. 
            "|cff00ff00[" .. guildName .. "]|r"
        )
    end
    
    IsPlayerTarget()
    if WorldPVP_KOS and WorldPVP_KOS:IsShown() then
        WorldPVP_KOS:RecalculateGuildList()
    end
end

--> Set Menu Text <--------------------------------------------------
function NS.KOS.Guild.SetMenuText(guildName)
    if not guildName or guildName == "" then
        return nil
    end

    return NS.KOS.Guild.GetEntry(guildName) and
        "|TInterface/Addons/WeizForever/Addons/KOS/Media/kos_icon_remove.tga:0|t |cff8fdaff" .. L["移除"] .. "|r |cff00ff00" .. L["KOS公会"] .. "|r" or
        "|TInterface/Addons/WeizForever/Addons/KOS/Media/kos_icon_add.tga:0|t |cff8fdaff" .. L["添加"] .. "|r |cff00ff00" .. L["KOS公会"] .. "|r"
end

--> Clear Stored List <----------------------------------------------
function NS.KOS.Guild.ClearStoredList()
    wipe(NS.KosGuildList)
end

--> Guild.GetEntry <--------------------------------------------------
-- 按公会名查询 KOS 公会条目，返回存储 key（未命中返回 nil）
-- 公会名本身不含服务器名，存储 key 为 "公会名-服名"；
-- 16001 服客户端携带的服名可能不一致，只比较公会名段（全服公会名唯一）
-- 公会名内不允许 "-"（手动添加时 %p 校验已拦截），按首个 "-" 拆分无歧义
function NS.KOS.Guild.GetEntry(guildName)
    if not guildName or guildName == "" then
        return nil
    end
    for k in pairs(NS.KosGuildList) do
        if (strmatch(k, "^(.-)%-") or k) == guildName then
            return k
        end
    end
    return nil
end

--> Enable <---------------------------------------------------------
function NS.KOS.Guild.Enable()
    IsPlayerTarget()
end

--> Disable <--------------------------------------------------------
function NS.KOS.Guild.Disable()
    IsPlayerTarget()
end

--> AddGuild <-------------------------------------------------------
function NS.KOS.Guild.AddGuild(guildName, serverName)
    if not guildName or guildName == "" then
        return
    end
    
    local key = serverName and serverName ~= "" and (guildName .. "-" .. serverName) or guildName
    
    NS.KosGuildList[key] = {
        name = guildName,
        server = serverName or "",
        addedTime = time()
    }
    
    NS.SortNearbyList()
    NS.RefreshCurrentList()
    
    if WorldPVP_KOS and WorldPVP_KOS.RefreshGuildList then
        WorldPVP_KOS:RecalculateGuildList()
        WorldPVP_KOS:RefreshGuildList()
    end
    
    if (NS.GetFullNameOfUnit("target") == NS.KOS.menuPlayerName) and NS.Options.Crosshair.Enabled then
        NS.Crosshair.Reset()
        NS.Crosshair.NewTarget()
    end
end

--> RemoveGuild <----------------------------------------------------
function NS.KOS.Guild.RemoveGuild(guildName, serverName)
    if not guildName or guildName == "" then
        return
    end

    -- 优先按公会名段匹配存储 key（服务器名不一致时也能删除），兜底按传入参数组合
    local key = NS.KOS.Guild.GetEntry(guildName)
        or (serverName and serverName ~= "" and (guildName .. "-" .. serverName) or guildName)

    NS.KosGuildList[key] = nil
    NS.SortNearbyList()
    NS.RefreshCurrentList()
    
    if (NS.GetFullNameOfUnit("target") == NS.KOS.menuPlayerName) and NS.Options.Crosshair.Enabled then
        NS.Crosshair.Reset()
        NS.Crosshair.NewTarget()
    end
end

--> AddGuildManual <-----------------------------------------------
function NS.KOS.Guild.AddGuildManual(guildName, serverName)
    if not guildName or guildName == "" then
        NS.PrintAddonMessage("|cffff0000" .. L["错误：公会名不能为空"] .. "|r")
        return
    end
    
    -- 检查是否包含空格或特殊符号
    if guildName:match("[%s%p%c]") then
        NS.PrintAddonMessage("|cffff0000" .. L["错误：公会名不能包含空格或特殊符号"] .. "|r")
        return
    end
    
    -- 检查是否以数字开头（只检查ASCII数字，不影响中文）
    local firstChar = guildName:sub(1, 1)
    if firstChar:match("^[0-9]$") then
        NS.PrintAddonMessage("|cffff0000" .. L["错误：公会名不能以数字开头"] .. "|r")
        return
    end
    
    -- 清理公会名和服务器名中的空格和特殊字符
    guildName = gsub(guildName, "^%s+", "")
    guildName = gsub(guildName, "%s+$", "")
    
    -- 格式化公会名：只对英文名字进行首字母大写，其他字母小写
    -- 检查是否为纯英文名字（只包含字母）
    if guildName:match("^[a-zA-Z]+$") then
        guildName = guildName:sub(1, 1):upper() .. guildName:sub(2):lower()
    end
    -- 中文名字和其他语言保持不变
    
    if serverName and serverName ~= "" then
        serverName = gsub(serverName, "^%s+", "")
        serverName = gsub(serverName, "%s+$", "")
        serverName = gsub(serverName, "[%s%-]", "")
    end
    
    -- 验证公会名是否有效
    if not guildName or guildName == "" then
        NS.PrintAddonMessage("|cffff0000" .. L["错误：公会名格式不正确"] .. "|r")
        return
    end
    
    -- 如果没有提供服务器名，使用当前服务器
    if not serverName or serverName == "" then
        serverName = NS.PlayerRealm
    end
    
    -- 组合成完整的公会名
    local key = serverName and serverName ~= "" and (guildName .. "-" .. serverName) or guildName
    
    -- 检查是否已经在KOS公会列表中（只按公会名段比较，服名不一致也能识别重复）
    if NS.KOS.Guild.GetEntry(guildName) then
        NS.PrintAddonMessage("|cffff0000" .. L["公会"] .. " |cffffd700[" .. guildName .. "]|cffbbbbbb-|r" .. serverName .. " " .. L["已经在KOS列表中"] .. "|r")
        return
    end
    
    -- 添加到KOS公会列表
    NS.KOS.Guild.AddGuild(guildName, serverName)
    
    -- 显示成功消息
    NS.PrintAddonMessage(
        "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t |cff8fdaff" .. L["添加"] .. "|r |cff666666:|r " ..
            "|cffffd700[" .. guildName .. "]|r" .. " |cffbbbbbb-|r " .. serverName
    )
    
    -- 如果KOS列表窗口打开，刷新显示
    if WorldPVP_KOS and WorldPVP_KOS:IsShown() then
        WorldPVP_KOS:RecalculateGuildList()
    end
end

--> IsGuildInKOSList <-----------------------------------------------
-- serverName 参数保留兼容旧调用点，匹配时忽略（只按公会名段比较）
function NS.KOS.Guild.IsGuildInKOSList(guildName, serverName)
    return NS.KOS.Guild.GetEntry(guildName) ~= nil
end

-- ===================================================================
--|> WIN/LOSE (胜负记录)
-- ===================================================================
NS.WinLose = {}

--: 🆙 Upvalues
local UnitGUID = UnitGUID
local UnitName = UnitName
local UnitLevel = UnitLevel
local GetGuildInfo = GetGuildInfo
local GetPlayerInfoByGUID = GetPlayerInfoByGUID
local strsplit = strsplit
local time = time

--: 缓存当前角色名（避免频繁调用）
local myCharName = nil

-- ⚠️ 使用中的宏：遇到非玩家击杀时的检查函数已经存在与KOS.lua中

--> IsPlayerOrMinion <-----------------------------------------------
-- 判断击杀来源是否是玩家本人、宠物或召唤物
-- 16001：污染执行下事件参数/GUID 可能是 secret string，任何比较都会报错，secret 时跳过
-- 污染执行下 UnitGUID 可能返回 secret string，与 guid 比较会抛错；
-- secret 或不匹配返回 false，跳过该 unit（前置声明，供 IsPlayerOrMinion/IsMyMinion 使用）
local SafeGUIDMatch
function SafeGUIDMatch(unit, guid)
    local ug = UnitGUID(unit)
    if not ug or issecretvalue and issecretvalue(ug) then
        return false
    end
    return ug == guid
end

local function IsPlayerOrMinion(sourceGUID, sourceName)
    if not sourceGUID or issecretvalue and issecretvalue(sourceGUID) then
        return false
    end
    -- 1. 玩家本人击杀
    if SafeGUIDMatch("player", sourceGUID) then
        return true
    end

    -- 2. 宠物击杀
    if SafeGUIDMatch("pet", sourceGUID) then
        return true
    end
    
    -- 3. 检查来源名称是否包含玩家的召唤物标记（如"张三的镜像"）
    local playerName = UnitName("player")
    if sourceName and playerName then
        local pattern = playerName .. "的"
        if sourceName:find(pattern, 1, true) then
            return true
        end
    end
    
    return false
end

--> IsMyMinion <-------------------------------------------------------
-- 判断来源是否是你的宠物或召唤物（用于排除自己相关）
local function IsMyMinion(sourceGUID, sourceName)
    -- 16001：secret string 清洗，同 IsPlayerOrMinion
    if not sourceGUID or issecretvalue and issecretvalue(sourceGUID) then
        return false
    end
    -- 宠物
    if SafeGUIDMatch("pet", sourceGUID) then
        return true
    end
    -- 召唤物（名称匹配）
    local playerName = UnitName("player")
    if sourceName and playerName then
        local pattern = playerName .. "的"
        if sourceName:find(pattern, 1, true) then
            return true
        end
    end
    return false
end

--> GetPlayerInfo <-----------------------------------------------------
-- 从GUID获取玩家信息，优先用API，从PlayerDB补充
local function GetPlayerInfo(guid, name)
    local className, classToken
    -- 从API获取职业
    if guid then
        _, classToken = GetPlayerInfoByGUID(guid)
    end
    -- 从PlayerDB补充
    if not classToken and name and NS.PlayerDB and NS.PlayerDB[name] then
        classToken = NS.PlayerDB[name].C
    end
    -- 从name获取服务器
    local playerName, realm = strsplit("-", name or "")
    return {
        name = name or "",
        server = realm or "",
        class = classToken or "UNKNOWN",
    }
end

--> GetPlayerLevelGuild <-----------------------------------------------
-- 获取等级和公会（需要目标在范围内）
-- 16001：UnitLevel 可能返回 secret number，下游有 level == 0 / level > 0 比较，
-- 先用 issecretvalue 清洗，secret 时按"未获取到"处理返回 0
local function SafeUnitLevel(unit)
    local level = UnitLevel(unit)
    if issecretvalue and issecretvalue(level) then
        return 0
    end
    return level or 0
end

-- SafeGUIDMatch 已在 IsPlayerOrMinion 前定义，此处不再重复

local function GetPlayerLevelGuild(guid)
    local level = 0
    local guild = ""
    -- 尝试通过UnitGUID匹配获取
    for i = 1, 40 do
        local unit = "raid" .. i
        if SafeGUIDMatch(unit, guid) then
            level = SafeUnitLevel(unit)
            guild = GetGuildInfo(unit) or ""
            break
        end
    end
    if level == 0 then
        for i = 1, 4 do
            local unit = "party" .. i
            if SafeGUIDMatch(unit, guid) then
                level = SafeUnitLevel(unit)
                guild = GetGuildInfo(unit) or ""
                break
            end
        end
    end
    if level == 0 then
        local unit = "target"
        if SafeGUIDMatch(unit, guid) then
            level = SafeUnitLevel(unit)
            guild = GetGuildInfo(unit) or ""
        end
    end
    if level == 0 then
        local unit = "mouseover"
        if SafeGUIDMatch(unit, guid) then
            level = SafeUnitLevel(unit)
            guild = GetGuildInfo(unit) or ""
        end
    end
    -- GetGuildInfo 在污染执行下也可能返回 secret string，下游拼接会抛错，按未获取处理
    if guild ~= "" and issecretvalue and issecretvalue(guild) then
        guild = ""
    end
    return level, guild
end

--> RecordKill <--------------------------------------------------------
-- 记录击杀：目标 wins++
function NS.WinLose.RecordKill(destGUID, destName, destFlags)
    if not destGUID or not destName then return end
    
    -- 缓存当前角色名
    if not myCharName then
        myCharName = UnitName("player")
    end
    
    -- 获取/创建数据
    local data = NS.WinLoseData[destGUID]
    if not data then
        data = { N = "", R = "", L = 0, C = "UNKNOWN", G = "", AW = 0, AL = 0 }
        NS.WinLoseData[destGUID] = data
    end
    
    -- 更新信息：优先从现场获取，从PlayerDB补充
    local info = GetPlayerInfo(destGUID, destName)
    data.N = info.name
    data.R = info.server
    if info.class ~= "UNKNOWN" then
        data.C = info.class
    end
    
    -- 获取等级和公会（可能在范围内）
    local level, guild = GetPlayerLevelGuild(destGUID)
    if level > 0 then data.L = level end
    if guild ~= "" then data.G = guild end
    
    -- 当前角色记录
    local charData = data[myCharName]
    if not charData then
        charData = { W = 0, L = 0 }
        data[myCharName] = charData
    end
    charData.W = charData.W + 1
    data.AW = (data.AW or 0) + 1
end

--> RecordDeath <-------------------------------------------------------
-- 记录死亡：来源 loses++
function NS.WinLose.RecordDeath(sourceGUID, sourceName)
    if not sourceGUID or not sourceName then return end
    if sourceName == "" then return end
    
    -- 排除自己（16001：UnitGUID("player") 可能是 secret string，不能直接比较）
    if SafeGUIDMatch("player", sourceGUID) then return end
    -- 排除自己的宠物和召唤物
    if IsMyMinion(sourceGUID, sourceName) then return end
    
    -- 缓存当前角色名
    if not myCharName then
        myCharName = UnitName("player")
    end
    
    -- 获取/创建数据
    local data = NS.WinLoseData[sourceGUID]
    if not data then
        data = { N = "", R = "", L = 0, C = "UNKNOWN", G = "", AW = 0, AL = 0 }
        NS.WinLoseData[sourceGUID] = data
    end
    
    -- 更新信息：优先从现场获取，从PlayerDB补充
    local info = GetPlayerInfo(sourceGUID, sourceName)
    data.N = info.name
    data.R = info.server
    if info.class ~= "UNKNOWN" then
        data.C = info.class
    end
    
    -- 获取等级和公会（可能在范围内）
    local level, guild = GetPlayerLevelGuild(sourceGUID)
    if level > 0 then data.L = level end
    if guild ~= "" then data.G = guild end
    
    -- 当前角色记录
    local charData = data[myCharName]
    if not charData then
        charData = { W = 0, L = 0 }
        data[myCharName] = charData
    end
    charData.L = charData.L + 1
    data.AL = (data.AL or 0) + 1
end

--> OnPartyKill <-------------------------------------------------------
-- 胜数记录：系统事件 PARTY_KILL（独立系统事件，非 CLEU 子事件，
-- 16001 上战斗日志对插件封锁时它依然触发），参数直接给出攻击者/目标 GUID
function NS.WinLose.OnPartyKill(event, attackerGUID, targetGUID)
    -- 检查主开关
    if not NS.Options.KOS.WinLoseEnabled then return end

    if not attackerGUID or not targetGUID then return end

    -- 16001：secret string 清洗，污染执行下事件参数为 secret，无法安全比较/拼接，静默跳过
    if issecretvalue and (issecretvalue(attackerGUID) or issecretvalue(targetGUID)) then return end

    -- 攻击者必须是我本人、宠物或召唤物（召唤物无 GUID 只能跳过）
    if not IsPlayerOrMinion(attackerGUID, nil) then return end

    -- 目标必须是玩家（GUID 前缀 Player-）
    if type(targetGUID) ~= "string" or not targetGUID:find("^Player%-") then return end

    -- GUID → 玩家名（GetPlayerInfoByGUID 第6/7个返回值为名字/服务器）
    local _, _, _, _, _, name, realm = GetPlayerInfoByGUID(targetGUID)
    if not name or name == "" then return end
    if realm and realm ~= "" then
        name = name .. "-" .. realm
    end

    NS.WinLose.RecordKill(targetGUID, name)
end

--> OnPlayerDead <------------------------------------------------------
-- 负数记录：玩家死亡后从死亡回放取致命一击（首条事件即击杀来源），
-- 仅当来源为玩家（GUID 前缀 Player-）时记录；NPC/摔死等一律不计
function NS.WinLose.OnPlayerDead(event)
    -- 检查主开关
    if not NS.Options.KOS.WinLoseEnabled then return end

    if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then return end

    local ok, events = pcall(C_DeathRecap.GetRecapEvents)
    -- 回放可能延迟填充，为空时延迟重试一次（0.5s 后回放已稳定）
    if not ok or type(events) ~= "table" or #events == 0 then
        C_Timer.After(0.5, function()
            if NS.Options.KOS.WinLoseEnabled then
                NS.WinLose.ResolveDeathRecap()
            end
        end)
        return
    end

    NS.WinLose.ResolveDeathRecap(events)
end

--> ResolveDeathRecap <-------------------------------------------------
-- 从回放事件表解析击杀者并记负
function NS.WinLose.ResolveDeathRecap(events)
    if not events then
        local ok, result = pcall(C_DeathRecap.GetRecapEvents)
        if not ok or type(result) ~= "table" then return end
        events = result
    end

    local first = events[1]
    if type(first) ~= "table" then return end

    -- 致命一击来源必须是玩家
    -- 16001：secret string 清洗，污染执行下回放字段可能为 secret，静默跳过
    local guid = first.sourceGUID
    if not guid or issecretvalue and issecretvalue(guid) then return end
    if type(guid) ~= "string" or not guid:find("^Player%-") then return end

    -- 名字：优先 GUID 反查（可带服务器名），回放里的 sourceName 作兜底
    local name
    local _, _, _, _, _, pname, realm = GetPlayerInfoByGUID(guid)
    if pname and pname ~= "" then
        name = (realm and realm ~= "") and (pname .. "-" .. realm) or pname
    else
        name = first.sourceName
    end
    if not name or name == "" then return end

    NS.WinLose.RecordDeath(guid, name)
end

--> ShowTooltip <-------------------------------------------------------
-- 在鼠标提示中显示胜负数据（仅对敌对玩家显示）
function NS.WinLose.ShowTooltip(tooltip, unit)
    if not unit then return end
    
    -- 只对敌对玩家显示
    if not UnitIsEnemy("player", unit) then return end
    
    local guid = UnitGUID(unit)
    -- 16001：secret string 清洗，secret 时跳过显示（索引 WinLoseData 会报错）
    if not guid or issecretvalue and issecretvalue(guid) then return end
    
    local data = NS.WinLoseData[guid]
    
    local w, l
    if not data then
        -- 无记录显示 0:0
        w, l = 0, 0
    elseif NS.Options.KOS.WinLoseAccountWide then
        -- 全账号模式
        w = data.AW or 0
        l = data.AL or 0
    else
        -- 当前角色模式
        if not myCharName then
            myCharName = UnitName("player")
        end
        local charData = data[myCharName]
        w = charData and charData.W or 0
        l = charData and charData.L or 0
    end
    
    -- 胜绿色，负红色，固定显示
    local displayText = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:14:14:0:-2|t WorldPVP |cff4cff4c" .. L["胜"] .. " " .. w .. "|r  |cffff4c4c" .. L["负"] .. " " .. l .. "|r"
    tooltip:AddLine(displayText)
    tooltip:Show()
end

--> Enable <----------------------------------------------------------
function NS.WinLose.Enable()
    -- 注册系统事件：PARTY_KILL（击杀）+ PLAYER_DEAD（死亡，经死亡回放解析）
    WorldPVP:RegisterEvent("PARTY_KILL", NS.WinLose.OnPartyKill)
    WorldPVP:RegisterEvent("PLAYER_DEAD", NS.WinLose.OnPlayerDead)
end

--> Disable <---------------------------------------------------------
function NS.WinLose.Disable()
    WorldPVP:UnregisterEvent("PARTY_KILL", NS.WinLose.OnPartyKill)
    WorldPVP:UnregisterEvent("PLAYER_DEAD", NS.WinLose.OnPlayerDead)
end
