--!strict
-- Gacha des pilotes côté client :
--  * podiums animés (PilotAnim) : la coquille des œufs flotte au-dessus de son nid (tag GachaEgg), les
--    pilotes équipés respirent, battent des ailes, regardent autour d'eux (tag GachaPilot) ;
--  * ouverture plein écran à la réception de Remotes.Gacha : l'œuf tremble 3 fois de plus en plus fort et se
--    fissure à chaque coup (lueur de la rareté au 3e pour Légendaire et plus), flash, les deux moitiés de la
--    coquille s'envolent et le pilote bondit devant des rayons de la couleur de sa rareté, avec son nom,
--    sa rareté, sa chance et son bonus ;
--  * panneau « Pilotes » : les 13 pilotes de chaque œuf (silhouette tant qu'il n'est pas obtenu),
--    équiper / retirer (3 au plus), bouton pour aller au podium de sa base.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)
local PilotConfig = require(Shared.Config.PilotConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local PilotFactory = require(Shared.PilotFactory)
local PilotAnim = require(Shared.PilotAnim)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local Panel = require(script.Parent.Panel)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local CameraController = require(script.Parent.CameraController)

local player = Players.LocalPlayer
local gui = UI.gui :: ScreenGui
local C = Color3.fromRGB

local GachaController = {}

local function chanceText(p: PilotConfig.Pilot): string
	local c = PilotConfig.chanceOf(p)
	local s = if c >= 1 then string.format("%.1f", c) elseif c >= 0.1 then string.format("%.2f", c) else string.format("%.3f", c)
	return (s:gsub("%.", ",")) .. " %"
end

local function bonusText(p: PilotConfig.Pilot): string
	return "+" .. (tostring(p.bonus):gsub("%.", ",")) .. " % revenu"
end

-- Met un modèle (face vers -Z) dans un ViewportFrame : centerY au milieu de l'image, spanY studs de haut visibles
local FOV = 30
local function frame(view: ViewportFrame, model: Model, centerY: number, spanY: number, yaw: number?): Camera
	local camera = view.CurrentCamera
	if not camera or camera.Parent ~= view then -- ClearAllChildren détruit aussi la caméra
		camera = Instance.new("Camera")
	end
	assert(camera)
	camera.FieldOfView = FOV
	camera.Parent = view
	view.CurrentCamera = camera
	model:PivotTo(CFrame.Angles(0, yaw or 0, 0))
	model.Parent = view
	local dist = spanY / 2 / math.tan(math.rad(FOV / 2))
	camera.CFrame = CFrame.lookAt(Vector3.new(0, centerY + dist * 0.1, -dist), Vector3.new(0, centerY, 0))
	return camera
end

------------------------------------------------------------------ podiums : œufs et pilotes animés
local NEAR = 160 -- studs : au-delà, les figurines restent immobiles
type Live = { model: Model, id: string, egg: boolean, rig: PilotAnim.Rig?, phase: number }
local live: { [Instance]: Live } = {}
local born = 0

local function follow(tag: string, idAttribute: string, prefix: string)
	local function add(m: Instance)
		local id = m:GetAttribute(idAttribute)
		if m:IsA("Model") and type(id) == "string" then
			born += 1
			live[m] = { model = m, id = prefix .. id, egg = prefix ~= "", rig = nil, phase = born * 1.3 }
		end
	end
	for _, m in CollectionService:GetTagged(tag) do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m)
		live[m] = nil
	end)
end
follow("GachaEgg", "EggId", "egg_")
follow("GachaPilot", "PilotId", "")

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	local eye = camera.CFrame.Position
	for m, l in live do
		local home = m:GetAttribute("Home")
		if typeof(home) ~= "CFrame" or (home.Position - eye).Magnitude > NEAR then
			continue
		end
		local rig = l.rig
		if not rig or rig.count ~= #m:GetChildren() then -- streaming : des pièces sont arrivées ou parties
			l.model:PivotTo(home)
			rig = PilotAnim.rig(l.model, l.id)
			l.rig = rig
		end
		assert(rig)
		if l.egg then
			local t = now + l.phase
			local pivot = home * CFrame.new(0, 0.22 + math.sin(t * 1.6) * 0.14, 0) * CFrame.Angles(0, math.sin(t * 0.5) * 0.6, math.sin(t * 1.1) * 0.03)
			PilotAnim.apply(rig, pivot, now, nil, home)
		else
			PilotAnim.apply(rig, home, now)
		end
	end
end)

