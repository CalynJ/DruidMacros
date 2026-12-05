-- DruidMacros 1.2.0 managed action-bar layer.
-- This module owns only the exact actions it records in SavedVariables. It
-- never clears or replaces an untracked action, even if a slot looks empty.
local ADDON, ns = ...
local ActionBars = {}
ns.ActionBars = ActionBars

ActionBars.pages = {
    caster = { first = 1, last = 12 },
    balance = { first = 1, last = 12 },
    restoration = { first = 1, last = 12 },
    cat = { first = 73, last = 84 },
    prowl = { first = 73, last = 84 },
    bear = { first = 97, last = 108 },
    travel = { first = 1, last = 12 },
}
ActionBars.primaryCount = 8

local function SameAction(slot, record)
    if not record then return false end
    local kind, id = GetActionInfo(slot)
    if kind ~= record.kind then return false end
    if kind == "macro" and record.macroName and GetMacroIndexByName then
        local currentIndex = GetMacroIndexByName(record.macroName)
        return currentIndex and currentIndex > 0 and id == currentIndex
    end
    return id == record.actionID
end

local function ProfilePage(profileID)
    return ActionBars.pages[profileID] or ActionBars.pages.caster
end

-- Prowl is a temporary logical overlay on Cat's physical action page. Keep
-- ownership under Cat so either layout can safely update the same buttons.
local function OwnerProfile(profileID)
    if profileID == "prowl" then return "cat" end
    return profileID
end

local function MacroToken(id)
    local hash = 17
    for index = 1, #id do
        hash = (hash * 31 + string.byte(id, index)) % 1000000
    end
    return string.format("%06d", hash)
end

local function EnsureAbilityMacro(entry, db)
    if not GetMacroIndexByName or not CreateMacro or not GetNumMacros then
        return nil, "Macro APIs are unavailable"
    end
    db.abilityMacros = db.abilityMacros or {}
    -- Reuse a catalogue macro only when its live body still matches the
    -- addon-generated definition. Never adopt or rewrite a player's macro.
    local addon = ns.DM
    if addon and addon.macros then
        for _, macro in ipairs(addon.macros) do
            if macro.name == entry.name then
                local index = GetMacroIndexByName("DM " .. macro.name)
                local status = addon.status and addon.status[macro.id]
                if index and index > 0 and status and status.body then
                    local _, _, existingBody = GetMacroInfo(index)
                    if existingBody == status.body then return index end
                end
            end
        end
    end

    local name = db.abilityMacros[entry.id]
    if not name then
        name = "DM" .. MacroToken(entry.id)
        local collision = GetMacroIndexByName(name)
        if collision and collision > 0 then
            return nil, "Generated macro name is already in use: " .. name
        end
    end
    local body = "#showtooltip\n/cast " .. tostring(entry.name)
    local index = GetMacroIndexByName(name)
    if index and index > 0 then
        local _, _, oldBody = GetMacroInfo(index)
        if oldBody ~= body then
            if db.abilityMacroBodies[entry.id] and oldBody == db.abilityMacroBodies[entry.id] then
                EditMacro(index, name, 134400, body)
            else
                return nil, "Generated macro was edited outside DruidMacros; it was left unchanged"
            end
        end
    else
        local _, characterCount = GetNumMacros()
        if characterCount >= (MAX_CHARACTER_MACROS or 18) then
            return nil, "No free character macro slots"
        end
        CreateMacro(name, 134400, body, true)
        index = GetMacroIndexByName(name)
        if not index or index == 0 then return nil, "Could not create macro for " .. entry.name end
    end
    db.abilityMacros[entry.id] = name
    db.abilityMacroBodies[entry.id] = body
    return index
end

local function DesiredAction(entry, db)
    if entry.mode == "macro" then
        local macroID, reason = EnsureAbilityMacro(entry, db)
        if macroID then return "macro", macroID end
        return nil, nil, reason
    end
    if not entry.spellID then
        return nil, nil, "No learned spell ID for " .. tostring(entry.name)
    end
    return "spell", entry.spellID
