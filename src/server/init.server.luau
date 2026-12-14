--!strict
-- Point d'entrée serveur (phase 1) : génère la map, démarre les services, gère les joueurs.
-- Les systèmes de la version précédente (boutique, récompense quotidienne, événements, classements,
-- entraînement de Force) sont débranchés : leurs fichiers restent dans server/Legacy.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local WorldLayout = require(Shared.WorldLayout)
local CarConfig = require(Shared.Config.CarConfig)

local Services = script:WaitForChild("Services")
local PlayerDataService = require(Services.PlayerDataService)
local WorldBuilder = require(Services.WorldBuilder)
local CarService = require(Services.CarService)
local ZoneService = require(Services.ZoneService)
local BaseService = require(Services.BaseService)
local HookService = require(Services.HookService)

CarService.loadKit()
WorldBuilder.build()
ZoneService.init(WorldBuilder.alley)
BaseService.init(WorldBuilder.bases)
HookService.init()

------------------------------------------------------------------ état envoyé au client
local dirty: { [Player]: boolean } = {}

local function sendState(player: Player)
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	Remotes.State:FireClient(player, {
		money = profile.money,
		cars = profile.cars,
		index = profile.index,
		stats = profile.stats,
		income = BaseService.incomeOf(profile),
		base = player:GetAttribute("BaseIndex"),
		saving = PlayerDataService.isSaving(player),
	})
end

PlayerDataService.Changed:Connect(function(player: Player, profile: PlayerDataService.Profile)
	player:SetAttribute("Money", profile.money)
	player:SetAttribute("CarCount", #profile.cars)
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

local lastRequest: { [Player]: number } = {}
Remotes.State.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastRequest[player] or 0) < 1 then
		return
	end
	lastRequest[player] = now
	sendState(player)
end)

------------------------------------------------------------------ déplacements rapides
local lastTravel: { [Player]: number } = {}
Remotes.Travel.OnServerEvent:Connect(function(player, where)
	local now = os.clock()
	if now - (lastTravel[player] or 0) < 2 then
		return
	end
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return
	end
	local target: CFrame? = nil
	if where == "alley" then
		target = CFrame.lookAt(Vector3.new(0, 4, -108), Vector3.new(0, 4, -200))
	elseif where == "spawn" then
		target = CFrame.new(0, 4, 40)
	elseif where == "training" then
		target = CFrame.new(WorldLayout.TRAINING_CENTER + Vector3.new(0, 4, 0))
	elseif where == "base" then
		local base = BaseService.baseOf(player)
		if base then
			target = (base:GetAttribute("Pivot") :: CFrame) * CFrame.new(0, 4, -70)
		end
	end
	if target then
		lastTravel[player] = now
		character:PivotTo(target)
	end
end)

------------------------------------------------------------------ joueurs
local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Connect(function()
			HookService.onDied(player)
		end)
	end)
	BaseService.assign(player)
	local profile = PlayerDataService.load(player)
	if not player.Parent then
		PlayerDataService.release(player)
		return
	end
	player:SetAttribute("Money", profile.money)
	player:SetAttribute("CarCount", #profile.cars)
	player:SetAttribute("Loaded", true)
	BaseService.refresh(player)
	sendState(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	HookService.onLeave(player)
	BaseService.release(player)
	PlayerDataService.release(player)
	dirty[player] = nil
	lastRequest[player] = nil
	lastTravel[player] = nil
end)

------------------------------------------------------------------ outil de test (Studio uniquement)
if RunService:IsStudio() then
	local debugGrant = Instance.new("BindableFunction")
	debugGrant.Name = "DebugGrant"
	debugGrant.OnInvoke = function(player: Player, grant: any)
		local profile = PlayerDataService.get(player)
		if not profile then
			return false
		end
		profile.money += grant.money or 0
		for _, carId in grant.cars or {} do
			if CarConfig.byId[carId] then
				profile.serial += 1
				table.insert(profile.cars, { uid = profile.serial, carId = carId, t = os.time() })
				profile.index[carId] = (profile.index[carId] or 0) + 1
			end
		end
		PlayerDataService.changed(player)
		BaseService.refresh(player)
		return true
	end
	debugGrant.Parent = script
end
