--!strict
-- Assemble les figurines du gacha : les 39 pilotes (PilotConfig) et les 3 œufs, modélisés dans Blender
-- (blender/pilotkit.py). Le serveur copie ServerStorage.PilotKit vers ReplicatedStorage.ArtKit.PilotKit
-- (CarService.loadPilotKit) ; Config/PilotKitMeta donne la place de chaque pièce.
-- Un pilote : pivot aux pieds, l'avant vers -Z, ~5,5 studs de haut. Un œuf : pivot en bas au centre.
-- Chaque pièce porte l'attribut Group (Body, Head, ArmL, WingL, Cape...) : PilotAnim les fait bouger.
-- Sans le kit (place de test vide) : une silhouette simple aux couleurs du pilote.
-- Effets selon la rareté : étincelles (Rare+), aura et lumière (Légendaire+), fumée (Secret).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = script.Parent:WaitForChild("Config")
local PilotConfig = require(Config.PilotConfig)
local RarityConfig = require(Config.RarityConfig)
local Meta = require(Config.PilotKitMeta)

local PilotFactory = {}

local C = Color3.fromRGB
local V = Vector3.new

local function still(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
end

-- Pose les pièces du kit dans m. Rend la pièce principale du groupe `main`, ou nil si le kit manque.
local function assemble(m: Model, id: string, main: string): BasePart?
	local art = ReplicatedStorage:FindFirstChild("ArtKit")
	local kit = art and art:FindFirstChild("PilotKit")
	local meta = Meta[id]
	if not kit or not meta then
		return nil
	end
	local primary: BasePart? = nil
	for _, piece in meta.parts do
		local src = kit:FindFirstChild(piece.name)
		if src and src:IsA("MeshPart") then
			local p = src:Clone()
			still(p)
			p.Name = piece.group
			p.Size = piece.size
			p.CFrame = CFrame.new(piece.center)
			p:SetAttribute("Group", piece.group)
			if piece.kind == "tex" then
				p.Color = Color3.new(1, 1, 1)
				p.Material = Enum.Material.SmoothPlastic
				if piece.group == main then
					primary = p
				end
			else
				p.Color = piece.color
				p.CastShadow = false
				if piece.kind == "glow" then
					p.Material = Enum.Material.Neon
				else
					p.Material = Enum.Material.Glass
					p.Transparency = piece.alpha
				end
			end
			p.Parent = m
		end
	end
	return primary
end

local function block(m: Model, name: string, size: Vector3, at: Vector3, color: Color3, shape: Enum.PartType?): BasePart
	local p = Instance.new("Part")
	still(p)
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = CFrame.new(at)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p:SetAttribute("Group", name)
	p.Parent = m
	return p
end

-- Le pivot du modèle suit la pièce principale : on le ramène à l'origine (pieds, bas de l'œuf)
local function setPivot(m: Model, primary: BasePart)
	m.PrimaryPart = primary
	primary.PivotOffset = primary.CFrame:Inverse()
end

local function emitter(parent: Instance, name: string, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
end

local function fade(from: number, to: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(1, to) })
end

local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"

local function effects(p: PilotConfig.Pilot, body: BasePart)
	local rarity = RarityConfig.byId[p.rarity]
	local index = rarity.index
	if index >= 3 then
		emitter(body, "Sparkle", {
			Color = ColorSequence.new(rarity.color, C(255, 255, 255)),
			LightEmission = 1,
			Size = fade(0.35, 0),
			Lifetime = NumberRange.new(0.8, 1.4),
			Rate = 3 + index * 2,
			Speed = NumberRange.new(0.6, 1.4),
			SpreadAngle = Vector2.new(180, 180),
			Texture = SPARKLES,
		})
	end
	if index >= 5 then
		local light = Instance.new("PointLight")
		light.Color = rarity.color
		light.Range = 8
		light.Brightness = 0.45 -- plus fort, les tenues blanches (Reine des glaces, Vitesse) brûlent
		light.Parent = body
		emitter(body, "Aura", {
			Color = ColorSequence.new(rarity.color),
			LightEmission = 0.8,
			Transparency = fade(0.4, 1),
			Size = fade(0.5, 1.4),
			Lifetime = NumberRange.new(1, 1.6),
			Rate = 10,
			Speed = NumberRange.new(1, 2),
			Acceleration = V(0, 2.5, 0),
			SpreadAngle = Vector2.new(25, 25),
			EmissionDirection = Enum.NormalId.Top,
		})
	end
	if p.rarity == "Secret" then
		emitter(body, "Void", {
			Color = ColorSequence.new(C(20, 0, 20), p.accent),
			Transparency = fade(0.5, 1),
			Size = fade(0.8, 2.2),
			Lifetime = NumberRange.new(1.2, 2),
			Rate = 12,
			Speed = NumberRange.new(0.5, 1.2),
			SpreadAngle = Vector2.new(180, 180),
		})
	end
