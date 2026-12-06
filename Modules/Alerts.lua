---------------------------------------------------------------------------------------------------
--|> ALERTS
-- 📌 Alerts and Notifications of all kind
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: ⬆️ Upvalues :--
local C_Timer_After = C_Timer.After
local C_Timer_NewTicker = C_Timer.NewTicker
local PlaySoundFile = PlaySoundFile
local FlashClientIcon = FlashClientIcon
local GetTime = GetTime

--: 📚 LIBS
-----------------------------------------------------------
local SM = LibStub:GetLibrary("LibSharedMedia-3.0")

--: 📊 KOS GUILD CHAT ALERT COOLDOWN
-----------------------------------------------------------
local KOSGuildChatAlertCooldown = {}
local KOSGuildChatAlertCooldownTime = 1
local KOSGuildChatAlertQueue = {}
local KOSGuildChatAlertTimer = {}
local KOSGuildChatAlertSeen = {}
local KOSGuildChatAlertSeenExpireTime = 30
local KOSGuildChatAlertCleanupTimer = nil

--> Initialize Alerts <----------------------------------------------
function NS.InitializeAlerts()
    C_Timer_After(30, function()
        NS.CleanUpExpiredSeenRecords()
    end)

    if not KOSGuildChatAlertCleanupTimer then
        KOSGuildChatAlertCleanupTimer = C_Timer_NewTicker(30, function()
            NS.CleanUpExpiredSeenRecords()
        end)
    end
end

--> 🔊 Play Audio Alert <---------------------------------------------
local AlertSoundReadyToPlay = true
local function PlayAudioAlert(url, now, channel)
    if (not NS.ZoneKnown) or NS.LoadingScreenActive then
        return
    end

    channel = channel or "Master"
    if now or AlertSoundReadyToPlay then
        PlaySoundFile(url, channel)
        AlertSoundReadyToPlay = nil
        C_Timer_After(
        0.6,
            function()
                AlertSoundReadyToPlay = true
            end
        )
    end
end

--> ✔️ New Player Alert Check <--------------------------------------
function NS.NewPlayerAlert()
    if (not NS.ZoneKnown) or NS.LoadingScreenActive then
        return
    end
    -- Sound Enabled?
    if not NS.Options.AudioAlerts.DetectedPlayerSound then
        return
    end
    -- Sound to be played in BGs?
    if NS.Zone.instance ~= "none" and NS.Options.AudioAlerts.DetectedPlayerSoundBGDisabled == true then
        return
    end
    -- Sound in sanctuary zones?
    if NS.Options.AudioAlerts.DisableInSanctuary == true and NS.Zone.pvpType == "sanctuary" then
        return
    end

    -- ▶️ PLAY
    PlayAudioAlert(
    SM:Fetch("sound", NS.Options.AudioAlerts.DetectedPlayerSoundFile),
        false,
        NS.Options.AudioAlerts.SoundChannel
    )
end

-- 🎯 KOS Alert <----------------------------------------------------
local function TruncateString(str, maxBytes)
    if not str then
        return ""
    end

    local len = 0
    local i = 1
    local result = ""
    local truncated = false

    while i <= #str do
        local byte = string.byte(str, i)
        local charLen = 1

        if byte >= 0xC2 and byte <= 0xDF then
            charLen = 2
        elseif byte >= 0xE0 and byte <= 0xEF then
            charLen = 3
        elseif byte >= 0xF0 and byte <= 0xF7 then
            charLen = 4
        end

        if len + charLen > maxBytes then
            truncated = true
            break
        end

        result = result .. string.sub(str, i, i + charLen - 1)
        len = len + charLen
        i = i + charLen
    end

    if truncated then
        result = result .. "..."
    end

    return result
end

--> Process Guild Alert Queue <-------------------------------------------
local function ProcessGuildAlertQueue(guildName)
    local queue = KOSGuildChatAlertQueue[guildName]
    if not queue or #queue == 0 then
        return
    end

    local count = #queue
    local truncatedGuild = TruncateString(guildName, 24)
    local alertText

    if count == 1 then
        alertText = "|cff00ff00[" .. truncatedGuild .. "]|r " .. queue[1] .. "|cff8fdaff detected!|r"
    else
        alertText = "|cff00ff00[" .. truncatedGuild .. "]|r " .. count .. "|cff8fdaff 名成员 detected!|r"
    end

    NS.PrintAddonMessage(
        "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga::0|t " ..
        alertText
    )

    KOSGuildChatAlertQueue[guildName] = {}
    KOSGuildChatAlertSeen[guildName] = {}
    KOSGuildChatAlertTimer[guildName] = nil
