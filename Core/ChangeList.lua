local _, FG = ...

-- Every change to the list as { item, day, kind, from, text, build, version },
-- History.lua's on the first gather and the server log's after that. The
-- Changes and News pages both list them, the same row for the same change.

local D = FG.D
local C = FG.Skin.color

local L = { entries = {}, newest = {} }
FG.ChangeList = L

L.BADGES = {
    added = { "Added", D.GREEN, C.dark },
    changed = { "Changed", C.gold, C.dark },
    available = { "Available", D.STATUS[FG.SERVER][2], C.dark },
    gone = { "Gone", D.RED, C.dark },
}
-- History.lua's numbers for what happened and where it came from
local KINDS, FROM = { "added", "changed", "gone" }, { "build", "hotfix" }
local FROM_SHORT = { hotfix = "Hotfix", build = "Build", scan = "Scan" }
local FROM_TIP = {
    hotfix = "A hotfix while %s was live",
    build = "Came with build %s",
    scan = "Your scan while %s was live",
}

local historyRead, logRead = false, 0
-- rows for items no longer in the list, made from their history line
local gone = {}

local function itemOf(id, name, quality)
    local item = D.byId[id] or gone[id]
    if not item then
        item = { id, name or ("Item " .. id), quality or 1, 3, "", "", 0, 0, "" }
        item[13], item[14], item[15], item[D.SPEED], item[D.SPEC], item[FG.HOTFIX] = false, 0, "", 0, "", 0
        gone[id] = item
    end
    return item
end

-- FG.BUILDS is newest first, so the frist one out by that day was live
local function buildAt(day)
    for _, b in ipairs(FG.BUILDS) do
        if b[2] <= day then
            return b[1]
        end
    end
end

-- A History.lua row's kind, where it came from and the release it came in.
-- History.lua gets the version when a release is made, so a change with
-- none yet goes with the newest.
function L.decode(h)
    return KINDS[h[3]], FROM[h[4]], h[8] or FG.RELEASES[1][1]
end

local function add(day, id, kind, from, text, name, quality, version)
    local item = itemOf(id, name, quality)
    local e = {
        item = item,
        day = day,
        kind = kind,
        from = from,
        text = text or "",
        build = buildAt(day),
        version = version,
    }
    e.search = (item[2] .. " " .. e.text):lower()
    L.entries[#L.entries + 1] = e
    if not L.newest[item] or L.newest[item].day < day then
        L.newest[item] = e
    end
end

-- Reads what came in since the last call. The item rows have to be counted
-- first, so only an open window calls it.
function L.gather()
    if not historyRead then
        historyRead = true
        for _, h in ipairs(FG.HISTORY) do
            local kind, from, version = L.decode(h)
            add(h[1], h[2], kind, from, h[5], h[6], h[7], version)
        end
    end
    local log = ForeverGearDBSettings.log
    for i = logRead + 1, #log do
        local e = log[i]
        add(e[1], e[2], e[3], "scan", e[4])
    end
    logRead = #log
end

-- the old values in gold, or what a change with none says
local function noteOf(e)
    if e.text ~= "" then
        return D.logText(e.text), C.gold
    elseif e.kind == "gone" and e.from ~= "scan" then
        return "Left the list", C.muted
    elseif e.kind == "changed" then
        return "Old values not kept", C.muted
    end
    return D.LOG_TEXT[e.kind] or "", C.muted
end

local function dayOf(e)
    return e.day
end

-- the sort keys both pages have, a page adds its own
local GET = {
    [2] = function(e)
        return e.item[2]
    end,
    [D.FROM] = function(e)
        return e.item[D.FROM] or ""
    end,
    [5] = function(e)
        return e.item[5]
    end,
    build = dayOf,
    -- D.FROM is "from" already, the Source column's
    origin = function(e)
        return e.from
    end,
    day = dayOf,
}

-- set before each sort
local get, dir

-- newest first on a tie, then by item id so the order holds still
local function compare(a, b)
    local x, y = get(a), get(b)
    if x ~= y then
        if dir == 1 then
            return x < y
        end
        return x > y
    end
    if a.day ~= b.day then
        return a.day > b.day
    end
    return a.item[1] < b.item[1]
end

function L.sort(found, key, sortDir, own)
    get, dir = own[key] or GET[key], sortDir
    table.sort(found, compare)
end

-- The list spec both pages share, around the sort they hand in. The column
-- before Seen is the page's own, header { name, sort key } and fill(fs, e):
-- gain on Changes and where you keep it on News.
function L.spec(spec, header, fill)
    spec.headers = {
        { "Item", 2 },
        { "Source", D.FROM },
        { "Slot", 5 },
        { "Build", "build" },
        { "From", "origin" },
        header,
        { "Seen", "day" },
    }
    spec.item = function(e)
        return e.item
    end
    spec.element = function(item)
        return L.newest[item]
    end
    spec.badge = function(e)
        return L.BADGES[e.kind]
    end
    spec.last = function() end
    spec.paint = function(button, e)
        -- worked out on the first paint, scrolling comes back to it
        if not e.note then
            e.note, e.noteColor = noteOf(e)
            e.when = date("%d %b %H:%M", e.day)
        end
        button.was:SetText(e.note)
        button.was:SetTextColor(unpack(e.noteColor))
        button.speed:SetText(e.build and e.build:match("(%d+)$") or "")
        button.req:SetText(FROM_SHORT[e.from])
        fill(button.ilvl, e)
        button.last:SetText(e.when)
    end
    spec.tip = function(e)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(("%s %s"):format(L.BADGES[e.kind][1], date("%d %b %Y %H:%M", e.day)), 1, 0.82, 0)
        if e.build then
            GameTooltip:AddLine(FROM_TIP[e.from]:format(e.build), 0.6, 0.6, 0.6)
        end
        if e.version then
            GameTooltip:AddLine("In ForeverGearDB " .. e.version, 0.6, 0.6, 0.6)
        end
        if e.text ~= "" then
            GameTooltip:AddLine(D.logText(e.text), 1, 1, 1, true)
        end
    end
    return spec
end
