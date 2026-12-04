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
}
local order = { "Claw", "Rake", "Shred", "Prowl", "Maul", "Growl", "Wrath", "Rejuvenation" }
local abilities = ns.Registry.Build(spells, order)

local cat = assert(ns.Layout.Build("cat", abilities, db))
assert(cat.profile == "cat")
assert(#cat.visible <= 8, "compact layout must never show more than eight primary abilities")
assert(#cat.all >= 4, "Cat should include Cat abilities and shared utility")
assert(cat.visible[1].name == "Claw", "default priority should place core Cat attacks first")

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

local bear = assert(ns.Layout.Build("bear", abilities, db))
for _, item in ipairs(bear.all) do
    assert(item.category == "bear" or item.category == "shared-feral" or item.category == "utility"
        or item.category == "form" or item.category == "caster",
        "Bear profile should contain classified abilities")
end

print("DruidMacros layout tests passed")
