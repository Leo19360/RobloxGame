--!strict
-- Réglages généraux de la phase 1 (provisoires, à équilibrer ici).

local ZoneConfig = require(script.Parent.ZoneConfig)
local Economy = require(script.Parent.EconomyConfig)

local GameConfig = {
	-- Crochet
	MAX_RANGE = math.huge, -- toute la route est atteignable (la zone ouverte limite le lancer)
	LAND_MARGIN = 30, -- le crochet se pose à au moins 30 studs des bords de la zone (scène comprise)
	MIN_RANGE = 25,
	HOOK_SPEED = 260, -- vitesse du crochet en vol (studs/s)
	WINCH_SPEED = 120, -- vitesse de retour de la voiture (studs/s)
	MIN_PULL_TIME = 2.5,
	MAX_PULL_TIME = 7,
	COOLDOWN = 1,
	ZONE_TRAFFIC = false, -- voitures qui roulent en boucle dans les zones de l'allée (coupé : ça montrait les voitures à gagner)
	LIFT_TIME = 1.5, -- secondes où le crochet soulève la voiture accrochée avant la révélation
	WINDUP = 1.6, -- secondes de prise d'élan (le joueur fait tourner le crochet) entre le clic et le départ
	AUTO_KEEP_AFTER = 25, -- secondes avant de garder automatiquement la voiture récupérée

	-- Déplacement du joueur (SprintController) : marche et course (Maj, stick gauche ou bouton « Courir »)
	WALK_SPEED = 16,
	RUN_SPEED = 28,

	-- Lancer en un clic : la jauge tourne en continu (heure du serveur). Le client envoie l'instant
	-- de son clic ; le serveur l'accepte s'il est assez récent (compense la latence).
	CLICK_TOLERANCE = 0.3, -- secondes
	SUSPENSE_TIME = 3.4, -- durée de la roulette de capture avant l'arrêt (+ revealTime de la rareté × SUSPENSE_PER_RARITY)
	SUSPENSE_PER_RARITY = 0.55,
	-- Scène signature de la voiture (client : Controllers/Signature), jouée après l'apparition et avant
	-- la carte de choix : durée en secondes par rareté (index 1 Commun … 8 Divin).
	SCENE_TIME = { 3.0, 3.4, 4.0, 4.8, 5.6, 6.4, 7.2, 8.0 },
	SCENE_AUTO_FROM = 5, -- en lancer automatique : scène seulement dès cette rareté, ou pour une voiture nouvelle
	SUSPENSE_AUTO = 0.6, -- en lancer automatique, la roulette est plus courte
	REROLL_LUCK = Economy.REROLL_LUCK, -- multiplicateur de chance d'une relance
	START_TOKENS = Economy.START_TOKENS, -- jetons de relance d'un nouveau joueur
	TOKEN_EVERY = Economy.TOKEN_EVERY, -- un jeton offert toutes les N voitures récupérées
	AUTO_GAUGE_MIN = 0.45, -- en lancer automatique, la jauge est tirée entre ces deux valeurs
	AUTO_GAUGE_MAX = 0.85,
	-- Jauge de CHANCE (plus de distance) : palier 0 à 20 selon le curseur au moment du clic.
	-- Chance = 1 + (palier / 20)^CURVE × (MAX - 1) : la chance monte de plus en plus vite près de 20.
	-- La distance ne dépend plus que de la Force : le crochet part dans la dernière zone ouverte.
	LUCK_GAUGE = { TIERS = 20, MAX = 3, CURVE = 1.8 },
	AUTO_DECIDE_AFTER = 3.5, -- secondes d'affichage de la carte en lancer automatique
	AUTO_KEEP_FROM = 3, -- en automatique : garde ce qui améliore la base et à partir de cette rareté (index), vend le reste
	AUTO_MAX_TIME = 30 * 60, -- le lancer auto s'arrête après 30 min d'affilée (le joueur doit le relancer)
	AUTO_TOGGLE_COOLDOWN = 0.5, -- secondes minimum entre deux bascules du mode auto

	-- Décrochage & Boost : pendant le vol, un clic « décroche » le crochet. Plus le clic est
	-- proche du sommet de l'arc (APEX, en part de la durée du premier vol), plus le crochet
	-- file loin. Bonus = part de la portée du joueur ajoutée à la distance, sans jamais la
	-- dépasser (les zones restent verrouillées par la Force). Fenêtres en secondes, de part
	-- et d'autre du sommet. Le serveur seul calcule la qualité et le bonus.
	BOOST = {
		-- Décrochage pendant le vol (barre « Clique au sommet » en bas de l'écran) : retiré à la demande
		-- de léo le 16/12/2026. Le serveur refuse le clic et le client n'affiche plus la barre.
		ENABLED = false,
		APEX = 0.5,
		TIERS = {
			{ id = "perfect", name = "PARFAIT !", window = 0.06, bonus = 0.2, color = Color3.fromRGB(255, 210, 60) },
			{ id = "excellent", name = "EXCELLENT !", window = 0.13, bonus = 0.12, color = Color3.fromRGB(120, 220, 255) },
			{ id = "good", name = "CORRECT", window = 0.24, bonus = 0.05, color = Color3.fromRGB(140, 235, 140) },
		},
		MISS = { id = "miss", name = "RATÉ", window = math.huge, bonus = 0, color = Color3.fromRGB(255, 110, 100) },
		MIN_EXTRA_TIME = 0.5, -- durée minimale du vol après un boost (secondes)
		MAX_EXTRA_TIME = 3,
	},

	-- Base et circuit
	BASE_COUNT = 6, -- 6 circuits : régler aussi le nombre max de joueurs à 6
	CAR_LIMIT = Economy.CAR_LIMIT, -- voitures possédées au maximum (base + garage)
	-- vrai : seules les voitures posées sur la base rapportent (places selon le niveau de la base, BaseConfig) ;
	-- faux : tout le garage rapporte
	INCOME_ONLY_IN_BASE = true,
	TRACK_SPEED = 22, -- vitesse sur le circuit d'une voiture commune de la zone 1 (studs/s)
	-- Vitesse propre à chaque voiture (Shared.CarSpeed) : vitesse de base × (1 + SPEED_ZONE_STEP) ^ (zone − 1)
	-- × (1 + bonus de sa rareté). La zone compte d'abord : de Commun à Mythique, le bonus reste plus petit que
	-- SPEED_ZONE_STEP. Comme pour le revenu (EconomyConfig.ZONE_MULT), un Secret va un peu plus vite qu'un
	-- Légendaire de la zone suivante, un Divin un peu plus vite qu'un Mythique de la zone suivante.
	SPEED_ZONE_STEP = 0.15, -- +15 % par zone : zone 8 = × 2,7
	SPEED_RARITY_BONUS = { 0, 0.02, 0.04, 0.06, 0.08, 0.1, 0.25, 0.28 }, -- Commun … Divin
	SPEED_KMH = 120, -- vitesse affichée d'une voiture commune de la zone 1 (km/h, pour l'affichage)
	TRACK_LANE = 4.2, -- circuit de la base : 2 voies, à ±4,2 studs du milieu (Shared.TrackLanes)
	INCOME_INTERVAL = 1, -- versement du revenu passif (secondes)
}

