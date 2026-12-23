--!strict
-- Index de la collection, zone par zone : la liste des zones est à droite (voitures trouvées / total), les
-- voitures de la zone choisie à gauche. Une voiture obtenue est en couleur, une inconnue en silhouette « ??? ».
-- Chaque carte : rareté, probabilité dans sa zone avec la chance actuelle du joueur (crochet, passes, boost du serveur ;
-- jauge de lancer au plus bas), revenu, nombre obtenu.
-- Lit State.data.index (compté par le serveur à chaque voiture gardée) et State.data.luck : rien n'est envoyé au serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local CarFactory = require(Shared.CarFactory)
local Format = require(Shared.Format)
local Odds = require(Shared.Odds)

local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Panel = require(script.Parent.Panel)
local Sfx = require(script.Parent.Sfx)

local IndexController = {}

local CYAN = Color3.fromRGB(80, 210, 230)
local GREY = Color3.fromRGB(150, 155, 170)
local WHITE = Ui.WHITE
local RIGHT = 250 -- largeur de la colonne des zones
local GAP = 7

local handle = Panel.create("CarIndex", "INDEX", "Index", CYAN, Vector2.new(940, 580), 5, "📘")
local body = handle.body

-- Voitures de chaque zone, de la plus commune à la plus rare
local byZone: { { CarConfig.Car } } = {}
local total = 0
for i in ZoneConfig.list do
	byZone[i] = {}
end
for _, car in CarConfig.list do
	if car.zone > 0 then
		table.insert(byZone[car.zone], car)
		total += 1
	end
end
for _, cars in byZone do
	table.sort(cars, function(a, b)
		local ra, rb = RarityConfig.byId[a.rarity].index, RarityConfig.byId[b.rarity].index
		if ra ~= rb then
			return ra < rb
		end
		return a.name < b.name
	end)
end

local selected: number? = nil -- zone choisie (gardée d'une ouverture à l'autre)
local refresh: () -> ()

------------------------------------------------------------------ gauche : la zone choisie
local left = Ui.new("Frame", { Name = "Zone", Size = UDim2.new(1, -RIGHT - 14, 1, 0), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
local title = Ui.label({ Name = "Title", Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0.68, 0, 0, 26), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = left })
local progress = Ui.label({ Name = "Progress", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4), Size = UDim2.new(0.3, 0, 0, 20), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43, Parent = left })
local bar = Ui.new("Frame", { Position = UDim2.fromOffset(2, 31), Size = UDim2.new(1, -12, 0, 10), BackgroundColor3 = Color3.fromRGB(45, 48, 62), ZIndex = 42, Parent = left }, { Ui.corner(5) })
local fill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), ZIndex = 43, Parent = bar }, { Ui.corner(5) })
local scroll = Ui.new("ScrollingFrame", { Name = "Cars", Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 42, Parent = left }) :: ScrollingFrame
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(119, 140), CellPadding = UDim2.fromOffset(7, 7), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
Ui.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), Parent = scroll })

type Card = { car: CarConfig.Car, frame: Frame, view: ViewportFrame, name: TextLabel, count: TextLabel, income: TextLabel, chance: TextLabel, known: boolean?, model: Model? }
local cards: { [number]: { Card } } = {} -- par zone, créées quand la zone est montrée pour la première fois

local function cardsOf(zone: number): { Card }
	if cards[zone] then
		return cards[zone]
	end
	local list: { Card } = {}
	for i, car in byZone[zone] do
		local rarity = RarityConfig.byId[car.rarity]
		local frame = Ui.panel({ Name = car.id, LayoutOrder = i, BackgroundColor3 = Ui.PANEL, ZIndex = 43, Parent = scroll })
		;(frame:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = rarity.color
		-- fond à la couleur de la rareté : la silhouette s'en détache
		Ui.new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = rarity.color, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 43, Parent = frame }, { Ui.corner(9), Ui.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.6, 0.1) }) })
		local function line(y: number, h: number, text: string, color: Color3): TextLabel
			return Ui.label({ Position = UDim2.fromOffset(5, y), Size = UDim2.new(1, -10, 0, h), Text = text, Font = Ui.BODY, TextColor3 = color, ZIndex = 44, Parent = frame })
		end
		local name = line(70, 18, "???", WHITE)
		name.Font = Ui.FONT
		line(88, 14, rarity.name, rarity.color)
		table.insert(list, {
			car = car,
			frame = frame,
			view = Ui.new("ViewportFrame", { Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 65), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 165), LightColor = Color3.fromRGB(255, 245, 230), LightDirection = Vector3.new(-1, -1.2, -0.8), ZIndex = 44, Parent = frame }),
			name = name,
			income = line(118, 15, "", GREY),
			chance = line(103, 14, "", GREY),
			count = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(44, 18), Text = "", Font = Ui.BODY, TextColor3 = CYAN, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 45, Parent = frame }),
		})
	end
	cards[zone] = list
	return list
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
	local dist = (math.max(size.X, size.Z) * 0.5) / math.tan(math.rad(15)) * 0.74 -- 0,74 : l'image est plus large que haute
	camera.CFrame = CFrame.lookAt(Vector3.new(0, dist * 0.35, dist), Vector3.zero)
	card.view.ImageColor3 = if known then WHITE else Color3.fromRGB(8, 9, 14)
