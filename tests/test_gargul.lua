-- Gargul awards (Gargul.lua): an item awarded with Gargul counts for who
-- got it. With Gargul on this side its events are read (a stand-in here);
-- without it, its award line in group chat. One copy per award, given as
-- Split with gives; nothing when the winner looted it themself just then,
-- is not in the run, or it went to disenchanting; a change or an undo in
-- Gargul is followed; a copy changed by hand is left alone; loot handed
-- out after the run still lands on it for four hours. Reading only:
-- nothing is ever sent.
local ns = NS
local function check(ok, what)
    print((ok and "  ok    " or "  FAIL  ") .. what)
    if not ok then FAILED = (FAILED or 0) + 1 end
end

ITEMS[600] = { 4, 500000, 4, 2 } -- an epic
ITEMS[601] = { 3, 90000, 4, 2 }  -- a blue
ITEMS[602] = { 1, 4000, 7, 0 }   -- cloth
ITEMS[603] = { 3, 70000, 4, 2 }  -- another blue
local LINK = { [600] = ItemLink(600, "Crown of Odds", 4), [601] = ItemLink(601, "Blue Blade", 3),
               [602] = ItemLink(602, "Silk Cloth", 1), [603] = ItemLink(603, "Tin Ring", 3) }
local ME, ML, W1, W2, OUT = WORLD.me, "Borin Oak", "Sela Marrow", "Tavi Reed", "Kell Ansgar"

Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
local db = ThatLuckyBastardDB
db.options.ticker, db.options.popupLeave, db.options.bets = false, false, false
WORLD.party = { { ML, "WARRIOR", "TANK" }, { W1, "MAGE", "DAMAGER" }, { W2, "ROGUE", "DAMAGER" } }

local nextID = 8200
local function NewDungeon()
    nextID = nextID + 1
    WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, nextID, "Keep " .. nextID
    Fire("PLAYER_ENTERING_WORLD", false, false)
    Fire("GROUP_ROSTER_UPDATE")
    RunTimers()
    return ThatLuckyBastardDB.active
end
-- Out of the dungeon, the run filed, and `gap` seconds on (five hours
-- unless said: out of reach of a late award).
local function EndRun(gap)
    WORLD.inInstance = false
    Fire("PLAYER_ENTERING_WORLD", false, false)
    if ThatLuckyBastardDB.active then SlashCmdList.THATLUCKYBASTARD("stop") end
    RunTimers()
    NOW = NOW + (gap or 5 * 3600)
end
local function Get(who, id, n)
    local link = LINK[id]
    if who == ME then
        Loot(n and ("You receive loot: %sx%d."):format(link, n) or ("You receive loot: %s."):format(link))
    else
        Loot(n and ("%s receives loot: %sx%d."):format(who, link, n) or ("%s receives loot: %s."):format(who, link))
    end
