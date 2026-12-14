--!strict
-- Génère la carte au lancement du serveur : sol, hub central, 5 casses avec quais de lancer,
-- tas d'épaves (cibles du crochet), portes à Force requise. Formes simples = placeholders.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared.Config.Zones)
local Layout = require(Shared.Config.Layout)
local Art = require(Shared.Config.Art)
local Scenery = require(script.Parent.Scenery)

-- Sol de chaque casse, en couleurs vives (style blocs)
local FIELD_TINT = {
	Color3.fromRGB(236, 196, 120),
	Color3.fromRGB(184, 190, 204),
	Color3.fromRGB(122, 206, 76),
	Color3.fromRGB(222, 214, 242),
	Color3.fromRGB(104, 84, 176),
}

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
		Color = Color3.fromRGB(120, 76, 38),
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
	Scenery.lighting()
end

local function buildHub(map: Folder)
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = map

	local plaza = part(hub, { Name = "Plaza", Size = Vector3.new(120, 1, 120), CFrame = CFrame.new(0, 0.5, 0) })
	Scenery.texture(plaza, Art.PATH, false, { Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right })
	local ring = part(hub, { Name = "PlazaRing", Size = Vector3.new(40, 1.1, 40), CFrame = CFrame.new(0, 0.55, 0) })
	Scenery.texture(ring, Color3.fromRGB(255, 214, 60))
	-- Haies, rochers et stands autour de la place
	for _, c in { Vector3.new(-56, 1, -56), Vector3.new(56, 1, -56), Vector3.new(-56, 1, 56), Vector3.new(56, 1, 56) } do
		Scenery.prop(hub, "Tree_Round", CFrame.new(c), 1.1)
		Scenery.prop(hub, "Bush", CFrame.new(c + Vector3.new(-c.X / 8, 0, 0)), 1)
		Scenery.prop(hub, "Bush", CFrame.new(c + Vector3.new(0, 0, -c.Z / 8)), 0.9)
	end
	Scenery.lights(hub, Vector3.new(-60, 16, -60), Vector3.new(60, 16, -60), 3, 3)
	Scenery.lights(hub, Vector3.new(-60, 16, 60), Vector3.new(60, 16, 60), 3, 3)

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
		local road = part(hub, {
			Name = "Road", Size = Vector3.new(16, 0.4, len), CFrame = CFrame.lookAt(mid, to), CanCollide = true,
		})
		Scenery.texture(road, Art.PATH)
	end
end

