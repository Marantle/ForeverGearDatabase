local _, FG = ...

-- Quest rewards come from Questie's database when Questie is on, through the
-- reads it offers other addons. Each read unpacks the item, so the window asks
-- a few hundred a frame after it opens and not all at once.
local CONTRACT, PER_FRAME = 4, 300

-- Green quest rewards aren't in Items.lua. Questie names them and the game
-- gives their stats, so without Questie they aren't in the list at all. A
-- scan leaves them be.
local GREEN, MIN_QUEST_LEVEL = 2, 45

-- item id to "The Forging of Quel'Serrar" or "... and 2 more"
local quests = {}
local asked

function FG.QuestsInstalled()
    return LibQuestieDB ~= nil and LibQuestieDB.RequireContract(CONTRACT)
end

-- the slot and type names Items.lua uses, by the game's equip slot and
-- item subclass. Bags, ammo and quivers stay out like in the list.
local SLOT = {
    INVTYPE_HEAD = "Head",
    INVTYPE_NECK = "Neck",
    INVTYPE_SHOULDER = "Shoulder",
    INVTYPE_BODY = "Shirt",
    INVTYPE_CHEST = "Chest",
    INVTYPE_ROBE = "Chest",
    INVTYPE_WAIST = "Waist",
    INVTYPE_LEGS = "Legs",
    INVTYPE_FEET = "Feet",
    INVTYPE_WRIST = "Wrist",
    INVTYPE_HAND = "Hands",
    INVTYPE_FINGER = "Finger",
    INVTYPE_TRINKET = "Trinket",
    INVTYPE_WEAPON = "One-Hand",
    INVTYPE_SHIELD = "Shield",
    INVTYPE_RANGED = "Ranged",
    INVTYPE_RANGEDRIGHT = "Ranged",
    INVTYPE_CLOAK = "Back",
    INVTYPE_2HWEAPON = "Two-Hand",
    INVTYPE_TABARD = "Tabard",
    INVTYPE_WEAPONMAINHAND = "Main Hand",
    INVTYPE_WEAPONOFFHAND = "Off Hand",
    INVTYPE_HOLDABLE = "Held In Off-hand",
    INVTYPE_THROWN = "Thrown",
    INVTYPE_RELIC = "Relic",
}
local WEAPON = {
    [0] = "Axe",
    [1] = "Axe",
    [2] = "Bow",
    [3] = "Gun",
    [4] = "Mace",
    [5] = "Mace",
    [6] = "Polearm",
    [7] = "Sword",
    [8] = "Sword",
    [10] = "Staff",
    [13] = "Fist Weapon",
    [15] = "Dagger",
    [16] = "Thrown",
    [18] = "Crossbow",
    [19] = "Wand",
    [20] = "Fishing Pole",
}
local ARMOR = {
    [1] = "Cloth",
    [2] = "Leather",
    [3] = "Mail",
    [4] = "Plate",
    [6] = "Shield",
    [7] = "Libram",
    [8] = "Idol",
    [9] = "Totem",
    [10] = "Relic",
    [11] = "Relic",
}
local JEWELRY = { Neck = true, Finger = true, Trinket = true }
local WEAPON_CLASS, ARMOR_CLASS = 2, 4
-- every class wears cloth
local ALL_CLASSES = FG.WIELD.Cloth

local function kindOf(class, sub, slot)
    if class == WEAPON_CLASS then
        return WEAPON[sub] or "Weapon"
    end
    return ARMOR[sub] or JEWELRY[slot] and "Jewelry" or "Misc"
end

-- the highest level of the quests that give it
local max = math.max
local function questLevel(ids)
    local top = 0
    for _, id in ipairs(ids) do
        top = max(top, LibQuestieDB.Quest.questLevel(id) or 0)
    end
    return top
end

-- AtlasLoot's raid key by the game's zone id, for quests handed out inside
local RAID_ZONE = {
    [2717] = "MoltenCore",
    [2159] = "Onyxia",
    [1977] = "Zul'Gurub",
    [2677] = "BlackwingLair",
    [3429] = "TheRuinsofAhnQiraj",
    [3428] = "TheTempleofAhnQiraj",
    [3456] = "Naxxramas",
}

-- item id to the raid key its quest sits in, or to the items that start the
-- quest or that it asks for, since a head or an idol from a raid often goes
-- back to town. Those get looked up in the drops later, as AtlasLoot may
-- still be loading.
local raids = {}
local NONE = {}

