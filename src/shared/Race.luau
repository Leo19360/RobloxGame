--!strict
-- Grand Prix (étape 5) : le modèle de course, partagé. Le serveur tire la vitesse de chaque voiture
-- à chaque tour (Race.draw) et en déduit le classement ; les clients reçoivent ces vitesses et rejouent
-- exactement la même course (Race.timeline / Race.distanceAt) pour animer les voitures.
--
-- Distance s le long du tracé (studs, 0 = ligne de départ, sens de la course). La grille est derrière
-- la ligne (s négatif). Une voiture part à l'arrêt, accélère pendant RAMP secondes, puis roule à la
-- vitesse tirée pour chaque tour. Elle a fini quand s atteint LAPS × longueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceConfig = require(Shared.Config.RaceConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)

local Race = {}

Race.RAMP = 2.5 -- secondes pour atteindre la vitesse du premier tour

-- Récompense d'une place (4e et au-delà : OTHERS) pour un joueur qui gagne `income` $/s : argent et jetons.
-- Le serveur verse ce montant ; le client s'en sert seulement pour l'annoncer.
function Race.reward(place: number, income: number): (number, number)
	local rule = EconomyConfig.GRAND_PRIX.PODIUM[place] or EconomyConfig.GRAND_PRIX.OTHERS
	return math.max(rule.min, math.floor(rule.seconds * income)), rule.tokens
end

export type Entry = {
	id: string, -- "u<userId>" pour un joueur, "bot<n>" pour un pilote de la ville
	userId: number?,
	name: string,
	carId: string,
	look: any?, -- peinture, roues et aileron choisis à l'atelier (CarStats.look)
	slot: number, -- case de la grille (1 = pole position)
	s0: number, -- distance de départ (négative : derrière la ligne)
	delay: number, -- décalage de départ (secondes)
	speeds: { number }, -- vitesse moyenne de chaque tour
}

export type Knot = { t: number, s: number, v: number }

-- Vitesse de base d'une voiture : mult selon sa zone, sa rareté et son moteur (CarStats.speed, CarSpeed.mult),
-- adoucie par SPEED_POWER.
function Race.baseSpeed(mult: number): number
	return RaceConfig.BASE_SPEED * mult ^ RaceConfig.SPEED_POWER
end

-- Tire la vitesse de chaque tour (serveur).
function Race.draw(random: Random, mult: number): { number }
	local base = Race.baseSpeed(mult)
	local speeds = {}
	for i = 1, RaceConfig.LAPS do
		speeds[i] = base * (1 + random:NextNumber(-RaceConfig.VARIANCE, RaceConfig.VARIANCE))
	end
	return speeds
end

