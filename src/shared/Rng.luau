--!strict
-- Calcul des probabilités. Partagé : le serveur tire, le client affiche les mêmes chiffres.
-- Formule de chance : poids_i * chance ^ ((i - 1) * LUCK_EXPONENT), puis normalisation à 100 %.
-- Le Commun garde toujours son poids : aucune rareté n'est garantie, aucune n'est impossible.

local Config = script.Parent:WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Zones = require(Config:WaitForChild("Zones"))
local Cars = require(Config:WaitForChild("Cars"))

local LUCK_EXPONENT = 0.6
local MAX_LUCK = 4
local SECRET_SHARE = 0.1 -- part des tirages Mythiques en casse futuriste qui donnent une voiture secrète
local EVENT_SHARE = 0.35 -- part des tirages Légendaires qui donnent la voiture de l'événement en cours

local Rng = {}

Rng.MAX_LUCK = MAX_LUCK

function Rng.clampLuck(luck: number): number
	return math.clamp(luck, 1, MAX_LUCK)
end

-- Probabilités en % pour chaque rareté (même ordre que Rarities.list), somme = 100.
function Rng.chances(zoneIndex: number, luck: number): { number }
	local zone = Zones.list[zoneIndex] or Zones.list[1]
	luck = Rng.clampLuck(luck)
	local weights = {}
	local total = 0
	for i, base in zone.weights do
		local w = base * luck ^ ((i - 1) * LUCK_EXPONENT)
		weights[i] = w
		total += w
	end
	for i, w in weights do
		weights[i] = w / total * 100
	end
	return weights
end

function Rng.rollRarity(random: Random, zoneIndex: number, luck: number): string
	local chances = Rng.chances(zoneIndex, luck)
	local roll = random:NextNumber(0, 100)
	local acc = 0
	for i, p in chances do
		acc += p
		if roll <= acc then
			return Rarities.list[i].id
		end
	end
	return Rarities.list[1].id
end

function Rng.carPool(rarity: string, zoneIndex: number, secret: boolean): { Cars.Car }
	local pool = {}
	for _, car in Cars.list do
		if car.rarity == rarity and car.zone <= zoneIndex and (car.secret == true) == secret and not car.event then
			table.insert(pool, car)
		end
	end
	return pool
end

function Rng.rollCar(random: Random, rarity: string, zoneIndex: number, eventId: string?): Cars.Car
	if eventId and rarity == "Legendary" and random:NextNumber() < EVENT_SHARE then
		for _, car in Cars.list do
			if car.event == eventId then
				return car
			end
		end
	end
	local secret = rarity == "Mythic" and zoneIndex >= 5 and random:NextNumber() < SECRET_SHARE
	local pool = Rng.carPool(rarity, zoneIndex, secret)
	if #pool == 0 then
		pool = Rng.carPool(rarity, Zones.count, false)
	end
	return pool[random:NextInteger(1, #pool)]
end

function Rng.rollValue(random: Random, car: Cars.Car): number
	local r = Rarities.byId[car.rarity]
	local span = r.maxValue - r.minValue
	local lo = r.minValue + span * car.range[1]
	local hi = r.minValue + span * car.range[2]
	return math.floor(random:NextNumber(lo, hi) + 0.5)
end

return Rng