------------------------------------------------------------------ ouverture d'un œuf
-- Écran à part, au-dessus de tout le HUD et des panneaux
local hatchGui = Ui.new("ScreenGui", { Name = "EggHatchGui", DisplayOrder = 60, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
local overlay = Ui.new("TextButton", { Name = "EggHatch", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(8, 8, 16), BackgroundTransparency = 1, Visible = false, ZIndex = 80, Parent = hatchGui }) :: TextButton
-- Tout le reste est posé pour un écran de 720 de haut, puis mis à l'échelle (téléphone, grand écran)
local stage = Ui.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1100, 720), BackgroundTransparency = 1, ZIndex = 80, Parent = overlay }) :: Frame
local stageScale = Ui.new("UIScale", { Parent = stage }) :: UIScale
local function fitStage()
	local size = hatchGui.AbsoluteSize
	stageScale.Scale = math.clamp(math.min(size.X / 800, size.Y / 720), 0.35, 1.3)
end
hatchGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitStage)
fitStage()
local rays = Ui.new("Frame", { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(760, 760), BackgroundTransparency = 1, ZIndex = 81, Parent = stage }) :: Frame
local rayBars: { Frame } = {}
for i = 0, 7 do
	local holder = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 46, 1, 0), BackgroundTransparency = 1, Rotation = i * 22.5, ZIndex = 81, Parent = rays })
	local bar = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, ZIndex = 81, Parent = holder }) :: Frame
	Ui.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.35), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(0.58, 0.35), NumberSequenceKeypoint.new(1, 1) }), Parent = bar })
	table.insert(rayBars, bar)
end
local glow = Ui.new("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(360, 360), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 1, ZIndex = 82, Parent = stage }, { Ui.corner(999) }) :: Frame
Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.85), NumberSequenceKeypoint.new(1, 1) }), Parent = glow })
local VIEW_SIZE = UDim2.fromOffset(1100, 640) -- large : ailes, drapeaux et moitiés de coquille restent dans l'image
local view = Ui.new("ViewportFrame", { Name = "View", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = VIEW_SIZE, BackgroundTransparency = 1, Ambient = C(170, 170, 185), LightColor = C(255, 248, 235), LightDirection = Vector3.new(-0.6, -1, 0.8), ZIndex = 83, Parent = stage }) :: ViewportFrame
local flash = Ui.new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 1, ZIndex = 90, Parent = overlay }) :: Frame
local rarityLabel = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.45, 205), Size = UDim2.fromOffset(600, 54), Text = "", ZIndex = 85, Parent = stage }, 3)
local nameLabel = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.45, 258), Size = UDim2.fromOffset(600, 40), Text = "", ZIndex = 85, Parent = stage }, 2.5)
local infoLabel = Ui.label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.45, 302), Size = UDim2.fromOffset(600, 26), Text = "", Font = Ui.BODY, ZIndex = 85, Parent = stage })
local newLabel = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.45, -236), Size = UDim2.fromOffset(420, 44), Text = "", ZIndex = 85, Parent = stage }, 2.5)
local hint = Ui.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(400, 22), Text = "Touche l'écran pour continuer", Font = Ui.BODY, TextColor3 = C(200, 200, 215), ZIndex = 85, Visible = false, Parent = stage })

local playing = 0
local canClose = false
local function close()
	playing += 1
	overlay.Visible = false
	view:ClearAllChildren()
end
overlay.Activated:Connect(function()
	if canClose then
		close()
	end
end)

local function setTexts(visible: boolean)
	for _, l in { rarityLabel, nameLabel, infoLabel, newLabel } do
		l.Visible = visible
	end
end

