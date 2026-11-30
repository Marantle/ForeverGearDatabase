local _, FG = ...

local btn = CreateFrame("Button", "ForeverGearDBMinimap", Minimap)
btn:SetSize(31, 31)
btn:SetFrameStrata("MEDIUM")
btn:SetFrameLevel(8)
btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
btn:RegisterForDrag("LeftButton")
btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local bg = btn:CreateTexture(nil, "BACKGROUND")
bg:SetSize(20, 20)
bg:SetPoint("TOPLEFT", 7, -5)
bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

local icon = btn:CreateTexture(nil, "ARTWORK")
icon:SetSize(17, 17)
icon:SetPoint("TOPLEFT", 7, -6)
icon:SetTexture("Interface\\Icons\\INV_Sword_39")

local border = btn:CreateTexture(nil, "OVERLAY")
border:SetSize(53, 53)
border:SetPoint("TOPLEFT")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

local function place()
    local a = math.rad(ForeverGearDBSettings.minimapAngle)
    local r = Minimap:GetWidth() / 2 + 5
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

-- only runs while it's being dragged
local function follow()
    local mx, my = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    local x, y = GetCursorPosition()
    ForeverGearDBSettings.minimapAngle = math.deg(math.atan2(y / scale - my, x / scale - mx))
    place()
end

btn:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", follow)
end)
btn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
end)
btn:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then
        FG.OpenSettings()
    else
        FG.Toggle()
    end
end)
btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Forever Gear Database")
    GameTooltip:AddLine("Click to show the item list.", 1, 1, 1)
    GameTooltip:AddLine("Right click for the settings.", 1, 1, 1)
    GameTooltip:AddLine("Drag to move this button.", 1, 1, 1)
    GameTooltip:Show()
end)
btn:SetScript("OnLeave", GameTooltip_Hide)

function FG.ShowMinimap()
    btn:SetShown(ForeverGearDBSettings.minimap)
    place()
end
