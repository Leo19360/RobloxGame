--!strict
-- Lancer du crochet : validation serveur, vol du crochet, capture, tirage RNG, retour masqué,
-- révélation et choix garder / vendre. Le résultat est fixé au moment de la capture,
-- mais il n'est envoyé au client qu'à l'arrivée de la voiture.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared.Config.Rarities)
local Cars = require(Shared.Config.Cars)
local Zones = require(Shared.Config.Zones)
local Events = require(Shared.Config.Events)
local Layout = require(Shared.Config.Layout)
local Rng = require(Shared.Rng)
local CarBuilder = require(Shared.CarBuilder)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local MapBuilder = require(script.Parent.MapBuilder)

local COOLDOWN = 0.8
local HOOK_SPEED = 140 -- studs/s en vol
local MIN_DISTANCE = 12
local CAPTURE_BONUS = 0.1 -- part de la valeur gagnée dès la capture
local AUTO_KEEP_AFTER = 30
local PILE_LUCK_PER_WEIGHT = 0.04

export type Result = {
	uid: number,
	carId: string,
	name: string,
	rarity: string,
	value: number,
	bonus: number,
	zone: number,
	secret: boolean,
}

type State = {
	busy: boolean,
	lastLaunch: number,
	pending: Result?,
	inflight: Result?,
	visuals: { Instance },
	revealModel: Model?,
	autoKeepThread: thread?,
}

local HookService = {}
local states: { [Player]: State } = {}
local random = Random.new()

local effectsFolder = Instance.new("Folder")
effectsFolder.Name = "HookEffects"
effectsFolder.Parent = workspace

local function getState(player: Player): State
	local s = states[player]
	if not s then
		s = { busy = false, lastLaunch = 0, pending = nil, inflight = nil, visuals = {}, revealModel = nil, autoKeepThread = nil }
		states[player] = s
	end
	return s
end

