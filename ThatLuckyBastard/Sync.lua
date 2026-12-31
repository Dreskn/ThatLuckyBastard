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
-- Trust. Anyone in the group can say any price, and a list can say it in
-- another player's name: nothing in a message proves either. Two guards
-- (1.0.1). A price more than FAR times above or below the one my own
-- price addon gives is set aside: it stays in the list as the group's
-- (rec.far) but is not written on the run's items, which keep what they
-- had, and it is left out of the lists I send. And a list that quotes me
-- for a price I do not hold as mine is answered with my own, which
-- every player takes as my last word. A player with no price addon has
-- nothing to compare with, and takes what comes: said in DETAILS.
--
-- The game refuses addon messages during a fight (measured on
-- 2026-12-10, with a probe command since removed): what is to be sent
-- then waits for its end (ns.SendGroup,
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
local FAR = 10              -- times above or below my own price: set aside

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

-- Is this price far from the one my own price addon gives for the item?
-- Never with no price of my own.
local function Far(link, price)
    local own = ns.TodaysPrice(link)
    return own ~= nil and (price > own * FAR or price * FAR < own)
end

-- The winner's price on every copy of the item in the run, unless it is
-- far from mine (rec.far: set aside, the copies keep what they had).
local function Apply(s, key, rec)
    rec.far = nil
    if not Has(s, key) then return end
    local far
    for _, p in pairs(s.players) do
        for _, e in pairs(p.items) do
            if e.resolved and e.link and ns.CanAuction(e) and Key(e.link) == key then
                if far == nil then far = rec.by ~= ns.Me() and Far(e.link, rec.p) end
                if not far and e.ah ~= rec.p then e.ah = rec.p end
            end
        end
    end
    rec.far = far or nil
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
    Apply(s, key, cur)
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
    ns.After(seconds, Flush)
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
    ns.After(2 + math.random() * 6, function()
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
        if not rec.far then -- what I set aside I do not pass on
            local item = ("%s,%.0f,%d,%s"):format(key, rec.p, rec.a, rec.by)
            if size + #item + 1 > ROOM then Send() end
            if full then return end
            items[#items + 1] = item
            size = size + #item + 1
        end
    end
    Send()
end

-- A list quotes me for a price that is not the one I hold as mine (I am
-- not the winner here, or never offered one): my own price for the item,
-- said at once, is my last word on every screen. Nothing to say without
-- a price of my own, or when the quote is right.
local function Disown(s, key, price, age)
    local last = said[key]
    if last and GetTime() - last < AGAIN then return end
    local link
    for _, p in pairs(s.players) do
        for _, e in pairs(p.items) do
            if not link and e.resolved and e.link and ns.CanAuction(e) and Key(e.link) == key then link = e.link end
        end
    end
    if not link then return end
    local mine, rank = ns.PriceOffer(link)
    if not mine or mine < 1 or mine > MAX_PRICE or (mine == price and rank == age) then return end
    said[key] = GetTime()
    ns.SendGroup(("P%s,%.0f,%d"):format(key, mine, rank))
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
    if listed and (#by > 64 or by:find("[%z\1-\31\127|]")) then return end -- (bytes, not %c: names come in any alphabet)
    return key, price, age, by
end

local ears = CreateFrame("Frame")
ears:RegisterEvent("CHAT_MSG_ADDON")
ears:RegisterEvent("PLAYER_ENTERING_WORLD")
ears:SetScript("OnEvent", function(_, event, prefix, text, channel, sender)
    if event == "PLAYER_ENTERING_WORLD" then
        -- After a login, a reload or the way in: what was said meanwhile.
        ns.After(4, function()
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
            ns.After(wait + 0.5 + math.random() * 2.5, function() Answer(heard) end)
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
                if cur and cur.by == me then
                    if cur.p ~= price or cur.a ~= age then Repeat(s, key) end
                else
                    Disown(s, key, price, age)
                end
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
    if cur then
        cur.far = cur.by ~= me and Far(e.link, cur.p) or nil
        if not cur.far then e.ah = cur.p end
    end
    -- Junk is valued at its vendor price: not worth a message.
    local waits = pending[key]
    if (waits and waits.s == s) or (cur and cur.by == me) or ns.VendorByDefault(e) then return end
    local price, age = ns.PriceOffer(e.link)
    price = price and math.floor(price)
    if not price or price < 1 or price > MAX_PRICE then return end
    if cur and not Better(age, me, cur) then return end
    pending[key] = { p = price, a = age, s = s }
    ns.After(Delay(age), function() Offer(key) end)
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
    if rec and rec.far and rec.by ~= ns.Me(s) then
        return ("%s's price set aside: far from yours."):format(ns.DisplayName(rec.by))
    end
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
    local n, others, aside, me = 0, 0, 0, ns.Me()
    for key, rec in pairs(type(s.sync) == "table" and s.sync or {}) do
        if Has(s, key) then
            if rec.far then
                aside = aside + 1
            else
                n = n + 1
                if rec.by ~= me then others = others + 1 end
            end
        end
    end
    local waiting, held = ns.GroupWaiting()
    Say(("Price sync is on. This run: %d agreed, %d of them from the group.%s%s"):format(n, others,
        aside > 0 and (" %d set aside (far from yours)."):format(aside) or "",
        waiting > 0 and ((" %d to send%s."):format(waiting, held and ", after the fight" or "")) or ""))
end
