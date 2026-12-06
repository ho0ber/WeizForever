---------------------------------------------------------------------------------------------------
--|> FONTS
---------------------------------------------------------------------------------------------------

--: WorldPVP_FontTitle
local FontTitle = CreateFont("WorldPVP_FontTitle")
FontTitle:CopyFontObject(GameFontNormal)

--: WorldPVP_FontTitleBoldItalic
local FontTitleBoldItalic = CreateFont("WorldPVP_FontTitleBoldItalic")
FontTitleBoldItalic:CopyFontObject(GameFontNormal)

--: WorldPVP_FontTitleBold
local FontTitleBold = CreateFont("WorldPVP_FontTitleBold")
FontTitleBold:CopyFontObject(GameFontNormal)

--: WorldPVP_FontThin
local FontThin = CreateFont("WorldPVP_FontThin")
FontThin:CopyFontObject(GameFontNormal)

--: WorldPVP_FontThinItalic
local FontThinItalic = CreateFont("WorldPVP_FontThinItalic")
FontThinItalic:CopyFontObject(GameFontNormal)

-- 初始化函数，在NS可用后调用
local function InitializeFonts()
    if NS and NS.Constants and NS.Constants.GetLocalizedFont then
        local font = NS.Constants.GetLocalizedFont()
        FontTitle:SetFont(font, 16, "OUTLINE")
        FontTitleBoldItalic:SetFont(font, 16, "OUTLINE")
        FontTitleBold:SetFont(font, 16, "OUTLINE")
        FontThin:SetFont(font, 16, "OUTLINE")
        FontThinItalic:SetFont(font, 16, "OUTLINE")
    end
end

-- 创建全局函数供Core.lua调用
WorldPVP_InitializeFonts = InitializeFonts
