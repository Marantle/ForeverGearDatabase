local _, FG = ...

-- The News page. Your items that changed since you last looked come first,
-- then every version of the addon with its changelog and the items it
-- changed, yours on top.

local S = FG.Skin
local C = S.color
local L = FG.ChangeList
local RELEASES = FG.RELEASES

local SIDE = FG.FILTER_WIDTH
local WIDTH = 960
local CHIP = SIDE - 32
-- how far the notes text runs, the page less the column and both margins
local TEXT = WIDTH - SIDE - 50
local YOURS = "yours"

local sortKey, sortDir = "where", -1
-- a WHERE index per item id, false for one this character hasn't got,
-- found again each time the window opens
local where, worn = {}, {}
local function whereOf(item)
    local w = where[item[1]]
    if w == nil then
        w = FG.WhereIs(item[1], worn) or false
        where[item[1]] = w
    end
    return w
end
local OWN = {
    -- worn, bags, bank, then the rest
    where = function(e)
        return 4 - (whereOf(e.item) or 4)
    end,
}

-- a release's changelog as the notes show it, made on its first pick
local function notesOf(r)
    if not r.notes then
        local lines = {}
        for i, line in ipairs(r[3]) do
            lines[i] = "- " .. line
        end
        r.head = ("ForeverGearDB %s, %s"):format(r[1], date("%d %b %Y", r[2]))
        r.notes = table.concat(lines, "\n")
    end
    return r.head, r.notes
end

