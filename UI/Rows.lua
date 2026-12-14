local _, FG = ...

local S = FG.Skin
local C = S.color
local D = FG.D
local modeOf = FG.ModeOf
local STATUS, RED, GREEN = D.STATUS, D.RED, D.GREEN
local SPEED, SPEC = D.SPEED, D.SPEC
local SOURCE, SOURCE_ICON, SOURCE_ITEM = D.SOURCE, D.SOURCE_ICON, D.SOURCE_ITEM
local SHOWN = FG.SHOWN

-- the item list, the same on both pages

-- where each column starts, from the row's right edge. The headers use the
-- same numbers so they sit right over their column.
local COLS = { source = -440, slot = -376, speed = -256, req = -196, ilvl = -146, last = -96 }
D.COLS = COLS
local PAD = 8
-- where the names start: 8 in, the 18 star, 6, the 36 icon and 12 more
local INDENT = 80
D.PAD = PAD

-- "+10 Sta +6 Str Def" into its pills
local function pillTexts(line)
    local out = {}
    for word in line:gmatch("%S+") do
        word = SHOWN[word] or word
        local last = out[#out]
        if last and last:find("^[%+%-]") and not last:find(" ") then
            out[#out] = last .. " " .. word
        else
            out[#out + 1] = word
        end
    end
    return out
end
D.pillTexts = pillTexts

-- Under the pointer, set once per row. Rows are wide, so ANCHOR_RIGHT put
-- it far from where you look. Flips above the pointer near the screen bottom.
local function placeTooltip()
    local scale = UIParent:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    cx, cy = cx / scale + 12, cy / scale
    GameTooltip:ClearAllPoints()
    if cy - 24 > GameTooltip:GetHeight() then
        GameTooltip:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cx, cy - 24)
    else
        GameTooltip:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", cx, cy + 8)
    end
end
D.placeTooltip = placeTooltip

local LOG_TEXT = { available = "Available on the server", gone = "The server sent nothing" }
D.LOG_TEXT = LOG_TEXT

-- "+14 Sta +21 Str" to "+18 Sta +15 Str" says just "Sta 14 to 18, Str 21 to 15"
local function statDiff(a, b)
    local old, out = {}, {}
    for v, name in a:gmatch(FG.STAT_PATTERN) do
        old[name] = v
    end
    local function shown(name)
        return SHOWN[name] or name
    end
    for v, name in b:gmatch(FG.STAT_PATTERN) do
        local was = old[name]
        if not was then
            out[#out + 1] = v .. " " .. shown(name) .. " new"
        elseif was ~= v then
            out[#out + 1] = ("%s %s to %s"):format(shown(name), was:gsub("^%+", ""), (v:gsub("^%+", "")))
        end
        old[name] = nil
    end
    for name, v in pairs(old) do
        out[#out + 1] = v .. " " .. shown(name) .. " gone"
    end
    return table.concat(out, ", ")
end

-- a log entry's text with each stat line change cut down to its stats
local function logText(text)
    local out = {}
    for part in (text .. ", "):gmatch("(.-), ") do
        local a, b = part:match("^(.-) to ([%+%-].*)$")
        if a == "none" then
            part = b
        elseif a and a:find("^[%+%-]") then
            part = statDiff(a, b)
        end
        if part ~= "" then
            out[#out + 1] = part
        end
    end
    return table.concat(out, ", ")
end
D.logText = logText
local MISSING = "Install AtlasLoot Forever and Questie to see which boss drops this or which quest gives it."

local function showTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    -- the Upgrade finder's planned piece shows its enchant
    if self.enchant then
        GameTooltip:SetHyperlink(("item:%d:%d"):format(self.item[1], self.enchant))
    else
        GameTooltip:SetItemByID(self.item[1])
    end
    local was = self.item[10]
    if self.item[4] == FG.HIDDEN then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(
            "The server sent no data for this item. It may not be in the game yet.",
            1,
            0.36,
            0.32,
            true
        )
    end
    local probed = self.item[4] == FG.PROBED and ForeverGearDBSettings.probed[self.item[1]]
    if probed then
        local r, g, b = unpack(STATUS[FG.PROBED][2])
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(
            ("The probe found this item on %s. The game files have no stats for it yet."):format(
                date("%d %b %H:%M", probed[1])
            ),
            r,
            g,
            b,
            true
        )
    end
    -- after a scan the was holds the list's old numbers, not Era's
    if self.item[4] == FG.SERVER then
        local read = ForeverGearDBSettings.learned[self.item[1]]
        GameTooltip:AddLine(" ")
        if read and read[9] then
            GameTooltip:AddLine("Hidden before because the server sent nothing for it.", 1, 0.82, 0, true)
        end
        if was ~= "" then
            GameTooltip:AddLine("The list had", 1, 0.82, 0)
            GameTooltip:AddLine(was, 1, 1, 1, true)
        end
        was = nil
        if read and read[8] then
            GameTooltip:AddLine(date("Server change seen %d %b %Y %H:%M", read[8]), 0.6, 0.6, 0.6)
        end
    end
    if self.item[13] == true then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(
            modeOf(self.item) == "recipe" and "The list shows this recipe's Classic Era skill and reputation."
                or "The list shows Classic Era or hotfix stats for this item until the window reads it from the server. Forever's own are above.",
            1,
            0.82,
            0,
            true
        )
    elseif self.item[11] then
        GameTooltip:AddLine(" ")
        -- a changed recipe's was and Era line can be the same words
        GameTooltip:AddLine(was and was ~= self.item[11] and "In Era, " .. was or "In Era", 1, 0.82, 0)
        GameTooltip:AddLine(self.item[11], 1, 1, 1, true)
    end
    local source = D.sourceLine(self.item)
    if source then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(source, 1, 0.82, 0, true)
    elseif D.missing and modeOf(self.item) == "gear" then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(MISSING, 0.6, 0.6, 0.6, true)
    end
    if self.item[FG.HOTFIX] ~= 0 then
        GameTooltip:AddLine(date("Hotfixed %d %b %Y %H:%M", self.item[FG.HOTFIX]), 0.6, 0.6, 0.6)
    end
    -- the newest five from the server log
    local entries, n = ForeverGearDBSettings.log, 0
    for i = #entries, 1, -1 do
        local e = entries[i]
        if e[2] == self.item[1] then
            if n == 0 then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Server log", 1, 0.82, 0)
            end
            GameTooltip:AddLine(date("%d %b %Y %H:%M", e[1]), 0.6, 0.6, 0.6)
            GameTooltip:AddLine(e[4] and logText(e[4]) or LOG_TEXT[e[3]], 1, 1, 1, true)
            n = n + 1
            if n == 5 then
                break
            end
        end
    end
    local others = FG.WishedBy(self.item[1])
    if others[1] then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("On the wishlist of " .. table.concat(others, ", "), 1, 0.82, 0, true)
    end
    if self.spec and self.spec.tip then
        self.spec.tip(self.entry)
    end
    GameTooltip:Show()
    placeTooltip()
end

-- A link built by hand went into the chat box but never got sent, so this
-- asks the client for its own. The modifier is read first since an uncached
-- item answers a moment later.
local function click(self, mouse)
    if mouse == "RightButton" then
        if self.spec.menu then
            self.spec.menu(self, self.item)
        end
        return
    end
    local chat = IsModifiedClick("CHATLINK")
    local obj = Item:CreateFromItemID(self.item[1])
    obj:ContinueOnItemLoad(function()
        local l = obj:GetItemLink()
        -- Opening the chat box from here taints its globals for the session,
        -- and the map pin's shift click then can't copy to the clipboard. A
        -- closed chat box gets the link printed instead.
        local used
        if chat then
            used = ChatFrameUtil.InsertLink(l)
        else
            used = HandleModifiedItemClick(l)
        end
        if not used then
            DEFAULT_CHAT_FRAME:AddMessage(l)
        end
    end)
end

local OUTLINE, FULL =
    "Interface\\AddOns\\ForeverGearDB\\Media\\star.svg", "Interface\\AddOns\\ForeverGearDB\\Media\\star-full.svg"

-- An outline while not wanted, gold while wanted and green once got. Rows
-- paint on every scroll, so the svg only loads again when it changes.
local function paintStar(star, hover)
    local wish = FG.Wished(star:GetParent().item[1])
    local file = wish and FULL or OUTLINE
    if star.file ~= file then
        star.file = file
        star.art:SetSVG(file)
    end
    star.art:SetVertexColor(unpack(hover and C.bright or wish == nil and C.muted or wish == true and C.gold or GREEN))
end

-- the star sits over the row, so it hands the row's tooltip on
local function starEnter(self)
    paintStar(self, true)
    showTooltip(self:GetParent())
end

local function starLeave(self)
    paintStar(self)
    GameTooltip_Hide()
end

local function starClick(self)
    FG.ToggleWish(self:GetParent().item[1])
end

local function buildStar(button)
    local star = CreateFrame("Button", nil, button)
    star:SetSize(18, 18)
    star:SetPoint("LEFT", 8, 0)
    star.art = star:CreateVectorGraphics(nil, "ARTWORK")
    star.art:SetAllPoints()
    star:SetScript("OnClick", starClick)
    star:SetScript("OnEnter", starEnter)
    star:SetScript("OnLeave", starLeave)
    button.star = star
end

-- The recipe that teaches the craft when there is one. A trainer's craft
-- says so, and a drop says where a click takes you.
local function sourceEnter(self)
    local item = self:GetParent().item
    self.art:SetVertexColor(unpack(C.bright))
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    if item[SOURCE_ITEM] then
        GameTooltip:SetItemByID(item[SOURCE_ITEM])
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(D.sourceLine(item), 1, 0.82, 0, true)
    else
        GameTooltip:SetText(D.sourceLine(item), 1, 1, 1, 1, true)
        -- no recipe item teaches it
        if item[SOURCE] then
            GameTooltip:AddLine("Learned from a trainer.", 0.6, 0.6, 0.6)
        end
    end
    if item.source.hint then
        GameTooltip:AddLine(item.source.hint, 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
    placeTooltip()
end

local function sourceClick(self)
    local item = self:GetParent().item
    if item.source.open then
        item.source.open(item[1])
    end
end

local function sourceLeave(self)
    self.art:SetVertexColor(unpack(C.soft))
    GameTooltip_Hide()
end

-- the icon in the Source column, half as wide as the item's, a button of its
-- own so its hover says the source. The skull and the coin are svgs.
local function buildSource(button)
    local mark = CreateFrame("Button", nil, button)
    mark:SetSize(18, 18)
    -- a vendor's price sits right of its icon
    mark.count = S.text(button, 11, C.soft)
    mark.count:SetPoint("LEFT", mark, "RIGHT", 3, 0)
    mark.icon = mark:CreateTexture(nil, "ARTWORK")
    mark.icon:SetAllPoints()
    mark.art = mark:CreateVectorGraphics(nil, "ARTWORK")
    mark.art:SetAllPoints()
    mark.art:SetVertexColor(unpack(C.soft))
    mark:SetScript("OnEnter", sourceEnter)
    mark:SetScript("OnLeave", sourceLeave)
    mark:SetScript("OnClick", sourceClick)
    button.source = mark
end
D.buildSource = buildSource

-- A craft's profession icon, the quest atlas, the skull or the coin, shown
-- on the owner's mark. Rows come back on every scroll, so the art only
-- changes when the icon does.
local function sourceArt(mark, item)
    local source = item and item.source
    mark:SetShown(source ~= nil)
    local count = source and item.sourceCount
    mark.count:SetText(count or "")
    local shows = source and (item.sourceIcon or item[SOURCE_ICON] or source.atlas or source.svg)
    if shows and mark.shows ~= shows then
        mark.shows = shows
        mark.art:SetShown(shows == source.svg)
        mark.icon:SetShown(shows ~= source.svg)
        if shows == source.svg then
            mark.art:SetSVG(shows)
        elseif shows == source.atlas then
            mark.icon:SetAtlas(shows)
        else
            mark.icon:SetTexture(shows)
            -- an atlas row before left its own coords behind
            mark.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
    end
    return count
end
D.sourceArt = sourceArt

-- The 36 icon in its quality frame with the name to its right, 32 in from
-- the owner's left where the star ends. A row and the Upgrade finder's Now
-- row both start this way.
function D.itemHead(owner)
    owner.frame = S.panel("Frame", owner, C.bar, C.line)
    owner.frame:SetSize(36, 36)
    owner.frame:SetPoint("LEFT", 32, 0)
    owner.icon = owner.frame:CreateTexture(nil, "ARTWORK")
    owner.icon:SetPoint("TOPLEFT", 2, -2)
    owner.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    owner.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    owner.name = S.text(owner, 13)
    owner.name:SetPoint("TOPLEFT", owner.frame, "TOPRIGHT", 12, 0)
    owner.name:SetWordWrap(false)
    owner.pills = {}
end

-- Lays pills out under the name, each text or { text, bg, fg }. The ones
-- that don't fit before room stay off since the tooltip has every stat.
-- Returns the last pill shown and where the line ends, from the left.
function D.layPills(owner, pills, room)
    local prev, x, shown = nil, INDENT, 0
    for i, e in ipairs(pills) do
        local p = owner.pills[i] or S.pill(owner)
        owner.pills[i] = p
        if type(e) == "table" then
            p:Set(e[1], e[2], e[3])
        else
            p:Set(e)
        end
        if x + p:GetWidth() > room then
            break
        end
        x = x + p:GetWidth() + 4
        p:ClearAllPoints()
        if prev then
            p:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        else
            p:SetPoint("BOTTOMLEFT", owner.frame, "BOTTOMRIGHT", 12, 0)
        end
        p:Show()
        prev, shown = p, i
    end
    for i = shown + 1, #owner.pills do
        owner.pills[i]:Hide()
    end
    return prev, x
end

-- where the Source column starts, from the left of something as wide as a row
function D.room(owner)
    return owner:GetWidth() + COLS.source - PAD
end

local function buildRow(button)
    buildStar(button)
    D.itemHead(button)
    buildSource(button)
    button.badge = S.badge(button)
    button.badge:SetPoint("LEFT", button.name, "RIGHT", 8, 0)
    button.need = S.text(button, 10, C.muted)
    button.need:SetPoint("LEFT", button.badge, "RIGHT", 8, 0)
    button.need:SetPoint("RIGHT", button, "RIGHT", COLS.source - PAD, 0)
    button.need:SetWordWrap(false)
    button.was = S.text(button, 10, C.gold)
    button.was:SetWordWrap(false)
    button.slot = S.text(button, 12, C.soft)
    button.slot:SetPoint("TOPLEFT", button, "TOPRIGHT", COLS.slot + PAD, -10)
    button.kind = S.text(button, 10, C.muted)
    button.kind:SetPoint("TOPLEFT", button.slot, "BOTTOMLEFT", 0, -3)
    for _, col in ipairs({ "speed", "req", "ilvl", "last" }) do
        button[col] = S.text(button, 12, C.soft)
        button[col]:SetPoint("LEFT", button, "RIGHT", COLS[col] + PAD, 0)
    end
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("OnClick", click)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    -- after the scripts above, a later SetScript would drop the hover hooks
    S.hover(button)
end

-- A consumable's effect is a sentence, so it goes where the was goes and
-- the row gets no pills. Split once per item since the rows come back to it
-- on every scroll.
local function itemPills(item, effect)
    item.pills = item.pills or (effect and {} or pillTexts(item[9]))
    return item.pills
end

local function row(button, item)
    if not button.icon then
        buildRow(button)
    end
    local how = button.spec
    button.item = item
    button.icon:SetTexture(C_Item.GetItemIconByID(item[1]))
    button.frame:SetBackdropBorderColor(unpack(S.quality[item[3]]))
    paintStar(button.star, button.star:IsMouseOver())
    button.name:SetText("[" .. item[2] .. "]")
    button.name:SetTextColor(unpack(item[4] == FG.HIDDEN and RED or S.quality[item[3]]))
    local st = how.badge and how.badge(button.entry) or STATUS[item[4]]
    button.badge:Set(st[1], st[2], st[3])
    -- with a price the icon moves left so the two sit centred together
    local count = sourceArt(button.source, item)
    button.source:SetPoint("CENTER", button, "RIGHT", (COLS.source + COLS.slot) / 2 - (count and 10 or 0), 0)
    -- where the Source column starts, from the row's left. The name, its
    -- badge and the stat line stop before it.
    local room = D.room(button)
    button.name:SetWidth(
        math.max(1, math.min(button.name:GetUnboundedStringWidth(), room - INDENT - 8 - button.badge:GetWidth()))
    )
    local spec = item[SPEC]
    button.need:SetText(spec == "" and item[15] or item[15] == "" and spec or item[15] .. ", " .. spec)

    local mode = modeOf(item)
    local effect = mode == "consumable" and item[9] ~= "" and item[9]
    local prev, x = D.layPills(button, how.pills and how.pills(item) or itemPills(item, effect), room)
    button.was:ClearAllPoints()
    if prev then
        button.was:SetPoint("LEFT", prev, "RIGHT", 8, 0)
    else
        button.was:SetPoint("BOTTOMLEFT", button.frame, "BOTTOMRIGHT", 12, 2)
    end
    -- a long was cuts off with dots before the Slot column, the tooltip has it all
    button.was:SetWidth(math.max(1, room - x - 4))
    if item[13] == true then
        button.was:SetText(mode == "recipe" and "from Era" or "not read yet")
        button.was:SetTextColor(unpack(C.muted))
    elseif effect then
        button.was:SetText(item[10] and effect .. "  |cfff2c86bwas " .. item[10] .. "|r" or effect)
        button.was:SetTextColor(unpack(C.soft))
    else
        button.was:SetText(item[10] and "was " .. item[10] or "")
        button.was:SetTextColor(unpack(C.gold))
    end

    button.slot:SetText(item[5])
    button.kind:SetText(item[6])
    local v = item[SPEED]
    button.speed:SetText(v == 0 and "" or mode == "recipe" and v or ("%.2f"):format(v / 1000))
    button.req:SetText(item[7])
    button.ilvl:SetText(item[8])
    how.last(item, button.last)
    -- a row on screen goes ahead of the ones loading in the background
    if FG.NeedsLearning(item) then
        FG.Learn(item, FG.OnLearned)
    end
end

-- a row outside a list, for a button with a spec of its own
D.paintRow = row

-- A list's rows may hold something else than items, like the Changes
-- page's changes. spec.item(e) hands back the item to paint, then
-- spec.paint(button, e) adds what's its own.
local function paint(button, e)
    local spec = button.spec
    button.entry = e
    row(button, spec.item and spec.item(e) or e)
    if spec.paint then
        spec.paint(button, e)
    end
end

-- every list made, so a learned row repaints wherever it shows
local lists = {}

function FG.RepaintRow(item)
    for _, l in ipairs(lists) do
        local e = l.spec.element and l.spec.element(item) or item
        local frame = e and l.box:FindFrame(e)
        if frame then
            paint(frame, e)
        end
    end
end

-- Column headers, anchored to the scroll box like the rows so they line up.
-- Each one spans its whole column, so a click anywhere over it sorts. The
-- spec reads and sets the sort, and may rename a header by mode.
local function header(l, h, left, right)
    local spec = l.spec
    local b = CreateFrame("Button", nil, l.frame)
    b:SetPoint("TOPLEFT", l.edge, left and "TOPRIGHT" or "TOPLEFT", left or 0, 36)
    b:SetPoint("BOTTOMRIGHT", l.edge, "TOPRIGHT", right, 6)
    b.text = S.label(b, h[1])
    b.text:SetPoint("LEFT", h.pad or PAD, 0)
    -- the auction house's arrow, flipped the same way it flips it
    b.arrow = b:CreateTexture(nil, "OVERLAY")
    b.arrow:SetAtlas("auctionhouse-ui-sortarrow", true)
    b.arrow:SetPoint("LEFT", b.text, "RIGHT", 4, 0)
    b.arrow:SetVertexColor(unpack(C.gold))
    if left then
        local edge = S.rule(b, true)
        edge:SetPoint("TOPLEFT", 0, -7)
        edge:SetPoint("BOTTOMLEFT", 0, 7)
    end
    b:SetScript("OnClick", function()
        local key, dir = spec.sort()
        spec.setSort(h[2], key == h[2] and -dir or 1)
    end)
    b:SetScript("OnEnter", function(self)
        self.text:SetTextColor(unpack(C.gold))
    end)
    b:SetScript("OnLeave", function()
        l:Paint()
    end)
    b.h = h
    l.headers[#l.headers + 1] = b
end

local LIST = {}
LIST.__index = LIST

-- the found rows, keep holding the scroll where it is
function LIST:Show(found, keep)
    self.box:SetDataProvider(CreateDataProvider(found), keep)
end

-- header names, colors and the sort arrow
function LIST:Paint()
    local key, dir = self.spec.sort()
    local mode = self.spec.mode and self.spec.mode()
    for _, b in ipairs(self.headers) do
        local h = b.h
        b.text:SetText((h.modes and h.modes[mode] or h[1]):upper())
        local on = h[2] == key
        b.text:SetTextColor(unpack(on and C.gold or C.muted))
        b.arrow:SetShown(on)
        if on then
            b.arrow:SetTexCoord(0, 1, dir == 1 and 0 or 1, dir == 1 and 1 or 0)
        end
    end
end

-- Each header is { text, sort key } and may rename itself by mode. The spec
-- reads the sort and sets it, and fills the last column. pills(item) can
-- stand in for the stat line, menu(row, item) opens on a right click and
-- top leaves room over the rows.
function FG.NewList(parent, spec)
    local l = setmetatable({ spec = spec, headers = {}, frame = parent }, LIST)
    -- the rows' top edge without the room, what the headers line up with
    local edge = CreateFrame("Frame", nil, parent)
    edge:SetPoint("TOPLEFT", 6, -36)
    edge:SetPoint("TOPRIGHT", -18, -36)
    edge:SetHeight(1)
    l.edge = edge
    local box = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
    box:SetPoint("TOPLEFT", 6, -36 - (spec.top or 0))
    box:SetPoint("BOTTOMRIGHT", -18, 38)
    local scroll = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    scroll:SetPoint("TOPLEFT", box, "TOPRIGHT", 4, 0)
    scroll:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 4, 0)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(52)
    view:SetElementInitializer("Button", function(button, e)
        button.spec = spec
        paint(button, e)
    end)
    ScrollUtil.InitScrollBoxListWithScrollBar(box, scroll, view)
    l.box = box

    local h = spec.headers
    -- the item header starts where the names do, past the star and icon
    h[1].pad = INDENT
    local edges = { nil, COLS.source, COLS.slot, COLS.speed, COLS.req, COLS.ilvl, COLS.last, 0 }
    header(l, h[1], nil, COLS.source)
    for i = 2, #h do
        header(l, h[i], edges[i], edges[i + 1])
    end
    local headLine = S.rule(parent)
    headLine:SetPoint("TOPLEFT", 0, -30)
    headLine:SetPoint("TOPRIGHT", 0, -30)
    local foot = S.rule(parent)
    foot:SetPoint("BOTTOMLEFT", 0, 36)
    foot:SetPoint("BOTTOMRIGHT", 0, 36)
    lists[#lists + 1] = l
    return l
end
