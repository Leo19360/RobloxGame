--!strict
-- Rétention (étape 6) : récompenses de connexion, quêtes du jour, classements.
-- Les jours sont comptés en UTC par le serveur : jour = os.time() // 86400 (minuit UTC = 1 h à Paris en hiver).
-- Les gains d'argent suivent la progression : max(min, secondes × revenu passif par seconde).

local RetentionConfig = {}

RetentionConfig.DAY_SECONDS = 86400

-- Connexion : cycle de 7 jours. Rater un jour remet la série à 1.
RetentionConfig.LOGIN = {
	{ seconds = 60, min = 5000, tokens = 1 },
	{ seconds = 90, min = 10000, tokens = 1 },
	{ seconds = 120, min = 20000, tokens = 2 },
	{ seconds = 180, min = 35000, tokens = 2 },
	{ seconds = 240, min = 50000, tokens = 3 },
	{ seconds = 300, min = 80000, tokens = 3 },
	{ seconds = 900, min = 250000, tokens = 6, special = true }, -- jour 7 : coffre
}
-- Paliers de série : bonus en plus de la récompense du jour
RetentionConfig.STREAK_BONUS = {
	[14] = { tokens = 10 },
	[30] = { tokens = 25 },
}

-- Quêtes du jour : QUESTS_PER_DAY tirées parmi QUESTS (une par type au plus), même tirage pour toute la journée.
-- stat : ce qui est compté (voir PlayerDataService.track) ; goal : objectif ; money/tokens : récompense
RetentionConfig.QUESTS_PER_DAY = 3
RetentionConfig.QUESTS = {
	{ id = "capture", stat = "capture", text = "Garde %d voitures", goals = { 8, 15, 25 }, seconds = 150, min = 15000, tokens = 1 },
	{ id = "sell", stat = "sell", text = "Vends %d voitures", goals = { 5, 10, 20 }, seconds = 150, min = 15000, tokens = 1 },
	{ id = "rare", stat = "rare", text = "Obtiens %d voitures Rares ou mieux", goals = { 1, 3, 5 }, seconds = 240, min = 30000, tokens = 2 },
	{ id = "reroll", stat = "reroll", text = "Utilise %d jetons de relance", goals = { 2, 4 }, seconds = 120, min = 15000, tokens = 2 },
	{ id = "train", stat = "train", text = "Gagne %d tirs à la corde", goals = { 10, 25, 50 }, seconds = 150, min = 15000, tokens = 1 },
	{ id = "race", stat = "race", text = "Participe à %d Grand Prix", goals = { 1, 2 }, seconds = 200, min = 25000, tokens = 2 },
	{ id = "podium", stat = "podium", text = "Finis %d fois sur le podium du Grand Prix", goals = { 1 }, seconds = 300, min = 40000, tokens = 3 },
	{ id = "earn", stat = "earn", text = "Gagne %s $", goals = { 600, 1200 }, earnGoal = true, seconds = 200, min = 20000, tokens = 1 },
}
-- Bonus quand les quêtes du jour sont toutes réclamées
RetentionConfig.ALL_QUESTS_BONUS = { seconds = 300, min = 50000, tokens = 3 }

-- Classements : OrderedDataStore par classement, clé = UserId, score entier.
RetentionConfig.BOARDS = {
	{ id = "force", store = "LB_Force_v1", title = "FORCE", unit = "" },
	{ id = "collection", store = "LB_Collection_v1", title = "COLLECTION", unit = " $" }, -- valeur totale des voitures possédées
	{ id = "grandprix", store = "LB_GrandPrix_v1", title = "GRAND PRIX", unit = " pts" }, -- 3 / 2 / 1 points par podium
}
RetentionConfig.BOARD_SIZE = 10
RetentionConfig.BOARD_REFRESH = 300 -- lecture des tops toutes les 5 min (un appel par classement)
RetentionConfig.BOARD_WRITE = 180 -- écriture des scores des joueurs présents toutes les 3 min (et au départ)
RetentionConfig.PODIUM_POINTS = { 3, 2, 1 }

return RetentionConfig
