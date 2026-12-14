local _, FG = ...

local C = FG.Skin.color
local ITEMS = FG.ITEMS
local modeOf = FG.ModeOf

-- the row data both pages share
local D = {}
FG.D = D

D.QUALITY = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
-- the name and badge of a row the server sent nothing for
D.RED = { 1, 0.36, 0.32 }
-- the New badge, and the wishlist star once the item turned up
D.GREEN = { 0.498, 0.824, 0.478 }
D.STATUS = {
    { "New", D.GREEN, C.dark },
    { "Changed", C.gold, C.dark },
    { "Old", C.chip, C.muted },
    { "New from server", { 0.353, 0.663, 1 }, C.dark },
    { "Hidden", D.RED, C.dark },
    { "Found by probe", { 0.765, 0.525, 1 }, C.dark },
}
D.STATS = {
    "Sta",
    "Str",
    "Agi",
    "Int",
    "Spi",
    "SP",
    "Healing",
    "SpellDmg",
    "FireDmg",
    "FrostDmg",
    "ArcaneDmg",
    "ShadowDmg",
    "NatureDmg",
    "HolyDmg",
    "Pen",
    "Armor",
    "Def",
    "Dodge",
    "Parry",
    "Block",
    "BlockVal",
    "Hit",
    "Expertise",
    "Crit",
    "AP",
    "Mp5",
    "Stealth",
    "Thorns",
}
local LONG = {
    Sta = "stamina",
    Str = "strength",
    Agi = "agility",
    Int = "intellect",
    Spi = "spirit",
    SP = "spell power dmg+heal dmg=heal",
    Healing = "healing",
    SpellDmg = "spell damage spell dmg",
    FireDmg = "fire spell damage fire dmg",
    FrostDmg = "frost spell damage frost dmg",
    ArcaneDmg = "arcane spell damage arcane dmg",
    ShadowDmg = "shadow spell damage shadow dmg",
    NatureDmg = "nature spell damage nature dmg",
    HolyDmg = "holy spell damage holy dmg",
    Pen = "spell penetration pen",
    Def = "defense",
    Dodge = "dodge",
    Parry = "parry",
    Block = "block",
    BlockVal = "block value",
    Hit = "hit",
    Expertise = "expertise dodged parried",
    Crit = "crit",
    AP = "attack power",
    Mp5 = "mana regen",
    Haste = "haste",
}

-- Items.lua fields past the first fifteen. SPEED holds the skill on a recipe.
D.SPEED, D.LOCK, D.TIER, D.SPEC, D.BIND = 16, 17, 18, 20, 23
D.SOURCE, D.SOURCE_TEXT, D.SOURCE_ICON, D.SOURCE_ITEM, D.FROM = 24, 25, 26, 27, "from"
-- the item set name, "" for none
FG.SET = 19