end

local function IsEmpty(slot)
    local kind = GetActionInfo(slot)
    return kind == nil and not HasAction(slot)
end

local function Pickup(kind, id)
    if kind == "spell" then
        if C_Spell and C_Spell.PickupSpell then
            C_Spell.PickupSpell(id)
        else
            PickupSpell(id)
        end
    elseif kind == "macro" then
        PickupMacro(id)
    else
        return false
    end
    return true
end

local function EnsureDB(db)
    db.managedSlots = db.managedSlots or {}
    db.managedLayouts = db.managedLayouts or {}
    db.abilityMacros = db.abilityMacros or {}
    db.abilityMacroBodies = db.abilityMacroBodies or {}
end

function ActionBars.Build(profileID, layout, db)
    if type(profileID) ~= "string" or type(layout) ~= "table" or type(db) ~= "table" then
        return nil, "A profile, layout, and SavedVariables table are required"
    end
    local page = ProfilePage(profileID)
    local ownerProfile = OwnerProfile(profileID)
    local plan, targets, conflicts = {}, {}, {}
    EnsureDB(db)
    for index, entry in ipairs(layout.visible or {}) do
        local density = (db.settings and db.settings.layoutDensity) or "compact"
        local primaryCount = density == "expanded" and 13 or ActionBars.primaryCount
        if index > primaryCount then break end
        local slot = tonumber(entry.slot) or (page.first + index - 1)
        if slot < page.first or slot > page.last then
            conflicts[#conflicts + 1] = { ability = entry.name, reason = "Assigned slot is outside this profile's action page" }
        else
            local currentKind, currentID = GetActionInfo(slot)
            local owned = db.managedSlots[slot]
            local op = { slot = slot, abilityID = entry.id, name = entry.name }
            local ownedHere = owned and owned.profile == ownerProfile and SameAction(slot, owned)
            -- If a tracked button no longer resolves to the exact action we
            -- placed (for example, a macro index now points at a player macro),
            -- relinquish ownership before treating the occupied slot as unmanaged.
            if owned and owned.profile == ownerProfile and not ownedHere then
                db.managedSlots[slot] = nil
            end
            local empty = IsEmpty(slot)

            -- Do not even allocate a generated macro for a player-owned slot.
            if not empty and not ownedHere then
                if entry.mode == "spell" and currentKind == "spell" and currentID == entry.spellID then
                    op.status = "already-present-unmanaged"
                else
                    op.status = "occupied-unmanaged"
                    op.reason = "Existing action is not owned by DruidMacros"
                    conflicts[#conflicts + 1] = op
                end
            else
                local kind, actionID, reason = DesiredAction(entry, db)
                op.kind, op.actionID = kind, actionID
                if not kind then
                    op.status, op.reason = "unsupported", reason
                    conflicts[#conflicts + 1] = op
                elseif currentKind == kind and currentID == actionID then
                    op.status = ownedHere and "managed-current" or "already-present-unmanaged"
                elseif ownedHere then
                    op.status = "replace-managed"
                elseif empty then
                    op.status = "place-empty"
                else
                    op.status = "occupied-unmanaged"
                    op.reason = "Existing action is not owned by DruidMacros"
                    conflicts[#conflicts + 1] = op
                end
            end
            plan[#plan + 1] = op
            targets[slot] = true
        end
    end

    -- Only release stale buttons that are still exactly the action we placed.
    local releases = {}
    for slot, record in pairs(db.managedSlots) do
        local numericSlot = tonumber(slot) or slot
        if profileID ~= "prowl" and record.profile == ownerProfile and numericSlot >= page.first and numericSlot <= page.last and not targets[numericSlot] then
            if SameAction(tonumber(slot) or slot, record) then
                releases[#releases + 1] = { slot = tonumber(slot) or slot, record = record }
            end
        end
    end
    return { profile = profileID, ownerProfile = ownerProfile, plan = plan, conflicts = conflicts, releases = releases }
end

-- Rank upgrades are allowed only for spell actions still matching an
-- ownership record. Unmanaged buttons and macros are never touched.
function ActionBars.UpgradeManagedRanks(db, registry)
    if not db or not db.managedSlots or not registry or not registry.Get then return 0 end
    if InCombatLockdown and InCombatLockdown() then return 0 end
    if GetCursorInfo and GetCursorInfo() then return 0 end
    local upgraded = 0
    for slot, record in pairs(db.managedSlots) do
        local numericSlot = tonumber(slot) or slot
        if record.kind == "spell" and SameAction(numericSlot, record) then
            local ability = registry.Get(record.abilityID)
            if ability and ability.spellID and ability.spellID ~= record.actionID then
                if Pickup("spell", ability.spellID) then
                    PlaceAction(numericSlot)
                    ClearCursor()
                    local updated = { kind = "spell", actionID = ability.spellID,
                        abilityID = record.abilityID, profile = record.profile }
                    if SameAction(numericSlot, updated) then
                        db.managedSlots[slot] = updated
                        upgraded = upgraded + 1
                    end
                end
            end
        end
    end
    return upgraded
end

function ActionBars.Apply(profileID, layout, db)
    if InCombatLockdown and InCombatLockdown() then
        ActionBars.pending = { profile = profileID, layout = layout, db = db }
        return false, "Queued until combat ends"
    end
    if GetCursorInfo and GetCursorInfo() then
        return false, "Clear your cursor before applying the layout"
    end
    local built, err = ActionBars.Build(profileID, layout, db)
    if not built then return false, err end
    EnsureDB(db)
    local placed, skipped, released = 0, 0, 0

    for _, item in ipairs(built.plan) do
        if item.status == "place-empty" or item.status == "replace-managed" then
            if Pickup(item.kind, item.actionID) then
                PlaceAction(item.slot)
                ClearCursor()
                local record = { kind = item.kind, actionID = item.actionID,
                    macroName = item.kind == "macro" and db.abilityMacros[item.abilityID] or nil,
                    abilityID = item.abilityID, profile = built.ownerProfile }
                if SameAction(item.slot, record) then
                    db.managedSlots[item.slot] = record
                    placed = placed + 1
                else
                    skipped = skipped + 1
                end
            else
                skipped = skipped + 1
            end
        else
            skipped = skipped + 1
        end
    end

    for _, item in ipairs(built.releases) do
        if SameAction(item.slot, item.record) then
            PickupAction(item.slot)
            ClearCursor()
            db.managedSlots[item.slot] = nil
            released = released + 1
        else
            -- A player changed this button after placement. Drop ownership and
            -- leave the player's replacement untouched.
            db.managedSlots[item.slot] = nil
        end
    end

    db.managedLayouts[profileID] = true
    return true, { placed = placed, skipped = skipped, released = released, conflicts = built.conflicts }
end

function ActionBars.Release(profileID, db)
    if InCombatLockdown and InCombatLockdown() then
        ActionBars.pending = { release = true, profile = profileID, db = db }
        return false, "Queued until combat ends"
    end
    if GetCursorInfo and GetCursorInfo() then
        return false, "Clear your cursor before releasing managed buttons"
    end
    EnsureDB(db)
    local released, preserved = 0, 0
    for slot, record in pairs(db.managedSlots) do
        if not profileID or record.profile == OwnerProfile(profileID) then
            local numericSlot = tonumber(slot) or slot
            if SameAction(numericSlot, record) then
                PickupAction(numericSlot)
                ClearCursor()
                released = released + 1
            else
                preserved = preserved + 1
            end
            db.managedSlots[slot] = nil
        end
    end
    if profileID then db.managedLayouts[profileID] = nil else wipe(db.managedLayouts) end
    return true, { released = released, preserved = preserved }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function()
    local pending = ActionBars.pending
    if not pending then return end
    ActionBars.pending = nil
    if pending.release then
        ActionBars.Release(pending.profile, pending.db)
    else
        ActionBars.Apply(pending.profile, pending.layout, pending.db)
    end
end)
