--!strict
-- Fabrique les modèles de voiture à partir de CarConfig.
-- 1) Maillages Blender (blender/cars2.py) s'ils sont chargés dans ReplicatedStorage.ArtKit.Cars2 :
--    <model>_Body (carrosserie, teintée par CarConfig.paint) et <model>_Trim (vitres, roues, phares).
-- 2) Sinon, une silhouette en pièces simples selon CarConfig.class.
-- Pivot au sol, au centre de la voiture, l'avant vers -Z. Un modèle = 1 PrimaryPart "Root".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = script.Parent:WaitForChild("Config")
local CarConfig = require(Config.CarConfig)
local RarityConfig = require(Config.RarityConfig)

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
		glow.Transparency = 0.35
		glow.Size = Vector3.new((model:GetAttribute("Width") :: number? or 5) * 0.8, 0.12, length * 0.8)
		glow.CFrame = root.CFrame * CFrame.new(0, 0.1, 0)
		glow.Parent = model
	end
	if rarity.effect == "aura" or rarity.effect == "rainbow" or rarity.effect == "void" then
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
	end
end

-- Construit le modèle d'une voiture. mystery = silhouette sombre (pendant le retour du crochet).
function CarFactory.build(carId: string, mystery: boolean?, withEffect: boolean?): Model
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

	if not buildFromKit(model, car, mystery == true) then
		buildFromParts(model, car, mystery == true)
	end
	if withEffect and not mystery then
		CarFactory.addEffect(model, car.rarity)
	end
	return model
end

return CarFactory
