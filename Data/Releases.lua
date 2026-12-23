local _, FG = ...

-- Made by tools/releases.py from CHANGELOG.md. Every version, newest
-- first, with the day it came out and its changelog lines.

-- stylua: ignore start
FG.RELEASES = {
    { "0.24.10", 1798054054, {
        "Forever build 1.60.1.71619 added 96 items.",
    } },
    { "0.24.9", 1798045628, {
        "Forever build 1.60.1.71619 changed 4 items and took out 96 items.",
    } },
    { "0.24.8", 1797943847, {
        "Forever build 1.60.1.71542 changed 1 item.",
    } },
    { "0.24.7", 1797858948, {
        "Forever build 1.60.1.71542 added 1 item and changed 1 item.",
    } },
    { "0.24.6", 1797764188, {
        "Forever build 1.60.1.71542 added 1 item and changed 1 item.",
    } },
    { "0.24.5", 1797680691, {
        "Forever build 1.60.1.71542 changed 1 item.",
    } },
    { "0.24.4", 1797600351, {
        "Forever build 1.60.1.71542 added 13 items and changed 407 items.",
    } },
    { "0.24.3", 1797508083, {
        "Forever build 1.60.1.71427 added 10 items and changed 9 items.",
    } },
    { "0.24.2", 1797439545, {
        "Forever build 1.60.1.71427 added 101 items.",
    } },
    { "0.24.1", 1797392196, {
        "Forever build 1.60.1.71427 added 32 items and changed 288 items.",
    } },
    { "0.24.0", 1797298858, {
        "A new News tab lists every version of the addon with its day and its changelog. Pick a version to see the items it changed, the ones you have on top.",
        "Your items at the top of News shows what changed since you last looked on items you wear or keep in your bags or bank.",
        "After an update that changed items you have, the window opens on News by itself when you log in. Got it marks it all seen. The settings can turn this off.",
        "A change on the Changes tab says on hover which version of the addon brought it.",
        "Recipes has a Legendary chip now, for the six legendary recipes.",
    } },
    { "0.23.1", 1797293736, {
        "Forever build 1.60.1.71427 added 9 items, changed 4 items and took out 97 items.",
    } },
    { "0.23.0", 1797239404, {
        "Forever T1 has 102 more items, 382 in all. The new ones are loose pieces, no new sets. One of them is the legendary staff Taldramir, the Whispering Wood.",
        "The Rows slider in the Upgrade finder now works on every slot. Before, a slot with its best piece on always showed 5 rows. All rows also lists the pieces that aren't upgrades, below the ones that are.",
        "Caster weapons show their spell power or healing without a scan. Celestial Stave has its +46 spell power now, for one. A few seals, runes and other pieces got their resistances, spell penetration or spell damage the same way.",
        "A scan no longer marks those items New from server. An item that was hidden and came back loses the mark once the list has it.",
        "Scan server and Tooltips at the bottom of the list say what they do when you point at them.",
    } },
    { "0.22.0", 1796867577, {
        "The new Forever raids are in the list: 280 epics the server already has but the game files don't, all 18 class sets among them. Treat it as a first take, since the drops and the exact list can still change.",
        "A new Raid tiers filter on the list and in the Upgrade finder has two chips. Forever T1 shows only that gear and Everything else hides it.",
        "The tier pieces know their set and class, so the Set chip, the class picker and Made for this class only work on them. Their Seen day is when the server first had them.",
        "Tooltips shows two rows a page, not three, and the tooltips grow up to twice their size to fill the screen height. The small print reads much better in a screenshot.",
    } },
    { "0.21.6", 1797192286, {
        "Forever build 1.60.1.71346 changed 1 item.",
    } },
    { "0.21.5", 1797109706, {
        "Forever build 1.60.1.71346 added 98 items.",
    } },
    { "0.21.4", 1797026988, {
        "Forever build 1.60.1.71346 added 5 items.",
    } },
    { "0.21.3", 1796940470, {
        "Forever build 1.60.1.71346 added 386 items and changed 10 items.",
    } },
    { "0.21.2", 1796847800, {
        "Forever build 1.60.1.71346 changed 5 items and took out 96 items.",
    } },
    { "0.21.1", 1796664669, {
        "Forever build 1.60.1.71309 added 96 items.",
    } },
    { "0.21.0", 1796565321, {
        "Fill best in slot keeps going until no slot has an upgrade left. Before, it stopped after two rounds, so with a cap like Def 440 the list still showed green gains under the planned piece in most slots.",
        "The enchant list drops the ten leg enchants from the [PH] Arcane Amalgamation items. Those items aren't in the game.",
    } },
    { "0.20.2", 1796487260, {
        "Forever build 1.60.1.71309 changed 306 items and took out 96 items.",
    } },
    { "0.20.1", 1796052266, {
        "The addon's files are in Core, Data and UI folders now. Nothing changes in game.",
    } },
    { "0.20.0", 1795995895, {
        "A Changes tab next to Upgrade finder lists what each Forever build and each hotfix did to the list, newest first. Build 1.60.1.71091 shows Grovekeeper Gauntlets going from 21 to 15 Strength and 14 to 18 Stamina, for one. Each row names the build that was live and whether a hotfix, a new build or your own Scan server found it.",
        "Upgrades for my set under Only keeps the changes that beat your gear in the set the Upgrade finder shows, and the Gain column says by how much. On my wishlist and What I wear work the same way for your stars and the gear you have on.",
        "The tab shows how many changes came in since you last clicked Mark all seen, so a new build turns up as a number on it.",
        "The history starts at build 1.60.1.71037. Hotfixes from before that show their day but not the values they replaced.",
        "The 96 Molten Core pieces build 1.60.1.71139 added, like Arcanist Crown and Bonereaver's Edge, had only Chinese names, so their names showed as boxes. They have their English names now.",
    } },
    { "0.19.0", 1795817466, {
        "The Upgrade finder can weigh weapon speed, the way Pawn does. Weapon Speed counts every weapon, and Melee Speed and Ranged Speed count only their own kind. A speed row's second box is the speed baseline, so speed counts from that number. With a baseline of 2 and a weight of -10, a 1.5 dagger gets 5 points and a 3.8 two-hander loses 18. Give speed a negative weight to like fast weapons and a positive one to like slow ones.",
        "From Pawn and pasted Pawn strings read Speed, MeleeSpeed, RangedSpeed and SpeedBaseline. Pawn's hand-specific speed weights like TwoHandSpeed aren't read yet, same as its hand-specific DPS.",
        "Quest green weapons show their speed now. Before, the Speed column said 0 for them.",
    } },
    { "0.18.2", 1795716813, {
        "Forever build 1.60.1.71139 added 96 items and changed 6 items.",
    } },
    { "0.18.1", 1795639914, {
        "Expertise is a stat now, Forever's reduced chance to be dodged or parried. It shows on 33 items, like Band of the Better Half and Edgemaster's Handguards, and it has its own chip in the Stats filter. The Upgrade finder can weigh it too, and From Pawn reads Pawn's Expertise weight.",
        "Fire, Frost, Arcane, Shadow, Nature and Holy spell damage show on gear now, on about 250 items like Icicle Rod, Inferno Robe and Orb of Soran'ruk. Before, the list left them out. Each school has a chip in the Stats filter and a weight in the Upgrade finder, and From Pawn reads them. A school weight counts only that school, the way Pawn does it.",
        "Spell penetration shows as Spell Pen with its number and can take a weight too.",
        "The Server log in the tooltip shows only what changed, like \"Sta 14 to 18, Str 21 to 15\" or \"+0.9% Expertise new\", with the date on its own line. Before, it showed the whole old and new stat lines. Older log entries show the short form too.",
        "When the server says it doesn't have an item, the row turns red and Only items in the game hides it. You don't have to run Scan server first. Before, the row stayed on \"Retrieving item information\" until the next scan.",
        "After Scan server, the line at the bottom says how many items differ from the list, like \"60 differ from the list\". It used to say \"60 new from server\", which read like 60 new changes. Those items differ from the list every time a new list comes out, until the list catches up with the server.",
        "A new set in the Upgrade finder starts with the best armor your class wears ticked under Armor, like Plate for a warrior or paladin and Leather for a rogue. Below level 40 it's one kind lower, Mail for a warrior and Leather for a hunter. Clear filters goes back to it too. Sets you have now keep their Armor chips.",
        "When the filter counts change after the window opens, like once drops or your reputations come in, a chip group that wraps to another line now moves the filters under it down. Before, the Reputation chips could run over the Armor chips.",
        "A Raids chip group in the Upgrade finder's filters, with Molten Core, Onyxia, Zul'Gurub, Blackwing Lair, AQ20, AQ40, Naxxramas and World bosses. Forever has no raids open yet, so they all start off and raid gear stays out of the upgrades until you tick its raid. That goes for sets you have now too. With AtlasLoot Forever it knows every raid drop. Without it, only the tier set pieces from T1 up. With Questie, rewards from raid quests count too, like Master Dragonslayer's Ring from the head of Onyxia.",
        "Stat weights in the Upgrade finder have a column of their own, next to the filters, so you don't scroll past the slots to find them. The totals, plan stats and Where to farm go with them. The columns have titles now, Filters, Stat weights and Slots, and the window is wider to fit.",
        "The filter column and the stat weights column in the Upgrade finder have the same scroll bar as the item list, so it's easier to see there's more below. The filter column in the Gear list has one too.",
    } },
    { "0.18.0", 1795601278, {
        "With Questie on, green quest rewards come into the Gear list and the Upgrade finder. They're the greens from quests of level 45 and up, and they show the quest mark in the Source column. The game sends their stats when the window opens, so they turn up a few seconds after it. Without Questie they aren't in the list.",
        "Both pages have an Uncommon chip under Quality now. Existing sets in the Upgrade finder get it ticked once, so the greens show right away.",
        "Scan server leaves the quest greens out, as their stats come from the server already.",
        "A ? button in the title bar opens a short list of the addons the window can use, AtlasLoot Forever, Questie and Pawn. Each one says what it adds and if you have it. The ? gets a gold dot while one of them is missing.",
    } },
    { "0.17.1", 1795555881, {
        "The item list is from Forever build 1.60.1.71091, the same as 0.13.1. Versions 0.14.0 to 0.17.0 went out with the older list from 1.60.1.71037.",
    } },
    { "0.17.0", 1795555621, {
        "A Presets picker under the paste box in Stat weights. Save as preset keeps the set's weights and caps under a name, and every character on the account can load it. Saving under a name you already have replaces that preset.",
        "With Pawn on, From Pawn in the same menu lists every Pawn scale, Pawn's own Forever scales included. Picking one takes its weights, the same as pasting its Pawn string.",
        "The title bar shows the game's build and the addon's version next to the Forever build the list comes from, like \"Game 1.60.1.71037, ForeverGearDB 0.17.0 on 1.60.1.71037\".",
        "In a narrow Upgrade finder, the hint under the list no longer runs over the Rows slider. It cuts off at the end instead.",
    } },
    { "0.16.0", 1795545319, {
        "A Rows slider under the Upgrade finder's list cuts a long list down to its best rows by gain. Slide it to the far right to see every row again.",
        "Item tooltips say when an item is in the top 3 of a slot for one of your sets, like \"Top 3 in Dungeon Bis (Trinket 1)\". A set's top 3 updates each time the Upgrade finder shows it.",
    } },
    { "0.15.0", 1795536505, {
        "The Upgrade finder takes weapon damage per second as a stat weight. Weapon DPS counts every weapon, Melee DPS only melee weapons and Ranged DPS only bows, guns, crossbows, thrown weapons and wands, the same as Pawn's Dps, MeleeDps and RangedDps.",
        "Armor is a stat weight too and counts all of an item's armor, so a ring or a cloak with extra armor gets its share. Pawn strings with Armor fill it in.",
        "New Weapon and Off hand chips at the bottom of the finder's filters. They start with every type your class can use. Axes, maces and swords have a 1h and a 2h chip each, so a Retribution paladin can untick the 1h ones and see only two-handers. Untick Shield to keep shields out of the off hand.",
        "The Set menu lists the sets of your other characters too, each under its name and class. Open one on any character to see the upgrades for that character's class, compared with the gear they wore at their last logout. A character shows up there once they log in with this version.",
        "Tier 0.5 pieces get the quest mark in the Source column, and the hover says they come from the Tier 0.5 questline. Quests and Hide unknown source count them too.",
        "Fill best in slot starts over from the gear you wear each time, so it follows your filters after you change them. Before, a second fill kept the pieces of the first.",
        "The Upgrade finder no longer errors in combat. The game hides your character sheet from addons in combat, so the totals count your gear alone until combat ends.",
    } },
    { "0.14.0", 1795528420, {
        "The Upgrade finder plans your gear now. Right click an upgrade and pick Put in plan, and the finder compares the other upgrades with your plan. Plan from worn gear starts a plan from what you wear, and Drop plan goes back to your worn gear. A set with gear kept by Save worn gear has that gear as its plan.",
        "Fill best in slot puts the best piece the filters allow in each slot of the plan, then the best enchant on each piece. With a shield or another item in the off hand, it keeps it and puts no two-hander in.",
        "Pick an enchant for the piece in the selected slot, right of its name over the list. The enchant counts in the totals and against caps. The menu lists the enchants by name, and only the ones you can get in Forever and use on your class. Hover an enchant in the menu to see the scroll or formula that puts it on. Necklaces and held off hand items have their enchants too.",
        "Each ring and trinket has its own slot now, Finger 1 and 2 and Trinket 1 and 2, so you can plan both.",
        "Hover a slot or the piece over the list to see its tooltip, with its enchant, for the gear you wear and the gear you plan.",
        "Set bonuses count now. A fifth Judgement piece gains the +47 Dmg=Heal the set gives at five pieces, and a swap that breaks a bonus loses it.",
        "Each stat weight has a cap box. Past the cap the stat counts for nothing, so with a cap of 9 on Hit, hit gear stops showing as an upgrade once your plan has 9% hit.",
        "Totals under the stat weights show each weighted stat from your character sheet, with the talents and buffs you have on now. With a plan, they also show the plan's number.",
        "Plan stats under the totals add up every stat of your plan, or of the gear you wear, with enchants and set bonuses.",
        "The piece over the list is a full row now, with its source, slot, speed, required level and item level, and the enchant picker sits on a line under it.",
        "Gear with a use or a chance on hit gets a Use or Proc tag. Right click it and pick Give it a value to put a number on the effect, and the Gain column adds it.",
        "New Only items in the game chip in the Upgrade finder, on by default. It hides items that aren't in the game yet, the ones the server sent nothing for.",
        "New PvP filter in the list and the Upgrade finder. Tick PvP to see only PvP gear, or No PvP to hide it. Up to my rank hides the pieces your rank is too low for. It reads the rank from the item itself, so it works in every game language. With AtlasLoot Forever, the gear on its PvP pages counts too, like Forever's Premier honor gear.",
        "Kelm Hargunth at Mor'shan Base Camp sells the Warsong Gulch gear, and Gor'mak in the Barrens sells 64 Blacksmithing plans for Merchant's Favor. Gold prices are the full price, before reputation and Bartering take their share off.",
        "PvP gear gets a crossed swords icon in the Source column. Hover it for the rank it needs when the item says one, and the vendor that sells it once that vendor is known.",
        "New Reputation filter in the list and the Upgrade finder. Tick Rep I lack to see the gear a reputation still keeps from you, or No rep needed and Rep I have to see only what you can get now. It asks the game for your standing.",
        "Where to farm under Plan stats counts the plan's pieces you don't wear yet by the dungeon that drops them, most first. Hover a dungeon to see each piece and its boss. The dungeons come from AtlasLoot Forever. Without it, the pieces go by their source, like Crafted or Quests.",
        "An item's tooltip says In your set: Dungeon bis when one of your sets plans it, in your bags, on links and everywhere else the game shows it.",
        "Each slot in the Upgrade finder shows where its piece comes from, the same skull, coin or profession icon as the Source column. Hover it for the boss, vendor or recipe.",
        "A slot with fewer than 5 upgrades fills its list up to 5 with the next best pieces, so you see the alternatives even once you have the best one. Their Gain shows how much worse they are, in red.",
        "New Hide names with box in the Upgrade finder's filters. Type premier and the Premier honor gear stays out of the upgrades. More words can go in, split by spaces or commas.",
        "Share in the Set menu puts the set in the paste box as a line of text to copy. Paste a line like that into the box and the set gets added, with its weights, caps, plan and values.",
    } },
    { "0.13.1", 1795536663, {
        "Forever build 1.60.1.71091 changed 12 items and took out 96 items.",
    } },
    { "0.13.0", 1795463413, {
        "Vendors are a source now. Gear and recipes a vendor sells show their price in the Source column, the currency's own icon with the amount next to it, like 75 Tarnished Undermine Real. Hover it for the vendor and the place, like \"Sold by Pix Xizzix, Booty Bay\". Tick Vendors under Source on either page to see only those. Search \"vendor\" or \"undermine\" to find them.",
        "The first vendor in is Pix Xizzix in Booty Bay, with the 40 rings, cloaks, trinkets, relics, class belts and flask recipes she sells for Tarnished Undermine Real.",
    } },
    { "0.12.0", 1795451804, {
        "New Upgrade finder page. Switch to it with the tabs next to the title, and Item database takes you back. Add a weight for each stat you care about under Stat weights, or paste a Pawn string. Then click a slot to see the gear your class can use there that beats what you wear, best first. The Gain column says by how much.",
        "Each slot shows how many upgrades it has, so you see where to look first. The row at the top of the list shows what you wear now. Each upgrade's stats show the difference from it, green for more and red for less.",
        "Rings and trinkets count against the weaker of your two, and a two-hander against your main hand and off hand together. Paladins, shamans and druids get a Relic slot in place of Ranged.",
        "The Upgrade finder has its own filters on the left. Tick Plate under Armor to see only plate, or tick Hide unknown source to see only the gear you know where to get.",
        "Dmg+Heal is now Dmg=Heal, since it's spell power that counts the same for both. Under Has every stat, the Healing chip is now Heal>Dmg for healer gear, and the Spell Dmg chip is gone.",
        "Sets keep weights apart, so Holy and Prot can each have their own. Pick one in the Set menu. The same menu makes, copies, renames and deletes sets. Each set keeps its own filters too.",
        "Save worn gear keeps the gear you have on with the set. The Upgrade finder then compares with that gear, even when you wear something else. Forget saved gear goes back to what you wear now.",
    } },
    { "0.11.1", 1795440860, {
        "A craft no recipe teaches, like Feathered Breastplate, now says \"Learned from a trainer.\" when you hover its profession icon. Before it showed only the profession.",
    } },
    { "0.11.0", 1795439272, {
        "New Source column before Slot, and you can sort by it. A crafted item shows its profession's icon there, in place of the 0.10.0 hammer. With AtlasLoot Forever installed, a skull means a boss drops it. Hover the skull to see the boss and the instance, like Ragnaros in Molten Core. Click it to open that boss in AtlasLoot Forever. With Questie on, a quest mark means a quest gives the item, and its hover names the quest.",
        "The item's tooltip names the boss or the quest too, and the search finds them by \"drop\", \"quest\" or the boss and quest names. Without AtlasLoot Forever and Questie, the gear tooltip says to install them for drop and quest info.",
        "Gear has a Source filter now. Tick Crafted, Drops or Quests to see only the gear a profession makes, a boss drops or a quest gives.",
        "New Binds filter in Gear. Tick BoE to see only the gear you can buy and sell, or BoP for what binds when you pick it up. The search finds them by \"boe\" and \"bop\" too.",
        "Gear has an Item level range too. Required level, Item level and Weapon speed now sit together, with Usable at my level under them.",
    } },
    { "0.10.0", 1795382809, {
        "Crafted items have a hammer after their name. Hover it to see the recipe that teaches the craft, with the profession and skill it needs, like Blacksmithing (300). The item's tooltip says it too. Search \"crafted\" for every crafted item, or \"crafted tailoring\" for what tailors make. A craft you learn from a trainer shows only the profession, since the game files don't have its skill.",
    } },
    { "0.9.0", 1795377716, {
        "New wishlist. Each row has a star left of its icon. Click it to put the item on your wishlist and the star fills in gold. Click it again to take it off. Each character has its own wishlist. Tick On my wishlist to see only your starred items, and the chip counts them. When a starred item gets into your bags or bank, its star turns green and the chat tells you. The tooltip shows which of your other characters starred it too.",
        "The Forever build now shows in the title bar, so the item count at the bottom no longer runs into the click hint.",
    } },
    { "0.8.2", 1795292579, {
        "Forever build 1.60.1.71037 added 1 item and changed 141 items.",
    } },
    { "0.8.1", 1795292531, {
        "Scan server no longer marks almost every consumable New from server. It read most of them before the game had loaded their effect, took \"1,350\" for two numbers and counted a drink's 151 against 151.2 as a change. Your last scan counts right after the update, and the next one reads the effects it missed.",
        "Potions that heal a random amount show the whole range, like 1050 to 1750 for Major Healing Potion. 0.8.0 showed the middle and marked 25 of them Changed, but Forever didn't change them. Major Healing Potion heals the same as in Era.",
        "Food shows the health it gives in game, like 530 for Bottled Spirits, not 552.",
        "A duration like 1.5 min no longer shows as 1 min.",
    } },
    { "0.8.0", 1795272287, {
        "New Consumables section next to Gear and Recipes. It lists 814 flasks, elixirs, potions, scrolls, food and drink, item enhancements and bandages, each with its effect. New, Changed and Old work like they do for gear, so you can see that Forever made Major Healing Potion heal 1400 instead of 1050. Hover one for its Era effect. Scan server reads the effect each consumable has on the server and marks the ones that differ New from server. Tick a kind like Flask to see only those.",
        "The search box has an x at its end that empties it.",
        "New Usable at my level chip under Required level, in Gear and Consumables. It hides what your character can't use yet.",
        "New Stealth filter under Has every stat. It finds gear that raises your stealth level, like Darkmantle Boots, Whisperwalk Boots and Stealthblade. Those items show a Stealth pill too.",
        "New Thorns filter next to it, for gear that hurts whoever hits you, like Naglering, Drillborer Disk and Razorsteel Shoulders.",
        "The scan count at the bottom no longer runs into the item count. The bar is shorter and the count reads like 5842/6044.",
    } },
    { "0.7.1", 1795207607, {
        "The Tooltips button and the Hyjal chip are back. 0.6.1 was made from older code and left them out. This version has both, plus the 210 new and 650 changed items from 0.6.1.",
    } },
    { "0.7.0", 1795100964, {
        "New Tooltips button at the bottom of the window. It opens the game tooltip of every item in the list side by side on a black screen, sorted head to feet, so one screenshot shows a whole set. They leave out the sell price and the line about an appearance you haven't collected. Each set gets its own row, so Justice Armor, Justice Battlegear and Justice Battleplate sit one under the other. Three sets stack in a column and up to five columns sit side by side. The tooltips shrink so three rows fit the screen height. Next shows the rest when a list doesn't fit. Escape or a click closes it and brings the window back.",
        "New Hyjal chip under Set for the 18 crafted sets from the Hyjal patterns, like Demonheart Raiment and the three Justice sets. The search finds them by \"hyjal\" too.",
        "The 72 Hyjal set pieces have their English names now. Before, they showed a Russian name until a scan read them.",
    } },
    { "0.6.1", 1795107579, {
        "Forever build 1.60.1.70959 added 210 items and changed 650 items.",
    } },
    { "0.6.0", 1795052534, {
        "New Armor filter under Has every stat. It finds gear with extra armor, like a ring with armor or a chest with more armor than its type gives. Run Scan server once to also catch rings, necks, trinkets and weapons that only the server gives armor.",
    } },
    { "0.5.0", 1794755898, {
        "The list now takes in Forever's hotfixes, the item data the server sends on top of the game files. Items that exist only on the server, like Gills Gills, are in the list now, and hotfixed items like Darkspear Signet show their new stats. The Seen column shows the day and time of the last hotfix, so sort it to see what Forever changed lately. A few items have no English name yet, so they show another language's name until the window reads them from the server. The server sends some stats, like the spell power on many caster weapons, only in game, and the window reads those in too.",
        "About 2000 items aren't in the game files, so their rows showed Classic Era stats. With the window open, the addon now asks the server for them, about ten a second, and swaps in Forever's real stats. Rows on screen go first.",
        "Filters, search and the Changed mark use the real stats once an item is read. The addon remembers them, so each item loads only once per game patch.",
        "Gear with other stats than in Era is now marked Changed, not Old. That's 130 more items, like Archlight Talisman, which swapped Spirit for spell power. Hover one to see its Era stats.",
        "New Scan server button at the bottom of the window. It reads every item in the list you have open from the server, gear or recipes, and a bar shows how far it got. For recipes it checks the skill and reputation they need. Items where the server doesn't match the list get the New from server mark and their own Status filter, with the old list values after \"was\". Your copy keeps what it read, with the time it first saw those values. The new Seen column shows that time, and you can sort by it to see the latest server changes first.",
        "The addon keeps a server log from scan to scan. When an item's values change, when a hidden item answers or when an item stops answering, the log notes the day and what changed, like \"+9 Mp5 to +4 Mp5\". The tooltip shows an item's last five entries, and the chat line at the end of a scan counts them.",
        "Items the server sends nothing for during a scan are marked Hidden in red, and they stay out of the list until you tick Hidden under Status. They're most likely not in the game yet. If one answers in a later scan or after a game patch, it gets the New from server mark even when its stats match the list, and the Seen column shows when it came back.",
        "Recipes have a new Specialization filter, like Armorsmith, Master Swordsmith or Tribal Leatherworking. Rows show the specialization a recipe or item needs, and the search finds it.",
        "Resistances and health every 5 seconds now show their numbers, like +44 FrostRes. Before they showed only the name.",
        "Legendaries like Sulfuras, Thunderfury and Atiesh show their stat numbers too.",
        "Stats that land on a half now round up like the game does, so Theramore Gauntlets show +23 Str, not +22.",
        "Era resistances count when the list compares an item with Era. A few items like Dragonscale Breastplate are now Changed, and Sulfuras, Thunderfury and Atiesh are Old again.",
        "On clients in other languages, an item read from the server shows its name in your language, and that name doesn't count as a change.",
        "The spell stats have clearer names. SP is now Dmg+Heal, since it counts for both, and SpellDmg is now Spell Dmg.",
        "Shift click on an item with the chat box closed now prints the link in your chat window. Before, it opened the chat box, and after that a shift click on a map pin gave an error that named this addon.",
    } },
    { "0.4.2", 1795011512, {
        "Forever build 1.60.1.70959 changed 29 items.",
    } },
    { "0.4.1", 1794575674, {
        "Forever build 1.60.1.70938 changed 3 items.",
    } },
    { "0.4.0", 1794494642, {
        "New Recipes list. Pick Gear or Recipes at the top of the filters to see 1900 plans, patterns, formulas and other recipes for every profession, of any quality.",
        "In Recipes you can tick the professions you want and set a required skill range. The columns show the profession and the skill each recipe needs.",
        "Recipes are marked new, changed or old against Classic Era too. Forever made many recipes easier to learn, and some now need a reputation. The row shows what it was in Era.",
    } },
    { "0.3.1", 1794492902, {
        "Item tooltips open under the mouse pointer, not far right of the row. Near the bottom of the screen they open above it.",
    } },
    { "0.3.0", 1794444843, {
        "New Set filter. Tick T0 to T3 to see only those tiers, or Any set for every item that belongs to a set.",
        "\"Made for this class only\" keeps the gear Blizzard locked to the class you picked, like tier pieces and class quest rewards.",
        "The Type picker has Melee weapon and Ranged weapon for all weapons of that kind.",
        "The filter column scrolls with the mouse wheel when it runs past the bottom.",
        "Block value shows as a stat with its number, and the new BlockVal chip finds every item with it.",
        "The Era line in the tooltip now lists equip bonuses too, like defense, block and spell power. Items with only equip bonuses said \"no stats\" before.",
        "Typing in the search box is faster, and the addon does less at login.",
        "Put a minus in front of a search word to hide what it matches. \"-premier\" hides every Premier item.",
    } },
    { "0.2.0", 1794423171, {
        "Weapons show their speed in a new Speed column. You can sort by it, and a speed range on the left shows only the weapons in that range.",
        "The column headers now sit right over their columns. A click anywhere over a column sorts it, and an arrow shows the sorted column and its direction.",
    } },
    { "0.1.0", 1794403398, {
        "First version. A searchable list of 4956 rare, epic and legendary items in WoW Forever, marked new, changed or old against Classic Era, with filters, set and tier search, tooltips, Era stats and chat links.",
        "The window shows which Forever build the list comes from.",
        "Items show the reputation, honor rank or profession they need, and you can search for it.",
    } },
}
-- stylua: ignore end
