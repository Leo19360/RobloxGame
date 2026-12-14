--!strict
-- Point d'entrée serveur (phase 1) : génère la map, démarre les services, gère les joueurs.
-- Branchés : crochet, zones, bases, voitures, secrets et Force / tir à la corde (TrainingService).
-- Les systèmes de la version précédente (boutique, récompense quotidienne, événements, classements)
-- sont débranchés : leurs fichiers restent dans server/Legacy.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local WorldLayout = require(Shared.WorldLayout)
local CarConfig = require(Shared.Config.CarConfig)
local RaceConfig = require(Shared.Config.RaceConfig)

local Services = script:WaitForChild("Services")
local PlayerDataService = require(Services.PlayerDataService)
local WorldBuilder = require(Services.WorldBuilder)
local CarService = require(Services.CarService)
local ZoneService = require(Services.ZoneService)
local BaseService = require(Services.BaseService)
local HookService = require(Services.HookService)
local SecretService = require(Services.SecretService)
local TrainingService = require(Services.TrainingService)
local HookShopService = require(Services.HookShopService)
local RebirthService = require(Services.RebirthService)
local RaceService = require(Services.RaceService)

CarService.loadKit()
CarService.loadMeshKit()
WorldBuilder.build()
ZoneService.init(WorldBuilder.alley)
BaseService.init(WorldBuilder.bases)
HookService.init()
SecretService.init(WorldBuilder.map)
TrainingService.init(WorldBuilder.bases, WorldBuilder.alley)
HookShopService.init(HookService.isBusy, HookService.stopAuto)
RebirthService.init(HookService.isIdle, HookService.stopAuto)
RaceService.init(BaseService.incomeOf)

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
		tokens = profile.tokens,
		force = profile.force,
		trainLevel = profile.trainLevel,
		hook = profile.hook,
		hooks = profile.hooks,
		rebirths = profile.rebirths,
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
	if where == "alley" or where == "spawn" or where == "training" then
		target = (WorldLayout.TRAVEL :: any)[where]
	elseif where == "base" then
		local base = BaseService.baseOf(player)
		if base then
			target = (base:GetAttribute("Pivot") :: CFrame) * CFrame.new(0, 4, -84)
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
	TrainingService.onLoaded(player, profile)
	RebirthService.onLoaded(player, profile)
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
	SecretService.onLeave(player)
	TrainingService.onLeave(player)
	HookShopService.onLeave(player)
	RebirthService.onLeave(player)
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
		if grant.force then
			profile.force += grant.force
			player:SetAttribute("Force", profile.force)
		end
		for _, carId in grant.cars or {} do
			if CarConfig.byId[carId] then
				profile.serial += 1
				table.insert(profile.cars, { uid = profile.serial, carId = carId, t = os.time() })
				profile.index[carId] = (profile.index[carId] or 0) + 1
			end
		end
		if grant.hook then
			profile.hooks[grant.hook] = true
			profile.hook = grant.hook
		end
		PlayerDataService.changed(player)
		BaseService.refresh(player)
		return { luck = HookService.luckFor(player), money = profile.money }
	end
	debugGrant.Parent = script

	-- Grand Prix : lancer une course tout de suite (feu vert dans RaceConfig.COUNTDOWN secondes)
	local debugRace = Instance.new("BindableFunction")
	debugRace.Name = "DebugRace"
	debugRace.OnInvoke = function()
		local ok = RaceService.start(workspace:GetServerTimeNow() + RaceConfig.COUNTDOWN)
		local last = RaceService.last
		return ok, last and last.race.duration, last and #last.race.entries
	end
	debugRace.Parent = script
end
