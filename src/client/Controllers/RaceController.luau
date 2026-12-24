--!strict
-- Grand Prix de la ville (étape 5), côté client : rejoue la course tirée par le serveur (RaceService).
--   announce : bandeau « GRAND PRIX dans 0:59 »
--   start    : voitures sur la grille, feux de départ façon F1 (StartLights : 5 rouges, attente aléatoire,
--              vert ; les moteurs vibrent pendant les rouges, fumée des pneus au vert), voitures animées le long du
--              tracé (Shared/Race : même calcul que le serveur), classement en direct, bouton pour suivre
--              sa voiture avec la caméra
--   results  : podium et récompense du joueur
--   clear    : tout est retiré
-- Rien n'est envoyé au serveur : le client ne fait qu'afficher.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Race = require(Shared.Race)
local RaceTraffic = require(Shared.RaceTraffic)
local CarFactory = require(Shared.CarFactory)
local CarConfig = require(Shared.Config.CarConfig)
local RaceConfig = require(Shared.Config.RaceConfig)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local Panel = require(script.Parent.Panel)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local StartLights = require(script.Parent.StartLights)
local CameraController = require(script.Parent.CameraController)
local RaceFx = require(script.Parent.RaceFx)
local CarAnimator = require(script.Parent.CarAnimator)
local Cinematics = require(script.Parent.Cinematics)
local CaptureReel = require(script.Parent.CaptureReel)

local player = Players.LocalPlayer
local gui = UI.gui :: ScreenGui

local RaceController = {}

local GOLD = Color3.fromRGB(255, 205, 60)
local SILVER = Color3.fromRGB(205, 215, 230)
local BRONZE = Color3.fromRGB(225, 140, 80)
local MEDALS = { GOLD, SILVER, BRONZE }
local myId = "u" .. player.UserId

local myIncome = 0 -- argent par seconde du joueur, pour annoncer ce que vaut la victoire
State.observe(function(data)
	myIncome = data.income or 0
end)

------------------------------------------------------------------ interface
local banner = Ui.plate(GOLD, 46, { Name = "GrandPrixBanner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), Size = UDim2.fromOffset(304, 46), Visible = false, ZIndex = 30, Parent = gui })
local bannerText = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.new(1, -44, 0, 24), Text = "", ZIndex = 31, Parent = banner })

local board = Ui.panel({ Name = "GrandPrixBoard", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(270, 60), BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.15, Visible = false, ZIndex = 30, Parent = gui })
;(board:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = GOLD
local boardTitle = Ui.label({ Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 6), Text = "GRAND PRIX", TextColor3 = GOLD, ZIndex = 31, Parent = board })
local rows: { TextLabel } = {}
for i = 1, 6 do
	rows[i] = Ui.label({ Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 8 + 28 * i), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 31, Parent = board })
end
local watchButton = Ui.button({ Name = "Watch", Text = "VOIR LA COURSE", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 8), Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = GOLD, TextColor3 = Ui.DARK, ZIndex = 31, Parent = board }, function() end)

-- Feux de départ et tableau d'arrivée : jamais par-dessus un menu ouvert (ils reviennent dès qu'il est fermé)
local overlay = Ui.new("Frame", { Name = "RaceOverlay", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = not Panel.anyOpen(), ZIndex = 45, Parent = gui })
Panel.changed:Connect(function(open: boolean)
	overlay.Visible = not open
end)
local boardCars = 0
-- Sur la plateforme de lancer, le tableau se réduit au titre et au bouton, en haut à droite :
-- il ne cache ni la jauge de chance ni les boutons LANCER et AUTO
local function placeBoard(cars: number?)
	boardCars = cars or boardCars
	local small = UI.gauge.Visible
	board.AnchorPoint = if small then Vector2.new(1, 0) else Vector2.new(1, 0.5)
	board.Position = if small then UDim2.new(1, -12, 0, 78) else UDim2.new(1, -12, 0.5, 0)
	board.Size = if small then UDim2.fromOffset(230, 38) else UDim2.fromOffset(270, 44 + 28 * boardCars)
	for i, row in rows do
		row.Visible = not small and i <= boardCars
	end
