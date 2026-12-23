--!strict
-- Les personnages à qui l'on parle : figurines du lot « npc » (blender/pilots_extra.py), posées par NpcService,
-- animées par NpcController (client). prompt : nom du ProximityPrompt, qui dit quelle fenêtre s'ouvre :
--   HookShopPrompt (ShopController), NpcPrompt (dialogue de NpcController), AtelierPrompt (AtelierController).
-- %s dans une phrase : une somme (poor) ou un nom de joueur (stranger).

local C = Color3.fromRGB

export type Npc = {
	id: string,
	figure: string,
	name: string,
	role: string,
	color: Color3,
	prompt: string,
	action: string,
	hello: { string }?,
	poor: { string }?,
	max: { string }?,
	done: { string }?,
	stranger: { string }?,
}

local list: { Npc } = {
	{
		id = "meca",
		figure = "pnj_meca",
		name = "Mécano",
		role = "Vend des crochets",
		color = C(255, 150, 50),
		prompt = "HookShopPrompt",
		action = "Voir les crochets",
	},
	{
		id = "chef",
		figure = "pnj_chef",
		name = "Chef Marcel",
		role = "Améliore ta base",
		color = C(255, 200, 40),
		prompt = "NpcPrompt",
		action = "Parler",
		hello = {
			"Salut patron ! On agrandit le circuit ? Plus de voitures sur la piste, plus d'argent chaque seconde.",
			"J'ai déplié les plans : le prochain circuit va décoiffer.",
			"Donne-moi le feu vert et je te refais toute la base.",
		},
		poor = {
			"Beau projet, mais il manque %s. Va lancer le crochet, je garde les plans au chaud.",
			"Mes gars sont prêts, il manque juste %s pour commencer le chantier.",
		},
		max = { "Je n'ai plus rien à ajouter : cette base est mon chef-d'œuvre." },
		done = { "Et voilà, posé au millimètre !", "Chantier terminé. Attention, la peinture est encore fraîche !" },
		stranger = { "Ici je travaille pour %s. Ton chantier à toi, c'est devant ta base." },
	},
	{
		id = "coach",
		figure = "pnj_coach",
		name = "Coach Costaud",
		role = "Améliore ton tir à la corde",
		color = C(235, 70, 60),
		prompt = "NpcPrompt",
		action = "Parler",
		hello = {
			"Alors champion, prêt à tirer plus lourd ? Une grosse voiture, c'est plus de Force à chaque traction.",
			"Un bras après l'autre, et on souffle ! On passe au niveau du dessus ?",
			"Avec plus de Force, tu ouvres les zones suivantes. Allez, on charge la barre !",
		},
		poor = {
			"Pour une voiture plus lourde, il me faut encore %s. En attendant, tire !",
			"Il manque %s, champion. Va attraper une belle voiture et reviens me voir.",
		},
		max = { "Plus lourd que ça, ça n'existe pas. Respect." },
		done = { "Ça, c'est du lourd ! En place, champion !", "Nouvelle voiture accrochée. Montre-lui qui commande !" },
		stranger = { "J'entraîne %s ici. Ton coach t'attend dans ta base." },
	},
	{
		id = "peintre",
		figure = "pnj_peintre",
		name = "Nadia Pinceau",
		role = "Personnalise tes voitures",
		color = C(40, 205, 225),
		prompt = "AtelierPrompt",
		action = "Personnaliser une voiture",
	},
}

local NpcConfig = { list = list, byId = {} :: { [string]: Npc } }
for _, n in list do
	NpcConfig.byId[n.id] = n
end

return NpcConfig