end

function NS.KOSAlert(GUID, isGuild)
    -- Check if disabled in sanctuary zones
    if NS.Options.KOS.DisableInSanctuary == true and NS.Zone.pvpType == "sanctuary" then
        return
    end

    -- Audio Alert
    if NS.Options.KOS.AudioAlert then
        PlayAudioAlert(SM:Fetch("sound", NS.Options.KOS.AudioAlertFile), true, NS.Options.KOS.SoundChannel)
    end
    -- Flash OS program icon (taskbar)
    if NS.Options.KOS.TaskbarAlert then
        FlashClientIcon()
    end
    -- Chat Alert
    if NS.Options.KOS.ChatAlert then
        local iconFile = isGuild and "kosGuild.tga" or "kos.tga"
        local playerText = NS.FormatPlayerNameAndRealm(NS.PlayerActiveCache[GUID].displayName, GUID)

        if isGuild then
            local guildName = NS.PlayerActiveCache[GUID].displayGuild
            if guildName and guildName ~= "" then
                local currentTime = GetTime()
                local lastAlertTime = KOSGuildChatAlertCooldown[guildName] or 0

                KOSGuildChatAlertSeen[guildName] = KOSGuildChatAlertSeen[guildName] or {}

                if currentTime - lastAlertTime >= KOSGuildChatAlertCooldownTime then
                    KOSGuildChatAlertCooldown[guildName] = currentTime

                    local truncatedGuild = TruncateString(guildName, 24)
                    playerText = "|cff00ff00[" .. truncatedGuild .. "]|r " .. playerText

                    local guildReason = NS.KOS.Guild.GetReason(guildName)
                    NS.PrintAddonMessage(
                    "|TInterface/Addons/WeizForever/Media/Icons/" .. iconFile .. "::0|t " ..
                        playerText .. "|cff8fdaff detected!|r " ..
                        (guildReason and ("|cffffd100(" .. guildReason .. ")|r") or "")
                    )

                    KOSGuildChatAlertSeen[guildName][playerText] = true
                else
                    if not KOSGuildChatAlertSeen[guildName][playerText] then
                        KOSGuildChatAlertQueue[guildName] = KOSGuildChatAlertQueue[guildName] or {}
                        tinsert(KOSGuildChatAlertQueue[guildName], playerText)
                        KOSGuildChatAlertSeen[guildName][playerText] = true

                        if not KOSGuildChatAlertTimer[guildName] then
                            local timeUntilNextAlert = KOSGuildChatAlertCooldownTime - (currentTime - lastAlertTime)
                            KOSGuildChatAlertTimer[guildName] = true

                            C_Timer_After(timeUntilNextAlert, function()
                                ProcessGuildAlertQueue(guildName)
                            end)
                        end
                    end
                end
            end
        else
            local kosInfo = NS.KOS.GetInfo(NS.PlayerActiveCache[GUID].Name)
            NS.PrintAddonMessage(
            "|TInterface/Addons/WeizForever/Media/Icons/" .. iconFile .. "::0|t " ..
                playerText .. "|cff8fdaff detected!|r " ..
                (kosInfo and kosInfo.reason and ("|cffffd100(" .. kosInfo.reason .. ")|r") or "")
            )
        end
    end
end

--> Clean Up Expired Seen Records <------------------------------------
function NS.CleanUpExpiredSeenRecords()
    local currentTime = GetTime()

    for guildName, seenTable in pairs(KOSGuildChatAlertSeen) do
        local lastAlertTime = KOSGuildChatAlertCooldown[guildName] or 0

        if currentTime - lastAlertTime > KOSGuildChatAlertSeenExpireTime then
            KOSGuildChatAlertSeen[guildName] = nil
            KOSGuildChatAlertQueue[guildName] = nil
            KOSGuildChatAlertTimer[guildName] = nil
        end
    end
end