local function hatch(result: any)
	local pilot = PilotConfig.byId[result.pilot]
	local egg = PilotConfig.eggById[result.egg]
	if not pilot or not egg then
		return
	end
	playing += 1
	local token = playing
	local rarity = RarityConfig.byId[pilot.rarity]
	local index = rarity.index
	canClose = false
	hint.Visible = false
	setTexts(false)
	view:ClearAllChildren()
	overlay.Visible = true
	overlay.BackgroundTransparency = 1
	TweenService:Create(overlay, TweenInfo.new(0.3), { BackgroundTransparency = 0.3 }):Play()
	rays.Visible = false
	glow.BackgroundTransparency = 1
	glow.BackgroundColor3 = egg.color

	-- 1) l'œuf tremble trois fois, de plus en plus fort, et se fissure à chaque coup
	local eggModel = PilotFactory.egg(egg.id)
	local model = PilotFactory.build(pilot.id, true)
	local top = PilotFactory.height(pilot.id, true)
	frame(view, eggModel, 2.5, 8.6)
	-- Le pilote se charge pendant que l'œuf tremble : posé loin derrière, dans l'axe de la caméra, l'œuf le cache
	model:PivotTo(CFrame.new(0, 2.5 - 8 - top / 2, 80))
	model.Parent = view
	local ready = false
	task.spawn(function()
		ContentProvider:PreloadAsync({ model })
		ready = true
	end)
	local eggRig = PilotAnim.rig(eggModel, "egg_" .. egg.id)
	view.Size = UDim2.fromOffset(0, 0)
	TweenService:Create(view, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = VIEW_SIZE }):Play()
	-- joue l'œuf pendant len secondes ; tilt(a) : inclinaison, a de 0 à 1
	local function eggFor(len: number, tilt: ((number) -> number)?): boolean
		local t0 = os.clock()
		while os.clock() - t0 < len do
			if playing ~= token then
				return false
			end
			local a = (os.clock() - t0) / len
			PilotAnim.apply(eggRig, CFrame.Angles(0, 0, if tilt then tilt(a) else 0), os.clock(), nil, CFrame.identity)
			RunService.RenderStepped:Wait()
		end
		return playing == token
	end
	if not eggFor(0.45) then
		return
	end
	for shake = 1, 3 do
		Sfx.play("pull", 0.9 + shake * 0.15)
		for _, d in eggModel:GetChildren() do
			if d:IsA("BasePart") and d.Name == "Crack" .. shake then
				d.Transparency = 0
				if shake == 3 or index >= 5 then
					d.Color = rarity.color:Lerp(C(255, 255, 255), 0.45)
				end
			end
		end
		local amp = 0.12 + shake * 0.1
		if not eggFor(0.35 + shake * 0.08, function(a)
			return math.sin(a * math.pi * 6) * amp * (1 - a)
		end) then
			return
		end
		if shake == 3 and index >= 5 then
			glow.BackgroundColor3 = rarity.color
		end
		TweenService:Create(glow, TweenInfo.new(0.2), { BackgroundTransparency = 0.75 - shake * 0.15 }):Play()
		if not eggFor(0.28 - shake * 0.04) then
			return
		end
	end
	local limit = os.clock() + 3 -- connexion lente : l'œuf frémit jusqu'à ce que le pilote soit chargé
	while not ready and os.clock() < limit do
		if not eggFor(0.2, function(a)
			return math.sin(a * math.pi * 2) * 0.05
		end) then
			return
		end
	end

	-- 2) éclatement : flash, rayons, les moitiés de la coquille s'envolent, le pilote bondit
	flash.BackgroundColor3 = if index >= 7 then C(255, 40, 60) else C(255, 255, 255)
	flash.BackgroundTransparency = 0.05
	TweenService:Create(flash, TweenInfo.new(0.6 + index * 0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	Sfx.play("reveal_" .. pilot.rarity)
	if index >= 4 then
		CameraController.shake(0.4 + index * 0.15)
	end
	for _, d in eggModel:GetChildren() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 5) == "Crack" then
			d.Transparency = 1
		end
	end
	local camera = frame(view, model, top * 0.51, top * 1.8)
	local rig = PilotAnim.rig(model, pilot.id)
	glow.BackgroundColor3 = rarity.color
	glow.BackgroundTransparency = 0.25
	rays.Visible = true
	for i, bar in rayBars do
		bar.BackgroundColor3 = if pilot.rarity == "Mythic" then Color3.fromHSV((i / #rayBars) % 1, 0.7, 1) else rarity.color:Lerp(C(255, 255, 255), if i % 2 == 0 then 0.45 else 0)
		bar.BackgroundTransparency = 0
	end
	rays.Size = UDim2.fromOffset(200, 200)
	TweenService:Create(rays, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(560 + index * 40, 560 + index * 40) }):Play()
	local base = camera.CFrame
	local t0 = os.clock()
	task.spawn(function()
		local flying: { [string]: CFrame } = {}
		while playing == token do
			local now = os.clock()
			local t = now - t0
			rays.Rotation = t * (14 + index * 3)
			-- la coquille s'ouvre : le haut part en arrière, le reste retombe
			if eggModel.Parent then
				if t > 0.9 then
					eggModel:Destroy()
				else
					local fall = 14 * t * t
					for group, joint in eggRig.joints do
						local side = if group == "WingL" then -1 elseif group == "WingR" then 1 else 0
						if group == "Top" or (group ~= "Bottom" and joint.Y > 2.6) then
							flying[group] = CFrame.new(t * 5, 1 + t * 11 - fall * 0.5, t * 6) * CFrame.Angles(t * 5, 0, -t * 4)
						else
							flying[group] = CFrame.new(side * t * 9 - t * 2, -t * 2 - fall, t * 3) * CFrame.Angles(-t * 2, 0, t * 1.5 * (side + 0.4))
						end
					end
					PilotAnim.apply(eggRig, CFrame.identity, now, flying, CFrame.identity)
				end
			end
			-- le pilote bondit (0,5 s), retombe sur ses pieds et se balance de gauche à droite
			local a = math.min(1, t / 0.5)
			local hop = math.sin(a * math.pi) * 1.1 - (1 - a) ^ 3 * 1.2
			local spin = (1 - a) ^ 2 * math.pi * 2
			PilotAnim.apply(rig, CFrame.new(0, hop, 0) * CFrame.Angles(0, spin + math.sin(t * 0.9) * 0.6 * a, 0), now)
			camera.CFrame = base * CFrame.new(0, 0, -(1 - a) ^ 2 * 3)
			RunService.RenderStepped:Wait()
		end
	end)

	-- 3) textes
	rarityLabel.Text = Format.upper(rarity.name)
	rarityLabel.TextColor3 = rarity.color
	nameLabel.Text = pilot.name
	infoLabel.Text = string.format("%s · %s · chance %s", egg.name, bonusText(pilot), chanceText(pilot))
	if (result.count or 1) <= 1 then
		newLabel.Text = "NOUVEAU PILOTE !"
		newLabel.TextColor3 = C(120, 255, 140)
	else
		newLabel.Text = "DOUBLE ×" .. tostring(result.count)
		newLabel.TextColor3 = C(200, 205, 220)
	end
	setTexts(true)
	for _, l in { rarityLabel, nameLabel, newLabel } do
		local s = Instance.new("UIScale")
		s.Scale = 0.3
		s.Parent = l
		TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(0.4, function()
			s:Destroy()
		end)
	end
	if result.equipped then
		UI.notify(pilot.name .. " monte sur ton podium : " .. bonusText(pilot), rarity.color)
	end
	task.wait(1.0)
	if playing ~= token then
		return
	end
	canClose = true
	hint.Visible = true
	task.wait(2.6 + index * 0.5)
	if playing == token then
		close()
	end
end

Remotes.Gacha.OnClientEvent:Connect(function(result)
	if type(result) == "table" then
		task.spawn(hatch, result)
	end
end)

------------------------------------------------------------------ panneau « Pilotes »
local ORANGE = C(255, 140, 40)
local handle = Panel.create("Pilots", "PILOTES", "Pilotes", ORANGE, Vector2.new(900, 560), 6, "🥚")
local body = handle.body

local selectedEgg = PilotConfig.EGGS[1].id
local tabs: { [string]: TextButton } = {}
local tabBar = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabBar })

local refresh: () -> ()
for i, egg in PilotConfig.EGGS do
	local b = Ui.button({ Name = egg.id, LayoutOrder = i, Size = UDim2.fromOffset(200, 44), BackgroundColor3 = egg.color:Lerp(C(30, 30, 40), 0.25), Text = egg.name .. "  " .. Ui.formatMoney(egg.price), ZIndex = 43, Parent = tabBar }, function()
		Sfx.play("click")
		selectedEgg = egg.id
		refresh()
	end)
	tabs[egg.id] = b
end
local goButton = Ui.button({ Name = "GoPodium", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(196, 44), BackgroundColor3 = Ui.GREEN, Text = "Aller au podium", ZIndex = 43, Parent = body }, function()
	Sfx.play("click")
	Remotes.Travel:FireServer("base")
	handle.setOpen(false)
end)
goButton.LayoutOrder = 9

local grid = Ui.new("ScrollingFrame", { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 42, Parent = body })
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(160, 206), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
Ui.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), Parent = grid })

type Card = { frame: TextButton, view: ViewportFrame, back: Frame, name: TextLabel, rarity: TextLabel, info: TextLabel, count: TextLabel, badge: TextLabel, stroke: UIStroke, pilot: PilotConfig.Pilot?, known: boolean? }
local cards: { Card } = {}
for i = 1, 13 do
	local f = Ui.new("TextButton", { Name = "Card" .. i, Text = "", AutoButtonColor = true, LayoutOrder = i, BackgroundColor3 = Ui.PANEL, ZIndex = 43, Parent = grid }, { Ui.corner(12) }) :: TextButton
	local stroke = Ui.stroke(C(70, 75, 95), 2.5)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = f
	-- fond à la couleur de la rareté, à part : ImageColor3 (silhouette) assombrirait aussi celui du ViewportFrame
	local back = Ui.new("Frame", { Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 0, 100), BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 44, Parent = f }, { Ui.corner(9), Ui.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.55, 0) }) }) :: Frame
	local v = Ui.new("ViewportFrame", { Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 0, 100), BackgroundTransparency = 1, Ambient = C(160, 160, 175), LightColor = C(255, 245, 230), LightDirection = Vector3.new(-0.6, -1, 0.8), ZIndex = 45, Parent = f }) :: ViewportFrame
	local name = Ui.label({ Position = UDim2.fromOffset(6, 106), Size = UDim2.new(1, -12, 0, 20), Text = "", ZIndex = 44, Parent = f })
	local rar = Ui.label({ Position = UDim2.fromOffset(6, 127), Size = UDim2.new(1, -12, 0, 16), Text = "", Font = Ui.BODY, ZIndex = 44, Parent = f })
	local info = Ui.label({ Position = UDim2.fromOffset(6, 145), Size = UDim2.new(1, -12, 0, 32), Text = "", Font = Ui.BODY, TextWrapped = true, TextColor3 = C(170, 175, 190), ZIndex = 44, Parent = f })
	local count = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(44, 18), Text = "", Font = Ui.BODY, TextColor3 = C(110, 230, 255), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 46, Parent = f })
	local badge = Ui.label({ Position = UDim2.new(0, 6, 1, -26), Size = UDim2.new(1, -12, 0, 20), Text = "", Font = Ui.BODY, ZIndex = 44, Parent = f })
	local card: Card = { frame = f, view = v, back = back, name = name, rarity = rar, info = info, count = count, badge = badge, stroke = stroke }
	f.Activated:Connect(function()
		local p = card.pilot
		local data = State.data
		if not p or not data or not data.pilots or not data.pilots[p.id] then
			return
		end
		Sfx.play("click")
		local crew = data.crew or {}
		Remotes.Pilots:FireServer(if table.find(crew, p.id) then "unequip" else "equip", p.id)
	end)
	table.insert(cards, card)
