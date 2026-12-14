local _, FG = ...

-- The probe asks the server about item ids that neither the client files nor
-- the list can name, to catch gear and recipes the server turns on before a
-- patch ships them. Data/Probe.lua holds the ids, see tools/probe.py for
-- which. A stopped probe goes on from the same id next time, and one that got
-- through them all starts over. The client asks the server for any id, and
-- GET_ITEM_INFO_RECEIVED says whether it exists.
FG.PROBED = 6
local PER_TICK = 10
-- Asks stop going out while this many wait for an answer, and a server that
-- goes quiet this many seconds ends the probe, in case it throttles us.
local WAITING, QUIET = 50, 10

local run

-- The probe and its finds only show with the private dev addon loaded, so
-- a released copy never asks the server about unknown ids.
function FG.Dev()
    return C_AddOns.IsAddOnLoaded("ForeverGearDBDev")
end

-- Only the qualities the list has a name for get a row, a gray or an
-- heirloom find stays in chat and the saved finds.
local function listable(row)
    return row and FG.D.QUALITY[row[3]] and row
end

-- Saved finds are { time first seen, client build, row or nil }. Gear and
-- recipes get a row in the list until Items.lua has the item.
function FG.ApplyProbed()
    local probed = ForeverGearDBSettings.probed
    if not next(probed) then
        return
    end
    local rows = {}
    for _, e in pairs(probed) do
        if listable(e[3]) then
            e[3].seen = e[1]
            rows[#rows + 1] = e[3]
        end
    end
    FG.D.addMissing(rows)
end

function FG.Probing()
    return run ~= nil
end

local events = CreateFrame("Frame")

-- The last id the server had a chance to answer, so the next run starts
-- after it. An id still waiting at a stop gets asked again.
local function reached(r)
    local last = r.ids[math.min(r.n, #r.ids)] or 0
    for id in pairs(r.waiting) do
        last = math.min(last, id - 1)
    end
    return last
end

local function finish(quiet)
    local r = run
    run = nil
    r.all = r.n >= #r.ids and r.left == 0
    ForeverGearDBSettings.probedTo = not r.all and math.max(reached(r), r.from - 1) or nil
    r.ticker:Cancel()
    events:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
    r.done(r, quiet)
end

-- what came back as gear or a recipe joins the list in bunches, the way the
-- quest greens do. The bunch can land after the probe endded.
local function flush(added)
    for _, row in ipairs(added) do
        FG.AddRow(row)
    end
    wipe(added)
    FG.OnProbed()
end

local function found(id)
    local r = run
    local probed = ForeverGearDBSettings.probed
    local row = listable(FG.GameRow(id, FG.PROBED) or FG.RecipeRow(id, FG.PROBED))
    if not probed[id] then
        probed[id] = { time(), FG.ClientBuild(), row }
        r.new = r.new + 1
        local _, link = C_Item.GetItemInfo(id)
        FG.Print(("the probe found %s (%d)."):format(link or "an item", id))
    end
    local added = r.added
    if row and not FG.D.byId[id] then
        row.seen = probed[id][1]
        added[#added + 1] = row
        if #added == 1 then
            C_Timer.After(1, function()
                flush(added)
            end)
        end
    end
    r.found = r.found + 1
end

events:SetScript("OnEvent", function(_, _, id, success)
    local r = run
    if not r or not r.waiting[id] then
        return
    end
    r.waiting[id] = nil
    r.left = r.left - 1
    r.answered = r.answered + 1
    r.heard = GetTime()
    if success then
        found(id)
    end
end)

local function tick()
    local r = run
    local sent = 0
    while sent < PER_TICK and r.left < WAITING do
        r.n = r.n + 1
        local id = r.ids[r.n]
        if not id then
            break
        end
        sent = sent + 1
        -- an item the client has cached answers on the spot with no event
        if C_Item.GetItemInfo(id) then
            r.answered = r.answered + 1
            found(id)
        else
            r.waiting[id] = true
            r.left = r.left + 1
        end
    end
    r.asked = math.min(r.n, #r.ids)
    r.step(r)
    local silent = GetTime() - r.heard
    if r.n >= #r.ids then
        -- ids the server never answers would hold the end forever
        if r.left == 0 or silent > 5 then
            finish()
        end
    elseif r.left > 0 and silent > QUIET then
        finish(true)
    end
end

-- step(run) on every tick, done(run, quiet) at the end, quiet when the
-- server stopped answering. The run holds asked, answered, found, new and
-- total, from as the first id it asks and all once it got through the list.
function FG.Probe(step, done)
    local ids, byId = {}, FG.D.byId
    local after = ForeverGearDBSettings.probedTo or 0
    local list = FG.PROBE
    for k = 1, #list, 2 do
        for id = math.max(list[k], after + 1), list[k] + list[k + 1] - 1 do
            if not byId[id] then
                ids[#ids + 1] = id
            end
        end
    end
    run = {
        from = ids[1] or 0,
        ids = ids,
        total = #ids,
        n = 0,
        asked = 0,
        answered = 0,
        found = 0,
        new = 0,
        left = 0,
        waiting = {},
        added = {},
        heard = GetTime(),
        step = step,
        done = done,
    }
    events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    run.ticker = C_Timer.NewTicker(0.2, tick)
end

function FG.StopProbe()
    if run then
        finish()
    end
end

-- a running probe stops first, since the stop saves where it got to
function FG.ResetProbe()
    FG.StopProbe()
    ForeverGearDBSettings.probedTo = nil
end
