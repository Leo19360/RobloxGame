--!strict
-- Pose les pièces d'un kit Blender (une MeshPart par couleur, rangées dans ServerStorage.<nom du kit>) : la
-- taille et le centre de chaque pièce viennent de Config/<kit>Meta, écrit en même temps que le kit. Les pièces
-- n'ont pas de collision : on ajoute des blocs invisibles avec Kit.block.

local ServerStorage = game:GetService("ServerStorage")

local Env = require(script.Parent.Env)

local Kit = {}

export type Meta = { [string]: { size: Vector3, center: Vector3, tris: number } }
export type Put = (parent: Instance, name: string, cf: CFrame, color: Color3, material: Enum.Material?) -> MeshPart?

function Kit.loader(folder: string, meta: Meta): Put
	return function(parent, name, cf, color, material)
		local kit = ServerStorage:FindFirstChild(folder)
		local src = kit and kit:FindFirstChild(name, true)
		local m = meta[name]
		if not src or not src:IsA("MeshPart") or not m then
			return nil
		end
		local p = src:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.TextureID = ""
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.CastShadow = p.Material ~= Enum.Material.Neon and math.max(m.size.X, m.size.Y, m.size.Z) > 2.5 and m.size.Y > 0.5
		p.Size = m.size
		p.CFrame = cf * CFrame.new(m.center)
		p.Parent = parent
		return p
	end
end

-- Bloc de collision invisible
function Kit.block(parent: Instance, size: Vector3, cf: CFrame): Part
	return Env.part(parent, size, cf, Color3.fromRGB(40, 43, 56), Enum.Material.SmoothPlastic, { Transparency = 1, CanQuery = false, CastShadow = false })
end

return Kit
