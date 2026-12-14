--!strict
-- Anime localement les voitures des circuits (chaque client calcule les mêmes positions à partir de
-- l'horloge du serveur) : pas de physique, pas de collisions, pas de trafic réseau.
-- Voie intérieure : voitures lentes (Commun, Peu commun). Voie extérieure : Rare et plus, plus rapides.
-- Les voitures sont espacées régulièrement sur leur voie, donc elles ne se bloquent jamais.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Config.Layout)
local Circuit = require(Shared.Config.Circuit)
local Cars = require(Shared.Config.Cars)
local Rarities = require(Shared.Config.Rarities)
local CarBuilder = require(Shared.CarBuilder)

local VIEW_DISTANCE = 380

local CircuitController = {}

local folder = Instance.new("Folder")
folder.Name = "LocalCircuits"
folder.Parent = Workspace

type Runner = { model: Model, radius: number, speed: number, offset: number }
type PlotView = { circuitJson: string, showcaseJson: string, runners: { Runner }, showcase: { Model }, container: Folder }

local views: { [number]: PlotView } = {}

local function clearView(view: PlotView)
	view.container:Destroy()
end

local function decode(json: any): { string }
	if type(json) ~= "string" then
		return {}
	end
	local ok, result = pcall(HttpService.JSONDecode, HttpService, json)
	return if ok and type(result) == "table" then result else {}
end

local function buildView(index: number, plotModel: Instance): PlotView
	local container = Instance.new("Folder")
	container.Name = "Plot" .. index
	container.Parent = folder
	local circuitJson = plotModel:GetAttribute("Circuit") or "[]"
	local showcaseJson = plotModel:GetAttribute("Showcase") or "[]"

	local slow, fast = {}, {}
	for _, carId in decode(circuitJson) do
		local def = Cars.byId[carId]
		if def then
			table.insert(if Rarities.byId[def.rarity].index >= 3 then fast else slow, carId)
		end
	end
	local runners: { Runner } = {}
	for laneIndex, list in { slow, fast } do
		local radius = Layout.TRACK_LANES[laneIndex]
		local length = Layout.trackLength(radius)
		for i, carId in list do
			local model = CarBuilder.build(carId, false)
			model.Parent = container
			table.insert(runners, {
				model = model,
				radius = radius,
				speed = if laneIndex == 1 then Circuit.SPEED_SLOW else Circuit.SPEED_FAST,
				offset = (i - 1) * length / #list,
			})
		end
	end

	local showcase = {}
	local plotModelInst = plotModel :: Instance
	for i, carId in decode(showcaseJson) do
		-- podium 2 (au centre, doré) = meilleure voiture
		local slot = ({ 2, 1, 3 })[i]
		local podium = plotModelInst:FindFirstChild("Podium" .. slot) :: BasePart?
		if podium and Cars.byId[carId] then
			local model = CarBuilder.build(carId, false)
			model:SetAttribute("Base", podium.Position + Vector3.new(0, podium.Size.X / 2, 0))
			model.Parent = container
			table.insert(showcase, model)
		end
	end

	return { circuitJson = circuitJson, showcaseJson = showcaseJson, runners = runners, showcase = showcase, container = container }
end

RunService.RenderStepped:Connect(function()
	local map = Workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	local camera = Workspace.CurrentCamera
	if not plots or not camera then
		return
	end
	local t = Workspace:GetServerTimeNow()
	for index = 1, Layout.PLOT_COUNT do
		local center = Layout.plotCenter(index)
		local near = (camera.CFrame.Position - center).Magnitude < VIEW_DISTANCE
		local plotModel = plots:FindFirstChild("Plot" .. index)
		local view = views[index]
		if not near or not plotModel then
			if view then
				clearView(view)
				views[index] = nil
			end
			continue
		end
		if view and (view.circuitJson ~= plotModel:GetAttribute("Circuit") or view.showcaseJson ~= plotModel:GetAttribute("Showcase")) then
			clearView(view)
			view = nil
		end
		if not view then
			view = buildView(index, plotModel)
			views[index] = view
		end
		for _, r in view.runners do
			r.model:PivotTo(Layout.trackCFrame(index, r.radius, t * r.speed + r.offset))
		end
		for i, model in view.showcase do
			local base = model:GetAttribute("Base") :: Vector3
			model:PivotTo(CFrame.new(base) * CFrame.Angles(0, t * 0.5 + i, 0))
		end
	end
end)

return CircuitController
