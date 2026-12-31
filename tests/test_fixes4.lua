-- Round 1 after the audit of 1.0.0 (2026-12-31), the parts about faults
-- and saved runs: the error store (a fault in an event handler, a timer,
-- a tooltip line or a redraw is kept for the report and handed on); a
-- farm switched to solo keeps who rolled or passed, so it packs; runs
-- older versions left unpackable are put right at the save; prices from
-- a price addon are whole copper; the report says what did not pack.
local ns = NS
local function check(ok, what)
    print((ok and "  ok    " or "  FAIL  ") .. what)
    if not ok then FAILED = (FAILED or 0) + 1 end
end
local function Said(text)
    for _, line in ipairs(PRINTED or {}) do
        if tostring(line):find(text, 1, true) then return true end
    end
    return false
end
-- What the addon prints, kept.
PRINTED = {}
local realPrint = print
function print(...)
    PRINTED[#PRINTED + 1] = table.concat({ tostring((...)) }, " ")
    return realPrint(...)
end

Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
Fire("PLAYER_ENTERING_WORLD", true, false)
local db = ThatLuckyBastardDB
local o = db.options
o.ticker, o.streak, o.popupLeave, o.race = false, false, false, false
local H = "|HlootHistory:%d|h[Loot]|h: "
local ME = WORLD.me

ITEMS[300] = { 1, 4000, 7, 0 }   -- cloth, 40s
ITEMS[301] = { 2, 20000, 4, 2 }  -- green BoE, 2g
ITEMS[501] = { 3, 50000, 4, 1 }  -- a blue, bound on pickup
local cloth, green, sword = ItemLink(300, "Runecloth", 1), ItemLink(301, "Green Boots", 2), ItemLink(501, "Sword", 3)

print("-- faults: kept, said once, handed on")
local handed = {}
ERROR_HANDLER = function(err) handed[#handed + 1] = err end
check(db.errors == nil and ns.ReportText():find("Errors: none", 1, true), "no fault yet: the report says none")
ns.Fault("Interface/AddOns/ThatLuckyBastard/Core.lua:12: attempt to index a nil value", "CHAT_MSG_LOOT")
check(#db.errors == 1 and db.errors[1].e == "Core.lua:12: attempt to index a nil value" and db.errors[1].w == "CHAT_MSG_LOOT"
      and db.errors[1].n == 1 and db.errors[1].v == ns.VERSION, "a fault is kept: its file and line, where, the version")
check(#handed == 1 and handed[1]:find("Core.lua:12", 1, true), "and goes on to the game's error handler, whole")
check(Said("an error happened. /tlb report has it."), "said once in your own chat frame")
PRINTED = {}
ns.Fault("Interface/AddOns/ThatLuckyBastard/Core.lua:12: attempt to index a nil value", "CHAT_MSG_LOOT")
check(#db.errors == 1 and db.errors[1].n == 2 and #handed == 2, "the same fault again: counted, not listed twice")
check(not Said("an error happened"), "and not said a second time")
ns.Fault("Social.lua:3: oops", "tooltip", true)
check(#db.errors == 2 and db.errors[1].w == "tooltip" and #handed == 2, "a quiet fault is kept, and goes no further")
for i = 1, 12 do ns.Fault(("Data.lua:%d: boom"):format(i), "timer", true) end
check(#db.errors == 10 and db.errors[1].e == "Data.lua:12: boom", "ten are kept, the newest first")
ns.Fault(("x"):rep(500), "timer", true)
check(#db.errors[1].e == 200, "a long message is cut to 200 characters")
local report = ns.ReportText()
check(report:find("Errors: 10", 1, true) and report:find("1x Data.lua:12: boom (timer, " .. ns.VERSION, 1, true),
      "the report lists them: how often, what, where, the version")
check(not report:find("Last error", 1, true), "in place of the old one-line 'Last error'")

print("-- faults: where they are caught")
db.errors, handed = nil, {}
-- An event handler: a loot line the addon chokes on.
local realSummarize = ns.Summarize
local loaded = db.active
WORLD.inInstance, WORLD.instanceID, WORLD.instance = true, 9001, "Test Keep"
WORLD.party = { { "Bryn Ash", "WARRIOR", "TANK" } }
Fire("PLAYER_ENTERING_WORLD", false, false)
Fire("GROUP_ROSTER_UPDATE")
local run = db.active
local realCan = ns.CanAuction
ns.CanAuction = function() error("made-up fault") end
local ok = pcall(Loot, ("You receive loot: %s."):format(green))
ns.CanAuction = realCan
check(ok and db.errors and db.errors[1].w == "CHAT_MSG_LOOT" and db.errors[1].e:find("made-up fault", 1, true) and #handed == 1,
      "a fault in an event handler: kept with the event's name, handed on, and the game goes on")
Loot(("You receive loot: %s."):format(cloth))
RunTimers()
check(run.players[ME] and next(run.players[ME].items) ~= nil, "the next loot line is recorded as ever")
-- A timer.
ns.After(1, function() error("timer fault") end)
ok = pcall(RunTimers)
check(ok and db.errors[1].w == "timer" and db.errors[1].e:find("timer fault", 1, true), "a fault in a timer: kept as 'timer'")
-- A redraw.
ns.ShowRun(run)
RunTimers()
ns.Summarize = function() error("redraw fault") end
ok = pcall(ns.Rerender)
ns.Summarize = realSummarize
check(ok and db.errors[1].w == "redraw" and db.errors[1].e:find("redraw fault", 1, true), "a fault in a redraw: kept as 'redraw'")
TEXTLOG = {}
ns.Rerender()
RunTimers()
check(#TEXTLOG > 0, "and the next redraw draws as any other")
ThatLuckyBastardFrame:Hide()
ERROR_HANDLER = function(err) error(err, 0) end
db.errors = nil

print("-- a farm switched to solo keeps who rolled or passed")
WORLD.inInstance = false
Fire("PLAYER_ENTERING_WORLD", false, false)
RunTimers()
ThatLuckyBastardFrame:Hide()
WORLD.map = 1454
WORLD.party = { { "Tam Vell", "ROGUE", "DAMAGER" }, { "Sela Marrow", "MAGE", "DAMAGER" } }
Fire("GROUP_ROSTER_UPDATE")
SlashCmdList.THATLUCKYBASTARD("start")
RunTimers()
local farm = db.active
check(farm and farm.manual and farm.players["Tam Vell"] and farm.players["Sela Marrow"], "a group farm, three players")
Loot((H .. "%s passed on: %s"):format(1, "Tam Vell", sword))
Loot((H .. "You have selected Need for: %s"):format(1, sword))
Loot((H .. "You won: %s"):format(1, sword))
Loot(("You receive loot: %s."):format(sword))
RunTimers()
ns.SetFarmSolo(true)
RunTimers()
check(farm.players["Tam Vell"] ~= nil, "going solo, the one who passed on a roll stays")
check(farm.players["Sela Marrow"] == nil, "the one with nothing recorded leaves, as before")
SlashCmdList.THATLUCKYBASTARD("stop")
RunTimers()
ThatLuckyBastardFrame:Hide()
check(db.history[1] == farm and ns.PackRun(farm) ~= nil, "and the farm packs")
ns.SetFarmSolo(false)

print("-- runs older versions left unpackable are put right at the save")
-- As 1.0.0 left them: roll figures of someone gone, a price with a fraction.
local old = db.history[1]
old.players["Tam Vell"] = nil
check(select(2, ns.PackRun(old)) == "rollStats", "roll figures of someone no longer in the farm: it does not pack")
local second = db.history[2]
local entry
for _, e in pairs(second.players[ME].items) do entry = entry or e end
entry.ah = 1234.5
check(ns.PackRun(second) == nil, "a price with a fraction of a copper: it does not pack either")
local saved = Reload()
db = saved
check(ns.IsPacked(db.history[1]) and ns.IsPacked(db.history[2]), "after a logout both are saved packed")
check(db.packFails == nil and not ns.ReportText():find("Not packed", 1, true), "and the report has nothing to say")
local back
for _, e in pairs(db.history[2].players[ME].items) do
    if e.ah == 1235 then back = e end
end
check(back ~= nil, "the price came back rounded to a whole copper")
check((db.history[1].rollStats or {})["Tam Vell"] == nil and db.history[1].players[ME] ~= nil,
      "the farm came back without the figures of who had gone")

print("-- the report says what did not pack")
db.history[1].players[ME].oddity = 1 -- nothing a code has a place for
db.history[2].players[ME].oddity = 1
Fire("PLAYER_LOGOUT")
check(type(db.packFails) == "table" and next(db.packFails) ~= nil, "a run that does not pack is counted, with why")
report = ns.ReportText()
check(report:find("Not packed at the last logout: 2 (player.oddity x2)", 1, true) ~= nil,
      "the report: how many, and the field in the way: " .. (report:match("Not packed[^\n]*") or "?"))
db.history[1].players[ME].oddity, db.history[2].players[ME].oddity = nil, nil
Fire("PLAYER_LOGOUT")
check(db.packFails == nil, "packed at the next save: nothing left to report")

print("-- prices from a price addon are whole copper")
Auctionator = { API = { v1 = { GetAuctionPriceByItemLink = function() return 20000.4 end,
                               GetAuctionAgeByItemLink = function() return 0 end } } }
check(ns.AuctionPrice(green) == 20000, "a fraction is rounded where the price comes in")
local price = ns.PriceOffer(green)
check(price == 20000, "the same for the price offered to the group")
Auctionator.API.v1.GetAuctionPriceByItemLink = function() return 0.2 end
check(ns.AuctionPrice(green) == nil, "less than half a copper is no price")
Auctionator.API.v1.GetAuctionPriceByItemLink = function() return 0 / 0 end
check(ns.AuctionPrice(green) == nil, "nor is a figure that is not a number")
Auctionator = nil

print("-- the report: a farm set aside shows beside a run")
db.farmAside = { manual = true, players = {}, startedAt = NOW }
db.active = db.active or { name = "Test Keep", players = {}, startedAt = NOW }
report = ns.ReportText()
check(report:find("Now: a run, going, a farm set aside", 1, true) ~= nil or report:find("Now: a farm", 1, true) ~= nil,
      "with a run going: " .. (report:match("Now:[^\n]*") or "?"))
check((report:match("Now:[^\n]*") or ""):find("a farm set aside", 1, true) ~= nil, "'a farm set aside' is said")
db.farmAside = nil

print(FAILED and (FAILED .. " check(s) FAILED") or "all checks passed (round 1: faults and saved runs)")
