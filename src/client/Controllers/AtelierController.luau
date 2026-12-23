--!strict
-- Atelier de la colline : on parle à Nadia Pinceau (invite « AtelierPrompt »), la caméra se place devant le plateau
-- tournant (attribut Turntable du modèle marqué « Atelier », ShopStation) et la voiture choisie y est posée, sur ce
-- client seulement. Quatre rayons : peinture, roues, aileron, moteur (catalogue et prix : Config/TuningConfig).
-- Toucher une pièce la montre tout de suite ; le bouton l'achète (Remotes.Tuning, le serveur vérifie tout).

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local TuningConfig = require(Shared.Config.TuningConfig)
local HudIcons = require(Shared.Config.HudIcons)
local CarFactory = require(Shared.CarFactory)
local CarStats = require(Shared.CarStats)
local CarTuning = require(Shared.CarTuning)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local Panel = require(script.Parent.Panel)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)

local player = Players.LocalPlayer
local C = Color3.fromRGB
local TEAL, GREY, DARK, LINE = C(20, 178, 200), C(110, 114, 134), C(30, 32, 44), C(12, 12, 18)

local AtelierController = {}

type Tab = {
	id: string,
	name: string,
	icon: string,
	color: Color3,
	-- cadrage : angle de la voiture (degrés), distance et hauteur de la caméra, hauteur visée
	yaw: number,
	dist: number,
	height: number,
	aim: number,
}
local TABS: { Tab } = {
	{ id = "paint", name = "PEINTURE", icon = HudIcons.tune.paint, color = C(255, 90, 160), yaw = 38, dist = 25, height = 7.5, aim = 2.2 },
	{ id = "wheels", name = "ROUES", icon = HudIcons.tune.wheels, color = C(90, 160, 255), yaw = 68, dist = 20, height = 4, aim = 1.9 },
	{ id = "spoiler", name = "AILERON", icon = HudIcons.tune.spoiler, color = C(160, 110, 255), yaw = 214, dist = 24, height = 10, aim = 2.8 },
	{ id = "engine", name = "MOTEUR", icon = HudIcons.tune.engine, color = C(255, 140, 40), yaw = 22, dist = 23, height = 5.5, aim = 2 },
}
local FOV = 40

------------------------------------------------------------------ fenêtre (à droite, la voiture reste visible à gauche)
local W, H = 600, 440
local handle = Panel.create("Atelier", "ATELIER", "Atelier", TEAL, Vector2.new(W, H), nil, HudIcons.tune.paint, 1.2)
local panel, body = handle.panel, handle.body
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -14, 0.5, 0)
AtelierController.panel = panel

local function arrow(name: string, image: string, x: UDim, anchor: number): TextButton
	local b: TextButton = Ui.new("TextButton", { Name = name, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(anchor, 0), Position = UDim2.new(x.Scale, x.Offset, 0, 0), Size = UDim2.fromOffset(58, 58), ZIndex = 42, Parent = body })
	Ui.brick(b, TEAL, 5, 8)
	Ui.icon(image, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(38, 38), ZIndex = 45, Parent = b })
	return b
end
local previous = arrow("Previous", HudIcons.left, UDim.new(0, 0), 0)
local following = arrow("Next", HudIcons.right, UDim.new(1, 0), 1)
local carCard: Frame = Ui.new("Frame", { Name = "Car", Position = UDim2.fromOffset(66, 0), Size = UDim2.new(1, -132, 0, 58), BackgroundColor3 = DARK, BorderSizePixel = 0, ZIndex = 41, Parent = body }, { Ui.corner(10) })
local carStroke = Ui.stroke(Ui.ACCENT, 2.5)
carStroke.Parent = carCard
local carName = Ui.heavy({ Name = "CarName", Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 26), ZIndex = 42, Parent = carCard }, 2.5)
local carInfo = Ui.label({ Name = "CarInfo", Position = UDim2.fromOffset(10, 33), Size = UDim2.new(1, -20, 0, 19), Font = Ui.BODY, TextColor3 = C(214, 220, 236), ZIndex = 42, Parent = carCard })

