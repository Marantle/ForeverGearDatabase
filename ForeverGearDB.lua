local ADDON, FG = ...

FG.VERSION = "0.24.10"

local DEFAULTS = {
    minimap = true,
    minimapAngle = 200,
    newsPopup = true,
}

BINDING_HEADER_FOREVERGEARDB = "Forever Gear Database"
BINDING_NAME_FOREVERGEARDB_TOGGLE = "Show the item list"

local category, layout = Settings.RegisterVerticalLayoutCategory("Forever Gear Database")

function FG.OpenSettings()
    Settings.OpenToCategory(category:GetID())
end

function FG.Print(text)
    print("|cfff2c86bForever Gear Database|r: " .. text)
end

-- What the chips, pills and weight boxes say for a stat whose short name
-- reads unclear. Items.lua keeps the short names.
FG.SHOWN = {
    SP = "Dmg=Heal",
    SpellDmg = "Spell Dmg",
    FireDmg = "Fire Dmg",
    FrostDmg = "Frost Dmg",
    ArcaneDmg = "Arcane Dmg",
    ShadowDmg = "Shadow Dmg",
    NatureDmg = "Nature Dmg",
    HolyDmg = "Holy Dmg",
    Pen = "Spell Pen",
    Dps = "Weapon DPS",
    MeleeDps = "Melee DPS",
    RangedDps = "Ranged DPS",
    Speed = "Weapon Speed",
    MeleeSpeed = "Melee Speed",
    RangedSpeed = "Ranged Speed",
}

-- a pill line's "+1.5% Crit" as its amount and name. %w since Mp5 and Hp5
-- end in a digit.
FG.STAT_PATTERN = "([%+%-][%d%.]+%%?) (%w+)"

-- "Ragnaros, Molten Core and 2 more" when other bosses or quests give it too
function FG.AndMore(text, n)
    return n and n > 0 and ("%s and %d more"):format(text, n) or text
end

-- "First Last-Realm", what the wishlist and the sets are kept under.
-- Forever's second UnitName value is the last name, not a realm.
function FG.Me()
    local first, last = UnitName("player")
    return first .. " " .. last .. "-" .. GetRealmName()
end

-- the binding body in Bindings.xml needs a global
function ForeverGearDB_Toggle()
    FG.Toggle()
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" and (...) == ADDON then
        ForeverGearDBSettings = ForeverGearDBSettings or {}
        for k, v in pairs(DEFAULTS) do
            if ForeverGearDBSettings[k] == nil then
                ForeverGearDBSettings[k] = v
            end
        end
        ForeverGearDBSettings.learned = ForeverGearDBSettings.learned or {}
        ForeverGearDBSettings.missing = ForeverGearDBSettings.missing or {}
        ForeverGearDBSettings.log = ForeverGearDBSettings.log or {}
        ForeverGearDBSettings.probed = ForeverGearDBSettings.probed or {}
        ForeverGearDBSettings.news = ForeverGearDBSettings.news or {}
        local wish = ForeverGearDBSettings.wish or {}
        ForeverGearDBSettings.wish = wish
        ForeverGearDBSettings.sets = ForeverGearDBSettings.sets or {}
        -- sets once kept their own wishlist, so any stars left there go
        -- back to the character
        for who, theirs in pairs(ForeverGearDBSettings.sets) do
            for _, set in pairs(theirs.list) do
                if set.wish then
                    wish[who] = wish[who] or {}
                    for id, v in pairs(set.wish) do
                        wish[who][id] = wish[who][id] or v
                    end
                    set.wish = nil
                end
            end
        end
        FG.ApplyLearned()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        -- the dev addon loads after this one, so its check waits for login
        if FG.Dev() then
            FG.ApplyProbed()
        end
        -- the key row only finds its binding once Bindings.xml is read
        local index = C_KeyBindings.GetBindingIndex("FOREVERGEARDB_TOGGLE")
        if index then
            layout:AddInitializer(CreateKeybindingEntryInitializer(index, true))
        end
        FG.ShowMinimap()
    end
end)

local minimap = Settings.RegisterProxySetting(
    category,
    "FOREVERGEARDB_MINIMAP",
    Settings.VarType.Boolean,
    "Show the minimap button",
    DEFAULTS.minimap,
    function()
        return ForeverGearDBSettings.minimap
    end,
    function(on)
        ForeverGearDBSettings.minimap = on
        FG.ShowMinimap()
    end
)
Settings.CreateCheckbox(category, minimap, "Click it to open the list. Right click it for these settings.")

local newsPopup = Settings.RegisterProxySetting(
    category,
    "FOREVERGEARDB_NEWS_POPUP",
    Settings.VarType.Boolean,
    "Open the News page at login",
    DEFAULTS.newsPopup,
    function()
        return ForeverGearDBSettings.newsPopup
    end,
    function(on)
        ForeverGearDBSettings.newsPopup = on
    end
)
Settings.CreateCheckbox(
    category,
    newsPopup,
    "Only after an update that changed items you wear or keep in your bags or bank."
)
Settings.RegisterAddOnCategory(category)

SLASH_FOREVERGEARDB1 = "/fgdb"
SlashCmdList.FOREVERGEARDB = ForeverGearDB_Toggle
