---------------------------------------------------------------------------------------------------
--|> KOSList
-- 📌 KOS Player List UI Display - 学习Spy的KOS玩家列表
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: LOCALIZATION :------------------------
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--: NAMESPACE :------------------------
if not NS.KOS then NS.KOS = {} end

--: CLASS LOCALIZATION :------------------------
-- 使用游戏内置的职业名称本地化
local CLASS_LOCALIZATION = {
    ["WARRIOR"] = LOCALIZED_CLASS_NAMES_MALE["WARRIOR"] or "WARRIOR",
    ["PALADIN"] = LOCALIZED_CLASS_NAMES_MALE["PALADIN"] or "PALADIN",
    ["HUNTER"] = LOCALIZED_CLASS_NAMES_MALE["HUNTER"] or "HUNTER",
    ["ROGUE"] = LOCALIZED_CLASS_NAMES_MALE["ROGUE"] or "ROGUE",
    ["PRIEST"] = LOCALIZED_CLASS_NAMES_MALE["PRIEST"] or "PRIEST",
    ["SHAMAN"] = LOCALIZED_CLASS_NAMES_MALE["SHAMAN"] or "SHAMAN",
    ["MAGE"] = LOCALIZED_CLASS_NAMES_MALE["MAGE"] or "MAGE",
    ["WARLOCK"] = LOCALIZED_CLASS_NAMES_MALE["WARLOCK"] or "WARLOCK",
    ["DRUID"] = LOCALIZED_CLASS_NAMES_MALE["DRUID"] or "DRUID",
    ["DEATHKNIGHT"] = LOCALIZED_CLASS_NAMES_MALE["DEATHKNIGHT"] or "DEATHKNIGHT",
    ["MONK"] = LOCALIZED_CLASS_NAMES_MALE["MONK"] or "MONK",
    ["DEMONHUNTER"] = LOCALIZED_CLASS_NAMES_MALE["DEMONHUNTER"] or "DEMONHUNTER",
    ["EVOKER"] = LOCALIZED_CLASS_NAMES_MALE["EVOKER"] or "EVOKER"
}

-- 获取本地化职业名称
local function GetLocalizedClassName(className)
    return CLASS_LOCALIZATION[className] or className
end

--: GUI :------------------------
local GUI = {}
local units = {
    recent = {},
    display = {},
}

local guildUnits = {
    recent = {},
    display = {},
}

local winLoseUnits = {
    recent = {},
    display = {},
}

local PAGE_SIZE = 25
local COLOR_NORMAL = {1, 1, 1}
local COLOR_KOS = {1, 0, 0}

GUI.ListFrameLines = {}
GUI.ListFrameFields = {}

GUI.GuildListFrameLines = {}
GUI.GuildListFrameFields = {}

GUI.WinLoseListFrameLines = {}
GUI.WinLoseListFrameFields = {}

GUI.showCurrentRealmOnlyPlayer = true
GUI.showCurrentRealmOnlyGuild = true

local SORT = {
    ["WorldPVP_KOSNameSort"] = "name",
    ["WorldPVP_KOSServerSort"] = "reason",
    ["WorldPVP_KOSLevelSort"] = "level",
    ["WorldPVP_KOSClassSort"] = "class",
    ["WorldPVP_KOSGuildSort"] = "guild",
    ["WorldPVP_KOSAddedTimeSort"] = "addedTime",
    ["WorldPVP_KOSGuildNameSort"] = "name",
    ["WorldPVP_KOSGuildAddedTimeSort"] = "addedTime",
}

local GUILD_SORT = {
    ["WorldPVP_KOSGuildNameSort"] = "name",
    ["WorldPVP_KOSGuildServerSort"] = "reason",
    ["WorldPVP_KOSGuildAddedTimeSort"] = "addedTime",
}

local WINLOSE_SORT = {
    ["WorldPVP_KOSWLNameSort"] = "name",
    ["WorldPVP_KOSWLServerSort"] = "server",
    ["WorldPVP_KOSWLLevelSort"] = "level",
    ["WorldPVP_KOSWLClassSort"] = "class",
    ["WorldPVP_KOSWLGuildSort"] = "guild",
    ["WorldPVP_KOSWLWinSort"] = "wins",
    ["WorldPVP_KOSWLLossSort"] = "losses",
}

-- 模块定义（必须提前定义，确保全局可用）
WorldPVP_KOS = {}

-- WeizForever: tabs added by other addons through WorldPVP_KOS:RegisterTab
local extraTabs = {}

--> ShowKOSPlayerList <---------------------------------------------------
function NS.KOS.ShowKOSPlayerList()
    if not GUI.initialized then
        InitializeGUI()
        InitializeGuildGUI()
        InitializeWinLoseGUI()
        GUI.initialized = true
    end
    
    if not NS.KosList then
        return
    end
    
    if next(NS.KosList) == nil then
        --NS.PrintAddonMessage("|cff8fdaff" .. L["KOS玩家列表为空"] .. "|r")
    end
    
    if WorldPVP_KOS then
        WorldPVP_KOS:Show()
    else
        NS.PrintAddonMessage("|cffff0000" .. L["KOS列表模块未初始化"] .. "|r")
    end
end

function InitializeGuildGUI()
    local listFrame = "WorldPVP_KOSGuildListFrameListFrame"
    
    GUI.GuildListFrameLines = {}
    setmetatable(GUI.GuildListFrameLines, {
        __index = function(t, k)
            local b = _G[listFrame.."Line"..k]
            if b then
                rawset(t, k, b)
                return b
            end
        end,
    })
    
    GUI.GuildListFrameFields = {}
    
    for line = 1, PAGE_SIZE do
        GUI.GuildListFrameFields[line] = {}
        setmetatable(GUI.GuildListFrameFields[line], {
            __index = function(t, k)
                local f = _G[listFrame.."Line"..line..k]
                if f then
                    rawset(t, k, f)
                    return f
                end
            end,
        })
    end
end

function InitializeWinLoseGUI()
    local listFrame = "WorldPVP_KOSWinLoseListFrameListFrame"
    
    GUI.WinLoseListFrameLines = {}
    setmetatable(GUI.WinLoseListFrameLines, {
        __index = function(t, k)
            local b = _G[listFrame.."Line"..k]
            if b then
                rawset(t, k, b)
                return b
            end
        end,
    })
    
    GUI.WinLoseListFrameFields = {}
    
    for line = 1, PAGE_SIZE do
        GUI.WinLoseListFrameFields[line] = {}
        setmetatable(GUI.WinLoseListFrameFields[line], {
            __index = function(t, k)
                local f = _G[listFrame.."Line"..line..k]
                if f then
                    rawset(t, k, f)
                    return f
                end
            end,
        })
    end
end

