--!strict
-- Vitrine d'une voiture dans un ViewportFrame (menus) : la voiture entre en glissant depuis la gauche,
-- freine et se pose sur sa suspension, puis tourne sur une plaque comme dans un salon automobile.
-- La lumière du cadre (LightDirection) tourne lentement : le reflet glisse sur la carrosserie.
-- Fond dégradé et anneau de plaque à la couleur de la rareté. Le dégradé est sur un cadre à part, « Backdrop », juste
-- derrière : posé sur le ViewportFrame, il assombrirait aussi la voiture.
--
--   local sc = CarShowcase.new(viewport)
--   sc:show(carId, look)  -- change de voiture (animation d'entrée) ; look : réglages de l'atelier (CarStats.look)
--   sc:step(dt)        -- à chaque image tant que le cadre est visible

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarFactory = require(Shared.CarFactory)
local CarStats = require(Shared.CarStats)
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)

local CarShowcase = {}
CarShowcase.__index = CarShowcase

local C = Color3.fromRGB

export type Showcase = typeof(setmetatable({} :: {
	view: ViewportFrame,
	camera: Camera,
	world: WorldModel,
	model: Model?,
	key: string?, -- voiture et look affichés
	base: CFrame,
	size: Vector3,
	disc: Part,
	ring: Part,
	gradient: UIGradient,
	age: number,
	spin: number,
	pitch: number,
	pitchV: number,
}, CarShowcase))

local function piece(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

function CarShowcase.new(view: ViewportFrame): Showcase
	local camera = view.CurrentCamera or Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	view.BackgroundTransparency = 1
	local world = Instance.new("WorldModel")
	world.Parent = view
	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.AnchorPoint, backdrop.Position, backdrop.Size = view.AnchorPoint, view.Position, view.Size
	backdrop.BorderSizePixel = 0
	backdrop.BackgroundColor3 = Color3.new(1, 1, 1) -- le dégradé donne la couleur
	backdrop.ZIndex = view.ZIndex - 1
	local corner = view:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = backdrop
	end
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(C(20, 22, 30), C(52, 58, 80))
	gradient.Parent = backdrop
	backdrop.Parent = view.Parent
	view.Visible = false -- rien à montrer avant show
	local disc = piece(world, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.SmoothPlastic, Color = C(34, 36, 46), Size = Vector3.new(0.4, 10, 10), CFrame = CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 0, math.rad(90)) })
	local ring = piece(world, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.SmoothPlastic, Color = C(120, 130, 160), Size = Vector3.new(0.3, 10.5, 10.5), CFrame = CFrame.new(0, -0.3, 0) * CFrame.Angles(0, 0, math.rad(90)) })
	local self = setmetatable({
		view = view,
		camera = camera,
		world = world,
		model = nil,
		key = nil,
		base = CFrame.identity,
		size = Vector3.one,
		disc = disc,
		ring = ring,
		gradient = gradient,
		age = 0,
		spin = 0,
		pitch = 0,
		pitchV = 0,
	}, CarShowcase)
	return self
end

function CarShowcase.show(self: Showcase, carId: string?, look: CarStats.Look?)
	local key = if carId then CarStats.lookKey(carId, look) else nil
	if key == self.key then
		return
	end
	self.key = key
	if self.model then
		self.model:Destroy()
		self.model = nil
	end
	self.view.Visible = carId ~= nil
	if not carId then
		return
	end
	local model = CarFactory.build(carId, false, false, look)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local cf, size = model:GetBoundingBox()
	-- pivot au sol, centré
	self.base = CFrame.new(-cf.Position.X, -(cf.Position.Y - size.Y / 2), -cf.Position.Z) * model:GetPivot().Rotation
	self.size = size
	model.Parent = self.world
	self.model = model
	local footprint = math.max(size.X, size.Z)
	local d = footprint * 1.05
	self.disc.Size = Vector3.new(0.4, d, d)
	self.ring.Size = Vector3.new(0.3, d + 0.5, d + 0.5)
	local car = CarConfig.byId[carId]
	local rarity = car and RarityConfig.byId[car.rarity]
	local color = if rarity then rarity.color else C(150, 160, 190)
	self.ring.Color = color
	self.gradient.Color = ColorSequence.new(C(20, 22, 30), color:Lerp(C(20, 22, 30), 0.55))
	self.view.Ambient = C(170, 170, 182):Lerp(color, 0.12)
	self.age = 0
	self.spin = -0.9
	self.pitch, self.pitchV = 0, 0
	self:step(0)
end

local function spring(x: number, v: number, target: number, dt: number): (number, number)
	local a = 160 * (target - x) - 11 * v
	v += a * dt
	return x + v * dt, v
end

function CarShowcase.step(self: Showcase, dt: number)
	local model = self.model
	if not model then
		return
	end
	dt = math.min(dt, 1 / 20)
	self.age += dt
	local age = self.age
	local size = self.size
	local footprint = math.max(size.X, size.Z)
	-- entrée : glisse depuis la gauche et freine (la caisse plonge puis se relève)
	local enter = math.min(1, age / 0.55)
	local e = 1 - (1 - enter) ^ 4
	local x = (1 - e) * -footprint * 2.2
	local braking = if enter < 1 then (1 - enter) else 0
	if dt > 0 then
		self.pitch, self.pitchV = spring(self.pitch, self.pitchV, -braking * 0.08, dt)
	end
	-- plaque tournante : rotation lente qui marque une pause de trois-quarts
	local speed = 0.18 + 0.32 * (0.5 + 0.5 * math.sin(age * 0.8))
	if enter >= 1 then
		self.spin += dt * speed
	end
	local turn = CFrame.Angles(0, self.spin, 0)
	model:PivotTo(CFrame.new(x, 0, 0) * turn * CFrame.Angles(self.pitch, 0, 0) * self.base)
	self.disc.CFrame = CFrame.new(x, -0.2, 0) * turn * CFrame.Angles(0, 0, math.rad(90))
	self.ring.CFrame = CFrame.new(x, -0.32, 0) * CFrame.Angles(0, 0, math.rad(90))
	-- caméra : respire doucement, un peu plus haute au début
	local dist = (footprint * 0.3) / math.tan(math.rad(15)) * (1 + 0.03 * math.sin(age * 0.5))
	local height = dist * (0.22 + 0.08 * (1 - e)) + size.Y * 0.2
	self.camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(age * 0.2) * dist * 0.08, height, dist), Vector3.new(0, size.Y * 0.38, 0))
	-- lumière qui tourne : le reflet glisse sur la carrosserie
	local a = age * 0.7
	self.view.LightDirection = Vector3.new(math.cos(a), -1.1, math.sin(a) - 0.6)
end

function CarShowcase.destroy(self: Showcase)
	if self.model then
		self.model:Destroy()
	end
	self.world:Destroy()
end

return CarShowcase
