-- 0.9.2: the fixes in recording, awards and the main window, each with
-- the case that showed it: a late joiner leaves with the run, Yes to "new
-- run?" takes what came since, Need value without ignored copies, roll
-- awards with hidden categories counted, boss loot to the latest boss,
-- the pickup log of a long raid, the meter opening and closing as runs
-- go, "New run" on a loading screen inside, regulars' runs kept, shared
-- places, Busy Hands, loot notices, splits on the timeline and in the
-- boss awards, AFK, Jackpot, gifts and Ninja, notes, /tlb stop, a reveal
-- through a reload, the meter after leaving, the Front page, bets.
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

Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
Fire("PLAYER_ENTERING_WORLD", true, false)
local db = ThatLuckyBastardDB
db.options.ticker = false
db.options.popupLeave = false
local me = WORLD.me
local main = ThatLuckyBastardFrame

ITEMS[400] = { 2, 20000, 4, 2 }  -- green BoE, 2g
ITEMS[401] = { 3, 90000, 4, 2 }  -- blue BoE, 9g
ITEMS[402] = { 1, 4000, 7, 0 }   -- cloth, 40s
ITEMS[403] = { 4, 500000, 4, 2 } -- epic BoE, 50g
ITEMS[404] = { 0, 100, 15, 0 }   -- junk, 1s
local green, blue = ItemLink(400, "Green Gloves", 2), ItemLink(401, "Blue Blade", 3)
local cloth, epic, junk = ItemLink(402, "Silk Cloth", 1), ItemLink(403, "Epic Edge", 4), ItemLink(404, "Broken Fang", 0)
local A, B, C = "Borin Oak", "Sela Marrow", "Kett Longstride"
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }

local nextID = 7000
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
local function NewDungeon()
    nextID = nextID + 1
    return Enter(nextID, "Keep " .. nextID)
end
local function Get(who, link, n)
    if who == me then
        Loot(n and ("You receive loot: %sx%d."):format(link, n) or ("You receive loot: %s."):format(link))
    else
        Loot(n and ("%s receives loot: %sx%d."):format(who, link, n) or ("%s receives loot: %s."):format(who, link))
    end
    RunTimers()
end
local function Roll(id, text, ...) Loot(("|HlootHistory:%d|h[Loot]|h: " .. text):format(id, ...)) end
local function P(sum, name)
    for _, p in ipairs(sum.players) do
        if p.name == name then return p end
    end
end

print("-- a late joiner is out of the run as it is left")
local s = NewDungeon()
NOW = NOW + 60
Get(me, green)
Get(A, blue)
NOW = NOW + 900
WORLD.party[3] = { C, "HUNTER", "DAMAGER" }
Fire("GROUP_ROSTER_UPDATE")
check(s.players[C] ~= nil, "joined near the end: in the run while it goes")
NOW = NOW + 60
Leave()
check(s.leftAt and s.players[C] == nil, "left: out of it at once, not 20 minutes later")
WORLD.party[3] = nil
Fire("GROUP_ROSTER_UPDATE")

