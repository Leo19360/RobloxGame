--!strict
-- Terrains personnels : construction, attribution d'un terrain par joueur, panneau du propriétaire,
-- point d'apparition et station de tir à la corde devant chaque terrain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Config.Layout)
local Art = require(Shared.Config.Art)
local Scenery = require(script.Parent.Scenery)

local PlotService = {}

export type Plot = {
	index: number,
	center: Vector3,
	folder: Model,
	owner: Player?,
	spawn: SpawnLocation,
	sign: TextLabel,
	station: Model,
}

local plots: { Plot } = {}
PlotService.plots = plots

local changed = Instance.new("BindableEvent")
PlotService.Changed = changed.Event -- (player, plot | nil)

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- Station de tir à la corde. La corde est le long de l'axe X ; le joueur tire vers -X.
local function buildStation(parent: Instance, center: Vector3, index: number): Model
	local station = Instance.new("Model")
	station.Name = "TrainingStation"
	station:SetAttribute("Plot", index)

	local base = part(station, {
		Name = "Base", Size = Vector3.new(30, 0.6, 14), CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)),
		Color = Color3.fromRGB(60, 62, 75), Material = Enum.Material.Concrete,
	})
	Scenery.texture(base, Art.PATH, true)
	station.PrimaryPart = base
	part(station, { Name = "CenterLine", Size = Vector3.new(0.6, 0.1, 14), CFrame = CFrame.new(center + Vector3.new(0, 0.65, 0)),
		Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Neon })
	for _, x in { -6, 6 } do
		part(station, { Name = "Mark", Size = Vector3.new(0.4, 0.1, 14), CFrame = CFrame.new(center + Vector3.new(x, 0.65, 0)),
			Color = if x < 0 then Color3.fromRGB(80, 220, 110) else Color3.fromRGB(230, 70, 60), Material = Enum.Material.Neon })
	end
	part(station, { Name = "Rope", Shape = Enum.PartType.Cylinder, Size = Vector3.new(26, 0.5, 0.5),
		CFrame = CFrame.new(center + Vector3.new(0, 3, 0)), Color = Color3.fromRGB(190, 150, 90), Material = Enum.Material.Fabric, CanCollide = false })
	part(station, { Name = "RopeMarker", Size = Vector3.new(0.8, 2.5, 0.8), CFrame = CFrame.new(center + Vector3.new(0, 3, 0)),
		Color = Color3.fromRGB(255, 60, 60), Material = Enum.Material.Neon, CanCollide = false })
	-- L'adversaire mécanique : un gros poids sur rails
	part(station, { Name = "Weight", Size = Vector3.new(5, 5, 5), CFrame = CFrame.new(center + Vector3.new(13, 3.1, 0)),
		Color = Color3.fromRGB(70, 70, 80), Material = Enum.Material.DiamondPlate })
	part(station, { Name = "WeightLabel", Size = Vector3.new(5.1, 1.2, 5.1), CFrame = CFrame.new(center + Vector3.new(13, 4.2, 0)),
		Color = Color3.fromRGB(255, 190, 30), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	part(station, { Name = "Handle", Size = Vector3.new(1, 1, 3), CFrame = CFrame.new(center + Vector3.new(-12, 3, 0)),
		Color = Color3.fromRGB(240, 170, 30), Material = Enum.Material.Metal, CanCollide = false })

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TrainPrompt"
	prompt.ActionText = "S'entraîner"
	prompt.ObjectText = "Tir à la corde"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = base

	-- Indicateur au-dessus de la station (le texte est géré côté client)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Indicator"
	bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 120
	bb.Parent = base
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 140, 70)
	label.TextStrokeTransparency = 0
	label.Text = "TIR À LA CORDE"
	label.Parent = bb

	station.Parent = parent
	return station
end

local function buildPlot(parent: Instance, index: number): Plot
	local center = Layout.plotCenter(index)
	local size = Layout.PLOT_SIZE
	local folder = Instance.new("Model")
	folder.Name = "Plot" .. index
	folder:SetAttribute("Plot", index)

	local floor = part(folder, { Name = "Floor", Size = Vector3.new(size, 0.6, size), CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)) })
	Scenery.texture(floor, if index % 2 == 0 then Art.GRASS else Art.GRASS_TOP)
	-- Barrière en bois tout autour, ouverte devant (entrée face au hub)
	local h = size / 2 - 1
	local y = 0.6
	local function c(x: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	Scenery.fenceLine(folder, c(-h, h), c(h, h), 0.8)
	Scenery.fenceLine(folder, c(-h, -h), c(-h, h), 0.8)
	Scenery.fenceLine(folder, c(h, -h), c(h, h), 0.8)
	Scenery.fenceLine(folder, c(-h, -h), c(-14, -h), 0.8)
	Scenery.fenceLine(folder, c(14, -h), c(h, -h), 0.8)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlotSpawn"
	spawn.Anchored = true
	spawn.Enabled = false -- seulement via Player.RespawnLocation
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(8, 0.6, 8)
	spawn.CFrame = CFrame.new(center + Vector3.new(0, 0.7, -size / 2 + 8))
	spawn.Color = Color3.fromRGB(255, 190, 30)
	spawn.Material = Enum.Material.Neon
	spawn.Parent = folder

	-- Panneau du propriétaire, face au hub
	local board = part(folder, { Name = "OwnerSign", Size = Vector3.new(34, 8, 1),
		CFrame = CFrame.new(center + Vector3.new(0, 12, -size / 2 - 1)), Color = Color3.fromRGB(142, 94, 48) })
	for _, x in { -15, 15 } do
		part(folder, { Name = "SignPost", Size = Vector3.new(1, 12, 1), CFrame = CFrame.new(center + Vector3.new(x, 6, -size / 2 - 1)),
			Color = Color3.fromRGB(110, 70, 34) })
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = board
	local sign = Instance.new("TextLabel")
	sign.BackgroundTransparency = 1
	sign.Size = UDim2.fromScale(1, 1)
	sign.Font = Enum.Font.FredokaOne
	sign.TextScaled = true
	sign.TextColor3 = Color3.fromRGB(255, 200, 40)
	sign.Text = "Terrain libre"
	sign.Parent = gui
	local back = gui:Clone()
	back.Face = Enum.NormalId.Back
	back.Parent = board

	-- Circuit : lignes droites + virages en segments, deux voies
	local track = Instance.new("Model")
	track.Name = "Track"
	local tc = Layout.trackCenter(index)
	local width = Layout.TRACK_OUTER - Layout.TRACK_INNER
	local mid = (Layout.TRACK_OUTER + Layout.TRACK_INNER) / 2
	local asphalt = Color3.fromRGB(78, 80, 92)
	for _, side in { -1, 1 } do
		Scenery.texture(part(track, { Name = "Straight", Size = Vector3.new(Layout.TRACK_STRAIGHT, 0.3, width), CFrame = CFrame.new(tc + Vector3.new(0, 0.7, side * mid)),
			Color = asphalt, Material = Enum.Material.Asphalt }), asphalt, true)
		part(track, { Name = "Lane", Size = Vector3.new(Layout.TRACK_STRAIGHT, 0.05, 0.5), CFrame = CFrame.new(tc + Vector3.new(0, 0.87, side * mid)),
			Color = Color3.fromRGB(240, 240, 240), Material = Enum.Material.SmoothPlastic })
		local segments = 16
		for i = 0, segments - 1 do
			local a = side * math.pi / 2 + (i + 0.5) / segments * math.pi -- côté droit : -90..90, gauche : 90..270
			if side == 1 then
				a = math.pi / 2 + (i + 0.5) / segments * math.pi
			else
				a = -math.pi / 2 + (i + 0.5) / segments * math.pi
			end
			local cx = if side == 1 then -Layout.TRACK_STRAIGHT / 2 else Layout.TRACK_STRAIGHT / 2
			local pos = tc + Vector3.new(cx + math.cos(a) * mid, 0.7, math.sin(a) * mid)
			local len = 2 * math.pi * Layout.TRACK_OUTER / (segments * 2) + 0.6
			Scenery.texture(part(track, { Name = "Curve", Size = Vector3.new(width, 0.3, len),
				CFrame = CFrame.new(pos) * CFrame.Angles(0, -a, 0), Color = asphalt, Material = Enum.Material.Asphalt }), asphalt, true)
		end
	end
	part(track, { Name = "StartLine", Size = Vector3.new(1.5, 0.06, width), CFrame = CFrame.new(tc + Vector3.new(0, 0.88, -mid)),
		Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Neon })
	track.Parent = folder

	-- Garage (bâtiment) à l'arrière et machine d'amélioration du treuil à l'avant
	local garagePos = center + Vector3.new(0, 0, size / 2 - 11)
	part(folder, { Name = "Garage", Size = Vector3.new(34, 12, 14), CFrame = CFrame.new(garagePos + Vector3.new(0, 6.6, 0)),
		Color = Color3.fromRGB(245, 236, 214) })
	part(folder, { Name = "GarageRoof", Size = Vector3.new(37, 3, 17), CFrame = CFrame.new(garagePos + Vector3.new(0, 14.1, 0)), Color = Color3.fromRGB(226, 59, 59) })
	part(folder, { Name = "GarageDoor", Size = Vector3.new(24, 8, 0.4), CFrame = CFrame.new(garagePos + Vector3.new(0, 4.6, -7.1)),
		Color = Color3.fromRGB(255, 150, 30) })
	local garagePrompt = Instance.new("ProximityPrompt")
	garagePrompt.Name = "GaragePrompt"
	garagePrompt.ActionText = "Ouvrir le garage"
	garagePrompt.ObjectText = "Garage"
	garagePrompt.MaxActivationDistance = 14
	garagePrompt.RequiresLineOfSight = false
	garagePrompt.Parent = folder:FindFirstChild("GarageDoor")

	local winchPos = center + Vector3.new(-size / 2 + 12, 0, -size / 2 + 12)
	part(folder, { Name = "WinchStation", Size = Vector3.new(8, 5, 6), CFrame = CFrame.new(winchPos + Vector3.new(0, 3.1, 0)),
		Color = Color3.fromRGB(240, 170, 30), Material = Enum.Material.Metal })
	part(folder, { Name = "WinchDrum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 4, 4), CFrame = CFrame.new(winchPos + Vector3.new(0, 7.5, 0)),
		Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Metal })
	local winchPrompt = Instance.new("ProximityPrompt")
	winchPrompt.Name = "WinchPrompt"
	winchPrompt.ActionText = "Améliorer le treuil"
	winchPrompt.ObjectText = "Atelier"
	winchPrompt.MaxActivationDistance = 12
	winchPrompt.RequiresLineOfSight = false
	winchPrompt.Parent = folder:FindFirstChild("WinchStation")

	-- Podiums d'exposition au centre du circuit
	for i, x in { -18, 0, 18 } do
		local podium = part(folder, { Name = "Podium" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(if i == 2 then 2.4 else 1.6, 13, 13),
			CFrame = CFrame.new(tc + Vector3.new(x, if i == 2 then 1.8 else 1.4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = if i == 2 then Color3.fromRGB(255, 200, 40) else Color3.fromRGB(200, 200, 210), Material = Enum.Material.Metal })
		podium:SetAttribute("Slot", i)
	end

	local station = buildStation(folder, Layout.stationPosition(index), index)
	folder.Parent = parent

	return { index = index, center = center, folder = folder, owner = nil, spawn = spawn, sign = sign, station = station }
end

local function setSign(plot: Plot)
	local text = if plot.owner then ("Circuit de " .. plot.owner.DisplayName) else "Terrain libre"
	plot.sign.Text = text
	for _, g in (plot.sign.Parent :: Instance).Parent:GetChildren() do
		if g:IsA("SurfaceGui") then
			(g:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = text
		end
	end
	plot.folder:SetAttribute("OwnerId", if plot.owner then plot.owner.UserId else 0)
	plot.station:SetAttribute("OwnerId", if plot.owner then plot.owner.UserId else 0)
end

function PlotService.build(map: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Plots"
	table.clear(plots)
	for i = 1, Layout.PLOT_COUNT do
		table.insert(plots, buildPlot(folder, i))
	end
	folder.Parent = map
end

function PlotService.get(player: Player): Plot?
	for _, plot in plots do
		if plot.owner == player then
			return plot
		end
	end
	return nil
end

function PlotService.assign(player: Player): Plot?
	local existing = PlotService.get(player)
	if existing then
		return existing
	end
	for _, plot in plots do
		if not plot.owner then
			plot.owner = player
			setSign(plot)
			player.RespawnLocation = plot.spawn
			player:SetAttribute("Plot", plot.index)
			changed:Fire(player, plot)
			return plot
		end
	end
	warn("[PlotService] Plus de terrain libre pour", player.Name)
	return nil
end

function PlotService.release(player: Player)
	local plot = PlotService.get(player)
	if plot then
		plot.owner = nil
		setSign(plot)
		changed:Fire(player, nil)
	end
end

return PlotService
