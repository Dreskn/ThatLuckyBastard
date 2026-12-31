-- Round 1 after the audit of 1.0.0 (2026-12-31), the parts about runs:
-- Yes to "new run?" takes the Need and Greed marks, the numbers rolled,
-- the passes and the highest and lowest rolls with what it moves, and the
-- new run packs; an empty dungeon is not added to a farm; /tlb stop asks
-- before ending a dungeon run; deleting a run closes the windows on it.
local ns = NS
local function check(ok, what)
    print((ok and "  ok    " or "  FAIL  ") .. what)
    if not ok then FAILED = (FAILED or 0) + 1 end
end

Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
Fire("PLAYER_ENTERING_WORLD", true, false)
local db = ThatLuckyBastardDB
local o = db.options
o.ticker, o.popupLeave, o.streak, o.bets = false, false, false, false
local me = WORLD.me
local main = ThatLuckyBastardFrame

ITEMS[400] = { 2, 20000, 4, 1 }  -- green, bound on pickup: 2g
ITEMS[401] = { 3, 90000, 4, 1 }  -- blue, bound on pickup: 9g
ITEMS[402] = { 1, 4000, 7, 0 }   -- cloth, 40s
local green, blue, cloth = ItemLink(400, "Green Gloves", 2), ItemLink(401, "Blue Blade", 3), ItemLink(402, "Silk Cloth", 1)
local A, B, C = "Borin Oak", "Sela Marrow", "Kett Longstride"
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" }, { C, "HUNTER", "DAMAGER" } }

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
local function Get(who, link)
    Loot(who == me and ("You receive loot: %s."):format(link) or ("%s receives loot: %s."):format(who, link))
    RunTimers()
end
local function Roll(id, text, ...) Loot(("|HlootHistory:%d|h[Loot]|h: " .. text):format(id, ...)) end
-- A whole roll: A wins `link` on Need with `num`, B rolls `other` on Need and loses, C passes.
local function NeedRoll(id, link, num, other)
    Roll(id, "%s has selected Need for: %s", A, link)
    Roll(id, "%s has selected Need for: %s", B, link)
    Roll(id, "%s passed on: %s", C, link)
    Roll(id, "Need Roll - %d for %s by %s", num, link, A)
    Roll(id, "Need Roll - %d for %s by %s", other, link, B)
    Roll(id, "%s won: %s", A, link)
    Get(A, link)
end
local function Entry(run, who, link)
    for _, e in pairs(run.players[who] and run.players[who].items or {}) do
        if e.link == link then return e end
    end
end

print("-- Yes to \"new run?\": marks, numbers and passes go with what moves")
local old = Enter(nextID, "Keep")
NOW = NOW + 60
NeedRoll(1, green, 40, 12)
check(Entry(old, A, green) and Entry(old, A, green).need == 1 and old.rollStats[A].n == 1 and old.rollStats[C].passes == 1,
      "(a Need win, two numbers and a pass recorded: the roll lines are read)")
