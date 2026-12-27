# Lootweiler

<img src="docs/Lootweiler.png" width="116" alt="Lootweiler">

A lightweight gear comparison addon for **World of Warcraft Forever 1.60.1**. The first alpha targets Blizzard's default bags, quest rewards, group rolls and item tooltips.

## Installation

Download **Lootweiler-0.1.0-alpha.1.zip** from [GitHub Releases](https://github.com/trevonerd/lootweiler/releases) or [CurseForge](https://www.curseforge.com/wow/addons/lootweiler). Extract the addon ZIP into the Forever installation's Interface/AddOns directory. Check for `Interface/AddOns/Lootweiler/Lootweiler.toc` and restart the game. GitHub's automatic source archives include development files and have an extra directory.

## Pick the gear you want

Click the dog on the minimap or type **/lwo** or **/lootweiler**. Drag the dog to reposition it.

**Auto** follows the active talent group. It looks for a leading tree with at least three points and a lead of two. At low levels, on a close split or in the shared Feral tree, choose your role manually. The menu always offers all profiles for your class. A player healing a dungeon can select Shadow to collect damage gear without changing talents.

A manual profile stays selected for that character and talent group until you pick Auto. An asterisk next to the profile in a tooltip identifies a manual choice. English and Italian messages are included. Profile names use the English tree names.

## Read the result

| Mark | Meaning |
| --- | --- |
| Double green chevron | Largest positive change among comparable quest choices, including ties |
| Green chevron | Upgrade over the current equipment for the selected profile |
| Gold coin | Highest vendor payout including stack size, when no reward is an upgrade |
| Question mark | Check an effect, requirement, set or incomplete comparison |

Hover over an item to see its estimated point change. Hold Shift while opening a tooltip for the two scores. Lootweiler leaves every click to you. It does not roll, claim rewards, sell items or change equipment.

## Scoring and limits

Each profile weights the stats returned by the client. The score is a relative estimate for one profile, not a percent gain. Lootweiler checks both ring or trinket slots, accounts for unique restrictions when reported and compares a two-handed weapon against both equipped hands. It does not assume you have a spare off-hand. If information is incomplete, a quest's best or vendor mark can be suppressed.

Initial weights are heuristics. Verify enchants, caps, level breakpoints, weapon proficiency, set bonuses, unique groups and special effects yourself. Unknown or localized effects can escape detection. Some weapons without readable DPS and set pieces deliberately show a question mark. Third-party bag and loot replacements may show only the tooltip. Custom frames, combat lockdown, gamepad navigation and item data need live testing. The UI examples below are illustrations.

![Quest choices](docs/Quest.png)

![Group roll](docs/Loot.png)

![Bag upgrades](docs/Bags.png)

## Development

Run `lua5.1 tests/run.lua` from the repository root, or install Lupa and run `python tests/run.py`. Run `python build.py` to build an allowlisted ZIP. See [test notes](docs/Testing.md) for client checks and references.

Report the build, class, talent group, selected profile, language and the two item links in [Issues](https://github.com/trevonerd/lootweiler/issues).

Copyright 2026 Marco Trevisani / Trevisoft. All rights reserved.
