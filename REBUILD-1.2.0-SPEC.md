# DruidMacros 1.2.0 — Rebuild specification

Status: approved product direction  
Baseline: public 1.1.1 source  
Development branch: `feature/1.2.0-foundation`

## Product direction

1.2.0 is a usability rebuild, not a feature-preserving refactor. The 1.1.1 source is a reference for proven behavior and compatibility details, not an architecture that must be retained.

The core problem: at higher character levels, automatically placing every learned spell and separately placing a fixed catalogue of macros creates competing systems, sequential clutter, and poor access to core rotation abilities. The new design must prioritize what a player actually presses.

## Keep from 1.1.1

- Highest-rank spell tracking and in-place rank upgrades, with an opt-out.
- Spell discovery based on abilities actually learned, including talent abilities.
- Macro generation where a macro solves a real usability problem.
- Never overwrite player-owned action buttons.
- Remember intentional removals until the player explicitly requests re-placement.
- Clear placement/overflow reporting.
- Per-character SavedVariables and safe key restoration.
- Role-aware ability classification where useful.

## Retire or redesign

- Do not make the fixed 15-macro catalogue the primary interface.
- Do not automatically put every known spell on the main action bars.
- Do not fill slots solely in spellbook order.
- Do not assign letter-based macro hotkeys as the default control scheme.
- Do not treat Prowl as an independent action page without live-client verification; model it as a Cat-form state/profile.
- Do not treat macro binding and action-slot binding as the same mechanism.
- Replace the single long macro checklist with ability, profile, and binding management.

## New product model

The addon manages an ability library and user-defined form layouts.

### Ability library

Discover spells dynamically from the player's spellbook and talents. Each record includes:
- stable ability/spell identity and known rank;
- logical form/profile eligibility;
- role and category;
- default importance tier;
- player-selected use mode: individual spell, generated macro, or excluded;
- enabled/disabled state;
- user-customized priority and placement state.

The library is not the action bar. Known abilities remain visible in the library even when the player chooses not to place them.

### Priority tiers

Use functional categories, not a hardcoded level-60 rotation:
1. Core rotation
2. Secondary rotation
3. Finisher/resource spender
4. AoE
5. Defensive
6. Interrupt/control
7. Form opener
8. Buffs and utility
9. Situational abilities

Default spell priorities should be data-driven and validated for WoW Forever's actual spell ranks, talents, and class balance. Do not invent universal rotation rankings where specialization/talent choices materially change them.

### Form profiles

Independent user layouts:
- Cat
- Prowl state (logical overlay on Cat, not assumed separate action page)
- Bear
- Caster/Balance/Healing
- Travel/Aquatic utility

Profiles store their own ability priorities, spell-versus-macro choices, desired action slots, and suggested key assignments. Form-to-action-page mapping must be verified against the live WoW Forever client and common bar addons before release.

### Hybrid keybinding model

User-confirmed current habits: the player uses the number row from `1` through `-`, plus `F1` and `F2`. Preserve these as the starting binding vocabulary; do not force a modifier-heavy scheme.

Recommended compact default:
- `1–6`: primary/core rotation, ordered by frequency and importance.
- `7–0`: secondary attacks and situational abilities.
- `-`: defensive or emergency action, not a core rotation ability.
- `F1–F2`: optional form-specific utility, opener, or lower-frequency actions.
- Do not assign `=` or modifier combinations by default; leave them available for player preference.

This is a suggested tiering, not a forced binding layout. The player can customize all assignments. The three most-used Cat abilities must be reorderable without changing the rest of the profile.

- Prefer binding action slots for form-paged behavior so the same key activates the button shown on the current page.
- Individual spell and macro actions are assigned to those slots according to the selected mode.
- Direct spell/macro bindings are an optional advanced feature only if they can be safely reconciled with independent form profiles.
- Existing bindings are never silently overwritten. Conflicts require explicit consent.
- Protected changes are deferred during combat.

## User experience

