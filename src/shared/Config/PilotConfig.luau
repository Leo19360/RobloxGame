--!strict
-- Gacha des pilotes : 3 œufs (bronze, argent, or) achetés au podium de sa base, 13 pilotes
-- différents par œuf (39 en tout, jamais deux fois le même design) : 3 communs, 3 peu communs,
-- 2 rares, 2 épiques, 1 légendaire, 1 mythique, 1 secret.
-- Un pilote équipé (3 au plus) augmente l'argent des voitures de la base ET la Force gagnée au tir à la corde :
-- deux bonus en % selon la rareté, multipliés par le rang de l'œuf. L'équipe se tient sur les marches du podium.
--
-- Design : chaque pilote est une figurine sculptée dans Blender (blender/pilots.py : casque, tenue, pose,
-- objet) assemblée par PilotFactory. suit et accent : couleurs de secours et des effets ; scale : taille.

export type Egg = { id: string, name: string, price: number, rank: number, color: Color3, accent: Color3 }
export type Pilot = {
	id: string,
	name: string,
	egg: string,
	rarity: string,
	suit: Color3,
	accent: Color3,
	scale: number?,
	bonus: number, -- % d'argent en plus quand il est équipé (rempli plus bas)
	force: number, -- % de Force en plus quand il est équipé (rempli plus bas)
	value: number, -- prix de vente (rempli plus bas)
}

local Economy = require(script.Parent.EconomyConfig)
local C = Color3.fromRGB

local PilotConfig = {}

local G = Economy.GACHA
PilotConfig.MAX_EQUIPPED = G.CREW

PilotConfig.EGGS = {
	{ id = "bronze", name = "Œuf de bronze", price = 0, rank = 1, color = C(205, 127, 60), accent = C(120, 66, 30) },
	{ id = "silver", name = "Œuf d'argent", price = 0, rank = 2, color = C(206, 214, 226), accent = C(110, 120, 140) },
	{ id = "gold", name = "Œuf d'or", price = 0, rank = 3, color = C(255, 200, 40), accent = C(200, 120, 20) },
} :: { Egg }

-- Chiffres dans EconomyConfig.GACHA
PilotConfig.ODDS = G.ODDS
PilotConfig.BONUS = G.BONUS

