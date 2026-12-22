--!strict
-- Vitesse d'une voiture selon sa zone d'origine et sa rareté (réglages dans GameConfig) :
-- multiplicateur = (1 + SPEED_ZONE_STEP) ^ (zone − 1) × (1 + bonus de rareté).
-- Sert au circuit de la base, au Grand Prix et à l'affichage (km/h).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)

local CarSpeed = {}

function CarSpeed.mult(carId: string): number
	local car = CarConfig.byId[carId]
	if not car then
		return 1
	end
	local rarity = RarityConfig.byId[car.rarity]
	local zone = math.max(1, car.zone) -- ancienne série (zone 0) : comme la zone 1
	local bonus = GameConfig.SPEED_RARITY_BONUS[if rarity then rarity.index else 1] or 0
	return (1 + GameConfig.SPEED_ZONE_STEP) ^ (zone - 1) * (1 + bonus)
end

-- vitesse sur le circuit de la base (studs/s)
function CarSpeed.track(carId: string): number
	return GameConfig.TRACK_SPEED * CarSpeed.mult(carId)
end

-- vitesse affichée (km/h)
function CarSpeed.kmh(carId: string): number
	return math.floor(GameConfig.SPEED_KMH * CarSpeed.mult(carId) + 0.5)
end

return CarSpeed
