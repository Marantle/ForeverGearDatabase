local _, FG = ...

local S = FG.Skin
local C = S.color

-- The Upgrade finder's set picker. Its menu lists the sets, then New, Copy,
-- Rename, Share and Delete. A name is typed in a box that takes the picker's
-- place until Enter or Escape, and Delete asks first in the same spot.
-- onShare(name) puts the set's text where it can be copied. The caller
-- anchors what this returns and calls its Update on a refresh.
function FG.BuildSetPicker(parent, onShare)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(150, 28)
    local names, others = {}, {}
    local pick, nameBox, confirm, ask, naming

    local function askName(how)
        naming = how
        pick:Hide()
        nameBox:SetText(how == "rename" and FG.SetName() or "")
        nameBox:Show()
        nameBox:SetFocus()
    end

    -- your sets, then a submenu per other character with theirs
    pick = S.select(holder, 150, names, FG.SetLabel, FG.UseSet, function(root)
        local name = FG.SetLabel()
        for _, char in ipairs(FG.OtherSets(others)) do
            local sub = root:CreateButton(char.label)
            for _, setName in ipairs(char.names) do
                sub:CreateRadio(setName, function()
                    return FG.ShowsSet(setName, char.who)
                end, function()
                    FG.UseSet(setName, char.who)
                end)
            end
        end
        root:CreateDivider()
        root:CreateButton("New set", function()
            askName("new")
        end)
        root:CreateButton("Copy " .. name, function()
            askName("copy")
        end)
        root:CreateButton("Rename " .. name, function()
            askName("rename")
        end)
        root:CreateButton("Share " .. name, function()
            onShare(FG.SetName())
        end)
        -- the last set can't go
        if FG.SetCount() > 1 then
            root:CreateButton("Delete " .. name, function()
                ask:SetText(("Delete %s?"):format(name))
                pick:Hide()
                confirm:Show()
            end)
        end
    end)
    pick:SetPoint("LEFT")

    nameBox = S.field(holder, 150)
    nameBox:SetMaxLetters(24)
    nameBox:SetPoint("LEFT")
    nameBox:Hide()
    nameBox:SetScript("OnEnterPressed", function(self)
        local name = strtrim(self:GetText())
        if name ~= "" and not FG.HasSet(name, naming ~= "rename") then
            if naming == "rename" then
                FG.RenameSet(name)
            else
                FG.NewSet(name, naming == "copy")
            end
        end
        self:ClearFocus()
    end)
    nameBox:HookScript("OnEditFocusLost", function(self)
        self:Hide()
        pick:Show()
    end)

    -- Delete Holy? with a Delete and a Keep chip over the picker, on the
    -- window's ground so it covers the text beside it
    confirm = CreateFrame("Frame", nil, holder)
    confirm:SetPoint("TOPLEFT")
    confirm:SetSize(260, 28)
    confirm:SetFrameLevel(holder:GetFrameLevel() + 5)
    S.fill(confirm, C.bg):SetAllPoints()
    confirm:Hide()
    ask = S.text(confirm, 12, C.text)
    ask:SetPoint("LEFT")
    local function close()
        confirm:Hide()
        pick:Show()
    end
    local delete = S.button(confirm, "Delete", function()
        close()
        FG.DeleteSet()
    end)
    delete:SetPoint("LEFT", ask, "RIGHT", 10, 0)
    S.button(confirm, "Keep", close):SetPoint("LEFT", delete, "RIGHT", 6, 0)

    function holder.Update()
        FG.SetNames(names)
        pick:Update()
    end
    return holder
end
