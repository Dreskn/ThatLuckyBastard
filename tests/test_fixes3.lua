-- 0.9.2: the fixes in sharing, the windows and the saved file, each with
-- the case that showed it, on runs with auction prices (most suites have
-- none, so a mix-up of auction and vendor value went unseen): big raids
-- shared, notes kept on import, codes with no recorder, a pasted copy
-- not replacing one by link, two askers at once, refusals, the CSV and
-- formulas, long runs, the Front page names in capitals, the timeline's
-- words, today's prices with coins, Numbers against earlier runs, mini's
-- top five, Line up and shares, the list's shares, Receipt titles,
-- greyed options, runs unpacked when first read, old drops trimmed.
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

-- Auction prices, unlike the vendor's: an item's market value is not its vendor value.
local PRICES = { [500] = 150000, [501] = 600000, [502] = 9000 }
Auctionator = { API = { v1 = { GetAuctionPriceByItemLink = function(_, link)
    return PRICES[tonumber(link:match("item:(%d+)"))]
end } } }

Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
Fire("PLAYER_ENTERING_WORLD", true, false)
local db = ThatLuckyBastardDB
local o = db.options
o.ticker, o.popupLeave = false, false
local me = WORLD.me
local main = ThatLuckyBastardFrame

ITEMS[500] = { 2, 20000, 4, 2 }  -- green BoE: 2g at a vendor, 15g at auction
ITEMS[501] = { 3, 90000, 4, 2 }  -- blue BoE: 9g, 60g
ITEMS[502] = { 1, 4000, 7, 0 }   -- cloth: 40s, 90s
ITEMS[503] = { 0, 100, 15, 0 }   -- junk, 1s
local green, blue = ItemLink(500, "Green Gloves", 2), ItemLink(501, "Blue Blade", 3)
local cloth, junk = ItemLink(502, "Silk Cloth", 1), ItemLink(503, "Broken Fang", 0)
local A, B = "Borin Oak", "Sela Marrow"
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }

local nextID = 8000
local function NewDungeon()
    nextID = nextID + 1
    WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, nextID, "Keep " .. nextID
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
local function Get(who, link)
    if who == me then Loot(("You receive loot: %s."):format(link))
    else Loot(("%s receives loot: %s."):format(who, link)) end
    RunTimers()
end
local function P(sum, name)
    for _, p in ipairs(sum.players) do
        if p.name == name then return p end
    end
end

print("-- auction and vendor values stay apart")
local s = NewDungeon()
Get(me, green)
Get(A, blue)
Get(B, cloth)
Coins("You loot 1 Gold")
Leave()
local sum = ns.Summarize(s)
check(P(sum, me).market == 150000 + 10000 and P(sum, me).vendor == 20000 + 10000, "yours: 15g + coins at auction, 2g + coins at a vendor")
check(P(sum, A).market == 600000 and P(sum, A).vendor == 90000, "Borin's blue: 60g and 9g")
o.valueMode = "vendor"
check(P(ns.Summarize(s), A).market == 90000, "vendor mode: the vendor's price")
o.valueMode = "market"

print("-- today's prices count the coins too")
PRICES[500] = 300000
local price = ns.Reprice(s)
check(price and price.was == sum.market and price.now == sum.market + 150000,
      "when looted: the run's total, coins in; today: 15g more")
PRICES[500] = 150000

print("-- Numbers: fairness against the runs before it")
NOW = NOW + 1300
Fire("PLAYER_ENTERING_WORLD", false, false) -- filed
check(s.recorded and s.stats.fairBefore and s.stats.fairBefore.runs == 0, "the first run here: none before it")

print("-- the CSV writes a formula as text")
local sharedRun = ns.DecodeRun(ns.EncodeRun(s))
sharedRun.players["=HYPERLINK(1)"] = sharedRun.players[A]
sharedRun.players[A] = nil
local csv = ns.ExportRun(sharedRun)
check(csv:find(",'=HYPERLINK(1),", 1, true) and not csv:find(",=HYPERLINK", 1, true), "a name starting with = starts with an apostrophe")

