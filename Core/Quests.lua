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

local WEAPON_CLASS, ARMOR_CLASS = 2, 4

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
                local row = FG.GameRow(id, 3, GREEN)
                if row then
                    row.quest = true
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
