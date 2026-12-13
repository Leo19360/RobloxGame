--!strict
-- Visée et lancer. Souris : le marqueur suit le curseur, un clic lance.
-- Tactile : toucher le terrain place la cible, puis le bouton LANCER lance.
-- Le client ne fait qu'afficher : le serveur recalcule la portée, la cible et le résultat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared.Config.Zones)
local Layout = require(Shared.Config.Layout)
local Upgrades = require(Shared.Config.Upgrades)
local Remotes = require(Shared.Remotes)

local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)

local player = Players.LocalPlayer
local MIN_DISTANCE = 12

local HookController = {}
HookController.busy = false
HookController.phase = nil :: string?

local aimTarget: Vector3? = nil
local currentZone: number? = nil
local currentPad: Vector3? = nil

-- Repères de visée (locaux, invisibles pour les autres joueurs)
local aimFolder = Instance.new("Folder")
aimFolder.Name = "AimVisuals"
aimFolder.Parent = Workspace

local function visualPart(name: string, color: Color3, size: Vector3, transparency: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.Transparency = transparency
	p.Shape = Enum.PartType.Cylinder
	p.Parent = aimFolder
	return p
end

local marker = visualPart("AimMarker", Color3.fromRGB(255, 255, 255), Vector3.new(0.3, 8, 8), 0.35)
local rangeRing = visualPart("RangeRing", Color3.fromRGB(255, 200, 40), Vector3.new(0.2, 10, 10), 0.85)
local line = Instance.new("Part")
line.Name = "AimLine"
line.Anchored = true
line.CanCollide = false
line.CanQuery = false
line.CastShadow = false
line.Material = Enum.Material.Neon
line.Color = Color3.fromRGB(255, 255, 255)
line.Transparency = 0.6
line.Size = Vector3.new(0.3, 0.3, 1)
line.Parent = aimFolder

local function setVisible(visible: boolean)
	marker.Transparency = if visible then 0.35 else 1
	rangeRing.Transparency = if visible then 0.85 else 1
	line.Transparency = if visible then 0.6 else 1
end
setVisible(false)

local function range(): number
	local p = State.profile
	if not p then
		return 45
	end
	return math.min(Upgrades.byId.power.value(p.upgrades.power), Upgrades.byId.cable.value(p.upgrades.cable))
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function worldPointFromScreen(screen: Vector2, guiSpace: boolean?): Vector3?
	local camera = Workspace.CurrentCamera
	local ray = if guiSpace then camera:ScreenPointToRay(screen.X, screen.Y) else camera:ViewportPointToRay(screen.X, screen.Y)
	local ignore: { Instance } = { aimFolder }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local effects = Workspace:FindFirstChild("HookEffects")
	if effects then
		table.insert(ignore, effects)
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 2000, rayParams)
	if hit then
		return hit.Position
	end
	-- Pas de sol touché : on projette sur le plan y = 0
	if ray.Direction.Y < -0.01 then
		local t = -ray.Origin.Y / ray.Direction.Y
		return ray.Origin + ray.Direction * t
	end
	return nil
end

-- Tas d'épaves visé (chargé côté client), pour colorer le marqueur.
local function pileAt(zoneIndex: number, landing: Vector3): Model?
	local map = Workspace:FindFirstChild("Map")
	local zone = map and map:FindFirstChild("Zone" .. zoneIndex)
	if not zone then
		return nil
	end
	for _, pile in zone:GetChildren() do
		if pile.Name == "Pile" and pile:IsA("Model") and pile.PrimaryPart then
			local p = pile.PrimaryPart.Position
			local radius = pile:GetAttribute("Radius") or 7
			if Vector3.new(p.X - landing.X, 0, p.Z - landing.Z).Magnitude <= radius then
				return pile
			end
		end
	end
	return nil
end

local function launch()
	if HookController.busy or not currentZone or not currentPad then
		return
	end
	local profile = State.profile
	if not profile then
		return
	end
	local zone = Zones.list[currentZone]
	if profile.force < zone.force then
		Hud.notify(string.format("%s : %d Force requise", zone.name, zone.force), Color3.fromRGB(255, 90, 70))
		return
	end
	local target = aimTarget or (currentPad + Vector3.new(0, 0, -range()))
	HookController.busy = true
	Remotes.Launch:FireServer(target)
	-- Sécurité si le serveur refuse sans répondre
	task.delay(1.5, function()
		if HookController.busy and not HookController.phase then
			HookController.busy = false
		end
	end)
