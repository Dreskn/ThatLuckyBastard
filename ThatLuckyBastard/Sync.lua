local _, ns = ...

-- Price sync. Everyone in a group who has the addon ends up valuing an
-- item at the same auction price, so the same loot is worth the same in
-- every window: breakdown, race, awards and bets alike.
--
-- How. When an item is looted, each player who has an auction price for
-- it (ns.PriceOffer: the price and its rank) may offer it to the group
-- by a hidden addon message on the group's own channel; never chat.
-- TradeSkillMaster's prices come first, then Auctionator's, the freshest
-- first; at the same rank, the sender whose name comes first. That rule needs no leader: whatever the order the offers arrive
-- in, every player lands on the same price. To keep it quiet, an offer
-- waits a moment first (the fresher the price, the shorter) and is not
-- sent when one as good was heard meanwhile; several items go in one
-- message. Players with no price addon take the group's prices.
--
-- The winner of an item is s.sync[key] = { p = price, a = age, by = name }
-- (and via = who passed it on, when it came in someone's list) on the
-- run in progress, and its price is written on every copy of the item in
-- the run (e.ah). Someone who arrives or reloads asks once ("H") and one
-- player answers with the list ("L"). When the run is over, s.sync is
-- dropped; s.priceBy keeps whose price the dearest items have.
--
-- A message can be lost (a reload, a fight, a group left for a moment),
-- so the winner repeats itself: whoever hears a price that loses to
-- their own says theirs again, a few seconds apart at most.
--
-- Only prices travel: Ignore, Split and the Auction/Vendor switch stay
-- each player's own. With the option off (Options, Loot: Sync prices)
-- nothing is sent and nothing is taken.
--
-- The game refuses addon messages during a fight (the user's probes of
-- 2026-12-10): what is to be sent then waits for its end (ns.SendGroup,
-- Share.lua, which also paces it with the links' whispers).
--
-- Messages, prefix TLB, on PARTY, RAID or INSTANCE_CHAT only (versions
-- up to 0.9.5 ignore what is not a whisper):
--   P<key>,<price>,<age>;...          offers: the sender's own prices
--   L<key>,<price>,<age>,<name>;...   the list: winners, each with whose
--   H                                 asks for the list
-- <key>: the item string as ns.EntryKey makes it, without "item:" and
-- its trailing colons. <age>: the price's rank, the lowest wins: 0
-- TradeSkillMaster's, 1 Auctionator's of today, one more per day (30 at
-- most), 31 Auctionator's of no known age.

local PREFIX = "TLB"
local ROOM = 250            -- characters in one message (the game takes 255)
local MAX_PRICE = 99999999999 -- copper: 9,999,999 gold
local MAX_AGE = 99
local MAX_KEYS = 2000       -- prices held in one run for items it does not have (yet)
local KEPT = 20             -- items whose "whose price" is kept after the run
local BATCH = 0.5           -- seconds offers wait to share a message
local AGAIN = 5             -- seconds before a price of mine is said again
local LIST_EVERY = 30       -- seconds between two lists of mine

-- Forever hides some values from addons in places (secret values).
local function Secret(v)
    return issecretvalue ~= nil and issecretvalue(v) and true or false
end

local function Say(msg)
    print(ns.BRAND .. ": " .. msg)
end

-- The channel everyone in the group hears: the instance group's when
-- there is one (a home party inside it would only reach its own).
local function Channel()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) then return "INSTANCE_CHAT" end
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
end
ns.GroupChannel = Channel

-- Is this sender me? The game may add the realm to a name.
local function IsMe(sender)
    local me = UnitName("player")
    if Ambiguate then sender = Ambiguate(sender, "none") end
    return sender == me or sender == ns.Me() or sender:match("^(.-)%-") == me
end

local function On()
    return ns.db ~= nil and ns.db.options.syncPrices ~= false
end

-- The run prices are agreed for: the one in progress (left for a moment
-- or paused too: the group goes on), unless it is a farm kept to yourself.
local function Live()
    local s = ns.db and ns.db.active
    if s and not s.solo then return s end
end

local function Key(link)
    return (ns.EntryKey(link):gsub("^item:", ""):gsub(":+$", ""))
end

-- Does a price of this rank (`age`), from this player, beat the one held?
local function Better(age, by, cur)
    return age < cur.a or (age == cur.a and by < cur.by)
end

local function Count(list)
    local n = 0
    for _ in pairs(list) do n = n + 1 end
    return n
end

-- The items the run has, by key: read once per run, then kept up.
local has, hasOf = {}, nil
local function Has(s, key)
    if hasOf ~= s then
        has, hasOf = {}, s
        for _, p in pairs(s.players) do
            for _, e in pairs(p.items) do
                if e.link then has[Key(e.link)] = true end
            end
        end
    end
    return has[key]
end

-- The winner's price on every copy of the item in the run.
local function Apply(s, key, price)
    if not Has(s, key) then return end
    for _, p in pairs(s.players) do
        for _, e in pairs(p.items) do
            if e.resolved and e.link and e.ah ~= price and ns.CanAuction(e) and Key(e.link) == key then e.ah = price end
        end
    end
end

local pending = {} -- [key] = { p, a, s }: my offers waiting for their moment

-- A price for an item, from `by` (`own`: said by `by` themself, whose
-- word on their own price is the last; `via`: who passed it on). True
-- when it is the winner now.
local function Take(s, key, price, age, by, own, via)
    local list = s.sync
    if type(list) ~= "table" then
        list = {}
        s.sync = list
    end
    local cur = list[key]
    if cur then
        if cur.by == by then
            if not own or (cur.p == price and cur.a == age) then return false end
        elseif not Better(age, by, cur) then
            return false
        end
    elseif not Has(s, key) and Count(list) >= MAX_KEYS then
        return false -- prices for items the run has always get in
    end
    cur = { p = price, a = age, by = by, via = via ~= by and via or nil }
    list[key] = cur
    Apply(s, key, price)
    -- An offer of mine that no longer beats it is not worth sending.
    local mine = pending[key]
    if mine and not Better(mine.a, ns.Me(), cur) then pending[key] = nil end
    return true
end

----------------------------------------------------------------------
-- Offering
----------------------------------------------------------------------

local out, outSet, outOf, flushing = {}, {}, nil, false
local said = {} -- [key] = when my price for it last went out (this session)

local Flush
local function Later(seconds)
    flushing = true
    C_Timer.After(seconds, Flush)
end

-- A price of mine in run `s` is to be said (again).
local function Queue(s, key)
    if outOf ~= s then out, outSet, outOf = {}, {}, s end
    if not outSet[key] then
        outSet[key] = true
        out[#out + 1] = key
    end
    if not flushing then Later(BATCH) end
end

function Flush()
    flushing = false
    local s = Live()
    -- The run is over, the option went off or the group is gone: nothing
    -- to say. Should it matter again, a price that loses to mine brings
    -- mine back (the listener below).
    if not s or s ~= outOf or not On() or not Channel() then
        out, outSet = {}, {}
        return
    end
    -- A fight holds what goes to the group: the offers wait here, to go
    -- together in as few messages as they fit once it is over.
    local _, held = ns.GroupWaiting()
    if held then return Later(2) end
    local me, now = ns.Me(), GetTime()
    local items, keys, size, left = {}, {}, 1, {}
    local function Send()
        if items[1] then
            if ns.SendGroup("P" .. table.concat(items, ";")) then
                for _, key in ipairs(keys) do said[key] = now end
            else
                for _, key in ipairs(keys) do left[#left + 1] = key end -- too many wait already: later
            end
        end
        items, keys, size = {}, {}, 1
    end
    for _, key in ipairs(out) do
        local rec = type(s.sync) == "table" and s.sync[key]
        if rec and rec.by == me then
            local item = ("%s,%.0f,%d"):format(key, rec.p, rec.a)
            if size + #item + 1 > ROOM then Send() end
            items[#items + 1] = item
            keys[#keys + 1] = key
            size = size + #item + 1
        end
    end
    Send()
    out, outSet = left, {}
    for _, key in ipairs(left) do outSet[key] = true end
    if left[1] then Later(5) end
end

-- The moment of an offer: mine is the winner unless a better one came.
local function Offer(key)
    local mine = pending[key]
    pending[key] = nil
    local s = Live()
    if not mine or mine.s ~= s or not On() or not Channel() then return end
    if not Take(s, key, mine.p, mine.a, ns.Me(), true) then return end
    Queue(s, key)
    ns.Refresh()
end

-- Someone said a price that loses to mine, or quoted mine wrong: they
-- did not hear it (a reload, a fight, a message lost). Mine again, but
-- not while it is on its way, nor more than once every AGAIN seconds.
local function Repeat(s, key)
    local last = said[key]
    if outSet[key] and outOf == s then return end
    if last and GetTime() - last < AGAIN then return end
    said[key] = GetTime()
    Queue(s, key)
end

-- Better prices speak first, so the others mostly need not.
local function Delay(age)
    return math.min(age, 5) * 0.4 + 0.3 + math.random() * 1.2
end

----------------------------------------------------------------------
-- Asking for the list, and answering
----------------------------------------------------------------------

local asked = {}           -- [startedAt] = true: asked for that run, this session
local asks, lists = 0, 0   -- "H" and "L" messages heard
local answering = false
local answeredAt           -- when my last list went

local function Ask(s)
    if asked[s.startedAt] then return end
    asked[s.startedAt] = true
    local heard = asks
    C_Timer.After(2 + math.random() * 6, function()
        -- Someone asked meanwhile: the answer to them is heard by all.
        if asks ~= heard or Live() ~= s or not On() or not Channel() then return end
        ns.SendGroup("H")
    end)
end

local function Answer(heard)
    answering = false
    local s = Live()
    -- Someone answered meanwhile: once is enough. Nor while much of mine
    -- still waits to go.
    if lists ~= heard or not s or not On() or not Channel() or type(s.sync) ~= "table" then return end
    if ns.GroupWaiting() >= 10 then return end
    answeredAt = GetTime()
    local items, size, full = {}, 1, false
    local function Send()
        if items[1] and not full and not ns.SendGroup("L" .. table.concat(items, ";")) then full = true end
        items, size = {}, 1
    end
    local keys = {}
    for key in pairs(s.sync) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local rec = s.sync[key]
        local item = ("%s,%.0f,%d,%s"):format(key, rec.p, rec.a, rec.by)
        if size + #item + 1 > ROOM then Send() end
        if full then return end
        items[#items + 1] = item
        size = size + #item + 1
    end
    Send()
end

----------------------------------------------------------------------
-- Hearing the group
----------------------------------------------------------------------

-- One item of a message: a key, a price, an age, and in a list a name.
local function Read(item, listed)
    local key, price, age, by
    if listed then
        key, price, age, by = item:match("^(%d[%d:%-]*),(%d+),(%d+),([^,;]+)$")
    else
        key, price, age = item:match("^(%d[%d:%-]*),(%d+),(%d+)$")
    end
    price, age = tonumber(price), tonumber(age)
    if not key or #key > 100 or not price or price < 1 or price > MAX_PRICE or not age or age > MAX_AGE then return end
    if listed and (#by > 64 or by:find("[%c|]")) then return end
    return key, price, age, by
end

local ears = CreateFrame("Frame")
ears:RegisterEvent("CHAT_MSG_ADDON")
ears:RegisterEvent("PLAYER_ENTERING_WORLD")
ears:SetScript("OnEvent", function(_, event, prefix, text, channel, sender)
    if event == "PLAYER_ENTERING_WORLD" then
        -- After a login, a reload or the way in: what was said meanwhile.
        C_Timer.After(4, function()
            local s = Live()
            if s and On() and Channel() then Ask(s) end
        end)
        return
    end
    if not ns.db or Secret(prefix) or prefix ~= PREFIX or Secret(channel) then return end
    -- The group's own channels only: a guild, a custom channel or a
    -- whisper could come from anyone.
    if channel ~= "PARTY" and channel ~= "RAID" and channel ~= "INSTANCE_CHAT" then return end
    if Secret(text) or Secret(sender) or type(text) ~= "string" or type(sender) ~= "string" then return end
    local kind = text:sub(1, 1)
    if kind ~= "P" and kind ~= "L" and kind ~= "H" then return end
    if IsMe(sender) or not Channel() then return end
    local s = Live()
    if not On() then
        -- What goes unheard now is asked for once the option is back on.
        if s then asked[s.startedAt] = nil end
        return
    end
    local from, me = Ambiguate and Ambiguate(sender, "none") or sender, ns.Me()
    if kind == "H" then
        asks = asks + 1
        if s and not answering and type(s.sync) == "table" and next(s.sync) then
            answering = true
            local heard = lists
            -- Not two lists of mine within LIST_EVERY seconds: a later ask waits.
            local wait = answeredAt and math.max(0, LIST_EVERY - (GetTime() - answeredAt)) or 0
            C_Timer.After(wait + 0.5 + math.random() * 2.5, function() Answer(heard) end)
        end
        return
    end
    if kind == "L" then lists = lists + 1 end
    if not s then return end
    local changed = false
    for item in text:sub(2):gmatch("[^;]+") do
        local key, price, age, by = Read(item, kind == "L")
        if key then
            local cur = type(s.sync) == "table" and s.sync[key]
            if by == me then
                -- A list quoting me: if it is not what I said, I say it again.
                if cur and cur.by == me and (cur.p ~= price or cur.a ~= age) then Repeat(s, key) end
            elseif Take(s, key, price, age, by or from, kind == "P", from) then
                changed = true
            elseif cur and cur.by == me then
                Repeat(s, key) -- it loses to mine, which they did not have
            end
        end
    end
    if changed then ns.Refresh() end
end)

----------------------------------------------------------------------
-- Core's side: a pickup, the end of a run; the window's: whose price
----------------------------------------------------------------------

-- An item was picked up in run `s` (anyone's): its price as agreed so
-- far, and my own offered if it could win. An item the game does not
-- know yet comes back by ns.SyncFilled once it does.
function ns.SyncPickup(s, e)
    if not On() or s ~= ns.db.active or s.solo or not Channel() then return end
    if not e.link then return end
    local key, me = Key(e.link), ns.Me()
    if hasOf == s then has[key] = true end
    if not e.resolved or not ns.CanAuction(e) then return end
    Ask(s)
    local cur = type(s.sync) == "table" and s.sync[key]
    if cur then e.ah = cur.p end
    -- Junk is valued at its vendor price: not worth a message.
    local waits = pending[key]
    if (waits and waits.s == s) or (cur and cur.by == me) or ns.VendorByDefault(e) then return end
    local price, age = ns.PriceOffer(e.link)
    price = price and math.floor(price)
    if not price or price < 1 or price > MAX_PRICE then return end
    if cur and not Better(age, me, cur) then return end
    pending[key] = { p = price, a = age, s = s }
    C_Timer.After(Delay(age), function() Offer(key) end)
end

-- The game came to know an item after its pickup (Core's ResolveItem):
-- if it is one of the run in progress, it is a pickup now.
function ns.SyncFilled(e)
    local s = ns.db and ns.db.active
    if not s or not On() then return end
    for _, p in pairs(s.players) do
        for _, held in pairs(p.items) do
            if held == e then return ns.SyncPickup(s, e) end
        end
    end
end

-- Is this entry's price the one agreed with the group in run `s`?
-- (Reprice leaves those alone while the run goes on.)
function ns.PriceAgreed(s, e)
    local rec = type(s.sync) == "table" and e.link and s.sync[Key(e.link)]
    return rec and rec.p == e.ah or false
end

-- The run is over (Core's StripRun): the list goes, but for the dearest
-- items priced by someone else a line of whose price it was stays,
-- "name<tab>key<tab>price" each.
function ns.SyncClose(s)
    local list = s.sync
    s.sync = nil
    if type(list) ~= "table" then return end
    local owner, used = ns.Me(s), {}
    for _, p in pairs(s.players) do
        for _, e in pairs(p.items) do
            if e.ah and e.link then
                local key = Key(e.link)
                local rec = list[key]
                if type(rec) == "table" and rec.p == e.ah and rec.by ~= owner and not used[key] then
                    used[key] = true
                    used[#used + 1] = { key = key, p = rec.p, by = rec.by }
                end
            end
        end
    end
    table.sort(used, function(a, b)
        if a.p ~= b.p then return a.p > b.p end
        return a.key < b.key
    end)
    local lines = {}
    for i = 1, math.min(#used, KEPT) do
        lines[i] = ("%s\t%s\t%.0f"):format(used[i].by, used[i].key, used[i].p)
    end
    s.priceBy = lines[1] and table.concat(lines, "\n") or nil
end

local keptText, kept -- the last s.priceBy read, and what it says
local function Kept(text)
    if text ~= keptText then
        keptText, kept = text, {}
        for by, key, price in text:gmatch("([^\t\n]+)\t([^\t\n]+)\t(%d+)") do
            kept[key] = { by = by, p = tonumber(price) }
        end
    end
    return kept
end

-- A line for an item's tooltip when its price in run `s` is someone
-- else's, nil otherwise (also once the price was changed since).
function ns.PriceFrom(s, e)
    if not s or not e.ah or not e.link then return end
    local key = Key(e.link)
    local rec = type(s.sync) == "table" and s.sync[key]
    if not rec and type(s.priceBy) == "string" then rec = Kept(s.priceBy)[key] end
    if not rec or rec.p ~= e.ah or rec.by == ns.Me(s) then return end
    -- The rank says where it came from, and for Auctionator's how old it is.
    local days = rec.a and rec.a - 1
    local old = days == -1 and " (TSM)" or (days == 0 and " (today)") or (days == 1 and " (1 day old)")
        or (days and days < 30 and (" (%d days old)"):format(days)) or ""
    -- A price read in someone's list is that someone's word for it.
    local via = rec.via and (", via " .. ns.DisplayName(rec.via)) or ""
    return ("Price from %s%s%s."):format(ns.DisplayName(rec.by), old, via)
end

-- /tlb sync: where it stands.
function ns.SyncStatus()
    if not On() then return Say("Price sync is off (Options, Loot).") end
    local s = Live()
    if not s or not Channel() then return Say("Price sync is on. No run in a group right now.") end
    local n, others, me = 0, 0, ns.Me()
    for key, rec in pairs(type(s.sync) == "table" and s.sync or {}) do
        if Has(s, key) then
            n = n + 1
            if rec.by ~= me then others = others + 1 end
        end
    end
    local waiting, held = ns.GroupWaiting()
    Say(("Price sync is on. This run: %d agreed, %d of them from the group.%s"):format(n, others,
        waiting > 0 and ((" %d to send%s."):format(waiting, held and ", after the fight" or "")) or ""))
end

----------------------------------------------------------------------
-- The probe: /tlb probe sends a few hidden addon messages to the group
-- and reports what became of them: whether they pass on this client,
-- come back readable (in a dungeon, in a fight), and how many go out
-- before the game holds them back. It is what the pace and the wait for
-- a fight's end above were measured with. Sent only when the player
-- types the command; a number and padding, nothing else. The report
-- opens once the probe is done, or once the fight is.
----------------------------------------------------------------------

local BURST = 12     -- messages sent at once
local STEADY = 24    -- then this many, one every GAP seconds
local GAP = 0.5
local WAIT = 3       -- seconds left for the last ones to come back
local REPORTS = 5    -- reports kept in the saved file
local PAD = string.rep("x", 100) -- about the size of a message of prices

local probe -- the probe going on, or nil
local waiting -- a report held back until the fight is over
local listener = CreateFrame("Frame")

-- The report to copy. Its box takes the keyboard, so never in a fight.
local function Open(text)
    ns.ShowText("Probe", text, "Selected. |cffffd100Ctrl+C|r to copy. No names in it.")
end

-- One message out. What the game answers is counted as it is: clients
-- differ (nothing, true or false, or a number: 0 sent, others refused).
local function Send(part)
    local p = probe
    local channel = Channel()
    if not channel then
        p.left = true
        return
    end
    p.seq = p.seq + 1
    p.tried[part] = p.tried[part] + 1
    if InCombatLockdown and InCombatLockdown() then p.combat = p.combat + 1 end
    p.sentAt[p.seq] = GetTime()
    local send = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
    local ok, result = pcall(send, PREFIX, ("Z%d,%s"):format(p.seq, PAD), channel)
    if not ok then
        p.errors = p.errors + 1
        p.lastError = tostring(result)
        return
    end
    local key = tostring(result)
    p.answers[key] = (p.answers[key] or 0) + 1
    local success = Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success
    if result == nil or result == true or (type(result) == "number" and result == (success or 0)) then
        p.accepted[part] = p.accepted[part] + 1
    end
end

listener:SetScript("OnEvent", function(self, event, prefix, text, channel, sender)
    if event == "PLAYER_REGEN_ENABLED" then
        -- The fight is over: the report that waited for it.
        self:UnregisterEvent(event)
        if waiting then
            local held = waiting
            waiting = nil
            Open(held)
        end
        return
    end
    local p = probe
    if not p then return end
    if Secret(prefix) then
        p.secretPrefix = p.secretPrefix + 1
        return
    end
    if prefix ~= PREFIX or Secret(channel) or channel == "WHISPER" then return end
    if Secret(text) then
        p.secretText = p.secretText + 1
        return
    end
    local seq = type(text) == "string" and tonumber(text:match("^Z(%d+),"))
    if not seq then return end
    if Secret(sender) then
        p.secretSender = p.secretSender + 1
        return
    end
    if type(sender) == "string" and IsMe(sender) then
        if p.sentAt[seq] and not p.back[seq] then
            p.back[seq] = true
            p.backs = p.backs + 1
            p.slowest = math.max(p.slowest, GetTime() - p.sentAt[seq])
        end
    else
        -- Someone else's probe: counted, never named.
        p.others = p.others + 1
        if not p.from[sender] then
            p.from[sender] = true
            p.senders = p.senders + 1
        end
    end
end)

local function Report(p)
    local lines = {}
    local function add(text, ...) lines[#lines + 1] = select("#", ...) > 0 and text:format(...) or text end
    add("%s %s probe, %s", ns.NAME, ns.VERSION or "?", date("%Y-%m-%d %H:%M", p.at))
    add("Channel %s, group of %d, %s, in a fight for %d of %d sends", p.channel, p.size,
        p.instance and ("inside (" .. tostring(p.instance) .. ")") or "outside", p.combat, p.seq)
    add("At once: %d sent, %d accepted", p.tried.burst, p.accepted.burst)
    add("Then one every %.1f s: %d sent, %d accepted", GAP, p.tried.steady, p.accepted.steady)
    local answers = {}
    for key, n in pairs(p.answers) do answers[#answers + 1] = ("%s x%d"):format(key, n) end
    table.sort(answers)
    local throttle = Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.AddonMessageThrottle
    add("The game answered: %s (held back = %s)", #answers > 0 and table.concat(answers, ", ") or "nothing", tostring(throttle))
    if p.errors > 0 then add("Errors: %d, the last: %s", p.errors, tostring(p.lastError):sub(1, 120)) end
    add("Came back: %d of %d, the slowest after %.2f s", p.backs, p.seq, p.slowest)
    add("Unreadable: prefix %d, text %d, sender %d", p.secretPrefix, p.secretText, p.secretSender)
    add("From other players: %d messages, %d players", p.others, p.senders)
    if p.left then add("The group was left before the end.") end
    if p.backs == 0 and p.secretPrefix + p.secretText + p.secretSender == 0 then
        add("None came back: this client may not return your own, or none passed. A second player on the addon would tell.")
    end
    return table.concat(lines, "\n")
end

local function Finish()
    local p = probe
    probe = nil
    listener:UnregisterEvent("CHAT_MSG_ADDON")
    local text = Report(p)
    local db = ns.db
    db.probes = db.probes or {}
    table.insert(db.probes, 1, { at = p.at, text = text })
    while #db.probes > REPORTS do table.remove(db.probes) end
    if InCombatLockdown and InCombatLockdown() then
        waiting = text
        listener:RegisterEvent("PLAYER_REGEN_ENABLED")
        Say(("Probe done: %d of %d came back. The report opens after the fight."):format(p.backs, p.seq))
    else
        Say(("Probe done: %d of %d came back. /reload keeps the report in the saved file."):format(p.backs, p.seq))
        Open(text)
    end
end

local function Step()
    local p = probe
    if not p then return end
    if p.left or p.tried.steady >= STEADY then
        C_Timer.After(WAIT, Finish)
        return
    end
    Send("steady")
    C_Timer.After(GAP, Step)
end

-- /tlb probe
function ns.Probe()
    if probe then return Say("The probe is running.") end
    local channel = Channel()
    if not channel then return Say("Join a group first, any group: the probe sends to your group.") end
    local inside, kind = IsInInstance()
    probe = {
        at = time(), channel = channel, size = math.max(GetNumGroupMembers() or 0, 1), instance = inside and (kind or "?") or nil,
        seq = 0, combat = 0, errors = 0, backs = 0, slowest = 0, others = 0, senders = 0,
        secretPrefix = 0, secretText = 0, secretSender = 0,
        tried = { burst = 0, steady = 0 }, accepted = { burst = 0, steady = 0 },
        answers = {}, sentAt = {}, back = {}, from = {},
    }
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
    listener:RegisterEvent("CHAT_MSG_ADDON")
    Say(("Probe: %d hidden messages to your group over %d seconds. Nobody sees them."):format(BURST + STEADY,
        STEADY * GAP + WAIT))
    for _ = 1, BURST do Send("burst") end
    C_Timer.After(GAP, Step)
    return true
end
