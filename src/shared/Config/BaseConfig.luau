--!strict
-- Niveaux de la base : chaque amélioration donne quelques places de plus et un nouveau circuit
-- (tracé, relief, décor). Prix et places dans EconomyConfig.BASE.
--
-- Tracé : points de passage { x, z, hauteur, rayon du virage } dans le repère de la base (l'entrée est
-- vers -z). Shared/TrackPath en fait une boucle fermée : lignes droites, virages arrondis, pentes douces.
-- Règles à garder si on change un tracé (vérifiées le 22/12/2026) :
--   * x entre -45 et 45, z entre -59 et 65 (piste de 14 studs, haies à ±56) ;
--   * ne pas passer sur le podium des pilotes (0, -14) ni sur le tir à la corde (x ±25, z 0 à 55) ;
--   * entrée libre : à |x| < 12 devant le podium, la piste est au sol ou au-dessus de 10,5 studs ;
--   * deux morceaux qui se croisent ont au moins 11 studs de hauteur d'écart ;
--   * virages de 12 studs de rayon au moins, pentes de 16 degrés au plus.

local Economy = require(script.Parent.EconomyConfig)

local C = Color3.fromRGB

export type Point = { number }
export type Theme = {
	ground: Color3, -- sol de la base
	ground2: Color3, -- damier du sol
	road: Color3,
	line: Color3, -- marquage au milieu de la piste
	kerbA: Color3, -- bordures et barrières (alternées)
	kerbB: Color3,
	support: Color3, -- piliers, remblais, dessous des ponts
	glow: Color3, -- lanternes de la piste
	hill: boolean?, -- vrai : la piste monte sur une montagne pleine au lieu de piliers
	pools: { { x: number, z: number, w: number, d: number } }?, -- plans d'eau (ou de lave)
	poolColor: Color3?,
	poolGlow: boolean?,
	-- décor : modèle, échelle mini et maxi, rayon occupé, nombre, teinte
	props: { { name: string, s0: number, s1: number, r: number, n: number, tint: Color3? } },
	totem: { name: string, s: number, r: number, tint: Color3? }?, -- grande pièce de chaque côté de l'entrée
}
export type Level = { level: number, name: string, slots: number, cost: number, theme: Theme, path: { Point } }