end
HookController.launch = launch
Hud.launchButton.Activated:Connect(launch)

-- Souris : clic dans le monde = lancer
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and currentPad then
		aimTarget = worldPointFromScreen(UserInputService:GetMouseLocation())
		launch()
	end
end)

-- Tactile : toucher le monde = placer la cible
UserInputService.TouchTapInWorld:Connect(function(position, processedByUI)
	if processedByUI or not currentPad then
		return
	end
	aimTarget = worldPointFromScreen(position, true)
end)

Remotes.Hook.OnClientEvent:Connect(function(event)
	HookController.phase = event.phase
	if event.phase == "flying" then
		HookController.busy = true
	elseif event.phase == "missed" or event.phase == "done" then
		HookController.busy = false
		HookController.phase = nil
	end
end)

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		setVisible(false)
		return
	end
	local zoneIndex, padPos = Layout.findPad(root.Position, Zones.count)
	if zoneIndex ~= currentZone then
		aimTarget = nil
	end
	currentZone, currentPad = zoneIndex, padPos

	local profile = State.profile
	if not zoneIndex or not padPos or not profile then
		setVisible(false)
		local inZone = Layout.zoneAt(root.Position, Zones.count)
		if HookController.busy then
			Hud.setHint("")
		elseif inZone and profile and profile.force < Zones.list[inZone].force then
			local z = Zones.list[inZone]
			Hud.setHint(string.format("%s : %d Force requise (entraîne-toi devant ton terrain)", z.name, z.force))
		elseif inZone then
			Hud.setHint("Monte sur un cercle lumineux pour lancer ton crochet")
		else
			Hud.setHint("Va dans une casse (au nord du hub) pour attraper des voitures")
		end
		Hud.launchButton.Visible = false
		return
	end

	Hud.launchButton.Visible = true
	local zone = Zones.list[zoneIndex]
	if profile.force < zone.force then
		setVisible(false)
		Hud.setHint(string.format("%s verrouillée : %d Force requise", zone.name, zone.force))
		return
	end
	if HookController.busy then
		setVisible(false)
		Hud.setHint("")
		return
	end

	-- Souris : la cible suit le curseur
	if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
		aimTarget = worldPointFromScreen(UserInputService:GetMouseLocation())
	end
	local r = range()
	local target = aimTarget or (padPos + Vector3.new(0, 0, -r))
	local landing = Layout.landing(zoneIndex, padPos, target, r, MIN_DISTANCE)

	setVisible(true)
	rangeRing.Size = Vector3.new(0.2, r * 2, r * 2)
	rangeRing.CFrame = CFrame.new(padPos.X, 0.15, padPos.Z) * CFrame.Angles(0, 0, math.rad(90))
	marker.CFrame = CFrame.new(landing.X, 0.3, landing.Z) * CFrame.Angles(0, 0, math.rad(90))
	local from = Vector3.new(padPos.X, padPos.Y + 0.4, padPos.Z)
	local to = Vector3.new(landing.X, 0.4, landing.Z)
	line.Size = Vector3.new(0.3, 0.3, (to - from).Magnitude)
	line.CFrame = CFrame.lookAt((from + to) / 2, to)

	local pile = pileAt(zoneIndex, landing)
	if pile then
		local weight = pile:GetAttribute("Weight") or 1
		if weight > profile.upgrades.traction then
			marker.Color = Color3.fromRGB(255, 80, 60)
			Hud.setHint(string.format("Trop lourd : poids %d, ta traction est %d", weight, profile.upgrades.traction))
		else
			marker.Color = Color3.fromRGB(80, 255, 120)
			Hud.setHint(if UserInputService.TouchEnabled then "Cible verrouillée : appuie sur LANCER" else "Clique pour lancer !")
		end
	else
		marker.Color = Color3.fromRGB(255, 255, 255)
		Hud.setHint(if UserInputService.TouchEnabled then "Touche un tas d'épaves pour viser" else "Vise un tas d'épaves avec la souris")
	end
end)

return HookController
