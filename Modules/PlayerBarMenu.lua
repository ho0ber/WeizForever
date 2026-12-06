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

--> Context menu helper <-------------------------------------------
-- items: list of { text, isTitle, func, checked }. An empty text is a divider; "checked" is a
-- function returning the tick state and makes the entry a checkbox.
function NS.ShowContextMenu(owner, items)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        return
    end
    MenuUtil.CreateContextMenu(owner or UIParent, function(_, root)
        for _, item in ipairs(items) do
            if not item.text or item.text == "" then
                root:CreateDivider()
            elseif item.isTitle then
                root:CreateTitle(item.text)
            elseif item.checked then
                root:CreateCheckbox(item.text, function()
                    return item.checked()
                end, function()
                    if item.func then
                        item.func()
                    end
                end)
            else
                root:CreateButton(item.text, function()
                    if item.func then
                        item.func()
                    end
                end)
            end
        end
    end)
end

--> Build the player bar menu <---------------------------------------
local function BuildPlayerBarMenu()
    local items = {}
    local info = {}
    if not NS.PlayerActiveCache[menuPlayerGUID] or not NS.PlayerDB[NS.KOS.menuPlayerName] then
        return items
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
    info.isTitle = true
    info.padding = 0
    info.leftPadding = 0
    items[#items + 1] = info
    info = {}
    
    info.text = ""
    info.notCheckable = 1
    info.isTitle = true
    info.padding = 0
    info.leftPadding = 0
    items[#items + 1] = info
    info = {}
    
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
    items[#items + 1] = info
    info = {}
    
    -- 空行分隔符
    info.text = ""
    info.notCheckable = 1
    info.isTitle = true
    info.padding = 0
    info.leftPadding = 0
    items[#items + 1] = info
    info = {}
    
    -- KOS TOGGLE
    info.text = NS.KOS.SetMenuText(NS.KOS.menuPlayerName)
    info.notCheckable = 1
    info.padding = 0
    info.leftPadding = 0
    info.func = function()
        NS.KOS.ChangeKosStatus(NS.KOS.menuPlayerName)
    end
    items[#items + 1] = info
    info = {}

    -- KOS player reason (WeizForever)
    info.text = NS.KOS.ReasonMenuText(NS.KOS.menuPlayerName)
    info.notCheckable = 1
    info.padding = 0
    info.leftPadding = 0
    info.func = function()
        NS.KOS.AddPlayerWithReason(NS.KOS.menuPlayerName)
    end
    items[#items + 1] = info
    info = {}
    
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
        items[#items + 1] = info
        info = {}

        -- KOS guild reason (WeizForever)
        info.text = NS.KOS.Guild.ReasonMenuText(guildName)
        info.notCheckable = 1
        info.padding = 0
        info.leftPadding = 0
        info.func = function()
            NS.KOS.Guild.AddGuildWithReason(guildName)
        end
        items[#items + 1] = info
        info = {}
    end
    
    -- 空行分隔符
    info.text = ""
    info.notCheckable = 1
    info.isTitle = true
    info.padding = 0
    info.leftPadding = 0
    items[#items + 1] = info
    info = {}
    
    -- KOS列表选项
    info.text = "|TInterface/Addons/WeizForever/Media/Icons/kos.tga:0|t " .. L["查看KOS列表"] .. " |TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t"
    info.notCheckable = 1
    info.padding = 0
    info.leftPadding = 0
    info.func = function()
        NS.KOS.ShowKOSPlayerList()
    end
    items[#items + 1] = info
    info = {}
    return items
end

--> Player Bar Menu: On Click <--------------------------------------
function NS.PlayerBarMenu_OnClick(bar)
    if not bar then
        return
    end
    NS.KOS.menuPlayerName = bar.fullName
    menuPlayerGUID = bar.GUID
    local items = BuildPlayerBarMenu()
    if #items > 0 then
        NS.ShowContextMenu(bar, items)
    end
end
