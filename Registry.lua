-- DruidMacros ability registry foundation.
-- This module records what the character has actually learned. It does not
-- place actions or change bindings; those remain owned by the legacy engine
-- until the 1.2.0 layout engine is ready.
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
})
local BEAR = Set({
    "Maul", "Swipe", "Growl", "Demoralizing Roar", "Bash", "Enrage",
    "Frenzied Regeneration", "Challenging Roar", "Feral Charge",
    "Feral Charge - Bear", "Faerie Fire (Feral)", "Primal Bite",
})
local FORMS = Set({
    "Bear Form", "Dire Bear Form", "Cat Form", "Aquatic Form", "Travel Form",
    "Moonkin Form", "Tree of Life", "Flight Form", "Swift Flight Form",
})
local UTILITY = Set({
    "Mark of the Wild", "Gift of the Wild", "Thorns", "Omen of Clarity",
    "Remove Curse", "Cure Poison", "Abolish Poison", "Rebirth", "Revive",
    "Innervate", "Hibernate", "Soothe Animal", "Faerie Fire",
})
local SHARED_FERAL = Set({ "Faerie Fire (Feral)" })

-- Lower numbers are recommended earlier in a compact layout. These are
-- broad functional defaults, not a level-specific or talent-specific rotation.
local PRIORITY = {
    ["Claw"] = 10, ["Rake"] = 20, ["Shred"] = 10, ["Rip"] = 30,
    ["Ferocious Bite"] = 30, ["Tiger's Fury"] = 20,
    ["Maul"] = 10, ["Swipe"] = 30, ["Growl"] = 20,
    ["Demoralizing Roar"] = 40, ["Bash"] = 40, ["Enrage"] = 50,
    ["Frenzied Regeneration"] = 40, ["Challenging Roar"] = 50,
    ["Pounce"] = 20, ["Ravage"] = 20, ["Prowl"] = 60,
    ["Dash"] = 50, ["Cower"] = 60,
    ["Healing Touch"] = 20, ["Rejuvenation"] = 20, ["Regrowth"] = 20,
    ["Wrath"] = 10, ["Starfire"] = 10, ["Moonfire"] = 20,
    ["Insect Swarm"] = 20,
}

local function Classify(name)
    if FORMS[name] then return "form", { "cat", "bear", "caster", "travel" } end
    if SHARED_FERAL[name] then return "shared-feral", { "cat", "bear" } end
    if CAT[name] then return "cat", { "cat", "prowl" } end
    if BEAR[name] then return "bear", { "bear" } end
    if UTILITY[name] then return "utility", { "cat", "bear", "caster", "travel" } end
    return "caster", { "caster" }
end

function Registry.Build(classSpells, classOrder)
    local abilities = {}
    for index, name in ipairs(classOrder or {}) do
        local spellID = classSpells[name]
        if spellID then
            local category, profiles = Classify(name)
            abilities[#abilities + 1] = {
                -- Name-based identity survives rank upgrades, while spellID
                -- always points at the highest rank currently learned.
                id = "spell:" .. string.lower(name),
                spellID = spellID,
                name = name,
                category = category,
                profiles = profiles,
                defaultPriority = PRIORITY[name] or 70,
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
