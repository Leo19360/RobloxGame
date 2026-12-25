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
local GameConfig = require(Shared.Config.GameConfig)

local Services = script:WaitForChild("Services")
local PlayerDataService = require(Services.PlayerDataService)
local PerksService = require(Services.PerksService)
local WorldBuilder = require(Services.WorldBuilder)
local CarService = require(Services.CarService)
local ZoneService = require(Services.ZoneService)
local BaseService = require(Services.BaseService)
local GarageService = require(Services.GarageService)
local HookService = require(Services.HookService)
local SecretService = require(Services.SecretService)
local TrainingService = require(Services.TrainingService)
local HookShopService = require(Services.HookShopService)
local RebirthService = require(Services.RebirthService)
local RaceService = require(Services.RaceService)
local DailyService = require(Services.DailyService)
local LeaderboardService = require(Services.LeaderboardService)
local AdminService = require(Services.AdminService)
local GachaService = require(Services.GachaService)
local BaseUpgradeService = require(Services.BaseUpgradeService)
local TuningService = require(Services.TuningService)
local RobuxService = require(Services.RobuxService)
local BattlePassService = require(Services.BattlePassService)

CarService.loadKit()
CarService.loadMeshKit()
CarService.loadShowKit()
CarService.loadSceneKit()
CarService.loadPilotKit() -- avant la map : les podiums posent leurs œufs
CarService.loadTuneKit()
CarService.loadHookKit()
WorldBuilder.build()
WorldBuilder.keepSmooth(workspace)
if GameConfig.ZONE_TRAFFIC then
	ZoneService.init(WorldBuilder.alley) -- voitures qui tournent dans les zones (coupé : ça spoile les tirages)
end
BaseService.init(WorldBuilder.bases)
HookService.init()
SecretService.init(WorldBuilder.map)
TrainingService.init(WorldBuilder.alley)
HookShopService.init(HookService.isBusy, HookService.stopAuto)
RebirthService.init(HookService.isIdle, HookService.stopAuto)
RaceService.init(BaseService.incomeOf)
DailyService.init(BaseService.incomeOf)
LeaderboardService.init()
AdminService.init()
GarageService.init()
GachaService.init(WorldBuilder.bases)
BaseUpgradeService.init()
TuningService.init()
BattlePassService.init()
RobuxService.init()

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
		moneyMult = PerksService.moneyMult(profile), -- revenu d'une voiture × ce nombre
		saleMult = PerksService.saleMult(profile), -- prix de vente d'une voiture × ce nombre
		passes = PerksService.owned(profile),
		base = player:GetAttribute("BaseIndex"),
		saving = PlayerDataService.isSaving(player),
		tokens = profile.tokens,
		force = profile.force,
		trainLevel = profile.trainLevel,
		hook = profile.hook,
		hooks = profile.hooks,
		rebirths = profile.rebirths,
		daily = DailyService.snapshot(player, profile),
		gp = profile.gp,
		autoPlace = profile.autoPlace,
		baseSlots = GarageService.slots(profile),
		baseLevel = profile.baseLevel,
		pilots = profile.pilots,
		pilotLocks = profile.pilotLocks,
		crew = profile.crew,
		looks = profile.looks,
		superLuck = profile.superLuck,
		pass = BattlePassService.snapshot(profile),
		luck = HookService.luckFor(player), -- chance du joueur, jauge de lancer au plus bas
	})
end

