-- The Hype race (Hype.lua, a beta): the end-of-run race, overreacting.
-- Off unless switched on; with it off the race is the race (test_reveal).
-- With it on: the same loot at its own pace, thrown in, and over the
-- columns a hook, the three best items one by one, a cut to black, a
-- replay, the places, two stamps and confetti; then a flash and the run
-- as it is.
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
o.ticker, o.streak, o.bets = false, false, false
o.portrait = "2d"
local main = ThatLuckyBastardFrame
local Hype = ns.Hype

ITEMS[201] = { 3, 50000, 4, 1 }
ITEMS[202] = { 3, 40000, 4, 1 }
ITEMS[203] = { 3, 20000, 4, 1 }
ITEMS[204] = { 3, 10000, 4, 1 }
local five, four, two, one = ItemLink(201, "Five", 3), ItemLink(202, "Four", 3), ItemLink(203, "Two", 3),
    ItemLink(204, "One", 3)

local function Party(...)
    local list = {}
    for i, name in ipairs({ ... }) do list[i] = { name, "MAGE", "DAMAGER" } end
    return list
end
local function Enter(id, name)
    WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, id, name
    Fire("PLAYER_ENTERING_WORLD", false, false)
    Fire("GROUP_ROSTER_UPDATE")
    return db.active
end
local function Leave()
    WORLD.inInstance = false
    Fire("PLAYER_ENTERING_WORLD", false, false)
end
local function Run(id, name, party, loot)
    WORLD.party = Party(unpack(party))
    local s = Enter(id, name)
    NOW = NOW + 600
    for who, item in pairs(loot) do
        if who == "me" then
            Loot(("You receive loot: %s."):format(item))
        else
            Loot(("%s receives loot: %s."):format(who, item))
        end
    end
    RunTimers()
    return s
end
local function Reset()
    WORLD.inInstance = false
    Fire("PLAYER_ENTERING_WORLD", false, false)
    if db.active then SlashCmdList.THATLUCKYBASTARD("stop") end
    main:Hide()
    NOW = math.floor(NOW) + 3600
end
local FIVE = { "Borin Oak", "Sela Marrow", "Kett Longstride", "Juno Ash" }
local LOOT = { me = five, ["Borin Oak"] = four, ["Sela Marrow"] = two, ["Kett Longstride"] = one }

local driver, curtain
for _, w in ipairs(FRAMES) do
    if w.__parent == main and w.__scripts.OnUpdate and w.__scripts.OnHide then driver = w end
    if rawget(w, "curtain") then curtain = w end
end
local function Racing() return curtain:IsShown() end
local function Overlay()
    for _, w in ipairs(FRAMES) do
        if rawget(w, "hypeOverlay") then return w end
    end
end
-- The race `loot` seconds into the loot (the race's own beat, 0.3 s,
-- comes before): a little past each moment asked for, never on it.
local began
local HOLD = 0.3
local function At(loot)
    if not began then
        began = NOW
        driver.__scripts.OnUpdate(driver, 0.01)
    end
    NOW = began + HOLD + loot
    driver.__scripts.OnUpdate(driver, 0.01)
end
local function Plan() return ns.Coins.Current() end
local function Lay() return Hype.Current() end
local function Now() return Hype.Now() end
local function Said(id) return Now().words[id] end
local function Near(a, b, by) return a and b and math.abs(a - b) <= (by or 0.001) end
-- The column of a player, in the race's own order.
local function ColOf(name)
    for i, p in ipairs(Lay().players) do
        if p.name == name then return i end
    end
end
local function Frame(name) return ns.Breakdown.cols[ColOf(name)] end
local function Mid(name)
    local lay = Lay()
    local i = ColOf(name)
    return lay.from[i] * lay.pitch + ns.Breakdown.cols[i]:GetWidth() / 2
end
local function WordAt(id)
    local words = Hype.Parts()
    local w = words[id]
    return w.__points[1][4] * w.__scale, -w.__points[1][5] * w.__scale, w.__scale, w:GetAlpha()
end
local function AlphaOf(id) return (select(4, WordAt(id))) end
local function PicOf(id)
    local _, pics = Hype.Parts()
    return pics[id]
