# DruidMacros

**Form-aware druid macros and action layouts for WoW Forever.**

DruidMacros builds macros from the spells your character has actually learned, then helps organize abilities into form-based action layouts. The layouts are suggestions managed by the addon; they do not take over player keybindings.

## Features
- **Form-aware layouts:** Cat, Bear, Caster, Balance, Restoration, and Travel profiles, with a Prowl overlay on the Cat action page.
- **Combat-first defaults:** keys 1–6 prioritize attacks, strikes, and useful PvP control; Q, W, E, R, T, Y continue with healing, buffs, defensive abilities, mobility, and other PvE support.
- **Per-form priorities:** Cat emphasizes attacks and openers, Bear emphasizes threat and control, and Caster emphasizes ranged damage and control before healing and utility. Restoration and Balance profiles keep their specialized priorities.
- **Player customization:** reorder abilities, assign slots and keys, choose spell or macro mode, and exclude abilities from a profile. Defaults are starting points and do not lock your setup.
- **Learned-spell aware:** only spells found in your character's spellbook are included. New abilities can appear as you learn them.
- **Managed placement:** the addon tracks the actions it places and avoids overwriting buttons it does not own. Player changes to managed buttons are preserved.
- **Macro ownership:** generated macros use the addon namespace; player-created macros are left alone.
- **Combat safe:** action-bar changes made in combat wait until combat ends.

## Default key suggestions
| Position | Suggested key | Purpose |
|---|---|---|
| 1–6 | 1, 2, 3, 4, 5, 6 | Primary attacks, strikes, openers, and control |
| 7–12 | Q, W, E, R, T, Y | Support, healing, buffs, defense, and utility |
| 13 | F1 | Additional ability when using expanded layouts |

These are suggestions for action-button positions, not automatic keybindings. Set your actual bindings in the game's Key Bindings menu. For example, bind Action Button 1–6 to 1–6 and Action Button 7–12 to Q,W,E,R,T,Y if that matches your setup. Do not bind the action-bar paging controls unless you specifically want to change pages manually.

## Usage
- `/dmac` or **Esc → Options → AddOns → DruidMacros** opens settings.
- `/dmac sync` rebuilds generated macros.
- `/dmac bars` reapplies eligible managed actions.
- `/dmac abilities` opens the profile-based ability library editor.
- `/dmac preview cat` (or `bear`, `caster`, `travel`) prints a non-destructive layout preview.
- To use a personal macro, choose macro mode for that ability in the editor or drag your macro onto an action button yourself. DruidMacros preserves player-owned buttons.

## Notes
- Uses character macro slots for generated macros.
- Only edits or deletes macros it created.
- Only loads on druids.
- Some abilities appear only after the character learns them; the addon does not assume a level-60 spellbook.
