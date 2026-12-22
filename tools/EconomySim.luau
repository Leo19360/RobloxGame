--!strict
-- Simulateur de progression de Throw the Car (étape 3). Outil de réglage, jamais exécuté en jeu.
-- Synchronisé dans ServerStorage.DevTools : à lancer dans Studio (contexte Edit, barre de commande
-- ou execute_luau). Il lit les chiffres de Shared/Config/EconomyConfig, ou un jeu de paramètres
-- passé en argument (copie modifiée, pour essayer des réglages sans toucher au jeu).
--
-- Joueur modélisé : actif, sans renaissance, vise la zone la plus lointaine ouverte.
--   * un lancer dure : vol (distance / vitesse du crochet) + suspense + révélation de la rareté
--     + DECISION secondes (lire la carte, cliquer, relancer). Mesuré en Play le 14/12 : 1,2 s de
--     vol en zone 1, 2,7 s de révélation, 1 s de recharge.
--   * tir à la corde : PULLS tractions par cycle de PULLS × PULL_TIME + RESET_TIME secondes.
--   * garde chaque voiture tant que le garage n'est pas plein, ensuite remplace la moins rentable
--     ou vend.
--   * achète le palier de tir suivant dès que possible, puis le crochet suivant s'il coûte au plus
--     HOOK_BUDGET × le prochain palier (ou dès qu'il est payable s'il n'y a plus de palier).
--   * s'entraîne quand la zone suivante est fermée, sauf si l'entraînement au palier actuel serait
--     trop long (TRAIN_OR_THROW) et qu'un palier est en vue : il lance pour le payer.

local RS = game:GetService("ReplicatedStorage")
local Config = RS:WaitForChild("Shared"):WaitForChild("Config")
local EconomyConfig = require(Config.EconomyConfig)
local ZoneConfig = require(Config.ZoneConfig)
local RarityConfig = require(Config.RarityConfig)
local CarConfig = require(Config.CarConfig)
local GameConfig = require(Config.GameConfig)
local HookConfig = require(Config.HookConfig)

local Sim = {}

Sim.DECISION = 2.0
Sim.HOOK_BUDGET = 0.5
Sim.TRAIN_SHARE = 0.5 -- part du temps passée au tir à la corde (le reste à lancer)
Sim.TAP_HIT = 0.7 -- part des tractions où le joueur clique au bon moment (Economy.TAP_BONUS)
local LUCK_CURVE = 0.5 -- comme Shared/Odds.luau

local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = deepCopy(v)
	end
	return out
end

-- Copie modifiable des chiffres du jeu
function Sim.params(): any
	return deepCopy(EconomyConfig)
end

type Draw = { p: number, rarity: string, value: number, income: number }

-- Table des tirages d'une zone, même calcul que Shared/Odds.luau mais avec les paramètres P.
local function drawTable(P: any, zoneIndex: number, luck: number): { Draw }
	local zone = ZoneConfig.list[zoneIndex]
	local odds = P.ZONES[zoneIndex].odds
	local rar = {}
	local total = 0
	for rank, r in RarityConfig.list do
		local cars = {}
		for _, z in zone.pools do
			for _, c in CarConfig.inZone(z, r.id) do
				table.insert(cars, c)
			end
		end
		local share = odds[r.id]
		if share and share > 0 and #cars > 0 then
			local w = share * luck ^ ((rank - 1) * LUCK_CURVE)
			total += w
			table.insert(rar, { id = r.id, w = w, cars = cars })
		end
	end
	local out: { Draw } = {}
	for _, r in rar do
		local sum = 0
		for _, c in r.cars do
			sum += c.weight
		end
		local base = RarityConfig.byId[r.id]
		local e = P.RARITIES[r.id]
		for _, c in r.cars do
			local mult = c.value / base.value -- multiplicateur propre à la voiture (CarRoster)
			table.insert(out, { p = r.w / total * c.weight / sum, rarity = r.id, value = math.floor(e.value * mult), income = e.income * mult })
		end
	end
	return out
end
Sim.drawTable = drawTable

local function throwTime(zone: number, rarity: string): number
	local z = ZoneConfig.list[zone]
	local flight = math.clamp((z.from + z.to) / 2 / GameConfig.HOOK_SPEED, 0.8, 4.5)
	return flight + GameConfig.SUSPENSE_TIME + RarityConfig.byId[rarity].revealTime * 0.5 + Sim.DECISION
end
Sim.throwTime = throwTime

local function unlocked(P: any, force: number): number
	local best = 1
	for i, z in P.ZONES do
		if force >= z.force then
			best = i
		end
	end
	return best
end

export type Log = { t: number, zone: number, money: number, force: number, income: number, tier: number, hook: number, cars: number }
export type Run = { zoneAt: { number }, tierAt: { number }, hookAt: { number }, log: { Log } }

function Sim.run(P: any, seed: number, horizon: number): Run
	local rng = Random.new(seed)
	local cache: { [string]: { Draw } } = {}
	local hooks = {}
	for i, h in HookConfig.list do
		hooks[i] = P.HOOKS[h.id]
	end
	local t, money, force = 0, 0, 0
	local tier, hook, base = 1, 1, 1
	local trained = 0
	local cars: { number } = {}
	local income = 0
	local zoneAt, tierAt, hookAt = { 0 }, { 0 }, { 0 }
	local log: { Log } = {}
	local nextLog = 0
	local cycle = P.PULLS * P.PULL_TIME + P.RESET_TIME

	while t < horizon do
		while t >= nextLog do
			table.insert(log, { t = nextLog, zone = unlocked(P, force), money = money, force = force, income = income, tier = tier, hook = hook, cars = #cars })
			nextLog += 60
		end
		local nextTier = P.TRAINING[tier + 1]
		if nextTier and money >= nextTier.cost then
			money -= nextTier.cost
			tier += 1
			tierAt[tier] = t
			continue
		end
		-- places de la base : achetées dès que possible, comme le palier
		local nextBase = P.BASE[base + 1]
		if nextBase and #cars >= P.BASE[base].slots and money >= nextBase.cost then
			money -= nextBase.cost
			base += 1
			continue
		end
		local nextHook = hooks[hook + 1]
		if nextHook and money >= nextHook.price and (not nextTier or nextHook.price <= Sim.HOOK_BUDGET * nextTier.cost) then
			money -= nextHook.price
			hook += 1
			hookAt[hook] = t
			continue
		end
		local z = unlocked(P, force)
		local nextZone = P.ZONES[z + 1]
		local train = nextZone ~= nil and #cars > 0 and trained < t * Sim.TRAIN_SHARE
		if train then
			t += cycle
			money += income * cycle
			trained += cycle
			force += P.TRAINING[tier].gain * P.PULLS * (1 + (P.TAP_BONUS - 1) * Sim.TAP_HIT)
		else
			local key = z .. ":" .. hook
			local list = cache[key]
			if not list then
				list = drawTable(P, z, hooks[hook].luck)
				cache[key] = list
			end
			local x = rng:NextNumber()
			local car = list[#list]
			for _, e in list do
				x -= e.p
				if x <= 0 then
					car = e
					break
				end
			end
			local dt = throwTime(z, car.rarity)
			t += dt
			money += income * dt
			if #cars < P.BASE[base].slots then
				table.insert(cars, car.income)
				income += car.income
				table.sort(cars)
			elseif car.income > cars[1] then
				income += car.income - cars[1]
				cars[1] = car.income
				table.sort(cars)
			else
				money += car.value
			end
		end
		local nz = unlocked(P, force)
		for i = 2, nz do
			if not zoneAt[i] then
				zoneAt[i] = t
			end
		end
	end
	return { zoneAt = zoneAt, tierAt = tierAt, hookAt = hookAt, log = log }
end

local function median(values: { number }): number
	table.sort(values)
	return values[math.ceil(#values / 2)]
end

-- N parties : temps médian pour ouvrir chaque zone, atteindre chaque palier, acheter chaque crochet
-- (math.huge = pas atteint dans l'horizon), et la partie médiane (pour le relevé minute par minute).
function Sim.summary(P: any?, n: number?, horizon: number?)
	local params = P or Sim.params()
	local count = n or 15
	local runs = {}
	for i = 1, count do
		runs[i] = Sim.run(params, 1000 + i, horizon or 8 * 3600)
	end
	local function col(key: string, size: number)
		local out = {}
		for i = 1, size do
			local v = {}
			for _, r in runs do
				table.insert(v, (r :: any)[key][i] or math.huge)
			end
			out[i] = median(v)
		end
		return out
	end
	local zones = col("zoneAt", #params.ZONES)
	-- partie dont l'arrivée en dernière zone est la plus proche de la médiane
	local target = zones[#zones]
	local best, bestGap = runs[1], math.huge
	for _, r in runs do
		local gap = math.abs((r.zoneAt[#zones] or math.huge) - target)
		if gap < bestGap then
			best, bestGap = r, gap
		end
	end
	return { zones = zones, tiers = col("tierAt", #params.TRAINING), hooks = col("hookAt", #HookConfig.list), run = best }
end

function Sim.fmtTime(s: number): string
	if s == math.huge then
		return "—"
	end
	if s < 3600 then
		return string.format("%d min %02d s", s // 60, math.floor(s % 60))
	end
	return string.format("%d h %02d", s // 3600, (s % 3600) // 60)
end

-- Ligne courte pour comparer des réglages
function Sim.brief(P: any?, n: number?): string
	local s = Sim.summary(P, n)
	local t = {}
	for i, v in s.zones do
		table.insert(t, string.format("z%d %s", i, Sim.fmtTime(v)))
	end
	return table.concat(t, " | ")
end

return Sim
