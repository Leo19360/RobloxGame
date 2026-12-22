--!strict
-- Menu « Voitures » : toutes les voitures possédées. Le joueur choisit celles posées sur sa base (elles
-- roulent et rapportent ; places selon le niveau de la base, à améliorer ici) ou rangées au garage, verrouille ses favorites, vend, pose ses meilleures d'un clic,
-- vide le garage, et règle le placement automatique des nouvelles voitures.
-- Lit State.data (cars avec b = sur la base, l = verrouillée ; autoPlace ; baseSlots, baseLevel) ;
-- les choix partent au serveur par Remotes.Garage, qui vérifie tout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local BaseConfig = require(Shared.Config.BaseConfig)
local CarFactory = require(Shared.CarFactory)
local CarSpeed = require(Shared.CarSpeed)
local Remotes = require(Shared.Remotes)

local CarShowcase = require(script.Parent.CarShowcase)
local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Panel = require(script.Parent.Panel)
local Sfx = require(script.Parent.Sfx)

local GarageController = {}

local TEAL = Color3.fromRGB(40, 185, 175)
local GREEN = Ui.GREEN
local GREY = Color3.fromRGB(150, 155, 170)
local DARKGREY = Color3.fromRGB(70, 75, 92)
local ORANGE = Color3.fromRGB(255, 150, 40)
local RED = Ui.RED
local GOLD = Color3.fromRGB(255, 205, 60)
local W, H = 940, 560

local handle = Panel.create("Garage", "MES VOITURES", "Voitures", TEAL, Vector2.new(W, H), 4, "🚗")
local body = handle.body
local panel = handle.panel

-- le panneau rétrécit pour tenir dans l'écran
local fit = Ui.new("UIScale", { Parent = panel }) :: UIScale
local function refit()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local gui = panel.Parent
	local global = gui and gui:FindFirstChildOfClass("UIScale")
	local s = if global then global.Scale else 1
	fit.Scale = math.min(1, (vp.X / s - 20) / W, (vp.Y / s - 20) / H)
end
refit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
end

local function send(action: string, arg: any?)
	Sfx.play("click")
	Remotes.Garage:FireServer(action, arg)
end

-- bouton qui demande un 2e clic avant d'agir
local function confirmButton(props: { [string]: any }, getText: () -> string, onConfirm: () -> ()): TextButton
	local armed = false
	local b: TextButton
	b = Ui.button(props, function()
		if not armed then
			armed = true
			b.Text = "SÛR ? RECLIQUE"
			task.delay(2.5, function()
				if armed then
					armed = false
					b.Text = getText()
				end
			end)
			return
		end
		armed = false
		b.Text = getText()
		onConfirm()
	end)
	return b
end

------------------------------------------------------------------ barre du haut : filtres et tri
local top = Ui.new("Frame", { Size = UDim2.new(0, 610, 0, 34), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = top })

local filter = "all" -- all | base | garage
local rarityFilter = 0 -- 0 = toutes, sinon index de rareté
local SORTS = { { id = "value", name = "VALEUR" }, { id = "rarity", name = "RARETÉ" }, { id = "recent", name = "RÉCENTES" }, { id = "name", name = "NOM" } }
local sortIndex = 1
local selected: number? = nil

local render: () -> ()
local filterButtons: { [string]: TextButton } = {}
for i, f in { { "all", "TOUTES" }, { "base", "SUR LA BASE" }, { "garage", "AU GARAGE" } } do
	filterButtons[f[1]] = Ui.button({ Name = "Filter_" .. f[1], LayoutOrder = i, Size = UDim2.fromOffset(if i == 1 then 110 else 138, 34), Text = f[2], BackgroundColor3 = DARKGREY, ZIndex = 43, Parent = top }, function()
		Sfx.play("click")
		filter = f[1]
		render()
	end)
end
local rarityButton = Ui.button({ LayoutOrder = 4, Size = UDim2.fromOffset(110, 34), Text = "RARETÉ : TOUTES", BackgroundColor3 = DARKGREY, ZIndex = 43, Parent = top }, function()
	Sfx.play("click")
	rarityFilter = (rarityFilter + 1) % (#RarityConfig.list + 1)
	render()
end)
local sortButton = Ui.button({ LayoutOrder = 5, Size = UDim2.fromOffset(90, 34), Text = "TRI : VALEUR", BackgroundColor3 = DARKGREY, ZIndex = 43, Parent = top }, function()
	Sfx.play("click")
	sortIndex = sortIndex % #SORTS + 1
	render()
end)

------------------------------------------------------------------ liste des voitures
local scroll = Ui.new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(0, 42), Size = UDim2.new(0, 616, 1, -42 - 50), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 42, Parent = body }) :: ScrollingFrame
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(196, 96), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
Ui.new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), Parent = scroll })
local empty = Ui.label({ Position = UDim2.fromOffset(0, 120), Size = UDim2.new(0, 610, 0, 30), Text = "", Font = Ui.BODY, TextColor3 = GREY, Visible = false, ZIndex = 43, Parent = body })