local tabButtons: { [string]: { button: TextButton, face: ImageLabel, stroke: UIStroke } } = {}
for i, tab in TABS do
	local b: TextButton = Ui.new("TextButton", { Name = "Tab_" .. tab.id, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(0, 67 + (i - 1) * 74), Size = UDim2.fromOffset(112, 68), ZIndex = 42, Parent = body })
	local face = Ui.brick(b, tab.color, 5, 8)
	Ui.icon(tab.icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(42, 42), ZIndex = 45, Parent = b })
	Ui.heavy({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -10, 0, 18), Text = tab.name, ZIndex = 46, Parent = b }, 2)
	tabButtons[tab.id] = { button = b, face = face, stroke = b:FindFirstChild("OuterStroke") :: UIStroke }
end

local RIGHT = 121 -- colonne de droite : le rayon ouvert
local grid: ScrollingFrame = Ui.new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(RIGHT, 67), Size = UDim2.new(1, -RIGHT, 0, 222), BackgroundColor3 = C(24, 26, 36), BackgroundTransparency = 0.3, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 42, Parent = body }, {
	Ui.corner(10),
	Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(102, 102), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }),
})
local engine: Frame = Ui.new("Frame", { Name = "Engine", Position = UDim2.fromOffset(RIGHT, 67), Size = UDim2.new(1, -RIGHT, 0, 222), BackgroundColor3 = C(24, 26, 36), BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false, ZIndex = 42, Parent = body }, { Ui.corner(10) })
local engineName = Ui.heavy({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = engine }, 2.5)
local pips: { ImageLabel } = {}
for i = 1, TuningConfig.ENGINE_MAX do
	pips[i] = Ui.art("slash", GREY, { Position = UDim2.fromOffset(6 + (i - 1) * 62, 44), Size = UDim2.fromOffset(70, 40), ZIndex = 43, Parent = engine })
end
local engineRows: { { now: TextLabel, after: TextLabel } } = {}
for i, title in { "VITESSE", "REVENU" } do
	local y = 98 + (i - 1) * 40
	Ui.heavy({ Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(110, 22), Text = title, TextColor3 = C(180, 188, 212), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = engine }, 2)
	engineRows[i] = {
		now = Ui.heavy({ Position = UDim2.fromOffset(122, y - 2), Size = UDim2.fromOffset(136, 26), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43, Parent = engine }, 2),
		after = Ui.heavy({ Position = UDim2.fromOffset(268, y - 2), Size = UDim2.fromOffset(170, 26), TextColor3 = C(120, 255, 150), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = engine }, 2),
	}
end
local engineNext = Ui.label({ Position = UDim2.fromOffset(12, 184), Size = UDim2.new(1, -24, 0, 22), Font = Ui.BODY, TextColor3 = C(255, 214, 120), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = engine })

local pickName = Ui.heavy({ Name = "PickName", Position = UDim2.fromOffset(RIGHT + 4, 299), Size = UDim2.fromOffset(180, 26), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = body }, 2.5)
local pickRange = Ui.label({ Name = "PickRange", Position = UDim2.fromOffset(RIGHT + 4, 328), Size = UDim2.fromOffset(180, 20), Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = body })
local buy = Ui.button({ Name = "Buy", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 297), Size = UDim2.fromOffset(254, 60), BackgroundColor3 = Ui.GREEN, ZIndex = 42, Parent = body }, function() end)
Ui.skinPlate(buy)

