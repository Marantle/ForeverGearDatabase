local _, FG = ...

local S = FG.Skin
local C = S.color

-- Game tooltips for a list of items side by side, for screnshots. Plain
-- tooltips with none of the window's lines, in paper doll order so a set
-- reads from head to feet.
local ORDER = {}
for i, slot in ipairs({
    "Head",
    "Neck",
    "Shoulder",
    "Back",
    "Chest",
    "Shirt",
    "Tabard",
    "Wrist",
    "Hands",
    "Waist",
    "Legs",
    "Feet",
    "Finger",
    "Trinket",
    "Two-Hand",
    "One-Hand",
    "Main Hand",
    "Off Hand",
    "Shield",
    "Held In Off-hand",
    "Ranged",
    "Thrown",
    "Relic",
}) do
    ORDER[slot] = i
end

local SET = FG.SET

-- Each set gets a row of its own, so a paladin's three Justice sets don't
-- run together. Items in no set come last.
local function before(a, b)
    if a[SET] ~= b[SET] then
        return b[SET] == "" or a[SET] ~= "" and a[SET] < b[SET]
    end
    local x, y = ORDER[a[5]] or math.huge, ORDER[b[5]] or math.huge
    if x ~= y then
        return x < y
    end
    if a[2] ~= b[2] then
        return a[2] < b[2]
    end
    return a[1] < b[1]
end

-- A page is up to COLUMNS columns of ROWS blocks, and a block is one set's
-- tooltips side by side, no more than PER_ROW of them.
local PER_ROW, ROWS, COLUMNS = 6, 2, 5
local MAX = PER_ROW * ROWS * COLUMNS
-- Tooltips may grow past their normal size up to this, so the small print
-- stays readable in a screenshot.
local GROW = 2
local GAP, COLUMN_GAP, EDGE, FOOT = 8, 24, 24, 64

local gallery = CreateFrame("Frame", "ForeverGearDBGallery", UIParent)
gallery:SetAllPoints()
-- over everything but the tooltips, which draw a strata higher
gallery:SetFrameStrata("FULLSCREEN_DIALOG")
gallery:EnableMouse(true)
gallery:Hide()
tinsert(UISpecialFrames, "ForeverGearDBGallery")
local dim = gallery:CreateTexture(nil, "BACKGROUND")
dim:SetAllPoints()
dim:SetColorTexture(0, 0, 0, 1)
gallery:SetScript("OnMouseDown", gallery.Hide)

local list, starts, first, last, back, scale = {}, {}, 1, 0, nil, 1
-- tips[i] shows list[first + i - 1], and blocks hold how many tips each takes
local tips, blocks = {}, {}

local function tip(i)
    tips[i] = tips[i] or CreateFrame("GameTooltip", "ForeverGearDBGalleryTip" .. i, gallery, "GameTooltipTemplate")
    return tips[i]
end

-- the line the game leaves out of its own profession reagent tooltips
local NO_PRICE = { Enum.TooltipDataLineType.SellPrice }

-- a little room on the right for the longest lines
local ROOM_RIGHT = 12

-- The game's note on gear whose look your character hasn't collected. It
-- shows only on what the character can wear, so one set had it and the rest
-- didn't. Returning true leaves the line out.
local function notCollected(_, line)
    return line.leftText == TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN
end

local function fill(t)
    t:SetOwner(gallery, "ANCHOR_NONE")
    t:SetPadding(ROOM_RIGHT, 0)
    local info = CreateBaseTooltipInfo("GetItemByID", t.item[1])
    info.excludeLines = NO_PRICE
    info.linePreCall = notCollected
    t:ProcessInfo(info)
    t:Show()
end

local count = S.text(gallery, 12, C.soft)
count:SetPoint("BOTTOM", 0, 30)
local prev, nextPage

