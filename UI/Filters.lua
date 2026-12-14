local _, FG = ...

local S = FG.Skin
local C = S.color
local EMPTY = FG.D.EMPTY

-- A filter column. get() hands back the filter table the widgets change,
-- looked up on evrey call since a reset or a set swaps it out, and
-- changed() runs after each change.

local COLUMN = {}
COLUMN.__index = COLUMN
local WIDTH = 232
local INNER = WIDTH - 32
local half = (INNER - 8) / 2
FG.FILTER_WIDTH, FG.FILTER_HALF = WIDTH, half

function FG.FilterColumn(parent, get, changed)
    local side = CreateFrame("Frame", nil, parent)
    side:SetWidth(WIDTH)
    return setmetatable({
        side = side,
        get = get,
        changed = changed,
        y = -16,
        chips = {},
        selects = {},
        boxes = {},
        counted = {},
        groups = {},
    }, COLUMN)
end

function COLUMN:heading(text, x)
    local label = S.label(self.side, text)
    label:SetPoint("TOPLEFT", 16 + (x or 0), self.y)
    return label
end

-- a heading over a block h tall, returns where the block's top sits
function COLUMN:section(text, h)
    self:heading(text)
    self.y = self.y - 18
    local top = self.y
    self.y = self.y - h - 18
    return top
end

-- One chip's link to the filter. group names a table in the filter like
-- "q", and with no group the key is a field of the filter itself. Off is
-- nil so pairs and next skip it.
function COLUMN:entry(label, count, group, key, color)
    local get = self.get
    local function home()
        local f = get()
        return group and f[group] or f
    end
    return {
        label = label,
        count = count,
        color = color,
        key = key,
        get = function()
            return home()[key]
        end,
        flip = function()
            local t = home()
            t[key] = not t[key] or nil
        end,
    }
end

