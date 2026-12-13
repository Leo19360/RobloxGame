--!strict
-- Les 5 casses. force : Force minimale pour y lancer (validée côté serveur).
-- weights : probabilités de chaque rareté dans cette casse (Commun -> Mythique), en %.
-- pileWeights : poids possibles des tas d'épaves (il faut une traction suffisante).

export type Zone = {
	index: number,
	id: string,
	name: string,
	force: number,
	weights: { number },
	pileWeights: { number },
	ground: Color3,
	accent: Color3,
	material: Enum.Material,
}

local C = Color3.fromRGB

local list: { Zone } = {
	{
		index = 1, id = "old_yard", name = "Vieille casse", force = 0,
		weights = { 50, 25, 15, 7, 2.5, 0.5 },
		pileWeights = { 1, 1, 1, 2, 2, 3 },
		ground = C(176, 150, 110), accent = C(140, 90, 50), material = Enum.Material.Ground,
	},
	{
		index = 2, id = "industrial", name = "Casse industrielle", force = 100,
		weights = { 38, 30, 19, 9, 3.3, 0.7 },
		pileWeights = { 2, 2, 3, 3, 4, 5 },
		ground = C(120, 120, 125), accent = C(240, 170, 30), material = Enum.Material.Concrete,
	},
	{
		index = 3, id = "graveyard", name = "Cimetière automobile", force = 300,
		weights = { 25, 28, 25, 15, 5.8, 1.2 },
		pileWeights = { 3, 4, 4, 5, 6, 7 },
		ground = C(95, 125, 70), accent = C(110, 80, 60), material = Enum.Material.Grass,
	},
	{
		index = 4, id = "luxury", name = "Dépôt de luxe", force = 750,
		weights = { 12, 20, 28, 25, 12, 3 },
		pileWeights = { 4, 5, 6, 7, 8, 9 },
		ground = C(70, 70, 80), accent = C(230, 230, 240), material = Enum.Material.Asphalt,
	},
	{
		index = 5, id = "future", name = "Casse futuriste", force = 1500,
		weights = { 5, 12, 23, 30, 22, 8 },
		pileWeights = { 6, 7, 8, 9, 10, 12 },
		ground = C(30, 30, 50), accent = C(0, 230, 255), material = Enum.Material.Metal,
	},
}

return {
	list = list,
	count = #list,
}
