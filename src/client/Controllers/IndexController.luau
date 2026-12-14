--!strict
-- Index de la collection (étape 6.2) : les voitures de la collection (zone > 0), obtenues en couleur,
-- inconnues en silhouette « ??? ». Chaque carte : rareté, zone d'origine, probabilité dans sa zone
-- (sans bonus de chance), revenu, nombre obtenu. Compteur de complétion en haut.
-- Lit State.data.index (compté par le serveur à chaque voiture gardée) : rien n'est envoyé au serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local CarFactory = require(Shared.CarFactory)
local Odds = require(Shared.Odds)

local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Panel = require(script.Parent.Panel)

local IndexController = {}

local CYAN = Color3.fromRGB(80, 210, 230)
local handle = Panel.create("CarIndex", "INDEX", "Index", CYAN, Vector2.new(860, 520), 5, "📘")
local body = handle.body

-- La collection, triée par zone puis par rareté
local cars: { CarConfig.Car } = {}
for _, car in CarConfig.list do
	if car.zone > 0 then
		table.insert(cars, car)
	end
end
table.sort(cars, function(a, b)
	if a.zone ~= b.zone then
		return a.zone < b.zone
	end
	local ra, rb = RarityConfig.byId[a.rarity].index, RarityConfig.byId[b.rarity].index
	if ra ~= rb then
		return ra < rb
	end
	return a.name < b.name
end)
IndexController.total = #cars

-- Complétion
local bar = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = Color3.fromRGB(45, 48, 62), ZIndex = 42, Parent = body }, { Ui.corner(7) })
local fill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = CYAN, ZIndex = 43, Parent = bar }, { Ui.corner(7) })

local scroll = Ui.new("ScrollingFrame", { Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 1, -24), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 42, Parent = body }) :: ScrollingFrame
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(130, 178), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
Ui.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), Parent = scroll })

type Card = { car: CarConfig.Car, frame: Frame, view: ViewportFrame, name: TextLabel, count: TextLabel, info: TextLabel, known: boolean?, model: Model? }
local cards: { Card } = {}

local GREY = Color3.fromRGB(150, 155, 170)

for i, car in cars do
	local rarity = RarityConfig.byId[car.rarity]
	local zone = ZoneConfig.list[car.zone]
	local frame = Ui.panel({ Name = car.id, LayoutOrder = i, BackgroundColor3 = Ui.PANEL, ZIndex = 43, Parent = scroll })
	;(frame:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = rarity.color
	local view = Ui.new("ViewportFrame", { Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 0, 74), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 165), LightColor = Color3.fromRGB(255, 245, 230), LightDirection = Vector3.new(-1, -1.2, -0.8), ZIndex = 44, Parent = frame }) :: ViewportFrame
	local name = Ui.label({ Position = UDim2.fromOffset(6, 80), Size = UDim2.new(1, -12, 0, 20), Text = "???", ZIndex = 44, Parent = frame })
	Ui.label({ Position = UDim2.fromOffset(6, 101), Size = UDim2.new(1, -12, 0, 16), Text = rarity.name, Font = Ui.BODY, TextColor3 = rarity.color, ZIndex = 44, Parent = frame })
	local info = Ui.label({ Position = UDim2.fromOffset(6, 119), Size = UDim2.new(1, -12, 0, 34), Text = "", Font = Ui.BODY, TextColor3 = GREY, TextWrapped = true, ZIndex = 44, Parent = frame })
	local count = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(44, 18), Text = "", Font = Ui.BODY, TextColor3 = CYAN, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 45, Parent = frame })
	Ui.label({ Position = UDim2.fromOffset(6, 155), Size = UDim2.new(1, -12, 0, 16), Text = "Zone " .. car.zone .. " · " .. (if zone then zone.name else ""), Font = Ui.BODY, TextColor3 = GREY, ZIndex = 44, Parent = frame })
	table.insert(cards, { car = car, frame = frame, view = view, name = name, count = count, info = info })
end

local function setModel(card: Card, known: boolean)
	if card.known == known then
		return
	end
	card.known = known
	if card.model then
		card.model:Destroy()
	end
	local model = CarFactory.build(card.car.id, not known, false)
	local cf, size = model:GetBoundingBox()
	model:PivotTo(CFrame.Angles(0, math.rad(-35), 0) * CFrame.new(-cf.Position))
	model.Parent = card.view
	card.model = model
	local camera = card.view.CurrentCamera or Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = card.view
	card.view.CurrentCamera = camera
	local dist = (math.max(size.X, size.Z) * 0.5) / math.tan(math.rad(15)) * 1.05
	camera.CFrame = CFrame.lookAt(Vector3.new(0, dist * 0.35, dist), Vector3.zero)
	card.view.ImageColor3 = if known then Color3.new(1, 1, 1) else Color3.fromRGB(20, 22, 30)
end

local function refresh()
	local index = (State.data and State.data.index) or {}
	local found = 0
	for _, card in cards do
		local n = index[card.car.id] or 0
		local known = n > 0
		if known then
			found += 1
		end
		card.name.Text = if known then card.car.name else "???"
		card.count.Text = if known then "×" .. n else ""
		local p = Odds.chanceOf(card.car.id, card.car.zone)
		card.info.Text = Odds.oneIn(p) .. "\n" .. (if known then Ui.formatRate(card.car.income) .. " $/s" else "revenu ?")
		if handle.isOpen() then
			setModel(card, known)
		end
	end
	handle.subtitle.Text = string.format("%d / %d voitures (%d %%)", found, #cards, math.floor(found / #cards * 100))
	fill.Size = UDim2.fromScale(found / #cards, 1)
	IndexController.found = found
end

handle.onOpen = refresh
State.observe(function()
	refresh()
end)

IndexController.handle = handle
IndexController.refresh = refresh
return IndexController
