-- Round 1 after the audit of 1.0.0 (2026-12-31), the small things: /tlb
-- stop asks before ending a dungeon run; deleting a run shuts the windows
-- about it; a farm's items per hour over its time farming; a zone's item
-- values count your share of a split item; "who got it last" keeps your
-- own characters; a link posted by another of your characters; names in
-- a list of prices; a farm shared with you has no "Your average"; the
-- souvenir screenshot is of the run that raced; Defaults with the Options
-- shut; /tlb theme with the welcome open.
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
local o = db.options
o.ticker, o.popupLeave, o.streak, o.bets, o.hints = false, false, false, false, false
db.welcomeDue = nil
local me = WORLD.me
local main = ThatLuckyBastardFrame
local strip = ns.FarmStrip

ITEMS[400] = { 2, 20000, 4, 2 }  -- green BoE, 2g
ITEMS[402] = { 1, 4000, 7, 0 }   -- cloth, 40s
local green, cloth = ItemLink(400, "Green Gloves", 2), ItemLink(402, "Silk Cloth", 1)
local A = "Borin Oak"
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
local function Get(who, link, n)
    for _ = 1, n or 1 do
        Loot(who == me and ("You receive loot: %s."):format(link) or ("%s receives loot: %s."):format(who, link))
    end
    RunTimers()
end

