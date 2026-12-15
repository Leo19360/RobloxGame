--!strict
-- Panneau admin : qui y a accès et les bornes des commandes. Toute la logique et toutes les
-- vérifications sont sur le serveur (AdminService) ; le client ne fait qu'afficher.

return {
	-- Comptes admin (UserId). Le propriétaire du jeu est toujours admin (compte ou groupe, rang ci-dessous).
	USER_IDS = { 465970245 } :: { number },
	-- Jeu de groupe : rang minimum pour être admin (255 = propriétaire du groupe).
	GROUP_MIN_RANK = 254,
	-- En Studio, tout testeur est admin (pratique pour les tests à plusieurs joueurs locaux).
	STUDIO_ALL_ADMINS = true,

	-- Bornes des commandes (une valeur hors bornes est ramenée dedans)
	MAX_MONEY = 1e15,
	MAX_FORCE = 1e9,
	MAX_TOKENS = 100000,
	MAX_TRAIN_LEVEL = 100,
	MAX_CARS_GRANT = 50, -- voitures données d'un coup
	MAX_WALKSPEED = 200,
	MAX_JUMP = 300,

	-- Boosts du serveur (chance du crochet, revenus des bases, gains de Force) : multiplicateurs et durées proposés
	BOOST_MULTS = { 2, 3, 5, 10 } :: { number },
	BOOST_MINUTES = { 5, 15, 30, 60 } :: { number },

	-- Montants proposés en un clic dans la fiche d'un joueur
	GIVE_PRESETS = {
		money = { 1e3, 1e6, 1e9, 1e12 },
		force = { 100, 1e4, 1e6, 1e8 },
		tokens = { 10, 100, 1000 },
	} :: { [string]: { number } },
	-- Vitesse et saut proposés pour son propre personnage
	SPEED_CHOICES = { 16, 32, 64, 120 } :: { number },
	JUMP_CHOICES = { 50, 100, 200 } :: { number },

	-- Bannissement (Players:BanAsync) : durées proposées en heures, 0 = définitif
	BAN_HOURS = { 1, 24, 168, 0 } :: { number },

	-- Annonce à tout le serveur : filtrée par TextService, une toutes les 10 s au plus
	ANNOUNCE_MAX_LEN = 140,
	ANNOUNCE_COOLDOWN = 10,

	-- Appels au serveur : au plus CALLS_PER_SECOND par admin
	CALLS_PER_SECOND = 12,
	-- Journal des actions gardé en mémoire (ce serveur)
	LOG_SIZE = 200,
	-- Voiture posée devant l'admin pour la regarder : supprimée après ce délai (s)
	SHOWCASE_SECONDS = 90,
}
