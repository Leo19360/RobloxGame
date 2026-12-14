--!strict
-- Construit des voitures en formes simples (placeholders faciles à remplacer par de vrais modèles).
-- Le pivot du modèle est au sol, au centre de la voiture, l'avant vers -Z.

local Cars = require(script.Parent:WaitForChild("Config"):WaitForChild("Cars"))

type Shape = {
	length: number,
	height: number,
	width: number,
	cabinLength: number,
	cabinHeight: number,
	cabinOffset: number, -- décalage de la cabine vers l'arrière (+) ou l'avant (-)
	wheel: number,
	clearance: number,
	hover: boolean?,
}

local SHAPES: { [string]: Shape } = {
	compact = { length = 7, height = 1.8, width = 4.4, cabinLength = 4, cabinHeight = 1.8, cabinOffset = 0.5, wheel = 1.6, clearance = 0.6 },
	sedan = { length = 9, height = 1.8, width = 5, cabinLength = 4.6, cabinHeight = 1.7, cabinOffset = 0.4, wheel = 1.8, clearance = 0.6 },
	pickup = { length = 10, height = 2.2, width = 5.2, cabinLength = 3.6, cabinHeight = 2, cabinOffset = -1.6, wheel = 2.2, clearance = 1 },
	van = { length = 10, height = 2, width = 5.4, cabinLength = 8, cabinHeight = 3, cabinOffset = 0.8, wheel = 1.9, clearance = 0.7 },
	sport = { length = 9.5, height = 1.4, width = 5, cabinLength = 3.6, cabinHeight = 1.3, cabinOffset = 0.6, wheel = 1.8, clearance = 0.4 },
	muscle = { length = 10, height = 1.8, width = 5.2, cabinLength = 4, cabinHeight = 1.5, cabinOffset = 1, wheel = 2, clearance = 0.5 },
	super = { length = 10, height = 1.2, width = 5.6, cabinLength = 3.2, cabinHeight = 1.2, cabinOffset = 0.2, wheel = 1.8, clearance = 0.35 },
	future = { length = 10, height = 1.2, width = 5.6, cabinLength = 4, cabinHeight = 1.1, cabinOffset = 0, wheel = 0, clearance = 1.2, hover = true },
	truck = { length = 13, height = 2.6, width = 6, cabinLength = 4, cabinHeight = 2.6, cabinOffset = -4, wheel = 2.6, clearance = 1 },
	bus = { length = 16, height = 2, width = 6, cabinLength = 15, cabinHeight = 4, cabinOffset = 0.2, wheel = 2.4, clearance = 0.8 },
}

local CarBuilder = {}

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

function CarBuilder.shapeOf(shapeName: string): Shape
	return SHAPES[shapeName] or SHAPES.sedan
end

-- Maillages en cubes faits dans Blender (blender/cars.py), copiés par le serveur dans
-- ReplicatedStorage.ArtKit.Cars quand le kit est chargé. Sinon : formes simples ci-dessous.
local CarMeshes = require(script.Parent:WaitForChild("Config"):WaitForChild("CarMeshes"))

local function kitMesh(name: string): MeshPart?
	local kit = script.Parent.Parent:FindFirstChild("ArtKit")
	local cars = kit and kit:FindFirstChild("Cars")
	local m = cars and cars:FindFirstChild(name)
	return if m and m:IsA("MeshPart") then m else nil
end

local function buildFromKit(carId: string, shapeName: string, shape: Shape, color: Color3, masked: boolean?): Model?
	local bodyT = kitMesh("Car_" .. shapeName .. "_Body")
	local trimT = kitMesh("Car_" .. shapeName .. "_Trim")
	if not bodyT or not trimT then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = if masked then "MysteryCar" else carId
	local root = part(model, "Root", Vector3.new(shape.width, 0.2, shape.length), CFrame.new(0, 0.1, 0), color)
	root.Transparency = 1
	model.PrimaryPart = root
	for _, t in { bodyT, trimT } do
		local m = t:Clone()
		m.CFrame = CFrame.new(CarMeshes[t.Name] or Vector3.zero)
		m.Anchored = true
		m.CanCollide = false
		m.CanQuery = false
		m.CanTouch = false
		if t == bodyT then
			m.TextureID = ""
			m.Color = color
			m.Material = if masked then Enum.Material.Slate else Enum.Material.SmoothPlastic
		elseif masked then
			m.TextureID = ""
			m.Color = Color3.fromRGB(20, 20, 25)
		end
		m.Parent = model
	end
	if shape.hover then
		local glow = part(model, "HoverGlow", Vector3.new(shape.width - 0.4, 0.3, shape.length - 1), CFrame.new(0, shape.clearance - 0.4, 0), if masked then Color3.fromRGB(60, 60, 70) else color, Enum.Material.Neon)
		glow.Transparency = 0.2
	end
	model:SetAttribute("CarId", if masked then "" else carId)
	model:SetAttribute("Length", shape.length)
	model:SetAttribute("Width", shape.width)
	return model
