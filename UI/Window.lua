local _, FG = ...

local S = FG.Skin
local C = S.color
local D = FG.D
local ITEMS = FG.ITEMS
local modeOf = FG.ModeOf
local QUALITY, STATUS, counts = D.QUALITY, D.STATUS, D.counts
local SPEED, LOCK, TIER, SPEC, FROM = D.SPEED, D.LOCK, D.TIER, D.SPEC, D.FROM
local SOURCE_ORDER, EMPTY = D.SOURCE_ORDER, D.EMPTY
local SHOWN = FG.SHOWN
-- the Healing chip's name. The pills still say Healing.
local CHIP_NAME = { Healing = "Heal>Dmg" }
local SET, SEEN = FG.SET, FG.SEEN
-- the window's parts: the mode, its chip and what the count calls its rows
local MODES = {
    { "gear", "Gear", "items" },
    { "recipe", "Recipes", "recipes" },
    { "consumable", "Consumables", "consumables" },
}
local NOUN = {}
for _, m in ipairs(MODES) do
    NOUN[m[1]] = m[3]
end
local WIDTH, HEIGHT = 960, 740
local SIDE = FG.FILTER_WIDTH

local GROUP = {
    [D.ONE_HAND] = { ["One-Hand"] = true, ["Main Hand"] = true },
    [D.MELEE] = {
        Axe = true,
        Dagger = true,
        ["Fist Weapon"] = true,
        Mace = true,
        Polearm = true,
        Staff = true,
        Sword = true,
    },
    [D.RANGED] = { Bow = true, Crossbow = true, Gun = true, Thrown = true },
}
local function picked(choice, value)
    return choice == "Any" or choice == value or (GROUP[choice] and GROUP[choice][value]) or false
end

local TIERS = { "t0", "t0.5", "t1", "t2", "t2.5", "t3", "hyjal" }
local CLASSES = { "Any", "Warrior", "Paladin", "Hunter", "Rogue", "Priest", "Shaman", "Mage", "Warlock", "Druid" }

-- Clear filters keeps the mode, gear, recipes or consumables
local filter = { mode = "gear" }
local function resetFilter()
    filter.q = { true, true, true, true, true }
    -- Hidden starts off
    filter.st = { true, true, true, true, false, true }
    filter.prof = {}
    filter.spec = {}
    filter.kinds = {}
    filter.usable = nil
    filter.wish = nil
    filter.minSkill = nil
    filter.maxSkill = nil
    filter.need = {}
    filter.slot = "Any"
    filter.kind = "Any"
    filter.class = "Any"
    filter.locked = nil
    filter.anySet = nil
    filter.tier = {}
    filter.bind = {}
    filter.pvp = {}
    filter.myRank = nil
    filter.rep = {}
    filter.raidTier = {}
    filter.source = {}
    filter.minIlvl = nil
    filter.maxIlvl = nil
    filter.minReq = EMPTY.minReq
    filter.maxReq = EMPTY.maxReq
    filter.minSpeed = nil
    filter.maxSpeed = nil
    filter.sort = 7
    filter.dir = 1
end
resetFilter()

-- set further down since the widgets call them. stale is a list refresh
-- skipped while the other page showed.
local refresh, refreshList, stale

-- Frame and title bar

local win = S.panel("Frame", UIParent, C.bg, C.frame)
win:SetSize(WIDTH, HEIGHT)
win:SetPoint("CENTER")
win:SetFrameStrata("HIGH")
win:SetMovable(true)
win:SetClampedToScreen(true)
win:EnableMouse(true)
win:Hide()
_G.ForeverGearDBWindow = win
tinsert(UISpecialFrames, "ForeverGearDBWindow")

local bar = CreateFrame("Frame", nil, win)
bar:SetPoint("TOPLEFT", 1, -1)
bar:SetPoint("TOPRIGHT", -1, -1)
bar:SetHeight(44)
bar:EnableMouse(true)
bar:RegisterForDrag("LeftButton")
bar:SetScript("OnDragStart", function()
    win:StartMoving()
end)
bar:SetScript("OnDragStop", function()
    win:StopMovingOrSizing()
end)
S.fill(bar, C.bar):SetAllPoints()
local barLine = S.rule(bar)
barLine:SetPoint("BOTTOMLEFT")
barLine:SetPoint("BOTTOMRIGHT")