------------------------------------------------------------------ fiche de la voiture choisie (droite)
local detail = Ui.panel({ Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 276, 1, -50), BackgroundColor3 = Ui.PANEL, ZIndex = 42, Parent = body })
local view = Ui.new("ViewportFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 140), BackgroundColor3 = Color3.fromRGB(22, 24, 32), BackgroundTransparency = 0.3, Ambient = Color3.fromRGB(150, 150, 165), LightColor = Color3.fromRGB(255, 245, 230), LightDirection = Vector3.new(-1, -1.2, -0.8), ZIndex = 43, Parent = detail }, { Ui.corner(10) }) :: ViewportFrame
local dName = Ui.label({ Position = UDim2.fromOffset(10, 154), Size = UDim2.new(1, -20, 0, 28), Text = "Choisis une voiture", ZIndex = 43, Parent = detail })
local dRarity = Ui.label({ Position = UDim2.fromOffset(10, 184), Size = UDim2.new(1, -20, 0, 18), Text = "", Font = Ui.BODY, ZIndex = 43, Parent = detail })
local dInfo = Ui.label({ Position = UDim2.fromOffset(10, 206), Size = UDim2.new(1, -20, 0, 80), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(210, 214, 228), TextWrapped = true, TextScaled = false, TextSize = 16, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 43, Parent = detail })
local placeButton = Ui.button({ Name = "Place", Position = UDim2.new(0, 10, 1, -146), Size = UDim2.new(1, -20, 0, 40), Text = "", BackgroundColor3 = GREEN, ZIndex = 44, Parent = detail }, function()
	local data = State.data
	if not selected or not data then
		return
	end
	for _, owned in data.cars do
		if owned.uid == selected then
			send(if owned.b then "unplace" else "place", selected)
		end
	end
end)
local lockButton = Ui.button({ Name = "Lock", Position = UDim2.new(0, 10, 1, -100), Size = UDim2.new(1, -20, 0, 40), Text = "", BackgroundColor3 = GOLD, ZIndex = 44, Parent = detail }, function()
	if selected then
		send("lock", selected)
	end
end)
local sellText = "VENDRE"
local sellButton = confirmButton({ Name = "Sell", Position = UDim2.new(0, 10, 1, -54), Size = UDim2.new(1, -20, 0, 40), Text = "", BackgroundColor3 = ORANGE, ZIndex = 44, Parent = detail }, function()
	return sellText
end, function()
	if selected then
		send("sell", selected)
	end
end)

------------------------------------------------------------------ barre du bas : actions groupées
local bottom = Ui.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = bottom })
Ui.button({ Name = "Best", LayoutOrder = 1, Size = UDim2.fromOffset(196, 42), Text = "⭐ MEILLEURES SUR LA BASE", BackgroundColor3 = TEAL, ZIndex = 43, Parent = bottom }, function()
	send("best")
end)
local garageSellText = "VENDRE LE GARAGE"
local sellGarageButton = confirmButton({ Name = "SellGarage", LayoutOrder = 2, Size = UDim2.fromOffset(220, 42), Text = garageSellText, BackgroundColor3 = RED, ZIndex = 43, Parent = bottom }, function()
	return garageSellText
end, function()
	send("sellGarage")
end)
local autoButton = Ui.button({ Name = "Auto", LayoutOrder = 3, Size = UDim2.fromOffset(226, 42), Text = "", BackgroundColor3 = GREEN, ZIndex = 43, Parent = bottom }, function()
	local data = State.data
	send("auto", not (data and data.autoPlace))
end)
local baseButton = Ui.button({ Name = "BaseUpgrade", LayoutOrder = 4, Size = UDim2.fromOffset(240, 42), Text = "", BackgroundColor3 = GOLD, ZIndex = 43, Parent = bottom }, function()
	Sfx.play("click")
	Remotes.Base:FireServer("upgrade")
end)

------------------------------------------------------------------ rendu
local function ago(t: number): string
	local d = os.time() - t
	if d < 3600 then
		return string.format("il y a %d min", math.max(1, math.floor(d / 60)))
	elseif d < 86400 then
		return string.format("il y a %d h", math.floor(d / 3600))
	end
	return string.format("il y a %d j", math.floor(d / 86400))
