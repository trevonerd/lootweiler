# Lootweiler

<img src="docs/Lootweiler.png" width="116" alt="Lootweiler">

A lightweight gear comparison addon for **World of Warcraft Forever 1.60.1**. This alpha targets Blizzard's default bags, quest rewards, group rolls and item tooltips.

## Installation

Download **Lootweiler-0.1.0-alpha.3.zip** from [GitHub Releases](https://github.com/trevonerd/lootweiler/releases) or [CurseForge](https://www.curseforge.com/wow/addons/lootweiler). Extract the addon ZIP into the Forever installation's Interface/AddOns directory. Check for `Interface/AddOns/Lootweiler/Lootweiler.toc` and restart the game. GitHub's automatic source archives include development files and have an extra directory.

## Pick the gear you want

Click the dog on the minimap or type **/lwo** or **/lootweiler**. Drag the dog to reposition it.

**Auto** follows the active talent group. It looks for a leading tree with at least three points and a lead of two. At low levels, on a close split or in the shared Feral tree, choose your role manually. The menu always offers all profiles for your class. A player healing a dungeon can select Shadow to collect damage gear without changing talents.

A manual profile stays selected for that character and talent group until you pick Auto. The tooltip always shows just the spec name. English and Italian messages are included. Profile names use the English tree names.

## Read the result

| Mark | Meaning |
| --- | --- |
| Double green chevron | Largest positive change among comparable quest choices, including ties |
| Green chevron | Upgrade over the current equipment for the selected profile |
| Money bag and SELL or VENDI | Highest vendor payout including stack size, when no reward is an upgrade |
| Smiling poop | A lower score for your selected spec |
| Nothing | Tied, unusable, still loading or no reliable score |

Short positive scores fit on the item icon. Hover for the full signed point change. The sale badge takes priority over gear marks on the most valuable quest choice when nothing is an upgrade. Hover for the total stack price. Equally valuable choices share the badge. Hold Shift while opening a tooltip for the two scores. Lootweiler leaves every click to you. It does not roll, claim rewards, sell items or change equipment.

## Scoring and limits

Each profile weights permanent stats. Missing values can come from the item's English or Italian tooltip. Non-tank profiles give 1 point per 50 armor so ordinary leveling gear can be compared. The score is a relative estimate for one profile, not a percent gain. Lootweiler checks both ring or trinket slots, accounts for unique restrictions when reported and compares a two-handed weapon against both equipped hands. It does not assume you have a spare off-hand. If information is incomplete, a quest's best or vendor mark can be suppressed.

Initial weights are heuristics. Verify enchants, caps, level breakpoints, weapon proficiency, set bonuses, unique groups and special effects yourself. Set pieces and items with triggered abilities are scored on readable static stats alone. Lootweiler ignores temporary abilities and set bonuses. An unresolved comparison stays blank, including missing weapon DPS when the spec needs it. Third-party bag and loot replacements may show only the tooltip. Custom frames, combat lockdown, gamepad navigation and item data need live testing. The UI examples below are illustrations.

![Bag upgrades](docs/Bags.png)

![Quest choices](docs/Quest.png)

![Group roll](docs/Loot.png)

## Development

Run `lua5.1 tests/run.lua` from the repository root, or install Lupa and run `python tests/run.py`. Run `python build.py` to build an allowlisted ZIP. See [test notes](docs/Testing.md) for client checks and references.

Report the build, class, talent group, selected profile, language and the two item links in [Issues](https://github.com/trevonerd/lootweiler/issues).

Copyright 2026 Marco Trevisani / Trevisoft. All rights reserved.
