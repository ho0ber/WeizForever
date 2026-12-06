---------------------------------------------------------------------------------------------------
--|> CoreFrame
-- 📌 Creates and updates the addon frames and widgets
---------------------------------------------------------------------------------------------------
--: ⬆️ Upvalues :--
local _, NS = ...
local unpack = unpack
local pairs = pairs
local UnitGUID = UnitGUID
local floor = floor
local IsControlKeyDown = IsControlKeyDown
local Round = Round
local InCombatLockdown = InCombatLockdown
local CreateColor = CreateColor
local C_Timer_After = C_Timer.After

--> Localization
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--: Core UI Table Init
NS.CoreUI = NS.CoreUI or {}

--|> LIBS
-----------------------------------------------------------
local SM = LibStub:GetLibrary("LibSharedMedia-3.0")

--|> Tooltip
-----------------------------------------------------------
WorldPVP_CoreTooltip = WorldPVP_CoreTooltip or CreateFrame("GameTooltip", "WorldPVP_CoreTooltip", UIParent, "GameTooltipTemplate")

--|> Local functions
-----------------------------------------------------------
--> Show Header Tooltip
local pinStat = ""
local lockStat
local inCombat = ""
local joinString = "|cffbbbbbb - |r"
local function showHeaderToolTip()
    pinStat = ""
    lockStat = ""
    inCombat = ""
    if NS.Options.Window.Locked then
        lockStat = L["解锁位置和尺寸"]
    else
        lockStat = L["锁定位置和尺寸"]
    end
    if NS.Options.Window.Pinned then
        pinStat = L["解除固定位置"]
    else
        pinStat = L["固定位置"]
    end
    if InCombatLockdown() then
        inCombat = NS.Constants.InCombat
    end
    -- : Build Tooltip
    WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar, "ANCHOR_TOPLEFT")
    WorldPVP_CoreTooltip:AddDoubleLine(NS.Constants.AddonString, inCombat)
    if NS.Options.Window.Pinned then
        WorldPVP_CoreTooltip:AddLine(NS.ColorsLUT["uiMouse"]:WrapTextInColorCode(L["右键点击"]) .. joinString .. pinStat)
    elseif NS.Options.Window.Locked then
        WorldPVP_CoreTooltip:AddLine(
        NS.ColorsLUT["uiMouse"]:WrapTextInColorCode(L["Ctrl+右键点击"]) .. joinString .. lockStat
        )
    else
        WorldPVP_CoreTooltip:AddLine(NS.ColorsLUT["uiMouse"]:WrapTextInColorCode(L["右键点击"]) .. joinString .. pinStat)
        WorldPVP_CoreTooltip:AddLine(
        NS.ColorsLUT["uiMouse"]:WrapTextInColorCode(L["Ctrl+右键点击"]) .. joinString .. lockStat
        )
    end
    WorldPVP_CoreTooltip:Show()
end

--> Adjust Scroll Offset
-----------------------------------------------------------
local function AdustScrollOffset(value)
    if not InCombatLockdown() then
        local vertScroll = WorldPVP_CoreFrame.ScrollFrame:GetVerticalScroll()
        local rowHeight = NS.CoreUI.Bar[1].Button:GetHeight()
        local offsetMax = WorldPVP_CoreFrame.ScrollFrame.ListFrame:GetHeight() - WorldPVP_CoreFrame.ScrollFrame:GetHeight()
        local numPlayersOnBars = 0
        for _ in pairs(NS.PlayersOnBars) do
            numPlayersOnBars = numPlayersOnBars + 1
        end
        local barsInDisplay = floor(WorldPVP_CoreFrame:GetHeight() / rowHeight)
        local rawCalc = WorldPVP_CoreFrame:GetHeight() / rowHeight
        if rawCalc - barsInDisplay >= .5 then
            barsInDisplay = barsInDisplay + 1
        end
        if barsInDisplay < 1 then
            barsInDisplay = 1
        end
        local minVerticalScroll = (numPlayersOnBars - barsInDisplay) * rowHeight
        if minVerticalScroll < 0 then
            minVerticalScroll = 0
        end
        local offset
        if value > 0 then
            offset = vertScroll - (rowHeight)
        else
            offset = vertScroll + (rowHeight)
        end
        if offset < 0 then
            WorldPVP_CoreFrame.ScrollFrame:SetVerticalScroll(0)
        elseif offset > offsetMax then
            WorldPVP_CoreFrame.ScrollFrame:SetVerticalScroll(offsetMax)
        elseif minVerticalScroll < offset then
            WorldPVP_CoreFrame.ScrollFrame:SetVerticalScroll(minVerticalScroll)
        else
            WorldPVP_CoreFrame.ScrollFrame:SetVerticalScroll(offset)
        end
    end
end

--> Auto Vertical Scroll
-----------------------------------------------------------
local frameHeight
local rowHeight
local rawCalc
local barsInDisplay
local numPlayersOnBars
local minVerticalScroll

local function AutoVerticalScroll()
    if not InCombatLockdown() then
        frameHeight = WorldPVP_CoreFrame.ScrollFrame:GetHeight()
        rowHeight = NS.Options.Bars.RowHeight + NS.Options.Bars.VerticalSpacing
        rawCalc = frameHeight / rowHeight
        barsInDisplay = floor(frameHeight / rowHeight)
        if rawCalc - barsInDisplay >= .5 then
            barsInDisplay = barsInDisplay + 1
        end
        if barsInDisplay < 1 then
            barsInDisplay = 1
        end
        numPlayersOnBars = 0
        for _ in pairs(NS.PlayersOnBars) do
            numPlayersOnBars = numPlayersOnBars + 1
        end
        minVerticalScroll = (numPlayersOnBars - barsInDisplay) * rowHeight
        if barsInDisplay > numPlayersOnBars then
            WorldPVP_CoreFrame.ScrollFrame:SetVerticalScroll(0)
        elseif minVerticalScroll < WorldPVP_CoreFrame.ScrollFrame:GetVerticalScroll() then
            WorldPVP_CoreFrame.ScrollFrame:SetVerticalScroll(minVerticalScroll)
        end
    end
end

--> Snap Height to Bars
-----------------------------------------------------------
local function SnapHeightToBars()
    if not InCombatLockdown() then
        rowHeight = NS.Options.Bars.RowHeight + NS.Options.Bars.VerticalSpacing
        frameHeight = WorldPVP_CoreFrame.ScrollFrame:GetHeight()
        rawCalc = frameHeight / rowHeight
        barsInDisplay = floor(frameHeight / rowHeight)
        if rawCalc - barsInDisplay >= .5 then
            barsInDisplay = barsInDisplay + 1
        end
        if barsInDisplay < 1 then
            barsInDisplay = 1
        end
        WorldPVP_CoreFrame:SetHeight((barsInDisplay * rowHeight) + NS.Options.Frames.Header.Height - 1)
        AutoVerticalScroll()
        NS.SaveCoreFramePosition()
    end
end

