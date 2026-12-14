--!strict
-- Les voitures du jeu. Pour ajouter une voiture : une ligne ici (+ son modèle dans blender/cars2.py).
-- model  : nom du maillage dans le kit (<model>_Body / <model>_Trim), aussi utilisé par la forme de secours
-- zone   : zone d'origine (index dans ZoneConfig) ; la zone ne donne que ses propres voitures
-- weight : probabilité relative parmi les voitures de même rareté dans la même zone
-- value / income : valeur de vente et revenu par seconde (provisoires)
-- class  : silhouette de secours tant que les maillages ne sont pas chargés

local RarityConfig = require(script.Parent.RarityConfig)

export type Car = {
	id: string,
	name: string,
	model: string,
	rarity: string,
	zone: number,
	weight: number,
	value: number,
	income: number,
	class: string,
	paint: Color3,
	length: number,
	width: number,
	hover: boolean?,
}

local C = Color3.fromRGB

-- { id, nom, rareté, zone, poids, classe, couleur, longueur, largeur, multiplicateur de valeur }
local ROWS = {
	{ "pebble", "Galet", "Common", 1, 40, "city", C(110, 200, 255), 7.2, 4.4, 1 },
	{ "breeze", "Brise", "Common", 1, 35, "hatch", C(255, 140, 120), 8.4, 4.8, 1.1 },
	{ "dash", "Flèche", "Common", 1, 25, "sedan", C(255, 210, 80), 9.2, 4.8, 1.25 },
	{ "metro", "Métro", "Uncommon", 1, 100, "sedan", C(120, 230, 160), 10.2, 5.0, 1 },

	{ "tribe", "Tribu", "Uncommon", 2, 40, "suv", C(80, 150, 110), 10.0, 5.4, 1 },
	{ "hauler", "Benne", "Uncommon", 2, 30, "pickup", C(230, 110, 50), 11.5, 5.4, 1.15 },
	{ "wagon", "Break", "Uncommon", 2, 30, "wagon", C(150, 170, 255), 10.6, 5.0, 1.2 },
	{ "swift", "Swift", "Rare", 2, 100, "coupe", C(255, 70, 80), 10.0, 5.0, 1 },

	{ "rally", "Rallye X", "Rare", 3, 40, "rally", C(60, 120, 255), 8.8, 5.0, 1 },
	{ "thunder", "Tonnerre", "Rare", 3, 35, "muscle", C(255, 200, 40), 11.0, 5.4, 1.15 },
	{ "ridge", "Crête", "Rare", 3, 25, "offroad", C(120, 200, 80), 11.0, 5.8, 1.3 },
	{ "viper", "Vipère", "Epic", 3, 100, "sport", C(40, 220, 120), 11.0, 5.4, 1 },

	{ "blade", "Lame", "Epic", 4, 55, "super", C(255, 120, 30), 11.4, 5.8, 1.1 },
	{ "fang", "Croc", "Epic", 4, 45, "roadster", C(230, 40, 60), 10.2, 5.4, 1.25 },
	{ "monarch", "Monarque", "Legendary", 4, 100, "limo", C(40, 40, 60), 13.5, 5.6, 1 },

	{ "aurora", "Aurore", "Legendary", 5, 55, "gt", C(255, 245, 235), 12.2, 5.6, 1.15 },
	{ "tempest", "Tempête", "Legendary", 5, 45, "super", C(70, 90, 255), 11.8, 6.0, 1.3 },
	{ "phantom", "Fantôme", "Mythic", 5, 100, "hyper", C(25, 25, 35), 12.4, 6.0, 1 },

	{ "nova", "Nova", "Mythic", 6, 100, "future", C(255, 90, 220), 11.6, 5.8, 1.3 },
	{ "quantum", "Quantum", "Secret", 6, 100, "hover", C(120, 255, 240), 11.0, 5.6, 1 },
}

local list: { Car } = {}
local byId: { [string]: Car } = {}

for _, row in ROWS do
	local rarity = RarityConfig.byId[row[3] :: string]
	assert(rarity, "Rareté inconnue : " .. tostring(row[3]))
	local mult = row[10] :: number
	local car: Car = {
		id = row[1] :: string,
		name = row[2] :: string,
		model = row[1] :: string,
		rarity = rarity.id,
		zone = row[4] :: number,
		weight = row[5] :: number,
		class = row[6] :: string,
		paint = row[7] :: Color3,
		length = row[8] :: number,
		width = row[9] :: number,
		value = math.floor(rarity.value * mult),
		income = math.floor(rarity.income * mult * 10) / 10,
		hover = row[6] == "hover" or nil,
	}
	table.insert(list, car)
	byId[car.id] = car
end

-- Voitures d'une zone, et d'une rareté donnée dans cette zone.
local function inZone(zone: number, rarity: string?): { Car }
	local out = {}
	for _, car in list do
		if car.zone == zone and (rarity == nil or car.rarity == rarity) then
			table.insert(out, car)
		end
	end
	return out
end

return {
	list = list,
	byId = byId,
	count = #list,
	inZone = inZone,
}