-- Rows that stand in for items the game files don't have yet, like the
-- raid tiers and the probe's finds, join the list until Items.lua has them.
function D.addMissing(rows)
    local want = {}
    for _, row in ipairs(rows) do
        want[row[1]] = row
    end
    for _, item in ipairs(ITEMS) do
        want[item[1]] = nil
    end
    for _, row in ipairs(rows) do
        if want[row[1]] then
            ITEMS[#ITEMS + 1] = row
        end
    end
end

-- the raid tier of an item by id, so it stays once Items.lua has the item
local RAID_TIER = {}
D.RAID_TIER_KINDS = {}
D.RAID_TIER_LABELS = { ft1 = "Forever T1", none = "Everything else" }
for tier, rows in pairs(FG.RAID_TIERS) do
    D.RAID_TIER_KINDS[#D.RAID_TIER_KINDS + 1] = tier
    for _, row in ipairs(rows) do
        RAID_TIER[row[1]] = tier
    end
    D.addMissing(rows)
end
table.sort(D.RAID_TIER_KINDS)
D.RAID_TIER_KINDS[#D.RAID_TIER_KINDS + 1] = "none"
FG.RAID_TIERS = nil

function D.raidTierOf(item)
    return RAID_TIER[item[1]] or "none"
end
local SPEC, BIND, SOURCE, SOURCE_TEXT = D.SPEC, D.BIND, D.SOURCE, D.SOURCE_TEXT
-- the chip of each binding worth one, by the game's number for it. Never
-- binding, on use and quest items get none.
D.BINDS = { "BoP", "BoE" }

-- Blizzard's class bits, the same ones Items.lua's masks use
D.CLASS_BIT = {
    Warrior = 1,
    Paladin = 2,
    Hunter = 4,
    Rogue = 8,
    Priest = 16,
    Shaman = 64,
    Mage = 128,
    Warlock = 256,
    Druid = 1024,
}

-- What an emptied box means, so a cleared max level doesn't hide everything.
-- The speed, item level and skill boxes have no entry since an empty one
-- doesn't filter.
D.EMPTY = { minReq = 0, maxReq = 60 }

-- Where an item comes from, shown in the Source column. Crafts are in the
-- list with their profession's icon. Drops and quests come in once they're
-- read. word is what the search finds it by, label its chip.
local SOURCES = {
    crafted = { label = "Crafted", text = "Crafted by ", word = "crafted" },
    drop = {
        label = "Drops",
        svg = "Interface\\AddOns\\ForeverGearDB\\Media\\skull.svg",
        text = "Drops from ",
        word = "drop",
        open = FG.OpenDrop,
        hint = "Click to open it in AtlasLoot Forever.",
    },
    -- the game's own quest giver mark
    quest = { label = "Quests", atlas = "QuestNormal", text = "Reward from ", word = "quest" },
    pvp = {
        label = "PvP",
        svg = "Interface\\AddOns\\ForeverGearDB\\Media\\swords.svg",
        text = "PvP gear",
        word = "pvp",
    },
    vendor = {
        label = "Vendors",
        svg = "Interface\\AddOns\\ForeverGearDB\\Media\\coin.svg",
        text = "Sold by ",
        word = "vendor",
        hint = "Full gold price. Reputation and Bartering lower it.",
    },
}
D.SOURCES = SOURCES
-- An item shows one source, the first of these it has. The Source column
-- sorts in this order too.
D.SOURCE_ORDER = { "crafted", "drop", "quest", "pvp", "vendor" }
D.SOURCE_LABELS = {}
for rank, word in ipairs(D.SOURCE_ORDER) do
    SOURCES[word].rank = rank
    D.SOURCE_LABELS[word] = SOURCES[word].label
end

-- A vendor's price with the game's coins for the gold part, to the nearest
-- silver since the full price was worked back from a discount, and then the
-- costs past gold
local function priceOf(vendor)
    local copper, rest = vendor[6], vendor[7]
    if copper >= 100 then
        copper = math.floor(copper / 100 + 0.5) * 100
    end
    local gold = copper > 0 and C_CurrencyInfo.GetCoinTextureString(copper) or ""
    return gold ~= "" and rest ~= "" and gold .. " and " .. rest or gold .. rest
end

-- the source and its text, like "Ragnaros, Molten Core"
function D.sourceOf(item)
    if item[SOURCE] then
        return SOURCES[item[SOURCE]], item[SOURCE_TEXT]
    end
    local drop = FG.Drop(item[1])
    if drop then
        return SOURCES.drop, drop
    end
    -- the game files don't tie the Tier 0.5 pieces to their quests, but
    -- the whole tier comes from that one questline
    local quest = FG.Quest(item[1]) or item[D.TIER] == "t0.5" and "the Tier 0.5 questline"
    if quest then
        return SOURCES.quest, quest
    end
    local vendor = FG.VENDORS[item[1]]
    local sold = vendor and FG.AndMore(vendor[1] .. ": " .. priceOf(vendor), vendor[2])
    -- the rank only when the item tables give one, since AtlasLoot gives none
    if D.isPvP(item) then
        local rank = D.pvpRank(item)
        local text = rank > 0 and (", needs %s (rank %d)"):format(D.rankTitle(rank), rank) or ""
        return SOURCES.pvp, sold and text .. ". Sold by " .. sold or text
    end
    if vendor then
        return SOURCES.vendor, sold
    end
end

-- A vendor item's first cost as the Source column shows it: the icon of the
-- currency or item it costs, and how many. Gold keeps the coin and says g.
local function costOf(vendor)
    if not vendor then
        return
    end
    local kind, id, count = vendor[3], vendor[4], vendor[5]
    if kind == "currency" then
        local info = C_CurrencyInfo.GetCurrencyInfo(id)
        return info and info.iconFileID, count
    elseif kind == "item" then
        return C_Item.GetItemIconByID(id), count
    end
    return nil, count > 0 and count .. "g" or nil
end

function D.sourceLine(item)
    return item.source and item.source.text .. item.sourceText
end

-- An item's search text, stat line and source. Built on the first open so a
-- login without the window pays nothing for it, and again when a row learns
-- its stats from the server or its drop or quest comes in.
function D.indexItem(item)
    item.stats = " " .. item[9] .. " "
    item.lowName = item[2]:lower()
    item.pvp, item.rep = nil, nil
    -- the Upgrade finder's stat amounts, read again from the new line
    item.bag = nil
    local source, from = D.sourceOf(item)
    item.source, item.sourceText = source, from
    item.sourceIcon, item.sourceCount = costOf(source == SOURCES.vendor and FG.VENDORS[item[1]])
    -- what the Source column sorts by
    item[D.FROM] = source and source.rank .. from or ""
    item.search = table
        .concat({
            item[2],
            item[5],
            item[6],
            D.STATUS[item[4]][1],
            D.QUALITY[item[3]],
            item[9],
            (item[9]:gsub("%a+", LONG)),
            item[12],
            item[15],
            item[SPEC],
            source and source.word or "",
            -- the coins are textures, which the search has no use for
            FG.Plain(from or ""),
            D.BINDS[item[BIND]] or "",
            item[1],
        }, " ")
        :lower()
end

-- The honor rank an item needs, 0 for none. The number comes from the item
-- tables, so it reads the same in every client language. Forever's honor
-- gear has none.
function D.pvpRank(item)
    item.pvp = item.pvp or tonumber(item[15]:match("PvP rank (%d+)")) or 0
    return item.pvp
end

-- PvP gear needs a rank, or AtlasLoot Forever lists it on a PvP page, like
-- the Premier honor gear that needs none
function D.isPvP(item)
    return D.pvpRank(item) > 0 or FG.AtlasPvP(item[1])
end

local function pvpKind(item)
    return D.isPvP(item) and "pvp" or "none"
end

-- the rank's title for your faction, Legionnaire or Knight-Captain for 8,
-- in the client's language
function D.rankTitle(rank)
    local side = UnitFactionGroup("player") == "Alliance" and 1 or 0
    return GetText(("PVP_RANK_%d_%d"):format(rank + 4, side), UnitSex("player"))
end

-- Forever keeps the honor rank as renown with this faction and 0 means no rank
function D.myPvpRank()
    local info = C_MajorFactions.GetMajorFactionProgressionInfo(2800)
    return info and info.renownLevel or 0
end

-- The PvP chips. want holds the kinds ticked, nil when none is, and cap
-- hides the gear past that rank.
function D.pvpPasses(item, want, cap)
    if want and not want[pvpKind(item)] then
        return false
    end
    return not (cap and D.pvpRank(item) > cap)
end

-- The reputation an item needs, as the standing's number and the faction id,
-- false for none. The faction comes by its English name, which the list
-- keeps for gear in every language.
local STANDING =
    { Hated = 1, Hostile = 2, Unfriendly = 3, Neutral = 4, Friendly = 5, Honored = 6, Revered = 7, Exalted = 8 }
local function repOf(item)
    if item.rep == nil then
        local word, name = item[15]:match("^(%a+), ([^,]+)")
        local id = name and FG.FACTIONS[name]
        item.rep = id and STANDING[word] and { STANDING[word], id } or false
    end
    return item.rep
end

-- the player's standing by faction, asked once until it changes
local standing = {}
local repWatch = CreateFrame("Frame")
repWatch:RegisterEvent("UPDATE_FACTION")
repWatch:SetScript("OnEvent", function()
    wipe(standing)
end)

-- "none" when the item needs no reputation, else "have" or "lack". A
-- faction you never met counts as Neutral.
function D.repKind(item)
    local rep = repOf(item)
    if not rep then
        return "none"
    end
    local id = rep[2]
    if not standing[id] then
        local data = C_Reputation.GetFactionDataByID(id)
        standing[id] = data and data.reaction or 4
    end
    return standing[id] >= rep[1] and "have" or "lack"
end
D.REP_KINDS = { "none", "have", "lack" }
D.REP_LABELS = { none = "No rep needed", have = "Rep I have", lack = "Rep I lack" }
D.PVP_KINDS = { "pvp", "none" }
D.PVP_LABELS = { pvp = "PvP", none = "No PvP" }

-- The bind, PvP and reputation tests the list and the Upgrade finder share.
-- gearFlags reads the filter once per pass into any, and gearPasses tests
-- an item against the filter and any.
function D.gearFlags(f, any)
    any.bind = next(f.bind) ~= nil
    any.pvp = next(f.pvp) and f.pvp
    any.rank = f.myRank and D.myPvpRank()
    any.rep = next(f.rep) ~= nil
    any.raidTier = next(f.raidTier) ~= nil
    return any
end

function D.gearPasses(item, f, any)
    if any.bind and not f.bind[item[BIND]] then
        return false
    end
    if (any.pvp or any.rank) and not D.pvpPasses(item, any.pvp, any.rank) then
        return false
    end
    if any.raidTier and not f.raidTier[D.raidTierOf(item)] then
        return false
    end
    return not (any.rep and not f.rep[D.repKind(item)])
end

-- The counts and picker lists per mode. Made on the first open, after the
-- stats learned from the server went into the rows.
D.counts = {
    gear = {
        all = 0,
        q = {},
        st = {},
        tier = {},
        raidTier = {},
        bind = {},
        pvp = {},
        rep = {},
        source = {},
        armor = {},
        set = 0,
        lock = 0,
    },
    recipe = { all = 0, q = {}, st = {}, prof = {}, spec = {} },
    consumable = { all = 0, q = {}, st = {}, kind = {} },
}
D.SLOTS, D.TYPES, D.PROFESSIONS, D.KINDS = {}, {}, {}, {}
-- specializations, with the profession each belongs to for the chip order
D.SPECS = {}
local SPEC_OF = {}

-- the armor kinds a filter can pick. Every cloak is Cloth, so a cloak has
-- none and stays whatever is ticked.
D.ARMOR = { "Cloth", "Leather", "Mail", "Plate" }
local ARMOR = {}
for _, kind in ipairs(D.ARMOR) do
    ARMOR[kind] = true
end
function D.armorOf(item)
    return item[5] ~= "Back" and ARMOR[item[6]] and item[6] or nil
end

-- The raids the Upgrade finder's Raids chips pick, by AtlasLoot's instance
-- key. Without AtlasLoot a tier piece still knows its raid.
D.RAIDS = {
    "MoltenCore",
    "Onyxia",
    "Zul'Gurub",
    "BlackwingLair",
    "TheRuinsofAhnQiraj",
    "TheTempleofAhnQiraj",
    "Naxxramas",
    "WorldBosses",
}
D.RAID_LABELS = {
    MoltenCore = "Molten Core",
    Onyxia = "Onyxia",
    ["Zul'Gurub"] = "Zul'Gurub",
    BlackwingLair = "Blackwing Lair",
    TheRuinsofAhnQiraj = "AQ20",
    TheTempleofAhnQiraj = "AQ40",
    Naxxramas = "Naxxramas",
    WorldBosses = "World bosses",
}
local TIER_RAID = { t1 = "MoltenCore", t2 = "BlackwingLair", ["t2.5"] = "TheTempleofAhnQiraj", t3 = "Naxxramas" }

-- the raid key of the instance that drops it, nil for a dungeon
function D.raidDrop(id)
    local key = FG.DropKey(id)
    return D.RAID_LABELS[key] and key or nil
end

-- The raid that drops it or whose quest gives it, nil for anything else, a
-- dungeon drop included. Kept on the item until more drops or quests come
-- in, since the finder asks for every item on each refresh.
function D.raidOf(item)
    if item.raidAt ~= D.sourcesRead then
        local raid
        if FG.DropKey(item[1]) then
            raid = D.raidDrop(item[1])
        else
            raid = TIER_RAID[item[D.TIER]] or FG.QuestRaid(item[1])
        end
        item.raid, item.raidAt = raid or false, D.sourcesRead
    end
    return item.raid or nil
end

-- The weapon skills the Upgrade finder's Weapon chips pick from, by
-- FG.WIELD's names, which keep a two-handed axe, mace or sword apart
D.WEAPONS = {
    "Axe",
    "Two-Hand Axe",
    "Mace",
    "Two-Hand Mace",
    "Sword",
    "Two-Hand Sword",
    "Dagger",
    "Fist Weapon",
    "Staff",
    "Polearm",
    "Bow",
    "Gun",
    "Crossbow",
    "Thrown",
    "Wand",
}
D.WEAPON_LABELS = {
    Axe = "1h Axe",
    ["Two-Hand Axe"] = "2h Axe",
    Mace = "1h Mace",
    ["Two-Hand Mace"] = "2h Mace",
    Sword = "1h Sword",
    ["Two-Hand Sword"] = "2h Sword",
}
local WIELD = FG.WIELD
-- kept on the row after the first look
function D.skillOf(item)
    if not item.skill then
        local two = item[5] == "Two-Hand" and "Two-Hand " .. item[6]
        item.skill = two and WIELD[two] and two or item[6]
    end
    return item.skill
end

-- whether the class bit can learn the skill. A type with no skill, like a
-- held in off hand piece or a relic, goes.
function D.canWield(skill, classBit)
    local mask = WIELD[skill]
    return not mask or bit.band(mask, classBit) ~= 0
end

-- every row by item id, for counting the wishlist per mode
D.byId = {}

local function add(t, key)
    t[key] = (t[key] or 0) + 1
end
D.add = add

-- A search box's words, into words and the ones with a minus in front,
-- which hide what they match, into without. A lone minus is someone
-- halfway through typing one.
function D.splitSearch(text, words, without)
    wipe(words)
    wipe(without)
    for w in text:lower():gmatch("%S+") do
        local cut = w:match("^%-(.+)")
        if cut then
            without[#without + 1] = cut
        elseif w ~= "-" then
            words[#words + 1] = w
        end
    end
end

-- true when text, already lower case, has every word and none of without
function D.searchMatches(text, words, without)
    for _, w in ipairs(words) do
        if not text:find(w, 1, true) then
            return false
        end
    end
    for _, w in ipairs(without) do
        if text:find(w, 1, true) then
            return false
        end
    end
    return true
end

-- apart from the rest since a scan moves rows between statuses
function D.countStatus()
    for _, c in pairs(D.counts) do
        wipe(c.st)
    end
    for _, item in ipairs(ITEMS) do
        add(D.counts[modeOf(item)].st, item[4])
    end
end

-- picker entries that stand for several slots or types
D.ONE_HAND, D.MELEE, D.RANGED = "One-Hand or Main Hand", "Melee weapon", "Ranged weapon"

-- The gear chips start at Uncommon, so a white piece from the probe goes
-- under that chip.
function D.chipQuality(item)
    if item[3] == 1 and modeOf(item) == "gear" then
        return 2
    end
    return item[3]
end

-- an item's search index and its share of the counts, returns its mode's
local function countItem(item)
    D.indexItem(item)
    D.byId[item[1]] = item
    local c = D.counts[modeOf(item)]
    c.all = c.all + 1
    add(c.q, D.chipQuality(item))
    return c
end

local function countGear(c, item)
    add(c.tier, item[D.TIER])
    add(c.raidTier, D.raidTierOf(item))
    add(c.bind, item[BIND])
    add(c.rep, D.repKind(item))
    local armor = D.armorOf(item)
    if armor then
        add(c.armor, armor)
    end
    c.set = c.set + (item[FG.SET] ~= "" and 1 or 0)
    c.lock = c.lock + (item[D.LOCK] > 0 and 1 or 0)
end

-- an item's counts for its own mode, with pick(list, value) handed each
-- picker value it brings
local function countByMode(c, item, pick)
    if c.kind then
        add(c.kind, item[5])
        pick(D.KINDS, item[5])
    elseif c.prof then
        add(c.prof, item[5])
        pick(D.PROFESSIONS, item[5])
        if item[SPEC] ~= "" then
            add(c.spec, item[SPEC])
            pick(D.SPECS, item[SPEC])
            SPEC_OF[item[SPEC]] = item[5]
        end
    else
        countGear(c, item)
        pick(D.SLOTS, item[5])
        pick(D.TYPES, item[6])
    end
end

local function nop() end

-- A row that came in after the first open, like a green quest reward or a
-- recipe the probe found. Every slot, type and profession it can have is in
-- the pickers already.
function FG.AddRow(item)
    ITEMS[#ITEMS + 1] = item
    local c = countItem(item)
    add(c.st, item[4])
    countByMode(c, item, nop)
end

-- every count and picker list, and the search index, once per session
function D.countItems()
    D.countStatus()
    local seen = {}
    local function addOnce(list, value)
        if not seen[value] then
            seen[value] = true
            list[#list + 1] = value
        end
    end
    local SLOTS, TYPES, SPECS = D.SLOTS, D.TYPES, D.SPECS
    for _, item in ipairs(ITEMS) do
        countByMode(countItem(item), item, addOnce)
    end
    table.sort(SLOTS)
    table.sort(TYPES)
    table.sort(D.PROFESSIONS)
    table.sort(D.KINDS)
    table.sort(SPECS, function(a, b)
        return SPEC_OF[a] .. a < SPEC_OF[b] .. b
    end)
    tinsert(SLOTS, 1, "Any")
    tinsert(SLOTS, 2, D.ONE_HAND)
    tinsert(TYPES, 1, "Any")
    tinsert(TYPES, 2, D.MELEE)
    tinsert(TYPES, 3, D.RANGED)
end

-- the gear per source, again once drops and quests come in. sourcesRead
-- goes up each time so a page can tell its chips are behind.
D.sourcesRead = 0
function D.countSources()
    local c, pvp = D.counts.gear.source, D.counts.gear.pvp
    D.sourcesRead = D.sourcesRead + 1
    wipe(c)
    wipe(pvp)
    for _, item in ipairs(ITEMS) do
        if modeOf(item) == "gear" then
            if item.source then
                add(c, item.source.word)
            end
            -- AtlasLoot's PvP pages come in with the sources
            add(pvp, pvpKind(item))
        end
    end
end
