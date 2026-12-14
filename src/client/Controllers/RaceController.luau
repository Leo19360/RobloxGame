--!strict
-- Grand Prix de la ville (étape 5), côté client : rejoue la course tirée par le serveur (RaceService).
--   announce : bandeau « GRAND PRIX dans 0:59 »
--   start    : voitures sur la grille, feux de départ (3 rouges puis vert), voitures animées le long du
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
local CarFactory = require(Shared.CarFactory)
local CarConfig = require(Shared.Config.CarConfig)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local Sfx = require(script.Parent.Sfx)

local player = Players.LocalPlayer
local gui = UI.gui :: ScreenGui

local RaceController = {}

local GOLD = Color3.fromRGB(255, 205, 60)
local SILVER = Color3.fromRGB(205, 215, 230)
local BRONZE = Color3.fromRGB(225, 140, 80)
local MEDALS = { GOLD, SILVER, BRONZE }
local myId = "u" .. player.UserId

------------------------------------------------------------------ interface
local banner = Ui.panel({ Name = "GrandPrixBanner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(420, 52), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 30, Parent = gui })
;(banner:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = GOLD
local bannerText = Ui.label({ Size = UDim2.new(1, -20, 1, -12), Position = UDim2.fromOffset(10, 6), Text = "", TextColor3 = GOLD, ZIndex = 31, Parent = banner })

local board = Ui.panel({ Name = "GrandPrixBoard", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(270, 60), BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.15, Visible = false, ZIndex = 30, Parent = gui })
;(board:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = GOLD
local boardTitle = Ui.label({ Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 6), Text = "GRAND PRIX", TextColor3 = GOLD, ZIndex = 31, Parent = board })
local rows: { TextLabel } = {}
for i = 1, 6 do
	rows[i] = Ui.label({ Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 8 + 28 * i), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 31, Parent = board })
end
local watchButton = Ui.button({ Name = "Watch", Text = "VOIR LA COURSE", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 8), Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = GOLD, TextColor3 = Ui.DARK, ZIndex = 31, Parent = board }, function() end)

local podium = Ui.panel({ Name = "GrandPrixResults", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 120), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 45, Parent = gui })
;(podium:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = GOLD
;(podium:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 3
Ui.label({ Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 10), Text = "ARRIVÉE DU GRAND PRIX", TextColor3 = GOLD, ZIndex = 46, Parent = podium })
local podiumRows: { TextLabel } = {}
for i = 1, 6 do
	podiumRows[i] = Ui.label({ Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 26 + 32 * i), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 46, Parent = podium })
end
local myReward = Ui.label({ Size = UDim2.new(1, -40, 0, 30), Position = UDim2.fromOffset(20, 60), Text = "", TextColor3 = Ui.GREEN, ZIndex = 46, Parent = podium })
local podiumClose = Ui.button({ Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Ui.RED, ZIndex = 47, Parent = podium }, function() end)
podiumClose.Activated:Connect(function()
	podium.Visible = false
	Sfx.play("click")
end)

local function fmtClock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

------------------------------------------------------------------ état de la course
type Car = { entry: Race.Entry, knots: { Race.Knot }, model: Model, finish: number, label: TextLabel }
local current: {
	race: any,
	path: Race.Path,
	cars: { Car },
	folder: Folder,
	lights: { BasePart },
	lastLight: number,
}? = nil
local announceAt: number? = nil
local watching = false

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function stopWatching()
	if watching then
		watching = false
		RunService:UnbindFromRenderStep("GrandPrixCam")
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	watchButton.Text = "VOIR LA COURSE"
end

local function clear()
	stopWatching()
	if current then
		current.folder:Destroy()
		current = nil
	end
	board.Visible = false
	banner.Visible = false
end

