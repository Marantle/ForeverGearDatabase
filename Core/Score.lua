local _, FG = ...

local D = FG.D
local SET = FG.SET

-- The Upgrade finder's numbers. A swap's gain comes from the piece, its
-- enchant and its set, held against the totals of the compared gear and
-- the caps. Amounts are in the list's units, so Hit and Crit are percent
-- at 60. Gear is inventory slot to { item id, pill line, enchant id }.
local SC = {}
FG.Score = SC

-- A pill line as stat to amount. %w since Mp5 and Hp5 end in a digit.
local function bagOf(line)
    local t = {}
    for v, key in line:gmatch("([%+%-][%d%.]+)%%? (%w+)") do
        t[key] = (t[key] or 0) + tonumber(v)
    end
    return t
end

-- What the pill line leaves out: a weapon's damage per second and speed, as
-- Melee or Ranged too like Pawn has them, and all of an item's armor. Bows,
-- guns, crossbows, thrown weapons and wands are ranged. Speed is in seconds,
-- and the Count keys say one weapon so Prepare can take the baseline off.
local RANGED = { [2] = true, [3] = true, [16] = true, [18] = true, [19] = true }
SC.SPEEDS = { Speed = true, MeleeSpeed = true, RangedSpeed = true }
local SPEEDS = SC.SPEEDS
local function withGear(bag, id)
    local dps = FG.WEAPON_DPS[id]
    if dps then
        local kind = RANGED[select(7, C_Item.GetItemInfoInstant(id))] and "Ranged" or "Melee"
        bag.Dps, bag[kind .. "Dps"] = dps, dps
        local item = D.byId[id]
        local ms = item and item[D.SPEED] or 0
        if ms > 0 then
            bag.Speed, bag[kind .. "Speed"] = ms / 1000, ms / 1000
            bag.SpeedCount, bag[kind .. "SpeedCount"] = 1, 1
        end
    end
    bag.Armor = FG.ARMOR[id]
    return bag
end

-- an item's amounts, read once and dropped when its line changes
local function itemBag(item)
    item.bag = item.bag or withGear(bagOf(item[9]), item[1])
    return item.bag
end

-- a gear piece's amounts, read once per piece
local entryBags = setmetatable({}, { __mode = "k" })
local function entryBag(entry)
    entryBags[entry] = entryBags[entry] or withGear(bagOf(entry[2]), entry[1])
    return entryBags[entry]
end

local function addBag(to, bag, times)
    for k, v in pairs(bag) do
        to[k] = (to[k] or 0) + v * (times or 1)
    end
end

-- each stat times its weight, added up, with no cap
local function score(bag, w)
    local total = 0
    for key, weight in pairs(w) do
        total = total + (bag[key] or 0) * weight
    end
    return total
end

-- the set's weights as Prepare turns them, baseline and all
local weights = {}
function SC.EntryScore(entry)
    return entry and score(entryBag(entry), weights) or 0
end

-- Enchants

-- The stats by enchant id, and the ones that fit each slot kind with one
-- per name and stats. The spell and item are the slot's own, since one
-- enchant can come from a bracer formula and a necklace item both. Each
-- kind keeps a second list without the two-hand ones, and an item made for
-- other classes, like a Zul'Gurub idol, stays out of both.
local ENCHANT_BAG = {}
for _, e in ipairs(FG.ENCHANTS) do
    ENCHANT_BAG[e[1]] = ENCHANT_BAG[e[1]] or bagOf(e[4])
end

local function byName(a, b)
    return a.name < b.name
end

-- The lists for one class, made the first time a set of that class shows
local byClass = {}
local function enchantLists(classBit)
    local fits, oneHand, seen = {}, {}, {}
    for _, e in ipairs(FG.ENCHANTS) do
        local id, name, kind, stats = e[1], e[2], e[3], e[4]
        fits[kind], oneHand[kind] = fits[kind] or {}, oneHand[kind] or {}
        local key = kind .. name .. stats
        if not seen[key] and (e[7] == 0 or bit.band(e[7], classBit) ~= 0) then
            seen[key] = true
            local fit = { id = id, name = name, bag = ENCHANT_BAG[id], spell = e[5], item = e[6] }
            tinsert(fits[kind], fit)
            if not e[8] then
                tinsert(oneHand[kind], fit)
            end
        end
    end
    for kind, list in pairs(fits) do
        table.sort(list, byName)
        table.sort(oneHand[kind], byName)
    end
    byClass[classBit] = { fits, oneHand }
    return byClass[classBit]
end

local FITS, ONE_HAND
-- the class whose enchants EnchantsFor offers
function SC.UseClass(classBit)
    local lists = byClass[classBit] or enchantLists(classBit)
    FITS, ONE_HAND = lists[1], lists[2]