local function raidItems(id, ids)
    local quest, items = LibQuestieDB.Quest, nil
    local function add(item)
        items = items or {}
        items[#items + 1] = item
    end
    for _, q in ipairs(ids) do
        local zone = RAID_ZONE[quest.zoneOrSort(q)]
        if zone then
            raids[id] = zone
            return
        end
        local starts = quest.startedBy(q)
        for _, item in ipairs(starts and starts[3] or NONE) do
            add(item)
        end
        local wants = quest.objectives(q)
        for _, o in ipairs(wants and wants[3] or NONE) do
            add(o[1])
        end
    end
    raids[id] = items
end

local function note(id, ids)
    quests[id] = FG.AndMore(LibQuestieDB.Quest.name(ids[1]) or ("quest " .. ids[1]), #ids - 1)
    raidItems(id, ids)
end

-- the raid key of the quest that gives it, nil when it's no raid's
function FG.QuestRaid(id)
    local r = raids[id]
    if type(r) ~= "table" then
        return r
    end
    for _, item in ipairs(r) do
        local key = FG.D.raidDrop(item)
        if key then
            return key
        end
    end
end

-- A weapon's speed in milliseconds, from the "Speed 2.60" right of its damage
-- line. GetItemStats doesn't have it. German writes 2,60.
local function speedOf(id)
    local data = C_TooltipInfo.GetItemByID(id)
    for _, line in ipairs(data and data.lines or {}) do
        local s, hundredths = (line.rightText or ""):match("(%d+)[%.,](%d%d)$")
        if s then
            return s * 1000 + hundredths * 10
        end
    end
    return 0
end

-- A row in Items.lua's shape from what the game knows of the item, nil when
-- it isn't a green piece of gear after all. Field 13 false keeps it out of
-- the learning crawl.
local function rowOf(id)
    local name, link, quality, level, req, _, _, _, equip, _, _, class, sub, bind = C_Item.GetItemInfo(id)
    local slot = SLOT[equip]
    if not link or quality ~= GREEN or not slot then
        return
    end
    local stats = C_Item.GetItemStats(link) or {}
    -- the finder takes a weapon's dps and the armor from these, by item id
    FG.WEAPON_DPS[id] = stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT
    FG.ARMOR[id] = stats.RESISTANCE0_NAME
    local row = {
        id,
        name,
        quality,
        3,
        slot,
        kindOf(class, sub, slot),
        req,
        level,
        FG.StatLine(link, stats),
        nil,
        nil,
        "",
        false,
        -- the class mask, from the skill below
        0,
        "",
        class == WEAPON_CLASS and speedOf(id) or 0,
        0,
        "",
        "",
        "",
        0,
        false,
        bind or 0,
    }
    row.quest = true
    row[14] = FG.WIELD[FG.D.skillOf(row)] or ALL_CLASSES
    return row
end

-- Asks the game for the greens ten at a time, as the crawl does, and hands
-- what came back to done in bunches. rewards holds each id's quests.
local function readGreens(rewards, done)
    local ids, added = {}, {}
    for id in pairs(rewards) do
        ids[#ids + 1] = id
    end
    local function flush()
        for _, row in ipairs(added) do
            FG.AddRow(row)
        end
        wipe(added)
        done()
    end
    local n = 0
    local ticker
    ticker = C_Timer.NewTicker(0.2, function()
        for _ = 1, 10 do
            n = n + 1
            local id = ids[n]
            if not id then
                ticker:Cancel()
                return
            end
            Item:CreateFromItemID(id):ContinueOnItemLoad(function()
                local row = rowOf(id)
                if row then
                    note(id, rewards[id])
                    added[#added + 1] = row
                    if #added == 1 then
                        C_Timer.After(1, flush)
                    end
                end
            end)
        end
    end)
end

-- Once per session, done runs when every item was asked and again as the
-- greens come in. Questie knows every quest reward the list has, so one walk
-- over its items notes the list's and finds the greens.
function FG.ReadQuests(done)
    if asked or not FG.QuestsInstalled() then
        return
    end
    asked = true
    local item = LibQuestieDB.Item
    local all, greens = item.GetAllIds(), {}
    local byId = FG.D.byId
    local n = 0
    local ticker
    ticker = C_Timer.NewTicker(0, function()
        for _ = 1, PER_FRAME do
            n = n + 1
            local id = all[n]
            if not id then
                ticker:Cancel()
                done()
                readGreens(greens, done)
                return
            end
            local listed = byId[id]
            local class = not listed and item.class(id)
            if listed or class == WEAPON_CLASS or class == ARMOR_CLASS then
                local ids = item.questRewards(id)
                if ids and ids[1] then
                    if listed then
                        note(id, ids)
                    elseif questLevel(ids) >= MIN_QUEST_LEVEL then
                        greens[id] = ids
                    end
                end
            end
        end
    end)
end

function FG.Quest(id)
    return quests[id]
end
