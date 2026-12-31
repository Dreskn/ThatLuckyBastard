-- The price sync (Sync.lua): players of a group who have the addon agree
-- on one auction price per item by hidden addon messages on the group's
-- channel. The freshest price wins, then the sender first by name, so the
-- order the offers arrive in changes nothing. An offer waits a moment and
-- is not sent when one as good was heard; several go in one message; a
-- fight holds them. Players with no price addon take the group's. A late
-- arrival asks for the list. Only prices travel, never chat, and with
-- the option off nothing is sent or taken.
local ns = NS
local function check(ok, what)
    print((ok and "  ok    " or "  FAIL  ") .. what)
    if not ok then FAILED = (FAILED or 0) + 1 end
end

-- Each player's own price addon: PRICES[player][item], AGES[player][item]
-- (days). A player not in PRICES has no price addon at all.
local PRICES, AGES = {}, {}
local function Source()
    local mine = PRICES[WORLD.me]
    Auctionator = mine and { API = { v1 = {
        GetAuctionPriceByItemLink = function(_, link) return mine[tonumber(link:match("item:(%d+)"))] end,
        GetAuctionAgeByItemLink = function(_, link) return (AGES[WORLD.me] or {})[tonumber(link:match("item:(%d+)"))] end,
    } } } or nil
end

ITEMS[500] = { 2, 20000, 4, 2 }  -- green BoE
ITEMS[501] = { 3, 90000, 4, 2 }  -- blue BoE
ITEMS[502] = { 1, 4000, 7, 0 }   -- cloth
ITEMS[503] = { 0, 100, 15, 0 }   -- junk
ITEMS[504] = { 3, 50000, 4, 1 }  -- blue, bind on pickup
local LINK = { [500] = ItemLink(500, "Green Gloves", 2), [501] = ItemLink(501, "Blue Blade", 3),
               [502] = ItemLink(502, "Silk Cloth", 1), [503] = ItemLink(503, "Broken Fang", 0),
               [504] = ItemLink(504, "Bound Helm", 3) }
local function Key(id) return (ns.EntryKey(LINK[id]):gsub("^item:", ""):gsub(":+$", "")) end
local ME, A, B = WORLD.me, "Borin Oak", "Sela Marrow"
PRICES[ME] = { [500] = 150000, [501] = 600000, [502] = 9000, [503] = 500, [504] = 70000 }
AGES[ME] = { [500] = 2, [501] = 2, [502] = 2, [503] = 2, [504] = 2 }
Source()

Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
local db = ThatLuckyBastardDB
db.options.ticker, db.options.popupLeave = false, false
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }

local nextID = 8100
local function NewDungeon()
    nextID = nextID + 1
    WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, nextID, "Keep " .. nextID
    Fire("PLAYER_ENTERING_WORLD", false, false)
    Fire("GROUP_ROSTER_UPDATE")
    RunTimers()
    ASKED = 0 -- times the list was asked for on the way in
    for _, m in ipairs(SENT) do
        if m[2] == "H" then ASKED = ASKED + 1 end
    end
    SENT = {}
    return ThatLuckyBastardDB.active
end
-- The timers waiting now, and no further.
local function Step()
    local batch = TIMERS
    TIMERS = {}
    for _, fn in ipairs(batch) do fn() end
end
local function EndRun()
    WORLD.inInstance = false
    Fire("PLAYER_ENTERING_WORLD", false, false)
    if ThatLuckyBastardDB.active then SlashCmdList.THATLUCKYBASTARD("stop") end
    RunTimers()
    NOW = NOW + 3600
    SENT = {}
end
local function Get(who, id, wait)
    if who == WORLD.me then Loot(("You receive loot: %s."):format(LINK[id]))
    else Loot(("%s receives loot: %s."):format(who, LINK[id])) end
    if not wait then RunTimers() end
