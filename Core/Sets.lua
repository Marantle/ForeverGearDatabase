local _, FG = ...

-- ForeverGearDBSettings.sets[character] is { active = name, list = sets by
-- name, class, className, gear }. A set holds the Upgrade finder's weights,
-- caps, filters and slot, and maybe a plan with values for uses and procs,
-- so Holy and Prot each keep theirs. The plan sits under worn, where saved
-- gear was before. The class comes in at login and the gear worn at logout,
-- so another character can open the sets for this one's class and gear.
-- view, on your own entry, is { who, name } while one of theirs shows.
local mine, me

local function blank()
    return { weights = {} }
end

-- read on first use, since the name isn't known before PLAYER_LOGIN
local function load()
    if not mine then
        local all = ForeverGearDBSettings.sets
        me = FG.Me()
        all[me] = all[me] or { active = "Main", list = { Main = blank() } }
        mine = all[me]
        local className, _, id = UnitClass("player")
        mine.className, mine.class = className, id
    end
    return mine
end

-- the entry whose set shows, the set's name and whose it is
local function owner()
    local m = load()
    local view = m.view
    local theirs = view and ForeverGearDBSettings.sets[view.who]
    if theirs and theirs.list[view.name] then
        return theirs, view.name, view.who
    end
    m.view = nil
    if not m.list[m.active] then
        m.active = next(m.list) or "Main"
        m.list[m.active] = m.list[m.active] or blank()
    end
    return m, m.active, me
end

function FG.Set()
    local entry, name = owner()
    return entry.list[name]
end

function FG.SetName()
    local _, name = owner()
    return name
end

local function firstName(who)
    return (strsplit(" ", who))
end

-- the owner's first name, nil for your own set
function FG.SetOwner()
    local _, _, who = owner()
    return who ~= me and firstName(who) or nil
end

-- what the picker shows, with the character's first name on their sets
function FG.SetLabel()
    local who = FG.SetOwner()
    return who and ("%s (%s)"):format(FG.SetName(), who) or FG.SetName()
end

-- the class bit of the character the set belongs to
function FG.SetClass()
    return bit.lshift(1, owner().class - 1)
end

-- the owner's level, as of their last logout for another character's set,
-- nil for one who hasn't logged out since this came in
function FG.SetLevel()
    local entry, _, who = owner()
    return who == me and UnitLevel("player") or entry.level
end

-- the gear the owner wore at their last logout, which only they write
local NONE = {}
function FG.SetGear()
    return owner().gear or NONE
end

function FG.ShowsSet(name, who)
    local _, showing, whose = owner()
    return showing == name and whose == who
end

-- own looks in your own sets, else in the owner's of the set showing
function FG.HasSet(name, own)
    return ((own and load()) or owner()).list[name] ~= nil
end

-- how many sets the owner has, the last one can't go
function FG.SetCount()
    local n = 0
    for _ in pairs(owner().list) do
        n = n + 1
    end
    return n
end

