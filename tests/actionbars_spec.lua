-- Lua 5.1 regression tests for managed action ownership.
local ns = {}
local actions, cursor = {}, nil
local function wipe(t) for key in pairs(t) do t[key] = nil end end
_G.wipe = wipe
_G.CreateFrame = function()
    return {
        RegisterEvent = function() end,
        SetScript = function() end,
    }
end
_G.InCombatLockdown = function() return false end
_G.GetCursorInfo = function() return cursor and cursor.kind or nil end
_G.GetActionInfo = function(slot)
    local action = actions[slot]
    if action then return action.kind, action.id end
end
_G.HasAction = function(slot) return actions[slot] ~= nil end
_G.PickupSpell = function(id) cursor = { kind = "spell", id = id } end
_G.PlaceAction = function(slot)
    assert(cursor, "PlaceAction requires a cursor action")
    actions[slot] = cursor
    cursor = nil
end
_G.ClearCursor = function() cursor = nil end
_G.PickupAction = function(slot)
    cursor = actions[slot]
    actions[slot] = nil
end

assert(loadfile("ActionBars.lua"))("DruidMacros", ns)
local manager = ns.ActionBars
local db = { managedSlots = {}, managedLayouts = {} }

-- An empty slot can be claimed and its exact action is recorded.
local layout = { visible = {
    { id = "spell:claw", name = "Claw", spellID = 100, mode = "spell" },
    { id = "spell:rake", name = "Rake", spellID = 101, mode = "spell" },
} }
actions[74] = { kind = "macro", id = 88 } -- a player-owned occupied slot
local ok, result = manager.Apply("cat", layout, db)
assert(ok and result.placed == 1, "only the empty slot should be populated")
assert(actions[73].kind == "spell" and actions[73].id == 100)
assert(actions[74].kind == "macro" and actions[74].id == 88, "player action must remain untouched")
assert(db.managedSlots[73].abilityID == "spell:claw", "ownership record should be saved")

-- A subsequent profile change may replace an action only while it still
-- exactly matches the addon's ownership record.
local revised = { visible = {
    { id = "spell:claw", name = "Claw", spellID = 102, mode = "spell" },
} }
local applied = manager.Apply("cat", revised, db)
assert(applied and actions[73].id == 102, "managed action should be safely replaceable")

-- If the player changes an addon-managed button manually, release must
-- preserve the new action and relinquish stale ownership.
actions[73] = { kind = "macro", id = 99 }
local released, releaseResult = manager.Release("cat", db)
assert(released and releaseResult.preserved == 1)
assert(actions[73].kind == "macro" and actions[73].id == 99, "player replacement must survive release")
assert(db.managedSlots[73] == nil, "stale ownership must be discarded")

-- Exact managed actions can be released without touching unrelated slots.
local fresh = { visible = {
    { id = "spell:swipe", name = "Swipe", spellID = 103, mode = "spell" },
} }
manager.Apply("bear", fresh, db)
assert(actions[97] and actions[97].id == 103)
local releaseBear, bearResult = manager.Release("bear", db)
assert(releaseBear and bearResult.released == 1)
assert(actions[97] == nil, "owned action should be cleared on release")

-- Highest-rank refresh updates only an addon-managed spell button.
local rankLayout = { visible = {
    { id = "spell:wrath", name = "Wrath", spellID = 104, mode = "spell", slot = 75 },
} }
manager.Apply("cat", rankLayout, db)
local registry = { Get = function(id)
    if id == "spell:wrath" then return { spellID = 105 } end
end }
local upgrades = manager.UpgradeManagedRanks(db, registry)
assert(upgrades == 1 and actions[75].id == 105, "managed spell should upgrade in place")
assert(actions[74].id == 88, "unmanaged buttons must not be rank-upgraded")

-- Profiles sharing an action page must not release or replace each other's buttons.
-- Clear prior player-owned replacements from earlier ownership tests.
actions[73] = nil
actions[74] = nil
local catOwned = { visible = {
    { id = "spell:cat-claw", name = "Claw", spellID = 110, mode = "spell" },
    { id = "spell:cat-rake", name = "Rake", spellID = 112, mode = "spell" },
} }
manager.Apply("cat", catOwned, db)
local prowlEmpty = { visible = {} }
local prowlResult = manager.Apply("prowl", prowlEmpty, db)
assert(prowlResult and actions[73] and actions[73].id == 110,
    "applying Prowl must not release Cat-owned buttons on the shared page")
assert(db.managedSlots[73].profile == "cat", "shared-page ownership must retain its profile")
local prowlOverlay = { visible = {
    { id = "spell:prowl-opener", name = "Prowl Opener", spellID = 111, mode = "spell" },
} }
local prowlOk, prowlOverlayResult = manager.Apply("prowl", prowlOverlay, db)
assert(prowlOk and prowlOverlayResult.placed == 1 and actions[73].id == 111,
    "Prowl should replace the Cat-owned first slot with its temporary opener")
