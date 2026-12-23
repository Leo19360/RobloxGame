--!strict
-- Pass de combat : des saisons de 30 jours, 30 paliers, une ligne gratuite et une ligne premium (article « season » de
-- RobuxConfig). Les points se gagnent seulement en jouant (EconomyConfig.PASS.XP).
-- Ligne premium : récompenses fixes, écrites ici et montrées avant l'achat. Jamais d'argent, d'œuf, de jeton ni de lancer
-- chanceux : payer ne donne rien au hasard.
-- Règles : server/Services/BattlePassService. Fenêtre : client BattlePassController.
-- Nouvelle saison : ajouter un bloc à SEASONS. Tant qu'il n'y en a pas, la dernière recommence, et ce que le joueur a
-- déjà devient de la Force.

local CarConfig = require(script.Parent.CarConfig)
local EconomyConfig = require(script.Parent.EconomyConfig)
local PilotConfig = require(script.Parent.PilotConfig)
local TrainingConfig = require(script.Parent.TrainingConfig)
local TuningConfig = require(script.Parent.TuningConfig)

local C = Color3.fromRGB
local P = EconomyConfig.PASS

export type Reward = {
	kind: string, -- money | force | tokens | super | look | pilot | car
	minutes: number?, -- argent : minutes de revenu ; Force : minutes de tir à la corde
	n: number?, -- jetons, lancers super chanceux
	id: string?, -- pièce de l'atelier, pilote ou voiture
	what: string?, -- look : paint | wheels | spoiler
}
export type Season = { name: string, color: Color3, free: { Reward }, paid: { Reward } }

local BattlePass = {}

BattlePass.START_DAY = 20810 -- premier jour de la saison 1 : 23/12/2026 (jours UTC, DailyService.today)
BattlePass.SEASON_DAYS = 30
BattlePass.TIERS = 30

------------------------------------------------------------------ récompenses
local function money(minutes: number): Reward
	return { kind = "money", minutes = minutes }
end
local function force(minutes: number): Reward
	return { kind = "force", minutes = minutes }
end
local function tokens(n: number): Reward
	return { kind = "tokens", n = n }
end
local function super(n: number): Reward
	return { kind = "super", n = n }
end
local function look(id: string): Reward
	for what, items in TuningConfig.byId do
		local item = items[id]
		if item then
			assert(item.range == "pass", "BattlePassConfig : " .. id .. " se vend à l'atelier")
			return { kind = "look", id = id, what = what }
		end
	end
	error("BattlePassConfig : pièce inconnue " .. id)
end
local function pilot(id: string): Reward
	assert(PilotConfig.byId[id] and PilotConfig.byId[id].egg == "pass", "BattlePassConfig : pilote inconnu " .. id)
	return { kind = "pilot", id = id }
end
local function car(id: string): Reward
	assert(CarConfig.byId[id] and CarConfig.byId[id].special, "BattlePassConfig : voiture inconnue " .. id)
	return { kind = "car", id = id }
end

-- Une ligne = cinq paliers
BattlePass.SEASONS = {
	{
		name = "Grand Froid",
		color = C(70, 165, 255),
		free = {
			money(5), tokens(1), force(5), money(5), tokens(2),
			force(5), money(8), tokens(2), force(8), super(1),
			money(8), look("givre"), tokens(2), force(8), money(10),
			tokens(3), force(10), super(1), money(10), tokens(3),
			force(10), money(15), tokens(3), look("flocon"), force(15),
			money(15), super(2), tokens(4), force(20), look("sucre"),
		},
		paid = {
			pilot("flocon"), force(10), look("pull"), force(10), look("rubis"),
			force(15), look("halorose"), force(15), look("feufroid"), look("glacier"),
			force(20), look("neonrose"), force(20), look("emeraude"), pilot("yetiturbo"),
			force(25), look("turbineglace"), look("nuitpolaire"), force(25), look("saphir"),
			force(30), look("neonvert"), look("dragonglace"), force(30), look("aurore"),
			force(40), look("flocondor"), look("platine"), force(60), car("traineau_turbo"),
		},
	},
} :: { Season }

for i, season in BattlePass.SEASONS do
	assert(#season.free == BattlePass.TIERS and #season.paid == BattlePass.TIERS, "BattlePassConfig : la saison " .. i .. " n'a pas 30 paliers")
	for _, reward in season.paid do
		assert(reward.kind ~= "money" and reward.kind ~= "tokens" and reward.kind ~= "super", "BattlePassConfig : pas de " .. reward.kind .. " dans la ligne premium")
	end
end

------------------------------------------------------------------ saisons
-- Numéro de la saison d'un jour
function BattlePass.current(day: number): number
	return math.max(1, (day - BattlePass.START_DAY) // BattlePass.SEASON_DAYS + 1)
end

function BattlePass.season(id: number): Season
	return BattlePass.SEASONS[math.clamp(id, 1, #BattlePass.SEASONS)]
end

-- Premier jour après la saison
function BattlePass.endDay(id: number): number
	return BattlePass.START_DAY + id * BattlePass.SEASON_DAYS
end

------------------------------------------------------------------ paliers
-- Points à réunir pour chaque palier ; le premier est offert
BattlePass.NEED = { 0 }
for tier = 2, BattlePass.TIERS do
	BattlePass.NEED[tier] = BattlePass.NEED[tier - 1] + P.FIRST + P.STEP * (tier - 2)
end

function BattlePass.tierOf(xp: number): number
	for tier = BattlePass.TIERS, 2, -1 do
		if xp >= BattlePass.NEED[tier] then
			return tier
		end
	end
	return 1
end

------------------------------------------------------------------ quantités
-- Quantité exacte pour ce joueur, tout de suite (même calcul pour l'affichage et pour le serveur)
function BattlePass.amount(reward: Reward, income: number, trainLevel: number, forceMult: number): number
	local minutes = reward.minutes or 0
	if reward.kind == "money" then
		return math.floor(minutes * math.max(P.MIN, 60 * income))
	elseif reward.kind == "force" then
		return math.floor(TrainingConfig.perMinute(trainLevel, forceMult) * minutes)
	end
	return reward.n or 1
end

return BattlePass