-- The list from at cut into blocks, a new one where the set changes or a
-- row is full. Returns how many items they hold.
local function cut(at)
    wipe(blocks)
    local n, set = 0, nil
    for i = at, math.min(#list, at + MAX - 1) do
        local item = list[i]
        local b = blocks[#blocks]
        if not b or item[SET] ~= set or b == PER_ROW then
            if #blocks == ROWS * COLUMNS then
                break
            end
            blocks[#blocks + 1] = 1
        else
            blocks[#blocks] = b + 1
        end
        n, set = n + 1, item[SET]
    end
    return n
end

-- The whole page scales so ROWS of its tallest tooltip fit the height.
-- Blocks run down a column and then on into the next one to the right. A
-- column that runs off the right edge waits for the next page.
local function layout()
    local right, bottom = gallery:GetWidth() - EDGE, gallery:GetHeight() - FOOT
    local tallest = 0
    for _, t in ipairs(tips) do
        if t.item then
            -- a hidden one has no owner and maybe an old size, so it's set first
            if not t:IsShown() then
                fill(t)
            end
            tallest = math.max(tallest, t:GetHeight())
        end
    end
    -- never bigger than an earlier page, so cuts from different pages match
    scale = math.min(scale, (bottom - EDGE - (ROWS - 1) * GAP) / (ROWS * tallest))
    local s = scale
    -- Text draws at a slightly different size once shrunk, so each tooltip
    -- sizes itself again at the new scale. Show does the sizing.
    for _, t in ipairs(tips) do
        if t.item and t:GetScale() ~= s then
            t:SetScale(s)
            t:Show()
        end
    end
    local x, y, columnWidth, row, k, full = EDGE, EDGE, 0, 0, 0, false
    last = first - 1
    for _, size in ipairs(blocks) do
        if row == ROWS then
            x, y, columnWidth, row = x + columnWidth + COLUMN_GAP, EDGE, 0, 0
        end
        local width, height = -GAP, 0
        for j = k + 1, k + size do
            width, height = width + tips[j]:GetWidth() * s + GAP, math.max(height, tips[j]:GetHeight() * s)
        end
        full = full or x > EDGE and x + width > right
        local bx = x
        for j = k + 1, k + size do
            local t = tips[j]
            if full then
                t:Hide()
            else
                -- offsets count in the tooltip's own scale
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", gallery, "TOPLEFT", bx / s, -y / s)
                bx, last = bx + t:GetWidth() * s + GAP, last + 1
            end
        end
        k, y, row, columnWidth = k + size, y + height + GAP, row + 1, math.max(columnWidth, width)
    end
    count:SetText(("%d to %d of %d, Escape or a click closes"):format(first, last, #list))
    prev:SetShown(first > 1)
    nextPage:SetShown(last < #list)
end

-- a cached item answers right away, inside the loop, so the layout waits for it
local building
local function showPage(at)
    first, building = at, true
    local n = cut(at)
    for i = 1, MAX do
        local item = i <= n and list[at + i - 1]
        if item then
            local t = tip(i)
            t.item = item
            t:Hide()
            -- an item the client hasn't seen yet fills in once the server answers
            Item:CreateFromItemID(item[1]):ContinueOnItemLoad(function()
                if t.item == item and gallery:IsShown() then
                    fill(t)
                    if not building then
                        layout()
                    end
                end
            end)
        elseif tips[i] then
            tips[i].item = nil
            tips[i]:Hide()
        end
    end
    building = false
    layout()
end

prev = S.chip(gallery, function()
    showPage(table.remove(starts))
end)
prev:Set("Previous")
prev:SetOn(false)
prev:SetPoint("RIGHT", count, "LEFT", -16, 0)
nextPage = S.chip(gallery, function()
    starts[#starts + 1] = first
    showPage(last + 1)
end)
nextPage:Set("Next")
nextPage:SetOn(false)
nextPage:SetPoint("LEFT", count, "RIGHT", 16, 0)

gallery:SetScript("OnHide", function()
    for _, t in ipairs(tips) do
        t.item = nil
        t:Hide()
    end
    back()
end)

function FG.ShowGallery(items, onClose)
    list = {}
    for i, item in ipairs(items) do
        list[i] = item
    end
    table.sort(list, before)
    wipe(starts)
    back, scale = onClose, GROW
    gallery:Show()
    showPage(1)
end
