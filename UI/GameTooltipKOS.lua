---------------------------------------------------------------------------------------------------
--|> GAME TOOLTIP KOS
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local UnitGUID = UnitGUID
local UnitIsPlayer = UnitIsPlayer
local strsplit = strsplit
local issecretvalue = issecretvalue

--> VARIABLES ---------------------------------------------------
local hooked = false

--> HOOK GAME TOOLTIP -------------------------------------------
-- 16001 客户端已移除 GameTooltip 的 OnTooltipSetUnit 脚本处理器，
-- 必须改用 TooltipDataProcessor 的 Unit 类型 PostCall 回调
function NS.HookGameTooltip()
    if hooked then
        return
    end

    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
        NS.KOSGameTooltip(tooltip)
    end)

    hooked = true
end

--> ADD KOS INFO TO GAME TOOLTIP --------------------------------
function NS.KOSGameTooltip(tooltip)
    if not tooltip then
        return
    end

    -- 16001 上 GetUnit 已不可用，用 TooltipUtil 从 tooltipData 取 unit
    -- 世界光标等来源的 unit token 可能是 secret string，传给 UnitIsPlayer 会抛错，
    -- secret 值无法还原为普通字符串，只能静默跳过（本次不显示 KOS 信息）
    local _, unit = TooltipUtil.GetDisplayedUnit(tooltip)
    if not unit or issecretvalue(unit) then
        return
    end
    if not UnitIsPlayer(unit) then
        return
    end
    
    local GUID = UnitGUID(unit)
    if not GUID then
        return
    end
    
    local fullName = NS.PlayerActiveCache[GUID] and NS.PlayerActiveCache[GUID].Name
    local name, realmName
    if fullName then
        name, realmName = strsplit("-", fullName)
    end
    
    local guild = NS.PlayerActiveCache[GUID] and NS.PlayerActiveCache[GUID].displayGuild
    if not guild and fullName and NS.PlayerDB[fullName] then
        guild = NS.PlayerDB[fullName].G
    end
    
    local hasKOSDisplay = false
    local isKOSPlayer = fullName and NS.KOS.GetEntry(fullName) ~= nil
    local isKOSGuild = false
    
    if guild and realmName then
        isKOSGuild = NS.KOS.Guild.IsGuildInKOSList(guild, realmName)
    end
    
    if isKOSPlayer or isKOSGuild then
        --tooltip:AddLine(" ")
        
        if isKOSPlayer then
            tooltip:AddLine("|TInterface/Addons/WeizForever/Media/Icons/kos.tga:14:14:0:-2|t " .. NS.L["KOS玩家"], 1, 0, 0.25)
            local kosInfo = NS.KOS.GetInfo(fullName)
            if kosInfo and kosInfo.reason then
                tooltip:AddLine(kosInfo.reason, 1, 0.82, 0, true)
            end
        end
        
        if isKOSGuild then
            tooltip:AddLine("|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:14:14:0:-2|t " .. NS.L["KOS公会"] .. NS.L["成员"], 0, 1, 0.25)
            local guildReason = NS.KOS.Guild.GetReason(guild)
            if guildReason then
                tooltip:AddLine(guildReason, 1, 0.82, 0, true)
            end
        end
        
        hasKOSDisplay = true
    end
    
    -- 胜负数据显示（仅对敌对玩家显示）
    if NS.Options and NS.Options.KOS and NS.Options.KOS.WinLoseEnabled and NS.Options.KOS.WinLoseShowTooltip then
        if NS.WinLose and NS.WinLose.ShowTooltip and UnitIsEnemy("player", unit) then
            -- -- 添加分隔线
            -- if hasKOSDisplay then
            --     tooltip:AddLine(" ")
            -- end
            NS.WinLose.ShowTooltip(tooltip, unit)
            hasKOSDisplay = true
        end
    end
    
    if hasKOSDisplay then
        tooltip:Show()
    end
end

--> INITIALIZE ---------------------------------------------------
function NS.KOSGameTooltipInit()
    if NS.Options.Frames.KOSGameTooltip then
        NS.HookGameTooltip()
    end
end