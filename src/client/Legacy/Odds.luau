--!strict
-- Probabilités consultables : pour chaque casse, la chance de chaque rareté avec la Chance actuelle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared.Config.Rarities)
local Zones = require(Shared.Config.Zones)
local Upgrades = require(Shared.Config.Upgrades)
local Rng = require(Shared.Rng)
local Events = require(Shared.Config.Events)

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)

local Odds = {}

local _, body = Hud.makeWindow("Odds", "Probabilités", Color3.fromRGB(90, 140, 255))
local selected = 1

local tabs = Ui.new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = tabs })

local list = Ui.new("Frame", { Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -80), Parent = body })
Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
local note = Ui.label({ Name = "Note", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 26), Font = Ui.BODY, TextColor3 = Color3.fromRGB(190, 195, 215), Text = "", Parent = body })

local rows = {}
for i, r in Rarities.list do
	local row = Ui.new("Frame", { BackgroundColor3 = Ui.PANEL, Size = UDim2.new(1, 0, 0, 38), LayoutOrder = i, Parent = list }, { Ui.corner(8) })
	local bar = Ui.new("Frame", { Name = "Bar", BackgroundColor3 = r.color, BackgroundTransparency = 0.45, Size = UDim2.fromScale(0, 1), Parent = row }, { Ui.corner(8) })
	Ui.label({ Size = UDim2.new(0.45, 0, 1, -8), Position = UDim2.fromOffset(10, 4), Text = r.name, TextColor3 = r.color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2, Parent = row })
	local pct = Ui.label({ Size = UDim2.new(0.25, 0, 1, -8), Position = UDim2.new(0.45, 0, 0, 4), Text = "", ZIndex = 2, Parent = row })
	Ui.label({ Size = UDim2.new(0.28, 0, 1, -10), Position = UDim2.new(0.71, 0, 0, 5), Text = string.format("%s – %s", Ui.formatNumber(r.minValue), Ui.formatMoney(r.maxValue)), Font = Ui.BODY, ZIndex = 2, Parent = row })
	rows[i] = { bar = bar, pct = pct }
end

local tabButtons = {}

local function refresh()
	local profile = State.profile
	local luck = if profile then Upgrades.byId.luck.value(profile.upgrades.luck) else 1
	if State.boostLeft("lucky") > 0 then
		luck *= 1.5
	end
	local event = Events.current()
	if event then
		luck *= event.luck
	end
	local chances = Rng.chances(selected, luck)
	for i, p in chances do
		rows[i].pct.Text = if p < 1 then string.format("%.2f %%", p) else string.format("%.1f %%", p)
		rows[i].bar.Size = UDim2.fromScale(math.clamp(p / 60, 0.01, 1), 1)
	end
	note.Text = string.format("Ta chance x%.2f · tas lourds : +4 %% de chance par poids", Rng.clampLuck(luck))
	for i, b in tabButtons do
		b.BackgroundColor3 = if i == selected then Zones.list[i].accent else Color3.fromRGB(60, 62, 75)
	end
end

for i, zone in Zones.list do
	tabButtons[i] = Ui.button({ Text = zone.name, Size = UDim2.new(0.2, -5, 1, 0), Parent = tabs }, function()
		selected = i
		refresh()
	end)
end

State.observe(refresh)

Hud.addMenuButton("Probas", Color3.fromRGB(90, 140, 255), 4, function()
	refresh()
	Hud.openPanel("Odds")
end)

return Odds
