--!strict
-- Pass de combat côté serveur (saisons, paliers et récompenses : BattlePassConfig).
--   Points : PlayerDataService.track, comme les quêtes. Le palier se calcule toujours à partir des points.
--   Récompenses : le client demande seulement « claim » ; la case est cochée et le gain donné au même instant.
--   Ligne premium : achetée dans la boutique Robux (RobuxService appelle unlock), pour la saison en cours. Un achat de
--     trop (deux fenêtres ouvertes, reçu en retard) est gardé pour la saison suivante.
--   Nouvelle saison : ce qui était gagné et pas encore pris est donné, puis tout repart à zéro.
-- Remotes.BattlePass vers le client : "tier", palier | "claimed", { Given } | "season", numéro de la saison.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BattlePassConfig = require(Shared.Config.BattlePassConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local PilotConfig = require(Shared.Config.PilotConfig)
local Remotes = require(Shared.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local PerksService = require(script.Parent.PerksService)
local BaseService = require(script.Parent.BaseService)
local GarageService = require(script.Parent.GarageService)
local GachaService = require(script.Parent.GachaService)
local TrainingService = require(script.Parent.TrainingService)
local DailyService = require(script.Parent.DailyService)

local BattlePassService = {}

type Profile = PlayerDataService.Profile
-- Ce qui a été donné. double : le joueur l'avait déjà, il reçoit « amount » de Force à la place
export type Given = { kind: string, id: string?, what: string?, amount: number?, double: boolean?, equipped: boolean? }

local P = EconomyConfig.PASS
local CLAIM_INTERVAL = 0.25
local SEASON_CHECK = 30 -- secondes

------------------------------------------------------------------ récompenses
local function forceInstead(player: Player, profile: Profile, given: Given, minutes: number)
	given.double = true
	given.amount = TrainingService.minutes(profile, minutes)
	TrainingService.give(player, profile, given.amount :: number)
end

-- Donne une récompense, sans aucune attente
local function give(player: Player, profile: Profile, reward: BattlePassConfig.Reward): Given
	local kind, id = reward.kind, reward.id or ""
	local given: Given = { kind = kind, id = reward.id, what = reward.what }
	local amount = BattlePassConfig.amount(reward, BaseService.incomeOf(profile), profile.trainLevel, PerksService.forceMult(profile))
	if kind == "money" then
		given.amount = amount
		PlayerDataService.addMoney(player, amount)
	elseif kind == "force" then
		given.amount = amount
		TrainingService.give(player, profile, amount)
	elseif kind == "tokens" then
		given.amount = amount
		profile.tokens += amount
	elseif kind == "super" then
		given.amount = amount
		profile.superLuck += amount
	elseif kind == "look" then
		if profile.looks[id] then
			forceInstead(player, profile, given, P.DOUBLE.look)
		else
			profile.looks[id] = true
		end
	elseif kind == "pilot" then
		local got = GachaService.give(player, profile, PilotConfig.byId[id])
		given.double, given.amount, given.equipped = not got.isNew, got.force, got.equipped
	elseif kind == "car" then
		if not GarageService.giveSpecial(player, profile, id, true) then
			forceInstead(player, profile, given, P.DOUBLE.car)
		end
	else
		error("[Pass] récompense inconnue : " .. kind)
	end
	return given
end

-- Donne les récompenses gagnées et pas encore prises : toutes, ou celle d'un palier et d'une ligne
local function collect(player: Player, profile: Profile, onlyTier: number?, onlyLine: string?): { Given }
	local mine = profile.season
	local season = BattlePassConfig.season(mine.id)
	local reached = BattlePassConfig.tierOf(mine.xp)
	local list: { Given } = {}
	for _, line in { "free", "paid" } do
		if (onlyLine and onlyLine ~= line) or (line == "paid" and not mine.premium) then
			continue
		end
		local taken: { [string]: boolean } = (mine :: any)[line]
		local rewards: { BattlePassConfig.Reward } = (season :: any)[line]
		for tier = onlyTier or 1, onlyTier or reached do
			local key = tostring(tier)
			if tier <= reached and not taken[key] then
				taken[key] = true
				table.insert(list, give(player, profile, rewards[tier]))
			end
		end
	end
	return list
end

-- Montre au joueur ce qu'il vient de recevoir
local function announce(player: Player, list: { Given })
	if #list == 0 then
		return
	end
	PlayerDataService.changed(player)
	Remotes.BattlePass:FireClient(player, "claimed", list)
	local pilots = {}
	for _, given in list do
		if given.kind == "pilot" then
			table.insert(pilots, { pilot = given.id, isNew = not given.double, force = given.amount, equipped = given.equipped })
		end
	end
	if #pilots > 0 then
		Remotes.Gacha:FireClient(player, { egg = "pass", many = pilots })
		GachaService.showCrew(player)
	end
end

------------------------------------------------------------------ saisons et points
-- Passe à la saison en cours si le profil est resté à une autre
local function ensure(player: Player, profile: Profile)
	local mine = profile.season
	local id = BattlePassConfig.current(DailyService.today())
	if mine.id >= id then
		return
	end
	local first = mine.id == 0
	local late = if first then {} else collect(player, profile)
	mine.id, mine.xp = id, 0
	table.clear(mine.free)
	table.clear(mine.paid)
	mine.premium = mine.credit > 0
	mine.credit = math.max(0, mine.credit - 1)
	PlayerDataService.changed(player)
	if not first then
		Remotes.BattlePass:FireClient(player, "season", id)
		announce(player, late)
	end
end

local function addXp(player: Player, points: number)
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	ensure(player, profile)
	local mine = profile.season
	local before = BattlePassConfig.tierOf(mine.xp)
	mine.xp = math.min(mine.xp + points, BattlePassConfig.NEED[BattlePassConfig.TIERS])
	local after = BattlePassConfig.tierOf(mine.xp)
	if after > before then
		PlayerDataService.changed(player)
		Remotes.BattlePass:FireClient(player, "tier", after)
	end
end

-- Ce que le client affiche (envoyé avec l'état du joueur)
function BattlePassService.snapshot(profile: Profile): any
	local mine = profile.season
	local id = math.max(1, mine.id)
	return {
		id = id,
		xp = math.floor(mine.xp),
		premium = mine.premium,
		free = mine.free,
		paid = mine.paid,
		endsAt = DailyService.startOf(BattlePassConfig.endDay(id)), -- heure (os.time) de la fin de la saison
	}
end

------------------------------------------------------------------ ligne premium (RobuxService)
function BattlePassService.hasPremium(profile: Profile): boolean
	return profile.season.premium
end

-- Achat livré : active la ligne premium ; déjà active, elle le sera aussi à la saison suivante
function BattlePassService.unlock(player: Player, profile: Profile)
	ensure(player, profile)
	if profile.season.premium then
		profile.season.credit += 1
	else
		profile.season.premium = true
	end
end

------------------------------------------------------------------ démarrage
function BattlePassService.init()
	PlayerDataService.Tracked:Connect(function(player: Player, stat: string, amount: number)
		local points = (P.XP :: { [string]: number })[stat]
		if points and type(amount) == "number" and amount > 0 then
			addXp(player, points * amount)
		end
	end)
	local last: { [Player]: number } = {}
	Remotes.BattlePass.OnServerEvent:Connect(function(player: Player, action: any, tier: any, line: any)
		local profile = PlayerDataService.get(player)
		local now = os.clock()
		if action ~= "claim" or not profile or player:GetAttribute("Loaded") ~= true or now - (last[player] or 0) < CLAIM_INTERVAL then
			return
		end
		last[player] = now
		ensure(player, profile)
		if line == "all" then
			announce(player, collect(player, profile))
		elseif (line == "free" or line == "paid") and type(tier) == "number" and tier % 1 == 0 and tier >= 1 and tier <= BattlePassConfig.TIERS then
			announce(player, collect(player, profile, tier, line))
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		last[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(SEASON_CHECK)
			for _, player in Players:GetPlayers() do
				local profile = PlayerDataService.get(player)
				if profile and player:GetAttribute("Loaded") == true then
					ensure(player, profile) -- la saison change pendant la partie
				end
			end
		end
	end)
end

function BattlePassService.onLoaded(player: Player)
	local profile = PlayerDataService.get(player)
	if profile then
		ensure(player, profile)
	end
end

return BattlePassService
