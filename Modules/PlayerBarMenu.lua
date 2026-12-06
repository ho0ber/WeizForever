---------------------------------------------------------------------------------------------------
--|> PLAYER BAR MENU
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local gsub = gsub
local GetClassColor = GetClassColor
local WrapTextInColorCode = WrapTextInColorCode
local select = select
local wipe = wipe

--: LOCALIZATION :------------------------
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

local menuPlayerGUID = ""
local info = {}

--> OnLoad <---------------------------------------------------------
function WorldPVP_PlayerBarMenu_OnLoad()
    if not NS.PlayerActiveCache[menuPlayerGUID] then
        return
    end
    -- NAME
    local printedName =
    WrapTextInColorCode(
    gsub(NS.KOS.menuPlayerName, "-(.*)", ""),
        select(4, GetClassColor(NS.PlayerDB[NS.KOS.menuPlayerName].C))
    )
    local printedRealm = gsub(NS.KOS.menuPlayerName, "^(.*-)", "")
    info.text = printedName .. " |cffbbbbbb-|r |cffdddddd" .. printedRealm .. "|r"
    info.notCheckable = 1
    info.notClickable = 1
    info.padding = 0
    info.leftPadding = 0
    UIDropDownMenu_AddButton(info)
    wipe(info)
    
    info.text = ""
    info.notCheckable = 1
    info.notClickable = 1
    info.padding = 0
    info.leftPadding = 0
    UIDropDownMenu_AddButton(info)
    wipe(info)
    
    -- 通报侦测到该玩家
    info.text = "|TInterface/Addons/WeizForever/Media/Icons/speaker_grey.tga:0|t |cff00ff00" .. L["通报"] .. "|r " .. L["侦测到该玩家"]
    info.notCheckable = 1
    info.padding = 0
    info.leftPadding = 0
    info.func = function()
        local plainName = gsub(NS.KOS.menuPlayerName, "-(.*)", "")
        local printedRealm = gsub(NS.KOS.menuPlayerName, "^(.*-)", "")
        local msg = L["侦测到"] .. ":  " .. plainName .. " - " .. printedRealm
        local sendMessage = function(msg)
            -- 1. 副本团队的团队警报
            if IsInInstance() and IsInRaid() then
                local success, err = pcall(SendChatMessage, msg, "INSTANCE_CHAT_WARNING")
                if success then
                    return
                end
                -- 2. 副本团队的团队消息
                success, err = pcall(SendChatMessage, msg, "INSTANCE_CHAT")
                if success then
                    return
                end
            -- 3. 副本小队的小队消息
            elseif IsInInstance() and IsInGroup() then
                local success, err = pcall(SendChatMessage, msg, "INSTANCE_CHAT")
                if success then
                    return
                end
            -- 4. 团队警报
            elseif IsInRaid() then
                local success, err = pcall(SendChatMessage, msg, "RAID_WARNING")
                if success then
                    return
                end
                -- 5. 团队消息
                success, err = pcall(SendChatMessage, msg, "RAID")
                if success then
                    return
                end
            -- 6. 小队消息
            elseif IsInGroup() then
                local success, err = pcall(SendChatMessage, msg, "PARTY")
                if success then
                    return
                end
            end
            -- 7. PrintAddonMessage
            NS.PrintAddonMessage(msg)
        end
        sendMessage(msg)
    end
    UIDropDownMenu_AddButton(info)
    wipe(info)
    
    -- 空行分隔符
    info.text = ""
    info.notCheckable = 1
    info.notClickable = 1
    info.padding = 0
    info.leftPadding = 0
    UIDropDownMenu_AddButton(info)
    wipe(info)
    
    -- KOS TOGGLE
    wipe(info)
    info.text = NS.KOS.SetMenuText(NS.KOS.menuPlayerName)
    info.notCheckable = 1
    info.padding = 0
    info.leftPadding = 0
    info.func = function()
        NS.KOS.ChangeKosStatus(NS.KOS.menuPlayerName)
    end
    UIDropDownMenu_AddButton(info)
    wipe(info)

    -- KOS player reason (WeizForever)
    info.text = NS.KOS.ReasonMenuText(NS.KOS.menuPlayerName)
    info.notCheckable = 1
    info.padding = 0
    info.leftPadding = 0
    info.func = function()
        NS.KOS.AddPlayerWithReason(NS.KOS.menuPlayerName)
    end
    UIDropDownMenu_AddButton(info)
    wipe(info)
    
    -- KOS GUILD TOGGLE
    local guildName = NS.PlayerDB[NS.KOS.menuPlayerName].G
    if guildName and guildName ~= "" then
        info.text = NS.KOS.Guild.SetMenuText(guildName)
        info.notCheckable = 1
        info.padding = 0
        info.leftPadding = 0
        info.func = function()
            NS.KOS.Guild.ChangeKosGuildStatus(guildName)
        end
        UIDropDownMenu_AddButton(info)
        wipe(info)

        -- KOS guild reason (WeizForever)
        info.text = NS.KOS.Guild.ReasonMenuText(guildName)
        info.notCheckable = 1
        info.padding = 0
        info.leftPadding = 0
        info.func = function()
            NS.KOS.Guild.AddGuildWithReason(guildName)
        end
        UIDropDownMenu_AddButton(info)
        wipe(info)
    end
    
    -- 空行分隔符
    info.text = ""
    info.notCheckable = 1
    info.notClickable = 1
    info.padding = 0
    info.leftPadding = 0
    UIDropDownMenu_AddButton(info)
    wipe(info)
    
    -- KOS列表选项
    info.text = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t " .. L["查看KOS列表"] .. " |TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t"
    info.notCheckable = 1
    info.padding = 0
    info.leftPadding = 0
    info.func = function()
        NS.KOS.ShowKOSPlayerList()
    end
    UIDropDownMenu_AddButton(info)
    wipe(info)
end

--> Player Bar Menu: On Click <--------------------------------------
function NS.PlayerBarMenu_OnClick(bar)
    if not bar then
        return
    end
    NS.KOS.menuPlayerName = bar.fullName
    menuPlayerGUID = bar.GUID
    ToggleDropDownMenu(1, nil, WorldPVP_PlayerBarMenu, "cursor", 0, 0)
end

---------------------------------------------------------------------------------------------------
--|> TAINT PREVENTION AND BCC COMPATABILITY <|-----------------------------------------------------
---------------------------------------------------------------------------------------------------

--> WPVP_DropDownMenuButtonMixin <-----------------------------------
WPVP_DropDownMenuButtonMixin = WPVP_DropDownMenuButtonMixin or {}
function WPVP_DropDownMenuButtonMixin:OnEnter(...)
    ExecuteFrameScript(self:GetParent(), "OnEnter", ...)
end

function WPVP_DropDownMenuButtonMixin:OnLeave(...)
    ExecuteFrameScript(self:GetParent(), "OnLeave", ...)
end

function WPVP_DropDownMenuButtonMixin:OnMouseDown()
    if self:IsEnabled() then
        ToggleDropDownMenu(nil, nil, self:GetParent())
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
end

--> WPVP_LargeDropDownMenuButtonMixin <-----------------------------------
WPVP_LargeDropDownMenuButtonMixin = WPVP_LargeDropDownMenuButtonMixin or CreateFromMixins(WPVP_DropDownMenuButtonMixin)
function WPVP_LargeDropDownMenuButtonMixin:OnMouseDown()
    if self:IsEnabled() then
        local parent = self:GetParent()
        ToggleDropDownMenu(nil, nil, parent, parent, -8, 8)
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
end
