--!strict
-- Probabilités des voitures, partagées : le serveur tire, le client affiche les mêmes chiffres
-- (« 1/X »). Dans une zone, chaque rareté a sa part (ZoneConfig.odds) ; la chance multiplie
-- la part des raretés plus rares : poids × chance ^ EconomyConfig.LUCK_POWER.
-- Dans une rareté, les voitures de la zone se partagent sa part selon leur poids
-- (CarConfig.weight). Une zone ne donne que les voitures de sa collection (ZoneConfig.pools) :
-- une rareté sans voiture dans la zone ne sort pas, les autres se partagent sa part.

local Config = script.Parent:WaitForChild("Config")
local CarConfig = require(Config.CarConfig)
local EconomyConfig = require(Config.EconomyConfig)
local ZoneConfig = require(Config.ZoneConfig)
local RarityConfig = require(Config.RarityConfig)
local Format = require(script.Parent.Format)

local Odds = {}

export type Entry = { car: CarConfig.Car, p: number }

local function pool(zoneIndex: number, rarity: string): { CarConfig.Car }
	local zone = ZoneConfig.list[zoneIndex]
	local cars = {}
	for _, z in (if zone then zone.pools else { zoneIndex }) do
		for _, c in CarConfig.inZone(z, rarity) do
			table.insert(cars, c)
		end
	end
	return cars
end

-- Liste des voitures possibles dans la zone, avec leur probabilité (somme = 1).
function Odds.carChances(zoneIndex: number, luck: number?): { Entry }
	local zone = ZoneConfig.list[zoneIndex] or ZoneConfig.list[1]
	local l = math.max(1, luck or 1)
	local rarities: { { id: string, w: number } } = {}
	for _, r in RarityConfig.list do
		local share = zone.odds[r.id]
		if share and share > 0 and #pool(zone.index, r.id) > 0 then
			table.insert(rarities, { id = r.id, w = share * l ^ EconomyConfig.LUCK_POWER[r.id] })
		end
	end
	local total = 0
	for _, r in rarities do
		total += r.w
	end
	local out: { Entry } = {}
	for _, r in rarities do
		local cars = pool(zone.index, r.id)
		local sum = 0
		for _, c in cars do
			sum += c.weight
		end
		for _, c in cars do
			table.insert(out, { car = c, p = r.w / total * c.weight / sum })
		end
	end
	return out
end

-- Probabilité d'une voiture précise dans une zone (0 si elle n'y est pas).
function Odds.chanceOf(carId: string, zoneIndex: number, luck: number?): number
	for _, e in Odds.carChances(zoneIndex, luck) do
		if e.car.id == carId then
			return e.p
		end
	end
	return 0
end

-- Tire une voiture de la zone (serveur uniquement : le Random vient du serveur).
function Odds.roll(random: Random, zoneIndex: number, luck: number?): (CarConfig.Car, number)
	local entries = Odds.carChances(zoneIndex, luck)
	local x = random:NextNumber()
	for _, e in entries do
		x -= e.p
		if x <= 0 then
			return e.car, e.p
		end
	end
	local last = entries[#entries]
	return last.car, last.p
end

-- « 1/1 234 » ou « 1/1,5 M » à partir d'une probabilité
function Odds.oneIn(p: number): string
	if p <= 0 then
		return "?"
	end
	local n = math.max(1, math.floor(1 / p + 0.5))
	if n >= 1e5 then -- deux chiffres suffisent : 998 001 s'écrit 1 M
		local step = 10 ^ (math.floor(math.log10(n)) - 1)
		n = math.floor(n / step + 0.5) * step
	end
	return "1/" .. Format.number(n)
end

return Odds