end
SC.UseClass(bit.lshift(1, select(3, UnitClass("player")) - 1))

local ENCHANT_KIND = {
    [1] = "Head",
    [2] = "Neck",
    [3] = "Shoulder",
    [5] = "Chest",
    [6] = "Waist",
    [7] = "Legs",
    [8] = "Feet",
    [9] = "Wrist",
    [10] = "Hands",
    [15] = "Back",
}
-- bows, guns and crossbows take a scope, a wand doesn't
local SCOPED = { [2] = true, [3] = true, [18] = true }

-- The enchants that fit the item in that slot by name, or nil. The list is
-- shared, so leave it as it is.
function SC.EnchantsFor(inv, id)
    local kind = ENCHANT_KIND[inv]
    local _, _, _, loc, _, class, sub = C_Item.GetItemInfoInstant(id)
    if inv == 16 or inv == 17 and class == 2 then
        kind = "Weapon"
    elseif inv == 17 and loc == "INVTYPE_SHIELD" then
        kind = "Shield"
    elseif inv == 17 and loc == "INVTYPE_HOLDABLE" then
        kind = "OffHand"
    elseif inv == 18 and class == 2 and SCOPED[sub] then
        kind = "Ranged"
    end
    return (loc == "INVTYPE_2HWEAPON" and FITS or ONE_HAND)[kind]
end

-- The enchant id in an item link, nil without one
function SC.LinkEnchant(link)
    local n = tonumber(link:match("item:%d+:(%d*)"))
    return n ~= 0 and n or nil
end

-- Set bonuses

local bonusBags = {}
local function setOf(id)
    local item = D.byId[id]
    local name = item and item[SET]
    return name ~= "" and FG.SET_BONUSES[name] and name or nil
end

-- what a set gives with n pieces on
local function bonusBag(name, n)
    local key = name .. n
    if not bonusBags[key] then
        local bag = {}
        for _, b in ipairs(FG.SET_BONUSES[name]) do
            if b[1] <= n then
                addBag(bag, bagOf(b[2]))
            end
        end
        bonusBags[key] = bag
    end
    return bonusBags[key]
end

-- Totals

-- a saved gear table carries when it was saved next to the pieces
local function nextPiece(gear, inv)
    local k, e = next(gear, inv)
    while k and type(e) ~= "table" do
        k, e = next(gear, k)
    end
    return k, e
end
local function pieces(gear)
    return nextPiece, gear
end
SC.pieces = pieces

-- the stats of a whole outfit with enchants and set bonuses, and the pieces
-- per set
local function outfit(gear, out, sets)
    wipe(out)
    wipe(sets)
    for _, e in pieces(gear) do
        addBag(out, entryBag(e))
        local enchant = e[3] and ENCHANT_BAG[e[3]]
        if enchant then
            addBag(out, enchant)
        end
        local name = setOf(e[1])
        if name then
            sets[name] = (sets[name] or 0) + 1
        end
    end
    for name, n in pairs(sets) do
        addBag(out, bonusBag(name, n))
    end
end

-- The character sheet, which counts talents and the buffs on now. A caster
-- set reads spell hit and crit, the rest melee. Stat order is UnitStat's.
local STAT_INDEX = { Str = 1, Agi = 2, Sta = 3, Int = 4, Spi = 5 }
local RESIST_INDEX = { FireRes = 2, NatureRes = 3, FrostRes = 4, ShadowRes = 5, ArcaneRes = 6 }
local function spellDamage()
    local low = GetSpellBonusDamage(2)
    for school = 3, 7 do
        low = math.min(low, GetSpellBonusDamage(school))
    end
    return low
end
local SHEET = {
    AP = function()
        local base, up, down = UnitAttackPower("player")
        return base + up + down
    end,
    RAP = function()
        local base, up, down = UnitRangedAttackPower("player")
        return base + up + down
    end,
    SP = function()
        return math.min(spellDamage(), GetSpellBonusHealing())
    end,
    SpellDmg = spellDamage,
    Healing = GetSpellBonusHealing,
    Hit = function(spell)
        if spell then
            return GetCombatRatingBonus(CR_HIT_SPELL) + GetSpellHitModifier()
        end
        return GetCombatRatingBonus(CR_HIT_MELEE) + GetHitModifier()
    end,
    Crit = function(spell)
        return spell and GetSpellCritChance() or GetCritChance()
    end,
    Dodge = GetDodgeChance,
    Parry = GetParryChance,
    Block = GetBlockChance,
    BlockVal = GetShieldBlock,
    Def = function()
        local base, more = UnitDefenseSkill("player")
        return base + more
    end,
}
for key, i in pairs(STAT_INDEX) do
    SHEET[key] = function()
        return select(2, UnitStat("player", i))
    end