end
UI.gauge:GetPropertyChangedSignal("Visible"):Connect(function()
	placeBoard()
end)

local podium = Ui.panel({ Name = "GrandPrixResults", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 120), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 45, Parent = overlay })
;(podium:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = GOLD
;(podium:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 3
Ui.label({ Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 10), Text = "ARRIVÉE DU GRAND PRIX", TextColor3 = GOLD, ZIndex = 46, Parent = podium })
local podiumRows: { TextLabel } = {}
for i = 1, 6 do
	podiumRows[i] = Ui.label({ Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 26 + 32 * i), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 46, Parent = podium })
end
local myReward = Ui.label({ Size = UDim2.new(1, -40, 0, 30), Position = UDim2.fromOffset(20, 60), Text = "", TextColor3 = Ui.GREEN, ZIndex = 46, Parent = podium })
local podiumClose = Ui.button({ Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Ui.RED, ZIndex = 47, Parent = podium }, function() end)
Ui.onClose(podiumClose, function()
	podium.Visible = false
	Sfx.play("click")
end)

local function fmtClock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

------------------------------------------------------------------ état de la course
type Car = { entry: Race.Entry, drive: RaceTraffic.Car, model: Model, label: TextLabel, fx: RaceFx.State }
local current: {
	race: any,
	path: Race.Path,
	cars: { Car },
	drives: { RaceTraffic.Car },
	folder: Folder,
	lights: StartLights.Lights,
}? = nil
local announceAt: number? = nil
local watching = false
local resultsTicket = 0 -- numéro des derniers résultats reçus (le podium attend la fin d'un lancer)
local throwing = false -- lancer en cours (jusqu'au choix garder / vendre) : la caméra est à lui, le tableau est caché

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

-- toHook : un lancer prend la caméra (HookController, ThrowScene) ; on la lui laisse sans rendre le HUD, sinon la
-- caméra revenait au joueur et l'affichage du vol (distance, zone) était perdu.
local function stopWatching(toHook: boolean?)
	if watching then
		watching = false
		RunService:UnbindFromRenderStep("GrandPrixCam")
		UI.raceWatching = false
		if not toHook then
			UI.setCinematic(false)
			Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			Workspace.CurrentCamera.FieldOfView = 70
			Cinematics.setSpeed(0)
		end
	end
	watchButton.Text = "VOIR LA COURSE"
end

local function clear()
	stopWatching()
	if current then
		StartLights.destroy(current.lights)
		current.folder:Destroy()
		current = nil
	end
	board.Visible = false
	banner.Visible = false
end

-- Fumée des pneus au départ, derrière chaque voiture
local function launchSmoke(model: Model)
	local cf, size = model:GetBoundingBox()
	local host = Instance.new("Part")
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.CanTouch = false
	host.Transparency = 1
	host.Size = Vector3.new(size.X, 0.4, 0.4)
	host.CFrame = cf * CFrame.new(0, -size.Y / 2 + 0.4, size.Z / 2)
	host.Parent = model.Parent
	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromRGB(235, 235, 240), Color3.fromRGB(170, 170, 180))
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 5) })
	smoke.Lifetime = NumberRange.new(0.8, 1.4)
	smoke.Speed = NumberRange.new(4, 9)
	smoke.SpreadAngle = Vector2.new(35, 20)
	smoke.EmissionDirection = Enum.NormalId.Back
	smoke.Drag = 3
	smoke.Rate = 0
	smoke.Parent = host
	smoke:Emit(26)
	task.delay(2, function()
		host:Destroy()
	end)
end

