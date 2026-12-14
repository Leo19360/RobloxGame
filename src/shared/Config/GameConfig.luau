--!strict
-- Réglages généraux de la phase 1 (provisoires, à équilibrer ici).

local GameConfig = {
	-- Crochet
	MAX_RANGE = 940, -- portée maximale provisoire (studs) : toute l'allée est atteignable
	MIN_RANGE = 25,
	HOOK_SPEED = 260, -- vitesse du crochet en vol (studs/s)
	WINCH_SPEED = 120, -- vitesse de retour de la voiture (studs/s)
	MIN_PULL_TIME = 2.5,
	MAX_PULL_TIME = 7,
	COOLDOWN = 1,
	AUTO_KEEP_AFTER = 25, -- secondes avant de garder automatiquement la voiture récupérée

	-- Base et circuit
	BASE_COUNT = 8,
	CIRCUIT_CAPACITY = 14, -- voitures qui roulent sur le circuit
	PARKING_SLOTS = 10, -- places de parking visibles en plus
	CAR_LIMIT = 200, -- voitures possédées au maximum
	TRACK_SPEED = 22, -- vitesse des voitures sur le circuit (studs/s)
	INCOME_INTERVAL = 1, -- versement du revenu passif (secondes)
}

-- Portée du crochet d'un joueur. Pour l'instant fixe ; plus tard elle dépendra de la Force.
function GameConfig.rangeFor(_profile: any): number
	return GameConfig.MAX_RANGE
end

return GameConfig
