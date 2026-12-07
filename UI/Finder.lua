local _, FG = ...

local S = FG.Skin
local C = S.color
local D = FG.D
local SC = FG.Score
local ITEMS = FG.ITEMS
local modeOf = FG.ModeOf
local SIDE = FG.FILTER_WIDTH
local MID = 232
-- how much wider the window gets for the weights and slot columns
FG.FINDER_EXTRA = MID * 2

-- the stats a weight can go on, in picker order. Hit and Crit count per 1%,
-- the way the list shows them.
local WEIGHTS = {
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
    "AP",
    "RAP",
    "Dps",
    "MeleeDps",
    "RangedDps",
    "Speed",
    "MeleeSpeed",
    "RangedSpeed",
    "Hit",
    "Expertise",
    "Crit",
    "Mp5",
    "Def",
    "Dodge",
    "Parry",
    "Block",
    "BlockVal",
    "Armor",
    "Hp5",
    "FireRes",
    "FrostRes",
    "NatureRes",
    "ShadowRes",
    "ArcaneRes",
}

local function label(key)
    return FG.SHOWN[key] or key
end

-- Pawn's names for them. Pawn keeps spell hit and crit apart from melee but
-- the list has one of each, so the bigger weight wins.
local PAWN = {
    Stamina = "Sta",
    Strength = "Str",
    Agility = "Agi",
    Intellect = "Int",
    Spirit = "Spi",
    SpellPower = "SP",
    Healing = "Healing",
    SpellDamage = "SpellDmg",
    FireSpellDamage = "FireDmg",
    FrostSpellDamage = "FrostDmg",
    ArcaneSpellDamage = "ArcaneDmg",
    ShadowSpellDamage = "ShadowDmg",
    NatureSpellDamage = "NatureDmg",
    HolySpellDamage = "HolyDmg",
    SpellPenetration = "Pen",
    Ap = "AP",
    Rap = "RAP",
    HitRating = "Hit",
    SpellHitRating = "Hit",
    ExpertiseRating = "Expertise",
    CritRating = "Crit",
    SpellCritRating = "Crit",
    Mp5 = "Mp5",
    DefenseRating = "Def",
    DodgeRating = "Dodge",
    ParryRating = "Parry",
    BlockRating = "Block",
    BlockValue = "BlockVal",
    Armor = "Armor",
    Dps = "Dps",
    MeleeDps = "MeleeDps",
    RangedDps = "RangedDps",
    -- Pawn keeps the baseline with the weights and so do we, out of WEIGHTS
    -- so it never gets a row of its own
    Speed = "Speed",
    MeleeSpeed = "MeleeSpeed",
    RangedSpeed = "RangedSpeed",
    SpeedBaseline = "SpeedBase",
    Hp5 = "Hp5",
    FireResist = "FireRes",
    FrostResist = "FrostRes",
    NatureResist = "NatureRes",
    ShadowResist = "ShadowRes",
    ArcaneResist = "ArcaneRes",
}

-- ( Pawn: v1: "Holy": Class=Paladin, Intellect=1, Healing=0.8 ) into its
-- name and weights. Class, Spec and an X for an ignored stat don't match
-- the number pattern, so they drop out.
local function parsePawn(text)
    local name, body = text:match('^%s*%(%s*Pawn%s*:%s*v%d+%s*:%s*"([^"]+)"%s*:(.*)%)%s*$')
    if not body then
        return
    end
    local w = {}
    for key, v in body:gmatch("(%w+)%s*=%s*(%-?[%d%.]+)") do
        local ours, n = PAWN[key], tonumber(v)
        if ours and n and n ~= 0 then
            w[ours] = math.max(w[ours] or n, n)
        end
    end
    -- the list's Dmg=Heal is both at once
    if not w.SP and (w.SpellDmg or w.Healing) then
        w.SP = (w.SpellDmg or 0) + (w.Healing or 0)
    end
    return name, w
end