-- Points de passage d'une voiture : entre deux points la vitesse est constante (après l'accélération).
-- Le dernier point est l'arrivée.
function Race.timeline(entry: Entry, length: number): { Knot }
	local v1 = entry.speeds[1]
	local t = entry.delay + Race.RAMP
	local s = entry.s0 + v1 * Race.RAMP / 2
	local knots: { Knot } = { { t = t, s = s, v = v1 } }
	local finish = RaceConfig.LAPS * length
	for lap = 1, RaceConfig.LAPS do
		local v = entry.speeds[lap]
		local lapEnd = lap * length
		if s < lapEnd then
			t += (lapEnd - s) / v
			s = lapEnd
			local nextV = entry.speeds[lap + 1] or v
			table.insert(knots, { t = t, s = s, v = nextV })
		end
	end
	knots[#knots].s = finish
	return knots
end

-- Distance parcourue `t` secondes après le feu vert.
function Race.distanceAt(entry: Entry, knots: { Knot }, t: number): number
	if t <= entry.delay then
		return entry.s0
	end
	local first = knots[1]
	if t < first.t then
		local x = t - entry.delay
		return entry.s0 + entry.speeds[1] * x * x / (2 * Race.RAMP)
	end
	for i = 1, #knots - 1 do
		local a, b = knots[i], knots[i + 1]
		if t < b.t then
			return a.s + a.v * (t - a.t)
		end
	end
	return knots[#knots].s
end

function Race.finishTime(knots: { Knot }): number
	return knots[#knots].t
end

-- Tracé : longueurs cumulées d'une boucle de points.
-- line : trajectoire des voitures (Race.frameAt), un point tous les LINE_STEP studs du tracé.
-- warp : allure le long d'un tour (Race.pace), calculée au premier usage par les clients.
export type Path = { points: { Vector3 }, cumul: { number }, length: number, warp: { number }?, line: { Vector3 }? }

function Race.path(points: { Vector3 }): Path
	local cumul = { 0 }
	local total = 0
	for i = 2, #points + 1 do
		local a = points[i - 1]
		local b = points[(i - 1) % #points + 1]
		total += (b - a).Magnitude
		cumul[i] = total
	end
	return { points = points, cumul = cumul, length = total }
end

-- Point du tracé à la distance s (boucle).
local function pointAt(path: Path, s: number): Vector3
	local L = path.length
	local x = s % L
	local n = #path.points
	-- recherche dichotomique du segment
	local lo, hi = 1, n
	while lo < hi do
		local mid = (lo + hi + 1) // 2
		if path.cumul[mid] <= x then
			lo = mid
		else
			hi = mid - 1
		end
	end
	local a = path.points[lo]
	local b = path.points[lo % n + 1]
	local seg = path.cumul[lo + 1] - path.cumul[lo]
	local alpha = if seg > 0 then (x - path.cumul[lo]) / seg else 0
	return a:Lerp(b, alpha)
end

-- Trajectoire : les virages du tracé sont des angles droits de 7 studs de rayon, une voiture y pivotait sur
-- place. On les arrondit (moyenne glissante), en restant un peu à l'extérieur pour que la file intérieure ne
-- monte pas sur le trottoir. Même paramètre s que le tracé : les distances et les temps ne changent pas.
local LINE_STEP = 2
local LINE_WIDTH = 5
local LINE_OUT = 3.4
local function smoothLoop(list: { any }, width: number): { any }
	local n = #list
	local out = {}
	for i = 1, n do
		local sum = list[i]
		for k = 1, width do
			sum = sum + list[(i - 1 + k) % n + 1] + list[(i - 1 - k) % n + 1]
		end
		out[i] = sum / (2 * width + 1)
	end
	return out
end

local function lineOf(path: Path): { Vector3 }
	local n = math.floor(path.length / LINE_STEP)
	local pts: { any } = {}
	for i = 1, n do
		pts[i] = pointAt(path, (i - 1) * path.length / n)
	end
	pts = smoothLoop(smoothLoop(pts, LINE_WIDTH), LINE_WIDTH)
	local function dirAt(i: number): Vector3
		local d = pts[(i + 3) % n + 1] - pts[(i - 5) % n + 1]
		return Vector3.new(d.X, 0, d.Z).Unit
	end
	local turn: { any } = {}
	for i = 1, n do
		turn[i] = math.clamp(dirAt(i - 3):Cross(dirAt(i + 3)).Y / 0.7, -1, 1) -- positif : virage à gauche
	end
	for _ = 1, 3 do
		turn = smoothLoop(turn, 3)
	end
	local line = {}
	for i = 1, n do
		line[i] = pts[i] + dirAt(i):Cross(Vector3.yAxis) * turn[i] * LINE_OUT
	end
	return line
end

-- Repère sur la trajectoire à la distance s (boucle), décalé de `lane` studs vers la droite. Le cap est la
-- corde entre un point derrière et un point devant : il tourne de façon continue dans les virages.
local CHORD = 8
function Race.frameAt(path: Path, s: number, lane: number): CFrame
	local line = path.line or lineOf(path)
	path.line = line
	local n = #line
	local function at(x: number): Vector3
		local u = (x / path.length % 1) * n
		local i = math.floor(u)
		return line[i % n + 1]:Lerp(line[(i + 1) % n + 1], u - i)
	end
	local p = at(s)
	local d = at(s + CHORD) - at(s - CHORD)
	return CFrame.lookAt(p, p + Vector3.new(d.X, 0, d.Z).Unit) * CFrame.new(lane, 0, 0)
end

-- Allure : les voitures freinent avant les virages et accélèrent en ligne droite. Le serveur tire une vitesse
-- moyenne par tour ; Race.pace transforme la distance « à vitesse constante » en distance affichée. Un tour
-- entier reste un tour entier et l'ordre des voitures est conservé : ni les temps ni le classement ne changent.
local PACE_STEP = 4
local PACE_CORNER = 0.42 -- vitesse au plus serré, en part de la vitesse en ligne droite
local function paceTable(path: Path): { number }
	local n = math.ceil(path.length / PACE_STEP)
	local step = path.length / n
	local speed = {}
	for i = 1, n do
		local s = (i - 1) * step
		local a, b = Race.frameAt(path, s - 8, 0).LookVector, Race.frameAt(path, s + 8, 0).LookVector
		speed[i] = 1 - (1 - PACE_CORNER) * math.clamp(a:Angle(b) / 0.8, 0, 1)
	end
	for _ = 1, 3 do -- freinage et accélération progressifs
		speed = smoothLoop(speed, 3)
	end
	local cumul = { 0 }
	for i = 1, n do
		cumul[i + 1] = cumul[i] + 2 / (speed[i] + speed[i % n + 1])
	end
	local k = path.length / cumul[n + 1]
	for i, v in cumul do
		cumul[i] = v * k
	end
	return cumul
end

function Race.pace(path: Path, s: number): number
	if s <= 0 then
		return s -- la grille, derrière la ligne
	end
	local warp = path.warp or paceTable(path)
	path.warp = warp
	local lap = math.floor(s / path.length)
	local x = s - lap * path.length
	local lo, hi = 1, #warp - 1
	while lo < hi do
		local mid = (lo + hi + 1) // 2
		if warp[mid] <= x then
			lo = mid
		else
			hi = mid - 1
		end
	end
	local f = (x - warp[lo]) / (warp[lo + 1] - warp[lo])
	return lap * path.length + (lo - 1 + f) * path.length / (#warp - 1)
end

return Race