------------------------------------------------------------------ état
local tab: Tab = TABS[1]
local uid: number? = nil -- voiture sur le plateau
local pick: string? = nil -- pièce regardée ("" = d'origine), nil = celle de la voiture
local place: CFrame? = nil -- dessus du plateau tournant
local preview: { model: Model, key: string }? = nil
local mine = false -- c'est nous qui tenons la caméra

local function cars(): { any }
	return State.data and State.data.cars or {}
end

-- Voitures dans l'ordre du menu Voitures : les meilleures d'abord
local function sorted(): { any }
	local all = cars()
	local list = table.clone(all)
	table.sort(list, function(a, b)
		local ra, rb = CarStats.rank(a, all), CarStats.rank(b, all)
		if ra ~= rb then
			return ra > rb
		end
		return a.uid < b.uid
	end)
	return list
end

local function chosen(): any?
	for _, owned in cars() do
		if owned.uid == uid then
			return owned
		end
	end
	return nil
end

local function money(): number
	return (player:GetAttribute("Money") :: number?) or 0
end

local function currentOf(owned: any, kind: string): string
	local field = TuningConfig.FIELD[kind]
	return field and owned[field] or ""
end

------------------------------------------------------------------ voiture sur le plateau
local spin, dragYaw, hop, hopV = 0, 0, 0, 0
local fx: { part: Part, jets: { ParticleEmitter }, sparks: ParticleEmitter }? = nil

local function dropPreview()
	if preview then
		preview.model:Destroy()
		preview = nil
	end
end

local function pose()
	local p, at = preview, place
	if p and at then
		p.model:PivotTo(at * CFrame.new(0, hop, 0) * CFrame.Angles(0, math.rad(spin + dragYaw), 0))
	end
end

-- Montre la voiture avec la pièce regardée
local function showCar()
	local owned = chosen()
	if not owned or not place then
		dropPreview()
		return
	end
	local look: CarStats.Look = { c = owned.c, w = owned.w, s = owned.s, e = owned.e }
	local field = TuningConfig.FIELD[tab.id]
	if field and pick then
		(look :: any)[field] = if pick ~= "" then pick else nil
	end
	local key = CarStats.lookKey(owned.carId, look)
	if preview and preview.key == key then
		return
	end
	local model = CarFactory.build(owned.carId, false, false, look)
	model.Name = "AtelierCar"
	model:SetAttribute("Grounded", true)
	model:SetAttribute("Showroom", true)
	local length = (model:GetAttribute("Length") :: number?) or 13
	model:ScaleTo(math.min(1, 16 / length)) -- le plateau fait 18 studs
	dropPreview()
	preview = { model = model, key = key }
	pose()
	model.Parent = Workspace
end

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local function makeFx(at: CFrame)
	local part = Instance.new("Part")
	part.Name = "AtelierFx"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = at
	local jets = {}
	for _, side in { -1, 1 } do
		for _, z in { -4, 3 } do
			local a: Attachment = Ui.new("Attachment", { CFrame = CFrame.lookAt(Vector3.new(side * 8, 5, z), Vector3.new(0, 1.5, z)), Parent = part })
			table.insert(jets, Ui.new("ParticleEmitter", {
				Texture = SMOKE, Rate = 0, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(16, 22), Lifetime = NumberRange.new(0.3, 0.5),
				SpreadAngle = Vector2.new(16, 16), Drag = 3, RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360),
				Size = NumberSequence.new(0.6, 3.4), Transparency = NumberSequence.new(0.35, 1), Parent = a,
			}))
		end
	end
	local center: Attachment = Ui.new("Attachment", { Position = Vector3.new(0, 2.5, 0), Parent = part })
	local sparks: ParticleEmitter = Ui.new("ParticleEmitter", {
		Texture = SPARK, Rate = 0, LightEmission = 1, Speed = NumberRange.new(14, 26), Lifetime = NumberRange.new(0.5, 0.9), SpreadAngle = Vector2.new(180, 180),
		Drag = 3, Acceleration = Vector3.new(0, -10, 0), Size = NumberSequence.new(0.9, 0), Parent = center,
	})
	part.Parent = Workspace
	fx = { part = part, jets = jets, sparks = sparks }
end

-- Pièce posée : jets de peinture ou étincelles, la voiture saute sur ses suspensions
local function celebrate(kind: string, id: string)
	hopV = 16
	Sfx.play("buy")
	local f = fx
	if not f then
		return
	end
	local item = if TuningConfig.byId[kind] then TuningConfig.byId[kind][id] else nil
	if kind == "paint" then
		Sfx.play("boost_whoosh")
		local color = if item and item.cycle then nil else item and item.finish and item.finish.color or C(255, 255, 255)
		for i, jet in f.jets do
			local c = color or (item :: any).cycle[i]
			jet.Color = ColorSequence.new(c, CarTuning.shade(c, 1.35))
			jet:Emit(26)
			task.delay(0.12, function()
				jet:Emit(18)
			end)
		end
	else
		Sfx.play("hook")
		f.sparks.Color = ColorSequence.new(if kind == "engine" then C(255, 150, 50) else C(120, 220, 255))
		f.sparks:Emit(46)
	end
end

