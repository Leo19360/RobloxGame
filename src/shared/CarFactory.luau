--!strict
-- Fabrique les modèles de voiture à partir de CarConfig.
-- 00) Voitures low-poly (blender/carmesh.py) si le kit est chargé dans ReplicatedStorage.ArtKit.CarMesh.<id> :
--     un MeshPart par rôle (peinture, vitres, pneus, néons...), couleurs et matériaux lus dans Config.CarMeshKit.
-- 0) La collection (CarConfig.kit) : modèle en pièces studs décrit dans Shared.CarModels.<id>
--    (généré par blender/carkit.py, le même assemblage que les rendus Blender).
-- 1) Maillages Blender (blender/cars2.py) s'ils sont chargés dans ReplicatedStorage.ArtKit.Cars2 :
--    <model>_Body (carrosserie, teintée par CarConfig.paint) et <model>_Trim (vitres, roues, phares).
-- 2) Sinon, une silhouette en pièces simples selon CarConfig.class.
-- Pivot au sol, au centre de la voiture, l'avant vers -Z. Un modèle = 1 PrimaryPart "Root".

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Config = script.Parent:WaitForChild("Config")
local CarConfig = require(Config.CarConfig)
local RarityConfig = require(Config.RarityConfig)
local CarMeshKit = require(Config.CarMeshKitAll)
local CarFinish = require(script.Parent.CarFinish)
local CarTuning = require(script.Parent.CarTuning)

local CarFactory = {}

local DARK = Color3.fromRGB(28, 30, 40)
local GLASS = Color3.fromRGB(30, 36, 48)
local TYRE = Color3.fromRGB(34, 34, 38)
local RIM = Color3.fromRGB(200, 204, 212)

type Shape = { h: number, clear: number, cab: number, cabH: number, cabOff: number, wheel: number, slope: number }

-- h : hauteur de caisse, clear : garde au sol, cab : part de la longueur occupée par l'habitacle,
-- cabOff : décalage de l'habitacle vers l'arrière (+), wheel : rayon des roues, slope : capot incliné
local SHAPES: { [string]: Shape } = {
	city = { h = 1.6, clear = 0.55, cab = 0.55, cabH = 1.8, cabOff = 0.3, wheel = 0.85, slope = 0.5 },
	hatch = { h = 1.6, clear = 0.55, cab = 0.5, cabH = 1.6, cabOff = 0.6, wheel = 0.9, slope = 0.6 },
	sedan = { h = 1.5, clear = 0.5, cab = 0.42, cabH = 1.45, cabOff = 0.2, wheel = 0.9, slope = 0.7 },
	wagon = { h = 1.6, clear = 0.55, cab = 0.58, cabH = 1.55, cabOff = 0.9, wheel = 0.95, slope = 0.6 },
	suv = { h = 2.0, clear = 0.95, cab = 0.55, cabH = 1.9, cabOff = 0.5, wheel = 1.2, slope = 0.5 },
	pickup = { h = 2.0, clear = 1.0, cab = 0.28, cabH = 2.0, cabOff = -1.6, wheel = 1.25, slope = 0.4 },
	offroad = { h = 2.1, clear = 1.2, cab = 0.5, cabH = 2.0, cabOff = 0.4, wheel = 1.4, slope = 0.4 },
	coupe = { h = 1.35, clear = 0.4, cab = 0.36, cabH = 1.25, cabOff = 0.5, wheel = 0.95, slope = 0.9 },
	rally = { h = 1.5, clear = 0.6, cab = 0.42, cabH = 1.5, cabOff = 0.3, wheel = 1.0, slope = 0.7 },
	muscle = { h = 1.5, clear = 0.5, cab = 0.3, cabH = 1.35, cabOff = 0.9, wheel = 1.1, slope = 0.5 },
	sport = { h = 1.2, clear = 0.35, cab = 0.3, cabH = 1.1, cabOff = 0.4, wheel = 1.0, slope = 1.0 },
	super = { h = 1.1, clear = 0.3, cab = 0.26, cabH = 1.05, cabOff = 0.2, wheel = 1.0, slope = 1.1 },
	roadster = { h = 1.2, clear = 0.35, cab = 0.16, cabH = 0.8, cabOff = 0.4, wheel = 1.0, slope = 1.0 },
	limo = { h = 1.5, clear = 0.55, cab = 0.45, cabH = 1.6, cabOff = 0.6, wheel = 1.05, slope = 0.6 },
	gt = { h = 1.25, clear = 0.4, cab = 0.32, cabH = 1.2, cabOff = 0.6, wheel = 1.05, slope = 1.0 },
	hyper = { h = 1.0, clear = 0.28, cab = 0.24, cabH = 0.95, cabOff = 0.3, wheel = 1.05, slope = 1.2 },
	future = { h = 1.2, clear = 0.6, cab = 0.4, cabH = 1.2, cabOff = 0.3, wheel = 0.9, slope = 1.0 },
	hover = { h = 1.2, clear = 1.3, cab = 0.38, cabH = 1.1, cabOff = 0.2, wheel = 0, slope = 1.0 },
}

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): BasePart
	local p: BasePart
	if shape == Enum.PartType.Wedge then
		p = Instance.new("WedgePart")
	else
		local pp = Instance.new("Part")
		if shape then
			pp.Shape = shape
		end
		p = pp
	end
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

