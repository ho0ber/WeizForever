---------------------------------------------------------------------------------------------------
--|> Core UI: Utils
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local gsub = gsub
local string_find = string.find
local WrapTextInColorCode = WrapTextInColorCode
local GetClassColor = GetClassColor
local select = select

--> GET Frame Position <---------------------------------------------
-- 获取窗口的屏幕位置和尺寸信息
-- @param frame 要获取信息的窗口框架
-- @return left, top, width, height, scale, anchorPoint
local function GetFramePosition(frame)
    if frame then
        local s = frame:GetScale()
        -- 计算屏幕坐标：窗口坐标乘以缩放比例
        local left, top = frame:GetLeft() * s, frame:GetTop() * s
        -- 获取实际尺寸（不乘以缩放比例，避免浮点精度累积错误）
        local w, h = frame:GetWidth(), frame:GetHeight()
        return left, top, w, h, s, "TOPLEFT"
    else
        return nil
    end
end

--> SAVE Core Position <---------------------------------------------
function NS.SaveCoreFramePosition()
    NS.Options.Frames.X, NS.Options.Frames.Y, NS.Options.Frames.Width, _, NS.Options.Frames.Scale, NS.Options.Frames.Point = GetFramePosition(WorldPVP_CoreFrame)
    NS.Options.Frames.Height = WorldPVP_CoreFrame:GetHeight()
    NS.Options.Frames.List.Height = WorldPVP_CoreFrame.ScrollFrame.ListFrame:GetHeight()
end

--> SET Core Position <----------------------------------------------
-- 设置主窗口的位置、尺寸和缩放比例
-- 修复了v17.5之前拖动窗口时尺寸变化的问题
function NS.SetCoreFramePosition()
    WorldPVP_CoreFrame:ClearAllPoints()
    -- 先设置缩放比例，避免尺寸计算错误
    WorldPVP_CoreFrame:SetScale(NS.Options.Frames.Scale)
    
    -- 只在首次初始化时（位置为空）才获取位置信息
    -- 避免重复调用GetFramePosition导致浮点精度累积错误
    if (not NS.Options.Frames.X) or (not NS.Options.Frames.Y) then
        WorldPVP_CoreFrame:SetPoint("CENTER", UIParent)
        NS.Options.Frames.X,
            NS.Options.Frames.Y,
            NS.Options.Frames.Width,
            _,
            NS.Options.Frames.Scale,
            NS.Options.Frames.Point = GetFramePosition(WorldPVP_CoreFrame)
    end
    
    -- 如果宽度为空或无效，使用默认值
    -- 防止因配置损坏导致窗口显示异常
    if not NS.Options.Frames.Width or NS.Options.Frames.Width <= 0 then
        NS.Options.Frames.Width = 400  -- 恢复默认宽度
    end
    
    -- 设置窗口尺寸（使用实际尺寸，不涉及缩放）
    WorldPVP_CoreFrame:SetHeight(NS.Options.Frames.Height)
    WorldPVP_CoreFrame:SetWidth(NS.Options.Frames.Width)
    
    -- 设置窗口位置，将屏幕坐标除以缩放比例得到正确的窗口坐标
    WorldPVP_CoreFrame:SetPoint(
    NS.Options.Frames.Point or "TOPLEFT",
        UIParent,
        "BOTTOMLEFT",
        NS.Options.Frames.X / NS.Options.Frames.Scale,
        NS.Options.Frames.Y / NS.Options.Frames.Scale
    )
end

--> Format Player Name Only <----------------------------------------
function NS.FormatPlayerNameOnly(playerName)
    local charName =
    WrapTextInColorCode(gsub(playerName, "-(.*)", ""), select(4, GetClassColor(NS.PlayerDB[playerName].C)))
    if not string_find(playerName, NS.PlayerRealm) then
        charName = charName .. "|cFFFF00CC*|r"
    end
    return charName
end

--> Format Player Name And Realm <-----------------------------------
function NS.FormatPlayerNameAndRealm(playerName, GUID)
    if (not playerName) or (not GUID) then
        return "???"
    end

    local charNameAndRealm

    if NS.PlayerDB[playerName] then
        charNameAndRealm = WrapTextInColorCode(gsub(playerName, "-(.*)", ""), select(4, GetClassColor(NS.PlayerDB[playerName].C)))
        charNameAndRealm = charNameAndRealm .. " |cffbbbbbb-|r " .. NS.ColorsLUT["realm"]:WrapTextInColorCode(gsub(playerName, "^(.*-)", ""))
    else
        charNameAndRealm = WrapTextInColorCode(
        gsub(playerName, "-(.*)", ""),
            select(4, GetClassColor(NS.PlayerDB[NS.PlayerActiveCache[GUID].Name].C))
        )
        charNameAndRealm = charNameAndRealm ..
            " |cffbbbbbb-|r " ..
            NS.ColorsLUT["realm"]:WrapTextInColorCode(gsub(NS.PlayerActiveCache[GUID].Name, "^(.*-)", ""))
    end
    return charNameAndRealm
end

--> Scale Main Window <----------------------------------------------
function NS.ScaleMainWindow()
    WorldPVP_CoreFrame:SetScale(NS.Options.Frames.Scale)
    NS.SaveCoreFramePosition()
end
