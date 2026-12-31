local _, ns = ...

-- Gargul awards. Under master loot the master looter often picks
-- everything up and hands it out later, so every item counts for them.
-- Gargul, the addon such groups hand loot out with, knows who each item
-- was awarded to. An item awarded with Gargul counts here for who got it:
-- one copy is given to the winner, exactly as Split with does by hand
-- (ns.SetSplit): "given" on the looter's list, "Given by X." on the
-- winner's, its value with the winner.
--
-- Two ways in, both reading only: nothing is ever sent.
--   With Gargul on this side. It opens itself to other addons (the global
--   Gargul) and tells its listeners of each award, on the awarder's game
--   and on that of every Gargul user in the group: GL.ITEM_AWARDED, then
--   GL.ITEM_AWARD_EDITED and GL.ITEM_UNAWARDED for a change and an undo,
--   each with the award (awardedTo, awardedBy, itemID, checksum).
--   Without it. The line Gargul's awarder posts in group chat:
--   "<item> was awarded to <name>. Congrats!", in English, its default.
-- None of Gargul's code is here: only those names, read in it.
--
-- An award waits a moment (WAIT: the game's own loot line may be on its
-- way), then:
--   The run: the one going on if it holds the item; else the latest run
--   of the last four hours that holds a copy to give. Never an example
--   run or a run shared with you.
--   Nothing happens when the winner looted that item themself within ten
--   seconds of the award (handed out from the corpse: the loot line said
--   so already), when the winner is not a player of the run, or when no
--   copy is left to give. An item awarded for disenchanting has Gargul's
--   "||de||" for a winner, which is nobody of the run: nothing either.
--   The copy: the awarder's; else none when the winner holds one
--   themself (it is theirs already); else anyone's. One copy per award:
--   out of several, one is taken into a line of its own.
-- A copy split or given by hand is never touched, and a change by hand to
-- one given here makes it the player's (ns.GargulForget, from the item
-- menu). What an award gave is noted on the run, s.gargul[checksum] = the
-- entry's id, so that a change or an undo in Gargul finds it again, after
-- a reload too.
--
-- Options, Loot: Gargul awards. Off: nothing is read; what was given stays.