-- Portique des feux au-dessus de la ligne de départ
local function buildLights(parent: Instance, path: Race.Path): { BasePart }
	local cf = Race.frameAt(path, 0, 0)
	local model = Instance.new("Model")
	model.Name = "StartLights"
	local function part(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = size
		p.CFrame = cf * offset
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Parent = model
		return p
	end
	local dark = Color3.fromRGB(30, 30, 36)
	part(Vector3.new(1, 15, 1), CFrame.new(-9, 7.5, 0), dark)
	part(Vector3.new(1, 15, 1), CFrame.new(9, 7.5, 0), dark)
	part(Vector3.new(19, 3, 1.2), CFrame.new(0, 14, 0), dark)
	local lights = {}
	for i = 1, 4 do
		lights[i] = part(Vector3.new(2, 2, 0.6), CFrame.new(-4.5 + 3 * (i - 1), 14, -0.6), Color3.fromRGB(60, 20, 20), Enum.Material.SmoothPlastic)
	end
	model.Parent = parent
	return lights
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
	announceAt = nil
	local path = Race.path(points)
	local folder = Instance.new("Folder")
	folder.Name = "GrandPrix"
	folder.Parent = Workspace
	local cars: { Car } = {}
	for _, entry in race.entries do
		local model = CarFactory.build(entry.carId, false, true)
		model.Name = entry.id
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		local knots = Race.timeline(entry, path.length)
		model:PivotTo(Race.frameAt(path, entry.s0, race.lanes[entry.slot] or 0))
		model.Parent = folder
		table.insert(cars, { entry = entry, knots = knots, model = model, finish = Race.finishTime(knots), label = nameTag(model, entry.name, entry.id == myId) })
	end
	current = { race = race, path = path, cars = cars, folder = folder, lights = buildLights(folder, path), lastLight = 0 }
	board.Size = UDim2.fromOffset(270, 44 + 28 * #cars)
	board.Visible = true
	for i, row in rows do
		row.Visible = i <= #cars
	end
	local mine = false
	for _, c in cars do
		mine = mine or c.entry.id == myId
	end
	watchButton.Text = "VOIR LA COURSE"
	UI.notify(if mine then "GRAND PRIX : ta meilleure voiture est sur la grille !" else "GRAND PRIX : la course commence en ville !", GOLD)
end

local function onResults(results: { any })
	podium.Size = UDim2.fromOffset(520, 120 + 32 * #results)
	local mine = nil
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
	podium.Visible = true
end

------------------------------------------------------------------ caméra « voir la course »
watchButton.Activated:Connect(function()
	Sfx.play("click")
	if watching then
		stopWatching()
		return
	end
	if not current then
		return
	end
	watching = true
	watchButton.Text = "ARRÊTER DE REGARDER"
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("GrandPrixCam", Enum.RenderPriority.Camera.Value + 2, function()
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
		if target then
			local pivot = target.model:GetPivot()
			local goal = pivot * CFrame.new(0, 9, 24)
			camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(goal.Position, pivot.Position + Vector3.new(0, 2, 0)), 0.15)
		end
	end)
end)

-- Un lancer du crochet reprend la caméra : on arrête de regarder la course
Remotes.Hook.OnClientEvent:Connect(function(event: any)
	if type(event) == "table" and event.phase == "flying" then
		stopWatching()
	end
end)

------------------------------------------------------------------ animation
RunService.RenderStepped:Connect(function()
	local now = serverNow()
	if announceAt and not current then
		banner.Visible = true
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
	-- feux : un rouge par seconde, puis tous verts
	local countdown = race.race.countdown
	local lit = math.clamp(math.floor(t + countdown), 0, countdown)
	if lit ~= race.lastLight then
		race.lastLight = lit
		for i, light in race.lights do
			if t >= 0 then
				light.Color = Color3.fromRGB(60, 255, 90)
				light.Material = Enum.Material.Neon
			elseif i <= lit then
				light.Color = Color3.fromRGB(255, 40, 40)
				light.Material = Enum.Material.Neon
			end
		end
		if t >= 0 then
			Sfx.play("boost_perfect_ping")
		elseif lit > 0 then
			Sfx.play("click", 0.7)
		end
	end
	if t < 0 then
		banner.Visible = true
		bannerText.Text = "DÉPART DANS " .. math.ceil(-t)
	elseif t < 1.5 then
		bannerText.Text = "PARTEZ !"
	else
		banner.Visible = false
	end

	local L = race.path.length
	local order = {}
	for _, c in race.cars do
		local s = Race.distanceAt(c.entry, c.knots, math.max(t, 0))
		c.model:PivotTo(Race.frameAt(race.path, s, race.race.lanes[c.entry.slot] or 0))
		table.insert(order, { car = c, s = s, done = t >= c.finish })
	end
	table.sort(order, function(a, b)
		if a.done and b.done then
			return a.car.finish < b.car.finish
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
