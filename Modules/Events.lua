---------------------------------------------------------------------------------------------------
--|> EVENTS
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: 🆙 Upvalues :----------------------
local wipe = wipe
local UnitGUID = UnitGUID
local UnitLevel = UnitLevel
local C_Timer_After = C_Timer.After
local issecretvalue = issecretvalue

NS.PlayerActiveCache = NS.PlayerActiveCache or {}

--> ENABLE EVENTS ---------------------------------------------------
function NS.EnableEvents()
    -- ADDON
    WorldPVP:RegisterEvent("ADDON_LOADED", NS.AddonLoadedEvent)
    -- DATA COLLECTION
    WorldPVP:RegisterEvent("NAME_PLATE_UNIT_ADDED", NS.NameplateAdded)
    WorldPVP:RegisterEvent("NAME_PLATE_UNIT_REMOVED", NS.NameplateRemoved)
    WorldPVP:RegisterEvent("PLAYER_TARGET_CHANGED", NS.PlayerTargetEvent)
    WorldPVP:RegisterEvent("UPDATE_MOUSEOVER_UNIT", NS.PlayerMouseoverEvent)
    WorldPVP:RegisterEvent("UNIT_HEALTH", NS.UnitHealthEvent)
    WorldPVP:RegisterEvent("UNIT_TARGET", NS.UnitTargetEvent)
    WorldPVP:RegisterEvent("UNIT_FLAGS", NS.UnitFlagsChanged)
    -- ZONE CHANGED
    WorldPVP:RegisterEvent("PLAYER_ENTERING_BATTLEGROUND", NS.PlayerEnteringBattlegroundEvent)
    WorldPVP:RegisterEvent("PLAYER_ENTERING_WORLD", NS.PlayerEnteringWorldEvent)
    WorldPVP:RegisterEvent("ZONE_CHANGED_NEW_AREA", NS.ZoneChangedNewAreaEvent)
    WorldPVP:RegisterEvent("AREA_POIS_UPDATED", NS.AreaPositionUpdated)
    WorldPVP:RegisterEvent("LOADING_SCREEN_ENABLED", NS.LoadingScreenEnabled)
    WorldPVP:RegisterEvent("LOADING_SCREEN_DISABLED", NS.LoadingScreenDisabled)
    -- COMBAT/PVP
    -- WorldPVP:RegisterEvent("WAR_MODE_STATUS_UPDATE", NS.WarModeChanged) --no longer working, thanks blizz -_-
    WorldPVP:RegisterEvent("PLAYER_REGEN_DISABLED", NS.EnteringCombat)
    WorldPVP:RegisterEvent("PLAYER_REGEN_ENABLED", NS.LeavingCombat)
    -- PLAYER UPDATES
    WorldPVP:RegisterEvent("UI_INFO_MESSAGE", NS.UiInfoMessage)
    WorldPVP:RegisterEvent("PLAYER_LEVEL_UP", NS.PlayerLevelUp)
    -- DISPLAY CHANGES
    WorldPVP:RegisterEvent("DISPLAY_SIZE_CHANGED", NS.UpdateDisplayData)
    -- Crosshair
    -- NS.Crosshair.Enable()  --三喵：20260220 v21.12 让crosshair从主插件的启用状态中分离出来
end

--> DISABLE EVENTS <-------------------------------------------------
function NS.DisableEvents()
    -- ADDON
    WorldPVP:UnregisterEvent("ADDON_LOADED")
    -- DATA COLLECTION
    WorldPVP:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
    WorldPVP:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
    WorldPVP:UnregisterEvent("PLAYER_TARGET_CHANGED")
    WorldPVP:UnregisterEvent("UPDATE_MOUSEOVER_UNIT")
    WorldPVP:UnregisterEvent("UNIT_HEALTH")
    WorldPVP:UnregisterEvent("UNIT_TARGET")
    WorldPVP:UnregisterEvent("UNIT_FLAGS")
    -- COMBAT/PVP
    WorldPVP:UnregisterEvent("PLAYER_REGEN_DISABLED")
    WorldPVP:UnregisterEvent("PLAYER_REGEN_ENABLED")
    -- PLAYER UPDATES
    WorldPVP:UnregisterEvent("PLAYER_LEVEL_UP")
    -- DISPLAY CHANGES
    WorldPVP:UnregisterEvent("DISPLAY_SIZE_CHANGED")
    -- Crosshair
    -- NS.Crosshair.Disable()  --三喵：20260220 v21.12 让crosshair从主插件的启用状态中分离出来
end

---------------------------------------------------------------------------------------------------
--|> ⚡ EVENTS ⚡ <|-------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------