NOW = NOW + 60
Leave()
NOW = NOW + 120
Enter(nextID, "Keep") -- back in: the question
local arrived = NOW
check(POPUPS[#POPUPS].which == "THATLUCKYBASTARD_NEW_RUN", "back in, the question")
NOW = NOW + 20
NeedRoll(2, blue, 100, 1)
NOW = NOW + 5
NeedRoll(3, green, 55, 60) -- a second copy of the green
check(old.rollStats[A].high == 100 and old.rollStats[B].low == 1 and old.rollStats[C].passes == 3
      and Entry(old, A, green).need == 2, "(before the answer it is all in the one run)")
NOW = NOW + 10
StaticPopupDialogs.THATLUCKYBASTARD_NEW_RUN.OnAccept()
RunTimers()
local new = db.active
check(new ~= old and new.startedAt == arrived, "Yes: a new run from the arrival")
check(Entry(new, A, blue) and Entry(new, A, blue).need == 1, "the blue won on Need keeps its mark in the new run")
check(Entry(new, A, green) and Entry(new, A, green).count == 1 and Entry(new, A, green).need == 1,
      "the second green went, with its mark")
check(Entry(old, A, green).count == 1 and Entry(old, A, green).need == 1, "the first green stays, with its own")
local na, nb, nc = new.rollStats[A], new.rollStats[B], new.rollStats[C]
check(na and na.n == 2 and na.sum == 155 and na.high == 100 and na.low == 55, "the winner's numbers moved: 100 and 55")
check(nb and nb.n == 2 and nb.sum == 61 and nb.low == 1 and nb.high == 60, "the loser's too: 1 and 60")
check(nc and nc.passes == 2, "and the two passes")
local oa, ob, oc = old.rollStats[A], old.rollStats[B], old.rollStats[C]
check(oa.n == 1 and oa.sum == 40 and oa.high == 40 and oa.low == 40, "the old run keeps its one roll: no 100 left behind")
check(ob.n == 1 and ob.sum == 12 and ob.high == 12 and ob.low == 12, "and no 1")
check(oc.passes == 1, "and its one pass")
check(#old.rollLog == 1 and #new.rollLog == 2, "the roll sheet: one roll stays, two go")
-- Whoever rolled is in the new run, even gone from the group since.
check(new.players[A] and new.players[B] and new.players[C], "everyone who rolled is a player of the new run")
Leave()
NOW = NOW + 1800
check(ns.PackRun(old) ~= nil, "the old run packs")

print("-- a roller gone before the answer is still in the new run, and it packs")
nextID = nextID + 1
local first = Enter(nextID, "Hold")
NOW = NOW + 60
Get(me, cloth)
NOW = NOW + 60
Leave()
NOW = NOW + 120
Enter(nextID, "Hold")
NOW = NOW + 20
NeedRoll(4, blue, 77, 33)
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" } } -- the one who passed has left
Fire("GROUP_ROSTER_UPDATE")
NOW = NOW + 10
StaticPopupDialogs.THATLUCKYBASTARD_NEW_RUN.OnAccept()
RunTimers()
local second = db.active
check(second ~= first and second.players[C] ~= nil and second.rollStats[C] and second.rollStats[C].passes == 1,
      "their pass came along, and so did they")
Get(me, cloth)
Leave()
NOW = NOW + 1800
nextID = nextID + 1
Enter(nextID, "Elsewhere") -- the run before is filed
local packed, whyNot = ns.PackRun(second)
check(db.history[1] == second and packed ~= nil, "the new run packs: " .. tostring(whyNot))
Leave()
WORLD.party = { { A, "WARRIOR", "TANK" }, { B, "MAGE", "DAMAGER" }, { C, "HUNTER", "DAMAGER" } }


print("-- the end of a run in a fight waits for the fight's end")
local notices = {}
local realNotice = ns.Notice
ns.Notice = function(title, text) notices[#notices + 1] = tostring(title) .. " / " .. tostring(text) end
local function noticed(text)
    for _, n in ipairs(notices) do
        if n:find(text, 1, true) then return true end
    end
    return false
end
o.popupLeave, o.streak, o.hints, o.bets, o.race = true, false, false, false, false
db.welcomeDue = nil
main:Hide()
NOW = NOW + 3600
nextID = nextID + 1
local fought = Enter(nextID, "Brawl")
NOW = NOW + 60
Get(me, cloth)
Get(A, green)
NOW = NOW + 60
WORLD.combat = true
Leave()
check(fought.leftAt ~= nil and not main:IsShown(), "left with mobs on you: the window does not open")
check(ns.fresh == fought, "the run's end is still to be shown")
EndPlays()
check(not main:IsShown(), "however long the fight")
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers()
check(main:IsShown() and ns.ViewedRun() == fought and ns.fresh == nil, "the fight over: the window opens on the run, with its reveal")
EndPlays()
main:Hide()
-- Opened by hand during the fight: not a second time.
NOW = NOW + 3600
nextID = nextID + 1
local byHand = Enter(nextID, "Brawl Two")
NOW = NOW + 60
Get(me, cloth)
NOW = NOW + 60
WORLD.combat = true
Leave()
check(not main:IsShown() and ns.fresh == byHand, "(another run left in a fight)")
ns.ShowWindow() -- by hand
RunTimers()
check(main:IsShown() and ns.fresh == nil, "the window opened by hand during the fight plays the reveal")
main:Hide()
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers()
check(not main:IsShown(), "and it is not opened a second time when the fight ends")
EndPlays()
-- Dead when the fight ends: nothing opens.
NOW = NOW + 3600
nextID = nextID + 1
local died = Enter(nextID, "Brawl Three")
NOW = NOW + 60
Get(me, cloth)
NOW = NOW + 60
WORLD.combat = true
Leave()
WORLD.dead = true
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers()
check(not main:IsShown() and ns.fresh == died, "dead when the fight ends: nothing opens; the reveal waits for you")
WORLD.dead = false
-- Back inside before the fight ends: there is no end to show.
NOW = NOW + 3600
nextID = nextID + 1
local back = Enter(nextID, "Brawl Four")
NOW = NOW + 60
Get(me, cloth)
NOW = NOW + 60
WORLD.combat = true
Leave()
NOW = NOW + 5
Enter(nextID, "Brawl Four") -- (the question comes, and is left unanswered: the run goes on)
o.hints, db.hints, notices = true, nil, {}
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
EndPlays()
check(db.active == back and not back.leftAt and not main:IsShown(), "back inside before the fight ends: nothing opens ("
      .. tostring(db.active == back) .. " " .. tostring(back.leftAt) .. " " .. tostring(main:IsShown()) .. ")")
check(#notices == 0, "and nothing is said: the run is not over (" .. tostring(notices[1]) .. ")")
o.hints = false
Leave()
EndPlays()
main:Hide()

print("-- one thing at a time: the window, then the bet's result, then one notice")
o.streak, o.hints, o.bets = true, true, true
db.hints, db.hintOwed = nil, nil
notices = {}
local card = ThatLuckyBastardBetFrame
local function Call(first)
    for _, w in ipairs(FRAMES) do
        if rawget(w, "betName") and w:IsShown() and card:IsShown() and w.name:match("^%S+") == first then
            w.__scripts.OnClick(w)
            return true
        end
    end
    return false
end
local function Chain(id, name, call)
    NOW = NOW + 600
    local run = Enter(id, name)
    if call then Call(call) end
    NOW = NOW + 60
    Get(A, green)
    Get(me, cloth)
    NOW = NOW + 60
    return run
end
NOW = NOW + 86400 -- (no chain with the runs above)
local c1 = Chain(7601, "Chain One", "Borin")
card:Hide()
Leave()
check(main:IsShown() and #notices == 0 and not card:IsShown(), "left: the window, and nothing else while the reveal plays")
EndPlays()
check(card:IsShown(), "the reveal over: the bet's result")
check(#notices == 1 and noticed("Awards"), "then one notice: the first hint (" .. tostring(notices[1]) .. ")")
card:Hide()
main:Hide()
-- The second run of the chain: a streak, and a hint is due too.
notices = {}
local c2 = Chain(7602, "Chain Two")
card:Hide()
Leave()
EndPlays()
check(#notices == 1 and not noticed("Items"), "a streak and a hint both due: one notice, the streak (" .. tostring(notices[1]) .. ")")
check(db.hintOwed == true, "the hint that gave way is owed")
main:Hide()
-- The third: the hint's turn.
notices = {}
local c3 = Chain(7603, "Chain Three")
card:Hide()
Leave()
EndPlays()
check(#notices == 1 and noticed("Items") and db.hintOwed == nil, "at the next run it comes first (" .. tostring(notices[1]) .. ")")
main:Hide()
-- With the window switched off: the streak at once, no hint.
notices = {}
o.popupLeave = false
local c4 = Chain(7604, "Chain Four")
card:Hide()
Leave()
RunTimers()
check(not main:IsShown() and #notices == 1 and not noticed("Share"), "the window switched off: the streak notice at once, and no hint")
o.popupLeave = true

print("-- the bet's result while the next run's card is open: a notice")
notices = {}
o.streak, o.hints = false, false
local b1 = Chain(7605, "Bet One", "Borin")
card:Hide()
-- Straight into the next dungeon: its card opens for calls.
NOW = NOW + 5
local b2 = Enter(7606, "Bet Two")
check(db.active == b2 and db.history[1] == b1 and card:IsShown(), "(straight into the next dungeon: its card is open)")
EndPlays()
check(noticed("Called it!") and noticed("Borin Oak is the lucky bastard"), "the last run's result is said as a notice: "
      .. tostring(notices[#notices]))
check(card:IsShown(), "and the next run's card stays")
card:Hide()
Leave()
EndPlays()
main:Hide()
ns.Notice = realNotice

print("-- the main window's buttons say what they do")
local function Button(label)
    for _, w in ipairs(FRAMES) do
        local tpl = rawget(w, "tpl")
        if type(tpl) == "table" and tpl.__text == label and rawget(w, "flat") then return w end
    end
end
local function Tip(label)
    local b = Button(label)
    if not (b and b.flat.__scripts.OnEnter and b.tpl.__scripts.OnEnter) then return "" end
    TIP = {}
    b.flat.__scripts.OnEnter(b.flat)
    return table.concat(TIP, " / ")
end
ns.ShowRun(db.history[1])
RunTimers()
local tips = {
    ["< Older"] = "Older / The run before this one.", ["Newer >"] = "Newer / The run after this one.",
    ["Pin"] = "Pin / This run is never deleted.", ["Delete"] = "Delete / Deletes this run. Asks first.",
    ["Reprice"] = "Reprice / Today's auction prices on this run. Asks first.",
    ["Statistics"] = "Statistics / Every run together: dungeons, records, luck, regulars, drops.",
    ["Front page"] = "Front page / This run as a mock newspaper.",
    ["Analysis"] = "Analysis / This run's timeline, rolls and numbers.",
    ["Meter"] = "Meter / A small live window, like a damage meter.",
    ["Farm"] = "Farm / The tracker for farming outside dungeons.",
    ["Bet"] = "Bet / Your call on this run's lucky bastard.",
    ["Share"] = "Share / A link or a summary in chat, or a code. Only when you click.",
    ["Expand all"] = "Expand all / Opens every player's loot, or closes it.",
}
local missing = {}
for label, want in pairs(tips) do
    if Tip(label) ~= want then missing[#missing + 1] = label .. " (" .. Tip(label) .. ")" end
end
table.sort(missing)
check(#missing == 0, "thirteen buttons, each with a title and one line: " .. (missing[1] and table.concat(missing, ", ") or "all there"))
ns.TogglePin(db.history[1])
RunTimers()
check(Tip("Unpin") == "Unpin / This run can be deleted again.", "a pinned run's button says the other thing: " .. Tip("Unpin"))
ns.TogglePin(db.history[1])
local b = Button("Share")
b.flat.__scripts.OnLeave(b.flat)
main:Hide()

print(FAILED and (FAILED .. " check(s) FAILED") or "all checks passed (round 1: runs)")
