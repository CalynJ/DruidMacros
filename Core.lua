-- DruidMacros: toggleable druid macros that rebuild themselves as you learn spells.
-- Macros are character-specific, named "DM <name>", and only macros this addon
-- created are ever edited or deleted.

local ADDON, ns = ...
local DM = {}
ns.DM = DM
_G.DruidMacros = DM

local ICON = 134400 -- question mark: lets #showtooltip pick the spell icon
local PREFIX = "DM "

---------------------------------------------------------------------------
-- Spell knowledge (reads your spellbook, so talents count too)
---------------------------------------------------------------------------
local known = {}

local function ScanSpellbook()
    wipe(known)
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
        local bank = Enum.SpellBookSpellBank.Player
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
            if info and not info.offSpecID then
                for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
                    if item and item.name and item.itemType ~= Enum.SpellBookItemType.Flyout
                        and not item.isPassive and not item.isOffSpec then
                        known[item.name] = true
                    end
                end
            end
        end
    elseif GetNumSpellTabs then -- older clients
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, num = GetSpellTabInfo(tab)
            for slot = offset + 1, offset + num do
                local name = GetSpellBookItemName(slot, BOOKTYPE_SPELL)
                if name then known[name] = true end
            end
        end
    end
end

local function K(name) return known[name] == true end
DM.Known = K

