--!strict
-- Outil Studio : refait le kit de la ville (blender/townkit.py) en MeshParts à partir des copies Luau
-- de ses maillages (DevTools.TownKitPreview), par EditableMesh, et les range dans ServerStorage.TownKit.
-- Sert à voir la ville avec le kit avant d'envoyer assets/kits/townkit.fbx sur Roblox : les MeshParts
-- ainsi faites n'existent que pendant la session Studio (ne pas publier la place avec).
--   require(game.ServerStorage.DevTools.TownKitLoader).build()

local AssetService = game:GetService("AssetService")
local ServerStorage = game:GetService("ServerStorage")

local Loader = {}

-- name : "TownKit" (blender/townkit.py) ou "HubKit" (blender/hubkit.py)
function Loader.build(name: string?): Model
	local kitName = name or "TownKit"
	local old = ServerStorage:FindFirstChild(kitName)
	if old then
		old:Destroy()
	end
	local kit = Instance.new("Model")
	kit.Name = kitName
	for _, mod in (script.Parent :: any)[kitName .. "Preview"]:GetChildren() do
		local data = require(mod) :: any
		local em = AssetService:CreateEditableMesh()
		local pos = {}
		local v = data.v
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		for i = 1, #v, 3 do
			local p = Vector3.new(v[i], v[i + 1], v[i + 2])
			table.insert(pos, p)
			lo, hi = lo:Min(p), hi:Max(p)
		end
		-- centré sur sa boîte, comme une MeshPart importée d'un FBX
		local mid = (lo + hi) / 2
		for i, p in pos do
			pos[i] = p - mid
		end
		local ids = em:BatchAdd(Enum.MeshAttribute.Vertex, pos)
		local faces = {}
		local t = data.t
		for i = 1, #t, 3 do
			table.insert(faces, { ids[t[i]], ids[t[i + 1]], ids[t[i + 2]] })
		end
		em:BatchAdd(Enum.MeshAttribute.Face, faces)
		local part = AssetService:CreateMeshPartAsync(Content.fromObject(em))
		part.Name = mod.Name
		part.Anchored = true
		part.Parent = kit
	end
	kit.Parent = ServerStorage
	-- collisions des modèles (comme pour le kit importé)
	require((game :: any).ServerScriptService.Server.Services.TownKit).prepare(kit)
	return kit
end

return Loader
