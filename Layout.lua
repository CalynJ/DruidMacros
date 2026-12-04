-- DruidMacros non-destructive profile layout planner.
-- This module proposes an ordered layout only; it never touches action bars.
local ADDON, ns = ...

local Layout = {}
ns.Layout = Layout

local function Contains(list, value)
    for _, item in ipairs(list or {}) do
        if item == value then return true end
    end
    return false
end

local function OverlayValue(base, overlay, key, id)
    if overlay and overlay[key] and overlay[key][id] ~= nil then
        return overlay[key][id]
    end
    if base and base[key] then return base[key][id] end
end

local function OrderIndex(profile)
    local result = {}
    for index, id in ipairs(profile and profile.order or {}) do
        result[id] = index
    end
    return result
end

function Layout.Build(profileID, abilities, db)
    if type(profileID) ~= "string" or type(db) ~= "table" then
        return nil, "A profile and SavedVariables table are required"
    end

    local profile = db.profiles and db.profiles[profileID]
    local base
    if profileID == "prowl" then
        base = db.profiles and db.profiles.cat
    else
        base = profile
    end
    if not base and not profile then return nil, "Unknown profile: " .. profileID end

    local order = OrderIndex(base)
    local overlayOrder = OrderIndex(profile)
    local entries = {}

    for _, ability in ipairs(abilities or {}) do
        local eligible = Contains(ability.profiles, profileID)
        if profileID == "prowl" and Contains(ability.profiles, "cat") then
            eligible = true
        end
        local excluded = OverlayValue(base, profile, "excluded", ability.id)
        local assignedSlot = OverlayValue(base, profile, "slotAssignments", ability.id)
        -- Forms are already available on the druid stance bar. Keep them in
        -- the library, but don't duplicate them in the primary action layout
        -- unless the player explicitly assigns a slot.
        if eligible and not excluded and (ability.category ~= "form" or assignedSlot ~= nil) then
            entries[#entries + 1] = {
                id = ability.id,
                name = ability.name,
                spellID = ability.spellID,
                category = ability.category,
                priority = OverlayValue(base, profile, "priorityOverrides", ability.id)
                    or (ability.priorityByProfile and ability.priorityByProfile[profileID]
                        and ability.priorityByProfile[profileID][ability.name])
                    or ability.defaultPriority or 70,
                customOrder = overlayOrder[ability.id] or order[ability.id] or math.huge,
                mode = OverlayValue(base, profile, "modeByAbility", ability.id)
                    or ability.mode or "spell",
                slot = assignedSlot,
                key = OverlayValue(base, profile, "keyOverrides", ability.id),
                learnedOrder = ability.learnedOrder or 9999,
            }
        end
    end

    table.sort(entries, function(a, b)
        if a.customOrder ~= b.customOrder then return a.customOrder < b.customOrder end
        if a.priority ~= b.priority then return a.priority < b.priority end
        if a.learnedOrder ~= b.learnedOrder then return a.learnedOrder < b.learnedOrder end
        return a.id < b.id
    end)

    local settings = db.settings or {}
    local density = settings.layoutDensity or "compact"
    local limit = density == "expanded" and 13 or 8
    local visible, overflow = {}, {}
    local keys = (ns.Profiles and ns.Profiles.definitions[profileID]
        and ns.Profiles.definitions[profileID].keys)
        or (ns.Profiles and ns.Profiles.definitions.cat.keys) or {}

    for index, entry in ipairs(entries) do
        entry.suggestedKey = entry.key or keys[index]
        if index <= limit then
            visible[#visible + 1] = entry
        else
            overflow[#overflow + 1] = entry
        end
    end

    return {
        profile = profileID,
        density = density,
        visible = visible,
        overflow = overflow,
        all = entries,
    }
end