-- 创建动态行和字段
function InitializeGUI()
    -- 查找列表框架名称
    local listFrame = "WorldPVP_KOSPlayerListFrameListFrame"
    
    -- 初始化行数组
    GUI.ListFrameLines = {}
    setmetatable(GUI.ListFrameLines, {
        __index = function(t, k)
            local b = _G[listFrame.."Line"..k]
            if b then
                rawset(t, k, b)
                return b
            end
        end,
    })
    
    -- 初始化字段数组
    GUI.ListFrameFields = {}
    
    for line = 1, PAGE_SIZE do
        GUI.ListFrameFields[line] = {}
        setmetatable(GUI.ListFrameFields[line], {
            __index = function(t, k)
                local f = _G[listFrame.."Line"..line..k]
                if f then
                    rawset(t, k, f)
                    return f
                end
            end,
        })
    end
end

function WorldPVP_KOS:OnInitialize()
    self.sortBy = "addedTime"
    self.sortAscending = false
    
    self.guildSortBy = "addedTime"
    self.guildSortAscending = false
    
    self.winLoseSortBy = "name"
    self.winLoseSortAscending = true
    
    self.selectedTab = 1
    self.initialized = false
    
    GUI.showCurrentRealmOnlyPlayer = NS.Options.KOS.ShowCurrentRealmOnlyPlayer or false
    GUI.showCurrentRealmOnlyGuild = NS.Options.KOS.ShowCurrentRealmOnlyGuild or false
end

function WorldPVP_KOS:OnShow()
    -- 首次显示时初始化
    if not self.initialized then
        self.initialized = true
        
        -- 本地化文本
        WorldPVP_KOSFrameTitle:SetText(L["KOS列表"])
        WorldPVP_KOSFrameTab1:SetText(L["KOS玩家"])
        WorldPVP_KOSFrameTab2:SetText(L["KOS公会"])
        WorldPVP_KOSFrameTab3:SetText(L["KOS胜负"])
        
        -- 本地化排序按钮文本
        WorldPVP_KOSNameSort:SetText(L["姓名"])
        WorldPVP_KOSServerSort:SetText("Reason")
        WorldPVP_KOSLevelSort:SetText(L["等级"])
        WorldPVP_KOSClassSort:SetText(L["职业"])
        WorldPVP_KOSGuildSort:SetText(L["公会"])
        WorldPVP_KOSAddedTimeSort:SetText(L["添加时间"])
        WorldPVP_KOSGuildNameSort:SetText(L["公会"])
        WorldPVP_KOSGuildServerSort:SetText("Reason")
        WorldPVP_KOSGuildAddedTimeSort:SetText(L["添加时间"])
        WorldPVP_KOSWLNameSort:SetText(L["姓名"])
        WorldPVP_KOSWLServerSort:SetText("")
        WorldPVP_KOSWLLevelSort:SetText(L["等级"])
        WorldPVP_KOSWLClassSort:SetText(L["职业"])
        WorldPVP_KOSWLGuildSort:SetText(L["公会"])
        WorldPVP_KOSWLWinSort:SetText(L["胜"])
        WorldPVP_KOSWLLossSort:SetText(L["负"])
        
        -- 本地化筛选文本
        WorldPVP_KOSFrameTab1ContentFilterText:SetText(L["筛选"] .. ":")
        WorldPVP_KOSFrameTab2ContentFilterText:SetText(L["筛选"] .. ":")
        WorldPVP_KOSFrameTab3ContentFilterText:SetText(L["筛选"] .. ":")
        
        -- 本地化清空和刷新按钮文本
        WorldPVP_KOSFrameTab1ContentAddButton:SetText(L["添加"])
        WorldPVP_KOSFrameTab1ContentClearButton:SetText(L["清空"])
        WorldPVP_KOSFrameTab1ContentRefreshButton:SetText(L["刷新"])
        WorldPVP_KOSFrameTab2ContentAddButton:SetText(L["添加"])
        WorldPVP_KOSFrameTab2ContentClearButton:SetText(L["清空"])
        WorldPVP_KOSFrameTab2ContentRefreshButton:SetText(L["刷新"])
        WorldPVP_KOSFrameTab3ContentRefreshButton:SetText(L["刷新"])
        
        -- 本地化添加KOS玩家对话框文本
        WorldPVP_AddKOSPlayerDialogTitle:SetText(L["添加KOS玩家"])
        WorldPVP_AddKOSPlayerDialogNameLabel:SetText(L["玩家名字"])
        WorldPVP_AddKOSPlayerDialogServerLabel:SetText(L["服务器（留空=当前服务器）"])
        WorldPVP_AddKOSPlayerDialogOkayButton:SetText(L["确定"])
        WorldPVP_AddKOSPlayerDialogCancelButton:SetText(L["取消"])
        
        -- 本地化添加KOS公会对话框文本
        WorldPVP_AddKOSGuildDialogTitle:SetText(L["添加KOS公会"])
        WorldPVP_AddKOSGuildDialogNameLabel:SetText(L["公会名称"])
        WorldPVP_AddKOSGuildDialogServerLabel:SetText(L["服务器（留空=当前服务器）"])
        WorldPVP_AddKOSGuildDialogOkayButton:SetText(L["确定"])
        WorldPVP_AddKOSGuildDialogCancelButton:SetText(L["取消"])
        
        -- 动态创建"只显示本服务器"复选框文本标签
        local tab1CheckButton = WorldPVP_KOSFrameTab1ContentShowCurrentRealmOnlyPlayer
        local tab1ClearButton = WorldPVP_KOSFrameTab1ContentClearButton
        if tab1CheckButton and tab1ClearButton then
            local tab1Text = tab1CheckButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            tab1Text:SetPoint("LEFT", tab1CheckButton, "RIGHT", 0, 0)
            tab1Text:SetPoint("RIGHT", tab1ClearButton, "LEFT", 0, 0)
            tab1Text:SetJustifyH("LEFT")
            tab1Text:SetTextColor(1, 1, 1)
            tab1Text:SetText(L["只显示本服务器"])
            tab1CheckButton.text = tab1Text
        end
        
        local tab2CheckButton = WorldPVP_KOSFrameTab2ContentShowCurrentRealmOnlyGuild
        local tab2ClearButton = WorldPVP_KOSFrameTab2ContentClearButton
        if tab2CheckButton and tab2ClearButton then
            local tab2Text = tab2CheckButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            tab2Text:SetPoint("LEFT", tab2CheckButton, "RIGHT", 0, 0)
            tab2Text:SetPoint("RIGHT", tab2ClearButton, "LEFT", 0, 0)
            tab2Text:SetJustifyH("LEFT")
            tab2Text:SetTextColor(1, 1, 1)
            tab2Text:SetText(L["只显示本服务器"])
            tab2CheckButton.text = tab2Text
        end
        
        local tab3CheckButton = WorldPVP_KOSFrameTab3ContentShowCurrentRealmOnlyPlayer
        if tab3CheckButton then
            local tab3Text = tab3CheckButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            tab3Text:SetPoint("LEFT", tab3CheckButton, "RIGHT", 0, 0)
            tab3Text:SetJustifyH("LEFT")
            tab3Text:SetTextColor(1, 1, 1)
            tab3Text:SetText(L["只显示本服务器"])
            tab3CheckButton.text = tab3Text
        end
        
        -- WeizForever: realm filtering is meaningless on Forever, so hide the checkboxes
        GUI.showCurrentRealmOnlyPlayer = false
        GUI.showCurrentRealmOnlyGuild = false
        WorldPVP_KOSFrameTab1ContentShowCurrentRealmOnlyPlayer:Hide()
        WorldPVP_KOSFrameTab2ContentShowCurrentRealmOnlyGuild:Hide()
        WorldPVP_KOSFrameTab3ContentShowCurrentRealmOnlyPlayer:Hide()

        -- 初始化复选框状态
        WorldPVP_KOSFrameTab1ContentShowCurrentRealmOnlyPlayer:SetChecked(GUI.showCurrentRealmOnlyPlayer)
        WorldPVP_KOSFrameTab2ContentShowCurrentRealmOnlyGuild:SetChecked(GUI.showCurrentRealmOnlyGuild)
        WorldPVP_KOSFrameTab3ContentShowCurrentRealmOnlyPlayer:SetChecked(GUI.showCurrentRealmOnlyPlayer)
        
        -- 初始化标签页
        self:UpdateTabButtons()
    end
    
    -- 每次显示时刷新数据
    if self.selectedTab == 1 then
        self:Recalculate()
    elseif self.selectedTab == 2 then
        self:RecalculateGuildList()
    elseif self.selectedTab == 3 then
        self:RecalculateWinLoseList()
    elseif extraTabs[self.selectedTab - 3] and extraTabs[self.selectedTab - 3].onShow then
        extraTabs[self.selectedTab - 3].onShow(extraTabs[self.selectedTab - 3].content)
    end
    
    PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