------------------------------------------------------------------ rayon ouvert : une tuile par pièce
local render: () -> ()
local tiles: { [string]: { frame: TextButton, stroke: UIStroke, check: GuiObject, lock: GuiObject? } } = {}
local builtFor = ""

-- Petite scène d'une pièce du kit
local function thumb(parent: GuiObject, item: TuningConfig.Item, paint: Color3)
	local view: ViewportFrame = Ui.new("ViewportFrame", { Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 1, -28), BackgroundTransparency = 1, Ambient = C(170, 170, 185), LightColor = C(255, 248, 235), LightDirection = Vector3.new(0.7, -1, -0.5), ZIndex = 44, Parent = parent })
	local model = Instance.new("Model")
	local prefix = if item.kind == "wheels" then "W_" else "S_"
	for name, finish in item.parts :: any do
		local p = CarTuning.piece(model, prefix .. item.id .. "_" .. name, CFrame.identity, Vector3.one)
		if p then
			p.Color = if finish == true then paint else finish.color
			p.Material = if finish == true then Enum.Material.SmoothPlastic else (finish.material or Enum.Material.SmoothPlastic)
		end
	end
	model.Parent = view
	local camera: Camera = Ui.new("Camera", { FieldOfView = 30, Parent = view })
	camera.CFrame = if item.kind == "wheels" then CFrame.lookAt(Vector3.new(-4, 0.9, -1.9), Vector3.new(-0.1, 0, 0)) else CFrame.lookAt(Vector3.new(-5.2, 5.2, 11.5), Vector3.new(0, 0.75, 0))
	view.CurrentCamera = camera
end

local function swatch(parent: GuiObject, item: TuningConfig.Item)
	local finish = item.finish :: TuningConfig.Finish
	local s: ImageLabel = Ui.new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = if item.image or item.cycle then C(255, 255, 255) else finish.color, Image = item.image or "", ImageColor3 = finish.color, BorderSizePixel = 0, ZIndex = 44, Parent = parent }, { Ui.corner(31), Ui.stroke(LINE, 3) })
	if item.cycle then
		local keys = {}
		for i, c in item.cycle do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#item.cycle - 1), c))
		end
		Ui.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(keys), Parent = s })
	elseif not item.image then -- vernis : reflet clair en haut ; métal : bandes de reflets
		local metal = finish.material == Enum.Material.Metal
		local lit = C(255, 255, 255)
		s.BackgroundColor3 = lit
		Ui.new("UIGradient", {
			Rotation = 65,
			Color = if metal
				then ColorSequence.new({ ColorSequenceKeypoint.new(0, finish.color:Lerp(lit, 0.75)), ColorSequenceKeypoint.new(0.35, finish.color), ColorSequenceKeypoint.new(0.55, finish.color:Lerp(lit, 0.6)), ColorSequenceKeypoint.new(1, finish.color:Lerp(C(0, 0, 0), 0.45)) })
				else ColorSequence.new(finish.color:Lerp(lit, if finish.material == Enum.Material.Plastic then 0.08 else 0.35), finish.color:Lerp(C(0, 0, 0), 0.12)),
			Parent = s,
		})
	end
end

local function buildTiles(owned: any)
	local info = CarConfig.byId[owned.carId]
	local paint = TuningConfig.byId.paint[owned.c or ""]
	local color = if paint and paint.finish then paint.finish.color else info.paint
	local key = tab.id .. "|" .. (if tab.id == "spoiler" then owned.uid .. "|" .. tostring(owned.c) else "")
	if key == builtFor then
		return
	end
	builtFor = key
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	table.clear(tiles)
	grid.CanvasPosition = Vector2.zero
	local function add(id: string, name: string, order: number, border: Color3): TextButton
		local frame: TextButton = Ui.new("TextButton", { Name = "Item_" .. (if id == "" then "origine" else id), Text = "", AutoButtonColor = true, LayoutOrder = order, BackgroundColor3 = C(48, 52, 70), ZIndex = 43, Parent = grid }, { Ui.corner(9) })
		local stroke = Ui.stroke(border, 2)
		stroke.Parent = frame
		Ui.heavy({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -8, 0, 20), Text = name, ZIndex = 45, Parent = frame }, 2)
		local check = Ui.icon(HudIcons.check, { Name = "Check", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -2), Size = UDim2.fromOffset(30, 30), Visible = false, ZIndex = 46, Parent = frame })
		tiles[id] = { frame = frame, stroke = stroke, check = check }
		frame.Activated:Connect(function()
			Sfx.play("click")
			pick = id
			render()
		end)
		return frame
	end
	local first = add("", "D'origine", 0, C(120, 126, 150))
	Ui.icon(HudIcons.back, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(52, 52), ZIndex = 44, Parent = first })
	for i, item in TuningConfig.list[tab.id] do
		local frame = add(item.id, item.name, i, TuningConfig.RANGES[item.range].color)
		if tab.id == "paint" then
			swatch(frame, item)
		else
			thumb(frame, item, color)
		end
		if item.range == "pass" then
			tiles[item.id].lock = Ui.icon(HudIcons.lock, { Name = "Lock", Position = UDim2.fromOffset(-2, -2), Size = UDim2.fromOffset(32, 32), ZIndex = 46, Parent = frame })
		end
	end