---------------------------------------------------------------------------
-- Macro library. build() returns the macro body, or nil plus what's missing.
-- Bodies cast by name with no rank, so they always use your highest rank.
---------------------------------------------------------------------------
-- Join "[cond] Spell" clauses that you know; the last clause has no condition.
local function Clauses(list)
    local parts = {}
    for _, c in ipairs(list) do
        if K(c[2]) then parts[#parts + 1] = (c[1] ~= "" and (c[1] .. " ") or "") .. c[2] end
    end
    return #parts > 0 and table.concat(parts, "; ") or nil
end

DM.macros = {
    {
        id = "travel", name = "Travel", key = "Z", group = "all",
        desc = "Aquatic Form in water, Travel Form outdoors, Cat Form indoors. Press again to leave the form.",
        build = function()
            local c = Clauses({ { "[swimming]", "Aquatic Form" }, { "[outdoors]", "Travel Form" }, { "", "Cat Form" } })
            if not c then return nil, "Aquatic Form (16) / Travel Form (30) / Cat Form (20)" end
            return "#showtooltip\n/cast " .. c
        end,
    },
    {
        id = "catshift", name = "CatShift", key = "R", group = "melee",
        desc = "Cat Form from any form. In Cat Form it reshifts to break slows (full Energy with 5/5 Furor).",
        build = function()
            if not K("Cat Form") then return nil, "Cat Form (20)" end
            return "#showtooltip Cat Form\n/cancelform\n/cast Cat Form"
        end,
    },
    {
        id = "shred", name = "Shred", key = "E", group = "melee",
        desc = "Shred your target. Hold Ctrl to fire Tiger's Fury first (once learned).",
        build = function()
            if not K("Shred") then return nil, "Shred (20)" end
            local b = "#showtooltip Shred\n"
            if K("Tiger's Fury") then b = b .. "/cast [mod:ctrl,harm,nodead] Tiger's Fury\n" end
            return b .. "/cast [@target,harm,nodead] Shred"
        end,
    },
    {
        id = "opener", name = "Opener", key = "Q", group = "melee",
        desc = "Prowl if not stealthed; while prowling open with Ravage, or hold Ctrl for a Pounce stun.",
        build = function()
            if not K("Prowl") then return nil, "Prowl (20)" end
            local c = "[nostealth] Prowl"
            if K("Pounce") then c = c .. "; [mod:ctrl,@target,harm,nodead] Pounce" end
            if K("Ravage") then c = c .. "; [@target,harm,nodead] Ravage" end
            return "#showtooltip\n/cast " .. c
        end,
    },
    {
        id = "maul", name = "Maul", key = "T", group = "tank",
        desc = "Queue Maul on your next swing. With Primal Bite (talent) it fires Primal Bite too; hold Ctrl to skip Maul and save Rage.",
        build = function()
            if not K("Maul") then return nil, "Maul (10)" end
            if K("Primal Bite") then
                return "#showtooltip Primal Bite\n/cast [nomod:ctrl,@target,harm,nodead] Maul\n/cast [@target,harm,nodead] Primal Bite"
            end
            return "#showtooltip Maul\n/cast [@target,harm,nodead] Maul"
        end,
    },
    {
        id = "growl", name = "Growl", key = "G", group = "tank",
        desc = "Growl your mouseover or target and add Faerie Fire (pulls from 30 yd). Hold Ctrl for Challenging Roar instead of Faerie Fire.",
        build = function()
            if not K("Growl") then return nil, "Growl (10)" end
            local b = "#showtooltip Growl\n/cast [@mouseover,harm,nodead][@target,harm,nodead] Growl"
            local second = {}
            if K("Challenging Roar") then second[#second + 1] = "[mod:ctrl] Challenging Roar" end
            if K("Faerie Fire") then second[#second + 1] = "[@mouseover,harm,nodead][@target,harm,nodead] Faerie Fire" end
            if #second > 0 then b = b .. "\n/cast " .. table.concat(second, "; ") end
            return b
        end,
    },
    {
        id = "chargebash", name = "ChargeBash", key = "F", group = "tank",
        desc = "Feral Charge at range (talent, 8+ yd), Bash in melee. Works as a plain Bash key until you take Feral Charge.",
        build = function()
            local b = "#showtooltip\n"
            local any
            if K("Feral Charge") then b = b .. "/cast [@target,harm,nodead] Feral Charge\n"; any = true end
            if K("Bash") then b = b .. "/cast [@target,harm,nodead] Bash"; any = true end
            if not any then return nil, "Bash (14) / Feral Charge (talent)" end
            return (b:gsub("\n$", ""))
        end,
    },
    {
        id = "frenzy", name = "Frenzy", key = "X", group = "tank",
        desc = "Frenzied Regeneration. Hold Ctrl to Enrage first when Rage is low (Enrage lowers armor).",
        build = function()
            if not K("Frenzied Regeneration") then return nil, "Frenzied Regeneration (36)" end
            local b = "#showtooltip Frenzied Regeneration\n"
            if K("Enrage") then b = b .. "/cast [mod:ctrl] Enrage\n" end
            return b .. "/cast Frenzied Regeneration"
        end,
    },
    {
        id = "decurse", name = "Decurse", key = "SHIFT-E", group = "healer",
        desc = "Leaves form and casts Remove Curse on mouseover > target > you. Hold Ctrl for Abolish/Cure Poison. Every press drops your form.",
        build = function()
            local poison = (K("Abolish Poison") and "Abolish Poison") or (K("Cure Poison") and "Cure Poison")
            local curse = K("Remove Curse") and "Remove Curse"
            if not poison and not curse then return nil, "Cure Poison (trainer) / Remove Curse (24)" end
            local c = {}
            if poison and curse then
                c[1] = "[mod:ctrl,@mouseover,help,nodead][mod:ctrl,help,nodead][mod:ctrl,@player] " .. poison
                c[2] = "[@mouseover,help,nodead][help,nodead][@player] " .. curse
            else
                c[1] = "[@mouseover,help,nodead][help,nodead][@player] " .. (curse or poison)
            end
            return "#showtooltip\n/cancelform\n/cast " .. table.concat(c, "; ")
        end,
    },
    {
        id = "rebirth", name = "Rebirth", key = "SHIFT-R", group = "healer",
        desc = "Rebirth in combat, Revive out of combat, on a dead mouseover or target. Only drops your form when someone is dead.",
        build = function()
            local rb, rv = K("Rebirth"), K("Revive")
            if not rb and not rv then return nil, "Revive (12) / Rebirth (20)" end
            local c = {}
            if rb then c[#c + 1] = "[combat,@mouseover,help,dead][combat,help,dead] Rebirth" end
            if rv then c[#c + 1] = "[@mouseover,help,dead][help,dead] Revive" end
            return "#showtooltip\n/cancelform [@mouseover,help,dead][help,dead]\n/cast " .. table.concat(c, "; ")
        end,
    },
    {
        id = "innervate", name = "Innervate", key = "SHIFT-G", group = "healer",
        desc = "Leaves form and Innervates mouseover > target > you. Every press drops your form, so keep it off your tank bar.",
        build = function()
            if not K("Innervate") then return nil, "Innervate (40)" end
            return "#showtooltip Innervate\n/cancelform\n/cast [@mouseover,help,nodead][help,nodead][@player] Innervate"
        end,
    },
    -- Healer (Restoration)
    {
        id = "emergency", name = "Emergency", key = "Q", group = "healer",
        desc = "Nature's Swiftness (talent) then Healing Touch on mouseover > target > you. Hold Ctrl for Rebirth on a dead friend. Caster form only.",
        build = function()
            if not K("Healing Touch") then return nil, "Healing Touch (1)" end
            local b = "#showtooltip Healing Touch\n"
            if K("Nature's Swiftness") then b = b .. "/cast Nature's Swiftness\n" end
            local c = {}
            if K("Rebirth") then c[#c + 1] = "[mod:ctrl,@mouseover,help,dead][mod:ctrl,help,dead] Rebirth" end
            c[#c + 1] = "[@mouseover,help,nodead][help,nodead][@player] Healing Touch"
            return b .. "/cast " .. table.concat(c, "; ")
        end,
    },
    {
        id = "rejuv", name = "Rejuv", key = "E", group = "healer",
        desc = "Rejuvenation on mouseover > target > you. Hold Ctrl for Swiftmend (talent; needs your Rejuv or Regrowth on them). Caster form only.",
        build = function()
            if not K("Rejuvenation") then return nil, "Rejuvenation (4)" end
            local c = {}
            if K("Swiftmend") then c[1] = "[mod:ctrl,@mouseover,help,nodead][mod:ctrl,help,nodead][mod:ctrl,@player] Swiftmend" end
            c[#c + 1] = "[@mouseover,help,nodead][help,nodead][@player] Rejuvenation"
            return "#showtooltip\n/cast " .. table.concat(c, "; ")
        end,
    },
    -- Ranged DPS (Balance)
    {
        id = "nuke", name = "Nuke", key = "E", group = "ranged",
        desc = "Out of form: Moonkin Form (talent). In Moonkin or caster: Starfire, or Wrath with Ctrl. Plain Wrath until you learn Starfire.",
        build = function()
            if not K("Wrath") then return nil, "Wrath (1)" end
            local c = ""
            if K("Moonkin Form") then c = "[noform] Moonkin Form; " end
            if K("Starfire") then c = c .. "[mod:ctrl] Wrath; Starfire" else c = c .. "Wrath" end
            return "#showtooltip\n/cast " .. c
        end,
    },
    {
        id = "dot", name = "DoT", key = "Q", group = "ranged",
        desc = "Stops your cast and DoTs mouseover > target: Insect Swarm (talent), Moonfire with Ctrl. Moonfire on its own until you take Insect Swarm.",
        build = function()
            if not K("Moonfire") then return nil, "Moonfire (4)" end
            local c
            if K("Insect Swarm") then
                c = "[mod:ctrl,@mouseover,harm,nodead][mod:ctrl,@target,harm,nodead] Moonfire; [@mouseover,harm,nodead][@target,harm,nodead] Insect Swarm"
            else
                c = "[@mouseover,harm,nodead][@target,harm,nodead] Moonfire"
            end
            return "#showtooltip\n/stopcasting\n/cast " .. c
        end,
    },
    {
        id = "selfheal", name = "SelfHeal", key = "R", group = "ranged",
        desc = "Drops Moonkin and casts Regrowth on mouseover > target > you; Ctrl for instant Rejuvenation. Every press drops your form.",
        build = function()
            local rg, rj = K("Regrowth"), K("Rejuvenation")
            if not rg and not rj then return nil, "Rejuvenation (4) / Regrowth (12)" end
            local c = {}
            if rg and rj then
                c[1] = "[mod:ctrl,@mouseover,help,nodead][mod:ctrl,help,nodead][mod:ctrl,@player] Rejuvenation"
                c[2] = "[@mouseover,help,nodead][help,nodead][@player] Regrowth"
            else
                c[1] = "[@mouseover,help,nodead][help,nodead][@player] " .. (rg and "Regrowth" or "Rejuvenation")
            end
            return "#showtooltip\n/cancelform\n/cast " .. table.concat(c, "; ")
        end,
    },
    {
        id = "trinketsf", name = "TrinketSF", key = "T", group = "ranged",
        desc = "Opener: fires both on-use trinkets, then Starfire on your target. Does nothing without a live enemy targeted.",
        build = function()
            if not K("Starfire") then return nil, "Starfire (20)" end
            return "#showtooltip Starfire\n/stopmacro [@target,noharm][@target,dead]\n/use 13\n/use 14\n/cast [@target] Starfire"
        end,
    },
}


-- Role groups, in display order. Each can be switched on/off as a whole.
DM.groups = {
    { id = "all",    label = "All roles",              default = true  },
    { id = "healer", label = "Healer (Restoration)",   default = false },
    { id = "ranged", label = "Ranged DPS (Balance)",   default = false },
    { id = "melee",  label = "Melee DPS (Feral Cat)",  default = true  },
    { id = "tank",   label = "Tank (Feral Bear)",      default = true  },
}

DM.byId = {}
for i, m in ipairs(DM.macros) do m.order = i; DM.byId[m.id] = m end

---------------------------------------------------------------------------
-- Saved settings
---------------------------------------------------------------------------
local function InitDB()
    DruidMacrosDB = DruidMacrosDB or {}
    local db = DruidMacrosDB
    db.enabled = db.enabled or {}
    db.keys = db.keys or {}     -- id -> key ("" = deliberately unbound)
    db.prev = db.prev or {}     -- key -> action that was there before we took it
    db.roles = db.roles or {}
    for _, g in ipairs(DM.groups) do
        if db.roles[g.id] == nil then db.roles[g.id] = g.default end
    end
    for _, m in ipairs(DM.macros) do
        if db.enabled[m.id] == nil then db.enabled[m.id] = true end
    end
    DM.db = db
end

---------------------------------------------------------------------------
-- Macro + binding sync (both are blocked in combat, so we queue)
---------------------------------------------------------------------------
local pending = false
DM.status = {} -- id -> { ok=bool, missing=string, body=string, note=string }

local function MacroName(m) return PREFIX .. m.name end

-- A macro is live when its role and its own checkbox are both on.
function DM:IsActive(m) return self.db.roles[m.group] and self.db.enabled[m.id] end

local function UpsertMacro(m, body)
    local name = MacroName(m)
    local idx = GetMacroIndexByName(name)
    if idx and idx > 0 then
        local _, _, oldBody = GetMacroInfo(idx)
        if oldBody ~= body then EditMacro(idx, name, ICON, body) end
        return true
    end
    local _, numChar = GetNumMacros()
    if numChar >= (MAX_CHARACTER_MACROS or 18) then return false, "No free character macro slots" end
    CreateMacro(name, ICON, body, true)
    return true
end

local function RemoveMacro(m)
    local idx = GetMacroIndexByName(MacroName(m))
    if idx and idx > 0 then DeleteMacro(idx) end
end

local bindingsDirty = false

-- Give `key` to macro m. Refuses keys used by something else unless force.
function DM:BindKey(m, key, force)
    if InCombatLockdown() then print("|cffff7d0aDruidMacros:|r can't change keys in combat."); return false end
    local db = self.db
    -- drop the macro's old key first
    local old = db.keys[m.id]
    if old and old ~= "" and old ~= key then self:ReleaseKey(old, m) end
    if key == nil or key == "" then db.keys[m.id] = ""; self:Sync(); return true end
    local action = GetBindingAction(key, true)
    local mine = "MACRO " .. MacroName(m)
    if action and action ~= "" and action ~= mine then
        if not force then return false, action end
        -- if another DM macro had it, unassign that one
        -- if another live DM macro had it, unassign that one (macros in roles
        -- that are off may share keys; they only clash when both are on)
        for _, o in ipairs(DM.macros) do
            if o ~= m and db.keys[o.id] == key and self:IsActive(o) then db.keys[o.id] = "" end
        end
        if not action:find("^MACRO " .. PREFIX) then db.prev[key] = action end
    end
    db.keys[m.id] = key
    self:Sync()
    return true
end

-- Free a key we own, putting back whatever was there before.
function DM:ReleaseKey(key, m)
    if GetBindingAction(key, true) == "MACRO " .. MacroName(m) then
        local prev = self.db.prev[key]
        SetBinding(key, prev or nil)
        self.db.prev[key] = nil
        bindingsDirty = true
    end
end

function DM:Sync()
    if InCombatLockdown() then pending = true; return end
    pending = false
    ScanSpellbook()
    local db = self.db
    local claimed = {} -- key -> macro, so two live roles can't fight over one key
    for _, m in ipairs(DM.macros) do
        local st = { ok = false }
        DM.status[m.id] = st
        local body, missing = m.build()
        st.body, st.missing = body, missing
        if self:IsActive(m) and body then
            local ok, err = UpsertMacro(m, body)
            st.ok, st.note = ok, err
            local key = db.keys[m.id]
            if ok and key and key ~= "" then
                if claimed[key] then
                    st.clash = claimed[key].name
                else
                    claimed[key] = m
                    if GetBindingAction(key, true) ~= "MACRO " .. MacroName(m) then
                        SetBindingMacro(key, MacroName(m)); bindingsDirty = true
                    end
                end
            end
        else
            local key = db.keys[m.id]
            if key and key ~= "" then self:ReleaseKey(key, m) end
            RemoveMacro(m)
        end
    end
    if bindingsDirty then SaveBindings(GetCurrentBindingSet()); bindingsDirty = false end
    if DM.RefreshOptions then DM.RefreshOptions() end
end

-- Suggested keys for live macros that have never had a key, only where the
-- key is free and no other live DM macro already holds it.
local function AssignSuggestedKeys()
    local db = DM.db
    local held = {}
    for _, m in ipairs(DM.macros) do
        local k = db.keys[m.id]
        if DM:IsActive(m) and k and k ~= "" then held[k] = true end
    end
    for _, m in ipairs(DM.macros) do
        if db.keys[m.id] == nil and DM:IsActive(m) then
            local action = GetBindingAction(m.key, true)
            local free = (not action or action == "" or action == "MACRO " .. MacroName(m)
                or (action:find("^MACRO " .. PREFIX) ~= nil)) and not held[m.key]
            if free then db.keys[m.id] = m.key; held[m.key] = true end
            -- left nil if taken: retried whenever roles change
        end
    end
end
DM.AssignSuggestedKeys = AssignSuggestedKeys

function DM:SetEnabled(id, on)
    self.db.enabled[id] = on and true or false
    self:Sync()
    AssignSuggestedKeys(); self:Sync()
end

function DM:SetRole(groupId, on)
    if InCombatLockdown() then print("|cffff7d0aDruidMacros:|r can't change roles in combat."); return end
    self.db.roles[groupId] = on and true or false
    self:Sync()                 -- releases keys of roles switched off
    AssignSuggestedKeys(); self:Sync()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("SPELLS_CHANGED")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("PLAYER_TALENT_UPDATE")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
local ready = false
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        local _, class = UnitClass("player")
        if class ~= "DRUID" then f:UnregisterAllEvents(); return end
        InitDB()
        AssignSuggestedKeys()
        ready = true
        DM:Sync()
        if DM.CreateOptions then DM.CreateOptions() end
    elseif not ready then
        return
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pending then DM:Sync() end
    else
        -- spell/level/talent changes arrive in bursts; sync once a moment later
        C_Timer.After(0.5, function() DM:Sync() end)
    end
end)

SLASH_DRUIDMACROS1 = "/dmac"
SLASH_DRUIDMACROS2 = "/druidmacros"
SlashCmdList.DRUIDMACROS = function(msg)
    msg = (msg or ""):lower()
    if not ready then print("|cffff7d0aDruidMacros:|r only loads on druids."); return end
    if msg == "sync" then
        DM:Sync(); print("|cffff7d0aDruidMacros:|r macros rebuilt.")
    elseif DM.OpenOptions then
        DM.OpenOptions()
    end
end