local title = S.text(bar, 17, C.gold)
title:SetPoint("LEFT", 16, 0)
title:SetText("Forever Gear Database")

local closeButton = S.close(bar, function()
    win:Hide()
end)
closeButton:SetPoint("RIGHT", -10, 0)
local helpButton = FG.HelpButton(bar, win)
helpButton:SetPoint("RIGHT", closeButton, "LEFT", -4, 0)
-- up here since the footer ran out of room for it
local build = S.text(bar, 11, C.muted)
build:SetPoint("RIGHT", helpButton, "LEFT", -12, 0)
build:SetText(("Game %s, ForeverGearDB %s on %s"):format(FG.ClientBuild(), FG.VERSION, FG.BUILD))

-- The pages under the title bar. The Upgrade finder is wider for its slot
-- column, so the window grows while it shows.
local page = CreateFrame("Frame", nil, win)
page:SetPoint("TOPLEFT", 0, -45)
page:SetPoint("BOTTOMRIGHT")
-- the item list, the Upgrade finder, the Changes and the News page, by tab
local pages, shownPage = { page }, 1
local tabs = {}
local function showPage(which)
    shownPage = which
    -- wide first, as the rows fit their names and pills to the width they
    -- have when the page shows
    win:SetWidth(WIDTH + (which == 2 and FG.FINDER_EXTRA or 0))
    for i, p in ipairs(pages) do
        p:SetShown(i == which)
        tabs[i]:SetOn(i == which)
    end
    if stale and which == 1 then
        refreshList(true)
    end
end
for i, name in ipairs({ "Item database", "Upgrade finder", "Changes", "News" }) do
    local b = S.chip(bar, function()
        showPage(i)
    end)
    b:Set(name)
    b:SetPoint("LEFT", tabs[i - 1] or title, "RIGHT", i > 1 and 4 or 20, 0)
    tabs[i] = b
