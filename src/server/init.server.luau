--!strict
-- Point d'entrée serveur : construit la carte, démarre les services, gère l'arrivée et le départ des joueurs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Services = script:WaitForChild("Services")
local PlayerData = require(Services.PlayerData)
local MapBuilder = require(Services.MapBuilder)
local HookService = require(Services.HookService)
local PlotService = require(Services.PlotService)
local TrainingService = require(Services.TrainingService)

local map = MapBuilder.build()
PlotService.build(map)
HookService.init()
TrainingService.init()

-- Envoi du profil au client, regroupé : au plus un envoi par joueur et par frame.
local dirty: { [Player]: boolean } = {}

local function sendState(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	Remotes.State:FireClient(player, {
		profile = profile,
		now = os.time(),
		saving = PlayerData.isSaving(player),
	})
end

local function updateLeaderstats(player: Player, profile: PlayerData.Profile)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local money = stats:FindFirstChild("Argent") :: IntValue?
	local force = stats:FindFirstChild("Force") :: IntValue?
	if money then
		money.Value = profile.money
	end
	if force then
		force.Value = profile.force
	end
end

PlayerData.Changed:Connect(function(player: Player, profile: PlayerData.Profile)
	updateLeaderstats(player, profile)
	if not dirty[player] then
		dirty[player] = true
		task.defer(function()
			dirty[player] = nil
			if player.Parent then
				sendState(player)
			end
		end)
	end
end)

local function onPlayerAdded(player: Player)
	PlotService.assign(player)
	local profile = PlayerData.load(player)
	if not player.Parent then
		PlayerData.release(player)
		return
	end

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local money = Instance.new("IntValue")
	money.Name = "Argent"
	money.Parent = stats
	local force = Instance.new("IntValue")
	force.Name = "Force"
	force.Parent = stats
	stats.Parent = player
	updateLeaderstats(player, profile)

	player:SetAttribute("Loaded", true)
	sendState(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	HookService.onLeave(player)
	TrainingService.onLeave(player)
	PlotService.release(player)
	PlayerData.release(player)
	dirty[player] = nil
end)

-- Le client demande son état au démarrage (au cas où l'envoi initial arrive avant qu'il écoute).
local lastRequest: { [Player]: number } = {}
Remotes.State.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastRequest[player] or 0) < 1 then
		return
	end
	lastRequest[player] = now
	sendState(player)
end)
Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
end)
