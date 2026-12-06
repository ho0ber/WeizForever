---------------------------------------------------------------------------------------------------
--|> LDB
---------------------------------------------------------------------------------------------------
local ADDON_NAME, NS = ...

--: Load LDB library :-----------------
local ldb = LibStub:GetLibrary("LibDataBroker-1.1", true)
if not ldb then
    return
end

--: Localize
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--> Create Plugin <--------------------------------------------------
local plugin =
ldb:NewDataObject(
ADDON_NAME,
    {
    type = "data source",
    text = "0",
    icon = "Interface/AddOns/WeizForever/Media/WorldPVP_minimap.tga"
    }
)

--> ON CLICK <-------------------------------------------------------
function plugin.OnClick(_, button)
    if button == "RightButton" then --: RIGHT-CLICK: Toggle Interface Options  ------三喵：已修复
        NS.ToggleOptions()
    elseif button == "LeftButton" then --: LEFT-CLICK: Toggle window
        if WorldPVP.ENABLED then
            NS.Options.Window.Visible = not NS.Options.Window.Visible
            NS.SetWindowSettings()
            _G.LibDBIconTooltip:ClearLines()
            plugin.OnTooltipShow(_G.LibDBIconTooltip)
        end
    end
end

--> Enable LDB <-----------------------------------------------------
function NS.EnableLDB()
    hooksecurefunc(
    NS,
        "UpdateNearbyCount",
        function()
            plugin.text = WorldPVP_CoreBar.Title:GetText()
            plugin.icon = "Interface/AddOns/WeizForever/Media/WorldPVP_minimap.tga"
        end
    )
end

--> Tooltip Show <---------------------------------------------------
function plugin.OnTooltipShow(tip)
    if not WorldPVP.ENABLED then
        tip:AddDoubleLine(NS.Constants.AddonString .. " |cff999999" .. L["(已禁用)"] .. "|r", "")
    elseif not NS.Options.Window.Visible then
        tip:AddDoubleLine(NS.Constants.AddonString .. " |cffbbbbbb" .. L["(已隐藏)"] .. "|r", WorldPVP_CoreBar.Title:GetText())
    else
        tip:AddDoubleLine(NS.Constants.AddonString, WorldPVP_CoreBar.Title:GetText())
    end
    tip:AddLine(" ")
    tip:AddDoubleLine(NS.ColorsLUT["uiMouse"]:WrapTextInColorCode(L["右键点击"]), L["开/关 设置菜单"])
    tip:AddDoubleLine(NS.ColorsLUT["uiMouse"]:WrapTextInColorCode(L["左键点击"]), L["显示/隐藏 主窗口"])
end

--: Local Event Frame :----------------
local f = CreateFrame("Frame")
f:SetScript(
"OnEvent",
    function()
        NS.LDBIcon = NS.LDBIcon or LibStub("LibDBIcon-1.0", true)
        if not NS.LDBIcon then
            return
        end
        NS.LDBIcon:Register(ADDON_NAME, plugin, NS.Options.LDB)
        if NS.Options.LDB.minimap then
            LibStub("LibDBIcon-1.0"):Show(ADDON_NAME)
        else
            LibStub("LibDBIcon-1.0"):Hide(ADDON_NAME)
        end
    end
)

-- Register Login
f:RegisterEvent("PLAYER_LOGIN")
