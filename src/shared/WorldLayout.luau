--!strict
-- Géométrie de la map, partagée : le serveur construit avec, le client vise et anime avec.
-- Îles flottantes dans le ciel :
--   * île d'accueil (spawn) au centre ;
--   * allée de récupération vers -Z : zone de lancer puis 6 zones (ZoneConfig) ;
--   * 8 bases en arc de cercle autour de l'île d'accueil, l'entrée tournée vers le centre ;
--   * zone d'entraînement à gauche de l'allée.

local Config = script.Parent:WaitForChild("Config")
local ZoneConfig = require(Config.ZoneConfig)

local WorldLayout = {}

-- Île d'accueil
WorldLayout.HUB_SIZE = 150

-- Allée
WorldLayout.LAUNCH_Z = -130 -- ligne de lancer (le crochet part vers -Z)
WorldLayout.LAUNCH_ZONE = { minX = -30, maxX = 30, minZ = -132, maxZ = -92 }
WorldLayout.ALLEY_START_Z = -75
WorldLayout.ALLEY_HALF = 72 -- demi-largeur de l'île de l'allée
WorldLayout.ROAD_HALF = 22 -- demi-largeur de la route
WorldLayout.WALK_HALF = 32 -- bord extérieur des trottoirs
WorldLayout.ALLEY_END_Z = WorldLayout.LAUNCH_Z - ZoneConfig.list[ZoneConfig.count].to - 30

function WorldLayout.distanceOf(z: number): number
	return WorldLayout.LAUNCH_Z - z
end

function WorldLayout.zOfDistance(distance: number): number
	return WorldLayout.LAUNCH_Z - distance
end

-- Début et fin (en Z) d'une zone
function WorldLayout.zoneSpan(index: number): (number, number)
	local zone = ZoneConfig.list[index]
	return WorldLayout.zOfDistance(zone.from), WorldLayout.zOfDistance(zone.to)
end

function WorldLayout.inLaunchZone(position: Vector3): boolean
	local r = WorldLayout.LAUNCH_ZONE
	return position.X >= r.minX and position.X <= r.maxX and position.Z >= r.minZ and position.Z <= r.maxZ
		and position.Y > -5 and position.Y < 20
end

-- Jauge de lancer : va-et-vient de 0 à 1. Le serveur la recalcule avec sa propre horloge.
WorldLayout.GAUGE_PERIOD = 2.4
function WorldLayout.gauge(elapsed: number): number
	local p = (elapsed / WorldLayout.GAUGE_PERIOD) % 1
	local tri = if p < 0.5 then p * 2 else 2 - p * 2
	return tri
end

-- Bases
WorldLayout.BASE_RING = 410
WorldLayout.BASE_SIZE = 160
WorldLayout.BASE_ANGLES = { -105, -75, -45, -15, 15, 45, 75, 105 }

-- Repère d'une base : position au centre, -Z local = entrée tournée vers l'île d'accueil.
function WorldLayout.baseCFrame(index: number): CFrame
	local a = math.rad(WorldLayout.BASE_ANGLES[index])
	local pos = Vector3.new(math.sin(a) * WorldLayout.BASE_RING, 0, math.cos(a) * WorldLayout.BASE_RING)
	return CFrame.lookAt(pos, Vector3.new(0, 0, 0))
end

-- Circuit d'une base : ovale fermé (2 lignes droites + 2 virages), en coordonnées locales.
WorldLayout.TRACK_STRAIGHT = 70
WorldLayout.TRACK_RADIUS = 32 -- rayon de la ligne médiane
WorldLayout.TRACK_WIDTH = 14
WorldLayout.TRACK_CENTER = Vector3.new(0, 0, 16)

-- Ovale générique (lignes droites le long de X), centré sur l'origine : CFrame à la distance s.
function WorldLayout.ovalLength(straight: number, radius: number): number
	return 2 * straight + 2 * math.pi * radius
end

function WorldLayout.oval(straight: number, radius: number, s: number): CFrame
	local half = straight / 2
	local arc = math.pi * radius
	s = s % WorldLayout.ovalLength(straight, radius)
	local x, z, dx, dz
	if s < straight then
		x, z, dx, dz = -half + s, -radius, 1, 0
	elseif s < straight + arc then
		local a = -math.pi / 2 + (s - straight) / radius
		x, z = half + math.cos(a) * radius, math.sin(a) * radius
		dx, dz = -math.sin(a), math.cos(a)
	elseif s < 2 * straight + arc then
		x, z, dx, dz = half - (s - straight - arc), radius, -1, 0
	else
		local a = math.pi / 2 + (s - 2 * straight - arc) / radius
		x, z = -half + math.cos(a) * radius, math.sin(a) * radius
		dx, dz = -math.sin(a), math.cos(a)
	end
	local pos = Vector3.new(x, 0, z)
	return CFrame.lookAt(pos, pos + Vector3.new(dx, 0, dz))
end

function WorldLayout.trackLength(): number
	return WorldLayout.ovalLength(WorldLayout.TRACK_STRAIGHT, WorldLayout.TRACK_RADIUS)
end

-- Position et orientation locales (dans la base) à la distance s le long du circuit.
function WorldLayout.trackLocal(s: number): CFrame
	return CFrame.new(WorldLayout.TRACK_CENTER + Vector3.new(0, 0.6, 0))
		* WorldLayout.oval(WorldLayout.TRACK_STRAIGHT, WorldLayout.TRACK_RADIUS, s)
end

-- Circulation dans chaque zone de l'allée : une boucle sur les deux voies de la route.
WorldLayout.TRAFFIC_RADIUS = 11
WorldLayout.TRAFFIC_SPEED = 9

function WorldLayout.trafficLength(): number
	return WorldLayout.ovalLength(ZoneConfig.LENGTH - 40, WorldLayout.TRAFFIC_RADIUS)
end

-- CFrame monde d'une voiture de la zone `index`, à la distance s sur sa boucle.
function WorldLayout.trafficCFrame(index: number, s: number): CFrame
	local zNear, zFar = WorldLayout.zoneSpan(index)
	local center = CFrame.new(0, 0.1, (zNear + zFar) / 2) * CFrame.Angles(0, math.rad(90), 0)
	return center * WorldLayout.oval(ZoneConfig.LENGTH - 40, WorldLayout.TRAFFIC_RADIUS, s)
end

-- Zone d'arrivée (local) : là où apparaît une voiture gardée avant de rejoindre le circuit.
WorldLayout.ARRIVAL = Vector3.new(0, 0, -60)

-- Places de parking (local), le long du fond de la base.
function WorldLayout.parkingLocal(slot: number): CFrame
	local x = -60 + (slot - 1) * (120 / 9)
	return CFrame.new(x, 0.6, 66) * CFrame.Angles(0, math.pi, 0)
end

-- Zone d'entraînement
WorldLayout.TRAINING_CENTER = Vector3.new(-175, 0, -310)
WorldLayout.TRAINING_SIZE = 130

return WorldLayout
