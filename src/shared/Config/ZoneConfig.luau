--!strict
-- Les 6 zones de l'allée de récupération, de la plus proche à la plus lointaine.
-- from / to : distance (studs) depuis la ligne de lancer. Le crochet qui s'arrête dans cet
--             intervalle attrape une voiture de cette zone (décidé par le serveur).
-- odds      : probabilité (%) de chaque rareté dans la zone. Seules les raretés qui ont des
--             voitures dans la zone (CarConfig.zone) peuvent sortir.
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
	display: number,
}

local C = Color3.fromRGB
local LENGTH = 150
local START = 20

local ROWS = {
	{ "starter", "Prairie de départ", C(110, 220, 90), "meadow", { Common = 85, Uncommon = 15 } },
	{ "city", "Centre-ville", C(80, 170, 255), "city", { Uncommon = 78, Rare = 22 } },
	{ "sport", "Circuit sport", C(255, 140, 40), "sport", { Rare = 80, Epic = 20 } },
	{ "supercar", "Boulevard néon", C(190, 90, 255), "neon", { Epic = 82, Legendary = 18 } },
	{ "luxury", "Allée de luxe", C(255, 205, 70), "luxury", { Legendary = 86, Mythic = 14 } },
	{ "secret", "Faille secrète", C(60, 255, 210), "secret", { Mythic = 93, Secret = 7 } },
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
		odds = row[5] :: { [string]: number },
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

return {
	list = list,
	count = #list,
	LENGTH = LENGTH,
	START = START,
	atDistance = atDistance,
}
