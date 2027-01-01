-- The meter: a window of its own with a bar per player, the most loot
-- first, that keeps up with the loot of the run in progress. Bars glide
-- to their new length and rows slide when someone overtakes.
local ns = NS
local function check(ok, what)
    print((ok and "  ok    " or "  FAIL  ") .. what)
    if not ok then FAILED = (FAILED or 0) + 1 end
end

RAID_CLASS_COLORS.WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }
RAID_CLASS_COLORS.MAGE = { r = 0.25, g = 0.78, b = 0.92 }
Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
Fire("PLAYER_ENTERING_WORLD", true, false)
local db = ThatLuckyBastardDB
local o = db.options
o.ticker, o.streak, o.popupLeave = false, false, false
local main, meter = ThatLuckyBastardFrame, ThatLuckyBastardMeterFrame

-- Worth 5g, 4g, 2g and 1g at the vendor (bind on pickup: no auction price).
ITEMS[201] = { 3, 50000, 4, 1 }
ITEMS[202] = { 3, 40000, 4, 1 }
ITEMS[203] = { 3, 20000, 4, 1 }
ITEMS[204] = { 3, 10000, 4, 1 }
local five, four, two, one = ItemLink(201, "Five", 3), ItemLink(202, "Four", 3), ItemLink(203, "Two", 3),
    ItemLink(204, "One", 3)

local function Plain(text) return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Gold(c) return Plain(ns.MoneyPlain(c)) end
local function Enter(id, name)
    WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, id, name
    Fire("PLAYER_ENTERING_WORLD", false, false)
    Fire("GROUP_ROSTER_UPDATE")
    RunTimers()
    return db.active
end
local function Leave()
    WORLD.inInstance = false
    Fire("PLAYER_ENTERING_WORLD", false, false)
    RunTimers()
end
local function Stop()
    if db.active then SlashCmdList.THATLUCKYBASTARD("stop") end
    main:Hide()
    NOW = NOW + 3600
end
local function Picks(who, link)
    Loot(who == "me" and ("You receive loot: %s."):format(link) or ("%s receives loot: %s."):format(who, link))
    RunTimers()
end

