--!strict
-- Générateur de la map de la phase 1 (îles flottantes dans le ciel). Tout est construit par
-- script à partir de WorldLayout et ZoneConfig : changer une zone ou une taille, c'est ici
-- et dans les configs, jamais à la main dans Studio.
--
-- Workspace.Map
--   Spawn          île d'accueil (point d'apparition, panneaux, fontaine)
--   MainAlley      zone de lancer + Zones/Zone1..6 (arche, route, trottoirs, décor du thème)
--   PlayerBases    Base1..8 (circuit, arrivée, parking, panneau du propriétaire)
--   TrainingArea   zone d'entraînement (décor, espace libre pour les futurs mini-jeux)
--   Bridges, Sky

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local WorldLayout = require(Shared.WorldLayout)

local Env = require(script.Parent.Env)

local WorldBuilder = {}

local C = Color3.fromRGB
local rng = Env.random
local GRASS = C(104, 200, 74)

local BASE_COLORS = {
	C(255, 90, 90), C(255, 160, 50), C(255, 215, 60), C(90, 210, 110),
	C(70, 190, 255), C(120, 110, 255), C(210, 100, 255), C(255, 110, 190),
}
WorldBuilder.BASE_COLORS = BASE_COLORS

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

------------------------------------------------------------------ ciel et lumière
local function buildSky(map: Instance)
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.6
	Lighting.Ambient = C(120, 120, 140)
	Lighting.OutdoorAmbient = C(150, 150, 170)
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") or c:IsA("ColorCorrectionEffect") or c:IsA("BloomEffect") or c:IsA("Sky") then
			c:Destroy()
		end
	end
	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.28
	atmo.Offset = 0.1
	atmo.Color = C(190, 220, 255)
	atmo.Decay = C(120, 160, 220)
	atmo.Glare = 0.2
	atmo.Haze = 1.2
	atmo.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.18
	cc.Contrast = 0.06
	cc.Brightness = 0.02
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.45
	clouds.Density = 0.5
	clouds.Parent = workspace.Terrain

	-- Mer de nuages sous les îles
	local sky = folder(map, "Sky")
	for _ = 1, 46 do
		local size = rng:NextNumber(70, 170)
		local pos = Vector3.new(rng:NextNumber(-900, 900), rng:NextNumber(-120, -90), rng:NextNumber(-1300, 700))
		local p = Env.deco(sky, Vector3.new(size * 1.6, size * 0.45, size), CFrame.new(pos), C(250, 252, 255), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		p.CastShadow = false
	end
end

------------------------------------------------------------------ île d'accueil
local function buildHub(map: Instance)
	local hub = folder(map, "Spawn")
	local size = WorldLayout.HUB_SIZE
	Env.island(hub, Vector3.zero, size, size, GRASS, 60)

	-- Place centrale et allées
	local plaza = Env.part(hub, Vector3.new(0.4, 46, 46), CFrame.new(0, 0.05, 10) * CFrame.Angles(0, 0, math.rad(90)), C(238, 222, 190), Enum.Material.Pavement, { Shape = Enum.PartType.Cylinder })
	plaza.Name = "Plaza"
	Env.part(hub, Vector3.new(16, 0.2, 60), CFrame.new(0, 0.1, -45), C(238, 222, 190), Enum.Material.Pavement)
	Env.part(hub, Vector3.new(16, 0.2, 50), CFrame.new(0, 0.1, 50), C(238, 222, 190), Enum.Material.Pavement)
	Env.part(hub, Vector3.new(60, 0.2, 16), CFrame.new(-45, 0.1, 10), C(238, 222, 190), Enum.Material.Pavement)
	Env.part(hub, Vector3.new(60, 0.2, 16), CFrame.new(45, 0.1, 10), C(238, 222, 190), Enum.Material.Pavement)
	Env.fountain(hub, CFrame.new(0, 0.2, 10), 1.3)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(0, 0.3, 36)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = hub

	-- Panneaux d'orientation
	Env.sign(hub, CFrame.new(0, 0, -22) * CFrame.Angles(0, math.pi, 0), "ALLÉE DES VOITURES", C(255, 140, 40), 20)
	Env.sign(hub, CFrame.lookAt(Vector3.new(-30, 0, -34), Vector3.new(-90, 0, -130)), "ENTRAÎNEMENT", C(90, 160, 255), 16)
	Env.sign(hub, CFrame.new(0, 0, 62), "BASES DES JOUEURS", C(90, 200, 110), 20)

	-- Arbres et bancs autour
	for _, p in { Vector3.new(-58, 0, -58), Vector3.new(58, 0, -58), Vector3.new(-58, 0, 58), Vector3.new(58, 0, 58), Vector3.new(-62, 0, -20), Vector3.new(62, 0, -20), Vector3.new(-62, 0, 40), Vector3.new(62, 0, 40) } do
		Env.tree(hub, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber() * 6, 0), rng:NextNumber(1.1, 1.5), if rng:NextNumber() < 0.3 then "blossom" else "round")
		Env.bush(hub, CFrame.new(p + Vector3.new(6, 0, 5)), 1)
	end
	for _, p in { Vector3.new(-20, 0, 34), Vector3.new(20, 0, 34), Vector3.new(-20, 0, -14), Vector3.new(20, 0, -14) } do
		Env.bench(hub, CFrame.lookAt(p, Vector3.new(0, 0, 10)) * CFrame.Angles(0, math.pi, 0))
	end
	for _, p in { Vector3.new(-12, 0, -40), Vector3.new(12, 0, -40), Vector3.new(-12, 0, -64), Vector3.new(12, 0, -64), Vector3.new(-12, 0, 58), Vector3.new(12, 0, 58) } do
		Env.lamp(hub, CFrame.new(p) * CFrame.Angles(0, if p.X > 0 then 0 else math.pi, 0))
	end
	for _ = 1, 14 do
		local p = Vector3.new(rng:NextNumber(-70, 70), 0, rng:NextNumber(-70, 70))
		if math.abs(p.X) > 24 and math.abs(p.Z - 10) > 24 then
			Env.flowers(hub, CFrame.new(p))
		end
	end
