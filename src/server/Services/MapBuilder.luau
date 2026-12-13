--!strict
-- Génère la carte au lancement du serveur : sol, hub central, 5 casses avec quais de lancer,
-- tas d'épaves (cibles du crochet), portes à Force requise. Formes simples = placeholders.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared.Config.Zones)
local Layout = require(Shared.Config.Layout)

local MapBuilder = {}

-- Géométrie (studs)
MapBuilder.ZONE_SPACING = Layout.ZONE_SPACING
MapBuilder.ZONE_WIDTH = Layout.ZONE_WIDTH
MapBuilder.DECK_FRONT_Z = Layout.DECK_FRONT_Z
MapBuilder.DECK_BACK_Z = Layout.DECK_BACK_Z
MapBuilder.DECK_HEIGHT = Layout.DECK_HEIGHT
MapBuilder.FIELD_END_Z = Layout.FIELD_END_Z
MapBuilder.PAD_RADIUS = Layout.PAD_RADIUS

export type ZoneInfo = {
	index: number,
	center: Vector3,
	pads: { Vector3 },
	piles: { Model },
	folder: Folder,
}

local zonesInfo: { ZoneInfo } = {}
MapBuilder.zones = zonesInfo

local random = Random.new(1337) -- carte identique à chaque lancement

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

local function sign(parent: Instance, cf: CFrame, size: Vector2, title: string, subtitle: string?, color: Color3): Part
	local board = part(parent, {
		Name = "Sign", Size = Vector3.new(size.X, size.Y, 0.6), CFrame = cf,
		Color = Color3.fromRGB(30, 30, 35), Material = Enum.Material.Metal,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = board
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, if subtitle then 0.6 else 1)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = color
		t.Text = title
		t.Parent = gui
		if subtitle then
			local s = t:Clone()
			s.Name = "Subtitle"
			s.Position = UDim2.fromScale(0, 0.6)
			s.Size = UDim2.fromScale(1, 0.38)
			s.TextColor3 = Color3.new(1, 1, 1)
			s.Text = subtitle
			s.Parent = gui
		end
	end
	return board
end

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.5
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(90, 90, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 150)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atm = Instance.new("Atmosphere")
		atm.Density = 0.25
		atm.Haze = 1
		atm.Color = Color3.fromRGB(200, 215, 235)
		atm.Decay = Color3.fromRGB(110, 130, 160)
		atm.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("Sky") then
		Instance.new("Sky").Parent = Lighting
	end
end

local function buildHub(map: Folder)
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = map

	part(hub, {
		Name = "Plaza", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 130, 130),
		CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(210, 210, 215), Material = Enum.Material.Concrete,
	})
	part(hub, {
		Name = "PlazaRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.1, 40, 40),
		CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.SmoothPlastic,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(0, 1.1, 20)
	spawn.Color = Color3.fromRGB(255, 120, 40)
	spawn.Material = Enum.Material.Neon
	spawn.Duration = 0
	spawn.Parent = hub

	-- Totem central : un gros crochet
	part(hub, { Name = "Pole", Size = Vector3.new(3, 26, 3), CFrame = CFrame.new(0, 13.5, -10), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Metal })
	part(hub, { Name = "HookTop", Size = Vector3.new(14, 2, 2), CFrame = CFrame.new(5.5, 26, -10), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Metal })
	part(hub, { Name = "HookLine", Size = Vector3.new(0.4, 8, 0.4), CFrame = CFrame.new(12, 22, -10), Color = Color3.fromRGB(30, 30, 30) })
	local hook = part(hub, {
		Name = "Hook", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.5, 5, 5),
		CFrame = CFrame.new(12, 17, -10), Color = Color3.fromRGB(255, 190, 30), Material = Enum.Material.Metal,
	})
	hook.CastShadow = true

	sign(hub, CFrame.new(0, 34, -10), Vector2.new(30, 8), "HOOK RNG", "Lance ton crochet. Attrape une voiture.", Color3.fromRGB(255, 200, 40))

	-- Routes vers chaque casse
	for i = 1, Zones.count do
		local x = (i - 3) * MapBuilder.ZONE_SPACING
		local from = Vector3.new(0, 0.3, -50)
		local to = Vector3.new(x, 0.3, MapBuilder.DECK_BACK_Z + 2)
		local mid = (from + to) / 2
		local len = (to - from).Magnitude
		part(hub, {
			Name = "Road", Size = Vector3.new(16, 0.4, len), CFrame = CFrame.lookAt(mid, to),
			Color = Color3.fromRGB(70, 70, 75), Material = Enum.Material.Asphalt, CanCollide = true,
		})
	end
end

-- Un tas d'épaves = cible du crochet. Plus il est loin, plus il est lourd.
local function buildPile(parent: Instance, zone: Zones.Zone, position: Vector3, weight: number): Model
	local model = Instance.new("Model")
	model.Name = "Pile"
	local scale = 1 + (weight - 1) * 0.12
	local base = part(model, {
		Name = "Base", Size = Vector3.new(9 * scale, 0.6, 9 * scale), CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0)),
		Color = zone.ground:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Ground, CanCollide = false,
	})
	model.PrimaryPart = base
	local layers = 1 + math.min(3, math.floor(weight / 3))
	local y = 0.6
	for i = 1, layers + 1 do
		local h = 1.6 * scale
		local tint = zone.accent:Lerp(Color3.fromRGB(90, 70, 60), random:NextNumber(0.3, 0.8))
		part(model, {
			Name = "Wreck", Size = Vector3.new(4.5 * scale, h, 8 * scale),
			CFrame = CFrame.new(position + Vector3.new(random:NextNumber(-1, 1), y + h / 2, random:NextNumber(-1, 1)))
				* CFrame.Angles(random:NextNumber(-0.12, 0.12), random:NextNumber(0, math.pi), random:NextNumber(-0.12, 0.12)),
			Color = tint, Material = Enum.Material.CorrodedMetal, CanCollide = false,
		})
		y += h * 0.85
	end
	local tire = part(model, {
		Name = "Tire", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4),
		CFrame = CFrame.new(position + Vector3.new(4 * scale, 1.2, 2)) * CFrame.Angles(0, random:NextNumber(0, 3), 0),
		Color = Color3.fromRGB(25, 25, 25), CanCollide = false,
	})
	tire.CastShadow = false

	-- Étiquette de poids, visible de loin
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(90, 30)
	bb.StudsOffsetWorldSpace = Vector3.new(0, y + 3, 0)
	bb.MaxDistance = 400
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.Parent = base
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	t.BackgroundTransparency = 0.3
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "Poids " .. weight
	t.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = t

	model:SetAttribute("Weight", weight)
	model:SetAttribute("Radius", 7 * scale)
	model:SetAttribute("Zone", zone.index)
	model.Parent = parent
	return model
