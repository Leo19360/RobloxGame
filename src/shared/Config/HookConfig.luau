--!strict
-- Les 8 crochets de la dépanneuse. Chaque crochet multiplie la chance du tirage (Shared.Odds) :
-- la part des raretés plus rares grandit, celle des Communs baisse. Valeurs provisoires,
-- équilibrées à l'étape 3 (économie). Le premier crochet est offert à tous les joueurs.
-- id      : identifiant stable (sauvegardé dans le profil, ne jamais le renommer)
-- luck    : multiplicateur de chance appliqué à chaque tirage
-- price   : prix en $ (0 = offert)
-- model   : nom du modèle 3D dans le kit des crochets (ServerStorage.HookKit, étape 2.8)
-- color / accent : couleurs principales, utilisées par l'interface et la forme de secours

export type Hook = {
	id: string,
	index: number,
	name: string,
	description: string,
	luck: number,
	price: number,
	model: string,
	color: Color3,
	accent: Color3,
}

local C = Color3.fromRGB

local list: { Hook } = {
	{ id = "rusty", index = 1, name = "Crochet rouillé", description = "Le vieux crochet de la dépanneuse. Il tient encore, à peu près.", luck = 1, price = 0, model = "Hook_Rusty", color = C(150, 92, 60), accent = C(90, 70, 60) },
	{ id = "steel", index = 2, name = "Crochet d'acier", description = "Acier forgé et câble neuf : les belles voitures s'accrochent mieux.", luck = 1.25, price = 2500, model = "Hook_Steel", color = C(185, 195, 210), accent = C(60, 70, 90) },
	{ id = "tow", index = 3, name = "Grappin de remorqueur", description = "Trois griffes de port de pêche, pour ne rien laisser filer.", luck = 1.5, price = 15000, model = "Hook_Tow", color = C(255, 196, 40), accent = C(40, 40, 46) },
	{ id = "magnet", index = 4, name = "Crochet aimanté", description = "Un électro-aimant qui attire les carrosseries rares.", luck = 2, price = 60000, model = "Hook_Magnet", color = C(230, 50, 50), accent = C(70, 140, 255) },
	{ id = "magma", index = 5, name = "Griffe de magma", description = "Forgée dans le volcan, encore brûlante.", luck = 2.5, price = 250000, model = "Hook_Magma", color = C(60, 40, 36), accent = C(255, 120, 30) },
	{ id = "crystal", index = 6, name = "Crochet de cristal", description = "Taillé dans un cristal de la jungle néon.", luck = 3, price = 1000000, model = "Hook_Crystal", color = C(120, 240, 255), accent = C(200, 90, 255) },
	{ id = "astral", index = 7, name = "Ancre astrale", description = "Une ancre tombée des étoiles de la nuit astrale.", luck = 4, price = 5000000, model = "Hook_Astral", color = C(40, 36, 110), accent = C(255, 230, 120) },
	{ id = "celestial", index = 8, name = "Crochet céleste", description = "Le crochet des temples du ciel. Les voitures divines l'attendent.", luck = 5, price = 25000000, model = "Hook_Celestial", color = C(255, 245, 220), accent = C(255, 205, 70) },
}

local byId: { [string]: Hook } = {}
for _, hook in list do
	byId[hook.id] = hook
end

-- Contrôles de cohérence : un crochet plus cher doit être plus chanceux.
for i, hook in list do
	assert(hook.index == i, "HookConfig : index incohérent pour " .. hook.id)
	assert(hook.luck >= 1, "HookConfig : chance < 1 pour " .. hook.id)
	if i > 1 then
		assert(hook.price > list[i - 1].price and hook.luck > list[i - 1].luck, "HookConfig : progression incohérente à " .. hook.id)
	end
end

return {
	list = list,
	byId = byId,
	DEFAULT = "rusty",
	-- Chance du crochet (crochet inconnu = premier crochet)
	luckOf = function(id: string?): number
		local hook = id and byId[id]
		return if hook then hook.luck else list[1].luck
	end,
}
