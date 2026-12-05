# DruidMacros

**A form-aware action-bar organizer and adaptive macro toolkit for druids in WoW Forever.**

DruidMacros helps keep your important abilities and macros organized as you level and switch forms. It detects the druid spells you have learned, builds layouts for the forms and roles you use, and can place those abilities on the matching action pages. It also includes a separate library of adaptive macros for common combat, travel, tanking, healing, and Balance tasks.

The addon is designed to work with the standard action bars. It does not require Bartender or another action-bar addon, and it does not silently change your keybindings.

## Features

- **Form-aware action layouts:** Cat, Bear, Caster, Balance, Restoration, and Travel profiles, with a Prowl-specific overlay on the Cat action page.
- **Combat-first suggestions:** the first six positions favor attacks, openers, and useful control; the next six favor healing, buffs, defense, mobility, and utility.
- **Role-aware priorities:** Cat emphasizes attacks and openers, Bear emphasizes threat and control, and caster profiles put ranged damage or healing first according to the selected profile.
- **Learned-spell awareness:** layouts are built from abilities your character has actually learned. Newly learned spells can be added as your spellbook changes.
- **Managed placement:** DruidMacros tracks the actions it places and avoids replacing unrelated player buttons. If you manually change a managed button, the addon backs off rather than overwriting your change.
- **Adaptive macros:** the original macro library rebuilds its macros as you learn spells and uses your highest known rank.
- **Personal macro support:** use the built-in spell/macro choice in the ability editor, or drag your own macro onto an action button. Player-created macros are not edited or deleted by the addon.
- **Combat-safe updates:** managed action-bar changes wait until combat ends.

## Getting started

1. Install and enable DruidMacros, then log in on your druid.
2. Type `/dmac` or open **Esc → Options → AddOns → DruidMacros**.
3. In the main options panel, choose which macro roles you want enabled. Turn on options for placing learned spells and/or DruidMacros macros on your bars if you want the addon to manage those actions.
4. To inspect and customize the form-based ability layouts, type `/dmac abilities`.
5. Preview a layout before applying it. For example, type `/dmac preview cat`.
6. Apply a profile with `/dmac apply cat` (or `bear`, `caster`, `balance`, `restoration`, or `travel`).

You can repeat the preview and apply steps as you learn new abilities or change your setup.

## Customize your form layouts

Open the ability editor with `/dmac abilities`. It contains a separate profile for Cat, Prowl, Bear, Caster, Balance, Restoration, and Travel.

- **Choose a profile** using the buttons along the top. Each profile has its own saved preferences. Prowl uses the Cat physical action page, but can show a different priority order while stealthed.
- **Reorder abilities** with the **Up** and **Down** buttons. The first entries are the ones that receive the earliest action-button positions.
- **Exclude an ability** with **Exclude** if you do not want it included in that profile. Use **Include** to add it back.
- **Choose Spell or Macro** for an ability to decide whether its button should use the spell directly or an addon-generated macro for that ability. The addon will not rewrite a player-created macro.
- **Toggle compact / expanded** to choose how many learned abilities the layout should try to display. Compact focuses on the primary set; expanded uses all available physical buttons on that page.
- **Preview profile** to inspect the planned arrangement before applying it.

The editor saves your preferences. Use the matching `/dmac apply <profile>` command to apply the layout to the action bar. Use `/dmac release <profile>` to remove only buttons that DruidMacros still recognizes as its own. If you are unsure, preview first.

**Important:** the current editor lets you reorder, include/exclude, and choose spell or macro mode. It does not provide a separate manual keybinding editor or a drag-to-assign-slot control. The order of abilities determines their placement in the managed layout.

## Customize your keys

DruidMacros does not automatically bind your keyboard. The suggested layout is:

| Action-button positions | Suggested keys | Suggested use |
|---|---|---|
| 1–6 | 1, 2, 3, 4, 5, 6 | Main attacks, strikes, openers, and control |
| 7–12 | Q, W, E, R, T, Y | Support, healing, buffs, defense, mobility, and utility |

To use these suggestions:

1. Open **Esc → Options → Key Bindings**.
2. Find the standard action-button bindings.
3. Bind **Action Button 1–6** to **1–6**.
4. Bind **Action Button 7–12** to **Q, W, E, R, T, Y**.
5. Check that those keys are not already assigned to something you need.

These are only suggested bindings. Use any keys that suit your keyboard and playstyle. Avoid changing the action-bar paging bindings unless you intentionally want to page manually; form-based layouts are intended to follow your active form.

## Customize the original DruidMacros macros

The main `/dmac` options panel also controls the original role-based macro library:

- Enable or disable whole roles, such as Melee DPS (Feral Cat), Tank (Feral Bear), Healer (Restoration), and Ranged DPS (Balance).
- Enable or disable individual macros within each role.
- Left-click a macro's hotkey button and press a key to bind it. Press **Esc** to cancel; right-click the button to unbind.
- If a key is already used elsewhere, the addon asks before taking it. It restores the previous binding when you unbind the macro.
- Hover over a macro name to read its description and current macro text.

The role-based macro hotkeys are separate from the suggested action-button keys above. You can use either system or both.

## Useful commands

| Command | What it does |
|---|---|
| `/dmac` | Opens the main DruidMacros options |
| `/dmac abilities` | Opens the form-based ability editor |
| `/dmac preview cat` | Previews a profile without changing your bars |
| `/dmac apply cat` | Applies the selected managed layout |
| `/dmac release cat` | Removes only actions still owned by that profile |
| `/dmac bars` | Reapplies eligible spell and macro placement |
| `/dmac sync` | Rebuilds the original adaptive macros |

Replace `cat` with `bear`, `caster`, `balance`, `restoration`, or `travel` where applicable.

## Safety and compatibility notes

- Uses the standard WoW action bars; Bartender is not required.
- Only uses empty slots or slots it can verify it already manages. Untracked player actions are not intentionally replaced.
- Generated macros use DruidMacros-owned names. Only macros created by DruidMacros are eligible for addon updates or cleanup.
- The addon does not automatically change your keyboard bindings.
- Some abilities and profiles will not show their full contents until your character learns the relevant spells and talents.
- DruidMacros loads only on druids.
