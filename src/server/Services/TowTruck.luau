--!strict
-- La dépanneuse de la plateforme de lancer en pièces Blender (blender/towtruck.py →
-- ServerStorage.TowTruckKit, une MeshPart par couleur, roues et jantes à part pour tourner).
-- Sans le kit, WorldBuilder garde l'ancienne dépanneuse en blocs (VoxelKit.towTruck).

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meta = require(ReplicatedStorage:WaitForChild("Shared").Config.TowTruckMeta) :: any

local TowTruck = {}

local C = Color3.fromRGB

-- Couleur et matière de chaque pièce (préfixe du nom)
local LOOK: { [string]: { color: Color3, material: Enum.Material, glass: boolean? } } = {
	Truck_Paint = { color = C(255, 196, 36), material = Enum.Material.SmoothPlastic },
	Truck_Dark = { color = C(40, 42, 50), material = Enum.Material.SmoothPlastic },
	Truck_Chrome = { color = C(214, 220, 230), material = Enum.Material.Metal },
	Truck_Stripe = { color = C(28, 28, 34), material = Enum.Material.SmoothPlastic },
	Truck_Glass = { color = C(120, 190, 240), material = Enum.Material.Glass, glass = true },
	Truck_Glow = { color = C(255, 248, 220), material = Enum.Material.Neon },
	Truck_Beacon = { color = C(255, 140, 30), material = Enum.Material.Neon },
	Truck_Tail = { color = C(255, 50, 40), material = Enum.Material.Neon },
	Wheel = { color = C(30, 30, 34), material = Enum.Material.SmoothPlastic },
	Hub = { color = C(214, 220, 230), material = Enum.Material.Metal },
}

local function kit(): Instance?
	return ServerStorage:FindFirstChild("TowTruckKit")
end

function TowTruck.available(): boolean
	local k = kit()
	return k ~= nil and k:FindFirstChild("Truck_Paint", true) ~= nil
end

-- Construit la dépanneuse, origine au sol sous son centre, avant vers -Z de cf.
function TowTruck.build(parent: Instance, cf: CFrame): Model?
	local k = kit()
	if not k then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "TowTruck"
	model:SetAttribute("Kit", true)
	model:SetAttribute("CraneTip", Meta._tip)
	for name, m in Meta do
		if name == "_tip" then
			continue
		end
		local t = k:FindFirstChild(name, true)
		if not t or not t:IsA("MeshPart") then
			continue
		end
		local look = LOOK[name] or LOOK[string.match(name, "^(%a+)_") or ""] or LOOK.Truck_Dark
		local p = t:Clone()
		p.Anchored = true
		p.Size = m.size
		p.CFrame = cf * CFrame.new(m.center)
		p.Color = look.color
		p.Material = look.material
		p.TextureID = ""
		p.Transparency = if look.glass then 0.3 else 0
		p.Reflectance = if look.glass then 0.15 elseif look.material == Enum.Material.Metal then 0.25 else 0
		p.CanCollide = false -- chaque joueur ne voit sa dépanneuse que sur la plateforme : on ne s'y cogne pas
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = m.size.Magnitude > 3
		if string.match(name, "^Wheel_") or string.match(name, "^Hub_") then
			p:SetAttribute("Wheel", true)
		end
		p.Parent = model
	end
	model.WorldPivot = cf
	model.Parent = parent
	return model
end

-- En mode Édition, une fois après l'insertion du kit : collisions en boîte, pièces ancrées.
function TowTruck.prepare(k: Instance)
	for _, d in k:GetDescendants() do
		if d:IsA("MeshPart") then
			d.Anchored = true
			d.CollisionFidelity = if d.Name == "Truck_Paint" or d.Name == "Truck_Dark" then Enum.CollisionFidelity.Hull else Enum.CollisionFidelity.Box
		end
	end
end

return TowTruck