local THEMES: { [string]: Theme } = {
	paddock = {
		ground = C(104, 200, 78), ground2 = C(116, 212, 88), road = C(64, 66, 78), line = C(245, 245, 245),
		kerbA = C(230, 50, 50), kerbB = C(250, 250, 250), support = C(150, 154, 166), glow = C(255, 225, 150),
		props = {
			{ name = "TreeRound", s0 = 0.8, s1 = 1.1, r = 5, n = 6, tint = C(90, 180, 70) },
			{ name = "Tires", s0 = 1, s1 = 1, r = 2.5, n = 5 },
			{ name = "Flowers", s0 = 1, s1 = 1, r = 2.6, n = 6 },
		},
		totem = { name = "Billboard", s = 0.7, r = 4 },
	},
	forest = {
		ground = C(72, 158, 74), ground2 = C(82, 170, 82), road = C(74, 70, 72), line = C(255, 236, 150),
		kerbA = C(255, 196, 60), kerbB = C(60, 96, 60), support = C(120, 84, 52), glow = C(255, 214, 120),
		pools = { { x = -16, z = -39, w = 11, d = 13 } }, poolColor = C(70, 170, 230),
		props = {
			{ name = "Pine", s0 = 0.9, s1 = 1.4, r = 5, n = 14 },
			{ name = "Mushroom", s0 = 0.6, s1 = 0.9, r = 3, n = 5 },
			{ name = "Rock", s0 = 0.9, s1 = 1.3, r = 3, n = 5 },
			{ name = "Flowers", s0 = 1, s1 = 1, r = 2.6, n = 8 },
		},
	},
	canyon = {
		ground = C(232, 178, 104), ground2 = C(240, 190, 118), road = C(92, 74, 70), line = C(255, 244, 214),
		kerbA = C(196, 84, 48), kerbB = C(250, 226, 180), support = C(190, 104, 62), glow = C(255, 190, 90),
		hill = true,
		props = {
			{ name = "Cactus", s0 = 0.8, s1 = 1.2, r = 3, n = 10 },
			{ name = "Rock", s0 = 0.9, s1 = 1.5, r = 3, n = 8 },
			{ name = "DeadTree", s0 = 0.7, s1 = 0.9, r = 3.5, n = 3 },
		},
		totem = { name = "RuinArch", s = 0.6, r = 5 },
	},
	harbor = {
		ground = C(246, 220, 160), ground2 = C(250, 228, 174), road = C(70, 78, 92), line = C(255, 255, 255),
		kerbA = C(40, 140, 220), kerbB = C(255, 255, 255), support = C(226, 232, 240), glow = C(150, 230, 255),
		pools = { { x = -31, z = -46, w = 40, d = 34 }, { x = 31, z = -46, w = 40, d = 34 } }, poolColor = C(46, 160, 226),
		props = {
			{ name = "Palm", s0 = 0.9, s1 = 1.2, r = 4, n = 10 },
			{ name = "Rock", s0 = 0.8, s1 = 1.1, r = 2.8, n = 5 },
			{ name = "Flowers", s0 = 1, s1 = 1, r = 2.6, n = 4 },
		},
	},
	city = {
		ground = C(92, 98, 118), ground2 = C(102, 108, 130), road = C(44, 46, 60), line = C(255, 214, 80),
		kerbA = C(255, 80, 170), kerbB = C(60, 220, 255), support = C(70, 74, 98), glow = C(90, 230, 255),
		props = {
			{ name = "Lamp", s0 = 1, s1 = 1, r = 2.6, n = 4 },
			{ name = "Tires", s0 = 1, s1 = 1, r = 2.5, n = 5 },
			{ name = "Cone", s0 = 1, s1 = 1, r = 1.4, n = 6 },
		},
		totem = { name = "Billboard", s = 0.8, r = 4.4, tint = C(255, 80, 170) },
	},
	ice = {
		ground = C(232, 242, 252), ground2 = C(218, 234, 250), road = C(96, 116, 150), line = C(255, 255, 255),
		kerbA = C(110, 200, 255), kerbB = C(255, 255, 255), support = C(160, 208, 244), glow = C(160, 235, 255),
		props = {
			{ name = "SnowPine", s0 = 0.6, s1 = 0.9, r = 4, n = 8 },
			{ name = "Snowman", s0 = 0.8, s1 = 1, r = 2.6, n = 3 },
			{ name = "Crystal", s0 = 0.8, s1 = 1.2, r = 2.6, n = 6, tint = C(130, 220, 255) },
		},
		totem = { name = "Crystal", s = 2.2, r = 4.5, tint = C(110, 210, 255) },
	},
	volcano = {
		ground = C(70, 60, 62), ground2 = C(80, 68, 68), road = C(44, 40, 46), line = C(255, 170, 60),
		kerbA = C(255, 96, 30), kerbB = C(56, 48, 52), support = C(92, 76, 76), glow = C(255, 130, 40),
		pools = { { x = -15, z = -37, w = 10, d = 8 }, { x = 15, z = -37, w = 10, d = 8 } }, poolColor = C(255, 104, 24), poolGlow = true,
		props = {
			{ name = "DeadTree", s0 = 0.6, s1 = 0.9, r = 3, n = 6 },
			{ name = "Crystal", s0 = 0.8, s1 = 1.3, r = 2.6, n = 8, tint = C(255, 110, 50) },
			{ name = "Rock", s0 = 0.8, s1 = 1.2, r = 2.8, n = 5 },
		},
	},
	sky = {
		ground = C(236, 228, 250), ground2 = C(246, 240, 255), road = C(112, 92, 160), line = C(255, 224, 120),
		kerbA = C(255, 206, 80), kerbB = C(255, 255, 255), support = C(250, 246, 238), glow = C(255, 224, 130),
		props = {
			{ name = "GoldCrystal", s0 = 0.8, s1 = 1.3, r = 2.6, n = 9 },
			{ name = "Column", s0 = 0.6, s1 = 0.8, r = 2.2, n = 6, tint = C(250, 246, 238) },
			{ name = "Flowers", s0 = 1, s1 = 1, r = 2.6, n = 4 },
		},
		totem = { name = "GoldRing", s = 0.9, r = 4.5 },
	},
}

