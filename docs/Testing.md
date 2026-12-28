# Alpha verification

Source review targeted [Forever UI snapshot 2b3f093](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns), build 1.60.1.71619. The Camelot class talent frame reads currencyInfos[1].spent for groups matched by traitNodeGroupID. Skill IDs come from [TraitNodeGroupDisplayInfo](https://wago.tools/db2/TraitNodeGroupDisplayInfo?build=1.60.1.71619) and [SkillLine](https://wago.tools/db2/SkillLine?build=1.60.1.71619). The [weapon skill reference](https://github.com/RayanBayat/wow-coach/blob/main/src/wow_coach/class_weapons.py) describes class eligibility in Forever.

The Lua 5.1 test suite uses synthetic items and simulated frames. It covers the 27 trees, 28 manual profiles, role switching, score deltas, unique rings, partial equipment, two hands, missing data, prices, stale frames and tooltips. The tests do not run World of Warcraft.

## In-game checklist

1. Start with a clean UI, enable Lua errors, then enable only Lootweiler. Check login, /reload, logout and return. Open the menu on mouse and controller. Check ESC and the minimap button.
2. Switch talent groups, change talents, farm another profile, return to Auto. Verify the same clean profile name for automatic and manual selection in English and Italian.
3. Open and turn in quests with mixed rewards, stacks and fixed rewards. Confirm the green winner, brown downgrade mascot and money bag with SELL or VENDI. Verify the total price for stacked items, ties and the return to a plain icon after a quest changes. Check that unequippable rewards only qualify for the sale price. Repeat with a cold item cache.
4. Open individual and combined bags, sort items, equip a ring and compare two-handed gear. Test unique items, shields, set items, trinkets and procs.
5. Test simultaneous rolls and combat entry/exit. Confirm no click interception, stuck icons, duplicate lines, blocked actions or taint. Repeat with bag and tooltip addons.
6. Disable the addon for rollback. To reset its saved selections, back up and remove only the character's Lootweiler.lua saved variables while the game is closed.
