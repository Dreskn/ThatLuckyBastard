local _, ns = ...

-- What's new: a plain list of what changed, in a window of the theme in
-- force, the first time the window is opened by hand after an update.
-- Until then a dot sits on the minimap button. Only versions with
-- something to show a player are listed here, newest first; a version of
-- fixes alone has no entry and brings no window. Nothing is ever sent.
--
-- db.seenVersion: the version whose news were last read. A first install
-- starts at the version installed (the welcome greets it instead); data
-- from before 0.9.5 counts as 0.9.2, the release before there was news.
--
-- An item: `title`, `text`, and optionally `show`, a function behind the
-- button beside it, named by `label`. Plain words: what it is, where.

local MAX_EDITIONS = 3 -- versions in one list, for a player who skipped some

ns.NEWS = {
    {
        version = "1.1.0",
        items = {
            { title = "Gargul awards",
              text = "An item awarded with Gargul counts for who got it, not for the master looter who picked "
                  .. "it up. Options, Loot turns it off.",
              label = "Open", show = function() ns.ShowOptions("Loot") end },
            { title = "Hype (beta)",
              text = "A second end-of-run race, overreacting: captions, arrows, a replay, stamps and confetti. "
                  .. "Off until you switch it on under Options, End of run.",
              label = "Open", show = function() ns.ShowOptions("End of run") end },
            { title = "Meter look",
              text = "Bar height, spacing and text size, and how solid the background, the bars and the text "
                  .. "are: a slider each, and a Link box to move the three together. Options, Meter.",
              label = "Open", show = function() ns.ShowOptions("Meter", true) end },
        },
    },
    {
        version = "1.0.0",
        items = {
            { title = "Price sync",
              text = "Your group agrees on one auction price per item, so everyone sees the same totals. "
                  .. "It uses hidden messages, never chat. Options, Loot turns it off.",
              label = "Open", show = function() ns.ShowOptions("Loot") end },
            { title = "No price addon",
              text = "Without TradeSkillMaster or Auctionator, you get your group's prices." },
            { title = "Whose price",
              text = "Hovering an item shows whose price it is." },
            { title = "TradeSkillMaster first",
              text = "With both TradeSkillMaster and Auctionator installed, TradeSkillMaster's prices come first." },
        },
    },
    {
        version = "0.9.5",
        items = {
            { title = "Options: Basics, presets, search",
              text = "Options open on a Basics page with the most used settings and three presets. "
                  .. "A search box finds any option by name.",
              label = "Open", show = function() ns.ShowOptions("Basics") end },
            { title = "Example run",
              text = "An example run comes with the addon, to see the window, the race and the awards "
                  .. "without running a dungeon.",
              label = "Show", show = function() ns.ShowDemo(true) end },
            { title = "Welcome",
              text = "A first install opens a four-page introduction. It can be opened again at any time.",
              label = "Show", show = function() ns.ShowWelcome() end },
            { title = "Minimap menu",
              text = "Right-clicking the minimap button opens a menu: meter, farm tracker, Statistics, Options." },
            { title = "Key bindings",
              text = "The window, the meter and the farm tracker can be bound to keys, under AddOns in the "
                  .. "game's key bindings." },
            { title = "Hints",
              text = "A hint shows the first time a feature comes up, once each. Options, About turns them off.",
              label = "Open", show = function() ns.ShowOptions("About") end },
            { title = "Reset and report",
              text = "/tlb reset windows puts every window back in place. /tlb report gives the version and "
                  .. "settings as text for a bug report, with no names." },
        },
    },
    {
        version = "0.9.1",
        items = {
            { title = "3D models",
              text = "Full-body 3D models of the players react during the race. The setting is in Options, Breakdown.",
              label = "Open", show = function() ns.ShowOptions("Breakdown") end },
        },
    },
    {
        version = "0.9.0",
        items = {
            { title = "Farm tracker",
              text = "Tracks loot and gold per hour while farming. Shift-click the minimap button, then Start.",
              label = "Show", show = function() ns.ShowFarmStrip() end },
            { title = "Notes",
              text = "A run can carry a private note, shown under its name." },
        },
    },
}

-- "0.9.10" as a number that sorts: 9010.
local function Number(version)
    local a, b, c = tostring(version or ""):match("^(%d+)%.(%d+)%.?(%d*)")
    if not a then return 0 end
    return tonumber(a) * 1000000 + tonumber(b) * 1000 + (tonumber(c) or 0)
end
ns.VersionNumber = Number

-- The editions not read yet, newest first: those after the version last
-- seen, up to the one installed.
function ns.NewsPending()
    local db = ns.db
    local out = {}
    if not db or db.welcomeDue then return out end
    local seen, now = Number(db.seenVersion), Number(ns.VERSION)
    for _, edition in ipairs(ns.NEWS) do
        local n = Number(edition.version)
        if n > seen and n <= now and #out < MAX_EDITIONS then out[#out + 1] = edition end
    end
    return out
end

----------------------------------------------------------------------
-- The window: per version a heading, then its items, each a title, a
-- line or two, and a button where there is something to open.
----------------------------------------------------------------------

local WIDTH, HEIGHT = 500, 440
local PAD = 18
local BAR_W = 22  -- the scroll bar's room
local BTN_W = 70
local LIST_W = WIDTH - 2 * PAD - BAR_W
local TEXT_W = LIST_W - BTN_W - 16
local GOLD = { 1, 0.82, 0 }

local w, ui, title, skins = ns.MakeWindow("ThatLuckyBastardNewsFrame", WIDTH, HEIGHT, "HIGH", true)
w:SetPoint("CENTER", 0, 20)