local LEVELS = {
	{ name = "Anneau du paddock", theme = "paddock", path = {
		{ -28, -54, 0, 27.9 }, { 28, -54, 0, 27.9 }, { 28, 62, 0, 27.9 }, { -28, 62, 0, 27.9 },
	} },
	{ name = "Esses de la forêt", theme = "forest", path = {
		{ -32, -57, 0, 18 }, { -8, -57, 0, 13 }, { 10, -38, 0, 13 }, { 43, -54, 0, 14 }, { 43, -14, 0, 14 },
		{ 28, 6, 0, 14 }, { 43, 32, 0, 14 }, { 43, 64, 0, 18 }, { -32, 64, 0, 20 },
	} },
	{ name = "Col du canyon", theme = "canyon", path = {
		{ -43, -57, 0, 16 }, { 43, -57, 0, 16 }, { 43, -26, 0, 14 }, { 28, -8, 0, 14 }, { 28, 24, 0, 14 },
		{ 44, 40, 0, 12 }, { 44, 64, 0, 12 }, { 0, 64, 0, 60 }, { -43, 64, 3, 16 }, { -43, 34, 9, 14 },
		{ -29, 10, 11, 14 }, { -43, -16, 6, 14 },
	} },
	{ name = "Pont du port", theme = "harbor", path = {
		{ -43, -50, 12, 12 }, { -14, -57, 12, 15 }, { 14, -38, 12, 15 }, { 43, -54, 12, 14 }, { 43, -10, 8, 14 },
		{ 28, 12, 2, 14 }, { 43, 38, 0, 14 }, { 43, 64, 0, 12 }, { 0, 64, 0, 60 }, { -43, 64, 0, 14 },
		{ -43, 28, 3, 14 }, { -29, 4, 8, 14 },
	} },
	{ name = "Double étage néon", theme = "city", path = {
		{ -28, -54, 0, 17 }, { 0, -54, 0, 60 }, { 28, -54, 0, 17 }, { 28, 62, 0, 17 }, { 0, 62, 0, 60 },
		{ -44, 62, 0, 17 }, { -44, 38, 0, 60 }, { -44, -32, 12, 60 }, { -44, -57, 12, 16 }, { 0, -57, 12, 60 },
		{ 44, -57, 12, 16 }, { 44, 62, 12, 17 }, { 0, 62, 12, 60 }, { -28, 62, 12, 17 }, { -28, 38, 12, 60 },
		{ -28, -30, 0, 60 },
	} },
	{ name = "Balcon de glace", theme = "ice", path = {
		{ -28, -54, 0, 17 }, { 0, -54, 0, 60 }, { 28, -54, 0, 17 }, { 28, 62, 0, 17 }, { 0, 62, 0, 60 },
		{ -44, 62, 0, 17 }, { -44, 38, 0, 60 }, { -44, -32, 12, 60 }, { -44, -57, 12, 13 }, { -12, -57, 12, 13 },
		{ 10, -38, 13, 13 }, { 43, -54, 15, 14 }, { 43, -14, 18, 14 }, { 28, 8, 19, 14 }, { 43, 32, 17, 14 },
		{ 43, 62, 14, 17 }, { 0, 62, 12, 60 }, { -28, 62, 12, 17 }, { -28, 38, 12, 60 }, { -28, -30, 0, 60 },
	} },
	{ name = "Grand huit du volcan", theme = "volcano", path = {
		{ -28, -54, 0, 17 }, { 0, -54, 0, 60 }, { 28, -54, 0, 14 }, { 28, -20, 0, 60 }, { 28, 62, 0, 17 },
		{ 0, 62, 0, 60 }, { -44, 62, 0, 17 }, { -44, 38, 0, 60 }, { -44, -32, 12, 60 }, { -44, -57, 12, 13 },
		{ -16, -57, 12, 13 }, { 0, -40, 12, 13 }, { 16, -57, 12, 13 }, { 44, -57, 13, 13 }, { 44, -20, 16, 60 },
		{ 44, 34, 24, 60 }, { 44, 62, 24, 17 }, { -28, 62, 13, 17 }, { -28, 38, 11.5, 60 }, { -28, -30, 0, 60 },
	} },
	{ name = "Spirale céleste", theme = "sky", path = {
		{ -28, -54, 0, 17 }, { 0, -54, 0, 60 }, { 28, -54, 0, 17 }, { 28, 62, 0, 17 }, { 0, 62, 0, 60 },
		{ -44, 62, 0, 17 }, { -44, 38, 0, 60 }, { -44, -32, 12, 60 }, { -44, -57, 12, 16 }, { 0, -57, 12, 60 },
		{ 44, -57, 12, 16 }, { 44, -32, 12, 60 }, { 44, 38, 24, 60 }, { 44, 62, 24, 17 }, { 0, 62, 24, 60 },
		{ -44, 62, 24, 17 }, { -44, -57, 24, 13 }, { -24, -57, 24, 13 }, { -8, -40, 24, 13 }, { 10, -57, 24, 13 },
		{ 28, -57, 24, 12 }, { 28, -24, 23, 60 }, { 28, 40, 12, 60 }, { 28, 62, 12, 17 }, { 0, 62, 12, 60 },
		{ -28, 62, 12, 17 }, { -28, 38, 12, 60 }, { -28, -30, 0, 60 },
	} },
}

local BaseConfig = {}
BaseConfig.levels = {} :: { Level }

for i, l in LEVELS do
	local e = Economy.BASE[i]
	assert(e, "EconomyConfig.BASE : niveau manquant " .. i)
	BaseConfig.levels[i] = { level = i, name = l.name, slots = e.slots, cost = e.cost, theme = THEMES[l.theme], path = l.path :: any }
end
BaseConfig.count = #BaseConfig.levels

function BaseConfig.get(level: number?): Level
	return BaseConfig.levels[math.clamp(math.floor(level or 1), 1, BaseConfig.count)]
end

-- Places de voitures sur la base au niveau donné
function BaseConfig.slots(level: number?): number
	return BaseConfig.get(level).slots
end

return BaseConfig