end
-- A player's entries of an item, by key: the first line, then "#2"...
local function Entries(s, who, id)
    local list = {}
    for key, e in pairs(s.players[who] and s.players[who].items or {}) do
        if tonumber(ns.ItemKey(e)) == id then list[#list + 1] = { key = key, e = e } end
    end
    table.sort(list, function(a, b) return a.key < b.key end)
    return list
end
local function One(s, who, id) return Entries(s, who, id)[1].e end
local function To(e) return e.split and table.concat(e.split, ",") or nil end
local function P(s, who)
    for _, p in ipairs(ns.Summarize(s).players) do
        if p.name == who then return p end
    end
end
local function Worth(s, who) return P(s, who).market end
-- How many copies of an item a player's lines hold, and how many lines.
local function Held(s, who, id)
    local n, rows = 0, 0
    for _, x in ipairs(Entries(s, who, id)) do n, rows = n + x.e.count, rows + 1 end
    return n, rows
end
-- The pickups the log holds for an item: copies in all, and by entry id.
local function Logged(s, id)
    local byId, all = {}, 0
    for _, p in pairs(s.players) do
        for _, e in pairs(p.items) do
            if tonumber(ns.ItemKey(e)) == id and e.id then byId[e.id] = 0 end
        end
    end
    for _, text in ipairs(s.log or {}) do
        local entry, count = text:match("^%d+:%d+:(%d+):(%d+)$")
        entry, count = tonumber(entry), tonumber(count)
        if byId[entry] then byId[entry], all = byId[entry] + count, all + count end
    end
    return all, byId
end
local function Report() return ns.GargulReport() end

-- Gargul's award line, as its awarder's game posts it.
local function Line(id, to, rest)
    return "{rt3} Gargul : " .. LINK[id] .. " was awarded to " .. to .. (rest or ". Congrats!")
end
local function Say(text, sender, event) Fire(event or "CHAT_MSG_RAID", text, sender or ML) end

----------------------------------------------------------------------
print("==== without Gargul: its award line in group chat ====")
check(ns.OPTION_DEFAULTS.gargul == true and db.options.gargul == true, "the option is on as installed")
check(Report() == "Gargul: not installed, 0 award lines read." and ns.ReportText():find(Report(), 1, true),
      "the report says Gargul is not here: " .. Report())

local s = NewDungeon()
Get(ML, 600)
Get(ME, 602)
check(Worth(s, ML) == 500000 and Worth(s, W1) == 0, "the master looter picked the epic up: it counts for him")
RunTimers()
local sent = #SENT
Say(Line(600, W1))
check(To(One(s, ML, 600)) == nil, "the line is read, and waits a moment: nothing yet")
RunTimers()
local crown = One(s, ML, 600)
check(To(crown) == W1 and Worth(s, W1) == 500000 and Worth(s, ML) == 0, "then the epic counts for who it was awarded to")
local away, from
for _, e in ipairs(P(s, ML).all.items) do if ns.RealEntry(e) == crown then away = e.away end end
for _, e in ipairs(P(s, W1).all.items) do if ns.RealEntry(e) == crown then from = e.from end end
check(away == true and from == ML, "as Split with gives: given on the looter's list, from him on the winner's")
check(s.gargul == nil, "a line has no number to it: nothing is noted on the run")
check(#SENT == sent and #CHAT_SENT == 0, "reading only: nothing was sent, in chat or hidden")
check(Report() == "Gargul: not installed, 1 award line read.", "the report counts the line")

Get(ML, 601)
Say(Line(601, W2, " for 50 points. Congrats! " .. W2 .. " now has +1"), "Borin-Oak", "CHAT_MSG_RAID_WARNING")
RunTimers()
check(To(One(s, ML, 601)) == W2, "its points wording, as a raid warning, from First-Last: read the same")
Get(ML, 603)
Say(Line(603, W1, " for 1,250g. Congrats! (LC votes: 3)"), ML, "CHAT_MSG_PARTY_LEADER")
RunTimers()
check(To(One(s, ML, 603)) == W1, "and its gold wording, from the party's leader")
check(Report() == "Gargul: not installed, 3 award lines read.", "and the two after it")
EndRun()

s = NewDungeon()
Get(ML, 600)
Get(ML, 601)
Say(Line(600, W1), OUT)
RunTimers()
check(To(One(s, ML, 600)) == nil, "a line from someone who is not in the run does nothing")
Say(LINK[600] .. " was awarded to " .. W1 .. ". Congrats!")
RunTimers()
check(To(One(s, ML, 600)) == nil, "nor a line that does not name Gargul")
Say("Gargul : was awarded to " .. W1 .. ". Congrats! " .. LINK[600])
RunTimers()
check(To(One(s, ML, 600)) == nil, "nor one whose words come before its item")
Say(LINK[600] .. " was awarded to " .. W1 .. ". Congrats! Thanks, Gargul")
RunTimers()
check(To(One(s, ML, 600)) == nil, "nor one that names Gargul after it")
Say(Line(600, OUT))
RunTimers()
check(To(One(s, ML, 600)) == nil, "nor one for a winner who is not in the run")
Say("{rt3} Gargul : You have 10 seconds to roll on " .. LINK[600])
Say(Line(600, W1, ", well done"))
Say(Line(600, W1, ". Well done!"))
RunTimers()
check(To(One(s, ML, 600)) == nil, "its other lines, and a line cut short, are let pass")
local hidden = {}
issecretvalue = function(v) return v == hidden end
Say(hidden, ML)
Say(Line(600, W1), hidden)
issecretvalue = nil
RunTimers()
check(To(One(s, ML, 600)) == nil, "a line the game hides from addons is let pass too")
local counted = Report()
db.options.gargul = false
Say(Line(600, W1))
RunTimers()
check(To(One(s, ML, 600)) == nil and Report() == counted, "with the option off no line is read")
db.options.gargul = true

SlashCmdList.THATLUCKYBASTARD("capture")
Say(Line(600, W1))
Say("{rt3} Gargul : You have 10 seconds to roll on " .. LINK[601])
Say("anyone for " .. LINK[601] .. "?")
RunTimers()
local kept = 0
for _, line in ipairs(db.capture) do
    if line:find(" GARGUL ", 1, true) and line:find("Gargul :", 1, true) then kept = kept + 1 end
end
check(kept == 2 and #db.capture == 2, "/tlb capture keeps Gargul's lines, and no other chat")
SlashCmdList.THATLUCKYBASTARD("capture")
check(To(One(s, ML, 600)) == W1, "(and that line gave the epic)")
EndRun()

----------------------------------------------------------------------
print("==== with Gargul: its events ====")
-- A stand-in for Gargul's open table: its version and its event list,
-- which runs each listener where an error is silent, as Gargul does.
local LISTENERS, JOINED = {}, 0
local function StandIn()
    LISTENERS, JOINED = {}, 0
    Gargul = { version = "9.0.1", Events = {} }
    function Gargul.Events:register(id, event, fn)
        LISTENERS[event] = LISTENERS[event] or {}
        LISTENERS[event][id] = fn
        JOINED = JOINED + 1
        return true
    end
end
local function Tell(event, award)
    for _, fn in pairs(LISTENERS[event] or {}) do pcall(fn, event, award) end
end
local sums = 0
local function Award(id, to, by, sum)
    sums = sums + 1
    sum = sum or ("sum" .. sums)
    Tell("GL.ITEM_AWARDED", { itemID = id, awardedTo = to, awardedBy = by or ML, checksum = sum, timestamp = NOW })
    return sum
end
local function Edit(id, to, sum) Tell("GL.ITEM_AWARD_EDITED", { itemID = id, awardedTo = to, awardedBy = ML, checksum = sum }) end
local function Undo(id, to, sum) Tell("GL.ITEM_UNAWARDED", { itemID = id, awardedTo = to, awardedBy = ML, checksum = sum }) end

Gargul = { version = "9.0.1" }
Fire("ADDON_LOADED", "Gargul")
check(Report() == "Gargul: 9.0.1, its events could not be joined.", "a Gargul without its event list: said in the report")
StandIn()
Fire("ADDON_LOADED", "SomethingElse")
check(next(LISTENERS) == nil, "another addon loading joins nothing")
Fire("ADDON_LOADED", "Gargul")
check(LISTENERS["GL.ITEM_AWARDED"] and LISTENERS["GL.ITEM_AWARDED"].ThatLuckyBastardAwarded
      and LISTENERS["GL.ITEM_AWARD_EDITED"] and LISTENERS["GL.ITEM_AWARD_EDITED"].ThatLuckyBastardEdited
      and LISTENERS["GL.ITEM_UNAWARDED"] and LISTENERS["GL.ITEM_UNAWARDED"].ThatLuckyBastardUnawarded,
      "Gargul loading after us: its three events are joined, under our name")
Fire("ADDON_LOADED", "Gargul")
check(JOINED == 3, "once: told again that it loaded, nothing is joined twice")
check(Report() == "Gargul: 9.0.1, 0 awards read." and ns.ReportText():find(Report(), 1, true),
      "the report names its version: " .. Report())

s = NewDungeon()
Get(ML, 600)
RunTimers()
sent = #SENT
local c1 = Award(600, W1)
check(To(One(s, ML, 600)) == nil, "an award waits a moment: nothing yet")
RunTimers()
crown = One(s, ML, 600)
check(To(crown) == W1 and Worth(s, W1) == 500000 and Worth(s, ML) == 0, "then the epic counts for the winner")
check(s.gargul and s.gargul[c1] == crown.id, "and the run notes which award gave it")
check(Report() == "Gargul: 9.0.1, 1 award read.", "the report counts it")
Get(ML, 603)
local ring = One(s, ML, 603)
local function Row(e)
    for _, w in ipairs(FRAMES) do
        local line = rawget(w, "line")
        if type(line) == "table" and line.e and ns.RealEntry(line.e) == e and line.e.away and w:IsShown() then return line end
    end
end
ns.ShowRun(s)
RunTimers()
check(Row(ring) == nil, "(the window is open on the run: the ring is the looter's)")
Award(603, W2)
RunTimers()
check(Row(ring) ~= nil and Row(ring).dim == true, "the open window shows it given, at once")
ThatLuckyBastardFrame:Hide()
check(#SENT == sent and #CHAT_SENT == 0, "nothing was sent")
check(Report() == "Gargul: 9.0.1, 2 awards read.", "the report counts them")
Award(600, W2, ML, c1)
RunTimers()
check(To(crown) == W1 and Report() == "Gargul: 9.0.1, 2 awards read.", "the same award told twice counts once")
Say(Line(600, W2))
Get(ML, 601)
Say(Line(601, W2))
RunTimers()
check(To(One(s, ML, 601)) == nil, "with Gargul here its chat lines are not read: no award counts twice")
EndRun()

print("==== one copy per award ====")
s = NewDungeon()
Get(ML, 602, 3)
local cloth = One(s, ML, 602)
local all0 = Logged(s, 602)
Award(602, W1)
RunTimers()
local rows = Entries(s, ML, 602)
check(#rows == 2 and rows[1].e == cloth and cloth.count == 2 and To(cloth) == nil
      and rows[2].key:find("#2", 1, true) and rows[2].e.count == 1 and To(rows[2].e) == W1,
      "of three cloths one is taken into a line of its own, and given")
check(Worth(s, W1) == 4000 and Worth(s, ML) == 8000, "one cloth's worth with the winner, two with the looter")
local all1, by1 = Logged(s, 602)
check(all0 == 3 and all1 == 3 and by1[cloth.id] == 2 and by1[rows[2].e.id] == 1,
      "the timeline follows the copy: three logged still, one of them the winner's")
check(rows[2].e.id ~= cloth.id and rows[2].e.id > cloth.id, "the new line has a number of its own")
Get(ML, 603)
check(One(s, ML, 603).id > rows[2].e.id, "which the next thing looted does not take")
Award(602, W2)
RunTimers()
rows = Entries(s, ML, 602)
check(#rows == 3 and cloth.count == 1 and To(rows[3].e) == W2 and Worth(s, W2) == 4000, "the next award takes the next one")
Award(602, W1)
RunTimers()
rows = Entries(s, ML, 602)
check(#rows == 3 and To(cloth) == W1 and Worth(s, W1) == 8000 and Worth(s, ML) == 70000,
      "the last copy is given as it is: no line is made for it")
local all2 = Logged(s, 602)
Award(602, W2)
RunTimers()
check(Worth(s, W2) == 4000 and all2 == 3, "with no copy left an award gives nothing")
EndRun()

s = NewDungeon()
Get(ML, 602)
Get(ML, 602)
Get(ML, 602)
cloth = One(s, ML, 602)
local lines0 = #s.log
Award(602, W1)
RunTimers()
rows = Entries(s, ML, 602)
local allA, byA = Logged(s, 602)
check(#s.log == lines0 and allA == 3 and byA[cloth.id] == 2 and byA[rows[2].e.id] == 1,
      "looted one at a time: the last pickup logged becomes the winner's, no line added")
Get(ML, 603, 2)
for _ = #s.log + 1, 10000 do s.log[#s.log + 1] = s.log[1] end
Award(603, W1)
RunTimers()
check(#s.log == 10000 and #Entries(s, ML, 603) == 2 and Worth(s, W1) == 74000,
      "a log that is full takes no line more: the copy is given all the same")
s.log = { s.log[1], s.log[2], s.log[3] }
EndRun()

print("==== ignored copies, and wins on a roll ====")
s = NewDungeon()
Get(ML, 602, 3)
cloth = One(s, ML, 602)
ns.SetIgnored(cloth, 1)
cloth.need, cloth.greed = 1, 1
Award(602, W1)
RunTimers()
rows = Entries(s, ML, 602)
check(rows[2].e.ignored == nil and cloth.count == 2 and cloth.ignored == 1 and Worth(s, W1) == 4000,
      "a copy that counts is the one taken; the ignored one stays behind")
check(cloth.need == 1 and cloth.greed == 1 and rows[2].e.need == nil and rows[2].e.greed == nil,
      "two wins fit the two copies left: they stay with them")
Award(602, W2)
RunTimers()
rows = Entries(s, ML, 602)
check(cloth.count == 1 and cloth.ignored == true and rows[3].e.ignored == nil and Worth(s, W2) == 4000,
      "the next takes the other that counts: what is left is the ignored one")
check((cloth.need or 0) + (cloth.greed or 0) == 1 and (rows[3].e.need or 0) + (rows[3].e.greed or 0) == 1,
      "and one win goes with it, as one copy cannot hold two")
Get(ML, 603, 2)
ns.SetIgnored(One(s, ML, 603), 2)
Award(603, W1)
RunTimers()
rows = Entries(s, ML, 603)
check(#rows == 2 and rows[2].e.ignored == true and To(rows[2].e) == W1 and Worth(s, W1) == 4000,
      "every copy ignored: the one given is ignored too, worth nothing")
EndRun()

print("==== handed out from the corpse ====")
s = NewDungeon()
Get(ML, 601)
NOW = NOW + 60
Get(W1, 601)
NOW = NOW + 3
local own1 = Award(601, W1)
RunTimers()
check(To(One(s, ML, 601)) == nil and Worth(s, W1) == 90000 and Worth(s, ML) == 90000,
      "the winner looted it themself three seconds before: that is the award, the looter's copy stays")
Edit(601, W2, own1)
RunTimers()
check(To(One(s, ML, 601)) == nil, "a change to that award gives nothing either: it was their own pickup")
NOW = NOW + 60
Award(601, W2)
Get(W2, 601)
RunTimers()
check(To(One(s, ML, 601)) == nil and Worth(s, W2) == 90000, "the loot line coming a moment after the award: the same")
Award(601, W2)
RunTimers()
check(To(One(s, ML, 601)) == W2 and Worth(s, W2) == 180000,
      "one pickup stands for one award: a second award right after gives the looter's copy")
EndRun()

s = NewDungeon()
Get(ML, 601)
Get(W1, 601)
NOW = NOW + 11
Award(601, W1)
RunTimers()
check(To(One(s, ML, 601)) == W1 and Worth(s, W1) == 180000, "looted eleven seconds before: not the award, the awarder's copy is given")
EndRun()

print("==== which copy ====")
s = NewDungeon()
Get(W2, 601)
Get(ML, 601)
NOW = NOW + 60
Award(601, W1)
RunTimers()
check(To(One(s, ML, 601)) == W1 and To(One(s, W2, 601)) == nil, "the awarder's copy first, though another holds one too")
Award(601, W1)
RunTimers()
check(To(One(s, W2, 601)) == W1 and Worth(s, W1) == 180000, "with none of his left, anyone's")
Get(W2, 603)
Get(W1, 603)
NOW = NOW + 60
Award(603, W1)
RunTimers()
check(To(One(s, W2, 603)) == nil and Worth(s, W1) == 250000,
      "the winner holds one already and the awarder none: it is theirs, nobody else's is taken")
Get(ME, 600)
NOW = NOW + 5
Get(W2, 600)
NOW = NOW + 60
Award(600, W1, OUT)
RunTimers()
check(To(One(s, W2, 600)) == W1 and To(One(s, ME, 600)) == nil, "an awarder not in the run: the copy looted last")
Get(ME, 602)
Get(W2, 602)
NOW = NOW + 60
Award(602, W1, OUT)
RunTimers()
check(To(One(s, ME, 602)) == W1 and To(One(s, W2, 602)) == nil, "looted at the same moment: the one filed first")
EndRun()

print("==== nothing to do ====")
s = NewDungeon()
Get(ML, 600)
Get(ML, 601)
local out = Award(600, OUT)
RunTimers()
check(To(One(s, ML, 600)) == nil, "the winner is not in the run: it stays with its looter")
Edit(600, W1, out)
RunTimers()
check(To(One(s, ML, 600)) == W1, "the award changed to a player of the run: now it is given")
Undo(600, W1, out)
check(To(One(s, ML, 600)) == nil, "(and undone)")
out = Award(600, OUT)
RunTimers()
Undo(600, OUT, out)
Edit(600, W1, out)
RunTimers()
check(To(One(s, ML, 600)) == nil, "an award that gave nothing and was undone: a late change to it gives nothing")
local de = Award(600, "||de||")
RunTimers()
check(To(One(s, ML, 600)) == nil and Worth(s, ML) == 590000, "awarded for disenchanting: it stays with its looter")
Edit(600, "||de||", de)
RunTimers()
check(To(One(s, ML, 600)) == nil, "changed to disenchanting again: still nothing")
Award(603, W1)
RunTimers()
check(Worth(s, W1) == 0 and s.gargul == nil, "an item the run does not hold: nothing")
ns.SetSplit(s, One(s, ML, 601), ML, { ML, W2 })
Award(601, W1)
RunTimers()
check(To(One(s, ML, 601)) == ML .. "," .. W2 and Worth(s, W1) == 0, "a copy split by hand is never touched")
Tell("GL.ITEM_AWARDED", nil)
Tell("GL.ITEM_AWARDED", { itemID = 600 })
Tell("GL.ITEM_AWARDED", { awardedTo = W1, checksum = "none" })
Tell("GL.ITEM_AWARD_EDITED", nil)
Tell("GL.ITEM_AWARD_EDITED", { itemID = 600, awardedTo = W1 })
Tell("GL.ITEM_UNAWARDED")
Tell("GL.ITEM_UNAWARDED", { itemID = 600 })
RunTimers()
check(To(One(s, ML, 600)) == nil and db.errors == nil, "an award that lacks its item, its winner or its number is let pass, with no fault")
Tell("GL.ITEM_AWARDED", { itemLink = "item:600::::::::", awardedTo = W1, awardedBy = ML, checksum = "bylink" })
RunTimers()
check(To(One(s, ML, 600)) == W1, "an award with a link and no item number: the link says which item")
db.options.gargul = false
Get(ML, 603)
local off = Award(603, W1)
Edit(600, W2, "bylink")
Undo(600, W1, "bylink")
RunTimers()
check(To(One(s, ML, 603)) == nil and To(One(s, ML, 600)) == W1, "with the option off no award is read; what was given stays")
db.options.gargul = true
Edit(603, W1, off)
RunTimers()
check(To(One(s, ML, 603)) == nil, "(and what went unread is not made up for by a later change)")
EndRun()

print("==== names ====")
s = NewDungeon()
Get(ML, 600)
Get(ML, 601)
Get(ML, 603)
Award(600, "Sela-Marrow", "Borin-Oak")
RunTimers()
check(To(One(s, ML, 600)) == W1, "First-Last is read as First Last")
Award(601, "SELA MARROW", "borin oak")
RunTimers()
check(To(One(s, ML, 601)) == W1, "capitals aside")
Get("tavi reed", 602)
Award(603, "TAVI REED")
RunTimers()
check(To(One(s, ML, 603)) == nil, "a name two players answer to, capitals aside, is nobody's")
Award(603, "tavi reed")
RunTimers()
check(To(One(s, ML, 603)) == "tavi reed", "written as one of them, it is theirs")
EndRun()

print("==== changed, or undone, in Gargul ====")
s = NewDungeon()
Get(ML, 600)
Get(ML, 602, 3)
local a = Award(600, W1)
RunTimers()
crown = One(s, ML, 600)
Edit(600, W2, a)
check(To(crown) == W2 and Worth(s, W2) == 500000 and Worth(s, W1) == 0 and s.gargul[a] == crown.id,
      "the award changed to another winner: the item follows")
Edit(600, OUT, a)
check(To(crown) == nil and Worth(s, ML) == 512000 and s.gargul == nil, "changed to someone not in the run: back with its looter")
Edit(600, W1, a)
RunTimers()
check(To(crown) == W1 and s.gargul[a] == crown.id, "and changed again to a player of it: given again")
Edit(600, ML, a)
check(To(crown) == nil and s.gargul == nil, "changed to its own looter: his again")
Edit(600, W1, a)
RunTimers()
Undo(600, W1, a)
check(To(crown) == nil and Worth(s, ML) == 512000 and Worth(s, W1) == 0 and s.gargul == nil, "undone: back with its looter")
Undo(600, W1, a)
Edit(600, W2, a)
RunTimers()
check(To(crown) == nil, "an award undone is over: a late change to it gives nothing")

local b = Award(602, W1)
RunTimers()
cloth = One(s, ML, 602)
rows = Entries(s, ML, 602)
check(#rows == 2 and cloth.count == 2 and To(rows[2].e) == W1, "(a cloth of three, given)")
Undo(602, W1, b)
rows = Entries(s, ML, 602)
local all3, by3 = Logged(s, 602)
check(#rows == 1 and cloth.count == 3 and To(cloth) == nil and Worth(s, ML) == 512000,
      "undone: the copy joins the others again, one line of three")
check(all3 == 3 and by3[cloth.id] == 3, "and the timeline has them as before")
ns.SetIgnored(cloth, 1)
b = Award(602, W1)
RunTimers()
rows = Entries(s, ML, 602)
rows[2].e.vendor = 4001
Undo(602, W1, b)
rows = Entries(s, ML, 602)
check(#rows == 2 and To(rows[2].e) == nil and cloth.count == 2, "priced otherwise meanwhile, the copy stays a line of its own")
rows[2].e.vendor = 4000

Get(ML, 603, 2)
local ring2 = One(s, ML, 603)
b = Award(603, W1)
RunTimers()
ns.SetSplit(s, ring2, ML, { ML, W2 })
Undo(603, W1, b)
rows = Entries(s, ML, 603)
check(#rows == 2 and ring2.count == 1 and To(rows[2].e) == nil, "the line it came from split by hand meanwhile: it stays apart")

local early = Award(600, W1)
Edit(600, W2, early)
RunTimers()
check(To(crown) == W2 and Worth(s, W1) == 0, "changed before it was settled: settled as it then is")
Undo(600, W2, early)
early = Award(600, W1)
Undo(600, W1, early)
RunTimers()
check(To(crown) == nil, "undone before it was settled: nothing is given")
early = Award(600, W1)
Edit(600, "||de||", early)
RunTimers()
check(To(crown) == nil, "changed to disenchanting before it was settled: nothing either")
EndRun()

print("==== undone: ignored copies and wins come back ====")
s = NewDungeon()
Get(ML, 602, 3)
cloth = One(s, ML, 602)
ns.SetIgnored(cloth, 2)
cloth.need, cloth.greed = 2, 1
b = Award(602, W1)
RunTimers()
rows = Entries(s, ML, 602)
check(cloth.count == 2 and cloth.ignored == true and rows[2].e.ignored == nil
      and (rows[2].e.need or 0) + (rows[2].e.greed or 0) == 1, "(the one cloth that counts is given, a win with it)")
Undo(602, W1, b)
check(#Entries(s, ML, 602) == 1 and cloth.count == 3 and cloth.ignored == 2 and cloth.need == 2 and cloth.greed == 1,
      "undone: three cloths, two ignored, three wins, as before")
Get(ML, 603, 2)
ns.SetIgnored(One(s, ML, 603), 2)
b = Award(603, W1)
RunTimers()
Undo(603, W1, b)
check(#Entries(s, ML, 603) == 1 and One(s, ML, 603).count == 2 and One(s, ML, 603).ignored == true,
      "every copy ignored, given and undone: every copy ignored still")
EndRun()

print("==== a change by hand makes it the player's ====")
s = NewDungeon()
Get(ML, 600)
Get(ML, 601)
a = Award(600, W1)
local other = Award(601, W1)
RunTimers()
crown = One(s, ML, 600)
ns.ShowRun(s)
ns.ShowItemMenu(s, crown)
local everyone
for _, w in ipairs(FRAMES) do
    local t = rawget(w, "text")
    if rawget(w, "onClick") ~= nil and type(t) == "table" and w:IsShown() and t.__text == "Everyone" then everyone = w end
end
everyone.onClick()
check(#crown.split == 4 and s.gargul[a] == nil, "split with everyone from the item's menu: the award is done with")
check(s.gargul[other] == One(s, ML, 601).id, "the run's other award is still noted")
Edit(600, W2, a)
RunTimers()
check(#crown.split == 4, "a change in Gargul no longer moves it")
Undo(600, W2, a)
check(#crown.split == 4, "nor does its undoing")
Edit(601, W2, other)
check(To(One(s, ML, 601)) == W2, "and the other award is followed as before")
ThatLuckyBastardItemMenu:Hide()
ThatLuckyBastardFrame:Hide()
EndRun()

print("==== loot handed out after the run ====")
local old = NewDungeon()
Get(ML, 600)
Get(ML, 601)
EndRun(3600)
check(db.active == nil and db.history[1] == old, "(the run is over, an hour ago)")
a = Award(600, W1)
RunTimers()
check(To(One(old, ML, 600)) == W1 and old.gargul[a] == One(old, ML, 600).id and Worth(old, W1) == 500000,
      "an award an hour after the run lands on it")
local new = NewDungeon()
Get(W2, 602)
Award(601, W2)
RunTimers()
check(To(One(old, ML, 601)) == W2, "in another run by then, which does not hold the item: on the run before still")
Get(ML, 600)
Award(600, W2)
RunTimers()
check(To(One(new, ML, 600)) == W2 and To(One(old, ML, 600)) == W1, "an item the run going on holds is settled there")
Award(600, W1)
RunTimers()
check(Worth(new, W1) == 0 and Worth(old, W1) == 500000, "and nowhere else, even with no copy of it left to give")
Edit(600, W2, a)
check(To(One(old, ML, 600)) == W2, "a change to an award is followed into the run it landed on")
Undo(600, W2, a)
check(To(One(old, ML, 600)) == nil and old.gargul[a] == nil and next(old.gargul) ~= nil,
      "and so is its undoing (the run's other award stays noted)")
EndRun()

local behind = NewDungeon()
Get(ML, 603)
EndRun(1800)
local front = NewDungeon()
Get(ML, 603)
Award(603, W1)
RunTimers()
Award(603, W2)
RunTimers()
check(To(One(front, ML, 603)) == W1 and To(One(behind, ML, 603)) == nil,
      "the run going on holds the item, with no copy left: the award does not go looking in the run before")
EndRun(1800)
local owned = NewDungeon()
Get(W2, 603)
EndRun(1800)
Award(603, W2)
RunTimers()
check(To(One(behind, ML, 603)) == nil, "the latest run that holds it, where the winner has one already: no older run is tried")
NOW = NOW + 5 * 3600

local past = NewDungeon()
Get(ML, 603)
EndRun(4 * 3600 + 60)
Award(603, W1)
RunTimers()
check(To(One(past, ML, 603)) == nil, "four hours and a minute after the run: too late")
local near = NewDungeon()
Get(ML, 603)
EndRun(4 * 3600 - 60)
near.sharedBy = "Someone Else"
Award(603, W1)
RunTimers()
near.sharedBy, near.shareId = nil, "abc"
Award(603, W1)
RunTimers()
near.shareId, near.example = nil, true
Award(603, W1)
RunTimers()
near.example = nil
check(To(One(near, ML, 603)) == nil, "never on a run shared with you, nor on an example")
Award(603, OUT)
RunTimers()
Award(603, W1)
RunTimers()
check(To(One(near, ML, 603)) == W1 and To(One(past, ML, 603)) == nil, "a minute short of four hours: it lands, on that run and no older one")
NOW = NOW + 5 * 3600

print("==== a fault of ours is not silent ====")
s = NewDungeon()
Get(ML, 600)
local faults = {}
ERROR_HANDLER = function(err) faults[#faults + 1] = tostring(err) end
local After = ns.After
ns.After = function() error("gargul test fault") end
Award(600, W1)
ns.After = After
RunTimers()
local noted
for _, f in ipairs(db.errors or {}) do
    if f.w == "gargul" and tostring(f.e):find("gargul test fault", 1, true) then noted = f end
end
check(noted ~= nil and #faults == 1 and faults[1]:find("gargul test fault", 1, true),
      "a fault in our listener is kept for the report and handed to the game, though Gargul hides it")
check(To(One(s, ML, 600)) == nil, "(and that award gave nothing)")
ns.After = function() error("gargul line fault") end
ns.GargulReport() -- (still answers)
ns.After = After
ERROR_HANDLER = function(err) error(err, 0) end
db.errors = nil
EndRun()

print("==== after a reload ====")
s = NewDungeon()
Get(ML, 600)
Get(ML, 602, 2)
a = Award(600, W1)
b = Award(602, W2)
RunTimers()
EndRun(600)
local stored = db.history[1]
check(stored == s and To(One(s, ML, 600)) == W1, "(a run with two awards, over ten minutes ago)")
StandIn()
db, ns = HardReload()
check(db.packFails == nil and ns.IsPacked(db.history[1]), "a run with awards on it is saved packed, like any other")
check(LISTENERS["GL.ITEM_AWARDED"] and LISTENERS["GL.ITEM_AWARDED"].ThatLuckyBastardAwarded ~= nil,
      "Gargul loaded before us: joined at login")
check(ns.GargulReport() == "Gargul: 9.0.1, 0 awards read.", "the count starts again")
Edit(600, W2, a)
s = db.history[1]
check(not ns.IsPacked(s) and To(One(s, ML, 600)) == W2 and s.gargul[a] == One(s, ML, 600).id,
      "a change in Gargul still finds the copy it gave, in a run not read since the login")
Undo(602, W2, b)
check(Held(s, ML, 602) == 2 and select(2, Held(s, ML, 602)) == 1 and s.gargul[b] == nil, "and so does an undo: the cloths are one line again")
Award(600, W1, ML, a)
RunTimers()
check(To(One(s, ML, 600)) == W2 and ns.GargulReport() == "Gargul: 9.0.1, 0 awards read.", "an award already settled, told again after the reload, counts for nothing")

db.options.ticker, db.options.popupLeave, db.options.bets = false, false, false
local late = NewDungeon()
Get(ML, 603)
NOW = NOW + 5 * 3600
EndRun(1800)
StandIn()
db, ns = HardReload()
check(ns.IsPacked(db.history[1]), "(a run of five hours, over half an hour ago, still packed after the login)")
Award(603, W1)
RunTimers()
late = db.history[1]
check(not ns.IsPacked(late) and To(One(late, ML, 603)) == W1, "a late award lands on it all the same")
Tell("GL.ITEM_AWARDED", { itemID = 699, awardedTo = W1, awardedBy = ML, checksum = "nowhere" })
RunTimers()
local packedOld = 0
for i = 2, #db.history do
    if ns.IsPacked(db.history[i]) then packedOld = packedOld + 1 end
end
check(packedOld >= 5, "an award for an item no recent run holds: runs that began more than a day ago are not unpacked to see ("
      .. packedOld .. " still packed)")
Fire("PLAYER_LOGOUT")
check(db.packFails == nil, "every run packs again at the next save")

print("==== the option ====")
local box
for _, w in ipairs(FRAMES) do
    if rawget(w, "get") and rawget(w, "label") == "Gargul awards" then box = w end
end
TIP = {}
box.__scripts.OnEnter(box)
local tipText = table.concat(TIP, " / ")
box.__scripts.OnLeave(box)
check(box ~= nil and box.get() == true and tipText:find("An item awarded with Gargul counts for who got it.", 1, true),
      "Options, Loot: Gargul awards, ticked, with what it does")
box.__scripts.OnClick(box)
check(db.options.gargul == false and not box.get(), "a click turns it off")
box.__scripts.OnClick(box)
check(db.options.gargul == true and box:IsEnabled(), "and on again; it is never greyed, Gargul here or not")
check(#CHAT_SENT == 0, "all through, not one chat line was sent")

print(FAILED and ("\n" .. FAILED .. " check(s) FAILED") or "\nAll checks passed.")