-- Modèles en pièces de la collection : module chargé à la première demande puis gardé.
local MATERIALS: { [string]: Enum.Material } = {
	P = Enum.Material.SmoothPlastic,
	N = Enum.Material.Neon,
	G = Enum.Material.Glass,
	M = Enum.Material.Metal,
	S = Enum.Material.Slate,
	I = Enum.Material.Ice,
	F = Enum.Material.Foil,
	W = Enum.Material.Wood,
	C = Enum.Material.Concrete,
}

type CarData = { palette: { Color3 }, parts: { { any } } }
local dataCache: { [string]: CarData | false } = {}

local function carData(id: string): CarData?
	local cached = dataCache[id]
	if cached ~= nil then
		return cached or nil
	end
	local folder = script.Parent:FindFirstChild("CarModels")
	local module = folder and folder:FindFirstChild(id)
	local data: CarData? = nil
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok and type(result) == "table" then
			data = result :: CarData
		else
			warn("[CarFactory] modèle illisible : " .. id)
		end
	end
	dataCache[id] = data or false
	return data
end

-- Construit la voiture pièce par pièce. mystery : tout en sombre et mat (silhouette).
local function buildFromData(model: Model, car: CarConfig.Car, mystery: boolean): boolean
	local data = carData(car.id)
	if not data then
		return false
	end
	local palette = data.palette
	for _, d in data.parts do
		local kind = d[1] :: number
		local size = Vector3.new(d[5], d[6], d[7])
		local p: BasePart
		if kind == 2 then
			p = Instance.new("WedgePart")
		elseif kind == 5 then
			p = Instance.new("CornerWedgePart")
		else
			local pp = Instance.new("Part")
			if kind == 3 then
				pp.Shape = Enum.PartType.Cylinder
			elseif kind == 4 then
				if size.X == size.Y and size.Y == size.Z then
					pp.Shape = Enum.PartType.Ball
				else
					-- boule étirée : la forme Ball de Roblox reste ronde, on passe par un maillage sphère
					local mesh = Instance.new("SpecialMesh")
					mesh.MeshType = Enum.MeshType.Sphere
					mesh.Parent = pp
				end
			end
			p = pp
		end
		p.Name = d[11] :: string
		p.Size = size
		local r = d[12] :: { number }?
		p.CFrame = if r
			then CFrame.new(d[2], d[3], d[4], r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9])
			else CFrame.new(d[2], d[3], d[4])
		local mat = d[9] :: string
		if mystery then
			p.Color = DARK
			p.Material = Enum.Material.SmoothPlastic
			p.Transparency = if mat == "G" then 0.2 else d[10] :: number
		else
			p.Color = palette[d[8] :: number]
			p.Material = MATERIALS[mat] or Enum.Material.SmoothPlastic
			p.Transparency = d[10] :: number
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = mat ~= "N" and mat ~= "G" and size.Magnitude > 0.6
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
	end
	return true
