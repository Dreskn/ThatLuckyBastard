-- 0.9.2: the fixes from the audit of 0.9.1 and the older audits, each
-- with the case that showed it. Farms first: a late answer to the
-- dungeon's question pauses the wait, per hour leaves dungeons out on
-- both sides, a solo farm records your rolls only, a farm of dungeon gold
-- is kept, another character's login closes the stays and the pause, the
-- strip redraws after a login, raids set a farm aside whatever is
-- tracked, the strip's total never dips, a farm shared while going is
-- written as it stands, a posted farm set aside is still sent, people
-- you only farm with are kept, the CSV adds up, old and new zone rows
-- are one, a paused farm's timeline runs to its end, the meter opens
-- for dungeons only.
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
local strip, main, me = ns.FarmStrip, ThatLuckyBastardFrame, WORLD.me

ITEMS[300] = { 1, 4000, 7, 0 }   -- cloth, 40s
ITEMS[301] = { 2, 20000, 4, 2 }  -- green BoE, 2g
ITEMS[302] = { 3, 90000, 4, 2 }  -- blue BoE, 9g
local cloth, green, blue = ItemLink(300, "Runecloth", 1), ItemLink(301, "Green Boots", 2), ItemLink(302, "Blue Blade", 3)

-- The kind of instance (the harness only knows dungeons).
local itype = "party"
function IsInInstance() return WORLD.inInstance, WORLD.inInstance and itype or "none" end
function GetInstanceInfo() return WORLD.instance, itype, 1, "Normal", 5, 0, false, WORLD.instanceID end

local anim = 0
function GetTime() return NOW + anim end
local function Tick(dt)
    anim = anim + dt
    strip.__scripts.OnUpdate(strip, dt)
end
local function Enter(id, name, kind)
    itype = kind or "party"
    WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, id, name
    Fire("PLAYER_ENTERING_WORLD", false, false)
    RunTimers()
end
local function Leave()
    WORLD.inInstance = false
    itype = "party"
    Fire("PLAYER_ENTERING_WORLD", false, false)
    RunTimers()
end
local function Start()
    SlashCmdList.THATLUCKYBASTARD("start")
    RunTimers()
    return db.active
end
local function Stop()
    SlashCmdList.THATLUCKYBASTARD("stop")
    RunTimers()
end
local function Mine(s)
    for _, p in ipairs(ns.Summarize(s).players) do
        if p.name == ns.Me(s) then return p end
    end
end
local function Total() return Plain(strip.total:GetText()) end
local function Roll(id, text, ...) Loot(("|HlootHistory:%d|h[Loot]|h: " .. text):format(id, ...)) end

print("-- a late answer: the wait outside is a pause, not farming")
WORLD.map = 1452
local farm = Start()
local start = NOW
NOW = NOW + 600
Loot(("You receive loot: %sx%d."):format(green, 5)) -- 10g in ten minutes
RunTimers()
local door = NOW
Enter(9400, "Stratholme")
NOW = NOW + 1200
Loot(("You receive loot: %s."):format(blue))
RunTimers()
NOW = NOW + 60
Leave()
local spent = ns.RunDuration(db.active)
NOW = NOW + 900 -- a quarter of an hour in town before answering
ns.AnswerAside(true)
RunTimers()
check(db.active == farm and ns.RunDuration(farm) == (door - start) + spent and farm.pausedFor == 900,
      "the clock: the farming and the dungeon, the wait paused: " .. tostring(ns.RunDuration(farm)))
check(ns.FarmTime(farm) == door - start, "farming time leaves the dungeon out: " .. tostring(ns.FarmTime(farm)))

print("-- per hour without the dungeon, against the zone's average")
db.farms[1452] = { name = "Elwynn Forest", farms = 1, time = 600, mine = 100000, items = {} } -- 60g/h
NOW = NOW + 5
TEXTLOG = {}
Stop()
check(db.history[1] == farm and ns.ViewedRun() == farm, "Stop: the farm on its page")
local marks = 0
for _, t in ipairs(TEXTLOG) do
    if Plain(t):find("g/h  ", 1, true) then marks = marks + 1 end
