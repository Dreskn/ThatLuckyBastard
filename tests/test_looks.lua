-- Pictures of players during and after the run, quest items last, and
-- the unlimited history.
Include("test_run.lua")
print("\n==== pictures, quest order, unlimited ====")
local ns = NS
local db = ThatLuckyBastardDB
local function check(ok, what)
    print((ok and "  ok    " or "  FAIL  ") .. what)
    if not ok then FAILED = (FAILED or 0) + 1 end
end
-- How many pictures were drawn from `what` ("class", "model:party", ...).
local function drawn(what)
    local n = 0
    for _, p in ipairs(PICTURES) do
        if p:sub(1, #what) == what then n = n + 1 end
    end
    return n
end

local old = db.history[1]
check(old.players["Kett Longstride"].gear == nil and old.players["Mira Vale"].race == nil,
      "nothing of the players' looks is saved")

-- The group is still together and in sight: everyone gets their own
-- picture.
WORLD.inInstance, WORLD.visible = false, true
Fire("PLAYER_ENTERING_WORLD", false, false)
db.options.useColumns = true
db.options.portrait = "3d"
-- The models the runs above caught (3D is the default) are let go, as a
-- /reload does.
for name in pairs(ns.Breakdown.Models.kept) do ns.Breakdown.Models.kept[name] = nil end
PICTURES = {}
ns.ShowRun(old)
check(drawn("model:party") == 4 and drawn("model:player") == 1 and drawn("class") == 0,
      "3D, group in sight: five live models (" .. table.concat(PICTURES, " ") .. ")")
PICTURES = {}
ns.Rerender()
check(#PICTURES == 0, "and they are not loaded again on the next redraw")

-- The 3D picture is the whole body, in a taller head, playing the award.
local Models = ns.Breakdown.Models
local function Shown()
    local list = {}
    for _, w in ipairs(FRAMES) do
        if rawget(w, "market") and rawget(w, "slot") and w:IsShown() then list[#list + 1] = w end
    end
    return list
end
local function NameY(c) return c.name.__points[1][3] end
local function Kept()
    local n = 0
    for _ in pairs(Models.kept) do n = n + 1 end
    return n
end
local function Forget() -- as a /reload does
    for name in pairs(Models.kept) do Models.kept[name] = nil end
end
-- The game hides the window's columns with it (the harness does not).
local main = ThatLuckyBastardFrame
local function Close()
    main:Hide()
    for _, c in ipairs(Shown()) do c.__scripts.OnHide(c) end
end
local awards = ns.RunAwards(old, ns.Summarize(old))
local whole, emotes, n, anims, tallY, winner = true, true, 0, 0, nil, nil
for _, c in ipairs(Shown()) do
    n = n + 1
    local m, p = c.model, c.hover.p
    if not (m:IsShown() and m.__zoom == 0 and m.__w == Models.W and m.__h == Models.H) then whole = false end
    local want = p.rank == 1 and "dance" or Models.AwardEmote(awards[p.name])
    if m.__anim ~= Models.ANIM[want] then emotes = false end
    if p.rank == 1 then winner = m.__anim end
    anims = anims + (m.__anims or 0)
    tallY = NameY(c)
end
check(n == 5 and whole, ("3D: each model is the whole body, %d by %d"):format(Models.W, Models.H))
check(emotes and next(awards) ~= nil and winner == Models.ANIM.dance,
      "the winner dances; the others play their award's emote, or stand without one")
local snake = { key = "snakeeyes" } -- an award that cries
check(Models.RunEmote(1, snake, 5) == "dance" and Models.RunEmote(2, snake, 5) == "cry"
      and Models.RunEmote(1, { key = "jackpot" }, 5) == "dance" and Models.RunEmote(3, { key = "jackpot" }, 5) == "dance"
      and Models.RunEmote(4, nil, 5) == "stand",
      "the winner never cries: they dance whatever their award; another dances only for an award that does")
check(Models.RunEmote(1, nil, 1) == "stand" and Models.RunEmote(1, snake, 5, true) == "stand",
      "alone there is no winner to dance; nor while the run is going: everyone stands")
ns.Rerender()
local again = 0
for _, c in ipairs(Shown()) do again = again + (c.model.__anims or 0) end
check(again == anims, "a redraw does not start the emotes over")
local laid = true
for _, c in ipairs(Shown()) do
    if c.model.__parent ~= ns.Breakdown.content or c.model.col ~= c then laid = false end
end
check(laid and Kept() == 5, "each model is a frame of its own, kept, laid over its column (never moved into it)")
db.options.portrait = "2d"
ns.Rerender()
local flatY = NameY(Shown()[1])
check(tallY < flatY - 40, ("the head is taller for them: the names %d pixels lower"):format(flatY - tallY))
local away = true
for _, m in pairs(Models.kept) do
    if m:IsShown() or m.col then away = false end
end
check(away and Kept() == 5, "in 2D the models are put away, and kept")
db.options.portrait = "3d"
PICTURES = {}
ns.Rerender()
check(#PICTURES == 0 and #Shown() == 5 and Shown()[1].model:IsShown(), "back in 3D they come back, not loaded again")
Close()
away = true
for _, m in pairs(Models.kept) do
    if m:IsShown() or m.col then away = false end
end
PICTURES = {}
ns.ShowRun(old)
local back = true
for _, c in ipairs(Shown()) do
    if not (c.model and c.model:IsShown()) then back = false end
end
check(away and back and drawn("model:") == 0,
      "closed, the models are put away; opened again, they are back as they were, not loaded again")
Close()
NOW = NOW + 30
PICTURES = {}
ns.ShowRun(old)
check(drawn("model:") == 5, "opened again a while later, everyone near: caught again, for the loot they put on")
check(Models.PlaceEmote(1, 5) == "dance" and Models.PlaceEmote(2, 5) == "applaud" and Models.PlaceEmote(3, 5) == "cheer"
      and Models.PlaceEmote(4, 5) == "shrug" and Models.PlaceEmote(5, 5) == "cry" and Models.PlaceEmote(2, 2) == "applaud",
      "places: the winner dances, then applause, a cheer, a shrug, and the last cries (from three players)")
local keys, missing = 0, {}
for _, def in ipairs(ns.AwardGuide()) do
    keys = keys + 1
    if not Models.BY_AWARD[def.key] then missing[#missing + 1] = def.key end
end
check(#missing == 0, ("every award has its emote (%d awards%s)"):format(keys,
      #missing > 0 and ", missing: " .. table.concat(missing, " ") or ""))

-- Far away, then gone from the group: the models caught stay.
local together = WORLD.party
WORLD.visible = false
PICTURES = {}
ns.Rerender()
check(drawn("class") == 0 and drawn("model:") == 0 and Shown()[5].model ~= nil,
      "the group far away: their models stay (" .. table.concat(PICTURES, " ") .. ")")
WORLD.party = {}
PICTURES = {}
ns.Rerender()
check(drawn("class") == 0 and drawn("model:") == 0 and Shown()[5].model ~= nil,
      "out of the group: their models stay until /reload")

-- Never near (or after a /reload): everyone but me gets their class icon.
Forget()
local MINE = { ["2d"] = "portrait:player", ["3d"] = "model:player" }
for _, mode in ipairs({ "2d", "class", "3d" }) do
    db.options.portrait = mode
    PICTURES = {}
    ns.Rerender()
    local icons = mode == "class" and 5 or 4
    check(drawn("class") == icons and (mode == "class" or drawn(MINE[mode]) == 1)
          and drawn("model:party") + drawn("portrait:party") == 0,
          mode .. ", group gone and never near: everyone else gets their class icon (" .. table.concat(PICTURES, " ") .. ")")
end
check(NameY(Shown()[1]) == tallY and Shown()[1].portrait.__points[1][3] < Shown()[1].slot.__points[1][3],
      "3D with only me in sight: the head stays tall, the class icons in its middle")

-- During the run: the group is looked over every few seconds, and
-- whoever is near is caught, for when the run is left.
local watch
for _, w in ipairs(FRAMES) do
    if w.__events and w.__events.START_LOOT_ROLL and w.__scripts.OnUpdate then watch = w end
end
local function Look(seconds) watch.__scripts.OnUpdate(watch, seconds or 5) end
local wasID, wasName = WORLD.instanceID, WORLD.instance
WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, 9300, "Look Keep"
Fire("PLAYER_ENTERING_WORLD", false, false)
Close()
Forget()
WORLD.party, WORLD.visible = together, { ["Kett Longstride"] = true, ["Sela Marrow"] = true }
PICTURES = {}
Look(2)
check(#PICTURES == 0, "the group looked over: not before a few seconds")
Look(3)
check(drawn("model:party") == 2 and Models.kept["Kett Longstride"] and Models.kept["Sela Marrow"] and Kept() == 2,
      "then whoever is near is caught: two of four")
PICTURES = {}
Look()
check(#PICTURES == 0, "and not caught again on the next look")
WORLD.visible, WORLD.combat = true, true
Look()
check(#PICTURES == 0, "nobody caught in a fight")
WORLD.combat = nil
Look()
check(drawn("model:party") == 2 and Kept() == 4, "out of it, the other two")
PICTURES = {}
Fire("PLAYER_REGEN_ENABLED")
check(#PICTURES == 0, "a fight over: nobody caught again so soon")
NOW = NOW + 30
Fire("PLAYER_REGEN_ENABLED")
check(drawn("model:party") == 4, "a fight over a while later: all four caught again, for the loot they put on")
WORLD.visible = false
ns.ShowRun(old)
WORLD.visible = true
NOW = NOW + 30
PICTURES = {}
Fire("PLAYER_REGEN_ENABLED")
check(#PICTURES == 0, "but not while on show: that makes them flicker")
Close()
Forget()
PICTURES = {}
db.options.portrait = "2d"
Look()
check(#PICTURES == 0, "in 2D nobody is caught")
db.options.portrait = "3d"
WORLD.raid = true
Look()
check(#PICTURES == 0, "nor in a raid: there a column catches whoever is in sight as it shows them")
WORLD.raid = nil
-- Out of the dungeon, with no run going: questing in a party catches nobody.
WORLD.inInstance = false
Fire("PLAYER_ENTERING_WORLD", false, false)
WORLD.instanceID, WORLD.instance = wasID, wasName
Forget()
PICTURES = {}
Look()
Fire("PLAYER_REGEN_ENABLED")
check(#PICTURES == 0, "with no run going, nobody is caught")
-- Up to MAX_KEPT players are kept: the one caught longest ago goes
-- first, never one on show.
for i = 1, Models.MAX_KEPT do
    NOW = NOW + 1
    Models.For("Stranger " .. i, "party1")
end
Models.kept["Stranger 1"].col = true
NOW = NOW + 1
Models.For("Stranger 0", "party1")
check(Kept() == Models.MAX_KEPT and Models.kept["Stranger 1"] and not Models.kept["Stranger 2"] and Models.kept["Stranger 0"],
      ("%d players kept at most: the one caught longest ago makes room, unless on show"):format(Models.MAX_KEPT))
Models.kept["Stranger 1"].col = nil
Forget()
WORLD.party, WORLD.visible = {}, false
ns.ShowRun(old)

-- Saved looks from earlier versions are dropped when the addon loads.
old.players["Kett Longstride"].race, old.players["Kett Longstride"].gear = "Orc", { [1] = 5001 }
Fire("ADDON_LOADED", "ThatLuckyBastard")
check(old.players["Kett Longstride"].race == nil and old.players["Kett Longstride"].gear == nil,
      "saved looks from earlier versions are dropped at load")

-- Quest items last.
print("-- quest items")
ITEMS[200] = { 1, 0, 12, 4 }      -- a quest item
ITEMS[201] = { 2, 90000, 4, 2 }   -- an expensive green, named to sort after it
WORLD.inInstance, WORLD.party = true, { { "Borin Oak", "WARRIOR", "TANK" } }
Fire("PLAYER_ENTERING_WORLD", false, false)
Fire("GROUP_ROSTER_UPDATE")
Loot(("You receive loot: %s."):format(ItemLink(200, "Aaa Quest Thing", 1)))
Loot(("You receive loot: %s."):format(ItemLink(201, "Zzz Green", 2)))
Loot(("You receive loot: %s."):format(ItemLink(103, "Broken Fang", 0)))
local function lastItem(sortItems, grouped)
    db.options.sortItems, db.options.groupByCategory = sortItems, grouped
    local sum = ns.Summarize(db.active)
    for _, p in ipairs(sum.players) do
        if p.name == "Mira Vale" then
            local items = p.all.items
            return ns.ItemName(items[#items])
        end
    end
end
check(lastItem("value", false) == "Aaa Quest Thing", "ungrouped, by value: the quest item is last")
check(lastItem("name", false) == "Aaa Quest Thing", "ungrouped, by name: still last, despite its name")
db.options.sortItems, db.options.groupByCategory = "value", true
TEXTLOG = {}
ns.ShowWindow()
-- Within my own column: the group titles in the order they were drawn.
local seen, mine = {}, false
for i, text in ipairs(TEXTLOG) do
    if text:find("Mira Vale", 1, true) then
        mine = true
    elseif mine and (text:find("Juno Ash", 1, true) or text:find("Kett Longstride", 1, true)) then
        mine = false
    elseif mine then
        for _, word in ipairs({ "Junk", "Quest", "Green BoE" }) do
            if text:find(word, 1, true) and not seen[word] then seen[word] = i end
        end
    end
end
check(seen.Quest and seen.Junk and seen["Green BoE"] and seen.Quest > seen.Junk and seen.Junk > seen["Green BoE"],
      "grouped: the Quest group comes last, after Junk")
db.options.alignItems = true
ns.Rerender()
db.options.groupByCategory = false
ns.Rerender()
db.options.alignItems, db.options.groupByCategory = false, true

-- Unlimited history.
print("-- unlimited")
db.options.maxHistory = 99999
for i = 1, 500 do table.insert(db.history, { players = {}, startedAt = i }) end
ns.TrimHistory()
check(#db.history >= 500, "unlimited keeps everything (" .. #db.history .. " runs)")
db.options.maxHistory = 30
ns.TrimHistory()
check(#db.history == 30, "back to 30 trims again")
ns.ToggleOptions(); ns.ToggleOptions()

print(FAILED and (FAILED .. " check(s) FAILED") or "all checks passed (pictures, quest order, unlimited)")
