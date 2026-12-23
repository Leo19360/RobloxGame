--!strict
-- Les 14 crochets de la dépanneuse. Chaque crochet multiplie la chance du tirage (Shared.Odds) :
-- la part des raretés plus rares grandit, celle des Communs baisse. Prix et chance
-- viennent de EconomyConfig. Le premier crochet est offert à tous les joueurs.
-- id      : identifiant stable (sauvegardé dans le profil, ne jamais le renommer)
-- luck    : multiplicateur de chance appliqué à chaque tirage
-- price   : prix en $ (0 = offert)
-- color   : couleur principale (interface, traînée) ; modèle 3D : client/Controllers/HookArt

export type Hook = {
	id: string,
	index: number,
	name: string,
	description: string,
	luck: number,
	price: number,
	color: Color3,
}

local Economy = require(script.Parent.EconomyConfig)
local C = Color3.fromRGB

local list: { Hook } = ({
	{ id = "rusty", index = 1, name = "Crochet rouillé", description = "Le vieux crochet de la dépanneuse, réparé au ruban adhésif. Il tient encore, à peu près.", color = C(150, 92, 60) },
	{ id = "steel", index = 2, name = "Crochet d'acier", description = "Acier forgé, linguet neuf et peinture bleue : les belles voitures s'accrochent mieux.", color = C(90, 140, 235) },
	{ id = "pirate", index = 3, name = "Crochet de pirate", description = "Il a perdu son capitaine, pas son flair pour les trésors.", color = C(225, 165, 80) },
	{ id = "tow", index = 4, name = "Grappin de remorqueur", description = "Trois griffes sur vérins, pour ne rien laisser filer.", color = C(255, 196, 40) },
	{ id = "scorpion", index = 5, name = "Dard de scorpion", description = "La queue d'un géant du canyon. Le venin est compris dans le prix.", color = C(240, 145, 50) },
	{ id = "magnet", index = 6, name = "Crochet aimanté", description = "Deux bobines, un arc électrique : les carrosseries rares viennent toutes seules.", color = C(230, 50, 50) },
	{ id = "claw", index = 7, name = "Pince de robot", description = "Trois doigts articulés échappés d'une salle d'arcade. Celle-ci ne triche pas.", color = C(140, 85, 245) },
	{ id = "magma", index = 8, name = "Griffe de magma", description = "Forgée dans le volcan, encore brûlante.", color = C(255, 120, 30) },
	{ id = "candy", index = 9, name = "Sucre d'orge", description = "Un crochet à croquer, avec son donut. Les raretés adorent le sucre.", color = C(255, 110, 150) },
	{ id = "crystal", index = 10, name = "Crochet de cristal", description = "Taillé d'une seule pièce dans un cristal de la vallée de glace.", color = C(120, 240, 255) },
	{ id = "dragon", index = 11, name = "Serre de dragon", description = "Elle garde sa perle de feu, et tout ce qui brille.", color = C(50, 190, 110) },
	{ id = "astral", index = 12, name = "Ancre astrale", description = "Une ancre en croissant de lune, tombée de la nuit étoilée.", color = C(110, 120, 245) },
	{ id = "void", index = 13, name = "Griffe du néant", description = "Un petit trou noir tenu en laisse. Rien ne lui échappe.", color = C(200, 80, 255) },
	{ id = "celestial", index = 14, name = "Crochet céleste", description = "Le crochet des temples du ciel. Les voitures divines l'attendent.", color = C(255, 225, 130) },
} :: any)

for _, hook in list do
	local e = Economy.HOOKS[hook.id]
	assert(e, "EconomyConfig : crochet manquant " .. hook.id)
	hook.luck, hook.price = e.luck, e.price
end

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