end
check(drew("60g/h") and marks == 0, "at your average, no +% for the dungeon's gold")

print("-- a farm whose gold is a dungeon is kept")
local farm2 = Start()
NOW = NOW + 120
Enter(9401, "Scholomance")
NOW = NOW + 600
Loot(("You receive loot: %s."):format(blue))
RunTimers()
NOW = NOW + 30
Leave()
ns.AnswerAside(true)
RunTimers()
NOW = NOW + 10
Stop()
check(db.history[1] == farm2 and farm2.dungeons and farm2.dungeons[1].m == 90000,
      "kept at Stop, with its dungeon line")

print("-- a solo farm in a group: your rolls only")
WORLD.party = { { "Borin Oak", "WARRIOR", "TANK" } }
Fire("GROUP_ROSTER_UPDATE")
ns.SetFarmSolo(true)
local solo = Start()
NOW = NOW + 60
Roll(31, "%s has selected Need for: %s", "Borin Oak", green)
Roll(31, "You have selected Greed for: %s", green)
Roll(31, "Need Roll - %d for %s by %s", 77, green, "Borin Oak")
Roll(31, "Greed Roll - %d for %s by %s", 30, green, me)
Roll(31, "%s won: %s", "Borin Oak", green)
Loot(("%s receives loot: %s."):format("Borin Oak", green))
NOW = NOW + 30
Roll(32, "You have selected Greed for: %s", blue)
Roll(32, "%s has selected Greed for: %s", "Borin Oak", blue)
Roll(32, "Greed Roll - %d for %s by %s", 64, blue, me)
Roll(32, "Greed Roll - %d for %s by %s", 12, blue, "Borin Oak")
Roll(32, "You won: %s", blue)
Loot(("You receive loot: %s."):format(blue))
RunTimers()
local st = solo.rollStats or {}
check(st["Borin Oak"] == nil and st[me] and st[me].n == 2, "nobody else's numbers; yours both")
check(solo.rollLog and #solo.rollLog == 1 and not solo.rollLog[1].r:find(",", 1, true),
      "one roll logged, the one you won, with your choice alone")
check(solo.players["Borin Oak"] == nil and solo.rolls and solo.rolls["#31"] == nil, "nothing of theirs, no roll left open")
NOW = NOW + 60
Stop()
check(ns.PackRun(solo) ~= nil, "the farm packs into the saved file")
ns.SetFarmSolo(false)

print("-- another character's login ends a farm with its stays and pause")
local alt = Start()
Fire("GROUP_ROSTER_UPDATE")
NOW = NOW + 600
Loot(("%s receives loot: %s."):format("Borin Oak", cloth))
Loot(("You receive loot: %s."):format(cloth))
RunTimers()
NOW = NOW + 300
ns.PauseFarm()
NOW = NOW + 200
local altStart = alt.startedAt
strip:Show()
WORLD.me = "Other Char"
db = Reload()
Fire("PLAYER_ENTERING_WORLD", true, false)
local ended
for _, run in ipairs(db.history) do
    if run.startedAt == altStart then ended = run end
end
check(ended and ended.players["Borin Oak"] and (ended.players["Borin Oak"].time or 0) >= 900
      and not ended.pausedAt and (ended.pausedFor or 0) <= 200,
      "filed with the time in the group, the pause closed: "
      .. tostring(ended and ended.players["Borin Oak"] and ended.players["Borin Oak"].time))
RunTimers()
check(strip.main.glyph == "start" and not strip.stop:IsShown(), "the strip, drawn at login, shows Start again")
WORLD.me = me
db = Reload()
Fire("PLAYER_ENTERING_WORLD", true, false)
RunTimers()
WORLD.party = {}
Fire("GROUP_ROSTER_UPDATE")

