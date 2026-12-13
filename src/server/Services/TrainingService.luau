--!strict
-- Tir à la corde : séances validées côté serveur. Le serveur garde l'horloge, le curseur, la zone verte,
-- la progression de la corde et calcule la Force gagnée. Le client n'envoie que « je tire ».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Training = require(Shared.Config.Training)
local Layout = require(Shared.Config.Layout)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local PlotService = require(script.Parent.PlotService)
local HookService = require(script.Parent.HookService)

local HIT_TOLERANCE = 0.03
local MAX_LAG_COMPENSATION = 0.3

type Session = {
	plot: PlotService.Plot,
	level: number,
	diff: Training.Difficulty,
	startedAt: number,
	zone: number,
	progress: number,
	hits: number,
	presses: number,
	lastPress: number,
	lastHit: boolean,
	ended: boolean,
	root: BasePart,
}

local TrainingService = {}
local sessions: { [Player]: Session } = {}
local lastEnd: { [Player]: number } = {}
local random = Random.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function notify(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

local function newZone(diff: Training.Difficulty): number
	local half = diff.zoneWidth / 2
	return random:NextNumber(half + 0.02, 1 - half - 0.02)
end

-- Déplace la corde et le poids selon la progression (visible par tous).
local function updateStation(station: Model, progress: number)
	local base = station.PrimaryPart :: BasePart
	local center = base.Position
	local shift = -progress * 7
	local marker = station:FindFirstChild("RopeMarker") :: BasePart?
	local rope = station:FindFirstChild("Rope") :: BasePart?
	local weight = station:FindFirstChild("Weight") :: BasePart?
	local label = station:FindFirstChild("WeightLabel") :: BasePart?
	if marker then
		marker.CFrame = CFrame.new(center + Vector3.new(shift, 2.7, 0))
	end
	if rope then
		rope.CFrame = CFrame.new(center + Vector3.new(shift, 2.7, 0))
	end
	if weight then
		weight.CFrame = CFrame.new(center + Vector3.new(13 + shift, 2.8, 0))
	end
	if label then
		label.CFrame = CFrame.new(center + Vector3.new(13 + shift, 3.9, 0))
	end
end

local function finish(player: Player, session: Session, reason: string)
	if session.ended then
		return
	end
	session.ended = true
	sessions[player] = nil
	lastEnd[player] = now()
	player:SetAttribute("Training", nil)
	if session.root.Parent then
		session.root.Anchored = false
	end
	task.delay(1.5, function()
		if not sessions[player] then
			updateStation(session.plot.station, 0)
		end
	end)

	local profile = PlayerData.get(player)
	if not profile or reason == "cancel" then
		Remotes.Train:FireClient(player, { phase = "end", won = false, gain = 0, cancelled = true })
		return
	end
	local won = session.progress >= 1
	local accuracy = if session.presses > 0 then session.hits / session.presses else 0
	local gain = Training.reward(session.level, won, session.progress, accuracy)
	local oldLevel = Training.level(profile.force)
	profile.force += gain
	profile.trainLevel = Training.level(profile.force)
	PlayerData.changed(player)

	Remotes.Train:FireClient(player, {
		phase = "end",
		won = won,
		gain = gain,
		force = profile.force,
		accuracy = accuracy,
		level = profile.trainLevel,
		levelUp = profile.trainLevel > oldLevel,
		cooldown = Training.COOLDOWN,
	})
end

local function start(player: Player)
	if sessions[player] then
		return
	end
	local profile = PlayerData.get(player)
	local plot = PlotService.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not profile or not plot or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local stationPos = Layout.stationPosition(plot.index)
	if (root.Position - stationPos).Magnitude > Training.STATION_RANGE + 6 then
		notify(player, "Approche-toi de ta station d'entraînement", Color3.fromRGB(255, 200, 80))
		return
	end
	local wait = Training.COOLDOWN - (now() - (lastEnd[player] or 0))
	if wait > 0 then
		notify(player, string.format("Repos : encore %d s", math.ceil(wait)), Color3.fromRGB(255, 200, 80))
		return
	end
	if HookService.isBusy(player) then
		notify(player, "Termine d'abord ta capture", Color3.fromRGB(255, 200, 80))
		return
	end

	local level = Training.level(profile.force)
	local diff = Training.difficulty(level)
	local session: Session = {
		plot = plot,
		level = level,
		diff = diff,
		startedAt = now() + 0.6, -- petit délai pour que le client affiche le jeu
		zone = newZone(diff),
		progress = 0,
		hits = 0,
		presses = 0,
		lastPress = 0,
		lastHit = true,
		ended = false,
		root = root,
	}
	sessions[player] = session
	player:SetAttribute("Training", true)

	-- Le joueur se place à la poignée, face à la corde
	root.Anchored = true
	local handle = stationPos + Vector3.new(-13, 3, 0)
	character:PivotTo(CFrame.lookAt(handle, handle + Vector3.new(1, 0, 0)))

	Remotes.Train:FireClient(player, {
		phase = "start",
		startedAt = session.startedAt,
		duration = Training.SESSION_TIME,
		period = diff.period,
		zone = session.zone,
		zoneWidth = diff.zoneWidth,
		progress = 0,
		drift = diff.drift,
		level = level,
	})
end

local function pull(player: Player)
	local session = sessions[player]
	if not session or session.ended then
		return
	end
	local t = now()
	if t < session.startedAt or t - session.lastPress < Training.MIN_PRESS_INTERVAL then
		return
	end
	-- Une seule traction par passage du curseur : tirer en rafale compte comme une erreur.
	local tooFast = not session.lastHit and t - session.lastPress < session.diff.period * Training.SPAM_FRACTION
	session.lastPress = t
	session.presses += 1

	-- Compensation de latence limitée : on teste le curseur à l'instant reçu et un peu avant.
	local lag = math.min(player:GetNetworkPing(), MAX_LAG_COMPENSATION)
	local half = session.diff.zoneWidth / 2 + HIT_TOLERANCE
	local hit = false
	for _, offset in if tooFast then {} else { 0, lag } do
		local c = Training.cursor(t - offset - session.startedAt, session.diff.period)
		if math.abs(c - session.zone) <= half then
			hit = true
			break
		end
	end

	session.lastHit = hit
	if hit then
		session.hits += 1
		session.progress = math.min(1, session.progress + session.diff.pull)
		session.zone = newZone(session.diff)
	else
		session.progress = math.max(-1, session.progress - session.diff.penalty)
	end
	updateStation(session.plot.station, session.progress)
	Remotes.Train:FireClient(player, { phase = "update", hit = hit, progress = session.progress, zone = session.zone })
	if session.progress >= 1 then
		finish(player, session, "won")
	end
end

function TrainingService.init()
	Remotes.Train.OnServerEvent:Connect(function(player, action)
		if action == "start" then
			start(player)
		elseif action == "pull" then
			pull(player)
		elseif action == "cancel" then
			local s = sessions[player]
			if s then
				finish(player, s, "cancel")
			end
		end
	end)

	for _, plot in PlotService.plots do
		local prompt = plot.station.PrimaryPart and plot.station.PrimaryPart:FindFirstChild("TrainPrompt") :: ProximityPrompt?
		if prompt then
			prompt.Triggered:Connect(function(player)
				if plot.owner == player then
					start(player)
				else
					notify(player, "Ce n'est pas ta station : la tienne est devant ton terrain", Color3.fromRGB(255, 200, 80))
				end
			end)
		end
	end

	-- L'adversaire tire en continu ; la séance s'arrête au bout du temps imparti.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		local step = acc
		acc = 0
		local t = now()
		for player, session in sessions do
			if t < session.startedAt then
				continue
			end
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then
				finish(player, session, "cancel")
				continue
			end
			session.progress = math.max(-1, session.progress - session.diff.drift * step)
			updateStation(session.plot.station, session.progress)
			if session.progress <= -1 or t - session.startedAt >= Training.SESSION_TIME then
				finish(player, session, "time")
			end
		end
	end)
end

function TrainingService.onLeave(player: Player)
	local s = sessions[player]
	if s then
		finish(player, s, "cancel")
	end
	lastEnd[player] = nil
end

function TrainingService.isTraining(player: Player): boolean
	return sessions[player] ~= nil
end

return TrainingService
