--!strict
-- Gacha des pilotes côté client :
--  * podiums animés (PilotAnim) : la coquille des œufs flotte au-dessus de son nid (tag GachaEgg), les
--    pilotes équipés respirent, battent des ailes, regardent autour d'eux (tag GachaPilot) ;
--  * ouverture plein écran à la réception de Remotes.Gacha : l'œuf tremble 3 fois de plus en plus fort et se
--    fissure à chaque coup (lueur de la rareté au 3e pour Légendaire et plus), flash, les deux moitiés de la
--    coquille s'envolent et le pilote bondit devant des rayons de la couleur de sa rareté, avec son nom,
--    sa rareté, sa chance et son bonus. Œufs achetés par lot en Robux ({ egg, many }) : l'ouverture montre le meilleur
--    pilote, puis une grille montre tous les autres. Un œuf payé n'est jamais coupé par le suivant : ils font la queue.
--    Pilote gagné dans le pass de combat (egg = « pass ») : pas d'œuf, il bondit tout de suite.
-- Le menu « Pilotes » est dans PilotsController.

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
local PilotView = require(script.Parent.PilotView)
local Sfx = require(script.Parent.Sfx)
local CameraController = require(script.Parent.CameraController)

local player = Players.LocalPlayer
local C = Color3.fromRGB
local frame, chanceText, bonusText = PilotView.frame, PilotView.chanceText, PilotView.bonusText

local GachaController = {}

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

-- Résultats d'un lot : une carte par œuf ouvert
local grid = Ui.new("Frame", { Name = "Results", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1010, 640), BackgroundTransparency = 1, Visible = false, ZIndex = 86, Parent = stage }) :: Frame
local gridTitle = Ui.heavy({ Size = UDim2.new(1, 0, 0, 54), Text = "", TextColor3 = C(255, 226, 90), ZIndex = 87, Parent = grid }, 3.5)
local gridCards = Ui.new("Frame", { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 520), BackgroundTransparency = 1, ZIndex = 86, Parent = grid }) :: Frame
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(190, 250), CellPadding = UDim2.fromOffset(12, 14), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = 5, Parent = gridCards })

local playing = 0
local canClose = false
GachaController.auto = false -- ouverture automatique (EggHud) : les écrans se ferment tout seuls, plus vite
local paid = false -- un œuf payé en Robux est à l'écran
local after: (() -> ())? = nil -- ce qui suit l'ouverture (grille d'un lot)
local pending: { any } = {}
local playNext: () -> ()
local function close()
	playing += 1
	local follow = after
	after = nil
	if follow then
		follow()
		return
	end
	overlay.Visible = false
	grid.Visible = false
	view:ClearAllChildren()
	view.ImageTransparency = 0
	paid = false
	playNext()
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
	grid.Visible = false
	view:ClearAllChildren()
	overlay.Visible = true
	overlay.BackgroundTransparency = 1
	TweenService:Create(overlay, TweenInfo.new(0.3), { BackgroundTransparency = 0.3 }):Play()
	rays.Visible = false
	glow.BackgroundTransparency = 1
	glow.BackgroundColor3 = egg.color

	-- 1) l'œuf tremble trois fois, de plus en plus fort, et se fissure à chaque coup
	local gift = egg.id == "pass"
	local eggModel = if gift then Instance.new("Model") else PilotFactory.egg(egg.id)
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
	local eggRig = if gift then nil else PilotAnim.rig(eggModel, "egg_" .. egg.id)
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
			if eggRig then
				PilotAnim.apply(eggRig, CFrame.Angles(0, 0, if tilt then tilt(a) else 0), os.clock(), nil, CFrame.identity)
			end
			RunService.RenderStepped:Wait()
		end
		return playing == token
	end
	-- sans œuf devant lui, le pilote qui se charge se verrait : l'image reste presque transparente jusqu'à son entrée
	view.ImageTransparency = if gift then 0.99 else 0
	if gift then
		Sfx.play("boost_whoosh")
		TweenService:Create(glow, TweenInfo.new(0.45), { BackgroundTransparency = 0.3 }):Play()
	end
	if not eggFor(0.45) then
		return
	end
	for shake = 1, if gift then 0 else 3 do
		Sfx.play("egg_shake", 0.9 + shake * 0.15)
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
	if not gift then
		Sfx.play("egg_open")
	end
	Sfx.play("reveal_" .. pilot.rarity)
	if index >= 4 then
		CameraController.shake(0.4 + index * 0.15)
	end
	for _, d in eggModel:GetChildren() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 5) == "Crack" then
			d.Transparency = 1
		end
	end
	view.ImageTransparency = 0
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
			if eggRig and eggModel.Parent then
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
	infoLabel.Text = egg.name .. " · " .. bonusText(pilot) .. (if gift then "" else " · chance " .. chanceText(pilot))
	if result.isNew then
		newLabel.Text = "NOUVEAU PILOTE !"
		newLabel.TextColor3 = C(120, 255, 140)
	elseif result.force then
		newLabel.Text = "DOUBLE : +" .. Format.number(result.force) .. " FORCE"
		newLabel.TextColor3 = PilotView.FORCE
	else -- déjà découvert (count vaut 1 si les autres exemplaires ont été vendus)
		newLabel.Text = if result.count > 1 then "DOUBLE ×" .. tostring(result.count) else "DÉJÀ DÉCOUVERT"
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
	task.wait(if GachaController.auto then 0.3 else 2.6 + index * 0.5)
	if playing == token then
		close()
	end
