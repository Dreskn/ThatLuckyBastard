local _, ns = ...

-- The Hype race (a beta: ns.BETA.hype, off unless switched on under
-- Options > End of run): the race of Race.lua and Coins.lua, overreacting.
-- The same loot into the same piles, at its own pace (Hype.PACE), with all
-- this laid over the columns:
--   the hook: the dungeon's name, then LOOT REVEAL, slammed in word by word;
--   the first drop thrown in, a counter on each head;
--   the run's three best items one by one, the third first: the item huge
--   on turning rays, its name, its price counting up, a word across it
--   (NOT BAD, NO WAY, WHAT?!), red arrows and a ring on who gets it (GOES
--   TO NAME), then thrown at their pile with a flash and a shake;
--   before the best, a cut to black; after it, a REPLAY, twice, closer;
--   the places slammed from the last to the second, the last stamped
--   ROBBED (from three players up, when the columns hold the whole run);
--   a spotlight on the winner, the stamp THAT LUCKY BASTARD, confetti;
--   a flash, and the run as it is.
-- A click skips it, as it skips the race. About sixteen seconds.
--
-- Race.lua stays the one that runs it: it asks here for the pace
-- (Hype.PACE), the plan of all this (Hype.Lay), each model's emote
-- (Hype.Emote), where a column goes (Hype.Place: the shake, the replay's
-- zoom) and to draw a moment (Hype.Apply), and says when it is over
-- (Hype.Stop). Everything is worked out ahead, and drawn for a moment in
-- time: a redraw in the middle finds it all where it was.
--
-- Fixed words and figures are in Anton (Media, Open Font License); names
-- (players, items, the dungeon) in the game's own font, since they come in
-- any alphabet. The game cannot turn text: the stamps are pictures, ours
-- as all of them are (tools/make_hype.py).

local Breakdown = ns.Breakdown
local f, scroll, content, cols = Breakdown.f, Breakdown.scroll, Breakdown.content, Breakdown.cols
local MEDIA, Money, DisplayName, ClassRGB = Breakdown.MEDIA, Breakdown.Money, Breakdown.DisplayName, Breakdown.ClassRGB
local Models = Breakdown.Models

local Hype = {}
ns.Hype = Hype

-- The loot's pace (Coins.Plan): the first drop after the hook, and a
-- whole beat for each of the three.
Hype.PACE = { lead = 1.9, span = 2.8, finaleIn = 2.2, finaleGap = 2.1, last = 0.3, thrown = true }

