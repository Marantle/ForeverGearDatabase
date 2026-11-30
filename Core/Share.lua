local _, FG = ...

-- A set as one line of text to paste to a friend, and back. The line
-- carries the weights, caps, planned gear with enchants and the values
-- given to uses and procs. The filters stay out of it. It looks like
-- FGDB1;Holy;w Int=1,SP=0.8;c Hit=9;g 1=16955.1891,2=18814;x 19019=20
local HEAD = "FGDB1"

local function pairsText(t, each)
    local out = {}
    for k, v in pairs(t or {}) do
        local text = each(k, v)
        if text then
            out[#out + 1] = text
        end
    end
    table.sort(out)
    return table.concat(out, ",")
end

local function plain(k, v)
    return k .. "=" .. v
end

function FG.ShareText(name, set)
    local gear = pairsText(set.worn, function(inv, e)
        return type(e) == "table" and inv .. "=" .. e[1] .. (e[3] and "." .. e[3] or "") or nil
    end)
    return table.concat({
        HEAD,
        (name:gsub("[;,=]", "")),
        "w " .. pairsText(set.weights, plain),
        "c " .. pairsText(set.caps, plain),
        "g " .. gear,
        "x " .. pairsText(set.extra, plain),
    }, ";")
end

local function readPairs(text, number)
    local t = {}
    for k, v in (text or ""):gmatch("([^,=]+)=([^,]+)") do
        local n = tonumber(v)
        if n then
            t[number and tonumber(k) or k] = n
        end
    end
    return t
end

-- the name and the set in a line, or nil when it isn't one
function FG.ReadShare(text)
    local parts = { strsplit(";", strtrim(text)) }
    if parts[1] ~= HEAD or not parts[2] or parts[2] == "" then
        return
    end
    local found = {}
    for i = 3, #parts do
        local tag, body = parts[i]:match("^(%a) ?(.*)$")
        if tag then
            found[tag] = body
        end
    end
    local set = { weights = readPairs(found.w), caps = readPairs(found.c), extra = readPairs(found.x, true) }
    -- the planned pieces take their stat line from the list
    local gear
    for inv, id, enchant in (found.g or ""):gmatch("(%d+)=(%d+)%.?(%d*)") do
        local item = FG.D.byId[tonumber(id)]
        gear = gear or { when = time() }
        gear[tonumber(inv)] = { tonumber(id), item and item[9] or "", tonumber(enchant) }
    end
    set.worn = gear
    return parts[2], set
end
