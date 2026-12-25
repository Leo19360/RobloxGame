--!strict
-- TOUTE l'économie de Throw the Car, au même endroit (étape 3). Les autres modules de config
-- (ZoneConfig, RarityConfig, TrainingConfig, HookConfig, RebirthConfig, GameConfig) lisent leurs
-- chiffres ici et ne gardent que la présentation (noms, couleurs, modèles, effets).
-- Pour équilibrer : changer une valeur ici, puis relancer le simulateur
-- (ServerStorage.DevTools.EconomySim, voir Obsidian « Économie ») et comparer aux cibles :
--   zone 2 en ~5 min, zone 4 en ~20 min, zone 8 en ~3 h (joueur actif, avec renaissances).
-- LA SUITE LOGIQUE (léo, 23/12/2026) : l'argent achète la corde, la corde donne la Force, la Force ouvre la zone,
-- la zone donne de meilleures voitures, donc plus d'argent. La renaissance suit les zones (la 1re demande la
-- Force de la zone 5). Tout gain qui n'est pas une voiture (course, quêtes, connexion) se compte en secondes du
-- revenu du joueur, avec un minimum au niveau d'un débutant.
-- Réglage du 23/12/2026. Simulateur, médiane de 9 parties, moitié du temps à lancer, 70 % de clics justes :
--   zones 2 à 8 : 4 min, 8 min, 16 min, 26 min, 40 min, 1 h 19, 2 h 38 (sans cliquer : zone 8 à 3 h 18) ;
--   renaissances 1 à 10 : 28 min, 43 min, 57 min, 1 h 19, 1 h 42, 2 h 04, 2 h 38, 3 h 20, 4 h 12, 5 h 14, puis une par
--   heure environ. Pilotes, quêtes et boosts ne sont pas simulés.

local Economy = {}