-- Seconds. The hook's words, and when they go.
local HOOK, HOOK_END = { 0, 0.35, 0.7 }, 1.5
-- One of the three: from its entrance to its landing, and within that,
-- when its name comes, its word, who gets it, its throw.
local REVEAL, NAME_AT, WORD_AT, GOES_AT, FLY_AT = 1.87, 0.3, 0.85, 1.2, 1.65
local COUNT = 0.5              -- its price counting up
-- Words stay to be read, and fade while what comes next goes on: nothing
-- waits for them (the user's ask of 2026-12-31, after seeing it in game).
local HOOK_FADE, DIM_FADE = 0.5, 0.3   -- the hook after HOOK_END, and the dark under it
local NTH_FADE = 0.3                   -- "#3", once who gets it is said
local WORD_HOLD, WORD_FADE = 0.55, 0.5 -- its word: whole this long, then going this long
local TEXT_FADE = 0.3                  -- its name and price, as it is thrown
local GOES_FADE = 0.6                  -- who gets it, the ring and the arrows, once it is down
local THEN_FADE = 0.5                  -- "and then...", after the black
local TAG_FADE = 0.4                   -- the places, under the spotlight
local BLACK = 0.3              -- the cut to black before the best
-- After the best is down: the replay's tag, its two landings, its end;
-- then the places.
local REPLAY_AT, REPLAYS, REPLAY_END, AFTER = 0.3, { 0.48, 0.88 }, 1.33, 1.55
local REPLAY_FALL = 0.17       -- a replayed landing: how long the item falls again
local TAG_GAP = 0.35           -- from one place to the next
local ROBBED_AT = 0.28         -- the stamp, after the last place
local SPOT, STAMP, HOLD = 0.55, 0.35, 1.6 -- the spotlight, the stamp, and how long it is looked at
local OUT, IN = 0.05, 0.4      -- the cut: the race gone, the run in under the flash
local SLAM = 0.12              -- a word coming down onto its place
local CHEER = 1.3              -- a model cheering its item
local ZOOM, ZOOM_IN, ZOOM_OUT = 1.38, 0.12, 0.15 -- the replay: how much closer, how fast in and out
local FADED = 0.3              -- the other columns meanwhile
local CLOSE = 0.8              -- the robbed one's model: how close (0 the whole body, 1 the face)
Hype.CLOSEUP = true            -- (one switch each, should the game take one badly)
Hype.ZOOM = true

-- By how loud a beat is: the third best, the second, the best.
local SIZE = { 150, 190, 246 }             -- the item, in pixels
local WORD_SIZE = { 78, 104, 140 }         -- its word
local SHAKE_IN, SHAKE_WORD, SHAKE_LAND = { 5, 7, 14 }, { 5, 8, 12 }, { 6, 9, 16 }
local FLASH_LAND, HEARTS = { 0.3, 0.45, 0.8 }, { 8, 14, 30 }
local WORDS = { "WHAT?!", "NO WAY", "NOT BAD" } -- by place among the three: 1 the best

local WHITE, YELLOW, RED, BLACK_INK = { 1, 1, 1 }, { 1, 0.9, 0 }, { 0.77, 0, 0 }, { 0, 0, 0 }
local GOLD = { 1, 0.83, 0.29 }
local QUALITY = { [0] = { 0.62, 0.62, 0.62 }, { 0.9, 0.9, 0.9 }, { 0.12, 1, 0 }, { 0.24, 0.55, 1 },
                  { 0.69, 0.28, 0.97 }, { 1, 0.5, 0 } }
local COMBO = { { 8, WHITE }, { 16, { 1, 0.89, 0.29 } }, { 23, { 1, 0.62, 0.18 } }, { math.huge, { 1, 0.23, 0.19 } } }
local CONFETTI = { GOLD, { 1, 0.2, 0.33 }, { 0.25, 0.61, 1 }, { 0.67, 0.83, 0.45 }, WHITE, { 0.69, 0.28, 0.97 },
                   { 1, 0.62, 0.18 } }

-- Its sounds, as Coins.SOUNDS: one of the game's own by name, with an id
-- that plays where the name is missing. The race's own play as they do
-- (a landing, the fanfare).
-- Besides these: coins clink as a price counts up, the race's tension
-- sound runs under each price and under the spotlight (Hype's `tense`),
-- and a replayed landing sounds as the landing did. All of it follows
-- Options > End of run > Sounds.
Hype.SOUNDS = {
    drum = { "RAID_BOSS_EMOTE_WARNING", 12197 },        -- a word of the hook
    reveal = { "UI_EPICLOOT_TOAST", 120 },              -- one of the three comes in
    word = { "RAID_WARNING", 8959 },                    -- its word
    goes = { "READY_CHECK", 8960 },                     -- who gets it
    place = { "MAP_PING", 3175 },                       -- a place
    robbed = { "IG_QUEST_FAILED", 847 },                -- the stamp on the last
    stamp = { "LEVEL_UP", 888 },                        -- the stamp on the winner, with the fanfare
    cheer = { "UI_70_CHALLENGE_MODE_KEYSTONE_UPGRADE" }, -- and this
    cut = { "IG_ABILITY_PAGE_TURN", 836 },              -- the cut to the run as it is
}

local ov                -- everything laid over the columns, made the first time
local layers = {}       -- its frames, by depth
local words = {}        -- its words, by name
local pics = {}         -- its pictures, by name
local state = { words = {} } -- what is on show, for the tests (Hype.Now)
local shakeX, shakeY = 0, 0
local lastLoot          -- the last moment drawn, for the sounds
local tension           -- the tension sound while it runs (its handle, or true)
local current           -- what the race last laid out (for the tests)

function Hype.On()
    return ns.Beta("hype")
end

function Hype.Now()
    return state
end

-- For the tests: the race's layout with its `hype`, and the words and
-- pictures made so far, by name.
function Hype.Current()
    return current
end
function Hype.Parts()
    return words, pics
end

local function EaseOut(k)
    k = math.max(0, math.min(1, k))
    return 1 - (1 - k) ^ 3
end
local function EaseIn(k)
    k = math.max(0, math.min(1, k))
    return k * k
end
-- How much is left of something that began to go at `t1`, over `d` seconds.
local function Left(loot, t1, d)
    return math.max(0, math.min(1, 1 - (loot - t1) / d))
end
local function EaseBack(k)
    k = math.max(0, math.min(1, k))
    return 1 + 3.2 * (k - 1) ^ 3 + 2.2 * (k - 1) ^ 2
end

-- The same numbers from the same seed, between lo and hi.
local function Random(seed)
    local s = math.floor(seed) % 2147483646 + 1
    return function(lo, hi)
        s = (s * 48271) % 2147483647
        return lo + (hi - lo) * (s / 2147483647)
    end
end

local function Ordinal(n)
    local last, two = n % 10, n % 100
    if two >= 11 and two <= 13 then return n .. "TH" end
    return n .. (last == 1 and "ST" or last == 2 and "ND" or last == 3 and "RD" or "TH")
end

local function Plain(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- Whether the columns hold every player of the run on show (none on the
-- bench): only then is the last column the run's last player.
local function Whole(n)
    local s = ns.ViewedRun and ns.ViewedRun()
    local all = 0
    for _ in pairs(s and s.players or {}) do all = all + 1 end
    return all <= n
end

----------------------------------------------------------------------
-- The plan
----------------------------------------------------------------------

-- Works out, from the race's plan, when everything here happens, and
-- gives the race its end: the cut. `lay.hype`:
--   beats    one per item of the three, in the order they land: `piece`,
--            `n` (1 the best), `loud` (1 to 3), `S` its entrance, `L` its
--            landing
--   best     the best one's beat (nil in a run with no item worth showing)
--   blackAt, replayFrom, replayTo, replays   around the best
--   tags     the places, from the last: `col`, `t`, `text`
--   robbed   `col`, `t` (nil: see the top)
--   winner   the winner's column; spotAt, stampAt, cutAt
--   shakes, flashes, bursts, sounds   what goes with all that
--   tense    when the tension sound runs: { from, to } each
function Hype.Lay(lay)
    local plan, players = lay.plan, lay.players
    local h = { beats = {}, tags = {}, shakes = {}, flashes = {}, bursts = {}, sounds = {}, tense = {} }
    local function Shake(t, amp, d)
        h.shakes[#h.shakes + 1] = { t = t, a = amp, d = d or 0.28, p = #h.shakes * 1.7 }
    end
    local function Flash(t, a, d) h.flashes[#h.flashes + 1] = { t = t, a = a, d = d or 0.3 } end
    local function Burst(t, n) h.bursts[#h.bursts + 1] = { t = t, n = n } end
    local function Sound(t, what) h.sounds[#h.sounds + 1] = { t = t, what = what } end

    for k = 1, 3 do
        Shake(HOOK[k], 5, 0.2)
        Sound(HOOK[k], "drum")
    end
    local last = plan.mainAt + 0.4
    for k, piece in ipairs(plan.finale) do
        local loud = 4 - math.min(3, piece.finale)
        local beat = { piece = piece, n = piece.finale, loud = loud, S = piece.tl - REVEAL, L = piece.tl }
        h.beats[k] = beat
        if piece.finale == 1 then h.best = beat end
        Shake(beat.S, SHAKE_IN[loud], 0.3)
        Shake(beat.S + WORD_AT, SHAKE_WORD[loud], 0.22)
        Shake(beat.L, SHAKE_LAND[loud], 0.35)
        Flash(beat.L, FLASH_LAND[loud], 0.3)
        Burst(beat.L, HEARTS[loud])
        Sound(beat.S, "reveal")
        for tick = 0, 5 do Sound(beat.S + NAME_AT + tick * COUNT / 6, "clink") end
        Sound(beat.S + WORD_AT, "word")
        Sound(beat.S + GOES_AT, "goes")
        -- Tension under the price, until the word; for the best, from the black.
        h.tense[k] = { beat.S + (piece.finale == 1 and -BLACK or NAME_AT), beat.S + WORD_AT }
    end
    if h.best then
        local L = h.best.L
        h.blackAt = h.best.S - BLACK
        Flash(h.best.S, 1, 0.5)
        h.replayFrom, h.replayTo = L + REPLAY_AT, L + REPLAY_END
        h.replays = { L + REPLAYS[1], L + REPLAYS[2] }
        for _, t in ipairs(h.replays) do
            Shake(t, 12, 0.28)
            Flash(t, 0.4, 0.22)
            Burst(t, 10)
            Sound(t, "finale")
        end
        last = L + AFTER
    end

    -- The places, from the last to the second; the first has the stamp.
    local order = {}
    for i in ipairs(players) do order[i] = i end
    table.sort(order, function(a, b)
        if players[a].rank ~= players[b].rank then return players[a].rank > players[b].rank end
        return a > b
    end)
    h.winner = order[#order]
    for k = 1, #order - 1 do
        local t = last + 0.1 + TAG_GAP * (k - 1)
        h.tags[k] = { col = order[k], t = t, text = Ordinal(players[order[k]].rank) }
        Shake(t, 4, 0.18)
        Sound(t, "place")
    end
    if #players >= 3 and Whole(#players) then
        h.robbed = { col = order[1], t = h.tags[1].t + ROBBED_AT }
        Shake(h.robbed.t, 8, 0.25)
        Sound(h.robbed.t, "robbed")
    end
    h.placesAt = h.tags[1] and h.tags[1].t - 0.1 or last
    h.spotAt = last + 0.1 + TAG_GAP * math.max(0, #order - 1) + SPOT
    h.stampAt = h.spotAt + STAMP
    h.cutAt = h.stampAt + HOLD
    Shake(h.stampAt, 16, 0.45)
    Flash(h.stampAt, 0.7, 0.4)
    Burst(h.stampAt, 46)
    Sound(h.stampAt, "stamp")
    Sound(h.stampAt, "fanfare")
    Sound(h.stampAt, "cheer")
    Sound(h.cutAt, "cut")
    h.tense[#h.tense + 1] = { h.spotAt, h.stampAt }

    -- What floats up the right edge at each big moment, and the confetti.
    local rnd = Random(#players * 977 + math.floor(plan.top))
    h.hearts = {}
    for _, burst in ipairs(h.bursts) do
        for _ = 1, burst.n do
            h.hearts[#h.hearts + 1] = { b = burst.t + rnd(0, 0.5), x = rnd(-13, 13), ph = rnd(0, 6.28), size = rnd(9, 18),
                                        life = rnd(1.3, 2), star = rnd(0, 1) < 0.35 }
        end
    end
    h.confetti = {}
    for i = 1, 150 do
        local left = i % 2 == 0
        h.confetti[i] = { left = left, vx = (left and 1 or -1) * rnd(120, 540), vy = -rnd(380, 900), w = rnd(5, 11),
                          h = rnd(3, 7), rot = rnd(0, 6.28), vr = rnd(-8, 8), c = CONFETTI[math.floor(rnd(1, #CONFETTI + 0.999))],
                          d = rnd(0, 0.25) }
    end

    -- The race ends with the cut: nothing of its own in between.
    plan.endAt = h.cutAt
    lay.pause, lay.out, lay.inn = 0, OUT, IN
    lay.hype = h
    current = lay
    return h
end

----------------------------------------------------------------------
-- The columns: models, the shake, the replay's zoom
----------------------------------------------------------------------

-- A model stands, cheers its item of the three, plays its place once it
-- is given (the robbed one cries), and the winner dances under the stamp.
function Hype.Emote(lay, i, loot)
    local h, players = lay.hype, lay.players
    local emote = "stand"
    for _, beat in ipairs(h.beats) do
        if beat.piece.col == i and loot >= beat.L and loot < beat.L + CHEER then emote = "cheer" end
    end
    for _, tag in ipairs(h.tags) do
        if tag.col == i and loot >= tag.t then emote = Models.PlaceEmote(players[i].rank, #players) end
    end
    if h.robbed and h.robbed.col == i and loot >= h.robbed.t then emote = "cry" end
    if i == h.winner and loot >= h.stampAt then emote = "dance" end
    return emote
end

-- How far everything is shaken, `loot` seconds in.
local function ShakeAt(h, loot)
    local x, y = 0, 0
    for _, e in ipairs(h.shakes) do
        local dt = loot - e.t
        if dt >= 0 and dt < e.d then
            local k = (1 - dt / e.d) ^ 2 * e.a
            x, y = x + math.sin(dt * 97 + e.p) * k, y + math.cos(dt * 83 + e.p * 1.7) * k
        end
    end
    return x, y
end

-- How much closer the replay is, `loot` seconds in (1: not at all).
local function ZoomAt(h, loot)
    if not (Hype.ZOOM and h.best) or loot < h.replayFrom or loot >= h.replayTo + ZOOM_OUT then return 1 end
    local k = 1
    if loot < h.replayFrom + ZOOM_IN then
        k = EaseOut((loot - h.replayFrom) / ZOOM_IN)
    elseif loot > h.replayTo then
        k = 1 - EaseOut((loot - h.replayTo) / ZOOM_OUT)
    end
    return 1 + (ZOOM - 1) * k
end

-- A model's close-up, on or off (the game's own portrait zoom).
local function CloseUp(c, on)
    local model = c.modelFor and c.model
    on = on and Hype.CLOSEUP or false
    if not model or (model.hypeClose or false) == on then return end
    model.hypeClose = on or nil
    if model.SetPortraitZoom then pcall(model.SetPortraitZoom, model, on and CLOSE or 0) end
end

-- Where column `c` (the `i`th) goes, the race having put it at x, y:
-- shaken with the rest; during the replay the best item's column comes
-- closer, the foot of its pile staying where it is, and the others fade.
function Hype.Place(lay, c, i, x, y, loot, over)
    local h = lay.hype
    local z, alpha = 1, 1
    if not over then
        local dx, dy = ShakeAt(h, loot)
        x, y = x + dx, y + dy
        local zoom = ZoomAt(h, loot)
        if zoom > 1 then
            if i == h.best.piece.col then
                z = zoom
                local px, py = x + c:GetWidth() / 2, -(lay.high - 40)
                x, y = (px + (x - px) * z) / z, (py + (y - py) * z) / z
            else
                alpha = 1 - (1 - FADED) * (zoom - 1) / (ZOOM - 1)
            end
        end
    end
    if z ~= (c.hypeZoom or 1) then
        c.hypeZoom = z ~= 1 and z or nil
        c:SetScale(z)
    end
    if alpha ~= (c.hypeAlpha or 1) then
        c.hypeAlpha = alpha ~= 1 and alpha or nil
        c:SetAlpha(alpha)
    end
    return x, y
end

----------------------------------------------------------------------
-- What lies over the columns
----------------------------------------------------------------------

local function Layer(n)
    local frame = layers[n]
    if not frame then
        frame = CreateFrame("Frame", nil, ov)
        frame:SetAllPoints()
        frame:SetFrameLevel(ov:GetFrameLevel() + n)
        layers[n] = frame
    end
    return frame
end

local function Build()
    ov = CreateFrame("Frame", nil, f)
    ov.hypeOverlay = true
    ov:SetAllPoints(scroll)
    -- Over the race's curtain, which keeps the mouse: a click still skips.
    ov:SetFrameLevel(content:GetFrameLevel() + 30)
    if ov.SetClipsChildren then ov:SetClipsChildren(true) end
    if ov.EnableMouse then ov:EnableMouse(false) end
    ov:Hide()
end

local FONTS = {}
-- A font by its key: "A" (Anton) or "G" (the game's own), and its size.
local function Font(key)
    local font = FONTS[key]
    if font == nil then
        font = false
        if CreateFont then
            local own = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
            local size = tonumber(key:sub(2))
            font = CreateFont("ThatLuckyBastardHype" .. key)
            -- Our font, or the game's own should ours not load.
            if font:SetFont(key:sub(1, 1) == "A" and (MEDIA .. "Anton-Regular.ttf") or own, size, "") == false then
                font:SetFont(own, size, "")
            end
        end
        FONTS[key] = font
    end
    return font or "GameFontNormalHuge"
end

local AROUND = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } }

-- The word called `id`, saying `text`: its letters over eight copies of
-- themselves in `edge` (black unless given), for a fat outline. Each word
-- is a frame of its own, so that it can be scaled onto its place.
local function Word(id, font, depth, text, color, edge)
    local w = words[id]
    if not w then
        w = CreateFrame("Frame", nil, ov)
        w.hypeWord = id
        w:SetSize(8, 8)
        w:SetFrameLevel(ov:GetFrameLevel() + depth)
        local thick = math.max(1.5, tonumber(font:sub(2)) * 0.07)
        w.back = {}
        for k, at in ipairs(AROUND) do
            local fs = w:CreateFontString(nil, "ARTWORK")
            fs:SetFontObject(Font(font))
            fs:SetPoint("CENTER", at[1] * thick, at[2] * thick)
            w.back[k] = fs
        end
        w.face = w:CreateFontString(nil, "OVERLAY")
        w.face:SetFontObject(Font(font))
        w.face:SetPoint("CENTER")
        words[id] = w
    end
    edge = edge or BLACK_INK
    if w.text ~= text then
        w.text, w.plain = text, Plain(text)
        w.face:SetText(text)
        for _, fs in ipairs(w.back) do fs:SetText(w.plain) end
    end
    if w.color ~= color then
        w.color = color
        w.face:SetTextColor(color[1], color[2], color[3])
    end
    if w.edge ~= edge then
        w.edge = edge
        for _, fs in ipairs(w.back) do fs:SetTextColor(edge[1], edge[2], edge[3]) end
    end
    return w
end

-- Puts word `w` with its middle at x, y (from the top left of the
-- columns' room, y going down), `scale` times its size, at `alpha`.
local function Show(w, x, y, scale, alpha)
    w:SetScale(scale)
    w:ClearAllPoints()
    w:SetPoint("CENTER", ov, "TOPLEFT", (x + shakeX) / scale, -(y + shakeY) / scale)
    w:SetAlpha(alpha)
    w:Show()
    w.used = true
    state.words[w.hypeWord] = w.plain
end

-- A word coming down onto its place since `t0`: its scale, from `from`
-- times its size, and how solid it is.
local function Slam(loot, t0, from)
    local k = (loot - t0) / SLAM
    if k >= 1 then return 1, 1 end
    return from + (1 - from) * EaseOut(k), math.max(0, math.min(1, k * 3))
end

-- A picture: `file` from Media (nil: a plain colour), on layer `depth`.
local function Pic(id, depth, file)
    local t = pics[id]
    if not t then
        t = Layer(depth):CreateTexture(nil, "ARTWORK")
        t.hypePic = id
        if file then t:SetTexture(MEDIA .. file) end
        pics[id] = t
    end
    return t
end

-- Puts picture `t`, `w` by `h`, with its middle at x, y, turned `rot`
-- (anticlockwise, in radians), at `alpha`.
local function Draw(t, x, y, w, h, rot, alpha)
    t:SetSize(w, h)
    t:ClearAllPoints()
    t:SetPoint("CENTER", ov, "TOPLEFT", x + shakeX, -(y + shakeY))
    if rot ~= t.rot then
        t.rot = rot
        t:SetRotation(rot)
    end
    t:SetAlpha(alpha)
    t:Show()
    t.used = true
end

-- Where a column's middle is, across.
local function Mid(lay, i)
    return lay.from[i] * lay.pitch + cols[i]:GetWidth() / 2
end

-- A red arrow, its tip at x, y, pointing along `ang` (clockwise from
-- "to the right", as the screen reads), bobbing.
local function Arrow(k, x, y, ang, scale, loot, alpha)
    local size = 68 * scale
    local back = 0.453 * size + 4 + math.sin((loot + k * 0.1) * 16) * 4
    Draw(Pic("arrow" .. k, 8, "hype-arrow"), x - math.cos(ang) * back, y - math.sin(ang) * back, size, size, -ang, alpha)
    state.arrows = (state.arrows or 0) + 1
end

-- The ring and the arrows on column `i`'s head: `n` arrows, at `alpha`.
local function Point(lay, i, n, scale, loot, alpha)
    local mid, hy = Mid(lay, i), math.min(54, lay.head * 0.4)
    Draw(Pic("ring", 8, "hype-ring"), mid, hy, 96 * scale, 120 * scale, 0, alpha)
    state.ring = i
    -- From the left, unless there is no room there.
    local side = mid - 48 - 68 >= 0 and 1 or -1
    Arrow(1, mid - side * 48, hy, side == 1 and 0 or math.pi, scale, loot, alpha)
    if n >= 2 and mid + side * (48 + 68) >= 0 and mid + side * (48 + 68) <= scroll:GetWidth() then
        Arrow(2, mid + side * 48, hy, side == 1 and math.pi or 0, scale, loot, alpha)
    end
    if n >= 3 then
        Arrow(3, mid - side * 40, hy + 66, side == 1 and -0.9 or math.pi + 0.9, scale, loot, alpha)
        Arrow(4, mid - side * 44, hy - 62, side == 1 and 0.8 or math.pi - 0.8, scale, loot, alpha)
    end
end

-- The dark over everything: how dark, and the column it leaves lit.
local function Dim(lay, loot)
    local h = lay.hype
    local a, lit = 0, nil
    if loot < HOOK_END + DIM_FADE then
        a = 0.6 * Left(loot, HOOK_END, DIM_FADE)
    elseif loot >= h.spotAt then
        a, lit = loot < h.stampAt and 0.86 or 0.7, h.winner
    elseif loot >= h.placesAt then
        a = 0.3
    end
    for _, beat in ipairs(h.beats) do
        if loot >= beat.S and loot < beat.S + FLY_AT then
            a = 0.72
            lit = loot >= beat.S + GOES_AT and beat.piece.col or nil
        end
    end
    state.dim, state.lit = a, lit
    if a <= 0 then return end
    local W, H = scroll:GetWidth(), scroll:GetHeight()
    local left, right = Pic("dimL", 2), Pic("dimR", 2)
    left:SetColorTexture(0, 0, 0, 1)
    right:SetColorTexture(0, 0, 0, 1)
    if lit then
        local x0 = lay.from[lit] * lay.pitch
        local x1 = x0 + cols[lit]:GetWidth()
        if x0 > 0 then Draw(left, x0 / 2 - shakeX, H / 2 - shakeY, x0, H, 0, a) end
        if x1 < W then Draw(right, (x1 + W) / 2 - shakeX, H / 2 - shakeY, W - x1, H, 0, a) end
    else
        Draw(left, W / 2 - shakeX, H / 2 - shakeY, W, H, 0, a)
    end
end

-- A counter on each head: what has landed in its column, bumped by each
-- landing and hotter as it grows. Under the dark.
local function Combos(lay, loot)
    local h, plan = lay.hype, lay.plan
    if loot >= h.placesAt then return end
    local n, last = {}, {}
    for _, p in ipairs(plan.pieces) do
        if loot >= p.tl then
            n[p.col] = (n[p.col] or 0) + 1
            last[p.col] = math.max(last[p.col] or 0, p.tl)
        end
    end
    for i in ipairs(lay.players) do
        if n[i] then
            local color = WHITE
            for _, step in ipairs(COMBO) do
                if n[i] < step[1] then
                    color = step[2]
                    break
                end
            end
            local w = Word("combo" .. i, "A15", 1, "x" .. n[i], color)
            Show(w, lay.from[i] * lay.pitch + cols[i]:GetWidth() - 22, 22, 1 + 0.55 * math.exp(-(loot - last[i]) * 10), 1)
        end
    end
end

-- The hook: the dungeon's name, then LOOT and REVEAL side by side.
local function Hook(lay, loot)
    local left = Left(loot, HOOK_END, HOOK_FADE)
    if loot < HOOK[1] or left <= 0 then return end
    local W, H = scroll:GetWidth(), scroll:GetHeight()
    local s = ns.ViewedRun and ns.ViewedRun()
    local name = ns.Upper(s and s.name or "")
    local scale, alpha = Slam(loot, HOOK[1], 2.3)
    if name ~= "" then Show(Word("hook", "G32", 6, name, WHITE), W / 2, H * 0.27, scale, alpha * left) end
    local big = 104 / 64
    local a, b = Word("loot", "A64", 6, "LOOT", WHITE), Word("reveal", "A64", 6, "REVEAL", YELLOW)
    local wa, wb, gap = a.face:GetStringWidth() * big, b.face:GetStringWidth() * big, 30
    local x = W / 2 - (wa + gap + wb) / 2
    if loot >= HOOK[2] then
        scale, alpha = Slam(loot, HOOK[2], 2.3)
        Show(a, x + wa / 2, H * 0.47, big * scale, alpha * left)
    end
    if loot >= HOOK[3] then
        scale, alpha = Slam(loot, HOOK[3], 2.3)
        Show(b, x + wa + gap + wb / 2, H * 0.47, big * scale, alpha * left)
    end
end

-- One of the three, from its entrance to a moment after its landing.
local function Beat(lay, beat, loot)
    if loot < beat.S or loot >= beat.L + 1 then return end
    local h, piece, n, loud = lay.hype, beat.piece, beat.n, beat.loud
    local W, H = scroll:GetWidth(), scroll:GetHeight()
    local cx, cy = W / 2, H * 0.42
    local size = math.min(SIZE[loud], H * 0.6)
    local top, bottom = cy - size / 2, cy + size / 2
    local q = QUALITY[piece.q] or QUALITY[1]
    local since = loot - beat.S
    local big = Pic("big", 5)
    local edge = Pic("bigEdge", 4)
    if piece.link ~= big.link then
        big.link = piece.link
        big:SetTexture(ns.ItemIcon(piece.link))
        big:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    edge:SetColorTexture(q[1], q[2], q[3], 1)
    if since < FLY_AT then
        -- Huge in the middle, on its rays.
        local k = since / 0.2
        local grow = k < 1 and EaseBack(k) or 1 + math.sin(since * 5) * 0.015
        local rays = Pic("rays", 3, "hype-rays")
        local c = n == 1 and GOLD or q
        rays:SetVertexColor(c[1], c[2], c[3])
        local reach = math.max(W, H) * 1.7
        Draw(rays, cx, cy, reach, reach, since * 0.7, 0.42 * math.min(1, k))
        local b = math.max(2, size * 0.03)
        Draw(edge, cx, cy, (size + 2 * b) * grow, (size + 2 * b) * grow, 0, 1)
        Draw(big, cx, cy, size * grow, size * grow, 0, 1)
        state.big, state.rays = n, true
    elseif loot < beat.L then
        -- Thrown at its pile, turning once on the way.
        local k = EaseIn((since - FLY_AT) / (REVEAL - FLY_AT))
        local x1, y1 = lay.from[piece.col] * lay.pitch + piece.x1, piece.y1
        local s = size + (piece.side - size) * k
        local turn = (piece.rest or 0) + (Mid(lay, piece.col) < cx and 1 or -1) * 2 * math.pi * (1 - k)
        local b = math.max(1.5, s * 0.03)
        Draw(edge, cx + (x1 - cx) * k, cy + (y1 - cy) * k, s + 2 * b, s + 2 * b, turn, 1)
        Draw(big, cx + (x1 - cx) * k, cy + (y1 - cy) * k, s, s, turn, 1)
        state.big = n
    else
        -- Down (Coins.lua draws it in its pile): what it adds, floating up.
        local d = loot - beat.L
        Show(Word("plus", "A22", 9, "+" .. Plain(Money(piece.v)), YELLOW), Mid(lay, piece.col), lay.head + 12 - d * 46,
             1 + 0.6 * math.exp(-d * 9), 1 - EaseIn(d))
    end
    -- Its words. Each stays to be read and fades while the rest goes on.
    local left = Left(loot, beat.S + GOES_AT, NTH_FADE)
    if left > 0 then
        local scale, alpha = Slam(loot, beat.S, 2.3)
        Show(Word("nth", "A44", 6, "#" .. n, YELLOW), cx, math.max(22, top - 24), scale, alpha * left)
    end
    left = Left(loot, beat.S + FLY_AT, TEXT_FADE)
    if since >= NAME_AT and left > 0 then
        local a = math.min(1, (since - NAME_AT) / 0.08) * left
        Show(Word("item", "G20", 6, piece.name, q), cx, bottom + 22, 1, a)
        local kk = EaseOut((since - NAME_AT) / COUNT)
        local pulse = kk < 1 and 1 + 0.06 * math.sin(loot * 60) or 1 + 0.25 * math.exp(-(since - NAME_AT - COUNT) * 9)
        Show(Word("price", "A30", 6, Money(piece.v * kk), WHITE), cx, bottom + 52, pulse, a)
    end
    left = Left(loot, beat.S + WORD_AT + WORD_HOLD, WORD_FADE)
    if since >= WORD_AT and left > 0 then
        local scale, alpha = Slam(loot, beat.S + WORD_AT, 2.3)
        Show(Word("word", "A64", 7, WORDS[n] or WORDS[3], n == 1 and YELLOW or WHITE, n == 1 and RED or nil),
             cx, cy, WORD_SIZE[loud] / 64 * scale, alpha * left)
    end
    left = Left(loot, beat.L, GOES_FADE)
    if since >= GOES_AT and left > 0 then
        -- Who gets it: named under the price, shown by arrows and a ring,
        -- through the throw and a moment after the landing.
        local who = lay.players[piece.col]
        local r, g, b = ClassRGB(who.class)
        local goes, name = Word("goes", "A36", 6, "GOES TO", WHITE),
            Word("who", "G36", 6, ns.Upper(DisplayName(who.name)), beat.color or { r, g, b })
        beat.color = name.color
        local wa, wb, gap = goes.face:GetStringWidth(), name.face:GetStringWidth(), 12
        local x = cx - (wa + gap + wb) / 2
        local scale, alpha = Slam(loot, beat.S + GOES_AT, 1.6)
        Show(goes, x + wa / 2, bottom + 94, scale, alpha * left)
        if since >= GOES_AT + 0.08 then
            scale, alpha = Slam(loot, beat.S + GOES_AT + 0.08, 2.2)
            Show(name, x + wa + gap + wb / 2, bottom + 94, scale, alpha * left)
        end
        local k2 = (since - GOES_AT) / SLAM
        Point(lay, piece.col, loud, k2 < 1 and 1.8 - 0.8 * EaseOut(k2) or 1, loot, left)
    end
    -- The replay: the best falls again, twice, where it lies.
    if h.best == beat and piece.box and piece.x then
        for _, t in ipairs(h.replays) do
            if loot >= t - REPLAY_FALL and loot < t then
                piece.box:ClearAllPoints()
                piece.box:SetPoint("CENTER", piece.frame, "TOPLEFT", piece.x,
                                   -(piece.y - 170 * (1 - EaseIn((loot - (t - REPLAY_FALL)) / REPLAY_FALL))))
            end
        end
    end
end

-- The cut to black before the best, and the REPLAY tag after it.
local function Around(lay, loot)
    local h = lay.hype
    if not h.best then return end
    local W, H = scroll:GetWidth(), scroll:GetHeight()
    local left = Left(loot, h.best.S, THEN_FADE)
    if loot >= h.blackAt and left > 0 then
        if loot < h.best.S then
            local black = Pic("black", 13)
            black:SetColorTexture(0, 0, 0, 1)
            Draw(black, W / 2 - shakeX, H / 2 - shakeY, W, H, 0, 1)
            state.black = true
        end
        -- All at once, and over the flash that follows: there to be read.
        Show(Word("then", "G20", 16, "and then...", WHITE), W / 2, H * 0.45, 1, left)
    end
    if loot >= h.replayFrom and loot < h.replayTo + ZOOM_OUT then
        local tag = Pic("replay", 9)
        tag:SetColorTexture(0.88, 0.07, 0.1, 1)
        Draw(tag, 66, 26, 112, 32, 0, 1)
        if math.sin(loot * 14) > 0 then
            local dot = Pic("replayDot", 10)
            dot:SetColorTexture(1, 1, 1, 1)
            Draw(dot, 26, 26, 9, 9, 0, 1)
        end
        Show(Word("replay", "A22", 11, "REPLAY", WHITE), 76, 27, 1, 1)
        state.replay = true
    end
end

-- The places, the stamps, the confetti.
local function Verdict(lay, loot)
    local h = lay.hype
    local W, H = scroll:GetWidth(), scroll:GetHeight()
    local left = Left(loot, h.spotAt, TAG_FADE)
    if left > 0 then
        for k, tag in ipairs(h.tags) do
            if loot >= tag.t then
                local scale, alpha = Slam(loot, tag.t, 2.6)
                Show(Word("tag" .. k, "A56", 9, tag.text, WHITE), Mid(lay, tag.col), lay.head + 70, scale, alpha * left)
            end
        end
    end
    if h.robbed and loot >= h.robbed.t then
        local scale, alpha = Slam(loot, h.robbed.t, 2.4)
        Draw(Pic("robbed", 10, "hype-robbed"), Mid(lay, h.robbed.col), lay.head + 136, 150 * scale, 150 * scale, 0.16, alpha)
        state.robbed = h.robbed.col
    end
    if loot < h.stampAt then return end
    local since = loot - h.stampAt
    local k = since / 0.14
    local scale = k < 1 and 3.2 - 2.2 * EaseOut(k) or 1 + math.sin(since * 6) * 0.012
    local wide = math.min(440, W * 0.62)
    -- Beside the winner, not over them.
    Draw(Pic("lucky", 10, "hype-lucky"), Mid(lay, h.winner) < W / 2 and W * 0.6 or W * 0.4, H * 0.58, wide * scale,
         wide * scale, 0.1, math.min(1, k * 3))
    state.stamp = h.winner
    if since >= 0.15 then
        local s2, a2 = Slam(loot, h.stampAt + 0.15, 2.6)
        Show(Word("first", "A56", 11, "1ST", YELLOW), Mid(lay, h.winner), lay.head + 70, s2, a2)
    end
    if since >= 0.3 then
        local k2 = (since - 0.3) / SLAM
        Point(lay, h.winner, 3, k2 < 1 and 1.8 - 0.8 * EaseOut(k2) or 1, loot)
    end
    -- Confetti from both bottom corners.
    local shown = 0
    for i, c in ipairs(h.confetti) do
        local d = since - 0.03 - c.d
        if d >= 0 then
            local drag = (1 - math.exp(-d * 1.6)) / 1.6
            local x = (c.left and 18 or W - 18) + c.vx * drag
            local y = H - 8 + c.vy * drag + 130 * d * d + 40 * d
            if y < H + 10 then
                local t = Pic("confetti" .. i, 12)
                t:SetColorTexture(c.c[1], c.c[2], c.c[3], 1)
                Draw(t, x, y, c.w, c.h, c.rot + c.vr * d, 1)
                shown = shown + 1
            end
        end
    end
    state.confetti = shown
end

-- Hearts and stars up the right edge.
local function Hearts(lay, loot)
    local h = lay.hype
    local W, H = scroll:GetWidth(), scroll:GetHeight()
    local rise, shown = math.min(300, H * 0.75), 0
    for i, heart in ipairs(h.hearts) do
        local d = loot - heart.b
        if d >= 0 and d < heart.life then
            local k = d / heart.life
            local size = heart.size * (k < 0.1 and 0.3 + 9 * k or 1.2)
            Draw(Pic("heart" .. i, 12, heart.star and "hype-star" or "hype-heart"),
                 W - 34 + heart.x + math.sin(d * 4 + heart.ph) * 10, H - 10 - k * rise, size, size,
                 heart.star and d * 3 or 0, k < 0.7 and 1 or 1 - (k - 0.7) / 0.3)
            shown = shown + 1
        end
    end
    state.hearts = shown
end

-- The white over everything: a landing's flash, and the cut's.
local function Flash(lay, loot, over, since)
    local h, a = lay.hype, 0
    if over then
        a = 0.9 * (1 - math.max(0, math.min(1, since / IN)))
    else
        for _, e in ipairs(h.flashes) do
            local dt = loot - e.t
            if dt >= 0 and dt < e.d then a = math.max(a, e.a * (1 - dt / e.d)) end
        end
    end
    state.flash = a
    if a <= 0 then return end
    local W, H = scroll:GetWidth(), scroll:GetHeight()
    local white = Pic("flash", 15)
    white:SetColorTexture(1, 1, 1, 1)
    Draw(white, W / 2 - shakeX, H / 2 - shakeY, W, H, 0, a)
end

local function Play(what)
    local s = Hype.SOUNDS[what]
    if not s then return ns.Coins.Play(what) end
    local kit = (SOUNDKIT and SOUNDKIT[s[1]]) or s[2]
    if kit then pcall(PlaySound, kit, "SFX") end
end

local function StopTension()
    if type(tension) == "number" and StopSound then pcall(StopSound, tension, 300) end
    tension = nil
end

-- The tension sound runs while `loot` is in one of the plan's stretches.
local function Tense(lay, loot, over)
    local want = false
    if lay.sound and not over then
        for _, stretch in ipairs(lay.hype.tense) do
            if loot >= stretch[1] and loot < stretch[2] then want = true end
        end
    end
    if want and not tension then
        tension = ns.Coins.Play("tension") or true
    elseif not want and tension then
        StopTension()
    end
end

-- Draws all of it as it is `loot` seconds into the loot (the hook starts
-- at 0, the race's own beat before it). `over`: the cut is made, the run
-- is on show, and only the flash is left, `since` seconds old.
function Hype.Apply(lay, loot, over, since)
    local h = lay.hype
    if not ov then Build() end
    ov:Show()
    for _, w in pairs(words) do w.used = false end
    for _, t in pairs(pics) do t.used = false end
    local keep = state.words
    for id in pairs(keep) do keep[id] = nil end
    for key in pairs(state) do state[key] = nil end
    state.words = keep
    shakeX, shakeY = 0, 0
    if not over then
        shakeX, shakeY = ShakeAt(h, loot)
        Combos(lay, loot)
        Dim(lay, loot)
        Hook(lay, loot)
        for _, beat in ipairs(h.beats) do Beat(lay, beat, loot) end
        Around(lay, loot)
        Verdict(lay, loot)
        Hearts(lay, loot)
    end
    Flash(lay, loot, over, since)
    for i in ipairs(lay.players) do
        CloseUp(cols[i], not over and h.robbed ~= nil and h.robbed.col == i and loot >= h.robbed.t)
    end
    for _, w in pairs(words) do
        if not w.used then w:Hide() end
    end
    for _, t in pairs(pics) do
        if not t.used then t:Hide() end
    end
    -- What happened since the last moment drawn is heard, once.
    if lay.sound and lastLoot and loot > lastLoot then
        for _, e in ipairs(h.sounds) do
            if e.t > lastLoot and e.t <= loot then Play(e.what) end
        end
    end
    Tense(lay, loot, over)
    lastLoot = loot
    state.zoom = not over and ZoomAt(h, loot) or 1
end

-- The race is over, skipped or called off: nothing of this is left.
function Hype.Stop()
    for _, c in ipairs(cols) do
        if c.hypeZoom then
            c.hypeZoom = nil
            c:SetScale(1)
        end
        if c.hypeAlpha then
            c.hypeAlpha = nil
            c:SetAlpha(1)
        end
        CloseUp(c, false)
    end
    if ov then ov:Hide() end
    StopTension()
    for key in pairs(state) do
        if key ~= "words" then state[key] = nil end
    end
    for id in pairs(state.words) do state.words[id] = nil end
    lastLoot = nil
end
