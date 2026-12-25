--!strict
-- Entraînement de la Force : le tir à la corde de la base.
-- Le joueur se place sur le tapis de tir de SA base et s'entraîne tout seul : il tire une voiture au
-- bout d'une corde, traction après traction, jusqu'à lui ; la voiture repart au départ et ça recommence.
-- Chaque traction donne la Force du palier. Améliorer le palier (argent) change la voiture, plus
-- lourde, et augmente la Force gagnée.
--
-- Le cycle est déterministe (heure du serveur) : le serveur compte les tractions avec cycle(), et
-- chaque client anime la voiture, la corde et le personnage avec la même fonction.

local Economy = require(script.Parent.EconomyConfig)

export type Tier = {
	level: number,
	carId: string, -- voiture tirée (modèle de la collection, Shared.CarModels)
	name: string,
	cost: number, -- prix pour atteindre ce palier (0 pour le premier)
	gain: number, -- Force gagnée à chaque traction
	effort: number, -- 0 à 1 : lourdeur ressentie (inclinaison du corps, vitesse de la voiture)
}

local TIERS: { Tier } = ({
	{ level = 1, carId = "dune_hopper", name = "Dune Hopper", effort = 0.1 },
	{ level = 2, carId = "frost_rally", name = "Frost Rally", effort = 0.22 },
	{ level = 3, carId = "red_rock_v8", name = "Red Rock V8", effort = 0.34 },
	{ level = 4, carId = "canyon_runner", name = "Canyon Runner", effort = 0.46 },
	{ level = 5, carId = "stone_chariot", name = "Stone Chariot", effort = 0.58 },
	{ level = 6, carId = "relic_raider", name = "Relic Raider", effort = 0.7 },
	{ level = 7, carId = "basalt_bruiser", name = "Basalt Bruiser", effort = 0.84 },
	{ level = 8, carId = "snowplow_titan", name = "Snowplow Titan", effort = 1 },
} :: any)

for i, tier in TIERS do
	local e = Economy.TRAINING[i]
	assert(e, "EconomyConfig : palier manquant " .. i)
	tier.cost, tier.gain = e.cost, e.gain
end

local TrainingConfig = {
	tiers = TIERS,
	count = #TIERS,

	-- Rythme : PULLS tractions amènent la voiture au joueur, puis elle recule au départ.
	PULL_TIME = Economy.PULL_TIME, -- secondes par traction
	STROKE = 0.42, -- part de la traction où la voiture avance (le reste : on reprend la corde)
	PULLS = Economy.PULLS,
	RESET_TIME = Economy.RESET_TIME,
	BUBBLE = Economy.BUBBLE,

	-- Géométrie, dans le repère de la base (-Z local = entrée côté place).
	PAD = Vector3.new(0, 0, 48), -- tapis où se place le joueur (il regarde vers -Z, la voiture)
	PAD_RADIUS = 4.5,
	COIL = Vector3.new(2.7, 0.7, 1.7), -- rouleau où finit la corde (repère du tapis)
	LANE_Z0 = 0, -- piste de tir : de LANE_Z0 à LANE_Z1, largeur LANE_W
	LANE_Z1 = 45,
	LANE_W = 11,
	LANE_TOP = 0.55, -- hauteur du dessus de la piste (les roues posent dessus)
	TRAVEL = 24, -- distance parcourue par la voiture en un passage
	GAP = 4.5, -- distance entre le joueur et l'avant de la voiture en fin de passage
}