end
-- The sounds played, by what they are for. One of Hype's is the race's
-- own kit under another name: here each has a kit to itself. The tension
-- sound has a handle, to stop it with.
local heard, stopped = {}, 0
Hype.SOUNDS.reveal = { "TEST_REVEAL", 2 }
for what, sound in pairs(ns.Coins.SOUNDS) do SOUNDKIT[sound[1]] = "kit " .. what end
for what, sound in pairs(Hype.SOUNDS) do SOUNDKIT[sound[1]] = "kit " .. what end
PlaySound = function(kit)
    local what = type(kit) == "string" and kit:match("^kit (%a+)$")
    if what then heard[what] = (heard[what] or 0) + 1 end
    return true, what == "tension" and 4242 or nil
end
StopSound = function(handle) if handle == 4242 then stopped = stopped + 1 end end
local function Heard(what) return heard[what] or 0 end

print("-- the switch")
check(o.hype == nil and ns.BETA.hype == false and not ns.Beta("hype") and not Hype.On(),
      "a beta: nothing saved until it is touched, and off meanwhile")
ns.BETA.hype = true
check(Hype.On(), "a later version may turn the default on: whoever never touched it follows")
o.hype = false
check(not Hype.On(), "whoever switched it off keeps it off")
ns.BETA.hype = false
o.hype = true
check(Hype.On(), "and whoever switched it on keeps it on")
ns.FillDefaults(o, true)
check(o.hype == nil and not Hype.On(), "Defaults puts it back to following")
o.ticker, o.streak, o.bets, o.portrait = false, false, false, "2d"
ns.ShowOptions()
local box
for _, w in ipairs(FRAMES) do
    if rawget(w, "label") == "Hype (beta)" then box = w end
end
check(box ~= nil and box.get() == false, "Options has the box, under Race")
box.__scripts.OnClick(box, "LeftButton")
check(o.hype == true and box.get() == true, "ticking it saves the choice")
o.race = false
check(box.__scripts.OnEnter ~= nil, "it has a tooltip")
TIP = {}
box.__scripts.OnEnter(box)
check(table.concat(TIP, "\n"):find("Race is off.", 1, true) ~= nil, "with the race off it says why it does nothing")
o.race = true
for _, w in ipairs(FRAMES) do
    if rawget(w, "__name") == "ThatLuckyBastardOptions" then w:Hide() end
end

print("-- switched off, the race is the race")
o.hype = nil
Run(9201, "Plain Keep", FIVE, LOOT)
began = nil
Leave()
At(0.5)
check(Racing() and Plan().thrown == nil and Near(Plan().mainAt, 0.45 + 1.6) and Lay() == nil
      and (Overlay() == nil or not Overlay():IsShown()), "the present race, at its own pace, with nothing over it")
curtain.__scripts.OnClick(curtain, "LeftButton")
Reset()

print("-- switched on: the hook")
o.hype = true
local s = Run(9202, "Hype Keep", FIVE, LOOT)
began = nil
Leave()
At(0.1)
local lay, plan = Lay(), Plan()
local h = lay.hype
check(Racing() and h ~= nil and plan.thrown == true and Overlay():IsShown(), "leaving the run starts the Hype race")
check(Near(plan.mainAt, 1.9 + 2.8), "the first drop ends 4.7 s in, after the hook")
check(Said("hook") == "HYPE KEEP" and Said("loot") == nil and Now().dim == 0.6,
      "the dungeon's name comes first, in capitals, over a darkened window")
local x, y, scale, alpha = WordAt("hook")
check(scale > 1 and alpha > 0.5 and Near(x, ns.Breakdown.scroll:GetWidth() / 2, 12),
      "slammed in: bigger than it will be, in the middle (shaken a little)")
At(0.5)
check(Said("loot") == "LOOT" and Said("reveal") == nil, "then LOOT")
At(0.9)
local lx = WordAt("loot")
local rx = WordAt("reveal")
check(Said("reveal") == "REVEAL" and lx < rx, "then REVEAL, to its right")
At(1.45)
check(AlphaOf("reveal") == 1 and Now().dim == 0.6, "whole for a second and a half")
At(1.7)
check(Said("reveal") == "REVEAL" and AlphaOf("reveal") < 1 and AlphaOf("reveal") > 0 and Now().dim > 0 and Now().dim < 0.6,
      "then it fades, and the dark with it, while the loot starts coming")
At(2.05)
check(next(Now().words) == nil and Now().dim == 0, "half a second, and it is gone")

