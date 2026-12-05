local _, ns = ...

-- Minimap button: left-click opens the window, right-click a menu (the
-- meter, the farm tracker, Statistics, Options, the news), shift-click the
-- farm strip, drag moves it around the minimap. Shown or hidden by the
-- showMinimap option; its position is saved as an angle. A dot on it says
-- there are news not read yet (News.lua).

local b = CreateFrame("Button", "ThatLuckyBastardMinimapButton", Minimap)
b:SetSize(32, 32)
b:SetFrameStrata("MEDIUM")
b:SetFrameLevel(8)
b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
b:RegisterForDrag("LeftButton")
b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
b:Hide()

local background = b:CreateTexture(nil, "BACKGROUND")
background:SetSize(20, 20)
background:SetPoint("TOPLEFT", 7, -5)
background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

local icon = b:CreateTexture(nil, "ARTWORK")
icon:SetSize(19, 19)
icon:SetPoint("TOPLEFT", 6, -5)
icon:SetTexture(ns.LOGO)

local border = b:CreateTexture(nil, "OVERLAY")
border:SetSize(53, 53)
border:SetPoint("TOPLEFT")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

-- News not read yet: a dot in the accent colour, top right.
local dot = b:CreateTexture(nil, "OVERLAY", nil, 2)
dot:SetSize(10, 10)
dot:SetPoint("TOPRIGHT", -2, -2)
dot:SetTexture(ns.Breakdown.CIRCLE) -- the addon's own round mark, in the accent (below)
dot:Hide()
b.dot = dot

-- The right-click menu: the game's own where it has one, else a small
-- list of our own, shut by a choice, Escape, or the mouse leaving it.
local ENTRIES = {
    { "Breakdown", function() ns.OpenByHand() end },
    { "Meter", function() ns.ToggleMeter() end },
    { "Farm tracker", function() ns.ToggleFarmStrip() end },
    { "Statistics", function() ns.ShowBrowse("dungeons") end },
    { "Options", function() ns.ToggleOptions() end },
    { "What's new", function() ns.ShowNews(true) end },
}
ns.MINIMAP_MENU = ENTRIES -- for the tests

local menu = CreateFrame("Frame", "ThatLuckyBastardMinimapMenu", UIParent)
menu:SetFrameStrata("DIALOG")
menu:SetSize(130, #ENTRIES * 20 + 30)
menu:SetClampedToScreen(true)
menu:EnableMouse(true)
menu:Hide()
tinsert(UISpecialFrames, "ThatLuckyBastardMinimapMenu")
menu.bg = menu:CreateTexture(nil, "BACKGROUND")
menu.bg:SetAllPoints()
menu.bg:SetColorTexture(0.06, 0.07, 0.09, 0.96)
menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
menu.title:SetPoint("TOPLEFT", 8, -7)
menu.title:SetText(ns.NAME)
menu.rows = {}
for i, entry in ipairs(ENTRIES) do
    local r = CreateFrame("Button", nil, menu)
    r:SetHeight(20)
    r:SetPoint("TOPLEFT", 2, -24 - (i - 1) * 20)
    r:SetPoint("TOPRIGHT", -2, -24 - (i - 1) * 20)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.10)
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.text:SetPoint("LEFT", 8, 0)
    r.text:SetText(entry[1])
    r:SetScript("OnClick", function()
        menu:Hide()
        entry[2]()
    end)
    menu.rows[i] = r
end
-- Left alone for a moment, it shuts.
local away = 0
menu:SetScript("OnUpdate", function(self, dt)
    if self:IsMouseOver() or b:IsMouseOver() then
        away = 0
    else
        away = away + dt
        if away > 1.5 then self:Hide() end
    end
end)

local function ShowMenu()
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(b, function(_, root)
            root:CreateTitle(ns.NAME)
            for _, entry in ipairs(ENTRIES) do root:CreateButton(entry[1], entry[2]) end
        end)
        return
    end
    if menu:IsShown() then return menu:Hide() end
    away = 0
    menu:ClearAllPoints()
    menu:SetPoint("TOPRIGHT", b, "BOTTOMLEFT", 8, 8)
    menu:Show()
    menu:Raise()
end

local function Place()
    local angle = math.rad(ns.db.options.minimapAngle or 215)
    local radius = Minimap:GetWidth() / 2 + 5
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function FollowCursor()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    ns.db.options.minimapAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
    Place()
end

b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowCursor) end)
b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

b:SetScript("OnClick", function(_, button)
    if IsShiftKeyDown() then
        ns.ToggleFarmStrip()
    elseif button == "RightButton" then
        ShowMenu()
    else
        ns.OpenByHand() -- with the news, when there are some (News.lua)
    end
end)

b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(ns.BRAND)
    GameTooltip:AddLine("Left-click: loot breakdown", 1, 1, 1)
    GameTooltip:AddLine("Right-click: menu", 1, 1, 1)
    GameTooltip:AddLine("Shift-click: farm tracker", 1, 1, 1)
    GameTooltip:AddLine("Drag: move this button", 1, 1, 1)
    if dot:IsShown() then GameTooltip:AddLine("What's new: left-click", 1, 0.82, 0) end
    GameTooltip:Show()
end)
b:SetScript("OnLeave", GameTooltip_Hide)

function ns.UpdateMinimapButton()
    dot:SetShown(ns.NewsPending ~= nil and #ns.NewsPending() > 0)
    local accent = ns.ThemeAccent()
    dot:SetVertexColor(accent[1], accent[2], accent[3])
    if ns.db.options.showMinimap then
        Place()
        b:Show()
    else
        b:Hide()
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", ns.UpdateMinimapButton)