function TrainingConfig.tier(level: number?): Tier
	return TIERS[math.clamp(level or 1, 1, #TIERS)]
end

-- Force gagnée en une minute de tir sans cliquer (mult : multiplicateur de Force du joueur), recul de la voiture compris
function TrainingConfig.perMinute(level: number?, mult: number?): number
	local run = TrainingConfig.PULLS * TrainingConfig.PULL_TIME + TrainingConfig.RESET_TIME
	return TrainingConfig.tier(level).gain * (mult or 1) * TrainingConfig.PULLS / run * 60
end

local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return 1 - (1 - x) * (1 - x)
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- État du cycle après `elapsed` secondes d'entraînement :
--   pulls    : tractions terminées depuis le début (sert au serveur pour donner la Force)
--   progress : 0 au départ, 1 quand la voiture est arrivée au joueur
--   heave    : 0 à 1, intensité de l'effort à cet instant (pour l'animation du personnage)
--   taut     : 0 corde molle, 1 corde tendue
--   resetting: la voiture recule vers le départ
--   index    : numéro de la traction en cours (0, 1, 2...) ; pair = bras droit, impair = bras gauche
--   stroke   : 0 à 1, avancée du coup de bras ; regrip : 0 à 1, l'autre main va reprendre la corde
export type Cycle = { pulls: number, progress: number, heave: number, taut: number, resetting: boolean, index: number, stroke: number, regrip: number }

function TrainingConfig.cycle(elapsed: number): Cycle
	local pt, n = TrainingConfig.PULL_TIME, TrainingConfig.PULLS
	local pullSpan = pt * n
	local run = pullSpan + TrainingConfig.RESET_TIME
	elapsed = math.max(0, elapsed)
	local k = math.floor(elapsed / run)
	local t = elapsed - k * run
	if t >= pullSpan then
		local r = (t - pullSpan) / TrainingConfig.RESET_TIME
		return { pulls = (k + 1) * n, progress = 1 - smooth(r), heave = 0, taut = 0, resetting = true, index = (k + 1) * n - 1, stroke = 1, regrip = r }
	end
	local i = math.floor(t / pt)
	local f = (t - i * pt) / pt
	local s = TrainingConfig.STROKE
	local done = if f >= s then 1 else 0
	local heave, taut
	if f < s then
		heave = math.sin(f / s * math.pi * 0.5) -- on tire de plus en plus fort
		taut = 1
	else
		local g = (f - s) / (1 - s)
		heave = 1 - smooth(g) -- on relâche et on reprend la corde
		taut = 0.35 + 0.65 * smooth(g)
	end
	return {
		pulls = k * n + i + done,
		progress = (i + ease(f / s)) / n,
		heave = heave,
		taut = taut,
		resetting = false,
		index = k * n + i,
		stroke = math.clamp(f / s, 0, 1),
		regrip = math.clamp((f - s) / (1 - s), 0, 1),
	}
end

-- Bulle visible `elapsed` secondes après le début : son numéro (1, 2, 3...) et son âge, ou nil. Même calcul chez le
-- client, qui la montre, et sur le serveur, qui vérifie le clic. Elle apparaît après EVERY / 2 tractions.
function TrainingConfig.bubble(elapsed: number): (number?, number)
	local B, pt, n = TrainingConfig.BUBBLE, TrainingConfig.PULL_TIME, TrainingConfig.PULLS
	local run = pt * n + TrainingConfig.RESET_TIME
	local k = math.floor(elapsed / run)
	local t = elapsed - k * run - pt * B.EVERY / 2
	local i = math.floor(t / (pt * B.EVERY))
	local age = t - i * pt * B.EVERY
	local count = n // B.EVERY
	if elapsed < 0 or i < 0 or i >= count or age > B.LIFE then
		return nil, 0
	end
	return k * count + i + 1, age
end

-- Numéro de la dernière bulle déjà disparue `elapsed` secondes après le début (0 = aucune)
function TrainingConfig.bubblesGone(elapsed: number): number
	local B, pt, n = TrainingConfig.BUBBLE, TrainingConfig.PULL_TIME, TrainingConfig.PULLS
	local run = pt * n + TrainingConfig.RESET_TIME
	local k = math.floor(elapsed / run)
	local t = elapsed - k * run - pt * B.EVERY / 2 - B.LIFE
	local count = n // B.EVERY
	return math.max(0, k * count + math.clamp(math.floor(t / (pt * B.EVERY)) + 1, 0, count))
end

-- Combo = nombre de bulles de la chaîne : CHAIN par cran. Multiplicateur, puis combo après une bulle touchée ou ratée.
function TrainingConfig.comboMult(combo: number): number
	return math.min(2 + combo // TrainingConfig.BUBBLE.CHAIN, TrainingConfig.BUBBLE.MAX)
end

function TrainingConfig.comboHit(combo: number): number
	return math.min(combo + 1, TrainingConfig.BUBBLE.CHAIN * (TrainingConfig.BUBBLE.MAX - 2))
end

function TrainingConfig.comboMiss(combo: number): number
	return math.max(0, combo // TrainingConfig.BUBBLE.CHAIN - 1) * TrainingConfig.BUBBLE.CHAIN
end

-- Position (repère de la base) de la voiture pour un avancement donné ; la voiture regarde le joueur.
function TrainingConfig.carLocal(progress: number, carLength: number): CFrame
	local zEnd = TrainingConfig.PAD.Z - TrainingConfig.GAP - carLength / 2
	local z = zEnd - TrainingConfig.TRAVEL * (1 - progress)
	return CFrame.new(0, TrainingConfig.LANE_TOP, z) * CFrame.Angles(0, math.pi, 0)
end

-- Le joueur est-il sur le tapis ? (position dans le repère de la base)
function TrainingConfig.onPad(localPos: Vector3): boolean
	local d = localPos - TrainingConfig.PAD
	return Vector2.new(d.X, d.Z).Magnitude <= TrainingConfig.PAD_RADIUS and d.Y > -3 and d.Y < 8
end

return TrainingConfig
