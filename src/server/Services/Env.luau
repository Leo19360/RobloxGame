--!strict
-- Éléments de décor de la map. Chaque élément vient du kit Blender (blender/props2.py, Art.ENV2_KIT)
-- quand il est chargé dans ServerStorage.EnvironmentAssets ; sinon il est construit en pièces simples.
-- Toutes les fonctions prennent un CFrame posé au sol (pivot = centre de la base de l'objet).

local CollectionService = game:GetService("CollectionService")
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared.Config.Art)

local Env = {}

local C = Color3.fromRGB
Env.random = Random.new(1234)

------------------------------------------------------------------ pièces
function Env.part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Color = color
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Pièce de décor : pas de collision ni de requête (sauf si demandé)
function Env.deco(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Env.part(parent, size, cf, color, material, { CanCollide = false, CanQuery = false, CanTouch = false })
	if shape then
		p.Shape = shape
	end
	-- Optimisation : les petits détails ne projettent pas d'ombre (invisible à l'œil, coûteux sur mobile)
	if math.max(size.X, size.Y, size.Z) < 2.5 then
		p.CastShadow = false
	end
	return p
end

-- Pose un tag CollectionService (utilisé par les contrôleurs clients : NightLight, NightGlow, Spin, Bob)
function Env.tag(inst: Instance, tag: string): Instance
	CollectionService:AddTag(inst, tag)
	return inst
end

-- Vitre éclairée la nuit : verre teinté le jour, néon la nuit (AmbienceController)
function Env.nightGlass(parent: Instance, size: Vector3, cf: CFrame, dayColor: Color3, nightColor: Color3?): Part
	local p = Env.deco(parent, size, cf, dayColor, Enum.Material.Glass)
	p.Transparency = 0.1
	p.Reflectance = 0.15
	if nightColor then
		p:SetAttribute("NightColor", nightColor)
	end
	Env.tag(p, "NightGlow")
	return p
end

-- Lumière qui ne s'allume que la nuit (économise les lumières dynamiques le jour)
function Env.nightLight(parent: Instance, className: string, color: Color3, range: number, brightness: number): Light
	local l = Instance.new(className) :: Light
	l.Color = color
	l.Brightness = brightness;
	(l :: any).Range = range
	l.Shadows = false
	l.Enabled = false
	l.Parent = parent
	Env.tag(l, "NightLight")
	return l
end

function Env.wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, collide: boolean?): WedgePart
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material or Enum.Material.SmoothPlastic
	w.CanCollide = collide == true
	w.CanQuery = collide == true
	w.CanTouch = false
	w.Parent = parent
	return w
end

function Env.model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

------------------------------------------------------------------ kit Blender
local kit: { [string]: MeshPart } = {}

function Env.loadKit()
	local folder = ServerStorage:FindFirstChild("EnvironmentAssets")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "EnvironmentAssets"
		folder.Parent = ServerStorage
	end
	if Art.ENV2_KIT == 0 then
		return
	end
	local ok, model = pcall(function()
		return InsertService:LoadAsset(Art.ENV2_KIT)
	end)
	if not ok or not model then
		warn("[Env] kit de décor non chargé :", model)
		return
	end
	for _, d in (model :: Instance):GetDescendants() do
		if d:IsA("MeshPart") then
			local name = string.match(d.Name, "^Env_[%w_]+")
			if name then
				d.Name = name
				d:SetAttribute("Offset", d.Position)
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				d.CFrame = CFrame.new(d.Position)
				d.Parent = folder
				kit[name] = d
			end
		end
	end
	;(model :: Instance):Destroy()
end

------------------------------------------------------------------ kit "Throw the Car" (blender/throwcar_kit.py)
-- Les MeshParts importées dans Studio sont rangées dans ServerStorage.ThrowCarKit (enregistré dans
-- la place). Chaque modèle Env_<Nom> peut avoir une partie lumineuse Env_<Nom>_Glow (passée en Neon).
local KitMeta = require(Shared.Config.KitMeta)
local tcKit: { [string]: MeshPart } = {}
local tcLoaded = false
local missingWarned: { [string]: boolean } = {}

local function loadThrowCarKit()
	if tcLoaded then
		return
	end
	tcLoaded = true
	local folder = ServerStorage:FindFirstChild("ThrowCarKit")
	if not folder then
		warn("[Env] ServerStorage.ThrowCarKit introuvable : importe assets/throwcar_kit.fbx (voir README)")
		return
	end
	for _, d in folder:GetDescendants() do
		if d:IsA("MeshPart") then
			tcKit[d.Name] = d
		end
	end
end

-- L'importeur 3D de Studio convertit un point Blender (x, y, z) en (-x, z, y) : l'avant du modèle
-- (-Y dans Blender) suit donc le -Z (LookVector) du CFrame donné. KitMeta (généré par le script
-- Blender) note les centres en (x, z, -y) : on les ramène dans le repère réel de l'import.
local function importedCenter(c: Vector3): Vector3
	return Vector3.new(-c.X, c.Y, -c.Z)
end

-- Pose le modèle Env_<name> du kit, base au sol en cf, mis à l'échelle. Renvoie un Model.
-- tint : recolore les MeshParts (multiplie la texture-palette). nil si le kit manque.
function Env.kit(parent: Instance, name: string, cf: CFrame, scale: number?, props: { collide: boolean?, tint: Color3?, shadow: boolean? }?): Model?
	loadThrowCarKit()
	local key = "Env_" .. name
	local src = tcKit[key]
	if not src then
		if not missingWarned[key] then
			missingWarned[key] = true
			warn("[Env] modèle absent du kit :", key)
		end
		return nil
	end
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = name
	for _, partName in { key, key .. "_Glow" } do
		local mesh = tcKit[partName]
		local meta = KitMeta[partName]
		if mesh and meta then
			local m = mesh:Clone()
			m.Size = meta.size * s
			m.CFrame = cf * CFrame.new(importedCenter(meta.center) * s)
			m.Anchored = true
			local collide = props and props.collide or false
			m.CanCollide = collide
			m.CanQuery = collide
			m.CanTouch = false
			if partName ~= key then
				m.Material = Enum.Material.Neon
				m.CastShadow = false
			elseif props and props.tint then
				m.Color = props.tint
			end
			if props and props.shadow == false then
				m.CastShadow = false
			end
			m.Parent = model
			if partName == key then
				model.PrimaryPart = m
			end
		end
	end
	model.WorldPivot = cf
	model.Parent = parent
	return model
end

function Env.hasThrowCarKit(): boolean
	loadThrowCarKit()
	return next(tcKit) ~= nil
end

-- Copie d'une pièce du kit, posée à cf (échelle uniforme). nil si le kit n'est pas chargé.
local function fromKit(parent: Instance, name: string, cf: CFrame, scale: number?, tint: Color3?): MeshPart?
	local src = kit["Env_" .. name]
	if not src then
		return nil
	end
	local s = scale or 1
	local m = src:Clone()
	local offset = (m:GetAttribute("Offset") :: Vector3?) or Vector3.zero
	m.Size *= s
	m.CFrame = cf * CFrame.new(offset * s)
	if tint then
		m.Color = tint
	end
	m.Parent = parent
	return m
end

function Env.hasKit(): boolean
	return next(kit) ~= nil
end

------------------------------------------------------------------ végétation
local LEAF = { C(92, 196, 60), C(110, 214, 70), C(76, 176, 52) }