end

------------------------------------------------------------------ allée : décor par thème
type Strip = { side: number, zNear: number, zFar: number, folder: Instance, zone: ZoneConfig.Zone }

-- Points répartis dans une bande de décor (côté gauche ou droit de l'allée)
local function stripPoints(s: Strip, count: number, xMin: number, xMax: number): { Vector3 }
	local out = {}
	local len = s.zNear - s.zFar
	for i = 1, count do
		local z = s.zNear - 8 - (i - 0.5) * (len - 16) / count + rng:NextNumber(-3, 3)
		local x = s.side * rng:NextNumber(xMin, xMax)
		table.insert(out, Vector3.new(x, 0, z))
	end
	return out
end

local function faceRoad(p: Vector3): CFrame
	return CFrame.lookAt(p, Vector3.new(0, 0, p.Z))
end

local THEMES: { [string]: { ground: Color3, material: Enum.Material, walk: Color3, decorate: (Strip) -> () } } = {}

THEMES.meadow = {
	ground = C(110, 205, 76), material = Enum.Material.Grass, walk = C(235, 225, 205),
	decorate = function(s)
		for i, p in stripPoints(s, 7, 44, 64) do
			Env.tree(s.folder, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber() * 6, 0), rng:NextNumber(1.1, 1.6), if i % 3 == 0 then "pine" else "round")
		end
		for _, p in stripPoints(s, 8, 38, 68) do
			if rng:NextNumber() < 0.5 then
				Env.bush(s.folder, CFrame.new(p), rng:NextNumber(0.8, 1.3))
			else
				Env.flowers(s.folder, CFrame.new(p))
			end
		end
		for _, p in stripPoints(s, 3, 40, 60) do
			Env.rock(s.folder, CFrame.new(p), rng:NextNumber(0.8, 1.4))
		end
		Env.bench(s.folder, faceRoad(Vector3.new(s.side * 36, 0, (s.zNear + s.zFar) / 2)) * CFrame.Angles(0, math.pi, 0))
	end,
}

