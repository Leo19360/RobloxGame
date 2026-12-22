--!strict
-- Anime en douceur, côté client, les voitures qui roulent :
--   * sur le circuit de chaque base (modèles "TrackCar", attributs S0 / Speed) : chaque voiture veut rouler
--     à sa propre vitesse (Shared.CarSpeed : zone et rareté) ; elles se suivent sur 2 voies et les plus
--     rapides doublent (Shared.TrackLanes). C'est du décor : chaque client simule pour lui, à partir de S0 ;
--   * dans les zones de l'allée (dossier Traffic, attributs Zone / S0 / Speed / Epoch) : positions tirées
--     de l'heure du serveur, pareilles pour tous, et le serveur sait où est chaque voiture.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldLayout = require(Shared.WorldLayout)
local TrackLanes = require(Shared.TrackLanes)
local TrackPath = require(Shared.TrackPath)
local Remotes = require(Shared.Remotes)
local Sfx = require(script.Parent.Sfx)

local RacetrackController = {}

type TrackInfo = { pivot: CFrame, base: Instance, car: TrackLanes.Car }
local trackCars: { [Model]: TrackInfo } = {} -- voiture -> repère de sa base et son état sur le circuit
local trafficCars: { [Model]: boolean } = {}

local function track(model: Instance)
	if not model:IsA("Model") then
		return
	end
	if model.Name == "TrackCar" then
		local folder = model.Parent
		local base = folder and folder.Parent
		local pivot = base and base:GetAttribute("Pivot")
		if typeof(pivot) == "CFrame" then
			local speed = (model:GetAttribute("Speed") :: number?) or GameConfig.TRACK_SPEED
			local len = (model:GetAttribute("Length") :: number?) or 12
			local width = (model:GetAttribute("Width") :: number?) or 6
			local s0 = (model:GetAttribute("S0") :: number?) or 0
			trackCars[model] = { pivot = pivot, base = base :: Instance, car = TrackLanes.new(s0, speed, len, width, -1, GameConfig.TRACK_LANE) }
		end
	elseif model:GetAttribute("Epoch") then
		trafficCars[model] = true
	end
end

local function untrack(model: Instance)
	if model:IsA("Model") then
		trackCars[model] = nil
		trafficCars[model] = nil
	end
end

local function watch(container: Instance)
	for _, c in container:GetChildren() do
		track(c)
	end
	container.ChildAdded:Connect(track)
	container.ChildRemoved:Connect(untrack)
end

task.spawn(function()
	-- La map peut mettre plus de 5 s à se construire (montagnes) : attente sans avertissement
	while not Workspace:FindFirstChild("Map") do
		Workspace.ChildAdded:Wait()
	end
	local map = Workspace:FindFirstChild("Map") :: Instance
	local bases = map:WaitForChild("PlayerBases")
	local function watchBase(base: Instance)
		task.spawn(function()
			watch(base:WaitForChild("Cars"))
		end)
	end
	for _, b in bases:GetChildren() do
		watchBase(b)
	end
	bases.ChildAdded:Connect(watchBase)
	local zones = map:WaitForChild("MainAlley"):WaitForChild("Zones")
	-- Les voitures des zones peuvent être coupées (GameConfig.ZONE_TRAFFIC) : on suit le dossier s'il arrive
	local function watchZone(zone: Instance)
		local f = zone:FindFirstChild("Traffic")
		if f then
			watch(f)
		else
			local conn
			conn = zone.ChildAdded:Connect(function(c)
				if c.Name == "Traffic" then
					conn:Disconnect()
					watch(c)
				end
			end)
		end
	end
	for _, z in zones:GetChildren() do
		watchZone(z)
	end
	zones.ChildAdded:Connect(watchZone)
end)

-- Circuit de la base, selon son niveau (l'attribut Level change quand le joueur l'améliore)
local function pathOf(base: Instance): TrackPath.Path
	return TrackPath.get(base:GetAttribute("Level") :: number?)
end

local FAR = 700 -- au-delà, les voitures d'une base ne sont plus animées (invisibles dans la brume)

RunService.RenderStepped:Connect(function(dt: number)
	local t = Workspace:GetServerTimeNow()
	-- circuits des bases : une simulation par circuit (voies, dépassements), puis placement
	local groups: { [Instance]: { TrackLanes.Car } } = {}
	for model, info in trackCars do
		local parent = model.Parent
		if parent then
			local list = groups[parent]
			if not list then
				list = {}
				groups[parent] = list
			end
			table.insert(list, info.car)
		else
			trackCars[model] = nil
		end
	end
	local paths: { [Instance]: TrackPath.Path } = {}
	for folder, list in groups do
		local path = pathOf(folder.Parent :: Instance)
		paths[folder] = path
		TrackLanes.step(list, path.length, GameConfig.TRACK_LANE, dt)
	end
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for model, info in trackCars do
		local path = paths[model.Parent :: Instance]
		if not path or (info.pivot.Position - eye).Magnitude > FAR then
			continue
		end
		local c = info.car
		model:PivotTo(info.pivot * TrackPath.carLocal(path, c.s) * CFrame.new(-c.off, 0, 0) * CFrame.Angles(0, c.yaw, 0))
	end
	for model in trafficCars do
		if model.Parent then
			local zone = model:GetAttribute("Zone") :: number
			local s = (model:GetAttribute("S0") :: number) + (model:GetAttribute("Speed") :: number) * (t - (model:GetAttribute("Epoch") :: number))
			model:PivotTo(WorldLayout.trafficCFrame(zone, s))
		else
			trafficCars[model] = nil
		end
	end
end)

-- Base améliorée : son de récompense (le nouveau circuit arrive du serveur)
Remotes.Base.OnClientEvent:Connect(function(event: any)
	if event == "upgraded" then
		Sfx.play("reveal_Legendary")
	end
end)

return RacetrackController