local function notify(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

local function clearVisuals(state: State)
	for _, v in state.visuals do
		v:Destroy()
	end
	table.clear(state.visuals)
end

local function findPile(zoneIndex: number, landing: Vector3): Model?
	local info = MapBuilder.zones[zoneIndex]
	local best, bestDist = nil, math.huge
	for _, pile in info.piles do
		local p = (pile.PrimaryPart :: BasePart).Position
		local d = Vector3.new(p.X - landing.X, 0, p.Z - landing.Z).Magnitude
		local radius = pile:GetAttribute("Radius") :: number
		if d <= radius and d < bestDist then
			best, bestDist = pile, d
		end
	end
	return best
end

local function makeHook(state: State, root: BasePart, from: Vector3): (Part, Beam)
	local hook = Instance.new("Part")
	hook.Name = "Hook"
	hook.Size = Vector3.new(1.4, 1.4, 1.4)
	hook.Shape = Enum.PartType.Ball
	hook.Color = Color3.fromRGB(255, 190, 30)
	hook.Material = Enum.Material.Metal
	hook.Anchored = true
	hook.CanCollide = false
	hook.CanQuery = false
	hook.CanTouch = false
	hook.CFrame = CFrame.new(from)
	hook.Parent = effectsFolder

	local a1 = Instance.new("Attachment")
	a1.Parent = hook
	local a0 = Instance.new("Attachment")
	a0.Name = "WinchAttachment"
	a0.Position = Vector3.new(0.8, 0.3, -0.6)
	a0.Parent = root

	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = 0.25
	beam.Width1 = 0.25
	beam.Color = ColorSequence.new(Color3.fromRGB(40, 40, 45))
	beam.LightInfluence = 1
	beam.FaceCamera = true
	beam.Segments = 12
	beam.Parent = hook

	table.insert(state.visuals, hook)
	table.insert(state.visuals, a0)
	return hook, beam
end

-- Déplace le crochet de a vers b en arc (bloquant, côté serveur).
local function flyHook(hook: Part, a: Vector3, b: Vector3, duration: number, arcHeight: number)
	local t0 = os.clock()
	while hook.Parent do
		local alpha = math.min((os.clock() - t0) / duration, 1)
		local pos = a:Lerp(b, alpha) + Vector3.new(0, math.sin(alpha * math.pi) * arcHeight, 0)
		hook.CFrame = CFrame.new(pos)
		if alpha >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end

local function retract(state: State, hook: Part, root: BasePart?)
	local target = if root and root.Parent then root.Position else hook.Position
	flyHook(hook, hook.Position, target, 0.35, 2)
	clearVisuals(state)
end

local function rollResult(profile: PlayerData.Profile, zoneIndex: number, pileWeight: number): Result
	local luck = Economy.luck(profile) * (1 + PILE_LUCK_PER_WEIGHT * (pileWeight - 1))
	local rarity = Rng.rollRarity(random, zoneIndex, luck)
	local event = Events.current()
	local car = Rng.rollCar(random, rarity, zoneIndex, event and event.id)
	local value = Rng.rollValue(random, car)
	profile.serial += 1
	return {
		uid = profile.serial,
		carId = car.id,
		name = car.name,
		rarity = car.rarity,
		value = value,
		bonus = 0,
		zone = zoneIndex,
		secret = car.secret == true,
	}
end

-- Enregistre la capture (index, stats, bonus). Le choix garder / vendre vient ensuite.
local function registerCapture(player: Player, result: Result)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	profile.index[result.carId] = (profile.index[result.carId] or 0) + 1
	profile.stats.captures += 1
	local r = Rarities.byId[result.rarity]
	if result.value > profile.stats.bestValue then
		profile.stats.bestValue = result.value
	end
	if r.index > profile.stats.bestRarity then
		profile.stats.bestRarity = r.index
	end
	result.bonus = Economy.addMoney(player, result.value * CAPTURE_BONUS, true)
	PlayerData.changed(player)
end

local function addToGarage(player: Player, result: Result): boolean
	local profile = PlayerData.get(player)
	if not profile then
		return false
	end
	if #profile.garage >= PlayerData.GARAGE_LIMIT then
		return false
	end
	table.insert(profile.garage, { uid = result.uid, carId = result.carId, value = result.value, t = os.time() })
	PlayerData.changed(player)
	return true
end

local function sellResult(player: Player, result: Result): number
	local profile = PlayerData.get(player)
	if not profile then
		return 0
	end
	profile.stats.sold += 1
	return Economy.addMoney(player, result.value, true)
end

-- Effets de révélation dans le monde (visibles par tous). Plus la rareté est haute, plus c'est long.
local function playWorldReveal(model: Model, rarity: Rarities.Rarity)
	local root = model.PrimaryPart :: BasePart
	local center = root.Position + Vector3.new(0, 3, 0)

	local anchor = Instance.new("Part")
	anchor.Name = "RevealFx"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(center)
	anchor.Parent = model

	local light = Instance.new("PointLight")
	light.Color = rarity.color
	light.Range = 10 + rarity.index * 4
	light.Brightness = 1 + rarity.index * 0.6
	light.Parent = anchor

	local burst = Instance.new("ParticleEmitter")
	burst.Color = ColorSequence.new(rarity.color)
	burst.LightEmission = 1
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 + rarity.index * 0.15), NumberSequenceKeypoint.new(1, 0) })
	burst.Speed = NumberRange.new(8, 14 + rarity.index * 3)
	burst.Lifetime = NumberRange.new(0.6, 1.2)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Rate = 0
	burst.Parent = anchor
	burst:Emit(15 + rarity.index * 20)

	if rarity.index >= 4 then
		local sparkle = burst:Clone()
		sparkle.Rate = 10 * rarity.index
		sparkle.Speed = NumberRange.new(2, 5)
		sparkle.Parent = anchor
	end

	if rarity.index >= 5 then
		-- Colonne de lumière pour Légendaire et Mythique
		local pillar = Instance.new("Part")
		pillar.Name = "LightPillar"
		pillar.Anchored = true
		pillar.CanCollide = false
		pillar.CanQuery = false
		pillar.Material = Enum.Material.Neon
		pillar.Color = rarity.color
		pillar.Transparency = 0.4
		pillar.Shape = Enum.PartType.Cylinder
		pillar.Size = Vector3.new(80, 6, 6)
		pillar.CFrame = CFrame.new(root.Position + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90))
		pillar.Parent = model
		TweenService:Create(pillar, TweenInfo.new(rarity.revealTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(80, 14, 14) }):Play()
	end

	-- La voiture monte en tournant puis se repose
	local start = model:GetPivot()
	local t0 = os.clock()
	local duration = rarity.revealTime
	while model.Parent do
		local a = math.min((os.clock() - t0) / duration, 1)
		local lift = math.sin(a * math.pi) * (2 + rarity.index)
		local spin = (1 - (1 - a) ^ 3) * math.pi * 2 * (if rarity.index >= 5 then 2 else 1)
		model:PivotTo(start * CFrame.new(0, lift, 0) * CFrame.Angles(0, spin, 0))
		if a >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end

