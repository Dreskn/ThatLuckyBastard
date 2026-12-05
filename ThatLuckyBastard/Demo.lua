local _, ns = ...

-- The example run: a made-up dungeon run built into the addon, for the
-- welcome ("Watch a run end") and for the empty window ("See an example
-- run"). Only what happened is made up: who looted what and when, the
-- rolls, the boss kills and the coins. Every item is a real item ID, and
-- is valued like real loot. Made only when asked for, kept in memory for
-- the session with the other example runs (ns.exampleRuns): never saved,
-- counted, pinned, deleted, repriced or shared.

local demo

-- The run, made the first time it is asked for. Its loot fills in a
-- moment later, as the game loads the items.
function ns.DemoRun()
    if demo then return demo end
    local me = ns.playerName or (GetUnitName and GetUnitName("player", true)) or UnitName("player") or "You"
    local myClass = select(2, UnitClass("player"))
    demo = ThatLuckyBastard.AddExampleRun({
        name = "The Deadmines",
        soon = true, -- long after login: no wait for the price addons
        startedAt = time() - 3600,
        length = 52,
        players = {
            [me] = { class = myClass, role = "DAMAGER" },
            Skinnyjoe = { class = "HUNTER", role = "DAMAGER" },
            Vexia = { class = "ROGUE", role = "DAMAGER" },
            Thorgrim = { class = "WARRIOR", role = "TANK" },
            Elyndra = { class = "PRIEST", role = "HEALER" },
        },
        bosses = {
            { 6, "Rhahk'Zor" }, { 14, "Sneed" }, { 19, "Gilnid" }, { 27, "Mr. Smite" },
            { 38, "Captain Greenskin" }, { 44, "Edwin VanCleef" }, { 48, "Cookie" },
        },
        coins = { [me] = 18240, Skinnyjoe = 15960, Vexia = 18240, Thorgrim = 18240, Elyndra = 17110 },
        loot = {
            { 3, "Skinnyjoe", 2318, 4 },    -- Light Leather
            { 4, me, 2589, 5 },             -- Linen Cloth
            { 5, "Skinnyjoe", 2589, 4 },
            { 6, "Elyndra", 2589, 7 },
            { 7, "Vexia", 2447, 3 },        -- Peacebloom
            { 8, "Skinnyjoe", 2318, 5 },
            { 9, "Skinnyjoe", 7073, 3 },    -- Broken Fang (junk)
            { 10, "Skinnyjoe", 783, 2 },    -- Light Hide
            { 11, me, 4865, 2 },            -- Ruined Pelt (junk)
            { 12, "Skinnyjoe", 2318, 6 },
            { 13, "Vexia", 2589, 6 },
            { 15, "Thorgrim", 2770, 5 },    -- Copper Ore
            { 16, me, 2589, 5 },
            { 17, "Skinnyjoe", 2318, 4 },
            { 18, "Vexia", 7074, 5 },       -- Chipped Claw (junk)
            { 19, "Elyndra", 1210, 1 },     -- Shadowgem
            { 20, "Skinnyjoe", 2589, 5 },
            { 21, "Vexia", 873, 1,          -- Staff of Jordan (epic BoE)
              { Vexia = "n98", Thorgrim = "n97", Skinnyjoe = "g88", [me] = "g41", Elyndra = "g9" } },
            { 22, "Vexia", 2447, 5 },
            { 23, "Skinnyjoe", 2318, 5 },
            { 24, "Thorgrim", 2770, 7 },
            { 25, "Skinnyjoe", 783, 2 },
            { 26, "Skinnyjoe", 7073, 4 },
            { 27, "Thorgrim", 7230, 1,      -- Smite's Mighty Hammer (BoP)
              { Thorgrim = "n64", Vexia = "n12", [me] = "g33", Skinnyjoe = "p", Elyndra = "p" } },
            { 28, "Vexia", 2589, 5 },
            { 29, "Skinnyjoe", 2318, 6 },
            { 30, me, 2589, 4 },
            { 31, "Skinnyjoe", 2319, 5 },   -- Medium Leather
            { 33, "Skinnyjoe", 1482, 1,     -- Shadowfang (blue BoE)
              { Skinnyjoe = "n55", Thorgrim = "n31", [me] = "g71", Vexia = "g40", Elyndra = "g1" } },
            { 33.5, "Skinnyjoe", 4232, 1 }, -- Medium Hide
            { 34, me, 2592, 3 },            -- Wool Cloth
            { 35, "Skinnyjoe", 2318, 4 },
            { 36, me, 4865, 2 },
            { 37, "Skinnyjoe", 2319, 6 },
            { 38, "Elyndra", 5201, 1,       -- Emberstone Staff (BoP)
              { Elyndra = "n77", [me] = "g50", Vexia = "g30", Thorgrim = "p", Skinnyjoe = "p" } },
            { 39, "Thorgrim", 858, 2 },     -- Lesser Healing Potion
            { 40, "Skinnyjoe", 783, 1 },
            { 41, "Skinnyjoe", 2318, 4 },
            { 42, "Elyndra", 2592, 4 },
            { 43, "Skinnyjoe", 2319, 5 },
            { 44, me, 5191, 1,              -- Cruel Barb (BoP)
              { [me] = "n100", Vexia = "n61", Thorgrim = "g72", Skinnyjoe = "g15", Elyndra = "p" } },
            { 45, me, 2592, 3 },
            { 46, "Skinnyjoe", 4232, 2 },
            { 47, "Skinnyjoe", 2319, 6 },
        },
    })
    return demo
end

-- Opens the window on the example run; with `ceremony`, with its reveal
-- (the race), once its loot is in: a few tries, half a second apart.
function ns.ShowDemo(ceremony)
    local s = ns.DemoRun()
    local tries = 0
    local function Open()
        tries = tries + 1
        if ceremony and #s.log == 0 and tries < 12 then return C_Timer.After(0.5, Open) end
        ns.ShowWindow(ceremony and #s.log > 0, s)
    end
    Open()
end