print("-- Yes to \"new run?\": what came since the arrival goes to the new run")
NOW = NOW + 120
Enter(nextID, "Keep " .. nextID) -- back in: the question
local old = db.active
local arrived = NOW
check(old == s and POPUPS[#POPUPS].which == "THATLUCKYBASTARD_NEW_RUN", "back in, the question")
NOW = NOW + 20
Get(A, green)
Coins("You loot 2 Gold")
Fire("ENCOUNTER_END", 9, "Quick Boss", 1, 5, 1)
RunTimers()
NOW = NOW + 10
StaticPopupDialogs.THATLUCKYBASTARD_NEW_RUN.OnAccept()
RunTimers()
local new = db.active
local function Count(run, who, link)
    local n = 0
    for _, e in pairs(run.players[who] and run.players[who].items or {}) do
        if e.link == link then n = n + e.count end
    end
    return n
end
check(new ~= old and new.startedAt == arrived and Count(new, A, green) == 1 and Count(old, A, green) == 0,
      "the pickup after the arrival is the new run's")
check((new.players[me].money or 0) == 20000 and (old.players[me].money or 0) == 0, "and so are the coins")
check(new.kills == 1 and #new.bosses == 1 and (old.kills or 0) == 0, "and the boss")
check(Count(old, A, blue) == 1 and Count(old, me, green) == 1, "the old run keeps what came before")
Leave()

print("-- Need value: ignored copies are worth nothing, won or not")
local n1 = NewDungeon()
for i = 1, 2 do
    Roll(40 + i, "%s has selected Need for: %s", A, green)
    Roll(40 + i, "%s won: %s", A, green)
    Get(A, green)
end
local e
for _, x in pairs(n1.players[A].items) do e = x end
ns.SetIgnored(e, 1)
local sum = ns.Summarize(n1)
check(e.need == 2 and P(sum, A).needValue == 20000, "two won on Need, one ignored: 2g of Need, not 4g")

print("-- roll awards count hidden categories when hidden ones count")
db.options.cats.uncommon, db.options.countHidden = false, true
sum = ns.Summarize(n1)
check(P(sum, A).needValue == 20000 and P(sum, A).bestValue == 20000, "hidden, but counted: still Need value and the best item")
db.options.cats.uncommon, db.options.countHidden = true, false
Leave()

print("-- boss loot goes to the latest boss")
local b = NewDungeon()
NOW = NOW + 100
Fire("ENCOUNTER_END", 11, "First Boss", 1, 5, 1)
NOW = NOW + 50
Fire("ENCOUNTER_END", 12, "Second Boss", 1, 5, 1)
NOW = NOW + 10
Get(B, epic)
local pick = ns.Pickups(b)[1]
local source, which = ns.PickupSource(b, pick)
check(source == "boss" and b.bosses[which].name == "Second Boss", "picked up after the second kill: the second boss's")
Leave()

print("-- a long raid's pickups are all logged")
local r = NewDungeon()
for i = 1, 3200 do Loot(("%s receives loot: %s."):format(A, cloth)) end
RunTimers()
check(#r.log == 3200, "3,200 pickups, all in the log: " .. #r.log)
Leave()

print("-- the meter: open into the next dungeon, shut when leaving")
db.options.meterOpen, db.options.meterClose = true, true
local meter = ThatLuckyBastardMeterFrame
meter:Hide()
local m1 = NewDungeon()
check(meter:IsShown(), "opens on entering")
Get(me, green)
NewDungeon() -- straight into another one
check(meter:IsShown(), "stays open going straight into another dungeon")
Leave()
check(not meter:IsShown(), "shuts on leaving, a run with no loot too")
local m3 = NewDungeon()
Get(me, green)
WORLD.dead = true
Leave()
check(not meter:IsShown(), "and leaving dead")
WORLD.dead = nil
db.options.meterOpen, db.options.meterClose = false, false

print("-- \"New run\": a loading screen inside is a new run")
db.options.askNewRun = false
local q1 = NewDungeon()
Get(me, green)
NOW = NOW + 600
Fire("PLAYER_ENTERING_WORLD", false, false) -- a requeue into the same dungeon
RunTimers()
check(db.active ~= q1 and db.active.instanceID == q1.instanceID and q1.leftAt and db.history[1] == q1,
      "the old run ends there; a new one starts")
db.options.askNewRun = true
Leave()

print("-- a regular whose old runs were deleted keeps their runs together")
db.people[A].mine, db.people[A].runs = nil, 7
local reg = NewDungeon()
Get(A, green)
Get(me, cloth)
Leave()
NOW = NOW + 1300
Fire("PLAYER_ENTERING_WORLD", false, false) -- the run is filed
check(db.people[A].runs == 8 and db.people[A].mine ~= nil, "7 runs, and this one: 8 (" .. db.people[A].runs .. ")")

print("-- players with the same loot share a place")
local t = NewDungeon()
Get(me, green)
sum = ns.Summarize(t)
check(P(sum, A).place == 2 and P(sum, B).place == 2 and P(sum, me).place == 1, "the two with nothing are both 2nd")
Leave()

print("-- Busy Hands counts every roll entered, a Greed against a Need too")
local bh = NewDungeon()
for i = 1, 3 do
    Roll(60 + i, "%s has selected Need for: %s", A, green)
    Roll(60 + i, "%s has selected Greed for: %s", B, green)
    Roll(60 + i, "Need Roll - %d for %s by %s", 50 + i, green, A)
    Roll(60 + i, "%s won: %s", A, green)
    Get(A, green)
end
Get(B, cloth)
Get(me, blue)
Leave()
local aw = ns.RunAwards(bh, ns.Summarize(bh))
local fitsB = ns.AwardScores(bh, ns.Summarize(bh))[B] or {}
local busy = false
for _, f in ipairs(fitsB) do
    if f.title == "Busy Hands" then busy = true end
end
check(busy, "three Greeds with no number: Busy Hands fits (" .. (aw[B] and aw[B].title or "-") .. ")")

print("-- no loot notice for a hidden category")
db.options.ticker, db.options.tickerMin = true, 1
db.options.cats.prof = false
local shown = 0
local was = ns.Toast
ns.Toast = function() shown = shown + 1 end
local ln = NewDungeon()
Get(me, cloth)
RunTimers()
check(shown == 0, "cloth with materials hidden: no notice")
Get(me, blue)
RunTimers()
check(shown == 1, "a blue: one")
ns.Toast = was
db.options.ticker, db.options.cats.prof = false, true

print("-- splits: the timeline and the boss awards give each their share")
local sp = ln
Fire("ENCOUNTER_END", 21, "Split Boss", 1, 5, 1)
NOW = NOW + 5
Get(A, epic)
local ee
for _, x in pairs(sp.players[A].items) do if x.link == epic then ee = x end end
ns.SetSplit(sp, ee, A, { A, B })
local tl = ns.Timeline(sp)
local byName = {}
for _, line in ipairs(tl.series) do byName[line.name] = line.total end
check(byName[A] == 250000 and byName[B] == 250000, "the epic, split two ways: half on each line")

print("-- the biggest single item stays whole, split or given")
sum = ns.Summarize(sp)
check(P(sum, A).bestItem == 500000 and P(sum, A).bestValue == 250000, "the looter: 50g item, 25g held")
Leave()
NOW = NOW + 1300
Fire("PLAYER_ENTERING_WORLD", false, false)
local rec = db.records[sp.instanceID]
check(rec and rec.jackpot == 500000, "the records' biggest item: 50g, not the share")

print("-- AFK: someone holding a share picked up something")
local afk = NewDungeon()
Get(A, blue)
Get(me, green)
local ab
for _, x in pairs(afk.players[A].items) do ab = x end
ns.SetSplit(afk, ab, A, { A, B })
Leave()
aw = ns.RunAwards(afk, ns.Summarize(afk))
check(aw[B] and aw[B].key ~= "afk", "the share holder is not AFK: " .. tostring(aw[B] and aw[B].title))

print("-- a gift is no Need win")
local gift = NewDungeon()
Roll(80, "%s has selected Need for: %s", A, epic)
Roll(80, "%s won: %s", A, epic)
Get(A, epic)
Get(me, green)
local ge
for _, x in pairs(gift.players[A].items) do ge = x end
ns.SetSplit(gift, ge, A, { B }) -- given to B
Leave()
sum = ns.Summarize(gift)
aw = ns.RunAwards(gift, sum)
check(P(sum, B).needValue == 0 and aw[B] and aw[B].key ~= "ninja", "given the epic: no Need value, no Ninja ("
      .. tostring(aw[B] and aw[B].title) .. ")")

print("-- notes keep every letter")
ns.SetRunNote(gift, "  déjà vu|, Дмитрий\1  ")
check(gift.note == "déjà vu, Дмитрий", "accents and Cyrillic kept, the bar and control characters out: " .. tostring(gift.note))

print("-- /tlb stop inside a dungeon shows the run it ended")
local st = NewDungeon()
Get(me, green)
SlashCmdList.THATLUCKYBASTARD("stop")
RunTimers()
check(db.history[1] == st and db.active ~= st and ns.ViewedRun() == st, "the window is on the run just ended")
main:Hide()
Leave()

print("-- the meter follows the window once a run is left")
local mm = NewDungeon()
Get(me, blue)
Leave()
ns.ShowRun(gift)
check(ns.ViewedRun() == gift, "the window on an older run")
ThatLuckyBastardMeterFrame:Show()
ns.MeterRefresh()
RunTimers()
local title = Plain(ThatLuckyBastardMeterFrame.meterTitle:GetText())
check(db.active == mm and mm.leftAt and title:find(gift.name, 1, true) and not title:find("live", 1, true),
      "the run just left still the active one, the meter on the window's run: " .. title)
ThatLuckyBastardMeterFrame:Hide()
main:Hide()

print("-- the Front page of a run just left is in the past")
TEXTLOG = {}
ns.ToggleRunWindow("paper", mm)
RunTimers()
check(not drew("so far") and not drew("has been in"), "no \"so far\", no present tense")
ns.ToggleRunWindow("paper", mm)

print("-- a reveal waiting for the window outlives a reload")
local rv = NewDungeon()
Get(me, blue)
Get(A, green)
Leave()
check(ns.fresh == rv and db.freshAt == rv.startedAt, "left with the window shut: its reveal waits")
local db2, ns2 = HardReload()
Fire("PLAYER_ENTERING_WORLD", false, true)
local found
for _, run in ipairs(ns2.AllRuns()) do
    if run.startedAt == rv.startedAt then found = run end
end
check(ns2.fresh ~= nil and ns2.fresh == found, "after the reload it still waits, for the same run")