end

local function money(n: number): string
	return Ui.formatMoney(n)
end

-- Vitrine animée de la voiture choisie (entrée, plaque tournante, reflet qui glisse : CarShowcase)
local showcase = CarShowcase.new(view)
local function showModel(carId: string?)
	showcase:show(carId)
end

RunService.RenderStepped:Connect(function(dt)
	if handle.isOpen() then
		showcase:step(dt)
	end
end)

local lastSig = ""
local function sortCars(list: { any })
	local mode = SORTS[sortIndex].id
	table.sort(list, function(a, b)
		local ca, cb = CarConfig.byId[a.carId], CarConfig.byId[b.carId]
		if mode == "rarity" then
			local ra, rb = RarityConfig.byId[ca.rarity].index, RarityConfig.byId[cb.rarity].index
			if ra ~= rb then
				return ra > rb
			end
		elseif mode == "recent" then
			if a.t ~= b.t then
				return a.t > b.t
			end
		elseif mode == "name" then
			if ca.name ~= cb.name then
				return ca.name < cb.name
			end
		end
		if ca.value ~= cb.value then
			return ca.value > cb.value
		end
		return a.uid < b.uid
	end)
end

local function renderDetail(owned: any?)
	if not owned then
		selected = nil
		showModel(nil)
		dName.Text = "Choisis une voiture"
		dRarity.Text = ""
		dInfo.Text = "Seules les voitures sur ta base rapportent de l'argent. Clique sur une voiture pour la poser, la ranger, la verrouiller ou la vendre."
		placeButton.Visible, lockButton.Visible, sellButton.Visible = false, false, false
		return
	end
	local car = CarConfig.byId[owned.carId]
	local rarity = RarityConfig.byId[car.rarity]
	local zone = ZoneConfig.list[car.zone]
	showModel(car.id)
	dName.Text = car.name
	dRarity.Text = rarity.name .. "  ·  " .. (if car.zone > 0 and zone then "zone " .. car.zone .. " " .. zone.name else "hors collection")
	dRarity.TextColor3 = rarity.color
	dInfo.Text = string.format("Revenu : +%s $/s\nVitesse : %d km/h\nVente : %s\nObtenue %s", Ui.formatRate(car.income), CarSpeed.kmh(car.id), money(car.value), ago(owned.t))
	placeButton.Visible, lockButton.Visible, sellButton.Visible = true, true, true
	placeButton.Text = if owned.b then "RANGER AU GARAGE" else "METTRE SUR LA BASE"
	placeButton.BackgroundColor3 = if owned.b then DARKGREY else GREEN
	lockButton.Text = if owned.l then "🔓 DÉVERROUILLER" else "🔒 VERROUILLER"
	sellText = if owned.l then "VERROUILLÉE" else "VENDRE " .. money(car.value)
	sellButton.Text = sellText
	sellButton.BackgroundColor3 = if owned.l then DARKGREY else ORANGE
	sellButton.Active = not owned.l
end

