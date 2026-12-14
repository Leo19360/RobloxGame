--!strict
-- Réglages généraux de la phase 1 (provisoires, à équilibrer ici).

local ZoneConfig = require(script.Parent.ZoneConfig)

local GameConfig = {
	-- Crochet
	MAX_RANGE = 980, -- portée maximale provisoire (studs) : toute la route est atteignable
	MIN_RANGE = 25,
	HOOK_SPEED = 260, -- vitesse du crochet en vol (studs/s)
	WINCH_SPEED = 120, -- vitesse de retour de la voiture (studs/s)
	MIN_PULL_TIME = 2.5,
	MAX_PULL_TIME = 7,
	COOLDOWN = 1,
	AUTO_KEEP_AFTER = 25, -- secondes avant de garder automatiquement la voiture récupérée

	-- Lancer en un clic : la jauge tourne en continu (heure du serveur). Le client envoie l'instant
	-- de son clic ; le serveur l'accepte s'il est assez récent (compense la latence).
	CLICK_TOLERANCE = 0.3, -- secondes
	SUSPENSE_TIME = 2.2, -- durée de la révélation avant la carte (+ revealTime de la rareté)
	REROLL_LUCK = 5, -- multiplicateur de chance d'une relance
	START_TOKENS = 3, -- jetons de relance d'un nouveau joueur
	TOKEN_EVERY = 8, -- un jeton offert toutes les N voitures récupérées
	AUTO_GAUGE_MIN = 0.45, -- en lancer automatique, la jauge est tirée entre ces deux valeurs
	AUTO_GAUGE_MAX = 0.85,
	AUTO_DECIDE_AFTER = 3.5, -- secondes d'affichage de la carte en lancer automatique
	AUTO_KEEP_FROM = 3, -- en automatique : garde à partir de cette rareté (index), vend le reste

	-- Base et circuit
	BASE_COUNT = 6, -- 6 circuits : régler aussi le nombre max de joueurs à 6
	CIRCUIT_CAPACITY = 14, -- voitures qui roulent sur le circuit
	PARKING_SLOTS = 10, -- places de parking visibles en plus
	CAR_LIMIT = 200, -- voitures possédées au maximum
	TRACK_SPEED = 22, -- vitesse des voitures sur le circuit (studs/s)
	INCOME_INTERVAL = 1, -- versement du revenu passif (secondes)
}

-- Portée du crochet selon la Force : jusqu'au bout de la dernière zone accessible
-- (ZoneConfig.force). La jauge couvre donc toujours les zones ouvertes au joueur.
function GameConfig.rangeFor(force: number?): number
	local zone = ZoneConfig.list[ZoneConfig.unlockedFor(force)]
	return math.min(GameConfig.MAX_RANGE, zone.to)
end

return GameConfig
