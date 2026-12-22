--!strict
-- Géométrie de la map, partagée : le serveur construit avec, le client vise et anime avec.
-- Une grande île en blocs flottant dans le ciel (voir docs/DIRECTION_ARTISTIQUE.md). Vue de
-- dessus, la route des zones partant vers la droite (-Z), comme sur le plan du spawn :
--   * à l'arrière (+Z) : les 6 bases de joueurs (circuits ovales) alignées en une seule rangée
--     le long de X, entrée tournée vers la place ;
--   * au milieu : la ville en blocs (rues, immeubles, parc à fontaine où l'on apparaît) ; le
--     garage, la machine, le portail et le marché sont au centre de quatre pâtés de maisons ;
--   * devant (-Z) : la route qui sort de la place vers la zone de lancer et la dépanneuse, puis
--     les 8 zones (ZoneConfig) ; la colline d'entraînement est dans le coin avant gauche (-X) ;
--     la 8e zone (temple céleste) est sur des îles flottantes séparées de la grande île.

local Config = script.Parent:WaitForChild("Config")
local ZoneConfig = require(Config.ZoneConfig)

local WorldLayout = {}

-- Grande île
WorldLayout.ISLAND_HALF = 360 -- demi-largeur (X)
WorldLayout.ISLAND_BACK_Z = 266 -- bord arrière (derrière les bases)
WorldLayout.ISLAND_DEPTH = 46 -- épaisseur des falaises en blocs

-- Hub (place centrale)
WorldLayout.PLAZA_FRONT_Z = -60 -- devant de la ville (générée par blender/town.py)
WorldLayout.PLAZA_BACK_Z = 100
WorldLayout.PLAZA_HALF = 340 -- demi-longueur (X) de la place
WorldLayout.HUB_SIZE = 220 -- carré approximatif utilisé par d'anciens calculs de position
WorldLayout.SPAWN = Vector3.new(58, 1.7, -50) -- dans le parc de la ville, face à la fontaine

-- Zone de lancer et route
WorldLayout.LAUNCH_Z = -110 -- ligne de lancer (le crochet part vers -Z)
WorldLayout.LAUNCH_ZONE = { minX = -30, maxX = 30, minZ = -112, maxZ = -74 }
WorldLayout.ALLEY_START_Z = -112
WorldLayout.ALLEY_HALF = 120 -- demi-largeur de la bande des zones (plus étroite que le hub)
WorldLayout.ROAD_HALF = 22 -- demi-largeur de la route
WorldLayout.WALK_HALF = 28 -- bord extérieur des bordures
WorldLayout.MAIN_END_Z = WorldLayout.LAUNCH_Z - ZoneConfig.list[ZoneConfig.count - 1].to - 8 -- fin de la grande île (l'arche de la zone 8 est posée au bord)
WorldLayout.SKY_START_Z = WorldLayout.MAIN_END_Z - 16 -- début de l'île du temple céleste (zone 8), reliée par un pont
WorldLayout.ALLEY_END_Z = WorldLayout.LAUNCH_Z - ZoneConfig.list[ZoneConfig.count].to - 20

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

-- Trajectoire du crochet : arc de « from » à « to », a = avancement de 0 à 1.
-- Partagée pour que le serveur sache où est le crochet au moment du Décrochage.
function WorldLayout.hookArc(from: Vector3, to: Vector3, a: number): Vector3
	local height = 10 + (to - from).Magnitude * 0.08
	return from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * height, 0)
end

-- Bases : une rangée de 6 cases derrière la place, l'entrée (-Z local) tournée vers la place.
WorldLayout.BASE_W = 116 -- largeur d'une case (X local)
WorldLayout.BASE_D = 150 -- profondeur d'une case (Z local)
WorldLayout.BASE_SIZE = 130 -- rayon de détection « dans ma base » (x 0.6)
WorldLayout.BASE_POSITIONS = {} :: { Vector3 }
for i = 1, 6 do
	WorldLayout.BASE_POSITIONS[i] = Vector3.new((i - 3.5) * WorldLayout.BASE_W, 0, WorldLayout.PLAZA_BACK_Z + 6 + WorldLayout.BASE_D / 2)
end
WorldLayout.BASE_COUNT = #WorldLayout.BASE_POSITIONS
WorldLayout.BASE_ANGLES = WorldLayout.BASE_POSITIONS -- ancien nom (seul le nombre d'éléments compte)

-- Repère d'une base : position au centre, -Z local = entrée tournée vers la place (-Z monde).
function WorldLayout.baseCFrame(index: number): CFrame
	return CFrame.new(WorldLayout.BASE_POSITIONS[index])
end

-- Circuit d'une base : ovale fermé (2 lignes droites + 2 virages), lignes droites le long du Z
-- local (vers la place), tribunes à gauche (-X), parking à droite (+X).
WorldLayout.TRACK_STRAIGHT = 60
WorldLayout.TRACK_RADIUS = 28 -- rayon de la ligne médiane
WorldLayout.TRACK_WIDTH = 14
WorldLayout.TRACK_CENTER = Vector3.new(0, 0, 4)
-- Repère du circuit dans la base : l'ovale générique (droites le long de X) tourné d'un quart de tour
WorldLayout.TRACK_FRAME = CFrame.new(WorldLayout.TRACK_CENTER) * CFrame.Angles(0, math.pi / 2, 0)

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
	return CFrame.new(0, 0.6, 0) * WorldLayout.TRACK_FRAME
		* WorldLayout.oval(WorldLayout.TRACK_STRAIGHT, WorldLayout.TRACK_RADIUS, s)
end

-- Circulation dans chaque zone de l'allée : une boucle sur les deux voies de la route.
WorldLayout.TRAFFIC_RADIUS = 11
WorldLayout.TRAFFIC_SPEED = 9
WorldLayout.TRAFFIC_STRAIGHT = ZoneConfig.LENGTH - 50

function WorldLayout.trafficLength(): number
	return WorldLayout.ovalLength(WorldLayout.TRAFFIC_STRAIGHT, WorldLayout.TRAFFIC_RADIUS)
end

-- CFrame monde d'une voiture de la zone `index`, à la distance s sur sa boucle.
function WorldLayout.trafficCFrame(index: number, s: number): CFrame
	local zNear, zFar = WorldLayout.zoneSpan(index)
	local center = CFrame.new(0, 0.1, (zNear + zFar) / 2) * CFrame.Angles(0, math.rad(90), 0)
	return center * WorldLayout.oval(WorldLayout.TRAFFIC_STRAIGHT, WorldLayout.TRAFFIC_RADIUS, s)
end

-- Zone d'arrivée (local) : dans l'îlot central du circuit, côté entrée.
WorldLayout.ARRIVAL = Vector3.new(0, 0, -14)

-- Podium du gacha des pilotes (local), sur la zone d'arrivée : estrade ronde, podium à 3 marches
-- (les pilotes équipés y montent : 1re, 2e, 3e place) et 3 socles d'œufs devant.
WorldLayout.GACHA_DAIS_TOP = 1.0 -- dessus de l'estrade
WorldLayout.GACHA_STEPS = { -- dessus de chaque marche (1re au centre, 2e à gauche vue de l'entrée, 3e à droite)
	Vector3.new(0, 4.0, -10),
	Vector3.new(4.3, 3.2, -10),
	Vector3.new(-4.3, 2.5, -10),
}
WorldLayout.GACHA_EGGS = { -- dessus de chaque socle
	bronze = Vector3.new(7, 2.4, -19),
	silver = Vector3.new(0, 2.4, -19.5),
	gold = Vector3.new(-7, 2.4, -19),
}

-- Places de parking (local), en colonne le long du côté droit (+X) de la base.
function WorldLayout.parkingLocal(slot: number): CFrame
	local z = -54 + (slot - 1) * (120 / 9)
	return CFrame.new(46, 0.6, z) * CFrame.Angles(0, -math.pi / 2, 0)
end

-- Colline d'entraînement (plateau surélevé dans le coin avant gauche de l'île)
WorldLayout.TRAINING_HEIGHT = 10
WorldLayout.TRAINING_CENTER = Vector3.new(-315, 10, -74)
WorldLayout.TRAINING_SIZE = 90

-- Points d'arrivée des déplacements rapides
WorldLayout.TRAVEL = {
	spawn = CFrame.lookAt(Vector3.new(58, 5, -50), Vector3.new(58, 5, 0)),
	alley = CFrame.lookAt(Vector3.new(0, 4, -86), Vector3.new(0, 4, -200)),
	training = CFrame.new(-315, 14, -74),
}

return WorldLayout