PlayerDataService.Changed:Connect(function(player: Player)
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	player:SetAttribute("Money", profile.money)
	player:SetAttribute("CarCount", #profile.cars)
	PerksService.refresh(player, profile)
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

-- le boost de chance du serveur change les probabilités affichées à tout le monde
workspace:GetAttributeChangedSignal("ServerLuck"):Connect(function()
	for _, player in game:GetService("Players"):GetPlayers() do
		if PlayerDataService.get(player) then
			PlayerDataService.changed(player)
		end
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

-- Point d'arrivée devant la base du joueur (même endroit que le bouton « Ma base »)
local function baseSpawn(player: Player): CFrame?
	local base = BaseService.baseOf(player)
	if not base then
		return nil
	end
	return (base:GetAttribute("Pivot") :: CFrame) * CFrame.new(0, 4, -84) * CFrame.Angles(0, math.pi, 0) -- face au portail
end

-- À chaque apparition (arrivée dans le jeu, mort, renaissance), le joueur apparaît devant sa base.
-- La base peut être attribuée juste après la 1re apparition : on l'attend quelques secondes.
local function spawnAtBase(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	local target = baseSpawn(player)
	local t0 = os.clock()
	while not target and os.clock() - t0 < 10 and character.Parent do
		task.wait(0.2)
		target = baseSpawn(player)
	end
	if target and character.Parent and player.Character == character then
		task.wait() -- laisse le moteur poser le personnage sur le point d'apparition, puis on le déplace
		character:PivotTo(target)
	end
end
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
		target = baseSpawn(player)
	end
	if target then
		lastTravel[player] = now
		character:PivotTo(target)
	end
end)

------------------------------------------------------------------ joueurs
local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		task.spawn(spawnAtBase, player, character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Connect(function()
			HookService.onDied(player)
		end)
	end)
	if player.Character then -- personnage déjà là (joueur arrivé avant le script)
		task.spawn(spawnAtBase, player, player.Character)
	end
	BaseService.assign(player)
	local profile = PlayerDataService.load(player)
	if not player.Parent then
		PlayerDataService.release(player)
		return
	end
	player:SetAttribute("Money", profile.money)
	player:SetAttribute("CarCount", #profile.cars)
	PerksService.refresh(player, profile)
	TrainingService.onLoaded(player, profile)
	RebirthService.onLoaded(player, profile)
	LeaderboardService.onLoaded(player, profile)
	player:SetAttribute("Loaded", true)
	BaseUpgradeService.apply(player) -- circuit du bon niveau, puis les voitures
	GachaService.showCrew(player)
	BattlePassService.onLoaded(player)
	sendState(player)
	RobuxService.onLoaded(player)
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
	GachaService.onLeave(player)
	BaseUpgradeService.onLeave(player)
	RobuxService.onLeave(player)
	BaseService.release(player)
	task.spawn(LeaderboardService.onLeave, player) -- ses écritures ne retardent pas la sauvegarde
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
		if grant.baseLevel then
			BaseUpgradeService.setLevel(player, grant.baseLevel)
		end
		if grant.force then
			profile.force += grant.force
			player:SetAttribute("Force", profile.force)
		end
		for _, carId in grant.cars or {} do
			if CarConfig.byId[carId] then
				profile.serial += 1
				GarageService.add(profile, profile.serial, carId)
				profile.index[carId] = (profile.index[carId] or 0) + 1
			end
		end
		if grant.hook then
			profile.hooks[grant.hook] = true
			profile.hook = grant.hook
		end
		for id, n in grant.pilots or {} do
			profile.pilots[id] = n
		end
		if grant.crew then
			profile.crew = grant.crew
		end
		profile.superLuck += grant.superLuck or 0
		profile.season.xp += grant.passXp or 0
		for pass, on in grant.passes or {} do
			PerksService.set(player, pass, on)
		end
		PlayerDataService.changed(player)
		BaseService.refresh(player)
		return { luck = HookService.luckFor(player), money = profile.money }
	end
	debugGrant.Parent = script

	-- Grand Prix : lancer une course tout de suite (les feux s'allument maintenant)
	local debugRace = Instance.new("BindableFunction")
	debugRace.Name = "DebugRace"
	debugRace.OnInvoke = function()
		local ok = RaceService.start(workspace:GetServerTimeNow())
		local last = RaceService.last
		return ok, last and last.race.duration, last and #last.race.entries
	end
	debugRace.Parent = script

	-- Rétention : avancer l'horloge des récompenses du jour (secondes)
	local debugDay = Instance.new("BindableFunction")
	debugDay.Name = "DebugDay"
	debugDay.OnInvoke = function(seconds: number)
		DailyService._shift(seconds)
		for _, p in Players:GetPlayers() do
			PlayerDataService.changed(p)
		end
		return DailyService.today()
	end
	debugDay.Parent = script

	-- Tests MCP de l'étape 6 : les commandes Studio ont leur propre copie des modules, on passe par ici
	local HttpService = game:GetService("HttpService")
	local fakeStore: any = nil
	local debugRetention = Instance.new("BindableFunction")
	debugRetention.Name = "DebugRetention"
	debugRetention.OnInvoke = function(action: string, player: Player, a: any, b: any)
		if action == "login" then
			return DailyService.claimLogin(player)
		elseif action == "quest" then
			return DailyService.claimQuest(player, a)
		elseif action == "bonus" then
			return DailyService.claimBonus(player)
		elseif action == "track" then
			PlayerDataService.track(player, a, b)
			return true
		elseif action == "snapshot" then
			local profile = PlayerDataService.get(player)
			return profile and DailyService.snapshot(player, profile)
		elseif action == "profile" then
			return PlayerDataService.get(player)
		elseif action == "board" then
			return LeaderboardService.payload(player)
		elseif action == "fakeStore" then
			-- faux DataStore en mémoire (même contrat que UpdateAsync : nil = ne rien écrire)
			local mem: { [string]: any } = {}
			local fake = {
				mem = mem,
				UpdateAsync = function(_, key: string, fn: (any) -> any)
					local old = mem[key]
					local copy = if type(old) == "table" then HttpService:JSONDecode(HttpService:JSONEncode(old)) else old
					local new = fn(copy)
					if new ~= nil then
						mem[key] = HttpService:JSONDecode(HttpService:JSONEncode(new))
					end
					return new
				end,
			}
			PlayerDataService._setStore(fake)
			fakeStore = fake
			return true
		elseif action == "fakeSet" then
			fakeStore.mem["User_" .. player.UserId] = a
			return true
		elseif action == "fakeGet" then
			return fakeStore.mem["User_" .. player.UserId]
		elseif action == "load" then
			local t0 = os.clock()
			local profile = PlayerDataService.load(player)
			return { profile = profile, canSave = PlayerDataService.isSaving(player), seconds = os.clock() - t0 }
		elseif action == "save" then
			return PlayerDataService.save(player, a)
		elseif action == "receipt" then
			-- un reçu comme Roblox les présente : a = clé de RobuxConfig, b = numéro d'achat
			return tostring(RobuxService._onReceipt({ PlayerId = player.UserId, ProductId = 0, TestKey = a, PurchaseId = b }))
		elseif action == "policy" then
			RobuxService._checkPolicy(player)
			return player:GetAttribute("PaidRandom")
		elseif action == "vip" then
			RobuxService._vipDaily(player)
			return true
		elseif action == "realStore" then
			PlayerDataService._setStore(nil)
			return true
		end
		return nil
	end
	debugRetention.Parent = script
end
