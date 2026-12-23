--!strict
-- Look d'une voiture choisi à l'atelier (CarStats.look), posé sur son modèle par CarFactory : peinture, roues et
-- aileron du catalogue (Config/TuningConfig). Les pièces viennent du kit blender/tunekit.py, copié par CarService dans
-- ReplicatedStorage.ArtKit.TuneKit ; l'endroit de l'aileron vient de Config/TuneMounts (mesuré sur chaque voiture).
-- Le modèle garde Paint, Spoiler et Engine en attributs : CarAnimator (client) y lit ce qui bouge.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = script.Parent:WaitForChild("Config")
local Tuning = require(Config.TuningConfig)
local Meta = require(Config.TuneKitMeta) :: any
local Mounts = require(Config.TuneMounts) :: any
local CarFinish = require(script.Parent.CarFinish)

local CarTuning = {}

export type Look = { c: string?, w: string?, s: string?, e: number? }

local WHEEL_W = 0.745 -- largeur d'une roue du kit (rayon 1)
local VARIANTS = { [Enum.Material.SmoothPlastic] = "CarPaint", [Enum.Material.Plastic] = "CarSatin", [Enum.Material.Metal] = "CarChrome" }

-- Couleur plus sombre (k < 1) ou plus claire (k > 1)
local function shade(c: Color3, k: number): Color3
	if k < 1 then
		return Color3.new(c.R * k, c.G * k, c.B * k)
	end
	return c:Lerp(Color3.new(1, 1, 1), math.min(k - 1, 1))
end
CarTuning.shade = shade

local function coat(p: BasePart, f: Tuning.Finish, k: number)
	local material = f.material or Enum.Material.SmoothPlastic
	p.Color = shade(f.color, k)
	p.Material = material
	p.MaterialVariant = f.variant or VARIANTS[material] or ""
	p.Reflectance = 0
	p.Transparency = if material == Enum.Material.Glass then 0.15 else 0
	p.CastShadow = material ~= Enum.Material.Neon and material ~= Enum.Material.Glass
end

-- Une pièce suit la peinture si c'est la carrosserie, ou une garniture de la même teinte (toit, bas de caisse) ;
-- renvoie sa clarté par rapport à la carrosserie, nil si elle garde sa couleur
local function follows(info: any, role: string): number?
	if role == "paint" then
		return 1
	end
	local r, base = info.roles[role], info.roles.paint
	if not (r and base) or (r.material ~= Enum.Material.SmoothPlastic and r.material ~= Enum.Material.Plastic) then
		return nil
	end
	local h, s, v = (r.color :: Color3):ToHSV()
	local h0, s0, v0 = (base.color :: Color3):ToHSV()
	local d = math.abs(h - h0)
	if s < 0.15 or s0 < 0.15 or math.min(d, 1 - d) > 0.04 then
		return nil
	end
	return math.clamp(v / math.max(v0, 0.05), 0.5, 1.35)
end

local function kit(): Instance?
	local art = ReplicatedStorage:FindFirstChild("ArtKit")
	return art and art:FindFirstChild("TuneKit")
end

-- Pose une pièce du kit ; group : groupe animé de CarAnimator
local function piece(model: Model, name: string, cf: CFrame, scale: Vector3, group: string?): MeshPart?
	local folder = kit()
	local src = folder and folder:FindFirstChild(name)
	local m = Meta[name]
	if not (src and src:IsA("MeshPart") and m) then
		return nil
	end
	local p = src:Clone()
	p.Name = "tune"
	p.TextureID = ""
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Size = m.size * scale
	p.CFrame = cf * CFrame.new(m.center * scale)
	p:SetAttribute("Anim", group)
	p.Parent = model
	return p
end
CarTuning.piece = piece

-- Où poser un aileron : origine du kit dans le repère de la voiture, échelle, et s'il tient sur les montants d'origine
function CarTuning.mount(carId: string, item: Tuning.Item): (CFrame, number, boolean)
	local m = Mounts[carId]
	if not m then
		return CFrame.new(0, 2.5, 5.5), 1, false
	end
	local y = if m.post > 0 and item.post then m.post - item.post * m.scale else 0
	return CFrame.new(m.at + Vector3.new(0, y, 0)), m.scale, m.post > 0
end

