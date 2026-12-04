-- DruidMacros SavedVariables migration.
-- This migration is additive: it preserves every 1.1.x field and does not
-- rewrite action bars, macros, or global key bindings.
local ADDON, ns = ...

local Migration = {}
ns.Migration = Migration

local CURRENT_SCHEMA = 2

local function CopyTable(source, seen)
    if type(source) ~= "table" then return source end
    seen = seen or {}
    if seen[source] then return seen[source] end
    local copy = {}
    seen[source] = copy
    for key, value in pairs(source) do
        copy[CopyTable(key, seen)] = CopyTable(value, seen)
    end
    return copy
end

function Migration.Run(db)
    if type(db) ~= "table" then return nil, "SavedVariables are not a table" end
    local version = tonumber(db.schemaVersion) or 0
    if version >= CURRENT_SCHEMA then return db end

    -- Keep a one-time in-memory snapshot before adding 1.2.0 settings.
    -- Original 1.1.x keys remain in place and are not normalized or deleted.
    if not db.migrationBackup then
        db.migrationBackup = {
            fromSchema = version,
            savedVariables = CopyTable(db),
        }
    end

    db.schemaVersion = CURRENT_SCHEMA
    db.migratedFrom = version
    return db
end

Migration.currentSchema = CURRENT_SCHEMA
