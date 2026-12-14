local _, FG = ...

-- the window's look, flat textures and backdrops with no stock panel art

local S = {}
FG.Skin = S

local WHITE = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\FRIZQT__.TTF"

S.color = {
    bg = { 0.090, 0.082, 0.059 },
    bar = { 0.129, 0.114, 0.082 },
    line = { 0.227, 0.204, 0.165 },
    frame = { 0.420, 0.353, 0.227 },
    field = { 0.063, 0.059, 0.047 },
    chip = { 0.133, 0.122, 0.098 },
    chipOn = { 0.227, 0.184, 0.102 },
    edgeOn = { 0.788, 0.635, 0.290 },
    pill = { 0.110, 0.141, 0.094 },
    gold = { 0.949, 0.784, 0.420 },
    text = { 0.937, 0.910, 0.839 },
    soft = { 0.847, 0.816, 0.737 },
    muted = { 0.659, 0.624, 0.541 },
    bright = { 1, 0.953, 0.839 },
    pillText = { 0.812, 0.910, 0.769 },
    dark = { 0.051, 0.047, 0.039 },
}
local C = S.color

-- quality colors lifted a little so they read on the dark ground
S.quality = {
    { 0.937, 0.910, 0.839 },
    { 0.408, 0.871, 0.322 },
    { 0.353, 0.663, 1 },
    { 0.753, 0.533, 0.969 },
    { 1, 0.604, 0.235 },
}

function S.panel(frameType, parent, bg, edge)
    local f = CreateFrame(frameType, nil, parent, "BackdropTemplate")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(unpack(bg))
    f:SetBackdropBorderColor(unpack(edge))
    return f
end

function S.text(parent, size, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, "")
    fs:SetTextColor(unpack(color or C.text))
    fs:SetJustifyH("LEFT")
    return fs
end

function S.fill(parent, color, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetTexture(WHITE)
    t:SetVertexColor(unpack(color))
    return t
end

-- a 1px divider line, the caller anchors both ends
function S.rule(parent, vertical)
    local t = S.fill(parent, C.line, "ARTWORK")
    if vertical then
        t:SetWidth(1)
    else
        t:SetHeight(1)
    end
    return t
end

local function fade(tex, to)
    local group = tex:CreateAnimationGroup()
    group:SetToFinalAlpha(true)
    local a = group:CreateAnimation("Alpha")
    a:SetFromAlpha(to == 0 and 0.12 or 0)
    a:SetToAlpha(to)
    a:SetDuration(0.15)
    a:SetSmoothing(to == 0 and "IN" or "OUT")
    return group
end

-- A soft gold wash fades in under the cursor, and a backdrop button's edge
-- lights up. b.edge is the edge color to go back to.
function S.hover(b)
    local glow = S.fill(b, C.gold, "ARTWORK")
    glow:SetAllPoints()
    glow:SetAlpha(0)
    local fadeIn, fadeOut = fade(glow, 0.12), fade(glow, 0)
    b:HookScript("OnEnter", function(self)
        fadeOut:Stop()
        fadeIn:Play()
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(C.gold))
        end
    end)
    b:HookScript("OnLeave", function(self)
        fadeIn:Stop()
        fadeOut:Play()
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(self.edge or C.line))
        end
    end)
end

-- a column's name at its top, returns where what's under it starts
function S.title(parent, text)
    local fs = S.text(parent, 14, C.gold)
    fs:SetPoint("TOPLEFT", 16, -16)
    fs:SetText(text)
    return -44
end

function S.label(parent, text)
    local fs = S.text(parent, 10, C.muted)
    fs:SetText(text:upper())
    return fs
end

-- A toggle chip. on only sets the look and the caller keeps the state.
function S.chip(parent, onClick)
    local b = S.panel("Button", parent, C.chip, C.line)
    b:SetHeight(26)
    b.label = S.text(b, 11, C.soft)
    b.label:SetPoint("LEFT", 10, 0)
    b.count = S.text(b, 10, C.muted)
    b.count:SetPoint("LEFT", b.label, "RIGHT", 6, 0)
    b:SetScript("OnClick", onClick)
    S.hover(b)
    function b:Set(text, count, color)
        self.label:SetText(text)
        self.count:SetText(count or "")
        self.color = color
        local w = self.label:GetStringWidth() + 20
        if count then
            w = w + self.count:GetStringWidth() + 6
        end
        self:SetWidth(math.ceil(w))
    end
    function b:SetOn(on)
        self.edge = on and C.edgeOn or C.line
        self:SetBackdropColor(unpack(on and C.chipOn or C.chip))
        self:SetBackdropBorderColor(unpack(self:IsMouseOver() and C.gold or self.edge))
        self.label:SetTextColor(unpack(self.color or (on and C.bright or C.soft)))
        self.count:SetTextColor(unpack(on and C.gold or C.muted))
    end
    return b
