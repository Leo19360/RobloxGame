--!strict
-- Voitures visibles dans chaque zone de l'allée. Elles tournent en boucle sur la route de la zone.
-- Le serveur crée les modèles avec leur trajectoire (attributs), les clients les animent en douceur
-- (WorldLayout.trafficCFrame + heure du serveur) ; le serveur sait donc où est chaque voiture.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZoneConfig = require(Shared.Config.ZoneConfig)
local WorldLayout = require(Shared.WorldLayout)
local CarFactory = require(Shared.CarFactory)

local CarService = require(script.Parent.CarService)

local ZoneService = {}

local RESPAWN_DELAY = 5
local traffic: { [number]: Folder } = {}

local function spawnCar(zoneIndex: number, s0: number, epoch: number)
	local car = CarService.roll(zoneIndex)
	local model = CarFactory.build(car.id, false, true)
	model:SetAttribute("Zone", zoneIndex)
	model:SetAttribute("S0", s0)
	model:SetAttribute("Epoch", epoch)
	model:SetAttribute("Speed", WorldLayout.TRAFFIC_SPEED)
	model:PivotTo(ZoneService.cframeAt(model, workspace:GetServerTimeNow()))
	model.Parent = traffic[zoneIndex]
end

function ZoneService.cframeAt(model: Model, t: number): CFrame
	local zone = model:GetAttribute("Zone") :: number
	local s = (model:GetAttribute("S0") :: number) + (model:GetAttribute("Speed") :: number) * (t - (model:GetAttribute("Epoch") :: number))
	return WorldLayout.trafficCFrame(zone, s)
end

function ZoneService.init(alley: Instance)
	local zones = alley:WaitForChild("Zones")
	local epoch = workspace:GetServerTimeNow()
	local loop = WorldLayout.trafficLength()
	for _, zone in ZoneConfig.list do
		local f = Instance.new("Folder")
		f.Name = "Traffic"
		f.Parent = zones:WaitForChild("Zone" .. zone.index)
		traffic[zone.index] = f
		for i = 1, zone.display do
			spawnCar(zone.index, (i - 1) * loop / zone.display, epoch)
		end
	end
end

-- Voiture libre de la zone la plus proche de `point` à l'instant t, et sa position à ce moment.
function ZoneService.nearest(zoneIndex: number, point: Vector3, t: number): (Model?, CFrame?)
	local f = traffic[zoneIndex]
	if not f then
		return nil, nil
	end
	local best, bestCf, bestDist = nil, nil, math.huge
	for _, model in f:GetChildren() do
		if model:IsA("Model") and not model:GetAttribute("Reserved") then
			local cf = ZoneService.cframeAt(model, t)
			local d = (Vector3.new(cf.X, 0, cf.Z) - Vector3.new(point.X, 0, point.Z)).Magnitude
			if d < bestDist then
				best, bestCf, bestDist = model, cf, d
			end
		end
	end
	return best, bestCf
end

-- Retire une voiture attrapée et la remplace un peu plus tard (même place dans la boucle).
function ZoneService.take(model: Model)
	local zone = model:GetAttribute("Zone") :: number
	local s0 = model:GetAttribute("S0") :: number
	local epoch = model:GetAttribute("Epoch") :: number
	model:Destroy()
	task.delay(RESPAWN_DELAY, spawnCar, zone, s0, epoch)
end

return ZoneService