end

local function buildProps(folder: Folder, zone: Zones.Zone, cx: number)
	local minX, maxX = cx - MapBuilder.ZONE_WIDTH / 2 + 8, cx + MapBuilder.ZONE_WIDTH / 2 - 8
	local function spot(): Vector3
		-- en bordure gauche / droite du terrain pour ne pas gêner les tirs
		local side = if random:NextNumber() < 0.5 then minX + random:NextNumber(0, 10) else maxX - random:NextNumber(0, 10)
		return Vector3.new(side, 0, random:NextNumber(MapBuilder.FIELD_END_Z + 10, MapBuilder.DECK_FRONT_Z - 15))
	end
	if zone.index == 1 then
		for _ = 1, 14 do
			local p = spot()
			for k = 0, random:NextInteger(2, 4) do
				part(folder, { Name = "Tire", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 3.4, 3.4),
					CFrame = CFrame.new(p + Vector3.new(0, 0.6 + k * 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
					Color = Color3.fromRGB(28, 28, 28) })
			end
		end
	elseif zone.index == 2 then
		local colors = { Color3.fromRGB(200, 60, 40), Color3.fromRGB(40, 110, 190), Color3.fromRGB(240, 170, 30), Color3.fromRGB(60, 150, 80) }
		for _ = 1, 12 do
			local p = spot()
			part(folder, { Name = "Container", Size = Vector3.new(8, 8, 20), CFrame = CFrame.new(p + Vector3.new(0, 4, 0)),
				Color = colors[random:NextInteger(1, #colors)], Material = Enum.Material.DiamondPlate })
		end
		part(folder, { Name = "CraneTower", Size = Vector3.new(4, 60, 4), CFrame = CFrame.new(minX + 4, 30, -300), Color = zone.accent, Material = Enum.Material.Metal })
		part(folder, { Name = "CraneArm", Size = Vector3.new(60, 3, 3), CFrame = CFrame.new(minX + 30, 58, -300), Color = zone.accent, Material = Enum.Material.Metal })
	elseif zone.index == 3 then
		for _ = 1, 18 do
			local p = spot()
			part(folder, { Name = "Trunk", Size = Vector3.new(2, 10, 2), CFrame = CFrame.new(p + Vector3.new(0, 5, 0)), Color = Color3.fromRGB(100, 70, 45), Material = Enum.Material.Wood })
			part(folder, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(11, 11, 11), CFrame = CFrame.new(p + Vector3.new(0, 12, 0)), Color = Color3.fromRGB(70, 130, 60), Material = Enum.Material.Grass })
		end
	elseif zone.index == 4 then
		for _ = 1, 10 do
			local p = spot()
			part(folder, { Name = "Building", Size = Vector3.new(14, random:NextNumber(20, 45), 14), CFrame = CFrame.new(p + Vector3.new(0, 15, 0)),
				Color = Color3.fromRGB(200, 205, 215), Material = Enum.Material.Glass, Transparency = 0.1 })
		end
		for z = MapBuilder.DECK_FRONT_Z - 30, MapBuilder.FIELD_END_Z + 20, -45 do
			for _, x in { minX, maxX } do
				part(folder, { Name = "Lamp", Size = Vector3.new(1, 16, 1), CFrame = CFrame.new(x, 8, z), Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Metal })
				local bulb = part(folder, { Name = "Bulb", Size = Vector3.new(2.5, 1, 2.5), CFrame = CFrame.new(x, 16.5, z), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon })
				local light = Instance.new("PointLight")
				light.Range = 30
				light.Brightness = 1.5
				light.Parent = bulb
			end
		end
	else
		for _ = 1, 16 do
			local p = spot()
			local h = random:NextNumber(14, 34)
			part(folder, { Name = "Pillar", Size = Vector3.new(3, h, 3), CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)), Color = Color3.fromRGB(40, 40, 60), Material = Enum.Material.Metal })
			part(folder, { Name = "Neon", Size = Vector3.new(3.4, 1, 3.4), CFrame = CFrame.new(p + Vector3.new(0, h - 2, 0)),
				Color = if random:NextNumber() < 0.5 then Color3.fromRGB(0, 230, 255) else Color3.fromRGB(255, 40, 200), Material = Enum.Material.Neon })
		end
	end
end

local function buildZone(map: Folder, zone: Zones.Zone): ZoneInfo
	local cx = Layout.zoneCenterX(zone.index)
	local folder = Instance.new("Folder")
	folder.Name = "Zone" .. zone.index
	folder:SetAttribute("Zone", zone.index)
	folder.Parent = map

	local depth = MapBuilder.DECK_FRONT_Z - MapBuilder.FIELD_END_Z
	local fieldCenterZ = (MapBuilder.DECK_FRONT_Z + MapBuilder.FIELD_END_Z) / 2
	part(folder, {
		Name = "Field", Size = Vector3.new(MapBuilder.ZONE_WIDTH, 1, depth), CFrame = CFrame.new(cx, -0.45, fieldCenterZ),
		Color = zone.ground, Material = zone.material,
	})

	-- Clôture
	local fenceColor = Color3.fromRGB(150, 150, 155)
	for _, x in { cx - MapBuilder.ZONE_WIDTH / 2, cx + MapBuilder.ZONE_WIDTH / 2 } do
		part(folder, { Name = "Fence", Size = Vector3.new(1, 12, depth + 46), CFrame = CFrame.new(x, 6, fieldCenterZ + 23),
			Color = fenceColor, Material = Enum.Material.DiamondPlate, Transparency = 0.35 })
	end
	-- Mur arrière : on n'entre que par la porte
	local backZ = MapBuilder.DECK_BACK_Z + 16
	local half = MapBuilder.ZONE_WIDTH / 2
	for _, side in { -1, 1 } do
		local w = half - 9
		part(folder, { Name = "BackWall", Size = Vector3.new(w, 12, 1), CFrame = CFrame.new(cx + side * (9 + w / 2), 6, backZ),
			Color = fenceColor, Material = Enum.Material.DiamondPlate, Transparency = 0.35 })
	end
	part(folder, { Name = "Fence", Size = Vector3.new(MapBuilder.ZONE_WIDTH, 8, 1), CFrame = CFrame.new(cx, 4, MapBuilder.FIELD_END_Z),
		Color = fenceColor, Material = Enum.Material.DiamondPlate, Transparency = 0.35 })

	-- Quai de lancer
	local deckDepth = MapBuilder.DECK_BACK_Z - MapBuilder.DECK_FRONT_Z
	local deckCenterZ = (MapBuilder.DECK_BACK_Z + MapBuilder.DECK_FRONT_Z) / 2
	part(folder, {
		Name = "Deck", Size = Vector3.new(MapBuilder.ZONE_WIDTH, MapBuilder.DECK_HEIGHT, deckDepth),
		CFrame = CFrame.new(cx, MapBuilder.DECK_HEIGHT / 2, deckCenterZ), Color = Color3.fromRGB(90, 90, 100), Material = Enum.Material.DiamondPlate,
	})
	part(folder, { Name = "DeckEdge", Size = Vector3.new(MapBuilder.ZONE_WIDTH, 0.3, 1.2),
		CFrame = CFrame.new(cx, MapBuilder.DECK_HEIGHT + 0.1, MapBuilder.DECK_FRONT_Z + 0.6), Color = Color3.fromRGB(255, 200, 30), Material = Enum.Material.Neon })
	-- Rampe d'accès depuis la route
	part(folder, { Name = "Ramp", Size = Vector3.new(16, 1, 14),
		CFrame = CFrame.new(cx, 1.3, MapBuilder.DECK_BACK_Z + 6) * CFrame.Angles(math.rad(12), 0, 0),
		Color = Color3.fromRGB(90, 90, 100), Material = Enum.Material.DiamondPlate })

	local pads = {}
	for k = 1, #Layout.PAD_OFFSETS do
		local pos = Layout.padPosition(zone.index, k)
		local pad = part(folder, {
			Name = "LaunchPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, MapBuilder.PAD_RADIUS * 2, MapBuilder.PAD_RADIUS * 2),
			CFrame = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = zone.accent, Material = Enum.Material.Neon, CanCollide = false, Transparency = 0.2,
		})
		pad:SetAttribute("Zone", zone.index)
		pad:SetAttribute("Pad", k)
		-- Treuil décoratif à l'arrière du pad
		part(folder, { Name = "Winch", Size = Vector3.new(4, 3, 3), CFrame = CFrame.new(pos + Vector3.new(0, 1.5, MapBuilder.PAD_RADIUS + 2)),
			Color = Color3.fromRGB(240, 170, 30), Material = Enum.Material.Metal })
		table.insert(pads, pos)
	end

	-- Porte à Force requise (ouverte côté client si la Force suffit ; le serveur vérifie aussi au lancer)
	local gate = part(folder, {
		Name = "Gate", Size = Vector3.new(18, 12, 1), CFrame = CFrame.new(cx, 6, MapBuilder.DECK_BACK_Z + 16),
		Color = Color3.fromRGB(255, 80, 60), Material = Enum.Material.ForceField, Transparency = 0.3,
		CanCollide = zone.force > 0,
	})
	gate:SetAttribute("Zone", zone.index)
	gate:SetAttribute("ForceRequired", zone.force)
	if zone.force <= 0 then
		gate.Transparency = 1
	end
	local subtitle = if zone.force > 0 then ("Force requise : " .. zone.force) else "Ouvert à tous"
	sign(folder, CFrame.new(cx, 17, MapBuilder.DECK_BACK_Z + 16), Vector2.new(26, 7), zone.name, subtitle, zone.accent)

	-- Tas d'épaves : 5 rangées par distance, plus lourds au fond
	local piles = {}
	local rows = 6
	for row = 1, rows do
		local z = MapBuilder.DECK_FRONT_Z - 30 - (row - 1) * 52
		local count = 4
		for c = 1, count do
			local x = cx - MapBuilder.ZONE_WIDTH / 2 + 25 + (c - 0.5) * ((MapBuilder.ZONE_WIDTH - 50) / count) + random:NextNumber(-8, 8)
			local pos = Vector3.new(x, 0, z + random:NextNumber(-10, 10))
			local weight = zone.pileWeights[row] or zone.pileWeights[#zone.pileWeights]
			table.insert(piles, buildPile(folder, zone, pos, weight))
		end
	end

	buildProps(folder, zone, cx)

	local info: ZoneInfo = { index = zone.index, center = Vector3.new(cx, 0, fieldCenterZ), pads = pads, piles = piles, folder = folder }
	return info
end

function MapBuilder.build(): Folder
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	-- Retire la plaque et le spawn par défaut du modèle Studio (au lancement seulement)
	for _, name in { "Baseplate", "SpawnLocation" } do
		local inst = workspace:FindFirstChild(name)
		if inst then
			inst:Destroy()
		end
	end

	setupLighting()

	local map = Instance.new("Folder")
	map.Name = "Map"

	part(map, {
		Name = "Ground", Size = Vector3.new(2400, 2, 2400), CFrame = CFrame.new(0, -1, -100),
		Color = Color3.fromRGB(110, 170, 80), Material = Enum.Material.Grass,
	})

	buildHub(map)
	table.clear(zonesInfo)
	for _, zone in Zones.list do
		table.insert(zonesInfo, buildZone(map, zone))
	end

	map.Parent = workspace
	return map
end

return MapBuilder
