-- DruidMacros options panel: Esc > Options > AddOns > DruidMacros, or /dmac
local ADDON, ns = ...
local DM = ns.DM

local ORANGE = "|cffff7d0a"
local GREEN, GREY, RED, WHITE = "|cff40ff40", "|cff9d9d9d", "|cffff5050", "|cffffffff"
local MODKEYS = { LSHIFT = 1, RSHIFT = 1, LCTRL = 1, RCTRL = 1, LALT = 1, RALT = 1, LMETA = 1, RMETA = 1 }

local panel, category, rows, headers = nil, nil, {}, {}
local capturing -- row currently waiting for a key press

local function KeyText(key)
    if not key or key == "" then return GREY .. "Not bound|r" end
    return GetBindingText and GetBindingText(key) or key
end

local function ActionText(action)
    local macro = action:match("^MACRO (.+)")
    if macro then return "macro \"" .. macro .. "\"" end
    local t = _G["BINDING_NAME_" .. action]
    return t or action
end

local function StopCapture()
    if capturing then
        capturing.keyBtn:EnableKeyboard(false)
        capturing.keyBtn:SetScript("OnKeyDown", nil)
        capturing = nil
    end
    DM.RefreshOptions()
end

-- Confirm before taking a key that something else uses.
StaticPopupDialogs["DRUIDMACROS_TAKEKEY"] = {
    text = "%s is bound to %s.\n\nUse it for DM %s instead?\n(The old binding comes back if you unbind it here.)",
    button1 = YES, button2 = NO,
    OnAccept = function(_, data) DM:BindKey(data.m, data.key, true) end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

local function TryBind(m, key)
    local ok, taken = DM:BindKey(m, key, false)
    if not ok and taken then
        StaticPopup_Show("DRUIDMACROS_TAKEKEY", KeyText(key), ActionText(taken), m.name, { m = m, key = key })
    end
end

local function StartCapture(row)
    if InCombatLockdown() then return end
    if capturing then StopCapture() end
    capturing = row
    row.keyBtn:SetText(ORANGE .. "Press a key...|r")
    row.keyBtn:EnableKeyboard(true)
    row.keyBtn:SetPropagateKeyboardInput(false)
    row.keyBtn:SetScript("OnKeyDown", function(self, key)
        if MODKEYS[key] then return end
        if key == "ESCAPE" then StopCapture(); return end
        local combo = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
            .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
        local m = row.m
        StopCapture()
        TryBind(m, combo)
    end)
end

local function MakeRow(parent, m, y)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(600, 34)
    row:SetPoint("TOPLEFT", 0, y)
    row.m = m

    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetPoint("LEFT", 0, 0)
    row.check:SetScript("OnClick", function(self) DM:SetEnabled(m.id, self:GetChecked()) end)

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.name:SetPoint("LEFT", row.check, "RIGHT", 4, 0)
    row.name:SetWidth(110); row.name:SetJustifyH("LEFT")
    row.name:SetText(m.name)

    row.state = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.state:SetPoint("LEFT", row.name, "RIGHT", 6, 0)
    row.state:SetWidth(270); row.state:SetJustifyH("LEFT"); row.state:SetWordWrap(false)

    row.keyBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.keyBtn:SetSize(120, 22)
    row.keyBtn:SetPoint("LEFT", row.state, "RIGHT", 6, 0)
    row.keyBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.keyBtn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if capturing then StopCapture() end
            DM:BindKey(m, "", false)
        else
            StartCapture(row)
        end
    end)
    row.keyBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Hotkey")
        GameTooltip:AddLine("Left-click, then press a key (Esc cancels).", 1, 1, 1)
        GameTooltip:AddLine("Right-click to unbind.", 1, 1, 1)
        GameTooltip:AddLine("Suggested: " .. KeyText(m.key), 0.6, 0.6, 0.6)
        if m.desc:find("Ctrl") then
            GameTooltip:AddLine("This macro uses Ctrl as a modifier, so don't bind it to a Ctrl key.", 1, 0.5, 0.2, true)
        end
        GameTooltip:Show()
    end)
    row.keyBtn:SetScript("OnLeave", GameTooltip_Hide)

    -- hover the name/state for description + current macro text
    local hover = CreateFrame("Frame", nil, row)
    hover:SetPoint("LEFT", row.name, "LEFT"); hover:SetPoint("RIGHT", row.state, "RIGHT")
    hover:SetHeight(30)
    hover:SetScript("OnEnter", function(self)
        local st = DM.status[m.id] or {}
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("DM " .. m.name)
        GameTooltip:AddLine(m.desc, 1, 1, 1, true)
        if st.body then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Current macro:", 0.6, 0.6, 0.6)
            for line in st.body:gmatch("[^\n]+") do GameTooltip:AddLine(line, 0.8, 0.8, 0.8, true) end
        end
        GameTooltip:Show()
    end)
    hover:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

