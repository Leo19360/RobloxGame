--!strict
-- Revenu, prix de vente et vitesse d'une voiture POSSÉDÉE (entrée de profile.cars) : ceux de son modèle (CarConfig,
-- CarSpeed) avec le moteur réglé à l'atelier (owned.e, EconomyConfig.TUNING). Même calcul pour le serveur et le client.
-- Voitures à part (CarConfig.special : hypercar payante, voiture du pass de combat) : leur revenu suit la meilleure
-- voiture normale du joueur et leur vitesse suit sa zone la plus avancée ; elles restent utiles toute la partie, sans
-- jamais donner à un débutant l'argent d'un joueur avancé. Elles ne se vendent pas.
-- cars : toutes les voitures du joueur (seulement utile pour ces voitures à part).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local GameConfig = require(Shared.Config.GameConfig)
local CarSpeed = require(Shared.CarSpeed)

local CarStats = {}

-- Champs d'une voiture possédée lus ici (le profil en a d'autres : uid, t, b, l)
export type Look = { c: string?, w: string?, s: string?, e: number? } -- peinture, roues, aileron (TuningConfig), moteur
export type Owned = { carId: string, e: number?, c: string?, w: string?, s: string? }

local ENGINE = EconomyConfig.TUNING.ENGINE

local function engine(owned: Owned): number
	return math.clamp(owned.e or 0, 0, #ENGINE.COST)
end

-- Meilleur revenu et zone la plus avancée parmi les voitures normales
local function best(cars: { any }?): (number, number)
	local income, zone = 0, 1
	for _, o in cars or {} do
		local car = CarConfig.byId[o.carId]
		if car and not car.special then
			income = math.max(income, car.income)
			zone = math.max(zone, car.zone)
		end
	end
	return income, zone
end

-- Revenu de base ($/s), sans les multiplicateurs du joueur
function CarStats.income(owned: Owned, cars: { any }?): number
	local car = CarConfig.byId[owned.carId]
	if not car then
		return 0
	end
	local income = car.income
	if car.special then
		local top = best(cars)
		income = math.max(car.special.min, top * car.special.share)
	end
	return income * (1 + ENGINE.INCOME * engine(owned))
end

-- Prix de vente de base (60 s de revenu), sans les multiplicateurs du joueur ; 0 = invendable
function CarStats.value(owned: Owned): number
	local car = CarConfig.byId[owned.carId]
	if not car or car.special then
		return 0
	end
	return math.floor(car.value * (1 + ENGINE.INCOME * engine(owned)))
end

-- Zone de la voiture ; une voiture à part compte comme la zone la plus avancée du joueur
function CarStats.zone(owned: Owned, cars: { any }?): number
	local car = CarConfig.byId[owned.carId]
	if car and car.special then
		local _, zone = best(cars)
		return zone
	end
	return math.max(1, if car then car.zone else 1)
end

-- Pour classer les voitures (meilleures d'abord) : le revenu, les voitures à part comprises
function CarStats.rank(owned: Owned, cars: { any }?): number
	return CarStats.income(owned, cars)
end

-- Multiplicateur de vitesse (comme CarSpeed.mult)
function CarStats.speed(owned: Owned, cars: { any }?): number
	local car = CarConfig.byId[owned.carId]
	local mult = CarSpeed.mult(owned.carId)
	if car and car.special then
		local _, zone = best(cars)
		mult = (1 + GameConfig.SPEED_ZONE_STEP) ^ (zone - 1) * (1 + car.special.speed)
	end
	return mult * (1 + ENGINE.SPEED * engine(owned))
end

-- Vitesse sur le circuit de la base (studs/s) et vitesse affichée (km/h)
function CarStats.track(owned: Owned, cars: { any }?): number
	return GameConfig.TRACK_SPEED * CarStats.speed(owned, cars)
end

function CarStats.kmh(owned: Owned, cars: { any }?): number
	return math.floor(GameConfig.SPEED_KMH * CarStats.speed(owned, cars) + 0.5)
end

-- Look choisi à l'atelier (nil = voiture d'origine), donné à CarFactory.build
function CarStats.look(owned: Owned): Look?
	if owned.c or owned.w or owned.s or owned.e then
		return { c = owned.c, w = owned.w, s = owned.s, e = owned.e }
	end
	return nil
end

-- Texte qui change avec la voiture ou son look (pour savoir si un modèle affiché est encore bon)
function CarStats.lookKey(carId: string, look: Look?): string
	return if look then table.concat({ carId, look.c or "", look.w or "", look.s or "", tostring(look.e or 0) }, "|") else carId
end

return CarStats