local LATE = 4 * 3600  -- seconds after a run's end that an award still lands on it
local LONG = 24 * 3600 -- a run that began this long before that is not looked into
local CORPSE = 10      -- seconds: the winner's own pickup this close to the award is the award
local WAIT = 2         -- seconds an award waits before it is settled
local LOG_MAX = 10000  -- pickups a run's log holds (LOG_MAX in Core, MAX_PICKUPS in Code)
local GAVE = " was awarded to " -- its award line: "<item> was awarded to <name>. Congrats!"
local LINES = { "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
                "CHAT_MSG_RAID_WARNING", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER" }

local hooked = false     -- Gargul's events are joined
local read, lines = 0, 0 -- awards and award lines read this session
-- [checksum] = true (a copy was given), "own" (it was the winner's own
-- pickup), false (nothing was done: a change may still apply).
local seen = {}
local waiting = {}       -- [checksum] = the award, until it is settled
local matched = setmetatable({}, { __mode = "k" }) -- [entry] = awards taken for pickups of its own

-- Forever hides some values from addons in places (secret values).
local function Secret(v)
    return issecretvalue ~= nil and issecretvalue(v) and true or false
end

local function On()
    return ns.db ~= nil and ns.db.options.gargul ~= false
end

-- The player of run `s` a name stands for, as Gargul or chat writes it:
-- as it is, with "First-Last" read as "First Last", then capitals aside
-- (Gargul writes each word with one).
local function Who(s, name)
    if type(name) ~= "string" or name == "" then return end
    if s.players[name] then return name end
    local spaced = (name:gsub("%-", " "))
    if s.players[spaced] then return spaced end
    local low, found = spaced:lower(), nil
    for player in pairs(s.players) do
        if player:lower() == low then
            if found then return end -- two of them: neither
            found = player
        end
    end
    return found
end

-- The copies of item `id` in run `s`: who holds each, under which key.
local function Copies(s, id)
    local out = {}
    for name, p in pairs(s.players or {}) do
        for key, e in pairs(p.items or {}) do
            if (e.count or 0) > 0 and tonumber(ns.ItemKey(e)) == id then
                out[#out + 1] = { name = name, key = key, e = e }
            end
        end
    end
    return out
end

-- Of two copies, the one to give first: the latest looted, then the
-- first filed.
local function Before(a, b)
    local x, y = a.e.lastAt or 0, b.e.lastAt or 0
    if x ~= y then return x > y end
    x, y = a.e.id or 0, b.e.id or 0
    if x ~= y then return x < y end
    if a.name ~= b.name then return a.name < b.name end
    return a.key < b.key
end

-- An id for a new entry of run `s` (a run that is over keeps no count).
local function NewId(s)
    local top = s.nextId or 0
    for _, p in pairs(s.players) do
        for _, e in pairs(p.items) do
            if (e.id or 0) > top then top = e.id end
        end
    end
    if s.nextId then s.nextId = top + 1 end
    return top + 1
end

-- In the pickup log, `looter`'s last copy logged for entry `from` becomes
-- entry `to`'s, so the timeline follows the copy; with `all`, every one.
local function Relog(s, looter, from, to, all)
    local who
    for i, name in ipairs(s.names or {}) do
        if name == looter then who = i end
    end
    if not who or not s.log or not from or not to then return end
    for i = #s.log, 1, -1 do
        local t, w, id, count = s.log[i]:match("^(%d+):(%d+):(%d+):(%d+)$")
        if t and tonumber(w) == who and tonumber(id) == from then
            count = tonumber(count)
            if all or count <= 1 then
                s.log[i] = ("%s:%s:%d:%d"):format(t, w, to, count)
            elseif #s.log < LOG_MAX then
                s.log[i] = ("%s:%s:%d:%d"):format(t, w, from, count - 1)
                table.insert(s.log, i + 1, ("%s:%s:%d:1"):format(t, w, to))
            end
            if not all then return end
        end
    end
end

-- One copy of `looter`'s entry `e` (several copies, filed under `key`)
-- taken out into an entry of its own, which is returned: "Item" and
-- "Item x2" instead of "Item x3". A copy that counts, unless none does;
-- a win on a roll goes with it only when the rest cannot hold them all.
local function TakeOne(s, looter, key, e)
    local p = s.players[looter]
    local base, nth = (key:gsub("#%d+$", "")), 2
    while p.items[base .. "#" .. nth] do nth = nth + 1 end
    local one = {}
    for k, v in pairs(e) do one[k] = v end
    one.count, one.need, one.greed = 1, nil, nil
    one.id = NewId(s)
    local ignored = ns.IgnoredCopies(e)
    one.ignored = (ignored >= e.count) or nil
    e.count = e.count - 1
    ns.SetIgnored(e, math.min(ignored, e.count))
    for _, how in ipairs({ "greed", "need" }) do
        if (e.need or 0) + (e.greed or 0) > e.count and (e[how] or 0) > 0 then
            e[how] = e[how] > 1 and e[how] - 1 or nil
            one[how] = 1
        end
    end
    p.items[base .. "#" .. nth] = one
    Relog(s, looter, e.id, one.id)
    return one
end

-- A copy back with its looter, in a line of its own (key "<item>#2"),
-- joins their other copies of the item again, when one of those lines is
-- whole and priced the same.
local function Join(s, looter, key, e)
    local p = s.players[looter]
    local base = key:match("^(.*)#%d+$")
    if not base or e.count ~= 1 then return end
    local rest
    for k, x in pairs(p.items) do
        if x ~= e and (k == base or k:match("^(.*)#%d+$") == base) and not x.split and x.vendor == e.vendor
                and x.ah == e.ah and (not rest or (x.id or 0) < (rest.id or 0)) then
            rest = x
        end
    end
    if not rest then return end
    local ignored = ns.IgnoredCopies(rest) + ns.IgnoredCopies(e)
    rest.count = rest.count + 1
    ns.SetIgnored(rest, ignored)
    for _, how in ipairs({ "need", "greed" }) do
        if e[how] then rest[how] = (rest[how] or 0) + e[how] end
    end
    if (e.lastAt or 0) > (rest.lastAt or 0) then rest.lastAt = e.lastAt end
    Relog(s, looter, e.id, rest.id, true)
    p.items[key] = nil
end

local function Forget(s, sum)
    if not s.gargul then return end
    s.gargul[sum] = nil
    if next(s.gargul) == nil then s.gargul = nil end
end

-- The copy award `sum` gave, in whichever run: the run, its looter, the
-- entry and its key. (A run still packed since the login says what awards
-- it holds without being unpacked: ns.RunField.)
local function Find(sum)
    for _, s in ipairs(ns.AllRuns()) do
        local noted = ns.RunField(s, "gargul")
        local id = type(noted) == "table" and noted[sum]
        if id then -- (reading the run unpacks it)
            for name, p in pairs(s.players or {}) do
                for key, e in pairs(p.items or {}) do
                    if e.id == id then return s, name, e, key end
                end
            end
        end
    end
end

-- A run that is over, not long ago. One still packed since the login is
-- unpacked to see, unless it began too long ago to be one.
local function Recent(s)
    if ns.IsPacked(s) then
        local started = ns.RunStart(s)
        if not started or time() - started > LATE + LONG then return false end
        ns.WakeRun(s)
        if ns.IsPacked(s) then return false end
    end
    local ended = s.endedAt or s.leftAt
    return ended ~= nil and time() - ended <= LATE
end

-- Gives `winner` the copy `c` of run `s` (one copy of it, when it is
-- several), and notes which award did (`sum`, when it has one).
local function Hand(s, c, winner, sum)
    local e = c.e
    if e.count > 1 then e = TakeOne(s, c.name, c.key, e) end
    ns.SetSplit(s, e, c.name, { winner })
    if sum and e.id then
        s.gargul = s.gargul or {}
        s.gargul[sum] = e.id
    end
end

-- Settles `award` in run `s` (`live`: the one going on). Returns whether
-- this run was the one to answer, and what was done (as in `seen`).
local function Try(s, award, live)
    local copies = Copies(s, award.id)
    if not copies[1] then return false end
    local by = Who(s, award.by)
    -- A line in chat counts from a player of the run only.
    if award.line and not by then return false end
    local winner = Who(s, award.to) or (award.alt and Who(s, award.alt)) or nil
    local theirs, own, other
    for _, c in ipairs(copies) do
        if not c.e.split then
            if c.name == winner then
                -- Their own pickup, just now: handed out from the corpse.
                if c.e.lastAt and c.e.lastAt >= award.at - CORPSE and (matched[c.e] or 0) < c.e.count then
                    matched[c.e] = (matched[c.e] or 0) + 1
                    return true, "own"
                end
                own = c
            elseif c.name == by then
                if not theirs or Before(c, theirs) then theirs = c end
            elseif not other or Before(c, other) then
                other = c
            end
        end
    end
    local pick = theirs or (not own and other) or nil
    if not pick then return live or own ~= nil, false end
    if not winner then return true, false end
    Hand(s, pick, winner, award.sum)
    return true, true
end

local function Settle(award)
    local outcome = false
    for _, s in ipairs(ns.AllRuns()) do
        local live = s == ns.db.active
        -- Yours only: never an example run, nor one shared with you.
        if (live or Recent(s)) and not s.example and not s.sharedBy and not s.shareId then
            local answered, what = Try(s, award, live)
            if answered then
                outcome = what
                break
            end
        end
    end
    if award.sum then seen[award.sum] = outcome end
    if outcome == true then ns.Rerender() end
end

-- An award waits a moment, then is settled as it is by then: a change
-- may come meanwhile, or an undo.
local function Queue(award)
    if award.sum then waiting[award.sum] = award end
    ns.After(WAIT, function()
        if award.sum then
            if waiting[award.sum] ~= award then return end
            waiting[award.sum] = nil
        end
        Settle(award)
    end)
end

-- What an award of Gargul's says, as this file uses it.
local function Award(a)
    if type(a) ~= "table" then return end
    local id = tonumber(a.itemID) or (type(a.itemLink) == "string" and tonumber(a.itemLink:match("item:(%d+)"))) or nil
    if not id or type(a.awardedTo) ~= "string" or a.awardedTo == "" then return end
    return { id = id, to = a.awardedTo, by = a.awardedBy, at = time(),
             sum = type(a.checksum) == "string" and a.checksum ~= "" and a.checksum or nil }
end

local function Awarded(a)
    if not On() then return end
    local award = Award(a)
    if not award then return end
    -- Told twice (it should not be): once is enough.
    if award.sum and (waiting[award.sum] or seen[award.sum] ~= nil or Find(award.sum)) then return end
    read = read + 1
    Queue(award)
end

-- The copy goes back to its looter.
local function Back(s, looter, e, key, sum)
    ns.SetSplit(s, e, looter, nil)
    Forget(s, sum)
    Join(s, looter, key, e)
    ns.Rerender()
end

local function Edited(a)
    if not On() then return end
    local award = Award(a)
    local sum = award and award.sum
    if not sum then return end
    if waiting[sum] then -- not settled yet: it will be, as it now is
        Queue(award)
        return
    end
    local s, looter, e, key = Find(sum)
    if s then
        local winner = Who(s, award.to)
        if winner and winner ~= looter then
            ns.SetSplit(s, e, looter, { winner })
            ns.Rerender()
        else
            Back(s, looter, e, key, sum)
            seen[sum] = false
        end
    elseif seen[sum] == false then
        Queue(award) -- nothing was done with it before: now there may be
    end
end

-- An award undone in Gargul. (Its history emptied comes with no award:
-- nothing to undo.)
local function Unawarded(a)
    if not On() or type(a) ~= "table" then return end
    local sum = a.checksum
    if type(sum) ~= "string" then return end
    waiting[sum] = nil
    local s, looter, e, key = Find(sum)
    if s then Back(s, looter, e, key, sum) end
    seen[sum] = nil
end

-- A copy an award gave was changed by hand (the item menu): it is the
-- player's from here on, and the award is done with.
function ns.GargulForget(s, e)
    if not s.gargul or not e.id then return end
    for sum, id in pairs(s.gargul) do
        if id == e.id then s.gargul[sum] = nil end
    end
    if next(s.gargul) == nil then s.gargul = nil end
end

-- Gargul's own listeners run where an error is silent: ours is noted for
-- the report, and still goes to the game's error handler (ns.Fault).
local function Listener(fn)
    return function(_, a)
        local ok, err = pcall(fn, a)
        if not ok then ns.Fault(err, "gargul") end
    end
end

-- Joins Gargul's events, once it is there. (No Gargul, or one without its
-- event list: the call fails, and nothing is joined.)
local function Hook()
    if hooked then return end
    hooked = pcall(function()
        local bus = Gargul.Events
        bus:register("ThatLuckyBastardAwarded", "GL.ITEM_AWARDED", Listener(Awarded))
        bus:register("ThatLuckyBastardEdited", "GL.ITEM_AWARD_EDITED", Listener(Edited))
        bus:register("ThatLuckyBastardUnawarded", "GL.ITEM_UNAWARDED", Listener(Unawarded))
    end)
end

-- A line of group chat. Gargul's award line names Gargul, then the item
-- (a link), then who it was awarded to: "... was awarded to First Last.
-- Congrats!", or "... to First Last for 50 points. Congrats!", and more
-- may follow. Read only without Gargul on this side: with it, the award
-- itself comes.
local function Line(text, sender)
    if Secret(text) or Secret(sender) or type(text) ~= "string" or type(sender) ~= "string" then return end
    local mark, link = text:find("Gargul", 1, true), text:find("|Hitem:", 1, true)
    if not mark or not link or mark > link then return end
    ns.Capture("GARGUL", text) -- /tlb capture: for a look at the real lines
    if hooked or not On() then return end
    local at = text:find(GAVE, 1, true)
    if not at then return end
    local id = tonumber(text:sub(1, at - 1):match(".*|Hitem:(%d+)"))
    local name = text:sub(at + #GAVE):match("^(.-)%. Congrats!")
    if not id or not name or name == "" then return end
    lines = lines + 1
    Queue({ id = id, to = name, alt = name:match("^(.*) for .-$"), by = sender, at = time(), line = true })
end

local ears = CreateFrame("Frame")
ears:RegisterEvent("PLAYER_LOGIN")
ears:RegisterEvent("ADDON_LOADED")
for _, event in ipairs(LINES) do
    pcall(ears.RegisterEvent, ears, event) -- in case this client lacks one
end
ears:SetScript("OnEvent", function(_, event, text, sender)
    if event == "PLAYER_LOGIN" then
        Hook()
    elseif event == "ADDON_LOADED" then
        if text == "Gargul" then Hook() end -- loaded after us, or on demand
    elseif ns.db then
        local ok, err = pcall(Line, text, sender)
        if not ok then ns.Fault(err, "gargul") end
    end
end)

-- One line for /tlb report: Gargul's version and what was read. No names.
function ns.GargulReport()
    local version = type(Gargul) == "table" and (type(Gargul.version) == "string" and Gargul.version or "?") or nil
    if hooked then return ("Gargul: %s, %d award%s read."):format(version, read, read == 1 and "" or "s") end
    if version then return ("Gargul: %s, its events could not be joined."):format(version) end
    return ("Gargul: not installed, %d award line%s read."):format(lines, lines == 1 and "" or "s")
end