end

local function percent(n: number): string
	return (string.format("%.1f", n * 100):gsub("%.0$", ""):gsub("%.", ",")) .. " %"
end

-- Bouton du bas : texte, couleur, et ce qu'un appui fait (nil : rien à acheter)
local action: (() -> ())? = nil
local function button(text: string, color: Color3, fn: (() -> ())?)
	buy.Text = text
	buy.BackgroundColor3 = color
	action = fn
end

local function offer(cost: number, verb: string, fn: () -> ())
	local missing = cost - money()
	if missing > 0 then
		button("IL MANQUE " .. Ui.formatMoney(missing), GREY, nil)
	else
		button(verb .. " · " .. Ui.formatMoney(cost), Ui.GREEN, fn)
	end
end

render = function()
	local owned = chosen()
	if not owned then -- vendue ou rangée ailleurs : on passe à la meilleure
		local best = sorted()[1]
		if not best then
			return
		end
		uid, pick = best.uid, nil
		owned = best
	end
	assert(owned)
	local all = cars()
	local car = CarConfig.byId[owned.carId]
	local rarity = RarityConfig.byId[car.rarity]
	local mult = State.data and State.data.moneyMult or 1
	local income = CarStats.income(owned, all)
	handle.subtitle.Text = Ui.formatMoney(money())
	carName.Text = car.name
	carName.TextColor3 = rarity.color
	carStroke.Color = rarity.color
	carInfo.Text = string.format("%s  ·  +%s $/s  ·  %d km/h", rarity.name, Ui.formatRate(income * mult), CarStats.kmh(owned, all))
	for _, t in TABS do
		local b = tabButtons[t.id]
		local on = t == tab
		b.stroke.Color = if on then Ui.WHITE else Color3.new(0, 0, 0)
		b.face.ImageColor3 = if on then Ui.WHITE else C(120, 120, 130)
		b.face.BackgroundColor3 = if on then Ui.WHITE else C(150, 150, 160)
	end
	grid.Visible = tab.id ~= "engine"
	engine.Visible = tab.id == "engine"

	if tab.id == "engine" then
		local level = owned.e or 0
		local cost = TuningConfig.engineCost(level, income)
		engineName.Text = string.format("%s  (%d/%d)", TuningConfig.engineName(level), level, TuningConfig.ENGINE_MAX)
		for i, p in pips do
			p.ImageColor3 = if i <= level then C(255, 150, 40) else C(70, 74, 96)
		end
		local after = table.clone(owned)
		after.e = level + 1
		engineRows[1].now.Text = CarStats.kmh(owned, all) .. " km/h"
		engineRows[2].now.Text = "+" .. Ui.formatRate(income * mult) .. " $/s"
		engineRows[1].after.Text = if cost then "» " .. CarStats.kmh(after, all) .. " km/h" else ""
		engineRows[2].after.Text = if cost then "» +" .. Ui.formatRate(CarStats.income(after, all) * mult) .. " $/s" else ""
		engineNext.Text = if cost then "Prochaine pièce : " .. TuningConfig.engineName(level + 1) else "Flammes à l'échappement : moteur au maximum !"
		pickName.Text = "Moteur"
		pickRange.Text = if level > 0 then "+" .. percent(TuningConfig.engineBonus(level)) .. " d'argent" else "D'origine"
		pickRange.TextColor3 = C(255, 190, 90)
		if cost then
			offer(cost, "AMÉLIORER", function()
				Remotes.Tuning:FireServer("engine", owned.uid)
			end)
		else
			button("MOTEUR AU MAXIMUM", GREY, nil)
		end
		pick = nil
		showCar()
		return
	end

	buildTiles(owned)
	local current = currentOf(owned, tab.id)
	local shown = pick or current
	local looks = State.data and State.data.looks or {}
	for id, t in tiles do
		local item = TuningConfig.byId[tab.id][id]
		t.check.Visible = id == current
		t.stroke.Color = if id == shown then Ui.WHITE elseif item then TuningConfig.RANGES[item.range].color else C(120, 126, 150)
		t.stroke.Thickness = if id == shown then 4 else 2
		t.frame.BackgroundColor3 = if id == shown then C(82, 90, 122) else C(48, 52, 70)
		if t.lock then
			t.lock.Visible = not looks[id]
		end
	end
	local item = TuningConfig.byId[tab.id][shown]
	local range = item and TuningConfig.RANGES[item.range]
	pickName.Text = if item then item.name else "D'origine"
	pickRange.Text = if range then range.name else "GRATUIT"
	pickRange.TextColor3 = if range then range.color else C(150, 255, 170)
	local function send()
		Remotes.Tuning:FireServer(tab.id, owned.uid, shown)
	end
	if shown == current then
		button("SUR LA VOITURE", GREY, nil)
	elseif not item then
		button("REMETTRE D'ORIGINE", Ui.GREEN, send)
	elseif item.range == "pass" then
		if looks[item.id] then
			button("POSER · GRATUIT", Ui.GREEN, send)
		else
			button("PASS DE COMBAT", C(214, 150, 30), AtelierController.openPass)
		end
	else
		offer(TuningConfig.price(item, income), "POSER", send)
	end
	showCar()
