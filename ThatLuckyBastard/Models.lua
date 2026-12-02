local _, ns = ...

-- The 3D picture: each player's own model, full height, in the head of
-- their column, playing the game's emotes. The game draws a player only
-- while they are in the group and in sight, and a run is shown as it is
-- left, when the others are still inside or far away. So each model is
-- caught while the player is near, during the run, and kept until
-- /reload: the game keeps a model once loaded, with the player gone, out
-- of the group or on another continent (seen in game, 2026-11-29).
-- Anyone never caught keeps their class icon. In the race (Race.lua)
-- each model stands, cheers when one of the run's three best items
-- lands in its column, then plays its place; once the run is on show,
-- its award.

local Breakdown = ns.Breakdown
local content = Breakdown.content
local issecret = issecretvalue or function() return false end
local Models = {}
Breakdown.Models = Models

-- The model's frame, and how much of the head it takes with its border.
Models.W, Models.H, Models.ROOM = 60, 92, 100
-- How many players' models are kept (the one caught longest ago goes
-- first), how often the group is looked over for anyone near and not
-- caught yet, and how long a model is kept before it may be caught
-- again, for the loot they have put on since (seconds).
Models.MAX_KEPT = 25
local LOOK, FRESH = 5, 20

-- The game's animation numbers for the emotes played.
local ANIM = {
    stand = 0, talk = 60, shrug = 65, bow = 66, wave = 67, cheer = 68, dance = 69, laugh = 70,
    sleep = 71, roar = 74, kneel = 75, cry = 77, chicken = 78, beg = 79, applaud = 80, flex = 82,
    shy = 83, point = 84, salute = 113,
}
Models.ANIM = ANIM

-- Each award's emote, by the award's key.
local BY_AWARD = {
    ninja = "laugh", lucky = "cheer", jackpot = "dance", lionshare = "flex", fairshare = "bow",
    empty = "shrug", onehit = "cheer", purple = "dance", farmer = "wave", packmule = "kneel",
    hoarder = "chicken", vendor = "shrug", errand = "salute", nat100 = "cheer", snakeeyes = "cry",
    hotdice = "laugh", colddice = "cry", window = "point", saint = "bow", heartbreak = "cry",
    lowball = "laugh", photo = "cheer", dejavu = "shrug", hotstreak = "dance", dryspell = "beg",
    nemesis = "roar", overkill = "roar", afk = "sleep", hunterloot = "laugh", needfirst = "shy",
    dkp = "beg", tanktax = "flex", healertip = "bow", topdps = "roar", classact = "salute",
    classclown = "chicken", bosspet = "shy", collector = "cheer", busy = "talk", second = "applaud",
    avgjoe = "talk", magpie = "cheer", bossmagnet = "roar", trashpanda = "laugh", leftovers = "shrug",
    booby = "shrug", runnerup = "applaud", firstdibs = "point", lastcall = "wave", tourist = "wave",
}
Models.BY_AWARD = BY_AWARD

-- A player's emote for their award (as RunAwards gives it); without one
-- they stand.
function Models.AwardEmote(award)
    return award and BY_AWARD[award.key] or "stand"
end

-- A player's emote once the run is in, of `n` players (your call of
-- 2026-11-29): the winner dances whatever their award, never crying; the
-- others play their award. While the run is going (`live`) nobody has
-- won yet, and there are no awards: they stand.
function Models.RunEmote(rank, award, n, live)
    if live then return "stand" end
    if rank == 1 and n > 1 then return "dance" end
    return Models.AwardEmote(award)
end

-- A place's emote once the race is run, of `n` players: the winner
-- dances, the last cries (from three players up), the second applauds,
-- the third cheers and the rest shrug.
function Models.PlaceEmote(rank, n)
    if rank == 1 then return "dance" end
    if rank == n and n >= 3 then return "cry" end
    if rank == 2 then return "applaud" end
    if rank == 3 then return "cheer" end
    return "shrug"
end

-- The kept models, by player name. Each is one frame of its own, on the
-- window's content as the columns are, and only laid over a column's
-- head to be shown there (Models.Set): a model moved to another frame
-- may come up blank.
local kept = {}
Models.kept = kept

-- Plays the animation again: the game drops one set before the model
-- has loaded, and plays most emotes only once.
local function Again(model)
    if model.anim then model:SetAnimation(model.anim) end
end

-- Plays `emote` on `model`, from its start only when it changes, so a
-- redraw does not restart it.
function Models.Play(model, emote)
    local anim = ANIM[emote] or 0
    if model.anim == anim then return end
    model.anim = anim
    model:SetAnimation(anim)