end

local function rank(id: string): number
	return RarityConfig.byId[PilotConfig.byId[id].rarity].index
end

-- Grille des pilotes d'un lot, du plus rare au plus courant ; les cartes arrivent une par une
local function showMany(many: { any })
	playing += 1
	local token = playing
	canClose = false
	hint.Visible = false
	setTexts(false)
	view:ClearAllChildren()
	rays.Visible = false
	glow.BackgroundTransparency = 1
	for _, c in gridCards:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	gridTitle.Text = string.format("%d PILOTES !", #many)
	grid.Visible = true
	local sorted = table.clone(many)
	table.sort(sorted, function(a, b)
		return rank(a.pilot) > rank(b.pilot)
	end)
	for i, given in sorted do
		local pilot = PilotConfig.byId[given.pilot]
		local rarity = RarityConfig.byId[pilot.rarity]
		local cell = Ui.new("Frame", { Name = "Result" .. i, LayoutOrder = i, BackgroundTransparency = 1, ZIndex = 86, Parent = gridCards }) :: Frame
		local f = Ui.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(34, 37, 52), ZIndex = 87, Parent = cell })
		local stroke = f:FindFirstChildOfClass("UIStroke") :: UIStroke
		stroke.Color, stroke.Thickness = rarity.color, 4
		PilotView.setPortrait(PilotView.portrait(f, UDim2.fromOffset(6, 6), UDim2.new(1, -12, 0, 144), 88), pilot.id, true)
		Ui.heavy({ Position = UDim2.fromOffset(8, 154), Size = UDim2.new(1, -16, 0, 30), Text = pilot.name, ZIndex = 90, Parent = f }, 2.5)
		Ui.heavy({ Position = UDim2.fromOffset(8, 185), Size = UDim2.new(1, -16, 0, 25), Text = rarity.name, TextColor3 = rarity.color, ZIndex = 90, Parent = f }, 2)
		Ui.heavy({ Position = UDim2.fromOffset(8, 212), Size = UDim2.new(1, -16, 0, 28), Text = if given.isNew then "NOUVEAU !" elseif given.force then "+" .. Format.number(given.force) .. " Force" else "Double ×" .. tostring(given.count or 1), TextColor3 = if given.isNew then C(120, 255, 140) else PilotView.FORCE, ZIndex = 90, Parent = f }, 2)
		local s = Ui.new("UIScale", { Scale = 0.2, Parent = f }) :: UIScale
		TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		Sfx.play("pop", 1 + i * 0.06)
		task.wait(0.09)
		if playing ~= token then
			return
		end
	end
	canClose = true
	hint.Visible = true
	if GachaController.auto then
		task.wait(1.5)
		if playing == token then
			close()
		end
	end
end

playNext = function()
	local result = table.remove(pending, 1)
	if not result then
		return
	end
	after = nil
	paid = result.many ~= nil
	if not paid then
		task.spawn(hatch, result)
		return
	end
	local best = result.many[1]
	for _, given in result.many do
		local a, b = rank(given.pilot), rank(best.pilot)
		if a > b or (a == b and given.isNew and not best.isNew) then
			best = given
		end
	end
	if #result.many > 1 then
		after = function()
			task.spawn(showMany, result.many)
		end
	end
	task.spawn(hatch, { egg = result.egg, pilot = best.pilot, isNew = best.isNew, force = best.force, equipped = best.equipped, count = best.count or 1 })
end

Remotes.Gacha.OnClientEvent:Connect(function(result)
	if type(result) ~= "table" then
		return
	end
	table.insert(pending, result)
	if not overlay.Visible or not paid then
		playNext()
	end
end)

-- Une ouverture est à l'écran
function GachaController.isOpen(): boolean
	return overlay.Visible
end

return GachaController
