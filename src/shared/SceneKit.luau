--!strict
-- Accessoires des scènes signature, modélisés dans Blender (blender/scenekit.py et scenekit_z1..8.py).
-- Le serveur copie ServerStorage.SceneKit vers ReplicatedStorage.ArtKit.SceneKit (CarService.loadSceneKit).
--
-- Un accessoire = une ou plusieurs MeshParts d'une couleur chacune : « Cactus » réunit Cactus__body
-- et Cactus__flower, qui partagent la même origine Blender. SceneKit.prop les clone et les pose
-- ensemble : pivot Blender sur `cf`, agrandi de `scale` autour de ce pivot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

type Meta = { size: Vector3, center: Vector3, color: Color3, mat: string, zone: number }
local Meta = require(script.Parent.Config.SceneKitMeta) :: { [string]: Meta }

local SceneKit = {}

local MATERIAL: { [string]: Enum.Material } = {
	plastic = Enum.Material.SmoothPlastic,
	neon = Enum.Material.Neon,
	glass = Enum.Material.Glass,
	metal = Enum.Material.Metal,
	rock = Enum.Material.Slate,
	sand = Enum.Material.Sand,
	ice = Enum.Material.Ice,
	wood = Enum.Material.Wood,
	fabric = Enum.Material.Fabric,
	foil = Enum.Material.Foil,
	marble = Enum.Material.Marble,
	snow = Enum.Material.Snow,
}
local BASE_ALPHA: { [string]: number } = { glass = 0.35 }

-- pièces de chaque accessoire (« Nom » et « Nom__partie »)
local groups: { [string]: { string } } = {}
for key in Meta do
	local head = string.match(key, "^(.-)__") or key
	local list = groups[head]
	if not list then
		list = {}
		groups[head] = list
	end
	table.insert(list, key)
end

local function folder(): Instance?
	local art = ReplicatedStorage:FindFirstChild("ArtKit")
	return art and art:FindFirstChild("SceneKit")
end

function SceneKit.ready(): boolean
	local f = folder()
	return f ~= nil and f:FindFirstChild("Ground") ~= nil
end

-- Vrai si toutes les pièces nommées sont dans le kit chargé (une zone pas encore importée rend faux).
function SceneKit.has(...: string): boolean
	local f = folder()
	if not f then
		return false
	end
	for _, name in { ... } do
		local list = groups[name] or (if Meta[name] then { name } else nil)
		if not list then
			return false
		end
		for _, key in list do
			if not f:FindFirstChild(key) then
				return false
			end
		end
	end
	return true
end

export type Piece = { part: MeshPart, key: string, tag: string, meta: Meta, alpha: number }
export type Prop = {
	name: string,
	pieces: { Piece },
	cf: CFrame,
	scale: Vector3,
	fade: number,
	swell: number, -- chaque pièce gonflée autour de son propre centre (floraison, pulsation)
	puff: (self: Prop, k: number) -> (),
	place: (self: Prop, cf: CFrame?, scale: (number | Vector3)?) -> (),
	alpha: (self: Prop, k: number) -> (),
	tint: (self: Prop, color: Color3, tag: string?) -> (),
	set: (self: Prop, props: { [string]: any }, tag: string?) -> (),
	part: (self: Prop, tag: string?) -> MeshPart,
	destroy: (self: Prop) -> (),
}

local Methods = {}
Methods.__index = Methods

function Methods.place(self: Prop, cf: CFrame?, scale: (number | Vector3)?)
	if cf then
		self.cf = cf
	end
	if scale then
		self.scale = if typeof(scale) == "number" then Vector3.one * scale else scale
	end
	local k = self.scale
	for _, pc in self.pieces do
		pc.part.Size = pc.meta.size * Vector3.new(math.max(0.001, math.abs(k.X)), math.max(0.001, math.abs(k.Y)), math.max(0.001, math.abs(k.Z))) * math.max(0.001, self.swell)
		pc.part.CFrame = self.cf * CFrame.new(pc.meta.center * k)
	end
end

function Methods.puff(self: Prop, k: number)
	self.swell = k
	self:place()
end

function Methods.alpha(self: Prop, k: number)
	self.fade = k
	for _, pc in self.pieces do
		pc.part.Transparency = pc.alpha + (1 - pc.alpha) * math.clamp(k, 0, 1)
	end
end

function Methods.tint(self: Prop, color: Color3, tag: string?)
	for _, pc in self.pieces do
		if not tag or pc.tag == tag then
			pc.part.Color = color
		end
	end
end

function Methods.set(self: Prop, props: { [string]: any }, tag: string?)
	for _, pc in self.pieces do
		if not tag or pc.tag == tag then
			for k, v in props do
				(pc.part :: any)[k] = v
			end
			if props.Transparency ~= nil then
				pc.alpha = props.Transparency
			end
		end
	end
end

function Methods.part(self: Prop, tag: string?): MeshPart
	for _, pc in self.pieces do
		if not tag or pc.tag == tag then
			return pc.part
		end
	end
	return self.pieces[1].part
end

function Methods.destroy(self: Prop)
	for _, pc in self.pieces do
		pc.part:Destroy()
	end
	table.clear(self.pieces)
end

-- Clone un accessoire (ancré, sans collision ni ombre). Rend nil si le kit ou une pièce manque.
function SceneKit.prop(name: string, parent: Instance?): Prop?
	local f = folder()
	-- un nom complet (« Cactus__flower ») donne la pièce seule
	local list = groups[name] or (if Meta[name] then { name } else nil)
	if not f or not list then
		return nil
	end
	local pieces: { Piece } = {}
	for _, key in list do
		local src = f:FindFirstChild(key)
		if not src or not src:IsA("MeshPart") then
			for _, pc in pieces do
				pc.part:Destroy()
			end
			return nil
		end
		local m = Meta[key]
		local p = src:Clone()
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TextureID = ""
		p.Material = MATERIAL[m.mat] or Enum.Material.SmoothPlastic
		p.Color = m.color
		p.Size = m.size
		local alpha = BASE_ALPHA[m.mat] or 0
		p.Transparency = alpha
		p.Parent = parent
		table.insert(pieces, { part = p, key = key, tag = string.match(key, "__(.+)$") or "", meta = m, alpha = alpha })
	end
	local prop = setmetatable({ name = name, pieces = pieces, cf = CFrame.identity, scale = Vector3.one, fade = 0, swell = 1 }, Methods)
	return (prop :: any) :: Prop
end

return SceneKit
