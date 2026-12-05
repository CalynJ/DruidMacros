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
-- Druid spells only (General tab skipped): name -> highest-rank spell ID, plus
-- the order they appear in your spellbook so bars fill in a sensible order.
local classSpells, classOrder = {}, {}
DM.classSpells = classSpells

local function AddClassSpell(name, id)
    if not name or not id then return end
    if not classSpells[name] then classOrder[#classOrder + 1] = name end
    classSpells[name] = id -- ranks are listed low to high, so the last one wins
end

local function ScanSpellbook()
    wipe(known); wipe(classSpells); wipe(classOrder)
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
                        if line > 1 then AddClassSpell(item.name, item.spellID or item.actionID) end
                    end
                end
            end
        end
    elseif GetNumSpellTabs then -- older clients
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, num = GetSpellTabInfo(tab)
            for slot = offset + 1, offset + num do
                local name = GetSpellBookItemName(slot, BOOKTYPE_SPELL)
                if name then
                    known[name] = true
                    if tab > 1 and not (IsPassiveSpell and IsPassiveSpell(slot, BOOKTYPE_SPELL)) then
                        local kind, id = GetSpellBookItemInfo(slot, BOOKTYPE_SPELL)
                        if kind == "SPELL" then AddClassSpell(name, id) end
                    end
                end
            end
        end
    end
end

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    return (GetSpellInfo(id))
end

local function PickupSpellID(id)
    if C_Spell and C_Spell.PickupSpell then C_Spell.PickupSpell(id) else PickupSpell(id) end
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
        bars = { "caster", "bear", "cat" }, -- gets you into Cat from wherever you are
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
        desc = "Growl your mouseover or target and add Faerie Fire (Feral) once you have the talent (pulls from 30 yd). Hold Ctrl for Challenging Roar instead.",
        build = function()
            if not K("Growl") then return nil, "Growl (10)" end
            local b = "#showtooltip Growl\n/cast [@mouseover,harm,nodead][@target,harm,nodead] Growl"
            local second = {}
            if K("Challenging Roar") then second[#second + 1] = "[mod:ctrl] Challenging Roar" end
            -- plain Faerie Fire can't be cast in Bear Form, so only the Feral version goes here
            if K("Faerie Fire (Feral)") then second[#second + 1] = "[@mouseover,harm,nodead][@target,harm,nodead] Faerie Fire (Feral)" end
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

-- Form bars. Your main bar (keys 1 to =) shows a different set of 12 action
-- slots in each form; these are the first slots of each set.
DM.bars = {
    { id = "caster", label = "Caster", first = 1  },
    { id = "cat",    label = "Cat",    first = 73 },
    { id = "bear",   label = "Bear",   first = 97 },
}
DM.barById = {}
for _, b in ipairs(DM.bars) do DM.barById[b.id] = b end

-- Which form bars each role's macros go on (a macro can override with m.bars).
DM.groupBars = {
    all    = { "caster", "cat", "bear" },
    healer = { "caster" },
    ranged = { "caster" },
    melee  = { "cat" },
    tank   = { "bear" },
}
function DM:BarsFor(m) return m.bars or DM.groupBars[m.group] or {} end

---------------------------------------------------------------------------
-- Saved settings
---------------------------------------------------------------------------
local function InitDB()
    DruidMacrosDB = DruidMacrosDB or {}
    local db = DruidMacrosDB
    if ns.Migration then
        local migrated, migrationError = ns.Migration.Run(db)
        if not migrated then
            print("|cffff7d0aDruidMacros:|r SavedVariables migration skipped: " .. tostring(migrationError))
        end
    end
    db.enabled = db.enabled or {}
    db.keys = db.keys or {}     -- id -> key ("" = deliberately unbound)
    db.prev = db.prev or {}     -- key -> action that was there before we took it
    db.roles = db.roles or {}
    if db.placeOnBars == nil then db.placeOnBars = true end
    if db.placeSpells == nil then db.placeSpells = true end
    if db.upgradeRanks == nil then db.upgradeRanks = true end
    db.placed = db.placed or {}       -- macro id -> { barId = true } once we've put it there
    db.placedSpells = db.placedSpells or {} -- spell name -> { barId = true }
    for _, g in ipairs(DM.groups) do
        if db.roles[g.id] == nil then db.roles[g.id] = g.default end
    end
    for _, m in ipairs(DM.macros) do
        if db.enabled[m.id] == nil then db.enabled[m.id] = true end
    end
    if ns.Profiles then ns.Profiles.Initialize(db) end
    if db.settings.managedPlacementEnabled == nil then db.settings.managedPlacementEnabled = true end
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
    -- deleting a macro also clears its buttons, so it may be placed again later
    if DM.db then DM.db.placed[m.id] = nil end
end

---------------------------------------------------------------------------
-- Action bar placement. Only ever fills EMPTY buttons, never replaces yours.
-- Each macro is placed once per form bar; if you drag it off, it stays off
-- until you press "Put on bars again".
---------------------------------------------------------------------------
local barsReady = false -- action bar data isn't reliable until shortly after login

local function OnBar(bar, macroIdx)
    for s = bar.first, bar.first + 11 do
        local kind, id = GetActionInfo(s)
        if kind == "macro" and id == macroIdx then return true end
    end
end

local function FirstEmpty(bar)
    for s = bar.first, bar.first + 11 do
        if not HasAction(s) then return s end
    end
end

local function PlaceOnBars()
    local db = DM.db
    if not db.placeOnBars or not barsReady then return end
    if GetCursorInfo() then return end -- don't drop whatever you're holding
    for _, m in ipairs(DM.macros) do
        local st = DM.status[m.id]
        if st and st.ok then
            local idx = GetMacroIndexByName(MacroName(m))
            if idx and idx > 0 then
                db.placed[m.id] = db.placed[m.id] or {}
                local placedOn, full = {}, {}
                for _, bid in ipairs(DM:BarsFor(m)) do
                    local bar = DM.barById[bid]
                    if OnBar(bar, idx) then
                        db.placed[m.id][bid] = true
                        placedOn[#placedOn + 1] = bar.label
                    elseif not db.placed[m.id][bid] then
                        local slot = FirstEmpty(bar)
                        if slot then
                            PickupMacro(idx); PlaceAction(slot); ClearCursor()
                            db.placed[m.id][bid] = true
                            placedOn[#placedOn + 1] = bar.label
                        else
                            full[#full + 1] = bar.label
                        end
                    end
                end
                st.onBars = #placedOn > 0 and table.concat(placedOn, ", ") or nil
                st.barsFull = #full > 0 and table.concat(full, ", ") or nil
            end
        end
    end
end

---------------------------------------------------------------------------
-- Every other spell: placed on the bar for the form you use it in, and kept
-- at its highest rank (on Forever, bar spells don't upgrade by themselves).
---------------------------------------------------------------------------
local function Set(list) local s = {} for _, v in ipairs(list) do s[v] = true end return s end
local CAT_SPELLS = Set({ "Claw", "Rake", "Shred", "Rip", "Ferocious Bite", "Tiger's Fury", "Dash", "Cower",
    "Prowl", "Ravage", "Pounce", "Faerie Fire (Feral)", "Track Humanoids", "Feral Charge - Cat" })
-- Prowl-specific openers are part of the Cat profile and Cat action page.
local BEAR_SPELLS = Set({ "Maul", "Swipe", "Growl", "Demoralizing Roar", "Bash", "Enrage", "Frenzied Regeneration",
    "Challenging Roar", "Feral Charge", "Feral Charge - Bear", "Faerie Fire (Feral)", "Primal Bite" })
-- forms already live on the druid stance bar, so they aren't duplicated
local FORM_SPELLS = Set({ "Bear Form", "Dire Bear Form", "Cat Form", "Aquatic Form", "Travel Form",
    "Moonkin Form", "Tree of Life", "Flight Form", "Swift Flight Form" })
-- extra bars used when the caster bar is full (shown in every form)
local OVERFLOW = { { id = "bottomleft", label = "Bottom Left", first = 61 }, { id = "bottomright", label = "Bottom Right", first = 49 } }

local function SpellBars(name)
    if FORM_SPELLS[name] then return {} end
    local t = {}
    if CAT_SPELLS[name] then t[#t + 1] = DM.barById.cat end
    if BEAR_SPELLS[name] then t[#t + 1] = DM.barById.bear end
    if #t == 0 then t[1] = "casterOrOverflow" end
    return t
end

-- Spells a live DM macro already casts as its main (no-modifier) action:
-- spell name -> { barId = true } for each bar that macro goes on.
local function MacroCovered()
    local covered = {}
    for _, m in ipairs(DM.macros) do
        local st = DM.status[m.id]
        if st and st.ok and st.body then
            local function Cover(spell)
                covered[spell] = covered[spell] or {}
                for _, bid in ipairs(DM:BarsFor(m)) do covered[spell][bid] = true end
            end
            for line in st.body:gmatch("[^\n]+") do
                local rest = line:match("^/cast%s+(.*)")
                if rest then
                    for clause in (rest .. ";"):gmatch("([^;]*);") do
                        if not clause:find("[%[,]mod:") then
                            local spell = clause:gsub("%b[]", ""):match("^%s*(.-)%s*$")
                            if spell and spell ~= "" then Cover(spell) end
                        end
                    end
                end
            end
        end
    end
    return covered
end

local function SpellIn(name, first, last)
    for s = first, last do
        local kind, id = GetActionInfo(s)
        if kind == "spell" and id and SpellName(id) == name then return true end
    end
end

DM.spellStatus = { placed = {}, waiting = {}, upgraded = 0 }

-- Swap any lower-rank spell on any bar for your highest rank.
local function UpgradeRanks()
    local n = 0
    for s = 1, 120 do
        local kind, id = GetActionInfo(s)
        if kind == "spell" and id then
            local best = classSpells[SpellName(id) or ""]
            if best and best ~= id then
                PickupSpellID(best); PlaceAction(s); ClearCursor()
                n = n + 1
            end
        end
    end
    return n
end

local function PlaceSpells()
    local db = DM.db
    local ss = DM.spellStatus
    wipe(ss.placed); wipe(ss.waiting)
    if not barsReady or GetCursorInfo() then return end
    if db.upgradeRanks then ss.upgraded = ss.upgraded + UpgradeRanks() end
    if not db.placeSpells then return end
    local covered = db.placeOnBars and MacroCovered() or {}
    for _, name in ipairs(classOrder) do
        do
            db.placedSpells[name] = db.placedSpells[name] or {}
            local done = db.placedSpells[name]
            for _, bar in ipairs(SpellBars(name)) do
                if bar == "casterOrOverflow" then
                    -- caster spells: skip if already anywhere outside the form bars
                    if not done.caster and not (covered[name] and covered[name].caster) then
                        if SpellIn(name, 1, 72) then
                            done.caster = true
                        else
                            local slot = FirstEmpty(DM.barById.caster)
                            for _, o in ipairs(OVERFLOW) do if slot then break end slot = FirstEmpty(o) end
                            if slot then
                                PickupSpellID(classSpells[name]); PlaceAction(slot); ClearCursor()
                                done.caster = true
                                ss.placed[#ss.placed + 1] = name
                            else
                                ss.waiting[#ss.waiting + 1] = name
                            end
                        end
                    end
                elseif not done[bar.id] and not (covered[name] and covered[name][bar.id]) then
                    -- form spells: skip if already on that form's bar or an always-shown bar
                    if SpellIn(name, bar.first, bar.first + 11) or SpellIn(name, 13, 72) then
                        done[bar.id] = true
                    else
                        local slot = FirstEmpty(bar)
                        if slot then
                            PickupSpellID(classSpells[name]); PlaceAction(slot); ClearCursor()
                            done[bar.id] = true
                            ss.placed[#ss.placed + 1] = name .. " (" .. bar.label .. ")"
                        else
                            ss.waiting[#ss.waiting + 1] = name .. " (" .. bar.label .. ")"
                        end
                    end
                end
            end
        end
    end
    if #ss.placed > 0 then
        print("|cffff7d0aDruidMacros:|r added to your bars: " .. table.concat(ss.placed, ", "))
    end
end

-- Forget what we've placed so every live macro and spell gets put on its bars again.
function DM:ResetPlacement()
    wipe(self.db.placed)
    wipe(self.db.placedSpells)
    self:Sync()
end

function DM:SetOption(key, on)
    self.db[key] = on and true or false
    self:Sync()
end

function DM:SetPlaceOnBars(on)
    self.db.placeOnBars = on and true or false
    self:Sync()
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
    if ns.Registry then ns.Registry.Build(classSpells, classOrder) end
    local db = self.db
    if db.settings.managedPlacementEnabled and db.upgradeRanks and ns.ActionBars then
        local upgraded = ns.ActionBars.UpgradeManagedRanks(db, ns.Registry)
        if upgraded > 0 then
            print("|cffff7d0aDruidMacros:|r upgraded " .. tostring(upgraded) .. " managed spell rank(s).")
        end
    end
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
            if db.settings.managedPlacementEnabled then
                -- 1.2.0 uses the action button's existing key, which naturally
                -- follows the active form page. Release legacy direct macro
                -- bindings but retain their saved preferences for legacy mode.
                if key and key ~= "" then self:ReleaseKey(key, m) end
            elseif ok and key and key ~= "" then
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
    -- 1.2.0 uses explicit, ownership-tracked layout application. Keep the
    -- legacy placement engine available only for users who opt out of it.
    if not db.settings.managedPlacementEnabled then
        PlaceOnBars()
        PlaceSpells()
    end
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

-- Print a proposed layout without changing any action buttons or bindings.
function DM:PreviewLayout(profileID)
    profileID = profileID or "cat"
    if not ns.Layout or not ns.Registry then
        print("|cffff7d0aDruidMacros:|r layout planner is unavailable.")
        return
    end
    ScanSpellbook()
    ns.Registry.Build(classSpells, classOrder)
    local plan, err = ns.Layout.Build(profileID, ns.Registry.GetAll(), self.db)
    if not plan then
        print("|cffff7d0aDruidMacros:|r " .. tostring(err))
        return
    end
    print("|cffff7d0aDruidMacros|r " .. profileID .. " preview (" .. plan.density .. "):")
    for _, ability in ipairs(plan.visible) do
        print("  " .. tostring(ability.suggestedKey or "?") .. "  " .. ability.name
            .. "  [" .. ability.mode .. "]")
    end
    if #plan.overflow > 0 then
        print("  +" .. tostring(#plan.overflow) .. " more learned abilities in the library/overflow.")
    end
end

-- Apply the selected 1.2.0 profile. Existing untracked buttons are never
-- replaced; only empty slots or actions still owned by this addon are eligible.
function DM:ApplyManagedLayout(profileID)
    profileID = profileID or "cat"
    if not ns.ActionBars or not ns.Layout or not ns.Registry then
        print("|cffff7d0aDruidMacros:|r managed layout modules are unavailable.")
        return false
    end
    ScanSpellbook()
    ns.Registry.Build(classSpells, classOrder)
    local plan, err = ns.Layout.Build(profileID, ns.Registry.GetAll(), self.db)
    if not plan then
        print("|cffff7d0aDruidMacros:|r " .. tostring(err))
        return false
    end
    local ok, result = ns.ActionBars.Apply(profileID, plan, self.db)
    if not ok then
        print("|cffff7d0aDruidMacros:|r " .. tostring(result))
        return false
    end
    print("|cffff7d0aDruidMacros:|r " .. profileID .. " layout applied. Placed "
        .. tostring(result.placed) .. ", skipped " .. tostring(result.skipped)
        .. ", released " .. tostring(result.released) .. ".")
    if #result.conflicts > 0 then
        print("|cffff7d0aDruidMacros:|r " .. tostring(#result.conflicts)
            .. " occupied or unsupported slot(s) were left unchanged.")
    end
    return true, result
end

function DM:ReleaseManagedLayout(profileID)
    if not ns.ActionBars then return false end
    local ok, result = ns.ActionBars.Release(profileID, self.db)
    if ok then
        print("|cffff7d0aDruidMacros:|r released " .. tostring(result.released)
            .. " managed slot(s); preserved " .. tostring(result.preserved)
            .. " changed or player-owned slot(s).")
    else
        print("|cffff7d0aDruidMacros:|r " .. tostring(result))
    end
    return ok, result
end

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
f:RegisterEvent("PLAYER_ENTERING_WORLD")
local ready = false
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then
        -- wait for your saved bars to load so empty-looking buttons really are empty
        if ready and not barsReady then
            C_Timer.After(3, function() barsReady = true; DM:Sync() end)
        end
    elseif event == "PLAYER_LOGIN" then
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
    elseif msg == "bars" then
        DM:ApplyManagedLayout("cat")
        DM:ApplyManagedLayout("bear")
        DM:ApplyManagedLayout("caster")
    elseif msg == "preview" or msg:match("^preview%s+") then
        DM:PreviewLayout(msg:match("^preview%s+(%w+)"))
    elseif msg == "apply" or msg:match("^apply%s+") then
        DM:ApplyManagedLayout(msg:match("^apply%s+(%w+)") or "cat")
    elseif msg == "release" or msg:match("^release%s+") then
        DM:ReleaseManagedLayout(msg:match("^release%s+(%w+)"))
    elseif msg == "abilities" and DM.OpenAbilityOptions then
        DM.OpenAbilityOptions()
    elseif DM.OpenOptions then
        DM.OpenOptions()
    end
end