print("-- the first drop, thrown in")
local thrown, grown, flying = 0, 0, nil
for _, p in ipairs(plan.pieces) do
    if not p.finale and math.abs(p.x0 - p.x1) >= 40 then thrown = thrown + 1 end
    if not p.finale then flying = flying or p end
end
check(thrown > 0 and flying ~= nil, "its pieces come in from 40 pixels aside or more")
At((flying.ts + flying.tl) / 2)
check(flying.w > flying.side * 1.2, "bigger than they are while they fly")
At(flying.tl + 0.02)
check(flying.w > flying.side, "with a start as they land")
At(flying.tl + 1)
check(Near(flying.w, flying.side, 0.01), "and their own size once at rest")
local kett = ColOf("Kett Longstride")
check(Said("combo" .. kett) == "x1", "a counter on the head says what has landed")
local three = plan.finale[1]
check(not three.box:IsShown(), "the three best are not in the piles yet")

print("-- the three best, one by one")
check(#h.beats == 3 and h.beats[1].n == 3 and h.beats[2].n == 2 and h.beats[3].n == 1
      and Near(h.beats[1].L, 4.7 + 2.2) and Near(h.beats[2].L, 4.7 + 2.2 + 2.1) and Near(h.beats[3].L, 4.7 + 2.2 + 4.2 + 0.3),
      "a beat each: the third best lands 6.9 s in, the second 9.0, the best 11.4")
local b = h.beats[1]
check(lay.players[b.piece.col].name == "Sela Marrow" and b.piece.name == "Two", "the third best is Sela's")
At(b.S + 0.25)
check(Now().big == 3 and Now().rays and Said("nth") == "#3" and Near(Now().dim, 0.72) and Now().lit == nil,
      "it comes in huge, on its rays, numbered, over the dark")
local big = PicOf("big")
check(big:IsShown() and Near(big.__w, 150, 4), "150 pixels across")
At(b.S + 0.6)
check(Said("item") == "Two" and Said("price") ~= nil and Said("price") ~= ns.Money(20000):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""),
      "its name, and its price counting up")
At(b.S + 0.95)
check(Said("price") == (ns.Money(20000):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) and Said("word") == "NOT BAD",
      "the price all there, and a word across it: NOT BAD")
At(b.S + 1.3)
check(Said("goes") == "GOES TO" and Said("who") == "SELA MARROW"
      and Now().lit == b.piece.col and Now().ring == b.piece.col and Now().arrows >= 1,
      "then who gets it: named, lit, ringed, with an arrow")
check(Said("word") == "NOT BAD" and AlphaOf("word") == 1 and Said("nth") == "#3" and AlphaOf("nth") < 1,
      "its word still whole to be read, its number going")
local gx = WordAt("goes")
local wx = WordAt("who")
check(gx < wx, "the name after GOES TO")
At(b.S + 1.75)
check(Now().big == 3 and not Now().rays and Now().dim == 0 and not three.box:IsShown(),
      "then it is thrown at its pile: the dark gone")
check(Said("goes") == "GOES TO" and AlphaOf("goes") == 1 and AlphaOf("word") < 1 and AlphaOf("word") > 0
      and AlphaOf("item") < 1 and Said("nth") == nil,
      "who gets it stays through the throw, while its word, its name and its price fade")
At(b.L + 0.05)
check(three.box:IsShown() and Now().big == nil and Now().flash > 0 and Said("plus"):sub(1, 1) == "+",
      "it lands: a flash, and what it adds floating up")
At(b.L + 0.3)
check(Said("who") == "SELA MARROW" and AlphaOf("who") < 1 and AlphaOf("who") > 0 and Now().ring == b.piece.col
      and Said("word") == nil and Said("item") == nil,
      "who gets it fades after the landing, with the ring; the rest is gone")
At(b.L + 0.65)
check(Near(plan.live[b.piece.col], 20000, 1) and Now().hearts > 0 and Said("who") == nil and Now().ring == nil,
      "the column's total has taken it in, hearts float up the edge, and the name is gone")
check(h.beats[2].S < b.L + 0.6 and h.beats[2].S == h.beats[2].L - 1.87,
      "the next one came in meanwhile: nothing waited for the words")
b = h.beats[2]
At(b.S + 0.95)
check(Now().big == 2 and Said("word") == "NO WAY" and Near(PicOf("big").__w, 190, 4), "the second: bigger, NO WAY")

