--!strict
-- Secrets de la map. Pour l'instant un seul : le coffre de l'îlot oublié (Map.SecretIslet), qu'on
-- atteint par des pierres flottantes depuis la colline d'entraînement. Le serveur vérifie la
-- distance du joueur, et la récompense n'est donnée qu'une fois par compte (profile.secrets).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Ambience = require(Shared.Config.Ambience)
local EconomyConfig = require(Shared.Config.EconomyConfig)

local PlayerDataService = require(script.Parent.PlayerDataService)

local SecretService = {}

type Secret = { reward: number, text: string, color: Color3 }

local SECRETS: { [string]: Secret } = {
	islet = { reward = EconomyConfig.SECRET_ISLET, text = "Secret trouvé : l'îlot oublié ! +" .. string.reverse((string.gsub(string.reverse(tostring(EconomyConfig.SECRET_ISLET)), "(%d%d%d)(%d)", "%1 %2"))) .. " $", color = Color3.fromRGB(255, 220, 120) },
}

local MAX_DISTANCE = 14
local busy: { [Player]: boolean } = {}

local function claim(player: Player, id: string, at: Vector3)
	local secret = SECRETS[id]
	if not secret or busy[player] then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - at).Magnitude > MAX_DISTANCE then
		return
	end
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	busy[player] = true
	if profile.secrets[id] then
		Remotes.Notify:FireClient(player, "Tu as déjà ouvert ce coffre.", Color3.fromRGB(200, 200, 210))
	else
		profile.secrets[id] = true
		profile.money += secret.reward
		profile.stats.earned += secret.reward
		PlayerDataService.changed(player)
		Remotes.Notify:FireClient(player, secret.text, secret.color)
	end
	task.delay(1, function()
		busy[player] = nil
	end)
end

function SecretService.init(map: Instance)
	local islet = map:FindFirstChild("SecretIslet")
	local chest = islet and islet:FindFirstChild("SecretChest")
	local lock = chest and chest:FindFirstChild("Lock")
	if not lock or not lock:IsA("BasePart") then
		warn("[Secret] coffre de l'îlot introuvable")
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Ouvrir"
	prompt.ObjectText = "Coffre oublié"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = lock
	prompt.Triggered:Connect(function(player)
		claim(player, "islet", lock.Position)
	end)
	-- Rappel : l'îlot est aussi repéré par Ambience (bannière « ÎLOT OUBLIÉ »)
	local _ = Ambience.SECRET_ISLET
end

function SecretService.onLeave(player: Player)
	busy[player] = nil
end

return SecretService
