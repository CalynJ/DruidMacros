# DruidMacros

**Role-based druid macros for WoW Forever that keep up with you as you level.**

On Forever, a spell sitting on your action bar doesn't upgrade when you train a new rank. Macros that cast by name always use your highest rank, so DruidMacros builds those macros for you, grows them as you learn spells and talents, and binds them to keys you choose.

## Features
- **Four roles plus utility**: Healer (Restoration), Ranged DPS (Balance), Melee DPS (Feral Cat), Tank (Feral Bear), and All roles. Switch whole roles on or off, or individual macros.
- **Macros that grow with you**: each macro starts with what you know and adds pieces as you learn them (e.g. Maul becomes Maul + Primal Bite once you take the talent). Hover a macro to see its current text.
- **Every spell on your bars, at its highest rank**: each druid spell you learn is put on the bar for the form you use it in, and new ranks replace old ones in place.
- **Puts macros on your bars by form**: your main bar (keys 1 to =) changes with each form, so Cat macros land on the Cat and Prowl bars, Bear macros on the Bear bar and healing on the caster bar. Only empty buttons are used.
- **Click-to-bind hotkeys** (optional): suggested defaults, rebind with one click, right-click to unbind.
- **Safe with your bindings**: never takes a key that's already in use without asking, and restores the old binding if you give the key back.
- **Roles can share keys**: E can be Shred, Rejuvenation and Starfire; you're warned only if two roles that are both on want the same key.
- **Combat safe**: changes made in combat wait until combat ends.

## The macros
| Role | Macros (suggested key) |
|---|---|
| All roles | Travel: Aquatic / Travel / Cat Form (Z) |
| Healer | Emergency Healing Touch + Nature's Swiftness, Ctrl for Rebirth (Q) · Rejuvenation, Ctrl for Swiftmend (E) · Decurse / Cure Poison (Shift-E) · Rebirth / Revive (Shift-R) · Innervate (Shift-G) |
| Ranged DPS | Starfire / Wrath / Moonkin toggle (E) · Insect Swarm / Moonfire (Q) · Regrowth / Rejuvenation self-heal (R) · Trinkets + Starfire opener (T) |
| Melee DPS | Shred, Ctrl for Tiger's Fury (E) · Prowl → Ravage, Ctrl for Pounce (Q) · Cat Form reshift (R) |
| Tank | Maul + Primal Bite (T) · Growl + Faerie Fire (Feral), Ctrl for Challenging Roar (G) · Feral Charge / Bash (F) · Frenzied Regeneration, Ctrl for Enrage (X) |

Macros that use **Ctrl** as a modifier shouldn't be bound to Ctrl keys.

## Usage
- `/dmac` or **Esc → Options → AddOns → DruidMacros** opens the settings.
- `/dmac sync` rebuilds all macros.
- `/dmac bars` puts spells and macros back on empty buttons (for example after you've dragged some off).
- `/dmac abilities` opens the 1.2.0 profile-based ability library editor.
- `/dmac preview cat` (or `bear`, `caster`, `travel`) prints a non-destructive layout preview.
- Macros are created as character macros named `DM ...`. To place one by hand: type `/macro`, find the `DM` macro, and drag it onto any button.
- If your bar addon doesn't swap the main bar when you change form, turn on its druid/stance paging, or place the macros by hand.

## Notes
- Uses character macro slots (one per active macro).
- Only edits or deletes macros it created (names starting with `DM `).
- Only loads on druids.
