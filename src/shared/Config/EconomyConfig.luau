--!strict
-- TOUTE l'économie de Throw the Car, au même endroit (étape 3). Les autres modules de config
-- (ZoneConfig, RarityConfig, TrainingConfig, HookConfig, RebirthConfig, GameConfig) lisent leurs
-- chiffres ici et ne gardent que la présentation (noms, couleurs, modèles, effets).
-- Pour équilibrer : changer une valeur ici, puis relancer le simulateur
-- (ServerStorage.DevTools.EconomySim, voir Obsidian « Économie ») et comparer aux cibles :
--   zone 2 en ~5 min, zone 4 en ~30 min, zone 8 en plusieurs heures (joueur actif, sans renaissance).

local Economy = {}

-- Zones de la route (index 1 à 8) : Force minimale pour y entrer et y lancer, et part (%) de chaque
-- rareté au tirage. Une rareté sans voiture dans la zone est ignorée (voir Shared/Odds.luau).
Economy.ZONES = {
	{ force = 0, odds = { Common = 70, Uncommon = 22, Rare = 6.5, Epic = 1.3, Legendary = 0.18, Mythic = 0.019, Secret = 0.001 } },
	{ force = 100, odds = { Common = 52, Uncommon = 30, Rare = 13, Epic = 4, Legendary = 0.9, Mythic = 0.09, Secret = 0.01 } },
	{ force = 600, odds = { Common = 35, Uncommon = 33, Rare = 21, Epic = 8.5, Legendary = 2.2, Mythic = 0.27, Secret = 0.03 } },
	{ force = 2500, odds = { Common = 22, Uncommon = 30, Rare = 28, Epic = 15, Legendary = 4.3, Mythic = 0.63, Secret = 0.07 } },
	{ force = 10000, odds = { Common = 12, Uncommon = 24, Rare = 30, Epic = 23, Legendary = 9, Mythic = 1.8, Secret = 0.2, Divine = 0.005 } },
	{ force = 40000, odds = { Common = 6, Uncommon = 16, Rare = 28, Epic = 29, Legendary = 16, Mythic = 4.5, Secret = 0.5, Divine = 0.015 } },
	{ force = 150000, odds = { Common = 3, Uncommon = 10, Rare = 22, Epic = 32, Legendary = 23, Mythic = 8.8, Secret = 1.2, Divine = 0.05 } },
	{ force = 500000, odds = { Common = 1, Uncommon = 5, Rare = 15, Epic = 30, Legendary = 30, Mythic = 16, Secret = 3, Divine = 0.12 } },
}

-- Raretés : prix de vente et revenu passif ($/s) de base d'une voiture (× le multiplicateur de la
-- voiture, CarRoster). weight = probabilité affichée quand une zone ne précise rien.
Economy.RARITIES = {
	Common = { value = 100, income = 1, weight = 55 },
	Uncommon = { value = 350, income = 3, weight = 25 },
	Rare = { value = 1200, income = 9, weight = 12 },
	Epic = { value = 4500, income = 28, weight = 5.5 },
	Legendary = { value = 18000, income = 90, weight = 2 },
	Mythic = { value = 75000, income = 300, weight = 0.45 },
	Secret = { value = 400000, income = 1200, weight = 0.05 },
	Divine = { value = 2500000, income = 6000, weight = 0.01 },
}

-- Paliers du tir à la corde (index = niveau) : prix pour l'atteindre et Force par traction.
Economy.TRAINING = {
	{ cost = 0, gain = 1 },
	{ cost = 300, gain = 3 },
	{ cost = 2000, gain = 8 },
	{ cost = 10000, gain = 20 },
	{ cost = 50000, gain = 50 },
	{ cost = 250000, gain = 130 },
	{ cost = 1200000, gain = 330 },
	{ cost = 6000000, gain = 850 },
}
Economy.PULLS = 8 -- tractions par passage de la voiture
Economy.PULL_TIME = 1.25 -- secondes par traction
Economy.RESET_TIME = 1.8 -- secondes pour que la voiture revienne au départ

-- Crochets (par id) : prix et multiplicateur de chance.
Economy.HOOKS = {
	rusty = { price = 0, luck = 1 },
	steel = { price = 2500, luck = 1.25 },
	tow = { price = 15000, luck = 1.5 },
	magnet = { price = 60000, luck = 2 },
	magma = { price = 250000, luck = 2.5 },
	crystal = { price = 1000000, luck = 3 },
	astral = { price = 5000000, luck = 4 },
	celestial = { price = 25000000, luck = 5 },
}

-- Renaissance : coût de la n-ième = BASE × GROWTH^(n-1), bonus permanent de +BONUS par renaissance.
Economy.REBIRTH = {
	BASE_MONEY = 50000,
	MONEY_GROWTH = 4,
	BASE_FORCE = 2500,
	FORCE_GROWTH = 3,
	BONUS = 0.5,
	MAX = 50,
}

-- Jetons de relance et garage
Economy.START_TOKENS = 3 -- jetons d'un nouveau joueur
Economy.TOKEN_EVERY = 8 -- un jeton offert toutes les N voitures récupérées
Economy.REROLL_LUCK = 5 -- multiplicateur de chance d'une relance
Economy.CAR_LIMIT = 200 -- voitures possédées au maximum

-- Récompenses ponctuelles
Economy.SECRET_ISLET = 2500 -- coffre de l'îlot secret (une fois)

return Economy