end

------------------------------------------------------------------ droite : les zones
type ZoneRow = { button: TextButton, count: TextLabel, fill: Frame, stroke: UIStroke }
local column = Ui.new("Frame", { Name = "Zones", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, RIGHT, 1, 0), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
local rows: { ZoneRow } = {}
local count = #ZoneConfig.list
for i, zone in ZoneConfig.list do
	local button: TextButton = Ui.new("TextButton", { Name = "Zone" .. i, Text = "", AutoButtonColor = true, Position = UDim2.new(0, 0, (i - 1) / count, 0), Size = UDim2.new(1, 0, 1 / count, -GAP), ZIndex = 43, Parent = column }, { Ui.corner(10) })
	local stroke = Ui.stroke(zone.color, 2)
	stroke.Parent = button
	Ui.label({ Position = UDim2.fromOffset(6, 7), Size = UDim2.new(0, 36, 1, -14), Text = tostring(i), BackgroundTransparency = 0, BackgroundColor3 = zone.color:Lerp(Color3.new(), 0.25), ZIndex = 44, Parent = button })
	Ui.corner(8).Parent = button:FindFirstChildOfClass("TextLabel")
	Ui.label({ Position = UDim2.fromOffset(50, 5), Size = UDim2.new(1, -58, 0, 23), Text = zone.name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44, Parent = button })
	local found = Ui.label({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -5), Size = UDim2.fromOffset(60, 17), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 44, Parent = button })
	local track = Ui.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 50, 1, -9), Size = UDim2.new(1, -126, 0, 8), BackgroundColor3 = Color3.fromRGB(20, 22, 30), ZIndex = 44, Parent = button }, { Ui.corner(4) })
	local zoneFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = zone.color, ZIndex = 45, Parent = track }, { Ui.corner(4) })
	button.Activated:Connect(function()
		Sfx.play("click")
		selected = i
		scroll.CanvasPosition = Vector2.zero
		refresh()
	end)
	rows[i] = { button = button, count = found, fill = zoneFill, stroke = stroke }
end

------------------------------------------------------------------ rendu
refresh = function()
	local index: { [string]: number } = (State.data and State.data.index) or {}
	local foundIn: { number } = {}
	local found, farthest = 0, 1
	for i, cars in byZone do
		foundIn[i] = 0
		for _, car in cars do
			if (index[car.id] or 0) > 0 then
				foundIn[i] += 1
				farthest = i
			end
		end
		found += foundIn[i]
	end
	local luck: number = (State.data and State.data.luck) or 1
	handle.subtitle.Text = string.format("%d / %d voitures  ·  chance ×%s", found, total, Ui.formatRate(math.floor(luck * 10 + 0.5) / 10))

	-- première ouverture : la zone la plus lointaine où le joueur a trouvé une voiture
	local current = selected or farthest
	selected = current
	for i, row in rows do
		local on = i == current
		local zone = ZoneConfig.list[i]
		local complete = foundIn[i] == #byZone[i]
		row.count.Text = (if complete then "✓ " else "") .. foundIn[i] .. "/" .. #byZone[i]
		row.count.TextColor3 = if complete then Color3.fromRGB(130, 255, 150) else WHITE
		row.fill.Size = UDim2.fromScale(foundIn[i] / #byZone[i], 1)
		row.button.BackgroundColor3 = if on then zone.color:Lerp(Color3.new(), 0.35) else Ui.PANEL
		row.stroke.Color = if on then WHITE else zone.color:Lerp(Color3.new(), 0.35)
		row.stroke.Thickness = if on then 3.5 else 2
	end

	local zone = ZoneConfig.list[current]
	local size = #byZone[current]
	title.Text = string.format("ZONE %d · %s", current, Format.upper(zone.name))
	title.TextColor3 = zone.color
	progress.Text = string.format("%d / %d trouvées", foundIn[current], size)
	fill.Size = UDim2.fromScale(foundIn[current] / size, 1)
	fill.BackgroundColor3 = zone.color
	for i, list in cards do
		if i ~= current then
			for _, card in list do
				card.frame.Visible = false
			end
		end
	end
	local chances: { [string]: number } = {}
	for _, e in Odds.carChances(current, luck) do
		chances[e.car.id] = e.p
	end
	for _, card in cardsOf(current) do
		card.chance.Text = Odds.oneIn(chances[card.car.id] or 0)
		local n = index[card.car.id] or 0
		local known = n > 0
		card.frame.Visible = true
		card.name.Text = if known then card.car.name else "???"
		card.count.Text = if known then "×" .. n else ""
		card.income.Text = if known then "+" .. Ui.formatRate(card.car.income) .. " $/s" else "revenu ?"
		card.income.TextColor3 = if known then Color3.fromRGB(255, 220, 120) else GREY
		setModel(card, known)
	end
end

handle.onOpen = refresh
State.observe(function()
	if handle.isOpen() then
		refresh()
	end
end)

IndexController.handle = handle
return IndexController