end

-- Remplacé par BattlePassController quand le pass de combat est chargé
AtelierController.openPass = nil :: (() -> ())?

buy.Activated:Connect(function()
	if action then
		Sfx.play("click")
		action()
	else
		Sfx.play("fail")
	end
end)
for _, t in TABS do
	tabButtons[t.id].button.Activated:Connect(function()
		if tab ~= t then
			Sfx.play("click")
			tab, pick, dragYaw = t, nil, 0
			render()
		end
	end)
end
local function step(by: number)
	local list = sorted()
	if #list == 0 then
		return
	end
	local at = 1
	for i, owned in list do
		if owned.uid == uid then
			at = i
		end
	end
	Sfx.play("click")
	uid, pick = list[(at - 1 + by) % #list + 1].uid, nil
	hop, hopV = 1.2, 0
	render()
end
previous.Activated:Connect(function()
	step(-1)
end)
following.Activated:Connect(function()
	step(1)
end)

Remotes.Tuning.OnClientEvent:Connect(function(kind: string, id: number, item: any)
	if panel.Visible and id == uid then
		pick = nil
		celebrate(kind, if type(item) == "string" then item else "")
	end
end)
State.observe(function()
	if panel.Visible then
		render()
	end
end)
player:GetAttributeChangedSignal("Money"):Connect(function()
	if panel.Visible then
		render()
	end
end)

------------------------------------------------------------------ entrer, sortir
local controls: any = nil
task.spawn(function()
	pcall(function()
		controls = require((player:WaitForChild("PlayerScripts") :: any):WaitForChild("PlayerModule", 10)):GetControls()
	end)
end)
local startCF, startT = CFrame.identity, 0

local function release()
	if not mine then
		return
	end
	mine = false
	ProximityPromptService.Enabled = true
	GuiService.TouchControlsEnabled = true
	if controls then
		controls:Enable()
	end
	dropPreview()
	if fx then
		fx.part:Destroy()
		fx = nil
	end
	place = nil
end

local function leave()
	if not mine then
		return
	end
	release()
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	UI.setCinematic(false)
end

local function enter(body_: BasePart)
	local list = sorted()
	if #list == 0 then
		UI.notify("Nadia : reviens avec une voiture ! Lance ton crochet pour en attraper une.", C(255, 200, 80))
		Sfx.play("fail")
		return
	end
	local shop: Instance? = nil
	for _, m in CollectionService:GetTagged("Atelier") do
		if body_:IsDescendantOf(m) then
			shop = m
		end
	end
	local at = shop and shop:GetAttribute("Turntable")
	if typeof(at) ~= "CFrame" then
		return
	end
	if not chosen() then
		uid = list[1].uid
	end
	UI.setCinematic(true)
	mine = true
	place, pick, dragYaw = at, nil, 0
	spin = tab.yaw
	hop, hopV = 1.6, 0
	ProximityPromptService.Enabled = false
	GuiService.TouchControlsEnabled = false
	if controls then
		controls:Disable()
	end
	-- le joueur se range à côté de Nadia, hors du champ
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		local spot = (at * CFrame.new(8.6, 0, -11.5)).Position
		character:PivotTo(CFrame.lookAt(Vector3.new(spot.X, root.Position.Y, spot.Z), Vector3.new(at.Position.X, root.Position.Y, at.Position.Z)))
	end
	makeFx(at)
	local camera = Workspace.CurrentCamera
	startCF, startT = camera.CFrame, os.clock()
	camera.CameraType = Enum.CameraType.Scriptable
	handle.setOpen(true)
	render()
end

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not panel.Visible then
		leave()
	end
end)
local setCinematic = UI.setCinematic
UI.setCinematic = function(on: boolean)
	setCinematic(on)
	if on and mine then -- une autre scène prend la caméra (podium du Grand Prix)
		release()
		handle.setOpen(false)
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == "AtelierPrompt" and prompt.Parent and prompt.Parent:IsA("BasePart") and not mine then
		Sfx.play("click")
		enter(prompt.Parent)
	end
