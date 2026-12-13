--!strict
-- Argent, boosts et achats d'améliorations. Tout passe par le serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Upgrades = require(Shared.Config.Upgrades)
local Events = require(Shared.Config.Events)
local PlayerData = require(script.Parent.PlayerData)

local Economy = {}

Economy.BOOSTS = {
	lucky = { name = "Lucky Boost", luckMultiplier = 1.5 },
	money = { name = "Double Money", moneyMultiplier = 2 },
}

function Economy.boostActive(profile: PlayerData.Profile, id: string): boolean
	local ends = profile.boosts[id]
	return ends ~= nil and ends > os.time()
end

function Economy.addBoost(player: Player, id: string, seconds: number)
	local profile = PlayerData.get(player)
	if not profile or not Economy.BOOSTS[id] then
		return
	end
	local now = os.time()
	local current = profile.boosts[id] or 0
	profile.boosts[id] = math.max(current, now) + seconds
	PlayerData.changed(player)
end

function Economy.moneyMultiplier(profile: PlayerData.Profile): number
	local event = Events.current()
	local mult = if event then event.money else 1
	return mult * (if Economy.boostActive(profile, "money") then Economy.BOOSTS.money.moneyMultiplier else 1)
end

function Economy.luck(profile: PlayerData.Profile): number
	local luck = Upgrades.byId.luck.value(profile.upgrades.luck or 1)
	if Economy.boostActive(profile, "lucky") then
		luck *= Economy.BOOSTS.lucky.luckMultiplier
	end
	local event = Events.current()
	if event then
		luck *= event.luck
	end
	return luck
end

function Economy.stat(profile: PlayerData.Profile, id: string): number
	local u = Upgrades.byId[id]
	return u.value(profile.upgrades[id] or 1)
end

-- Ajoute de l'argent (multiplié par Double Money si useBoost). Retourne le montant réel.
function Economy.addMoney(player: Player, amount: number, useBoost: boolean?): number
	local profile = PlayerData.get(player)
	if not profile or amount <= 0 then
		return 0
	end
	local real = math.floor(amount * (if useBoost then Economy.moneyMultiplier(profile) else 1))
	profile.money += real
	profile.stats.earned += real
	PlayerData.changed(player)
	return real
end

function Economy.buyUpgrade(player: Player, id: unknown): (boolean, string)
	if type(id) ~= "string" then
		return false, "Requête invalide"
	end
	local u = Upgrades.byId[id]
	local profile = PlayerData.get(player)
	if not u or not profile then
		return false, "Amélioration inconnue"
	end
	local level = profile.upgrades[id] or 1
	if level >= u.maxLevel then
		return false, "Niveau maximum atteint"
	end
	local price = Upgrades.cost(u, level)
	if profile.money < price then
		return false, "Pas assez d'argent"
	end
	profile.money -= price
	profile.upgrades[id] = level + 1
	PlayerData.changed(player)
	return true, string.format("%s niveau %d !", u.name, level + 1)
end

return Economy
