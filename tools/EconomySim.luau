--!strict
-- Simulateur de progression de Throw the Car (étape 3). Outil de réglage, pas dans le jeu.
-- Il lit les VRAIS modules de config du jeu (ReplicatedStorage.Shared) : à lancer dans Studio
-- (contexte Edit, via la barre de commande ou execute_luau), après la synchro Rojo.
--
-- Joueur modélisé : actif, joue à la main, vise la zone la plus lointaine ouverte.
--   * un lancer dure : vol (distance / vitesse du crochet) + révélation (suspense + rareté)
--     + DECISION secondes (lire la carte, cliquer, relancer) ; mesuré en Play le 14/12 :
--     1,2 s de vol en zone 1, 2,7 s de révélation, 1 s de recharge.
--   * le tir à la corde : PULLS tractions par cycle de PULLS × PULL_TIME + RESET_TIME secondes.
--   * garde chaque voiture tant que le garage n'est pas plein (le revenu passif rembourse la
--     valeur de vente en ~100 s), ensuite ne garde que celles qui battent la moins bonne.
--   * achète le palier de tir suivant dès que possible, puis le crochet suivant s'il coûte au plus
--     HOOK_BUDGET × le prochain palier (ou dès qu'il est payable s'il n'y a plus de palier).
--   * s'entraîne quand la zone suivante est fermée, sauf s'il vaut mieux lancer pour payer le
--     palier suivant (entraînement trop long au palier actuel).
-- Renvoie, pour N parties tirées au sort, le temps médian pour ouvrir chaque zone, plus un
-- relevé minute par minute de la partie médiane.

local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Odds = require(Shared.Odds)
local ZoneConfig = require(Config.ZoneConfig)
local RarityConfig = require(Config.RarityConfig)
local GameConfig = require(Config.GameConfig)
local TrainingConfig = require(Config.TrainingConfig)
local HookConfig = require(Config.HookConfig)

local Sim = {}

Sim.DECISION = 2.0 -- secondes de réaction humaine par lancer (lire la carte, cliquer)
Sim.HOOK_BUDGET = 0.5
Sim.TRAIN_OR_THROW = 90 -- si l'entraînement jusqu'à la zone suivante dépasse ce temps et qu'un
-- palier est en vue, on lance pour le payer

local chanceCache: { [string]: { Odds.Entry } } = {}
local function chances(zone: number, luck: number): { Odds.Entry }
	local key = zone .. ":" .. luck
	local c = chanceCache[key]
	if not c then
		c = Odds.carChances(zone, luck)
		chanceCache[key] = c
	end
	return c
end

local function roll(rng: Random, zone: number, luck: number)
	local x = rng:NextNumber()
	local list = chances(zone, luck)
	for _, e in list do
		x -= e.p
		if x <= 0 then
			return e.car
		end
	end
	return list[#list].car
end

local function throwTime(zone: number, rarity: string): number
	local z = ZoneConfig.list[zone]
	local distance = (z.from + z.to) / 2
	local flight = math.clamp(distance / GameConfig.HOOK_SPEED, 0.8, 4.5)
	local r = RarityConfig.byId[rarity]
	return flight + GameConfig.SUSPENSE_TIME + r.revealTime * 0.5 + Sim.DECISION
end

export type Run = { zoneAt: { number }, log: { { t: number, zone: number, money: number, force: number, income: number, tier: number, hook: number, cars: number } } }

function Sim.run(seed: number, horizon: number, multiplier: number?): Run
	local rng = Random.new(seed)
	local mult = multiplier or 1
	local t, money, force = 0, 0, 0
	local tier, hook = 1, 1
	local cars: { number } = {} -- revenus des voitures gardées (triés croissant)
	local income = 0
	local zoneAt = { 0 }
	local log = {}
	local nextLog = 0
	local cycle = TrainingConfig.PULLS * TrainingConfig.PULL_TIME + TrainingConfig.RESET_TIME
	local pullRate = TrainingConfig.PULLS / cycle

	local function zone(): number
		return ZoneConfig.unlockedFor(force)
	end
	local function advance(dt: number)
		t += dt
		money += income * dt
	end

	while t < horizon do
		-- relevé
		while t >= nextLog do
			table.insert(log, { t = nextLog, zone = zone(), money = money, force = force, income = income, tier = tier, hook = hook, cars = #cars })
			nextLog += 60
		end
		-- achats
		local nextTier = TrainingConfig.tiers[tier + 1]
		if nextTier and money >= nextTier.cost then
			money -= nextTier.cost
			tier += 1
			continue
		end
		local nextHook = HookConfig.list[hook + 1]
		if nextHook and money >= nextHook.price and (not nextTier or nextHook.price <= Sim.HOOK_BUDGET * nextTier.cost) then
			money -= nextHook.price
			hook += 1
			continue
		end
		-- activité
		local z = zone()
		local nextZone = ZoneConfig.list[z + 1]
		local train = false
		if nextZone then
			local rate = TrainingConfig.tier(tier).gain * mult * pullRate
			local trainTime = (nextZone.force - force) / rate
			train = not (nextTier and trainTime > Sim.TRAIN_OR_THROW and money < nextTier.cost)
		end
		if train then
			local dt = cycle
			advance(dt)
			force += TrainingConfig.tier(tier).gain * mult * TrainingConfig.PULLS
		else
			local luck = HookConfig.list[hook].luck
			local car = roll(rng, z, luck)
			advance(throwTime(z, car.rarity))
			local carIncome = car.income * mult
			if #cars < GameConfig.CAR_LIMIT then
				table.insert(cars, carIncome)
				income += carIncome
				table.sort(cars)
			elseif carIncome > cars[1] then
				income += carIncome - cars[1]
				cars[1] = carIncome
				table.sort(cars)
			else
				money += car.value * mult
			end
		end
		local nz = zone()
		for i = 2, nz do
			if not zoneAt[i] then
				zoneAt[i] = t
			end
		end
	end
	return { zoneAt = zoneAt, log = log }
end

-- N parties ; temps médian d'ouverture de chaque zone (nil = pas atteinte dans l'horizon)
function Sim.median(n: number, horizon: number, multiplier: number?)
	local runs = {}
	for i = 1, n do
		runs[i] = Sim.run(1000 + i, horizon, multiplier)
	end
	local out = {}
	for zi = 1, ZoneConfig.count do
		local times = {}
		for _, r in runs do
			table.insert(times, r.zoneAt[zi] or math.huge)
		end
		table.sort(times)
		out[zi] = times[math.ceil(n / 2)]
	end
	-- partie la plus proche de la médiane de la zone la plus lointaine atteinte
	return out, runs
end

local function fmtTime(s: number): string
	if s == math.huge then
		return "pas atteinte"
	end
	if s < 3600 then
		return string.format("%d min %02d s", s // 60, math.floor(s % 60))
	end
	return string.format("%d h %02d min", s // 3600, (s % 3600) // 60)
end
Sim.fmtTime = fmtTime

return Sim