-- Un tas d'épaves = cible du crochet. Plus il est loin, plus il est lourd.
local function buildPile(parent: Instance, zone: Zones.Zone, position: Vector3, weight: number): Model
	local model = Instance.new("Model")
	model.Name = "Pile"
	local scale = 1 + (weight - 1) * 0.12
	local base = part(model, {
		Name = "Base", Size = Vector3.new(9 * scale, 0.6, 9 * scale), CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0)),
		Color = FIELD_TINT[zone.index]:Lerp(Color3.new(0, 0, 0), 0.3), Material = Enum.Material.SmoothPlastic, CanCollide = false,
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
	bb.MaxDistance = 220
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
			Scenery.randomTree(folder, spot(), 0.8, 1.1)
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
	local field = part(folder, {
		Name = "Field", Size = Vector3.new(MapBuilder.ZONE_WIDTH, 1, depth), CFrame = CFrame.new(cx, -0.45, fieldCenterZ),
	})
	Scenery.texture(field, FIELD_TINT[zone.index])

	-- Les côtés sont fermés par les crêtes d'herbe (Scenery) ; murs invisibles en plus, et le fond par la falaise.
	local half = MapBuilder.ZONE_WIDTH / 2
	for _, x in { cx - half, cx + half } do
		part(folder, { Name = "Fence", Size = Vector3.new(1, 14, depth + 46), CFrame = CFrame.new(x, 7, fieldCenterZ + 23), Transparency = 1 })
	end
	part(folder, { Name = "Fence", Size = Vector3.new(MapBuilder.ZONE_WIDTH, 14, 1), CFrame = CFrame.new(cx, 7, MapBuilder.FIELD_END_Z), Transparency = 1 })

	-- Mur arrière (barrière en bois) : on n'entre que par la porte
	local backZ = MapBuilder.DECK_BACK_Z + 16
	for _, side in { -1, 1 } do
		local w = half - 9
		part(folder, { Name = "BackWall", Size = Vector3.new(w, 12, 1), CFrame = CFrame.new(cx + side * (9 + w / 2), 6, backZ), Transparency = 1 })
		Scenery.fenceLine(folder, Vector3.new(cx + side * 9, 0, backZ), Vector3.new(cx + side * half, 0, backZ), 1.75)
	end
	for _, side in { -1, 1 } do -- piliers de la porte
		part(folder, { Name = "GatePost", Size = Vector3.new(3, 24, 3), CFrame = CFrame.new(cx + side * 10.5, 12, backZ), Color = Color3.fromRGB(142, 94, 48) })
	end

	-- Quai de lancer en bois
	local deckDepth = MapBuilder.DECK_BACK_Z - MapBuilder.DECK_FRONT_Z
	local deckCenterZ = (MapBuilder.DECK_BACK_Z + MapBuilder.DECK_FRONT_Z) / 2
	local deck = part(folder, {
		Name = "Deck", Size = Vector3.new(MapBuilder.ZONE_WIDTH, MapBuilder.DECK_HEIGHT, deckDepth),
		CFrame = CFrame.new(cx, MapBuilder.DECK_HEIGHT / 2, deckCenterZ),
	})
	Scenery.texture(deck, Art.WOOD, true, { Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back })
	part(folder, { Name = "DeckEdge", Size = Vector3.new(MapBuilder.ZONE_WIDTH, 0.3, 1.2),
		CFrame = CFrame.new(cx, MapBuilder.DECK_HEIGHT + 0.1, MapBuilder.DECK_FRONT_Z + 0.6), Color = Color3.fromRGB(255, 200, 30), Material = Enum.Material.Neon })
	Scenery.fenceLine(folder, Vector3.new(cx - half + 2, MapBuilder.DECK_HEIGHT, MapBuilder.DECK_FRONT_Z + 0.5), Vector3.new(cx - 80, MapBuilder.DECK_HEIGHT, MapBuilder.DECK_FRONT_Z + 0.5), 0.6)
	Scenery.fenceLine(folder, Vector3.new(cx + 80, MapBuilder.DECK_HEIGHT, MapBuilder.DECK_FRONT_Z + 0.5), Vector3.new(cx + half - 2, MapBuilder.DECK_HEIGHT, MapBuilder.DECK_FRONT_Z + 0.5), 0.6)
	-- Rampe d'accès depuis la route
	local ramp = part(folder, { Name = "Ramp", Size = Vector3.new(16, 1, 14),
		CFrame = CFrame.new(cx, 1.3, MapBuilder.DECK_BACK_Z + 6) * CFrame.Angles(math.rad(12), 0, 0) })
	Scenery.texture(ramp, Art.WOOD, true)
	Scenery.lights(folder, Vector3.new(cx - 10.5, 23.5, backZ), Vector3.new(cx + 10.5, 23.5, backZ), 2, 1.5)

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

-- Vallée : falaises en terrasses tout autour, crêtes d'herbe entre les casses, arbres et guirlandes.
local BOUNDS = { minX = -640, maxX = 640, minZ = -510, maxZ = 290 }

