--!strict
-- Anime en douceur, côté client, les voitures qui roulent :
--   * sur le circuit de chaque base (modèles "TrackCar", attribut S0) ;
--   * dans les zones de l'allée (dossier Traffic, attributs Zone / S0 / Speed / Epoch).
-- Les positions viennent de l'heure du serveur : tous les joueurs voient la même chose,
-- et le serveur sait où est chaque voiture sans la déplacer lui-même.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldLayout = require(Shared.WorldLayout)

local RacetrackController = {}

local trackCars: { [Model]: CFrame } = {} -- voiture -> repère de sa base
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
			trackCars[model] = pivot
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

RunService.RenderStepped:Connect(function()
	local t = Workspace:GetServerTimeNow()
	for model, pivot in trackCars do
		if model.Parent then
			local s0 = model:GetAttribute("S0") :: number
			model:PivotTo(pivot * WorldLayout.trackLocal(s0 + GameConfig.TRACK_SPEED * t))
		else
			trackCars[model] = nil
		end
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

return RacetrackController
