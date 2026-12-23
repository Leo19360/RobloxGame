--!strict
-- Les voitures du jeu.
-- 1) La collection : 36 voitures des fiches (zones 1 à 7, Config/CarRoster.luau) et 80 ajoutées le 14/12
--    (10 par zone, zones 1 à 8, Config/CarRosterExt.luau), en maillages Blender (blender/carmesh*.py) ; avant :
--    modèles en pièces studs dans Shared.CarModels.<id> (blender/carkit.py + carkit_models.py).
--    Pour ajouter une voiture : une fonction dans carkit_models.py, puis relancer carkit.py.
-- 2) L'ancienne série (ROWS ci-dessous) : retirée des tirages (zone 0), gardée pour les sauvegardes. Refaite le
--    23/12/2026 en maillages (blender/carmesh_models4.py, dans le kit des voitures à part) : ses cotes viennent du kit.
-- 3) Les voitures à part (SPECIAL ci-dessous, zone 0) : hypercar de la boutique Robux et voitures du pass de combat,
--    jamais dans un lancer ; leur revenu et leur vitesse suivent le joueur (CarStats). Modèles : carmesh_models3.py.
-- model  : nom du maillage dans le kit (<model>_Body / <model>_Trim), aussi utilisé par la forme de secours
-- zone   : zone d'origine (index dans ZoneConfig, 0 = plus obtenable) ; voir ZoneConfig.pools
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
	kit: boolean?, -- modèle en pièces généré (Shared.CarModels.<id>)
	height: number?,
	special: { share: number, min: number, speed: number }?, -- voiture à part (CarStats) : revenu et vitesse suivent le joueur
	source: string?, -- voiture à part : d'où elle vient (texte affiché)
}

local CarRoster = require(script.Parent.CarRoster)
local CarRosterExt = require(script.Parent.CarRosterExt) -- 80 voitures ajoutées, 10 par zone (carmesh.py --set=ext)

local C = Color3.fromRGB

-- Ancienne série (zone 0 : plus obtenable).
-- { id, nom, rareté, zone, poids, classe, couleur, longueur, largeur, multiplicateur de valeur }
local ROWS = {
	{ "pebble", "Galet", "Common", 0, 40, "city", C(110, 200, 255), 7.2, 4.4, 1 },
	{ "breeze", "Brise", "Common", 0, 35, "hatch", C(255, 140, 120), 8.4, 4.8, 1.1 },
	{ "dash", "Flèche", "Common", 0, 25, "sedan", C(255, 210, 80), 9.2, 4.8, 1.25 },
	{ "metro", "Métro", "Uncommon", 0, 100, "sedan", C(120, 230, 160), 10.2, 5.0, 1 },

	{ "tribe", "Tribu", "Uncommon", 0, 40, "suv", C(80, 150, 110), 10.0, 5.4, 1 },
	{ "hauler", "Benne", "Uncommon", 0, 30, "pickup", C(230, 110, 50), 11.5, 5.4, 1.15 },
	{ "wagon", "Break", "Uncommon", 0, 30, "wagon", C(150, 170, 255), 10.6, 5.0, 1.2 },
	{ "swift", "Swift", "Rare", 0, 100, "coupe", C(255, 70, 80), 10.0, 5.0, 1 },

	{ "rally", "Rallye X", "Rare", 0, 40, "rally", C(60, 120, 255), 8.8, 5.0, 1 },
	{ "thunder", "Tonnerre", "Rare", 0, 35, "muscle", C(255, 200, 40), 11.0, 5.4, 1.15 },
	{ "ridge", "Crête", "Rare", 0, 25, "offroad", C(120, 200, 80), 11.0, 5.8, 1.3 },
	{ "viper", "Vipère", "Epic", 0, 100, "sport", C(40, 220, 120), 11.0, 5.4, 1 },

	{ "blade", "Lame", "Epic", 0, 55, "super", C(255, 120, 30), 11.4, 5.8, 1.1 },
	{ "fang", "Croc", "Epic", 0, 45, "roadster", C(230, 40, 60), 10.2, 5.4, 1.25 },
	{ "monarch", "Monarque", "Legendary", 0, 100, "limo", C(40, 40, 60), 13.5, 5.6, 1 },

	{ "aurora", "Aurore", "Legendary", 0, 55, "gt", C(255, 245, 235), 12.2, 5.6, 1.15 },
	{ "tempest", "Tempête", "Legendary", 0, 45, "super", C(70, 90, 255), 11.8, 6.0, 1.3 },
	{ "phantom", "Fantôme", "Mythic", 0, 100, "hyper", C(25, 25, 35), 12.4, 6.0, 1 },

	{ "nova", "Nova", "Mythic", 0, 100, "future", C(255, 90, 220), 11.6, 5.8, 1.3 },
	{ "seraph", "Séraphin", "Mythic", 0, 100, "gt", C(255, 236, 190), 12.0, 5.8, 1.25 },
	{ "quantum", "Quantum", "Secret", 0, 100, "hover", C(120, 255, 240), 11.0, 5.6, 1 },
}

