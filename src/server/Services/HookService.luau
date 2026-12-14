--!strict
-- Crochet et treuil, contrôlés par le serveur.
--   1. Le joueur, dans la zone de lancer, appuie (Launch "start") : la jauge démarre.
--   2. Il relâche (Launch "release") : le serveur recalcule la jauge avec SA propre horloge,
--      en déduit la distance (limitée par la portée du joueur), donc la zone.
--   3. Le crochet vole vers la voiture de cette zone la plus proche du point visé.
--   4. La voiture est accrochée, le treuil la ramène devant le joueur, puis GARDER ou VENDRE.
-- Les clients ne font qu'afficher (HookFx) : crochet, câble et voiture tractée.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local GameConfig = require(Shared.Config.GameConfig)
local WorldLayout = require(Shared.WorldLayout)
local CarFactory = require(Shared.CarFactory)
local Remotes = require(Shared.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local ZoneService = require(script.Parent.ZoneService)
local BaseService = require(script.Parent.BaseService)

local HookService = {}

export type Result = {
	uid: number,
	carId: string,
	name: string,
	rarity: string,
	value: number,
	income: number,
	zone: number,
}

type State = {
	phase: string, -- idle | charging | busy | pending
	chargeStart: number,
	lastLaunch: number,
	pending: Result?,
	revealModel: Model?,
	autoKeep: thread?,
	token: number,
}

local states: { [Player]: State } = {}

local function getState(player: Player): State
	local s = states[player]
	if not s then
		s = { phase = "idle", chargeStart = 0, lastLaunch = 0, pending = nil, revealModel = nil, autoKeep = nil, token = 0 }
		states[player] = s
	end
	return s
end

local function notify(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Point d'arrivée de la voiture ramenée : devant le joueur, juste derrière la vitre.
local function revealCFrame(root: BasePart): CFrame
	local x = math.clamp(root.Position.X, -16, 16)
	local pos = Vector3.new(x, 0.1, WorldLayout.LAUNCH_Z - 16)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)) * CFrame.Angles(0, math.rad(35), 0)
end

local function finish(player: Player, state: State, choice: string)
	local result = state.pending
	if not result then
		return
	end
	state.pending = nil
	if state.autoKeep then
		pcall(task.cancel, state.autoKeep)
		state.autoKeep = nil
	end
	local profile = PlayerDataService.get(player)
	local rarity = RarityConfig.byId[result.rarity]
	if profile then
		if choice == "keep" and #profile.cars < GameConfig.CAR_LIMIT then
			table.insert(profile.cars, { uid = result.uid, carId = result.carId, t = os.time() })
			PlayerDataService.changed(player)
			BaseService.playArrival(player, result.carId)
			notify(player, string.format("%s envoyée sur ta base !", result.name), rarity.color)
		else
			profile.money += result.value
			profile.stats.earned += result.value
			profile.stats.sold += 1
			PlayerDataService.changed(player)
			notify(player, string.format("%s vendue %d $", result.name, result.value), rarity.color)
		end
	end
	Remotes.Hook:FireClient(player, { phase = "closed" })
	local model = state.revealModel
	state.revealModel = nil
	if model then
		model:Destroy()
	end
	state.phase = "idle"
end

local function cancel(player: Player, state: State)
	state.token += 1
	state.phase = "idle"
	Remotes.HookFx:FireAllClients({ phase = "cancel", owner = player.UserId })
	Remotes.Hook:FireClient(player, { phase = "cancel" })
end