assert(actions[74] and actions[74].id == 112,
    "Prowl should leave Cat buttons outside its overlay unchanged")
assert(db.managedSlots[73].profile == "cat",
    "Prowl overlay actions must remain owned by the shared Cat page")
local catRestoreOk = manager.Apply("cat", catOwned, db)
assert(catRestoreOk and actions[73].id == 110 and actions[74].id == 112,
    "reapplying Cat should restore the normal Cat arrangement")

-- Expanded density must place up to thirteen entries, not remain capped at eight.
db.settings = { layoutDensity = "expanded" }
local expandedEntries = { visible = {} }
for i = 1, 13 do
    expandedEntries.visible[i] = { id = "spell:expanded" .. i, name = "Expanded" .. i,
        spellID = 200 + i, mode = "spell" }
end
local expandedOk, expandedResult = manager.Apply("bear", expandedEntries, db)
assert(expandedOk and expandedResult.placed == 12,
    "expanded layout should fill all twelve physical slots available on this page")

-- Hybrid macro mode creates an addon-namespaced macro, but never rewrites a
-- generated macro after the player edits its body.
local macros = {}
_G.GetMacroIndexByName = function(name)
    for index, macro in ipairs(macros) do
        if macro.name == name then return index end
    end
    return 0
end
_G.GetMacroInfo = function(index)
    local macro = macros[index]
    if macro then return macro.name, macro.icon, macro.body end
end
_G.GetNumMacros = function() return 0, #macros end
_G.CreateMacro = function(name, icon, body)
    macros[#macros + 1] = { name = name, icon = icon, body = body }
    return #macros
end
_G.EditMacro = function(index, name, icon, body)
    macros[index] = { name = name, icon = icon, body = body }
end
_G.PickupMacro = function(id) cursor = { kind = "macro", id = id } end

local macroLayout = { visible = {
    { id = "spell:rejuvenation", name = "Rejuvenation", spellID = 106, mode = "macro", slot = 76 },
} }
local macroApplied = manager.Apply("cat", macroLayout, db)
assert(macroApplied and actions[76].kind == "macro", "macro mode should place a generated macro")
assert(macros[1].body:find("/cast Rejuvenation", 1, true), "generated macro should cast its ability")
local editedBody = "#showtooltip\\n/say my custom macro"
macros[1].body = editedBody
local macroRetry = manager.Apply("cat", macroLayout, db)
assert(macroRetry and macros[1].body == editedBody, "player-edited generated macro must not be overwritten")
assert(actions[76].kind == "macro", "the existing managed macro button should be preserved")
assert(db.abilityMacroBodies["spell:rejuvenation"] ~= nil,
    "macro body ownership table must be initialized and populated")

-- Macro indices can shift when another macro is inserted. Ownership resolves
-- by the stable macro name, then Apply repairs the action slot's new index.
-- The client keeps an action-bar macro reference attached to the macro when
-- macro slots are reindexed. Model that behavior instead of leaving the
-- action pointing at the unrelated macro that now occupies the old index.
local function InsertMacroAt(index, macro)
    local referencedNames = {}
    for slot, action in pairs(actions) do
        if action.kind == "macro" then
            local referenced = macros[action.id]
            referencedNames[slot] = referenced and referenced.name or nil
        end
    end
    table.insert(macros, index, macro)
    for slot, name in pairs(referencedNames) do
        if name then
            actions[slot].id = GetMacroIndexByName(name)
        end
    end
end

InsertMacroAt(1, { name = "Player Macro", icon = 1, body = "/say hello" })
local shiftedIndex = GetMacroIndexByName(db.abilityMacros["spell:rejuvenation"])
assert(shiftedIndex == 2, "fixture should shift the generated macro index")
local shiftedApply = manager.Apply("cat", macroLayout, db)
assert(shiftedApply and actions[76].id == shiftedIndex,
    "managed macro button should follow its macro by name after index shifts")

-- If the client does not re-point the action button when macro indices shift,
-- its old index now identifies the player's macro. DruidMacros must back off:
-- do not replace or release the slot, and discard the stale ownership record.
actions[76].id = 1
local playerMacroBefore = { name = macros[1].name, icon = macros[1].icon, body = macros[1].body }
assert(playerMacroBefore.name == "Player Macro", "old action index should now identify Player Macro")
local staleIndexApply, staleIndexResult = manager.Apply("cat", macroLayout, db)
assert(staleIndexApply, "applying around a stale macro index should complete without modifying the player slot")
assert(actions[76].kind == "macro" and actions[76].id == 1,
    "addon must not replace or release a slot that now points at a player macro")
assert(macros[1].name == playerMacroBefore.name and macros[1].icon == playerMacroBefore.icon
    and macros[1].body == playerMacroBefore.body, "Player Macro must remain unchanged")
assert(db.managedSlots[76] == nil,
    "slot must be relinquished when its old macro index now identifies a player macro")

print("DruidMacros managed action-bar tests passed")
