-- DruidMacros form-profile defaults.
-- These are logical profiles, not assumptions about Blizzard/Bartender page IDs.
local ADDON, ns = ...

local Profiles = {}
ns.Profiles = Profiles

Profiles.order = { "cat", "bear", "caster", "balance", "restoration", "travel" }
Profiles.definitions = {
    cat = {
        label = "Cat",
        description = "Feral Cat abilities and rotation.",
        keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "F1", "F2" },
    },
    bear = {
        label = "Bear",
        description = "Bear threat, mitigation, and control.",
        keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "F1", "F2" },
    },
    caster = {
        label = "Caster",
        description = "Balance, healing, and caster utility.",
        keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "F1", "F2" },
    },
    balance = {
        label = "Balance",
        description = "Balance damage, control, and Moonkin abilities. Shares the caster action page.",
        keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "F1", "F2" },
    },
    restoration = {
        label = "Restoration",
        description = "Healing, dispels, and support. Shares the caster action page.",
        keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "F1", "F2" },
    },
    travel = {
        label = "Travel",
        description = "Travel and aquatic utility.",
        keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "F1", "F2" },
    },
}

Profiles.states = {
    prowl = {
        label = "Prowl",
        parent = "cat",
        description = "Stealth-specific priorities layered over the Cat profile.",
    },
}

function Profiles.Initialize(db)
    db.profiles = db.profiles or {}
    for _, id in ipairs(Profiles.order) do
        local profile = db.profiles[id]
        if type(profile) ~= "table" then
            profile = {}
            db.profiles[id] = profile
        end
        profile.order = profile.order or {}
        profile.priorityOverrides = profile.priorityOverrides or {}
        profile.slotAssignments = profile.slotAssignments or {}
        profile.keyOverrides = profile.keyOverrides or {}
        profile.modeByAbility = profile.modeByAbility or {}
        profile.excluded = profile.excluded or {}
        if profile.customized == nil then profile.customized = false end
    end
    -- Prowl has independent logical priorities, but resolves to Cat's action page.
    local prowl = db.profiles.prowl
    if type(prowl) ~= "table" then
        prowl = {}
        db.profiles.prowl = prowl
    end
    prowl.order = prowl.order or {}
    prowl.priorityOverrides = prowl.priorityOverrides or {}
    prowl.slotAssignments = prowl.slotAssignments or {}
    prowl.keyOverrides = prowl.keyOverrides or {}
    prowl.modeByAbility = prowl.modeByAbility or {}
    prowl.excluded = prowl.excluded or {}
    db.settings = db.settings or {}
    local settings = db.settings
    if settings.bindingMode == nil then settings.bindingMode = "hybrid" end
    if settings.numericDefaults == nil then settings.numericDefaults = true end
    if settings.layoutDensity == nil then settings.layoutDensity = "compact" end
    if settings.autoRecommend == nil then settings.autoRecommend = true end
    if settings.autoPlaceNewAbilities == nil then settings.autoPlaceNewAbilities = false end
end