local function nameTag(model: Model, text: string, mine: boolean): TextLabel
	local root = model.PrimaryPart
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 34)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 150
	bb.Adornee = root
	local label = Ui.label({ Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = if mine then GOLD else Ui.WHITE, Parent = bb })
	bb.Parent = model
	return label
end

local function onStart(race: any, points: { Vector3 })
	clear()
	resultsTicket += 1
	podium.Visible = false -- résultats de la course précédente
	announceAt = nil
	local path = Race.path(points)
	local folder = Instance.new("Folder")
	folder.Name = "GrandPrix"
	folder.Parent = Workspace
	local cars: { Car } = {}
	for _, entry in race.entries do
		local model = CarFactory.build(entry.carId, false, true, entry.look)
		model.Name = entry.id
		model:SetAttribute("Grounded", true) -- en course, les voitures qui lévitent ont les roues sur la piste
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		model:PivotTo(Race.frameAt(path, entry.s0, race.lanes[entry.slot] or 0))
		model.Parent = folder
		local lane = race.lanes[entry.slot] or 0
		table.insert(cars, {
			entry = entry,
			drive = RaceTraffic.new(path, race.laps, entry, lane, (model:GetAttribute("Length") :: number?) or 13),
			model = model,
			label = nameTag(model, entry.name, entry.id == myId),
			fx = RaceFx.attach(model, folder),
		})
	end
	local drives = {}
	for i, c in cars do
		drives[i] = c.drive
	end
	RaceTraffic.park(drives)
	current = { race = race, path = path, cars = cars, drives = drives, folder = folder, lights = StartLights.build(folder, Race.frameAt(path, 0, 0), overlay) }
	placeBoard(#cars)
	board.Visible = not throwing
	local mine = false
	for _, c in cars do
		mine = mine or c.entry.id == myId
	end
	watchButton.Text = "VOIR LA COURSE"
	UI.notify(if mine then string.format("GRAND PRIX : ta voiture est sur la grille ! 1re place : +%s", Ui.formatMoney((Race.reward(1, myIncome)))) else "GRAND PRIX : la course commence en ville !", GOLD)
end

local function onResults(results: { any })
	podium.Size = UDim2.fromOffset(520, 120 + 32 * #results)
	local mine = nil
	if watching then
		Sfx.play("crowd")
	end
	for i, row in podiumRows do
		local r = results[i]
		row.Visible = r ~= nil
		if r then
			local car = CarConfig.byId[r.carId]
			row.Text = string.format("%d. %s — %s", r.place, r.name, if car then car.name else r.carId)
			row.TextColor3 = MEDALS[r.place] or Ui.WHITE
			if r.id == myId then
				mine = r
				row.Text ..= "  (toi)"
			end
		end
	end
	myReward.Position = UDim2.fromOffset(20, 66 + 32 * #results)
	if mine then
		local tokens = if mine.tokens > 0 then string.format(" et %d jeton%s", mine.tokens, if mine.tokens > 1 then "s" else "") else ""
		myReward.Text = string.format("%s place : +%s%s", if mine.place == 1 then "1re" else mine.place .. "e", Ui.formatMoney(mine.money), tokens)
		myReward.TextColor3 = if mine.place <= 3 then GOLD else Ui.GREEN
		Sfx.play(if mine.place <= 3 then "reveal_Legendary" else "buy")
	else
		myReward.Text = "Possède une voiture pour courir au prochain Grand Prix !"
		myReward.TextColor3 = SILVER
	end
	-- pendant un lancer (vol, roulette, carte de choix), le podium attend : il cachait la voiture gagnée
	resultsTicket += 1
	local ticket = resultsTicket
	task.spawn(function()
		while throwing and resultsTicket == ticket do
			task.wait(0.2)
		end
		if resultsTicket == ticket then
			podium.Visible = true
			task.wait(RaceConfig.RESULTS_TIME)
			if resultsTicket == ticket then
				podium.Visible = false
			end
		end
	end)
end

------------------------------------------------------------------ caméra « voir la course »
watchButton.Activated:Connect(function()
	Sfx.play("click")
	if watching then
		stopWatching()
		return
	end
	if not current or throwing then
		return
	end
	watching = true
	UI.raceWatching = true
	UI.setCinematic(true)
	UI.setZone("")
	watchButton.Text = "ARRÊTER DE REGARDER"
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	-- Réalisation « télé » : plan large bas sur la grille pendant les feux, coupe sur la caméra de
	-- poursuite au vert (en retard sur la voiture comme sur un ressort, champ de vision qui s'ouvre
	-- avec la vitesse, inclinaison dans les virages), tour lent autour de la voiture à l'arrivée.
	local camPos: Vector3? = nil
	local phaseCut = ""
	local fov = camera.FieldOfView
	RunService:BindToRenderStep("GrandPrixCam", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local race = current
		if not race then
			return
		end
		local target: Car? = nil
		for _, c in race.cars do
			if c.entry.id == myId then
				target = c
			end
		end
		target = target or race.cars[1]
		if not target then
			return
		end
		local now = serverNow()
		local t = now - race.race.greenAt
		local pivot = target.model:GetPivot()
		local goalPos: Vector3
		local look: Vector3
		local roll = 0
		local wantFov = 70
		local cut: string
		if t < 0 then
			cut = "grid"
			local start = Race.frameAt(race.path, 0, 0)
			local k = now - race.race.lightsAt
			goalPos = (start * CFrame.new(-10 + k * 0.45, 2.4, -14)).Position
			look = (start * CFrame.new(0, 1.8, 16)).Position
			wantFov = 55
			Cinematics.setSpeed(0)
		elseif t > target.drive.finish + 0.8 * RaceTraffic.coastTime(target.drive) then
			cut = "finish"
			local ang = 0.6 + (t - target.drive.finish) * 0.35
			goalPos = (pivot * CFrame.new(math.sin(ang) * 16, 5, math.cos(ang) * 16)).Position
			look = pivot.Position + Vector3.new(0, 1.5, 0)
			wantFov = 60
			Cinematics.setSpeed(0)
		else
			cut = "chase"
			local v = target.drive.v
			local back = 11 + v * 0.02
			goalPos = (pivot * CFrame.new(0, 4.4, back)).Position
			look = (pivot * CFrame.new(0, 1.6, -12)).Position
			roll = target.fx.roll * 0.5
			wantFov = 68 + math.clamp(v - 40, 0, 60) * 0.12
			Cinematics.setSpeed(math.clamp((v - 45) / 45, 0, 0.55))
		end
		if cut ~= phaseCut or not camPos then
			-- coupe franche entre deux plans
			phaseCut = cut
			camPos = goalPos
			if cut == "chase" then
				fov = 82
			end
		end
		local p: Vector3
		if cut == "chase" then
			-- ressort dans le repère de la voiture : la caméra balance dans les virages sans traîner
			-- derrière à pleine vitesse (un ressort en coordonnées monde la laissait à 40 studs)
			local localNow = pivot:PointToObjectSpace(camPos :: Vector3)
			local localGoal = pivot:PointToObjectSpace(goalPos)
			p = pivot:PointToWorldSpace(localNow:Lerp(localGoal, 1 - math.exp(-dt * 6)))
		else
			p = (camPos :: Vector3):Lerp(goalPos, 1 - math.exp(-dt * 3))
		end
		camPos = p
		fov += (wantFov - fov) * math.min(1, dt * 3)
		camera.FieldOfView = fov
		camera.CFrame = CFrame.lookAt(p, look) * CFrame.Angles(0, 0, roll)
	end)
end)

-- Un lancer du crochet reprend la caméra : on arrête de regarder la course
Remotes.Hook.OnClientEvent:Connect(function(event: any)
	if type(event) ~= "table" then
		return
	end
	if event.phase == "windup" or event.phase == "flying" then
		throwing = true
		podium.Visible = false
		stopWatching(true)
	elseif event.phase == "closed" or event.phase == "cancel" then
		throwing = false
	end
	board.Visible = current ~= nil and not throwing
end)

------------------------------------------------------------------ animation
RunService.RenderStepped:Connect(function(dt: number)
	local now = serverNow()
	if announceAt and not current then
		banner.Visible = not CaptureReel.active()
		bannerText.Text = "GRAND PRIX dans " .. fmtClock(announceAt - now)
		if now >= announceAt then
			announceAt = nil
			banner.Visible = false
		end
	end
	local race = current
	if not race then
		return
	end
	local t = now - race.race.greenAt
	-- feux de départ (heure du serveur) : au vert, fumée des pneus et élan de la caméra si on regarde
	if StartLights.update(race.lights, race.race, now) then
		for _, c in race.cars do
			launchSmoke(c.model)
			RaceFx.launch(c.fx)
		end
		if watching then
			CameraController.kickBy(10, 0.8)
			CameraController.shake(0.6)
		end
	end
	if t < 0 then
		banner.Visible = false
	end

	local L = race.path.length
	local order = {}
	RaceTraffic.step(race.path, race.race.laps, race.drives, t, dt)
	for _, c in race.cars do
		local d = c.drive
		local s = Race.distanceAt(c.entry, d.knots, math.max(t, 0)) -- classement et tours : la course du serveur
		local racing = t >= 0 and t < d.finish
		local frame = RaceFx.step(c.fx, function(x: number): CFrame
			return Race.frameAt(race.path, x, d.off)
		end, d.s, d.v, math.clamp(d.acc, -90, 90), dt, racing)
		if t < 0 and now >= race.race.lightsAt + race.race.appear then
			-- moteur qui tourne sur la grille : la caisse vibre, plus fort quand le départ approche
			local k = math.clamp(1 + t / 5, 0.2, 1)
			local phase = now * 38 + c.entry.slot
			CarAnimator.lean(c.model, math.sin(phase * 0.7) * 0.02 * k, math.sin(phase * 1.3) * 0.025 * k)
		end
		if d.v > 5 then
			frame *= CFrame.Angles(0, -math.atan2(d.offV, math.max(d.v, 30)), 0) -- braquage en changeant de file
		end
		c.model:PivotTo(frame)
		table.insert(order, { car = c, s = s, done = t >= d.finish })
	end
	table.sort(order, function(a, b)
		if a.done and b.done then
			return a.car.drive.finish < b.car.drive.finish
		end
		return a.s > b.s
	end)
	local leaderLap = 1
	for i, o in order do
		local lap = math.clamp(math.floor(o.s / L) + 1, 1, race.race.laps)
		if i == 1 then
			leaderLap = lap
		end
		local row = rows[i]
		row.Text = string.format("%d. %s%s", i, o.car.entry.name, if o.done then "  ✓" else "")
		row.TextColor3 = if o.car.entry.id == myId then GOLD else Ui.WHITE
		o.car.label.Text = string.format("%d. %s", i, o.car.entry.name)
	end
	boardTitle.Text = if t < 0 then "GRAND PRIX" else string.format("GRAND PRIX — TOUR %d/%d", leaderLap, race.race.laps)
end)

Remotes.Race.OnClientEvent:Connect(function(event: any)
	if type(event) ~= "table" then
		return
	end
	if event.phase == "announce" then
		announceAt = event.startAt
		UI.notify("Le Grand Prix de la ville commence dans 1 minute !", GOLD)
	elseif event.phase == "start" then
		onStart(event.race, event.points)
	elseif event.phase == "results" then
		onResults(event.results)
	elseif event.phase == "clear" then
		clear()
	end
end)

RaceController.clear = clear
return RaceController