end

local function NewModel()
    local model = CreateFrame("PlayerModel", nil, content)
    model:SetSize(Models.W, Models.H)
    if model.SetKeepModelOnHide then model:SetKeepModelOnHide(true) end
    model:SetScript("OnModelLoaded", Again)
    model:SetScript("OnShow", Again) -- its emote again, after the window was closed
    pcall(model.SetScript, model, "OnAnimFinished", Again) -- not every client has it
    model:Hide()
    return model
end

-- `name`'s frame: theirs, a new one, or with MAX_KEPT kept the one
-- caught longest ago that is in no column, let go of its model.
local function FrameFor(name)
    if kept[name] then return kept[name] end
    local count, oldest = 0, nil
    for n, model in pairs(kept) do
        count = count + 1
        if not model.col and (not oldest or model.caughtAt < kept[oldest].caughtAt) then oldest = n end
    end
    local model
    if count < Models.MAX_KEPT then
        model = NewModel()
    elseif oldest then
        model = kept[oldest]
        kept[oldest] = nil
        model:ClearModel()
    else
        return nil
    end
    kept[name] = model
    return model
end

-- Loads `unit` (in sight) as `name`'s model, whole and facing out. Its
-- emote went with the old one: the next Play sets it again.
local function Catch(name, unit)
    local model = FrameFor(name)
    if not model then return nil end
    model:SetUnit(unit)
    if model.SetPortraitZoom then model:SetPortraitZoom(0) end
    model:SetFacing(0)
    model.caughtAt = GetTime()
    model.anim = nil
    C_Timer.After(0.25, function() Again(model) end) -- in case the model came in after it
    return model
end

-- Whether `model` may be caught again: a while ago, and not on show
-- (loading it again there makes it flicker).
local function Stale(model)
    return not model:IsVisible() and GetTime() - model.caughtAt >= FRESH
end

-- `name`'s model to show, if any: caught now when `unit` is given (they
-- are in sight) and none is kept or it is stale, else the one kept.
function Models.For(name, unit)
    local model = kept[name]
    if unit and (not model or Stale(model)) then return Catch(name, unit) or model end
    return model
end

-- Whether any of `players` has a model to show.
function Models.AnyFor(players)
    for _, p in ipairs(players) do
        if kept[p.name] then return true end
        local unit = Breakdown.UnitForName(p.name)
        if unit and Breakdown.InSight(unit) then return true end
    end
    return false
end

-- Lays `model` over column `c`'s head (where c.slot is), or takes the
-- column's model away (`model` nil). A model shows in one column at a
-- time: the column it was in before lets it go.
function Models.Set(c, model)
    local old = c.model
    if old and old ~= model and old.col == c then
        old:Hide()
        old.col = nil
    end
    c.model = model
    if not model then return end
    model.col = c
    model:ClearAllPoints()
    model:SetAllPoints(c.slot)
    model:SetFrameLevel(c:GetFrameLevel() + 1)
    model:Show()
end

-- Catches everyone in the group who is near and has no model yet; with
-- `again`, also those caught a while ago and not on show. In a party
-- only, and during a run (questing in a party catches nobody): in a raid
-- a model is caught when a column shows it, as anyone's is who is in
-- sight then.
local function CatchGroup(again)
    local o = ns.db and ns.db.options
    if not o or o.portrait ~= "3d" or not IsInGroup() or IsInRaid() then return end
    local s = ns.db.active
    if not s or not ns.InProgress(s) or s.pausedAt then return end
    for i = 1, 4 do
        local unit = "party" .. i
        if UnitExists(unit) and UnitIsVisible(unit) then
            local name = GetUnitName(unit, true)
            if name and not issecret(name) then
                local model = kept[name]
                if not model or (again and Stale(model)) then
                    Catch(name, unit)
                end
            end
        end
    end
end

-- When the group stands together: a fight is over, a boss is down, a
-- roll is up over a body. And every few seconds, out of a fight, for
-- anyone not caught yet.
local watch = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_REGEN_ENABLED", "ENCOUNTER_END", "START_LOOT_ROLL" }) do
    pcall(watch.RegisterEvent, watch, event) -- in case this client lacks one
end
watch:SetScript("OnEvent", function() CatchGroup(true) end)
local since = 0
watch:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since < LOOK then return end
    since = 0
    if not InCombatLockdown() then CatchGroup(false) end
end)
