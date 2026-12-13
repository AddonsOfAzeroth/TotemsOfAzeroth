# Totems of Azeroth

A totem bar for shamans, for WoW Forever, by DinX. Works on its own, and fits the other "of Azeroth" add-ons. The totem bar used to be part of Casters of Azeroth.

## What it does

- **The bar**: one button per element with the totem of your set, the time it still stands, a warning when you walked out of its reach, and a list to pick another totem when you hover it out of combat. By default a click in that list only picks the totem for the set (nothing is placed); turn off "The list on the bar only picks" to also put it down. Right-click in the list still makes it the element's right-click totem.
- **Sets per situation**: solo, elite, boss, group and AoE. The set button on the left shows which one; Auto follows your target and group. Click: next set, right-click: previous, shift-click: the set editor.
- **Your own sets**: "+ New set" in the set editor, with a name of up to 24 characters (e.g. Raid or PvP). A new set starts with every element left out. Own sets join the set button's cycle (it shows the first 3 letters, e.g. "Rai"); Auto never picks them. "R" renames, "x" deletes (asks first); deleting the set the bar uses puts the bar back on Auto.
- **The set "Call of the Elements"** (when you know the spell): this set is what Blizzard's Call of the Elements holds. Picking a totem in its squares, or in the bar's list while the bar uses it, goes straight into Blizzard's slot; nothing is placed. Out of combat only. The set button shows "CotE" and there is never a "not your set" warning. Changes made in Blizzard's own totem bar are followed.
- **Hide built-in sets**: Elite, Boss, Group and AoE have a tick; with it off, the set button skips that set and Auto never picks it (an elite target then gives Solo). Its totems stay; the row is dimmed. Solo always stays.
- The sets, Auto and the set button are this add-on's own logic; only Call of the Elements is Blizzard's.
- **Drop all**, or **Call of the Elements** when you know it: one click, all totems. Its slots follow your set; while they differ the button has a yellow border and shift-click puts your set in, one element per click (out of combat).
- **Totemic Recall, Totemic Call and Ghost Wolf** buttons, each only when you know the spell.
- **The set editor ("Totem sets")**: all your sets in one grid, a row per situation and a column per element. Click a square to pick its totem or leave the element out, right-click for the default. On top: which set the bar uses. At the bottom: the totem each element's right-click puts down, and whether Call of the Elements holds your set. Changes apply at once, or on the bar after combat.
- **With Casters of Azeroth**: the rotation helper suggests the totems of your active set and the suggested element glows; the settings are a page in Casters' window. Without Totems of Azeroth, Casters' rotation falls back to a simple built-in totem list.
- **First load**: your totem sets, switches and bar position are copied from Casters of Azeroth, once.
- **UI scale**: follows the one UI scale of all Addons of Azeroth, like ElvUI's: the slider "UI scale (all Addons of Azeroth)" in Casters of Azeroth (General, 60%-150%); without Casters, the same choice on this add-on's own settings page. Windows stay where they are when the scale changes. Frames you cast from rescale only after combat.

Every totem is your own click: one click is one cast, or one slot of Call of the Elements. The set editor never casts anything.

## Commands

- `/toa` (or `/totems`): your totem sets
- `/toa config`: settings
- `/toa unlock` / `/toa lock`: move the bar
- `/azeroth unlock` / `/azeroth lock`: without Casters of Azeroth, unlock or lock the frames of all Addons of Azeroth at once (the unlock above does the same then). Not in combat, not saved: after `/reload` everything is locked again. With Casters loaded, Casters' own lock applies, and `/azeroth unlock` unlocks that one.

Minimap list (Addons of Azeroth, shamans only): click = your sets, shift-click = move the bar, right-click = settings.

---

# Totems of Azeroth (Nederlands)

Een totembalk voor shamans: één knop per element met de totem van je set, hoelang hij nog staat en een waarschuwing buiten bereik. Sets per situatie (solo, elite, baas, groep, AoE), met Auto die je doelwit en groep volgt, plus eigen sets ("+ Nieuwe set", bv. Raid of PvP), een set Call of the Elements die rechtstreeks Blizzards vakjes van die spell vult, en een vinkje om ingebouwde sets te verbergen. Een klik in het lijstje op de balk kiest standaard alleen ("Het lijstje op de balk kiest alleen"). "Alles neerzetten" of Call of the Elements, en knoppen voor Totemic Recall, Totemic Call en Ghost Wolf. Nieuw: de set-editor "Totemsets", al je sets in één raster (`/toa`, of Shift-klik op de setknop).

Met Casters of Azeroth stelt de rotatiehulp de totems van je set voor en licht dat element op. Bij de eerste start worden je sets, instellingen en de plaats van de balk één keer overgenomen uit Casters. Eén klik is altijd één cast.

Commando's: `/toa` (of `/totems`), `/toa config`, `/toa unlock` / `/toa lock`, `/azeroth unlock` / `/azeroth lock` (zonder Casters: alle Addons of Azeroth tegelijk).

---
Font: Roboto (Apache License 2.0, see `media/LICENSE-Roboto.txt`).