end
for key, school in pairs(RESIST_INDEX) do
    SHEET[key] = function()
        return select(3, UnitResistance("player", school))
    end
end

local function casterSet(w)
    return (w.SP or w.SpellDmg or w.Healing) and not (w.AP or w.Str or w.Agi)
end

-- Prepare fills these and the rest only read them. The character sheet's
-- numbers go in now.
local totals, now, sets, NONE = {}, {}, {}, {}
local liveTotals, liveSets = {}, {}
local gear, caps, extra
-- SC.gear is the compared gear alone, pieces, enchants and set bonuses
SC.totals, SC.now, SC.gear = totals, now, {}

-- Totals for the compared gear count the talents and buffs the sheet has
-- on top of the gear worn now, so a planned piece moves them by its own.
-- Without sheet, for another character's set, or in combat where the
-- sheet's numbers are secret, the totals are the gear alone.
function SC.Prepare(compared, live, set, sheet)
    -- sheetHidden says the totals wait for combat to end
    SC.sheetHidden = sheet and InCombatLockdown()
    sheet = sheet and not SC.sheetHidden
    gear, caps, extra = compared, set.caps or {}, set.extra or {}
    -- Pawn's speed baseline: w * (speed - base) is w * speed less w * base
    -- for each weapon, so it goes on the Count keys as a weight of its own
    wipe(weights)
    local base = set.weights.SpeedBase
    for key, w in pairs(set.weights) do
        weights[key] = w
        if base and SPEEDS[key] then
            weights[key .. "Count"] = -w * base
        end
    end
    weights.SpeedBase = nil
    outfit(compared, totals, sets)
    outfit(live, liveTotals, liveSets)
    wipe(SC.gear)
    for key, v in pairs(totals) do
        SC.gear[key] = v
    end
    wipe(now)
    local spell = casterSet(weights)
    for key, read in pairs(sheet and SHEET or NONE) do
        if weights[key] or caps[key] then
            now[key] = read(spell)
            totals[key] = (totals[key] or 0) + now[key] - (liveTotals[key] or 0)
        end
    end
    for key in pairs(weights) do
        now[key] = now[key] or liveTotals[key] or 0
        totals[key] = totals[key] or 0
    end
end

local function capped(key, v)
    local cap = caps[key]
    return cap and math.min(v, cap) or v
end

-- what d more of a stat is worth on top of the totals
local function worth(key, d, w)
    local t = totals[key]
    return (capped(key, t + d) - capped(key, t)) * w
end

-- the change a swap makes, put in the delta table it's handed
local function swap(delta, item, invs)
    wipe(delta)
    addBag(delta, itemBag(item))
    local mine = setOf(item[1])
    local touched
    for _, inv in ipairs(invs) do
        local e = gear[inv]
        if e then
            addBag(delta, entryBag(e), -1)
            local name = setOf(e[1])
            if name then
                touched = touched or {}
                touched[name] = (touched[name] or 0) - 1
            end
        end
    end
    if mine then
        touched = touched or {}
        touched[mine] = (touched[mine] or 0) + 1
    end
    if not touched then
        return delta
    end
    for name, change in pairs(touched) do
        if change ~= 0 then
            local had = sets[name] or 0
            addBag(delta, bonusBag(name, had + change))
            addBag(delta, bonusBag(name, had), -1)
        end
    end
    return delta
end

local scratch = {}
-- What the item gains over the pieces in invs, with caps, set bonuses and
-- the values given to uses and procs. A capped stat counts only up to its
-- cap, so hit past it adds nothing.
function SC.Gain(item, invs)
    local delta = swap(scratch, item, invs)
    local gain = extra[item[1]] or 0
    for _, inv in ipairs(invs) do
        local e = gear[inv]
        gain = gain - (e and extra[e[1]] or 0)
    end
    for key, w in pairs(weights) do
        if delta[key] then
            gain = gain + worth(key, delta[key], w)
        end
    end
    return gain
end

-- the same change as a table of its own, for the pills of a row on screen
function SC.Delta(item, invs)
    return swap({}, item, invs)
end

-- what an enchant in that slot gains over the one on now
function SC.EnchantGain(inv, enchant)
    local e = gear[inv]
    local old = e and e[3] and ENCHANT_BAG[e[3]]
    local gain = 0
    for key, w in pairs(weights) do
        local d = (enchant.bag[key] or 0) - (old and old[key] or 0)
        if d ~= 0 then
            gain = gain + worth(key, d, w)
        end
    end
    return gain
end

function SC.Extra(id)
    return extra[id]
end
