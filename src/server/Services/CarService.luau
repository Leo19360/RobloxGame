--!strict
-- Tirage des voitures, côté serveur uniquement. Le client ne choisit jamais la voiture :
-- il ne fait que lancer ; le serveur décide de la zone, de la rareté et du modèle.
-- Charge aussi les maillages Blender des voitures (Art.CAR_MESH_KIT / ServerStorage.CarMeshKit,
-- et l'ancien Art.CAR2_KIT) pour le serveur et les clients.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared.Config.Art)
local CarConfig = require(Shared.Config.CarConfig)
local CarMeshKit = require(Shared.Config.CarMeshKitAll)
local Odds = require(Shared.Odds)

local CarService = {}
local random = Random.new()

-- Voiture tirée dans la zone : mêmes probabilités que celles affichées aux joueurs
-- (shared/Odds.luau : part de chaque rareté, collection de la zone, poids des voitures).
function CarService.roll(zoneIndex: number): CarConfig.Car
	local car = Odds.roll(random, zoneIndex)
	return car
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

-- ---------------------------------------------------------------- voitures maillées (blender/carmesh.py)
-- Source : ServerStorage.CarMeshKit (FBX assets/carmesh/carmesh.fbx importé dans Studio et enregistré
-- dans la place) ou, à défaut, le modèle publié Art.CAR_MESH_KIT. Les MeshParts s'appellent
-- <id>_<rôle> ; on les range par voiture dans ReplicatedStorage.ArtKit.CarMesh.<id>, recalées pour que
-- l'origine soit au sol au centre de la voiture et l'avant vers -Z (CarMeshKit[id].bounds), et remises
-- à l'échelle si l'import a choisi une autre unité que le studio Blender.

-- L'importeur 3D de Studio pose les voitures du FBX dos à l'avant : on les retourne de 180° (axe Y)
-- autour de leur centre avant de les recaler (vérifié en jeu, l'avant doit regarder vers -Z).
local IMPORT_FIX = CFrame.Angles(0, math.pi, 0)

local function meshSource(): Instance?
	local local_ = ServerStorage:FindFirstChild("CarMeshKit")
	local ext = ServerStorage:FindFirstChild("CarMeshKitExt") -- les 80 voitures ajoutées (import séparé)
	if local_ and ext then
		local both = Instance.new("Folder")
		local_:Clone().Parent = both
		ext:Clone().Parent = both
		return both
	end
	if local_ or ext then
		return local_ or ext
	end
	if (Art :: any).CAR_MESH_KIT and (Art :: any).CAR_MESH_KIT ~= 0 then
		local ok, model = pcall(function()
			return InsertService:LoadAsset((Art :: any).CAR_MESH_KIT)
		end)
		if ok and model then
			return model
		end
		warn("[CarService] kit voitures maillées non chargé :", model)
	end
	return nil
end

-- Retrouve la voiture, le rôle et le groupe animé à partir du nom « <id>_<rôle> » ou
-- « <id>_<rôle>__<groupe> » (l'importeur peut ajouter un suffixe).
local function splitName(name: string): (string?, string?, string?)
	local best: string? = nil
	for id in CarMeshKit do
		if string.sub(name, 1, #id + 1) == id .. "_" and (best == nil or #id > #best) then
			best = id
		end
	end
	if not best then
		return nil, nil
	end
	local rest = string.sub(name, #best + 2)
	local group: string? = nil
	local base, g = string.match(rest, "^(.-)__(%w+)")
	if base and g then
		rest, group = base, g
	end
	local roles = (CarMeshKit :: any)[best].roles
	if roles[rest] then
		return best, rest, group
	end
	-- suffixe ajouté par l'importeur (ex. « paint.001 », « paint_1 ») : on garde le plus long rôle connu
	local role: string? = nil
	for r in roles do
		if string.sub(rest, 1, #r) == r and (role == nil or #r > #(role :: string)) then
			role = r
		end
	end
	return best, role, group
end

local function partBox(p: BasePart): (Vector3, Vector3)
	local cf, half = p.CFrame, p.Size / 2
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local w = cf:PointToWorldSpace(half * Vector3.new(sx, sy, sz))
				lo = lo:Min(w)
				hi = hi:Max(w)
			end
		end
	end
	return lo, hi
end

-- Accessoires des scènes signature (blender/scenekit.py) : ServerStorage.SceneKit contient un modèle
-- importé par zone ; toutes leurs MeshParts sont copiées à plat pour le client (shared/SceneKit).
function CarService.loadSceneKit()
	local source = game:GetService("ServerStorage"):FindFirstChild("SceneKit")
	if not source then
		return
	end
	local art = ReplicatedStorage:FindFirstChild("ArtKit") or Instance.new("Folder")
	art.Name = "ArtKit"
	art.Parent = ReplicatedStorage
	if art:FindFirstChild("SceneKit") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "SceneKit"
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") and not folder:FindFirstChild(d.Name) then
			local p = d:Clone()
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = folder
		end
	end
	folder.Parent = art
end

-- Plateau de présentation (blender/showkit.py) : ServerStorage.ShowKit, copié pour que le client
-- construise la roulette et les effets d'impact avec ses pièces. Absent : le client garde ses blocs.
function CarService.loadShowKit()
	local source = game:GetService("ServerStorage"):FindFirstChild("ShowKit")
	if not source then
		return
	end
	local art = ReplicatedStorage:FindFirstChild("ArtKit") or Instance.new("Folder")
	art.Name = "ArtKit"
	art.Parent = ReplicatedStorage
	if art:FindFirstChild("ShowKit") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "ShowKit"
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") and not folder:FindFirstChild(d.Name) then
			local p = d:Clone()
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = folder
		end
	end
	folder.Parent = art
end

function CarService.loadMeshKit()
	local art = ReplicatedStorage:FindFirstChild("ArtKit") or Instance.new("Folder")
	art.Name = "ArtKit"
	art.Parent = ReplicatedStorage
	if art:FindFirstChild("CarMesh") then
		return
	end
	local source = meshSource()
	if not source then
		return
	end
	-- 1) tri des MeshParts par voiture
	local byCar: { [string]: { { part: MeshPart, role: string, group: string? } } } = {}
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local id, role, group = splitName(d.Name)
			if id and role then
				byCar[id] = byCar[id] or {}
				table.insert(byCar[id], { part = d, role = role, group = group })
			end
		end
	end
	-- 2) recalage : boîte mesurée -> boîte attendue (bounds), même centre et même échelle
	local folder = Instance.new("Folder")
	folder.Name = "CarMesh"
	local count = 0
	for id, items in byCar do
		local info = (CarMeshKit :: any)[id]
		local lo = Vector3.new(math.huge, math.huge, math.huge)
		local hi = -lo
		for _, it in items do
			local a, b = partBox(it.part)
			lo, hi = lo:Min(a), hi:Max(b)
		end
		local want0, want1 = info.bounds[1] :: Vector3, info.bounds[2] :: Vector3
		local got, want = hi - lo, want1 - want0
		local scale = if got.Magnitude > 1e-3 then want.Magnitude / got.Magnitude else 1
		local gotC, wantC = (lo + hi) / 2, (want0 + want1) / 2
		local car = Instance.new("Model")
		car.Name = id
		for _, it in items do
			local p = it.part:Clone()
			local rel = IMPORT_FIX:VectorToWorldSpace(p.Position - gotC) * scale
			p.Size *= scale
			p.CFrame = CFrame.new(wantC + rel) * IMPORT_FIX.Rotation * p.CFrame.Rotation
			p.Name = it.role
			if it.group then
				p:SetAttribute("Anim", it.group) -- pièce animée par le client (CarAnimator)
			end
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = car
		end
		car.WorldPivot = CFrame.new()
		car.Parent = folder
		count += 1
	end
	folder.Parent = art
	if not source:IsDescendantOf(game) then
		source:Destroy()
	end
	print(string.format("[CarService] %d voitures maillées prêtes", count))
end

return CarService