-- Une voiture d'une zone élevée vaut plus (EconomyConfig.ZONE_MULT) ; ancienne série (zone 0) comme la zone 1
local ZONE_MULT = require(script.Parent.EconomyConfig).ZONE_MULT
local function zoneMult(zone: number): number
	return ZONE_MULT[math.clamp(zone, 1, #ZONE_MULT)]
end

-- Multiplicateur propre à la voiture, adouci pour les raretés qui ont un « spread » (Secret, Divin)
local RARITIES: { [string]: any } = require(script.Parent.EconomyConfig).RARITIES
local function ownMult(rarity: string, mult: number): number
	return 1 + (mult - 1) * (RARITIES[rarity].spread or 1)
end

local list: { Car } = {}
local byId: { [string]: Car } = {}
local specialKit: { [string]: any } = require(script.Parent.CarMeshKitSpecial)

for _, row in ROWS do
	local rarity = RarityConfig.byId[row[3] :: string]
	assert(rarity, "Rareté inconnue : " .. tostring(row[3]))
	local mult = ownMult(rarity.id, row[10] :: number)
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
		value = math.floor(rarity.value * mult * zoneMult(row[4] :: number)),
		income = math.floor(rarity.income * mult * zoneMult(row[4] :: number) * 10) / 10,
		hover = row[6] == "hover" or nil,
	}
	local mesh = specialKit[car.id] -- maillage du 23/12 : les vraies cotes
	if mesh then
		local size: Vector3 = mesh.size
		car.length, car.width, car.height = size.Z, size.X, size.Y
	end
	table.insert(list, car)
	byId[car.id] = car
end

-- La collection (générée) : les 36 voitures d'origine puis les 80 ajoutées
local rows = table.clone(CarRoster) :: { any }
for _, row in CarRosterExt do
	table.insert(rows, row)
end
for _, row in rows do
	local rarity = RarityConfig.byId[row[3] :: string]
	assert(rarity, "Rareté inconnue : " .. tostring(row[3]))
	local mult = ownMult(rarity.id, row[6] :: number)
	local car: Car = {
		id = row[1] :: string,
		name = row[2] :: string,
		model = row[1] :: string,
		rarity = rarity.id,
		zone = row[4] :: number,
		weight = row[5] :: number,
		class = "kit",
		paint = row[11] :: Color3,
		length = row[7] :: number,
		width = row[8] :: number,
		height = row[9] :: number,
		value = math.floor(rarity.value * mult * zoneMult(row[4] :: number)),
		income = math.floor(rarity.income * mult * zoneMult(row[4] :: number) * 10) / 10,
		kit = true,
	}
	assert(byId[car.id] == nil, "Voiture en double : " .. car.id)
	table.insert(list, car)
	byId[car.id] = car
end

-- Voitures à part : { id, nom, réglages (EconomyConfig.SPECIAL_CARS), d'où elle vient }
local SPECIAL = {
	{ "olympe_v16", "Olympe V16", "hyper", "Boutique Robux" },
	{ "traineau_turbo", "Traîneau Turbo", "pass", "Pass de combat" },
}
local SPECIAL_CARS: { [string]: any } = require(script.Parent.EconomyConfig).SPECIAL_CARS
for _, row in SPECIAL do
	local id = row[1]
	local rule, kit = SPECIAL_CARS[row[3]], specialKit[id]
	local size: Vector3 = kit.size
	local car: Car = {
		id = id,
		name = row[2],
		model = id,
		rarity = "Divine",
		zone = 0,
		weight = 0,
		class = "kit",
		paint = kit.roles.paint.color,
		length = size.Z,
		width = size.X,
		height = size.Y,
		value = 0, -- invendable
		income = rule.min, -- au moins ; le vrai revenu : CarStats.income
		kit = true,
		special = rule,
		source = row[4],
	}
	table.insert(list, car)
	byId[id] = car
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

-- Toutes les voitures d'une rareté, toutes zones confondues.
local function ofRarity(rarity: string): { Car }
	local out = {}
	for _, car in list do
		if car.rarity == rarity then
			table.insert(out, car)
		end
	end
	return out
end

return {
	list = list,
	ofRarity = ofRarity,
	byId = byId,
	count = #list,
	inZone = inZone,
}
