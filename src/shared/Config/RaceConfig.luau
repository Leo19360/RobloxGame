--!strict
-- Grand Prix de la ville (étape 5) : course AUTOMATIQUE sur le circuit urbain (TownData.circuit).
-- Pendant l'événement, la meilleure voiture de chaque joueur (la plus chère de sa collection) est
-- choisie et court seule contre les autres. Le serveur tire la course à l'avance (temps de chaque tour),
-- les clients la rejouent : personne ne peut tricher. Les 3 premiers gagnent un gros bonus, les autres
-- un petit (montants dans EconomyConfig.GRAND_PRIX).

local RaceConfig = {
	-- Planning (heure du serveur)
	INTERVAL = 10 * 60, -- un Grand Prix toutes les 10 minutes
	ANNOUNCE = 60, -- annonce « Grand Prix dans 1 min » avant le départ
	MAX_CARS = 6, -- une voiture par case de la grille
	MIN_CARS = 4, -- des pilotes de la ville complètent la grille jusqu'à ce nombre
	LAPS = 3,
	-- Feux de départ façon F1 (StartLights) : apparition du panneau, une colonne rouge toutes les LIGHT_STEP s,
	-- puis attente tirée au hasard par le serveur entre HOLD_MIN et HOLD_MAX avant que tout passe au vert.
	LIGHTS = 5,
	LIGHTS_APPEAR = 1.6,
	LIGHT_STEP = 1.0,
	HOLD_MIN = 0.8,
	HOLD_MAX = 2.6,
	RESULTS_TIME = 12, -- secondes d'affichage du podium après l'arrivée du dernier

	-- Vitesse moyenne d'une voiture sur un tour (studs/s) : BASE × (multiplicateur de vitesse de la voiture,
	-- Shared.CarSpeed : zone et rareté) ^ SPEED_POWER, puis × (1 ± VARIANCE) tirée à chaque tour.
	-- VARIANCE reste petite : une voiture d'une zone plus haute arrive devant ; le hasard départage les voitures
	-- de la même zone.
	BASE_SPEED = 62,
	SPEED_POWER = 0.6, -- adoucit l'écart pour que les courses restent serrées (Divin zone 8 : × 1,95)
	BOT_ZONE_SPREAD = 1, -- pilotes de la ville : voitures de la zone de la meilleure voiture en course, ou jusqu'à 1 zone en dessous
	VARIANCE = 0.04,
	START_STAGGER = 0.15, -- secondes d'écart au départ entre deux cases de la grille

	-- Pilotes de la ville (complètent la grille, ne gagnent rien)
	BOT_NAMES = { "Gégé la Dépanneuse", "Mamie Turbo", "Le Baron du Port", "Nina Nitro", "Capitaine Pneu", "Rico Rallye" },
}

return RaceConfig