end

-- Modèle d'un pilote, pivot aux pieds, l'avant vers -Z. plain : sans effets (cartes du menu).
function PilotFactory.build(pilotId: string, plain: boolean?): Model
	local p = PilotConfig.byId[pilotId]
	assert(p, "PilotFactory : pilote inconnu " .. tostring(pilotId))
	local m = Instance.new("Model")
	m.Name = "Pilot_" .. p.id
	m:SetAttribute("PilotId", p.id)
	m:SetAttribute("Rarity", p.rarity)
	local body = assemble(m, p.id, "Body")
	if not body then
		body = block(m, "Body", V(1.8, 3.4, 1.1), V(0, 1.7, 0), p.suit)
		block(m, "Head", V(1.9, 1.9, 1.9), V(0, 4.4, 0), p.accent, Enum.PartType.Ball)
	end
	assert(body)
	setPivot(m, body)
	if not plain then
		effects(p, body)
	end
	if p.scale and p.scale ~= 1 then
		m:ScaleTo(p.scale)
	end
	return m
end

-- Figurine hors du gacha (personnages de NpcConfig) : pivot aux pieds, l'avant vers -Z
function PilotFactory.figure(id: string): Model
	local m = Instance.new("Model")
	m.Name = "Figure_" .. id
	m:SetAttribute("PilotId", id)
	local body = assemble(m, id, "Body")
	if not body then
		body = block(m, "Body", V(1.8, 3.4, 1.1), V(0, 1.7, 0), C(70, 110, 190))
		block(m, "Head", V(1.9, 1.9, 1.9), V(0, 4.4, 0), C(234, 184, 146), Enum.PartType.Ball)
	end
	assert(body)
	setPivot(m, body)
	return m
end

-- Modèle d'un œuf, pivot en bas au centre, ~4,5 studs de haut. Les fissures (Crack1..3) sont cachées.
function PilotFactory.egg(eggId: string): Model
	local egg = PilotConfig.eggById[eggId]
	assert(egg, "PilotFactory : œuf inconnu " .. tostring(eggId))
	local m = Instance.new("Model")
	m.Name = "Egg_" .. egg.id
	m:SetAttribute("EggId", egg.id)
	local shell = assemble(m, "egg_" .. egg.id, "Bottom")
	if not shell then
		shell = block(m, "Bottom", V(3, 3, 3), V(0, 2.2, 0), egg.color, Enum.PartType.Ball)
	end
	assert(shell)
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 5) == "Crack" then
			d.Transparency = 1
		end
	end
	setPivot(m, shell)
	if egg.id == "gold" then
		emitter(shell, "Sparkle", {
			Color = ColorSequence.new(C(255, 230, 120)),
			LightEmission = 1,
			Size = fade(0.3, 0),
			Lifetime = NumberRange.new(0.8, 1.2),
			Rate = 6,
			Speed = NumberRange.new(0.5, 1),
			SpreadAngle = Vector2.new(180, 180),
			Texture = SPARKLES,
		})
	end
	return m
end

-- Hauteur d'un pilote en studs, sans les ailes ni les halos, pour cadrer une caméra. arms : compte aussi
-- les bras et ce qu'ils tiennent (drapeau de Rita, éclair de Vitesse).
function PilotFactory.height(pilotId: string, arms: boolean?): number
	local meta = Meta[pilotId]
	local p = PilotConfig.byId[pilotId]
	local top = 0
	for _, piece in if meta then meta.parts else {} do
		local g = piece.group
		if g == "Body" or g == "Head" or (arms and (g == "ArmL" or g == "ArmR")) then
			top = math.max(top, piece.center.Y + piece.size.Y / 2)
		end
	end
	return (if top > 0 then top else 5.5) * (p and p.scale or 1)
end

return PilotFactory
