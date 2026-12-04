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

print("DruidMacros managed action-bar tests passed")