local function finishDecision(player: Player, state: State, choice: string)
	local result = state.pending
	if not result then
		return
	end
	state.pending = nil
	if state.autoKeepThread and coroutine.status(state.autoKeepThread) == "suspended" then
		task.cancel(state.autoKeepThread)
	end
	state.autoKeepThread = nil

	local message
	if choice == "keep" and addToGarage(player, result) then
		message = string.format("%s rangée au garage", result.name)
	else
		local got = sellResult(player, result)
		message = if choice == "keep"
			then string.format("Garage plein : %s vendue %s $", result.name, tostring(got))
			else string.format("%s vendue %s $", result.name, tostring(got))
	end
	notify(player, message, Rarities.byId[result.rarity].color)
	Remotes.Hook:FireClient(player, { phase = "done" })

	local model = state.revealModel
	state.revealModel = nil
	if model then
		task.delay(1, function()
			model:Destroy()
		end)
	end
	state.busy = false
end

local function launch(player: Player, target: unknown)
	if typeof(target) ~= "Vector3" then
		return
	end
	local targetPos = target :: Vector3
	if targetPos.X ~= targetPos.X or targetPos.Magnitude > 1e5 then
		return
	end
	local state = getState(player)
	local now = os.clock()
	if state.busy or state.pending or player:GetAttribute("Training") then
		return
	end
	if now - state.lastLaunch < COOLDOWN then
		return
	end
	local profile = PlayerData.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not profile or not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	local zoneIndex, padPos = Layout.findPad(root.Position, Zones.count)
	if not zoneIndex or not padPos then
		notify(player, "Place-toi sur une zone de lancer", Color3.fromRGB(255, 200, 80))
		return
	end
	local zone = Zones.list[zoneIndex]
	if profile.force < zone.force then
		notify(player, string.format("%s : %d Force requise", zone.name, zone.force), Color3.fromRGB(255, 90, 70))
		return
	end

	state.busy = true
	state.lastLaunch = now

	-- Direction : vers l'avant (le terrain est en -Z), distance limitée par la portée
	local range = math.min(Economy.stat(profile, "power"), Economy.stat(profile, "cable"))
	local landing = Layout.landing(zoneIndex, padPos, targetPos, range, MIN_DISTANCE)
	local distance = (landing - padPos).Magnitude

	local start = root.Position + Vector3.new(0, 1, 0)
	local hook = makeHook(state, root, start)
	Remotes.Hook:FireClient(player, { phase = "flying" })
	local flightTime = math.max(distance / HOOK_SPEED, 0.25)
	flyHook(hook, start, landing, flightTime, 6 + distance * 0.08)

	local pile = findPile(zoneIndex, landing)
	if not pile then
		Remotes.Hook:FireClient(player, { phase = "missed" })
		notify(player, "Raté ! Vise un tas d'épaves", Color3.fromRGB(220, 220, 220))
		retract(state, hook, root)
		state.busy = false
		return
	end
	local weight = pile:GetAttribute("Weight") :: number
	if weight > Economy.stat(profile, "traction") then
		Remotes.Hook:FireClient(player, { phase = "missed" })
		notify(player, string.format("Trop lourd (poids %d) : améliore ta traction", weight), Color3.fromRGB(255, 140, 60))
		retract(state, hook, root)
		state.busy = false
		return
	end

	-- Capture : le résultat est fixé ici, côté serveur.
	local result = rollResult(profile, zoneIndex, weight)
	state.inflight = result
	Remotes.Hook:FireClient(player, { phase = "hooked" })

	local pilePos = (pile.PrimaryPart :: BasePart).Position
	local returnPoint = Vector3.new(padPos.X, 0, MapBuilder.DECK_FRONT_Z - 9)
	local mystery = CarBuilder.build(result.carId, true)
	local facing = CFrame.lookAt(Vector3.new(pilePos.X, 0, pilePos.Z), Vector3.new(returnPoint.X, 0, returnPoint.Z))
	mystery:PivotTo(facing)
	mystery.Parent = effectsFolder
	table.insert(state.visuals, mystery)

	local mark = Instance.new("BillboardGui")
	mark.Size = UDim2.fromOffset(60, 60)
	mark.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
	mark.LightInfluence = 0
	mark.Parent = mystery.PrimaryPart
	local q = Instance.new("TextLabel")
	q.BackgroundTransparency = 1
	q.Size = UDim2.fromScale(1, 1)
	q.Text = "?"
	q.TextScaled = true
	q.Font = Enum.Font.FredokaOne
	q.TextColor3 = Color3.fromRGB(200, 120, 255)
	q.TextStrokeTransparency = 0
	q.Parent = mark

	local length = mystery:GetAttribute("Length") :: number
	local travel = (Vector3.new(returnPoint.X, 0, returnPoint.Z) - Vector3.new(pilePos.X, 0, pilePos.Z)).Magnitude
	local speed = Economy.stat(profile, "winch")
	local duration = math.max(travel / speed, 1.2)
	Remotes.Hook:FireClient(player, { phase = "returning", duration = duration, startedAt = workspace:GetServerTimeNow() })

	local t0 = os.clock()
	local from = facing
	local to = CFrame.lookAt(Vector3.new(returnPoint.X, 0, returnPoint.Z), Vector3.new(returnPoint.X, 0, returnPoint.Z) + facing.LookVector)
	while mystery.Parent do
		local a = math.min((os.clock() - t0) / duration, 1)
		local cf = from:Lerp(to, a) * CFrame.new(0, math.abs(math.sin(a * 40)) * 0.25, 0)
		mystery:PivotTo(cf)
		hook.CFrame = cf * CFrame.new(0, 1.5, -length / 2 - 0.6)
		if a >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end

	-- Arrivée : on retire le masque et on révèle
	clearVisuals(state)
	if not player.Parent then
		return
	end
	local car = CarBuilder.build(result.carId, false)
	car:PivotTo(to * CFrame.Angles(0, math.rad(60), 0))
	car.Parent = effectsFolder
	state.revealModel = car
	state.inflight = nil
	state.pending = result
	registerCapture(player, result)

	local rarity = Rarities.byId[result.rarity]
	Remotes.Hook:FireClient(player, { phase = "reveal", result = result, revealTime = rarity.revealTime })
	if rarity.index >= 5 then
		Remotes.Notify:FireAllClients(string.format("%s a attrapé %s (%s) !", player.DisplayName, result.name, rarity.name), rarity.color)
	end
	task.spawn(playWorldReveal, car, rarity)

	state.autoKeepThread = task.delay(AUTO_KEEP_AFTER + rarity.revealTime, function()
		state.autoKeepThread = nil
		if state.pending == result then
			finishDecision(player, state, "keep")
		end
	end)