print("-- the best: black before, a replay after")
b = h.beats[3]
check(h.best == b and Near(h.blackAt, b.S - 0.3), "the best is the last")
At(h.blackAt + 0.25)
check(Now().black and Said("then") == "and then...", "a cut to black: and then...")
At(b.S + 0.02)
check(not Now().black and Now().flash > 0.9 and Now().big == 1, "a white flash, and there it is")
check(Said("then") == "and then..." and AlphaOf("then") > 0.9, "the words still there over the flash")
At(b.S + 0.55)
check(Said("then") == nil, "fading out in half a second")
At(b.S + 0.95)
check(Said("word") == "WHAT?!" and Near(PicOf("big").__w, 240, 8), "the biggest, WHAT?!")
At(b.S + 1.4)
check(Said("who") == "MIRA VALE" and Now().arrows >= 3, "who gets it, with arrows from everywhere")
local mine = Frame("Mira Vale")
local best = b.piece
At(b.L + 0.2)
check(Now().zoom == 1 and Now().replay == nil and mine:GetScale() == 1, "it lands; nothing replayed yet")
At(h.replayFrom + 0.2)
check(Now().replay and Said("replay") == "REPLAY" and Near(Now().zoom, 1.38) and Near(mine:GetScale(), 1.38)
      and Near(Frame("Borin Oak"):GetAlpha(), 0.3), "REPLAY: its column comes closer, the others fade")
local restY = best.box.__points[1][5]
At(h.replays[1] - 0.1)
check(best.box.__points[1][5] > restY + 20, "the item falls again")
At(h.replays[1] + 0.01)
check(Near(best.box.__points[1][5], restY, 0.5) and Now().flash > 0, "and lands again, with a flash")
At(h.replays[2] - 0.1)
check(best.box.__points[1][5] > restY + 20, "twice")
At(h.replayTo + 0.2)
check(Now().zoom == 1 and mine:GetScale() == 1 and Frame("Borin Oak"):GetAlpha() == 1 and Now().replay == nil,
      "then everything is back where it was")

print("-- the places, the stamps")
check(#h.tags == 4 and h.tags[1].text == "5TH" and lay.players[h.tags[1].col].name == "Juno Ash"
      and h.tags[4].text == "2ND" and lay.players[h.tags[4].col].name == "Borin Oak"
      and Near(h.tags[2].t - h.tags[1].t, 0.35), "the places come from the last to the second, 0.35 s apart")
At(h.tags[1].t + 0.2)
local tx = WordAt("tag1")
check(Said("tag1") == "5TH" and Said("tag2") == nil and Near(tx, Mid("Juno Ash"), 6) and Near(Now().dim, 0.3),
      "5TH on Juno's column")
check(h.robbed ~= nil and h.robbed.col == ColOf("Juno Ash") and Now().robbed == nil, "ROBBED is for the last")
At(h.robbed.t + 0.2)
check(Now().robbed == ColOf("Juno Ash") and PicOf("robbed"):IsShown(), "stamped a moment later")
At(h.tags[4].t + 0.2)
check(Said("tag4") == "2ND" and Said("tag1") == "5TH" and Said("first") == nil and Now().stamp == nil,
      "every place but the first")
At(h.spotAt + 0.1)
check(Now().lit == ColOf("Mira Vale") and Near(Now().dim, 0.86) and Now().stamp == nil
      and Said("tag4") == "2ND" and AlphaOf("tag4") < 1 and AlphaOf("tag4") > 0,
      "a spotlight on the winner: the rest dark, the places fading")
At(h.spotAt + 0.45)
check(Said("tag1") == nil and Said("tag4") == nil, "and gone before the stamp")
At(h.stampAt + 0.5)
check(Now().stamp == ColOf("Mira Vale") and PicOf("lucky"):IsShown() and Said("first") == "1ST"
      and Now().confetti > 50 and Now().ring == ColOf("Mira Vale") and Now().arrows >= 3,
      "the stamp, 1ST, the arrows, and confetti")
local stampX = PicOf("lucky").__points[1][4]
check(math.abs(stampX - Mid("Mira Vale")) > 60, "the stamp beside the winner, not over them")
local me = Frame("Mira Vale")
check(me.rank:GetAlpha() == 0, "no place written on the columns yet")

print("-- the cut")
check(Near(plan.endAt, h.cutAt) and Near(h.cutAt, h.stampAt + 1.6), "the race ends with the cut, 1.6 s after the stamp")
At(h.cutAt + 0.1)
check(Racing() and next(Now().words) == nil and Now().flash > 0.5 and Now().stamp == nil and me.rank:GetAlpha() == 1,
      "a flash, and the run as it is under it")