end

function WorldPVP_KOS:OnDisable()
    self:Hide()
end

function WorldPVP_KOS:Show()
    local success, err = pcall(function()
        _G["WorldPVP_KOSFrameTab1ContentFilterBox"]:SetText("")
        _G["WorldPVP_KOSFrameTab2ContentFilterBox"]:SetText("")
        _G["WorldPVP_KOSFrameTab3ContentFilterBox"]:SetText("")
        WorldPVP_KOSFrame:Show()
    end)
    
    if not success then
        NS.PrintAddonMessage("|cffff0000" .. L["显示KOS列表时发生错误"] .. ":" .. tostring(err) .. "|r")
    end
end

function WorldPVP_KOS:Hide()
    -- 设置手动关闭标志
    WorldPVP_KOSFrame.manualClose = true
    WorldPVP_KOSFrame:Hide()
    self:Cleanup()
end

function WorldPVP_KOS:Toggle()
    if WorldPVP_KOSFrame:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

function WorldPVP_KOS:IsShown()
    return WorldPVP_KOSFrame:IsShown()
end

function WorldPVP_KOS:SetSortColumn(name)
    name = SORT[name]
    if name then
        if self.sortBy == name then
            self.sortAscending = not self.sortAscending
        else
            self.sortBy = name
            self.sortAscending = true
        end
        self:Recalculate()
    end
end

function WorldPVP_KOS:SetGuildSortColumn(name)
    name = GUILD_SORT[name]
    if name then
        if self.guildSortBy == name then
            self.guildSortAscending = not self.guildSortAscending
        else
            self.guildSortBy = name
            self.guildSortAscending = true
        end
        self:RecalculateGuildList()
    end
end

function WorldPVP_KOS:SetWinLoseSortColumn(name)
    name = WINLOSE_SORT[name]
    if name then
        if self.winLoseSortBy == name then
            self.winLoseSortAscending = not self.winLoseSortAscending
        else
            self.winLoseSortBy = name
            self.winLoseSortAscending = true
        end
        self:RecalculateWinLoseList()
    end
end

function WorldPVP_KOS:Recalculate()
    if not self:IsShown() then
        return
    end
    
    -- 清空显示数据
    for i in ipairs(units.recent) do units.recent[i] = nil end
    
    -- 从KOS列表收集数据
    local playerList = {}
    for playerName, _ in pairs(NS.KosList) do
        local playerData = NS.PlayerDB[playerName]
        local name, server = playerName:match("^(.-)%-(.+)$")
        local kosInfo = NS.KosInfo[playerName] or {}
        local unit = {
            name = playerName,
            server = server or "",
            level = kosInfo.L or playerData and playerData.L or "?",
            class = kosInfo.C or playerData and playerData.C or "?",
            guild = kosInfo.G or playerData and playerData.G or "",
            addedTime = kosInfo.addedTime or playerData and playerData.addedTime or 0,
            reason = kosInfo.reason or "",
        }
        table.insert(playerList, unit)
    end
    
    -- 根据排序字段排序
    table.sort(playerList, function(a, b)
        local aVal = a[self.sortBy]
        local bVal = b[self.sortBy]
        
        -- 如果按名字排序，提取玩家名字部分（不包括服务器）
        if self.sortBy == "name" then
            aVal = a.name:match("^(.-)%-") or a.name
            bVal = b.name:match("^(.-)%-") or b.name
        end
        
        if self.sortAscending then
            -- 升序排序
            if type(aVal) == "number" and type(bVal) == "number" then
                return aVal < bVal
            else
                return tostring(aVal) < tostring(bVal)
            end
        else
            -- 降序排序
            if type(aVal) == "number" and type(bVal) == "number" then
                return aVal > bVal
            else
                return tostring(aVal) > tostring(bVal)
            end
        end
    end)
    
    -- 填充recent数据
    for i, unit in ipairs(playerList) do
        units.recent[i] = unit
    end
    
    self:Filter()
end

function WorldPVP_KOS:Filter()
    if not self:IsShown() then
        return
    end
    
    local filterText = _G["WorldPVP_KOSFrameTab1ContentFilterBox"]:GetText() or ""
    
    -- 清空显示数据
    for i in ipairs(units.display) do units.display[i] = nil end
    
    -- 过滤数据
    local i = 1
    for _, unit in ipairs(units.recent) do
        local localizedClass = CLASS_LOCALIZATION[unit.class] or unit.class
        local formattedTime = unit.addedTime and date("%Y-%m-%d %H:%M:%S", unit.addedTime) or ""
        
        local matchesFilter = filterText == "" or 
           (unit.name and unit.name:lower():find(filterText:lower())) or
           (unit.reason and unit.reason:lower():find(filterText:lower())) or
           (unit.guild and unit.guild:lower():find(filterText:lower())) or
           (unit.level and tostring(unit.level):find(filterText)) or
           (localizedClass and localizedClass:lower():find(filterText:lower())) or
           (unit.class and unit.class:lower():find(filterText:lower())) or
           (formattedTime and formattedTime:find(filterText))
        
        local matchesRealm = not GUI.showCurrentRealmOnlyPlayer or 
           (unit.server == NS.PlayerRealm)
        
        if matchesFilter and matchesRealm then
            units.display[i] = unit
            i = i + 1
        end
    end
    
    self:Refresh()