end

-- a chip that is a plain button, never on, 28 tall next to a field
function S.button(parent, text, onClick, tall)
    local b = S.chip(parent, onClick)
    b:Set(text)
    b:SetOn(false)
    if tall then
        b:SetHeight(28)
    end
    return b
end

-- a tooltip above b, a white title and a wrapped line for each text
function S.tip(b, title, ...)
    local lines = { ... }
    b:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(title, 1, 1, 1)
        for _, line in ipairs(lines) do
            GameTooltip:AddLine(line, nil, nil, nil, true)
        end
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", GameTooltip_Hide)
end

-- Lays chips out left to right and wraps them at width, hidden ones take no
-- room. Returns the height used.
function S.flow(chips, parent, x, y, width)
    local cx, cy = 0, 0
    for _, b in ipairs(chips) do
        if b:IsShown() then
            if cx > 0 and cx + b:GetWidth() > width then
                cx, cy = 0, cy + 32
            end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", parent, "TOPLEFT", x + cx, y - cy)
            cx = cx + b:GetWidth() + 6
        end
    end
    return cy + 26
end

-- A thin bar with a gold thumb, in whole steps from low to high. onChange
-- runs only when the value moves.
function S.slider(parent, width, low, high, onChange)
    local s = CreateFrame("Slider", nil, parent)
    s:SetSize(width, 16)
    s:SetOrientation("HORIZONTAL")
    s:SetMinMaxValues(low, high)
    s:SetValueStep(1)
    s:SetObeyStepOnDrag(true)
    local track = S.fill(s, C.line)
    track:SetHeight(4)
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    s:SetThumbTexture(WHITE)
    local thumb = s:GetThumbTexture()
    thumb:SetSize(8, 16)
    thumb:SetVertexColor(unpack(C.gold))
    s:SetScript("OnValueChanged", function(self, v)
        if v ~= self.last then
            self.last = v
            onChange(v)
        end
    end)
    -- the value from the saved setting, without onChange
    function s:Set(v)
        self.last = v
        self:SetValue(v)
    end
    return s
end

-- A column taller than the window, with the item list's scroll bar down its
-- right edge so people find what's under the fold
function S.scroll(parent)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    bar:SetPoint("TOPRIGHT", sf, -4, -6)
    bar:SetPoint("BOTTOMRIGHT", sf, -4, 6)
    bar:SetFrameLevel(sf:GetFrameLevel() + 5)
    ScrollUtil.InitScrollFrameWithScrollBar(sf, bar)
    sf:EnableMouseWheel(true)
    -- the range isn't sent on the first layout, so the bar reads it again
    -- a frame after the column shows
    local fit = sf:GetScript("OnScrollRangeChanged")
    local function refit()
        sf:UpdateScrollChildRect()
        fit(sf, 0, sf:GetVerticalScrollRange())
    end
    sf:SetScript("OnShow", function()
        C_Timer.After(0, refit)
    end)
    return sf
end

-- the column a page part scrolls in, under the search row or right of
-- anchor, with a rule down its right side
function S.column(page, width, anchor)
    local scroll = S.scroll(page)
    if anchor then
        scroll:SetPoint("TOPLEFT", anchor, "TOPRIGHT")
        scroll:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT")
    else
        scroll:SetPoint("TOPLEFT", 1, -52)
        scroll:SetPoint("BOTTOMLEFT", 1, 1)
    end
    scroll:SetWidth(width)
    local line = S.rule(page, true)
    line:SetPoint("TOPRIGHT", scroll)
    line:SetPoint("BOTTOMRIGHT", scroll)
    return scroll
end

function S.field(parent, width)
    local eb = S.panel("EditBox", parent, C.field, C.line)
    eb:SetSize(width, 28)
    eb:SetFont(FONT, 12, "")
    eb:SetTextColor(unpack(C.text))
    eb:SetTextInsets(10, 10, 0, 0)
    eb:SetAutoFocus(false)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    eb:SetScript("OnEnterPressed", eb.ClearFocus)
    eb:SetScript("OnEditFocusGained", function(self)
        self:SetBackdropBorderColor(unpack(C.edgeOn))
    end)
    eb:SetScript("OnEditFocusLost", function(self)
        self:SetBackdropBorderColor(unpack(C.line))
    end)
    return eb