end

local function setModel(card: Card, pilot: PilotConfig.Pilot, known: boolean)
	if card.pilot == pilot and card.known == known then
		return
	end
	card.pilot = pilot
	card.known = known
	local old = card.view:FindFirstChildOfClass("Model")
	if old then
		old:Destroy()
	end
	-- portrait : du genou au sommet du casque
	local top = PilotFactory.height(pilot.id)
	frame(card.view, PilotFactory.build(pilot.id, true), top * 0.64, top * 0.84, -0.45)
	card.view.ImageColor3 = if known then Color3.new(1, 1, 1) else C(8, 9, 14)
end

refresh = function()
	local data = State.data or {}
	local owned = data.pilots or {}
	local crew = data.crew or {}
	for id, tab in tabs do
		local on = id == selectedEgg
		local stroke = tab:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if on then C(255, 255, 255) else C(0, 0, 0)
			stroke.Thickness = if on then 3.5 else 2.5
		end
	end
	local found = 0
	for _, p in PilotConfig.list do
		if owned[p.id] then
			found += 1
		end
	end
	local mult = PilotConfig.multiplier(crew)
	handle.subtitle.Text = string.format("Équipe %d/%d · revenu ×%s · %d/%d", #crew, PilotConfig.MAX_EQUIPPED, (string.format("%.2f", mult):gsub("%.?0+$", ""):gsub("%.", ",")), found, #PilotConfig.list)
	local list = PilotConfig.byEgg[selectedEgg]
	for i, card in cards do
		local p = list[i]
		card.frame.Visible = p ~= nil
		if p then
			local rarity = RarityConfig.byId[p.rarity]
			local n = owned[p.id] or 0
			local known = n > 0
			if handle.isOpen() then
				setModel(card, p, known)
			end
			card.stroke.Color = rarity.color
			card.back.BackgroundColor3 = rarity.color
			card.name.Text = if known then p.name else "???"
			card.rarity.Text = rarity.name
			card.rarity.TextColor3 = rarity.color
			card.info.Text = chanceText(p) .. "\n" .. bonusText(p)
			card.count.Text = if known then "×" .. n else ""
			local equipped = table.find(crew, p.id) ~= nil
			card.badge.Text = if equipped then "ÉQUIPÉ" elseif known then "Équiper" else ""
			card.badge.TextColor3 = if equipped then C(120, 255, 140) else C(200, 205, 220)
			card.frame.BackgroundColor3 = if equipped then Ui.PANEL:Lerp(C(60, 140, 80), 0.35) else Ui.PANEL
		end
	end
end

handle.onOpen = function()
	refresh()
end
State.observe(function()
	refresh()
end)

return GachaController
