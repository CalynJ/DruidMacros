# DruidMacros 1.2.0 — Architecture and implementation plan

Status: design baseline  
Target client: WoW Forever 1.60.1 (Interface 16001)  
Stable baseline: 1.1.1  
Development branch: `feature/1.2.0-foundation`

## Product decisions

- Hybrid mode: every ability can use an individual spell button or an addon-generated macro.
- Numeric-first suggested bindings.
- Independent Cat, Bear, Balance, Restoration, Caster, and Travel profiles, with Balance and Restoration resolving to the normal caster action page and Prowl treated as a Cat-form state rather than a separate action page.
- User-editable ability priority and placement.
- Managed action-bar ownership records; only empty slots or actions still exactly matching an addon ownership record may be changed.
- Per-ability spell or generated-macro selection; generated macros are retained rather than deleting anything a player may have repurposed.
- Preserve 1.1.1 macro generation, role toggles, rank upgrades, empty-slot-only placement, and binding restoration.

## Source audit findings

1. `Core.lua` currently combines spellbook scanning, macro definitions, action-bar placement, rank upgrades, bindings, saved settings, and event handling. These responsibilities should be separated behind a shared registry.
2. `DM.bars.prowl` currently assumes a separate 12-slot main-bar page beginning at slot 85. WoW Forever's form paging data identifies Prowl as using the Cat page; Prowl openers should be categorized as Prowl abilities but placed on the Cat action page.
3. The current `moonkin` page at slot 109 should not be treated as an independent main-bar page without verified client evidence. Moonkin Form uses the normal main page in the Forever form data; Balance abilities should be managed through a Caster/Balance profile and placed on the active normal page.
4. Macro keys are currently assigned directly with `SetBindingMacro`. That does not provide the desired independent per-form action-slot behavior.
5. The existing spell rank upgrade, macro coverage, empty-button placement, and explicit re-place behavior are valuable and must be retained.
6. The current options panel is one long page. 1.2.0 should separate Overview, Abilities, Bindings, and Profiles.

## Target architecture

Keep the implementation lightweight and compatible with the current addon; do not introduce a framework or external dependency.

- `Core.lua`: addon lifecycle, event coordination, slash commands, public namespace.
- `Registry.lua`: spell discovery, rank selection, spell metadata, and ability records.
- `Profiles.lua`: form/profile definitions, default priorities, user overrides, and Prowl state mapping.
- `Macros.lua`: existing macro catalogue, generation, create/update/delete, and macro-to-ability coverage.
- `ActionBars.lua`: safe action-slot inspection, placement, rank replacement, overflow, and placement status.
- `Bindings.lua`: key capture, conflict detection, profile-aware action-slot bindings, optional direct macro bindings, and restoration.
- `Migration.lua`: versioned SavedVariables migration from 1.1.1.
- `Options.lua`: tabbed settings UI and priority editor.

The registry is the source of truth for known abilities and their form/role classification. Macro generation, action placement, and bindings consume registry/profile data; they must not each invent their own spell classification.

## Action-page model

Do not assume that every druid form has a unique bonus action page.

- Caster / normal page: main action slots 1–12.
- Cat and Prowl: Cat bonus page, slots 73–84.
- Bear / Dire Bear: Bear bonus page, slots 97–108.
- Moonkin: normal page unless a future verified client build demonstrates otherwise.
- Travel and Aquatic: use a separate logical profile if desired, but do not claim a distinct main-bar page without verified client paging behavior.

Prowl is a logical ability state/profile layered over Cat Form, not a distinct action-bar page. A player may still customize Prowl-specific priority and macro choices, but those choices must resolve to Cat-page slots and avoid duplicating the same action in the same slot.

Use named page definitions and a compatibility check rather than scattering numeric slot offsets throughout the code. Verify the form-to-page mapping in the live client before release.

## Hybrid binding model

Prefer action-slot bindings for form-sensitive keys. This lets the same numeric key invoke the button currently shown in that slot after the client changes form pages.

- Suggested numeric layout: 1–6, then Shift+1–6 and Ctrl+1–6 as optional secondary tiers.
- Profile priorities are suggestions; player-customized slots and keys are authoritative.
- Individual spell mode places the spell action on a button.
- Macro mode places the generated macro on a button.
- Hybrid mode allows the player to choose per ability.
- Direct spell/macro bindings may be offered as an advanced option only if the Forever client API and profile switching behavior are verified. They must not be presented as equivalent to form-paged action-slot bindings.
- Never silently take a key already used by another action. Preserve and restore prior bindings.
- Do not attempt protected binding or action-button mutations during combat; queue them until `PLAYER_REGEN_ENABLED`.

