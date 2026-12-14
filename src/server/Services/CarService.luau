--!strict
-- Tirage des voitures, côté serveur uniquement. Le client ne choisit jamais la voiture :
-- il ne fait que lancer ; le serveur décide de la zone, de la rareté et du modèle.
-- Charge aussi les maillages Blender des voitures (Art.CAR2_KIT) pour le serveur et les clients.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared.Config.Art)
local CarConfig = require(Shared.Config.CarConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RarityConfig = require(Shared.Config.RarityConfig)

local CarService = {}
local random = Random.new()

-- Rareté puis voiture, d'après les probabilités de la zone et les poids de CarConfig.
function CarService.roll(zoneIndex: number): CarConfig.Car
	local zone = ZoneConfig.list[zoneIndex]
	local total = 0
	local options = {}
	for _, r in RarityConfig.list do
		local w = zone.odds[r.id]
		if w and #CarConfig.inZone(zoneIndex, r.id) > 0 then
			total += w
			table.insert(options, { id = r.id, w = w })
		end
	end
	local pick = random:NextNumber() * total
	local rarity = options[#options].id
	for _, o in options do
		pick -= o.w
		if pick <= 0 then
			rarity = o.id
			break
		end
	end
	local cars = CarConfig.inZone(zoneIndex, rarity)
	local sum = 0
	for _, c in cars do
		sum += c.weight
	end
	local x = random:NextNumber() * sum
	for _, c in cars do
		x -= c.weight
		if x <= 0 then
			return c
		end
	end
	return cars[#cars]
end

-- Copie les maillages du kit dans ReplicatedStorage.ArtKit.Cars2 (lus par CarFactory).
function CarService.loadKit()
	if Art.CAR2_KIT == 0 then
		return
	end
	local art = ReplicatedStorage:FindFirstChild("ArtKit") or Instance.new("Folder")
	art.Name = "ArtKit"
	art.Parent = ReplicatedStorage
	if art:FindFirstChild("Cars2") then
		return
	end
	local ok, model = pcall(function()
		return InsertService:LoadAsset(Art.CAR2_KIT)
	end)
	if not ok or not model then
		warn("[CarService] kit voitures non chargé :", model)
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Cars2"
	for _, d in (model :: Instance):GetDescendants() do
		if d:IsA("MeshPart") then
			local name = string.match(d.Name, "^%a+_Body") or string.match(d.Name, "^%a+_Trim")
			if name then
				d.Name = name
				d:SetAttribute("Offset", d.Position)
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				d.CFrame = CFrame.new()
				d.Parent = folder
			end
		end
	end
	folder.Parent = art
	;(model :: Instance):Destroy()
end

return CarService