end

local function kitFolder(): Folder?
	local art = ReplicatedStorage:FindFirstChild("ArtKit")
	local cars = art and art:FindFirstChild("Cars2")
	return if cars and cars:IsA("Folder") then cars else nil
end

local function buildFromKit(model: Model, car: CarConfig.Car, mystery: boolean): boolean
	local folder = kitFolder()
	local body = folder and folder:FindFirstChild(car.model .. "_Body")
	local trim = folder and folder:FindFirstChild(car.model .. "_Trim")
	if not (body and body:IsA("MeshPart") and trim and trim:IsA("MeshPart")) then
		return false
	end
	for _, src in { body, trim } do
		local m = (src :: MeshPart):Clone()
		local offset = m:GetAttribute("Offset") :: Vector3? or Vector3.zero
		m.Anchored = true
		m.CanCollide = false
		m.CanQuery = false
		m.CanTouch = false
		m.CFrame = CFrame.new(offset)
		if mystery then
			m.TextureID = ""
			m.Color = DARK
		elseif m.Name:sub(-5) == "_Body" then
			m.TextureID = ""
			m.Color = car.paint
		end
		m.Name = if m.Name:sub(-5) == "_Body" then "Body" else "Trim"
		m.Parent = model
	end
	return true
end

-- Voiture low-poly : clone des MeshParts du kit, teintes et matériaux par rôle (CarMeshKit).
local function buildFromMesh(model: Model, car: CarConfig.Car, mystery: boolean, look: CarTuning.Look?): boolean
	local info = (CarMeshKit :: any)[car.id]
	local art = ReplicatedStorage:FindFirstChild("ArtKit")
	local kit = art and art:FindFirstChild("CarMesh")
	local src = kit and kit:FindFirstChild(car.id)
	if not (info and src) then
		return false
	end
	local added = false
	for _, p in (src :: Instance):GetChildren() do
		if not p:IsA("MeshPart") then
			continue
		end
		local role = info.roles[p.Name]
		local m = p:Clone()
		m.TextureID = ""
		m.Anchored = true
		m.CanCollide = false
		m.CanQuery = false
		m.CanTouch = false
		local mat = if role then role.material else Enum.Material.SmoothPlastic
		if mystery then
			m.Color = DARK
			m.Material = Enum.Material.SmoothPlastic
			m.Transparency = if mat == Enum.Material.Glass then 0.2 else (role and role.transparency or 0)
			m.Reflectance = 0
		elseif role then
			m.Color = role.color
			m.Material = role.material
			m.Transparency = role.transparency or 0
			m.Reflectance = role.reflectance or 0
			CarFinish.apply(m, p.Name)
		end
		m.CastShadow = mat ~= Enum.Material.Neon and mat ~= Enum.Material.Glass
		m.Parent = model
		added = true
	end
	if added and look and not mystery then
		CarTuning.apply(model, car.id, info, look)
	end
	if added and (info.anim or info.emit) then
		-- roues, ailes, fumée... : animés par le client (CarAnimator)
		CollectionService:AddTag(model, "CarAnim")
	end
	if added then
		model:SetAttribute("Width", info.size.X)
		model:SetAttribute("Length", info.size.Z)
		local root = model.PrimaryPart
		if root then
			root.Size = Vector3.new(info.size.X, 1, info.size.Z)
		end
	end
	return added
end