PilotConfig.list = {
	-- Œuf de bronze : les débutants du karting
	{ id = "tom", name = "Tom Piston", egg = "bronze", rarity = "Common", suit = C(230, 70, 60), accent = C(250, 250, 250) },
	{ id = "lili", name = "Lili Clé", egg = "bronze", rarity = "Common", suit = C(250, 200, 60), accent = C(60, 60, 70) },
	{ id = "gus", name = "Gus Gravier", egg = "bronze", rarity = "Common", suit = C(110, 130, 80), accent = C(200, 170, 110) },
	{ id = "nina", name = "Nina Nitro", egg = "bronze", rarity = "Uncommon", suit = C(80, 200, 120), accent = C(30, 40, 50) },
	{ id = "max", name = "Max Turbo", egg = "bronze", rarity = "Uncommon", suit = C(60, 120, 230), accent = C(255, 220, 60) },
	{ id = "zoe", name = "Zoé Zigzag", egg = "bronze", rarity = "Uncommon", suit = C(250, 140, 190), accent = C(255, 255, 255) },
	{ id = "boulon", name = "Capitaine Boulon", egg = "bronze", rarity = "Rare", suit = C(70, 80, 100), accent = C(255, 160, 40) },
	{ id = "rita", name = "Rita Rallye", egg = "bronze", rarity = "Rare", suit = C(240, 240, 235), accent = C(220, 40, 50) },
	{ id = "baron", name = "Baron Burnout", egg = "bronze", rarity = "Epic", suit = C(120, 30, 40), accent = C(255, 200, 80) },
	{ id = "drift", name = "Dr Drift", egg = "bronze", rarity = "Epic", suit = C(30, 30, 40), accent = C(60, 255, 200) },
	{ id = "cuivre", name = "Flash Cuivre", egg = "bronze", rarity = "Legendary", suit = C(205, 120, 50), accent = C(255, 240, 200) },
	{ id = "fantome", name = "Fantôme du Garage", egg = "bronze", rarity = "Mythic", suit = C(220, 235, 255), accent = C(140, 160, 255) },
	{ id = "sansvisage", name = "Le Pilote Sans Visage", egg = "bronze", rarity = "Secret", suit = C(20, 20, 26), accent = C(255, 40, 60) },

	-- Œuf d'argent : les pilotes confirmés
	{ id = "paul", name = "Paul Pneu", egg = "silver", rarity = "Common", suit = C(60, 60, 70), accent = C(250, 210, 40) },
	{ id = "mia", name = "Mia Moteur", egg = "silver", rarity = "Common", suit = C(130, 90, 220), accent = C(240, 240, 255) },
	{ id = "hugo", name = "Hugo Huile", egg = "silver", rarity = "Common", suit = C(40, 110, 90), accent = C(250, 250, 250) },
	{ id = "sacha", name = "Sacha Slalom", egg = "silver", rarity = "Uncommon", suit = C(255, 120, 30), accent = C(30, 30, 40) },
	{ id = "jade", name = "Jade Jante", egg = "silver", rarity = "Uncommon", suit = C(40, 180, 170), accent = C(255, 255, 255) },
	{ id = "nico", name = "Nico Nuit", egg = "silver", rarity = "Uncommon", suit = C(30, 40, 90), accent = C(255, 240, 120) },
	{ id = "chrono", name = "Agent Chrono", egg = "silver", rarity = "Rare", suit = C(35, 35, 40), accent = C(230, 230, 240) },
	{ id = "vipere", name = "Vipère Verte", egg = "silver", rarity = "Rare", suit = C(70, 170, 50), accent = C(240, 220, 60) },
	{ id = "comete", name = "Comète", egg = "silver", rarity = "Epic", suit = C(40, 60, 160), accent = C(120, 220, 255) },
	{ id = "ninja", name = "Ninja Néon", egg = "silver", rarity = "Epic", suit = C(25, 25, 30), accent = C(255, 60, 200) },
	{ id = "chevalier", name = "Chevalier d'Argent", egg = "silver", rarity = "Legendary", suit = C(200, 208, 220), accent = C(60, 110, 220) },
	{ id = "glaces", name = "Reine des Glaces", egg = "silver", rarity = "Mythic", suit = C(180, 230, 255), accent = C(255, 255, 255) },
	{ id = "x13", name = "Robot X-13", egg = "silver", rarity = "Secret", suit = C(90, 95, 110), accent = C(255, 60, 40), scale = 1.08 },

	-- Œuf d'or : les légendes de la vitesse
	{ id = "boris", name = "Boris Bolide", egg = "gold", rarity = "Common", suit = C(200, 30, 30), accent = C(255, 210, 60) },
	{ id = "clara", name = "Clara Carbone", egg = "gold", rarity = "Common", suit = C(50, 52, 58), accent = C(255, 90, 40) },
	{ id = "felix", name = "Félix Phare", egg = "gold", rarity = "Common", suit = C(250, 230, 120), accent = C(60, 60, 70) },
	{ id = "dragonjr", name = "Dragon Junior", egg = "gold", rarity = "Uncommon", suit = C(60, 150, 60), accent = C(255, 180, 40) },
	{ id = "astro", name = "Astro Max", egg = "gold", rarity = "Uncommon", suit = C(245, 245, 250), accent = C(255, 120, 30) },
	{ id = "pirate", name = "Pirate Pédale", egg = "gold", rarity = "Uncommon", suit = C(110, 50, 40), accent = C(240, 220, 160) },
	{ id = "samourai", name = "Samouraï Soleil", egg = "gold", rarity = "Rare", suit = C(180, 30, 40), accent = C(255, 200, 60) },
	{ id = "pharaon", name = "Pharaon Pistons", egg = "gold", rarity = "Rare", suit = C(40, 80, 170), accent = C(255, 205, 60) },
	{ id = "phenix", name = "Phénix", egg = "gold", rarity = "Epic", suit = C(255, 110, 30), accent = C(255, 230, 80) },
	{ id = "titan", name = "Titan", egg = "gold", rarity = "Epic", suit = C(90, 70, 60), accent = C(255, 150, 40), scale = 1.15 },
	{ id = "roidore", name = "Roi Doré", egg = "gold", rarity = "Legendary", suit = C(255, 200, 40), accent = C(200, 30, 50) },
	{ id = "vitesse", name = "Dieu de la Vitesse", egg = "gold", rarity = "Mythic", suit = C(250, 250, 255), accent = C(255, 210, 80), scale = 1.08 },
	{ id = "eclipse", name = "L'Éclipse", egg = "gold", rarity = "Secret", suit = C(15, 12, 25), accent = C(160, 80, 255), scale = 1.1 },
} :: { Pilot }

