-- The probe for the price sync to come (Sync.lua): /tlb probe sends a few
-- hidden addon messages to the player's group, only when asked, and
-- reports what became of them: how many the game took, how many came
-- back, whether they could be read. Nothing reaches chat, nobody is
-- named, and versions without it are not disturbed.
local ns = NS
local function check(ok, what)
    print((ok and "  ok    " or "  FAIL  ") .. what)
    if not ok then FAILED = (FAILED or 0) + 1 end
end
Fire("ADDON_LOADED", "ThatLuckyBastard")
Fire("PLAYER_LOGIN")
local db = ThatLuckyBastardDB
local shown = {}
local wasShow = ns.ShowText
ns.ShowText = function(label, text) shown[#shown + 1] = { label, text } end
local function Probe() SlashCmdList.THATLUCKYBASTARD("probe") end
-- The game's side: takes the first `room` messages, holds back the rest
-- (answer 3), and returns the player's own to them.
local room, echo = 10, true
Enum.SendAddonMessageResult = { Success = 0, AddonMessageThrottle = 3 }
C_ChatInfo.SendAddonMessage = function(prefix, text, channel, target)
    SENT[#SENT + 1] = { prefix, text, channel, target }
    if room <= 0 then return 3 end
    room = room - 1
    if echo then Fire("CHAT_MSG_ADDON", prefix, text, channel, "Mira") end
    return 0
end
local function Finish()
    for _ = 1, 4 do RunTimers() end
end

print("-- alone: nothing is sent")
Probe()
Finish()
check(#SENT == 0 and db.probes == nil and #shown == 0, "no group: no message, no report")

print("-- in a party")
WORLD.party = { { "Borin Oak", "WARRIOR" }, { "Sela", "MAGE" } }
Probe()
check(#SENT == 12, "twelve go at once")
Probe()
check(#SENT == 12, "a second probe waits for the first")
-- While it runs, one more slot opens every other message, and another
-- player's probe is heard.
local n = 0
local wasAfter = C_Timer.After
C_Timer.After = function(delay, fn)
    n = n + 1
    if n % 2 == 0 then room = room + 1 end
    return wasAfter(delay, fn)
end
Fire("CHAT_MSG_ADDON", "TLB", "Z7,xxxx", "PARTY", "Borin Oak")
Fire("CHAT_MSG_ADDON", "TLB", "Z8,xxxx", "PARTY", "Borin Oak")
Finish()
C_Timer.After = wasAfter
check(#SENT == 36, "then twenty-four, one at a time: thirty-six in all")
local all = true
for _, m in ipairs(SENT) do
    if m[1] ~= "TLB" or m[3] ~= "PARTY" or m[4] ~= nil or not m[2]:match("^Z%d+,x+$") or #m[2] > 240 then all = false end
end
check(all, "all on the party's hidden channel, a number and padding, under the size limit")
check(#CHAT_SENT == 0, "nothing to chat")
local text = db.probes and db.probes[1] and db.probes[1].text or ""
check(#shown == 1 and shown[1][1] == "Probe" and shown[1][2] == text, "the report opens to copy, and is kept in the saved data")
check(text:find("Channel PARTY, group of 2, outside", 1, true) ~= nil, "it says where")
check(text:find("At once: 12 sent, 10 accepted", 1, true) ~= nil, "how many went at once")
local steady = tonumber(text:match("Then one every 0.5 s: 24 sent, (%d+) accepted"))
check(steady and steady > 0 and steady < 24, "how many of the rest (some held back)")
check(text:find("held back = 3", 1, true) ~= nil and text:find("0 x" .. (10 + steady), 1, true) ~= nil and text:find("3 x", 1, true) ~= nil,
      "what the game answered")
check(text:find(("Came back: %d of 36"):format(10 + steady), 1, true) ~= nil, "how many came back")
check(text:find("From other players: 2 messages, 1 players", 1, true) ~= nil, "another player's probe is counted")
check(not text:find("Mira", 1, true) and not text:find("Borin", 1, true), "nobody is named")
check(text:find("Unreadable: prefix 0, text 0, sender 0", 1, true) ~= nil, "all readable")

print("-- messages the game hides")
SENT, shown = {}, {}
local SECRET = {}
issecretvalue = function(v) return v == SECRET end
room, echo = 100, false
C_ChatInfo.SendAddonMessage = function(prefix, text, channel)
    SENT[#SENT + 1] = { prefix, text, channel }
    Fire("CHAT_MSG_ADDON", prefix, #SENT % 2 == 0 and SECRET or text, channel, #SENT % 3 == 0 and SECRET or "Mira")
end
WORLD.inInstance, WORLD.combat = true, true
local ok, err = pcall(function()
    Probe()
    Finish()
end)
text = db.probes[1].text
check(ok and #shown == 0, "done in a fight: the report waits, the keyboard stays the player's")
Fire("CHAT_MSG_ADDON", "TLB", "Z1,x", "PARTY", "Mira")
check(#shown == 0, "and nothing else opens it")
WORLD.inInstance, WORLD.combat = false, nil
issecretvalue = nil
Fire("PLAYER_REGEN_ENABLED")
check(#shown == 1 and shown[1][2] == text, "the fight over: it opens")
Fire("PLAYER_REGEN_ENABLED")
check(#shown == 1, "once")
check(ok, "hidden text and senders do not break it" .. (ok and "" or (": " .. tostring(err))))
check(text:find("inside (party), in a fight for 36 of 36 sends", 1, true) ~= nil, "in a dungeon, in a fight: said so")
check(text:find("Unreadable: prefix 0, text 18, sender 6", 1, true) ~= nil and text:find("Came back: 12 of 36", 1, true) ~= nil,
      "what could not be read is counted apart")
check(text:find("At once: 12 sent, 12 accepted", 1, true) ~= nil, "a game that answers nothing: taken as sent")

print("-- none come back; a raid; the group left; several reports")
for i = 1, 5 do
    SENT = {}
    C_ChatInfo.SendAddonMessage = function(prefix, msg, channel)
        SENT[#SENT + 1] = { prefix, msg, channel }
        if i == 5 and #SENT == 14 then WORLD.party = {} end
        return true
    end
    WORLD.raid = i == 4 or nil
    Probe()
    Finish()
    if i == 1 then
        text = db.probes[1].text
        check(text:find("Came back: 0 of 36", 1, true) ~= nil and text:find("None came back", 1, true) ~= nil, "none back: it says what that may mean")
    elseif i == 4 then
        check(SENT[1][3] == "RAID" and db.probes[1].text:find("Channel RAID", 1, true) ~= nil, "in a raid: the raid's channel")
    end
end
WORLD.raid = nil
check(#SENT == 14 and db.probes[1].text:find("The group was left before the end", 1, true) ~= nil, "the group left: it stops there and says so")
check(#db.probes == 5, "five reports kept, the newest first")

print("-- the rest is not disturbed")
WORLD.party = { { "Borin Oak", "WARRIOR" } }
SENT = {}
ok = pcall(Fire, "CHAT_MSG_ADDON", "TLB", "Z3," .. string.rep("x", 100), "PARTY", "Borin Oak")
check(ok and #SENT == 0, "a probe message heard outside a probe: ignored, no answer")
ns.ShowText = wasShow