end

-- A field with a grey hint while empty and an x at the end that empties
-- it. The text stops short of the x. onChange runs on every key.
function S.search(parent, width, hint, onChange)
    local eb = S.field(parent, width)
    local placeholder = S.text(eb, 12, C.muted)
    placeholder:SetPoint("LEFT", 10, 0)
    placeholder:SetText(hint)
    local wipeText = S.close(eb, function()
        eb:SetText("")
        eb:ClearFocus()
    end)
    wipeText:SetPoint("RIGHT")
    wipeText:Hide()
    eb:SetTextInsets(10, 32, 0, 0)
    eb:SetScript("OnTextChanged", function(self)
        local empty = self:GetText() == ""
        placeholder:SetShown(empty)
        wipeText:SetShown(not empty)
        onChange()
    end)
    return eb
end

-- A page's top row: the search, Clear filters on the right and a rule
-- under both. onClear resets the page's filters, then the search empties
-- and its onChange runs once more.
function S.searchRow(page, width, hint, onChange, onClear)
    local search = S.search(page, width - 32 - 120, hint, onChange)
    search:SetPoint("TOPLEFT", 16, -11)
    S.button(page, "Clear filters", function()
        onClear()
        search:SetText("")
    end, true):SetPoint("TOPRIGHT", -16, -11)
    local line = S.rule(page)
    line:SetPoint("TOPLEFT", 1, -51)
    line:SetPoint("TOPRIGHT", -1, -51)
    return search
end

-- looks like a field, opens a radio menu. extra(root) adds to the menu
-- after the radios.
-- tip(tooltip, value) fills a tooltip for an option, when given
function S.select(parent, width, values, get, set, extra, tip)
    local b = S.panel("Button", parent, C.field, C.line)
    b:SetSize(width, 28)
    b.value = S.text(b, 12, C.text)
    b.value:SetPoint("LEFT", 10, 0)
    b.value:SetPoint("RIGHT", -24, 0)
    b.value:SetWordWrap(false)
    -- a small v drawn from two lines
    for side = -1, 1, 2 do
        local t = S.fill(b, C.muted, "OVERLAY")
        t:SetSize(7, 2)
        t:SetPoint("RIGHT", -10 - (side + 1) * 2.5, 0)
        t:SetRotation(-side * math.pi / 4)
    end
    S.hover(b)
    b:SetScript("OnClick", function(self)
        MenuUtil.CreateContextMenu(self, function(_, root)
            for _, v in ipairs(values) do
                local option = root:CreateRadio(v, function()
                    return get() == v
                end, function()
                    set(v)
                end)
                if tip then
                    option:SetTooltip(function(tooltip)
                        tip(tooltip, v)
                    end)
                end
            end
            if extra then
                extra(root)
            end
        end)
    end)
    function b:Update()
        self.value:SetText(get())
    end
    return b
end

-- A small filled tag with centered text, as wide as the text plus pad.
-- Badges and stat pills are both this.
local function tag(parent, height, size, pad, bg, fg)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(height)
    f.bg = S.fill(f, bg, "ARTWORK")
    f.bg:SetAllPoints()
    f.text = S.text(f, size, fg)
    f.text:SetPoint("CENTER", 0, 0)
    f.pad = pad
    return f
end

local function fit(f, text)
    f.text:SetText(text)
    f:SetWidth(math.ceil(f.text:GetStringWidth()) + f.pad)
end

function S.badge(parent)
    local f = tag(parent, 14, 9, 10, C.chip, C.dark)
    function f:Set(text, bg, fg)
        self.text:SetTextColor(unpack(fg))
        self.bg:SetVertexColor(unpack(bg))
        fit(self, text:upper())
    end
    return f
end

-- a stat pill, green unless the caller hands its own colors
function S.pill(parent)
    local f = tag(parent, 16, 10, 12, C.pill, C.pillText)
    function f:Set(text, bg, fg)
        self.bg:SetVertexColor(unpack(bg or C.pill))
        self.text:SetTextColor(unpack(fg or C.pillText))
        fit(self, text)
    end
    return f
end

function S.close(parent, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(28, 28)
    for _, angle in ipairs({ math.pi / 4, -math.pi / 4 }) do
        local t = S.fill(b, C.soft, "ARTWORK")
        t:SetSize(16, 2)
        t:SetPoint("CENTER")
        t:SetRotation(angle)
    end
    S.hover(b)
    b:SetScript("OnClick", onClick)
    return b
end