THEMES.city = {
	ground = C(150, 156, 168), material = Enum.Material.Concrete, walk = C(205, 208, 216),
	decorate = function(s)
		local colors = { C(255, 170, 120), C(130, 190, 255), C(255, 225, 140), C(170, 230, 170), C(230, 150, 200), C(200, 200, 215) }
		local z = s.zNear - 14
		while z > s.zFar + 12 do
			local h = rng:NextInteger(3, 6) * 6
			Env.building(s.folder, CFrame.new(s.side * 52, 0, z) * CFrame.Angles(0, if s.side > 0 then -math.pi / 2 else math.pi / 2, 0), h, colors[rng:NextInteger(1, #colors)])
			z -= 22
		end
		for _, p in stripPoints(s, 4, 38, 40) do
			Env.tree(s.folder, CFrame.new(p), 0.8, "round")
		end
		Env.bench(s.folder, faceRoad(Vector3.new(s.side * 36, 0, s.zNear - 40)) * CFrame.Angles(0, math.pi, 0))
	end,
}

THEMES.sport = {
	ground = C(96, 190, 80), material = Enum.Material.Grass, walk = C(220, 220, 228),
	decorate = function(s)
		-- Tribune
		local zMid = (s.zNear + s.zFar) / 2
		local stand = Env.model(s.folder, "Grandstand")
		for row = 0, 4 do
			local x = s.side * (42 + row * 4)
			Env.part(stand, Vector3.new(4, 1.5 + row * 1.6, 70), CFrame.new(x, (1.5 + row * 1.6) / 2, zMid), C(180, 185, 195), Enum.Material.Concrete)
			for k = 0, 13 do
				Env.deco(stand, Vector3.new(1.6, 1, 1.6), CFrame.new(x, 1.5 + row * 1.6 + 0.5, zMid - 32 + k * 5), if (k + row) % 2 == 0 then C(255, 120, 40) else C(255, 255, 255))
			end
		end
		Env.part(stand, Vector3.new(24, 1, 74), CFrame.new(s.side * 50, 13, zMid), C(255, 120, 40), nil, { CanCollide = false })
		for _, z in { zMid - 36, zMid + 36 } do
			Env.deco(stand, Vector3.new(1, 13, 1), CFrame.new(s.side * 62, 6.5, z), C(45, 48, 58))
		end
		for _, p in stripPoints(s, 4, 36, 40) do
			Env.tires(s.folder, CFrame.new(p))
		end
		Env.flag(s.folder, CFrame.new(s.side * 36, 0, s.zNear - 10))
		Env.flag(s.folder, CFrame.new(s.side * 36, 0, s.zFar + 10))
		-- Vibreurs rouge et blanc au bord de la route
		local n = math.floor((s.zNear - s.zFar) / 4)
		for i = 0, n - 1 do
			Env.deco(s.folder, Vector3.new(1.6, 0.3, 4), CFrame.new(s.side * 21.4, 0.25, s.zNear - 2 - i * 4), if i % 2 == 0 then C(230, 50, 50) else C(255, 255, 255))
		end
	end,
}

THEMES.neon = {
	ground = C(38, 36, 58), material = Enum.Material.Slate, walk = C(60, 58, 84),
	decorate = function(s)
		local neon = { C(255, 70, 200), C(80, 230, 255), C(190, 90, 255) }
		local z = s.zNear - 16
		while z > s.zFar + 12 do
			local h = rng:NextInteger(4, 8) * 6
			Env.building(s.folder, CFrame.new(s.side * 54, 0, z) * CFrame.Angles(0, if s.side > 0 then -math.pi / 2 else math.pi / 2, 0), h, C(40, 38, 64), neon[rng:NextInteger(1, 3)])
			z -= 24
		end
		for i, p in stripPoints(s, 5, 37, 40) do
			Env.tree(s.folder, CFrame.new(p), 1, "palm")
			Env.deco(s.folder, Vector3.new(0.6, 14, 0.6), CFrame.new(p + Vector3.new(s.side * 3, 7, 0)), neon[1 + i % 3], Enum.Material.Neon)
		end
		Env.deco(s.folder, Vector3.new(0.6, 0.3, s.zNear - s.zFar), CFrame.new(s.side * 32.3, 0.8, (s.zNear + s.zFar) / 2), neon[if s.side > 0 then 1 else 2], Enum.Material.Neon)
	end,
}

THEMES.luxury = {
	ground = C(236, 232, 222), material = Enum.Material.Marble, walk = C(250, 246, 236),
	decorate = function(s)
		local zMid = (s.zNear + s.zFar) / 2
		Env.fountain(s.folder, CFrame.new(s.side * 52, 0, zMid), 1.4)
		for _, dz in { -46, -24, 24, 46 } do
			Env.tree(s.folder, CFrame.new(s.side * 40, 0, zMid + dz), 1.15, "palm")
			Env.hedge(s.folder, CFrame.new(s.side * 52, 0, zMid + dz) * CFrame.Angles(0, math.pi / 2, 0), 10)
		end
		for _, dz in { -60, -12, 12, 60 } do
			local p = Vector3.new(s.side * 64, 0, zMid + dz)
			Env.part(s.folder, Vector3.new(3, 10, 3), CFrame.new(p + Vector3.new(0, 5, 0)), C(250, 246, 236), Enum.Material.Marble)
			Env.deco(s.folder, Vector3.new(2.4, 2.4, 2.4), CFrame.new(p + Vector3.new(0, 11.4, 0)), C(255, 205, 70), Enum.Material.Neon, Enum.PartType.Ball)
		end
		Env.deco(s.folder, Vector3.new(0.5, 0.25, s.zNear - s.zFar), CFrame.new(s.side * 32.2, 0.75, zMid), C(255, 205, 70), Enum.Material.Metal)
	end,
}

THEMES.secret = {
	ground = C(46, 30, 70), material = Enum.Material.Slate, walk = C(70, 52, 100),
	decorate = function(s)
		local colors = { C(180, 110, 255), C(60, 255, 210), C(255, 90, 220) }
		for i, p in stripPoints(s, 8, 38, 66) do
			Env.crystal(s.folder, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber() * 6, 0), rng:NextNumber(0.9, 1.8), colors[1 + i % 3])
		end
		for _ = 1, 4 do
			local p = Vector3.new(s.side * rng:NextNumber(40, 66), rng:NextNumber(14, 30), rng:NextNumber(s.zFar + 10, s.zNear - 10))
			Env.deco(s.folder, Vector3.new(6, 4, 5), CFrame.new(p) * CFrame.Angles(rng:NextNumber(), rng:NextNumber(), 0), C(70, 52, 100), Enum.Material.Slate)
		end
	end,
}

------------------------------------------------------------------ allée
local function buildLaunchZone(alley: Instance)
	local launch = folder(alley, "LaunchZone")
	local r = WorldLayout.LAUNCH_ZONE
	local cz = (r.minZ + r.maxZ) / 2
	local floor = Env.part(launch, Vector3.new(r.maxX - r.minX, 0.4, r.maxZ - r.minZ), CFrame.new(0, 0.2, cz), C(255, 196, 60), Enum.Material.DiamondPlate)
	floor.Name = "LaunchPad"
	-- Bandes de danger sur les bords
	local n = 16
	for i = 0, n - 1 do
		local x = r.minX + (i + 0.5) * (r.maxX - r.minX) / n
		Env.deco(launch, Vector3.new((r.maxX - r.minX) / n, 0.45, 2), CFrame.new(x, 0.25, r.maxZ - 1) * CFrame.Angles(0, 0, 0), if i % 2 == 0 then C(30, 30, 36) else C(255, 210, 50))
	end
	-- Ligne de lancer lumineuse
	Env.deco(launch, Vector3.new(r.maxX - r.minX, 0.5, 0.8), CFrame.new(0, 0.3, WorldLayout.LAUNCH_Z), C(255, 255, 255), Enum.Material.Neon)
	-- Vitre de sécurité au bout de la zone de lancer (empêche d'entrer dans l'allée)
	local glass = Env.part(launch, Vector3.new(WorldLayout.ALLEY_HALF * 2, 9, 0.6), CFrame.new(0, 4.5, WorldLayout.LAUNCH_Z - 3.5), C(200, 235, 255), Enum.Material.Glass, { Transparency = 0.75, CanQuery = false })
	glass.Name = "SafetyGlass"
	Env.deco(launch, Vector3.new(WorldLayout.ALLEY_HALF * 2, 0.5, 0.8), CFrame.new(0, 9.2, WorldLayout.LAUNCH_Z - 3.5), C(255, 196, 60), Enum.Material.Metal)
	-- Treuils de chaque côté (décor)
	for _, x in { -25, 25 } do
		local w = Env.model(launch, "Winch")
		Env.part(w, Vector3.new(6, 2, 6), CFrame.new(x, 1, -100), C(60, 64, 78), Enum.Material.Metal)
		Env.part(w, Vector3.new(5, 4.4, 4.4), CFrame.new(x, 4.2, -100) * CFrame.Angles(0, 0, math.rad(90)), C(255, 196, 60), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
		Env.deco(w, Vector3.new(5.2, 3.4, 3.4), CFrame.new(x, 4.2, -100) * CFrame.Angles(0, 0, math.rad(90)), C(45, 45, 50), Enum.Material.Metal, Enum.PartType.Cylinder)
		Env.deco(w, Vector3.new(0.6, 4, 0.6), CFrame.new(x - 2.8, 3, -100), C(60, 64, 78), Enum.Material.Metal)
		Env.deco(w, Vector3.new(0.6, 4, 0.6), CFrame.new(x + 2.8, 3, -100), C(60, 64, 78), Enum.Material.Metal)
	end
	local board = Env.sign(launch, CFrame.new(0, 0, -93) * CFrame.Angles(0, math.pi, 0), "ZONE DE LANCER", C(255, 140, 40), 22)
	board.Name = "LaunchSign"
	Env.lamp(launch, CFrame.new(-31, 0, -95) * CFrame.Angles(0, math.pi, 0), C(255, 220, 150))
	Env.lamp(launch, CFrame.new(31, 0, -95), C(255, 220, 150))
end

local function rarityLine(zone: ZoneConfig.Zone): string
	local parts = {}
	for _, r in RarityConfig.list do
		if zone.odds[r.id] then
			table.insert(parts, string.format("%s %g%%", r.name, zone.odds[r.id]))
		end
	end
	return table.concat(parts, "  ·  ")
end

local function buildZone(zonesFolder: Instance, zone: ZoneConfig.Zone)
	local f = folder(zonesFolder, "Zone" .. zone.index)
	f:SetAttribute("ZoneId", zone.id)
	local theme = THEMES[zone.theme] or THEMES.meadow
	local zNear, zFar = WorldLayout.zoneSpan(zone.index)
	-- La 1re zone commence juste après la vitre ; la dernière se prolonge jusqu'au bout de l'allée
	if zone.index == 1 then
		zNear = WorldLayout.LAUNCH_Z
	end
	if zone.index == ZoneConfig.count then
		zFar = WorldLayout.ALLEY_END_Z
	end
	local len = zNear - zFar
	local zMid = (zNear + zFar) / 2
	local half = WorldLayout.ALLEY_HALF

	Env.island(f, Vector3.new(0, 0, zMid), half * 2, len, theme.ground, 50 + zone.index * 4, theme.material)
	-- Route, lignes, trottoirs
	local road = Env.part(f, Vector3.new(WorldLayout.ROAD_HALF * 2, 0.2, len), CFrame.new(0, 0.1, zMid), C(58, 60, 70), Enum.Material.Asphalt)
	road.Name = "Road"
	local dashes = math.floor(len / 12)
	for i = 0, dashes - 1 do
		Env.deco(f, Vector3.new(0.6, 0.22, 6), CFrame.new(0, 0.12, zNear - 6 - i * 12), C(255, 230, 120))
	end
	for _, x in { -WorldLayout.ROAD_HALF + 1, WorldLayout.ROAD_HALF - 1 } do
		Env.deco(f, Vector3.new(0.5, 0.22, len), CFrame.new(x, 0.12, zMid), C(245, 245, 245))
	end
	for _, side in { -1, 1 } do
		local x = side * (WorldLayout.ROAD_HALF + WorldLayout.WALK_HALF) / 2
		Env.part(f, Vector3.new(WorldLayout.WALK_HALF - WorldLayout.ROAD_HALF, 0.6, len), CFrame.new(x, 0.3, zMid), theme.walk, Enum.Material.Concrete)
		-- Bord de l'île : barrière
		Env.barrier(f, CFrame.new(side * (half - 1), 0, zMid) * CFrame.Angles(0, math.pi / 2, 0), len - 2)
	end
	-- Lampadaires (éclairage qui s'intensifie avec la distance)
	local light = zone.color:Lerp(Color3.new(1, 1, 1), 0.45)
	local step = 30
	local count = math.floor(len / step)
	for i = 0, count - 1 do
		local z = zNear - 15 - i * step
		Env.lamp(f, CFrame.new(-30.5, 0.6, z) * CFrame.Angles(0, math.pi, 0), light, 1 + zone.index * 0.35)
		Env.lamp(f, CFrame.new(30.5, 0.6, z), light, 1 + zone.index * 0.35)
	end
	-- Décor du thème des deux côtés
	for _, side in { -1, 1 } do
		theme.decorate({ side = side, zNear = zNear, zFar = zFar, folder = f, zone = zone })
	end
	-- Arche d'entrée de zone
	local zArch = WorldLayout.zoneSpan(zone.index)
	local arch = Env.arch(f, CFrame.new(0, 0, zArch), zone.color, string.format("%d · %s", zone.index, (string.upper(zone.name):gsub("é", "É"):gsub("è", "È"):gsub("ê", "Ê"):gsub("à", "À"))), rarityLine(zone))
	arch:SetAttribute("Zone", zone.index)
	-- Repère au sol de la distance
	local mark = Env.part(f, Vector3.new(30, 0.24, 3), CFrame.new(0, 0.13, zArch), zone.color, Enum.Material.Neon, { CanCollide = false, CanQuery = false })
	mark.Name = "ZoneLine"
	-- Dernière zone : grand portail de fin
	if zone.index == ZoneConfig.count then
		local endCf = CFrame.new(0, 0, zFar + 12)
		Env.crystal(f, endCf * CFrame.new(-26, 0, 0), 2.4, C(60, 255, 210))
		Env.crystal(f, endCf * CFrame.new(26, 0, 0), 2.4, C(255, 90, 220))
		local portal = Env.deco(f, Vector3.new(1, 34, 34), endCf * CFrame.new(0, 19, 0) * CFrame.Angles(0, math.rad(90), 0), C(170, 90, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
		portal.Transparency = 0.35
		portal.Name = "EndPortal"
	end
	return f
end

local function buildAlley(map: Instance): Folder
	local alley = folder(map, "MainAlley")
	buildLaunchZone(alley)
	-- Sol entre l'île d'accueil et la ligne de lancer
	local startLen = WorldLayout.ALLEY_START_Z - WorldLayout.LAUNCH_Z
	Env.island(alley, Vector3.new(0, 0, (WorldLayout.ALLEY_START_Z + WorldLayout.LAUNCH_Z) / 2), WorldLayout.ALLEY_HALF * 2, startLen, GRASS, 40)
	for _, side in { -1, 1 } do
		Env.barrier(alley, CFrame.new(side * (WorldLayout.ALLEY_HALF - 1), 0, (WorldLayout.ALLEY_START_Z + WorldLayout.LAUNCH_Z) / 2) * CFrame.Angles(0, math.pi / 2, 0), startLen - 4)
		Env.tree(alley, CFrame.new(side * 52, 0, -100), 1.3, "round")
		Env.bush(alley, CFrame.new(side * 42, 0, -112), 1.2)
	end
	local zones = folder(alley, "Zones")
	for _, zone in ZoneConfig.list do
		buildZone(zones, zone)
	end
	return alley
end

------------------------------------------------------------------ bases
local function trackSegments(parent: Instance, cf: CFrame)
	local center = WorldLayout.TRACK_CENTER
	local straight = WorldLayout.TRACK_STRAIGHT
	local radius = WorldLayout.TRACK_RADIUS
	local width = WorldLayout.TRACK_WIDTH
	local asphalt = C(64, 66, 78)
	for _, z in { -radius, radius } do
		Env.part(parent, Vector3.new(straight, 0.3, width), cf * CFrame.new(center + Vector3.new(0, 0.15, z)), asphalt, Enum.Material.Asphalt).Name = "Track"
		Env.deco(parent, Vector3.new(straight, 0.32, 0.4), cf * CFrame.new(center + Vector3.new(0, 0.16, z + width / 2 - 0.4)), C(255, 255, 255))
		Env.deco(parent, Vector3.new(straight, 0.32, 0.4), cf * CFrame.new(center + Vector3.new(0, 0.16, z - width / 2 + 0.4)), C(255, 255, 255))
	end
	local segs = 14
	for _, side in { -1, 1 } do
		local cx = side * straight / 2
		for i = 0, segs - 1 do
			local a0 = -math.pi / 2 + i / segs * math.pi
			local a1 = -math.pi / 2 + (i + 1) / segs * math.pi
			local am = (a0 + a1) / 2
			local p = Vector3.new(cx + side * math.cos(am) * radius, 0.15, math.sin(am) * radius)
			local arcLen = (radius + width / 2) * math.pi / segs + 0.6
			local dir = Vector3.new(-side * math.sin(am), 0, math.cos(am))
			local segCf = cf * CFrame.lookAt(center + p, center + p + dir)
			Env.part(parent, Vector3.new(width, 0.3, arcLen), segCf, asphalt, Enum.Material.Asphalt).Name = "Track"
			-- Vibreur extérieur rouge et blanc
			Env.deco(parent, Vector3.new(1.2, 0.34, arcLen), segCf * CFrame.new(-side * (width / 2 + 0.6), 0.02, 0), if i % 2 == 0 then C(230, 50, 50) else C(255, 255, 255))
		end
	end
	-- Ligne de départ en damier
	for i = 0, 6 do
		for j = 0, 1 do
			Env.deco(parent, Vector3.new(1, 0.34, 2), cf * CFrame.new(center + Vector3.new(j * 1 - 0.5, 0.17, -radius - width / 2 + 1 + i * 2)), if (i + j) % 2 == 0 then C(255, 255, 255) else C(30, 30, 36))
		end
	end
end

local function buildBase(parent: Instance, index: number): Model
	local cf = WorldLayout.baseCFrame(index)
	local color = BASE_COLORS[index]
	local base = Instance.new("Model")
	base.Name = "Base" .. index
	base:SetAttribute("Index", index)
	base:SetAttribute("Owner", 0)
	base:SetAttribute("Pivot", cf)
	base.WorldPivot = cf
	base.Parent = parent
	local static = folder(base, "Static")
	folder(base, "Cars")
	local size = WorldLayout.BASE_SIZE
	local half = size / 2

	local floor = Env.island(static, cf.Position, size, size, GRASS, 55)
	floor.CFrame = cf * CFrame.new(0, -2, 0)
	-- Les morceaux de l'île sont alignés sur les axes du monde : on les tourne avec la base
	for _, p in static:GetChildren() do
		if p:IsA("BasePart") and p ~= floor then
			local rel = CFrame.new(cf.Position):ToObjectSpace(p.CFrame)
			p.CFrame = cf * rel
		end
	end

	-- Haies autour, ouverture à l'avant
	for _, side in { -1, 1 } do
		Env.hedge(static, cf * CFrame.new(side * (half - 2), 0, 0) * CFrame.Angles(0, math.pi / 2, 0), size - 4)
		Env.hedge(static, cf * CFrame.new(side * (half + 12) / 2, 0, -half + 2), half - 12)
	end
	Env.hedge(static, cf * CFrame.new(0, 0, half - 2), size - 4)
	for _, side in { -1, 1 } do
		local gate = cf * CFrame.new(side * 12, 0, -half + 2)
		Env.part(static, Vector3.new(3, 9, 3), gate * CFrame.new(0, 4.5, 0), color)
		Env.deco(static, Vector3.new(3.4, 1, 3.4), gate * CFrame.new(0, 9.5, 0), C(255, 255, 255), Enum.Material.Neon)
	end

	-- Panneau du propriétaire, face à l'île d'accueil
	local sign = Env.sign(static, cf * CFrame.new(0, 3, -half + 6) * CFrame.Angles(0, math.pi, 0), "Base libre", color, 26)
	sign.Name = "OwnerSign"
	sign.Size = Vector3.new(26, 5, 0.6)
	local label = sign:FindFirstChildWhichIsA("SurfaceGui")
	if label then
		label.Name = "OwnerGui"
	end

	-- Zone d'arrivée
	local arrival = cf * CFrame.new(WorldLayout.ARRIVAL)
	local pad = Env.part(static, Vector3.new(0.4, 22, 22), arrival * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), C(240, 240, 248), Enum.Material.Concrete, { Shape = Enum.PartType.Cylinder })
	pad.Name = "ArrivalPad"
	Env.deco(static, Vector3.new(0.45, 23, 23), arrival * CFrame.new(0, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, Enum.PartType.Cylinder)
	local arrivalSign = Env.sign(static, arrival * CFrame.new(-16, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), "ARRIVÉE", C(52, 56, 70), 10)
	arrivalSign.Name = "ArrivalSign"

	-- Circuit
	trackSegments(static, cf)

	-- Espace central : îlot, podium et drapeau
	local center = cf * CFrame.new(WorldLayout.TRACK_CENTER)
	Env.part(static, Vector3.new(WorldLayout.TRACK_STRAIGHT, 0.4, 2 * (WorldLayout.TRACK_RADIUS - WorldLayout.TRACK_WIDTH / 2) - 2), center * CFrame.new(0, 0.2, 0), C(120, 214, 86), Enum.Material.Grass)
	Env.part(static, Vector3.new(1.2, 18, 18), center * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	Env.deco(static, Vector3.new(1.3, 14, 14), center * CFrame.new(0, 0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), C(255, 255, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
	Env.flag(static, center * CFrame.new(-24, 0.4, 0))
	Env.flag(static, center * CFrame.new(24, 0.4, 0))
	for _, x in { -14, 14 } do
		Env.bush(static, center * CFrame.new(x, 0.4, -10), 1)
		Env.bush(static, center * CFrame.new(x, 0.4, 10), 1)
	end

	-- Parking le long du fond
	for slot = 1, 10 do
		local p = cf * WorldLayout.parkingLocal(slot)
		Env.deco(static, Vector3.new(0.4, 0.22, 14), p * CFrame.new(-6.4, -0.5, 0), C(255, 255, 255))
		if slot == 10 then
			Env.deco(static, Vector3.new(0.4, 0.22, 14), p * CFrame.new(6.4, -0.5, 0), C(255, 255, 255))
		end
	end
	Env.part(static, Vector3.new(134, 0.2, 16), cf * CFrame.new(0, 0.1, 66), C(80, 82, 94), Enum.Material.Asphalt)

	-- Décor dans les coins
	for _, p in { Vector3.new(-66, 0, -66), Vector3.new(66, 0, -66), Vector3.new(-70, 0, -32), Vector3.new(70, 0, -32), Vector3.new(-70, 0, 40), Vector3.new(70, 0, 40) } do
		Env.tree(static, cf * CFrame.new(p) * CFrame.Angles(0, rng:NextNumber() * 6, 0), rng:NextNumber(1, 1.3), "round")
	end
	for _, p in { Vector3.new(-40, 0, -64), Vector3.new(40, 0, -64) } do
		Env.lamp(static, cf * CFrame.new(p) * CFrame.Angles(0, if p.X > 0 then 0 else math.pi, 0), color:Lerp(Color3.new(1, 1, 1), 0.5))
	end
	return base
end

------------------------------------------------------------------ zone d'entraînement
local function buildTraining(map: Instance)
	local area = folder(map, "TrainingArea")
	local center = WorldLayout.TRAINING_CENTER
	local size = WorldLayout.TRAINING_SIZE
	Env.island(area, center, size, size, C(120, 205, 90), 55)
	local cf = CFrame.lookAt(center, Vector3.new(-70, 0, -70))

	-- Atelier de tir à la corde : deux plateformes et une corde
	local tug = folder(area, "TugOfWar")
	for _, side in { -1, 1 } do
		local p = cf * CFrame.new(side * 18, 0, -20)
		Env.part(tug, Vector3.new(12, 1.4, 12), p * CFrame.new(0, 0.7, 0), if side < 0 then C(255, 110, 90) else C(90, 160, 255), Enum.Material.SmoothPlastic)
		Env.part(tug, Vector3.new(1.2, 7, 1.2), p * CFrame.new(-side * 5, 3.5, 0), C(130, 86, 50), Enum.Material.Wood)
	end
	local rope = Env.deco(tug, Vector3.new(26, 0.6, 0.6), cf * CFrame.new(0, 3.6, -20) * CFrame.Angles(0, 0, math.rad(90)), C(220, 180, 110), Enum.Material.Fabric, Enum.PartType.Cylinder)
	rope.Size = Vector3.new(0.6, 26, 0.6)
	rope.CFrame = cf * CFrame.new(0, 3.6, -20) * CFrame.Angles(0, 0, math.rad(90))
	Env.deco(tug, Vector3.new(1, 1.4, 1.4), cf * CFrame.new(0, 3.6, -20), C(230, 50, 50), Enum.Material.Fabric)
	Env.sign(area, cf * CFrame.new(0, 0, -34) * CFrame.Angles(0, math.pi, 0), "TIR À LA CORDE", C(255, 140, 40), 18)

	-- Poids et haltères
	for i = 0, 3 do
		local p = cf * CFrame.new(-40 + i * 6, 0, 10)
		Env.deco(area, Vector3.new(4, 0.4, 0.4), p * CFrame.new(0, 2, 0), C(70, 70, 80), Enum.Material.Metal)
		for _, x in { -1.8, 1.8 } do
			Env.deco(area, Vector3.new(0.6, 2.4 + i * 0.4, 2.4 + i * 0.4), p * CFrame.new(x, 2, 0) * CFrame.Angles(0, 0, 0), C(40, 40, 48), Enum.Material.Metal, Enum.PartType.Cylinder)
		end
		Env.deco(area, Vector3.new(0.4, 2, 0.4), p * CFrame.new(-2.6, 1, 0), C(90, 90, 100), Enum.Material.Metal)
		Env.deco(area, Vector3.new(0.4, 2, 0.4), p * CFrame.new(2.6, 1, 0), C(90, 90, 100), Enum.Material.Metal)
	end
	-- Sacs de sable
	for i = 0, 5 do
		Env.deco(area, Vector3.new(3, 1.4, 2), cf * CFrame.new(32 + (i % 3) * 3.2, 0.7 + math.floor(i / 3) * 1.4, 10), C(210, 180, 120), Enum.Material.Fabric)
	end
	Env.sign(area, cf * CFrame.new(-31, 0, 22) * CFrame.Angles(0, math.pi, 0), "Bientôt : entraîne ta FORCE ici", C(90, 160, 255), 22)
	Env.sign(area, cf * CFrame.new(34, 0, 22) * CFrame.Angles(0, math.pi, 0), "Plus de Force = crochet plus loin", C(90, 200, 110), 22)

	-- Espace libre pour les futurs mini-jeux (marquage au sol)
	local free = cf * CFrame.new(0, 0, 40)
	Env.part(area, Vector3.new(70, 0.2, 30), free * CFrame.new(0, 0.1, 0), C(150, 222, 120), Enum.Material.Grass).Name = "MinigameSpace"
	for i = 0, 13 do
		Env.deco(area, Vector3.new(3, 0.24, 0.5), free * CFrame.new(-33 + i * 5, 0.12, -15), C(255, 255, 255))
		Env.deco(area, Vector3.new(3, 0.24, 0.5), free * CFrame.new(-33 + i * 5, 0.12, 15), C(255, 255, 255))
	end
	Env.sign(area, free * CFrame.new(0, 0, 18) * CFrame.Angles(0, math.pi, 0), "ESPACE MINI-JEUX (bientôt)", C(150, 90, 255), 24)

	for _, p in { Vector3.new(-56, 0, -56), Vector3.new(56, 0, -56), Vector3.new(-56, 0, 56), Vector3.new(56, 0, 56) } do
		Env.tree(area, cf * CFrame.new(p), 1.2, "pine")
	end
	Env.lamp(area, cf * CFrame.new(-12, 0, -46) * CFrame.Angles(0, math.pi, 0))
	Env.lamp(area, cf * CFrame.new(12, 0, -46))
end

------------------------------------------------------------------ passerelles
local function hubEdge(dir: Vector3): Vector3
	local half = WorldLayout.HUB_SIZE / 2
	local t = half / math.max(math.abs(dir.X), math.abs(dir.Z))
	return dir * (t - 1)
end

local function buildBridges(map: Instance)
	local bridges = folder(map, "Bridges")
	for i = 1, #WorldLayout.BASE_ANGLES do
		local cf = WorldLayout.baseCFrame(i)
		local dir = Vector3.new(cf.Position.X, 0, cf.Position.Z).Unit
		local a = hubEdge(dir)
		local b = (cf * CFrame.new(0, 0, -WorldLayout.BASE_SIZE / 2 + 1)).Position
		Env.bridge(bridges, a, Vector3.new(b.X, 0, b.Z), 16)
	end
	-- Vers la zone d'entraînement
	local t = WorldLayout.TRAINING_CENTER
	local edge = t + (Vector3.new(-70, 0, -70) - t).Unit * (WorldLayout.TRAINING_SIZE / 2 - 2)
	Env.bridge(bridges, Vector3.new(-72, 0, -72), edge, 14)
end

------------------------------------------------------------------ construction
function WorldBuilder.build(): Folder
	local existing = workspace:FindFirstChild("Map")
	if existing then
		existing:Destroy()
	end
	-- Restes du modèle de place par défaut : pas de sol gris sous les îles
	for _, name in { "Baseplate", "Cube", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old and old:IsA("BasePart") then
			old:Destroy()
		end
	end
	Env.loadKit()
	local map = Instance.new("Folder")
	map.Name = "Map"
	buildSky(map)
	buildHub(map)
	WorldBuilder.alley = buildAlley(map)
	local bases = folder(map, "PlayerBases")
	WorldBuilder.bases = {}
	for i = 1, #WorldLayout.BASE_ANGLES do
		WorldBuilder.bases[i] = buildBase(bases, i)
	end
	buildTraining(map)
	buildBridges(map)
	map.Parent = workspace
	WorldBuilder.map = map
	return map
end

return WorldBuilder