end

function WorldPVP_KOS:Refresh()
    if self.refreshing then
        return
    end
    self.refreshing = true
    
    -- 只在Tab1显示时更新玩家数量
    if self.selectedTab == 1 then
        -- 更新标题显示玩家数量
        local count = #units.display
        WorldPVP_KOSFrameTitle:SetText(L["KOS列表"])
        WorldPVP_KOSFrameTab1ContentPlayerCount:SetText(count .. L["名玩家"])
    end
    
    -- 更新滚动条（修正框架名称）
    local Scroll = WorldPVP_KOSFrameTab1ContentScrollFrame
    
    if not Scroll then
        self.refreshing = false
        return
    end
    
    FauxScrollFrame_Update(Scroll, #units.display, PAGE_SIZE, 25)
    local offset = FauxScrollFrame_GetOffset(Scroll) or 0
    
    -- 更新每一行显示
    for row = 1, PAGE_SIZE do
        local line = GUI.ListFrameLines[row]
        
        if not line then break end
        
        local i = row + offset
        
        if i <= #units.display then
            local unit = units.display[i]
            line.unit = unit
            
            -- 设置颜色
            local r, g, b = unpack(COLOR_NORMAL)
            
            -- 玩家名称
            local name = GUI.ListFrameFields[row]["Name"]
            if name then
                name:SetText(unit.name:match("^(.-)%-") or unit.name)
                name:SetTextColor(r, g, b)
            end
            
            -- 服务器
            local server = GUI.ListFrameFields[row]["Server"]
            if server then
                server:SetText(unit.reason or "")
                server:SetTextColor(1, 0.82, 0)
            end
            
            -- 等级
            local level = GUI.ListFrameFields[row]["Level"]
            if level then
                level:SetText(unit.level)
                level:SetTextColor(r, g, b)
            end
            
            -- 职业
            local class = GUI.ListFrameFields[row]["Class"]
            if class then
                local className = unit.class
                if className and className ~= "?" then
                    -- 使用本地化职业名称
                    className = GetLocalizedClassName(className)
                elseif NS.CLASS_COLORS and NS.CLASS_COLORS[unit.class] then
                    className = NS.CLASS_COLORS[unit.class]
                end
                class:SetText(className or "?")
                class:SetTextColor(r, g, b)
            end
            
            -- 公会
            local guild = GUI.ListFrameFields[row]["Guild"]
            if guild then
                guild:SetText(unit.guild or L["无"])
                guild:SetTextColor(r, g, b)
            end
            
            -- 添加时间
            local addedTime = GUI.ListFrameFields[row]["AddedTime"]
            if addedTime then
                if unit.addedTime and unit.addedTime > 0 then
                    addedTime:SetText(date("%Y-%m-%d %H:%M:%S", unit.addedTime))
                else
                    addedTime:SetText(L["未知"])
                end
                addedTime:SetTextColor(r, g, b)
            end
            
            line:Show()
        else
            line:Hide()
        end
    end
    
    self.refreshing = false
end

--> ShowTooltip <---------------------------------------------------
function WorldPVP_KOS:ShowTooltip(frame, show)
    if show then
        local unit = frame.unit
        if not unit then return end
        
        GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
        GameTooltip:SetText(unit.name:match("^(.-)%-") or unit.name, 1, 1, 1)
        GameTooltip:AddLine(L["等级: "] .. unit.level, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        local localizedClass = CLASS_LOCALIZATION[unit.class] or unit.class
        GameTooltip:AddLine(L["职业: "] .. localizedClass, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        if unit.guild and unit.guild ~= "" then
            GameTooltip:AddLine(L["公会: "] .. unit.guild, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        end
        if unit.reason and unit.reason ~= "" then
            GameTooltip:AddLine("Reason: " .. unit.reason, 1, 1, 1, true)
        end
        if unit.addedTime and unit.addedTime > 0 then
            GameTooltip:AddLine(L["添加时间: "] .. date("%Y-%m-%d %H:%M:%S", unit.addedTime), NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        end
        GameTooltip:Show()
    else
        GameTooltip:Hide()
    end
end

--> ShowKOSDropDown <---------------------------------------------------
function WorldPVP_KOS:ShowKOSDropDown(frame, button)
    if button ~= "RightButton" then
        return
    end
    
    local unit = frame.unit
    if not unit then return end
    
    GameTooltip:Hide()
    
    local playerName = unit.name
    local guildName = unit.guild
    local serverName = unit.server or ""
    
    -- 确保下拉菜单已创建
    if not WorldPVP_KOSDropDownMenu then
        -- 使用自定义的下拉菜单框架，而不是标准的 UIDropDownMenuTemplate
        WorldPVP_KOSDropDownMenu = CreateFrame("Frame", "WorldPVP_KOSDropDownMenu", UIParent)
        WorldPVP_KOSDropDownMenu:Hide()
    end
    
    -- 初始化下拉菜单
    local function InitializeDropDown()
        local info = UIDropDownMenu_CreateInfo()
        
        -- 标题行
        info.text = playerName
        info.isTitle = true
        info.notCheckable = true
        UIDropDownMenu_AddButton(info)
        
        -- 空行
        info.text = ""
        info.isTitle = true
        info.notCheckable = true
        UIDropDownMenu_AddButton(info)
        
        -- WeizForever: set or edit the KOS reason
        info.text = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t " .. NS.KOS.ReasonMenuText(playerName)
        info.isTitle = false
        info.disabled = false
        info.notCheckable = true
        info.func = function()
            NS.KOS.PromptReason("player", playerName)
        end
        UIDropDownMenu_AddButton(info)

        -- 从KOS玩家列表移除
        info.text = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t |cff8fdaff" .. L["移除"] .. "|r |cffff0037" .. L["KOS玩家"] .. "|r"
        info.isTitle = false
        info.disabled = false
        info.notCheckable = true
        info.func = function()
            NS.KOS.RemovePlayer(playerName)
            WorldPVP_KOS:Recalculate()
            local printedName, printedRealm = playerName:match("^(.-)%-(.+)$")
            if not printedName then
                printedName = playerName
                printedRealm = ""
            end
            if NS.PlayerDB[playerName] then
                printedName = WrapTextInColorCode(printedName, select(4, GetClassColor(NS.PlayerDB[playerName].C)))
            end
            NS.PrintAddonMessage(
                "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t |cff8fdaff" .. L["移除"] .. "|r |cff666666:|r " ..
                    printedName .. " |cffbbbbbb-|r " .. printedRealm
            )
        end
        UIDropDownMenu_AddButton(info)
        
        -- 添加KOS公会（仅当玩家有公会时）
        if guildName and guildName ~= "" then
            info.text = "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t |cff8fdaff" .. L["添加"] .. "|r |cff00ff00" .. L["KOS公会"] .. "|r"
            info.isTitle = false
            info.disabled = false
            info.notCheckable = true
            info.func = function()
                NS.KOS.Guild.AddGuild(guildName, serverName)
                NS.PrintAddonMessage(
                    "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t |cff8fdaff" .. L["添加"] .. "|r |cff666666:|r " .. 
                    "|cff00ff00[" .. guildName .. "]|r"
                )
            end
            UIDropDownMenu_AddButton(info)
        end
    end
    
    -- 显示菜单
    UIDropDownMenu_Initialize(WorldPVP_KOSDropDownMenu, InitializeDropDown)
    
    -- 在鼠标点击位置显示菜单
    ToggleDropDownMenu(1, nil, WorldPVP_KOSDropDownMenu, "cursor", 0, 0)
end

function WorldPVP_KOS:Cleanup()
    for _, lines in pairs(GUI.ListFrameLines) do
        if lines and lines.unit then
            lines.unit = nil
        end
    end
    
    for _, lines in pairs(GUI.GuildListFrameLines) do
        if lines and lines.unit then
            lines.unit = nil
        end
    end
    
    for _, lines in pairs(GUI.WinLoseListFrameLines) do
        if lines and lines.unit then
            lines.unit = nil
        end
    end
    
    for i in ipairs(units.recent) do units.recent[i] = nil end
    for i in ipairs(units.display) do units.display[i] = nil end
    for i in ipairs(guildUnits.recent) do guildUnits.recent[i] = nil end
    for i in ipairs(guildUnits.display) do guildUnits.display[i] = nil end
    for i in ipairs(winLoseUnits.recent) do winLoseUnits.recent[i] = nil end
    for i in ipairs(winLoseUnits.display) do winLoseUnits.display[i] = nil end
end

--> SelectTab <---------------------------------------------------
function WorldPVP_KOS:SelectTab(tabID)
    if self.selectedTab == tabID then
        return
    end
    
    self.selectedTab = tabID
    
    -- 更新标签页按钮状态
    self:UpdateTabButtons()
    
    -- 切换内容框架显示
    WorldPVP_KOSFrameTab1Content:SetShown(tabID == 1)
    WorldPVP_KOSFrameTab2Content:SetShown(tabID == 2)
    WorldPVP_KOSFrameTab3Content:SetShown(tabID == 3)
    for i, tab in ipairs(extraTabs) do
        tab.content:SetShown(tabID == 3 + i)
    end
    
    -- 根据标签页刷新数据
    if tabID == 1 then
        self:Recalculate()
    elseif tabID == 2 then
        self:RecalculateGuildList()
    elseif tabID == 3 then
        self:RecalculateWinLoseList()
    elseif extraTabs[tabID - 3] and extraTabs[tabID - 3].onShow then
        extraTabs[tabID - 3].onShow(extraTabs[tabID - 3].content)
    end
    
    -- 播放切换声音
    PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
end

--> UpdateTabButtons <---------------------------------------------------
function WorldPVP_KOS:UpdateTabButtons()
    for i = 1, 3 + #extraTabs do
        local tabButton = _G["WorldPVP_KOSFrameTab" .. i]
        if tabButton then
            if i == self.selectedTab then
                -- 选中的标签页
                local name = tabButton:GetName()
                local left = _G[name.."Left"]
                local middle = _G[name.."Middle"]
                local right = _G[name.."Right"]
                local leftDisabled = _G[name.."LeftDisabled"]
                local middleDisabled = _G[name.."MiddleDisabled"]
                local rightDisabled = _G[name.."RightDisabled"]
                local text = _G[name.."Text"]
                
                left:Hide()
                middle:Hide()
                right:Hide()
                leftDisabled:Show()
                middleDisabled:Show()
                rightDisabled:Show()
                tabButton:Disable()
                tabButton:SetDisabledFontObject(GameFontHighlightSmall)
                text:SetPoint("CENTER", tabButton, "CENTER", 0, -2)
            else
                -- 未选中的标签页
                local name = tabButton:GetName()
                local left = _G[name.."Left"]
                local middle = _G[name.."Middle"]
                local right = _G[name.."Right"]
                local leftDisabled = _G[name.."LeftDisabled"]
                local middleDisabled = _G[name.."MiddleDisabled"]
                local rightDisabled = _G[name.."RightDisabled"]
                local text = _G[name.."Text"]
                
                left:Show()
                middle:Show()
                right:Show()
                leftDisabled:Hide()
                middleDisabled:Hide()
                rightDisabled:Hide()
                tabButton:Enable()
                text:SetPoint("CENTER", tabButton, "CENTER", 0, -3)
            end
        end
    end
end

function WorldPVP_KOS:RecalculateGuildList()
    if not self:IsShown() or self.selectedTab ~= 2 then
        return
    end
    
    for i in ipairs(guildUnits.recent) do guildUnits.recent[i] = nil end
    
    local guildList = {}
    for guildKey, guildData in pairs(NS.KosGuildList) do
        local unit = {
            name = guildKey,
            displayName = guildData.name,
            server = guildData.server or "",
            addedTime = guildData.addedTime or 0,
            reason = guildData.reason or "",
        }
        table.insert(guildList, unit)
    end
    
    table.sort(guildList, function(a, b)
        local aVal = a[self.guildSortBy]
        local bVal = b[self.guildSortBy]
        
        -- 如果按名字排序，使用displayName
        if self.guildSortBy == "name" then
            aVal = a.displayName or a.name
            bVal = b.displayName or b.name
        end
        
        if self.guildSortAscending then
            if type(aVal) == "number" and type(bVal) == "number" then
                return aVal < bVal
            else
                return tostring(aVal) < tostring(bVal)
            end
        else
            if type(aVal) == "number" and type(bVal) == "number" then
                return aVal > bVal
            else
                return tostring(aVal) > tostring(bVal)
            end
        end
    end)
    
    for i, unit in ipairs(guildList) do
        guildUnits.recent[i] = unit
    end
    
    self:FilterGuildList()
end

function WorldPVP_KOS:FilterGuildList()
    if not self:IsShown() or self.selectedTab ~= 2 then
        return
    end
    
    local filterText = _G["WorldPVP_KOSFrameTab2ContentFilterBox"]:GetText() or ""
    
    for i in ipairs(guildUnits.display) do guildUnits.display[i] = nil end
    
    local i = 1
    for _, unit in ipairs(guildUnits.recent) do
        local formattedTime = unit.addedTime and date("%Y-%m-%d %H:%M:%S", unit.addedTime) or ""
        
        local matchesFilter = filterText == "" or 
           (unit.displayName and unit.displayName:lower():find(filterText:lower())) or
           (unit.reason and unit.reason:lower():find(filterText:lower())) or
           (formattedTime and formattedTime:find(filterText))
        
        local matchesRealm = not GUI.showCurrentRealmOnlyGuild or 
           (unit.server == NS.PlayerRealm)
        
        if matchesFilter and matchesRealm then
            guildUnits.display[i] = unit
            i = i + 1
        end
    end
    
    self:RefreshGuildList()
end

function WorldPVP_KOS:RefreshGuildList()
    if self.refreshingGuild then
        return
    end
    self.refreshingGuild = true
    
    if self.selectedTab == 2 then
        local count = #guildUnits.display
        WorldPVP_KOSFrameTitle:SetText(L["KOS列表"])
        WorldPVP_KOSFrameTab2ContentGuildCount:SetText(count .. L["个公会"])
    end
    
    local Scroll = WorldPVP_KOSFrameTab2ContentScrollFrame
    
    if not Scroll then
        self.refreshingGuild = false
        return
    end
    
    FauxScrollFrame_Update(Scroll, #guildUnits.display, PAGE_SIZE, 25)
    local offset = FauxScrollFrame_GetOffset(Scroll) or 0
    
    for row = 1, PAGE_SIZE do
        local line = GUI.GuildListFrameLines[row]
        
        if not line then break end
        
        local i = row + offset
        
        if i <= #guildUnits.display then
            local unit = guildUnits.display[i]
            line.unit = unit
            
            local r, g, b = unpack(COLOR_NORMAL)
            
            local name = GUI.GuildListFrameFields[row]["Name"]
            if name then
                name:SetText(unit.displayName or unit.name)
                name:SetTextColor(r, g, b)
            end
            
            local server = GUI.GuildListFrameFields[row]["Server"]
            if server then
                server:SetText(unit.reason or "")
                server:SetTextColor(1, 0.82, 0)
            end
            
            local addedTime = GUI.GuildListFrameFields[row]["AddedTime"]
            if addedTime then
                if unit.addedTime and unit.addedTime > 0 then
                    addedTime:SetText(date("%Y-%m-%d %H:%M:%S", unit.addedTime))
                else
                    addedTime:SetText(L["未知"])
                end
                addedTime:SetTextColor(r, g, b)
            end
            
            line:Show()
        else
            line:Hide()
        end
    end
    
    self.refreshingGuild = false
end

--> RecalculateWinLoseList <---------------------------------------------------
function WorldPVP_KOS:RecalculateWinLoseList()
    if not self:IsShown() or self.selectedTab ~= 3 then
        return
    end
    
    -- 清空显示数据
    for i in ipairs(winLoseUnits.recent) do winLoseUnits.recent[i] = nil end
    
    -- 缓存当前角色名
    local myCharName = UnitName("player")
    
    -- 构建 WinLoseData 的 name-realm 查找表
    local winLoseByName = {}
    if NS.WinLoseData then
        for _, data in pairs(NS.WinLoseData) do
            if data.N and data.R then
                local key = data.N .. "-" .. data.R
                winLoseByName[key] = data
            end
        end
    end
    
    -- 获取胜负数据辅助函数
    local function GetWinLose(data)
        local w, l = 0, 0
        if data then
            if NS.Options and NS.Options.KOS and NS.Options.KOS.WinLoseAccountWide then
                w = data.AW or 0
                l = data.AL or 0
            else
                local charData = data[myCharName]
                w = charData and charData.W or 0
                l = charData and charData.L or 0
            end
        end
        return w, l
    end
    
    -- 收集需要显示的玩家（条件：是KOS玩家 OR 有胜负数据）
    local playerList = {}
    local addedPlayers = {}  -- 去重标记
    
    -- 1. 有胜负数据的KOS玩家
    for playerName, _ in pairs(NS.KosList) do
        if not addedPlayers[playerName] then
            addedPlayers[playerName] = true
            local playerData = NS.PlayerDB[playerName]
            local _, server = playerName:match("^(.-)%-(.+)$")
            local winLoseData = winLoseByName[playerName]
            local w, l = GetWinLose(winLoseData)
            
            -- 只有有实际胜负记录的才加入
            if w > 0 or l > 0 then
                local unit = {
                    name = playerName,
                    server = server or "",
                    level = playerData and playerData.L or "?",
                    class = playerData and playerData.C or "?",
                    guild = playerData and playerData.G or "",
                    wins = w,
                    losses = l,
                }
                table.insert(playerList, unit)
            end
        end
    end
    
    -- 2. 有胜负数据但不在KOS列表中的玩家
    for fullName, data in pairs(winLoseByName) do
        if not addedPlayers[fullName] then
            local w, l = GetWinLose(data)
            -- 只有有实际胜负记录的才加入
            if w > 0 or l > 0 then
                addedPlayers[fullName] = true
                local _, server = fullName:match("^(.-)%-(.+)$")
                local playerData = NS.PlayerDB[fullName]
                
                local unit = {
                    name = fullName,
                    server = server or "",
                    level = playerData and playerData.L or data.L or "?",
                    class = playerData and playerData.C or data.C or "?",
                    guild = playerData and playerData.G or data.G or "",
                    wins = w,
                    losses = l,
                }
                table.insert(playerList, unit)
            end
        end
    end
    
    -- 根据排序字段排序
    table.sort(playerList, function(a, b)
        local aVal = a[self.winLoseSortBy]
        local bVal = b[self.winLoseSortBy]
        
        -- 如果按名字排序，提取玩家名字部分（不包括服务器）
        if self.winLoseSortBy == "name" then
            aVal = a.name:match("^(.-)%-(.+)$") or a.name
            bVal = b.name:match("^(.-)%-(.+)$") or b.name
        end
        
        if self.winLoseSortAscending then
            if type(aVal) == "number" and type(bVal) == "number" then
                return aVal < bVal
            else
                return tostring(aVal) < tostring(bVal)
            end
        else
            if type(aVal) == "number" and type(bVal) == "number" then
                return aVal > bVal
            else
                return tostring(aVal) > tostring(bVal)
            end
        end
    end)
    
    -- 填充recent数据
    for i, unit in ipairs(playerList) do
        winLoseUnits.recent[i] = unit
    end
    
    self:FilterWinLoseList()
end

--> FilterWinLoseList <---------------------------------------------------
function WorldPVP_KOS:FilterWinLoseList()
    if not self:IsShown() or self.selectedTab ~= 3 then
        return
    end
    
    local filterText = _G["WorldPVP_KOSFrameTab3ContentFilterBox"]:GetText() or ""
    
    for i in ipairs(winLoseUnits.display) do winLoseUnits.display[i] = nil end
    
    local i = 1
    for _, unit in ipairs(winLoseUnits.recent) do
        local localizedClass = CLASS_LOCALIZATION[unit.class] or unit.class
        
        local matchesFilter = filterText == "" or 
           (unit.name and unit.name:lower():find(filterText:lower())) or
           (unit.server and unit.server:lower():find(filterText:lower())) or
           (unit.guild and unit.guild:lower():find(filterText:lower())) or
           (unit.level and tostring(unit.level):find(filterText)) or
           (localizedClass and localizedClass:lower():find(filterText:lower())) or
           (unit.class and unit.class:lower():find(filterText:lower())) or
           (tostring(unit.wins):find(filterText)) or
           (tostring(unit.losses):find(filterText))
        
        local matchesRealm = not GUI.showCurrentRealmOnlyPlayer or 
           (unit.server == NS.PlayerRealm)
        
        if matchesFilter and matchesRealm then
            winLoseUnits.display[i] = unit
            i = i + 1
        end
    end
    
    self:RefreshWinLoseList()
end

--> RefreshWinLoseList <---------------------------------------------------
function WorldPVP_KOS:RefreshWinLoseList()
    if self.refreshingWinLose then
        return
    end
    self.refreshingWinLose = true
    
    if self.selectedTab == 3 then
        local count = #winLoseUnits.display
        WorldPVP_KOSFrameTitle:SetText(L["KOS列表"])
        WorldPVP_KOSFrameTab3ContentPlayerCount:SetText(count .. L["名玩家"])
    end
    
    local Scroll = WorldPVP_KOSFrameTab3ContentScrollFrame
    
    if not Scroll then
        self.refreshingWinLose = false
        return
    end
    
    FauxScrollFrame_Update(Scroll, #winLoseUnits.display, PAGE_SIZE, 25)
    local offset = FauxScrollFrame_GetOffset(Scroll) or 0
    
    for row = 1, PAGE_SIZE do
        local line = GUI.WinLoseListFrameLines[row]
        
        if not line then break end
        
        local i = row + offset
        
        if i <= #winLoseUnits.display then
            local unit = winLoseUnits.display[i]
            line.unit = unit
            
            local r, g, b = unpack(COLOR_NORMAL)
            
            -- 玩家名称
            local name = GUI.WinLoseListFrameFields[row]["Name"]
            if name then
                name:SetText(unit.name:match("^(.-)%-") or unit.name)
                name:SetTextColor(r, g, b)
            end
            
            -- 服务器
            local server = GUI.WinLoseListFrameFields[row]["Server"]
            if server then
                local playerName, realm = unit.name:match("^(.-)%-(.+)$")
                if realm then
                    server:SetText(realm)
                else
                    server:SetText("")
                end
                server:SetTextColor(r, g, b)
            end
            
            -- 等级
            local level = GUI.WinLoseListFrameFields[row]["Level"]
            if level then
                level:SetText(unit.level)
                level:SetTextColor(r, g, b)
            end
            
            -- 职业
            local class = GUI.WinLoseListFrameFields[row]["Class"]
            if class then
                local className = unit.class
                if className and className ~= "?" then
                    className = GetLocalizedClassName(className)
                end
                class:SetText(className or "?")
                class:SetTextColor(r, g, b)
            end
            
            -- 公会
            local guild = GUI.WinLoseListFrameFields[row]["Guild"]
            if guild then
                guild:SetText(unit.guild or L["无"])
                guild:SetTextColor(r, g, b)
            end
            
            -- 胜
            local win = GUI.WinLoseListFrameFields[row]["Win"]
            if win then
                win:SetText(unit.wins)
                if NS.KOS.GetEntry(unit.name) then
                    win:SetTextColor(0.3, 1, 0.3)  -- KOS玩家：绿色
                else
                    win:SetTextColor(1, 1, 1)      -- 非KOS玩家：白色
                end
            end
            
            -- 负
            local loss = GUI.WinLoseListFrameFields[row]["Loss"]
            if loss then
                loss:SetText(unit.losses)
                if NS.KOS.GetEntry(unit.name) then
                    loss:SetTextColor(1, 0.3, 0.3)  -- KOS玩家：红色
                else
                    loss:SetTextColor(1, 1, 1)      -- 非KOS玩家：白色
                end
            end
            
            line:Show()
        else
            line:Hide()
        end
    end
    
    self.refreshingWinLose = false
end

--> ShowWinLoseTooltip <---------------------------------------------------
function WorldPVP_KOS:ShowWinLoseTooltip(frame, show)
    if show then
        local unit = frame.unit
        if not unit then return end
        
        GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
        GameTooltip:SetText(unit.name, 1, 1, 1)
        GameTooltip:AddLine(L["等级: "] .. unit.level, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        local localizedClass = CLASS_LOCALIZATION[unit.class] or unit.class
        GameTooltip:AddLine(L["职业: "] .. localizedClass, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        if unit.guild and unit.guild ~= "" then
            GameTooltip:AddLine(L["公会: "] .. unit.guild, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        end
        GameTooltip:AddLine("|cff4cff4c" .. L["胜"] .. ": " .. unit.wins .. "|r  |cffff4c4c" .. L["负"] .. ": " .. unit.losses .. "|r", NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        GameTooltip:Show()
    else
        GameTooltip:Hide()
    end
end

--> ShowGuildTooltip <---------------------------------------------
function WorldPVP_KOS:ShowGuildTooltip(frame, show)
    if show then
        local unit = frame.unit
        if not unit then return end
        
        GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
        GameTooltip:SetText("|cffffd700[" .. (unit.displayName or unit.name) .. "]|r", 1, 1, 1)
        if unit.reason and unit.reason ~= "" then
            GameTooltip:AddLine("Reason: " .. unit.reason, 1, 1, 1, true)
        end
        if unit.addedTime and unit.addedTime > 0 then
            GameTooltip:AddLine(L["添加时间: "] .. date("%Y-%m-%d %H:%M:%S", unit.addedTime), NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
        end
        GameTooltip:Show()
    else
        GameTooltip:Hide()
    end
end

--> ShowGuildDropDown <---------------------------------------------
function WorldPVP_KOS:ShowGuildDropDown(frame, button)
    if button ~= "RightButton" then
        return
    end
    
    local unit = frame.unit
    if not unit then return end
    
    GameTooltip:Hide()
    
    local guildName = unit.displayName or unit.name
    local serverName = unit.server
    
    if not WorldPVP_KOSGuildDropDownMenu then
        -- 使用自定义的下拉菜单框架，而不是标准的 UIDropDownMenuTemplate
        WorldPVP_KOSGuildDropDownMenu = CreateFrame("Frame", "WorldPVP_KOSGuildDropDownMenu", UIParent)
        WorldPVP_KOSGuildDropDownMenu:Hide()
    end
    
    -- 初始化下拉菜单
    local function InitializeDropDown()
        local info = UIDropDownMenu_CreateInfo()
        
        -- 标题行
        info.text = "|cffffd700[" .. guildName .. "]|r"
        info.isTitle = true
        info.notCheckable = true
        UIDropDownMenu_AddButton(info)
        
        -- 空行
        info.text = ""
        info.isTitle = true
        info.notCheckable = true
        UIDropDownMenu_AddButton(info)
        
        -- WeizForever: set or edit the KOS reason
        info.text = "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t " .. NS.KOS.Guild.ReasonMenuText(guildName)
        info.isTitle = false
        info.disabled = false
        info.notCheckable = true
        info.func = function()
            NS.KOS.PromptReason("guild", guildName)
        end
        UIDropDownMenu_AddButton(info)

        -- 从KOS公会列表移除
        info.text = "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t |cff8fdaff" .. L["移除"] .. "|r |cff00ff00" .. L["KOS公会"] .. "|r"
        info.isTitle = false
        info.disabled = false
        info.notCheckable = true
        info.func = function()
            NS.KOS.Guild.RemoveGuild(guildName, serverName)
            WorldPVP_KOS:RecalculateGuildList()
            NS.PrintAddonMessage(
                "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t |cff8fdaff" .. L["移除"] .. "|r |cff666666:|r " .. 
                "|cff00ff00[" .. guildName .. "]|r"
            )
        end
        UIDropDownMenu_AddButton(info)
    end
    
    -- 显示菜单
    UIDropDownMenu_Initialize(WorldPVP_KOSGuildDropDownMenu, InitializeDropDown)
    
    -- 在鼠标点击位置显示菜单
    ToggleDropDownMenu(1, nil, WorldPVP_KOSGuildDropDownMenu, "cursor", 0, 0)
end

--> ToggleShowCurrentRealmOnly <----------------------------------------
function WorldPVP_KOS:ToggleShowCurrentRealmOnly()
    local currentTab = self.selectedTab or 1
    
    if currentTab == 1 then
        GUI.showCurrentRealmOnlyPlayer = not GUI.showCurrentRealmOnlyPlayer
        NS.Options.KOS.ShowCurrentRealmOnlyPlayer = GUI.showCurrentRealmOnlyPlayer
        self:Recalculate()
    elseif currentTab == 2 then
        GUI.showCurrentRealmOnlyGuild = not GUI.showCurrentRealmOnlyGuild
        NS.Options.KOS.ShowCurrentRealmOnlyGuild = GUI.showCurrentRealmOnlyGuild
        self:RecalculateGuildList()
    elseif currentTab == 3 then
        GUI.showCurrentRealmOnlyPlayer = not GUI.showCurrentRealmOnlyPlayer
        NS.Options.KOS.ShowCurrentRealmOnlyPlayer = GUI.showCurrentRealmOnlyPlayer
        self:RecalculateWinLoseList()
    end
end

-- 事件处理器 - 确保在游戏加载完成后初始化
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        WorldPVP_KOS:OnInitialize()
    end
end)

--> AddKOSPlayerDialog OnClick <-------------------------------------
function WorldPVP_AddKOSPlayerDialog_OnClick()
    local playerName = WorldPVP_AddKOSPlayerDialogNameEdit:GetText()
    local serverName = WorldPVP_AddKOSPlayerDialogServerEdit:GetText()
    if playerName and playerName ~= "" then
        NS.KOS.AddPlayerManual(playerName, serverName)
    end
    WorldPVP_AddKOSPlayerDialog:Hide()
end

--> AddKOSGuildDialog OnClick <-------------------------------------
function WorldPVP_AddKOSGuildDialog_OnClick()
    local guildName = WorldPVP_AddKOSGuildDialogNameEdit:GetText()
    local serverName = WorldPVP_AddKOSGuildDialogServerEdit:GetText()
    if guildName and guildName ~= "" then
        NS.KOS.Guild.AddGuildManual(guildName, serverName)
    end
    WorldPVP_AddKOSGuildDialog:Hide()
end

--> WeizForever: open the KOS list from chat or a keybind <------------
function WorldPVP_ToggleKOSList()
    if WorldPVP_KOS:IsShown() then
        WorldPVP_KOS:Hide()
    else
        NS.KOS.ShowKOSPlayerList()
    end
end

SLASH_WEIZFOREVERKOS1 = "/kos"
SLASH_WEIZFOREVERKOS2 = "/koslist"
SlashCmdList.WEIZFOREVERKOS = WorldPVP_ToggleKOSList

--> WeizForever: extra tabs <------------------------------------------
-- Adds a tab to this window for another addon. Returns an empty content frame, sized like the
-- built-in tabs, for the caller to fill. onShow(content) runs each time the tab comes into view.
function WorldPVP_KOS:RegisterTab(title, onShow)
    local id = 3 + #extraTabs + 1
    local name = "WorldPVP_KOSFrameTab" .. id
    local button = CreateFrame("Button", name, WorldPVP_KOSFrame)
    button:SetID(id)
    button:SetSize(128, 24)
    button:SetPoint("LEFT", _G["WorldPVP_KOSFrameTab" .. (id - 1)], "RIGHT", 0, 0)

    -- same pieces and names as the XML tabs, so UpdateTabButtons can style it
    local function piece(suffix, file, width, left, right)
        local texture = button:CreateTexture(name .. suffix, "BORDER")
        texture:SetTexture(file)
        texture:SetSize(width, 24)
        texture:SetTexCoord(left, right, 0, 1)
        return texture
    end
    local inactive = "Interface/OptionsFrame/UI-OptionsFrame-InActiveTab"
    local active = "Interface/OptionsFrame/UI-OptionsFrame-ActiveTab"
    local left = piece("Left", inactive, 20, 0, 0.15625)
    left:SetPoint("TOPLEFT")
    local middle = piece("Middle", inactive, 88, 0.15625, 0.84375)
    middle:SetPoint("LEFT", left, "RIGHT")
    piece("Right", inactive, 20, 0.84375, 1):SetPoint("LEFT", middle, "RIGHT")
    local leftDisabled = piece("LeftDisabled", active, 20, 0, 0.15625)
    leftDisabled:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 0, -3)
    leftDisabled:Hide()
    local middleDisabled = piece("MiddleDisabled", active, 88, 0.15625, 0.84375)
    middleDisabled:SetPoint("LEFT", leftDisabled, "RIGHT")
    middleDisabled:Hide()
    local rightDisabled = piece("RightDisabled", active, 20, 0.84375, 1)
    rightDisabled:SetPoint("LEFT", middleDisabled, "RIGHT")
    rightDisabled:Hide()

    local text = button:CreateFontString(name .. "Text", "ARTWORK", "GameFontNormalSmall")
    text:SetPoint("CENTER", button, "CENTER", 0, -3)
    button:SetFontString(text)
    button:SetNormalFontObject(GameFontNormalSmall)
    button:SetHighlightFontObject(GameFontHighlightSmall)
    button:SetDisabledFontObject(GameFontHighlightSmall)
    button:SetText(title)
    button:SetScript("OnClick", function(self)
        WorldPVP_KOS:SelectTab(self:GetID())
    end)

    local content = CreateFrame("Frame", name .. "Content", WorldPVP_KOSFrame)
    content:SetPoint("TOPLEFT", 12, -53)
    content:SetPoint("BOTTOMRIGHT", -12, 36)
    content:Hide()

    extraTabs[#extraTabs + 1] = { content = content, onShow = onShow }
    return content
end
