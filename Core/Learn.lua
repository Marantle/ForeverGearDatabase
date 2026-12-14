local _, FG = ...

-- The client files lack about 2000 items, so Items.lua fills them from Classic
-- Era. Once the server sends one we read its real stats here and keep them
-- in the settings, where tools/items.py picks them up for the next list.

-- GetItemStats keys in pill order. A third value turns rating into percent at
-- 60, the same numbers the generator uses. 0 means the units aren't known, so
-- the pill gets just the name.
local STATS = {
    { "ITEM_MOD_HEALTH_SHORT", "Health" },
    { "ITEM_MOD_MANA_SHORT", "Mana" },
    { "ITEM_MOD_STAMINA_SHORT", "Sta" },
    { "ITEM_MOD_STRENGTH_SHORT", "Str" },
    { "ITEM_MOD_AGILITY_SHORT", "Agi" },
    { "ITEM_MOD_INTELLECT_SHORT", "Int" },
    { "ITEM_MOD_SPIRIT_SHORT", "Spi" },
    { "ITEM_MOD_SPELL_POWER_SHORT", "SP" },
    { "ITEM_MOD_SPELL_HEALING_DONE_SHORT", "Healing" },
    { "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT", "SpellDmg" },
    { "ITEM_MOD_HOLY_DAMAGE_DONE_SHORT", "HolyDmg" },
    { "ITEM_MOD_FIRE_DAMAGE_DONE_SHORT", "FireDmg" },
    { "ITEM_MOD_NATURE_DAMAGE_DONE_SHORT", "NatureDmg" },
    { "ITEM_MOD_FROST_DAMAGE_DONE_SHORT", "FrostDmg" },
    { "ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT", "ShadowDmg" },
    { "ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT", "ArcaneDmg" },
    { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT", "Def" },
    { "ITEM_MOD_DODGE_RATING_SHORT", "Dodge", 12 },
    { "ITEM_MOD_PARRY_RATING_SHORT", "Parry", 15 },
    { "ITEM_MOD_BLOCK_RATING_SHORT", "Block", 5 },
    { "ITEM_MOD_BLOCK_VALUE_SHORT", "BlockVal" },
    { "ITEM_MOD_HIT_RATING_SHORT", "Hit", 10 },
    { "ITEM_MOD_EXPERTISE_RATING_SHORT", "Expertise", 10 },
    { "ITEM_MOD_CRIT_RATING_SHORT", "Crit", 14 },
    { "ITEM_MOD_HASTE_RATING_SHORT", "Haste", 0 },
    { "ITEM_MOD_ATTACK_POWER_SHORT", "AP" },
    { "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", "RAP" },
    { "ITEM_MOD_MANA_REGENERATION_SHORT", "Mp5" },
    { "ITEM_MOD_HEALTH_REGEN_SHORT", "Hp5" },
    { "ITEM_MOD_SPELL_PENETRATION_SHORT", "Pen" },
    { "RESISTANCE2_NAME", "FireRes" },
    { "RESISTANCE4_NAME", "FrostRes" },
    { "RESISTANCE1_NAME", "HolyRes" },
    { "RESISTANCE5_NAME", "ShadowRes" },
    { "RESISTANCE3_NAME", "NatureRes" },
    { "RESISTANCE6_NAME", "ArcaneRes" },
}

-- GetItemStats gives one armor number with the base armor in it, so only
-- gear of other types can show extra armor from a read
local BASE_ARMOR = { Cloth = true, Leather = true, Mail = true, Plate = true, Shield = true }
-- bare words the list puts at the end of a gear row's stat line, besides
-- Armor, which a read can tell on its own
local MARKS = { " Stealth ", " Thorns " }

-- the part of the window a row belongs to, by the type recipes and
-- consumables carry in place of an armor or weapon type
local MODE_OF = { Recipe = "recipe", Consumable = "consumable" }
function FG.ModeOf(item)
    return MODE_OF[item[6]] or "gear"
end

-- the status a scan gives a row whose list numbers the server contradicts,
-- and the one for a row the server sent nothing for
FG.SERVER, FG.HIDDEN = 4, 5
-- Items.lua's hotfix day and its flag for a name in another language. seen
-- is the newest of the hotfix day and the day a scan first saw a New from
-- server row's values.
FG.HOTFIX, FG.FOREIGN, FG.SEEN = 21, 22, "seen"

local function pills(stats)
    local out = {}
    for _, s in ipairs(STATS) do
        local v, rating = stats[s[1]], s[3]
        if v and v ~= 0 then
            if rating == 0 then
                out[#out + 1] = s[2]
            elseif rating then
                out[#out + 1] = ("+%s%% %s"):format((("%.1f"):format(v / rating):gsub("%.0$", "")), s[2])
            else
                out[#out + 1] = ("%+d %s"):format(v, s[2])
            end
        end
    end
    return table.concat(out, " ")
end

-- a format string like "Requires %s (%d)" as a pattern that catches its parts
local function patternOf(format)
    local p = format:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. p .. "$"
end

-- The game's own strings for the recipe tooltip lines, so other languages
-- read too. They aren't in the UI source, hence the English fallback.
local SKILL = patternOf(ITEM_MIN_SKILL or "Requires %s (%d)")
local REPUTATION = patternOf(ITEM_REQ_REPUTATION or "Requires %s - %s")
-- field 15 spells a reputation in English, so other clients skip that check
local english = GetLocale():sub(1, 2) == "en"

-- A recipe's skill rank and reputation from its tooltip. The first match is
-- the recipe's own, the item it makes comes further down.
function FG.RecipeNeeds(id)
    local data = C_TooltipInfo.GetItemByID(id)
    local skill, rep
    for _, line in ipairs(data and data.lines or {}) do
        local text = line.leftText or ""
        local _, rank = text:match(SKILL)
        skill = skill or tonumber(rank)
        local faction, standing = text:match(REPUTATION)
        if faction and not rep then
            rep = standing .. ", " .. faction
        end
    end
    return skill or 0, english and (rep or "") or nil
end

-- A consumable's effect, the tooltip's "Use:" lines without the "Use:". The
-- list compares only the numbers in it, since the generator words some lines
-- its onw way.
local USE = patternOf(ITEM_SPELL_TRIGGER_ONUSE .. " %s")
local function useText(id)
    local data = C_TooltipInfo.GetItemByID(id)
    local out = {}
    for _, line in ipairs(data and data.lines or {}) do
        out[#out + 1] = (line.leftText or ""):match(USE)
    end
    return table.concat(out, " ")
end

-- Food and drink end on a cooldown like "(1 |4Sec:Sec; Cooldown)", the |4
-- never gets filled in. The saved read keeps it so older reads still match.
local function tidy(text)
    return (text:gsub("%s*%([^()]*|4[^()]*%)", ""):gsub("%s+", " "))
end

local function numbers(text)
    local out = {}
    -- "1,350" is one number, and one ending a sentence keeps its full stop
    for n in text:gsub("(%d),(%d%d%d)", "%1%2"):gmatch("%d+%.?%d*") do
        out[#out + 1] = tonumber((n:gsub("%.$", "")))
    end
    return out
end

-- The server's numbers against the list's, less than one apart since the
-- client rounds a drink's 151.2 to 151. The server may add some at the end,
-- like the extra experience food gives a character below 60.
local function sameNumbers(read, list)
    local a, b = numbers(read), numbers(list)
    for i, v in ipairs(b) do
        if not a[i] or math.abs(a[i] - v) >= 1 then
            return false
        end
    end
    return true
end

-- the game's own build, like 1.60.1.71240, which the title bar shows too
local build
local function clientBuild()
    if not build then
        local version, number = GetBuildInfo()
        build = version .. "." .. number
    end
    return build
end
FG.ClientBuild = clientBuild

-- the pill line of any item link, like a green one that isn't in the list,
-- from its stats when the caller read them already
function FG.StatLine(link, stats)
    return pills(stats or C_Item.GetItemStats(link) or {})
end

-- builds look like 1.60.1.70888, the last part is enough to order them
local function newer(a, b)
    return tonumber(a:match("(%d+)$")) > tonumber(b:match("(%d+)$"))
end

-- Field 13 is true for a row still on Era or hotfix stats, and the build it
-- was read on once someone's client read it.
function FG.NeedsLearning(item)
    local from = item[13]
    return item[FG.FOREIGN]
        or FG.ModeOf(item) ~= "recipe" and (from == true or type(from) == "string" and from ~= clientBuild())
end

-- A pill line as stat to amount. Forever lists the damage half of healer gear
-- as SpellDmg, which Era's equip spells don't give us, and it dropped ranged
-- attack power, so neither counts as a change. Era's Hp5 isn't read either,
-- so against Era it doesn't count. tools/items.py does the same.
local function bag(line, era)
    local t = {}
    for v, name in line:gmatch(FG.STAT_PATTERN) do
        t[name] = v
    end
    t.RAP = nil
    if era then
        t.Hp5 = nil
    end
    if t.Healing then
        t.SpellDmg = nil
    end
    return t
end

local function sameStats(a, b, era)
    local x, y = bag(a, era), bag(b, era)
    for k, v in pairs(x) do
        if y[k] ~= v then
            return false
        end
    end
    for k in pairs(y) do
        if not x[k] then
            return false
        end
    end
    return true
end

-- e is build, name, quality, item level and the stat line. A row still on
-- its Era values turns Changed when the server's item differs. Only a level,
-- quality or name change gets a "was".
-- Any other row already held Forever numbers, so a server that disagrees
-- turns it New from server, with the list's old values as the "was". Returns
-- true when that just happened.
local function apply(item, e)
    -- the first scans wrote a minus stat as "+-1"
    e[5] = e[5]:gsub("%+%-", "-")
    -- the list's names are English, so other clients take the server's name
    -- without calling it a change, and so does a row whose name isn't yet
    local renamed = english and not item[FG.FOREIGN] and e[2] ~= item[2]
    local moved = renamed or e[3] ~= item[3] or e[4] ~= item[8]
    -- a recipe has the skill and reputation in place of stats, no reputation
    -- read means a client in another language
    local part = FG.ModeOf(item)
    local recipe = part == "recipe"
    local skill, rep = e[6] == item[16], e[7] == nil or e[7] == item[15]
    local same
    if recipe then
        same = skill and rep
    elseif part == "consumable" then
        -- a consumable's effect by its numbers. A ? in the list's means it
        -- didn't know them, and an empty read means the tooltip wasn't ready.
        same = e[5] == "" or item[9]:find("?", 1, true) or sameNumbers(e[5], item[9])
    else
        same = sameStats(e[5], item[9], item[13] == true)
    end
    local found
    -- e[9] marks an item that came back after the server sent nothing for
    -- it. That is news even when the list had it right, until the list is
    -- new enough to have the hotfix that brought it.
    local back = e[9] and item[FG.HOTFIX] == 0
    if item[13] == true and not back then
        if item[4] == 3 and moved then
            item[4] = 2
            local was = ("ilvl %d, req %d"):format(item[8], item[7])
            item[10] = renamed and item[2] .. ", " .. was or was
        elseif item[4] == 3 and not same then
            item[4] = 2
        end
    elseif (moved or not same or back) and item[4] ~= FG.SERVER then
        local was = {}
        if renamed then
            was[1] = item[2]
        end
        if e[4] ~= item[8] then
            was[#was + 1] = "ilvl " .. item[8]
        end
        if recipe then
            if not skill then
                was[#was + 1] = "skill " .. item[16]
            end
            if not rep then
                was[#was + 1] = item[15] ~= "" and item[15] or "no reputation"
            end
        elseif not same then
            was[#was + 1] = item[9] ~= "" and item[9] or "no stats"
        end
        item[4], item[10], found = FG.SERVER, table.concat(was, ", "), true
    end
    local line = e[5]
    if part == "consumable" then
        line = line ~= "" and tidy(line) or item[9]
    elseif part == "gear" then
        -- the read has no extra armor, stealth or thorns in its stat line so
        -- the list's marks stay
        local had = " " .. item[9] .. " "
        if e[10] or had:find(" Armor ", 1, true) then
            line = line .. " Armor"
        end
        for _, mark in ipairs(MARKS) do
            if had:find(mark, 1, true) then
                line = line .. mark:sub(1, -2)
            end
        end
    end
    item[2], item[3], item[8], item[9] = e[2], e[3], e[4], line
    if recipe then
        item[16], item[15] = e[6], e[7] or item[15]
    end
    item[FG.FOREIGN] = false
    if item[4] == FG.SERVER and e[8] and e[8] > (item.seen or 0) then
        item.seen = e[8]
    end
    -- false stays false, so the window doesn't read every Forever row again
    -- on each patch
    if item[13] ~= false then
        item[13] = e[1]
    end
    return found
end

-- At ADDON_LOADED, before the window counts or indexes anything. A list made
-- from a newer build than the saved read wins until the next scan.
-- The marks of rows a scan got nothing for hide them on this build only,
-- since a patch may turn the item on. They stay saved so the log knows the
-- item was gone when it answers.
function FG.ApplyLearned()
    local learned, missing = ForeverGearDBSettings.learned, ForeverGearDBSettings.missing
    for _, item in ipairs(FG.ITEMS) do
        -- a raid tier row brings its own seen day
        item.seen = item[FG.HOTFIX] ~= 0 and item[FG.HOTFIX] or item.seen
        local e = learned[item[1]]
        local from = item[13] == false and FG.BUILD or item[13]
        if e and (from == true or not newer(from, e[1])) then
            apply(item, e)
        end
        if missing[item[1]] == clientBuild() then
            FG.Hide(item)
        end
    end
end

-- The server log, scan to scan. An item's first read logs nothing, so only
-- what changes after that shows up.
local function log(id, kind, text)
    local t = ForeverGearDBSettings.log
    t[#t + 1] = { time(), id, kind, text }
end

local LOGGED = { { 2, "" }, { 3, "quality " }, { 4, "ilvl " }, { 5, "" }, { 6, "skill " }, { 7, "" } }
-- reads from before the recipe scan have no skill at all
local function value(v)
    return (v == nil or v == "") and "none" or v
end
local function changes(old, e)
    local out = {}
    for _, f in ipairs(LOGGED) do
        local a, b = old[f[1]], e[f[1]]
        if a ~= b then
            out[#out + 1] = ("%s%s to %s"):format(f[2], value(a), value(b))
        end
    end
    return table.concat(out, ", ")
end

-- a row the server sent nothing for, its own status comes back if it answers
function FG.Hide(item)
    if item[4] ~= FG.HIDDEN then
        item.shown, item[4] = item[4], FG.HIDDEN
    end
    local id, missing = item[1], ForeverGearDBSettings.missing
    if not missing[id] and ForeverGearDBSettings.learned[id] then
        log(id, "gone")
    end
    missing[id] = clientBuild()
end

-- two reads with the same name, quality, level, stats, skill and reputation
local function sameRead(a, b)
    for i = 2, 7 do
        if a[i] ~= b[i] then
            return false
        end
    end
    return true
end

-- An item the server never answers stays pending, so each scan starts a new
-- round that asks for it again. Only the newest ask's answer counts.
local pending, round = {}, 0
function FG.AskAgain()
    round = round + 1
end

-- The server says no to an item it doesn't have, and the game then drops the
-- load callback, so without this the row would wait on "Retrieving item
-- information" until the next scan. Its pending mark stays so painting the
-- row doesn't ask again. Listens only while the window is open, an auction
-- scan fires this for thousands of items.
local refusals = CreateFrame("Frame")
refusals:SetScript("OnEvent", function(_, _, id, success)
    local item = not success and FG.D.byId[id]
    if item and pending[item] then
        FG.Hide(item)
        FG.OnGone(item)
    end
end)
function FG.WatchRefusals(on)
    if on then
        refusals:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    else
        refusals:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
    end
end

-- done(item, found) runs once the row holds the server's numbers
function FG.Learn(item, done)
    if pending[item] == round then
        return
    end
    pending[item] = round
    local mine = round
    local part = FG.ModeOf(item)
    local function read()
        local name, link, quality, level = C_Item.GetItemInfo(item[1])
        -- only gear has stats. A consumable has its effect there instead.
        local stats = link and {}
        if link and part == "gear" then
            stats = C_Item.GetItemStats(link)
        end
        if not stats then
            return
        end
        local e = { clientBuild(), name, quality, level, part == "consumable" and useText(item[1]) or pills(stats) }
        if part == "recipe" then
            e[6], e[7] = FG.RecipeNeeds(item[1])
        end
        -- Field 8 is the day these values were first seen. Hotfixes keep the
        -- build number, so this is the only hint of when Forever changed one.
        local old = ForeverGearDBSettings.learned[item[1]]
        local same = old and sameRead(old, e)
        local back = ForeverGearDBSettings.missing[item[1]] ~= nil
        e[8] = same and not back and old[8] or time()
        e[9] = back or old and old[9] or nil
        e[10] = not BASE_ARMOR[item[6]] and (stats.RESISTANCE0_NAME or 0) > 0 or nil
        if back then
            log(item[1], "available")
        end
        -- 0.8.0 read most consumables before their spell, so those empty
        -- reads don't count as the first
        if old and not same and not (part == "consumable" and old[5] == "") then
            log(item[1], "changed", changes(old, e))
        end
        ForeverGearDBSettings.learned[item[1]] = e
        ForeverGearDBSettings.missing[item[1]] = nil
        if item[4] == FG.HIDDEN then
            item[4] = item.shown
        end
        done(item, apply(item, e))
    end
    Item:CreateFromItemID(item[1]):ContinueOnItemLoad(function()
        if pending[item] ~= mine then
            return
        end
        pending[item] = nil
        -- the tooltip's Use: line stays out until the spell has loaded too
        local spell = part == "consumable" and select(2, C_Item.GetItemSpell(item[1]))
        if spell then
            Spell:CreateFromSpellID(spell):ContinueOnSpellLoad(read)
        else
            read()
        end
    end)
end
