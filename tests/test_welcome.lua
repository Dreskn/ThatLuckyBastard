-- 0.9.5: the first-install welcome, the news, and what came with them.
-- A first install is greeted by the welcome a few seconds after arriving
-- (never in a fight or a dungeon), once; an update brings the news, a
-- plain list in a window of the theme, the first time the window is
-- opened by hand, with a dot on the minimap button until then. Options open on
-- Basics, with presets, a search box and an About page. An example run
-- comes with the addon. Hints show once each, after the welcome. The
-- minimap button has a menu; keys can be bound; windows can be reset; a
-- report gives the settings as text, with no names.
local ns = NS
local function check(ok, what)
    print((ok and "  ok    " or "  FAIL  ") .. what)
    if not ok then FAILED = (FAILED or 0) + 1 end
end
local function Plain(text)
    return (tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cnIQ%d:", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|r", ""))
end
local function drew(text)
    for _, t in ipairs(TEXTLOG) do
        if Plain(t):find(text, 1, true) then return true end
    end
    return false
end
-- A button of the addon's own, by its label: its face on show is clicked.
local function Press(label)
    for _, w in ipairs(FRAMES) do
        local text = rawget(w, "text")
        if type(text) == "table" and text.__text == label and w.__scripts and w.__scripts.OnClick and w:IsShown() then
            w.__scripts.OnClick(w, "LeftButton")
            return true
        end
    end
    return false
end
-- One of the option controls, by its name ("Theme: Receipt"), on an
-- Options page (`page` a number) or on the welcome (no page).
local function Control(label, onWelcome)
    for _, w in ipairs(FRAMES) do
        if rawget(w, "label") == label and rawget(w, "get") and ((rawget(w, "page") == nil) == (onWelcome and true or false)) then
            return w
        end
    end
end
local notices = {}