function Env.tree(parent: Instance, cf: CFrame, scale: number?, kind: string?)
	local s = scale or 1
	local k = kind or "round"
	local kitName = ({ round = "TreeRound", pine = "TreePine", palm = "TreePalm", blossom = "TreeBlossom" })[k] or "TreeRound"
	if k == "round" and Env.random:NextNumber() < 0.5 then
		kitName = "TreeRound2"
	end
	if fromKit(parent, kitName, cf, s) then
		return
	end
	local trunk = C(122, 78, 44)
	if k == "pine" then
		-- Sapin : étages de branches en disques qui se rétrécissent
		Env.deco(parent, Vector3.new(1.3, 5, 1.3) * s, cf * CFrame.new(0, 2.5 * s, 0), trunk, Enum.Material.Wood)
		for i = 0, 4 do
			local r = (5 - i * 0.85) * s
			local y = (4 + i * 2.3) * s
			Env.deco(parent, Vector3.new(1.6 * s, r * 2, r * 2), cf * CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(i * 33), math.rad(90)), LEAF[3]:Lerp(C(40, 110, 60), 0.4 + i * 0.05), Enum.Material.Grass, Enum.PartType.Cylinder)
			Env.deco(parent, Vector3.new(0.8 * s, r * 1.5, r * 1.5), cf * CFrame.new(0, y + 1 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), C(52, 122, 66), Enum.Material.Grass, Enum.PartType.Cylinder)
		end
		Env.deco(parent, Vector3.new(1.4, 2.6, 1.4) * s, cf * CFrame.new(0, 15.6 * s, 0), C(60, 130, 70), Enum.Material.Grass)
	elseif k == "palm" then
		for i = 0, 5 do
			Env.deco(parent, Vector3.new(1.3, 2.2, 1.3) * s, cf * CFrame.new(i * 0.25 * s, (1 + i * 2) * s, 0), if i % 2 == 0 then trunk else C(150, 100, 60))
		end
		local top = cf * CFrame.new(1.5 * s, 12.6 * s, 0)
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			Env.deco(parent, Vector3.new(6.5, 0.3, 1.8) * s, top * CFrame.Angles(0, a, 0) * CFrame.new(3 * s, -0.7 * s, 0) * CFrame.Angles(0, 0, math.rad(-22)), LEAF[1 + i % 2])
		end
	else
		-- Feuillu : tronc évasé, deux branches, houppier fait de plusieurs volumes de verts différents
		local rng = Env.random
		Env.deco(parent, Vector3.new(1.7, 7.5, 1.7) * s, cf * CFrame.new(0, 3.75 * s, 0), trunk, Enum.Material.Wood)
		Env.deco(parent, Vector3.new(2.6, 1.2, 2.6) * s, cf * CFrame.new(0, 0.6 * s, 0) * CFrame.Angles(0, math.rad(45), 0), trunk:Lerp(Color3.new(0, 0, 0), 0.15), Enum.Material.Wood)
		Env.deco(parent, Vector3.new(0.8, 4, 0.8) * s, cf * CFrame.new(1.2 * s, 7 * s, 0) * CFrame.Angles(0, 0, math.rad(-35)), trunk, Enum.Material.Wood)
		Env.deco(parent, Vector3.new(0.8, 4, 0.8) * s, cf * CFrame.new(-1 * s, 7.4 * s, 0.6 * s) * CFrame.Angles(math.rad(20), 0, math.rad(30)), trunk, Enum.Material.Wood)
		local base = if k == "blossom" then C(255, 156, 204) else LEAF[rng:NextInteger(1, 3)]
		local blobs = {
			{ Vector3.new(0, 10, 0), 8.5 },
			{ Vector3.new(2.8, 9, 1.6), 6 },
			{ Vector3.new(-2.8, 9.4, -1.2), 6.2 },
			{ Vector3.new(0.6, 12.4, -1.8), 5.4 },
			{ Vector3.new(-1.2, 8.2, 2.8), 5 },
		}
		for i, b in blobs do
			local shade = if i == 1 then base else base:Lerp(if i % 2 == 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), rng:NextNumber(0.06, 0.16))
			Env.deco(parent, Vector3.new(b[2], b[2] * 0.86, b[2]) * s, cf * CFrame.new(b[1] * s), shade, Enum.Material.Grass, Enum.PartType.Ball)
		end
	end
end

function Env.bush(parent: Instance, cf: CFrame, scale: number?, color: Color3?)
	local s = scale or 1
	if not color and fromKit(parent, "Bush", cf, s) then
		return
	end
	local c = color or LEAF[Env.random:NextInteger(1, 3)]
	Env.deco(parent, Vector3.new(5, 3.6, 4.4) * s, cf * CFrame.new(0, 1.6 * s, 0), c, nil, Enum.PartType.Ball)
	Env.deco(parent, Vector3.new(3, 2.6, 3) * s, cf * CFrame.new(1.8 * s, 1.2 * s, 0.8 * s), c:Lerp(Color3.new(1, 1, 1), 0.12), nil, Enum.PartType.Ball)
end

function Env.hedge(parent: Instance, cf: CFrame, length: number)
	Env.deco(parent, Vector3.new(length, 3, 3), cf * CFrame.new(0, 1.5, 0), C(70, 160, 70))
end

function Env.rock(parent: Instance, cf: CFrame, scale: number?)
	local s = scale or 1
	if fromKit(parent, "Rock", cf, s) then
		return
	end
	Env.deco(parent, Vector3.new(4.6, 2.6, 3.6) * s, cf * CFrame.new(0, 1 * s, 0) * CFrame.Angles(0, Env.random:NextNumber() * 3, 0.15), C(150, 150, 162))
	Env.deco(parent, Vector3.new(2.4, 1.6, 2) * s, cf * CFrame.new(1.8 * s, 0.6 * s, 0.6 * s) * CFrame.Angles(0.2, 0.7, 0), C(190, 190, 200))
end

