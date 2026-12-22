--!strict
-- TOUTE l'économie de Throw the Car, au même endroit (étape 3). Les autres modules de config
-- (ZoneConfig, RarityConfig, TrainingConfig, HookConfig, RebirthConfig, GameConfig) lisent leurs
-- chiffres ici et ne gardent que la présentation (noms, couleurs, modèles, effets).
-- Pour équilibrer : changer une valeur ici, puis relancer le simulateur
-- (ServerStorage.DevTools.EconomySim, voir Obsidian « Économie ») et comparer aux cibles :
--   zone 2 en ~5 min, zone 4 en ~30 min, zone 8 en plusieurs heures (joueur actif, sans renaissance).
-- Réglage du 22/12/2026 (simulateur scratchpad eco/sim.py, joueur actif, un lancer toutes les 10 s) :
--   zone 2 5 min, zone 4 24 min, zone 5 35 min, zone 6 1 h 10, zone 7 2 h 55, zone 8 4 h 20,
--   dernier crochet vers 6 h 30. Chaque achat tombe quand le joueur arrive dans la zone qui va avec.

local Economy = {}

-- Zones de la route (index 1 à 8) : Force minimale pour y entrer et y lancer, et part (%) de chaque
-- rareté au tirage. Une rareté sans voiture dans la zone est ignorée (voir Shared/Odds.luau).
Economy.ZONES = {
	{ force = 0, odds = { Common = 70, Uncommon = 22, Rare = 6.5, Epic = 1.3, Legendary = 0.18, Mythic = 0.019, Secret = 0.001 } },
	{ force = 400, odds = { Common = 52, Uncommon = 30, Rare = 13, Epic = 4, Legendary = 0.9, Mythic = 0.09, Secret = 0.01 } },
	{ force = 1300, odds = { Common = 35, Uncommon = 33, Rare = 21, Epic = 8.5, Legendary = 2.2, Mythic = 0.27, Secret = 0.03 } },
	{ force = 5000, odds = { Common = 22, Uncommon = 30, Rare = 28, Epic = 15, Legendary = 4.3, Mythic = 0.63, Secret = 0.07 } },
	{ force = 20000, odds = { Common = 12, Uncommon = 24, Rare = 30, Epic = 23, Legendary = 9, Mythic = 1.8, Secret = 0.2, Divine = 0.005 } },
	{ force = 120000, odds = { Common = 6, Uncommon = 16, Rare = 28, Epic = 29, Legendary = 16, Mythic = 4.5, Secret = 0.5, Divine = 0.015 } },
	{ force = 1500000, odds = { Common = 3, Uncommon = 10, Rare = 22, Epic = 32, Legendary = 23, Mythic = 8.8, Secret = 1.2, Divine = 0.05 } },
	{ force = 5000000, odds = { Common = 1, Uncommon = 5, Rare = 15, Epic = 30, Legendary = 30, Mythic = 16, Secret = 3, Divine = 0.12 } },
}

-- Multiplicateur de valeur par zone d'origine de la voiture (index 1 à 8) : une voiture d'une zone
-- élevée vaut plus et rapporte plus qu'une voiture de la même rareté trouvée plus bas.
Economy.ZONE_MULT = { 1, 2, 4, 8, 16, 32, 64, 128 }

-- Raretés : prix de vente et revenu passif ($/s) de base d'une voiture (× le multiplicateur de la
-- voiture, CarRoster, × ZONE_MULT de sa zone). weight = probabilité affichée quand une zone ne précise rien.
Economy.RARITIES = {
	-- Échelle des jeux de collection du genre : quelques $/s au début, des millions à la fin ; la vente
	-- rapporte 60 s de revenu (garder une voiture vaut presque toujours mieux que la vendre).
	Common = { value = 300, income = 5, weight = 55 },
	Uncommon = { value = 1200, income = 20, weight = 25 },
	Rare = { value = 4800, income = 80, weight = 12 },
	Epic = { value = 21000, income = 350, weight = 5.5 },
	Legendary = { value = 90000, income = 1500, weight = 2 },
	Mythic = { value = 420000, income = 7000, weight = 0.45 },
	Secret = { value = 2400000, income = 40000, weight = 0.05 },
	Divine = { value = 15000000, income = 250000, weight = 0.01 },
}