end
-- four tabs leave the build line little room, so it cuts off before them
build:SetPoint("LEFT", tabs[#tabs], "RIGHT", 12, 0)
build:SetJustifyH("RIGHT")
build:SetWordWrap(false)

-- Search row

local search = S.searchRow(
    page,
    WIDTH,
    "Search name, slot, armor, stat or reputation, like mail stamina defense. Put - before a word to hide it",
    function()
        refreshList()
    end,
    function()
        resetFilter()
        refresh()
    end
)

-- Sidebar

-- the gear and recipes switch stays put over the filters
local modeBar = CreateFrame("Frame", nil, page)
modeBar:SetPoint("TOPLEFT", 1, -52)
modeBar:SetSize(SIDE, 50)
local modeLine = S.rule(modeBar)
modeLine:SetPoint("BOTTOMLEFT")
modeLine:SetPoint("BOTTOMRIGHT")

local sideScroll = S.scroll(page)
sideScroll:SetPoint("TOPLEFT", modeBar, "BOTTOMLEFT")
sideScroll:SetPoint("BOTTOMLEFT", 1, 1)
sideScroll:SetWidth(SIDE)
local sideLine = S.rule(page, true)
sideLine:SetPoint("TOPRIGHT", modeBar)
sideLine:SetPoint("BOTTOMRIGHT", sideScroll)

local function getFilter()
    return filter
end

-- each mode has its own filter column, built on the first open
local panels = {}
local modeChips = {}

-- the wishlist chip of each column, counted again whenever a star changes
local WISH, wishChips, wishCount = "On my wishlist", {}, {}

-- every count chip, again after a scan or once drops and quests come in,
-- since the quests bring green rows of their own
local function recountChips()
    for _, p in pairs(panels) do
        p:recountAll()
    end
    for _, b in ipairs(modeChips) do
        b:Set(b.mode[2], counts[b.mode[1]].all)
    end
end

local function countSources()
    D.countSources()
    recountChips()
end

-- the Quality, Status and wishlist chips every column starts with
local function columnTop(p, mode, low, high)
    local c = counts[mode]
    local quality = {}
    for q = low, high do
        quality[#quality + 1] = p:entry(QUALITY[q], c.q[q] or 0, "q", q, S.quality[q])
    end
    p:chipGroup("Quality", quality, c.q)
    local status = {}
    for s, info in ipairs(STATUS) do
        if s ~= FG.PROBED or FG.Dev() then
            status[#status + 1] = p:entry(info[1], c.st[s] or 0, "st", s)
        end
    end
    p:chipGroup("Status", status, c.st)
    wishChips[mode] = p:chipGroup(nil, { p:entry(WISH, 0, nil, "wish") })[1]
end

-- an item dropped from the list since it was starred has no row to count
local function countWishes()
    wipe(wishCount)
    for id in pairs(FG.Wishes()) do
        local item = D.byId[id]
        if item then
            D.add(wishCount, modeOf(item))
        end
    end
    for mode, b in pairs(wishChips) do
        b:Set(WISH, wishCount[mode] or 0)
    end
end

-- under Required level in the gear and consumable columns
local function usableChip(p)
    p:chipGroup(nil, { p:entry("Usable at my level", nil, nil, "usable") })
end

local function changed()
    refresh()
end

-- everything in the filter column that shows a count, on the first open
local function buildFilters()
    D.countItems()

    for _, m in ipairs(MODES) do
        local b = S.chip(modeBar, function()
            filter.mode = m[1]
            refresh()
        end)
        b.mode = m
        b:Set(m[2], counts[m[1]].all)
        b.get = function()
            return filter.mode == m[1]
        end
        modeChips[#modeChips + 1] = b
    end
    -- three chips may need two lines, so the filters start below them
    modeBar:SetHeight(S.flow(modeChips, modeBar, 16, -12, SIDE - 32) + 24)

    local half = FG.FILTER_HALF
    local p = FG.FilterColumn(sideScroll, getFilter, changed)
    panels.gear = p
    columnTop(p, "gear", 2, 5)
    p:heading("Type", half + 8)
    local top = p:section("Class", 28)
    p:select("class", CLASSES, half, 0, top)
    p:select("kind", D.TYPES, half, half + 8, top)

    -- with class on Any this keeps every class-locked item
    p:chipGroup(nil, { p:entry("Made for this class only", counts.gear.lock, nil, "locked") })
    p:select("slot", D.SLOTS, SIDE - 32, 0, p:section("Slot", 28))

    local sets = { p:entry("Any set", counts.gear.set, nil, "anySet") }
    for _, t in ipairs(TIERS) do
        sets[#sets + 1] = p:entry(t == "hyjal" and "Hyjal" or t:upper(), counts.gear.tier[t] or 0, "tier", t)
    end
    p:chipGroup("Set", sets)

    p:gearChips(counts.gear)
    p:group("Source", SOURCE_ORDER, "source", D.SOURCE_LABELS, counts.gear.source)
    countSources()

    p:range("Required level", "minReq", "maxReq", 1, 2)
    p:range("Item level", "minIlvl", "maxIlvl", 1, 3)
    p:range("Weapon speed", "minSpeed", "maxSpeed", 1000, 4)
    usableChip(p)

    local stats = {}
    -- Healer gear has Healing with a smaller Spell Dmg beside it, so the one
    -- Heal>Dmg chip finds it and Spell Dmg gets none
    for _, key in ipairs(D.STATS) do
        if key ~= "SpellDmg" then
            stats[#stats + 1] = p:entry(CHIP_NAME[key] or SHOWN[key] or key, nil, "need", key)
        end
    end
    p:chipGroup("Has every stat", stats)
    p:done()

    p = FG.FilterColumn(sideScroll, getFilter, changed)
    panels.recipe = p
    columnTop(p, "recipe", 1, 5)
    local professions = {}
    for _, name in ipairs(D.PROFESSIONS) do
        professions[#professions + 1] = p:entry(name, counts.recipe.prof[name], "prof", name)
    end
    p:chipGroup("Profession", professions)
    local specs = {}
    for _, s in ipairs(D.SPECS) do
        specs[#specs + 1] = p:entry(s, counts.recipe.spec[s], "spec", s)
    end
    p:chipGroup("Specialization", specs)
    p:range("Required skill", "minSkill", "maxSkill", 1, 3)
    p:range("Required level", "minReq", "maxReq", 1, 2)
    p:done()

    p = FG.FilterColumn(sideScroll, getFilter, changed)
    panels.consumable = p
    columnTop(p, "consumable", 1, 4)
    local kinds = {}
    for _, k in ipairs(D.KINDS) do
        kinds[#kinds + 1] = p:entry(k, counts.consumable.kind[k], "kinds", k)
    end
    p:chipGroup("Kind", kinds)
    p:range("Required level", "minReq", "maxReq", 1, 2)
    usableChip(p)
    p:done()
    for _, panel in pairs(panels) do
        panel.side:Hide()
    end
    countWishes()
    pages[2].Build()
end

-- The list

local listFrame = CreateFrame("Frame", nil, page)
listFrame:SetPoint("TOPLEFT", modeBar, "TOPRIGHT", 0, 0)
listFrame:SetPoint("BOTTOMRIGHT", -1, 1)

local list = FG.NewList(listFrame, {
    headers = {
        { "Item", 2 },
        { "Source", FROM },
        -- the two columns that read differently for recipes and consumables
        { "Slot", 5, modes = { recipe = "Profession", consumable = "Kind" } },
        { "Speed", SPEED, modes = { recipe = "Skill", consumable = "" } },
        { "Req", 7 },
        { "iLvl", 8 },
        { "Seen", SEEN },
    },
    sort = function()
        return filter.sort, filter.dir
    end,
    setSort = function(key, dir)
        filter.sort, filter.dir = key, dir
        refresh()
    end,
    mode = function()
        return filter.mode
    end,
    last = function(item, fs)
        fs:SetText(item[SEEN] and date("%d %b %H:%M", item[SEEN]) or "")
    end,
})

-- set further down, the scan state with its footer
local scan, showScan

-- the filters see a learned row on the next list refresh
function FG.OnLearned(item, found)
    -- the stats changed, so the pills get split again
    item.pills = nil
    D.indexItem(item)
    FG.RepaintRow(item)
    if scan then
        scan.got[item] = true
        scan.answered = scan.answered + 1
        scan.found = scan.found + (found and 1 or 0)
        showScan()
    end
end

local shown = S.text(listFrame, 11, C.muted)
shown:SetPoint("BOTTOMLEFT", 24, 13)
-- set further down with the crawl it shares a timer with
local toggleScan, toggleProbe
local scanButton = S.button(listFrame, "Scan server", function()
    toggleScan()
end)
scanButton:SetPoint("BOTTOMRIGHT", -16, 5)
S.tip(
    scanButton,
    "Scan server",
    "Reads every item in the open list from the server and marks the ones that changed.",
    "Click again to stop."
)
local probeButton = S.button(listFrame, "Probe", function()
    toggleProbe()
end)
probeButton:SetPoint("RIGHT", scanButton, "LEFT", -8, 0)
S.tip(
    probeButton,
    "Probe",
    "Asks the server about item ids the list doesn't have, to find items that aren't out yet.",
    "Click again to stop. The next probe goes on from there."
)
local resetButton = S.button(listFrame, "Reset probe", function()
    FG.ResetProbe()
    FG.Print("the next probe starts from the first id.")
end)
resetButton:SetPoint("RIGHT", probeButton, "LEFT", -8, 0)
S.tip(
    resetButton,
    "Reset probe",
    "Makes the next probe start from the first id. A running probe stops.",
    "The items it found stay in the list."
)
-- what the list shows right now, for the gallery
local listed = {}
-- the window steps aside so the shot is only tooltips, and comes back after
local tipsButton = S.button(listFrame, "Tooltips", function()
    if listed[1] then
        win:Hide()
        FG.ShowGallery(listed, function()
            win:Show()
        end)
    end
end)
S.tip(
    tipsButton,
    "Tooltips",
    "Shows the game tooltip of each item in the list side by side, good for screenshots.",
    "Set your filters first. Press Escape to come back."
)
local hint = S.text(listFrame, 11, C.muted)
hint:SetPoint("RIGHT", tipsButton, "LEFT", -16, 0)
hint:SetText("Shift click links it in chat, ctrl click tries it on")
local progress = CreateFrame("Frame", nil, listFrame)
-- short because the Tooltips chip leaves little room by the item count
progress:SetSize(60, 6)
progress:SetPoint("RIGHT", tipsButton, "LEFT", -16, 0)
S.fill(progress, C.field):SetAllPoints()
progress.fill = S.fill(progress, C.gold, "ARTWORK")
progress.fill:SetPoint("TOPLEFT")
progress.fill:SetPoint("BOTTOMLEFT")
progress:Hide()
-- on the list, so the result stays once the bar goes
local scanText = S.text(listFrame, 11, C.muted)
scanText:SetPoint("RIGHT", progress, "LEFT", -10, 0)

-- the scan and the probe share the bar, one runs at a time
local function showProgress(run, word)
    progress.fill:SetWidth(math.max(0.1, progress:GetWidth() * run.asked / run.total))
    scanText:SetText(("%d/%d, %d %s"):format(run.answered, run.total, run.found, word))
end

function showScan()
    showProgress(scan, "new")
end
local empty = S.text(listFrame, 12, C.muted)
empty:SetPoint("TOP", list.box, "TOP", 0, -60)
empty:SetText("Nothing matches. Loosen a filter or clear the search.")

-- worked out once per refresh by refreshList, the same for every item
local words, without, needs, classBit, anyTier, anyProf, anySpec = {}, {}, {}, nil, false, false, false
local anyKind, anySource, myLevel = false, false, nil
local shared = {}

-- an empty range lets all through, a set one only rows that have the value
local function within(v, low, high)
    return not (low or high) or v > 0 and v >= (low or 0) and v <= (high or math.huge)
end

local function gearMatches(item)
    if not picked(filter.slot, item[5]) or not picked(filter.kind, item[6]) then
        return false
    end
    if classBit and bit.band(item[14], classBit) == 0 then
        return false
    end
    if filter.locked and item[LOCK] == 0 then
        return false
    end
    if filter.anySet and item[SET] == "" then
        return false
    end
    if anyTier and not filter.tier[item[TIER]] then
        return false
    end
    if not D.gearPasses(item, filter, shared) then
        return false
    end
    if anySource and not (item.source and filter.source[item.source.word]) then
        return false
    end
    if not within(item[8], filter.minIlvl, filter.maxIlvl) then
        return false
    end
    if not within(item[SPEED], filter.minSpeed, filter.maxSpeed) then
        return false
    end
    for _, needle in ipairs(needs) do
        if not item.stats:find(needle, 1, true) then
            return false
        end
    end
    return true
end

local function recipeMatches(item)
    if anyProf and not filter.prof[item[5]] then
        return false
    end
    if anySpec and not filter.spec[item[SPEC]] then
        return false
    end
    return within(item[SPEED], filter.minSkill, filter.maxSkill)
end

local function consumableMatches(item)
    return not anyKind or filter.kinds[item[5]] == true
end

local MATCHES = { gear = gearMatches, recipe = recipeMatches, consumable = consumableMatches }

local function matches(item)
    if modeOf(item) ~= filter.mode or not filter.q[D.chipQuality(item)] or not filter.st[item[4]] then
        return false
    end
    if item[7] < filter.minReq or item[7] > filter.maxReq or myLevel and item[7] > myLevel then
        return false
    end
    if filter.wish and not FG.Wished(item[1]) then
        return false
    end
    if not MATCHES[filter.mode](item) then
        return false
    end
    return D.searchMatches(item.search, words, without)
end

-- What a row with no speed, skill, seen day or source holds. Those rows go
-- last whichever way the rest sort. Set for the sort that's running.
local BLANK = { [SPEED] = 0, [SEEN] = 0, [FROM] = "" }
local blank

local function compare(a, b)
    -- only New from server rows and the probe's finds have a seen day
    local av, bv = a[filter.sort] or 0, b[filter.sort] or 0
    if av == bv then
        return a[2] < b[2]
    end
    if av == blank or bv == blank then
        return bv == blank
    end
    if filter.dir == 1 then
        return av < bv
    end
    return av > bv
end

-- All items in the shown order. Sorted again only when the sort changes, so
-- typing just walks it.
local order, sortedBy, sortedDir = {}, nil, nil

-- the list and its count, all a key press in the search box changes. keep
-- holds the scroll where it is, for a refresh the player didn't ask for.
function refreshList(keep)
    -- with another page showing, the list waits until its page is back
    if not page:IsVisible() then
        stale = true
        return
    end
    stale = false
    -- the quest greens join the list after the first open
    if #order < #ITEMS then
        for i = #order + 1, #ITEMS do
            order[i] = ITEMS[i]
        end
        sortedBy = nil
    end
    if sortedBy ~= filter.sort or sortedDir ~= filter.dir then
        blank = BLANK[filter.sort]
        table.sort(order, compare)
        sortedBy, sortedDir = filter.sort, filter.dir
    end

    D.splitSearch(search:GetText(), words, without)
    wipe(needs)
    for key in pairs(filter.need) do
        needs[#needs + 1] = " " .. key .. " "
    end
    classBit = D.CLASS_BIT[filter.class]
    anyTier = next(filter.tier) ~= nil
    anyProf = next(filter.prof) ~= nil
    anySpec = next(filter.spec) ~= nil
    anyKind = next(filter.kinds) ~= nil
    D.gearFlags(filter, shared)
    anySource = next(filter.source) ~= nil
    -- recipes go by skill
    myLevel = filter.usable and filter.mode ~= "recipe" and UnitLevel("player") or nil

    local found = {}
    for _, item in ipairs(order) do
        if matches(item) then
            found[#found + 1] = item
        end
    end
    listed = found
    list:Show(found, keep)
    shown:SetText(("%d of %d %s"):format(#found, counts[filter.mode].all, NOUN[filter.mode]))
    empty:SetShown(#found == 0)
end

-- the list plus every filter widget, after a click or a reset
local shownMode
function refresh(keep)
    if not win:IsShown() then
        return
    end
    if not modeChips[1] then
        buildFilters()
    end
    if shownMode ~= filter.mode then
        if shownMode then
            panels[shownMode].side:Hide()
        end
        shownMode = filter.mode
        panels[shownMode].side:Show()
        sideScroll:SetScrollChild(panels[shownMode].side)
        sideScroll:SetVerticalScroll(0)
    end
    refreshList(keep)
    for _, b in ipairs(modeChips) do
        b:SetOn(b.get())
    end
    panels[shownMode]:Paint()
    list:Paint()
end

-- Rows still on Era stats load from the server while the window is open,
-- about ten a second so the server isn't flooded. Once all are asked for, the
-- list sorts and filters again with the new numbers. A scan runs on the same
-- queue with every row of the list on show, gear or recipes, five times as
-- fast.
local queue, ticker = {}, nil
local function stop()
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
    wipe(queue)
end

local function fill(want)
    stop()
    for i = #ITEMS, 1, -1 do
        if want(ITEMS[i]) then
            queue[#queue + 1] = ITEMS[i]
        end
    end
end

-- statuses moved, so the counts, the chips and the sorted list follow
local function restatus()
    D.countStatus()
    recountChips()
    sortedBy = nil
    refresh(true)
end

-- Refusals come in bursts while the list loads, so the lists redraw once
-- after them. Only items in the game drops the row, otherwise it shows red.
local goneSoon
function FG.OnGone(item)
    D.indexItem(item)
    FG.RepaintRow(item)
    -- once the refusals stop coming
    if goneSoon then
        goneSoon:Cancel()
    end
    goneSoon = C_Timer.NewTimer(0.5, function()
        goneSoon = nil
        restatus()
        FG.FinderChanged(true)
    end)
end

local function finishScan()
    local s = scan
    scan = nil
    stop()
    -- one that answers late still comes back through FG.Learn
    for _, item in ipairs(s.sent) do
        if not s.got[item] then
            FG.Hide(item)
            D.indexItem(item)
        end
    end
    progress:Hide()
    scanButton:Set("Scan server")
    scanText:SetText(("%d differ from the list"):format(s.found))
    restatus()
    local logged = { changed = 0, available = 0, gone = 0 }
    local entries = ForeverGearDBSettings.log
    for i = s.logged + 1, #entries do
        logged[entries[i][3]] = logged[entries[i][3]] + 1
    end
    FG.Print(
        ("the server sent %d of %d %s. %d differ from the list. Since the last scan %d changed, %d are available and %d are gone."):format(
            s.answered,
            s.total,
            NOUN[s.mode],
            s.found,
            logged.changed,
            logged.available,
            logged.gone
        )
    )
end

local function crawl()
    local asked = 0
    while asked < (scan and 10 or 2) do
        local item = table.remove(queue)
        if not item then
            stop()
            sortedBy = nil
            refreshList(true)
            FG.FinderChanged(true)
            -- items the server doesn't know never answer, so wait a little
            -- for the slow ones and then call it done
            local s = scan
            if s then
                s.asked = s.total
                showScan()
                C_Timer.After(5, function()
                    if scan == s then
                        finishScan()
                    end
                end)
            end
            return
        end
        if scan or FG.NeedsLearning(item) then
            FG.Learn(item, FG.OnLearned)
            asked = asked + 1
            if scan then
                scan.sent[#scan.sent + 1] = item
            end
        end
    end
    if scan then
        scan.asked = scan.asked + asked
        showScan()
    end
end

local function start()
    if queue[1] then
        ticker = C_Timer.NewTicker(0.2, crawl)
    end
end

function toggleScan()
    if scan then
        finishScan()
        return
    end
    FG.StopProbe()
    local mode = filter.mode
    FG.AskAgain()
    -- the quest greens and the probe's finds are the game's own reads already
    fill(function(item)
        return modeOf(item) == mode and not item.quest and item[4] ~= FG.PROBED
    end)
    local found = 0
    for _, item in ipairs(queue) do
        found = found + (item[4] == FG.SERVER and 1 or 0)
    end
    scan = {
        mode = mode,
        total = #queue,
        asked = 0,
        answered = 0,
        found = found,
        sent = {},
        got = {},
        logged = #ForeverGearDBSettings.log,
    }
    scanButton:Set("Stop scan")
    hint:Hide()
    progress:Show()
    showScan()
    start()
end

-- the gear the probe found joins the counts, the chips and the list
function FG.OnProbed()
    restatus()
    FG.FinderChanged(true)
end

local function probeDone(run, quiet)
    progress:Hide()
    probeButton:Set("Probe")
    scanText:SetText(("%d found"):format(run.found))
    local text = ("the probe asked about %d items from id %d on. The server has %d of them, %d not found before."):format(
        run.asked,
        run.from,
        run.found,
        run.new
    )
    if quiet then
        text = text .. " It stopped because the server didn't answer for 10 seconds."
    end
    if run.all then
        text = text .. " That was the last of the list, so the next probe starts from the first id again."
    else
        text = text .. (" The next probe goes on from id %d."):format(ForeverGearDBSettings.probedTo + 1)
    end
    FG.Print(text)
end

function toggleProbe()
    if FG.Probing() then
        FG.StopProbe()
        return
    end
    if scan then
        finishScan()
    end
    probeButton:Set("Stop probe")
    hint:Hide()
    progress:Show()
    FG.Probe(function(run)
        showProgress(run, "found")
    end, probeDone)
end

-- Drops and quests come in after the list is up, so the rows that got a
-- source are indexed again for the search and the sort, and the chips counted.
local function sourcesRead()
    for _, item in ipairs(ITEMS) do
        if D.sourceOf(item) ~= item.source then
            D.indexItem(item)
        end
    end
    countSources()
    if filter.sort == FROM then
        sortedBy = nil
    end
    refreshList(true)
    FG.FinderChanged(true)
end

pages[2], pages[3], pages[4] = FG.BuildFinder(win), FG.BuildChanges(win, tabs[3]), FG.BuildNews(win, tabs[4])
for i = 2, 4 do
    pages[i]:SetPoint("TOPLEFT", 0, -45)
    pages[i]:SetPoint("BOTTOMRIGHT")
    pages[i]:Hide()
end

win:SetScript("OnShow", function()
    -- the probe is for the dev addon's owner only
    probeButton:SetShown(FG.Dev())
    resetButton:SetShown(FG.Dev())
    tipsButton:SetPoint("RIGHT", FG.Dev() and resetButton or scanButton, "LEFT", -8, 0)
    refresh()
    pages[3].Count()
    pages[4].Count()
    showPage(shownPage)
    D.missing = not (FG.DropsInstalled() and FG.QuestsInstalled())
    FG.ReadDrops(sourcesRead)
    FG.ReadQuests(sourcesRead)
    scanText:SetText("")
    hint:Show()
    FG.WatchRefusals(true)
    fill(FG.NeedsLearning)
    start()
end)
win:SetScript("OnHide", function()
    if scan then
        finishScan()
    end
    FG.StopProbe()
    stop()
    FG.WatchRefusals(false)
end)

-- A star was clicked, which repaints only that item's rows, or a starred
-- item turned up in the bags, which repaints all.
function FG.WishChanged(id)
    countWishes()
    refreshList(true)
    if id then
        if D.byId[id] then
            FG.RepaintRow(D.byId[id])
        end
    else
        FG.FinderChanged(true)
    end
end

function FG.Toggle()
    win:SetShown(not win:IsShown())
end

-- at login, when items you have changed in an update
function FG.ShowNews()
    pages[4].ShowYours()
    if win:IsShown() then
        showPage(4)
    else
        shownPage = 4
        win:Show()
    end
end