end

function HookService.init()
	Remotes.Launch.OnServerEvent:Connect(function(player, target)
		launch(player, target)
	end)
	Remotes.Decide.OnServerEvent:Connect(function(player, choice)
		if choice ~= "keep" and choice ~= "sell" then
			return
		end
		finishDecision(player, getState(player), choice :: string)
	end)
	Remotes.BuyUpgrade.OnServerEvent:Connect(function(player, id)
		local ok, message = Economy.buyUpgrade(player, id)
		notify(player, message, if ok then Color3.fromRGB(120, 230, 120) else Color3.fromRGB(255, 110, 90))
	end)
end

-- Joueur qui part : une capture en cours ou en attente est gardée automatiquement.
function HookService.onLeave(player: Player)
	local state = states[player]
	if not state then
		return
	end
	local result = state.pending or state.inflight
	if result then
		if state.inflight then
			registerCapture(player, result)
		end
		if not addToGarage(player, result) then
			sellResult(player, result)
		end
	end
	clearVisuals(state)
	if state.revealModel then
		state.revealModel:Destroy()
	end
	if state.autoKeepThread then
		pcall(task.cancel, state.autoKeepThread)
	end
	states[player] = nil
end

function HookService.isBusy(player: Player): boolean
	local s = states[player]
	return s ~= nil and (s.busy or s.pending ~= nil)
end

return HookService