print("-- a raid, recorded or not: the farm is set aside, and none starts there")
db.options.trackRaids = false
local raidFarm = Start()
NOW = NOW + 60
Enter(409, "Molten Core", "raid")
check(ns.FarmAside() == raidFarm and ns.ActiveFarm() == nil, "entering a raid sets the farm aside")
Loot(("You receive loot: %s."):format(blue))
RunTimers()
check(not next(raidFarm.players[me].items), "the raid's loot is not the farm's")
strip:Hide()
strip:Show()
local ok, why = ns.StartFarm()
check(not ok and why == "Inside a raid: farms start outside." and strip.main.blocked == why,
      "Start inside it: greyed, and refused: " .. tostring(why))
check(ns.AsideAsk() == nil, "no question while inside")
NOW = NOW + 1800
Leave()
check(ns.AsideAsk() == raidFarm, "out of it: the question")
ns.AnswerAside(true)
check(db.active == raidFarm and (raidFarm.pausedFor or 0) >= 1800, "Yes: the raid's time is a pause")
Stop()
db.options.trackRaids = true

print("-- the strip's total never dips at a pickup or coins")
strip:Show()
local tf = Start()
RunTimers()
Tick(0.1)
local lowest, last = math.huge, nil
local function Watch()
    local text = Total()
    local copper = 0
    for n, u in text:gmatch("(%d+)([gsc])") do
        copper = copper + tonumber(n) * (u == "g" and 10000 or u == "s" and 100 or 1)
    end
    if last and copper < last then lowest = math.min(lowest, copper) end
    last = copper
end
NOW = NOW + 30
Loot(("You receive loot: %s."):format(cloth)) -- something in first: a dip shows from there
RunTimers()
for _ = 1, 60 do Tick(0.1) end
RunTimers()
Watch()
NOW = NOW + 30
Loot(("You receive loot: %s."):format(green))
Watch()
for _ = 1, 60 do
    Tick(0.1)
    Watch()
end
RunTimers()
Coins("You loot 3 Gold")
Watch()
for _ = 1, 30 do
    Tick(0.1)
    Watch()
end
RunTimers()
check(lowest == math.huge and last == 54000, "it only goes up, to 5g 40s: " .. Total())
Stop()

print("-- a farm shared while going: its stays and pause as they stand")
WORLD.party = { { "Borin Oak", "WARRIOR", "TANK" } }
Fire("GROUP_ROSTER_UPDATE")
local going = Start()
Fire("GROUP_ROSTER_UPDATE")
NOW = NOW + 600
Loot(("You receive loot: %s."):format(cloth))
RunTimers()
local live = ns.DecodeRun(ns.EncodeRun(going))
check(live and live.players["Borin Oak"].time == 600, "going on: In group 10m so far, not 0m: "
      .. tostring(live and live.players["Borin Oak"].time))
ns.PauseFarm()
NOW = NOW + 300
local back = ns.DecodeRun(ns.EncodeRun(going))
check(back and back.players["Borin Oak"].time == 600 and back.pausedFor == 300,
      "In group 10m, and the pause in the paused time: " .. tostring(back and back.players["Borin Oak"].time)
      .. ", " .. tostring(back and back.pausedFor))
ns.ResumeFarm()

print("-- a posted farm set aside is still yours to send")
going.shared = true
Enter(9402, "Dire Maul")
SENT = {}
Fire("CHAT_MSG_ADDON", "TLB", "Q" .. ns.ShareId(going), "WHISPER", "Sela Marrow")
RunTimers()
local data, refused = 0, 0
for _, m in ipairs(SENT) do
    if m[2]:sub(1, 1) == "D" then data = data + 1 end
    if m[2]:sub(1, 1) == "N" then refused = refused + 1 end