function FG.BuildNews(win, tab)
    local page = CreateFrame("Frame", nil, win)
    local picked, refresh
    -- the changes to your items since you last looked, and how many items
    local yours, yourCount = {}, 0
    local found, held = {}, {}

    -- how many different items you have among these changes
    local function heldItems(rows)
        wipe(held)
        local n = 0
        for _, e in ipairs(rows) do
            if whereOf(e.item) and not held[e.item] then
                held[e.item] = true
                n = n + 1
            end
        end
        return n
    end

    local function countOrNil()
        return yourCount > 0 and yourCount or nil
    end

    local title = S.text(page, 14, C.gold)
    title:SetPoint("TOPLEFT", 16, -18)
    title:SetText("What's new")
    local intro = S.text(page, 11, C.muted)
    intro:SetPoint("LEFT", title, "RIGHT", 16, 0)
    intro:SetText("Opens by itself after an update that changed items you have. The settings can turn that off.")
    local topLine = S.rule(page)
    topLine:SetPoint("TOPLEFT", 1, -51)
    topLine:SetPoint("TOPRIGHT", -1, -51)

    -- Versions down the left, under a chip for your items. Chips fit their
    -- text, these all line up at one width.
    local sideScroll = S.column(page, SIDE)
    local side = CreateFrame("Frame", nil, sideScroll)
    side:SetWidth(SIDE)
    sideScroll:SetScrollChild(side)

    local function chip(y, onClick, text, count)
        local b = S.chip(side, onClick)
        b:SetPoint("TOPLEFT", 16, y)
        b:Set(text, count)
        b:SetWidth(CHIP)
        return b
    end

    local yoursChip = chip(-16, function()
        picked = YOURS
        refresh()
    end, "Your items")
    local label = S.label(side, "Versions")
    label:SetPoint("TOPLEFT", 16, -60)
    local versionChips = {}
    for i, r in ipairs(RELEASES) do
        local b = chip(-48 - i * 32, function()
            picked = r
            refresh()
        end, r[1], date("%d %b", r[2]))
        b.release = r
        versionChips[i] = b
    end
    side:SetHeight(48 + #RELEASES * 32 + 42)

    -- The picked version's changelog over its items
    local right = CreateFrame("Frame", nil, page)
    right:SetPoint("TOPLEFT", sideScroll, "TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT", -1, 1)
    local notes = CreateFrame("Frame", nil, right)
    notes:SetPoint("TOPLEFT")
    notes:SetPoint("TOPRIGHT")
    local heading = S.text(notes, 14, C.gold)
    heading:SetPoint("TOPLEFT", 24, -16)
    local body = S.text(notes, 12, C.soft)
    body:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -8)
    body:SetWidth(TEXT)
    body:SetSpacing(3)
    -- the longest changelogs would push the list off the page, the rest of
    -- one cuts off with dots
    body:SetMaxLines(12)
    local noteLine = S.rule(notes)
    noteLine:SetPoint("BOTTOMLEFT")
    noteLine:SetPoint("BOTTOMRIGHT")

    local listFrame = CreateFrame("Frame", nil, right)
    listFrame:SetPoint("TOPLEFT", notes, "BOTTOMLEFT")
    listFrame:SetPoint("BOTTOMRIGHT")
    local list = FG.NewList(
        listFrame,
        L.spec({
            sort = function()
                return sortKey, sortDir
            end,
            setSort = function(key, dir)
                sortKey, sortDir = key, dir
                refresh()
            end,
        }, { "Own", "where" }, function(fs, e)
            local w = whereOf(e.item)
            fs:SetText(w and FG.WHERE[w] or "")
        end)
    )

    local shown = S.text(listFrame, 11, C.muted)
    shown:SetPoint("BOTTOMLEFT", 24, 13)
    local gotIt = S.button(listFrame, "Got it", function()
        FG.MarkNewsSeen()
        page.Count()
        refresh()
    end)
    gotIt:SetPoint("BOTTOMRIGHT", -16, 5)
    S.tip(
        gotIt,
        "Got it",
        "Marks every version and change here as seen.",
        "The page stops opening at login until more of your items change."
    )
    local empty = S.text(listFrame, 12, C.muted)
    empty:SetPoint("TOP", list.box, "TOP", 0, -60)

    -- the gold marks what's new, the count on Your items changes after Got it
    local function paintChips()
        yoursChip:Set("Your items", countOrNil(), yourCount > 0 and C.gold or nil)
        yoursChip:SetWidth(CHIP)
        yoursChip:SetOn(picked == YOURS)
        for _, b in ipairs(versionChips) do
            b.color = FG.NewRelease(b.release[1]) and C.gold or nil
            b:SetOn(picked == b.release)
        end
    end

    local function showNotes(head, text)
        heading:SetText(head)
        body:SetText(text)
        notes:SetHeight(math.ceil(16 + heading:GetStringHeight() + 8 + body:GetStringHeight() + 20))
    end

    function refresh()
        if not page:IsVisible() then
            return
        end
        local rows = yours
        if picked == YOURS then
            shown:SetText(("%d changes to %d of your items"):format(#yours, yourCount))
            local text =
                "None of your items changed since you last looked. Pick a version on the left to see what it changed."
            if yourCount > 0 then
                text = ("%d of your items changed since you last looked."):format(yourCount)
            end
            showNotes("Your items", text)
            empty:SetText("Nothing new for your items.")
        else
            rows = found
            wipe(found)
            for _, e in ipairs(L.entries) do
                if e.version == picked[1] then
                    found[#found + 1] = e
                end
            end
            shown:SetText(("%d changes. You have %d of these items."):format(#found, heldItems(found)))
            showNotes(notesOf(picked))
            empty:SetText("No item changes from a game build or hotfix in this version.")
        end
        L.sort(rows, sortKey, sortDir, OWN)
        list:Show(rows)
        list:Paint()
        paintChips()
        empty:SetShown(#rows == 0)
    end

    -- Your items and the tab's count, when the window opens and after Got it
    function page.Count()
        L.gather()
        FG.WornIds(worn)
        wipe(where)
        wipe(yours)
        for _, e in ipairs(L.entries) do
            if FG.IsNews(e.kind, e.version, e.from, e.day) and whereOf(e.item) then
                yours[#yours + 1] = e
            end
        end
        yourCount = heldItems(yours)
        tab:Set("News", countOrNil())
    end

    -- the login popup opens on your items
    function page.ShowYours()
        picked = YOURS
    end

    -- the window counted already when it opened
    page:SetScript("OnShow", function()
        picked = picked or (yourCount > 0 and YOURS or RELEASES[1])
        refresh()
    end)
    return page
end