function DM.RefreshOptions()
    if not panel then return end
    for _, row in ipairs(rows) do
        local m, st = row.m, DM.status[row.m.id] or {}
        local on = DM.db.enabled[m.id]
        local roleOn = DM.db.roles[m.group]
        row.check:SetChecked(on)
        row.check:SetEnabled(roleOn)
        row:SetAlpha(roleOn and 1 or 0.45)
        if not roleOn then
            row.state:SetText(GREY .. "Role off|r")
        elseif not on then
            row.state:SetText(GREY .. "Off|r")
        elseif st.ok and st.clash then
            row.state:SetText(RED .. "Key also used by DM " .. st.clash .. " - rebind one|r")
        elseif st.ok and DM.db.placeOnBars and st.barsFull then
            row.state:SetText(GREEN .. "Active|r  " .. RED .. "no empty button on " .. st.barsFull .. " bar|r")
        elseif st.ok and DM.db.placeOnBars and st.onBars then
            row.state:SetText(GREEN .. "Active|r  " .. GREY .. "on " .. st.onBars .. " bar|r")
        elseif st.ok then
            row.state:SetText(GREEN .. "Active|r  " .. GREY .. "drag \"DM " .. m.name .. "\" from /macro to a button|r")
        elseif st.note then
            row.state:SetText(RED .. st.note .. "|r")
        else
            row.state:SetText(GREY .. "Waiting for: " .. (st.missing or "?") .. "|r")
        end
        if capturing ~= row then row.keyBtn:SetText(KeyText(DM.db.keys[m.id])) end
    end
    for _, h in ipairs(headers) do h.check:SetChecked(DM.db.roles[h.gid]) end
    for _, c in ipairs(panel.opts or {}) do c:SetChecked(DM.db[c.key]) end
    if panel.spellState then
        local ss = DM.spellStatus
        if not DM.db.placeSpells then
            panel.spellState:SetText("")
        elseif #ss.waiting > 0 then
            panel.spellState:SetText(RED .. "No empty button for: " .. table.concat(ss.waiting, ", ")
                .. "|r " .. GREY .. "(clear a button, then click Put on bars again)|r")
        else
            panel.spellState:SetText(GREEN .. "All your spells are on your bars.|r"
                .. (ss.upgraded > 0 and (GREY .. "  Ranks upgraded this session: " .. ss.upgraded .. "|r") or ""))
        end
    end
end

