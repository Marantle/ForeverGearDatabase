local _, FG = ...

-- The Changes page. What each new Forever build and each hotfix did to the
-- list, from History.lua, next to what your own scans saw in the server
-- log, newest first. Gain is the shown set's, the same as in the Upgrade
-- finder.

local S = FG.Skin
local C = S.color
local D = FG.D
local modeOf = FG.ModeOf

local SIDE = FG.FILTER_WIDTH
local WIDTH = 960
local DAY = 86400

local KINDS = { "added", "changed", "available", "gone" }
local BADGES = {
    added = { "Added", D.GREEN, C.dark },
    changed = { "Changed", C.gold, C.dark },
    available = { "Available", D.STATUS[FG.SERVER][2], C.dark },
    gone = { "Gone", D.RED, C.dark },
}
local KIND_LABELS = {}
for kind, badge in pairs(BADGES) do
    KIND_LABELS[kind] = badge[1]
end
-- History.lua's numbers for what happened and where it came from
local HISTORY_KINDS, HISTORY_FROM = { "added", "changed", "gone" }, { "build", "hotfix" }
local FROMS = { "hotfix", "build", "scan" }
local FROM_LABELS = { hotfix = "Hotfixes", build = "New builds", scan = "My scans" }
local FROM_SHORT = { hotfix = "Hotfix", build = "Build", scan = "Scan" }
local FROM_TIP = {
    hotfix = "A hotfix while %s was live",
    build = "Came with build %s",
    scan = "Your scan while %s was live",
}
local PARTS = { "gear", "recipe", "consumable" }
local PART_LABELS = { gear = "Gear", recipe = "Recipes", consumable = "Consumables" }
local SINCE = { "Any time", "Since marked seen", "Last 7 days", "Last 30 days" }
local SINCE_DAYS = { ["Last 7 days"] = 7, ["Last 30 days"] = 30 }
local ONLY = { "set", "wish", "worn" }
local ONLY_LABELS = { set = "Upgrades for my set", wish = "On my wishlist", worn = "What I wear" }

local function fresh()
    return { kind = {}, from = {}, part = {}, only = {}, since = SINCE[1], sort = "day", dir = -1 }
end
local filter = fresh()

-- Every change as { item, day, kind, from, text, build }, gathered on the
-- first show and topped up from the server log after that
local entries, counts = {}, { kind = {}, from = {}, part = {} }
local historyRead, logRead = false, 0
-- how many came in since Mark all seen
local unseen = 0
-- the newest change of each item, what a learned row repaints
local newest = {}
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

local function add(day, id, kind, from, text, name, quality)
    local item = itemOf(id, name, quality)
    local e = { item = item, day = day, kind = kind, from = from, text = text or "", build = buildAt(day) }
    e.search = (item[2] .. " " .. e.text):lower()
    entries[#entries + 1] = e
    if not newest[item] or newest[item].day < day then
        newest[item] = e
    end
    D.add(counts.kind, kind)
    D.add(counts.from, from)
    D.add(counts.part, modeOf(item))
    if day > ForeverGearDBSettings.changesSeen then
        unseen = unseen + 1
    end
end

-- true when something new came in
local function gather()
    local before = #entries
    if not historyRead then
        historyRead = true
        for _, h in ipairs(FG.HISTORY) do
            add(h[1], h[2], HISTORY_KINDS[h[3]], HISTORY_FROM[h[4]], h[5], h[6], h[7])
        end
    end
    local log = ForeverGearDBSettings.log
    for i = logRead + 1, #log do
        local e = log[i]
        add(e[1], e[2], e[3], "scan", e[4])
    end
    logRead = #log
    return #entries > before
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

-- Gains for the shown set, worked out again each time the page shows since
-- the set or its weights may have changed in the finder
local gains = {}
local function gainOf(e)
    return gains[e.item] or -math.huge
end
local function dayOf(e)
    return e.day
end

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
    gain = gainOf,
    day = dayOf,
}

-- set before each sort
local get

local function compare(a, b)
    local x, y = get(a), get(b)
    if x ~= y then
        if filter.dir == 1 then
            return x < y
        end
        return x > y
    end
    if a.day ~= b.day then
        return a.day > b.day
    end
    return a.item[1] < b.item[1]
end

