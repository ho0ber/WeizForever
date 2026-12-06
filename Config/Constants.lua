---------------------------------------------------------------------------------------------------
--|> CONSTANTS
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: ⬆️ Upvalues :--
NS.Constants = {}

--: Localize
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--: addon
NS.Constants.AddonString = "|cffffffffWeiz|r|cffffa012Forever|r"
NS.Constants.LogoNoBG = "|TInterface/Addons/WeizForever/Media/WorldPVP_nobg.tga:0|t"

--: Fonts - 根据客户端语言返回合适的伤害数字字体
NS.Constants.GetLocalizedFont = function()
    local locale = GetLocale()
    
    if locale == "zhCN" then
        return "Fonts\\ARKai_C.TTF"
    elseif locale == "zhTW" then
        return "Fonts\\bKAI00M.ttf"
    elseif locale == "koKR" then
        return "Fonts\\K_Damage.TTF"
    elseif locale == "ruRU" then
        return "Fonts\\FRIZQT___CYR.TTF"
    else
        return "Fonts\\FRIZQT__.TTF"
    end
end

-- 判断当前语言是否需要使用本地化字体（中文、韩文等）
NS.Constants.ShouldUseLocalizedFont = function()
    local locale = GetLocale()
    return locale == "zhCN" or locale == "zhTW" or locale == "koKR" or locale == "ruRU"
end

--: combat
NS.Constants.InCombat = NS.ColorsLUT["InCombat"]:WrapTextInColorCode(L["战斗中"])
NS.Constants.OutOfCombat = NS.ColorsLUT["OutOfCombat"]:WrapTextInColorCode(L["离开战斗"])

--|> CREATE: ICON LUT
-----------------------------------------------------------
local IconLUT = {}
--: Window Status
IconLUT["move"] = "!" --:  MOVE
IconLUT["pin"] = "1" --:  PIN
IconLUT["unpin"] = "2" --:  UNPIN
IconLUT["lock"] = "3" --:  LOCK
IconLUT["unlock"] = "4" --:  UNLOCK

--: misc
IconLUT["phasing"] = "."

--: UI
IconLUT["bentUp"] = "5" --:  BENT ARROW : UP
IconLUT["bentDown"] = "6" --:  BENT ARROW: DOWN
IconLUT["arrowDown"] = "7" --:  ARROW: DOWN
IconLUT["arrowUp"] = "8" --:  ARROW: UP

--: factions
IconLUT["horde"] = "A" --:
IconLUT["alliance"] = "B" --:
IconLUT["warcraftW"] = "\\" --:

--: general icons
IconLUT["gear"] = "z"
IconLUT["wrench"] = "y"
IconLUT["lightningBolt"] = "k"
IconLUT["eye"] = "n"
IconLUT["locationPin"] = "o"
IconLUT["star"] = "Z"
IconLUT["starOutline"] = "."
IconLUT["chevronDown"] = "T"
IconLUT["bug"] = "g"
IconLUT["cpu"] = "f"
IconLUT["fire"] = "e"
IconLUT["hot"] = "e"
IconLUT["addUser"] = "m"
IconLUT["refresh"] = ","
IconLUT["refreshCCW"] = ","
IconLUT["refreshCW"] = "0"

--: notices
IconLUT["info"] = "J"
IconLUT["warning"] = "N"
IconLUT["halt"] = "P"
IconLUT["stop"] = "P"
IconLUT["minus"] = "R"
IconLUT["subtract"] = "R"
IconLUT["plus"] = "S"
IconLUT["add"] = "S"
IconLUT["new"] = "s"

--: shapes
IconLUT["no"] = "F"
IconLUT["ring"] = "G"
IconLUT["circle"] = "G"
IconLUT["circleOutline"] = "G"
IconLUT["triangle"] = "O"
IconLUT["triangleOutline"] = "O"

--: form
IconLUT["checkBoxChecked"] = "X"
IconLUT["checkBoxEmpty"] = "Y"

--: crosshair
IconLUT["crosshairFilledCenter"] = "C"
IconLUT["crosshair"] = "C"
IconLUT["crosshairOutline"] = "D"
IconLUT["crosshairNegative"] = "E"

--> APPLY
NS.IconLUT = CopyTable(IconLUT)
