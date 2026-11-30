local _, FG = ...

local S = FG.Skin
local C = S.color

-- the one Pawn call the finder reads its scales through
function FG.PawnInstalled()
    return PawnGetAllScalesEx ~= nil
end

-- The addons that fill in what the game files don't have. The list works
-- without them, so the panel only says what each one adds.
local ADDONS = {
    {
        "AtlasLoot Forever",
        "Boss drops in the Source column, PvP gear marks and Where to farm in the Upgrade finder. Install its Core and its Dungeons and Raids module.",
        FG.DropsInstalled,
    },
    {
        "Questie",
        "The quest that gives each item, and the green rewards of quests from level 45 up in both pages.",
        FG.QuestsInstalled,
    },
    {
        "Pawn",
        "Your Pawn scales under From Pawn in the Upgrade finder's Presets menu.",
        FG.PawnInstalled,
    },
}

local WIDTH, PAD = 360, 16

local function anyMissing()
    for _, a in ipairs(ADDONS) do
        if not a[3]() then
            return true
        end
    end
end

-- one addon's name, its state and what it adds
local function addonRow(parent, addon)
    local row = CreateFrame("Frame", nil, parent)
    row:SetWidth(WIDTH - PAD * 2)
    local name = S.text(row, 13, C.text)
    name:SetPoint("TOPLEFT")
    name:SetText(addon[1])
    row.state = S.badge(row)
    row.state:SetPoint("TOPRIGHT", 0, -1)
    local about = S.text(row, 11, C.soft)
    about:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
    about:SetWidth(WIDTH - PAD * 2)
    about:SetText(addon[2])
    -- returns the height, which a wrapped line only knows once it's shown
    function row:Paint()
        if addon[3]() then
            self.state:Set("On", FG.D.GREEN, C.dark)
        else
            self.state:Set("Missing", C.chip, C.muted)
        end
        local height = name:GetStringHeight() + 4 + about:GetStringHeight()
        self:SetHeight(height)
        return height
    end
    return row
end

local function helpPanel(win)
    local panel = S.panel("Frame", win, C.bg, C.frame)
    panel:SetWidth(WIDTH)
    panel:SetPoint("TOPRIGHT", -10, -50)
    panel:SetFrameLevel(win:GetFrameLevel() + 20)
    panel:EnableMouse(true)
    panel:Hide()

    local head = S.text(panel, 14, C.gold)
    head:SetPoint("TOPLEFT", PAD, -PAD)
    head:SetText("Supported addons")
    S.close(panel, function()
        panel:Hide()
    end):SetPoint("TOPRIGHT", -6, -6)
    local intro = S.text(panel, 11, C.muted)
    intro:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -6)
    intro:SetWidth(WIDTH - PAD * 2)
    intro:SetText("Forever Gear Database works without these. Each one adds what its line says.")

    -- each row hangs under the one above, so only the panel's height needs
    -- adding up
    local rows, above = {}, intro
    for i, addon in ipairs(ADDONS) do
        local row = addonRow(panel, addon)
        row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -14)
        rows[i], above = row, row
    end

    panel:SetScript("OnShow", function()
        local height = PAD + head:GetStringHeight() + 6 + intro:GetStringHeight() + PAD
        for _, row in ipairs(rows) do
            height = height + 14 + row:Paint()
        end
        panel:SetHeight(height)
    end)
    return panel
end

-- The ? in the title bar. A gold dot on it says one of the addons is missing.
function FG.HelpButton(bar, win)
    local panel = helpPanel(win)
    local b = CreateFrame("Button", nil, bar)
    b:SetSize(28, 28)
    local mark = S.text(b, 16, C.soft)
    mark:SetPoint("CENTER", 1, 0)
    mark:SetText("?")
    local dot = S.fill(b, C.gold, "OVERLAY")
    dot:SetSize(6, 6)
    dot:SetPoint("TOPRIGHT", -3, -3)
    S.hover(b)
    b:SetScript("OnClick", function()
        panel:SetShown(not panel:IsShown())
    end)
    b:SetScript("OnShow", function()
        dot:SetShown(anyMissing())
    end)
    return b
end
