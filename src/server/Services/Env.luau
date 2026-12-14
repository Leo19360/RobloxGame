--!strict
-- Éléments de décor de la map. Chaque élément vient du kit Blender (blender/props2.py, Art.ENV2_KIT)
-- quand il est chargé dans ServerStorage.EnvironmentAssets ; sinon il est construit en pièces simples.
-- Toutes les fonctions prennent un CFrame posé au sol (pivot = centre de la base de l'objet).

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
	return p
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
		Env.deco(parent, Vector3.new(1.2, 4, 1.2) * s, cf * CFrame.new(0, 2 * s, 0), trunk)
		for i, r in { 4.4, 3.4, 2.4 } do
			Env.deco(parent, Vector3.new(r * 2, 3.2, r * 2) * s, cf * CFrame.new(0, (2.5 + i * 2.6) * s, 0) * CFrame.Angles(0, math.rad(45 * i), 0), LEAF[3], nil)
		end
		Env.deco(parent, Vector3.new(1.6, 1.6, 1.6) * s, cf * CFrame.new(0, 12 * s, 0), LEAF[1], nil, Enum.PartType.Ball)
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
		Env.deco(parent, Vector3.new(1.6, 7, 1.6) * s, cf * CFrame.new(0, 3.5 * s, 0), trunk)
		local leaf = if k == "blossom" then C(255, 150, 200) else LEAF[Env.random:NextInteger(1, 3)]
		Env.deco(parent, Vector3.new(9, 7.5, 9) * s, cf * CFrame.new(0, 9 * s, 0), leaf, nil, Enum.PartType.Ball)
		Env.deco(parent, Vector3.new(5.5, 5, 5.5) * s, cf * CFrame.new(2.4 * s, 11 * s, 1.4 * s), if k == "blossom" then C(255, 235, 245) else LEAF[1], nil, Enum.PartType.Ball)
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
		Env.deco(parent, Vector3.new(1.6, 0.6, 1.6), cf * CFrame.new(0, 0.3, 0), C(45, 48, 58))
		Env.deco(parent, Vector3.new(0.5, 13.6, 0.5), cf * CFrame.new(0, 7, 0), C(45, 48, 58))
		Env.deco(parent, Vector3.new(2.6, 0.4, 0.5), cf * CFrame.new(-0.9, 13.7, 0), C(45, 48, 58))
		Env.deco(parent, Vector3.new(1.4, 0.6, 1.1), cf * CFrame.new(-1.9, 13.3, 0), C(45, 48, 58))
		head = Env.deco(parent, Vector3.new(1.1, 0.25, 0.9), cf * CFrame.new(-1.9, 12.9, 0), light, Enum.Material.Neon)
	end
	local pl = Instance.new("SpotLight")
	pl.Face = Enum.NormalId.Bottom
	pl.Angle = 110
	pl.Range = 22
	pl.Brightness = brightness or 1.5
	pl.Color = light
	pl.Parent = head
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
	Env.part(parent, Vector3.new(16, height, 16), cf * CFrame.new(0, height / 2, 0), color)
	Env.deco(parent, Vector3.new(17, 1, 17), cf * CFrame.new(0, height + 0.5, 0), color:Lerp(Color3.new(1, 1, 1), 0.25))
	local floors = math.max(1, math.floor((height - 3) / 5.4))
	for f = 0, floors - 1 do
		local y = 4 + f * 5.4
		Env.deco(parent, Vector3.new(14, 2.8, 0.2), cf * CFrame.new(0, y, -8.05), win, Enum.Material.Neon).Transparency = 0.35
		Env.deco(parent, Vector3.new(14, 2.8, 0.2), cf * CFrame.new(0, y, 8.05), win, Enum.Material.Neon).Transparency = 0.35
		Env.deco(parent, Vector3.new(0.2, 2.8, 14), cf * CFrame.new(-8.05, y, 0), win, Enum.Material.Neon).Transparency = 0.35
		Env.deco(parent, Vector3.new(0.2, 2.8, 14), cf * CFrame.new(8.05, y, 0), win, Enum.Material.Neon).Transparency = 0.35
	end
	Env.deco(parent, Vector3.new(4, 3.6, 0.3), cf * CFrame.new(0, 1.8, -8.1), C(42, 42, 48))
	Env.deco(parent, Vector3.new(5.5, 0.3, 1.4), cf * CFrame.new(0, 4, -8.6), C(226, 60, 60))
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

-- Île flottante : sol plat (dessus à y = top) et dessous en roche qui se rétrécit.
function Env.island(parent: Instance, center: Vector3, sizeX: number, sizeZ: number, topColor: Color3, depth: number?, material: Enum.Material?)
	local d = depth or math.clamp(math.min(sizeX, sizeZ) * 0.45, 20, 70)
	local floor = Env.part(parent, Vector3.new(sizeX, 4, sizeZ), CFrame.new(center + Vector3.new(0, -2, 0)), topColor, material or Enum.Material.Grass)
	floor.Name = "Floor"
	local lip = Env.part(parent, Vector3.new(sizeX + 1, 2.2, sizeZ + 1), CFrame.new(center + Vector3.new(0, -4.9, 0)), C(110, 190, 70), Enum.Material.Grass, { CanCollide = false, CanQuery = false })
	lip.Name = "GrassLip"
	local u = kit.Env_Island
	if u then
		local m = u:Clone()
		m.Size = Vector3.new(sizeX * 1.02, d, sizeZ * 1.02)
		m.CFrame = CFrame.new(center + Vector3.new(0, -5 - d / 2, 0))
		m.Parent = parent
		return floor
	end
	local layers = 5
	local rock = { C(150, 100, 60), C(132, 86, 50), C(118, 76, 44), C(104, 92, 86), C(90, 82, 80) }
	for i = 1, layers do
		local f = 1 - i / (layers + 1)
		local h = d / layers
		local y = -6 - (i - 0.5) * h
		local jitter = Vector3.new(Env.random:NextNumber(-2, 2), 0, Env.random:NextNumber(-2, 2)) * i
		Env.deco(parent, Vector3.new(sizeX * f, h + 0.5, sizeZ * f), CFrame.new(center + Vector3.new(0, y, 0) + jitter), rock[i], Enum.Material.Slate)
	end
	return floor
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

return Env
