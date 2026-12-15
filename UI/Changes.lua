local _, FG = ...

-- The Changes page. What each new Forever build and each hotfix did to the
-- list, from History.lua, next to what your own scans saw in the server
-- log, newest first. Gain is the shown set's, the same as in the Upgrade
-- finder.

local S = FG.Skin
local C = S.color
local D = FG.D
local L = FG.ChangeList
local modeOf = FG.ModeOf

local SIDE = FG.FILTER_WIDTH
local WIDTH = 960
local DAY = 86400

local KINDS = { "added", "changed", "available", "gone" }
local KIND_LABELS = {}
for kind, badge in pairs(L.BADGES) do
    KIND_LABELS[kind] = badge[1]
end
local FROMS = { "hotfix", "build", "scan" }
local FROM_LABELS = { hotfix = "Hotfixes", build = "New builds", scan = "My scans" }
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

local counts = { kind = {}, from = {}, part = {} }
-- how far into L.entries the counts go
local counted = 0
-- how many came in since Mark all seen
local unseen = 0

-- Gains for the shown set, worked out again each time the page shows since
-- the set or its weights may have changed in the finder
local gains = {}
local OWN = {
    gain = function(e)
        return gains[e.item] or -math.huge
    end,
}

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
    local list = FG.NewList(
        listFrame,
        L.spec({
            sort = function()
                return filter.sort, filter.dir
            end,
            setSort = function(key, dir)
                filter.sort, filter.dir = key, dir
                refresh()
            end,
        }, { "Gain", "gain" }, function(fs, e)
            FG.PaintGain(fs, gains[e.item])
        end)
    )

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
        for _, e in ipairs(L.entries) do
            if passes(e, after) then
                found[#found + 1] = e
            end
        end
        L.sort(found, filter.sort, filter.dir, OWN)
        list:Show(found)
        list:Paint()
        filters:Paint()
        empty:SetShown(#found == 0)
        shown:SetText(
            unseen > 0 and ("%d changes, %d new since you marked them seen"):format(#found, unseen)
                or ("%d changes"):format(#found)
        )
    end

    -- the tab's count when the window opens, before the page has shown.
    -- The News page may have gathered first, so this counts from where it
    -- left off, not from what gather says.
    function page.Count()
        ForeverGearDBSettings.changesSeen = ForeverGearDBSettings.changesSeen or time()
        L.gather()
        local entries = L.entries
        for i = counted + 1, #entries do
            local e = entries[i]
            D.add(counts.kind, e.kind)
            D.add(counts.from, e.from)
            D.add(counts.part, modeOf(e.item))
            if e.day > ForeverGearDBSettings.changesSeen then
                unseen = unseen + 1
            end
        end
        if #entries > counted and filters then
            filters:recountAll()
        end
        counted = #entries
        paintTab()
    end

    page:SetScript("OnShow", function()
        page.Count()
        if not filters then
            buildFilters()
        end
        FG.SetGains(L.newest, gains)
        FG.WornIds(wornIds)
        refresh()
    end)
    return page
end
