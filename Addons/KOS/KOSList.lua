---------------------------------------------------------------------------------------------------
--|> KOSList
-- 📌 The KOS window: a row of tabs, each showing one sortable, filterable list.
--    Every tab is built from the same list component (CreateList) and a small description of
--    its columns and data, so all tabs look and behave the same.
---------------------------------------------------------------------------------------------------
local _, NS = ...

--: LOCALIZATION :------------------------
local L = LibStub("AceLocale-3.0"):GetLocale("WorldPVP")

--: NAMESPACE :------------------------
if not NS.KOS then NS.KOS = {} end

WorldPVP_KOS = {}

local ROWS, ROW_HEIGHT = 25, 15
local COLUMN_GAP = 6
local GOLD = "|cffffd100"

local tabs = {}          -- [id] = { button, content, list }
local built = false      -- the built-in tabs exist

---------------------------------------------------------------------------------------------------
--|> SHARED FORMATTING
---------------------------------------------------------------------------------------------------

local function ShortName(fullName)
    return fullName and (fullName:match("^(.-)%-") or fullName) or ""
end

-- Localized class name for a class token
function WorldPVP_KOS.ClassName(class)
    if not class or class == "" or class == "?" then
        return "?"
    end
    return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
end

-- Text wrapped in the colour of a class token (white when the class is unknown)
function WorldPVP_KOS.ClassColored(text, class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color and color.colorStr then
        return "|c" .. color.colorStr .. text .. "|r"
    end
    return "|cffffffff" .. text .. "|r"
end

-- "player", "guild" or nil
function WorldPVP_KOS.KosKind(fullName, guild)
    if NS.KOS.GetEntry(fullName) then
        return "player"
    end
    if guild and guild ~= "" and NS.KOS.Guild.GetEntry(guild) then
        return "guild"
    end
end

local KOS_LABEL = { player = "|cffff3838Player|r", guild = "|cff37ff37Guild|r" }
local KOS_RANK = { player = 1, guild = 2 }

function WorldPVP_KOS.KosLabel(kind)
    return KOS_LABEL[kind] or "|cff808080-|r"
end

function WorldPVP_KOS.KosRank(kind)
    return KOS_RANK[kind] or 3
end

local function Plain(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    return text
end

local function LevelText(entry)
    return entry.level and entry.level > 0 and tostring(entry.level) or "?"
end

local function NumberOrZero(value)
    return type(value) == "number" and value or 0
end

---------------------------------------------------------------------------------------------------
--|> LIST COMPONENT
---------------------------------------------------------------------------------------------------
-- spec = {
--   columns   = { { key, title, width, text = function(entry) -> string (optional) }, ... },
--   entries   = function() -> array of entry tables. entry[column.key] is what the column sorts
--               by; entry.tie (a string) breaks ties.
--   sortKey, ascending         default sort
--   countLabel                 text after the row count in the footer
--   tooltip   = function(entry, tooltip)   fill the tooltip for a row (optional)
--   menu      = function(entry) -> items   right-click menu, see NS.ShowContextMenu (optional)
--   buttons   = { { text, onClick }, ... } footer buttons, right to left (optional)
--   interval  = seconds between automatic rebuilds while visible (optional)
-- }
local function CreateList(content, spec)
    local list = {
        entries = {},
        shown = {},
        rows = {},
        sortKey = spec.sortKey or spec.columns[1].key,
        ascending = spec.ascending ~= false,
    }

    if BackdropTemplateMixin then
        local backdrop = CreateFrame("Frame", nil, content, "BackdropTemplate")
        backdrop:SetAllPoints()
        backdrop:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            tile = true, tileSize = 32,
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        backdrop:SetFrameLevel(math.max(content:GetFrameLevel() - 1, 0))
        backdrop:SetBackdropColor(0, 0, 0, .5)
    end

    --: scroll frame
    local scroll = CreateFrame("ScrollFrame", content:GetName() .. "ScrollFrame", content, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, -24)
    scroll:SetPoint("BOTTOMRIGHT", -30, 10)

    --: footer
    local filterLabel = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    filterLabel:SetPoint("BOTTOMLEFT", 6, -20)
    filterLabel:SetTextColor(1, 1, 1)
    filterLabel:SetText(L["筛选"] .. ":")

    local filterBox = CreateFrame("EditBox", content:GetName() .. "FilterBox", content, "InputBoxTemplate")
    filterBox:SetPoint("LEFT", filterLabel, "RIGHT", 10, 0)
    filterBox:SetSize(180, 20)
    filterBox:SetAutoFocus(false)
    filterBox:SetScript("OnEscapePressed", filterBox.ClearFocus)
    filterBox:SetScript("OnEnterPressed", filterBox.ClearFocus)
    list.filterBox = filterBox

    local countText = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    countText:SetPoint("LEFT", filterBox, "RIGHT", 16, 0)
    countText:SetTextColor(1, 1, 1)

    for i, def in ipairs(spec.buttons or {}) do
        local button = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
        button:SetSize(80, 22)
        button:SetPoint("BOTTOMRIGHT", -1 - (i - 1) * 84, -23)
        button:SetText(def.text)
        button:SetScript("OnClick", function()
            PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
            def.onClick()
        end)
    end

    --: drawing
    function list:Refresh()
        FauxScrollFrame_Update(scroll, #self.shown, ROWS, ROW_HEIGHT)
        local offset = FauxScrollFrame_GetOffset(scroll) or 0
        for i = 1, ROWS do
            local row = self.rows[i]
            local entry = self.shown[i + offset]
            row.entry = entry
            if entry then
                for j, column in ipairs(spec.columns) do
                    row.cells[j]:SetText(entry.cells[j])
                end
                row:Show()
            else
                row:Hide()
            end
        end
        countText:SetText(#self.shown .. (spec.countLabel or ""))
    end

    function list:Filter()
        local filter = (filterBox:GetText() or ""):lower()
        wipe(self.shown)
        for _, entry in ipairs(self.entries) do
            if filter == "" or entry.search:find(filter, 1, true) then
                self.shown[#self.shown + 1] = entry
            end
        end
        self:Refresh()
    end

    -- Collect the data again, sort it and redraw
    function list:Rebuild()
        self.entries = spec.entries() or {}
        for _, entry in ipairs(self.entries) do
            local cells, words = {}, {}
            for j, column in ipairs(spec.columns) do
                local text = column.text and column.text(entry) or entry[column.key]
                cells[j] = tostring(text == nil and "" or text)
                words[j] = Plain(cells[j])
            end
            entry.cells = cells
            entry.search = table.concat(words, " "):lower()
        end

        local key, ascending = self.sortKey, self.ascending
        table.sort(self.entries, function(a, b)
            local x, y = a[key], b[key]
            if type(x) ~= "number" or type(y) ~= "number" then
                x, y = tostring(x or ""):lower(), tostring(y or ""):lower()
            end
            if x == y then
                return (a.tie or "") < (b.tie or "")
            end
            if ascending then
                return x < y
            end
            return x > y
        end)
        self:Filter()
    end

    filterBox:SetScript("OnTextChanged", function()
        list:Filter()
    end)
    scroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, function()
            list:Refresh()
        end)
    end)

    --: column headers
    local x = 8
    local positions = {}
    for j, column in ipairs(spec.columns) do
        local header = CreateFrame("Button", nil, content)
        header:SetPoint("TOPLEFT", x, -6)
        header:SetSize(column.width, 16)
        local text = header:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        text:SetPoint("LEFT")
        text:SetText(column.title)
        header:SetScript("OnEnter", function() text:SetTextColor(1, 1, 1) end)
        header:SetScript("OnLeave", function() text:SetTextColor(1, .82, 0) end)
        header:SetScript("OnClick", function()
            if list.sortKey == column.key then
                list.ascending = not list.ascending
            else
                list.sortKey, list.ascending = column.key, true
            end
            PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
            list:Rebuild()
        end)
        positions[j] = x
        x = x + column.width + COLUMN_GAP
    end

    --: rows
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, content)
        row:SetPoint("TOPLEFT", 0, -24 - (i - 1) * ROW_HEIGHT)
        row:SetPoint("RIGHT", -30, 0)
        row:SetHeight(ROW_HEIGHT)
        row:SetFrameLevel(scroll:GetFrameLevel() + 1)
        row:SetHighlightTexture("Interface\\FriendsFrame\\UI-FriendsFrame-HighlightBar", "ADD")
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row.cells = {}
        for j, column in ipairs(spec.columns) do
            local cell = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            cell:SetPoint("LEFT", positions[j], 0)
            cell:SetWidth(column.width)
            cell:SetJustifyH("LEFT")
            cell:SetWordWrap(false)
            row.cells[j] = cell
        end
        row:SetScript("OnEnter", function(self)
            if spec.tooltip and self.entry then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                spec.tooltip(self.entry, GameTooltip)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        row:SetScript("OnClick", function(self, button)
            if button == "RightButton" and spec.menu and self.entry then
                GameTooltip:Hide()
                local items = spec.menu(self.entry)
                if items and #items > 0 then
                    NS.ShowContextMenu(self, items)
                end
            end
        end)
        row:Hide()
        list.rows[i] = row
    end

    if spec.interval then
        local elapsed = 0
        content:SetScript("OnUpdate", function(_, delta)
            elapsed = elapsed + delta
            if elapsed >= spec.interval then
                elapsed = 0
                list:Rebuild()
            end
        end)
    end

    return list
end

---------------------------------------------------------------------------------------------------
--|> TABS
---------------------------------------------------------------------------------------------------

local function CreateTabButton(id, title)
    local name = "WorldPVP_KOSFrameTab" .. id
    local button = CreateFrame("Button", name, WorldPVP_KOSFrame)
    button:SetID(id)
    button:SetSize(128, 24)
    if id == 1 then
        button:SetPoint("TOPLEFT", 12, -30)
    else
        button:SetPoint("LEFT", tabs[id - 1].button, "RIGHT", 0, 0)
    end

    local function piece(file, width, left, right)
        local texture = button:CreateTexture(nil, "BORDER")
        texture:SetTexture(file)
        texture:SetSize(width, 24)
        texture:SetTexCoord(left, right, 0, 1)
        return texture
    end
    local inactive = "Interface\\OptionsFrame\\UI-OptionsFrame-InActiveTab"
    local active = "Interface\\OptionsFrame\\UI-OptionsFrame-ActiveTab"
    local left = piece(inactive, 20, 0, 0.15625)
    left:SetPoint("TOPLEFT")
    local middle = piece(inactive, 88, 0.15625, 0.84375)
    middle:SetPoint("LEFT", left, "RIGHT")
    local right = piece(inactive, 20, 0.84375, 1)
    right:SetPoint("LEFT", middle, "RIGHT")
    local leftOn = piece(active, 20, 0, 0.15625)
    leftOn:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 0, -3)
    local middleOn = piece(active, 88, 0.15625, 0.84375)
    middleOn:SetPoint("LEFT", leftOn, "RIGHT")
    local rightOn = piece(active, 20, 0.84375, 1)
    rightOn:SetPoint("LEFT", middleOn, "RIGHT")
    button.off = { left, middle, right }
    button.on = { leftOn, middleOn, rightOn }

    local text = button:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    text:SetPoint("CENTER", 0, -3)
    text:SetText(title)
    button.text = text

    button:SetScript("OnClick", function(self)
        WorldPVP_KOS:SelectTab(self:GetID())
    end)
    return button
end

local function AddTab(title, spec)
    local id = #tabs + 1
    local tab = {}
    tabs[id] = tab
    tab.button = CreateTabButton(id, title)

    local content = CreateFrame("Frame", "WorldPVP_KOSFrameTab" .. id .. "Content", WorldPVP_KOSFrame)
    content:SetPoint("TOPLEFT", 12, -53)
    content:SetPoint("BOTTOMRIGHT", -12, 36)
    content:SetShown(id == (WorldPVP_KOS.selectedTab or 1))
    tab.content = content
    tab.list = CreateList(content, spec)

    WorldPVP_KOS:UpdateTabButtons()
    return tab.list
end

function WorldPVP_KOS:UpdateTabButtons()
    for id, tab in ipairs(tabs) do
        local selected = id == self.selectedTab
        for _, texture in ipairs(tab.button.off) do texture:SetShown(not selected) end
        for _, texture in ipairs(tab.button.on) do texture:SetShown(selected) end
        tab.button:SetEnabled(not selected)
        if selected then
            tab.button.text:SetFontObject(GameFontHighlightSmall)
            tab.button.text:SetPoint("CENTER", 0, -2)
        else
            tab.button.text:SetFontObject(GameFontNormalSmall)
            tab.button.text:SetPoint("CENTER", 0, -3)
        end
    end
end

-- Rebuild the tab that is on screen
function WorldPVP_KOS:RefreshCurrent()
    local tab = tabs[self.selectedTab or 1]
    if tab and self:IsShown() then
        tab.list:Rebuild()
    end
end

function WorldPVP_KOS:SelectTab(id)
    if self.selectedTab == id or not tabs[id] then
        return
    end
    self.selectedTab = id
    self:UpdateTabButtons()
    for i, tab in ipairs(tabs) do
        tab.content:SetShown(i == id)
    end
    self:RefreshCurrent()
    PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
end

-- Older entry points, still called from elsewhere in the addon
WorldPVP_KOS.Recalculate = WorldPVP_KOS.RefreshCurrent
WorldPVP_KOS.RecalculateGuildList = WorldPVP_KOS.RefreshCurrent
WorldPVP_KOS.RecalculateWinLoseList = WorldPVP_KOS.RefreshCurrent
WorldPVP_KOS.RefreshGuildList = WorldPVP_KOS.RefreshCurrent

---------------------------------------------------------------------------------------------------
--|> SHARED TOOLTIP AND MENU FOR PLAYER ROWS
---------------------------------------------------------------------------------------------------

-- entry needs: fullName, class, level, guild. Extra lines can be added by the caller afterwards.
function WorldPVP_KOS.PlayerTooltip(entry, tooltip)
    local c = NORMAL_FONT_COLOR
    tooltip:SetText(WorldPVP_KOS.ClassColored(ShortName(entry.fullName), entry.class), 1, 1, 1)
    tooltip:AddLine(L["等级: "] .. LevelText(entry), c.r, c.g, c.b)
    tooltip:AddLine(L["职业: "] .. WorldPVP_KOS.ClassName(entry.class), c.r, c.g, c.b)
    if entry.guild and entry.guild ~= "" then
        tooltip:AddLine(L["公会: "] .. entry.guild, c.r, c.g, c.b)
    end
    local info = NS.KOS.GetInfo and NS.KOS.GetInfo(entry.fullName)
    local reason = entry.reason or (info and info.reason)
    if reason and reason ~= "" then
        tooltip:AddLine("Reason: " .. reason, 1, 1, 1, true)
    end
end

-- Right-click entries for a player: KOS on/off, KOS reason, and the same for their guild.
-- info needs: fullName, class, level, guild. Returns a list for NS.ShowContextMenu.
function WorldPVP_KOS.PlayerMenu(info)
    local fullName = info.fullName
    local guild = info.guild
    if not fullName or fullName == "" then
        return {}
    end

    -- the KOS functions read the player from PlayerDB, which only holds players seen recently
    local function prepare()
        NS.KOS.menuPlayerName = fullName
        if not NS.PlayerDB[fullName] then
            NS.PlayerDB[fullName] = {
                C = info.class ~= "" and info.class or nil,
                L = info.level and info.level > 0 and info.level or nil,
                G = guild ~= "" and guild or nil,
            }
        end
    end
    local function done()
        WorldPVP_KOS:RefreshCurrent()
    end

    local items = {
        { text = WorldPVP_KOS.ClassColored(ShortName(fullName), info.class), isTitle = true },
        { text = "" },
        { text = NS.KOS.SetMenuText(fullName), func = function()
            prepare()
            NS.KOS.ChangeKosStatus(fullName)
            done()
        end },
        { text = NS.KOS.ReasonMenuText(fullName), func = function()
            prepare()
            NS.KOS.AddPlayerWithReason(fullName)
            done()
        end },
    }
    if guild and guild ~= "" then
        items[#items + 1] = { text = NS.KOS.Guild.SetMenuText(guild), func = function()
            prepare()
            NS.KOS.Guild.ChangeKosGuildStatus(guild)
            done()
        end }
        items[#items + 1] = { text = NS.KOS.Guild.ReasonMenuText(guild), func = function()
            prepare()
            NS.KOS.Guild.AddGuildWithReason(guild)
            done()
        end }
    end
    return items
end

---------------------------------------------------------------------------------------------------
--|> BUILT-IN TABS
---------------------------------------------------------------------------------------------------

local function DateText(timestamp)
    return timestamp and timestamp > 0 and date("%Y-%m-%d", timestamp) or L["未知"]
end

local NAME_COLUMN = {
    key = "name", title = L["姓名"], width = 135,
    text = function(entry) return WorldPVP_KOS.ClassColored(entry.name, entry.class) end,
}
local LEVEL_COLUMN = { key = "level", title = L["等级"], width = 35, text = LevelText }
local CLASS_COLUMN = {
    key = "class", title = L["职业"], width = 75,
    text = function(entry) return WorldPVP_KOS.ClassName(entry.class) end,
}
local GUILD_COLUMN = { key = "guild", title = L["公会"], width = 135 }
local REASON_TEXT = function(entry) return GOLD .. (entry.reason or "") .. "|r" end

--: KOS players
local PLAYER_TAB = {
    columns = {
        NAME_COLUMN, LEVEL_COLUMN, CLASS_COLUMN, GUILD_COLUMN,
        { key = "reason", title = "Reason", width = 140, text = REASON_TEXT },
        { key = "addedTime", title = L["添加时间"], width = 80, text = function(entry) return DateText(entry.addedTime) end },
    },
    sortKey = "addedTime",
    ascending = false,
    countLabel = L["名玩家"],
    entries = function()
        local entries = {}
        for fullName in pairs(NS.KosList) do
            local info = NS.KosInfo[fullName] or {}
            local seen = NS.PlayerDB[fullName] or {}
            local name = ShortName(fullName)
            entries[#entries + 1] = {
                fullName = fullName,
                name = name,
                tie = name,
                level = NumberOrZero(info.L or seen.L),
                class = info.C or seen.C or "",
                guild = info.G or seen.G or "",
                reason = info.reason or "",
                addedTime = NumberOrZero(info.addedTime),
            }
        end
        return entries
    end,
    tooltip = function(entry, tooltip)
        WorldPVP_KOS.PlayerTooltip(entry, tooltip)
        if entry.addedTime > 0 then
            local c = NORMAL_FONT_COLOR
            tooltip:AddLine(L["添加时间: "] .. date("%Y-%m-%d %H:%M:%S", entry.addedTime), c.r, c.g, c.b)
        end
    end,
    menu = WorldPVP_KOS.PlayerMenu,
    buttons = {
        { text = L["添加"], onClick = function() WorldPVP_AddKOSPlayerDialog:Show() end },
        { text = L["清空"], onClick = function() StaticPopup_Show("WorldPVP_CONFIRM_CLEAR_KOS_PLAYER_LIST") end },
    },
}

--: KOS guilds
local GUILD_TAB = {
    columns = {
        { key = "name", title = L["公会"], width = 220, text = function(entry) return "|cff37ff37" .. entry.name .. "|r" end },
        { key = "reason", title = "Reason", width = 300, text = REASON_TEXT },
        { key = "addedTime", title = L["添加时间"], width = 80, text = function(entry) return DateText(entry.addedTime) end },
    },
    sortKey = "addedTime",
    ascending = false,
    countLabel = L["个公会"],
    entries = function()
        local entries = {}
        for key, data in pairs(NS.KosGuildList) do
            local name = data.name or ShortName(key)
            entries[#entries + 1] = {
                key = key,
                name = name,
                tie = name,
                server = data.server or "",
                reason = data.reason or "",
                addedTime = NumberOrZero(data.addedTime),
            }
        end
        return entries
    end,
    tooltip = function(entry, tooltip)
        tooltip:SetText("|cffffd700[" .. entry.name .. "]|r", 1, 1, 1)
        if entry.reason ~= "" then
            tooltip:AddLine("Reason: " .. entry.reason, 1, 1, 1, true)
        end
        if entry.addedTime > 0 then
            local c = NORMAL_FONT_COLOR
            tooltip:AddLine(L["添加时间: "] .. date("%Y-%m-%d %H:%M:%S", entry.addedTime), c.r, c.g, c.b)
        end
    end,
    menu = function(entry)
        local icon = "|TInterface/Addons/WeizForever/Media/Icons/kosGuild.tga:0|t "
        return {
            { text = "|cffffd700[" .. entry.name .. "]|r", isTitle = true },
            { text = "" },
            { text = icon .. NS.KOS.Guild.ReasonMenuText(entry.name), func = function()
                NS.KOS.PromptReason("guild", entry.name)
            end },
            { text = icon .. "|cff8fdaff" .. L["移除"] .. "|r |cff00ff00" .. L["KOS公会"] .. "|r", func = function()
                NS.KOS.Guild.RemoveGuild(entry.name, entry.server)
                WorldPVP_KOS:RefreshCurrent()
                NS.PrintAddonMessage(icon .. "|cff8fdaff" .. L["移除"] .. "|r |cff666666:|r |cff00ff00[" .. entry.name .. "]|r")
            end },
        }
    end,
    buttons = {
        { text = L["添加"], onClick = function() WorldPVP_AddKOSGuildDialog:Show() end },
        { text = L["清空"], onClick = function() StaticPopup_Show("WorldPVP_CONFIRM_CLEAR_KOS_GUILD_LIST") end },
    },
}

--: Wins and losses
local WINLOSE_TAB = {
    columns = {
        NAME_COLUMN, LEVEL_COLUMN, CLASS_COLUMN, GUILD_COLUMN,
        { key = "kos", title = "KOS", width = 60, text = function(entry) return WorldPVP_KOS.KosLabel(entry.kind) end },
        { key = "wins", title = L["胜"], width = 60, text = function(entry) return "|cff4cff4c" .. entry.wins .. "|r" end },
        { key = "losses", title = L["负"], width = 60, text = function(entry) return "|cffff4c4c" .. entry.losses .. "|r" end },
    },
    sortKey = "name",
    ascending = true,
    countLabel = L["名玩家"],
    entries = function()
        local entries = {}
        local me = UnitName("player")
        local accountWide = NS.Options and NS.Options.KOS and NS.Options.KOS.WinLoseAccountWide
        for _, data in pairs(NS.WinLoseData or {}) do
            if data.N and data.R then
                local wins, losses
                if accountWide then
                    wins, losses = data.AW or 0, data.AL or 0
                else
                    local mine = data[me]
                    wins, losses = mine and mine.W or 0, mine and mine.L or 0
                end
                if wins > 0 or losses > 0 then
                    local fullName = data.N .. "-" .. data.R
                    local info = NS.KosInfo[fullName] or {}
                    local seen = NS.PlayerDB[fullName] or {}
                    local guild = seen.G or info.G or data.G or ""
                    local kind = WorldPVP_KOS.KosKind(fullName, guild)
                    entries[#entries + 1] = {
                        fullName = fullName,
                        name = data.N,
                        tie = data.N,
                        level = NumberOrZero(seen.L or info.L or data.L),
                        class = seen.C or info.C or data.C or "",
                        guild = guild,
                        kind = kind,
                        kos = WorldPVP_KOS.KosRank(kind),
                        wins = wins,
                        losses = losses,
                    }
                end
            end
        end
        return entries
    end,
    tooltip = function(entry, tooltip)
        WorldPVP_KOS.PlayerTooltip(entry, tooltip)
        tooltip:AddLine("|cff4cff4c" .. L["胜"] .. ": " .. entry.wins .. "|r  |cffff4c4c" .. L["负"] .. ": " .. entry.losses .. "|r")
    end,
    menu = WorldPVP_KOS.PlayerMenu,
}

local function BuildTabs()
    if built then
        return
    end
    built = true
    WorldPVP_KOS.selectedTab = WorldPVP_KOS.selectedTab or 1
    AddTab(L["KOS玩家"], PLAYER_TAB)
    AddTab(L["KOS公会"], GUILD_TAB)
    AddTab(L["KOS胜负"], WINLOSE_TAB)
end

-- Adds a tab for another addon, after the built-in ones. spec is described above CreateList.
-- Returns the list, whose :Rebuild() redraws it.
function WorldPVP_KOS:RegisterTab(title, spec)
    BuildTabs()
    return AddTab(title, spec)
end

---------------------------------------------------------------------------------------------------
--|> WINDOW
---------------------------------------------------------------------------------------------------

function NS.KOS.ShowKOSPlayerList()
    if not NS.KosList then
        return
    end
    WorldPVP_KOS:Show()
end

function WorldPVP_KOS:OnInitialize()
    self.selectedTab = self.selectedTab or 1
end

function WorldPVP_KOS:OnShow()
    BuildTabs()
    if not self.initialized then
        self.initialized = true
        WorldPVP_KOSFrameTitle:SetText(L["KOS列表"])

        WorldPVP_AddKOSPlayerDialogTitle:SetText(L["添加KOS玩家"])
        WorldPVP_AddKOSPlayerDialogNameLabel:SetText(L["玩家名字"])
        WorldPVP_AddKOSPlayerDialogServerLabel:SetText(L["服务器（留空=当前服务器）"])
        WorldPVP_AddKOSPlayerDialogOkayButton:SetText(L["确定"])
        WorldPVP_AddKOSPlayerDialogCancelButton:SetText(L["取消"])

        WorldPVP_AddKOSGuildDialogTitle:SetText(L["添加KOS公会"])
        WorldPVP_AddKOSGuildDialogNameLabel:SetText(L["公会名称"])
        WorldPVP_AddKOSGuildDialogServerLabel:SetText(L["服务器（留空=当前服务器）"])
        WorldPVP_AddKOSGuildDialogOkayButton:SetText(L["确定"])
        WorldPVP_AddKOSGuildDialogCancelButton:SetText(L["取消"])

        self:UpdateTabButtons()
    end
    self:RefreshCurrent()
    PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
end

function WorldPVP_KOS:OnDisable()
    self:Hide()
end

function WorldPVP_KOS:Show()
    BuildTabs()
    for _, tab in ipairs(tabs) do
        tab.list.filterBox:SetText("")
    end
    WorldPVP_KOSFrame:Show()
end

function WorldPVP_KOS:Hide()
    -- the frame re-shows itself unless it was closed on purpose
    WorldPVP_KOSFrame.manualClose = true
    WorldPVP_KOSFrame:Hide()
end

function WorldPVP_KOS:Toggle()
    if WorldPVP_KOSFrame:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

function WorldPVP_KOS:IsShown()
    return WorldPVP_KOSFrame:IsShown()
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function()
    WorldPVP_KOS:OnInitialize()
end)

--> AddKOSPlayerDialog OnClick <-------------------------------------
function WorldPVP_AddKOSPlayerDialog_OnClick()
    local playerName = WorldPVP_AddKOSPlayerDialogNameEdit:GetText()
    local serverName = WorldPVP_AddKOSPlayerDialogServerEdit:GetText()
    if playerName and playerName ~= "" then
        NS.KOS.AddPlayerManual(playerName, serverName)
    end
    WorldPVP_AddKOSPlayerDialog:Hide()
end

--> AddKOSGuildDialog OnClick <-------------------------------------
function WorldPVP_AddKOSGuildDialog_OnClick()
    local guildName = WorldPVP_AddKOSGuildDialogNameEdit:GetText()
    local serverName = WorldPVP_AddKOSGuildDialogServerEdit:GetText()
    if guildName and guildName ~= "" then
        NS.KOS.Guild.AddGuildManual(guildName, serverName)
    end
    WorldPVP_AddKOSGuildDialog:Hide()
end

--> Open the KOS list from chat or a keybind <-------------------------
function WorldPVP_ToggleKOSList()
    if WorldPVP_KOS:IsShown() then
        WorldPVP_KOS:Hide()
    else
        NS.KOS.ShowKOSPlayerList()
    end
end

SLASH_WEIZFOREVERKOS1 = "/kos"
SLASH_WEIZFOREVERKOS2 = "/koslist"
SlashCmdList.WEIZFOREVERKOS = WorldPVP_ToggleKOSList
