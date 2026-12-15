local _, FG = ...

-- What's new for this character. ForeverGearDBSettings.news[character] is
-- { version, time }: the newest release it marked seen and when. A change
-- that came with a release goes by its version, since a build can be out a
-- day before the release that ships it. A scan of your own goes by its time.

local L = FG.ChangeList
local RELEASES = FG.RELEASES
-- newest first, so a lower number is newer
local RANK = {}
for i, r in ipairs(RELEASES) do
    RANK[r[1]] = i
end
-- the changes that matter to someone who has the item
local MATTERS = { changed = true, gone = true }

local seen
local f = CreateFrame("Frame")

-- where an item is kept, best first
FG.WHERE = { "Worn", "Bags", "Bank" }

function FG.WornIds(out)
    wipe(out)
    for slot = 1, 18 do
        local id = GetInventoryItemID("player", slot)
        if id then
            out[id] = true
        end
    end
    return out
end

-- the WHERE index, nil when the character doesn't have it
function FG.WhereIs(id, worn)
    if worn[id] then
        return 1
    elseif C_Item.GetItemCount(id) > 0 then
        return 2
    elseif C_Item.GetItemCount(id, true) > 0 then
        return 3
    end
end

-- a character that last ran a newer copy than this one has seen it all
function FG.NewRelease(version)
    return (RANK[version] or 1) < (RANK[seen[1]] or 0)
end

-- a change this character hasn't seen that matters if it has the item.
-- version is nil for a scan of your own.
function FG.IsNews(kind, version, from, day)
    if not MATTERS[kind] then
        return false
    elseif from == "scan" then
        return day > seen[2]
    end
    return FG.NewRelease(version)
end

function FG.MarkNewsSeen()
    seen[1], seen[2] = RELEASES[1][1], time()
end

-- Whether any item this character has changed since it last looked. Reads
-- History.lua and the log raw, as the item rows aren't counted until the
-- window opens.
local function anyNews()
    local worn = FG.WornIds({})
    for _, h in ipairs(FG.HISTORY) do
        local kind, from, version = L.decode(h)
        if FG.IsNews(kind, version, from, h[1]) and FG.WhereIs(h[2], worn) then
            return true
        end
    end
    for _, e in ipairs(ForeverGearDBSettings.log) do
        if FG.IsNews(e[3], nil, "scan", e[1]) and FG.WhereIs(e[2], worn) then
            return true
        end
    end
    return false
end

local function check()
    if InCombatLockdown() then
        f:RegisterEvent("PLAYER_REGEN_ENABLED")
    elseif anyNews() then
        FG.ShowNews()
    end
end

f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        local all = ForeverGearDBSettings.news
        local me = FG.Me()
        -- a character new to this starts on the release before, so the
        -- update that brought the page has something to show
        all[me] = all[me] or { (RELEASES[2] or RELEASES[1])[1], time() }
        seen = all[me]
        -- the bags and the bank count come in a moment after login
        if ForeverGearDBSettings.newsPopup then
            C_Timer.After(5, check)
        end
    else
        f:UnregisterEvent("PLAYER_REGEN_ENABLED")
        check()
    end
end)