-- The meter's rows on show, top to bottom (by where they are going).
local function Rows()
    local list = {}
    for _, w in ipairs(FRAMES) do
        if rawget(w, "meterRow") and w:IsShown() then list[#list + 1] = w end
    end
    table.sort(list, function(a, b) return a.ty < b.ty end)
    return list
end
local function Row(name)
    for _, r in ipairs(Rows()) do
        if r.p.name == name then return r end
    end
end
local function Order()
    local names = {}
    for i, r in ipairs(Rows()) do names[i] = r.p.name:match("^%S+") end
    return table.concat(names, " ")
end
local clock
for _, w in ipairs(FRAMES) do
    if rawget(w, "meterClock") then clock = w end
end
local function Tick(dt) clock.__scripts.OnUpdate(clock, dt) end
local function Settle() for _ = 1, 40 do Tick(0.05) end end
-- The meter's title, as last written: what follows its logo.
local function Title()
    for i = #TEXTLOG, 1, -1 do
        local t = TEXTLOG[i]
        if t:sub(1, 2) == "|T" and not t:find("Bastard|r", 1, true) then return (Plain(t):gsub("^|T.-|t%s*", "")) end
    end
    return ""
end
local function Drew(text)
    for _, t in ipairs(TEXTLOG) do
        if Plain(t):find(text, 1, true) then return true end
    end
    return false
end
local PITCH = 22
local TOP = 22 + 2 -- the slim title bar and the line under it

print("-- opening it")
local escapes = false
for _, name in ipairs(UISpecialFrames) do
    if name == "ThatLuckyBastardMeterFrame" then escapes = true end
end
check(not meter:IsShown() and not escapes, "the meter is shut to begin with, and Escape leaves it alone")
TEXTLOG = {}
SlashCmdList.THATLUCKYBASTARD("meter")
check(meter:IsShown() and #Rows() == 0 and Drew("No run yet.") and Title():find("Meter", 1, true),
      "/tlb meter opens it; with no run at all, it says so")
check(meter:GetWidth() == 270 and meter:GetHeight() == TOP + 4 + 5 * PITCH - 2 + 4,
      ("as tall as five rows to begin with (%dx%d)"):format(meter:GetWidth(), meter:GetHeight()))
SlashCmdList.THATLUCKYBASTARD("meter")
check(not meter:IsShown(), "and a second time shuts it")
local meterBtn
for _, w in ipairs(FRAMES) do
    local tpl = rawget(w, "tpl")
    if type(tpl) == "table" and tpl.__text == "Meter" then meterBtn = tpl end
end
check(meterBtn ~= nil, "the main window has a Meter button")
meterBtn.__scripts.OnClick(meterBtn)
check(meter:IsShown(), "which opens it too")

print("-- a run in progress")
WORLD.party = { { "Borin Oak", "WARRIOR", "TANK" }, { "Sela Marrow", "MAGE", "DAMAGER" },
                { "Kett Longstride", "HUNTER", "DAMAGER" } }
TEXTLOG = {}
local run = Enter(9701, "Meter Keep")
check(#Rows() == 4 and Title() == "Meter Keep  live", "it shows the run as it starts: four rows, and 'live' (" .. Title() .. ")")
local blank = true
for _, r in ipairs(Rows()) do
    if r.tw ~= 0 or r.bar:IsShown() or Plain(r.value.__text) ~= "-" or r.share.__text ~= "" then blank = false end
end
check(blank, "with no loot yet, no bars, no totals and no shares")

print("-- the loot coming in")
check(not main:IsShown(), "the main window is shut")
Picks("Borin Oak", four)
local borin = Row("Borin Oak")
check(Order():match("^Borin") and borin.tw == 1 and Plain(borin.value.__text) == Gold(40000) and borin.share.__text == "100%",
      "Borin picks up 4g: he leads, his bar to be full, his total and share shown at once")
check(borin.w == 0, "his bar has yet to grow")
Tick(0.05)
check(borin.w > 0.3 and borin.w < 0.5 and borin.bar:IsShown(), ("it grows (%.2f of the way)"):format(borin.w))
Settle()
check(borin.w == 1 and borin.bar.__w == 270 - 8, "and settles at the full width of the row")
local before = Row("Mira Vale").y
Picks("me", five)
local me = Row("Mira Vale")
borin = Row("Borin Oak")
check(Order():match("^Mira Borin") and me.ty == 0 and borin.ty == PITCH, "a 5g pickup: I overtake him")
check(me.y == before and borin.y == 0, "but nobody has moved yet")
Tick(0.05)
check(me.y < before and me.y > 0 and borin.y > 0 and borin.y < PITCH, "the two rows slide past each other")
Settle()
check(me.y == 0 and borin.y == PITCH and math.abs(borin.w - 0.8) < 0.001 and me.w == 1,
      "and end in their new places, his bar now four fifths of mine")
check(me.share.__text == "56%" and borin.share.__text == "44%" and me.rank.__text == "1" and borin.rank.__text == "2",
      "shares and ranks follow")
Picks("Sela Marrow", two)
Picks("Kett Longstride", one)
Settle()
check(Order() == "Mira Borin Sela Kett" and math.abs(Row("Kett Longstride").w - 0.2) < 0.001,
      "everyone in their place: " .. Order())

print("-- the run over")
TEXTLOG = {}
Leave()
Tick(1)
local awards = ns.RunAwards(run, ns.Summarize(run))
local all = next(awards) ~= nil
for _, r in ipairs(Rows()) do
    local a = awards[r.p.name]
    if not (a and Plain(r.label.__text):find(a.title, 1, true)) then all = false end
end
check(all and Title() == "Meter Keep", "leaving, the run is over: no more 'live', and each award beside its name")
Row("Mira Vale").__scripts.OnEnter(Row("Mira Vale"))
local tip = Plain(table.concat(TIP, " / "))
check(tip:find("Mira Vale", 1, true) and tip:find("5g 00s   42% of the loot", 1, true) and tip:find(awards["Mira Vale"].title, 1, true)
      and tip:find("Click to open this run.", 1, true), "a row's tooltip: name, total and share, the award and its rule")
Stop()
Row("Borin Oak").__scripts.OnClick(Row("Borin Oak"))
check(main:IsShown() and ns.ViewedRun() == run, "a click on a row opens the run in the main window")
main:Hide()

print("-- the run on show")
WORLD.party = { { "Borin Oak", "WARRIOR", "TANK" } }
local second = Enter(9702, "Second Keep")
Picks("Borin Oak", two)
Leave()
Stop()
Tick(1)
check(Order() == "Borin Mira" and Title() == "Second Keep", "with no run going, it shows the latest: " .. Order())
Settle()
check(Row("Borin Oak").w == 1, "(where Borin's bar is full)")
ns.ShowRun(run)
check(Order() == "Mira Borin Sela Kett" and Row("Borin Oak").w == 0 and Row("Mira Vale").w == 0,
      "the main window shows another: so does the meter, every bar from nothing")
Settle()
check(Row("Mira Vale").w == 1, "growing again")
main:Hide()
Tick(1)
check(Order() == "Borin Mira", "the main window shut, back to the latest")

print("-- the themes")
ns.ShowRun(run)
main:Hide()
Settle()
local function Look(name)
    local r = Row(name)
    return r.bar.__texture, r.bar.__color, r.bar.__tint, r.bg.__color
end
local tex, color = Look("Borin Oak")
check(tex == nil and color[1] == 0.78 and color[4] == 0.6, "Modern: a flat bar in the class colour")
ns.SetTheme("classic")
local tint
tex, color, tint = Look("Borin Oak")
check(tex == "Interface\\TargetingFrame\\UI-StatusBar" and tint[1] == 0.78 and tint[2] == 0.61,
      "Classic: the game's own bar, in the class colour")
check(meter:GetHeight() == 30 + 4 + 5 * PITCH - 2 + 4, "the window keeps its five rows, under Classic's taller title bar")
ns.SetTheme("receipt")
local bg
tex, color, tint, bg = Look("Borin Oak")
check(bg[1] == ns.PAPER[1] and color[1] == ns.INK[1] and color[4] == 0.16 and Plain(Row("Borin Oak").label.__text):find("BORIN OAK", 1, true),
      "Receipt: a strip of paper, the bar in light ink, the name in capitals")
ns.SetTheme("modern")

print("-- more players than fit")
WORLD.party = {}
for i = 1, 8 do WORLD.party[i] = { "Raider " .. i, "MAGE", "DAMAGER" } end
local raid = Enter(9703, "Crowd Keep")
for i = 1, 8 do Picks("Raider " .. i, one) end
Picks("me", five)
local scroll = Row("Mira Vale").__parent.__parent
check(#Rows() == 9 and scroll.__scroll == 0, "nine players: nine rows, five of them in sight")
scroll.__scripts.OnMouseWheel(scroll, -1)
check(scroll.__scroll == PITCH, "the mouse wheel scrolls down a row")
for _ = 1, 10 do scroll.__scripts.OnMouseWheel(scroll, -1) end
check(scroll.__scroll == 4 * PITCH, "down to the last, and no further")
for _ = 1, 10 do scroll.__scripts.OnMouseWheel(scroll, 1) end
check(scroll.__scroll == 0, "and back up to the first")
scroll.__scripts.OnMouseWheel(scroll, -2)
meter:SetHeight(TOP + 4 + 9 * PITCH - 2 + 4)
ns.Rerender()
check(scroll.__scroll == 0, "made taller for nine, there is nothing to scroll")
meter:SetHeight(TOP + 4 + 5 * PITCH - 2 + 4)
Leave()
Stop()

print("-- what a row shows")
-- An option of the panel, by its label; the `nth` with that label (the
-- meter's Award and Share are the second: the breakdown's come first).
local function control(label, nth)
    local seen = 0
    for _, w in ipairs(FRAMES) do
        local t = rawget(w, "text")
        if rawget(w, "get") and type(t) == "table" and t.__text == label then
            seen = seen + 1
            if seen == (nth or 1) then return w end
        end
    end
    error("no option labelled " .. label)
end
local function click(label, nth)
    local b = control(label, nth)
    b.__scripts.OnClick(b)
end
local function ticked(label, nth) return control(label, nth).get() and true or false end
local function greyed(label, nth) return not control(label, nth):IsEnabled() end
ns.ToggleOptions()
check(ticked("Rank") and ticked("Share", 2) and ticked("Award", 2) and not ticked("Open on entering")
      and not ticked("Close on leaving"),
      "Options > Meter: Rank, Share and Award ticked; opening and shutting left to you")
ns.ShowRun(run)
main:Hide()
Settle()
local function Mine() return Row("Mira Vale") end
check(Mine().rank:IsShown() and Mine().share:IsShown() and Mine().label.__points[1][2] == 22
      and Plain(Mine().label.__text):find(awards["Mira Vale"].title, 1, true), "a row shows all three to begin with")
click("Rank")
check(o.meterRank == false and not Mine().rank:IsShown() and Mine().label.__points[1][2] == 6,
      "without the rank, the name moves up to the edge")
click("Share", 2)
check(o.meterShare == false and not Mine().share:IsShown() and Mine().value.__points[1][2] == -4,
      "without the share, the total moves up to the other")
click("Award", 2)
check(o.meterAward == false and not Plain(Mine().label.__text):find(awards["Mira Vale"].title, 1, true)
      and Plain(Mine().label.__text):find("Mira Vale", 1, true), "without the award, the name stands alone")
click("Rank")
click("Share", 2)
click("Award", 2)
check(Mine().rank:IsShown() and Mine().share:IsShown() and Mine().label.__points[1][2] == 22
      and Mine().value.__points[1][2] == Mine().share and Plain(Mine().label.__text):find(awards["Mira Vale"].title, 1, true),
      "ticked again, all three are back")
click("Awards")
check(greyed("Award", 2) and not greyed("Rank"), "with no awards handed out, Award is greyed out")
click("Awards")

print("-- opening and shutting by itself")
meter:Hide()
WORLD.party = { { "Borin Oak", "WARRIOR", "TANK" } }
Enter(9704, "Plain Keep")
check(not meter:IsShown(), "unticked, a run starting leaves the meter shut")
Picks("me", two)
Stop()
click("Open on entering")
local auto = Enter(9705, "Auto Keep")
check(o.meterOpen and meter:IsShown(), "with Open on entering ticked, it opens as a run starts")
Picks("me", two)
Leave()
check(meter:IsShown(), "and stays open as you leave")
click("Close on leaving")
NOW = NOW + 30
Enter(9705, "Auto Keep")
Leave()
check(o.meterClose and not meter:IsShown(), "with Close on leaving ticked, it shuts as you leave")
NOW = NOW + 30
Enter(9705, "Auto Keep")
check(db.active == auto and meter:IsShown(), "going back in, the run goes on, and the meter opens again")
meter:Hide()
Fire("PLAYER_ENTERING_WORLD", false, false) -- a loading screen inside the dungeon, or a /reload
RunTimers()
check(db.active == auto and not meter:IsShown(), "shut by hand inside, it stays shut through a loading screen")
meter:Show()
click("Open on entering")
meter:Hide()
Leave()
NOW = NOW + 30
Enter(9705, "Auto Keep")
check(db.active == auto and not meter:IsShown(), "with only Close on leaving ticked, it does not open by itself")
meter:Show()
Leave()
check(not meter:IsShown(), "but shuts as you leave all the same")
click("Close on leaving")
Stop()
ns.ToggleOptions()
meter:Show()

print("-- the title bar")
local mtitle = rawget(meter, "meterTitle")
local function Crosses(win)
    local list = {}
    for _, w in ipairs(FRAMES) do
        local p = rawget(w, "__parent")
        if w.__kind == "Button" and p and rawget(p, "__parent") == win and rawget(w, "__w") then
            list[#list + 1] = w.__w .. "x" .. w.__h
        end
    end
    table.sort(list)
    return table.concat(list, " ")
end
ns.Rerender()
local tp = mtitle.__points[1]
check(mtitle.__font == "GameFontHighlight" and tp[1] == "LEFT" and tp[3] == "TOPLEFT" and tp[4] == 8 and tp[5] == -11
      and mtitle.__justify == "LEFT"
      and scroll.__points[1][2] == 4 and scroll.__points[1][3] == -TOP - 4,
      "Modern: a slim title bar, 22 high, a smaller title in the middle of it, the rows close under it")
check(Crosses(meter) == "12x12 14x14 14x14 18x18 20x16" and Crosses(main):find("24x24", 1, true) and Crosses(main):find("24x22", 1, true)
      and not Crosses(main):find("18x18", 1, true),
      "a smaller cross than the other windows' (" .. Crosses(meter) .. ")")
local plain, _, plainTitle, plainSkins = ns.MakeWindow("ThatLuckyBastardPlainTest", 300, 200, "HIGH", false)
local _, plainTop = ns.ApplyWindowTheme(plainSkins, plainTitle)
check(plainTop == -46 and plainTitle.__font == "GameFontHighlightLarge" and plainTitle.__points[1][1] == "TOPLEFT"
      and Crosses(plain) == "24x22 24x24", "the other windows keep their full bar")
ns.SetTheme("receipt")
tp = mtitle.__points[1]
check(mtitle.__font == "ThatLuckyBastardReceiptTitleSmall" and tp[1] == "LEFT" and tp[5] == -11 and scroll.__points[1][3] == -TOP - 4,
      "Receipt: the same slim bar, the title in the till's type, smaller")
ns.SetTheme("classic")
check(mtitle.__font == "GameFontNormal" and mtitle.__points[1][1] == "TOP" and scroll.__points[1][3] == -34
      and mtitle.__justify == "CENTER",
      "Classic: the game's own title bar, as it was")
ns.SetTheme("modern")

print("-- the dungeon's short name")
WORLD.party = { { "Borin Oak", "WARRIOR", "TANK" } }
local curly = string.char(226, 128, 153)
for _, n in ipairs({
    { 349, "Maraudon", "Mara" },
    { 36, "Die Todesminen", "DM" },                      -- by its ID, in another language
    { 9711, "The Stockade", "Stocks" },                  -- by its name, "The" aside
    { 9712, "Krol" .. curly .. "dok Stronghold", "KDS" }, -- a curly apostrophe
    { 9713, "Krol'Dok Stronghold", "KDS" },              -- a straight one, and another case
    { 9714, "Excavation Site: Wetlands", "ESW" },
    { 9715, "Shaper's Terrace", "Terrace" },
    { 429, "Dire Maul", "Dire Maul" },                   -- DM is the Deadmines
    { 9716, "Meter Keep", "Meter Keep" },                -- not one of them
}) do
    TEXTLOG = {}
    Enter(n[1], n[2])
    check(Title() == n[3] .. "  live", ("%s: %s (%s)"):format(n[2], n[3], Title()))
end
Leave()
Stop()

print("-- whole rows")
local grip, lock
for _, w in ipairs(FRAMES) do
    if rawget(w, "meterGrip") then grip = w end
    if rawget(w, "meterLock") then lock = w end
end
local function Tall(n) return TOP + 4 + n * PITCH - 2 + 4 end
local sp = scroll.__points[2]
check(sp[1] == "BOTTOMRIGHT" and sp[2] == -4 and sp[3] == 4, "the rows end 4 above the bottom, as far as from the sides")
grip.__scripts.OnMouseDown(grip)
meter:SetHeight(Tall(5) + 9)
ns.Rerender()
check(meter:GetHeight() == Tall(5) + 9, "while the grip is held, the height follows the mouse")
grip.__scripts.OnMouseUp(grip)
check(meter:GetHeight() == Tall(5) and db.meter.h == Tall(5), "let go, it comes to whole rows, and that is what is kept")
grip.__scripts.OnMouseDown(grip)
meter:SetHeight(Tall(5) + 14)
grip.__scripts.OnMouseUp(grip)
check(meter:GetHeight() == Tall(6), "to the nearest: up as well as down")
meter:SetHeight(Tall(5))
ns.Rerender()

print("-- the padlock")
local function Is(c, r, g, b)
    return c ~= nil and math.abs(c[1] - r) < 0.002 and math.abs(c[2] - g) < 0.002 and math.abs(c[3] - b) < 0.002
end
check(not lock:IsShown() and not grip:IsShown(), "the padlock and the grip are out of sight")
meter.__over = true
Tick(0.01)
check(lock:IsShown() and grip:IsShown() and lock.icon.__coords[1] == 0.5, "the mouse over the meter shows them, the padlock open")
check(Is(lock.icon.__tint, 1, 1, 1), "white in Modern")
lock.__scripts.OnClick(lock)
check(db.meter.locked == true and lock:IsShown() and not grip:IsShown() and lock.icon.__coords[1] == 0,
      "a click locks it: the grip goes, the padlock shuts")
check(TIP[1] == "Unlock", "its tooltip offers to unlock it")
local moved = 0
rawset(meter, "StartMoving", function() moved = moved + 1 end)
meter.__scripts.OnDragStart(meter)
check(moved == 0, "locked, dragging it does not move it")
ns.SetTheme("receipt")
check(Is(lock.icon.__tint, 0.165, 0.153, 0.141), "in ink on the Receipt's paper")
ns.SetTheme("modern")
meter.__over = false
Tick(0.01)
check(not lock:IsShown() and not grip:IsShown(), "the mouse gone, the padlock goes too")
meter.__over = true
Tick(0.01)
check(lock:IsShown() and not grip:IsShown(), "back over a locked meter: the padlock alone")
lock.__scripts.OnClick(lock)
meter.__scripts.OnDragStart(meter)
check(db.meter.locked == nil and grip:IsShown() and moved == 1 and TIP[1] == "Lock", "a second click unlocks it")
lock.__scripts.OnClick(lock)
meter.__over = false
Tick(0.01)

print("-- kept from one session to the next")
meter:ClearAllPoints()
meter:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -200)
meter:SetSize(300, Tall(8))
meter.__scripts.OnDragStop(meter)
check(db.meter.w == 300 and db.meter.h == Tall(8) and db.meter.point ~= nil, "moved or sized, it notes where and how big")
local saved = Reload()
db = saved
check(SAVED.meter.shown == true and saved.meter.w == 300, "logging out while it is open, it notes that too")
meter:Hide()
meter:SetSize(10, 10)
Fire("PLAYER_LOGIN")
check(meter:IsShown() and meter:GetWidth() == 300 and meter:GetHeight() == Tall(8), "at login it is open again, as big as it was")
rawset(meter, "StartMoving", function() moved = moved + 1 end)
meter.__scripts.OnDragStart(meter)
check(saved.meter.locked == true and moved == 1, "and still locked")
saved.meter.h = Tall(8) + 8 -- sized by an older version, with more room under the rows
meter:Hide()
Fire("PLAYER_LOGIN")
check(meter:GetHeight() == Tall(8), "a height from before comes to whole rows")
meter:Hide()
Fire("PLAYER_LOGOUT")
check(SAVED.meter.shown == nil, "shut at logout, it stays shut")

print("-- the cog: the options, on the meter's page")
local cog
for _, w in ipairs(FRAMES) do
    if rawget(w, "meterCog") then cog = w end
end
meter:Show()
main:Hide()
ThatLuckyBastardOptionsFrame:Hide()
check(cog ~= nil and not cog:IsShown(), "a cog beside the padlock, out of sight like it")
meter.__over = true
Tick(0.01)
check(cog:IsShown() and cog.__points[1][1] == "RIGHT" and cog.__points[1][2] == lock, "the mouse over the meter shows it, left of the padlock")
TIP = {}
cog.__scripts.OnEnter(cog)
check(TIP[1] == "Options" and TIP[2] == "The meter's page.", "its tooltip says where it leads")
cog.__scripts.OnLeave(cog)
cog.__scripts.OnClick(cog)
local page
for _, p in ipairs(ns.OPTION_PAGES) do
    if p.name == "Meter" then page = p end
end
check(ThatLuckyBastardOptionsFrame:IsShown() and page and page:IsShown(), "a click opens the options on the Meter page")
check(not main:IsShown(), "without the main window: the meter is what the page is about")
ns.SetTheme("receipt")
check(Is(cog.icon.__tint, 0.165, 0.153, 0.141), "in ink on the Receipt's paper, like the padlock")
ns.SetTheme("modern")

print("-- its look: a slider each")
local sliders = {}
for _, w in ipairs(FRAMES) do
    if w.__kind == "Slider" and rawget(w, "tipTitle") then sliders[w.tipTitle] = w end
end
-- A slider dragged to a value: its script hears of it.
local function Slide(name, value)
    local w = sliders[name]
    w.__value = value
    w.__scripts.OnValueChanged(w, value)
end
local function Skins()
    local list = {}
    for _, w in ipairs(FRAMES) do
        if rawget(w, "__parent") == meter and w.__kind == "Frame" and rawget(w, "__alpha") ~= nil then
            list[#list + 1] = w.__alpha
        end
    end
    return list
end
local function Near(a, b) return a ~= nil and math.abs(a - b) < 0.0001 end
local x = db.options
local count = 0
for _ in pairs(sliders) do count = count + 1 end
check(count == 6 and sliders["Bar height"] and sliders["Spacing"] and sliders["Text size"]
      and sliders["Opacity: Background"] and sliders["Opacity: Bars"] and sliders["Opacity: Text"],
      "six sliders on the Meter page: bar height, spacing, text size, and three opacities")
check(x.meterHeight == 20 and x.meterGap == 2 and x.meterFont == 1 and x.meterBack == 1 and x.meterBars == 1
      and x.meterText == 1 and x.meterLink == false, "to begin with: the look it always had, solid, not linked")
local s = Enter(7801, "Clear Keep")
Picks("me", five)
Picks("Bob", four)
ns.Rerender()
local any = Rows()[1]
check(any ~= nil and any.bar.__color[4] == 0.6 and (any.label.__alpha or 1) == 1 and (meter.meterTitle.__alpha or 1) == 1
      and any.label.__size == 10, "a row as it always was: its bar, its text whole and at the theme's size")

print("-- how solid: the background")
TEXTLOG = {}
Slide("Opacity: Background", 0.42)
check(x.meterBack == 0.4 and Drew("40%"), "the slider moves in steps of 5%, its figure beside it: " .. tostring(x.meterBack))
local alphas = Skins()
local all = #alphas >= 3
for _, a in ipairs(alphas) do
    if a ~= 0.4 then all = false end
end
check(all, ("the meter's skins fade with it, in every theme (%d)"):format(#alphas))
check(Near(any.bg.__color[4], 0.04 * 0.4), "and the rows' own ground")
check(any.bar.__color[4] == 0.6 and any.label.__alpha == 1 and meter.meterTitle.__alpha == 1 and x.meterBars == 1
      and x.meterText == 1, "the bars and the text stay as they are")

print("-- the bars")
Slide("Opacity: Bars", 0.5)
check(x.meterBars == 0.5 and Near(any.bar.__color[4], 0.6 * 0.5), "the bars fade by their own slider")
check(x.meterBack == 0.4 and x.meterText == 1 and any.label.__alpha == 1 and Near(any.bg.__color[4], 0.04 * 0.4),
      "the background and the text where they were")
ns.SetTheme("classic")
check(Near(any.bar.__tint[4], 0.9 * 0.5), "Classic's bars too")
ns.SetTheme("receipt")
check(Near(any.bar.__color[4], 0.16 * 0.5) and Near(any.bg.__color[4], 0.4), "and the Receipt's, printed lighter")
ns.SetTheme("modern")

print("-- the text")
Slide("Opacity: Text", 0.25)
check(x.meterText == 0.25 and any.label.__alpha == 0.25 and any.value.__alpha == 0.25 and any.rank.__alpha == 0.25
      and any.share.__alpha == 0.25, "names, figures, ranks and shares fade by theirs")
check(meter.meterTitle.__alpha == 0.25 and meter.meterEmpty.__alpha == 0.25, "and the meter's title, and \"No run yet.\"")
check(x.meterBars == 0.5 and x.meterBack == 0.4 and Near(any.bar.__color[4], 0.3), "the bars and the background where they were")

print("-- linked, the three move as one")
local link
for _, w in ipairs(FRAMES) do
    if rawget(w, "label") == "Link" then link = w end
end
check(link ~= nil and link.tip == "The three move as one." and link.bracket[1].__color[4] == 0.15 and #link.bracket == 3,
      "a Link box at the bracket that joins the three, dim while they are apart")
link.__scripts.OnClick(link)
check(x.meterLink == true and x.meterBack == 0.4 and x.meterBars == 0.5 and x.meterText == 0.25,
      "ticked: linked, and nothing has moved yet")
check(link.bracket[1].__color[4] == 1 and link.bracket[2].__color[4] == 1 and link.bracket[3].__color[4] == 1,
      "the bracket lights up")
-- Linked and apart, as saved: the options put each slider at its own
-- value (as they do when first opened), which is not a hand on a slider.
x.meterBack, x.meterBars, x.meterText = 0.2, 0.7, 0.9
ns.OptionKit.Sync()
check(x.meterBack == 0.2 and x.meterBars == 0.7 and x.meterText == 0.9,
      "the options drawn again move nothing either: only a hand on a slider does")
check(sliders["Opacity: Background"].__value == 0.2 and sliders["Opacity: Bars"].__value == 0.7
      and sliders["Opacity: Text"].__value == 0.9, "each slider at its own value")
TEXTLOG = {}
Slide("Opacity: Text", 0.6)
check(x.meterBack == 0.6 and x.meterBars == 0.6 and x.meterText == 0.6, "one slider moved: all three have its value")
check(sliders["Opacity: Background"].__value == 0.6 and sliders["Opacity: Bars"].__value == 0.6 and Drew("60%"),
      "the other two sliders go with it, and their figures")
check(Skins()[1] == 0.6 and Near(any.bar.__color[4], 0.36) and any.label.__alpha == 0.6, "and so does the meter")
Slide("Bar height", 24)
check(x.meterHeight == 24 and x.meterBack == 0.6 and x.meterFont == 1 and x.meterGap == 2,
      "the link is the opacities': another slider moves alone")
Slide("Bar height", 20)
link.__scripts.OnClick(link)
Slide("Opacity: Bars", 1)
check(x.meterLink == false and x.meterBars == 1 and x.meterBack == 0.6 and x.meterText == 0.6
      and link.bracket[1].__color[4] == 0.15, "unticked: each on its own again")
Slide("Opacity: Background", 0)
Slide("Opacity: Text", 0)
check(x.meterBack == 0 and Skins()[1] == 0 and any.label.__alpha == 0, "down to nothing")
Slide("Opacity: Background", 1)
Slide("Opacity: Text", 1)

print("-- bar height and spacing")
meter:SetHeight(Tall(5))
ns.Rerender()
Settle()
local grown = db.meter.h
Slide("Bar height", 30)
check(x.meterHeight == 30 and any.__h == 30, "a row is as tall as the slider says")
check(meter:GetHeight() == TOP + 4 + 5 * 32 - 2 + 4, "the window keeps its five rows: " .. meter:GetHeight())
check(db.meter.h == meter:GetHeight() and db.meter.h ~= grown, "and that is the size kept for the next login")
Settle()
local list = Rows()
check(#list >= 2 and list[2].ty == 32 and list[2].y == 32 and list[2].__h == 30,
      "the second row a row and its space lower")
Slide("Spacing", 0)
check(x.meterGap == 0 and meter:GetHeight() == TOP + 4 + 5 * 30 + 4, "no space between rows: five rows still")
Settle()
check(Rows()[2].ty == 30, "the rows close up")
Slide("Bar height", 11.6)
check(x.meterHeight == 12, "in whole numbers: " .. tostring(x.meterHeight))
meter:Hide()
Slide("Bar height", 20)
Slide("Spacing", 2)
check(meter:GetHeight() == Tall(5) and db.meter.h == Tall(5), "shut, it follows all the same: five rows as they were")
Fire("PLAYER_LOGIN")
check(meter:GetHeight() == Tall(5), "and at the next login")
x.meterHeight = 30
db.meter.h = TOP + 4 + 3 * 32 - 2 + 4
Fire("PLAYER_LOGIN")
meter:Show()
check(meter:GetHeight() == TOP + 4 + 3 * 32 - 2 + 4, "a size kept for taller rows is three of them at login, not four short ones")
Slide("Bar height", 20)
meter:SetHeight(Tall(5))
ns.Rerender()

print("-- text size")
any = Rows()[1]
Slide("Text size", 1.52)
check(x.meterFont == 1.5 and any.label.__size == 15 and any.value.__size == 15 and any.rank.__size == 15
      and any.share.__size == 15, "the rows' text half as big again, in steps of 10%: " .. tostring(any.label.__size))
check(any.rank.__w == 21 and any.share.__w == 45 and any.label.__points[1][2] == 29,
      "the rank and the share have the room their figures take")
-- Every draw gives the size anew: it is the font's own size times the
-- option, not the text's size times the option once more.
ns.Rerender()
ns.Rerender()
Slide("Spacing", 6)
Slide("Spacing", 2)
Slide("Bar height", 28)
Slide("Bar height", 20)
Settle()
check(any.label.__size == 15 and any.rank.__size == 15, "drawn again, and with other sliders moved, it is the same size: "
      .. tostring(any.label.__size))
ns.SetTheme("receipt")
check(any.label.__size == 18, "the Receipt's own font is 12 high: half as big again is 18")
Slide("Text size", 1.3)
check(any.label.__size == 16, "a whole number of points: 15.6 is 16")
Slide("Text size", 1.5)
ns.SetTheme("modern")
check(any.label.__size == 15, "and back in Modern")
Slide("Text size", 1)
check(x.meterFont == 1 and any.label.__size == 10 and any.value.__size == 10 and any.rank.__w == 14
      and any.label.__points[1][2] == 22, "back at 100%: the theme's own size again: " .. tostring(any.label.__size))

print("-- found by the search, put back by Defaults")
local found = ns.FindOptions("opacity")
check(#found == 3 and found[1].tipTitle == "Opacity: Background", "\"opacity\" finds the three")
check(#ns.FindOptions("transparency") == 3, "and so does \"transparency\"")
found = ns.FindOptions("bar height")
check(#found == 1 and ns.OPTION_PAGES[found[1].page].name == "Meter", "\"bar height\" finds its slider, on the Meter page")
Slide("Opacity: Bars", 0.3)
Slide("Text size", 1.2)
Slide("Spacing", 5)
link.__scripts.OnClick(link)
Slide("Bar height", 26)
StaticPopupDialogs.THATLUCKYBASTARD_DEFAULTS.OnAlt()
check(x.meterHeight == 20 and x.meterGap == 2 and x.meterFont == 1 and x.meterBack == 1 and x.meterBars == 1
      and x.meterText == 1 and x.meterLink == false, "Defaults on the Meter page: the look it always had")
check(sliders["Bar height"].__value == 20 and sliders["Opacity: Bars"].__value == 1, "the sliders back where they were")
ThatLuckyBastardOptionsFrame:Hide()
Stop()
meter.__over = false
Tick(0.01)
meter:Hide()

print(FAILED and (FAILED .. " check(s) FAILED") or "all checks passed (meter)")