print("-- a first install")
Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
local db = ThatLuckyBastardDB
local was = ns.Notice
ns.Notice = function(title, text) notices[#notices + 1] = Plain(title) .. ": " .. Plain(text) end
db.options.ticker = false
check(db.welcomeDue == true and db.seenVersion == ns.VERSION, "no saved data: the welcome is due, and the news count as read")
check(#ns.NewsPending() == 0 and not ThatLuckyBastardMinimapButton.dot:IsShown(), "no news for a newcomer, no dot")
local welcome = ThatLuckyBastardWelcomeFrame
local waiter
for _, w in ipairs(FRAMES) do
    if rawget(w, "welcome") then waiter = w end
end
WORLD.inInstance = true
Fire("PLAYER_ENTERING_WORLD", true, false)
waiter.__scripts.OnUpdate(waiter, 5)
check(not welcome:IsShown(), "arriving inside a dungeon: it waits")
WORLD.inInstance = false
Fire("PLAYER_ENTERING_WORLD", false, false)
RunTimers()
check(not welcome:IsShown(), "outside: not at once")
WORLD.combat = true
waiter.__scripts.OnUpdate(waiter, 5)
check(not welcome:IsShown(), "nor in a fight")
WORLD.combat = nil
waiter.__scripts.OnUpdate(waiter, 0.1)
check(welcome:IsShown(), "a few seconds on, with nothing in the way: the welcome")

print("-- its pages")
local main = ThatLuckyBastardFrame
-- The example run's items, as this client would know them.
for _, id in ipairs({ 2318, 2589, 2447, 7073, 783, 4865, 2770, 7074, 1210, 2319, 4232, 2592, 858 }) do
    ITEMS[id] = { 1, 150, 7, 0 }
end
ITEMS[873] = { 4, 250000, 2, 2 }  -- the epic staff
ITEMS[1482] = { 3, 40000, 2, 2 }  -- the blue sword
for _, id in ipairs({ 7230, 5201, 5191 }) do ITEMS[id] = { 3, 9000, 2, 1 } end -- boss loot, bound
check(Press("Watch a run end"), "page 1 has an example to watch")
RunTimers()
RunTimers()
local demo = ns.DemoRun()
check(main:IsShown() and ns.ViewedRun() == demo and demo.example and #demo.log > 0,
      "the breakdown opens on the example run, its loot in")
check(Press("Next"), "Next")
local receipt = Control("Theme: Receipt", true)
check(receipt ~= nil and receipt:IsShown() ~= nil, "page 2 has the themes")
receipt.__scripts.OnClick(receipt)
check(db.theme == "receipt" and receipt.get(), "a click applies it at once")
local modern = Control("Theme: Modern", true)
modern.__scripts.OnClick(modern)
Press("Next")
local quiet = Control("Preset: Quiet", true)
quiet.__scripts.OnClick(quiet)
check(db.options.popupLeave == false and db.options.bets == false and db.options.ticker == false and quiet.get(),
      "page 3: Quiet switches off what opens or shows by itself")
local standard = Control("Preset: Standard", true)
standard.__scripts.OnClick(standard)
check(db.options.popupLeave == true and db.options.bets == true, "Standard puts it back")
db.options.ticker = false
Press("Next")
TEXTLOG = {}
ns.Rerender()
check(drew("4 / 4"), "four pages")
check(Press("Done") and not welcome:IsShown() and db.welcomeDue == nil, "Done: seen, for good")
Fire("PLAYER_ENTERING_WORLD", false, false)
waiter.__scripts.OnUpdate(waiter, 10)
check(not welcome:IsShown(), "it does not come by itself again")
SlashCmdList.THATLUCKYBASTARD("welcome")
check(welcome:IsShown(), "/tlb welcome brings it back")
welcome:Hide()
main:Hide()

print("-- hints: once each, after the welcome")
notices = {}
WORLD.party = { { "Borin Oak", "WARRIOR", "TANK" } }
ITEMS[700] = { 2, 20000, 4, 2 }
local green = ItemLink(700, "Green Gloves", 2)
local function Run(id)
    WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, id, "Keep " .. id
    Fire("PLAYER_ENTERING_WORLD", false, false)
    Fire("GROUP_ROSTER_UPDATE")
    NOW = NOW + 300
    Loot(("You receive loot: %s."):format(green))
    RunTimers()
    WORLD.inInstance = false
    Fire("PLAYER_ENTERING_WORLD", false, false)
    EndPlays() -- the hint comes once the reveal is over
    main:Hide()
end
db.options.bets, db.options.streak = false, false
Run(7701)
check(#notices == 1 and notices[1]:find("Awards", 1, true), "the first run ended: a hint about awards (" .. tostring(notices[1]) .. ")")
NOW = NOW + 2000
Run(7702)
check(#notices == 2 and notices[2]:find("Right-click an item", 1, true), "the second: about the item menu")
db.options.hints = false
NOW = NOW + 2000
Run(7703)
check(#notices == 2, "hints off: none")
db.options.hints = true
db.hints = nil
NOW = NOW + 2000
Run(7704)
check(#notices == 3 and notices[3]:find("Awards", 1, true), "shown again once reset")
NOW = NOW + 2000
Fire("PLAYER_ENTERING_WORLD", false, false) -- the run is filed
notices = {}
SlashCmdList.THATLUCKYBASTARD("start")
check(#notices == 1 and notices[1]:find("Farm tracker", 1, true), "a first farm: its hint")
SlashCmdList.THATLUCKYBASTARD("stop")
RunTimers()
main:Hide()

print("-- options: Basics, presets, search, About")
ns.ShowOptions("Basics")
check(ThatLuckyBastardOptionsFrame:IsShown() and ns.OPTION_PAGES[1].name == "Basics" and ns.OPTION_PAGES[1]:IsShown(),
      "the options open on Basics")
local show = Control("Preset: Full show")
show.__scripts.OnClick(show)
check(db.options.meterOpen == true and db.options.meterClose == true and show.get() and not Control("Preset: Standard").get(),
      "Full show: the meter opens and closes by itself too")
local race = Control("Race")
race.__scripts.OnClick(race)
check(show.get(), "an option outside the presets leaves the preset as it is")
race.__scripts.OnClick(race)
Control("Preset: Standard").__scripts.OnClick(Control("Preset: Standard"))
local found = ns.FindOptions("vendor")
local names = {}
for i, w in ipairs(found) do names[i] = (w.label or w.tipTitle) end
check(#found >= 2 and table.concat(names, ", "):find("Vendor total", 1, true), "search \"vendor\": " .. table.concat(names, ", "))
local box = ns.OptionSearch
box:SetText("streak")
box.__scripts.OnTextChanged(box, true)
check(not ns.OPTION_PAGES[1]:IsShown(), "typing hides the page for the results")
local row
for _, w in ipairs(FRAMES) do
    local f = rawget(w, "found")
    if f and f.label == "Streak recap" and w:IsShown() then row = w end
end
check(row ~= nil, "\"streak\" finds Streak recap")
row.__scripts.OnClick(row)
local page
for i, p in ipairs(ns.OPTION_PAGES) do
    if p:IsShown() then page = p.name end
end
check(page == "End of run", "a click opens its page: " .. tostring(page))
local last = ns.OPTION_PAGES[#ns.OPTION_PAGES]
check(last.name == "About", "About is the last page")
ThatLuckyBastardOptionsFrame:Hide()

print("-- the report: settings and counts, no names")
local report = ns.ReportText()
check(report:find(ns.VERSION, 1, true) and report:find("Runs: ", 1, true) and report:find("Options changed", 1, true),
      "the version, the runs, the options changed")
check(not report:find("Borin", 1, true) and not report:find(WORLD.me, 1, true), "no player's name in it")
SlashCmdList.THATLUCKYBASTARD("report")
check(ThatLuckyBastardExportFrame:IsShown(), "/tlb report opens it in the copy box")
ThatLuckyBastardExportFrame:Hide()

print("-- windows back in place")
db.window = { point = "CENTER", x = 5000, y = 5000, w = 700, h = 400 }
db.meter = { point = "CENTER", x = 9000, y = 0, locked = true }
SlashCmdList.THATLUCKYBASTARD("reset windows")
check(db.window == nil and db.meter.point == nil and db.meter.locked == true, "saved places gone, the padlock kept")

print("-- keys")
main:Hide()
ThatLuckyBastard_Key("window")
check(main:IsShown(), "the window's key opens it")
ThatLuckyBastard_Key("window")
check(not main:IsShown(), "and closes it")
ThatLuckyBastard_Key("farmgo")
check(ns.ActiveFarm() ~= nil, "the farm key starts a farm")
ThatLuckyBastard_Key("farmgo")
check(ns.ActiveFarm().pausedAt ~= nil, "pauses it")
ThatLuckyBastard_Key("farmgo")
check(ns.ActiveFarm().pausedAt == nil, "and resumes it")
SlashCmdList.THATLUCKYBASTARD("stop")
RunTimers()
main:Hide()
ns.FarmStrip:Hide()

print("-- the minimap button's menu")
local mm, menu = ThatLuckyBastardMinimapButton, ThatLuckyBastardMinimapMenu
mm.__scripts.OnClick(mm, "RightButton")
check(menu:IsShown() and #ns.MINIMAP_MENU == 6, "right-click: a menu of six")
local meter = ThatLuckyBastardMeterFrame
meter:Hide()
for _, r in ipairs(menu.rows) do
    if r.text.__text == "Meter" then r.__scripts.OnClick(r) end
end
check(meter:IsShown() and not menu:IsShown(), "Meter opens the meter and shuts the menu")
meter:Hide()

print("-- an update: the news, once, when the window is opened by hand")
ThatLuckyBastardDB = { history = {}, shared = {} } -- saved data from before there were news
Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
db = ThatLuckyBastardDB
ns.VERSION = "0.9.5"
ns.UpdateMinimapButton()
check(db.welcomeDue == nil and db.seenVersion == "0.9.2", "data without a version seen: no welcome, last seen 0.9.2")
check(#ns.NewsPending() == 1 and ns.NewsPending()[1].version == "0.9.5" and mm.dot:IsShown(), "0.9.5 has news: a dot on the button")
local paper, news = ThatLuckyBastardPaperFrame, ThatLuckyBastardNewsFrame
WORLD.combat = true
mm.__scripts.OnClick(mm, "LeftButton")
check(main:IsShown() and not news:IsShown(), "opened in a fight: the window, the news later")
WORLD.combat = nil
main:Hide()
TEXTLOG = {}
mm.__scripts.OnClick(mm, "LeftButton")
check(main:IsShown() and news:IsShown() and not paper:IsShown() and drew("Version 0.9.5") and drew("Example run"),
      "opened by hand: the list of what changed, in a window of its own")
check(not drew("Gazette") and not drew("Special edition") and not drew("Version 0.9.1"),
      "no newspaper, and only the version not read yet")
check(db.seenVersion == "0.9.5" and not mm.dot:IsShown() and #ns.NewsPending() == 0, "read: no dot, nothing pending")
-- The buttons beside the items: only where there is something to open.
local links = {}
for _, w in ipairs(FRAMES) do
    if rawget(w, "news") and w:IsShown() then links[#links + 1] = w end
end
local with, edition = 0, nil
for _, e in ipairs(ns.NEWS) do
    if e.version == "0.9.5" then edition = e end
end
for _, item in ipairs(edition.items) do
    if item.show then with = with + 1 end
end
check(#links == with and with < #edition.items, "a button beside each item that opens something, none beside the others")
local link = links[1]
check(link.label == "Open" and link.flat:IsShown() == (ns.ThemeName() ~= "classic"), "the first opens the Options, in the theme's own button")
link.flat.__scripts.OnClick(link.flat)
check(ThatLuckyBastardOptionsFrame:IsShown() and news:IsShown(), "which it does, the list staying open")
check(news.__points[1][1] == "TOPLEFT", "stepped out of the way")
ThatLuckyBastardOptionsFrame:Hide()
-- It follows the theme: the game's panel in Classic, flat in Modern.
local before = db.theme
for _, theme in ipairs({ "classic", "modern", "receipt" }) do
    db.theme = theme
    ns.Rerender()
    check(link.flat:IsShown() == (theme ~= "classic") and link.tpl:IsShown() == (theme == "classic"),
          theme .. ": the news in that theme")
end
db.theme = before
ns.Rerender()
Press("Close")
check(not news:IsShown(), "Close closes it")
main:Hide()
mm.__scripts.OnClick(mm, "LeftButton")
check(main:IsShown() and not news:IsShown(), "the next time: just the window")
main:Hide()
TEXTLOG = {}
SlashCmdList.THATLUCKYBASTARD("news")
check(news:IsShown() and news.__points[1][1] == "CENTER" and drew("Version 0.9.5") and drew("Version 1.0.0")
      and drew("Version " .. ns.NEWS[1].version) and not drew("Version 0.9.1"),
      "/tlb news shows it again, back in the middle: the three latest versions")
news:Hide()
-- A player who skipped versions gets the last three, the older ones marked.
db.seenVersion = "0.8.4"
TEXTLOG = {}
check(#ns.NewsPending() == 3, "from 0.8.4: three editions")
ns.ShowNews(false)
check(drew("Version 0.9.5") and drew("Version 0.9.1") and drew("Version 0.9.0") and drew("Farm tracker"),
      "one list, each version under its own heading")
news:Hide()
-- 1.0.0: the price sync, which sends hidden messages by itself, is said.
db.seenVersion = "0.9.5"
ns.VERSION = "1.0.0"
ns.UpdateMinimapButton()
local sync
for _, e in ipairs(ns.NEWS) do
    if e.version == "1.0.0" then sync = e end
end
check(sync ~= nil and #ns.NewsPending() == 1 and ns.NewsPending()[1] == sync and mm.dot:IsShown(),
      "updating from 0.9.5 to 1.0.0: one edition, a dot on the button")
TEXTLOG = {}
ns.ShowNews(false)
check(drew("Version 1.0.0") and drew("Price sync") and not drew("Version 0.9.5"), "it tells of the price sync, and of that version alone")
local said = false
for _, item in ipairs(sync.items) do
    if item.title == "Price sync" and item.text:find("hidden messages, never chat", 1, true)
       and item.text:find("turns it off", 1, true) and item.show then said = true end
end
check(said, "saying that it is hidden messages, and where to turn it off")
TEXTLOG = {}
for _, item in ipairs(sync.items) do
    if item.show then item.show() end
end
local lootPage, endPage
for _, page in ipairs(ns.OPTION_PAGES) do
    if page.name == "Loot" then lootPage = page end
    if page.name == "End of run" then endPage = page end
end
check(ThatLuckyBastardOptionsFrame:IsShown() and lootPage and lootPage:IsShown(), "its button opens the Options on Loot, where the switch is")
ThatLuckyBastardOptionsFrame:Hide()
news:Hide()
-- 1.1.0: Gargul awards, and the Hype race as a beta.
db.seenVersion = "1.0.1"
ns.VERSION = "1.1.0"
ns.UpdateMinimapButton()
local latest = ns.NEWS[1]
check(latest.version == "1.1.0" and #ns.NewsPending() == 1 and ns.NewsPending()[1] == latest and mm.dot:IsShown(),
      "updating from 1.0.1 to 1.1.0: one edition, a dot on the button")
TEXTLOG = {}
ns.ShowNews(false)
check(drew("Version 1.1.0") and drew("Gargul awards") and drew("Hype (beta)") and drew("Meter look")
      and not drew("Version 1.0.0"),
      "it tells of the Gargul awards and of the Hype race, and of that version alone")
local opened = {}
for _, item in ipairs(latest.items) do
    item.show()
    opened[item.title] = (lootPage:IsShown() and "Loot") or (endPage:IsShown() and "End of run") or "?"
end
check(opened["Gargul awards"] == "Loot" and opened["Hype (beta)"] == "End of run",
      "each button opens the page its switch is on")
ThatLuckyBastardOptionsFrame:Hide()
news:Hide()
main:Hide()
db.seenVersion, ns.VERSION = "0.9.5", "0.9.5"
ns.UpdateMinimapButton()
-- The Front page of a run still opens on the run.
ns.ShowDemo(false)
RunTimers()
TEXTLOG = {}
ns.ToggleRunWindow("paper", ns.DemoRun())
check(paper:IsShown() and drew("The Deadmines Gazette") and not news:IsShown(), "the Front page is the run's alone")

print("-- the empty window offers the example")
paper:Hide()
main:Hide()
wipe(ns.exampleRuns)
TEXTLOG = {}
ns.ShowWindow()
check(ns.ViewedRun() == nil and drew("See an example run"), "no run: a line to see an example")

print("-- news read on a later version than the one installed")
ThatLuckyBastardDB = { history = {}, shared = {}, seenVersion = "99.0.0" }
Fire("ADDON_LOADED", "ThatLuckyBastard")
check(ThatLuckyBastardDB.seenVersion == ns.VERSION, "counts as read up to this version, no further")
ns.Notice = was