print("-- /tlb stop asks before ending a dungeon run")
AUTO_YES = {} -- (the suites answer Yes by themselves; here the question is the matter)
WORLD.party = { { A, "WARRIOR", "TANK" } }
local run = Enter(7001, "Keep")
NOW = NOW + 60
Get(me, green)
POPUPS = {}
SlashCmdList.THATLUCKYBASTARD("stop")
RunTimers()
check(#POPUPS == 1 and POPUPS[1].which == "THATLUCKYBASTARD_END_RUN" and POPUPS[1].a == "Keep", "it asks: End this run now?")
check(db.active == run and #db.history == 0, "and nothing has ended yet")
StaticPopupDialogs.THATLUCKYBASTARD_END_RUN.OnAccept()
RunTimers()
check(db.history[1] == run and db.active ~= run and ns.ViewedRun() == run, "Yes: the run ends, and the window is on it")
main:Hide()
Leave()
-- A farm stops at once, as the word says.
NOW = NOW + 3600
WORLD.map = 1454
WORLD.party = {}
Fire("GROUP_ROSTER_UPDATE")
SlashCmdList.THATLUCKYBASTARD("start")
RunTimers()
local farm = db.active
NOW = NOW + 60
Get(me, cloth)
POPUPS = {}
SlashCmdList.THATLUCKYBASTARD("stop")
RunTimers()
check(#POPUPS == 0 and db.history[1] == farm, "a farm stops at once: no question")
main:Hide()
AUTO_YES = { THATLUCKYBASTARD_END_RUN = true }

print("-- deleting a run shuts the windows about it")
ns.OpenRunWindow("paper", run)
ns.OpenRunWindow("analysis", run)
check(ThatLuckyBastardPaperFrame:IsShown() and ThatLuckyBastardAnalysisFrame:IsShown(), "(the Front page and Analysis open on a run)")
ns.DeleteRun(run)
RunTimers()
check(not ThatLuckyBastardPaperFrame:IsShown() and not ThatLuckyBastardAnalysisFrame:IsShown(), "the run deleted: both shut")
ns.OpenRunWindow("analysis", farm)
ns.TogglePin(farm)
ns.TogglePin(farm)
check(ThatLuckyBastardAnalysisFrame:IsShown(), "a redraw for another reason leaves a window on its run")
ThatLuckyBastardAnalysisFrame:Hide()
main:Hide()

print("-- a farm's items per hour: over the time farming, like its gold")
NOW = NOW + 7200
SlashCmdList.THATLUCKYBASTARD("start")
RunTimers()
local long = db.active
NOW = NOW + 1800
Get(me, cloth, 10)
NOW = NOW + 1800 -- an hour farming, ten cloth
Enter(7002, "Side Keep")
NOW = NOW + 1800
Get(me, green)
NOW = NOW + 1800 -- and an hour in a dungeon
Leave()
strip.yes.__scripts.OnClick(strip.yes)
RunTimers()
check(db.active == long and long.dungeons and long.dungeons[1].t == 3600 and ns.FarmTime(long) == 3600,
      "(an hour farming, an hour in a dungeon taken in)")
SlashCmdList.THATLUCKYBASTARD("stop")
RunTimers()
TEXTLOG = {}
ns.ShowRun(long)
RunTimers()
local rates = {}
for _, t in ipairs(TEXTLOG) do
    local rate = Plain(t):match("^[%d.]+/h$")
    if rate then rates[#rates + 1] = rate end
end
check(#rates == 1 and rates[1] == "10/h", "ten cloth in the hour farming: 10/h, not 5/h over the two hours ("
      .. table.concat(rates, " ") .. ")")
main:Hide()

print("-- a zone's item values: your share of a split item")
NOW = NOW + 7200
WORLD.map = 1500
WORLD.party = { { A, "WARRIOR", "TANK" } }
Fire("GROUP_ROSTER_UPDATE")
SlashCmdList.THATLUCKYBASTARD("start")
RunTimers()
local split = db.active
NOW = NOW + 600
Get(me, green)
Get(me, cloth)
local eGreen, eCloth
for _, e in pairs(split.players[me].items) do
    if e.link == green then eGreen = e else eCloth = e end
end
ns.SetSplit(split, eGreen, me, { me, A })      -- shared in two
ns.SetSplit(split, eCloth, me, { A })          -- given away
NOW = NOW + 600
SlashCmdList.THATLUCKYBASTARD("stop")
RunTimers()
main:Hide()
local zone = db.farms[ns.FarmKey(split)]
local vGreen, vCloth
for _, it in pairs(zone and zone.items or {}) do
    if it.link == green then vGreen = it.v elseif it.link == cloth then vCloth = it.v end
end
check(vGreen == 10000, "an item split in two counts for half in the zone's figures: " .. tostring(vGreen))
check(vCloth == 0, "one given away counts for nothing: " .. tostring(vCloth))
WORLD.party = {}
Fire("GROUP_ROSTER_UPDATE")

print("-- who got it last: your own characters are kept")
db.drops[9999] = {
    a = { n = 3, q = 3, at = NOW - 200 * 86400, by = me },
    b = { n = 3, q = 3, at = NOW - 200 * 86400, by = "Old Alt" },
    c = { n = 3, q = 3, at = NOW - 200 * 86400, by = "Passing Stranger" },
    d = { n = 3, q = 3, at = NOW - 10 * 86400, by = "Recent Stranger" },
}
db.history[#db.history].owner = "Old Alt" -- a run another of your characters recorded
ns.TrimDrops()
check(db.drops[9999].a.by == me, "your own name is not forgotten after 90 days")
check(db.drops[9999].b.by == "Old Alt", "nor another of your characters'")
check(db.drops[9999].c.by == nil and db.drops[9999].d.by == "Recent Stranger", "a stranger's still is, after 90 days and not before")
db.history[#db.history].owner = nil

print("-- a link posted by another of your characters opens your own run")
local alts = db.history[1]
alts.owner = "Old Alt"
local id = ns.ShareId(alts)
SENT = {}
SetItemRef("addon:ThatLuckyBastard:run:" .. id .. ":Old Alt")
RunTimers()
check(main:IsShown() and ns.ViewedRun() == alts, "the run opens")
check(#SENT == 0, "and nobody is whispered")
alts.owner = nil
main:Hide()

print("-- a farm shared with you has no 'Your average'")
local theirs = { name = "Somewhere", manual = true, zone = 1454, sharedBy = "Lichy Val", startedAt = NOW - 3600,
                 endedAt = NOW, players = { ["Lichy Val"] = { items = {} } } }
check(db.farms[1454] ~= nil and ns.FarmZone(theirs) == nil, "your own zone's figures are not held against it")
theirs.sharedBy = nil
check(ns.FarmZone(theirs) ~= nil, "(they are against a farm of yours)")

print("-- a list of prices: names in any alphabet, no control characters")
WORLD.party = { { A, "WARRIOR", "TANK" }, { "Дмитрий", "MAGE", "DAMAGER" } }
local priced = Enter(7003, "Price Keep")
Get(A, green)
local key = (ns.EntryKey(green):gsub("^item:", ""):gsub(":+$", ""))
Fire("CHAT_MSG_ADDON", "TLB", ("L%s,30000,0,%s"):format(key, "Дмитрий"), "PARTY", A)
check(priced.sync and priced.sync[key] and priced.sync[key].by == "Дмитрий", "a Cyrillic name in a list is taken")
Fire("CHAT_MSG_ADDON", "TLB", ("L%s,10000,0,%s"):format(key, "Aa\1ron"), "PARTY", A)
check(priced.sync[key].by == "Дмитрий", "a name with a control character is not")
Leave()
WORLD.party = {}
Fire("GROUP_ROSTER_UPDATE")

print("-- Defaults answered with the Options shut put the accent back too")
o.accent, o.accentCustom = "custom", { 1, 0, 0 }
ns.ApplyAccent()
check(ns.ACCENT[1] == 1 and ns.ACCENT[2] == 0, "(a red accent of your own)")
check(not ThatLuckyBastardOptionsFrame:IsShown(), "(the Options are shut)")
StaticPopupDialogs.THATLUCKYBASTARD_DEFAULTS.OnAccept()
check(o.accent ~= "custom" and not (ns.ACCENT[1] == 1 and ns.ACCENT[2] == 0), "the accent is the default one again, on screen too")
o = db.options
o.ticker, o.popupLeave, o.streak, o.bets, o.hints = false, false, false, false, false

print("-- /tlb theme with the welcome open: its ticks follow")
ns.ShowWelcome()
local painted = 0
for _, w in ipairs(FRAMES) do
    if rawget(w, "get") and rawget(w, "page") == nil and type(rawget(w, "Paint")) == "function" then
        local paint = w.Paint
        w.Paint = function(...) painted = painted + 1 return paint(...) end
    end
end
check(not ThatLuckyBastardOptionsFrame:IsShown(), "(the welcome open, the Options shut)")
painted = 0
SlashCmdList.THATLUCKYBASTARD("theme classic")
check(db.theme == "classic" and painted > 0, ("the welcome's controls are drawn again (%d)"):format(painted))
SlashCmdList.THATLUCKYBASTARD("theme modern")
ThatLuckyBastardWelcomeFrame:Hide()

print("-- the souvenir screenshot is of the run that raced")
local shots = 0
local realScreenshot = Screenshot
Screenshot = function() shots = shots + 1 end
o.ceremonyScreenshot, o.ceremonySound, o.race, o.popupLeave, o.useColumns, o.sortPlayers = true, false, true, true, true, "podium"
local driver
for _, w in ipairs(FRAMES) do
    if rawget(w, "raceDriver") then driver = w end
end
local function RaceOver()
    driver.__scripts.OnUpdate(driver, 0.01)
    NOW = NOW + 300
    driver.__scripts.OnUpdate(driver, 0.01)
end
local function Raced(id)
    NOW = NOW + 7200
    WORLD.party = { { A, "WARRIOR", "TANK" } }
    local s = Enter(id, "Race Keep " .. id)
    NOW = NOW + 60
    Get(me, green)
    Get(A, cloth)
    NOW = NOW + 60
    Leave()
    return s
end
local first = Raced(7101)
check(main:IsShown() and ns.Racing(), "(left: the window opens, and the race is on)")
RaceOver()
check(not ns.Racing(), "(the race is over)")
RunTimers()
check(shots == 1, "left on the run that raced: its screenshot is taken")
main:Hide()
local second = Raced(7102)
RaceOver()
ns.ShowRun(first) -- stepped to another run before the photo
RunTimers()
check(shots == 1, "stepped to another run within the moment before it: no screenshot of that one")
main:Hide()
EndPlays()
Screenshot = realScreenshot
o.ceremonyScreenshot = false

print(FAILED and (FAILED .. " check(s) FAILED") or "all checks passed (round 1: small things)")
