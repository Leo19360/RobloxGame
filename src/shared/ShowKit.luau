--!strict
-- Pièces du plateau de présentation modélisées dans Blender (blender/showkit.py) : podium tournant,
-- portique scanner, panneaux du fond, pont de projecteurs, griffes, lames de lumière, anneau, fissure
-- et gravats. Le serveur les copie de ServerStorage.ShowKit vers ReplicatedStorage.ArtKit.ShowKit
-- (CarService.loadShowKit) ; le client les clone ici. Sans le kit, les appelants gardent leurs blocs.
--
-- Une pièce se pose avec son pivot Blender sur `cf` (ShowKit.place) : sol au centre pour le décor,
-- charnière pour une griffe, pied pour une lame. `scale` agrandit la pièce autour de ce pivot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meta = require(script.Parent.Config.ShowKitMeta) :: { [string]: { size: Vector3, center: Vector3, tris: number } }

local ShowKit = {}

local function folder(): Instance?
	local art = ReplicatedStorage:FindFirstChild("ArtKit")
	return art and art:FindFirstChild("ShowKit")
end

function ShowKit.ready(): boolean
	local f = folder()
	return f ~= nil and f:FindFirstChild("Pod_Top") ~= nil and f:FindFirstChild("Gate_Frame") ~= nil
end

-- Clone une pièce (ancrée, sans collision ni ombre portée). Rend nil si le kit ou la pièce manque.
function ShowKit.piece(name: string, parent: Instance?, props: { [string]: any }?): MeshPart?
	local f = folder()
	local src = f and f:FindFirstChild(name)
	local m = Meta[name]
	if not src or not src:IsA("MeshPart") or not m then
		return nil
	end
	local p = src:Clone()
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TextureID = ""
	p.Size = m.size
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Pose la pièce : son pivot Blender tombe sur cf ; scale (nombre ou Vector3) l'agrandit autour du pivot.
function ShowKit.place(p: BasePart, name: string, cf: CFrame, scale: (number | Vector3)?)
	local m = Meta[name]
	if not m then
		return
	end
	if scale then
		local k: Vector3 = if typeof(scale) == "number" then Vector3.one * scale else scale
		p.Size = m.size * k
		p.CFrame = cf * CFrame.new(m.center * k)
	else
		p.CFrame = cf * CFrame.new(m.center)
	end
end

-- Valeur d'une courbe Blender (table de N points) à l'instant u (0..1), interpolée.
function ShowKit.curve(values: { number }, u: number): number
	local n = #values
	local x = math.clamp(u, 0, 1) * (n - 1)
	local i = math.floor(x)
	if i >= n - 1 then
		return values[n]
	end
	return values[i + 1] + (values[i + 2] - values[i + 1]) * (x - i)
end

return ShowKit