-- Returns the chips. A text puts a heading over them, none sits them right
-- under what's above. A group given its counts table shows them again on
-- each recountAll.
function COLUMN:chipGroup(text, entries, counts)
    local group = { counts = counts }
    if counts then
        self.counted[#self.counted + 1] = group
    end
    for _, e in ipairs(entries) do
        local b = S.chip(self.side, function()
            e.flip()
            self.changed()
        end)
        b:Set(e.label, e.count, e.color)
        b.get, b.entry = e.get, e
        group[#group + 1] = b
        self.chips[#self.chips + 1] = b
    end
    if text then
        group.title = self:heading(text)
        self.y = self.y - 18
    else
        self.y = self.y + 8
    end
    group.parent, group.y, group.recount, group.only = self.side, self.y, COLUMN.recount, COLUMN.only
    group.h = S.flow(group, self.side, 16, self.y, INNER)
    self.y = self.y - group.h - 18
    self.groups[#self.groups + 1] = group
    return group
end

-- A chip per value in the filter's key group, with labels and colors by
-- value when given and the count from counts.
function COLUMN:group(text, values, key, labels, counts, colors)
    local entries = {}
    for i, v in ipairs(values) do
        entries[i] = self:entry(labels and labels[v] or v, counts[v] or 0, key, v, colors and colors[v])
    end
    return self:chipGroup(text, entries, counts)
end

-- The Binds, PvP, Reputation and Raid tiers chips both gear pages share, with counts
-- from D.counts.gear
function COLUMN:gearChips(counts)
    local D = FG.D
    self:group("Binds", { 1, 2 }, "bind", D.BINDS, counts.bind)
    self:group("PvP", D.PVP_KINDS, "pvp", D.PVP_LABELS, counts.pvp)
    self:chipGroup(nil, { self:entry("Up to my rank", nil, nil, "myRank") })
    self:group("Reputation", D.REP_KINDS, "rep", D.REP_LABELS, counts.rep)
    self:group("Raid tiers", D.RAID_TIER_KINDS, "raidTier", D.RAID_TIER_LABELS, counts.raidTier)
end

-- Each chip shows its count again, by its key, and the group lays out again
-- since the chips went wider or narrower. Called on the group, returns its
-- new height.
function COLUMN.recount(group)
    for _, b in ipairs(group) do
        local e = b.entry
        b:Set(e.label, group.counts[e.key] or 0, e.color)
    end
    return S.flow(group, group.parent, 16, group.y, INNER)
end

-- Moves everything anchored on the column below y down by by, or up when
-- it's less than 0
function COLUMN:shift(y, by)
    local side = self.side
    local function move(r)
        local point, to, relPoint, x, at = r:GetPoint(1)
        if r:GetNumPoints() == 1 and point == "TOPLEFT" and (to == nil or to == side) and at < y then
            r:SetPoint(point, side, relPoint, x, at - by)
        end
    end
    for _, r in ipairs({ side:GetChildren() }) do
        move(r)
    end
    for _, r in ipairs({ side:GetRegions() }) do
        move(r)
    end
    for _, group in ipairs(self.groups) do
        if group.y < y then
            group.y = group.y - by
        end
    end
    self.y = self.y - by
    side:SetHeight(side:GetHeight() + by)
end

-- Every counted group, after a scan or once drops and quests come in. A
-- group that wraps to more or fewer lines moves what's under it.
function COLUMN:recountAll()
    for _, group in ipairs(self.counted) do
        local h = group:recount()
        if h ~= group.h then
            self:shift(group.y - group.h, h - group.h)
            group.h = h
            -- a new line of its own chips moved with the rest, so back
            S.flow(group, group.parent, 16, group.y, INNER)
        end
    end
end

-- Shows only the chips whose key passes keep and lays the group out again,
-- with its heading at top when given. Called on a group with a heading,
-- returns where the next one starts.
function COLUMN.only(group, keep, top)
    for _, b in ipairs(group) do
        b:SetShown(keep(b.entry.key))
    end
    if top then
        group.title:SetPoint("TOPLEFT", 16, top)
        group.y = top - 18
    end
    return group.y - S.flow(group, group.parent, 16, group.y, INNER) - 18
end

function COLUMN:select(key, values, width, x, top)
    local get = self.get
    local b = S.select(self.side, width, values, function()
        return get()[key]
    end, function(v)
        get()[key] = v
        self.changed()
    end)
    b:SetPoint("TOPLEFT", 16 + x, top)
    self.selects[#self.selects + 1] = b
end

-- scale turns what's typed into what the items store. Speed is in milliseconds.
function COLUMN:range(text, low, high, scale, letters)
    local at = self:section(text, 28)
    local function box(key)
        local eb = S.field(self.side, 56)
        eb:SetNumeric(scale == 1)
        eb:SetMaxLetters(letters)
        eb:SetJustifyH("CENTER")
        eb:SetScript("OnTextChanged", function(field, user)
            if user then
                local n = tonumber(field:GetText())
                self.get()[key] = n and math.floor(n * scale + 0.5) or EMPTY[key]
                self.changed()
            end
        end)
        eb.key, eb.scale = key, scale
        self.boxes[#self.boxes + 1] = eb
        return eb
    end
    local first = box(low)
    first:SetPoint("TOPLEFT", 16, at)
    local to = S.text(self.side, 12, C.muted)
    to:SetPoint("LEFT", first, "RIGHT", 10, 0)
    to:SetText("to")
    box(high):SetPoint("LEFT", to, "RIGHT", 10, 0)
end

-- a box for words, kept as typed and nil when empty
function COLUMN:words(text, key)
    local eb = S.field(self.side, INNER)
    eb:SetPoint("TOPLEFT", 16, self:section(text, 28))
    eb:SetScript("OnTextChanged", function(field, user)
        if user then
            local s = strtrim(field:GetText())
            self.get()[key] = s ~= "" and s or nil
            self.changed()
        end
    end)
    eb.key = key
    self.boxes[#self.boxes + 1] = eb
end

-- the panel is as tall as what went in
function COLUMN:done()
    self.side:SetHeight(-self.y)
end

-- every widget shows what the filter holds
function COLUMN:Paint()
    for _, b in ipairs(self.chips) do
        b:SetOn(b.get())
    end
    for _, b in ipairs(self.selects) do
        b:Update()
    end
    local f = self.get()
    for _, eb in ipairs(self.boxes) do
        if not eb:HasFocus() then
            local v = f[eb.key]
            eb:SetText(v and (eb.scale and tostring(v / eb.scale) or v) or "")
        end
    end
end