-- Zones de la route (index 1 à 8) : Force minimale pour y entrer et y lancer, et part (%) de chaque
-- rareté au tirage. Une rareté sans voiture dans la zone est ignorée (voir Shared/Odds.luau).
-- Mêmes ordres de grandeur dans toutes les zones (léo, 25/12/2026), sans chance : Rare 1/10 à 1/20, Épique vers 1/100, Légendaire vers 1/1 500,
-- Mythique 1/20 000 à 1/50 000, puis par voiture Secret vers 1/1 M et Divin vers 1/1 B. Les plus rares
-- s'obtiennent en cumulant la chance (crochet, jauge, relance, lancer super chanceux) : voir Shared/Odds.luau.
Economy.ZONES = {
	{ force = 0, odds = { Common = 74, Uncommon = 20, Rare = 5, Epic = 0.6, Legendary = 0.06, Mythic = 0.002 } },
	{ force = 400, odds = { Common = 70, Uncommon = 24, Rare = 5, Epic = 0.6, Legendary = 0.06, Mythic = 0.002 } },
	{ force = 1300, odds = { Common = 65, Uncommon = 28, Rare = 5.5, Epic = 0.65, Legendary = 0.06, Mythic = 0.002, Secret = 100 / 3e6 } },
	{ force = 5000, odds = { Common = 60, Uncommon = 33, Rare = 6, Epic = 0.7, Legendary = 0.06, Mythic = 0.0022, Secret = 100 / 2.5e6 } },
	{ force = 20000, odds = { Common = 55, Uncommon = 37, Rare = 6.5, Epic = 0.75, Legendary = 0.065, Mythic = 0.0025, Secret = 100 / 1e6, Divine = 100 / 3e9 } },
	{ force = 100000, odds = { Common = 50, Uncommon = 42, Rare = 7, Epic = 0.8, Legendary = 0.07, Mythic = 0.0028, Secret = 100 / 7.5e5, Divine = 100 / 2e9 } },
	{ force = 800000, odds = { Common = 40, Uncommon = 52, Rare = 7, Epic = 0.8, Legendary = 0.07, Mythic = 0.0033, Secret = 100 / 5e5, Divine = 100 / 5e8 } },
	{ force = 5000000, odds = { Common = 30, Uncommon = 62, Rare = 7, Epic = 0.8, Legendary = 0.07, Mythic = 0.004, Secret = 100 / 1e6, Divine = 100 / 1e9 } },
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
-- Bulles du tir à la corde : une toutes les EVERY tractions, visible LIFE secondes. Touchée, elle multiplie la Force
-- d'une traction : ×2 au départ. CHAIN bulles touchées d'affilée font monter d'un cran, jusqu'à ×MAX ; une bulle ratée
-- fait redescendre d'un cran (léo, 25/12/2026).
Economy.BUBBLE = { EVERY = 4, LIFE = 2.4, CHAIN = 5, MAX = 5 }
Economy.PULLS = 8 -- tractions par passage de la voiture
Economy.PULL_TIME = 1.25 -- secondes par traction
Economy.RESET_TIME = 1.8 -- secondes pour que la voiture revienne au départ

-- Crochets (par id) : prix et multiplicateur de chance.
Economy.HOOKS = {
	rusty = { price = 0, luck = 1 },
	steel = { price = 20000, luck = 1.25 },
	pirate = { price = 90000, luck = 1.4 },
	tow = { price = 400000, luck = 1.5 },
	scorpion = { price = 2000000, luck = 1.75 },
	magnet = { price = 10000000, luck = 2 },
	claw = { price = 50000000, luck = 2.25 },
	magma = { price = 250000000, luck = 2.5 },
	candy = { price = 1600000000, luck = 2.75 },
	crystal = { price = 10000000000, luck = 3 },
	dragon = { price = 90000000000, luck = 3.5 },
	astral = { price = 800000000000, luck = 4 },
	void = { price = 6500000000000, luck = 4.5 },
	celestial = { price = 50000000000000, luck = 5 },
}

-- Renaissance : STEPS[n] = ce que demande la n-ième. La Force suit les zones : 1re = zone 5, 2e = zone 6,
-- 4e = zone 7, 7e = zone 8. L'argent représente quelques minutes du revenu qu'on a à ce moment-là.
-- Après la dernière ligne, chaque renaissance demande LATE_GROWTH fois plus. BONUS : +50 % chacune, pour toujours.
Economy.REBIRTH = {
	STEPS = {
		{ force = 20000, money = 250000000 },
		{ force = 100000, money = 5000000000 },
		{ force = 400000, money = 40000000000 },
		{ force = 800000, money = 120000000000 },
		{ force = 1500000, money = 800000000000 },
		{ force = 3000000, money = 2500000000000 },
		{ force = 5000000, money = 8000000000000 },
		{ force = 7000000, money = 20000000000000 },
		{ force = 10000000, money = 50000000000000 },
		{ force = 13000000, money = 100000000000000 },
	},
	LATE_GROWTH = 1.07,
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

-- Grand Prix de la ville (étape 5) : la récompense dépend de la place ET du revenu du joueur.
-- Argent = max(min, seconds × argent par seconde du joueur), calculé par Race.reward. Une course (toutes les
-- 10 min) est un coup de pouce, jamais plus que ce que la base rapporte entre deux courses.
Economy.GRAND_PRIX = {
	PODIUM = {
		{ seconds = 90, min = 500, tokens = 3 }, -- 1er : 1 min 30 de revenu
		{ seconds = 60, min = 300, tokens = 2 },
		{ seconds = 40, min = 200, tokens = 1 },
	},
	OTHERS = { seconds = 15, min = 100, tokens = 0 },
}

-- Gacha des pilotes (PilotConfig) : prix des œufs, chance de chaque rareté (en %, partagée entre les
-- pilotes de cette rareté dans l'œuf), bonus d'argent (%) d'un pilote équipé × multiplicateur de l'œuf.
-- FORCE : bonus de Force (%) à chaque traction, × FORCE_EGG_MULT. Plus petit que le bonus d'argent : la Force ouvre
-- les zones, un trop gros bonus ferait sauter des zones entières.
-- SELL : prix de vente d'un pilote, en part du prix de son œuf. En moyenne un œuf revendu rend 27 % de son
-- prix : ouvrir pour revendre fait toujours perdre de l'argent (vérifié au démarrage par PilotConfig).
Economy.GACHA = {
	PRICES = { bronze = 50000, silver = 50000000, gold = 100000000000 },
	ODDS = { Common = 55, Uncommon = 28, Rare = 11, Epic = 4.5, Legendary = 1.2, Mythic = 0.25, Secret = 0.05 },
	BONUS = { Common = 5, Uncommon = 10, Rare = 20, Epic = 40, Legendary = 80, Mythic = 150, Secret = 300 },
	EGG_MULT = { bronze = 1, silver = 2.5, gold = 6, neon = 4, galaxie = 8, pass = 4 },
	FORCE = { Common = 3, Uncommon = 5, Rare = 8, Epic = 15, Legendary = 30, Mythic = 60, Secret = 120 },
	FORCE_EGG_MULT = { bronze = 1, silver = 2, gold = 3, neon = 2.5, galaxie = 4, pass = 2.5 },
	SELL = { Common = 0.1, Uncommon = 0.2, Rare = 0.4, Epic = 0.8, Legendary = 3, Mythic = 10, Secret = 30 },
	CREW = 3, -- pilotes équipés au maximum (un par marche du podium)
	-- Œufs spéciaux de la boutique Robux (neon, galaxie) : un pilote par rareté, chances en % (somme = 100)
	PAID_ODDS = { Rare = 50, Epic = 30, Legendary = 14, Mythic = 5, Secret = 1 },
}

-- Avantages achetés en Robux (passes : RobuxConfig ; appliqués par server/Services/Perks). Ils multiplient ce que le
-- joueur gagne déjà : la suite logique argent → corde → Force → zone reste la même, elle va juste plus vite.
Economy.PERKS = {
	MONEY = 2, -- passe « Argent x2 » : revenu de la base et vente des voitures
	FORCE = 2, -- passe « Force x2 » : chaque traction
	LUCK = 2, -- passe « Chance x2 » : chaque lancer
	VIP = { money = 1.25, force = 1.25, luck = 1.25, lucky = 3 }, -- lucky : lancers super chanceux offerts chaque jour
	SUPER_LUCK = 10, -- un lancer super chanceux : chance × 10 (en plus du crochet et de la jauge)
}

-- Atelier de la colline (TuningConfig) : tout se paie en secondes du revenu de la voiture elle-même, donc le prix suit
-- la voiture. Moteur : COST[n] = prix du niveau n ; chaque niveau ajoute INCOME au revenu (et au prix de vente) et SPEED
-- à la vitesse. Cinq niveaux = +20 % de revenu et +12,5 % de vitesse, moins que l'écart entre deux zones (x10 et +15 %) :
-- une voiture d'une zone plus avancée reste meilleure.
Economy.TUNING = {
	ENGINE = { INCOME = 0.04, SPEED = 0.025, COST = { 30, 60, 120, 240, 480 } },
	COSMETIC = { basic = 20, rare = 60, epic = 180 }, -- peinture, roues, aileron : prix selon la gamme
	MIN = 50, -- jamais moins ($)
}

-- Voitures à part (CarStats) : revenu = share × la meilleure voiture normale du joueur (min $/s au moins), vitesse =
-- celle de sa zone la plus avancée × (1 + speed). hyper : hypercar payante ; pass : voiture du pass de combat.
Economy.SPECIAL_CARS = {
	hyper = { share = 1.5, min = 25, speed = 0.12 },
	pass = { share = 1.25, min = 15, speed = 0.1 },
}

-- Boutique Robux (RobuxConfig). L'argent et la Force vendus suivent le joueur, comme tout le reste du jeu : des secondes
-- de son revenu et des minutes de son tir à la corde, passes et pilotes compris. min : pour un débutant presque sans revenu.
-- Un plus gros lot donne plus par Robux, avec un bonus de plus en plus petit (vérifié au démarrage par RobuxConfig).
-- DOUBLE : un pilote spécial déjà possédé devient aussitôt de la Force (minutes de tir à la corde) : jamais un achat perdu.
Economy.ROBUX = {
	MONEY = {
		{ seconds = 900, min = 5000 },
		{ seconds = 2100, min = 12000 },
		{ seconds = 6000, min = 34000 },
		{ seconds = 18000, min = 100000 },
	},
	FORCE = { 10, 25, 70 },
	DOUBLE = { Rare = 15, Epic = 30, Legendary = 60, Mythic = 180, Secret = 600 },
}

-- Pass de combat (BattlePassConfig). XP : points gagnés par action (statistiques de PlayerDataService.track ; train = une
-- traction). Le palier 2 coûte FIRST points, chaque palier suivant STEP de plus : 22 040 points pour les 30. Les quêtes
-- et la connexion en donnent 480 par jour ; avec une quarantaine de minutes de jeu, il faut environ trois semaines.
-- Argent : en minutes de revenu, MIN $ par minute au moins. DOUBLE : ce que le joueur a déjà devient de la Force (minutes).
Economy.PASS = {
	XP = { capture = 8, sell = 4, reroll = 4, train = 0.2, race = 40, podium = 40, quest = 120, login = 120 },
	FIRST = 200,
	STEP = 40,
	MIN = 350,
	DOUBLE = { look = 15, car = 60 },
}

-- Récompenses ponctuelles
Economy.SECRET_ISLET = 2500 -- coffre de l'îlot secret (une fois)

return Economy
