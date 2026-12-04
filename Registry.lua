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

local function Classify(name)
    if FORMS[name] then return "form", { "cat", "bear", "caster", "travel" } end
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
                id = "spell:" .. tostring(spellID),
                spellID = spellID,
                name = name,
                category = category,
                profiles = profiles,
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