local function buildScenery(map: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"
	folder.Parent = map

	local w = BOUNDS.maxX - BOUNDS.minX
	local d = BOUNDS.maxZ - BOUNDS.minZ
	local cxm = (BOUNDS.minX + BOUNDS.maxX) / 2
	local czm = (BOUNDS.minZ + BOUNDS.maxZ) / 2
	-- Deux marches : basse (16) puis haute (40)
	for _, tier in { { t = 24, h = 34, o = 0 }, { t = 90, h = 84, o = 24 } } do
		local o, t, h = tier.o, tier.t, tier.h
		local full = w + 2 * (o + t)
		Scenery.grassBlock(folder, Vector3.new(cxm, h / 2, BOUNDS.minZ - o - t / 2), Vector3.new(full, h, t), true)
		Scenery.grassBlock(folder, Vector3.new(cxm, h / 2, BOUNDS.maxZ + o + t / 2), Vector3.new(full, h, t), true)
		Scenery.grassBlock(folder, Vector3.new(BOUNDS.minX - o - t / 2, h / 2, czm), Vector3.new(t, h, d + 2 * o), true)
		Scenery.grassBlock(folder, Vector3.new(BOUNDS.maxX + o + t / 2, h / 2, czm), Vector3.new(t, h, d + 2 * o), true)
		-- arbres sur chaque marche
		local y = h
		local step = if h > 50 then 30 else 40
		for x = BOUNDS.minX - o - t, BOUNDS.maxX + o + t, step do
			for _, z in { BOUNDS.minZ - o - t / 2, BOUNDS.maxZ + o + t / 2 } do
				Scenery.randomTree(folder, Vector3.new(x + random:NextNumber(-8, 8), y, z + random:NextNumber(-t / 4, t / 4)), 1.4, 2.1)
			end
		end
		for z = BOUNDS.minZ, BOUNDS.maxZ, step do
			for _, x in { BOUNDS.minX - o - t / 2, BOUNDS.maxX + o + t / 2 } do
				Scenery.randomTree(folder, Vector3.new(x + random:NextNumber(-t / 4, t / 4), y, z + random:NextNumber(-8, 8)), 1.4, 2.1)
			end
		end
	end
	-- Guirlande au-dessus des terrains (falaise sud)
	Scenery.lights(folder, Vector3.new(BOUNDS.minX, 36, BOUNDS.maxZ - 0.5), Vector3.new(BOUNDS.maxX, 36, BOUNDS.maxZ - 0.5), 4, 3)

	-- Crêtes entre les casses (et sur les bords extérieurs)
	local ridgeFront = Layout.DECK_BACK_Z + 16
	local ridgeLen = ridgeFront - BOUNDS.minZ
	local ridgeZ = (ridgeFront + BOUNDS.minZ) / 2
	local edges = {}
	for i = 1, Zones.count - 1 do
		local a = Layout.zoneCenterX(i) + Layout.ZONE_WIDTH / 2
		local b = Layout.zoneCenterX(i + 1) - Layout.ZONE_WIDTH / 2
		table.insert(edges, { a, b })
	end
	table.insert(edges, { BOUNDS.minX, Layout.zoneCenterX(1) - Layout.ZONE_WIDTH / 2 })
	table.insert(edges, { Layout.zoneCenterX(Zones.count) + Layout.ZONE_WIDTH / 2, BOUNDS.maxX })
	for _, e in edges do
		local x0, x1 = e[1], e[2]
		local h = 44
		Scenery.grassBlock(folder, Vector3.new((x0 + x1) / 2, h / 2, ridgeZ), Vector3.new(x1 - x0, h, ridgeLen), true)
		for z = ridgeFront - 10, BOUNDS.minZ + 10, -30 do
			Scenery.randomTree(folder, Vector3.new((x0 + x1) / 2 + random:NextNumber(-6, 6), h, z), 1.1, 1.6)
		end
		for _, x in { x0, x1 } do
			Scenery.lights(folder, Vector3.new(x, h + 3, ridgeFront), Vector3.new(x, h + 3, Layout.DECK_FRONT_Z - 160), 4, 2.5)
		end
	end

	-- Prairie du hub : arbres, buissons et rochers hors des chemins
	for _ = 1, 240 do
		local x = random:NextNumber(BOUNDS.minX + 10, BOUNDS.maxX - 10)
		local z = random:NextNumber(-40, 100)
		if math.abs(x) > 75 or z > 70 then
			local r = random:NextNumber()
			local pos = Vector3.new(x, 0, z)
			local spin = CFrame.Angles(0, math.rad(90 * random:NextInteger(0, 3)), 0)
			if r < 0.22 then
				Scenery.randomTree(folder, pos, 0.9, 1.3)
			elseif r < 0.45 then
				Scenery.prop(folder, "Flowers", CFrame.new(pos) * spin, random:NextNumber(0.9, 1.4))
			elseif r < 0.5 then
				Scenery.prop(folder, "Mushroom", CFrame.new(pos) * spin, random:NextNumber(0.8, 1.5))
			elseif r < 0.8 then
				Scenery.prop(folder, "Bush", CFrame.new(pos) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0), random:NextNumber(0.7, 1.2))
			else
				Scenery.prop(folder, "Rock", CFrame.new(pos) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0), random:NextNumber(0.6, 1.3))
			end
		end
	end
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

	local ground = part(map, {
		Name = "Ground", Size = Vector3.new(2048, 2, 2048), CFrame = CFrame.new(0, -1, -100),
	})
	Scenery.texture(ground, Art.GRASS)

	Scenery.loadKit()
	buildHub(map)
	buildScenery(map)
	table.clear(zonesInfo)
	for _, zone in Zones.list do
		table.insert(zonesInfo, buildZone(map, zone))
	end

	map.Parent = workspace
	return map
end

return MapBuilder
