local _, ns = ...

-- Help around the edges: hints (a notice the first time something
-- matters, once each), the report (version and settings as text, for a
-- bug report), the key bindings (Bindings.xml), and the addon's line in
-- the game's own settings. Nothing here sends anything anywhere.

----------------------------------------------------------------------
-- Hints. db.hints[key] = true once shown. None before the welcome has
-- been seen (db.welcomeDue), and none with the Hints option off.
----------------------------------------------------------------------

-- `peek`: only say whether it would show.
function ns.Hint(key, title, text, peek)
    local db = ns.db
    if not db or db.welcomeDue or db.options.hints == false or not ns.Notice then return false end
    db.hints = db.hints or {}
    if db.hints[key] then return false end
    if peek then return true end
    db.hints[key] = true
    ns.Notice(title, text, ns.LOGO)
    return true
end

-- As a run ends: the next of these not shown yet, one per run.
local AFTER_RUN = {
    { "awards", "Awards", "Click an award to see how each is won." },
    { "items", "Items", "Right-click an item: its price, ignore it, or split it." },
    { "share", "Share", "Share posts a link or a summary, only when you click." },
    { "stats", "Statistics", "Every dungeon's averages, your regulars and your luck." },
}
-- True when one was shown (`peek`: when one would be).
function ns.RunEndHint(peek)
    for _, h in ipairs(AFTER_RUN) do
        if ns.Hint(h[1], h[2], h[3], peek) then return true end
    end
    return false
end

----------------------------------------------------------------------
-- The report: what a bug report needs, as text to copy. Counts and
-- settings only: no player's name, no item, no run.
----------------------------------------------------------------------

local function Count(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
end

function ns.ReportText()
    local db, o = ns.db, ns.db.options
    local lines = {}
    local function add(text, ...) lines[#lines + 1] = select("#", ...) > 0 and text:format(...) or text end
    add("%s %s", ns.NAME, ns.VERSION or "?")
    local version, build, _, interface = "?", "?", nil, "?"
    if GetBuildInfo then version, build, _, interface = GetBuildInfo() end
    add("Game %s (build %s, interface %s), %s", tostring(version), tostring(build), tostring(interface),
        GetLocale and GetLocale() or "?")
    add("Theme %s, layout %s, size %d%%", tostring(db.theme), o.useColumns and (o.mini and "mini" or "columns") or "list",
        (o.scale or 1) * 100 + 0.5)
    add("Prices: %s", ns.PriceSourceName() or "vendor only")
    if ns.GargulReport then add("%s", ns.GargulReport()) end
    local pinned, packed = 0, 0
    for _, s in ipairs(db.history) do
        if ns.RunField(s, "pinned") then pinned = pinned + 1 end
        if ns.IsPacked(s) then packed = packed + 1 end
    end
    add("Runs: %d kept (%d pinned, %d still packed), %d shared, %d unreadable", #db.history, pinned, packed, #db.shared,
        db.unread and #db.unread or 0)
    -- Runs the last logout could not pack, and the field that stood in the way.
    if type(db.packFails) == "table" and next(db.packFails) then
        local why, n = {}, 0
        for reason, count in pairs(db.packFails) do
            why[#why + 1] = tostring(reason) .. (count > 1 and (" x" .. count) or "")
            n = n + count
        end
        table.sort(why)
        add("Not packed at the last logout: %d (%s)", n, table.concat(why, ", "))
    end
    local s = db.active
    add("Now: %s", (s and ((s.manual and "a farm" or "a run") .. (s.leftAt and ", left" or ", going")
        .. (s.pausedAt and ", paused" or "")) or "no run") .. (db.farmAside and ", a farm set aside" or ""))
    local drops = 0
    for _, list in pairs(db.drops or {}) do drops = drops + Count(list) end
    add("Statistics: %d dungeons, %d regulars, %d drops, %d farm zones", Count(db.records), Count(db.people), drops,
        Count(db.farms))
    -- Options that are not as installed.
    local changed = {}
    for key, default in pairs(ns.OPTION_DEFAULTS) do
        local value = o[key]
        if type(default) == "table" then
            local off = {}
            for k, v in pairs(default) do
                if type(value) == "table" and value[k] ~= v and type(v) ~= "table" then off[#off + 1] = k end
            end
            table.sort(off)
            if key ~= "accentCustom" and #off > 0 then changed[#changed + 1] = key .. " (" .. table.concat(off, " ") .. ")" end
        elseif value ~= default and key ~= "minimapAngle" then
            changed[#changed + 1] = key .. "=" .. tostring(value)
        end
    end
    table.sort(changed)
    add("Options changed: %s", #changed > 0 and table.concat(changed, ", ") or "none")
    -- The faults kept (ns.Fault): how often, what, where, on which version, when.
    local errors = type(db.errors) == "table" and db.errors or {}
    add("Errors: %s", #errors > 0 and tostring(#errors) or "none")
    for _, f in ipairs(errors) do
        add("  %dx %s (%s, %s, %s)", f.n or 1, tostring(f.e), tostring(f.w or "?"), tostring(f.v or "?"),
            date("%Y-%m-%d", f.t or 0))
    end
    return table.concat(lines, "\n")
end

function ns.ShowReport()
    ns.ShowText("Report", ns.ReportText(), "Selected. |cffffd100Ctrl+C|r to copy, then paste it into your bug report. No names in it.")
end

----------------------------------------------------------------------
-- Key bindings (Bindings.xml): the game lists them under AddOns.
----------------------------------------------------------------------

BINDING_HEADER_THATLUCKYBASTARD = ns.NAME
BINDING_NAME_THATLUCKYBASTARD_WINDOW = "Breakdown window"
BINDING_NAME_THATLUCKYBASTARD_METER = "Meter"
BINDING_NAME_THATLUCKYBASTARD_FARM = "Farm tracker"
BINDING_NAME_THATLUCKYBASTARD_FARMGO = "Farm: start, pause, resume"

function ThatLuckyBastard_Key(what)
    if not ns.db then return end
    if what == "window" then
        ns.OpenByHand()
    elseif what == "meter" then
        ns.ToggleMeter()
    elseif what == "farm" then
        ns.ToggleFarmStrip()
    elseif what == "farmgo" then
        local s = ns.ActiveFarm()
        if not s then
            local ok, why = ns.StartFarm()
            if ok then ns.ShowFarmStrip() elseif why then ns.Notice(ns.NAME, why, ns.LOGO) end
        elseif s.pausedAt then
            ns.ResumeFarm()
        else
            ns.PauseFarm()
        end
    end
end

----------------------------------------------------------------------
-- The game's own settings: a line for the addon under AddOns, with the
-- way to its options. (Where this client has that panel.)
----------------------------------------------------------------------

pcall(function()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(ns.NAME)
    local text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("TOPLEFT", 16, -44)
    text:SetText("Its options have a window of their own: /tlb options, or right-click the minimap button.")
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(140, 24)
    open:SetPoint("TOPLEFT", 16, -72)
    open:SetText("Open options")
    open:SetScript("OnClick", function()
        if ns.db then ns.ShowOptions("Basics") end
    end)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, ns.NAME))
end)
