local _, FG = ...

-- ForeverGearDBSettings.wish[character][id] is true while wanted and the
-- time it turned up once the character has it, so every character's list
-- sits in one place and the tooltip can name the others.
local me, mine
local watch = CreateFrame("Frame")

-- The bank counts too since an item put away there was still got. Returns
-- whether anything turned up.
local function check()
    local waiting, got = false, false
    for id, v in pairs(mine) do
        if v == true then
            if C_Item.GetItemCount(id, true) > 0 then
                mine[id] = time()
                got = true
                local link = select(2, C_Item.GetItemInfo(id)) or ("item " .. id)
                FG.Print(link .. " from your wishlist is in your bags or bank.")
            else
                waiting = true
            end
        end
    end
    -- nothing left to wait for means no reason to hear every loot
    if waiting then
        watch:RegisterEvent("BAG_UPDATE_DELAYED")
    else
        watch:UnregisterEvent("BAG_UPDATE_DELAYED")
    end
    return got
end

watch:RegisterEvent("PLAYER_LOGIN")
watch:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        local all = ForeverGearDBSettings.wish
        me = FG.Me()
        all[me] = all[me] or {}
        mine = all[me]
    end
    if check() then
        FG.WishChanged()
    end
end)

-- nil, true or the time it turned up
function FG.Wished(id)
    return mine[id]
end

function FG.Wishes()
    return mine
end

function FG.ToggleWish(id)
    mine[id] = not mine[id] or nil
    -- an item turning up repaints everything, else just this one
    if check() then
        FG.WishChanged()
    else
        FG.WishChanged(id)
    end
end

-- the other characters that starred it, "Name" or "Name (got)"
function FG.WishedBy(id)
    local out = {}
    for who, list in pairs(ForeverGearDBSettings.wish) do
        if who ~= me and list[id] then
            out[#out + 1] = who:match("^[^-]+") .. (list[id] == true and "" or " (got)")
        end
    end
    table.sort(out)
    return out
end
