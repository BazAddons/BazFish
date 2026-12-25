# BazFish

![Forever 1.60.1](https://img.shields.io/badge/Forever-1.60.1-c69b3a) [![Latest Release](https://img.shields.io/github/release-date/BazAddons/BazFish?label=Latest%20Release&color=2ea44f)](https://github.com/BazAddons/BazFish/releases/latest) [![Build](https://github.com/BazAddons/BazFish/actions/workflows/release.yml/badge.svg?branch=main)](https://github.com/BazAddons/BazFish/actions/workflows/release.yml) [![website bazaddons.com](https://img.shields.io/badge/website-bazaddons.com-e8590c)](https://bazaddons.com)

A fishing companion for World of Warcraft: Forever. Equip a pole to see what you can catch nearby and keep track of your haul.

- **Fish with Space.** Press once to cast and again at the splash to reel in. The pole button also casts.
- **Swap gear.** Save your weapon and off-hand, equip a pole from your bags, then switch back with the same button.
- **Watch your line.** Check your fishing skill, remaining cast time and lure countdown at a glance.
- **Explore the local catch.** Compare possible catches with loot your characters have actually seen in the zone.
- **Track your haul.** See catches per hour, missed casts and each item's share of your session and lifetime totals.
- **Go compact.** Left-click the portrait to hide the lists and side tabs. Right-click it for settings.

## Commands

| Command | Does |
| --- | --- |
| `/bazfish` | Open settings |
| `/bazfish toggle` or `/bazfish open` | Show or close the panel outside combat |
| `/bazfish reset` | Start a fresh session and keep lifetime stats |
| `/bazfish trace` | Toggle a 45-second fishing event log in chat |

## Installation

Download the BazFish ZIP from the [latest release](https://github.com/BazAddons/BazFish/releases/latest). Extract the `BazFish` folder into `_forever_/Interface/AddOns/` and restart the game.

Shared code comes from [BazLib](https://github.com/BazAddons/BazLib), included with BazFish.

<details>
<summary>Fishing guide and settings</summary>

Equip a fishing pole to show the panel outside combat. Drag its background to move it. Press Space to cast, then press Space again at the splash to interact with the bobber. This temporary override replaces Jump while the pole is equipped outside combat. Turn off **Fish with Space** to keep your normal binding. BazFish temporarily enables keyboard interaction during a fishing channel and restores the previous setting when it ends.

Left-click the title portrait to toggle compact mode. It keeps the zone, lure, cast button, skill or cast timer and session stats visible. Expand to return to your selected tab. The top-right pole icon also casts. Right-click the fishing portrait for settings. The lure countdown uses the temporary main-hand enchant timer.

While a fishing channel is active, the skill bar becomes a gold countdown. It shows time left on the cast. Watch the bobber for the bite. The lure timer turns red for the last 30 seconds and displays an expiration warning for 12 seconds. No sound settings are changed.

The fishing tab shows your skill, bonus, lure time and possible local catches. Hover over an icon for details. Gold hints are selected Classic estimates based on [Wowhead's fishing guide](https://www.wowhead.com/classic/guide/best-fishing-pools-farming-locations-classic-wow) and [Legacy WoW](https://legacy-wow.com/fishing-guide-getting-started/). Water, time, pools and Forever changes can affect availability. The guide covers selected zones and learns from your fishing loot in any zone. Blue counts are quantities seen across characters in that zone since installing this version. They survive session resets.

The fish side tab ranks the session haul by quantity and shows each item's share. Click the page number to cycle through longer lists.

The Lifetime haul tab shares totals across characters. Existing journal quantities are imported once. Casts, catches and misses start when this version is installed. Both haul tabs show success as catches divided by catches plus misses. A channel ending without fishing loot counts as missed after 1.5 seconds or when the next cast begins. This includes canceled casts. Changing gear or resetting before a result drops the incomplete observation.

Each nonempty fishing loot window counts as one catch, even if you leave loot behind. Time starts with the first cast or detected catch, pauses when you unequip the pole or disable the panel, and resets on UI reload or logout. The hourly estimate appears after the first catch and at least one second of elapsed time. Early estimates can fluctuate.

Open settings with `/bazfish` or right-click the title portrait.

- **General** controls visibility, position lock, side tab position, opening tab, size, background opacity, artwork and font.
- **Fishing** controls automatic pole equipping, Space, countdown precision, bar direction and visual lure reminders.
- **Catches** controls guide estimates, tooltips, names, sorting, haul percentages and the hourly rate. Choose items per hour to include stack quantities.

The title-bar X closes the panel and releases Space. By default, gear stays equipped and tracking continues while the pole is equipped. Enable **Fishing → Restore weapons when closing BazFish** to re-equip the saved weapon and off-hand when you close with the X or macro after a cast. This works with either manual or automatic pole swaps made through BazFish. Hiding in combat leaves gear alone. Use `/bazfish open` or re-equip the pole to reopen the panel.

## Weapon swap

Put `/bazfish open` in a macro and drag it to an action bar. Enable **Fishing → Equip pole when opening BazFish** to equip the first unlocked pole when you run the macro outside combat. With this setting off (the default), the macro opens a preview without taking over Space. Use the round button beside **Equip pole** to save the equipped weapon and off-hand for this character and equip the first unlocked pole in your bags. Keep one free general bag slot for an off-hand. Click the same button, now showing your weapon, to restore your gear and close the panel. The separate cast button stays available while fishing. Press the macro again to close the panel. With both gear options enabled, the same macro equips your pole on open and restores your weapons on close.

</details>

## Development

Run `python tests/run.py` with lupa installed. Update bundled libraries from the sibling BazLib directory with `python sync.py BazFish`.

Licensed under the [MIT License](LICENSE).
