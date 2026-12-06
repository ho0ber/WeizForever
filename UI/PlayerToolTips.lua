---------------------------------------------------------------------------------------------------
--|> Player ToolTip
-- 📌 Detailed tooltips for player bars
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local WrapTextInColorCode = WrapTextInColorCode
local GetClassColor = GetClassColor
local select = select
local strsplit = strsplit
local gsub = gsub

--: Localize
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

local roleIcons = {
  ["TANK"] = "|TInterface/Addons/WeizForever/Media/Roles/tank.tga:0|t",
  ["DAMAGER"] = "|TInterface/Addons/WeizForever/Media/Roles/damager.tga:0|t",
  ["HEALER"] = "|TInterface/Addons/WeizForever/Media/Roles/healer.tga:0|t",
  ["UNKNOWN"] = "|TInterface/Addons/WeizForever/Media/Roles/unknown.tga:0|t"
}

--> Show Player Tooltip <--------------------------------------------
function NS.ShowPlayerTooltip(GUID)
    if not NS.Options.Frames.PlayerTooltips then
        NS.HidePlayerTooltip()
        return
    end
    if GUID and NS.PlayerActiveCache[GUID] then
        -- Get player info

        local fullName = NS.PlayerActiveCache[GUID].Name
        -- 安全检查：PlayerDB中可能没有该玩家的记录
        if not NS.PlayerDB[fullName] then
            return
        end
        local name, realmName = strsplit("-", fullName)
        local formattedName = NS.PlayerActiveCache[GUID].displayName
        formattedName = gsub(formattedName, "-(.*)", "")
        NS.PlayerActiveCache[GUID].displayName = formattedName
        local class = NS.PlayerDB[fullName].C
        local estimated = NS.PlayerDB[fullName].E
        local race = NS.PlayerDB[fullName].RC or nil
        local level = NS.FormatLevelString(estimated, NS.PlayerDB[fullName].L)

        -- Realm -- 三喵：更改if，为了避免realName - nil valua报错
        local realm
        if realmName == nil then
            realm = "   "
        elseif realmName == NS.Player.FromSubRealm then
            realm = "|cff75e6ff" .. NS.Player.FromSubRealm .. "|r" -- blue for same realm
        else
            realm = "|cFFFF00CC" .. realmName .. "|r" -- bright purple for other realms
        end

        -- Guild
        local guild = NS.PlayerActiveCache[GUID].displayGuild or NS.PlayerDB[fullName].G or nil
        if (not guild) --[[and (not estimated)]] then --三喵：不用estimated了
            guild = "|c44999999" .. L["(未加入公会)"] .. "|r "
        elseif not guild then
            guild = nil
        elseif guild then
            guild = "|cffe3fff3[" .. guild .. "]|r" --三喵：20260219 公会加括号
        end

        -- Role
        local role = NS.PlayerDB[fullName].RL or nil
        local roleIcon
        if role then
            roleIcon = roleIcons[role]
        else
            roleIcon = nil
        end

        -- Set Tooltip
        WorldPVP_CoreTooltip:SetOwner(WorldPVP_CoreBar)
        WorldPVP_CoreTooltip:ClearAllPoints()
        WorldPVP_CoreTooltip:SetAnchorType("ANCHOR_TOPRIGHT")

        -- : Build Title Left (Name, Level, Role)
        local titleLeft = ""

        -- * Weiz????
        if name == "Weiz" and realmName == "EmeraldDream" then
            titleLeft = "|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:0|t "
        end

        -- * Add Role Icon, if we have one
        if roleIcon then
            titleLeft = titleLeft .. roleIcon .. " "
        end

        -- * KOS check（GetEntry：服务器名不一致时按名字前缀兜底匹配）
        if NS.KOS.GetEntry(fullName) then
            titleLeft = titleLeft ..
                "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t" .. L["KOS玩家"] .. " |cFFFF0040>|r" ..
                WrapTextInColorCode(formattedName .. "|cFFFF0040<|r", select(4, GetClassColor(class)))
        elseif NS.KOS.Guild.IsGuildInKOSList(NS.PlayerActiveCache[GUID].displayGuild, realmName) then
            titleLeft = titleLeft ..
                "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t" .. L["KOS公会"] .. " |cFFFF0040>|r" ..
                WrapTextInColorCode(formattedName .. "|cFFFF0040<|r", select(4, GetClassColor(class)))
        else
            titleLeft = titleLeft .. WrapTextInColorCode(formattedName .. " ", select(4, GetClassColor(class)))
        end

        -- * Level Format
        titleLeft = titleLeft .. "  |cffffffff" .. level .. "|r "

        -- : Build top line
        WorldPVP_CoreTooltip:AddLine(titleLeft)
        if guild then
            WorldPVP_CoreTooltip:AddLine(guild)
        end

        --三喵：20260219 种族和服务器文本，使用doubleline服务器文本右对齐        
        if race == nil then
            WorldPVP_CoreTooltip:AddDoubleLine(L["种族未知"], realm)
        else
            WorldPVP_CoreTooltip:AddDoubleLine(race, realm)
        --[[else
            WorldPVP_CoreTooltip:AddLine("|cffdfe1d0|r" .. realm .. " ")
            ]]
        end

        --[[if estimated then
            WorldPVP_CoreTooltip:AddLine(" |cFFff59f8( )|r")
        end]] -- 三喵：感觉没必要

        WorldPVP_CoreTooltip:Show()
    end
end

--> Hide Player Tooltip <--------------------------------------------
function NS.HidePlayerTooltip()
    WorldPVP_CoreTooltip:Hide()
end