end
check(data > 0 and refused == 0, "a request is answered with the farm: " .. data .. " parts")
Leave()
ns.AnswerAside(false)
WORLD.party = {}
Fire("GROUP_ROSTER_UPDATE")

print("-- people you only farm with are kept")
db.people["Farm Pal"] = { runs = 0, farms = 3, value = 0, mine = 0, awards = {}, last = NOW - 100 * 86400 }
db.people["Met Once"] = { runs = 0, farms = 1, value = 0, mine = 0, awards = {}, last = NOW - 100 * 86400 }
db = Reload()
Fire("PLAYER_ENTERING_WORLD", false, true)
check(db.people["Farm Pal"] ~= nil and db.people["Met Once"] == nil, "three farms keep them; one farm, long ago, does not")

print("-- the CSV of a farm adds up; no fairness for farms")
local csvFarm
for _, run in ipairs(db.history) do
    if run.manual and run.dungeons then csvFarm = run break end
end
local csv = ns.ExportRun(csvFarm)
local sumGold = 0
for line in csv:gmatch("[^\n]+") do
    local fields = {}
    for f in (line .. ","):gmatch("(.-),") do fields[#fields + 1] = f end
    if fields[1] ~= "Date" then sumGold = sumGold + (tonumber(fields[10]) or 0) end
end
check(csv:find("Scholomance", 1, true) or csv:find("Stratholme", 1, true), "a line for the dungeon")
check(math.abs(sumGold * 10000 - Mine(csvFarm).market) < 1, "the lines add up to the total: " .. sumGold)
local all = ns.ExportAll()
local farmLines, fairWritten = 0, 0
for line in all:gmatch("[^\n]+") do
    local fields = {}
    for f in (line .. ","):gmatch("(.-),") do fields[#fields + 1] = f end
    if fields[2] == csvFarm.name and fields[1] == ns.DateText(csvFarm.startedAt) then
        farmLines = farmLines + 1
        if fields[5] ~= "" then fairWritten = fairWritten + 1 end
    end
end
check(farmLines > 0 and fairWritten == 0, "every run's export: no Fairness for a farm")

print("-- a zone under its name and its map ID is one row")
db.farms["Tirisfal Glades"] = { name = "Tirisfal Glades", farms = 2, time = 3600, mine = 200000, best = 250000,
                                items = { ["item:300"] = { c = 5, v = 20000, name = "Runecloth" } } }
db.farms[18] = { name = "Tirisfal Glades", farms = 1, time = 1800, mine = 50000, best = 100000,
                 items = { ["item:300"] = { c = 1, v = 4000, name = "Runecloth" } } }
db = Reload()
Fire("PLAYER_ENTERING_WORLD", false, true)
local z = db.farms[18]
check(db.farms["Tirisfal Glades"] == nil and z.farms == 3 and z.time == 5400 and z.mine == 250000 and z.best == 250000
      and z.items["item:300"].c == 6, "merged under the map ID")

print("-- a paused farm's timeline runs to its end")
local paused = Start()
NOW = NOW + 300
Loot(("You receive loot: %s."):format(green))
RunTimers()
ns.PauseFarm()
NOW = NOW + 600
ns.ResumeFarm()
NOW = NOW + 300
Loot(("You receive loot: %s."):format(green))
RunTimers()
NOW = NOW + 300
Stop()
local tl = ns.Timeline(paused)
check(tl and tl.duration == 1500, "to the end, the pause in it, as the pickups are timed: " .. tostring(tl and tl.duration))

print("-- the meter opens and closes for dungeons only")
db.options.meterOpen, db.options.meterClose = true, true
local meter = ThatLuckyBastardMeterFrame
meter:Hide()
Start()
check(not meter:IsShown(), "a farm's Start leaves it shut")
meter:Show()
Stop()
check(meter:IsShown(), "and Stop leaves it open")
meter:Hide()
db.options.meterOpen, db.options.meterClose = false, false