function DM.CreateOptions()
    if panel then return end
    panel = CreateFrame("Frame")
    panel.name = "DruidMacros"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(ORANGE .. "DruidMacros|r")

    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    sub:SetWidth(600); sub:SetJustifyH("LEFT")
    sub:SetText("Switch on the roles you play, then tick the macros you want. Each one rebuilds itself as you learn spells, and always casts your highest rank. "
        .. "Hover a name to see the macro text. Letter hotkeys are optional extras. Roles can share keys (e.g. E is Shred, Rejuv and Starfire); "
        .. "if two roles that are both on want the same key, the row tells you. Keys used by other things are never taken without asking.")

    -- Action bar options
    local function Opt(anchor, key, text, dy)
        local c = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        c:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", anchor == sub and -4 or 0, dy)
        c:SetScript("OnClick", function(self) DM:SetOption(key, self:GetChecked()) end)
        c.key = key
        local l = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        l:SetPoint("LEFT", c, "RIGHT", 2, 0); l:SetText(text)
        panel.opts = panel.opts or {}
        panel.opts[#panel.opts + 1] = c
        return c, l
    end
    local bc, bl = Opt(sub, "placeSpells", "Put every spell I learn on my bars (by form)", -8)
    local mc = Opt(bc, "placeOnBars", "Put the DM macros on my bars too", 2)
    local rc = Opt(mc, "upgradeRanks", "Keep spells on my bars at their highest rank", 2)

    local spellState = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    spellState:SetPoint("TOPLEFT", rc, "BOTTOMLEFT", 4, -2)
    spellState:SetWidth(600); spellState:SetJustifyH("LEFT")
    panel.spellState = spellState

    local again = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    again:SetSize(150, 22); again:SetPoint("LEFT", bl, "RIGHT", 12, 0)
    again:SetText("Put on bars again")
    again:SetScript("OnClick", function() DM:ResetPlacement() end)
    again:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Put on bars again")
        GameTooltip:AddLine("Re-adds any spell or macro you dragged off a bar. Still only uses empty buttons.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    again:SetScript("OnLeave", GameTooltip_Hide)

    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", spellState, "BOTTOMLEFT", 0, -4)
    help:SetWidth(600); help:SetJustifyH("LEFT")
    help:SetText(GREY .. "Your main bar (number keys 1 to =) changes with your form: caster, Cat/Prowl, and Bear use their respective action pages. "
        .. "Prowl openers share the Cat page; Moonkin uses the normal caster page. Bear spells go on the Bear page, Cat spells on the Cat page, and other spells use the caster page with Bottom Left/Bottom Right overflow. "
        .. "Forms stay on your stance bar. Only empty buttons are used. New spells are currently added automatically, and new ranks replace old ones in place. "
        .. "If you heal with lower ranks on purpose, untick \"highest rank\". To preview the new non-destructive layout planner, type /dmac preview cat (or bear, caster, travel). "
        .. "To place a macro yourself: type /macro and drag the \"DM\" macro onto a button.|r")

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", help, "BOTTOMLEFT", 0, -10)
    scroll:SetPoint("BOTTOMRIGHT", -30, 50)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(600, 10)
    scroll:SetScrollChild(content)

    local y = 0
    for _, g in ipairs(DM.groups) do
        -- role header with its own on/off switch
        local h = CreateFrame("Frame", nil, content)
        h:SetSize(600, 30); h:SetPoint("TOPLEFT", 0, y - 4); h.gid = g.id
        h.check = CreateFrame("CheckButton", nil, h, "UICheckButtonTemplate")
        h.check:SetPoint("LEFT", 0, 0)
        h.check:SetScript("OnClick", function(self) DM:SetRole(g.id, self:GetChecked()) end)
        local t = h:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        t:SetPoint("LEFT", h.check, "RIGHT", 4, 0)
        t:SetText(WHITE .. g.label .. "|r")
        local line = h:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(1, 0.49, 0.04, 0.5)
        line:SetPoint("BOTTOMLEFT", 0, 0); line:SetPoint("BOTTOMRIGHT", 0, 0); line:SetHeight(1)
        headers[#headers + 1] = h
        y = y - 38
        for _, m in ipairs(DM.macros) do
            if m.group == g.id then
                local r = MakeRow(content, m, y)
                r:SetPoint("TOPLEFT", 24, y) -- indent under the role
                rows[#rows + 1] = r
                y = y - 34
            end
        end
        y = y - 6
    end
    content:SetHeight(-y + 10)

    local function Btn(text, x, fn)
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetSize(130, 24); b:SetPoint("BOTTOMLEFT", x, 16); b:SetText(text)
        b:SetScript("OnClick", fn)
        return b
    end
    Btn("Enable all", 16, function() for _, m in ipairs(DM.macros) do DM.db.enabled[m.id] = true end DM:Sync(); DM.AssignSuggestedKeys(); DM:Sync() end)
    Btn("Disable all", 152, function() for _, m in ipairs(DM.macros) do DM.db.enabled[m.id] = false end DM:Sync() end)
    Btn("Use suggested keys", 288, function()
        local skipped = {}
        for _, m in ipairs(DM.macros) do
            if DM:IsActive(m) and DM.db.keys[m.id] ~= m.key then
                local ok, taken = DM:BindKey(m, m.key, false)
                if not ok and taken then skipped[#skipped + 1] = KeyText(m.key) .. " (" .. ActionText(taken) .. ")" end
            end
        end
        if #skipped > 0 then
            print(ORANGE .. "DruidMacros:|r left these alone because they're in use: " .. table.concat(skipped, ", ")
                .. ". Click the key button on that row to take one over.")
        end
    end)
    Btn("Rebuild now", 424, function() DM:Sync() end)

    panel:SetScript("OnShow", DM.RefreshOptions)
    panel:SetScript("OnHide", function() if capturing then StopCapture() end end)

    if Settings and Settings.RegisterCanvasLayoutCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, "DruidMacros")
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
    DM.RefreshOptions()
end

function DM.OpenOptions()
    if not panel then DM.CreateOptions() end
    if Settings and Settings.OpenToCategory and category then
        Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end
