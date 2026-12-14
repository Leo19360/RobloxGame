--!strict
-- Boutique des crochets côté serveur (étape 2.11). Le client demande, le serveur décide :
--   Remotes.Hooks:FireServer("buy", hookId)    achète puis équipe le crochet
--   Remotes.Hooks:FireServer("equip", hookId)  équipe un crochet déjà possédé
-- Vérifications : action et id valides, crochet existant, pas déjà possédé (achat), possédé
-- (équipement), argent suffisant, pas pendant un lancer, 4 demandes par seconde au plus.
-- Le crochet équipé (profile.hook) donne sa chance au tirage (HookService.luckFor).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local HookConfig = require(Shared.Config.HookConfig)

local PlayerDataService = require(script.Parent.PlayerDataService)

local HookShopService = {}

local MIN_INTERVAL = 0.25
local lastRequest: { [Player]: number } = {}
local isBusy: (Player) -> boolean = function()
	return false
end
local stopAuto: (Player) -> boolean = function()
	return false
end

local function notify(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

-- Renvoie (ok, raison) ; ne touche au profil que si tout est valide.
function HookShopService.buy(player: Player, hookId: string): (boolean, string)
	local profile = PlayerDataService.get(player)
	local hook = HookConfig.byId[hookId]
	if not profile or not hook then
		return false, "invalid"
	end
	if profile.hooks[hookId] then
		return false, "owned"
	end
	if profile.money < hook.price then
		return false, "money"
	end
	profile.money -= hook.price
	profile.hooks[hookId] = true
	profile.hook = hookId
	PlayerDataService.changed(player)
	return true, "ok"
end

function HookShopService.equip(player: Player, hookId: string): (boolean, string)
	local profile = PlayerDataService.get(player)
	if not profile or not HookConfig.byId[hookId] then
		return false, "invalid"
	end
	if not profile.hooks[hookId] then
		return false, "notOwned"
	end
	if profile.hook == hookId then
		return false, "equipped"
	end
	profile.hook = hookId
	PlayerDataService.changed(player)
	return true, "ok"
end

local MESSAGES = {
	owned = "Tu as déjà ce crochet.",
	money = "Pas assez d'argent pour ce crochet.",
	notOwned = "Achète ce crochet avant de l'équiper.",
	busy = "Attends la fin du lancer pour changer de crochet.",
}

-- busy : HookService.isBusy (en plein lancer) ; stop : HookService.stopAuto (arrête le lancer auto)
function HookShopService.init(busy: (Player) -> boolean, stop: (Player) -> boolean)
	isBusy = busy
	stopAuto = stop
	Remotes.Hooks.OnServerEvent:Connect(function(player: Player, action: any, hookId: any)
		if type(action) ~= "string" or type(hookId) ~= "string" or #hookId > 32 then
			return
		end
		local now = os.clock()
		if now - (lastRequest[player] or 0) < MIN_INTERVAL then
			return
		end
		lastRequest[player] = now
		local hook = HookConfig.byId[hookId]
		if not hook or (action ~= "buy" and action ~= "equip") then
			return
		end
		-- Demandes sans effet : on répond sans toucher au lancer auto
		local profile = PlayerDataService.get(player)
		if not profile or (action == "equip" and profile.hook == hookId) then
			return
		end
		if action == "buy" and profile.hooks[hookId] then
			notify(player, MESSAGES.owned, Color3.fromRGB(255, 120, 100))
			return
		end
		if isBusy(player) then
			if stopAuto(player) then
				notify(player, "Lancer auto arrêté : change de crochet dès que le crochet sera revenu.", Color3.fromRGB(255, 200, 80))
				return
			end
			notify(player, MESSAGES.busy, Color3.fromRGB(255, 170, 80))
			return
		end
		local ok, reason
		if action == "buy" then
			ok, reason = HookShopService.buy(player, hookId)
		else
			ok, reason = HookShopService.equip(player, hookId)
		end
		if ok then
			notify(player, string.format("%s équipé : chance x%s", hook.name, (tostring(hook.luck):gsub("%.", ","))), hook.color:Lerp(Color3.new(1, 1, 1), 0.3))
		elseif MESSAGES[reason] then
			notify(player, MESSAGES[reason], Color3.fromRGB(255, 120, 100))
		end
	end)
end

function HookShopService.onLeave(player: Player)
	lastRequest[player] = nil
end

return HookShopService
