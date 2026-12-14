--!strict
-- Les 8 zones de la route de récupération, de la plus proche à la plus lointaine.
-- from / to : distance (studs) depuis la ligne de lancer. Le crochet qui s'arrête dans cet
--             intervalle attrape une voiture de cette zone (décidé par le serveur).
-- odds      : part (%) de chaque rareté dans la zone. Une zone ne donne que les voitures de sa
--             collection (pools) : une rareté sans voiture dans la zone est ignorée et les autres
--             se partagent sa part (voir shared/Odds.luau).
-- pools     : zones de la collection (CarConfig.zone) dont les voitures sortent ici. Les 7 zones des
--             fiches donnent chacune les leurs ; le Temple céleste (8) donne celles de la zone
--             astrale (7) avec de meilleures chances.
-- force     : Force minimale pour accéder à la zone (marcher dedans, y lancer le crochet) ;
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

local C = Color3.fromRGB
local LENGTH = 120
local START = 20

-- Les 8 biomes de la route, dans l'ordre de l'image de référence.
local ROWS: { { any } } = {
	{ "desert", "Canyon du désert", C(232, 140, 70), "desert", { Common = 70, Uncommon = 22, Rare = 6.5, Epic = 1.3, Legendary = 0.18, Mythic = 0.019, Secret = 0.001 } },
	{ "ice", "Vallée de glace", C(120, 210, 255), "ice", { Common = 52, Uncommon = 30, Rare = 13, Epic = 4, Legendary = 0.9, Mythic = 0.09, Secret = 0.01 } },
	{ "volcano", "Terres du volcan", C(255, 96, 40), "volcano", { Common = 35, Uncommon = 33, Rare = 21, Epic = 8.5, Legendary = 2.2, Mythic = 0.27, Secret = 0.03 } },
	{ "mushroom", "Forêt des champignons", C(170, 90, 255), "mushroom", { Common = 22, Uncommon = 30, Rare = 28, Epic = 15, Legendary = 4.3, Mythic = 0.63, Secret = 0.07 } },
	{ "candy", "Pays des bonbons", C(255, 140, 200), "candy", { Common = 12, Uncommon = 24, Rare = 30, Epic = 23, Legendary = 9, Mythic = 1.8, Secret = 0.2, Divine = 0.005 } },
	{ "ruins", "Ruines oubliées", C(150, 176, 110), "ruins", { Common = 6, Uncommon = 16, Rare = 28, Epic = 29, Legendary = 16, Mythic = 4.5, Secret = 0.5, Divine = 0.015 } },
	{ "night", "Nuit étoilée", C(110, 130, 255), "night", { Common = 3, Uncommon = 10, Rare = 22, Epic = 32, Legendary = 23, Mythic = 8.8, Secret = 1.2, Divine = 0.05 } },
	{ "sky", "Temple céleste", C(255, 214, 110), "sky", { Common = 1, Uncommon = 5, Rare = 15, Epic = 30, Legendary = 30, Mythic = 16, Secret = 3, Divine = 0.12 }, { 7 } },
}

-- Force requise par zone (provisoire, à équilibrer avec TrainingConfig)
local FORCE = { 0, 100, 600, 2500, 10000, 40000, 150000, 500000 }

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
		odds = row[5] :: { [string]: number },
		pools = (row[6] :: { number }?) or { i },
		force = FORCE[i] or 0,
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
