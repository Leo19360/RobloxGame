--!strict
-- TOUTE l'économie de Throw the Car, au même endroit (étape 3). Les autres modules de config
-- (ZoneConfig, RarityConfig, TrainingConfig, HookConfig, RebirthConfig, GameConfig) lisent leurs
-- chiffres ici et ne gardent que la présentation (noms, couleurs, modèles, effets).
-- Pour équilibrer : changer une valeur ici, puis relancer le simulateur
-- (ServerStorage.DevTools.EconomySim, voir Obsidian « Économie ») et comparer aux cibles :
--   zone 2 en ~5 min, zone 4 en ~30 min, zone 8 en plusieurs heures (joueur actif, sans renaissance).
-- Réglage du 22/12/2026 (soir : bonus de clic et paliers 6 à 8 du tir à la corde renforcés). Simulateur, joueur
-- qui passe la moitié de son temps à lancer et l'autre au tir à la corde, médiane de 9 parties :
--   sans cliquer : zone 2 5 min, zone 4 20 min, zone 5 33 min, zone 6 1 h, zone 7 2 h 30, zone 8 4 h 30 ;
--   70 % de clics justes : 4 min, 16 min, 26 min, 48 min, 2 h, 3 h 30 ;
--   (avant ce réglage) base niveau 2 4 min, 3 10 min, 4 16 min, 5 28 min, 6 45 min, 7 1 h 25, 8 4 h.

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

-- Multiplicateur de valeur par zone d'origine de la voiture (index 1 à 8). RÈGLE (léo, 22/12/2026) : la zone
-- compte d'abord, la rareté ensuite.
--   * Commun à Mythique : moins que toute voiture de la zone suivante.
--   * Secret (dur à avoir) : légèrement plus que les Légendaires de la zone suivante, moins que ses Mythiques.
--   * Divin : légèrement plus que les Mythiques de la zone suivante.
--   * Deux zones d'écart : la zone la plus haute gagne toujours.
Economy.ZONE_MULT = { 1, 10, 100, 1000, 10000, 100000, 1000000, 10000000 }

-- Raretés : prix de vente et revenu passif ($/s) de base d'une voiture (× le multiplicateur de la
-- voiture, CarRoster, × ZONE_MULT de sa zone). weight = probabilité affichée quand une zone ne précise rien.
Economy.RARITIES = {
	-- Échelle des jeux de collection du genre : quelques $/s au début, des milliards à la fin.
	-- Une rareté bat toujours la rareté d'en dessous dans la même zone. La vente rapporte 60 s de revenu (garder une voiture vaut presque toujours mieux que la vendre).
	Common = { value = 300, income = 5, weight = 55 },
	Uncommon = { value = 420, income = 7, weight = 25 },
	Rare = { value = 600, income = 10, weight = 12 },
	Epic = { value = 840, income = 14, weight = 5.5 },
	Legendary = { value = 1200, income = 20, weight = 2 },
	Mythic = { value = 1650, income = 27.5, weight = 0.45 },
	-- spread : part gardée du multiplicateur propre à la voiture (CarRoster), pour rester « légèrement » au-dessus
	Secret = { value = 14100, income = 235, weight = 0.05, spread = 0.25 },
	Divine = { value = 19200, income = 320, weight = 0.01, spread = 0.25 },
}

-- Paliers du tir à la corde (index = niveau) : prix pour l'atteindre et Force par traction.
Economy.TRAINING = {
	{ cost = 0, gain = 2 },
	{ cost = 1000, gain = 5 },
	{ cost = 15000, gain = 8 },
	{ cost = 250000, gain = 20 },
	{ cost = 5000000, gain = 55 },
	{ cost = 120000000, gain = 180 },
	{ cost = 5000000000, gain = 550 },
	{ cost = 300000000000, gain = 1400 },
}
Economy.TAP_BONUS = 1.5 -- clic pile pendant la traction : Force de cette traction × 1,5 (sans clic : gain normal)
Economy.PULLS = 8 -- tractions par passage de la voiture
Economy.PULL_TIME = 1.25 -- secondes par traction
Economy.RESET_TIME = 1.8 -- secondes pour que la voiture revienne au départ

-- Crochets (par id) : prix et multiplicateur de chance.
Economy.HOOKS = {
	rusty = { price = 0, luck = 1 },
	steel = { price = 20000, luck = 1.25 },
	tow = { price = 400000, luck = 1.5 },
	magnet = { price = 10000000, luck = 2 },
	magma = { price = 250000000, luck = 2.5 },
	crystal = { price = 10000000000, luck = 3 },
	astral = { price = 800000000000, luck = 4 },
	celestial = { price = 50000000000000, luck = 5 },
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
Economy.CAR_LIMIT = 200 -- voitures possédées au maximum (base + garage)

-- Niveaux de la base (index = niveau) : voitures sur le circuit (les seules qui rapportent) et prix pour
-- l'atteindre. Les voitures en plus restent au garage, sans rapporter. Circuits et décors : BaseConfig.
Economy.BASE = {
	{ slots = 5, cost = 0 },
	{ slots = 8, cost = 4000 },
	{ slots = 11, cost = 60000 },
	{ slots = 14, cost = 1200000 },
	{ slots = 17, cost = 30000000 },
	{ slots = 20, cost = 1000000000 },
	{ slots = 23, cost = 80000000000 },
	{ slots = 26, cost = 10000000000000 },
}

-- Grand Prix de la ville (étape 5) : gros bonus pour le podium, petit bonus pour les autres.
-- Argent = max(MIN, SECONDS × revenu passif du joueur) : le bonus suit la progression.
Economy.GRAND_PRIX = {
	PODIUM = {
		{ seconds = 600, min = 25000, tokens = 3 }, -- 1er : 10 min de revenu
		{ seconds = 400, min = 15000, tokens = 2 },
		{ seconds = 250, min = 10000, tokens = 1 },
	},
	OTHERS = { seconds = 60, min = 2500, tokens = 0 },
}

-- Gacha des pilotes (PilotConfig) : prix des œufs, chance de chaque rareté (en %, partagée entre les
-- pilotes de cette rareté dans l'œuf), bonus de revenu (%) d'un pilote équipé × multiplicateur de l'œuf.
-- SELL : prix de vente d'un pilote, en part du prix de son œuf. En moyenne un œuf revendu rend 27 % de son
-- prix : ouvrir pour revendre fait toujours perdre de l'argent (vérifié au démarrage par PilotConfig).
Economy.GACHA = {
	PRICES = { bronze = 50000, silver = 50000000, gold = 100000000000 },
	ODDS = { Common = 55, Uncommon = 28, Rare = 11, Epic = 4.5, Legendary = 1.2, Mythic = 0.25, Secret = 0.05 },
	BONUS = { Common = 5, Uncommon = 10, Rare = 20, Epic = 40, Legendary = 80, Mythic = 150, Secret = 300 },
	EGG_MULT = { bronze = 1, silver = 2.5, gold = 6 },
	SELL = { Common = 0.1, Uncommon = 0.2, Rare = 0.4, Epic = 0.8, Legendary = 3, Mythic = 10, Secret = 30 },
	CREW = 3, -- pilotes équipés au maximum (un par marche du podium)
}

-- Récompenses ponctuelles
Economy.SECRET_ISLET = 10000 -- coffre de l'îlot secret (une fois)

return Economy