At(h.cutAt + 0.05 + 0.41)
check(not Racing() and not Overlay():IsShown() and ns.Breakdown.content:GetAlpha() == 1 and me:GetScale() == 1,
      "then it is over: nothing left over the columns")
Reset()

print("-- emotes")
Run(9203, "Emote Keep", FIVE, LOOT)
began = nil
Leave()
At(0.1)
lay = Lay()
h = lay.hype
local sela, juno, mira = ColOf("Sela Marrow"), ColOf("Juno Ash"), ColOf("Mira Vale")
check(Hype.Emote(lay, sela, 1) == "stand" and Hype.Emote(lay, sela, h.beats[1].L + 0.5) == "cheer"
      and Hype.Emote(lay, sela, h.beats[1].L + 1.4) == "stand", "a model cheers its item as it lands, for 1.3 s")
check(Hype.Emote(lay, juno, h.tags[1].t + 0.1) == "cry" and Hype.Emote(lay, sela, h.tags[3].t + 0.1) == "cheer"
      and Hype.Emote(lay, mira, h.stampAt - 0.1) ~= "dance" and Hype.Emote(lay, mira, h.stampAt + 0.1) == "dance",
      "plays its place once it is given, and the winner dances under the stamp")

print("-- a click skips it")
At(h.replayFrom + 0.2)
check(Frame("Mira Vale"):GetScale() > 1, "in the middle of the replay")
curtain.__scripts.OnClick(curtain, "LeftButton")
local clean = true
for _, c in ipairs(ns.Breakdown.cols) do
    if c:GetScale() ~= 1 or c:GetAlpha() ~= 1 then clean = false end
end
check(not Racing() and clean and not Overlay():IsShown() and next(Now().words) == nil,
      "a click: the run as it is, every column its own size, nothing over them")
Reset()

print("-- a redraw in the middle")
Run(9204, "Redraw Keep", FIVE, LOOT)
began = nil
Leave()
At(0.1)
h = Lay().hype
At(h.beats[2].S + 0.95)
local before = Said("word")
ns.Refresh()
At(h.beats[2].S + 0.96)
check(before == "NO WAY" and Said("word") == "NO WAY" and Now().big == 2 and Racing(),
      "a redraw finds it all where it was")
curtain.__scripts.OnClick(curtain, "LeftButton")
Reset()

print("-- sounds")
heard, stopped = {}, 0
Run(9205, "Loud Keep", FIVE, LOOT)
began = nil
Leave()
At(0.01)
h = Lay().hype
for step = 1, 180 do At(step * 0.1) end
check(Heard("drum") == 3 and Heard("reveal") == 3 and Heard("word") == 3 and Heard("goes") == 3
      and Heard("place") == 4 and Heard("robbed") == 1,
      ("a drum for each word of the hook, and for each of the three its entrance, its word and who gets it; "
       .. "a ping for each place (%d drums, %d pings)"):format(Heard("drum"), Heard("place")))
check(Heard("clink") == 18, ("coins clink as each price counts up: six each (%d)"):format(Heard("clink")))
check(Heard("tension") == 4 and stopped == 4,
      ("the tension sound under each price and under the spotlight, stopped each time (%d, %d)"):format(Heard("tension"), stopped))
check(Heard("finale") == 3 + 2, "the landing's own sound for the three landings and the two replayed")
check(Heard("stamp") == 1 and Heard("fanfare") == 1 and Heard("cheer") == 1 and Heard("cut") == 1,
      "the stamp: three sounds at once; and one for the cut")
Reset()
-- A click in the middle of a stretch of tension stops it.
heard, stopped = {}, 0
Run(9212, "Tense Keep", FIVE, LOOT)
began = nil
Leave()
At(0.01)
h = Lay().hype
At(h.beats[1].S + 0.2)
At(h.beats[1].S + 0.5)
check(Heard("tension") == 1 and stopped == 0, "under a price, it runs")
At(h.beats[1].S + 0.9)
check(stopped == 1, "until the word")
At(h.blackAt - 0.05)
local so_far = Heard("tension")
At(h.blackAt + 0.1)
check(Heard("tension") == so_far + 1 and stopped == so_far, "for the best it starts with the black")
curtain.__scripts.OnClick(curtain, "LeftButton")
check(stopped == so_far + 1, "a click stops it with the rest")
Reset()
heard, stopped = {}, 0
o.ceremonySound = false
Run(9206, "Quiet Keep", FIVE, LOOT)
began = nil
Leave()
At(0.01)
for step = 1, 180 do At(step * 0.1) end
check(next(heard) == nil and not Racing(), "with Sounds unticked, not one")
o.ceremonySound = true
Reset()