--|> PLAYER
-------------------------------------------------------------------------------

--> ⚡ PLAYER LEVELED UP -----------------------------------
function NS.PlayerLevelUp()
    NS.Player.Level = UnitLevel("player")
end

--> ⚡ DISPLAY_SIZE_CHANGED --------------------------------
function NS.UpdateDisplayData()
    NS.CoreUI.Initialize()
end

--> ⚡ UI_INFO_MESSAGE -------------------------------------
function NS.UiInfoMessage(_, msgType, _)
    if msgType == 1035 or msgType == 998 then
        NS.WarModeChanged(false)             ---虽然是WarMode，但是改了会报错
    elseif msgType == 1034 then
        NS.WarModeChanged(true)              ---虽然是WarMode，但是改了会报错
    end
end

--> ⚡ WAR_MODE_STATUS_UPDATE ------------------------------没更改未报错，待进入冬拥湖等pvp地区后测试
function NS.WarModeChanged(input)
    NS.Player.WarMode = input or C_PvP.IsWarModeDesired()
    NS.GetPVPZone()
    C_Timer_After(
    0.5,
        function()
            NS.GetPVPZone()
        end
    )
end

--|> UNITS
-------------------------------------------------------------------------------

--> ⚡ MOUSEOVER ------------------------------------------
function NS.PlayerMouseoverEvent()
    NS.GetUnitData("mouseover")
end

--> ⚡ TARGET_CHANGED --------------------------------------
function NS.PlayerTargetEvent()
    NS.GetUnitData("target")
    NS.Crosshair.NewTarget()
    NS.CoreUI.ChangeTargetIcon()
end

--> ⚡ NAMEPLATE_ADDED -------------------------------------
function NS.NameplateAdded(_, unit)
    local trackClass = NS.IsUnitValidForTracking(unit)
    if trackClass then
        local GUID = UnitGUID(unit)
        -- 16001：secret GUID 不能做表键，跳过登记
        if GUID and not (issecretvalue and issecretvalue(GUID)) then
            NS.CurrentNameplates[GUID] = true
        end
        if trackClass == "friendly" then
            -- 友方：登记名字板在场状态 + 轻量计数（GetUnitData 内部也会分流，此处直达）
            NS.GetFriendlyUnitData(unit)
        else
            NS.GetUnitData(unit)
        end
    end
end

--> ⚡ NAMEPLATE_REMOVED -----------------------------------
function NS.NameplateRemoved(_, unit)
    local trackClass = NS.IsUnitValidForTracking(unit)
    local GUID = UnitGUID(unit)
    if trackClass and GUID and not (issecretvalue and issecretvalue(GUID)) then
        -- 友方/敌方一致：名字板消失只解除"在场"状态，
        -- 数量由 ManageListTimeouts 按 NearbyActiveTimeout 衰减，不立即减少
        NS.CurrentNameplates[GUID] = nil
    end
end

--> ⚡ UNIT TARGET -----------------------------------------
function NS.UnitTargetEvent(_, unit)
    NS.GetUnitData(unit)
end

--> ⚡ UNIT FLAGS CHANGED ----------------------------------
function NS.UnitFlagsChanged(_, unit)
    local GUID = UnitGUID(unit)
    -- 16001：secret GUID 不能做表键，跳过本次（下次未污染执行补上）
    if (not (issecretvalue and issecretvalue(GUID))) and (not NS.IsUnitValidForTracking(unit)) and NS.PlayerActiveCache[GUID] then
        wipe(NS.PlayerActiveCache[GUID])
        NS.PlayerActiveCache[GUID] = nil
        if NS.CurrentList[GUID] then
            wipe(NS.CurrentList[GUID])
            wipe(NS.NearbyList[GUID])
        end
        NS.CurrentList[GUID] = nil
        NS.NearbyList[GUID] = nil
        NS.SortNearbyList()
        if NS.PlayersOnBars[GUID] then
            NS.RefreshCurrentList()
        end
    end
end

--|> ADDON
-------------------------------------------------------------------------------

--> ⚡ ADDON_LOADED ----------------------------------------
function NS.AddonLoadedEvent()
    NS.Crosshair.OnLoad()
    WorldPVP:UnregisterEvent("ADDON_LOADED")
end

--|> COMBAT
-------------------------------------------------------------------------------

--> ⚡ ENTERING COMBAT -------------------------------------
function NS.EnteringCombat()
    NS.CoreUI.CombatStart()
end

--> ⚡ LEAVING COMBAT --------------------------------------
function NS.LeavingCombat()
    NS.ManageListTimeouts()
    NS.CoreUI.CombatEnd()
end
