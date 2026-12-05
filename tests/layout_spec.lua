-- Minimal Lua 5.1 tests for the profile/layout planner.
local ns = {}
local function loadModule(path)
    assert(loadfile(path))("DruidMacros", ns)
end

loadModule("Profiles.lua")
loadModule("Registry.lua")
loadModule("Layout.lua")

local db = { profiles = {}, settings = { layoutDensity = "compact" } }
ns.Profiles.Initialize(db)

local spells = {
    Claw = 1, Rake = 2, Shred = 3, Prowl = 4,
    Maul = 5, Growl = 6, Wrath = 7, Rejuvenation = 8,
    ["Healing Touch"] = 9, Regrowth = 10, Swiftmend = 11,
    Starfire = 12, Moonfire = 13, ["Insect Swarm"] = 14, ["Cat Form"] = 15,
}
local order = { "Claw", "Rake", "Shred", "Prowl", "Maul", "Growl", "Wrath",
    "Rejuvenation", "Healing Touch", "Regrowth", "Swiftmend", "Starfire", "Moonfire", "Insect Swarm", "Cat Form" }
local abilities = ns.Registry.Build(spells, order)

local cat = assert(ns.Layout.Build("cat", abilities, db))
assert(cat.profile == "cat")
assert(#cat.visible <= 8, "compact layout must never show more than eight primary abilities")
assert(#cat.all >= 4, "Cat should include Cat abilities and shared utility")
assert(cat.visible[1].name == "Claw", "default priority should place core Cat attacks first")
for _, item in ipairs(cat.all) do
    assert(item.name ~= "Cat Form", "stance forms should not be duplicated in the primary layout by default")
end

local p = db.profiles.cat
local claw = ns.Registry.GetByName("Claw")
local shred = ns.Registry.GetByName("Shred")
p.excluded[claw.id] = true
p.modeByAbility[shred.id] = "macro"
p.order = { shred.id, claw.id }
local customized = assert(ns.Layout.Build("cat", abilities, db))
assert(customized.visible[1].id == shred.id, "custom order should take precedence")
assert(customized.visible[1].mode == "macro", "per-profile mode preference should be retained")
for _, item in ipairs(customized.all) do
    assert(item.id ~= claw.id, "excluded ability must not enter the layout")
end

db.settings.layoutDensity = "expanded"
local expanded = assert(ns.Layout.Build("cat", abilities, db))
assert(#expanded.visible == #expanded.all, "expanded layout should show all eligible abilities")
assert(#expanded.overflow == 0, "expanded layout should not overflow this fixture")

-- Clear the customization fixture before verifying fresh-profile defaults.
p.order = {}
p.excluded = {}
p.modeByAbility = {}
p.priorityOverrides = {}
p.keyOverrides = {}

-- Suggested defaults follow the same six combat keys plus QWERTY support row.
assert(ns.Profiles.definitions.cat.keys[1] == "1"
    and ns.Profiles.definitions.cat.keys[6] == "6"
    and ns.Profiles.definitions.cat.keys[7] == "Q"
    and ns.Profiles.definitions.cat.keys[12] == "Y",
    "default keys should be 1-6 followed by Q,W,E,R,T,Y")

local combatCat = assert(ns.Layout.Build("cat", abilities, db))
assert(combatCat.visible[1].name == "Claw", "Cat primary attack should lead the default layout")
assert(combatCat.visible[1].suggestedKey == "1", "first Cat ability should suggest key 1")
assert(combatCat.visible[2].suggestedKey == "2", "second Cat ability should suggest key 2")

local combatBear = assert(ns.Layout.Build("bear", abilities, db))
assert(combatBear.visible[1].name == "Maul", "Bear threat attack should lead the default layout")
assert(combatBear.visible[1].suggestedKey == "1", "first Bear ability should suggest key 1")

local combatCaster = assert(ns.Layout.Build("caster", abilities, db))
assert(combatCaster.visible[1].name == "Wrath", "Caster damage should precede healing support")
assert(combatCaster.visible[1].suggestedKey == "1", "first Caster ability should suggest key 1")

local restoration = assert(ns.Layout.Build("restoration", abilities, db))
assert(restoration.visible[1].name == "Healing Touch", "Restoration priorities should surface Healing Touch first")
assert(restoration.visible[2].name == "Rejuvenation", "Restoration priorities should surface Rejuvenation next")

local balance = assert(ns.Layout.Build("balance", abilities, db))
assert(balance.visible[1].name == "Wrath", "Balance priorities should surface Wrath first")
assert(balance.visible[2].name == "Starfire", "Balance priorities should surface Starfire next")

local bear = assert(ns.Layout.Build("bear", abilities, db))
for _, item in ipairs(bear.all) do
    assert(item.category == "bear" or item.category == "shared-feral" or item.category == "utility"
        or item.category == "form" or item.category == "caster",
        "Bear profile should contain classified abilities")
end

print("DruidMacros layout tests passed")