print("-- at the edges")
Run(9207, "Two Keep", { "Borin Oak" }, { me = five, ["Borin Oak"] = four })
began = nil
Leave()
At(0.1)
h = Lay().hype
check(#h.beats == 2 and h.beats[2].n == 1 and h.best == h.beats[2] and #h.tags == 1 and h.tags[1].text == "2ND"
      and h.robbed == nil, "two players: two beats, one place, nobody robbed")
At(h.beats[1].S + 0.95)
check(Said("word") == "NO WAY", "the second best of two is NO WAY")
curtain.__scripts.OnClick(curtain, "LeftButton")
Reset()

Run(9208, "One Item Keep", FIVE, { me = five })
began = nil
Leave()
At(0.1)
h = Lay().hype
check(#h.beats == 1 and h.best == h.beats[1] and h.blackAt ~= nil, "one item worth showing: it is the best, black before it")
At(h.beats[1].S + 0.95)
check(Said("word") == "WHAT?!", "its word is the best's")
curtain.__scripts.OnClick(curtain, "LeftButton")
Reset()

-- Six players: five columns and a bench.
Run(9209, "Six Keep", { "Borin Oak", "Sela Marrow", "Kett Longstride", "Juno Ash", "Odo Fenn" },
    { me = five, ["Borin Oak"] = four, ["Sela Marrow"] = two, ["Kett Longstride"] = one })
began = nil
Leave()
At(0.1)
h = Lay().hype
check(Racing() and #Lay().players == 5 and h.robbed == nil and #h.tags == 4,
      "six players: the five columns race, and nobody is robbed (the last is on the bench)")
curtain.__scripts.OnClick(curtain, "LeftButton")
Reset()

print("-- the model's close-up")
o.portrait = "3d"
WORLD.visible = true
Run(9210, "Model Keep", FIVE, LOOT)
began = nil
Leave()
At(0.1)
h = Lay().hype
local sad = Frame("Juno Ash")
check(sad.modelFor ~= nil, "with the 3D picture")
local zooms = {}
sad.model.SetPortraitZoom = function(_, v) zooms[#zooms + 1] = v end
At(h.robbed.t - 0.1)
check(#zooms == 0, "nothing before the stamp")
At(h.robbed.t + 0.1)
check(#zooms == 1 and zooms[1] == 0.8 and sad.model.hypeClose == true, "ROBBED: a close-up on the one robbed")
local ANIM = ns.Breakdown.Models.ANIM
check(sad.model.__anim == ANIM.cry and Frame("Mira Vale").model.__anim == ANIM.stand,
      "crying already, long before the race's own places; the winner still standing")
At(h.stampAt + 0.2)
check(Frame("Mira Vale").model.__anim == ANIM.dance, "the winner dances under the stamp")
At(h.robbed.t + 0.3)
At(h.robbed.t + 0.5)
check(#zooms == 1, "set once")
curtain.__scripts.OnClick(curtain, "LeftButton")
check(#zooms == 2 and zooms[2] == 0 and sad.model.hypeClose == nil, "and the whole body again once it is over")
Hype.CLOSEUP = false
Reset()
Run(9211, "No Zoom Keep", FIVE, LOOT)
began = nil
Leave()
At(0.1)
h = Lay().hype
zooms = {}
Frame("Juno Ash").model.SetPortraitZoom = function(_, v) zooms[#zooms + 1] = v end
At(h.robbed.t + 0.1)
check(#zooms == 0 and Now().robbed ~= nil, "switched off in the code, no close-up, the stamp still")
Hype.CLOSEUP = true
Hype.ZOOM = false
At(h.replayFrom + 0.2)
check(Now().zoom == 1 and Frame("Mira Vale"):GetScale() == 1, "and the same for the replay's zoom")
Hype.ZOOM = true
curtain.__scripts.OnClick(curtain, "LeftButton")
WORLD.visible = nil
o.portrait = "2d"
Reset()

print(FAILED and ("FAILED: " .. FAILED) or "all passed")