local scroll = CreateFrame("ScrollFrame", nil, ui, "UIPanelScrollFrameTemplate")
local list = CreateFrame("Frame", nil, scroll)
list:SetSize(LIST_W, 1)
scroll:SetScrollChild(list)

local foot = ui:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot:SetText("/tlb news shows this again.")
local close = ns.MakeButton("Close", 80, function() w:Hide() end, ui)

local heads, rows = {}, {}
local shown = {} -- the editions on show

-- Dragged by hand: it stays where it was put. Otherwise a button that
-- opens something moves it out of that thing's way.
local moved = false
w:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    moved = true
end)
local function StepAside()
    if moved then return end
    w:ClearAllPoints()
    w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -120)
end

local function Head(i)
    local h = heads[i]
    if h then return h end
    h = { text = list:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"), line = list:CreateTexture(nil, "ARTWORK") }
    h.line:SetHeight(1)
    heads[i] = h
    return h
end

local function Row(i)
    local r = rows[i]
    if r then return r end
    r = { title = list:CreateFontString(nil, "OVERLAY", "GameFontNormal"),
          text = list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") }
    for _, fs in ipairs({ r.title, r.text }) do
        fs:SetWidth(TEXT_W)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(true)
    end
    r.text:SetSpacing(2)
    r.button = ns.MakeButton("Show", BTN_W, function()
        if not r.show then return end
        StepAside()
        r.show()
    end, list)
    r.button.news = true -- for the tests
    rows[i] = r
    return r
end

local function Draw()
    local flat, top = ns.ApplyWindowTheme(skins, title)
    title:SetText(ns.Title("What's new"))
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", PAD, top - 6)
    scroll:SetPoint("BOTTOMRIGHT", -PAD - BAR_W, 44)
    if scroll.ScrollBar then scroll.ScrollBar:SetAlpha(flat and 0 or 1) end
    close:SetFlat(flat)
    close:ClearAllPoints()
    close:SetPoint("BOTTOMRIGHT", -PAD, 12)
    foot:ClearAllPoints()
    foot:SetPoint("BOTTOMLEFT", PAD, 17)

    local hue = flat and ns.ThemeAccent() or GOLD
    local y, n = 2, 0
    for i, edition in ipairs(shown) do
        local h = Head(i)
        h.text:SetText("Version " .. edition.version)
        h.text:SetTextColor(hue[1], hue[2], hue[3])
        h.text:ClearAllPoints()
        h.text:SetPoint("TOPLEFT", 0, -y)
        h.text:Show()
        y = y + 20
        h.line:SetColorTexture(hue[1], hue[2], hue[3], 0.25)
        h.line:ClearAllPoints()
        h.line:SetPoint("TOPLEFT", 0, -y)
        h.line:SetPoint("TOPRIGHT", 0, -y)
        h.line:Show()
        y = y + 12
        for _, item in ipairs(edition.items) do
            n = n + 1
            local r = Row(n)
            r.title:SetText(item.title)
            r.title:SetTextColor(flat and 1 or GOLD[1], flat and 1 or GOLD[2], flat and 1 or GOLD[3])
            r.title:ClearAllPoints()
            r.title:SetPoint("TOPLEFT", 0, -y)
            r.title:Show()
            local titleH = math.max(r.title:GetStringHeight(), 12)
            r.text:SetText(item.text)
            r.text:SetTextColor(0.78, 0.78, 0.78)
            r.text:ClearAllPoints()
            r.text:SetPoint("TOPLEFT", 0, -(y + titleH + 3))
            r.text:Show()
            local height = titleH + 3 + math.max(r.text:GetStringHeight(), 10)
            r.show = item.show
            r.button:SetShown(item.show ~= nil)
            if item.show then
                r.button:SetLabel(item.label or "Show")
                r.button:SetFlat(flat)
                r.button:ClearAllPoints()
                r.button:SetPoint("TOPRIGHT", 0, -y)
                height = math.max(height, 22)
            end
            y = y + height + 14
        end
        y = y + 6
    end
    for i = #shown + 1, #heads do
        heads[i].text:Hide()
        heads[i].line:Hide()
    end
    for i = n + 1, #rows do
        rows[i].title:Hide()
        rows[i].text:Hide()
        rows[i].button:Hide()
    end
    list:SetHeight(y)
end

ns.OnRerender(function()
    if w:IsShown() then Draw() end
end)

-- Opens the list: the editions not read yet, or with `again` (Options,
-- /tlb news, the minimap menu) the latest ones whatever was read. They
-- count as read from then on.
function ns.ShowNews(again)
    local editions = ns.NewsPending()
    if #editions == 0 then
        if not again then return false end
        for i = 1, math.min(MAX_EDITIONS, #ns.NEWS) do editions[i] = ns.NEWS[i] end
    end
    ns.db.seenVersion = ns.VERSION
    shown = editions
    if not w:IsShown() then
        moved = false
        w:ClearAllPoints()
        w:SetPoint("CENTER", 0, 20)
    end
    w:Show()
    w:Raise()
    scroll:SetVerticalScroll(0)
    Draw()
    if ns.UpdateMinimapButton then ns.UpdateMinimapButton() end
    return true
end

-- The window was opened by hand (the minimap button, /tlb, a key): the
-- moment for news not read yet. Not in a fight, and not over a run that
-- is still going.
function ns.MaybeNews()
    if InCombatLockdown and InCombatLockdown() then return false end
    local s = ns.db and ns.db.active
    if s and ns.InProgress(s) and not s.manual then return false end
    return ns.ShowNews(false)
end

-- The window, opened or closed by hand.
function ns.OpenByHand()
    ns.ToggleWindow()
    if ThatLuckyBastardFrame:IsShown() then ns.MaybeNews() end
end