render = function()
	local data = State.data
	local cars = (data and data.cars) or {}
	local slots = (data and data.baseSlots) or BaseConfig.slots(1)
	local placed, garage, garageValue, garageCount = 0, 0, 0, 0
	for _, owned in cars do
		if owned.b then
			placed += 1
		else
			garage += 1
			if not owned.l then
				garageCount += 1
				garageValue += CarConfig.byId[owned.carId].value
			end
		end
	end
	handle.subtitle.Text = string.format("Base %d/%d  ·  Garage %d  ·  %d voitures", placed, slots, garage, #cars)
	filterButtons.all.Text = string.format("TOUTES (%d)", #cars)
	filterButtons.base.Text = string.format("SUR LA BASE %d/%d", placed, slots)
	filterButtons.garage.Text = string.format("AU GARAGE (%d)", garage)
	for id, b in filterButtons do
		b.BackgroundColor3 = if id == filter then TEAL else DARKGREY
	end
	local rf = RarityConfig.list[rarityFilter]
	rarityButton.Text = if rf then Format.upper(rf.name) else "RARETÉ : TOUTES"
	rarityButton.BackgroundColor3 = if rf then rf.color else DARKGREY
	sortButton.Text = "TRI : " .. SORTS[sortIndex].name
	local nextBase = BaseConfig.levels[((data and data.baseLevel) or 1) + 1]
	local canPay = nextBase ~= nil and data ~= nil and data.money >= nextBase.cost
	baseButton.Text = if nextBase then string.format("⬆ BASE NIVEAU %d\n%d PLACES · %s", nextBase.level, nextBase.slots, money(nextBase.cost)) else "BASE AU NIVEAU MAXIMUM"
	baseButton.BackgroundColor3 = if canPay then GOLD else DARKGREY
	baseButton.TextColor3 = if canPay then Color3.fromRGB(48, 34, 8) else Color3.new(1, 1, 1)
	garageSellText = if garageCount > 0 then string.format("VENDRE LE GARAGE\n%d · %s", garageCount, money(garageValue)) else "VENDRE LE GARAGE"
	sellGarageButton.Text = garageSellText
	autoButton.Text = if data and data.autoPlace then "NOUVELLES MEILLEURES → BASE : OUI" else "NOUVELLES MEILLEURES → BASE : NON"
	autoButton.BackgroundColor3 = if data and data.autoPlace then GREEN else DARKGREY

	local shown = {}
	local selectedOwned = nil
	for _, owned in cars do
		local car = CarConfig.byId[owned.carId]
		if car then
			if owned.uid == selected then
				selectedOwned = owned
			end
			local okFilter = filter == "all" or (filter == "base") == (owned.b == true)
			local okRarity = rarityFilter == 0 or RarityConfig.byId[car.rarity].index == rarityFilter
			if okFilter and okRarity then
				table.insert(shown, owned)
			end
		end
	end
	sortCars(shown)
	renderDetail(selectedOwned)

	-- la liste n'est refaite que si ce qu'elle montre a changé (garde la position de défilement)
	local parts = { filter, tostring(rarityFilter), tostring(sortIndex), tostring(selected) }
	for _, owned in shown do
		table.insert(parts, owned.uid .. (if owned.b then "b" else "") .. (if owned.l then "l" else ""))
	end
	local sig = table.concat(parts, ",")
	if sig == lastSig then
		return
	end
	lastSig = sig
	for _, c in scroll:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	empty.Visible = #shown == 0
	empty.Text = if #cars == 0 then "Tu n'as pas encore de voiture : lance ton crochet !" else "Aucune voiture ici"
	for i, owned in shown do
		local car = CarConfig.byId[owned.carId]
		local rarity = RarityConfig.byId[car.rarity]
		local isSel = owned.uid == selected
		local card = Ui.new("TextButton", { Name = "Car_" .. owned.uid, LayoutOrder = i, Text = "", AutoButtonColor = true, BackgroundColor3 = if isSel then Color3.fromRGB(52, 58, 78) else Ui.PANEL, ZIndex = 43, Parent = scroll }, {
			Ui.corner(10),
			Ui.new("UIStroke", { Color = if isSel then Color3.new(1, 1, 1) else rarity.color, Thickness = if isSel then 3 else 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		}) :: TextButton
		Ui.new("Frame", { Position = UDim2.fromOffset(6, 8), Size = UDim2.new(0, 6, 1, -16), BackgroundColor3 = car.paint, BorderSizePixel = 0, ZIndex = 44, Parent = card }, { Ui.corner(3) })
		Ui.label({ Position = UDim2.fromOffset(18, 6), Size = UDim2.new(1, -50, 0, 22), Text = car.name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44, Parent = card })
		Ui.label({ Position = UDim2.fromOffset(18, 29), Size = UDim2.new(1, -24, 0, 15), Text = rarity.name .. "  ·  " .. (if car.zone > 0 then "zone " .. car.zone else "hors collection"), Font = Ui.BODY, TextColor3 = rarity.color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44, Parent = card })
		Ui.label({ Position = UDim2.fromOffset(18, 46), Size = UDim2.new(1, -24, 0, 15), Text = string.format("+%s $/s  ·  %s", Ui.formatRate(car.income), money(car.value)), Font = Ui.BODY, TextColor3 = Color3.fromRGB(255, 220, 120), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44, Parent = card })
		if owned.l then
			Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 5), Size = UDim2.fromOffset(22, 22), Text = "🔒", ZIndex = 45, Parent = card })
		end
		-- bouton rapide base / garage
		Ui.button({ Name = "Toggle", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -6), Size = UDim2.fromOffset(110, 26), Text = if owned.b then "SUR LA BASE ✓" else "AU GARAGE", BackgroundColor3 = if owned.b then GREEN else DARKGREY, ZIndex = 45, Parent = card }, function()
			send(if owned.b then "unplace" else "place", owned.uid)
		end)
		card.Activated:Connect(function()
			Sfx.play("click")
			selected = owned.uid
			render()
		end)
	end
end

handle.onOpen = function()
	refit()
	lastSig = ""
	render()
end
State.observe(function()
	if handle.isOpen() then
		render()
	end
end)

GarageController.handle = handle
return GarageController
