--!strict
-- Icônes du HUD : pack « Simulator Icon Pack » de la boutique Roblox (asset 99176447965360), images
-- reprises par leur id. Style des tuiles et des fenêtres : « UIverse Main HUD Kit » (111515176976335).

local function id(n: number): string
	return "rbxassetid://" .. n
end

return {
	-- tuiles de la colonne de menus (nom de la tuile -> image)
	tiles = {
		RobuxButton = id(15403066964), -- magasin (boutique Robux)
		BattlePassButton = id(17368068524), -- récompenses
		base = id(15403180857), -- maison
		alley = id(16670799841), -- fusée
		training = id(17368490346), -- peinture (l'atelier de la colline)
		GarageButton = id(15402958715), -- inventaire
		CarIndexButton = id(127110909372919), -- index
		HooksButton = id(17368217589), -- boutique
		DailyButton = id(17368118782), -- quêtes
		RebirthButton = id(17368214873), -- renaissance
		LeaderboardsButton = id(12129301834), -- trophée
	} :: { [string]: string },
	-- lignes des statistiques (haut gauche)
	cash = id(15402858705),
	cars = id(15402958715),
	tokens = id(17368125421),
	income = id(15402870039),
	force = id(17368210998),
	strength = id(15403007921),
	left = id(15403018096),
	right = id(15403015683),
	back = id(17368177673),
	check = id(17368190066),
	lock = id(17368080973),
	robux = id(15403000023),
	-- articles de la boutique Robux (RobuxConfig)
	shop = {
		vip = id(16912465495),
		money2 = id(15402870039),
		force2 = id(15403007921),
		luck2 = id(17368085981),
		auto = id(16670799841),
		egg = id(17368104272),
		cash = { id(15402858705), id(15402864619), id(15402870039), id(15402872439) },
		lucky = id(17368085294),
	},
	-- rayons de l'atelier (AtelierController)
	tune = {
		paint = id(17368490346),
		wheels = id(17368089841),
		spoiler = id(17368045028),
		engine = id(17368052918),
	},
	-- habillage du HUD « plaques de course », dessiné par tools/hud_art.py (gris, teinté en jeu)
	art = {
		plate = id(140372322534331), -- plaque inclinée 320 x 128
		tile = id(110913968317537), -- tuile de menu
		slash = id(70917440909560), -- segment incliné
		pointer = id(109684821236432), -- flèche de la jauge
		gear = id(132141032895187), -- réglages
	},
	-- motif à picots des boutons et des fenêtres (kit UIverse)
	studs = id(6927295847),
	bodyStuds = id(112234904981076),
}
