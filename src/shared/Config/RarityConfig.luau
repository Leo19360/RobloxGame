--!strict
-- Les 8 raretés (Divin = la plus rare, au-dessus de Secret). Valeurs provisoires : tout l'équilibrage se fait ici.
-- weight : probabilité de référence (en %), utilisée pour l'affichage et quand une zone ne précise rien.
-- value / income : valeur de vente et revenu passif (par seconde) de base d'une voiture de cette rareté.
-- effect : effet visuel sur la voiture (voir shared/CarFactory.luau).

export type Rarity = {
	id: string,
	index: number,
	name: string,
	color: Color3,
	effect: string,
	weight: number,
	value: number,
	income: number,
	revealTime: number,
}

local C = Color3.fromRGB

local list: { Rarity } = {
	{ id = "Common", index = 1, name = "Commun", color = C(190, 198, 210), effect = "none", weight = 55, value = 100, income = 1, revealTime = 1 },
	{ id = "Uncommon", index = 2, name = "Peu commun", color = C(90, 225, 110), effect = "shine", weight = 25, value = 350, income = 3, revealTime = 1.2 },
	{ id = "Rare", index = 3, name = "Rare", color = C(60, 150, 255), effect = "sparkle", weight = 12, value = 1200, income = 9, revealTime = 1.5 },
	{ id = "Epic", index = 4, name = "Épique", color = C(175, 85, 255), effect = "glow", weight = 5.5, value = 4500, income = 28, revealTime = 2 },
	{ id = "Legendary", index = 5, name = "Légendaire", color = C(255, 195, 40), effect = "aura", weight = 2, value = 18000, income = 90, revealTime = 3 },
	{ id = "Mythic", index = 6, name = "Mythique", color = C(255, 70, 140), effect = "rainbow", weight = 0.45, value = 75000, income = 300, revealTime = 4 },
	{ id = "Secret", index = 7, name = "Secret", color = C(235, 50, 70), effect = "void", weight = 0.05, value = 400000, income = 1200, revealTime = 5.5 },
	{ id = "Divine", index = 8, name = "Divin", color = C(255, 222, 140), effect = "divine", weight = 0.01, value = 2500000, income = 6000, revealTime = 7 },
}

local byId: { [string]: Rarity } = {}
for _, r in list do
	byId[r.id] = r
end

return {
	list = list,
	byId = byId,
	count = #list,
}
