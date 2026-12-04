-- DruidMacros ability registry.
-- Learned spellbook entries are authoritative; these Forever-aware tags only
-- classify and prioritize abilities that the character has actually learned.
local ADDON, ns = ...

local Registry = {}
ns.Registry = Registry

local function Set(list)
    local out = {}
    for _, name in ipairs(list) do out[name] = true end
    return out
end

local CAT = Set({
    "Claw", "Rake", "Shred", "Rip", "Ferocious Bite", "Tiger's Fury",
    "Dash", "Cower", "Prowl", "Ravage", "Pounce",
    "Faerie Fire (Feral)", "Track Humanoids", "Feral Charge - Cat",
    "Shifting Power",
})
local BEAR = Set({
    "Maul", "Swipe", "Growl", "Demoralizing Roar", "Bash", "Enrage",
    "Frenzied Regeneration", "Challenging Roar", "Feral Charge",
    "Feral Charge - Bear", "Faerie Fire (Feral)", "Primal Bite", "Lacerate",
})
local FORMS = Set({
    "Bear Form", "Dire Bear Form", "Cat Form", "Aquatic Form", "Travel Form",
    "Flight Form", "Swift Flight Form",
})
local RESTORATION = Set({
    "Healing Touch", "Rejuvenation", "Regrowth", "Swiftmend",
    "Nature's Swiftness", "Tranquility", "Wild Growth", "Revive", "Rebirth",
    "Remove Curse", "Cure Poison", "Abolish Poison", "Innervate",
})
local BALANCE = Set({
    "Wrath", "Starfire", "Moonfire", "Insect Swarm", "Entangling Roots",
    "Nature's Grasp", "Faerie Fire", "Hurricane", "Moonkin Form", "Eclipse",
})
local UTILITY = Set({
    "Mark of the Wild", "Gift of the Wild", "Thorns", "Omen of Clarity",
    "Hibernate", "Soothe Animal", "Barkskin", "Tree of Life",
})
local SHARED_FERAL = Set({ "Faerie Fire (Feral)" })

-- Lower values are surfaced earlier. Profile-specific priorities reflect the
-- Forever class guides, not a mandatory rotation or a level-60-only list.
local PRIORITY = {
    ["Claw"] = 10, ["Rake"] = 20, ["Shred"] = 10, ["Rip"] = 30,
    ["Ferocious Bite"] = 30, ["Tiger's Fury"] = 20,
    ["Maul"] = 10, ["Swipe"] = 30, ["Growl"] = 20, ["Lacerate"] = 20,
    ["Demoralizing Roar"] = 40, ["Bash"] = 40, ["Enrage"] = 50,
    ["Frenzied Regeneration"] = 40, ["Challenging Roar"] = 50,
    ["Pounce"] = 20, ["Ravage"] = 20, ["Prowl"] = 60,
    ["Dash"] = 50, ["Cower"] = 60,
    ["Healing Touch"] = 10, ["Rejuvenation"] = 20, ["Regrowth"] = 20,
    ["Swiftmend"] = 30, ["Nature's Swiftness"] = 40, ["Tranquility"] = 50,
    ["Wild Growth"] = 30, ["Abolish Poison"] = 40,
    ["Wrath"] = 10, ["Starfire"] = 10, ["Moonfire"] = 20,
    ["Insect Swarm"] = 30, ["Hurricane"] = 40, ["Entangling Roots"] = 50,
    ["Nature's Grasp"] = 50, ["Eclipse"] = 30,
}
local PROFILE_PRIORITY = {
    restoration = {
        ["Healing Touch"] = 10, ["Rejuvenation"] = 15, ["Regrowth"] = 20,
        ["Swiftmend"] = 25, ["Wild Growth"] = 30, ["Nature's Swiftness"] = 35,
        ["Tranquility"] = 45, ["Abolish Poison"] = 40, ["Remove Curse"] = 40,
        ["Rebirth"] = 50, ["Innervate"] = 55,
    },
    balance = {
        ["Wrath"] = 10, ["Starfire"] = 10, ["Moonfire"] = 20,
        ["Insect Swarm"] = 25, ["Eclipse"] = 30, ["Hurricane"] = 40,
        ["Entangling Roots"] = 45, ["Nature's Grasp"] = 50,
    },
}

local function Classify(name)
    if FORMS[name] then return "form", { "cat", "bear", "caster", "travel", "balance", "restoration" } end
    if name == "Moonkin Form" then return "form", { "caster", "balance" } end
    if name == "Tree of Life" then return "form", { "caster", "restoration" } end
    if SHARED_FERAL[name] then return "shared-feral", { "cat", "bear" } end
    if CAT[name] then return "cat", { "cat", "prowl" } end
    if BEAR[name] then return "bear", { "bear" } end
    if RESTORATION[name] then return "restoration", { "caster", "restoration" } end
    if BALANCE[name] then return "balance", { "caster", "balance" } end
    if UTILITY[name] then
        return "utility", { "cat", "bear", "caster", "travel", "balance", "restoration" }
    end
    return "caster", { "caster" }
end

function Registry.Build(classSpells, classOrder)
    local abilities = {}
    for index, name in ipairs(classOrder or {}) do
        local spellID = classSpells[name]
        if spellID then
            local category, profiles = Classify(name)
            abilities[#abilities + 1] = {
                id = "spell:" .. string.lower(name),
                spellID = spellID,
                name = name,
                category = category,
                profiles = profiles,
                defaultPriority = PRIORITY[name] or 70,
                priorityByProfile = PROFILE_PRIORITY,
                learnedOrder = index,
                enabled = true,
                mode = "spell",
                customized = false,
            }
        end
    end
    Registry.abilities = abilities
    Registry.byID = {}
    Registry.byName = {}
    for _, ability in ipairs(abilities) do
        Registry.byID[ability.id] = ability
        Registry.byName[ability.name] = ability
    end
    return abilities
end

function Registry.GetAll()
    return Registry.abilities or {}
end

function Registry.Get(id)
    return Registry.byID and Registry.byID[id]
end

function Registry.GetByName(name)
    return Registry.byName and Registry.byName[name]
end
