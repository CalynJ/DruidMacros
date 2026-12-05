# DruidMacros

## 1.2.0-beta.1
- Updated the addon description and setup guide with step-by-step instructions for customizing profiles, ability order, exclusions, spell/macro mode, layout density, action-button keybindings, and the original role-based macro hotkeys.
- New: managed, form-aware action layouts for Cat, Bear, Caster, Balance, Restoration, and Travel, with a Prowl overlay on the Cat action page.
- New: combat-first default ability priorities. The first six positions favor attacks, strikes, openers, and control; the next six favor support, healing, buffs, defense, mobility, and utility.
- New: suggested action-button keys use 1–6 and Q, W, E, R, T, Y. These are recommendations only; the addon does not change player keybindings.
- New: customize ability order, action-button slots, suggested keys, spell or macro mode, and profile exclusions.
- Improved: managed placement tracks addon-owned actions and avoids overwriting player-owned buttons or macros.
- Improved: Cat and Prowl share an action page without one profile incorrectly releasing the other's buttons.
- Improved: generated macro ownership is tracked by macro identity rather than a potentially shifting macro index.
- Improved: action-bar changes made in combat wait until combat ends.
- New: preview profile layouts with `/dmac preview cat`, `bear`, `caster`, or `travel`.
- Note: this is a beta release. Please report issues with action placement, form switching, learned spells, or customization.

## 1.1.1
- Same as 1.1.0; first build uploaded to CurseForge.

## 1.1.0
- New: every druid spell you learn goes on your action bars automatically, on the bar for the form you use it in: Cat spells on the Cat bar (openers on the Prowl bar too), Bear spells on the Bear bar, everything else on the caster bar, then the Bottom Left / Bottom Right bars when that's full. Forms stay on the stance bar.
- New: spells on your bars are kept at their highest rank. When you train a new rank it replaces the old one in place (on Forever, bar spells don't upgrade by themselves). Can be switched off if you downrank on purpose.
- Spells a DM macro already casts aren't added twice on the same bar.
- New: macros are put on your action bars by form. Cat macros go on the Cat and Prowl bars, Bear macros on the Bear bar, healing on the caster bar, Travel on all of them, so your number keys follow your form.
- Only empty buttons are used; your own spells are never replaced. A macro you drag off stays off until you press "Put on bars again" (or type `/dmac bars`).
- Rows now show which bars a macro is on, or which bar has no empty button.
- Options panel explains how the form bars work and how to drag a macro onto a button yourself.
- Fix: Growl now uses Faerie Fire (Feral). Plain Faerie Fire can't be cast in Bear Form.

## 1.0.0
- First release.
- Role groups: All roles, Healer (Restoration), Ranged DPS (Balance), Melee DPS (Feral Cat), Tank (Feral Bear), each with its own on/off switch.
- 15 macros that rebuild themselves as you level, train, or take talents, and always cast your highest rank.
- Click-to-bind hotkeys with suggested defaults; keys already in use are never taken without asking, and the old binding comes back when you unbind.
