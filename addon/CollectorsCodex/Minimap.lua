-- Collector's Codex: the minimap button. Click opens or closes the Codex; drag moves it around the minimap's edge.
-- WHAT: A round button like Global Alt Helper's (no library), showing the Codex icon.
-- WHY:  The owner wanted a minimap button besides /codex and the AddOns menu. Building it by hand (as GAH does) avoids
--       shipping LibDBIcon and its dependencies for one button.
local _, ns = ...
local Minimap_ = {}
ns.Minimap = Minimap_

-- WHAT: Starting angle in degrees (0 = right, 90 = top). WHY: Away from GAH's default (200) so they don't overlap.
local DEFAULT_ANGLE = 160
-- WHAT: math.atan2 in WoW's Lua 5.1; math.atan(y, x) does the same in newer Lua. WHY: Tests run on a newer Lua.
local atan2 = math.atan2 or math.atan

local button -- WHAT: The button, created at login. WHY: The Minimap frame and the saved data must exist first.

-- WHAT: The button's saved settings ({ angle, hidden }), created on first use.
-- WHY:  Kept in the Codex's own account-wide data, so position and hidden state survive /reload and logging out.
local function Settings()
	local db = ns.InitDB()
	db.minimap = db.minimap or {}
	return db.minimap
end
Minimap_.Settings = Settings

-- WHAT: The x, y offset from the minimap's centre for an angle (degrees) on a circle of the given radius.
-- WHY:  Kept apart from the frames so the placement can be tested without the game.
function Minimap_.Offset(angle, radius)
	local a = math.rad(angle)
	return math.cos(a) * radius, math.sin(a) * radius
end

-- WHAT: The angle (degrees) from the minimap's centre (mx, my) to the cursor (cx, cy).
-- WHY:  Dragging sets the angle to wherever the cursor is around the minimap.
function Minimap_.AngleTo(cx, cy, mx, my)
	return math.deg(atan2(cy - my, cx - mx))
end

-- WHAT: Places the button on the minimap's edge at the saved angle.
local function Place()
	-- WHAT: Radius = half the minimap's width plus a little. WHY: Sits on the ring, like other minimap buttons.
	local radius = (Minimap:GetWidth() / 2) + 10
	local x, y = Minimap_.Offset(Settings().angle or DEFAULT_ANGLE, radius)
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

-- WHAT: The tooltip shown while hovering the button.
local function ShowTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText("Collector's Codex")
	GameTooltip:AddLine("Click to open or close.", 1, 1, 1)
	-- WHAT: The community count in gold. WHY: Issue #10: how many Codex users are online, without opening the window.
	if ns.Comms then GameTooltip:AddLine(ns.Comms.StatusText(), 0.83, 0.63, 0.09) end
	-- WHAT: Grey hint line. WHY: Tells how to move or hide the button without a settings page.
	GameTooltip:AddLine("Drag to move. /codex minimap hides it.", 0.7, 0.7, 0.7)
	GameTooltip:Show()
end

-- WHAT: While dragging, follow the cursor around the minimap and save the angle.
local function FollowCursor()
	local mx, my = Minimap:GetCenter()
	local cx, cy = GetCursorPosition()
	-- WHAT: The cursor is in screen pixels; divide by the minimap's scale. WHY: Otherwise UI scale throws the angle off.
	local scale = Minimap:GetEffectiveScale()
	Settings().angle = Minimap_.AngleTo(cx / scale, cy / scale, mx, my)
	Place()
end

-- WHAT: Builds the button (once): background, Codex icon, the round tracking border.
-- WHY:  Same layers and sizes as GAH's button and the common library buttons, so it looks native next to them.
local function Create()
	if button or not Minimap then return end
	-- WHAT: A named button. WHY: Minimap-button collector addons find buttons by name.
	local b = CreateFrame("Button", "CollectorsCodexMinimapButton", Minimap)
	b:SetSize(31, 31)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(8)
	b:RegisterForClicks("AnyUp")
	b:RegisterForDrag("LeftButton")
	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetSize(20, 20)
	bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	bg:SetPoint("TOPLEFT", 7, -5)
	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetSize(17, 17)
	-- WHAT: The Codex icon (media/icon.tga), cropped inside its gold rim. WHY: The round border replaces the tile's rim.
	icon:SetTexture("Interface\\AddOns\\CollectorsCodex\\media\\icon")
	icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
	icon:SetPoint("TOPLEFT", 7, -6)
	local border = b:CreateTexture(nil, "OVERLAY")
	border:SetSize(53, 53)
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetPoint("TOPLEFT")

	b:SetScript("OnClick", function() ns.Toggle() end)
	b:SetScript("OnEnter", ShowTooltip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- WHAT: Follow the cursor only while dragging. WHY: No per-frame work the rest of the time.
	b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowCursor) end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

	button = b
	Place()
	if Settings().hidden then b:Hide() end
end
Minimap_.Create = Create

-- WHAT: True unless the player hid the button. WHY: The Settings page's checkbox and /codex minimap read it.
function ns.IsMinimapShown()
	return not Settings().hidden
end

-- WHAT: Saves whether the button is shown and shows or hides it at once; prints nothing.
-- WHY:  The one setter the Settings page and "/codex minimap" share (PRD-002, ADR-020); the chat command says what it
--       did itself. Before login the button doesn't exist yet: the choice is only saved, and Create() reads it.
function ns.SetMinimapShown(on)
	Settings().hidden = not on
	if button then button:SetShown(on and true or false) end
end

-- WHAT: The switch as a registered setting under "Interface". WHY: Shown on the Settings page (PRD-002); guarded so a
--       namespace without Core's settings list (an old test) still loads this file.
if ns.RegisterSetting then
	ns.RegisterSetting({
		key = "minimap.shown", group = "Interface", order = 1, kind = "toggle",
		label = "Show minimap button",
		help = "The Codex button on the minimap's edge. /codex minimap also hides or shows it.",
		get = ns.IsMinimapShown,
		set = ns.SetMinimapShown,
	})
end

-- WHAT: Builds the button at login. WHY: PLAYER_LOGIN comes after the saved data loads and the minimap exists.
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self)
	Create()
	self:UnregisterEvent("PLAYER_LOGIN")
end)