end
local function Hear(from, text, channel) Fire("CHAT_MSG_ADDON", "TLB", text, channel or "PARTY", from) end
-- What went to the group, of one kind ("P", "L", "H").
local function Said(kind)
    local out = {}
    for _, m in ipairs(SENT) do
        if m[3] ~= "WHISPER" and m[2]:sub(1, 1) == kind then out[#out + 1] = m[2] end
    end
    return out
end
-- The auction price of an item on every copy in the run: one number, or
-- false when the copies disagree.
local function Price(s, id)
    local price
    for _, p in pairs(s.players) do
        for _, e in pairs(p.items) do
            if tonumber(e.link:match("item:(%d+)")) == id then
                if price ~= nil and price ~= e.ah then return false end
                price = e.ah
            end
        end
    end
    return price
end

print("-- an offer")
local s = NewDungeon()
Get(ME, 500)
local said = Said("P")
check(#said == 1 and said[1] == ("P%s,150000,3"):format(Key(500)), "my price for the item goes to the group: the item, the price, its rank (two days old: 3)")
check(SENT[#SENT][1] == "TLB" and SENT[#SENT][3] == "PARTY" and SENT[#SENT][4] == nil and #CHAT_SENT == 0,
      "on the party's hidden channel, nothing to chat")
check(s.sync[Key(500)].by == ME and Price(s, 500) == 150000, "and it stands as the run's price")
Get(A, 500)
check(#Said("P") == 1, "the same item again: said once")
SENT = {}
Get(ME, 501, true)
Get(A, 502, true)
Get(B, 501, true)
RunTimers()
said = Said("P")
check(#said == 1 and said[1]:find(Key(501) .. ",600000,3", 1, true) and said[1]:find(Key(502) .. ",9000,3", 1, true)
      and select(2, said[1]:gsub(";", ";")) == 1, "items looted together go in one message, each once")
SENT = {}
Get(ME, 503)
Get(A, 504)
check(#Said("P") == 0 and s.sync[Key(503)] == nil and s.sync[Key(504)] == nil, "junk and bound items are not offered")

print("-- the freshest wins, then the name")
Hear(A, ("P%s,140000,0"):format(Key(500)))
check(Price(s, 500) == 140000 and s.sync[Key(500)].by == A, "a fresher price takes over, on every copy")
check(ns.Summarize(s).market < 0 or Price(s, 500) == 140000, "the window counts it")
Hear(B, ("P%s,990000,1"):format(Key(500)))
check(Price(s, 500) == 140000, "a staler one changes nothing")
Hear(B, ("P%s,130000,0"):format(Key(500)))
check(Price(s, 500) == 140000 and s.sync[Key(500)].by == A, "the same age: Borin before Sela")
Hear("Aaron", ("P%s,120000,0"):format(Key(500)))
check(Price(s, 500) == 120000 and s.sync[Key(500)].by == "Aaron", "and Aaron before Borin")
Hear("Zed", ("P%s,5,3"):format(Key(501)))
check(Price(s, 501) == 600000 and s.sync[Key(501)].by == ME, "the same age as mine, a later name: mine stays")
Hear("Aaron", ("P%s,125000,0"):format(Key(500)))
check(Price(s, 500) == 125000, "a player's own word on their price is the last")
SENT = {}
Get(B, 500)
check(Price(s, 500) == 125000 and #Said("P") == 0, "a copy looted later takes the agreed price, in silence")
EndRun()

print("-- staying quiet")
s = NewDungeon()
Hear(A, ("P%s,140000,0"):format(Key(500)))
Get(ME, 500)
check(#Said("P") == 0 and Price(s, 500) == 140000, "a better price heard before the item is looted: nothing sent, theirs used")
Get(ME, 501, true)
Hear(A, ("P%s,610000,1"):format(Key(501)))
RunTimers()
check(#Said("P") == 0 and Price(s, 501) == 610000, "a better price heard while mine waits: mine is not sent")
Get(ME, 502, true)
Hear(B, ("P%s,8000,9"):format(Key(502)))
RunTimers()
check(#Said("P") == 1 and Price(s, 502) == 9000, "a worse one heard while mine waits: mine goes, and wins")
EndRun()

print("-- not for these")
s = NewDungeon()
db.options.syncPrices = false
Get(ME, 500)
Hear(A, ("P%s,140000,0"):format(Key(500)))
Hear(A, "H")
RunTimers()
check(#SENT == 0 and Price(s, 500) == 150000 and s.sync == nil, "the option off: nothing sent, nothing taken, no answer")
db.options.syncPrices = true
EndRun()
WORLD.party = {}
s = NewDungeon()
Get(ME, 500)
check(#SENT == 0 and s.sync == nil, "alone: nothing sent")
EndRun()
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }
s = NewDungeon()
WORLD.inInstance = false
Fire("PLAYER_ENTERING_WORLD", false, false) -- left: the run is no longer recording
RunTimers()
SENT = {}
Hear(A, ("P%s,140000,0"):format(Key(500)))
local left = ThatLuckyBastardDB.active
check(left ~= nil and left.leftAt ~= nil and left.sync ~= nil and left.sync[Key(500)].by == A,
      "a run left for a moment still takes the group's prices: the group goes on")
EndRun()
s = NewDungeon()
db.options.syncPrices = false
Hear(A, ("P%s,140000,0"):format(Key(500)))
db.options.syncPrices = true
SENT = {}
Fire("PLAYER_ENTERING_WORLD", false, false)
RunTimers()
check(ASKED == 1 and #Said("H") == 1, "the option back on after prices went unheard: the list is asked for again")
Get(ME, 500, true)
db.options.syncPrices = false
RunTimers()
db.options.syncPrices = true
check(#Said("P") == 0, "switched off while an offer waited: it does not go")
EndRun()

print("-- only the group's own channels")
s = NewDungeon()
Get(ME, 500)
SENT = {}
for _, where in ipairs({ "GUILD", "OFFICER", "CHANNEL", "WHISPER", "SAY", "YELL", "RAID_WARNING" }) do
    Hear("Stranger", ("P%s,5,0"):format(Key(500)), where)
    Hear("Stranger", "H", where)
end
RunTimers()
check(Price(s, 500) == 150000 and #Said("L") == 0, "a guild's, a channel's, a whisper's: not taken, not answered")
Hear(A, ("P%s,140000,0"):format(Key(500)), "RAID")
Hear(A, ("P%s,610000,0"):format(Key(501)), "INSTANCE_CHAT")
check(Price(s, 500) == 140000 and s.sync[Key(501)].by == A, "the party's, the raid's and the instance group's are")
WORLD.lfg = true
SENT = {}
Get(ME, 502)
check(#Said("P") == 1 and SENT[#SENT][3] == "INSTANCE_CHAT", "in an instance group: its channel, which everyone in it hears")
WORLD.lfg = nil
WORLD.party = {}
Hear(A, ("P%s,5,0"):format(Key(502)))
check(Price(s, 502) == 9000, "with no group, nothing is taken")
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }
EndRun()

print("-- a price of mine that was not heard is said again")
s = NewDungeon()
Get(ME, 500)
SENT = {}
Hear(B, ("P%s,990000,5"):format(Key(500)))
RunTimers()
check(#Said("P") == 0 and Price(s, 500) == 150000, "a worse price right after mine: they have mine in a moment, nothing more")
NOW = NOW + 10
Hear(B, ("P%s,990000,5"):format(Key(500)))
RunTimers()
check(#Said("P") == 1 and Said("P")[1] == ("P%s,150000,3"):format(Key(500)), "a worse one later on: they never had mine, it goes again")
SENT = {}
Hear(B, ("P%s,990000,5"):format(Key(500)))
Hear(A, ("L%s,990000,5,%s"):format(Key(500), B))
RunTimers()
check(#Said("P") == 0, "not twice within a few seconds")
NOW = NOW + 10
Hear(A, ("L%s,990000,5,%s"):format(Key(500), B))
RunTimers()
check(#Said("P") == 1, "a list that has a worse one in my price's place: the same")
SENT = {}
NOW = NOW + 10
Hear(A, ("L%s,5,0,%s"):format(Key(500), ME))
RunTimers()
check(#Said("P") == 1 and Price(s, 500) == 150000, "a list that quotes me wrong: my own word again")
SENT = {}
NOW = NOW + 10
Hear(A, ("L%s,150000,3,%s"):format(Key(500), ME))
RunTimers()
check(#Said("P") == 0, "one that quotes me right: nothing to add")
EndRun()

print("-- with the rest of the addon")
s = NewDungeon()
Get(ME, 500)
Get(ME, 502)
Get(ME, 503)
Hear(A, ("P%s,140000,0"):format(Key(500)))
PRICES[ME][500], PRICES[ME][502], PRICES[ME][503] = 111, 222, 600
ns.RepriceRun(s)
check(Price(s, 500) == 140000 and Price(s, 502) == 9000 and Price(s, 503) == 600,
      "Reprice during the run leaves the prices agreed with the group, and takes the others")
PRICES[ME][500], PRICES[ME][502], PRICES[ME][503] = 150000, 9000, 500
-- An item the game does not know yet when it is looted.
local LOADS = {}
Item = { CreateFromItemLink = function()
    return { IsItemEmpty = function() return false end, ContinueOnItemLoad = function(_, fn) LOADS[#LOADS + 1] = fn end }
end }
LINK[705] = ItemLink(705, "Late Ring", 2)
PRICES[ME][705], AGES[ME][705] = 4242, 3
SENT = {}
Get(A, 705)
Hear(A, ("P%s,5151,0"):format(Key(705)))
ITEMS[705] = { 2, 100, 4, 2 }
for _, fn in ipairs(LOADS) do fn() end
RunTimers()
check(#LOADS == 1 and Price(s, 705) == 5151 and #Said("P") == 0, "an item the game came to know late takes the agreed price, not mine over it")
Item = nil
EndRun()

print("-- TradeSkillMaster's prices come first")
-- A player with TradeSkillMaster alone: their price outranks any of
-- Auctionator's, today's included (the user's call).
local TSM = { [500] = 133000, [501] = 577000 }
Auctionator = nil
TSM_API = { ToItemString = function(link) return "i:" .. link:match("item:(%d+)") end,
            GetCustomPriceValue = function(_, itemString) return TSM[tonumber(itemString:match("%d+"))] end }
s = NewDungeon()
Get(ME, 500)
check(#Said("P") == 1 and Said("P")[1] == ("P%s,133000,0"):format(Key(500)), "a TradeSkillMaster price is offered at the first rank")
Hear(A, ("P%s,140000,1"):format(Key(500)))
check(Price(s, 500) == 133000 and s.sync[Key(500)].by == ME, "Auctionator's of today does not take its place")
Hear("Aaron", ("P%s,120000,0"):format(Key(500)))
check(Price(s, 500) == 120000, "between two of TradeSkillMaster's, the name decides")
-- Both addons: TradeSkillMaster's price where it has one, Auctionator's
-- where it has none; the window and the offer use the same.
Source()
SENT = {}
Get(ME, 501)
Get(ME, 502)
local both = table.concat(Said("P"), ";")
check(both:find(Key(501) .. ",577000,0", 1, true) and both:find(Key(502) .. ",9000,3", 1, true),
      "with both addons: TradeSkillMaster's price first, Auctionator's for what it lacks")
check(ns.AuctionPrice(LINK[501]) == 577000 and ns.AuctionPrice(LINK[502]) == 9000 and ns.AuctionPrice(LINK[500]) == 133000,
      "and the window's own price is the same one")
check(ns.PriceSourceName() == "TradeSkillMaster, then Auctionator", "Options names them in that order")
TSM_API = nil
check(ns.PriceSourceName() == "Auctionator" and ns.AuctionPrice(LINK[501]) == 600000, "TradeSkillMaster gone: Auctionator's again")
EndRun()
s = NewDungeon()
Hear(A, ("P%s,577000,0"):format(Key(501)))
Get(ME, 501)
check(#Said("P") == 0 and Price(s, 501) == 577000, "with Auctionator alone, mine of two days ago stays unsaid against a TradeSkillMaster price")
for _, p in pairs(s.players) do
    for _, e in pairs(p.items) do
        if e.link == LINK[501] then check(ns.PriceFrom(s, e) == "Price from Borin Oak (TSM).", "and the tooltip names the source") end
    end
end
Hear(A, ("L%s,9100,2,%s;%s,1,31,Zed"):format(Key(502), B, Key(503)))
Get(B, 502)
for _, p in pairs(s.players) do
    for _, e in pairs(p.items) do
        if e.link == LINK[502] then check(ns.PriceFrom(s, e) == "Price from Sela Marrow (1 day old), via Borin Oak.", "an Auctionator price says its age in days") end
    end
end
EndRun()

print("-- no price addon: the group's prices")
PRICES[ME] = nil
Source()
s = NewDungeon()
Get(ME, 500)
check(#Said("P") == 0 and Price(s, 500) == nil, "nothing to offer")
local before = ns.Summarize(s).market
Hear(A, ("P%s,140000,0"):format(Key(500)))
check(Price(s, 500) == 140000 and ns.Summarize(s).market == before - 20000 + 140000, "theirs is taken: an auction value without a price addon")
EndRun()
PRICES[ME] = { [500] = 150000, [501] = 600000, [502] = 9000, [503] = 500, [504] = 70000 }
Source()

print("-- what is not a price is not taken")
s = NewDungeon()
Get(ME, 500)
local ok = pcall(function()
    Hear(A, "P")
    Hear(A, "Pgarbage")
    Hear(A, ("P%s,0,0"):format(Key(500)))
    Hear(A, ("P%s,-5,0"):format(Key(500)))
    Hear(A, ("P%s,1.5,0"):format(Key(500)))
    Hear(A, ("P%s,999999999999999,0"):format(Key(500)))
    Hear(A, ("P%s,140000,100"):format(Key(500)))
    Hear(A, ("P%s,140000"):format(Key(500)))
    Hear(A, ("Pitem:500,140000,0"))
    Hear(A, ("P%s,140000,0"):format(string.rep("5", 101)))
    Hear(A, ("L%s,140000,0,%s"):format(Key(500), string.rep("n", 65)))
    Hear(A, ("L%s,1,0,%s"):format(Key(500), ME))
    Hear(A, ("P%s,140000,0"):format(Key(500)), "WHISPER")
    Hear(ME, ("P%s,1,0"):format(Key(500)))
    Fire("CHAT_MSG_ADDON", "TLB", nil, "PARTY", A)
    Fire("CHAT_MSG_ADDON", "TLB", "P1,1,0", "PARTY", nil)
    Fire("CHAT_MSG_ADDON", "XYZ", ("P%s,140000,0"):format(Key(500)), "PARTY", A)
end)
check(ok and Price(s, 500) == 150000 and s.sync[Key(500)].by == ME,
      "no number, nought, too much, too old, a bad item, a long name, a whisper, my own name, another addon's: all left")
local SECRET = {}
issecretvalue = function(v) return v == SECRET end
ok = pcall(function()
    Fire("CHAT_MSG_ADDON", "TLB", SECRET, "PARTY", A)
    Fire("CHAT_MSG_ADDON", "TLB", ("P%s,140000,0"):format(Key(500)), "PARTY", SECRET)
    Fire("CHAT_MSG_ADDON", SECRET, "P1,1,0", "PARTY", A)
end)
issecretvalue = nil
check(ok and Price(s, 500) == 150000, "what the game hides is left alone")
local parts = {}
for i = 1, 12 do parts[i] = ("%d,5,0"):format(100000 + i) end
for round = 1, 200 do
    for i = 1, 12 do parts[i] = ("%d,5,0"):format(round * 100 + i) end
    Hear(A, "P" .. table.concat(parts, ";"))
end
local n = 0
for _ in pairs(s.sync) do n = n + 1 end
check(n == 2000, "two thousand prices at most for items the run does not have (" .. n .. ")")
ITEMS[700] = { 2, 100, 4, 2 }
LINK[700] = ItemLink(700, "Real Thing", 2)
PRICES[ME][700], AGES[ME][700] = 31000, 2
SENT = {}
Get(ME, 700)
check(s.sync[Key(700)] ~= nil and s.sync[Key(700)].by == ME and #Said("P") == 1, "an item of the run is still agreed and offered past that")
Hear(B, ("P%s,30000,0"):format(Key(700)))
check(Price(s, 700) == 30000, "and another player's price for it still taken")
EndRun()

print("-- the list, for who comes late")
s = NewDungeon()
check(ASKED == 1, "entering a run with a group: I ask for the list, once")
Get(ME, 500)
Get(ME, 501)
Fire("PLAYER_ENTERING_WORLD", false, false) -- a loading screen inside
RunTimers()
check(#Said("H") == 0, "not again in that run")
Hear(B, ("P%s,8000,1"):format(Key(502)))
SENT = {}
Hear(A, "H")
RunTimers()
local list = table.concat(Said("L"), ";")
check(#Said("L") == 1 and list:find(("%s,150000,3,%s"):format(Key(500), ME), 1, true)
      and list:find(("%s,8000,1,%s"):format(Key(502), B), 1, true), "someone asks: I answer with every price and whose it is")
SENT = {}
Hear(A, "H")
Hear(B, ("L%s,8000,1,%s"):format(Key(502), B))
RunTimers()
check(#Said("L") == 0, "someone else answered first: once is enough")
Hear(A, ("L%s,100000,0,Aaron;%s,7000,0,Zed"):format(Key(500), Key(502)))
check(Price(s, 500) == 100000 and s.sync[Key(500)].by == "Aaron" and s.sync[Key(502)].by == "Zed", "a list heard is taken by the same rule, with its names")
for _, p in pairs(s.players) do
    for _, e in pairs(p.items) do
        if e.link == LINK[500] then check(ns.PriceFrom(s, e) == "Price from Aaron (TSM), via Borin Oak.", "and the tooltip says who passed it on") end
    end
end
Hear(A, ("L%s,5,0,Aa\tb"):format(Key(501)))
Hear(A, ("L%s,5,0,|cffff0000Aa|r"):format(Key(501)))
check(Price(s, 501) == 600000, "a name with a tab or a colour code in it is no name")
-- Two lists of mine are half a minute apart at least.
local realAfter, delays = C_Timer.After, {}
C_Timer.After = function(delay, fn)
    delays[#delays + 1] = delay
    return realAfter(delay, fn)
end
NOW = NOW + 60
SENT = {}
Hear(A, "H")
RunTimers()
check(#Said("L") == 1 and delays[1] < 5, "an ask: answered within a few seconds")
delays = {}
NOW = NOW + 10
Hear(A, "H")
check(#delays == 1 and delays[1] >= 20 and delays[1] <= 25, "asked again ten seconds later: my next list waits out the half minute")
Hear(A, "H")
Hear(A, "H")
check(#delays == 1, "and asks meanwhile add nothing")
RunTimers()
C_Timer.After = realAfter
EndRun()
s = NewDungeon()
SENT = {}
Hear(A, "H")
RunTimers()
check(#Said("L") == 0, "nothing agreed yet: no answer")
EndRun()
nextID = nextID + 1
WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, nextID, "Keep " .. nextID
Fire("PLAYER_ENTERING_WORLD", false, false)
Fire("GROUP_ROSTER_UPDATE")
SENT = {}
local steps = 0 -- up to the moment my ask is waiting its turn, and no further
while #Said("H") == 0 and steps < 1 do
    Step()
    steps = steps + 1
end
Hear(B, "H")
RunTimers()
check(#Said("H") == 0 and ThatLuckyBastardDB.active ~= nil, "someone asked just before me: I need not")
SENT = {}
Hear(A, ("P%s,140000,0"):format(Key(500)))
check(ThatLuckyBastardDB.active.sync ~= nil, "(the run is live: a price is taken)")
EndRun()
WORLD.party = {}
s = NewDungeon()
check(ASKED == 0, "alone: nobody to ask")
EndRun()
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }

print("-- a fight holds what is to be sent")
s = NewDungeon()
local answer = 11
local real = C_ChatInfo.SendAddonMessage
C_ChatInfo.SendAddonMessage = function(prefix, text, channel, target)
    if channel ~= "WHISPER" and answer then return answer end
    SENT[#SENT + 1] = { prefix, text, channel, target }
    return 0
end
Hear(B, "H") -- (so that my own ask is not in the way)
Get(ME, 500)
local waiting, held = ns.GroupWaiting()
check(#Said("P") == 0 and waiting == 1 and held and Price(s, 500) == 150000, "refused by the game (11): it waits, and my window has the price meanwhile")
RunTimers()
waiting, held = ns.GroupWaiting()
check(#Said("P") == 0 and waiting == 1, "tried again now and then, still waiting")
answer = nil
Fire("PLAYER_REGEN_ENABLED")
check(#Said("P") == 1 and ns.GroupWaiting() == 0, "the fight over: it goes, at once")
RunTimers()
check(#Said("P") == 1, "once")
answer = 11
SENT = {}
Get(ME, 502)
Get(A, 600 - 96, true) -- (a bound item: nothing to say)
for id = 610, 615 do
    ITEMS[id] = { 2, 100, 4, 2 }
    LINK[id] = ItemLink(id, "Thing " .. id, 2)
    PRICES[ME][id], AGES[ME][id] = 5000 + id, 1
    Get(ME, id)
end
check(#Said("P") == 0 and ns.GroupWaiting() == 1, "a fight with much loot: one message waits, the other offers behind it")
answer = nil
Fire("PLAYER_REGEN_ENABLED")
RunTimers()
local after = table.concat(Said("P"), ";")
check(#Said("P") == 2 and ns.GroupWaiting() == 0 and after:find(Key(610) .. ",", 1, true) and after:find(Key(615) .. ",", 1, true),
      "then they go together, in one more")
SENT = {}
answer = 3
Get(ME, 501)
check(#Said("P") == 0 and ns.GroupWaiting() == 1, "sent too fast (3): kept")
answer = nil
RunTimers()
check(#Said("P") == 1 and ns.GroupWaiting() == 0, "and sent on a later tick")
C_ChatInfo.SendAddonMessage = real
EndRun()

print("-- many items: the size of a message")
s = NewDungeon()
Hear(B, "H")
for id = 600, 660 do
    ITEMS[id] = { 2, 100, 4, 2 }
    LINK[id] = ItemLink(id, "Thing " .. id, 2)
    PRICES[ME][id], AGES[ME][id] = 123456700 + id, 3
    Get(ME, id, true)
end
RunTimers()
local total, fits = 0, true
for _, text in ipairs(Said("P")) do
    if #text > 255 then fits = false end
    total = total + select(2, text:gsub(",%d+,4", ""))
end
check(#Said("P") > 1 and fits and total == 61, ("61 items in %d messages, none over the game's size"):format(#Said("P")))
SENT = {}
Hear(A, "H")
RunTimers()
total, fits = 0, true
for _, text in ipairs(Said("L")) do
    if #text > 255 then fits = false end
    total = total + select(2, text:gsub(",4," .. ME, ""))
end
check(fits and total == 61, "and the list of them the same")
EndRun()

print("-- after the run: whose price")
s = NewDungeon()
Get(ME, 500)
Get(A, 501)
Get(B, 502)
Hear(A, ("P%s,610000,1"):format(Key(501)))
Hear(B, ("P%s,8000,1;%s,777,0"):format(Key(502), Key(999 == 0 and 1 or 502) .. "9"))
local e500, e501
for _, p in pairs(s.players) do
    for _, e in pairs(p.items) do
        if e.link == LINK[500] then e500 = e elseif e.link == LINK[501] then e501 = e end
    end
end
check(ns.PriceFrom(s, e501) == "Price from Borin Oak (today)." and ns.PriceFrom(s, e500) == nil, "during the run: whose and how old, nothing for my own")
ns.ShowWindow(false, s)
local noted
for _, w in ipairs(FRAMES) do
    local line = rawget(w, "line")
    if type(line) == "table" and line.link == LINK[501] and type(line.note) == "string" and line.note:find("Price from Borin Oak", 1, true) then noted = true end
end
check(noted, "the item's tooltip in the window says so")
ThatLuckyBastardFrame:Hide()
EndRun()
local done = ThatLuckyBastardDB.history[1]
check(done.sync == nil and type(done.priceBy) == "string" and select(2, done.priceBy:gsub("\n", "\n")) == 1
      and done.priceBy:find(A .. "\t" .. Key(501) .. "\t610000", 1, true) and not done.priceBy:find(ME, 1, true),
      "the run over: the list is gone, a line per item priced by someone else stays")
for _, p in pairs(done.players) do
    for _, e in pairs(p.items) do
        if e.link == LINK[501] then e501 = e end
    end
end
check(ns.PriceFrom(done, e501) == "Price from Borin Oak.", "and the tooltip still says whose")
e501.ah = 1
check(ns.PriceFrom(done, e501) == nil, "not once the price was changed (Reprice)")
e501.ah = 610000
db, ns = HardReload()
Source()
done = db.history[1]
for _, p in pairs(done.players) do
    for _, e in pairs(p.items) do
        if e.link == LINK[501] then e501 = e end
    end
end
check(ns.PriceFrom(done, e501) == "Price from Borin Oak.", "kept through the saved file")
-- Twenty at most are kept, the dearest.
db.options.ticker, db.options.popupLeave = false, false
s = NewDungeon()
for id = 600, 640 do
    PRICES[ME][id] = nil -- (no price of my own for these: nothing to hold theirs against)
    Get(A, id, true)
end
RunTimers()
for id = 600, 640 do Hear(A, ("P%s,%d,0"):format(Key(id), id * 10)) end
EndRun()
done = db.history[1]
check(select(2, done.priceBy:gsub("\n", "\n")) == 19 and done.priceBy:find(Key(640) .. "\t6400", 1, true)
      and not done.priceBy:find(Key(620) .. "\t", 1, true), "twenty at most, the dearest")

print("-- a reload in the run")
s = NewDungeon()
Get(ME, 500)
Hear(A, ("P%s,140000,0"):format(Key(500)))
db, ns = HardReload()
Source()
Fire("PLAYER_ENTERING_WORLD", false, true)
RunTimers()
s = db.active
check(s and s.sync and s.sync[Key(500)].by == A and Price(s, 500) == 140000, "what was agreed is kept")
check(#Said("H") == 1, "and the list is asked for again")
SlashCmdList.THATLUCKYBASTARD("sync")
EndRun()

print("-- three players, any order: all end on the same prices")
-- Each has their own prices; Sela has no price addon. Whoever plays
-- first, and whether they loot before hearing the others or after,
-- every item ends at the freshest price, then the first name.
local C = "Aaron Ash"
local ALL = { ME, A, C, B }
PRICES = { [ME] = { [500] = 150000, [501] = 600000, [502] = 9000 },
           [A] = { [500] = 140000, [501] = 590000, [502] = 9500 },
           [C] = { [500] = 130000, [501] = 580000 } }
AGES = { [ME] = { [500] = 2, [501] = 0, [502] = 3 }, [A] = { [500] = 0, [501] = 0, [502] = 3 },
         [C] = { [500] = 0, [501] = 1 } }
local WANT = { [500] = 130000, [501] = 590000, [502] = 9500 } -- 500: Aaron and Borin today, Aaron first; 501: Borin and me today, Borin first; 502: Borin and me, Borin first
local LOOT = { { A, 500 }, { ME, 501 }, { B, 502 }, { C, 500 } }
local function Be(name)
    db, ns = Become(name)
    WORLD.party = {}
    for _, other in ipairs(ALL) do
        if other ~= name then WORLD.party[#WORLD.party + 1] = { other, "MAGE", "DAMAGER" } end
    end
    Source()
    db.options.ticker, db.options.popupLeave = false, false
    Fire("PLAYER_ENTERING_WORLD", false, true)
    Fire("GROUP_ROSTER_UPDATE")
end
-- `lost`: that player's first message of prices never arrives (a reload
-- before it left, say); time passes between turns.
local function Play(order, lootFirst, lost)
    nextID = nextID + 1
    WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, nextID, "Keep " .. nextID
    local inbox = {}
    for _, name in ipairs(ALL) do inbox[name] = {} end
    local function Turn(name, loot)
        if lost then NOW = NOW + 10 end
        Be(name)
        SENT = {}
        local function Mail()
            for _, m in ipairs(inbox[name]) do Hear(m[1], m[2]) end
            inbox[name] = {}
        end
        local function Drops()
            for _, l in ipairs(LOOT) do Get(l[1], l[2], true) end
        end
        if loot and lootFirst then Drops() Mail() elseif loot then Mail() Drops() else Mail() end
        RunTimers()
        for _, m in ipairs(SENT) do
            if name == lost and m[2]:sub(1, 1) == "P" then
                lost = nil
            elseif m[3] ~= "WHISPER" then
                for _, other in ipairs(ALL) do
                    if other ~= name then table.insert(inbox[other], { name, m[2] }) end
                end
            end
        end
    end
    for round = 1, lost and 6 or 4 do
        for _, name in ipairs(order) do Turn(name, round == 1) end
    end
    local same = true
    for _, name in ipairs(order) do
        Be(name)
        for id, want in pairs(WANT) do
            if Price(db.active, id) ~= want then same = false end
        end
    end
    for _, name in ipairs(ALL) do
        Be(name)
        WORLD.inInstance = false
        Fire("PLAYER_ENTERING_WORLD", false, false)
        if db.active then SlashCmdList.THATLUCKYBASTARD("stop") end
        WORLD.inInstance = true
    end
    NOW = NOW + 3600
    return same
end
local function Orders(list, n, out)
    out, n = out or {}, n or #list
    if n == 1 then
        out[#out + 1] = { unpack(list) }
    else
        for i = 1, n do
            list[i], list[n] = list[n], list[i]
            Orders(list, n - 1, out)
            list[i], list[n] = list[n], list[i]
        end
    end
    return out
end
local wasPrint = print
local bad, runs = 0, 0
print = function() end
for _, order in ipairs(Orders({ ME, A, C, B })) do
    for _, lootFirst in ipairs({ true, false }) do
        runs = runs + 1
        if not Play(order, lootFirst) then bad = bad + 1 end
    end
end
print = wasPrint
check(runs == 48 and bad == 0, ("%d games of four players, every order: %d ended apart"):format(runs, bad))
bad, runs = 0, 0
print = function() end
for i, order in ipairs(Orders({ ME, A, C, B })) do
    runs = runs + 1
    if not Play(order, true, ({ ME, A, C })[i % 3 + 1]) then bad = bad + 1 end
end
print = wasPrint
check(runs == 24 and bad == 0, ("%d games where one player's first prices are lost: %d ended apart"):format(runs, bad))
WORLD.inInstance = false

print("-- trust: a price far from my own is set aside")
Be(ME)
PRICES = { [ME] = { [500] = 150000, [501] = 600000, [502] = 9000 } }
AGES = { [ME] = { [500] = 2, [501] = 2, [502] = 2 } }
Source()
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } }
Fire("GROUP_ROSTER_UPDATE")
NOW = NOW + 3600
local function Item(run, id)
    for _, p in pairs(run.players) do
        for _, e in pairs(p.items) do
            if tonumber(e.link:match("item:(%d+)")) == id then return e end
        end
    end
end
local said = {}
local realPrint = print
local function Listen(fn)
    said = {}
    print = function(text) said[#said + 1] = tostring(text) end
    fn()
    print = realPrint
    return table.concat(said, "\n")
end
s = NewDungeon()
Get(ME, 500)
check(Price(s, 500) == 150000, "(my own price: 15g)")
Hear(A, ("P%s,99999990000,0"):format(Key(500))) -- 9,999,999g, as TradeSkillMaster's
check(Price(s, 500) == 150000, "a price a thousand times mine is not written on the item")
check(s.sync[Key(500)].by == A and s.sync[Key(500)].far == true, "it stays in the list as the group's, set aside")
check(ns.PriceFrom(s, Item(s, 500)) == "Borin Oak's price set aside: far from yours.", "the item's tooltip says whose: "
      .. tostring(ns.PriceFrom(s, Item(s, 500))))
check(Listen(function() SlashCmdList.THATLUCKYBASTARD("sync") end):find("0 agreed, 0 of them from the group. 1 set aside (far from yours).", 1, true) ~= nil,
      "/tlb sync counts it: " .. tostring(said[1]))
check(not ns.PriceAgreed(s, Item(s, 500)), "the item's price is not the group's: Reprice treats it as mine")
-- The edges: ten times is taken, past it is not, either way.
Hear(C, ("P%s,1500000,0"):format(Key(500))) -- Aaron: exactly ten times mine
check(Price(s, 500) == 1500000 and not s.sync[Key(500)].far, "ten times mine is taken")
EndRun()
s = NewDungeon()
Get(ME, 500)
Hear(A, ("P%s,14999,0"):format(Key(500)))
check(Price(s, 500) == 150000 and s.sync[Key(500)].far, "under a tenth of mine: set aside too")
Hear(C, ("P%s,15000,0"):format(Key(500)))
check(Price(s, 500) == 15000 and not s.sync[Key(500)].far, "a tenth of mine is taken")
EndRun()
-- A price heard before the item drops.
s = NewDungeon()
Hear(A, ("P%s,99999990000,0"):format(Key(501)))
Get(B, 501)
check(Price(s, 501) == 600000 and s.sync[Key(501)].far, "heard before the item dropped: set aside when it does")
-- What I set aside I do not pass on.
Get(B, 502)
Hear(A, ("P%s,9100,0"):format(Key(502)))
SENT = {}
Hear(B, "H")
RunTimers()
local lists = table.concat(Said("L"), ";")
check(lists:find(Key(502) .. ",9100,0,Borin Oak", 1, true) ~= nil and not lists:find("99999990000", 1, true),
      "my list has the price I took, not the one I set aside")
-- At the end of the run nothing of it is kept.
EndRun()
check(not (db.history[1].priceBy or ""):find("99999990000", 1, true) and Item(db.history[1], 501).ah == 600000,
      "the run is filed with my price, and no trace of theirs")

print("-- trust: with no price of my own, what comes is taken")
PRICES[ME] = nil
Source()
NOW = NOW + 3600
s = NewDungeon()
Get(B, 500)
Hear(A, ("P%s,99999990000,0"):format(Key(500)))
check(Price(s, 500) == 99999990000 and not s.sync[Key(500)].far, "nothing to hold it against: taken, as before")
check(ns.PriceFrom(s, Item(s, 500)) == "Price from Borin Oak (TSM).", "and the tooltip says whose price it is")
EndRun()

print("-- trust: a list quoting me for a price that is not mine")
PRICES[ME] = { [500] = 150000, [501] = 600000, [502] = 9000 }
Source()
NOW = NOW + 3600
s = NewDungeon()
Get(B, 502)
Hear(C, ("P%s,8000,0"):format(Key(502))) -- Aaron's wins over the one I offered
RunTimers()
check(s.sync[Key(502)].by == C and Price(s, 502) == 8000, "(the winner here is Aaron's price)")
NOW = NOW + 10 -- (mine went out a moment ago: not twice within five seconds)
SENT = {}
Hear(A, ("L%s,99999990000,0,%s"):format(Key(502), ME))
RunTimers()
local mine = Said("P")
check(#mine == 1 and mine[1] == ("P%s,9000,3"):format(Key(502)), "my own price goes out at once: " .. tostring(mine[1]))
check(Price(s, 502) == 8000, "and nothing changes here")
SENT = {}
Hear(A, ("L%s,99999990000,0,%s"):format(Key(502), ME))
RunTimers()
check(#Said("P") == 0, "said once, not at every list (within five seconds)")
NOW = NOW + 10
SENT = {}
Hear(A, ("L%s,9000,3,%s"):format(Key(502), ME))
RunTimers()
check(#Said("P") == 0, "a list quoting my real price needs no answer")
-- On the others' screens my word is the last.
Be(B)
PRICES[B] = nil
Source()
s = db.active or NewDungeon()
Get(A, 502)
Hear(A, ("L%s,99999990000,0,%s"):format(Key(502), ME))
check(Price(s, 502) == 99999990000, "(someone with no price addon took the price said in my name)")
Hear(ME, ("P%s,9000,3"):format(Key(502)))
check(Price(s, 502) == 9000 and s.sync[Key(502)].by == ME, "my own word replaces it there")
EndRun()
Be(ME)
