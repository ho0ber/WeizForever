--|> API WRAPPER
-- 📌 由于需要适配AnniversaryTBC版本，增加此文件，也作为以后的储备。
-- 📌 Compatibility wrapper for TBC and other versions
-- 📌 Provides fallback functions for missing APIs
---------------------------------------------------------------------------------------------------

-- ⬆️ GetAddOnMetadata compatibility wrapper
if not GetAddOnMetadata then
    GetAddOnMetadata = function(addonName, field)
        if C_AddOns and C_AddOns.GetAddOnMetadata then
            return C_AddOns.GetAddOnMetadata(addonName, field)
        end
        return nil
    end
else
    -- If GetAddOnMetadata exists, ensure it handles cases where it might return nil
    local originalGetAddOnMetadata = GetAddOnMetadata
    GetAddOnMetadata = function(addonName, field)
        local result = originalGetAddOnMetadata(addonName, field)
        if result then
            return result
        end
        if C_AddOns and C_AddOns.GetAddOnMetadata then
            return C_AddOns.GetAddOnMetadata(addonName, field)
        end
        return nil
    end
end

-- ⬆️ IsAddOnLoaded compatibility wrapper
if not IsAddOnLoaded then
    IsAddOnLoaded = function(addonName)
        if C_AddOns and C_AddOns.IsAddOnLoaded then
            return C_AddOns.IsAddOnLoaded(addonName)
        end
        return false
    end
else
    -- If IsAddOnLoaded exists, ensure it's properly wrapped
    local originalIsAddOnLoaded = IsAddOnLoaded
    IsAddOnLoaded = function(addonName)
        local result = originalIsAddOnLoaded(addonName)
        if result ~= nil then
            return result
        end
        if C_AddOns and C_AddOns.IsAddOnLoaded then
            return C_AddOns.IsAddOnLoaded(addonName)
        end
        return false
    end
end

-- ⬆️ AceLocale ToDebugString 防护
-- Blizzard 客户端会在运行时随机对 Lua 表探测 ToDebugString 键，
-- 当命中 AceLocale 语言表的 __index 元方法时，会误报 Missing entry 错误。
-- 此处静默处理 ToDebugString 访问，避免被 BugSack 等错误收集器捕获。
do
    local AceLocale = LibStub("AceLocale-3.0", true)
    if AceLocale then
        local localeTable = AceLocale.apps and AceLocale.apps.WorldPVP
        if localeTable then
            local meta = getmetatable(localeTable)
            if meta and meta.__index then
                local origIndex = meta.__index
                meta.__index = function(self, key)
                    if key == "ToDebugString" then
                        return nil
                    end
                    return origIndex(self, key)
                end
            end
        end
    end
end