-- Groupes animés ajoutés par l'aileron (mêmes champs que CarMeshKit.anim)
function CarTuning.anim(carId: string, spoilerId: string?): { [string]: any }?
	local item = if spoilerId then Tuning.byId.spoiler[spoilerId] else nil
	if not item or not item.moves then
		return nil
	end
	local cf, scale = CarTuning.mount(carId, item)
	local out = {}
	for group, move in item.moves do
		out[group] = { kind = move.kind, pivot = cf * (move.pivot * scale), axis = move.axis, amp = move.amp, speed = move.speed, dir = move.dir }
	end
	return out
end

local function spanX(p: BasePart): number
	local r = p.CFrame
	return math.abs(r.RightVector.X) * p.Size.X + math.abs(r.UpVector.X) * p.Size.Y + math.abs(r.LookVector.X) * p.Size.Z
end

local function putWheels(model: Model, info: any, item: Tuning.Item)
	local tyres: { [string]: { x: number, w: number } } = {}
	for _, p in model:GetChildren() do
		local group = p:GetAttribute("Anim")
		local a = if type(group) == "string" and info.anim then info.anim[group] else nil
		if p:IsA("BasePart") and a and a.kind == "wheel" then
			if p.Name == "tyre" then
				tyres[group :: string] = { x = p.Position.X, w = spanX(p) }
			end
			p:Destroy()
		elseif p.Name == "caliper" then
			p:Destroy()
		end
	end
	for group, a in info.anim or {} do
		if a.kind ~= "wheel" then
			continue
		end
		local t = tyres[group] or { x = a.pivot.X, w = a.r * 0.6 }
		local cf = CFrame.new(t.x, a.pivot.Y, a.pivot.Z)
		if a.pivot.X > 0 then
			cf *= CFrame.Angles(0, math.pi, 0) -- la face de la roue regarde dehors
		end
		for name, f in item.parts :: any do
			local p = piece(model, "W_" .. (item.mesh or item.id) .. "_" .. name, cf, Vector3.new(t.w / WHEEL_W, a.r, a.r), group)
			if p then
				coat(p, f, 1)
			end
		end
	end
end

local function putSpoiler(model: Model, carId: string, info: any, item: Tuning.Item, paint: (BasePart) -> ())
	for _, p in model:GetChildren() do
		local group = p:GetAttribute("Anim")
		local a = if type(group) == "string" and info.anim then info.anim[group] else nil
		if a and a.kind == "spoiler" then
			p:Destroy()
		end
	end
	local cf, scale, onPosts = CarTuning.mount(carId, item)
	local groups: { [string]: string } = {}
	for group, move in item.moves or {} do
		for _, name in move.parts do
			groups[name] = group
		end
	end
	for name, f in item.parts :: any do
		if name == "Leg" and onPosts and item.noLeg then
			continue
		end
		local p = piece(model, "S_" .. (item.mesh or item.id) .. "_" .. name, cf, Vector3.one * scale, groups[name])
		if p and f == true then
			paint(p)
		elseif p then
			coat(p, f, 1)
		end
	end
end

-- Pose le look sur un modèle que CarFactory vient de construire (racine à l'origine, échelle 1)
function CarTuning.apply(model: Model, carId: string, info: any, look: Look)
	local color = if look.c then Tuning.byId.paint[look.c] else nil
	local wheels = if look.w then Tuning.byId.wheels[look.w] else nil
	local spoiler = if look.s then Tuning.byId.spoiler[look.s] else nil
	local function paint(p: BasePart, k: number?)
		if color and color.finish then
			coat(p, color.finish, k or 1)
			if color.cycle then
				p:SetAttribute("Cycle", k or 1)
			end
		else
			local role = info.roles.paint
			p.Color, p.Material, p.Reflectance = role.color, role.material, role.reflectance or 0
			CarFinish.apply(p, "paint")
		end
	end
	if color then
		for _, p in model:GetChildren() do
			local k = if p:IsA("MeshPart") then follows(info, p.Name) else nil
			if k then
				paint(p :: MeshPart, k)
			end
		end
	end
	if wheels and kit() then
		putWheels(model, info, wheels)
	end
	if spoiler and kit() then
		putSpoiler(model, carId, info, spoiler, paint)
		model:SetAttribute("Spoiler", spoiler.id)
	end
	if color and color.cycle then
		model:SetAttribute("Paint", color.id)
	end
	model:SetAttribute("Engine", look.e)
end

return CarTuning
