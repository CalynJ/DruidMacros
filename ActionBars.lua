-- DruidMacros 1.2.0 managed action-bar layer.
-- This module owns only the exact actions it records in SavedVariables. It
-- never clears or replaces an untracked action, even if a slot looks empty.
local ADDON, ns = ...
local ActionBars = {}
ns.ActionBars = ActionBars

ActionBars.pages = {
    caster = { first = 1, last = 12 },
    cat = { first = 73, last = 84 },
    prowl = { first = 73, last = 84 },
    bear = { first = 97, last = 108 },
    travel = { first = 1, last = 12 },
}
ActionBars.primaryCount = 8

local function SameAction(slot, record)
    if not record then return false end
    local kind, id = GetActionInfo(slot)
    return kind == record.kind and id == record.actionID
end

local function ProfilePage(profileID)
    return ActionBars.pages[profileID] or ActionBars.pages.caster
end

local function DesiredAction(entry)
    if entry.mode == "macro" then
        local name = "DM " .. tostring(entry.name or "")
        local macroID = GetMacroIndexByName(name)
        if macroID and macroID > 0 then
            return "macro", macroID
        end
        return nil, nil, "No generated macro exists for " .. tostring(entry.name)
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
end

function ActionBars.Build(profileID, layout, db)
    if type(profileID) ~= "string" or type(layout) ~= "table" or type(db) ~= "table" then
        return nil, "A profile, layout, and SavedVariables table are required"
    end
    local page = ProfilePage(profileID)
    local plan, targets, conflicts = {}, {}, {}
    EnsureDB(db)
    for index, entry in ipairs(layout.visible or {}) do
        if index > ActionBars.primaryCount then break end
        local slot = tonumber(entry.slot) or (page.first + index - 1)
        if slot < page.first or slot > page.last then
            conflicts[#conflicts + 1] = { ability = entry.name, reason = "Assigned slot is outside this profile's action page" }
        else
            local kind, actionID, reason = DesiredAction(entry)
            local currentKind, currentID = GetActionInfo(slot)
            local owned = db.managedSlots[slot]
            local op = { slot = slot, abilityID = entry.id, name = entry.name, kind = kind, actionID = actionID }
            if not kind then
                op.status, op.reason = "unsupported", reason
            elseif currentKind == kind and currentID == actionID then
                op.status = SameAction(slot, owned) and "managed-current" or "already-present-unmanaged"
            elseif owned and SameAction(slot, owned) then
                op.status = "replace-managed"
            elseif IsEmpty(slot) then
                op.status = "place-empty"
            else
                op.status = "occupied-unmanaged"
                op.reason = "Existing action is not owned by DruidMacros"
                conflicts[#conflicts + 1] = op
            end
            plan[#plan + 1] = op
            targets[slot] = true
        end
    end

    -- Only release stale buttons that are still exactly the action we placed.
    local releases = {}
    for slot, record in pairs(db.managedSlots) do
        if record.profile == profileID and not targets[tonumber(slot) or slot] then
            if SameAction(tonumber(slot) or slot, record) then
                releases[#releases + 1] = { slot = tonumber(slot) or slot, record = record }
            end
        end
    end
    return { profile = profileID, plan = plan, conflicts = conflicts, releases = releases }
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
                    abilityID = item.abilityID, profile = profileID }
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
    EnsureDB(db)
    local released, preserved = 0, 0
    for slot, record in pairs(db.managedSlots) do
        if not profileID or record.profile == profileID then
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