local function launch(player: Player, state: State)
	local profile = PlayerDataService.get(player)
	local root = rootOf(player)
	if not profile or not root then
		state.phase = "idle"
		return
	end
	local elapsed = os.clock() - state.chargeStart
	local gauge = WorldLayout.gauge(elapsed)
	local range = GameConfig.rangeFor(profile)
	local distance = GameConfig.MIN_RANGE + gauge * (range - GameConfig.MIN_RANGE)
	local zone = ZoneConfig.atDistance(distance) or ZoneConfig.list[1]
	state.phase = "busy"
	state.lastLaunch = os.clock()
	state.token += 1
	local token = state.token

	local aim = Vector3.new(root.Position.X, 0, WorldLayout.zOfDistance(distance))
	local start = root.Position + Vector3.new(0, 1.5, 0)
	local flight = math.max(distance / GameConfig.HOOK_SPEED, 0.6)
	local now = workspace:GetServerTimeNow()
	local target, targetCf = ZoneService.nearest(zone.index, aim, now + flight)
	Remotes.Hook:FireClient(player, { phase = "flying", zone = zone.index, distance = math.floor(distance) })

	if not target or not targetCf then
		Remotes.HookFx:FireAllClients({ phase = "throw", owner = player.UserId, from = start, to = aim, duration = flight, startedAt = now })
		task.wait(flight)
		Remotes.HookFx:FireAllClients({ phase = "cancel", owner = player.UserId })
		Remotes.Hook:FireClient(player, { phase = "missed" })
		notify(player, "Raté : pas de voiture à cet endroit", Color3.fromRGB(220, 220, 220))
		state.phase = "idle"
		return
	end
	target:SetAttribute("Reserved", true)
	local carId = target:GetAttribute("CarId") :: string
	local hookPoint = targetCf * CFrame.new(0, 2.5, 0)
	Remotes.HookFx:FireAllClients({ phase = "throw", owner = player.UserId, from = start, to = hookPoint.Position, duration = flight, startedAt = now })
	task.wait(flight)
	if token ~= state.token or not player.Parent then
		if target.Parent then
			target:SetAttribute("Reserved", nil)
		end
		return
	end

	-- Accroché : la voiture quitte la circulation, le treuil la ramène
	ZoneService.take(target)
	local car = CarConfig.byId[carId]
	profile.serial += 1
	local result: Result = {
		uid = profile.serial,
		carId = car.id,
		name = car.name,
		rarity = car.rarity,
		value = car.value,
		income = car.income,
		zone = zone.index,
	}
	local currentRoot = rootOf(player) or root
	local toCf = revealCFrame(currentRoot)
	local fromCf = CFrame.lookAt(targetCf.Position, Vector3.new(toCf.X, targetCf.Y, toCf.Z))
	local pullDistance = (toCf.Position - fromCf.Position).Magnitude
	local pull = math.clamp(pullDistance / GameConfig.WINCH_SPEED, GameConfig.MIN_PULL_TIME, GameConfig.MAX_PULL_TIME)
	local pullStart = workspace:GetServerTimeNow()
	Remotes.HookFx:FireAllClients({ phase = "pull", owner = player.UserId, carId = car.id, from = fromCf, to = toCf, duration = pull, startedAt = pullStart })
	Remotes.Hook:FireClient(player, { phase = "pulling", duration = pull, startedAt = pullStart, rarity = car.rarity })
	task.wait(pull)
	if token ~= state.token or not player.Parent then
		return
	end

	-- Arrivée : la voiture est posée devant le joueur, il choisit
	Remotes.HookFx:FireAllClients({ phase = "done", owner = player.UserId })
	local model = CarFactory.build(car.id, false, true)
	model.Name = "Recovered_" .. player.Name
	model:PivotTo(toCf)
	model.Parent = workspace:FindFirstChild("HookEffects") or workspace
	state.revealModel = model
	state.pending = result
	state.phase = "pending"
	profile.index[car.id] = (profile.index[car.id] or 0) + 1
	profile.stats.captures += 1
	local rarity = RarityConfig.byId[car.rarity]
	if rarity.index > profile.stats.best then
		profile.stats.best = rarity.index
	end
	PlayerDataService.changed(player)
	Remotes.Hook:FireClient(player, { phase = "reveal", result = result })
	if rarity.index >= 5 then
		Remotes.Notify:FireAllClients(string.format("%s a récupéré %s (%s) !", player.DisplayName, car.name, rarity.name), rarity.color)
	end
	state.autoKeep = task.delay(GameConfig.AUTO_KEEP_AFTER + rarity.revealTime, function()
		state.autoKeep = nil
		if state.pending == result then
			finish(player, state, "keep")
		end
	end)
end

function HookService.init()
	local effects = Instance.new("Folder")
	effects.Name = "HookEffects"
	effects.Parent = workspace

	Remotes.Launch.OnServerEvent:Connect(function(player, action)
		local state = getState(player)
		if action == "start" then
			if state.phase ~= "idle" or os.clock() - state.lastLaunch < GameConfig.COOLDOWN then
				return
			end
			local root = rootOf(player)
			if not root or not PlayerDataService.get(player) then
				return
			end
			if not WorldLayout.inLaunchZone(root.Position) then
				notify(player, "Va dans la zone de lancer (au bout de l'île d'accueil)", Color3.fromRGB(255, 200, 80))
				return
			end
			state.phase = "charging"
			state.chargeStart = os.clock()
		elseif action == "release" then
			if state.phase ~= "charging" then
				return
			end
			if os.clock() - state.chargeStart > 20 then
				cancel(player, state)
				return
			end
			task.spawn(launch, player, state)
		end
	end)

	Remotes.Decide.OnServerEvent:Connect(function(player, choice)
		if choice ~= "keep" and choice ~= "sell" then
			return
		end
		local state = getState(player)
		if state.phase == "pending" then
			finish(player, state, choice :: string)
		end
	end)
end

-- Mort ou départ : une voiture en attente de choix est gardée automatiquement.
function HookService.onLeave(player: Player)
	local state = states[player]
	if not state then
		return
	end
	if state.pending then
		finish(player, state, "keep")
	end
	state.token += 1
	Remotes.HookFx:FireAllClients({ phase = "cancel", owner = player.UserId })
	if state.revealModel then
		state.revealModel:Destroy()
	end
	states[player] = nil
end

function HookService.onDied(player: Player)
	local state = states[player]
	if state and state.phase == "charging" then
		cancel(player, state)
	end
end

return HookService