end

-- Construit une voiture. masked = true : silhouette sombre, sans identité ni couleur.
function CarBuilder.build(carId: string, masked: boolean?): Model
	local car = Cars.byId[carId]
	local shapeName = car and car.shape or "sedan"
	local shape = CarBuilder.shapeOf(shapeName)
	local fromKit = buildFromKit(carId, if SHAPES[shapeName] then shapeName else "sedan", shape,
		if masked then Color3.fromRGB(35, 35, 40) elseif car then car.color else Color3.new(1, 1, 1), masked)
	if fromKit then
		return fromKit
	end
	local color = if masked then Color3.fromRGB(35, 35, 40) elseif car then car.color else Color3.new(1, 1, 1)
	local model = Instance.new("Model")
	model.Name = if masked then "MysteryCar" else (car and car.id or "Car")

	local root = part(model, "Root", Vector3.new(shape.width, 0.2, shape.length), CFrame.new(0, 0.1, 0), color)
	root.Transparency = 1
	model.PrimaryPart = root

	local bodyY = shape.clearance + shape.height / 2
	local body = part(model, "Body", Vector3.new(shape.width, shape.height, shape.length), CFrame.new(0, bodyY, 0), color, if masked then Enum.Material.Slate else Enum.Material.SmoothPlastic)
	body:SetAttribute("Paint", true)

	local cabinY = shape.clearance + shape.height + shape.cabinHeight / 2
	local glass = if masked then Color3.fromRGB(20, 20, 25) else Color3.fromRGB(120, 170, 210)
	local cabin = part(model, "Cabin", Vector3.new(shape.width - 0.6, shape.cabinHeight, shape.cabinLength), CFrame.new(0, cabinY, shape.cabinOffset), glass, Enum.Material.Glass)
	cabin.Transparency = if masked then 0 else 0.15

	if not masked then
		local front = -shape.length / 2
		for _, x in { -1, 1 } do
			local lamp = part(model, "Headlight", Vector3.new(0.9, 0.5, 0.2), CFrame.new(x * (shape.width / 2 - 0.7), bodyY + 0.2, front - 0.05), Color3.fromRGB(255, 250, 220), Enum.Material.Neon)
			lamp.Name = "Headlight"
			part(model, "Taillight", Vector3.new(0.9, 0.4, 0.2), CFrame.new(x * (shape.width / 2 - 0.7), bodyY + 0.2, -front + 0.05), Color3.fromRGB(220, 30, 30), Enum.Material.Neon)
		end
	end

	if shape.hover then
		local glow = part(model, "HoverGlow", Vector3.new(shape.width - 0.4, 0.3, shape.length - 1), CFrame.new(0, shape.clearance - 0.4, 0), if masked then Color3.fromRGB(60, 60, 70) else (car and car.color or Color3.new(1, 1, 1)), Enum.Material.Neon)
		glow.Transparency = 0.2
	else
		local r = shape.wheel / 2
		local axleZ = shape.length / 2 - r - 0.4
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local w = part(model, "Wheel", Vector3.new(0.9, shape.wheel, shape.wheel), CFrame.new(x * (shape.width / 2 - 0.2), r, z * axleZ), Color3.fromRGB(25, 25, 25), Enum.Material.SmoothPlastic)
				w.Shape = Enum.PartType.Cylinder
			end
		end
	end

	model:SetAttribute("CarId", if masked then "" else carId)
	model:SetAttribute("Length", shape.length)
	model:SetAttribute("Width", shape.width)
	return model
end

return CarBuilder