## SavedVariables and migration

Introduce an explicit schema version while retaining all existing 1.1.1 fields during migration.

Proposed top-level shape:

```lua
DruidMacrosDB = {
    schemaVersion = 2,
    enabled = {},       -- existing macro toggles
    roles = {},         -- existing role toggles
    keys = {},          -- existing macro-key assignments; migrate, do not discard
    prev = {},          -- existing prior-binding backups
    placed = {},        -- existing macro placement memory
    placedSpells = {},  -- existing spell placement memory
    placeOnBars = true,
    placeSpells = true,
    upgradeRanks = true,
    settings = {
        bindingMode = "hybrid",
        numericDefaults = true,
    },
    profiles = {
        cat = { priorities = {}, assignments = {}, bindings = {}, customized = {} },
        prowl = { priorities = {}, assignments = {}, bindings = {}, customized = {} },
        bear = { priorities = {}, assignments = {}, bindings = {}, customized = {} },
        caster = { priorities = {}, assignments = {}, bindings = {}, customized = {} },
        travel = { priorities = {}, assignments = {}, bindings = {}, customized = {} },
    },
}
```

Migration requirements:
- Back up the pre-migration table in memory before modifying it.
- Preserve all existing role and macro enablement, macro keys, and binding backups.
- Preserve existing placed/removed intent; do not auto-re-add buttons a player deliberately removed.
- Initialize new profile defaults only for settings that do not already exist.
- Never reset all game bindings as part of migration.
- Make migration idempotent and record the completed schema version only after successful conversion.

## Priority and placement rules

Each ability has a stable ID, spell ID/name, learned rank, logical profile, role, default priority, selected mode (spell or macro), enabled state, and user-customized flag.

- Sort by user priority, then default priority, then stable ID.
- Learning a new spell adds a registry record and proposes a position.
- A new ability may use an empty slot but must never displace a player-customized action.
- Rank upgrades may replace the same spell action in place when enabled.
- Macro-covered spells are not duplicated on the same resolved action page.
- A player-dragged-off action stays removed until an explicit “Put on bars again” action.
- Overflow is explicit and reported; never overwrite existing content.

## Implementation phases

### Phase 1 — Foundation and compatibility
- Add schema version and idempotent migration.
- Extract macro catalogue and macro lifecycle without behavior changes.
- Introduce named page definitions and correct Prowl/Cat mapping.
- Add a regression checklist for all 1.1.1 behaviors.

### Phase 2 — Registry and profiles
- Extract spell discovery and rank tracking.
- Build stable ability records from spells actually learned, including talent spells.
- Add logical Cat, Prowl, Bear, Caster, and Travel profiles.
- Add priority defaults that work at every level; no level-60-only spell list.

### Phase 3 — Action placement and hybrid bindings
- Route spell and macro placement through profile assignments.
- Use action-slot keybindings for numeric, form-paged controls.
- Keep optional direct macro bindings separate from action-slot profiles.
- Add conflict detection, prior-binding restoration, and combat deferral.

### Phase 4 — Options UI
- Overview: scan state, missing placements, conflicts, sync.
- Abilities: form selector, spell/macro mode, enablement, priority reorder.
- Bindings: numeric suggestions, click-to-bind, conflict resolution.
- Profiles: independent settings, copy, reset, import/export.

### Phase 5 — Validation and release
- Test fresh installs and upgrades from 1.1.1.
- Test low-level and max-level characters.
- Test spell learning, rank upgrades, and talent changes.
- Test Cat/Prowl page behavior and Bear page behavior in the live client.
- Test default bars and the user's current action-bar setup.
- Test combat lockdown and queued changes.
- Test user-customized buttons, dragged-off actions, and occupied keys.
- Publish only after no existing 1.1.1 behavior regresses.

## Release acceptance criteria

- A new spell is discovered without a hardcoded character-level list.
- A new rank replaces the lower rank in place when rank upgrading is enabled.
- Cat and Prowl resolve to the correct Cat action page.
- Bear resolves to the correct Bear action page.
- No false independent Prowl or Moonkin action page is assumed.
- Numeric key suggestions do not take occupied bindings without confirmation.
- Form-sensitive numeric keys activate the action currently on the paged slot.
- Users can select spell, macro, or hybrid behavior per ability.
- Users can reorder ability priority and retain their choices after reload.
- Existing 1.1.1 settings and bindings survive migration.
- No player-owned action or binding is silently overwritten.
- Protected changes are deferred during combat.