print("-- a code with no recorder is refused")
local code = ns.EncodeRun(s)
local head = code:match("^TLB1!([^!]*)")
local fields = {}
for f in (head .. ","):gmatch("(.-),") do fields[#fields + 1] = f end
fields[5] = ""
local body = "TLB1!" .. table.concat(fields, ","):gsub(",+$", "") .. code:sub(#"TLB1!" + #head + 1):gsub("![^!]*$", "")
local h = 0
for i = 1, #body do h = (h * 31 + body:byte(i)) % 16777213 end
local function B64(n)
    local D, out = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ+/", ""
    repeat local d = n % 64; out = D:sub(d + 1, d + 1) .. out; n = (n - d) / 64 until n == 0
    return out
end
local forged = body .. "!" .. B64(h)
check(ns.DecodeRun(forged) ~= nil, "it reads as a code")
local got, why = ns.ImportCode(forged)
check(got == nil and why and why:find("incomplete or damaged", 1, true), "but is not taken for one of yours: " .. tostring(why))

print("-- a run shared by link is not replaced by a pasted copy")
-- Their run: the same, recorded by someone else.
local them = ns.DecodeRun(code)
them.owner = "Lichy Val"
local copy = ns.ImportCode(ns.EncodeRun(them), "Lichy Val")
if copy then copy.shareId = "x1" end
local count = #db.shared
local again, why2 = ns.ImportCode(ns.EncodeRun(them))
check(copy and again == nil and #db.shared == count and why2 and why2:find("You have this run already", 1, true),
      "the paste is turned down: " .. tostring(why2))

print("-- a note on a shared run is kept when it comes again")
if copy then
    ns.SetRunNote(copy, "great tank")
    local back = ns.ImportCode(ns.EncodeRun(them), "Lichy Val")
    check(back and back ~= copy and back.note == "great tank", "imported again by link: the note stays")
end

print("-- big raids: 150 names, 600 rolls of forty")
local raid = { name = "Big Raid", instanceID = 999, startedAt = NOW - 20000, endedAt = NOW - 100, owner = me,
               players = {}, names = {}, rollLog = {}, rollStats = {}, log = {}, kills = 120, bosses = {} }
for i = 1, 150 do
    local name = "Raider " .. i
    raid.names[i] = name
    raid.players[name] = { class = "WARRIOR", items = {} }
end
raid.players[me] = { class = "MAGE", items = {} }
local parts = {}
for i = 1, 40 do parts[i] = i .. "g" .. (i % 100 + 1) end
for k = 1, 600 do raid.rollLog[k] = { k = "500", t = k, w = 1, m = "g", r = table.concat(parts, ",") } end
for i = 1, 120 do raid.bosses[i] = { t = i * 10, name = "Boss" } end
local raidCode = ns.EncodeRun(raid)
local raidBack, raidWhy = ns.DecodeRun(raidCode)
check(raidBack and #raidBack.rollLog == 600 and #raidBack.names >= 150 and raidBack.kills == 120,
      ("a %d-character code reads back whole (%s)"):format(#raidCode, tostring(raidWhy)))

print("-- a run of nine days reads back")
local long = ns.DecodeRun(code)
long.endedAt = long.startedAt + 9 * 86400
check(ns.DecodeRun(ns.EncodeRun(long)) ~= nil, "nine days: read")

print("-- two players asking at once both get the run")
-- A run long enough to go in many parts.
local long = NewDungeon()
for id = 600, 899 do
    ITEMS[id] = { 2, 1000 + id, 4, 2 }
    Get(me, ItemLink(id, "Thing Number " .. id, 2))
end
Leave()
long.shared = true
SENT = {}
Fire("CHAT_MSG_ADDON", "TLB", "Q" .. ns.ShareId(long), "WHISPER", "Asker One")
Fire("CHAT_MSG_ADDON", "TLB", "Q" .. ns.ShareId(long), "WHISPER", "Asker Two")
local asked = #SENT
for _ = 1, 400 do RunTimers() end
local firstTwo, ones, twos = nil, 0, 0
for i, m in ipairs(SENT) do
    if m[4] == "Asker Two" and not firstTwo then firstTwo = i end
    if m[4] == "Asker One" then ones = ones + 1 end
    if m[4] == "Asker Two" then twos = twos + 1 end
end
local parts = math.ceil(#ns.EncodeRun(long) / 236)
check(parts > 10 and ones == parts and twos == parts, ("both get all %d parts"):format(parts))
check(firstTwo and firstTwo <= asked + 2, ("the second's first part comes at once, not after the first's %d (%s)")
      :format(parts, tostring(firstTwo)))

print("-- refusals stop for a flood of requests")
SENT = {}
for i = 1, 50 do Fire("CHAT_MSG_ADDON", "TLB", "Qzz" .. i, "WHISPER", "Flooder") end
for _ = 1, 30 do RunTimers() end
local refused = 0
for _, m in ipairs(SENT) do
    if m[4] == "Flooder" then refused = refused + 1 end
end
check(refused < 50, "fifty requests for nothing: not fifty refusals (" .. refused .. ")")

print("-- names in capitals, letters beyond ASCII too")
check(ns.Upper("José Дмитрий ñ") == "JOSÉ ДМИТРИЙ Ñ", "José, Дмитрий, ñ: " .. ns.Upper("José Дмитрий ñ"))

print("-- the timeline: items only, and every player counted")
local big = NewDungeon()
for i = 1, 10 do -- joining the two already there: the same group
    WORLD.party[i + 2] = { "Member " .. i, "PRIEST", "DAMAGER" }
end
Fire("GROUP_ROSTER_UPDATE")
for i = 1, 10 do Get("Member " .. i, cloth) end
Leave()
TEXTLOG = {}
ns.ShowAnalysis("timeline", big)
RunTimers()
local everyone = 0
for _ in pairs(big.players) do everyone = everyone + 1 end
check(drew("Running totals, items only.") and drew(("of %d players"):format(everyone)) and everyone > 10,
      "the caption: items only, of all " .. everyone)
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }
Fire("GROUP_ROSTER_UPDATE")

print("-- only hidden loot: the timeline says so")
local hid = NewDungeon()
Get(me, junk)
Leave()
o.cats.junk = false
TEXTLOG = {}
ns.ShowAnalysis("timeline", hid)
RunTimers()
check(drew("Only hidden categories were picked up."), "not \"nothing has been picked up\"")
o.cats.junk = true

print("-- mini mode shows the top five, in Name order too")
local six = NewDungeon()
local names = { "Aa One", "Bb Two", "Cc Three", "Dd Four", "Ee Five" }
for i, name in ipairs(names) do WORLD.party[i] = { name, "ROGUE", "DAMAGER" } end
Fire("GROUP_ROSTER_UPDATE")
Get("Ee Five", blue)
Get("Dd Four", green)
Get(me, cloth)
Leave()
o.mini, o.sortPlayers = true, "name"
ns.ShowRun(six)
RunTimers()
local cards = {}
for _, w in ipairs(FRAMES) do
    if rawget(w, "seat") == nil and rawget(w, "p") and rawget(w, "won") ~= nil and w:IsShown() then cards[#cards + 1] = w.p.name end
end
local seen = {}
for _, w in ipairs(FRAMES) do
    if rawget(w, "p") and type(w.p) == "table" and w.p.rank and w:IsShown() and rawget(w, "strip") then seen[w.p.name] = true end
end
check(seen["Ee Five"] and seen["Dd Four"], "the two with the most loot are on cards, whatever their names")
o.mini, o.sortPlayers = false, "podium"
main:Hide()
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }
Fire("GROUP_ROSTER_UPDATE")

print("-- the list: a category's share is of the run")
o.useColumns, o.groupByCategory = false, true
ns.ShowRun(s)
RunTimers()
for _, w in ipairs(FRAMES) do
    local text = rawget(w, "text")
    if type(text) == "table" and text.__text == "Expand all" and w.__scripts.OnClick then w.__scripts.OnClick(w, "LeftButton") end
end
ns.Refresh()
RunTimers()
local catShares = {}
for _, w in ipairs(FRAMES) do
    local line = rawget(w, "line")
    if type(line) == "table" and line.cat and line.share and w:IsShown() then catShares[Plain(line.share)] = true end
end
o.useColumns = true
main:Hide()
-- Your epic... your green is 15g of the run's total: its category row says that share.
local total = ns.Summarize(s).market
local want = ("%d%%"):format(math.floor(150000 / total * 100 + 0.5))
check(catShares[want] and not catShares["100%"], "a category's share is of the run (" .. want .. "), not of the player's loot")

print("-- Receipt titles in the theme's red ink")
db.theme = "receipt"
check(ns.Title("x"):find("|cffe0614a", 1, true) ~= nil, "Lucky in red: " .. ns.Title("x"):sub(1, 60))
db.theme = "modern"

print("-- runs are unpacked when first read")
local db2, ns2 = HardReload()
Fire("PLAYER_ENTERING_WORLD", false, true)
local packed = 0
for _, run in ipairs(db2.history) do
    if ns2.IsPacked(run) then packed = packed + 1 end
end
check(packed >= #db2.history - 1, ("after a reload %d of %d runs are still records"):format(packed, #db2.history))
local first = db2.history[#db2.history]
local start = ns2.RunStart(first)
check(ns2.IsPacked(first) and start and start > 0, "when it started, read from the record")
check(first.players ~= nil and not ns2.IsPacked(first) and first.startedAt == start, "read: it is its run")
local db3, ns3 = HardReload()
check(#db3.history == #db2.history, "saved and read again: every run is there")

print("-- old one-off junk drops are let go")
db3.drops[1] = { ["503"] = { n = 1, c = 1, v = 100, q = 0, at = NOW - 40 * 86400, by = "Gone Player" },
                 ["500"] = { n = 1, c = 1, v = 150000, q = 2, at = NOW - 100 * 86400, by = "Gone Player" },
                 ["502"] = { n = 3, c = 9, v = 8100, q = 1, at = NOW - 40 * 86400, by = "Gone Player" } }
ns3.TrimDrops({})
check(db3.drops[1]["503"] == nil and db3.drops[1]["500"] and db3.drops[1]["502"], "junk seen once a month ago goes; a green, or cloth seen thrice, stays")
check(db3.drops[1]["500"].by == nil, "the looter's name goes, long gone from your regulars")

print("-- a raid of forty, played through the events")
-- (after the last reload: ns3 and db3 are the addon's now)
local itype = "raid"
function IsInInstance() return WORLD.inInstance, WORLD.inInstance and itype or "none" end
function GetInstanceInfo() return WORLD.instance, itype, 1, "Normal", 40, 0, false, WORLD.instanceID end
db3.options.trackRaids, db3.options.popupLeave, db3.options.ticker = true, false, false
WORLD.raid, WORLD.party = true, {}
local classes = { "WARRIOR", "PRIEST", "MAGE", "ROGUE", "HUNTER", "DRUID", "WARLOCK", "PALADIN" }
for i = 1, 39 do
    WORLD.party[i] = { "Raider " .. i, classes[i % 8 + 1], i <= 3 and "TANK" or i <= 9 and "HEALER" or "DAMAGER",
                       math.floor((i - 1) / 5) + 1 }
end
WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, 409, "Molten Core"
Fire("PLAYER_ENTERING_WORLD", false, false)
Fire("GROUP_ROSTER_UPDATE")
RunTimers()
local raidRun = db3.active
for i = 1, 39 do
    NOW = NOW + 20
    Loot(("%s receives loot: %sx%d."):format("Raider " .. i, cloth, i % 5 + 1))
    if i % 3 == 0 then Loot(("%s receives loot: %s."):format("Raider " .. i, green)) end
end
for k = 1, 6 do
    NOW = NOW + 300
    Fire("ENCOUNTER_END", 600 + k, "Raid Boss " .. k, 9, 40, 1)
    NOW = NOW + 10
    for i = 1, 39 do
        Loot(("|HlootHistory:%d|h[Loot]|h: %s has selected Greed for: %s"):format(900 + k, "Raider " .. i, blue))
        Loot(("|HlootHistory:%d|h[Loot]|h: Greed Roll - %d for %s by %s"):format(900 + k, (i * 7 + k) % 100 + 1, blue, "Raider " .. i))
    end
    local winner = "Raider " .. (k * 6)
    Loot(("|HlootHistory:%d|h[Loot]|h: %s won: %s"):format(900 + k, winner, blue))
    Loot(("%s receives loot: %s."):format(winner, blue))
end
Loot(("You receive loot: %s."):format(green))
RunTimers()
NOW = NOW + 60
WORLD.inInstance = false
Fire("PLAYER_ENTERING_WORLD", false, false)
RunTimers()
local rsum = ns3.Summarize(raidRun)
local raidAwards = ns3.RunAwards(raidRun, rsum)
local numbered, holders = 0, 0
for _, a in pairs(raidAwards) do
    holders = holders + 1
    if a.place and a.place > 1 then numbered = numbered + 1 end
end
check(#rsum.players == 40 and holders == 40 and numbered > 0, ("40 players, an award each, %d numbered II or III"):format(numbered))
check(#raidRun.rollLog == 6 and raidRun.kills == 6 and #raidRun.bosses == 6, "six rolls of forty, six bosses")
local rcode = ns3.EncodeRun(raidRun)
local rback = ns3.DecodeRun(rcode)
check(rback and #rback.rollLog == 6 and ns3.Summarize(rback).market == rsum.market,
      ("its code (%d characters, %d link messages) reads back to the same total"):format(#rcode, math.ceil(#rcode / 236)))
ns3.ShowRun(raidRun)
RunTimers()
local benched = 0
for _, w in ipairs(FRAMES) do
    if rawget(w, "seat") ~= nil and w:IsShown() then benched = benched + 1 end
end
check(ThatLuckyBastardFrame:IsShown(), "its window opens")
NOW = NOW + 1300
Fire("PLAYER_ENTERING_WORLD", false, false)
local db4 = HardReload()
local kept
for _, run in ipairs(db4.history) do -- (this suite's runs all started in the same second)
    if not kept and NS.RunStart(run) == raidRun.startedAt and (rawget(run, "c") or ""):find("^TLB1!Molten") then kept = run end
end
local packedNow = kept and NS.IsPacked(kept)
check(kept and packedNow and kept.rollLog and #kept.rollLog == 6, "filed, packed in the saved file, and read back")
WORLD.raid, WORLD.party = nil, {}