local function buildFromParts(model: Model, car: CarConfig.Car, mystery: boolean)
	local s = SHAPES[car.class] or SHAPES.sedan
	local L, W = car.length, car.width
	local paint = if mystery then DARK else car.paint
	local glass = if mystery then DARK else GLASS
	local base = s.clear + s.h / 2
	local hoodLen = L * (1 - s.cab) * 0.55
	local bodyLen = L - hoodLen * 0.5

	-- Caisse, capot incliné, habitacle et vitres
	part(model, "Body", Vector3.new(W, s.h, bodyLen), CFrame.new(0, base, hoodLen * 0.25), paint)
	part(model, "Hood", Vector3.new(W, s.h * 0.75, hoodLen * 0.5), CFrame.new(0, base - s.h * 0.125, -L / 2 + hoodLen * 0.25) * CFrame.Angles(0, 0, 0), paint, nil, Enum.PartType.Wedge)
	local cabLen = math.max(L * s.cab, 1.6)
	local cabZ = s.cabOff
	local cabY = s.clear + s.h + s.cabH / 2
	part(model, "Cabin", Vector3.new(W * 0.84, s.cabH, cabLen), CFrame.new(0, cabY, cabZ), paint)
	part(model, "Windshield", Vector3.new(W * 0.8, s.cabH * 0.92, math.min(1.4 * s.slope + 0.4, cabLen * 0.6)), CFrame.new(0, cabY - s.cabH * 0.04, cabZ - cabLen / 2 - (0.7 * s.slope + 0.2) / 2) * CFrame.Angles(0, 0, 0), glass, Enum.Material.Glass, Enum.PartType.Wedge)
	part(model, "Windows", Vector3.new(W * 0.86, s.cabH * 0.55, cabLen * 0.86), CFrame.new(0, cabY + s.cabH * 0.05, cabZ), glass, Enum.Material.Glass)
	if car.class == "pickup" then
		part(model, "Bed", Vector3.new(W * 0.9, 0.6, L * 0.38), CFrame.new(0, s.clear + s.h + 0.3, L * 0.28), paint)
	end
	if car.class == "super" or car.class == "sport" or car.class == "rally" or car.class == "hyper" or car.class == "gt" then
		part(model, "Wing", Vector3.new(W * 0.9, 0.25, 1.1), CFrame.new(0, s.clear + s.h + 0.9, L / 2 - 0.6), paint)
		for _, x in { -W * 0.32, W * 0.32 } do
			part(model, "WingPost", Vector3.new(0.3, 0.9, 0.4), CFrame.new(x, s.clear + s.h + 0.45, L / 2 - 0.6), DARK)
		end
	end

	-- Phares et feux arrière
	if not mystery then
		for _, x in { -W * 0.33, W * 0.33 } do
			part(model, "HeadLight", Vector3.new(W * 0.22, 0.35, 0.2), CFrame.new(x, base + s.h * 0.15, -L / 2 + 0.05), Color3.fromRGB(255, 245, 200), Enum.Material.Neon)
			part(model, "TailLight", Vector3.new(W * 0.22, 0.3, 0.2), CFrame.new(x, base + s.h * 0.2, L / 2 - 0.05), Color3.fromRGB(230, 40, 40), Enum.Material.Neon)
		end
	end

	-- Roues ou coussin de lévitation
	if s.wheel > 0 then
		local axle = L / 2 - s.wheel - 0.5
		for _, z in { -axle, axle } do
			for _, side in { -1, 1 } do
				local cf = CFrame.new(side * (W / 2 - 0.25), s.wheel, z) * CFrame.Angles(0, 0, math.rad(90))
				part(model, "Tyre", Vector3.new(0.9, s.wheel * 2, s.wheel * 2), cf, TYRE, nil, Enum.PartType.Cylinder)
				if not mystery then
					part(model, "Rim", Vector3.new(0.95, s.wheel * 1.1, s.wheel * 1.1), cf, RIM, Enum.Material.Metal, Enum.PartType.Cylinder)
				end
			end
		end
	else
		part(model, "HoverPad", Vector3.new(W * 0.8, 0.3, L * 0.8), CFrame.new(0, s.clear - 0.4, 0), if mystery then DARK else Color3.fromRGB(80, 255, 240), Enum.Material.Neon)
	end
end

