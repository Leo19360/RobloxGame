--!strict
-- Modèle 3D d'un crochet : aperçu de la boutique, crochet tenu, moulinet et vol. Les pièces viennent de
-- blender/hookkit.py (ServerStorage.HookKit, copié dans ReplicatedStorage.ArtKit), une par finition :
-- « <crochet>_<Finition> ». Origine = point d'attache du câble, en haut de l'oeil ; le crochet pend vers -Y.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HookConfig = require(Shared.Config.HookConfig)
local Meta = require(Shared.Config.HookKitMeta) :: any
local CarFinish = require(Shared.CarFinish)

local HookArt = {}

local C = Color3.fromRGB
local MATERIAL: { [string]: Enum.Material } = {
	paint = Enum.Material.SmoothPlastic,
	chrome = Enum.Material.Metal,
	matte = Enum.Material.Plastic,
	rust = Enum.Material.CorrodedMetal,
	rock = Enum.Material.Basalt,
	glow = Enum.Material.Neon,
}
-- Couleur et matière de chaque finition (lues aussi par blender/hookkit.py pour ses rendus)
local FINISH: { [string]: { any } } = {
	Rust = { C(168, 92, 50), "rust" },
	Iron = { C(92, 96, 108), "chrome" },
	Steel = { C(214, 220, 232), "chrome" },
	Gold = { C(255, 190, 64), "chrome" },
	Copper = { C(222, 122, 66), "chrome" },
	Black = { C(30, 30, 38), "matte" },
	Tape = { C(182, 186, 194), "matte" },
	Leather = { C(120, 68, 38), "matte" },
	Bone = { C(242, 230, 204), "matte" },
	Dough = { C(236, 178, 108), "matte" },
	Basalt = { C(52, 44, 48), "rock" },
	Blue = { C(36, 92, 226), "paint" },
	Yellow = { C(255, 190, 20), "paint" },
	Shell = { C(230, 138, 40), "paint" },
	Umber = { C(96, 48, 28), "paint" },
	Red = { C(228, 34, 44), "paint" },
	Violet = { C(126, 66, 240), "paint" },
	White = { C(252, 250, 250), "paint" },
	Pink = { C(255, 124, 188), "paint" },
	Mint = { C(48, 200, 130), "paint" },
	Ice = { C(96, 210, 255), "paint" },
	Amethyst = { C(176, 84, 255), "paint" },
	Emerald = { C(12, 112, 66), "paint" },
	Jade = { C(44, 184, 104), "paint" },
	Navy = { C(36, 40, 124), "paint" },
	Void = { C(26, 18, 40), "paint" },
	Ivory = { C(255, 246, 226), "paint" },
	Beacon = { C(255, 120, 20), "glow" },
	Venom = { C(140, 255, 60), "glow" },
	Volt = { C(80, 220, 255), "glow" },
	Pulse = { C(255, 80, 220), "glow" },
	Lava = { C(255, 104, 20), "glow" },
	Frost = { C(190, 250, 255), "glow" },
	Ember = { C(255, 160, 40), "glow" },
	Star = { C(255, 226, 120), "glow" },
	Rift = { C(200, 60, 255), "glow" },
}

-- Renvoie un Model neuf (non parenté) dont le pivot est le point d'attache du câble.
function HookArt.build(hookId: string): Model
	local prefix = (if HookConfig.byId[hookId] then hookId else HookConfig.DEFAULT) .. "_"
	local model = Instance.new("Model")
	model.Name = prefix
	local art = ReplicatedStorage:FindFirstChild("ArtKit")
	local kit = art and art:FindFirstChild("HookKit")
	for _, src in if kit then kit:GetChildren() else {} do
		if src:IsA("MeshPart") and src.Name:sub(1, #prefix) == prefix then
			local finish = FINISH[src.Name:sub(#prefix + 1)]
			local p = src:Clone()
			p.TextureID = ""
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Color = finish[1]
			p.Material = MATERIAL[finish[2]]
			CarFinish.apply(p, "")
			p.Size = Meta[p.Name].size
			p.CFrame = CFrame.new(Meta[p.Name].center)
			p.Parent = model
		end
	end
	model.WorldPivot = CFrame.new()
	return model
end

return HookArt
