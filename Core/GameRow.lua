local _, FG = ...

-- A list row built from what the game client knows of an item, for gear that
-- isn't in Items.lua, like the quest greens or what the probe finds.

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
-- recipe subclasses, the class books stay out like in the list
local PROFESSION = {
    [1] = "Leatherworking",
    [2] = "Tailoring",
    [3] = "Engineering",
    [4] = "Blacksmithing",
    [5] = "Cooking",
    [6] = "Alchemy",
    [7] = "First Aid",
    [8] = "Enchanting",
    [9] = "Fishing",
}
local WEAPON_CLASS, RECIPE_CLASS = 2, 9
-- every class wears cloth
local ALL_CLASSES = FG.WIELD.Cloth

local function kindOf(class, sub, slot)
    if class == WEAPON_CLASS then
        return WEAPON[sub] or "Weapon"
    end
    return ARMOR[sub] or JEWELRY[slot] and "Jewelry" or "Misc"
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

-- A recipe row the same way, nil for anything else. A recipe has its
-- profession as the slot and Recipe as the type, with the reputation and
-- skill it needs in fields 15 and 16.
function FG.RecipeRow(id, status)
    local name, link, quality, level, _, _, _, _, _, _, _, class, sub, bind = C_Item.GetItemInfo(id)
    if not link or class ~= RECIPE_CLASS or not PROFESSION[sub] then
        return
    end
    local skill, rep = FG.RecipeNeeds(id)
    -- stylua: ignore
    return {
        id, name, quality, status, PROFESSION[sub], "Recipe", 0, level, "", nil, nil, "", false,
        ALL_CLASSES, rep or "", skill, 0, "", "", "", 0, false, bind or 0,
    }
end

-- A row in Items.lua's shape with the given status, nil when the item isn't
-- loaded, isn't gear or isn't of the quality asked for. Field 13 false keeps
-- it out of the learning crawl.
function FG.GameRow(id, status, onlyQuality)
    local name, link, quality, level, req, _, _, _, equip, _, _, class, sub, bind = C_Item.GetItemInfo(id)
    local slot = SLOT[equip]
    if not link or onlyQuality and quality ~= onlyQuality or not slot then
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
        status,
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
    row[14] = FG.WIELD[FG.D.skillOf(row)] or ALL_CLASSES
    return row
end