function FG.BuildChanges(win, tab)
    local page = CreateFrame("Frame", nil, win)
    local refresh, filters
    local found, words, without, wornIds = {}, {}, {}, {}

    local function paintTab()
        tab:Set("Changes", unseen > 0 and unseen or nil)
    end

    local search = S.searchRow(page, WIDTH, "Search the changes, like a name, ilvl or fire res", function()
        refresh()
    end, function()
        filter = fresh()
        refresh()
    end)
    local sideScroll = S.column(page, SIDE)

    local listFrame = CreateFrame("Frame", nil, page)
    listFrame:SetPoint("TOPLEFT", sideScroll, "TOPRIGHT")
    listFrame:SetPoint("BOTTOMRIGHT", -1, 1)
    local list = FG.NewList(listFrame, {
        headers = {
            { "Item", 2 },
            { "Source", D.FROM },
            { "Slot", 5 },
            { "Build", "build" },
            { "From", "origin" },
            { "Gain", "gain" },
            { "Seen", "day" },
        },
        sort = function()
            return filter.sort, filter.dir
        end,
        setSort = function(key, dir)
            filter.sort, filter.dir = key, dir
            refresh()
        end,
        item = function(e)
            return e.item
        end,
        element = function(item)
            return newest[item]
        end,
        badge = function(e)
            return BADGES[e.kind]
        end,
        last = function() end,
        paint = function(button, e)
            -- worked out on the first paint, scrolling comes back to it
            if not e.note then
                e.note, e.noteColor = noteOf(e)
                e.when = date("%d %b %H:%M", e.day)
            end
            button.was:SetText(e.note)
            button.was:SetTextColor(unpack(e.noteColor))
            button.speed:SetText(e.build and e.build:match("(%d+)$") or "")
            button.req:SetText(FROM_SHORT[e.from])
            FG.PaintGain(button.ilvl, gains[e.item])
            button.last:SetText(e.when)
        end,
        tip = function(e)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(("%s %s"):format(BADGES[e.kind][1], date("%d %b %Y %H:%M", e.day)), 1, 0.82, 0)
            if e.build then
                GameTooltip:AddLine(FROM_TIP[e.from]:format(e.build), 0.6, 0.6, 0.6)
            end
            if e.text ~= "" then
                GameTooltip:AddLine(D.logText(e.text), 1, 1, 1, true)
            end
        end,
    })

    local shown = S.text(listFrame, 11, C.muted)
    shown:SetPoint("BOTTOMLEFT", 24, 13)
    S.button(listFrame, "Mark all seen", function()
        ForeverGearDBSettings.changesSeen = time()
        unseen = 0
        paintTab()
        refresh()
    end):SetPoint("BOTTOMRIGHT", -16, 5)
    local empty = S.text(listFrame, 12, C.muted)
    empty:SetPoint("TOP", list.box, "TOP", 0, -60)
    empty:SetText("Nothing matches. Loosen a filter or clear the search.")

    local function buildFilters()
        filters = FG.FilterColumn(sideScroll, function()
            return filter
        end, function()
            refresh()
        end)
        filters:group("Change", KINDS, "kind", KIND_LABELS, counts.kind)
        filters:group("From", FROMS, "from", FROM_LABELS, counts.from)
        filters:group("Part", PARTS, "part", PART_LABELS, counts.part)
        filters:select("since", SINCE, SIDE - 32, 0, filters:section("Show", 28))
        local only = {}
        for i, key in ipairs(ONLY) do
            only[i] = filters:entry(ONLY_LABELS[key], nil, "only", key)
        end
        filters:chipGroup("Only", only)
        filters:done()
        sideScroll:SetScrollChild(filters.side)
    end

    -- the ticked Only chips, any one of them will do
    local function onlyPasses(e)
        local only = filter.only
        if not next(only) then
            return true
        end
        local id = e.item[1]
        return only.set and (gains[e.item] or 0) >= FG.UPGRADE
            or only.wish and FG.Wished(id) ~= nil
            or only.worn and wornIds[id]
    end

    local function passes(e, after)
        local f = filter
        return e.day >= after
            and (not next(f.kind) or f.kind[e.kind])
            and (not next(f.from) or f.from[e.from])
            and (not next(f.part) or f.part[modeOf(e.item)])
            and onlyPasses(e)
            and D.searchMatches(e.search, words, without)
    end

    function refresh()
        if not page:IsVisible() then
            return
        end
        local days = SINCE_DAYS[filter.since]
        local after = filter.since == SINCE[2] and ForeverGearDBSettings.changesSeen + 1
            or days and time() - days * DAY
            or 0
        D.splitSearch(search:GetText(), words, without)
        wipe(found)
        for _, e in ipairs(entries) do
            if passes(e, after) then
                found[#found + 1] = e
            end
        end
        get = GET[filter.sort]
        table.sort(found, compare)
        list:Show(found)
        list:Paint()
        filters:Paint()
        empty:SetShown(#found == 0)
        shown:SetText(
            unseen > 0 and ("%d changes, %d new since you marked them seen"):format(#found, unseen)
                or ("%d changes"):format(#found)
        )
    end

    -- the tab's count when the window opens, before the page has shown
    function page.Count()
        ForeverGearDBSettings.changesSeen = ForeverGearDBSettings.changesSeen or time()
        if gather() and filters then
            filters:recountAll()
        end
        paintTab()
    end

    page:SetScript("OnShow", function()
        page.Count()
        if not filters then
            buildFilters()
        end
        FG.SetGains(newest, gains)
        wipe(wornIds)
        for slot = 1, 18 do
            local id = GetInventoryItemID("player", slot)
            if id then
                wornIds[id] = true
            end
        end
        refresh()
    end)
    return page
end