-- Portée du crochet selon la Force : jusqu'au bout de la dernière zone accessible
-- (ZoneConfig.force). La jauge couvre donc toujours les zones ouvertes au joueur.
function GameConfig.rangeFor(force: number?): number
	local zone = ZoneConfig.list[ZoneConfig.unlockedFor(force)]
	return math.min(GameConfig.MAX_RANGE, zone.to)
end

-- Palier (0..20) de la jauge de chance pour une position g (0..1) du curseur.
function GameConfig.gaugeTier(g: number): number
	local n = GameConfig.LUCK_GAUGE.TIERS
	return math.clamp(math.floor(math.clamp(g, 0, 1) * (n + 1)), 0, n)
end

-- Multiplicateur de chance d'un palier.
function GameConfig.gaugeLuck(tier: number): number
	local L = GameConfig.LUCK_GAUGE
	return 1 + (tier / L.TIERS) ^ L.CURVE * (L.MAX - 1)
end

-- Distance d'un lancer : quelque part dans la dernière zone ouverte par la Force (u = 0..1 au hasard).
function GameConfig.throwDistance(force: number?, u: number): number
	local zone = ZoneConfig.list[ZoneConfig.unlockedFor(force)]
	local from = math.max(GameConfig.MIN_RANGE, zone.from + GameConfig.LAND_MARGIN)
	local to = math.max(from, math.min(GameConfig.MAX_RANGE, zone.to) - GameConfig.LAND_MARGIN)
	return from + (to - from) * u
end

export type BoostTier = { id: string, name: string, window: number, bonus: number, color: Color3 }

-- Qualité d'un décrochage fait « elapsed » secondes après le départ d'un vol de « duration » s.
function GameConfig.boostTier(elapsed: number, duration: number): BoostTier
	local diff = math.abs(elapsed - duration * GameConfig.BOOST.APEX)
	if elapsed >= 0 and elapsed <= duration then
		for _, tier in GameConfig.BOOST.TIERS do
			if diff <= tier.window then
				return tier
			end
		end
	end
	return GameConfig.BOOST.MISS
end

function GameConfig.boostTierById(id: string): BoostTier
	for _, tier in GameConfig.BOOST.TIERS do
		if tier.id == id then
			return tier
		end
	end
	return GameConfig.BOOST.MISS
end

return GameConfig
