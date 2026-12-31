local _, ns = ...

-- The welcome: a few short pages the first time the addon is installed
-- (db.welcomeDue, set when there is no saved data at all), a few seconds
-- after login, never in a fight or inside a dungeon. What it does, with an
-- example run to watch; the look; what happens by itself; where to find
-- it. Its choices are the Options' own controls (ns.OptionKit), so they
-- apply at once and stay in step. Skip, Done or the cross end it for
-- good; /tlb welcome and Options, About bring it back.

local WIDTH, HEIGHT = 440, 330
local PAD = 18
local WAIT = 4 -- seconds after arriving in the world

local w, ui, title, skins = ns.MakeWindow("ThatLuckyBastardWelcomeFrame", WIDTH, HEIGHT, "DIALOG", true, true)
w:SetPoint("CENTER", 0, 40)

local kit = ns.OptionKit
local pages = {}
local current = 1

local function Page(name)
    local p = CreateFrame("Frame", nil, ui)
    p:Hide()
    p.name = name
    p.heading = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    p.heading:SetPoint("TOPLEFT")
    p.heading:SetText(name)
    p.y = -30
    pages[#pages + 1] = p
    return p
end

-- A paragraph across the page; moves the page's cursor under it.
local function Text(p, text, font)
    local fs = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", 0, p.y)
    fs:SetWidth(WIDTH - 2 * PAD)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    fs:SetText(text)
    p.y = p.y - math.max(fs:GetStringHeight(), 14) - 10
    return fs
end

-- Out of the way of the breakdown window, which shows the example run.
local function StepAside()
    w:ClearAllPoints()
    w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -120)
end

-- Page 1: what it does, and an example to watch.
do
    local p = Page("Welcome")
    Text(p, "That Lucky Bastard keeps track of who got what in your dungeon runs: what the loot is worth, "
        .. "who took the most, and an award for everyone. When you leave, the loot races for first place.")
    kit.ButtonRow(p, { { "Watch a run end", 150, function()
        StepAside()
        ns.ShowDemo(true)
    end, "An example run, made up: its loot falls, then the places and the awards." } })
    p.y = p.y - 4
    Text(p, "Private: only you see it. Nothing goes to chat unless you click Share.", "GameFontHighlightSmall")
end

-- Page 2: the look, shown live on the example run.
do
    local p = Page("Your look")
    Text(p, "Pick a theme and a layout. The window beside this one shows them.", "GameFontHighlightSmall")
    kit.basics.look(p)
    p.preview = true
end

-- Page 3: what happens by itself.
do
    local p = Page("By itself")
    Text(p, "What opens, shows or sounds without you asking.", "GameFontHighlightSmall")
    kit.basics.preset(p)
    p.y = p.y - 4
    kit.basics.after(p)
    kit.basics.during(p)
    kit.basics.runs(p)
    p.y = p.y - 6
    p.prices = Text(p, " ", "GameFontHighlightSmall")
end

-- Page 4: where to find it.
do
    local p = Page("Where it lives")
    Text(p, "|cffffd100Minimap button|r  left-click: the window. Right-click: a menu. Shift-click: the farm tracker.")
    Text(p, "|cffffd100/tlb|r  the window too; /tlb help lists the rest.")
    Text(p, "|cffffd100Keys|r  bind your own under AddOns, in the game's key bindings.")
    Text(p, "|cffffd100Options|r  everything here and more, with a search box. This welcome is under About.")
end

-- The foot: Skip, where you are, Back and Next (Done on the last page).
local foot = CreateFrame("Frame", nil, ui)
foot.buttons = {}
local function FootButton(label, width, onClick)
    local b = ns.MakeButton(label, width, onClick, ui)
    foot.buttons[#foot.buttons + 1] = b
    return b
end
local Draw
local function Close()
    w:Hide()
end
local skip = FootButton("Skip", 70, Close)
local back = FootButton("Back", 70, function()
    current = math.max(1, current - 1)
    Draw()
end)
local nextBtn = FootButton("Next", 90, function()
    if current >= #pages then return Close() end
    current = current + 1
    Draw()
end)
local where = ui:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")

function Draw()
    local flat, top = ns.ApplyWindowTheme(skins, title)
    title:SetText(ns.Title("Welcome"))
    for i, p in ipairs(pages) do
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", PAD, top - 10)
        p:SetPoint("BOTTOMRIGHT", -PAD, 44)
        p:SetShown(i == current)
        p.heading:SetTextColor(flat and 1 or 1, flat and 1 or 0.82, flat and 1 or 0)
    end
    for _, b in ipairs(foot.buttons) do b:SetFlat(flat) end
    skip:ClearAllPoints()
    skip:SetPoint("BOTTOMLEFT", PAD, 12)
    nextBtn:ClearAllPoints()
    nextBtn:SetPoint("BOTTOMRIGHT", -PAD, 12)
    back:ClearAllPoints()
    back:SetPoint("RIGHT", nextBtn, "LEFT", -6, 0)
    back:SetOn(current > 1)
    nextBtn:SetLabel(current >= #pages and "Done" or "Next")
    skip:SetShown(current < #pages)
    where:ClearAllPoints()
    where:SetPoint("BOTTOM", 0, 18)
    where:SetText(("%d / %d"):format(current, #pages))
    local p = pages[current]
    if p.prices then
        local source = ns.PriceSourceName()
        p.prices:SetText(source and ("Prices: " .. source .. ". Loot counts at its auction price.")
            or "No Auctionator or TradeSkillMaster: loot counts at vendor prices. Install Auctionator for auction prices.")
    end
    -- The look is chosen on the example run, in the window beside this one.
    if p.preview and not ThatLuckyBastardFrame:IsShown() then
        StepAside()
        ns.ShowDemo(false)
    end
end

-- The controls are the Options' own: its Sync styles and ticks them all,
-- and redraws every window, this one included.
local syncing = false
ns.OnRerender(function()
    if w:IsShown() and not syncing then Draw() end
end)

-- The theme changed from outside (/tlb theme) with the welcome open: its
-- ticks follow, as the Options' do.
local syncOptions = ns.SyncOptions
function ns.SyncOptions()
    if syncOptions then syncOptions() end
    if not w:IsShown() then return end
    syncing = true
    kit.Sync()
    syncing = false
    Draw()
end

function ns.ShowWelcome()
    current = 1
    ns.DemoRun() -- its items load while the first page is read
    w:ClearAllPoints()
    w:SetPoint("CENTER", 0, 40)
    w:Show()
    w:Raise()
    syncing = true
    kit.Sync()
    syncing = false
    Draw()
end

-- Seen, whichever way it was closed: it does not come by itself again.
w:SetScript("OnHide", function()
    if ns.db then ns.db.welcomeDue = nil end
    if ns.UpdateMinimapButton then ns.UpdateMinimapButton() end
end)

-- A first install: a few seconds after arriving, once nothing is in the way.
local waiter = CreateFrame("Frame")
waiter.welcome = true
waiter:Hide()
local waited = 0
waiter:SetScript("OnUpdate", function(self, dt)
    if not (ns.db and ns.db.welcomeDue) then return self:Hide() end
    waited = waited + dt
    if waited < WAIT then return end
    if (InCombatLockdown and InCombatLockdown()) or IsInInstance() or UnitIsDeadOrGhost("player") then return end
    self:Hide()
    ns.ShowWelcome()
end)
waiter:RegisterEvent("PLAYER_ENTERING_WORLD")
waiter:SetScript("OnEvent", function(self)
    if ns.db and ns.db.welcomeDue then
        waited = 0
        self:Show()
    end
end)
