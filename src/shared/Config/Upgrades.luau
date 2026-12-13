--!strict
-- Améliorations du treuil. cost(level) = prix pour passer de level à level + 1.

export type Upgrade = {
	id: string,
	name: string,
	description: string,
	maxLevel: number,
	basePrice: number,
	growth: number,
	value: (level: number) -> number,
	format: (value: number) -> string,
}

local function studs(v: number): string
	return string.format("%d studs", math.floor(v))
end

local list: { Upgrade } = {
	{
		id = "power", name = "Puissance de lancer", description = "Le crochet vole plus loin.",
		maxLevel = 40, basePrice = 40, growth = 1.32,
		value = function(l) return 45 + 7 * (l - 1) end,
		format = studs,
	},
	{
		id = "cable", name = "Longueur du câble", description = "Portée maximale du crochet.",
		maxLevel = 40, basePrice = 50, growth = 1.32,
		value = function(l) return 55 + 9 * (l - 1) end,
		format = studs,
	},
	{
		id = "winch", name = "Vitesse du treuil", description = "Ramène les voitures plus vite.",
		maxLevel = 30, basePrice = 60, growth = 1.38,
		value = function(l) return 12 + 3 * (l - 1) end,
		format = function(v) return string.format("%d studs/s", math.floor(v)) end,
	},
	{
		id = "traction", name = "Capacité de traction", description = "Tire des tas d'épaves plus lourds.",
		maxLevel = 12, basePrice = 150, growth = 1.9,
		value = function(l) return l end,
		format = function(v) return string.format("Poids %d", v) end,
	},
	{
		id = "luck", name = "Chance", description = "Rend les raretés hautes plus probables.",
		maxLevel = 30, basePrice = 200, growth = 1.45,
		value = function(l) return 1 + 0.06 * (l - 1) end,
		format = function(v) return string.format("x%.2f", v) end,
	},
}

local byId: { [string]: Upgrade } = {}
for _, u in list do
	byId[u.id] = u
end

local function cost(u: Upgrade, level: number): number
	return math.floor(u.basePrice * u.growth ^ (level - 1))
end

return {
	list = list,
	byId = byId,
	cost = cost,
}