end)

------------------------------------------------------------------ caméra : la voiture au milieu de la place laissée par la fenêtre
local dragging: InputObject? = nil
UserInputService.InputBegan:Connect(function(input, processed)
	if not mine then
		return
	end
	if input.KeyCode == Enum.KeyCode.ButtonB then
		handle.setOpen(false)
	elseif not processed and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		dragging = input
	end
end)
UserInputService.InputChanged:Connect(function(input)
	local d = dragging
	if d and mine and (input == d or (d.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
		dragYaw += input.Delta.X * 0.5
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == dragging then
		dragging = nil
	end
end)

local view = { dist = 25, height = 7, aim = 2 }
RunService.RenderStepped:Connect(function(dt)
	local at = place
	if not mine or not at then
		return
	end
	local character = player.Character
	if not character or (character:GetPivot().Position - at.Position).Magnitude > 45 then
		handle.setOpen(false)
		return
	end
	local k = 1 - math.exp(-5 * dt)
	local want = tab.yaw + (if dragging then 0 else 8 * math.sin(os.clock() * 0.5))
	spin += ((want - spin + 180) % 360 - 180) * k
	view.dist += (tab.dist - view.dist) * k
	view.height += (tab.height - view.height) * k
	view.aim += (tab.aim - view.aim) * k
	-- la voiture tombe et rebondit une fois
	local small = math.min(dt, 1 / 30)
	hopV -= 60 * small
	hop += hopV * small
	if hop < 0 then
		hop, hopV = 0, if hopV < -6 then -hopV * 0.35 else 0
	end
	pose()
	local camera = Workspace.CurrentCamera
	local screen = camera.ViewportSize
	local tan = math.tan(math.rad(FOV / 2)) * screen.X / math.max(screen.Y, 1)
	local free = math.clamp(panel.AbsolutePosition.X / math.max(screen.X, 1), 0.35, 1)
	local dist = math.max(view.dist, 8.5 / (tan * free)) -- écran étroit : on recule pour garder la voiture entière
	local goal = CFrame.lookAt((at * CFrame.new(0, view.height, -dist)).Position, at.Position + Vector3.new(0, view.aim, 0)) * CFrame.Angles(0, math.atan((free - 1) * tan), 0)
	local u = math.clamp((os.clock() - startT) / 0.7, 0, 1)
	u = 1 - (1 - u) ^ 3
	camera.CFrame = startCF:Lerp(goal, u)
	camera.FieldOfView = 70 + (FOV - 70) * u
end)

return AtelierController