-- Paliers du tir à la corde (index = niveau) : prix pour l'atteindre et Force par traction.
Economy.TRAINING = {
	{ cost = 0, gain = 2 },
	{ cost = 1000, gain = 5 },
	{ cost = 20000, gain = 8 },
	{ cost = 400000, gain = 20 },
	{ cost = 8000000, gain = 55 },
	{ cost = 160000000, gain = 150 },
	{ cost = 3000000000, gain = 400 },
	{ cost = 60000000000, gain = 1000 },
}
Economy.PULLS = 8 -- tractions par passage de la voiture
Economy.PULL_TIME = 1.25 -- secondes par traction
Economy.RESET_TIME = 1.8 -- secondes pour que la voiture revienne au départ

-- Crochets (par id) : prix et multiplicateur de chance.
Economy.HOOKS = {
	rusty = { price = 0, luck = 1 },
	steel = { price = 40000, luck = 1.25 },
	tow = { price = 1000000, luck = 1.5 },
	magnet = { price = 20000000, luck = 2 },
	magma = { price = 400000000, luck = 2.5 },
	crystal = { price = 6000000000, luck = 3 },
	astral = { price = 100000000000, luck = 4 },
	celestial = { price = 1500000000000, luck = 5 },
}

-- Renaissance : coût de la n-ième = BASE × GROWTH^(n-1), bonus permanent de +BONUS par renaissance.
Economy.REBIRTH = {
	BASE_MONEY = 5000000000,
	MONEY_GROWTH = 3,
	BASE_FORCE = 120000,
	FORCE_GROWTH = 2.5,
	BONUS = 0.5,
	MAX = 50,
}

-- Jetons de relance et garage
Economy.START_TOKENS = 3 -- jetons d'un nouveau joueur
Economy.TOKEN_EVERY = 8 -- un jeton offert toutes les N voitures récupérées
Economy.REROLL_LUCK = 5 -- multiplicateur de chance d'une relance
Economy.CAR_LIMIT = 200 -- voitures possédées au maximum

-- Grand Prix de la ville (étape 5) : gros bonus pour le podium, petit bonus pour les autres.
-- Argent = max(MIN, SECONDS × revenu passif du joueur) : le bonus suit la progression.
Economy.GRAND_PRIX = {
	PODIUM = {
		{ seconds = 600, min = 250000, tokens = 3 }, -- 1er : 10 min de revenu
		{ seconds = 400, min = 150000, tokens = 2 },
		{ seconds = 250, min = 100000, tokens = 1 },
	},
	OTHERS = { seconds = 60, min = 25000, tokens = 0 },
}

-- Gacha des pilotes (PilotConfig) : prix des œufs, chance de chaque rareté (en %, partagée entre les
-- pilotes de cette rareté dans l'œuf), bonus de revenu (%) d'un pilote équipé × multiplicateur de l'œuf.
Economy.GACHA = {
	PRICES = { bronze = 50000, silver = 50000000, gold = 50000000000 },
	ODDS = { Common = 55, Uncommon = 28, Rare = 11, Epic = 4.5, Legendary = 1.2, Mythic = 0.25, Secret = 0.05 },
	BONUS = { Common = 5, Uncommon = 10, Rare = 20, Epic = 40, Legendary = 80, Mythic = 150, Secret = 300 },
	EGG_MULT = { bronze = 1, silver = 2.5, gold = 6 },
	CREW = 3, -- pilotes équipés au maximum (un par marche du podium)
}

-- Récompenses ponctuelles
Economy.SECRET_ISLET = 25000 -- coffre de l'îlot secret (une fois)

return Economy