Primary sections:
1. **Overview** — current form/profile, learned abilities, unslotted important abilities, conflicts, sync status.
2. **Abilities** — searchable spell library with category, form, priority, and individual/macro/excluded mode.
3. **Layouts** — reorder and assign abilities per form; preserve user customization; show action slots and key suggestions.
4. **Bindings** — numeric suggestions, click-to-bind, conflicts, restore previous binding.
5. **Macros** — only generated macros that provide real utility; inspect and edit options where safe.
6. **Profiles** — reset, copy, import/export.

The user should be able to choose a compact layout (core abilities only) or expanded layout (more utility). New spells should appear in the library and be recommended for placement; they should not automatically clutter the primary rotation row.

## Synchronization rules

- Discovery is automatic.
- Recommendations are automatic.
- Applying new placements is configurable and conservative.
- Existing user choices always win over defaults.
- Rank upgrades may update the spell in its existing slot when enabled.
- Newly learned spells never displace customized abilities.
- **Managed placement (user requirement):** DruidMacros may reposition only action buttons it has explicitly recorded as addon-managed. It must not treat an empty slot as permission to overwrite a player-owned action, nor claim ownership of pre-existing buttons. The player must be able to release/reset addon-managed slots without disturbing unrelated player-owned action buttons. Placement changes are deferred during combat.
- Empty space is not a reason to place every spell; the selected layout density and priority determine placement.
- A removed button remains removed until explicit user action.
- Synchronization is idempotent and coalesced; no repeated rebuild loops.
- Combat lockdown defers protected operations until combat ends.

## Level-35 usability test

Before release, use a level-35 character as a mandatory test profile. The Cat profile must:
- place the player's currently learned core abilities on comfortable numeric keys;
- keep secondary/utility abilities off the primary rotation row unless the user chooses otherwise;
- not show abilities unavailable at that level;
- allow a user to reorder the three most-used Cat abilities;
- retain layout after relog and after learning another spell.

Also test a fresh low-level druid and a max-level druid so the system scales in both directions.

## Screenshot-based baseline: level 35

User-provided photos show the live layout across multiple druid forms. Observable details:
- The prominent central action area is arranged as two rows of six buttons, visibly labeled F1–F12.
- A separate, much smaller row sits beneath those rows and carries numeric labels.
- Several DruidMacros entries are visibly grouped toward the right side of that smaller row; readable abbreviations include portions of Travel, CatShift, Maul, and Growl macro names.
- Across the photographed form states, the prominent F-key rows appear visually similar; the smaller lower row shows some variation.
- The photos do not provide enough clarity to positively identify every spell icon or every key assignment. Do not infer exact spell identities from these images.

Design implications:
- The user confirms their current bindings use the number row from `1` through `-`, plus `F1` and `F2`. This confirmed habit takes precedence over assumptions based on where key labels appear in the photograph.
- Treat the compact bottom row as a constrained resource; do not use it as a dumping ground for every generated macro and learned spell.
- The level-35 acceptance test must be performed with the user's actual the user's current action-bar setup arrangement, not only the default Blizzard action bars.
- The implementation must distinguish visual bar placement from the actual binding mapping. Confirm the bar addon's paging and keybinding behavior before writing to action slots.

## Migration

Do not blindly migrate every old auto-placement into the new layout. Preserve old macro definitions, enabled/role settings, key backups, and user binding intent. Present a one-time migration choice:
- start with recommended 1.2.0 layouts (default), or
- preserve existing 1.1.1 placement as a legacy layout.

Keep a backup of the original SavedVariables and make migration idempotent. Never reset the user's global bindings.

## Implementation sequence

1. Build the ability registry and profile data model without touching live bars.
2. Build the priority/layout engine and a preview UI.
3. Add safe action-slot placement and rank upgrades.
4. Add action-slot keybinding suggestions and conflict handling.
5. Reintroduce only useful generated macros as optional ability modes.
6. Add migration, legacy-layout import, diagnostics, and documentation.
7. Validate with level 35, low-level, and max-level characters, default UI, and the user's current action-bar setup.

## Release gate

Do not call 1.2.0 ready until the level-35 Cat usability test passes, the old 1.1.1 configuration can be migrated safely, the addon never overwrites user actions/bindings, and the form paging has been tested in the actual Forever client.