--|> Core Bar
-----------------------------------------------------------
--> Init
local function CoreBarInit()
    --> CoreBar
    do
        WorldPVP_CoreBar:RegisterForDrag("LeftButton")
        WorldPVP_CoreBar.BG:SetVertexColor(
        NS.Options.Frames.Header.BackgroundColor.r,
            NS.Options.Frames.Header.BackgroundColor.g,
            NS.Options.Frames.Header.BackgroundColor.b
        )
        WorldPVP_CoreBar:SetHeight(NS.Options.Frames.Header.Height)
        WorldPVP_CoreBar:SetFrameLevel(8)

        --> Scripts
        function WorldPVP_CoreBar:DragStart()
            if (not NS.Options.Window.Pinned) and (not NS.Options.Window.Locked) then
                WorldPVP_CoreFrame:StartMoving()
                self.moving = true
            elseif NS.Options.Window.Locked then
                NS.CoreUI.SetIcon("lock")
                NS.CoreUI.FlashTitleBar("lightGrey")
            else
                NS.CoreUI.SetIcon("pin")
                NS.CoreUI.FlashTitleBar("lightGrey")
            end
        end

        function WorldPVP_CoreBar:DragStop()
            WorldPVP_CoreFrame:StopMovingOrSizing()
            self.moving = nil
            NS.SaveCoreFramePosition()
            NS.SetCoreFramePosition()
            if self:IsMouseOver() then
                showHeaderToolTip()
            end
        end

        function WorldPVP_CoreBar:MouseUp(button)
            if button == "LeftButton" then
                if self.moving then
                    self:StopMovingOrSizing()
                    self.moving = nil
                    NS.SaveCoreFramePosition()
                end
            end
            if self:IsMouseOver() and button == "RightButton" then
                if IsControlKeyDown() then
                    NS.CoreUI.ToggleLock()
                    showHeaderToolTip()
                else
                    if not NS.Options.Window.Locked then
                        NS.CoreUI.TogglePin()
                        showHeaderToolTip()
                    end
                end
            end
        end

        function WorldPVP_CoreBar:MouseEnter()
            if not self.moving then
                showHeaderToolTip()
            end
        end

        function WorldPVP_CoreBar:MouseLeave()
            if WorldPVP_CoreTooltip:GetOwner() == self then
                WorldPVP_CoreTooltip:Hide()
            end
        end
    end

    -- : local reused vars
    local spacer = Round(NS.Options.Frames.Header.Height / 3)
    local spacerHalf = Round(NS.Options.Frames.Header.Height / 4)  --三喵：间距控制主参数

    --> Status Icon
    do
        WorldPVP_CoreBar.StatusIcon:ClearAllPoints()
        WorldPVP_CoreBar.StatusIcon:SetPoint("TOPLEFT", WorldPVP_CoreBar, "TOPLEFT", NS.Options.Frames.BorderSize * 4 - 2, 1) --三喵：调整位置
        WorldPVP_CoreBar.StatusIcon.AddonIcon:SetSize(NS.Options.Frames.Header.Height + 4, NS.Options.Frames.Header.Height + 4)  --三喵：调整尺寸

        -- : State Glyph
        --> Status Icon
        WorldPVP_CoreBar.StatusIcon.StateGlyph:SetFont(
            "Interface/Addons/WeizForever/Media/Fonts/WeizGlyphs.ttf",
            NS.Options.Frames.Header.Height - Round(NS.Options.Frames.Header.Height / 8),
            "OUTLINE"
        )
        WorldPVP_CoreBar.StatusIcon.StateGlyph:ClearAllPoints()
        WorldPVP_CoreBar.StatusIcon.StateGlyph:SetHeight(NS.Options.Frames.Header.Height)
        WorldPVP_CoreBar.StatusIcon.StateGlyph:SetWidth(NS.Options.Frames.Header.Height)
        WorldPVP_CoreBar.StatusIcon.StateGlyph:SetPoint(
        "TOPLEFT",
            WorldPVP_CoreBar,
            "TOPLEFT",
            NS.Options.Frames.BorderSize * 4,
            0
        )
    end

    --> Title (Nearby Count)
    WorldPVP_CoreBar.Title:SetFont(
    SM:Fetch("font", NS.Options.Frames.Header.Font),
        NS.Options.Frames.Header.Height - Round(NS.Options.Frames.Header.Height / 4),  --三喵：调整文字大小
        "OUTLINE"
    )
    --WorldPVP_CoreBar.Title:SetPoint("LEFT", WorldPVP_CoreBar.Separator, "RIGHT", spacerHalf / 10, 0)  --三喵：调整Title:GetText的位置
    WorldPVP_CoreBar.Title:SetPoint("LEFT", WorldPVP_CoreBar.StatusIcon, "RIGHT", spacerHalf / 10, 0)  --三喵：调整Title:GetText的位置
    WorldPVP_CoreBar.TitleFrame = CreateFrame("Frame")
    WorldPVP_CoreBar.TitleFrame:SetParent(WorldPVP_CoreBar)
    WorldPVP_CoreBar.TitleFrame:SetAllPoints(WorldPVP_CoreBar.Title)

    -- : Title-OnEnter
    WorldPVP_CoreBar.TitleFrame:SetScript(
    "OnEnter",
        function()
            WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar, "ANCHOR_TOPLEFT")
            WorldPVP_CoreTooltip:SetText("|cffffffff" .. L[" 附近 "])  -- .. WorldPVP_CoreBar.Title:GetText()) --v18修改
            WorldPVP_CoreTooltip:Show()
        end
    )
    -- : Title-OnLeave
    WorldPVP_CoreBar.TitleFrame:SetScript(
    "OnLeave",
        function()
            if WorldPVP_CoreTooltip:GetOwner() == WorldPVP_CoreBar then
                WorldPVP_CoreTooltip:Hide()
            else
                WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar, "ANCHOR_TOPLEFT")
                WorldPVP_CoreTooltip:Hide()
            end
        end
    )
    --: separator
    WorldPVP_CoreBar.Separator:SetFont(
    SM:Fetch("font", NS.Options.Frames.Header.Font),
        NS.Options.Frames.Header.Height - spacer,
        "OUTLINE"
    )
    --WorldPVP_CoreBar.Separator:SetText(":")
    WorldPVP_CoreBar.Separator:SetText("")
    WorldPVP_CoreBar.Separator:SetPoint("TOP", WorldPVP_CoreBar, "TOP", 0, 0)

    --> Expander Button
    do
        WorldPVP_CoreBar.ExpanderButton:ClearAllPoints()
        WorldPVP_CoreBar.ExpanderButton:SetPoint("RIGHT", WorldPVP_CoreBar, "RIGHT", -spacer, 0)
        WorldPVP_CoreBar.ExpanderButton:SetHeight(NS.Options.Frames.Header.Height - spacer + 5)  --调整按钮尺寸
        WorldPVP_CoreBar.ExpanderButton:SetWidth(NS.Options.Frames.Header.Height - spacer + 5)  --调整按钮尺寸
        WorldPVP_CoreBar.ExpanderButton:SetHitRectInsets(-(spacerHalf / 2), -spacer, -spacerHalf, -spacerHalf)
        WorldPVP_CoreBar.ExpanderButton:GetNormalTexture():SetVertexColor(0.8, 0.5, 0)
        WorldPVP_CoreBar.ExpanderButton:GetHighlightTexture():SetVertexColor(1, 0.65, 0)
        -- : OnMouseDown
        WorldPVP_CoreBar.ExpanderButton:SetScript(
        "OnMouseUp",
            function(self, button)
                if not InCombatLockdown() then
                    WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar, "ANCHOR_TOPRIGHT")
                    if NS.Options.Window.Collapsed then -- : collapse to expand
                        if button == "LeftButton" then
                            self.textureRotation = 0
                            self:StopAnimating()
                            self.FadeIn:Play()
                            NS.CoreUI.ExpandFrame()
                            WorldPVP_CoreTooltip:SetText(L["折叠"])
                        end
                    else -- : expand to collapse
                        if button == "LeftButton" then
                            self.textureRotation = 3.14159
                            self:StopAnimating()
                            self.FadeIn:Play()
                            NS.CoreUI.CollapseFrame()
                            WorldPVP_CoreTooltip:SetText(L["展开"])
                        end
                    end
                    WorldPVP_CoreTooltip:Show()
                end
            end
        )
        -- : OnEnter
        WorldPVP_CoreBar.ExpanderButton:SetScript(
        "OnEnter",
            function()
                WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar, "ANCHOR_TOPRIGHT")
                if NS.Options.Window.Collapsed then
                    WorldPVP_CoreTooltip:SetText(L["展开"])
                else
                    WorldPVP_CoreTooltip:SetText(L["折叠"])
                end
                WorldPVP_CoreTooltip:Show()
            end
        )
        -- : OnLeave
        WorldPVP_CoreBar.ExpanderButton:SetScript(
        "OnLeave",
            function()
                if WorldPVP_CoreTooltip:GetOwner() == WorldPVP_CoreBar then
                    WorldPVP_CoreTooltip:Hide()
                else
                    WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar, "ANCHOR_TOPRIGHT")
                    WorldPVP_CoreTooltip:Hide()
                end
            end
        )
    end

    --> Clear List
    do
        WorldPVP_CoreBar.ClearListButton:ClearAllPoints()
        WorldPVP_CoreBar.ClearListButton:SetPoint("RIGHT", WorldPVP_CoreBar.ExpanderButton, "LEFT", -spacerHalf, 0)
        WorldPVP_CoreBar.ClearListButton:SetHeight(WorldPVP_CoreBar.ExpanderButton:GetHeight())
        WorldPVP_CoreBar.ClearListButton:SetWidth(WorldPVP_CoreBar.ExpanderButton:GetWidth())
        WorldPVP_CoreBar.ClearListButton:SetHitRectInsets(-spacerHalf, -(spacerHalf / 2), -spacerHalf, -spacerHalf)
        WorldPVP_CoreBar.ClearListButton:GetNormalTexture():SetVertexColor(0.8, 0.5, 0) -- 0.9, 0.6, 0
        WorldPVP_CoreBar.ClearListButton:GetHighlightTexture():SetVertexColor(1, 0.65, 0)
        WorldPVP_CoreBar.ClearListButton:SetScript(
        "OnMouseDown",
            function(self, button)
                if button == "LeftButton" then
                    NS.ClearListData()
                    self.ClearAnim:Play()
                end
            end
        )
        WorldPVP_CoreBar.ClearListButton:SetScript(
        "OnEnter",
            function()
                WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar, "ANCHOR_TOPRIGHT")
                WorldPVP_CoreTooltip:SetText(L["清空列表"])
                WorldPVP_CoreTooltip:Show()
            end
        )
        WorldPVP_CoreBar.ClearListButton:SetScript(
        "OnLeave",
            function()
                WorldPVP_CoreTooltip:Hide()
            end
        )
    end

    ----三喵：职业数量通报模块   --代码：黯影乄八爷 
    do
        WorldPVP_CoreBar.ClassCount:ClearAllPoints()
        WorldPVP_CoreBar.ClassCount:SetPoint("BOTTOM", WorldPVP_CoreBar.StatusIcon, "TOP", 0, 0)
        WorldPVP_CoreBar.ClassCount:SetHeight(20)
        WorldPVP_CoreBar.ClassCount:SetWidth(20)
        WorldPVP_CoreBar.ClassCount:SetHitRectInsets(-spacerHalf, -(spacerHalf / 2), -spacerHalf, -spacerHalf)
        WorldPVP_CoreBar.ClassCount:GetNormalTexture():SetVertexColor(0.9, 0.6, 0)
        WorldPVP_CoreBar.ClassCount:GetHighlightTexture():SetVertexColor(1, 0.65, 0)

        WorldPVP_CoreBar.ClassCount:SetScript(
        "OnEnter",
            function()
                WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar.ClassCount, "ANCHOR_TOPLEFT")
                WorldPVP_CoreTooltip:SetText(L["点击通报各职业数量"])
                WorldPVP_CoreTooltip:Show()
            end
        )
        WorldPVP_CoreBar.ClassCount:SetScript(
        "OnLeave",
            function()
                WorldPVP_CoreTooltip:Hide()
            end
        )

        -- 生成系统自带地图 pin 的聊天超链接（worldmap 类型，任何玩家可点击，无需插件支持）
        -- 做法：临时把用户地图钉设到目标坐标 → 取超链接 → 恢复原钉
        -- 返回 nil 表示当前客户端/地图不支持，调用方会回退到纯文本通报
        local function BuildMapPinLink(mapID, x, y)
            if not (mapID and C_Map and C_Map.SetUserWaypoint
                and C_Map.GetUserWaypointHyperlink and UiMapPoint) then
                return nil
            end
            local ok, pinLink = pcall(function()
                if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(mapID) then
                    return nil
                end
                -- 保存玩家现有地图钉，生成链接后恢复
                local savedWaypoint = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint() or nil
                local point = UiMapPoint.CreateFromCoordinates(mapID, x, y)
                if not C_Map.SetUserWaypoint(point) then return nil end
                local link = C_Map.GetUserWaypointHyperlink()
                -- 恢复原有地图钉（没有则清除）
                if savedWaypoint then
                    C_Map.SetUserWaypoint(savedWaypoint)
                elseif C_Map.ClearUserWaypoint then
                    C_Map.ClearUserWaypoint()
                end
                return link
            end)
            if ok then return pinLink end
            return nil
        end

        WorldPVP_CoreBar.ClassCount:SetScript(
        "OnMouseDown",
            function(self, button)
                if button == "LeftButton" then
                    -- 左键点击：原有功能 - 通报职业数量
                    -- 安全检查：确保附近有玩家
                    if NS.NearbyListSize == 0 then
                        -- 直接处理空列表情况
                        local emptyMsg = L["附近敌人"] .. "(" .. "0" .. ")"
                        if IsInRaid() then
                            SendChatMessage(emptyMsg, "RAID")
                        elseif IsInGroup() then
                            SendChatMessage(emptyMsg, "PARTY")
                        else
                            NS.PrintAddonMessage(emptyMsg)
                        end
                        return
                    end
                    
                    -- 获取职业顺序和缩写映射（从NearbyList.lua）
                    local classOrder = NS.GetClassOrderByVersion()
                    
                    -- 安全检查：确保classOrder不为nil
                    if not classOrder then
                        NS.PrintAddonMessage("职业顺序获取失败，无法通报")
                        return
                    end
                    
                    local sendMessage = function(msg)
                        if IsInRaid() then
                            -- 在团队中，发送到RAID频道
                            SendChatMessage(msg, "RAID")
                        elseif IsInGroup() then
                            -- v17.5新增：在小队中，发送到PARTY频道
                            SendChatMessage(msg, "PARTY")
                        else
                            -- 不在队伍中，只打印到插件消息
                            NS.PrintAddonMessage(msg)
                        end
                    end
                    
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
                    
                    -- 统计各职业数量
                    COUNTER = {}
                    for _, class in ipairs(classOrder) do
                        COUNTER[class] = 0
                    end
                    for k, data in pairs(NS.CurrentList) do
                        playerName = NS.PlayerActiveCache[data.player].Name or nil
                        if not playerName then
                            NS.PrintAddonMessage(k .. L["未知玩家"])
                            return
                        end
                        local class = NS.PlayerDB[playerName].C
                        if COUNTER[class] then
                            COUNTER[class] = COUNTER[class] + 1
                        end
                    end
                    
                    -- 按职业顺序生成通报消息
                    CMSG = ""
                    for _, class in ipairs(classOrder) do
                        if COUNTER[class] > 0 then
                            CMSG = CMSG .. classAbbr[class] .. "(" .. COUNTER[class] .. ")"
                        end
                    end
                    
                    -- 获取当前坐标信息（仅用于生成系统 pin 链接）
                    local playerX, playerY = 0, 0
                    local playerMapID = nil
                    if C_Map and C_Map.GetPlayerMapPosition then
                        local mapID = C_Map.GetBestMapForUnit("player")
                        if mapID then
                            playerMapID = mapID
                            local pos = C_Map.GetPlayerMapPosition(mapID, "player")
                            if pos then playerX, playerY = pos.x or 0, pos.y or 0 end
                        end
                    elseif GetPlayerMapPosition then
                        if SetMapToCurrentZone then SetMapToCurrentZone() end
                        local x, y = GetPlayerMapPosition("player")
                        if x and y then playerX, playerY = x, y end
                    end

                    -- 使用系统自带地图 pin 链接（链接显示文本自带坐标信息）
                    if playerMapID then
                        local pinLink = BuildMapPinLink(playerMapID, playerX, playerY)
                        if pinLink then
                            sendMessage(pinLink .. " " .. L["附近敌人"] .. "(" .. NS.NearbyListSize .. ")" .. ": " .. CMSG)
                            return
                        end
                    end
                    -- 系统 pin 不可用时不带坐标，仅发送纯文本通报
                    sendMessage(L["附近敌人"] .. "(" .. NS.NearbyListSize .. ")" .. ": " .. CMSG)
                elseif button == "MiddleButton" then
                    -- 中键点击：在公会频道通报职业数量
                    -- 安全检查：确保附近有玩家
                    if NS.NearbyListSize == 0 then
                        local emptyMsg = L["附近敌人"] .. "(" .. "0" .. ")"
                        if IsInGuild() then
                            SendChatMessage(emptyMsg, "GUILD")
                        else
                            NS.PrintAddonMessage(emptyMsg)
                        end
                        return
                    end
                    
                    -- 获取职业顺序和缩写映射
                    local classOrder = NS.GetClassOrderByVersion()
                    
                    if not classOrder then
                        NS.PrintAddonMessage("职业顺序获取失败，无法通报")
                        return
                    end
                    
                    local sendGuildMessage = function(msg)
                        if IsInGuild() then
                            SendChatMessage(msg, "GUILD")
                        else
                            NS.PrintAddonMessage(msg)
                        end
                    end
                    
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
                    
                    -- 统计各职业数量
                    local GUILD_COUNTER = {}
                    for _, class in ipairs(classOrder) do
                        GUILD_COUNTER[class] = 0
                    end
                    for k, data in pairs(NS.CurrentList) do
                        local playerName = NS.PlayerActiveCache[data.player].Name or nil
                        if not playerName then
                            NS.PrintAddonMessage(k .. L["未知玩家"])
                            return
                        end
                        local class = NS.PlayerDB[playerName].C
                        if GUILD_COUNTER[class] then
                            GUILD_COUNTER[class] = GUILD_COUNTER[class] + 1
                        end
                    end
                    
                    -- 按职业顺序生成通报消息
                    local GUILD_MSG = ""
                    for _, class in ipairs(classOrder) do
                        if GUILD_COUNTER[class] > 0 then
                            GUILD_MSG = GUILD_MSG .. classAbbr[class] .. "(" .. GUILD_COUNTER[class] .. ")"
                        end
                    end
                    
                    -- 获取当前坐标信息（仅用于生成系统 pin 链接）
                    local playerX, playerY = 0, 0
                    local playerMapID = nil
                    if C_Map and C_Map.GetPlayerMapPosition then
                        local mapID = C_Map.GetBestMapForUnit("player")
                        if mapID then
                            playerMapID = mapID
                            local pos = C_Map.GetPlayerMapPosition(mapID, "player")
                            if pos then playerX, playerY = pos.x or 0, pos.y or 0 end
                        end
                    elseif GetPlayerMapPosition then
                        if SetMapToCurrentZone then SetMapToCurrentZone() end
                        local x, y = GetPlayerMapPosition("player")
                        if x and y then playerX, playerY = x, y end
                    end

                    -- 使用系统自带地图 pin 链接（链接显示文本自带坐标信息）
                    if playerMapID then
                        local pinLink = BuildMapPinLink(playerMapID, playerX, playerY)
                        if pinLink then
                            sendGuildMessage(pinLink .. " " .. L["附近敌人"] .. "(" .. NS.NearbyListSize .. ")" .. ": " .. GUILD_MSG)
                            return
                        end
                    end
                    -- 系统 pin 不可用时不带坐标，仅发送纯文本通报
                    sendGuildMessage(L["附近敌人"] .. "(" .. NS.NearbyListSize .. ")" .. ": " .. GUILD_MSG)
                end
            end
        )
    end
    --三喵：职业数量通报模块

    --三喵：选项按钮

    do
        WorldPVP_CoreBar.OptionButton:ClearAllPoints()
        WorldPVP_CoreBar.OptionButton:SetPoint("RIGHT", WorldPVP_CoreBar.ClearListButton, "LEFT", -spacerHalf, 0)
        WorldPVP_CoreBar.OptionButton:SetHeight(WorldPVP_CoreBar.ClearListButton:GetHeight())
        WorldPVP_CoreBar.OptionButton:SetWidth(WorldPVP_CoreBar.ClearListButton:GetWidth())
        WorldPVP_CoreBar.OptionButton:SetHitRectInsets(-spacerHalf, -(spacerHalf / 2), -spacerHalf, -spacerHalf)
        WorldPVP_CoreBar.OptionButton:GetNormalTexture():SetVertexColor(0.8, 0.5, 0) -- 0.9, 0.6, 0
        WorldPVP_CoreBar.OptionButton:GetHighlightTexture():SetVertexColor(1, 0.65, 0)

        WorldPVP_CoreBar.OptionButton:SetScript(
        "OnEnter",
            function()
                WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar.OptionButton, "ANCHOR_TOPLEFT")
                WorldPVP_CoreTooltip:SetText(L["选项"])
                WorldPVP_CoreTooltip:Show()
            end
        )
        WorldPVP_CoreBar.OptionButton:SetScript(
        "OnLeave",
            function()
                WorldPVP_CoreTooltip:Hide()
            end
        )
        WorldPVP_CoreBar.OptionButton:SetScript(
        "OnMouseDown",
            function()
                NS.ToggleOptions()
            end
        )
    end

    -- WeizForever: KOS list button, left of the options button
    do
        local button = WorldPVP_CoreBar.KOSButton
        if not button then
            button = CreateFrame("Button", nil, WorldPVP_CoreBar)
            button:SetNormalTexture("Interface/Addons/WeizForever/Media/Icons/kos.tga")
            button:SetHighlightTexture("Interface/Addons/WeizForever/Media/Icons/kos.tga", "ADD")
            button:SetScript("OnEnter", function(self)
                WorldPVP_CoreTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
                WorldPVP_CoreTooltip:SetText("KOS list")
                WorldPVP_CoreTooltip:Show()
            end)
            button:SetScript("OnLeave", function()
                WorldPVP_CoreTooltip:Hide()
            end)
            button:SetScript("OnMouseDown", function()
                WorldPVP_ToggleKOSList()
            end)
            WorldPVP_CoreBar.KOSButton = button
        end
        button:ClearAllPoints()
        button:SetPoint("RIGHT", WorldPVP_CoreBar.OptionButton, "LEFT", -spacerHalf, 0)
        button:SetHeight(WorldPVP_CoreBar.OptionButton:GetHeight())
        button:SetWidth(WorldPVP_CoreBar.OptionButton:GetWidth())
        button:SetHitRectInsets(-spacerHalf, -(spacerHalf / 2), -spacerHalf, -spacerHalf)
    end
    --三喵：选项按钮


    --三喵：组队助手按钮

    function NS.InviteHelperToggleOptions()
       if WorldPVP_InviteHelperConfigFrame:IsShown() then
            WorldPVP_InviteHelperConfigFrame:Hide()
        else
            WorldPVP_InviteHelperConfigFrame:Show()
        end
    end

    function NS.InviteHelperOpenMRTRaidGroups()
        local raidGroupsAddon = _G.WIH_RaidGroups

        if raidGroupsAddon and raidGroupsAddon.A and raidGroupsAddon.A.RaidGroups and raidGroupsAddon.A.RaidGroups.options then
            local raidGroupsOptionsFrame = _G["WIH_RaidGroupsOptionsFrame"]
            if raidGroupsOptionsFrame and raidGroupsOptionsFrame:IsShown() then
                raidGroupsOptionsFrame:Hide()
            else
                raidGroupsAddon.Options:Open(raidGroupsAddon.A.RaidGroups.options)
            end
        else
            print("|cffff0000请确保WIH_RaidGroups插件已正确加载")
            RaidNotice_AddMessage(RaidWarningFrame, "|cffff0000请确保WIH_RaidGroups插件已正确加载", ChatTypeInfo["RAID_WARNING"])
        end
    end


    -- 组队助手按钮：仅在 WorldPVP_InviteHelper 已加载时才显示
    if IsAddOnLoaded("WorldPVP_InviteHelper") then
    do
        WorldPVP_CoreBar.InviteHelperButton:ClearAllPoints()
        WorldPVP_CoreBar.InviteHelperButton:SetPoint("RIGHT", WorldPVP_CoreBar.KOSButton, "LEFT", -spacerHalf, 0)
        WorldPVP_CoreBar.InviteHelperButton:SetHeight(WorldPVP_CoreBar.OptionButton:GetHeight())
        WorldPVP_CoreBar.InviteHelperButton:SetWidth(WorldPVP_CoreBar.OptionButton:GetWidth())
        WorldPVP_CoreBar.InviteHelperButton:SetHitRectInsets(-spacerHalf, -(spacerHalf / 2), -spacerHalf, -spacerHalf)
        WorldPVP_CoreBar.InviteHelperButton:GetNormalTexture():SetVertexColor(0.8, 0.5, 0) -- 0.9, 0.6, 0
        WorldPVP_CoreBar.InviteHelperButton:GetHighlightTexture():SetVertexColor(1, 0.65, 0)

        WorldPVP_CoreBar.InviteHelperButton:SetScript(
        "OnEnter",
            function()
                WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar.InviteHelperButton, "ANCHOR_TOPLEFT")
                WorldPVP_CoreTooltip:AddLine(L["组队助手"])
                if not IsAddOnLoaded("WorldPVP_InviteHelper") then
                    WorldPVP_CoreTooltip:AddLine("|cffff0000" .. L["需要加载插件 WorldPVP_InviteHelper"] .. "|r")
                end
                local raidGroupsAddon = _G.WIH_RaidGroups
                if not raidGroupsAddon then
                    WorldPVP_CoreTooltip:AddLine("|cffff0000" .. L["需要加载插件 RaidGroups"] .. "|r")
                end
                WorldPVP_CoreTooltip:Show()
            end
        )
        WorldPVP_CoreBar.InviteHelperButton:SetScript(
        "OnLeave",
            function()
                WorldPVP_CoreTooltip:Hide()
            end
        )
        WorldPVP_CoreBar.InviteHelperButton:SetScript(
        "OnMouseDown",
            function(self, button)
                if button == "LeftButton" then
                    if not IsAddOnLoaded("WorldPVP_InviteHelper") then
                        print("|cffff0000" .. L["需要加载插件 WorldPVP_InviteHelper"])
                        RaidNotice_AddMessage(RaidWarningFrame, "|cffff0000" .. L["需要加载插件 WorldPVP_InviteHelper"], ChatTypeInfo["RAID_WARNING"])
                    else
                        NS.InviteHelperToggleOptions()
                    end
                elseif button == "RightButton" then
                    local raidGroupsAddon = _G.WIH_RaidGroups
                    if not raidGroupsAddon then
                        print("|cffff0000" .. L["需要加载插件 RaidGroups"])
                        RaidNotice_AddMessage(RaidWarningFrame, "|cffff0000" .. L["需要加载插件 RaidGroups"], ChatTypeInfo["RAID_WARNING"])
                    else
                        NS.InviteHelperOpenMRTRaidGroups()
                    end
                end
            end
        )
    end
    else
        WorldPVP_CoreBar.InviteHelperButton:Hide()
    end  -- IsAddOnLoaded("WorldPVP_InviteHelper")
    --三喵：组队助手按钮





    --> Set CoreBar insets
    local insetValue = Round((WorldPVP_CoreBar.ExpanderButton:GetWidth() * 2) + (spacerHalf * 3))
    insetValue = insetValue or 40
    WorldPVP_CoreBar:SetHitRectInsets(0, insetValue, 0, 0)

    -- : Status Highlight
    local highlightColor = "lightGrey"
    WorldPVP_CoreBar.StatusHeader.Highlight.grad:SetGradient(
    "HORIZONTAL",
        CreateColor(
            NS.ColorsLUT[highlightColor].r,
            NS.ColorsLUT[highlightColor].g,
            NS.ColorsLUT[highlightColor].b,
            0
        ),
        CreateColor(
            NS.ColorsLUT[highlightColor].r,
            NS.ColorsLUT[highlightColor].g,
            NS.ColorsLUT[highlightColor].b,
            0.4
       )
    )

    ----- 三喵：优化Highlight定位

    WorldPVP_CoreBar.StatusHeader.Highlight.grad:ClearAllPoints()
    WorldPVP_CoreBar.StatusHeader.Highlight.grad:SetPoint("TOP", WorldPVP_CoreBar, "TOP", 0, -1)
    WorldPVP_CoreBar.StatusHeader.Highlight.grad:SetPoint("BOTTOM", WorldPVP_CoreBar, "BOTTOM", 0, 1)
    WorldPVP_CoreBar.StatusHeader.Highlight.grad:SetPoint("LEFT", WorldPVP_CoreBar, "LEFT")
    WorldPVP_CoreBar.StatusHeader.Highlight.grad:SetPoint("RIGHT", WorldPVP_CoreBar.Separator, "CENTER")
    WorldPVP_CoreBar.StatusHeader.Highlight.grad:SetGradient(
    "HORIZONTAL",
        CreateColor(
            NS.ColorsLUT[highlightColor].r,
            NS.ColorsLUT[highlightColor].g,
            NS.ColorsLUT[highlightColor].b,
            0.4
        ),
        CreateColor(
            NS.ColorsLUT[highlightColor].r,
            NS.ColorsLUT[highlightColor].g,
            NS.ColorsLUT[highlightColor].b,
            0
        )
    )
    WorldPVP_CoreBar.StatusHeader.Highlight.grad2:ClearAllPoints()
    WorldPVP_CoreBar.StatusHeader.Highlight.grad2:SetPoint("TOP", WorldPVP_CoreBar, "TOP", 0, -1)
    WorldPVP_CoreBar.StatusHeader.Highlight.grad2:SetPoint("BOTTOM", WorldPVP_CoreBar, "BOTTOM", 0, 1)
    WorldPVP_CoreBar.StatusHeader.Highlight.grad2:SetPoint("LEFT", WorldPVP_CoreBar.Separator, "CENTER")
    WorldPVP_CoreBar.StatusHeader.Highlight.grad2:SetPoint("RIGHT", WorldPVP_CoreBar, "RIGHT")

    --|> CORE FRAME
    local minWidth = NS.CoreUI.CalculateMinimumWidth()
    local minHeight = NS.Options.Bars.RowHeight + NS.Options.Frames.Header.Height
    local maxHeight = ((NS.Options.Bars.RowHeight + NS.Options.Bars.VerticalSpacing) * NS.Options.Bars.MaxNumBars) + NS.Options.Frames.Header.Height - 1
    
    if WorldPVP_CoreFrame.SetResizeBounds then -- WoW 10.0
        WorldPVP_CoreFrame:SetResizeBounds(minWidth, minHeight)
        WorldPVP_CoreFrame:SetResizeBounds(minWidth, 1, 600, maxHeight)
    else
        WorldPVP_CoreFrame:SetMinResize(minWidth, minHeight)
        WorldPVP_CoreFrame:SetMaxResize(600, maxHeight)
    end

    WorldPVP_CoreFrame:EnableMouse(false)

    --> Scroll Frame
    do
        WorldPVP_CoreFrame.ScrollFrame.BG:SetVertexColor(
        NS.Options.Frames.BackgroundColor.r,
            NS.Options.Frames.BackgroundColor.g,
            NS.Options.Frames.BackgroundColor.b
        )
        WorldPVP_CoreFrame.ScrollFrame.BG:SetAlpha(NS.Options.Frames.BackgroundColor.a)
        WorldPVP_CoreFrame.ScrollFrame:SetPoint(
        "TOP",
            WorldPVP_CoreFrame,
            "TOP",
            0,
            -NS.Options.Frames.Header.Height + NS.Options.Frames.BorderSize
        )
        WorldPVP_CoreFrame.ScrollFrame:EnableMouse(false)

        -- : ScrollFrame: On Mouse Wheel
        WorldPVP_CoreFrame.ScrollFrame:SetScript(
        "OnMouseWheel",
            function(_, value)
                AdustScrollOffset(value)
            end
        )

        -- : ListFrame - (ScrollFrame's Scroll Child)
        WorldPVP_CoreFrame.ScrollFrame.ListFrame:ClearAllPoints()
        WorldPVP_CoreFrame.ScrollFrame.ListFrame:SetPoint("CENTER", WorldPVP_CoreFrame.ScrollFrame, "CENTER")
        WorldPVP_CoreFrame.ScrollFrame.ListFrame:SetPoint(
        "TOP",
            WorldPVP_CoreFrame,
            "TOP",
            0,
            -NS.Options.Frames.Header.Height
        )
        WorldPVP_CoreFrame.ScrollFrame.ListFrame:SetWidth(WorldPVP_CoreFrame.ScrollFrame:GetWidth())
        WorldPVP_CoreFrame.ScrollFrame.ListFrame:SetHeight(NS.Options.Frames.List.Height)

        -- : Set ListFrame as scroll child to ScrollFrame
        WorldPVP_CoreFrame.ScrollFrame:SetScrollChild(WorldPVP_CoreFrame.ScrollFrame.ListFrame)
    end

    --> Resize BottomRight
    do
        WorldPVP_CoreFrame.ResizeBottomRight:GetNormalTexture():SetVertexColor(1, 1, 1, 0.1)
        WorldPVP_CoreFrame.ResizeBottomRight:GetHighlightTexture():SetVertexColor(1, 0.8, 0, 1)

        -- : OnMouseDown
        WorldPVP_CoreFrame.ResizeBottomRight:SetScript(
        "OnMouseDown",
            function()
                if (not NS.Options.Window.Locked) then
                    WorldPVP_CoreFrame.resizing = true
                    WorldPVP_CoreFrame:StartSizing("BOTTOMRIGHT")
                elseif NS.Options.Window.Locked then
                    NS.CoreUI.SetIcon("lock")
                end
            end
        )

        -- : OnMouseUp
        WorldPVP_CoreFrame.ResizeBottomRight:SetScript(
        "OnMouseUp",
            function(_, button)
                if (button == "LeftButton") then
                    if not NS.Options.Window.Locked then
                        if WorldPVP_CoreFrame.resizing then
                            WorldPVP_CoreFrame:StopMovingOrSizing()
                            WorldPVP_CoreFrame.resizing = nil
                            NS.SaveCoreFramePosition()
                            NS.SetCoreFramePosition()
                            SnapHeightToBars()
                        end
                        NS.RefreshCurrentList()
                    end
                end
            end
        )
    end

    --> Resize BottomLeft
    do
        WorldPVP_CoreFrame.ResizeBottomLeft:GetNormalTexture():SetVertexColor(1, 1, 1, 0.1)
        WorldPVP_CoreFrame.ResizeBottomLeft:GetHighlightTexture():SetVertexColor(1, 0.8, 0, 1)
        WorldPVP_CoreFrame.ResizeBottomLeft:GetNormalTexture():SetTexCoord(1, 0, 0, 1)
        WorldPVP_CoreFrame.ResizeBottomLeft:GetHighlightTexture():SetTexCoord(1, 0, 0, 1)

        -- : OnMouseDown
        WorldPVP_CoreFrame.ResizeBottomLeft:SetScript(
        "OnMouseDown",
            function(_, button)
                if (not NS.Options.Window.Locked) and button == "LeftButton" then
                    WorldPVP_CoreFrame.resizing = true
                    WorldPVP_CoreFrame:StartSizing("BOTTOMLEFT")
                elseif NS.Options.Window.Locked then
                    NS.CoreUI.SetIcon("lock")
                end
            end
        )

        -- : OnMouseUp
        WorldPVP_CoreFrame.ResizeBottomLeft:SetScript(
        "OnMouseUp",
            function(_, button)
                if (button == "LeftButton") then
                    if not NS.Options.Window.Locked then
                        SnapHeightToBars()
                        if WorldPVP_CoreFrame.resizing then
                            WorldPVP_CoreFrame:StopMovingOrSizing()
                            WorldPVP_CoreFrame.resizing = nil
                            NS.SaveCoreFramePosition()
                            NS.SetCoreFramePosition()
                            NS.AutoResize()
                        end
                        NS.RefreshCurrentList()
                    end
                end
            end
        )
    end

    -- : AFTER SETUP
    WorldPVP_CoreFrame:SetScale(NS.Options.Frames.Scale)
    
    -- 确保窗口宽度不小于最小宽度
    NS.CoreUI.EnsureMinimumWidth()
end

--> Targeted Icon
-----------------------------------------------------------
local function BuildTargetedIcon()
    -- : Outer Icon Frame
    WorldPVP_CoreFrame.OuterIconFrame = WorldPVP_CoreFrame.OuterIconFrame or CreateFrame("Frame", nil, WorldPVP_CoreFrame)
    WorldPVP_CoreFrame.OuterIconFrame:SetPoint("TOPLEFT", WorldPVP_CoreFrame, "TOPLEFT", -NS.Options.Bars.RowHeight, 0)
    WorldPVP_CoreFrame.OuterIconFrame:SetPoint(
    "BOTTOMRIGHT",
        WorldPVP_CoreFrame,
        "BOTTOMRIGHT",
        NS.Options.Bars.RowHeight,
        0
    )
    WorldPVP_CoreFrame.OuterIconFrame:SetClipsChildren(true)
    -- : Targeted Icon
    WorldPVP_CoreFrame.TargetedIcon = WorldPVP_CoreFrame.TargetedIcon or WorldPVP_CoreFrame.OuterIconFrame:CreateTexture(nil, "OVERLAY")
    WorldPVP_CoreFrame.TargetedIcon:SetTexture("Interface/Addons/WeizForever/Media/Buttons/target.tga") -- 64x64 image
    WorldPVP_CoreFrame.TargetedIcon:SetSize(
    Round(NS.Options.Bars.RowHeight - (NS.Options.Bars.RowHeight / 6)),
        Round(NS.Options.Bars.RowHeight - (NS.Options.Bars.RowHeight / 6))
    )
    WorldPVP_CoreFrame.TargetedIcon:Hide()
end

--> Initialize
-----------------------------------------------------------
local initializing = false
local initialized = false
function NS.CoreUI.Initialize()
    if initializing then
        return
    end
    if initialized then
        WorldPVP_CoreFrame:StopAnimating()
        WorldPVP_CoreBar:StopAnimating()
    else
        initialized = true
    end
    do
        CoreBarInit()
        BuildTargetedIcon()
        NS.CoreUI.BuildBars()
        NS.SetCoreFramePosition()
        NS.ManageBarsDisplayed()
        NS.RefreshCurrentList()
        NS.UpdateNearbyCount()
        SnapHeightToBars()
        NS.CoreUI.ChangeTargetIcon()
        --> Apply Colors
        WorldPVP_CoreFrame.ScrollFrame.BG:SetVertexColor(
        NS.Options.Frames.BackgroundColor.r,
            NS.Options.Frames.BackgroundColor.g,
            NS.Options.Frames.BackgroundColor.b
        )
        WorldPVP_CoreFrame.ScrollFrame.BG:SetAlpha(NS.Options.Frames.BackgroundColor.a)
        WorldPVP_CoreBar.BG:SetVertexColor(
        NS.Options.Frames.Header.BackgroundColor.r,
            NS.Options.Frames.Header.BackgroundColor.g,
            NS.Options.Frames.Header.BackgroundColor.b
        )
        WorldPVP_CoreBar.BG:SetAlpha(NS.Options.Frames.Header.BackgroundColor.a)
        
        NS.CoreUI.UpdateBorderColor()
        
        --> Set expander button rotation based on collapsed state
        if WorldPVP_CoreBar.ExpanderButton then
            if NS.Options.Window.Collapsed then
                WorldPVP_CoreBar.ExpanderButton.textureRotation = 3.14159  -- 折叠状态：旋转180度
            else
                WorldPVP_CoreBar.ExpanderButton.textureRotation = 0  -- 展开状态：不旋转
            end
            -- 立即应用旋转
            WorldPVP_CoreBar.ExpanderButton:GetNormalTexture():SetRotation(WorldPVP_CoreBar.ExpanderButton.textureRotation)
            WorldPVP_CoreBar.ExpanderButton:GetHighlightTexture():SetRotation(WorldPVP_CoreBar.ExpanderButton.textureRotation)
        end
    end
    initializing = false
end

--> Update Border Color
-----------------------------------------------------------
function NS.CoreUI.UpdateBorderColor()
    if not NS.Options.Frames.BorderColor then
        return
    end
    
    local r = NS.Options.Frames.BorderColor.r
    local g = NS.Options.Frames.BorderColor.g
    local b = NS.Options.Frames.BorderColor.b
    local a = NS.Options.Frames.BorderColor.a
    
    -- Update main window borders
    if WorldPVP_CoreFrame.ScrollFrame.BorderLeft then
        WorldPVP_CoreFrame.ScrollFrame.BorderLeft:SetColorTexture(r, g, b, a)
    end
    if WorldPVP_CoreFrame.ScrollFrame.BorderRight then
        WorldPVP_CoreFrame.ScrollFrame.BorderRight:SetColorTexture(r, g, b, a)
    end
    if WorldPVP_CoreFrame.ScrollFrame.BorderBottom then
        WorldPVP_CoreFrame.ScrollFrame.BorderBottom:SetColorTexture(r, g, b, a)
    end
    
    -- Update title bar borders
    if WorldPVP_CoreBar.BorderLeft then
        WorldPVP_CoreBar.BorderLeft:SetColorTexture(r, g, b, a)
    end
    if WorldPVP_CoreBar.BorderRight then
        WorldPVP_CoreBar.BorderRight:SetColorTexture(r, g, b, a)
    end
    if WorldPVP_CoreBar.BorderTop then
        WorldPVP_CoreBar.BorderTop:SetColorTexture(r, g, b, a)
    end
    if WorldPVP_CoreBar.BorderBottom then
        WorldPVP_CoreBar.BorderBottom:SetColorTexture(r, g, b, a)
    end
end

---------------------------------------------------------------------------------------------------
--|> Functions
---------------------------------------------------------------------------------------------------

--> Calculate Minimum Width
-----------------------------------------------------------
function NS.CoreUI.CalculateMinimumWidth()
    -- 根据游戏版本确定最大职业数量
    local buildVersion = select(4, GetBuildInfo()) or 0
    local maxClassCount
    
    -- 熊猫人怀旧服 (50000+): 11个职业
    if buildVersion >= 50000 then
        maxClassCount = 11
    -- 泰坦时光服 (30000-49999): 10个职业
    elseif buildVersion >= 30000 then
        maxClassCount = 10
    -- 经典60怀旧服 (10000-29999): 9个职业
    elseif buildVersion >= 10000 then
        maxClassCount = 9
    else
        -- 默认使用熊猫人怀旧服作为后备
        maxClassCount = 11
    end
    
    -- 获取基准尺寸（职业方块尺寸）
    local baseSize = WorldPVP_CoreBar.ClassCount and WorldPVP_CoreBar.ClassCount:GetHeight() or 20
    local spacing = baseSize / 6  -- 间隔为1/6个方块尺寸  -- 还有nearbylist中设置宽度的原始位置
    
    -- 计算左侧元素的宽度：状态图标 + 分隔符 + 标题文字 + 边距
    local leftElementsWidth = 0
    if WorldPVP_CoreBar.StatusIcon then
        leftElementsWidth = leftElementsWidth + WorldPVP_CoreBar.StatusIcon:GetWidth()
    end
    -- if WorldPVP_CoreBar.Separator then
    --     leftElementsWidth = leftElementsWidth + WorldPVP_CoreBar.Separator:GetWidth()
    -- end
    if WorldPVP_CoreBar.Title then
        leftElementsWidth = leftElementsWidth + WorldPVP_CoreBar.Title:GetWidth()
    end
    
    -- 如果左侧元素宽度计算失败，使用基于方块尺寸的默认值
    if leftElementsWidth <= 0 then
        leftElementsWidth = baseSize * 1.2  -- 大约1.2个方块宽度
    end
    
    -- 计算最小宽度：左侧元素 + 职业方块区域
    local classBlocksWidth = (maxClassCount * (baseSize + spacing))-- + (baseSize / 2)
    local minWidth = leftElementsWidth + classBlocksWidth + spacing
    
    return minWidth
end

--> Ensure Minimum Width
-----------------------------------------------------------
function NS.CoreUI.EnsureMinimumWidth()
    local currentWidth = WorldPVP_CoreFrame:GetWidth()
    local minWidth = NS.CoreUI.CalculateMinimumWidth()
    
    if currentWidth < minWidth then
        WorldPVP_CoreFrame:SetWidth(minWidth)
        NS.SaveCoreFramePosition()
    end
end

--> Change Target Icon
-----------------------------------------------------------
local lastRowSelected = nil
local GUID
function NS.CoreUI.ChangeTargetIcon()
    if not WorldPVP_CoreFrame then
        return
    end
    if NS.Options.Window.Collapsed then
        return
    end
    if not WorldPVP_CoreFrame.TargetedIcon then
        return
    end
    -- 16001：污染执行下 UnitGUID 返回 secret string，用它索引 PlayersOnBars 会报错，
    -- secret 时按"未选中目标"处理，隐藏指示图标
    GUID = UnitGUID("target")
    if issecretvalue and issecretvalue(GUID) then
        GUID = nil
    end
    if GUID and NS.PlayersOnBars[GUID] then
        if WorldPVP_CoreFrame:GetLeft() < 8 then
            WorldPVP_CoreFrame.TargetedIcon:SetRotation(3.14159)
            WorldPVP_CoreFrame.TargetedIcon:ClearAllPoints()
            WorldPVP_CoreFrame.TargetedIcon:SetPoint(
            "LEFT",
                NS.CoreUI.Bar[NS.PlayersOnBars[GUID]],
                "RIGHT",
                -(NS.Options.Frames.BorderSize),
                0
            )
        else
            WorldPVP_CoreFrame.TargetedIcon:SetRotation(0)
            WorldPVP_CoreFrame.TargetedIcon:ClearAllPoints()
            WorldPVP_CoreFrame.TargetedIcon:SetPoint(
            "RIGHT",
                NS.CoreUI.Bar[NS.PlayersOnBars[GUID]],
                "LEFT",
                NS.Options.Frames.BorderSize,
                0
            )
        end
        WorldPVP_CoreFrame.TargetedIcon:Show()
        if lastRowSelected then
            NS.CoreUI.Bar[lastRowSelected]:SetStatusBarTexture(SM:Fetch("statusbar", NS.Options.Bars.Texture))
        end
        NS.CoreUI.Bar[NS.PlayersOnBars[GUID]]:SetStatusBarTexture(SM:Fetch("statusbar", NS.Options.Bars.BarSolid))
        lastRowSelected = NS.PlayersOnBars[GUID] or nil
    else
        WorldPVP_CoreFrame.TargetedIcon:Hide()
        if lastRowSelected then
            NS.CoreUI.Bar[lastRowSelected]:SetStatusBarTexture(SM:Fetch("statusbar", NS.Options.Bars.Texture))
        end
    end
end

--> Window: Set Window Settings
-----------------------------------------------------------
function NS.SetWindowSettings()
    -- Double check everything is loaded,, targeticon is pretty much last
    -- TODO: make proper event loading so this isn't needed
    if not WorldPVP_CoreFrame.TargetedIcon then
        return
    end
    if not InCombatLockdown() then
        if NS.Options.Addon.Enabled and NS.Options.Window.Visible then
            WorldPVP_CoreFrame:Show()
            if not NS.Options.Window.Collapsed then
                NS.CoreUI.ExpandFrame()
            else
                NS.CoreUI.CollapseFrame()
            end
            if NS.Options.Frames.AutoResize then
                NS.AutoResize()
            end
        else
            WorldPVP_CoreFrame:Hide()
        end
    end
end

--> Set Icon
-----------------------------------------------------------
function NS.CoreUI.SetIcon(icon)
    if not icon then
        return
    end
    if NS.IconLUT[icon] then
        WorldPVP_CoreBar.StatusIcon.StateGlyph:SetTextColor(1, 1, 1)
        WorldPVP_CoreBar.StatusIcon.StateGlyph:SetText(NS.IconLUT[icon])
        WorldPVP_CoreBar.StatusIconNotice:Stop()
        WorldPVP_CoreBar.StatusIconNotice:Play()
    end
end

--> Toggle Pin
-----------------------------------------------------------
function NS.CoreUI.TogglePin()
    if NS.Options.Window.Locked then
        NS.CoreUI.SetIcon("lock")
        return
    end
    if NS.Options.Window.Pinned then
        NS.CoreUI.SetIcon("unpin")
        NS.Options.Window.Pinned = false
        WorldPVP_CoreBar:SetMovable(true)
    else
        NS.CoreUI.SetIcon("pin")
        NS.Options.Window.Pinned = true
        WorldPVP_CoreBar:SetMovable(false)
    end
end

--> Toggle Lock
-----------------------------------------------------------
function NS.CoreUI.ToggleLock()
    if NS.Options.Window.Locked then
        NS.CoreUI.SetIcon("unlock")
        NS.Options.Window.Locked = false
        WorldPVP_CoreBar:SetMovable(true)
        if not NS.Options.Window.Collapsed then
            WorldPVP_CoreFrame.ResizeBottomLeft:Show()
            WorldPVP_CoreFrame.ResizeBottomRight:Show()
        end
    else
        NS.CoreUI.SetIcon("lock")
        NS.Options.Window.Locked = true
        NS.Options.Window.Pinned = false
        WorldPVP_CoreBar:SetMovable(false)
        WorldPVP_CoreFrame.ResizeBottomLeft:Hide()
        WorldPVP_CoreFrame.ResizeBottomRight:Hide()
    end
end

--> Collapse Frame
-----------------------------------------------------------
function NS.CoreUI.CollapseFrame()
    WorldPVP_CoreFrame:SetClampedToScreen(false)
    WorldPVP_CoreFrame.ScrollFrame:Hide()
    WorldPVP_CoreFrame.ResizeBottomLeft:Hide()
    WorldPVP_CoreFrame.ResizeBottomRight:Hide()
    NS.Options.Window.Collapsed = true
    WorldPVP_CoreFrame.CollapsedHeight = WorldPVP_CoreFrame:GetHeight()
    NS.Options.Frames.Height = WorldPVP_CoreFrame:GetHeight()
    WorldPVP_CoreFrame.TargetedIcon:Hide()
end

--> Expand Frame
-----------------------------------------------------------
function NS.CoreUI.ExpandFrame()
    WorldPVP_CoreFrame:SetClampedToScreen(true)
    WorldPVP_CoreFrame.ScrollFrame:Show()
    WorldPVP_CoreFrame:SetHeight(NS.Options.Frames.Height)
    WorldPVP_CoreFrame.ResizeBottomLeft:Show()
    WorldPVP_CoreFrame.ResizeBottomRight:Show()
    NS.Options.Window.Collapsed = false
    NS.CoreUI.ChangeTargetIcon()
end

--> Combat Start
-----------------------------------------------------------
function NS.CoreUI.CombatStart()
    NS.CoreUI.SetStatusIconColor(NS.ColorsLUT["InCombat"].r, NS.ColorsLUT["InCombat"].g, NS.ColorsLUT["InCombat"].b)
end

--> Combat End
-----------------------------------------------------------
function NS.CoreUI.CombatEnd()
    NS.CoreUI.SetStatusIconColor(
    NS.ColorsLUT["OutOfCombat"].r,
        NS.ColorsLUT["OutOfCombat"].g,
        NS.ColorsLUT["OutOfCombat"].b
    )
    C_Timer_After(
    3,
        function()
            if not InCombatLockdown() then
                NS.CoreUI.SetStatusIconColor(NS.ColorsLUT["addon"].r, NS.ColorsLUT["addon"].g, NS.ColorsLUT["addon"].b)
            end
        end
    )
end

--> Set Status Icon Color
-----------------------------------------------------------
function NS.CoreUI.SetStatusIconColor(r, g, b)
    WorldPVP_CoreBar.StatusIcon.AddonIconHighlight:SetVertexColor(r, g, b)
end

--> Flash Title Bar
-----------------------------------------------------------
function NS.CoreUI.FlashTitleBar(color)
    if NS.ColorsLUT[color] then
        WorldPVP_CoreBar.StatusHeader.Highlight.grad:SetGradient(         --三喵：格式化增加CreateColor，修复锁定主窗口之后，移动主窗口会报错。
        "HORIZONTAL",
            CreateColor(
                NS.ColorsLUT[color].r,
                NS.ColorsLUT[color].g,
                NS.ColorsLUT[color].b,
                0
            ),
            CreateColor(
                NS.ColorsLUT[color].r,
                NS.ColorsLUT[color].g,
                NS.ColorsLUT[color].b,
                0.4
            )
        )
        WorldPVP_CoreBar.StatusHeader.Highlight.grad2:SetGradient(
        "HORIZONTAL",
            CreateColor(
                NS.ColorsLUT[color].r,
                NS.ColorsLUT[color].g,
                NS.ColorsLUT[color].b,
                0
            ),
            CreateColor(
                NS.ColorsLUT[color].r,
                NS.ColorsLUT[color].g,
                NS.ColorsLUT[color].b,
                0.4
            )
        )
        if WorldPVP_CoreBar.HeaderFlash:IsPlaying() then
            WorldPVP_CoreBar.HeaderFlash:Restart()
        else
            WorldPVP_CoreBar.HeaderFlash:Play()
        end
    else
        if WorldPVP_CoreBar.HeaderFlash:IsPlaying() then
            WorldPVP_CoreBar.HeaderFlash:Restart()
        else
            WorldPVP_CoreBar.HeaderFlash:Play()
        end
    end
end

--> Auto-Resize
-----------------------------------------------------------
function NS.AutoResize()
    if not NS.Options.Frames.AutoResize then
        return
    end
    if WorldPVP_CoreFrame.resizing then
        return
    end
    local count = NS.NearbyCount or 0
    --: Get # players

    if NS.NearbyCount > NS.Options.Bars.MaxNumBars then
        count = NS.Options.Bars.MaxNumBars
    end
    --: Collapse/Expand
    if count == 0 and not NS.Options.Window.Collapsed then
        NS.CoreUI.CollapseFrame()
    elseif count > 0 and NS.Options.Window.Collapsed then
        NS.CoreUI.ExpandFrame()
    end
    if count == 0 then
        count = 1
    end
    WorldPVP_CoreFrame:SetHeight(
    (count * (NS.Options.Bars.RowHeight + NS.Options.Bars.VerticalSpacing)) + NS.Options.Frames.Header.Height
    )
    SnapHeightToBars()
end