-- Effet de rareté (particules / lumière), attaché à la racine.
function CarFactory.addEffect(model: Model, rarityId: string)
	local rarity = RarityConfig.byId[rarityId]
	local root = model.PrimaryPart
	if not rarity or not root or rarity.effect == "none" then
		return
	end
	local length = (model:GetAttribute("Length") :: number?) or 10
	local fx = Instance.new("Attachment")
	fx.Name = "RarityFx"
	fx.Position = Vector3.new(0, 2, 0)
	fx.Parent = root

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "RarityParticles"
	emitter.LightEmission = 1
	emitter.Color = ColorSequence.new(rarity.color)
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Speed = NumberRange.new(0.5, 2)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Rate = rarity.index * 1.5
	emitter.Parent = root
	-- La boîte d'émission suit la taille de la racine
	if rarity.index >= 4 then
		local light = Instance.new("PointLight")
		light.Color = rarity.color
		light.Range = 8 + rarity.index * 1.5
		light.Brightness = 1.2
		light.Parent = fx
		local glow = Instance.new("Part")
		glow.Name = "UnderGlow"
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanQuery = false
		glow.CanTouch = false
		glow.CastShadow = false
		glow.Material = Enum.Material.Neon
		glow.Color = rarity.color
		-- lueur au sol discrète, sous la caisse (ne doit pas dépasser de la voiture)
		glow.Transparency = 0.6
		glow.Size = Vector3.new((model:GetAttribute("Width") :: number? or 5) * 0.55, 0.06, length * 0.62)
		glow.CFrame = root.CFrame * CFrame.new(0, 0.06, 0)
		glow.Parent = model
	end
	if rarity.effect == "aura" or rarity.effect == "rainbow" or rarity.effect == "void" or rarity.effect == "divine" then
		emitter.Speed = NumberRange.new(2, 4)
		emitter.Acceleration = Vector3.new(0, 4, 0)
		emitter.Rate = 6 + rarity.index * 2
	end
	if rarity.effect == "rainbow" then
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 120)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 60)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(60, 230, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 90, 255)),
		})
	elseif rarity.effect == "void" then
		emitter.Color = ColorSequence.new(Color3.fromRGB(20, 20, 30), rarity.color)
		emitter.LightEmission = 0.4
	elseif rarity.effect == "divine" then
		-- Divin : poussière d'or qui monte, et un halo de lumière blanche dorée plus large
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 240), rarity.color)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		emitter.Rate = 30
		local rays = Instance.new("ParticleEmitter")
		rays.Name = "DivineRays"
		rays.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		rays.LightEmission = 1
		rays.Color = ColorSequence.new(Color3.fromRGB(255, 244, 200))
		rays.Lifetime = NumberRange.new(1.5, 2.2)
		rays.Speed = NumberRange.new(5, 8)
		rays.SpreadAngle = Vector2.new(12, 12)
		rays.EmissionDirection = Enum.NormalId.Top
		rays.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.4, 0.9), NumberSequenceKeypoint.new(1, 0) })
		rays.Transparency = NumberSequence.new(0.2, 1)
		rays.Rate = 8
		rays.Parent = fx
		local light = fx:FindFirstChildOfClass("PointLight")
		if light then
			light.Range = 22
			light.Brightness = 2
		end
	end
end

-- Construit le modèle d'une voiture. mystery = silhouette sombre (pendant le retour du crochet) ; look = réglages de
-- l'atelier (CarStats.look), nil = voiture d'origine.
function CarFactory.build(carId: string, mystery: boolean?, withEffect: boolean?, look: CarTuning.Look?): Model
	local car = CarConfig.byId[carId] or CarConfig.list[1]
	local model = Instance.new("Model")
	model.Name = car.id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("CarId", car.id)
	model:SetAttribute("Length", car.length)
	model:SetAttribute("Width", car.width)

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(car.width, 1, car.length)
	root.CFrame = CFrame.new()
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root

	local built = buildFromMesh(model, car, mystery == true, look)
	built = built or (car.kit == true and buildFromData(model, car, mystery == true))
	if not built and not buildFromKit(model, car, mystery == true) then
		buildFromParts(model, car, mystery == true)
	end
	if mystery then
		model:SetAttribute("Mystery", true) -- pas d'effets client (CarVfx) sur une silhouette
	end
	if withEffect and not mystery then
		CarFactory.addEffect(model, car.rarity)
	end
	-- Pas de plots « Lego » sur les pièces créées par script (carte lisse, Art.STUD_SURFACES)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.TopSurface = Enum.SurfaceType.Smooth
			d.BottomSurface = Enum.SurfaceType.Smooth
		end
	end
	return model
end

return CarFactory
