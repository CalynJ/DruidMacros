-- DruidMacros 1.2.0 ability library and profile editor.
-- This editor changes saved layout preferences only. Action-bar application is
-- deliberately kept separate until form-page behavior is verified in-client.
local ADDON, ns = ...
local DM = ns.DM

local profiles = { "cat", "prowl", "bear", "caster", "balance", "restoration", "travel" }
local labels = {
    cat = "Cat", prowl = "Prowl", bear = "Bear",
    caster = "Caster", balance = "Balance", restoration = "Restoration", travel = "Travel",
}
local panel, scrollChild, rows, category
local activeProfile = "cat"

local function ProfileData(id)
    DM.db.profiles[id] = DM.db.profiles[id] or {}
    local p = DM.db.profiles[id]
    p.order = p.order or {}
    p.priorityOverrides = p.priorityOverrides or {}
    p.slotAssignments = p.slotAssignments or {}
    p.keyOverrides = p.keyOverrides or {}
    p.modeByAbility = p.modeByAbility or {}
    p.excluded = p.excluded or {}
    return p
end

local function OrderMap(p)
    local map = {}
    for i, id in ipairs(p.order) do map[id] = i end
    return map
end

local function MoveAbility(p, id, delta, sorted)
    local order, found = p.order, nil
    -- Materialize the current recommended order the first time the player
    -- customizes it, then append newly learned abilities as they appear.
    local present = {}
    for _, value in ipairs(order) do present[value] = true end
    for _, ability in ipairs(sorted or {}) do
        if not present[ability.id] then
            order[#order + 1] = ability.id
            present[ability.id] = true
        end
    end
    for i, value in ipairs(order) do
        if value == id then found = i; break end
    end
    if not found then return end
    local target = math.max(1, math.min(#order, found + delta))
    if target == found then return end
    table.remove(order, found)
    table.insert(order, target, id)
    p.customized = true
end

local function MakeText(parent, layer, template, point, relative, x, y, width)
    local fs = parent:CreateFontString(nil, layer, template)
    fs:SetPoint(point, relative or parent, point, x or 0, y or 0)
    if width then fs:SetWidth(width) end
    return fs
end

local function Button(parent, text, width, callback)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(text)
    b:SetScript("OnClick", callback)
    return b
end

local function Refresh()
    if not panel or not DM.db or not ns.Registry then return end
    for _, row in ipairs(rows or {}) do row:Hide() end
    rows = {}
    local p = ProfileData(activeProfile)
    local order = OrderMap(p)
    local abilities = ns.Registry.GetAll() or {}
    local sorted = {}
    for _, ability in ipairs(abilities) do
        local eligible = false
        for _, profile in ipairs(ability.profiles or {}) do
            if profile == activeProfile or (activeProfile == "prowl" and profile == "cat") then
                eligible = true
                break
            end
        end
        if eligible then sorted[#sorted + 1] = ability end
    end
    table.sort(sorted, function(a, b)
        local ai, bi = order[a.id] or math.huge, order[b.id] or math.huge
        if ai ~= bi then return ai < bi end
        local ap = (a.priorityByProfile and a.priorityByProfile[activeProfile]
            and a.priorityByProfile[activeProfile][a.name]) or a.defaultPriority or 70
        local bp = (b.priorityByProfile and b.priorityByProfile[activeProfile]
            and b.priorityByProfile[activeProfile][b.name]) or b.defaultPriority or 70
        if ap ~= bp then return ap < bp end
        return (a.learnedOrder or 9999) < (b.learnedOrder or 9999)
    end)

    local y = -4
    for index, ability in ipairs(sorted) do
        local row = CreateFrame("Frame", nil, scrollChild)
        row:SetSize(610, 34)
        row:SetPoint("TOPLEFT", 4, y)
        rows[#rows + 1] = row

        local excluded = p.excluded[ability.id] == true
        local name = MakeText(row, "ARTWORK", "GameFontNormal", "LEFT", row, 4, 0, 155)
        name:SetJustifyH("LEFT")
        name:SetText((excluded and "|cff888888" or "|cffffffff") .. ability.name .. "|r")

        local category = MakeText(row, "ARTWORK", "GameFontHighlightSmall", "LEFT", row, 165, 0, 82)
        category:SetJustifyH("LEFT")
        category:SetText(ability.category or "utility")

        local mode = p.modeByAbility[ability.id] or "spell"
        local modeButton = Button(row, mode == "macro" and "Macro" or "Spell", 66, function()
            p.modeByAbility[ability.id] = mode == "macro" and "spell" or "macro"
            p.customized = true
            Refresh()
        end)
        modeButton:SetPoint("LEFT", row, "LEFT", 260, 0)

        local includeButton = Button(row, excluded and "Include" or "Exclude", 72, function()
            p.excluded[ability.id] = not p.excluded[ability.id] or nil
            p.customized = true
            Refresh()
        end)
        includeButton:SetPoint("LEFT", modeButton, "RIGHT", 5, 0)

        local up = Button(row, "Up", 42, function()
            MoveAbility(p, ability.id, -1, sorted)
            Refresh()
        end)
        up:SetPoint("LEFT", includeButton, "RIGHT", 5, 0)
        local down = Button(row, "Down", 48, function()
            MoveAbility(p, ability.id, 1, sorted)
            Refresh()
        end)
        down:SetPoint("LEFT", up, "RIGHT", 3, 0)

        local priority = MakeText(row, "ARTWORK", "GameFontHighlightSmall", "LEFT", row, 505, 0, 70)
        local displayPriority = (ability.priorityByProfile and ability.priorityByProfile[activeProfile]
            and ability.priorityByProfile[activeProfile][ability.name]) or ability.defaultPriority or 70
        priority:SetText("P" .. tostring(displayPriority))
        if index == 1 then up:Disable() end
        if index == #sorted then down:Disable() end
        if excluded then
            modeButton:Disable()
            up:Disable()
            down:Disable()
        end
        y = y - 36
    end
    scrollChild:SetHeight(math.max(1, -y + 8))
    if panel.profileLabel then
        panel.profileLabel:SetText("Profile: " .. (labels[activeProfile] or activeProfile))
    end
    if panel.countLabel then
        panel.countLabel:SetText(#sorted .. " learned abilities available in this profile")
    end
end

local function BuildPanel()
    if panel then return end
    panel = CreateFrame("Frame")
    panel.name = "DruidMacros - Abilities"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("|cffff7d0aDruidMacros|r - Ability Library")

    local intro = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    intro:SetWidth(620)
    intro:SetJustifyH("LEFT")
    intro:SetText("Choose which learned abilities belong in each form profile and order the list. Use /dmac preview <profile> to inspect a layout, /dmac apply <profile> to apply it, and /dmac release <profile> to remove only buttons still owned by DruidMacros. Empty slots may be claimed; occupied player buttons are never replaced. Spell or macro mode is selected per ability. Excluded abilities remain learned and can be included again.")

    local profileLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    profileLabel:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -14)
    panel.profileLabel = profileLabel

    local anchor = profileLabel
    for _, id in ipairs(profiles) do
        local b = Button(panel, labels[id], 72, function()
            activeProfile = id
            Refresh()
        end)
        b:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
        anchor = b
    end

    local density = Button(panel, "Toggle compact / expanded", 178, function()
        DM.db.settings.layoutDensity = DM.db.settings.layoutDensity == "compact" and "expanded" or "compact"
        DM.db.settings.layoutDensity = DM.db.settings.layoutDensity or "compact"
        Refresh()
        if DM.PreviewLayout then DM:PreviewLayout(activeProfile) end
    end)
    density:SetPoint("TOPLEFT", profileLabel, "BOTTOMLEFT", 0, -10)

    local preview = Button(panel, "Preview profile", 120, function()
        if DM.PreviewLayout then DM:PreviewLayout(activeProfile) end
    end)
    preview:SetPoint("LEFT", density, "RIGHT", 8, 0)

    local count = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    count:SetPoint("LEFT", preview, "RIGHT", 10, 0)
    panel.countLabel = count

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", density, "BOTTOMLEFT", 0, -12)
    scroll:SetPoint("BOTTOMRIGHT", -34, 38)
    scrollChild = CreateFrame("Frame", nil, scroll)
    scrollChild:SetSize(610, 1)
    scroll:SetScrollChild(scrollChild)

    panel:SetScript("OnShow", Refresh)
    if InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    elseif Settings and Settings.RegisterCanvasLayoutCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    end
    DM.RefreshAbilityOptions = Refresh
    DM.OpenAbilityOptions = function()
        if not panel then BuildPanel() end
        if Settings and Settings.OpenToCategory and category then
            Settings.OpenToCategory(category:GetID())
        elseif InterfaceOptionsFrame_OpenToCategory then
            InterfaceOptionsFrame_OpenToCategory(panel)
            InterfaceOptionsFrame_OpenToCategory(panel)
        end
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("PLAYER_TALENT_UPDATE")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        if DM.db then BuildPanel(); Refresh() end
    elseif panel and panel:IsShown() then
        -- Core owns spell/talent synchronization and coalesces it after the
        -- event. The panel only refreshes its presentation.
        Refresh()
    end
end)
