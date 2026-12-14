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
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)

local Race = {}

Race.RAMP = 2.5 -- secondes pour atteindre la vitesse du premier tour

export type Entry = {
	id: string, -- "u<userId>" pour un joueur, "bot<n>" pour un pilote de la ville
	userId: number?,
	name: string,
	carId: string,
	slot: number, -- case de la grille (1 = pole position)
	s0: number, -- distance de départ (négative : derrière la ligne)
	delay: number, -- décalage de départ (secondes)
	speeds: { number }, -- vitesse moyenne de chaque tour
}

export type Knot = { t: number, s: number, v: number }

-- Vitesse de base d'une voiture : selon sa rareté.
function Race.baseSpeed(carId: string): number
	local car = CarConfig.byId[carId]
	local rarity = car and RarityConfig.byId[car.rarity]
	local rank = if rarity then rarity.index else 1
	return RaceConfig.BASE_SPEED + RaceConfig.PER_RARITY * (rank - 1)
end

-- Tire la vitesse de chaque tour (serveur).
function Race.draw(random: Random, carId: string): { number }
	local base = Race.baseSpeed(carId)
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
export type Path = { points: { Vector3 }, cumul: { number }, length: number }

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

-- Repère sur le tracé à la distance s (boucle), décalé de `lane` studs vers la droite.
function Race.frameAt(path: Path, s: number, lane: number): CFrame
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
	local p = a:Lerp(b, alpha)
	-- direction lissée : regarde un peu plus loin pour adoucir les virages
	local ahead = path.points[(lo + 2) % n + 1]
	local dir = Vector3.new(ahead.X - p.X, 0, ahead.Z - p.Z)
	if dir.Magnitude < 1e-3 then
		dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	end
	local cf = CFrame.lookAt(p, p + dir.Unit)
	return cf * CFrame.new(lane, 0, 0)
end

return Race