function Env.flowers(parent: Instance, cf: CFrame)
	local colors = { C(255, 90, 120), C(255, 220, 70), C(255, 255, 255), C(180, 110, 255) }
	for i = 1, 5 do
		local o = Vector3.new(Env.random:NextNumber(-2.5, 2.5), 0, Env.random:NextNumber(-2.5, 2.5))
		Env.deco(parent, Vector3.new(0.25, 1, 0.25), cf * CFrame.new(o + Vector3.new(0, 0.5, 0)), LEAF[3])
		Env.deco(parent, Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(o + Vector3.new(0, 1.1, 0)), colors[1 + (i % #colors)], nil, Enum.PartType.Ball)
	end
end

------------------------------------------------------------------ mobilier urbain
function Env.lamp(parent: Instance, cf: CFrame, lightColor: Color3?, brightness: number?)
	local light = lightColor or C(255, 225, 160)
	local head: BasePart
	local m = fromKit(parent, "Lamp", cf)
	if m then
		head = Env.deco(parent, Vector3.new(1.0, 0.25, 0.8), cf * CFrame.new(-1.9, 12.75, 0), light, Enum.Material.Neon)
	else
		-- Lampadaire en blocs : socle, fût, bague, potence, lanterne
		Env.deco(parent, Vector3.new(2.2, 1, 2.2), cf * CFrame.new(0, 0.5, 0), C(45, 48, 58))
		Env.deco(parent, Vector3.new(1.4, 1.4, 1.4), cf * CFrame.new(0, 1.7, 0), C(60, 64, 76))
		Env.deco(parent, Vector3.new(0.9, 12, 0.9), cf * CFrame.new(0, 8, 0), C(45, 48, 58))
		Env.deco(parent, Vector3.new(1.2, 0.6, 1.2), cf * CFrame.new(0, 11, 0), C(255, 200, 60))
		Env.deco(parent, Vector3.new(3.4, 0.6, 0.7), cf * CFrame.new(-1.3, 13.9, 0), C(45, 48, 58))
		Env.deco(parent, Vector3.new(2, 1.2, 1.6), cf * CFrame.new(-2.4, 13.3, 0), C(45, 48, 58))
		head = Env.deco(parent, Vector3.new(1.6, 0.4, 1.2), cf * CFrame.new(-2.4, 12.55, 0), light, Enum.Material.Neon)
	end
	-- Verre du luminaire : éteint le jour, néon la nuit
	head.Material = Enum.Material.Glass
	head.Color = C(236, 232, 220)
	head:SetAttribute("NightColor", light)
	Env.tag(head, "NightGlow")
	local pl = Env.nightLight(head, "SpotLight", light, 24, (brightness or 1.5) * 1.4) :: SpotLight
	pl.Face = Enum.NormalId.Bottom
	pl.Angle = 115
end

-- Barrière blanche et rouge de longueur quelconque (le long de l'axe X local).
function Env.barrier(parent: Instance, cf: CFrame, length: number)
	local n = math.max(1, math.floor(length / 8 + 0.5))
	if Env.hasKit() then
		for i = 1, n do
			fromKit(parent, "Barrier", cf * CFrame.new(-length / 2 + (i - 0.5) * length / n, 0, 0))
		end
		return
	end
	Env.deco(parent, Vector3.new(length, 0.5, 0.3), cf * CFrame.new(0, 2.6, 0), C(245, 245, 245))
	Env.deco(parent, Vector3.new(length, 0.5, 0.3), cf * CFrame.new(0, 1.3, 0), C(226, 60, 60))
	for i = 0, n do
		local x = -length / 2 + i * length / n
		Env.deco(parent, Vector3.new(0.5, 3.2, 0.5), cf * CFrame.new(x, 1.6, 0), C(245, 245, 245))
		Env.deco(parent, Vector3.new(0.6, 0.25, 0.6), cf * CFrame.new(x, 3.3, 0), C(226, 60, 60))
	end
end

function Env.bench(parent: Instance, cf: CFrame)
	if fromKit(parent, "Bench", cf) then
		return
	end
	for _, x in { -1.8, 1.8 } do
		Env.deco(parent, Vector3.new(0.3, 1.6, 1.4), cf * CFrame.new(x, 0.8, 0), C(45, 48, 58))
	end
	Env.deco(parent, Vector3.new(4.6, 0.25, 1.5), cf * CFrame.new(0, 1.6, 0), C(168, 108, 60))
	Env.deco(parent, Vector3.new(4.6, 1.1, 0.25), cf * CFrame.new(0, 2.4, 0.7), C(168, 108, 60))
end

function Env.cone(parent: Instance, cf: CFrame)
	if fromKit(parent, "Cone", cf) then
		return
	end
	Env.deco(parent, Vector3.new(1.6, 0.2, 1.6), cf * CFrame.new(0, 0.1, 0), C(226, 60, 60))
	Env.deco(parent, Vector3.new(1.0, 1.8, 1.0), cf * CFrame.new(0, 1.1, 0), C(255, 110, 40))
	Env.deco(parent, Vector3.new(1.05, 0.35, 1.05), cf * CFrame.new(0, 1.2, 0), C(255, 255, 255))
end

function Env.tires(parent: Instance, cf: CFrame)
	if fromKit(parent, "Tires", cf) then
		return
	end
	for i, o in { Vector3.new(0, 0, 0), Vector3.new(2.3, 0, 0.3), Vector3.new(1.1, 0, 1.9) } do
		for k = 0, (if i == 1 then 2 else 1) do
			Env.deco(parent, Vector3.new(0.85, 2.2, 2.2), cf * CFrame.new(o + Vector3.new(0, 0.45 + k * 0.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), C(42, 42, 48), nil, Enum.PartType.Cylinder)
		end
	end
end

function Env.flag(parent: Instance, cf: CFrame)
	if fromKit(parent, "Flag", cf) then
		return
	end
	Env.deco(parent, Vector3.new(0.3, 10, 0.3), cf * CFrame.new(0, 5, 0), C(45, 48, 58))
	for i = 0, 3 do
		for j = 0, 2 do
			Env.deco(parent, Vector3.new(0.8, 0.8, 0.12), cf * CFrame.new(0.5 + i * 0.8, 9.3 - j * 0.8, 0), if (i + j) % 2 == 0 then C(255, 255, 255) else C(30, 30, 36))
		end
	end
end

function Env.crystal(parent: Instance, cf: CFrame, scale: number?, color: Color3?)
	local s = scale or 1
	local c = color or C(180, 110, 255)
	if not color and fromKit(parent, "Crystal", cf, s) then
		return
	end
	local rng = Env.random
	local first: BasePart? = nil
	for i = 0, 4 do
		local h = if i == 0 then 9 else rng:NextNumber(3, 6.5)
		local a = i / 5 * math.pi * 2
		local r = if i == 0 then 0 else rng:NextNumber(1.2, 2.2)
		local tilt = CFrame.Angles(rng:NextNumber(-0.35, 0.35), 0, rng:NextNumber(-0.35, 0.35))
		local base = cf * CFrame.new(math.cos(a) * r * s, 0, math.sin(a) * r * s) * tilt
		local w = (if i == 0 then 2.4 else 1.5) * s
		local p = Env.deco(parent, Vector3.new(w, h * s, w), base * CFrame.new(0, h * s / 2, 0) * CFrame.Angles(0, math.rad(45), 0), c, Enum.Material.Neon)
		p.Transparency = 0.15
		first = first or p
	end
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 16 * s
	light.Brightness = 1.5
	light.Parent = first
end

function Env.fountain(parent: Instance, cf: CFrame, scale: number?)
	local s = scale or 1
	if fromKit(parent, "Fountain", cf, s) then
		return
	end
	Env.part(parent, Vector3.new(1.2, 12.5, 12.5) * s, cf * CFrame.new(0, 0.6 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), C(200, 200, 212), nil, { Shape = Enum.PartType.Cylinder })
	Env.deco(parent, Vector3.new(0.2, 10.4, 10.4) * s, cf * CFrame.new(0, 1.25 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), C(80, 200, 255), Enum.Material.Glass, Enum.PartType.Cylinder)
	Env.deco(parent, Vector3.new(1.8, 3, 1.8) * s, cf * CFrame.new(0, 2.5 * s, 0), C(200, 200, 212))
	Env.deco(parent, Vector3.new(0.6, 5, 5) * s, cf * CFrame.new(0, 4.1 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), C(255, 213, 74), Enum.Material.Metal, Enum.PartType.Cylinder)
	Env.deco(parent, Vector3.new(1.6, 2.6, 1.6) * s, cf * CFrame.new(0, 5.4 * s, 0), C(80, 230, 255), Enum.Material.Neon, Enum.PartType.Ball)
end

------------------------------------------------------------------ grands éléments
-- Bâtiment de ville (16 x 16 au sol), hauteur variable, façade teintée.
function Env.building(parent: Instance, cf: CFrame, height: number, color: Color3, windowColor: Color3?)
	local win = windowColor or C(150, 220, 255)
	local scale = height / 24
	if Env.hasKit() then
		local m = fromKit(parent, "Building_Paint", cf * CFrame.new(0, 0, 0), 1, color)
		if m then
			m.Size = Vector3.new(m.Size.X, m.Size.Y * scale, m.Size.Z)
			m.CFrame = cf * CFrame.new(0, m.Size.Y / 2, 0)
			local t = fromKit(parent, "Building_Trim", cf, 1)
			if t then
				t.Size = Vector3.new(t.Size.X, t.Size.Y * scale, t.Size.Z)
				t.CFrame = cf * CFrame.new(0, t.Size.Y / 2, 0)
			end
			return
		end
	end
	Env.detailedBuilding(parent, cf, height, color, windowColor)
end

-- Bâtiment détaillé (16 x 16 au sol). La façade avant (-Z local) donne sur la route :
-- socle, vitrine et auvent au rez-de-chaussée, fenêtres encadrées avec appuis, bandeaux d'étage,
-- pilastres d'angle, corniche, acrotère et équipements de toit. Les vitres s'allument la nuit.
-- windowColor donné = style néon (façade sombre, liserés lumineux, enseigne verticale).
local SHOP_COLORS = { C(226, 70, 70), C(60, 140, 220), C(70, 170, 110), C(240, 180, 50), C(150, 90, 200) }
local WARM_WINDOWS = { C(255, 214, 150), C(255, 196, 120), C(255, 232, 186) }

function Env.detailedBuilding(parent: Instance, cf: CFrame, height: number, color: Color3, windowColor: Color3?)
	local rng = Env.random
	local model = Env.model(parent, "Building")
	local neon = windowColor ~= nil
	local trim = if neon then C(30, 28, 44) else color:Lerp(Color3.new(1, 1, 1), 0.45)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.35)
	local wall = if neon then Enum.Material.Concrete elseif rng:NextNumber() < 0.55 then Enum.Material.Brick else Enum.Material.Plaster
	local W = 16
	local floorH = 5.4
	local groundH = 6.5

	-- Volume principal et socle
	Env.part(model, Vector3.new(W, height, W), cf * CFrame.new(0, height / 2, 0), color, wall)
	Env.deco(model, Vector3.new(W + 0.8, 1.2, W + 0.8), cf * CFrame.new(0, 0.6, 0), C(120, 116, 112), Enum.Material.Concrete)
	-- Pilastres d'angle
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Env.deco(model, Vector3.new(1.3, height, 1.3), cf * CFrame.new(x * (W / 2 - 0.25), height / 2, z * (W / 2 - 0.25)), trim, Enum.Material.Concrete)
		end
	end

	-- Rez-de-chaussée : vitrine, porte, auvent rayé ou enseigne
	local front = cf * CFrame.new(0, 0, -W / 2)
	local shop = SHOP_COLORS[rng:NextInteger(1, #SHOP_COLORS)]
	Env.deco(model, Vector3.new(W - 2, groundH - 1.5, 0.4), front * CFrame.new(0, (groundH - 1.5) / 2 + 1.2, -0.1), C(40, 40, 46), Enum.Material.Metal)
	Env.nightGlass(model, Vector3.new(W - 7, groundH - 3, 0.2), front * CFrame.new(-1.6, (groundH - 3) / 2 + 1.7, -0.35), C(150, 190, 210), WARM_WINDOWS[1])
	Env.deco(model, Vector3.new(3, 4.4, 0.3), front * CFrame.new(W / 2 - 3.4, 3.4, -0.35), C(70, 52, 40), Enum.Material.Wood)
	Env.deco(model, Vector3.new(0.3, 0.3, 0.3), front * CFrame.new(W / 2 - 2.4, 3.2, -0.55), C(230, 200, 120), Enum.Material.Metal)
	if neon then
		local sign = Env.deco(model, Vector3.new(W - 3, 1.4, 0.3), front * CFrame.new(0, groundH + 0.2, -0.4), windowColor :: Color3, Enum.Material.Neon)
		sign.Name = "ShopSign"
	else
		-- Auvent : bandes alternées inclinées
		local stripes = 6
		for i = 0, stripes - 1 do
			local x = -(W - 4) / 2 + (i + 0.5) * (W - 4) / stripes
			Env.deco(model, Vector3.new((W - 4) / stripes, 0.2, 3), front * CFrame.new(x, groundH - 0.4, -1.4) * CFrame.Angles(math.rad(-18), 0, 0), if i % 2 == 0 then shop else C(245, 242, 232), Enum.Material.Fabric)
		end
		Env.deco(model, Vector3.new(W - 4, 0.6, 0.2), front * CFrame.new(0, groundH - 0.95, -2.85), shop, Enum.Material.Fabric)
	end
	-- Bandeau au-dessus du rez-de-chaussée
	Env.deco(model, Vector3.new(W + 0.6, 0.7, W + 0.6), cf * CFrame.new(0, groundH + 1.2, 0), trim, Enum.Material.Concrete)

	-- Étages : 3 fenêtres en façade, 2 sur chaque côté
	local floors = math.max(1, math.floor((height - groundH - 2.5) / floorH))
	local winColor = if neon then C(40, 44, 70) else C(120, 150, 170)
	for f = 0, floors - 1 do
		local y = groundH + 2.2 + f * floorH + floorH / 2
		for i = -1, 1 do
			local wcf = front * CFrame.new(i * 4.6, y, 0)
			Env.deco(model, Vector3.new(3, 3.6, 0.3), wcf * CFrame.new(0, 0, -0.1), if neon then C(20, 20, 30) else dark, Enum.Material.Concrete)
			local lit = if neon then windowColor :: Color3 else WARM_WINDOWS[rng:NextInteger(1, #WARM_WINDOWS)]
			if rng:NextNumber() < 0.75 then
				Env.nightGlass(model, Vector3.new(2.4, 3, 0.2), wcf * CFrame.new(0, 0, -0.3), winColor, lit)
			else
				Env.deco(model, Vector3.new(2.4, 3, 0.2), wcf * CFrame.new(0, 0, -0.3), winColor, Enum.Material.Glass).Transparency = 0.1
			end
			Env.deco(model, Vector3.new(0.2, 3, 0.25), wcf * CFrame.new(0, 0, -0.4), if neon then C(20, 20, 30) else trim, Enum.Material.Concrete)
			Env.deco(model, Vector3.new(3.4, 0.35, 0.8), wcf * CFrame.new(0, -1.95, -0.4), trim, Enum.Material.Concrete)
			-- Quelques balcons ou jardinières pour casser la répétition
			if not neon and f % 2 == 1 and i ~= 0 and rng:NextNumber() < 0.5 then
				Env.deco(model, Vector3.new(3.2, 0.9, 0.9), wcf * CFrame.new(0, -1.4, -0.9), C(120, 80, 50), Enum.Material.Wood)
				Env.deco(model, Vector3.new(3, 0.6, 0.7), wcf * CFrame.new(0, -0.8, -0.9), C(90, 170, 70), Enum.Material.Grass)
			end
		end
		for _, side in { -1, 1 } do
			for _, z in { -3.6, 3.6 } do
				local wcf = cf * CFrame.new(side * W / 2, y, z) * CFrame.Angles(0, side * math.pi / 2, 0)
				Env.nightGlass(model, Vector3.new(2.4, 3, 0.2), wcf * CFrame.new(0, 0, 0.15), winColor, if neon then windowColor else WARM_WINDOWS[2])
			end
		end
		-- Bandeau d'étage
		if f < floors - 1 then
			Env.deco(model, Vector3.new(W + 0.3, 0.35, W + 0.3), cf * CFrame.new(0, y + floorH / 2, 0), trim, Enum.Material.Concrete)
		end
	end

	-- Corniche, acrotère et toit
	Env.deco(model, Vector3.new(W + 1.6, 0.9, W + 1.6), cf * CFrame.new(0, height + 0.45, 0), trim, Enum.Material.Concrete)
	Env.deco(model, Vector3.new(W + 0.4, 1.4, 0.6), cf * CFrame.new(0, height + 1.6, -W / 2 + 0.1), color, wall)
	Env.deco(model, Vector3.new(W + 0.4, 1.4, 0.6), cf * CFrame.new(0, height + 1.6, W / 2 - 0.1), color, wall)
	Env.deco(model, Vector3.new(0.6, 1.4, W - 0.8), cf * CFrame.new(-W / 2 + 0.1, height + 1.6, 0), color, wall)
	Env.deco(model, Vector3.new(0.6, 1.4, W - 0.8), cf * CFrame.new(W / 2 - 0.1, height + 1.6, 0), color, wall)
	local roof = rng:NextInteger(1, 3)
	if roof == 1 then
		-- Château d'eau
		local base = cf * CFrame.new(3, height + 1, 3)
		for _, o in { Vector3.new(-1.6, 0, -1.6), Vector3.new(1.6, 0, -1.6), Vector3.new(-1.6, 0, 1.6), Vector3.new(1.6, 0, 1.6) } do
			Env.deco(model, Vector3.new(0.4, 4, 0.4), base * CFrame.new(o + Vector3.new(0, 2, 0)), C(70, 60, 54), Enum.Material.Metal)
		end
		Env.deco(model, Vector3.new(5, 5, 5), base * CFrame.new(0, 6.2, 0) * CFrame.Angles(0, 0, math.rad(90)), C(150, 110, 76), Enum.Material.WoodPlanks, Enum.PartType.Cylinder).Size = Vector3.new(5, 5, 5)
		Env.wedge(model, Vector3.new(5.2, 1.6, 2.6), base * CFrame.new(0, 9.5, -1.3), C(80, 70, 66), Enum.Material.Metal)
		Env.wedge(model, Vector3.new(5.2, 1.6, 2.6), base * CFrame.new(0, 9.5, 1.3) * CFrame.Angles(0, math.pi, 0), C(80, 70, 66), Enum.Material.Metal)
	elseif roof == 2 then
		-- Climatiseurs et gaine
		for i = 0, 2 do
			local u = cf * CFrame.new(-4 + i * 3.6, height + 1.9, 2.5)
			Env.deco(model, Vector3.new(2.8, 2, 2.8), u, C(190, 192, 196), Enum.Material.Metal)
			Env.deco(model, Vector3.new(2, 0.2, 2), u * CFrame.new(0, 1.05, 0), C(60, 62, 66), Enum.Material.DiamondPlate)
		end
		Env.deco(model, Vector3.new(1.2, 1.2, 8), cf * CFrame.new(4.5, height + 1.6, -1), C(170, 172, 176), Enum.Material.Metal)
	else
		-- Antenne et local technique
		Env.deco(model, Vector3.new(5, 3, 4), cf * CFrame.new(-3, height + 2.5, -2), color:Lerp(Color3.new(1, 1, 1), 0.2), wall)
		Env.deco(model, Vector3.new(0.3, 9, 0.3), cf * CFrame.new(3, height + 5.5, 3), C(60, 60, 66), Enum.Material.Metal)
		local tip = Env.deco(model, Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(3, height + 10.2, 3), C(255, 60, 60), Enum.Material.Neon, Enum.PartType.Ball)
		tip.Name = "AviationLight"
	end
	if neon then
		-- Liserés néon verticaux et enseigne en drapeau
		for _, x in { -1, 1 } do
			Env.deco(model, Vector3.new(0.3, height - groundH, 0.3), cf * CFrame.new(x * (W / 2 + 0.45), groundH + (height - groundH) / 2, -W / 2 - 0.45), windowColor :: Color3, Enum.Material.Neon)
		end
		local blade = Env.deco(model, Vector3.new(0.5, math.min(14, height * 0.45), 3), cf * CFrame.new(W / 2 + 1.6, groundH + 4 + math.min(14, height * 0.45) / 2, -W / 2 + 2), C(24, 22, 36), Enum.Material.Metal)
		Env.deco(model, Vector3.new(0.6, blade.Size.Y - 0.8, 2.4), blade.CFrame, windowColor :: Color3, Enum.Material.Neon).Transparency = 0.2
		Env.deco(model, Vector3.new(W + 1.7, 0.3, 0.3), cf * CFrame.new(0, height + 0.95, -W / 2 - 0.85), windowColor :: Color3, Enum.Material.Neon)
	end
	return model
end

-- Arche de zone : 64 studs de passage, 26 de haut, panneau avec le nom de la zone.
function Env.arch(parent: Instance, cf: CFrame, color: Color3, title: string, subtitle: string)
	local model = Env.model(parent, "Arch")
	local trimColor = C(255, 213, 74)
	local signPart: BasePart
	local used = Env.hasKit() and fromKit(model, "Arch_Paint", cf, 1, color)
	if used then
		fromKit(model, "Arch_Trim", cf, 1)
		signPart = Env.deco(model, Vector3.new(24, 4.2, 4.2), cf * CFrame.new(0, 31.5, 0), C(42, 42, 48))
	else
		for _, x in { -34, 34 } do
			Env.part(model, Vector3.new(5, 26, 5), cf * CFrame.new(x, 13, 0), color)
			Env.part(model, Vector3.new(7, 2, 7), cf * CFrame.new(x, 1, 0), color:Lerp(Color3.new(0, 0, 0), 0.2))
			Env.deco(model, Vector3.new(5.6, 0.6, 5.6), cf * CFrame.new(x, 26.4, 0), trimColor, Enum.Material.Metal)
			Env.deco(model, Vector3.new(0.6, 22, 0.3), cf * CFrame.new(x, 13, -2.6), color:Lerp(Color3.new(1, 1, 1), 0.5), Enum.Material.Neon)
			Env.deco(model, Vector3.new(3.2, 3.2, 3.2), cf * CFrame.new(x, 35, 0), trimColor, Enum.Material.Neon, Enum.PartType.Ball)
			Env.deco(model, Vector3.new(1, 6, 1), cf * CFrame.new(x, 31, 0), trimColor, Enum.Material.Metal)
		end
		Env.part(model, Vector3.new(74, 4, 5), cf * CFrame.new(0, 27.5, 0), color)
		Env.deco(model, Vector3.new(72, 0.5, 0.3), cf * CFrame.new(0, 27.5, -2.65), color:Lerp(Color3.new(1, 1, 1), 0.5), Enum.Material.Neon)
		Env.part(model, Vector3.new(28, 5.5, 3.6), cf * CFrame.new(0, 32, 0), color)
		signPart = Env.deco(model, Vector3.new(25, 4.4, 4.0), cf * CFrame.new(0, 32, 0), C(42, 42, 48))
	end
	-- Texte des deux côtés
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.CanvasSize = Vector2.new(500, 90)
		gui.LightInfluence = 0
		gui.Brightness = 1.6
		gui.Parent = signPart
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0.66, 0)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = title
		t.TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.45)
		t.Parent = gui
		local sub = t:Clone()
		sub.Position = UDim2.fromScale(0, 0.64)
		sub.Size = UDim2.new(1, 0, 0.32, 0)
		sub.Text = subtitle
		sub.TextColor3 = Color3.new(1, 1, 1)
		sub.Font = Enum.Font.GothamBold
		sub.Parent = gui
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 40
	light.Brightness = 2
	light.Parent = signPart
	return model
end

-- Panneau en bois/métal sur deux poteaux, avec texte.
function Env.sign(parent: Instance, cf: CFrame, text: string, color: Color3?, width: number?)
	local w = width or 14
	local board = Env.part(parent, Vector3.new(w, 4, 0.6), cf * CFrame.new(0, 6, 0), color or C(52, 56, 70), nil, { CanCollide = false })
	for _, x in { -w / 2 + 1, w / 2 - 1 } do
		Env.deco(parent, Vector3.new(0.5, 6, 0.5), cf * CFrame.new(x, 3, 0.1), C(45, 48, 58))
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.CanvasSize = Vector2.new(w * 30, 120)
		gui.LightInfluence = 0.3
		gui.Parent = board
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Parent = t
	end
	return board
end

-- Dessous rocheux d'une île en Terrain : couches qui se rétrécissent, bords irréguliers, pointes
-- de roche qui pendent. Le Terrain donne des formes organiques et des matériaux texturés
-- (Ground, Rock, Slate, Basalt) qu'aucun empilement de Parts ne peut égaler.
local terrainReady = false
local function prepareTerrain()
	if terrainReady then
		return
	end
	terrainReady = true
	local T = workspace.Terrain
	T:SetMaterialColor(Enum.Material.Ground, C(122, 90, 62))
	T:SetMaterialColor(Enum.Material.Rock, C(132, 120, 110))
	T:SetMaterialColor(Enum.Material.Slate, C(104, 98, 100))
	T:SetMaterialColor(Enum.Material.Basalt, C(72, 68, 76))
	T:SetMaterialColor(Enum.Material.LeafyGrass, C(96, 168, 64))
	T:SetMaterialColor(Enum.Material.Grass, C(104, 182, 70))
	T:SetMaterialColor(Enum.Material.Mud, C(96, 74, 56))
end

local function underside(cf: CFrame, sizeX: number, sizeZ: number, depth: number)
	prepareTerrain()
	local T = workspace.Terrain
	local rng = Env.random
	local layers = math.clamp(math.floor(depth / 8), 4, 8)
	local h = depth / layers
	for i = 0, layers - 1 do
		local t = (i + 0.5) / layers
		local f = 1 - 0.8 * t ^ 1.25
		local w, l = sizeX * f, sizeZ * f
		local y = -4.5 - (i + 0.5) * h
		local material = if i == 0 then Enum.Material.Ground
			elseif t < 0.45 then Enum.Material.Rock
			elseif t < 0.8 then Enum.Material.Slate
			else Enum.Material.Basalt
		T:FillBlock(cf * CFrame.new(0, y, 0), Vector3.new(w, h + 2, l), material)
		-- Bords irréguliers : blocs de roche autour du périmètre de la couche
		local perimeter = 2 * (w + l)
		local n = math.clamp(math.floor(perimeter / 30), 4, 32)
		for k = 1, n do
			local u = ((k - 1) + rng:NextNumber(0.1, 0.9)) / n * perimeter
			local px, pz
			if u < w then
				px, pz = -w / 2 + u, -l / 2
			elseif u < w + l then
				px, pz = w / 2, -l / 2 + (u - w)
			elseif u < 2 * w + l then
				px, pz = w / 2 - (u - w - l), l / 2
			else
				px, pz = -w / 2, l / 2 - (u - 2 * w - l)
			end
			local r = rng:NextNumber(5, 11) * (1 - t * 0.35)
			local by = math.min(y + rng:NextNumber(-h / 2, h / 2), -4.6 - r)
			T:FillBall((cf * CFrame.new(px, by, pz)).Position, r, material)
		end
	end
	-- Pointes de roche sous l'île (silhouette d'île flottante)
	local spikes = math.clamp(math.floor(sizeX * sizeZ / 3000), 2, 9)
	local bottom = -4.5 - depth
	for _ = 1, spikes do
		local p = cf * CFrame.new(rng:NextNumber(-0.18, 0.18) * sizeX, bottom, rng:NextNumber(-0.18, 0.18) * sizeZ)
		local r = rng:NextNumber(5, 9)
		T:FillBall(p.Position, r, Enum.Material.Basalt)
		T:FillBall((p * CFrame.new(0, -r * 0.9, 0)).Position, r * 0.6, Enum.Material.Basalt)
		T:FillBall((p * CFrame.new(0, -r * 1.6, 0)).Position, r * 0.32, Enum.Material.Basalt)
	end
	-- Lisière d'herbe et de terre juste sous le bord du sol
	T:FillBlock(cf * CFrame.new(0, -5, 0), Vector3.new(sizeX + 2, 2, sizeZ + 2), Enum.Material.LeafyGrass)
end

-- Île flottante orientée : sol plat (dessus à y = 0 dans le repère cf) et dessous rocheux.
function Env.islandAt(parent: Instance, cf: CFrame, sizeX: number, sizeZ: number, topColor: Color3, depth: number?, material: Enum.Material?)
	local d = depth or math.clamp(math.min(sizeX, sizeZ) * 0.45, 20, 70)
	local floor = Env.part(parent, Vector3.new(sizeX, 4, sizeZ), cf * CFrame.new(0, -2, 0), topColor, material or Enum.Material.Grass)
	floor.Name = "Floor"
	local u = kit.Env_Island
	if u then
		local m = u:Clone()
		m.Size = Vector3.new(sizeX * 1.02, d, sizeZ * 1.02)
		m.CFrame = cf * CFrame.new(0, -5 - d / 2, 0)
		m.Parent = parent
		return floor
	end
	underside(cf, sizeX, sizeZ, d)
	return floor
end

-- Île alignée sur les axes du monde (forme historique de l'API).
function Env.island(parent: Instance, center: Vector3, sizeX: number, sizeZ: number, topColor: Color3, depth: number?, material: Enum.Material?)
	return Env.islandAt(parent, CFrame.new(center), sizeX, sizeZ, topColor, depth, material)
end

-- Passerelle en bois entre deux points (même hauteur), avec rambardes.
function Env.bridge(parent: Instance, a: Vector3, b: Vector3, width: number?)
	local w = width or 14
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = flat.Magnitude
	if len < 1 then
		return
	end
	local cf = CFrame.lookAt((a + b) / 2, (a + b) / 2 + flat)
	local deck = Env.part(parent, Vector3.new(w, 1.2, len), cf * CFrame.new(0, -0.6, 0), C(176, 122, 74), Enum.Material.WoodPlanks)
	deck.Name = "Bridge"
	for _, x in { -w / 2 + 0.4, w / 2 - 0.4 } do
		Env.part(parent, Vector3.new(0.4, 0.4, len), cf * CFrame.new(x, 3, 0), C(120, 78, 44), Enum.Material.Wood)
		local posts = math.floor(len / 10)
		for i = 0, posts do
			Env.deco(parent, Vector3.new(0.7, 3.4, 0.7), cf * CFrame.new(x, 1.5, -len / 2 + i * len / math.max(posts, 1)), C(120, 78, 44), Enum.Material.Wood)
		end
	end
	-- Rambardes invisibles pour ne pas tomber
	for _, x in { -w / 2 - 0.5, w / 2 + 0.5 } do
		Env.part(parent, Vector3.new(1, 8, len), cf * CFrame.new(x, 3, 0), C(0, 0, 0), nil, { Transparency = 1, CanQuery = false })
	end
end

------------------------------------------------------------------ props thématiques (phase 2)
-- Tous posés au sol (pivot = centre de la base), -Z local = face avant.

-- Clôture en bois de longueur quelconque le long de l'axe X local
function Env.fence(parent: Instance, cf: CFrame, length: number, color: Color3?)
	local wood = color or C(156, 112, 70)
	local n = math.max(1, math.floor(length / 6 + 0.5))
	for i = 0, n do
		local x = -length / 2 + i * length / n
		Env.deco(parent, Vector3.new(0.6, 3.6, 0.6), cf * CFrame.new(x, 1.8, 0), wood:Lerp(Color3.new(0, 0, 0), 0.12), Enum.Material.Wood)
		Env.deco(parent, Vector3.new(0.8, 0.4, 0.8), cf * CFrame.new(x, 3.7, 0) * CFrame.Angles(0, math.rad(45), 0), wood, Enum.Material.Wood)
	end
	for _, y in { 1.4, 2.8 } do
		Env.deco(parent, Vector3.new(length, 0.5, 0.25), cf * CFrame.new(0, y, 0.1), wood, Enum.Material.WoodPlanks)
	end
end

function Env.haybale(parent: Instance, cf: CFrame)
	local hay = C(222, 186, 96)
	Env.part(parent, Vector3.new(4, 3.6, 3.6), cf * CFrame.new(0, 1.8, 0) * CFrame.Angles(0, 0, 0), hay, Enum.Material.Fabric, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	for _, x in { -1.2, 1.2 } do
		Env.deco(parent, Vector3.new(0.2, 3.7, 3.7), cf * CFrame.new(x, 1.8, 0), C(176, 132, 64), Enum.Material.Fabric, Enum.PartType.Cylinder)
	end
end

-- Moulin à vent : tour conique en pierre, toit, porte, ailes qui tournent (tag Spin)
function Env.windmill(parent: Instance, cf: CFrame)
	local model = Env.model(parent, "Windmill")
	local stone = C(214, 204, 188)
	for i = 0, 5 do
		local w = 12 - i * 1.1
		Env.part(model, Vector3.new(w, 4.2, w), cf * CFrame.new(0, 2.1 + i * 4, 0) * CFrame.Angles(0, math.rad(i * 7.5), 0), stone:Lerp(C(190, 176, 160), i % 2 * 0.4), Enum.Material.Cobblestone)
	end
	local top = cf * CFrame.new(0, 24.2, 0)
	Env.deco(model, Vector3.new(7.8, 1, 7.8), top, C(110, 74, 50), Enum.Material.WoodPlanks)
	for k = 0, 3 do
		Env.wedge(model, Vector3.new(7.6, 5, 3.8), top * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 3, -1.9), C(170, 66, 52), Enum.Material.Slate)
	end
	Env.deco(model, Vector3.new(3.4, 5, 0.6), cf * CFrame.new(0, 2.5, -6.1), C(96, 62, 40), Enum.Material.Wood)
	Env.deco(model, Vector3.new(4.2, 0.6, 1.2), cf * CFrame.new(0, 5.3, -6.3), C(120, 80, 54), Enum.Material.Wood)
	for _, y in { 10, 17 } do
		local win = Env.nightGlass(model, Vector3.new(1.6, 2.2, 0.3), cf * CFrame.new(0, y, -5.4 + (y - 10) * 0.12), C(60, 70, 80), C(255, 200, 120))
		win.Name = "Window"
	end
	-- Ailes : un Model séparé dont le pivot est le moyeu, animé par le client
	local hubCf = cf * CFrame.new(0, 22, -5.6)
	local blades = Env.model(model, "Blades")
	Env.deco(blades, Vector3.new(1.6, 1.6, 1.6), hubCf, C(70, 50, 36), Enum.Material.Wood, Enum.PartType.Ball)
	for k = 0, 3 do
		local arm = hubCf * CFrame.Angles(0, 0, k * math.pi / 2)
		Env.deco(blades, Vector3.new(0.6, 15, 0.5), arm * CFrame.new(0, 7.8, 0), C(96, 66, 44), Enum.Material.Wood)
		Env.deco(blades, Vector3.new(3.2, 11, 0.15), arm * CFrame.new(1.8, 9, -0.1), C(240, 232, 214), Enum.Material.Fabric)
		for j = 0, 3 do
			Env.deco(blades, Vector3.new(3.4, 0.15, 0.25), arm * CFrame.new(1.8, 4 + j * 3.3, -0.2), C(96, 66, 44), Enum.Material.Wood)
		end
	end
	blades.WorldPivot = hubCf
	blades:SetAttribute("SpinSpeed", 24)
	blades:SetAttribute("SpinAxis", "Z")
	Env.tag(blades, "Spin")
	return model
end

-- Arrêt de bus vitré avec banc et panneau
function Env.busStop(parent: Instance, cf: CFrame)
	local model = Env.model(parent, "BusStop")
	local frame = C(52, 58, 70)
	for _, x in { -4.6, 4.6 } do
		Env.deco(model, Vector3.new(0.4, 7, 0.4), cf * CFrame.new(x, 3.5, 1.4), frame, Enum.Material.Metal)
		Env.deco(model, Vector3.new(0.4, 7, 0.4), cf * CFrame.new(x, 3.5, -1.2), frame, Enum.Material.Metal)
	end
	Env.deco(model, Vector3.new(10, 0.4, 3.6), cf * CFrame.new(0, 7.1, 0.1), frame, Enum.Material.Metal)
	local back = Env.deco(model, Vector3.new(9, 5.6, 0.2), cf * CFrame.new(0, 3.6, 1.4), C(180, 220, 240), Enum.Material.Glass)
	back.Transparency = 0.55
	local ad = Env.nightGlass(model, Vector3.new(0.2, 5, 3), cf * CFrame.new(-4.6, 3.6, 0.1), C(255, 160, 60), C(255, 190, 110))
	ad.Name = "AdPanel"
	Env.deco(model, Vector3.new(6, 0.3, 1.2), cf * CFrame.new(0.6, 1.7, 0.6), C(170, 120, 70), Enum.Material.Wood)
	Env.deco(model, Vector3.new(0.3, 1.7, 1), cf * CFrame.new(-2, 0.85, 0.6), frame, Enum.Material.Metal)
	Env.deco(model, Vector3.new(0.3, 1.7, 1), cf * CFrame.new(3.2, 0.85, 0.6), frame, Enum.Material.Metal)
	Env.nightLight(Env.deco(model, Vector3.new(8, 0.15, 0.5), cf * CFrame.new(0, 6.85, 0), C(240, 240, 230), Enum.Material.SmoothPlastic), "PointLight", C(255, 236, 200), 12, 1)
	return model
end

-- Feu tricolore (côté route, le mât penche au-dessus de la chaussée vers +X local)
function Env.trafficLight(parent: Instance, cf: CFrame)
	local metal = C(48, 52, 60)
	Env.deco(parent, Vector3.new(0.5, 11, 0.5), cf * CFrame.new(0, 5.5, 0), metal, Enum.Material.Metal)
	Env.deco(parent, Vector3.new(7, 0.4, 0.4), cf * CFrame.new(3.5, 10.6, 0), metal, Enum.Material.Metal)
	local box = cf * CFrame.new(6.2, 9, 0)
	Env.deco(parent, Vector3.new(1.4, 3.8, 1.2), box, C(30, 32, 38), Enum.Material.Metal)
	for i, color in { C(255, 60, 50), C(255, 190, 40), C(60, 230, 110) } do
		local lamp = Env.deco(parent, Vector3.new(0.2, 0.9, 0.9), box * CFrame.new(0, 1.25 - (i - 1) * 1.25, -0.62) * CFrame.Angles(0, math.rad(90), 0), color, if i == 3 then Enum.Material.Neon else Enum.Material.Glass, Enum.PartType.Cylinder)
		lamp.Name = "Lamp" .. i
	end
end

function Env.hydrant(parent: Instance, cf: CFrame)
	local red = C(206, 46, 40)
	Env.deco(parent, Vector3.new(1.2, 2, 1.2), cf * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)), red, Enum.Material.Metal, Enum.PartType.Cylinder).Size = Vector3.new(2, 1.2, 1.2)
	Env.deco(parent, Vector3.new(1, 1, 1), cf * CFrame.new(0, 2.1, 0), red, Enum.Material.Metal, Enum.PartType.Ball)
	Env.deco(parent, Vector3.new(1.8, 0.5, 0.5), cf * CFrame.new(0, 1.4, 0), C(230, 220, 200), Enum.Material.Metal)
end

-- Panneau publicitaire géant sur pylône, texte lumineux (style néon la nuit)
function Env.billboard(parent: Instance, cf: CFrame, width: number, height: number, text: string, color: Color3, sub: string?)
	local model = Env.model(parent, "Billboard")
	local metal = C(40, 40, 52)
	local poleH = 14
	for _, x in { -width / 4, width / 4 } do
		Env.part(model, Vector3.new(1.2, poleH, 1.2), cf * CFrame.new(x, poleH / 2, 0.6), metal, Enum.Material.Metal)
	end
	Env.deco(model, Vector3.new(width * 0.8, 0.6, 0.6), cf * CFrame.new(0, poleH * 0.6, 0.6), metal, Enum.Material.Metal)
	local board = Env.deco(model, Vector3.new(width, height, 0.8), cf * CFrame.new(0, poleH + height / 2, 0), C(18, 16, 28), Enum.Material.Metal)
	board.Name = "Board"
	-- Cadre néon
	for _, y in { -height / 2, height / 2 } do
		Env.deco(model, Vector3.new(width + 0.6, 0.4, 0.4), cf * CFrame.new(0, poleH + height / 2 + y, -0.5), color, Enum.Material.Neon)
	end
	for _, x in { -width / 2, width / 2 } do
		Env.deco(model, Vector3.new(0.4, height + 0.6, 0.4), cf * CFrame.new(x, poleH + height / 2, -0.5), color, Enum.Material.Neon)
	end
	-- Passerelle d'entretien
	Env.deco(model, Vector3.new(width, 0.3, 1.8), cf * CFrame.new(0, poleH - 0.2, -0.6), C(60, 60, 70), Enum.Material.DiamondPlate)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(width * 24, height * 24)
	gui.LightInfluence = 0
	gui.Brightness = 2.2
	gui.Parent = board
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, if sub then 0.66 else 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3)
	t.Parent = gui
	if sub then
		local u = t:Clone()
		u.Position = UDim2.fromScale(0, 0.66)
		u.Size = UDim2.fromScale(1, 0.3)
		u.Font = Enum.Font.GothamBold
		u.Text = sub
		u.TextColor3 = Color3.new(1, 1, 1)
		u.Parent = gui
	end
	local glow = Env.nightLight(board, "SurfaceLight", color, 18, 1.2) :: SurfaceLight
	glow.Face = Enum.NormalId.Front
	glow.Angle = 70
	return model
end

-- Pylône d'éclairage de stade (4 projecteurs qui s'allument la nuit), orienté vers -Z local
function Env.floodlight(parent: Instance, cf: CFrame, height: number?)
	local h = height or 34
	local model = Env.model(parent, "Floodlight")
	local metal = C(150, 154, 162)
	Env.part(model, Vector3.new(2.4, 1, 2.4), cf * CFrame.new(0, 0.5, 0), C(110, 110, 116), Enum.Material.Concrete)
	-- Treillis : 4 montants et des entretoises
	for _, x in { -0.7, 0.7 } do
		for _, z in { -0.7, 0.7 } do
			Env.deco(model, Vector3.new(0.3, h, 0.3), cf * CFrame.new(x, h / 2, z), metal, Enum.Material.Metal)
		end
	end
	for y = 4, h - 4, 5 do
		Env.deco(model, Vector3.new(1.7, 0.2, 0.2), cf * CFrame.new(0, y, -0.7) * CFrame.Angles(0, 0, math.rad(35)), metal, Enum.Material.Metal)
		Env.deco(model, Vector3.new(0.2, 0.2, 1.7), cf * CFrame.new(0.7, y + 2.5, 0) * CFrame.Angles(math.rad(35), 0, 0), metal, Enum.Material.Metal)
	end
	local head = cf * CFrame.new(0, h + 2, -0.4)
	Env.deco(model, Vector3.new(8, 5.4, 0.5), head * CFrame.new(0, 0, 0.6), C(60, 62, 70), Enum.Material.Metal)
	for i = 0, 3 do
		local x = -2.6 + (i % 2) * 5.2
		local y = if i < 2 then 1.3 else -1.3
		local lens = Env.nightGlass(model, Vector3.new(2.2, 2.2, 0.4), head * CFrame.new(x, y, 0) * CFrame.Angles(math.rad(-18), 0, 0), C(200, 204, 210), C(255, 250, 236))
		if i == 0 then
			local spot = Env.nightLight(lens, "SpotLight", C(255, 246, 228), 60, 3) :: SpotLight
			spot.Face = Enum.NormalId.Front
			spot.Angle = 70
		end
	end
	return model
end

-- Garage des stands : box ouvert avec rideau, enseigne, outils
function Env.pitGarage(parent: Instance, cf: CFrame, color: Color3, label: string)
	local model = Env.model(parent, "PitGarage")
	local wall = C(226, 228, 232)
	Env.part(model, Vector3.new(14, 9, 0.8), cf * CFrame.new(0, 4.5, 6), wall, Enum.Material.Concrete)
	for _, x in { -7, 7 } do
		Env.part(model, Vector3.new(0.8, 9, 12), cf * CFrame.new(x, 4.5, 0), wall, Enum.Material.Concrete)
	end
	Env.part(model, Vector3.new(15.6, 1, 13.4), cf * CFrame.new(0, 9.5, 0), C(60, 64, 74), Enum.Material.Metal)
	Env.deco(model, Vector3.new(15.6, 2.2, 0.4), cf * CFrame.new(0, 8.6, -6.2), color, Enum.Material.SmoothPlastic)
	Env.deco(model, Vector3.new(13.2, 0.25, 11.6), cf * CFrame.new(0, 0.15, 0), C(70, 72, 80), Enum.Material.DiamondPlate)
	-- Rideau métallique à moitié levé
	for i = 0, 4 do
		Env.deco(model, Vector3.new(13, 0.45, 0.2), cf * CFrame.new(0, 7.8 - i * 0.5, -5.9), C(150, 154, 160), Enum.Material.CorrodedMetal)
	end
	-- Établi, pneus, caisse à outils
	Env.deco(model, Vector3.new(5, 0.4, 2), cf * CFrame.new(-3.6, 3, 4.6), C(120, 84, 56), Enum.Material.Wood)
	Env.deco(model, Vector3.new(0.3, 3, 1.8), cf * CFrame.new(-5.8, 1.5, 4.6), C(60, 62, 70), Enum.Material.Metal)
	Env.deco(model, Vector3.new(0.3, 3, 1.8), cf * CFrame.new(-1.4, 1.5, 4.6), C(60, 62, 70), Enum.Material.Metal)
	Env.deco(model, Vector3.new(2, 2.4, 1.4), cf * CFrame.new(4.4, 1.2, 4.8), C(210, 40, 40), Enum.Material.Metal)
	Env.tires(model, cf * CFrame.new(3.8, 0, -2))
	local lamp = Env.deco(model, Vector3.new(8, 0.2, 0.6), cf * CFrame.new(0, 8.85, 0), C(240, 240, 236), Enum.Material.Neon)
	local l = Instance.new("SurfaceLight")
	l.Face = Enum.NormalId.Bottom
	l.Range = 12
	l.Brightness = 1.5
	l.Color = C(240, 246, 255)
	l.Parent = lamp
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(400, 60)
	gui.LightInfluence = 0.2
	gui.Parent = model:FindFirstChildWhichIsA("Part") and (model:GetChildren()[4] :: Instance) or model
	local bandPart = nil :: BasePart?
	for _, c in model:GetChildren() do
		if c:IsA("BasePart") and c.Color == color then
			bandPart = c
		end
	end
	gui.Parent = bandPart
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = label
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = gui
	return model
end

-- Tableau d'affichage géant sur deux pieds
function Env.scoreboard(parent: Instance, cf: CFrame, text: string, color: Color3)
	local model = Env.model(parent, "Scoreboard")
	for _, x in { -8, 8 } do
		Env.part(model, Vector3.new(1.6, 16, 1.6), cf * CFrame.new(x, 8, 0), C(60, 62, 72), Enum.Material.Metal)
	end
	local board = Env.deco(model, Vector3.new(22, 9, 1.2), cf * CFrame.new(0, 20, 0), C(16, 16, 22), Enum.Material.Metal)
	Env.deco(model, Vector3.new(22.6, 0.6, 1.4), cf * CFrame.new(0, 24.8, 0), color, Enum.Material.Neon)
	Env.deco(model, Vector3.new(22.6, 0.6, 1.4), cf * CFrame.new(0, 15.2, 0), color, Enum.Material.Neon)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(520, 210)
	gui.LightInfluence = 0
	gui.Brightness = 1.8
	gui.Parent = board
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Arcade
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = C(255, 214, 90)
	t.Parent = gui
	return model
end

-- Socle de statue en marbre avec plaque (la statue elle-même est posée par l'appelant)
function Env.pedestal(parent: Instance, cf: CFrame, width: number, length: number, title: string): CFrame
	local model = Env.model(parent, "Pedestal")
	local marble = C(240, 236, 228)
	local gold = C(232, 186, 72)
	Env.part(model, Vector3.new(width + 6, 1, length + 6), cf * CFrame.new(0, 0.5, 0), C(200, 196, 188), Enum.Material.Marble)
	Env.part(model, Vector3.new(width + 3, 1.2, length + 3), cf * CFrame.new(0, 1.6, 0), marble, Enum.Material.Marble)
	Env.part(model, Vector3.new(width + 1, 4, length + 1), cf * CFrame.new(0, 4.2, 0), marble, Enum.Material.Marble)
	Env.deco(model, Vector3.new(width + 1.8, 0.5, length + 1.8), cf * CFrame.new(0, 6.45, 0), gold, Enum.Material.Metal)
	local plate = Env.deco(model, Vector3.new(width * 0.7, 1.6, 0.2), cf * CFrame.new(0, 4.2, -(length + 1) / 2 - 0.1), gold, Enum.Material.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(300, 60)
	gui.Parent = plate
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Antique
	t.TextScaled = true
	t.Text = title
	t.TextColor3 = C(70, 50, 20)
	t.Parent = gui
	-- Projecteurs au sol vers la statue (la nuit)
	for _, x in { -1, 1 } do
		local spot = Env.deco(model, Vector3.new(1, 0.8, 1), cf * CFrame.new(x * (width / 2 + 2.4), 1.4, -(length + 3) / 2), C(40, 40, 44), Enum.Material.Metal)
		local l = Env.nightLight(spot, "SpotLight", C(255, 220, 160), 24, 2.5) :: SpotLight
		l.Face = Enum.NormalId.Top
		l.Angle = 50
	end
	return cf * CFrame.new(0, 6.7, 0)
end

-- Façade de villa de luxe : colonnes, fronton, grandes baies, toit plat avec jardin
function Env.villa(parent: Instance, cf: CFrame)
	local model = Env.model(parent, "Villa")
	local white = C(246, 242, 232)
	local stone = C(214, 206, 190)
	Env.part(model, Vector3.new(30, 1.4, 18), cf * CFrame.new(0, 0.7, 0), stone, Enum.Material.Limestone)
	Env.part(model, Vector3.new(28, 12, 14), cf * CFrame.new(0, 7.4, 1.6), white, Enum.Material.Plaster)
	Env.part(model, Vector3.new(16, 7, 10), cf * CFrame.new(6, 16.9, 3), white, Enum.Material.Plaster)
	Env.deco(model, Vector3.new(30, 1, 16), cf * CFrame.new(0, 13.9, 1.6), stone, Enum.Material.Limestone)
	Env.deco(model, Vector3.new(18, 0.8, 12), cf * CFrame.new(6, 20.8, 3), stone, Enum.Material.Limestone)
	-- Portique à colonnes et fronton
	for i = 0, 3 do
		local x = -9 + i * 6
		Env.part(model, Vector3.new(11, 1.6, 1.6), cf * CFrame.new(x, 7.4, -7) * CFrame.Angles(0, 0, math.rad(90)), white, Enum.Material.Marble, { Shape = Enum.PartType.Cylinder })
		Env.deco(model, Vector3.new(2.2, 0.6, 2.2), cf * CFrame.new(x, 1.7, -7), stone, Enum.Material.Marble)
		Env.deco(model, Vector3.new(2.2, 0.6, 2.2), cf * CFrame.new(x, 13.1, -7), stone, Enum.Material.Marble)
	end
	Env.wedge(model, Vector3.new(1.2, 4, 11), cf * CFrame.new(-5.5, 15.4, -7) * CFrame.Angles(0, math.rad(90), 0), white, Enum.Material.Marble)
	Env.wedge(model, Vector3.new(1.2, 4, 11), cf * CFrame.new(5.5, 15.4, -7) * CFrame.Angles(0, math.rad(-90), 0), white, Enum.Material.Marble)
	-- Grandes baies vitrées (éclairées la nuit)
	for _, x in { -9, 3, 9 } do
		Env.nightGlass(model, Vector3.new(4, 8, 0.3), cf * CFrame.new(x, 6.2, -5.5), C(120, 150, 160), C(255, 220, 160))
	end
	Env.deco(model, Vector3.new(4, 7, 0.4), cf * CFrame.new(-3, 5, -5.5), C(90, 60, 40), Enum.Material.Wood)
	Env.nightGlass(model, Vector3.new(12, 4.6, 0.3), cf * CFrame.new(6, 16.9, -2.1), C(120, 150, 160), C(255, 226, 170))
	-- Jardin de toit et garde-corps en verre
	Env.deco(model, Vector3.new(10, 0.6, 12), cf * CFrame.new(-8, 14.7, 1.6), C(96, 170, 76), Enum.Material.Grass)
	local rail = Env.deco(model, Vector3.new(30, 2.2, 0.2), cf * CFrame.new(0, 15.5, -6.3), C(200, 230, 240), Enum.Material.Glass)
	rail.Transparency = 0.6
	-- Escalier d'entrée
	for i = 0, 2 do
		Env.deco(model, Vector3.new(8, 0.5, 1.2), cf * CFrame.new(-3, 0.25 + i * 0.5, -10 + i * 1.2), stone, Enum.Material.Marble)
	end
	for _, x in { -14, 14 } do
		Env.deco(model, Vector3.new(2.4, 2.4, 2.4), cf * CFrame.new(x, 2.6, -8), C(214, 206, 190), Enum.Material.Marble)
		Env.deco(model, Vector3.new(2.8, 2.8, 2.8), cf * CFrame.new(x, 4.8, -8), C(70, 140, 70), Enum.Material.Grass, Enum.PartType.Ball)
	end
	return model
end

-- Rocher flottant (secret, ciel) : flotte doucement (tag Bob)
function Env.floatingRock(parent: Instance, cf: CFrame, scale: number?, crystalColor: Color3?)
	local s = scale or 1
	local rng = Env.random
	local model = Env.model(parent, "FloatingRock")
	Env.deco(model, Vector3.new(7, 3, 6) * s, cf * CFrame.Angles(0, rng:NextNumber() * 6, 0), C(86, 72, 104), Enum.Material.Slate)
	Env.deco(model, Vector3.new(4.6, 3, 4) * s, cf * CFrame.new(0, -2.4 * s, 0) * CFrame.Angles(0.2, 0.8, 0.1), C(70, 58, 88), Enum.Material.Slate)
	Env.deco(model, Vector3.new(2, 2.4, 2) * s, cf * CFrame.new(0.4 * s, -4.4 * s, 0) * CFrame.Angles(0.3, 0.2, 0.4), C(60, 50, 76), Enum.Material.Slate)
	Env.deco(model, Vector3.new(6.6, 0.6, 5.6) * s, cf * CFrame.new(0, 1.7 * s, 0), C(72, 120, 96), Enum.Material.LeafyGrass)
	if crystalColor then
		local c = Env.deco(model, Vector3.new(1.2, 3.6, 1.2) * s, cf * CFrame.new(1.4 * s, 3.4 * s, 0.6 * s) * CFrame.Angles(0.2, 0.7, 0.15), crystalColor, Enum.Material.Neon)
		c.Transparency = 0.15
	end
	model.WorldPivot = cf
	model:SetAttribute("BobHeight", 1.6 * s)
	model:SetAttribute("BobSpeed", rng:NextNumber(0.12, 0.22))
	Env.tag(model, "Bob")
	return model
end

-- Volume de brume colorée (particules lentes et larges)
function Env.mist(parent: Instance, cf: CFrame, size: Vector3, color: Color3, rate: number?)
	local box = Env.deco(parent, size, cf, color, Enum.Material.SmoothPlastic)
	box.Transparency = 1
	box.Name = "Mist"
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.35
	e.LightInfluence = 0.6
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.82), NumberSequenceKeypoint.new(0.7, 0.86), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new(10, 18)
	e.Lifetime = NumberRange.new(8, 12)
	e.Speed = NumberRange.new(0.3, 1)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-6, 6)
	e.Rate = rate or 3
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = box
	return box
end

-- Obélisque gravé (Faille secrète)
function Env.obelisk(parent: Instance, cf: CFrame, color: Color3)
	local model = Env.model(parent, "Obelisk")
	local stone = C(46, 38, 62)
	Env.part(model, Vector3.new(6, 1.4, 6), cf * CFrame.new(0, 0.7, 0), stone, Enum.Material.Basalt)
	Env.part(model, Vector3.new(3.4, 16, 3.4), cf * CFrame.new(0, 9.4, 0), stone, Enum.Material.Basalt)
	Env.wedge(model, Vector3.new(3.4, 2.4, 1.7), cf * CFrame.new(0, 18.6, -0.85), stone, Enum.Material.Basalt)
	Env.wedge(model, Vector3.new(3.4, 2.4, 1.7), cf * CFrame.new(0, 18.6, 0.85) * CFrame.Angles(0, math.pi, 0), stone, Enum.Material.Basalt)
	for i = 0, 4 do
		Env.deco(model, Vector3.new(0.3, 1.2, 1.6), cf * CFrame.new(-1.75, 4 + i * 2.6, 0), color, Enum.Material.Neon)
		Env.deco(model, Vector3.new(0.3, 1.2, 1.6), cf * CFrame.new(1.75, 5.3 + i * 2.6, 0), color, Enum.Material.Neon)
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 18
	light.Brightness = 1.4
	light.Parent = model:FindFirstChildWhichIsA("BasePart")
	return model
end

-- Jardinière en pierre avec fleurs
function Env.planter(parent: Instance, cf: CFrame, length: number)
	Env.part(parent, Vector3.new(length, 1.6, 3), cf * CFrame.new(0, 0.8, 0), C(196, 186, 170), Enum.Material.Limestone)
	Env.deco(parent, Vector3.new(length - 0.6, 0.3, 2.4), cf * CFrame.new(0, 1.55, 0), C(92, 66, 46), Enum.Material.Ground)
	local n = math.floor(length / 2.2)
	local colors = { C(255, 96, 130), C(255, 214, 80), C(250, 250, 250), C(190, 120, 255) }
	for i = 0, n - 1 do
		local x = -length / 2 + 1.2 + i * (length - 2.4) / math.max(n - 1, 1)
		Env.deco(parent, Vector3.new(1.6, 1.2, 1.6), cf * CFrame.new(x, 2.2, 0), LEAF[1 + i % 3], Enum.Material.Grass, Enum.PartType.Ball)
		Env.deco(parent, Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(x + 0.3, 2.8, -0.3), colors[1 + i % #colors], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
end

-- Pavillon d'exposition : plateau tournant sous un toit porté par quatre colonnes
function Env.showroom(parent: Instance, cf: CFrame, accent: Color3): CFrame
	local model = Env.model(parent, "Showroom")
	local white = C(240, 240, 244)
	Env.part(model, Vector3.new(26, 1, 22), cf * CFrame.new(0, 0.5, 0), C(70, 72, 82), Enum.Material.Granite)
	Env.part(model, Vector3.new(24, 0.4, 20), cf * CFrame.new(0, 1.2, 0), C(222, 222, 228), Enum.Material.Marble)
	for _, x in { -11, 11 } do
		for _, z in { -9, 9 } do
			Env.part(model, Vector3.new(1.4, 12, 1.4), cf * CFrame.new(x, 7.4, z), white, Enum.Material.Metal)
		end
	end
	Env.part(model, Vector3.new(27, 1.2, 23), cf * CFrame.new(0, 14, 0), white, Enum.Material.SmoothPlastic)
	Env.deco(model, Vector3.new(27.2, 0.5, 23.2), cf * CFrame.new(0, 13.3, 0), accent, Enum.Material.Neon)
	-- Plateau tournant
	Env.deco(model, Vector3.new(0.8, 16, 16), cf * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0, math.rad(90)), C(30, 30, 36), Enum.Material.Metal, Enum.PartType.Cylinder)
	Env.deco(model, Vector3.new(0.9, 16.6, 16.6), cf * CFrame.new(0, 1.55, 0) * CFrame.Angles(0, 0, math.rad(90)), accent, Enum.Material.Neon, Enum.PartType.Cylinder)
	-- Spots sous le toit
	for _, x in { -6, 6 } do
		local can = Env.deco(model, Vector3.new(1.2, 1, 1.2), cf * CFrame.new(x, 12.9, -2), C(30, 30, 34), Enum.Material.Metal)
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Bottom
		l.Range = 18
		l.Angle = 55
		l.Brightness = 2
		l.Color = C(255, 244, 230)
		l.Parent = can
	end
	-- Cordons de sécurité
	for _, x in { -9, -3, 3, 9 } do
		Env.deco(model, Vector3.new(0.4, 2.6, 0.4), cf * CFrame.new(x, 2.7, -10.4), C(212, 170, 60), Enum.Material.Metal)
	end
	Env.deco(model, Vector3.new(18, 0.25, 0.25), cf * CFrame.new(0, 3.4, -10.4), C(170, 30, 40), Enum.Material.Fabric)
	return cf * CFrame.new(0, 2.05, 0)
end

return Env