-- The slots and the inventory slots they compare against. Gear fits the
-- slot of its own name, weapons also the ones in fits. Paladins, shamans
-- and druids hold a relic where the rest have a ranged weapon.
local MAIN, OFF = 16, 17
local SLOTS = {
    { name = "Head", inv = { 1 } },
    { name = "Neck", inv = { 2 } },
    { name = "Shoulder", inv = { 3 } },
    { name = "Back", inv = { 15 } },
    { name = "Chest", inv = { 5 } },
    { name = "Wrist", inv = { 9 } },
    { name = "Hands", inv = { 10 } },
    { name = "Waist", inv = { 6 } },
    { name = "Legs", inv = { 7 } },
    { name = "Feet", inv = { 8 } },
    { name = "Finger 1", inv = { 11 }, fits = { "Finger" } },
    { name = "Finger 2", inv = { 12 }, fits = { "Finger" } },
    { name = "Trinket 1", inv = { 13 }, fits = { "Trinket" } },
    { name = "Trinket 2", inv = { 14 }, fits = { "Trinket" } },
    { name = "Main Hand", inv = { MAIN }, fits = { "One-Hand", "Two-Hand" } },
    { name = "Off Hand", inv = { OFF } },
    { name = "Ranged", inv = { 18 }, fits = { "Thrown" } },
}
local CB = D.CLASS_BIT
local RELIC = bit.bor(CB.Paladin, CB.Shaman, CB.Druid)
local RELIC_SLOTS = CopyTable(SLOTS)
RELIC_SLOTS[#RELIC_SLOTS] = { name = "Relic", inv = { 18 } }
-- the Off hand chips, by the list's slot names they let in
local OFF_KINDS = { "Shield", "Held In Off-hand", "Weapon" }
local OFF_LABELS = { ["Held In Off-hand"] = "Held in off hand" }
local OFF_FITS =
    { Shield = { "Shield" }, ["Held In Off-hand"] = { "Held In Off-hand" }, Weapon = { "Off Hand", "One-Hand" } }

-- whether the class can put that kind in the off hand at all
local function offFor(kind, bitOf)
    return D.canWield(kind == "Weapon" and "Dual Wield" or kind, bitOf)
end

-- Made from the set's class and its Off hand chips: the slot list, list
-- slot name to the slots it goes in, and the class bit for the masks. The
-- slot count is the same for every class.
local slots, FITS, classBit = SLOTS, {}, nil
-- builtFor is what the slots were last made for, chipsFor what the
-- finder's class chips were
local builtFor, chipsFor

-- made again only when the class or the Off hand chips changed
local function classSlots(f)
    classBit = FG.SetClass()
    local key = classBit
    for n, kind in ipairs(OFF_KINDS) do
        key = key + (f.off[kind] and 2 ^ (n + 10) or 0)
    end
    if key == builtFor then
        return
    end
    builtFor = key
    SC.UseClass(classBit)
    slots = bit.band(RELIC, classBit) ~= 0 and RELIC_SLOTS or SLOTS
    wipe(FITS)
    local function fit(name, i)
        FITS[name] = FITS[name] or {}
        tinsert(FITS[name], i)
    end
    for i, s in ipairs(slots) do
        if s.inv[1] == OFF then
            for _, kind in ipairs(OFF_KINDS) do
                if f.off[kind] and offFor(kind, classBit) then
                    for _, name in ipairs(OFF_FITS[kind]) do
                        fit(name, i)
                    end
                end
            end
        else
            for _, name in ipairs(s.fits or {}) do
                fit(name, i)
            end
            fit(s.name, i)
        end
    end
end

-- What's on now as inventory slot to { id, pill line, enchant }, read on
-- show and after each gear swap. A set's plan has the same shape.
local worn = {}

-- what you wear now, or what the owner of another character's set wore at
-- their last logout
local function live()
    return FG.SetOwner() and FG.SetGear() or worn
end

-- the plan when the set has one, else the gear on
local function comparedGear()
    return FG.Set().worn or live()
end

-- a plan made from the gear on, which the edits then change
local function startPlan()
    local plan = CopyTable(live())
    plan.when = time()
    FG.Set().worn = plan
    return plan
end

local function planned()
    return FG.Set().worn or startPlan()
end

-- A new set's Armor chip is the best armor its class wears. Plate and mail
-- come at level 40, so below that it's the kind under them.
local function topArmor(bitOf)
    local level = FG.SetLevel()
    local best = 1
    for i, kind in ipairs(D.ARMOR) do
        if D.canWield(kind, bitOf) then
            best = i
        end
    end
    if best > 2 and level and level < 40 then
        best = best - 1
    end
    return D.ARMOR[best]
end

-- The finder's filters live in the set. A set from before a filter was
-- added gets that filter's default, once a session. The Weapon and Armor
-- chips start from what the set's class can use.
local function freshFilter()
    local bitOf = FG.SetClass()
    local wield = {}
    for _, skill in ipairs(D.WEAPONS) do
        wield[skill] = D.canWield(skill, bitOf) or nil
    end
    return {
        wield = wield,
        armor = { [topArmor(bitOf)] = true },
        q = { [2] = true, [3] = true, [4] = true, [5] = true },
        source = {},
        bind = {},
        pvp = {},
        rep = {},
        -- Forever has no raids open yet, so raid gear starts left out
        raid = {},
        off = { Shield = true, ["Held In Off-hand"] = true, Weapon = true },
        minReq = D.EMPTY.minReq,
        maxReq = D.EMPTY.maxReq,
        live = true,
        sort = "gain",
        dir = -1,
    }
end

local filled = setmetatable({}, { __mode = "k" })
local function getFilter()
    local set = FG.Set()
    local f = set.filter or freshFilter()
    set.filter = f
    if not filled[f] then
        filled[f] = true
        for k, v in pairs(freshFilter()) do
            if f[k] == nil then
                f[k] = v
            end
        end
        -- sets from before the quest greens get the Uncommon chip on, once
        if not f.greens then
            f.q[2], f.greens = true, true
        end
    end
    return f
end

-- Worked out once per refresh. A two-hander goes against the main and off
-- hand together, and with one on, nothing goes in the off hand.
local base, counts, wornIds = {}, {}, {}
-- the least gain that counts as an upgrade
local UPGRADE = 0.05
FG.UPGRADE = UPGRADE
-- the Rows slider's far end, which keeps every row
local MAX_ROWS = 50
local BOTH = { MAIN, OFF }
local mainTwoHand

local function prepare()
    local gear = comparedGear()
    SC.Prepare(gear, live(), FG.Set(), not FG.SetOwner())
    wipe(wornIds)
    for _, entry in SC.pieces(gear) do
        wornIds[entry[1]] = true
    end
    for i, s in ipairs(slots) do
        base[i], counts[i] = SC.EntryScore(gear[s.inv[1]]), 0
    end
    local main = gear[MAIN] and gear[MAIN][1]
    mainTwoHand = main and select(4, C_Item.GetItemInfoInstant(main)) == "INVTYPE_2HWEAPON"
end

-- the slots the item swaps out in slot i, nil when nothing goes there
local function invsFor(i, item)
    if slots[i].inv[1] == OFF and mainTwoHand then
        return
    end
    if item[5] == "Two-Hand" then
        return BOTH
    end
    return slots[i].inv
end

-- Puts the item in the plan in slot i. The enchant on the piece it swaps
-- out stays when it fits the new one, and a two-hander empties the off hand.
local function putInPlan(i, item)
    local plan = planned()
    local inv = item[5] == "Two-Hand" and MAIN or slots[i].inv[1]
    local old = plan[inv] and plan[inv][3]
    local fits
    for _, e in ipairs(old and SC.EnchantsFor(inv, item[1]) or {}) do
        fits = fits or e.id == old
    end
    plan[inv] = { item[1], item[9], fits and old or nil }
    if item[5] == "Two-Hand" then
        plan[OFF] = nil
    end
end

-- the weighted stats a swap changes, biggest change first, then a tag for a
-- use or proc the stats leave out
local RED_BG, RED_FG = { 0.180, 0.102, 0.090 }, { 1, 0.706, 0.659 }
local MUTED_BG = C.chip

-- the Gain column's number, green for an upgrade and red for a loss. An
-- item with no gain gets an empty cell.
function FG.PaintGain(fs, gain)
    fs:SetText(gain and ("%+.1f"):format(gain) or "")
    if gain then
        fs:SetTextColor(unpack(gain >= UPGRADE and D.GREEN or gain > -UPGRADE and C.muted or RED_FG))
    end
end
-- the stats the list shows as a percent at 60
local PERCENT = { Crit = true, Hit = true, Expertise = true, Dodge = true, Parry = true, Block = true }
-- speed rows use their second box for the shared baseline instead of a cap
local SPEEDS = SC.SPEEDS
local diffOf, weightOf = {}, nil
local function bigger(a, b)
    return diffOf[a] * weightOf[a] > diffOf[b] * weightOf[b]
end

local function number(v)
    return (("%.1f"):format(v):gsub("%.0$", ""))
end

local function diffPills(item, w)
    local delta, keys, out = SC.Delta(item, item.vs), {}, {}
    wipe(diffOf)
    for k in pairs(w) do
        local d = delta[k]
        if d and math.abs(d) >= 0.05 then
            keys[#keys + 1] = k
            diffOf[k] = d
        end
    end
    weightOf = w
    table.sort(keys, bigger)
    for _, k in ipairs(keys) do
        local d = diffOf[k]
        local text = ("%s%s%s %s"):format(d > 0 and "+" or "", number(d), PERCENT[k] and "%" or "", label(k))
        out[#out + 1] = d > 0 and { text } or { text, RED_BG, RED_FG }
    end
    local effect = FG.EFFECTS[item[1]]
    if effect then
        local value = SC.Extra(item[1])
        out[#out + 1] = { value and effect .. " " .. number(value) or effect, MUTED_BG, C.soft }
    end
    return out
end

-- the filter tests, apart from the slot and class ones
local any = {}
local function passes(f, item, myLevel)
    if not f.q[item[3]] or item[7] < f.minReq or item[7] > f.maxReq or myLevel and item[7] > myLevel then
        return false
    end
    if f.live and item[4] == FG.HIDDEN then
        return false
    end
    if any.source and not (item.source and f.source[item.source.word]) or f.known and not item.source then
        return false
    end
    if not D.gearPasses(item, f, any) then
        return false
    end
    for _, word in ipairs(any.words) do
        if item.lowName:find(word, 1, true) then
            return false
        end
    end
    local raid = D.raidOf(item)
    if raid and not f.raid[raid] then
        return false
    end
    local armor = D.armorOf(item)
    return not (any.armor and armor and not f.armor[armor])
end

-- The gear the filters let through for this class, into out. A piece the
-- compared gear has already is left out, since a ring on the other finger
-- is no upgarde, unless withWorn asks for it.
-- The Weapon chips. Which classes can use an item at all is already in its
-- class mask.
local WEAPON = tInvert(D.WEAPONS)
local function weaponTicked(f, item)
    local skill = D.skillOf(item)
    return not WEAPON[skill] or f.wield[skill]
end

-- the set's filters made ready for inPool, returns the level cap if any
local function readyFilter(f)
    any.source, any.armor = next(f.source) ~= nil, next(f.armor) ~= nil
    D.gearFlags(f, any)
    any.words = wipe(any.words or {})
    for word in (f.hideNames or ""):lower():gmatch("[^%s,]+") do
        any.words[#any.words + 1] = word
    end
    return f.usable and UnitLevel("player") or nil
end

local function inPool(f, item, myLevel, withWorn)
    return FITS[item[5]]
        and (withWorn or not wornIds[item[1]])
        and modeOf(item) == "gear"
        and bit.band(item[14], classBit) ~= 0
        and weaponTicked(f, item)
        and passes(f, item, myLevel)
end

local function candidates(out, withWorn)
    local f = getFilter()
    local myLevel = readyFilter(f)
    wipe(out)
    for _, item in ipairs(ITEMS) do
        if inPool(f, item, myLevel, withWorn) then
            out[#out + 1] = item
        end
    end
    return out
end

-- For the Changes page: the best gain in the shown set over the slots it
-- goes in, for each item that is a key of items, into out by item. Only
-- gear the set's filters let through gets one, and nothing does while the
-- set has no weights.
function FG.SetGains(items, out)
    wipe(out)
    local set = FG.Set()
    if not next(set.weights) then
        return out
    end
    local f = getFilter()
    classSlots(f)
    FG.ReadGear(worn)
    prepare()
    local myLevel = readyFilter(f)
    for item in pairs(items) do
        if inPool(f, item, myLevel) then
            for _, i in ipairs(FITS[item[5]]) do
                local invs = invsFor(i, item)
                local gain = invs and SC.Gain(item, invs)
                if gain and gain > (out[item] or -math.huge) then
                    out[item] = gain
                end
            end
        end
    end
    return out
end

-- Fills every slot of a plan with its best piece, then each piece with its
-- best enchant, over and over until a round changes nothing. A set bonus or
-- a cap moves what the best is once other slots change, so with a Def cap
-- two rounds left plenty of upgrades in the list. Every swap is a real gain
-- so it settles. The round limit is there for an enchant a swap drops.
-- It starts over from the gear on each time, so a piece the filters hide
-- now leaves an earlier fill. Something in the off hand stays, so a tank
-- keeps the shield the weights know nothing of.
local pool = {}
local function fillPieces(keepOff)
    local changed = false
    for i in ipairs(slots) do
        prepare()
        local best, most = nil, UPGRADE
        for _, item in ipairs(pool) do
            local invs = not wornIds[item[1]]
                and tContains(FITS[item[5]], i)
                and not (keepOff and item[5] == "Two-Hand")
                and invsFor(i, item)
            local gain = invs and SC.Gain(item, invs)
            if gain and gain > most then
                best, most = item, gain
            end
        end
        if best then
            putInPlan(i, best)
            changed = true
        end
    end
    return changed
end

local function fillEnchants()
    local changed = false
    for inv, entry in SC.pieces(FG.Set().worn) do
        prepare()
        local best, most = nil, UPGRADE
        for _, e in ipairs(SC.EnchantsFor(inv, entry[1]) or {}) do
            local gain = SC.EnchantGain(inv, e)
            if gain > most then
                best, most = e, gain
            end
        end
        if best then
            entry[3] = best.id
            changed = true
        end
    end
    return changed
end

local function fillBest()
    if not next(FG.Set().weights) then
        return
    end
    local keepOff = startPlan()[OFF] ~= nil
    -- the filters don't change while it fills, the worn pieces do
    candidates(pool, true)
    for _ = 1, 10 do
        local pieces = fillPieces(keepOff)
        if not fillEnchants() and not pieces then
            return
        end
    end
end

-- Components

-- A gear piece's tooltip with its enchant, worn or only planned. anchor is
-- nil for a tooltip under the pointer like the list rows have.
local function pieceTip(owner, entry, anchor)
    if not entry then
        return
    end
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_NONE")
    GameTooltip:SetHyperlink(("item:%d:%d"):format(entry[1], entry[3] or 0))
    GameTooltip:Show()
    if not anchor then
        D.placeTooltip()
    end
end

local function slotButton(parent, i, onPick)
    local b = S.chip(parent, function()
        onPick(i)
    end)
    b:HookScript("OnEnter", function(self)
        pieceTip(self, self.entry, "ANCHOR_RIGHT")
    end)
    b:HookScript("OnLeave", GameTooltip_Hide)
    b:SetSize(MID - 32, 30)
    b.label:SetPoint("LEFT", 32, 0)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(22, 22)
    b.icon:SetPoint("LEFT", 4, 0)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.score = S.text(b, 11, C.muted)
    b.score:SetPoint("RIGHT", -8, 0)
    b.ups = S.badge(b)
    b.ups:SetPoint("RIGHT", b.score, "LEFT", -6, 0)
    -- the piece's source, the same mark and hover as the list's Source column
    D.buildSource(b)
    return b
end

local function paintSlot(b, s, entry, value, count, on)
    b.entry = entry
    b.label:SetText(s.name)
    b.icon:SetTexture(entry and C_Item.GetItemIconByID(entry[1]))
    b.score:SetText(("%.1f"):format(value))
    b.ups:SetShown(count > 0)
    b.ups:Set(tostring(count), D.GREEN, C.dark)
    b:SetOn(on)
    -- the source mark and a vendor's price sit left of the badge, which
    -- grows with its number
    b.item = entry and D.byId[entry[1]]
    local price = D.sourceArt(b.source, b.item)
    local mark = b.source
    mark:ClearAllPoints()
    mark:SetPoint("RIGHT", count > 0 and b.ups or b.score, "LEFT", price and -9 - mark.count:GetStringWidth() or -6, 0)
end

-- a number box with a word in it while empty
local function numberBox(parent, width, hint, onSet)
    local box = S.field(parent, width)
    box:SetTextInsets(4, 4, 0, 0)
    box:SetJustifyH("CENTER")
    box:SetMaxLetters(5)
    box.hint = S.text(box, 10, C.muted)
    box.hint:SetPoint("CENTER")
    box.hint:SetText(hint)
    -- an emptied box or a lone minus is someone halfway through typing
    box:SetScript("OnTextChanged", function(self, user)
        local text = self:GetText()
        self.hint:SetShown(text == "")
        local n = tonumber(text)
        if user and (n or text == "") then
            onSet(n)
        end
    end)
    return box
end

-- A stat's row: its weight, then the cap where it stops counting. Only the
-- x takes the stat off.
local function weightRow(parent, onSet, onCap, onDrop)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(MID - 32, 28)
    r.label = S.text(r, 11, C.soft)
    r.label:SetPoint("LEFT")
    r.label:SetWidth(72)
    r.label:SetWordWrap(false)
    r.box = numberBox(r, 48, "", function(n)
        if n then
            onSet(r.key, n)
        end
    end)
    r.box:SetPoint("LEFT", 76, 0)
    r.cap = numberBox(r, 48, "cap", function(n)
        onCap(r.key, n)
    end)
    r.cap:SetPoint("LEFT", r.box, "RIGHT", 4, 0)
    r.cap:SetScript("OnEnter", function(self)
        if SPEEDS[r.key] then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Speed baseline", 1, 1, 1)
            GameTooltip:AddLine("Speed counts from this number, like in Pawn.", nil, nil, nil, true)
            GameTooltip:AddLine("With 2, a 1.5 weapon counts as -0.5 and a 3.5 weapon as 1.5.", nil, nil, nil, true)
            GameTooltip:AddLine("All speed rows share it. Empty counts from 0.", nil, nil, nil, true)
            GameTooltip:Show()
        end
    end)
    r.cap:SetScript("OnLeave", GameTooltip_Hide)
    local drop = S.close(r, function()
        onDrop(r.key)
    end)
    drop:SetScale(0.7)
    drop:SetPoint("RIGHT", -2, 0)
    return r
end

-- The planned piece over the list with its enchant picker on a line under
-- it. A piece the list has gets a real row, Source and columns and all.
-- Anything else, like a green or an empty slot, shows just its name and
-- paints again once it loads.
local function nowStrip(parent, again, onEnchant)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(88)
    S.fill(f, C.bar):SetAllPoints()
    local r = CreateFrame("Button", nil, f)
    r:SetPoint("TOPLEFT")
    r:SetPoint("TOPRIGHT")
    r:SetHeight(52)
    r.spec = {
        last = function(_, fs)
            fs:SetText(("%.1f"):format(f.value))
            fs:SetTextColor(unpack(C.muted))
        end,
        pills = function()
            return D.pillTexts(f.entry[2])
        end,
    }
    local plain = CreateFrame("Frame", nil, f)
    plain:SetAllPoints(r)
    plain:EnableMouse(true)
    plain:SetScript("OnEnter", function(self)
        pieceTip(self, f.entry)
    end)
    plain:SetScript("OnLeave", GameTooltip_Hide)
    D.itemHead(plain)
    plain.name:SetPoint("RIGHT", plain, "RIGHT", D.COLS.source - D.PAD, 0)
    plain.score = S.text(plain, 12, C.muted)
    plain.score:SetPoint("LEFT", plain, "RIGHT", D.COLS.last + D.PAD, 0)
    local caption = S.text(f, 11, C.soft)
    caption:SetPoint("LEFT", f, "TOPLEFT", 32, -70)
    local NONE = "No enchant"
    local names, byName, current = {}, {}, NONE
    local enchant = S.select(
        f,
        D.COLS.last - D.COLS.slot - 2 * D.PAD,
        names,
        function()
            return current
        end,
        function(name)
            onEnchant(byName[name])
        end,
        nil,
        function(tooltip, name)
            -- the scroll or item that puts it on, else the enchanter's formula
            local e = byName[name]
            if e and e.item ~= 0 then
                tooltip:SetItemByID(e.item)
            elseif e then
                tooltip:SetSpellByID(e.spell)
            else
                tooltip:SetText(name)
            end
        end
    )
    enchant:SetPoint("LEFT", caption, "RIGHT", 10, 0)
    local loading
    local function paintPlain(entry, value, slotName)
        local id = entry and entry[1]
        local name, _, quality
        if id then
            name, _, quality = C_Item.GetItemInfo(id)
            if not name and loading ~= id then
                loading = id
                Item:CreateFromItemID(id):ContinueOnItemLoad(function()
                    loading = nil
                    again()
                end)
            end
        end
        plain.icon:SetTexture(id and C_Item.GetItemIconByID(id))
        plain.frame:SetBackdropBorderColor(unpack(S.quality[quality or 1]))
        plain.name:SetText(name and "[" .. name .. "]" or id and "" or "Nothing in " .. slotName)
        plain.name:SetTextColor(unpack(name and S.quality[quality] or C.muted))
        D.layPills(plain, entry and D.pillTexts(entry[2]) or {}, D.room(plain))
        plain.score:SetText(("%.1f"):format(value))
    end
    -- entry is the piece and list holds the enchants that fit it, best first
    function f.Paint(entry, value, slotName, list)
        f.entry, f.value = entry, value
        local item = entry and D.byId[entry[1]]
        r:SetShown(item ~= nil)
        plain:SetShown(not item)
        if item then
            r.enchant = entry[3]
            D.paintRow(r, item)
        else
            paintPlain(entry, value, slotName)
        end
        wipe(names)
        wipe(byName)
        current = NONE
        names[1] = NONE
        for _, e in ipairs(list or {}) do
            if not byName[e.name] then
                names[#names + 1] = e.name
                byName[e.name] = e
            end
            if entry[3] == e.id then
                current = e.name
            end
        end
        local fits = list ~= nil and list[1] ~= nil
        enchant:SetShown(fits)
        caption:SetText(fits and "Enchant" or entry and "No enchant fits this piece" or "")
        enchant:Update()
    end
    return f
end

-- A box at the pointer that takes a number for an item, for the uses and
-- procs the stats leave out. Enter keeps it and an empty box drops it.
local function valueBox(parent, onValue)
    local f = S.panel("Frame", parent, C.bar, C.frame)
    f:SetSize(240, 64)
    f:SetFrameStrata("DIALOG")
    f:Hide()
    local title = S.text(f, 11, C.soft)
    title:SetPoint("TOPLEFT", 10, -10)
    title:SetPoint("RIGHT", -10, 0)
    title:SetWordWrap(false)
    local box = S.field(f, 220)
    box:SetPoint("BOTTOMLEFT", 10, 8)
    local id
    box:SetScript("OnEnterPressed", function(self)
        onValue(id, tonumber(self:GetText()))
        self:ClearFocus()
    end)
    box:HookScript("OnEditFocusLost", function()
        f:Hide()
    end)
    function f.Ask(item)
        id = item[1]
        title:SetText(("How many points is %s worth? Like 20"):format(item[2]))
        local value = SC.Extra(id)
        box:SetText(value and tostring(value) or "")
        local scale = UIParent:GetEffectiveScale()
        local x, y = GetCursorPosition()
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
        f:Show()
        box:SetFocus()
        box:HighlightText()
    end
    return f
end

-- the top row: the set, what it compares with, the plan's buttons and the
-- filters' reset
local function topBar(page, changed, onShare)
    S.label(page, "Set"):SetPoint("TOPLEFT", 16, -20)
    local picker = FG.BuildSetPicker(page, onShare)
    picker:SetPoint("TOPLEFT", 50, -11)
    local compareText = S.text(page, 11, C.muted)
    compareText:SetPoint("LEFT", picker, "RIGHT", 16, 0)
    local fromWorn = S.button(page, "Plan from worn gear", function()
        startPlan()
        changed(true)
    end, true)
    fromWorn:SetPoint("LEFT", compareText, "RIGHT", 12, 0)
    local best = S.button(page, "Fill best in slot", function()
        fillBest()
        changed(true)
    end, true)
    best:SetPoint("LEFT", fromWorn, "RIGHT", 6, 0)
    local drop = S.button(page, "Drop plan", function()
        FG.Set().worn = nil
        changed(true)
    end, true)
    drop:SetPoint("LEFT", best, "RIGHT", 6, 0)
    S.button(page, "Clear filters", function()
        FG.Set().filter = freshFilter()
        changed()
    end, true):SetPoint("TOPRIGHT", -16, -11)
    local rowLine = S.rule(page)
    rowLine:SetPoint("TOPLEFT", 1, -51)
    rowLine:SetPoint("TOPRIGHT", -1, -51)

    return function(set)
        picker.Update()
        local who = FG.SetOwner()
        compareText:SetText(
            set.worn and date("Compares with the plan from %d %b %H:%M.", set.worn.when)
                or who and ("Compares with the gear %s wore at logout."):format(who)
                or "Compares with the gear you wear now."
        )
        drop:SetShown(set.worn ~= nil)
    end
end

-- the finder's own filter column
local function filterColumn(scroll, changed)
    local p = FG.FilterColumn(scroll, getFilter, changed)
    p.y = S.title(p.side, "Filters")
    local gear = D.counts.gear
    local function group(text, values, key, labels, colors)
        return p:group(text, values, key, labels, gear[key], colors)
    end
    -- chips with no counts
    local function kinds(text, values, key, labels)
        local entries = {}
        for i, v in ipairs(values) do
            entries[i] = p:entry(labels and labels[v] or v, nil, key, v)
        end
        return p:chipGroup(text, entries)
    end
    group("Quality", { 2, 3, 4, 5 }, "q", D.QUALITY, S.quality)
    group("Source", D.SOURCE_ORDER, "source", D.SOURCE_LABELS)
    p:chipGroup(nil, {
        p:entry("Hide unknown source", nil, nil, "known"),
        p:entry("Only items in the game", nil, nil, "live"),
    })
    p:gearChips(gear)
    group("Armor", D.ARMOR, "armor")
    kinds("Raids", D.RAIDS, "raid", D.RAID_LABELS)
    p:words("Hide names with", "hideNames")
    p:range("Required level", "minReq", "maxReq", 1, 2)
    p:chipGroup(nil, { p:entry("Usable at my level", nil, nil, "usable") })
    -- these two show only what the set's class can use, so they go last
    -- where their height can change
    local off = kinds("Off hand", OFF_KINDS, "off", OFF_LABELS)
    local weapons = kinds("Weapon", D.WEAPONS, "wield", D.WEAPON_LABELS)
    p:done()
    scroll:SetScrollChild(p.side)
    local function classChips()
        local below = off:only(function(kind)
            return offFor(kind, classBit)
        end)
        local bottom = weapons:only(function(skill)
            return D.canWield(skill, classBit)
        end, below)
        p.side:SetHeight(-bottom)
    end
    return p, classChips
end

-- One line per weighted stat: what the character sheet shows now, and the
-- plan's total once it differs, with the cap after it.
local function totalLine(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(MID - 32, 18)
    r.label = S.text(r, 11, C.soft)
    r.label:SetPoint("LEFT")
    r.value = S.text(r, 11, C.text)
    r.value:SetPoint("RIGHT")
    r.value:SetJustifyH("RIGHT")
    return r
end

local function shownTotal(key, v)
    if SPEEDS[key] then
        return number(v)
    end
    return PERCENT[key] and ("%.1f%%"):format(v) or ("%d"):format(math.floor(v + 0.5))
end

-- The plan's pieces you don't wear yet, grouped by the dungeon that drops
-- them. Without AtlasLoot Forever, or for a piece no boss drops, the group
-- is its source, like Crafted. Biggest group first.
local function farmGroups(plan)
    local have, byName, groups = {}, {}, {}
    for _, e in SC.pieces(live()) do
        have[e[1]] = true
    end
    for _, e in SC.pieces(plan) do
        local id = e[1]
        if not have[id] then
            local item = D.byId[id]
            local place, boss = FG.DropPlace(id)
            local name = place or item and item.source and item.source.label or "Unknown source"
            local g = byName[name]
            if not g then
                g = { name = name }
                byName[name], groups[#groups + 1] = g, g
            end
            local itemName, quality
            if item then
                itemName, quality = item[2], item[3]
            else
                itemName, _, quality = C_Item.GetItemInfo(id)
            end
            g[#g + 1] = {
                name = itemName or ("item " .. id),
                quality = quality or 1,
                from = boss or item and item.sourceText,
            }
        end
    end
    table.sort(groups, function(a, b)
        if #a == #b then
            return a.name < b.name
        end
        return #a > #b
    end)
    return groups
end

-- a Where to farm line's pieces, with the boss or the source of each
local function farmTip(self)
    local g = self.group
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(g.name, 1, 1, 1)
    for _, p in ipairs(g) do
        local r, gr, b = unpack(S.quality[p.quality] or C.text)
        GameTooltip:AddDoubleLine(p.name, p.from or "", r, gr, b, unpack(C.soft))
    end
    GameTooltip:Show()
end

local function farmLine(parent)
    local r = totalLine(parent)
    r:EnableMouse(true)
    r:SetScript("OnEnter", farmTip)
    r:SetScript("OnLeave", GameTooltip_Hide)
    return r
end

-- The Presets picker: your saved presets, then Pawn's scales when Pawn is
-- on, then Save and Delete. Save asks for the name in a box that takes the
-- picker's place, like the set picker does.
local function presetPicker(parent, width, takePawn, changed)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width, 28)
    local names, pick, nameBox = {}, nil, nil
    pick = S.select(
        holder,
        width,
        {},
        function()
            return "Presets"
        end,
        nil,
        function(root)
            for _, name in ipairs(FG.PresetNames(names)) do
                root:CreateButton(name, function()
                    FG.LoadPreset(name)
                    FG.Print(("took the weights of %s."):format(name))
                    changed()
                end)
            end
            -- Pawn sorts its own scales first and heads each group. The list
            -- is nil before Pawn is done loading, which is long over by the
            -- time someone opens this.
            local sub = root:CreateButton("From Pawn")
            local scales = FG.PawnInstalled() and PawnGetAllScalesEx()
            if not scales then
                sub:CreateTitle("Install Pawn to use its scales here")
            else
                local header
                for _, scale in ipairs(scales) do
                    if scale.Header ~= header then
                        header = scale.Header
                        sub:CreateTitle(header)
                    end
                    sub:CreateButton(scale.LocalizedName, function()
                        takePawn(PawnGetScaleTag(scale.Name) or "")
                    end)
                end
            end
            root:CreateDivider()
            root:CreateButton("Save as preset", function()
                pick:Hide()
                nameBox:SetText(FG.SetName())
                nameBox:Show()
                nameBox:SetFocus()
                nameBox:HighlightText()
            end)
            if names[1] then
                local del = root:CreateButton("Delete a preset")
                for _, name in ipairs(names) do
                    del:CreateButton(name, function()
                        FG.DeletePreset(name)
                    end)
                end
            end
        end
    )
    pick:Update()
    pick:SetPoint("LEFT")

    nameBox = S.field(holder, width)
    nameBox:SetMaxLetters(24)
    nameBox:SetPoint("LEFT")
    nameBox:Hide()
    nameBox:SetScript("OnEnterPressed", function(self)
        local name = strtrim(self:GetText())
        if name ~= "" then
            FG.SavePreset(name)
            FG.Print(("saved the preset %s."):format(name))
        end
        self:ClearFocus()
    end)
    nameBox:HookScript("OnEditFocusLost", function(self)
        self:Hide()
        pick:Show()
    end)
    return holder
end

-- the slot buttons, each with its count of upgrades
local function slotColumn(box, changed)
    local y = S.title(box, "Slots")
    local buttons = {}
    for i in ipairs(slots) do
        buttons[i] = slotButton(box, i, function(n)
            FG.Set().slot = n
            changed()
        end)
        buttons[i]:SetPoint("TOPLEFT", 16, y)
        y = y - 34
    end
    box:SetHeight(-y + 12)
    return buttons
end

-- the weights, then the totals they make, the plan's stats and where to
-- farm the plan
local function weightsColumn(mid, changed, soon)
    local y = S.title(mid, "Stat weights")
    -- a Pawn string's weights into the set, true when it was one
    local function takePawn(text)
        local name, w = parsePawn(text)
        if name then
            FG.Set().weights = w
            FG.Print(("took the weights of %s."):format(name))
            changed()
        end
        return name
    end
    local paste = S.field(mid, MID - 32)
    paste:SetPoint("TOPLEFT", 16, y)
    local pasteHint = S.text(paste, 11, C.muted)
    pasteHint:SetPoint("LEFT", 10, 0)
    pasteHint:SetText("Paste a Pawn string or a set")
    paste:SetScript("OnTextChanged", function(self, user)
        local text = self:GetText()
        pasteHint:SetShown(text == "")
        if not user then
            return
        end
        if not takePawn(text) then
            local name, set = FG.ReadShare(text)
            if not name then
                return
            end
            FG.Print(("added the set %s."):format(FG.AddSet(name, set)))
            changed()
        end
        self:SetText("")
        self:ClearFocus()
    end)
    y = y - 34
    presetPicker(mid, MID - 32, takePawn, changed):SetPoint("TOPLEFT", 16, y)
    local weightsTop = y - 36

    -- a 0 stays so typing 0.5 keeps its row, nil takes the stat off
    local function setWeight(key, n)
        FG.Set().weights[key] = n
        soon()
    end
    local function setCap(key, n)
        local set = FG.Set()
        set.caps = set.caps or {}
        set.caps[key] = n
        soon()
    end
    local function setSecond(key, n)
        if SPEEDS[key] then
            setWeight("SpeedBase", n)
        else
            setCap(key, n)
        end
    end
    local rows, unused = {}, {}
    local add = S.select(mid, MID - 32, unused, function()
        return "Add a stat"
    end, function(text)
        for _, key in ipairs(WEIGHTS) do
            if label(key) == text then
                FG.Set().weights[key] = 1
            end
        end
        changed(true)
    end)
    local totalsLabel = S.label(mid, "Totals")
    local note = S.text(mid, 10, C.muted)
    note:SetWidth(MID - 32)
    note:SetText("Totals count the talents and buffs you have on now. With a plan, the second number is the plan's.")
    local gearLabel = S.label(mid, "Gear stats")
    local lines, gearLines = {}, {}
    local farmLabel = S.label(mid, "Where to farm")
    local farmHint = S.text(mid, 10, C.muted)
    farmHint:SetWidth(MID - 32)
    farmHint:SetText("Install AtlasLoot Forever to see which dungeon and boss drops each piece.")
    local farmLines = {}

    -- the n-th line of a pool at y, made on first use
    local function lineAt(group, n, at, name, value, color, make)
        local r = group[n] or (make or totalLine)(mid)
        group[n] = r
        r.label:SetText(name)
        r.value:SetText(value)
        r.value:SetTextColor(unpack(color or C.text))
        r:SetPoint("TOPLEFT", 16, at)
        r:Show()
        return at - 20
    end
    local function hideFrom(group, n)
        for i = n + 1, #group do
            group[i]:Hide()
        end
    end

    -- the weights in use in WEIGHTS order, then the picker for the rest,
    -- then a total for each
    local function paintWeights(set)
        local w, caps = set.weights, set.caps or {}
        local n, at = 0, weightsTop
        wipe(unused)
        for _, key in ipairs(WEIGHTS) do
            if w[key] then
                n = n + 1
                local r = rows[n]
                    or weightRow(mid, setWeight, setSecond, function(k)
                        setWeight(k, nil)
                        setCap(k, nil)
                    end)
                rows[n] = r
                r.key = key
                r.label:SetText(label(key))
                if not r.box:HasFocus() then
                    r.box:SetText(tostring(w[key]))
                end
                local speed = SPEEDS[key]
                local second = speed and w.SpeedBase or caps[key]
                r.cap.hint:SetText(speed and "base" or "cap")
                if not r.cap:HasFocus() then
                    r.cap:SetText(second and tostring(second) or "")
                end
                r:SetPoint("TOPLEFT", 16, at)
                r:Show()
                at = at - 32
            else
                unused[#unused + 1] = label(key)
            end
        end
        hideFrom(rows, n)
        add:SetPoint("TOPLEFT", 16, at - 4)
        add:Update()
        at = at - 48

        totalsLabel:SetShown(n > 0)
        note:SetShown(n > 0)
        totalsLabel:SetPoint("TOPLEFT", 16, at)
        at = at - 18
        for i = 1, n do
            local key = rows[i].key
            local nowText, plan = shownTotal(key, SC.now[key]), shownTotal(key, SC.totals[key])
            local text = plan == nowText and nowText or nowText .. "  >  " .. plan
            local over = caps[key] and SC.totals[key] > caps[key]
            at = lineAt(
                lines,
                i,
                at,
                label(key),
                caps[key] and ("%s / %s"):format(text, shownTotal(key, caps[key])) or text,
                over and C.gold
            )
        end
        hideFrom(lines, n)
        if n > 0 then
            note:SetPoint("TOPLEFT", 16, at - 6)
            at = at - 12 - note:GetStringHeight()
        end

        -- every stat the plan's pieces, enchants and set bonuses add up to,
        -- weighted or not
        at = at - 12
        gearLabel:SetText(set.worn and "Plan stats" or "Gear stats")
        gearLabel:SetPoint("TOPLEFT", 16, at)
        at = at - 18
        local shown = 0
        for _, key in ipairs(WEIGHTS) do
            local v = SC.gear[key]
            if v and math.abs(v) >= 0.05 then
                shown = shown + 1
                at = lineAt(gearLines, shown, at, label(key), shownTotal(key, v))
            end
        end
        hideFrom(gearLines, shown)
        gearLabel:SetShown(shown > 0)

        local groups = set.worn and farmGroups(set.worn) or {}
        farmLabel:SetShown(#groups > 0)
        farmHint:SetShown(#groups > 0 and not FG.DropsInstalled())
        if #groups > 0 then
            at = at - 12
            farmLabel:SetPoint("TOPLEFT", 16, at)
            at = at - 18
        end
        for i, g in ipairs(groups) do
            at = lineAt(farmLines, i, at, g.name, #g == 1 and "1 piece" or #g .. " pieces", nil, farmLine)
            farmLines[i].group = g
        end
        hideFrom(farmLines, #groups)
        if farmHint:IsShown() then
            farmHint:SetPoint("TOPLEFT", 16, at - 2)
            at = at - 8 - farmHint:GetStringHeight()
        end
        mid:SetHeight(-at + 24)
    end
    local function share(name)
        paste:SetText(FG.ShareText(name, FG.Set()))
        paste:SetFocus()
        paste:HighlightText()
        FG.Print("the set is in the paste box. Press Ctrl+C to copy it.")
    end
    return paintWeights, share
end

-- a column right of anchor and the frame that scrolls in it
local function boxColumn(page, anchor)
    local scroll = S.column(page, MID, anchor)
    local box = CreateFrame("Frame", nil, scroll)
    box:SetWidth(MID)
    scroll:SetScrollChild(box)
    return scroll, box
end

-- The page

function FG.BuildFinder(win)
    local page = CreateFrame("Frame", nil, win)
    local refresh

    -- A weight keystroke or a gear swap waits for the next ones. A swap
    -- fires once per slot, so the gear is read once at the end.
    local waiting, swapped
    local function soon()
        if waiting then
            return
        end
        waiting = true
        C_Timer.After(0.2, function()
            waiting = false
            if swapped then
                swapped = false
                FG.ReadGear(worn)
            end
            refresh(true)
        end)
    end

    function page.Build()
        local changed = function(keep)
            refresh(keep)
        end
        local sideScroll = S.column(page, SIDE)
        local filters, classChips = filterColumn(sideScroll, changed)
        -- the weights get a column of their own next to the filters, so
        -- they're in sight without scrolling past the slots
        local weightsScroll, weightsBox = boxColumn(page, sideScroll)
        local slotScroll, slotBox = boxColumn(page, weightsScroll)
        local paintWeights, share = weightsColumn(weightsBox, changed, soon)
        local buttons = slotColumn(slotBox, changed)
        local paintTop = topBar(page, changed, share)

        local listFrame = CreateFrame("Frame", nil, page)
        listFrame:SetPoint("TOPLEFT", slotScroll, "TOPRIGHT")
        listFrame:SetPoint("BOTTOMRIGHT", -1, 1)
        local ask = valueBox(page, function(id, n)
            local set = FG.Set()
            set.extra = set.extra or {}
            set.extra[id] = n
            refresh(true)
        end)
        -- the diff pills are made for the rows on screen only, once a refresh
        local serial, weights = 0, nil
        local list = FG.NewList(listFrame, {
            headers = {
                { "Item", 2 },
                { "Source", D.FROM },
                { "Slot", 5 },
                { "Speed", D.SPEED },
                { "Req", 7 },
                { "iLvl", 8 },
                { "Gain", "gain" },
            },
            sort = function()
                local f = getFilter()
                return f.sort, f.dir
            end,
            setSort = function(key, dir)
                local f = getFilter()
                f.sort, f.dir = key, dir
                refresh()
            end,
            last = function(item, fs)
                FG.PaintGain(fs, item.gain or 0)
            end,
            pills = function(item)
                if item.diffAt ~= serial then
                    item.diffAt, item.diff = serial, diffPills(item, weights)
                end
                return item.diff
            end,
            menu = function(owner, item)
                MenuUtil.CreateContextMenu(owner, function(_, root)
                    root:CreateTitle(item[2])
                    root:CreateButton("Put in plan", function()
                        putInPlan(FG.Set().slot or 1, item)
                        refresh(true)
                    end)
                    root:CreateButton("Give it a value", function()
                        ask.Ask(item)
                    end)
                end)
            end,
            top = 88,
        })
        local now = nowStrip(listFrame, function()
            refresh(true)
        end, function(enchant)
            local inv = slots[FG.Set().slot or 1].inv[1]
            planned()[inv][3] = enchant and enchant.id
            refresh(true)
        end)
        now:SetPoint("TOPLEFT", list.edge, "TOPLEFT")
        now:SetPoint("TOPRIGHT", list.edge, "TOPRIGHT")
        local shown = S.text(listFrame, 11, C.muted)
        shown:SetPoint("BOTTOMLEFT", 24, 13)
        local hint = S.text(listFrame, 11, C.muted)
        hint:SetPoint("BOTTOMRIGHT", -16, 13)
        hint:SetText("Right click plans, shift click links, ctrl click tries on")
        -- how many rows the list keeps, the best by gain. The far right
        -- end keeps them all.
        local rowsText = S.text(listFrame, 11, C.muted)
        local rows = S.slider(listFrame, 110, 5, MAX_ROWS, function(v)
            getFilter().rows = v < MAX_ROWS and v or nil
            refresh(true)
        end)
        rows:SetPoint("BOTTOMLEFT", 250, 11)
        rowsText:SetPoint("LEFT", rows, "RIGHT", 10, 0)
        -- a narrow window cuts the hint short insted of drawing it over the slider
        hint:SetPoint("BOTTOMLEFT", rows, "BOTTOMRIGHT", 66, 2)
        hint:SetJustifyH("RIGHT")
        hint:SetWordWrap(false)
        local empty = S.text(listFrame, 12, C.muted)
        empty:SetPoint("TOP", list.box, "TOP", 0, -60)

        -- set before each sort
        local sortKey, sortDir
        local function compare(a, b)
            -- the alternatives stay under the upgrades whatever the sort
            local au, bu = (a.gain or 0) >= UPGRADE, (b.gain or 0) >= UPGRADE
            if au ~= bu then
                return au
            end
            local av, bv = a[sortKey] or 0, b[sortKey] or 0
            if av == bv then
                return a[2] < b[2]
            end
            if sortDir == 1 then
                return av < bv
            end
            return av > bv
        end

        local function enchantsFor(inv, entry)
            return entry and SC.EnchantsFor(inv, entry[1])
        end

        local found, sourcesSeen = {}, nil
        -- the best pieces that aren't upgrades, at most FILL, best first
        local FILL, others = 5, {}
        local function byGain(a, b)
            return a.gain > b.gain
        end
        -- The best TOP pieces of every slot by gain, kept in the set so
        -- item tooltips can say so. Ids and gains by slot, best first.
        local TOP, topIds, topGains = 3, {}, {}
        for i in ipairs(SLOTS) do
            topIds[i], topGains[i] = {}, {}
        end
        local function keepTop(i, id, gain)
            local ids, gains = topIds[i], topGains[i]
            local at = #ids + 1
            while at > 1 and gains[at - 1] < gain do
                at = at - 1
            end
            if at <= TOP then
                table.insert(ids, at, id)
                table.insert(gains, at, gain)
                ids[TOP + 1], gains[TOP + 1] = nil, nil
            end
        end
        local function saveTop(set)
            set.top = set.top or {}
            wipe(set.top)
            for i, s in ipairs(slots) do
                for _, id in ipairs(topIds[i]) do
                    if not wornIds[id] then
                        set.top[id] = set.top[id] or s.name
                    end
                end
                wipe(topIds[i])
                wipe(topGains[i])
            end
        end
        local function keepBest(best, item)
            local at = #best + 1
            while at > 1 and best[at - 1].gain < item.gain do
                at = at - 1
            end
            if at <= FILL then
                table.insert(best, at, item)
                best[FILL + 1] = nil
            end
        end
        function refresh(keep)
            -- the window closed on this page leaves the page shown
            if not page:IsVisible() then
                return
            end
            local set, f = FG.Set(), getFilter()
            local w, picked = set.weights, set.slot or 1
            classSlots(f)
            if chipsFor ~= builtFor then
                chipsFor = builtFor
                classChips()
            end
            prepare()
            serial, weights = serial + 1, w
            wipe(found)
            wipe(others)
            -- the piece a slot compares against holds its own place in the
            -- top 3, so only better ones and the next best get named
            local gear = comparedGear()
            for i, s in ipairs(slots) do
                local e = gear[s.inv[1]]
                if e then
                    keepTop(i, e[1], 0)
                end
            end
            for _, item in ipairs(next(w) and candidates(pool) or {}) do
                for _, i in ipairs(FITS[item[5]]) do
                    local invs = invsFor(i, item)
                    local gain = invs and SC.Gain(item, invs) or 0
                    if invs then
                        keepTop(i, item[1], gain)
                    end
                    if gain >= UPGRADE then
                        counts[i] = counts[i] + 1
                    end
                    if i == picked and invs then
                        item.gain, item.vs = gain, invs
                        if gain >= UPGRADE then
                            found[#found + 1] = item
                        else
                            keepBest(others, item)
                        end
                    end
                end
            end
            saveTop(set)
            -- with few upgrades the next best fill up the list, so a slot
            -- that has its best piece still shows what else there is
            for _, item in ipairs(others) do
                if #found >= FILL then
                    break
                end
                found[#found + 1] = item
            end
            if f.rows and #found > f.rows then
                table.sort(found, byGain)
                for n = #found, f.rows + 1, -1 do
                    found[n] = nil
                end
            end
            rows:Set(f.rows or MAX_ROWS)
            rowsText:SetText(f.rows and ("Top %d"):format(f.rows) or "All rows")
            sortKey, sortDir = f.sort, f.dir
            table.sort(found, compare)
            list:Show(found, keep)
            list:Paint()

            for i, b in ipairs(buttons) do
                paintSlot(b, slots[i], gear[slots[i].inv[1]], base[i], counts[i], i == picked)
            end
            local s = slots[picked]
            local inv = s.inv[1]
            now.Paint(gear[inv], base[picked], s.name, enchantsFor(inv, gear[inv]))
            paintTop(set)
            -- drops and quests come in after the first open, and the quests
            -- bring their greens
            if sourcesSeen ~= D.sourcesRead then
                sourcesSeen = D.sourcesRead
                filters:recountAll()
            end
            filters:Paint()
            paintWeights(set)
            shown:SetText(("Upgrades for %s: %d"):format(s.name, counts[picked]))
            empty:SetText(
                next(w)
                        and ("Nothing beats %s in %s. Loosen a filter or change a weight."):format(
                            set.worn and "your plan" or "what you wear",
                            s.name
                        )
                    or "Pick a stat under Stat weights, or paste a Pawn string, to see upgrades."
            )
            empty:SetShown(#found == 0)
        end
    end

    function FG.FinderChanged(keep)
        if refresh then
            refresh(keep)
        end
    end

    -- Gear is read on show and after a swap, and the events only listen
    -- while the page shows. The sheet's numbers come back once combat ends.
    page:SetScript("OnShow", function(self)
        self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        FG.ReadGear(worn)
        FG.FinderChanged()
    end)
    page:SetScript("OnHide", function(self)
        self:UnregisterEvent("PLAYER_EQUIPMENT_CHANGED")
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    end)
    page:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" and not SC.sheetHidden then
            return
        end
        swapped = swapped or event == "PLAYER_EQUIPMENT_CHANGED"
        if refresh then
            soon()
        end
    end)
    return page
end
