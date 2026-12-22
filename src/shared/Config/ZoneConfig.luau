--!strict
-- Les 8 zones de la route de récupération, de la plus proche à la plus lointaine.
-- from / to : distance (studs) depuis la ligne de lancer. Le crochet qui s'arrête dans cet
--             intervalle attrape une voiture de cette zone (décidé par le serveur).
-- odds      : (EconomyConfig.ZONES) part (%) de chaque rareté dans la zone. Une zone ne donne que les voitures de sa
--             collection (pools) : une rareté sans voiture dans la zone est ignorée et les autres
--             se partagent sa part (voir shared/Odds.luau).
-- pools     : zones de la collection (CarConfig.zone) dont les voitures sortent ici. Les 7 zones des
--             fiches donnent chacune les leurs ; le Temple céleste (8) donne ses 10 voitures (ajoutées
--             le 14/12) et celles de la zone astrale (7), avec de meilleures chances.
-- force     : (EconomyConfig.ZONES) Force minimale pour accéder à la zone (marcher dedans, y lancer le crochet) ;
--             la Force s'entraîne au tir à la corde de la base (TrainingConfig).
-- theme     : décor construit par le générateur de map (server/Services/WorldBuilder.luau).
-- display   : nombre de voitures visibles qui attendent / roulent dans la zone.

export type Zone = {
	index: number,
	id: string,
	name: string,
	color: Color3,
	theme: string,
	from: number,
	to: number,
	odds: { [string]: number },
	pools: { number },
	force: number,
	display: number,
}

local Economy = require(script.Parent.EconomyConfig)
local C = Color3.fromRGB
local LENGTH = 170 -- 120 avant le 22/12/2026 : le lancer débordait sur la zone suivante
local START = 20

-- Les 8 biomes de la route, dans l'ordre de l'image de référence.
local ROWS: { { any } } = {
	{ "desert", "Canyon du désert", C(232, 140, 70), "desert" },
	{ "ice", "Vallée de glace", C(120, 210, 255), "ice" },
	{ "volcano", "Terres du volcan", C(255, 96, 40), "volcano" },
	{ "mushroom", "Forêt des champignons", C(170, 90, 255), "mushroom" },
	{ "candy", "Pays des bonbons", C(255, 140, 200), "candy" },
	{ "ruins", "Ruines oubliées", C(150, 176, 110), "ruins" },
	{ "night", "Nuit étoilée", C(110, 130, 255), "night" },
	{ "sky", "Temple céleste", C(255, 214, 110), "sky", { 7, 8 } },
}

local list: { Zone } = {}
for i, row in ROWS do
	table.insert(list, {
		index = i,
		id = row[1] :: string,
		name = row[2] :: string,
		color = row[3] :: Color3,
		theme = row[4] :: string,
		from = START + (i - 1) * LENGTH,
		to = START + i * LENGTH,
		odds = Economy.ZONES[i].odds,
		pools = (row[5] :: { number }?) or { i },
		force = Economy.ZONES[i].force,
		display = 6,
	})
end

-- Zone qui contient une distance donnée depuis la ligne de lancer (nil avant la 1re zone).
local function atDistance(distance: number): Zone?
	for _, zone in list do
		if distance >= zone.from and distance < zone.to then
			return zone
		end
	end
	if distance >= list[#list].to then
		return list[#list]
	end
	return nil
end

-- Dernière zone accessible avec cette Force (au moins la zone 1).
local function unlockedFor(force: number?): number
	local best = 1
	for _, zone in list do
		if (force or 0) >= zone.force then
			best = zone.index
		end
	end
	return best
end

return {
	list = list,
	unlockedFor = unlockedFor,
	count = #list,
	LENGTH = LENGTH,
	START = START,
	atDistance = atDistance,
}