local function sortedNames(list, out)
    wipe(out)
    for name in pairs(list) do
        out[#out + 1] = name
    end
    table.sort(out)
    return out
end

-- fills out with your own set names in order, for the picker
function FG.SetNames(out)
    return sortedNames(load().list, out)
end

-- Your other characters that logged in since sets knew their class, as
-- { who, label, names } sorted by label, for the picker
function FG.OtherSets(out)
    load()
    wipe(out)
    for who, entry in pairs(ForeverGearDBSettings.sets) do
        if who ~= me and entry.class then
            out[#out + 1] = {
                who = who,
                label = ("%s (%s)"):format(firstName(who), entry.className),
                names = sortedNames(entry.list, {}),
            }
        end
    end
    table.sort(out, function(a, b)
        return a.label < b.label
    end)
    return out
end

-- who is nil for your own sets
function FG.UseSet(name, who)
    local m = load()
    if who and who ~= me then
        m.view = { who = who, name = name }
    else
        m.active, m.view = name, nil
    end
    FG.FinderChanged()
end

-- an empty set, or a copy of the one showing, always your own
function FG.NewSet(name, copy)
    load().list[name] = copy and CopyTable(FG.Set()) or blank()
    FG.UseSet(name)
end

-- A set read from shared text, under its own name or "Holy 2" when that's
-- taken
function FG.AddSet(name, set)
    local m, try, n = load(), name, 1
    while m.list[try] do
        n = n + 1
        try = name .. " " .. n
    end
    m.list[try] = set
    FG.UseSet(try)
    return try
end

function FG.RenameSet(name)
    local entry, old, who = owner()
    entry.list[name], entry.list[old] = entry.list[old], nil
    FG.UseSet(name, who)
end

-- the picker never offers this with one set left
function FG.DeleteSet()
    local entry, old, who = owner()
    entry.list[old] = nil
    if who == me then
        FG.UseSet(FG.SetNames({})[1])
    else
        FG.UseSet(load().active)
    end
end

-- Presets are weights and caps saved under a name for the whole account,
-- ForeverGearDBSettings.presets[name] = { weights, caps }. Loading one
-- copies it into the set showing, so changing the set leaves the preset be.
local function presets()
    ForeverGearDBSettings.presets = ForeverGearDBSettings.presets or {}
    return ForeverGearDBSettings.presets
end

function FG.PresetNames(out)
    return sortedNames(presets(), out)
end

-- a name already taken gets its preset replaced
function FG.SavePreset(name)
    local set = FG.Set()
    presets()[name] = { weights = CopyTable(set.weights), caps = set.caps and CopyTable(set.caps) }
end

function FG.LoadPreset(name)
    local p, set = presets()[name], FG.Set()
    set.weights = CopyTable(p.weights)
    set.caps = p.caps and CopyTable(p.caps)
end

function FG.DeletePreset(name)
    presets()[name] = nil
end

-- what's on now as inventory slot to { id, pill line, enchant }
function FG.ReadGear(out)
    wipe(out)
    for inv = 1, 18 do
        local link = GetInventoryItemLink("player", inv)
        if link then
            out[inv] = { GetInventoryItemID("player", inv), FG.StatLine(link), FG.Score.LinkEnchant(link) }
        end
    end
    return out
end

-- the class goes in at login, the gear and level at logout
local saver = CreateFrame("Frame")
saver:RegisterEvent("PLAYER_LOGIN")
saver:RegisterEvent("PLAYER_LOGOUT")
saver:SetScript("OnEvent", function(_, event)
    local m = load()
    if event == "PLAYER_LOGOUT" then
        m.gear, m.level = FG.ReadGear({}), UnitLevel("player")
    end
end)

-- The names of your sets whose plan holds the item, into out
local NO_PLAN = {}
function FG.SetsWith(id, out)
    wipe(out)
    for name, set in pairs(load().list) do
        for _, e in FG.Score.pieces(set.worn or NO_PLAN) do
            if e[1] == id then
                out[#out + 1] = name
                break
            end
        end
    end
    table.sort(out)
    return out
end

-- "Dungeon Bis (Trinket 1)" for each of your sets that had the item in a
-- slot's top 3 the last time the Upgrade finder showed it, into out
function FG.TopIn(id, out)
    wipe(out)
    for name, set in pairs(load().list) do
        local slot = set.top and set.top[id]
        if slot then
            out[#out + 1] = ("%s (%s)"):format(name, slot)
        end
    end
    table.sort(out)
    return out
end

-- Every item tooltip in the game, bags and links too, says which of your
-- sets plan it and which have it in their top 3
local holding, topping = {}, {}
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
    if not data.id then
        return
    end
    local names = FG.SetsWith(data.id, holding)
    if names[1] then
        tooltip:AddLine(
            (names[2] and "In your sets: " or "In your set: ") .. table.concat(names, ", "),
            1,
            0.82,
            0,
            true
        )
    end
    local tops = FG.TopIn(data.id, topping)
    if tops[1] then
        tooltip:AddLine("Top 3 in " .. table.concat(tops, ", "), 1, 0.82, 0, true)
    end
end)