PilotConfig.byId = {} :: { [string]: Pilot }
PilotConfig.eggById = {} :: { [string]: Egg }
PilotConfig.byEgg = {} :: { [string]: { Pilot } }

for _, egg in PilotConfig.EGGS do
	egg.price = assert(G.PRICES[egg.id], "EconomyConfig.GACHA : prix manquant " .. egg.id)
	PilotConfig.eggById[egg.id] = egg
	PilotConfig.byEgg[egg.id] = {}
end
for _, p in PilotConfig.list do
	local egg = PilotConfig.eggById[p.egg]
	assert(egg, "PilotConfig : œuf inconnu " .. p.egg)
	assert(PilotConfig.BONUS[p.rarity], "PilotConfig : rareté inconnue " .. p.rarity)
	assert(not PilotConfig.byId[p.id], "PilotConfig : id en double " .. p.id)
	p.bonus = PilotConfig.BONUS[p.rarity] * G.EGG_MULT[egg.id]
	p.force = G.FORCE[p.rarity] * G.FORCE_EGG_MULT[egg.id]
	p.value = math.floor(egg.price * G.SELL[p.rarity] + 0.5)
	PilotConfig.byId[p.id] = p
	table.insert(PilotConfig.byEgg[p.egg], p)
end

do -- ouvrir un œuf pour revendre le pilote ne doit jamais rapporter
	local back = 0
	for rarity, odds in G.ODDS do
		back += odds / 100 * G.SELL[rarity]
	end
	assert(back < 1, "EconomyConfig.GACHA.SELL : la revente rapporte plus que le prix de l'œuf")
end

-- Chance (en %) d'un pilote précis dans son œuf
function PilotConfig.chanceOf(pilot: Pilot): number
	local same = 0
	for _, p in PilotConfig.byEgg[pilot.egg] do
		if p.rarity == pilot.rarity then
			same += 1
		end
	end
	return PilotConfig.ODDS[pilot.rarity] / same
end

-- Tirage d'un pilote dans un œuf (r dans [0, 1[)
function PilotConfig.roll(eggId: string, r: number): Pilot
	local pool = PilotConfig.byEgg[eggId]
	local total = 0
	for _, p in pool do
		total += PilotConfig.chanceOf(p)
	end
	local x = r * total
	for _, p in pool do
		x -= PilotConfig.chanceOf(p)
		if x < 0 then
			return p
		end
	end
	return pool[1]
end

-- Du plus gros bonus au plus petit (même ordre partout : podium, équipe, « meilleurs », menu)
function PilotConfig.stronger(a: string, b: string): boolean
	local pa, pb = PilotConfig.byId[a], PilotConfig.byId[b]
	if pa.bonus ~= pb.bonus then
		return pa.bonus > pb.bonus
	end
	return a < b
end

-- Le pilote le plus faible d'une équipe : c'est lui qui laisse sa place quand elle est complète
function PilotConfig.weakest(crew: { string }): string?
	local out: string? = nil
	for _, id in crew do
		if not out or PilotConfig.stronger(out, id) then
			out = id
		end
	end
	return out
end

-- Multiplicateurs des pilotes équipés (1 + somme des bonus) : argent, puis Force
function PilotConfig.multiplier(equipped: { string }): number
	local sum = 0
	for _, id in equipped do
		local p = PilotConfig.byId[id]
		if p then
			sum += p.bonus
		end
	end
	return 1 + sum / 100
end

function PilotConfig.forceMultiplier(equipped: { string }): number
	local sum = 0
	for _, id in equipped do
		local p = PilotConfig.byId[id]
		if p then
			sum += p.force
		end
	end
	return 1 + sum / 100
end

return PilotConfig
