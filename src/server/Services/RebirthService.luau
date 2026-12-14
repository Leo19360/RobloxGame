--!strict
-- Renaissance côté serveur (étape 2.13). Le client demande Remotes.Rebirth:FireServer("rebirth")
-- après la confirmation ; le serveur vérifie tout et applique :
--   argent 0, Force 0, palier du tir à la corde 1, renaissances + 1.
-- Refusé si : le maximum est atteint, il manque de l'argent ou de la Force, le crochet n'est pas au
-- repos (vol ou carte de voiture ouverte), ou une demande a déjà été faite il y a moins de 2 s.
-- Réponse à tous : Remotes.Rebirth:FireAllClients({ owner, rebirths, multiplier }) pour l'animation
-- (grand écran pour le joueur, colonne de lumière visible par tous).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local RebirthConfig = require(Shared.Config.RebirthConfig)

local PlayerDataService = require(script.Parent.PlayerDataService)

local RebirthService = {}

local MIN_INTERVAL = 2
local lastRequest: { [Player]: number } = {}
local isIdle: (Player) -> boolean = function()
	return true
end
local stopAuto: (Player) -> boolean = function()
	return false
end

local function fmt(n: number): string
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (s:gsub("^ ", ""))
end

-- Renvoie (ok, raison)
function RebirthService.rebirth(player: Player): (boolean, string)
	local profile = PlayerDataService.get(player)
	if not profile then
		return false, "invalid"
	end
	if profile.rebirths >= RebirthConfig.MAX then
		return false, "max"
	end
	if not isIdle(player) then
		return false, "busy"
	end
	local need = RebirthConfig.requirement(profile.rebirths)
	if profile.money < need.money or profile.force < need.force then
		return false, "requirement"
	end
	profile.money = 0
	profile.force = 0
	profile.trainLevel = 1
	profile.rebirths += 1
	player:SetAttribute("Money", 0)
	player:SetAttribute("Force", 0)
	player:SetAttribute("TrainLevel", 1)
	player:SetAttribute("Rebirths", profile.rebirths)
	PlayerDataService.changed(player)
	return true, "ok"
end

local MESSAGES = {
	max = "Tu as atteint le nombre maximum de renaissances.",
	busy = "Termine ton lancer avant de renaître.",
	requirement = "Il te manque de l'argent ou de la Force pour renaître.",
}

-- idle : HookService.isIdle (crochet au repos) ; stop : HookService.stopAuto (une demande pendant un
-- lancer auto arrête le mode auto pour que le joueur puisse renaître juste après)
function RebirthService.init(idle: (Player) -> boolean, stop: (Player) -> boolean)
	isIdle = idle
	stopAuto = stop
	Remotes.Rebirth.OnServerEvent:Connect(function(player: Player, action: any)
		if action ~= "rebirth" then
			return
		end
		local now = os.clock()
		if now - (lastRequest[player] or 0) < MIN_INTERVAL then
			return
		end
		lastRequest[player] = now
		local ok, reason = RebirthService.rebirth(player)
		if ok then
			local profile = PlayerDataService.get(player)
			local n = profile and profile.rebirths or 0
			local mult = RebirthConfig.multiplier(n)
			Remotes.Rebirth:FireAllClients({ owner = player.UserId, rebirths = n, multiplier = mult })
			Remotes.Notify:FireAllClients(string.format("%s renaît ! Renaissance %s, argent et Force x%s", player.DisplayName, fmt(n), (tostring(mult):gsub("%.", ","))), Color3.fromRGB(255, 120, 230))
		elseif reason == "busy" and stopAuto(player) then
			Remotes.Notify:FireClient(player, "Lancer auto arrêté : tu pourras renaître dès que le crochet sera revenu.", Color3.fromRGB(255, 200, 80))
		elseif MESSAGES[reason] then
			Remotes.Notify:FireClient(player, MESSAGES[reason], Color3.fromRGB(255, 120, 100))
		end
	end)
end

function RebirthService.onLoaded(player: Player, profile: PlayerDataService.Profile)
	player:SetAttribute("Rebirths", profile.rebirths)
end

function RebirthService.onLeave(player: Player)
	lastRequest[player] = nil
end

return RebirthService
