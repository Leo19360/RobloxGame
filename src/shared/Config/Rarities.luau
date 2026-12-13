--!strict
-- Raretés du jeu. Les poids de base viennent du document de conception
-- (50 / 25 / 15 / 7 / 2,5 / 0,5) ; chaque casse a ensuite sa propre table (voir Zones).

export type Rarity = {
	id: string,
	index: number,
	name: string,
	color: Color3,
	minValue: number,
	maxValue: number,
	revealTime: number, -- durée de l'animation de révélation (secondes)
}

local list: { Rarity } = {
	{ id = "Common", index = 1, name = "Commun", color = Color3.fromRGB(110, 210, 110), minValue = 50, maxValue = 100, revealTime = 1.2 },
	{ id = "Uncommon", index = 2, name = "Peu commun", color = Color3.fromRGB(120, 210, 255), minValue = 150, maxValue = 300, revealTime = 1.5 },
	{ id = "Rare", index = 3, name = "Rare", color = Color3.fromRGB(40, 110, 255), minValue = 500, maxValue = 1000, revealTime = 1.8 },
	{ id = "Epic", index = 4, name = "Épique", color = Color3.fromRGB(170, 70, 255), minValue = 2000, maxValue = 5000, revealTime = 2.4 },
	{ id = "Legendary", index = 5, name = "Légendaire", color = Color3.fromRGB(255, 190, 30), minValue = 10000, maxValue = 25000, revealTime = 3.5 },
	{ id = "Mythic", index = 6, name = "Mythique", color = Color3.fromRGB(255, 50, 120), minValue = 50000, maxValue = 100000, revealTime = 5 },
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
