local _, FG = ...

-- Boss drops come from AtlasLoot Forever's loot tables when it's installed.
-- They load on demand, so they're read on the first open of the window and
-- never at login.
local CORE, MODULE = "AtlasLootClassic", "AtlasLootClassic_DungeonsAndRaids"
local PVP_MODULE = "AtlasLootClassic_PvP"

-- item id to { "Ragnaros, Molten Core", instance key, boss index, instance,
-- boss } for the first boss that drops it, shared by all its loot, and how
-- many other bosses drop it too
local drops, more = {}, {}
-- item ids on AtlasLoot's PvP pages
local pvp = {}
local asked

-- text without its icons and colour codes, like AtlasLoot's instance names
-- or a price with the game's coins
local function plain(name)
    return strtrim((name:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
end
FG.Plain = plain

-- A page lists an item once per difficullty, so its item ids go into one
-- set before they count.
local function idsOf(page)
    local ids = {}
    for diff, loot in pairs(page) do
        if type(diff) == "number" then
            for _, entry in ipairs(loot) do
                if type(entry[2]) == "number" then
                    ids[entry[2]] = true
                end
            end
        end
    end
    return ids
end

-- the module's Classic instances, since the TBC tables load too and the
-- module keeps its functions in the same table
local function instances(module, each)
    for key, instance in pairs(AtlasLoot.ItemDB:Get(module)) do
        if type(instance) == "table" and instance.items and instance.gameVersion == AtlasLoot.CLASSIC_VERSION_NUM then
            each(key, instance)
        end
    end
end

local function readBoss(boss, from)
    for id in pairs(idsOf(boss)) do
        if drops[id] then
            more[id] = (more[id] or 0) + 1
        else
            drops[id] = from
        end
    end
end

local function read()
    instances(MODULE, function(key, instance)
        -- many pages and bosses have no name of their own, so the getters
        -- take it from the map or the faction like AtlasLoot's window does
        local place = plain(instance:GetName(true))
        for index, boss in ipairs(instance.items) do
            local name = plain(instance:GetNameForItemTable(index, true))
            readBoss(boss, { name .. ", " .. place, key, index, place, name })
        end
    end)
end

local function readPvP()
    instances(PVP_MODULE, function(_, instance)
        for _, page in ipairs(instance.items) do
            for id in pairs(idsOf(page)) do
                pvp[id] = true
            end
        end
    end)
end

function FG.DropsInstalled()
    return C_AddOns.IsAddOnLoaded(CORE)
end

-- Once per session, done runs when each module's tables are in. The PvP
-- one only marks the gear the list knows no rank for.
function FG.ReadDrops(done)
    if asked or not FG.DropsInstalled() then
        return
    end
    asked = true
    AtlasLoot.Loader:LoadModule(MODULE, function()
        read()
        done()
    end)
    if C_AddOns.DoesAddOnExist(PVP_MODULE) and C_AddOns.GetAddOnEnableState(PVP_MODULE, UnitName("player")) > 0 then
        AtlasLoot.Loader:LoadModule(PVP_MODULE, function()
            readPvP()
            done()
        end)
    end
end

-- true when an AtlasLoot PvP page lists the item
function FG.AtlasPvP(id)
    return pvp[id] == true
end

-- "Ragnaros, Molten Core" or nil
function FG.Drop(id)
    local d = drops[id]
    return d and FG.AndMore(d[1], more[id])
end

-- AtlasLoot's key for the instance that drops it, like "MoltenCore"
function FG.DropKey(id)
    local d = drops[id]
    return d and d[2]
end

-- the instance and the boss that drop it, nil when none does
function FG.DropPlace(id)
    local d = drops[id]
    if d then
        return d[4], d[5]
    end
end

-- AtlasLoot's window on the boss, picked the same way its own window picks
-- the boss of the zone you stand in
function FG.OpenDrop(id)
    local d = drops[id]
    local frame = AtlasLoot.GUI.frame
    frame:Show()
    frame.moduleSelect:SetSelected(MODULE)
    frame.subCatSelect:SetSelected(d[2])
    frame.boss:SetSelected(d[3])
end
