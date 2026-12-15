--!strict
-- Fabrique les pilotes du gacha (PilotConfig) et les 3 œufs, en pièces simples (style blocs du jeu).
-- Un pilote = combinaison + casque (full, open, bubble, cap) + sommet + accessoire de dos + couleurs :
-- les 39 pilotes ont tous une combinaison différente. Pivot aux pieds, l'avant vers -Z, ~5 studs de haut.
-- Effets selon la rareté : visière lumineuse (Épique+), étincelles (Rare+), aura (Légendaire+), fumée (Secret).
-- Utilisé par le serveur (pilotes sur le podium de la base, œufs) et le client (ouverture, panneau).

local Config = script.Parent:WaitForChild("Config")
local PilotConfig = require(Config.PilotConfig)
local RarityConfig = require(Config.RarityConfig)

local PilotFactory = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local PI = math.pi
local BALL = Enum.PartType.Ball
local CYL = Enum.PartType.Cylinder
local WEDGE = Enum.PartType.Wedge
local NEON = Enum.Material.Neon
local METAL = Enum.Material.Metal
local DARK = C(34, 36, 44)
local GREY = C(150, 155, 165)
local GOLD = C(255, 200, 50)

local function P(model: Model, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?, name: string?): BasePart
	local p: BasePart
	if shape == WEDGE then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		if shape then
			part.Shape = shape
		end
		p = part
	end
	p.Name = name or "Piece"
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

-- Petit visage (yeux et sourire) sur un plan avant à z = zFront
local function face(m: Model, at: CFrame, zFront: number, width: number)
	for _, sx in { -1, 1 } do
		P(m, V(0.17, 0.24, 0.05), at * CF(sx * width * 0.22, 0.08, zFront), DARK)
		P(m, V(0.07, 0.07, 0.04), at * CF(sx * width * 0.22 + 0.03, 0.14, zFront - 0.02), C(255, 255, 255))
	end
	P(m, V(width * 0.32, 0.07, 0.05), at * CF(0, -0.22, zFront), C(120, 50, 50))
end

------------------------------------------------------------------ casques
local HELMETS: { [string]: (Model, PilotConfig.Pilot, CFrame) -> () } = {}

HELMETS.full = function(m, p, H)
	P(m, V(1.95, 1.95, 1.95), H, p.suit:Lerp(C(255, 255, 255), 0.12), nil, BALL, "Helmet")
	P(m, V(0.34, 2.0, 2.0), H, p.accent, nil, CYL) -- bande du dessus, de l'avant à l'arrière
	P(m, V(1.4, 0.62, 0.3), H * CF(0, 0.02, -0.86), p.visor, nil, nil, "Visor").Reflectance = 0.25
	P(m, V(1.15, 0.42, 0.5), H * CF(0, -0.62, -0.55), p.suit:Lerp(DARK, 0.35))
end

HELMETS.open = function(m, p, H)
	P(m, V(1.95, 1.95, 1.95), H * CF(0, 0.12, 0.16), p.suit:Lerp(C(255, 255, 255), 0.12), nil, BALL, "Helmet")
	local skin = p.skin or C(236, 188, 150)
	P(m, V(1.25, 1.1, 0.5), H * CF(0, -0.18, -0.68), skin, nil, nil, "Face")
	face(m, H * CF(0, -0.18, 0), -0.95, 1.25)
	P(m, V(0.18, 2.02, 2.02), H * CF(0, 0.45, 0.1) * A(0, 0, PI / 2), p.accent, nil, CYL) -- sangle des lunettes
	for _, sx in { -1, 1 } do
		P(m, V(0.22, 0.48, 0.48), H * CF(sx * 0.3, 0.45, -0.86) * A(0, PI / 2, 0), p.visor, nil, CYL, "Visor").Reflectance = 0.3
	end
end

HELMETS.bubble = function(m, p, H)
	local skin = p.skin or C(236, 188, 150)
	P(m, V(1.3, 1.3, 1.3), H * CF(0, -0.12, 0), skin, nil, BALL, "Face")
	face(m, H * CF(0, -0.12, 0), -0.6, 1.1)
	local glass = P(m, V(2.3, 2.3, 2.3), H * CF(0, 0.02, 0), p.visor, Enum.Material.Glass, BALL, "Visor")
	glass.Transparency = 0.6
	P(m, V(0.3, 1.9, 1.9), H * CF(0, -0.98, 0) * A(0, 0, PI / 2), p.accent, METAL, CYL)
end

HELMETS.cap = function(m, p, H)
	local skin = p.skin or C(236, 188, 150)
	P(m, V(1.3, 1.3, 1.3), H * CF(0, -0.15, 0), skin, nil, nil, "Face")
	face(m, H * CF(0, -0.2, 0), -0.67, 1.3)
	local leather = p.suit:Lerp(C(70, 45, 30), 0.45)
	P(m, V(1.55, 1.5, 1.55), H * CF(0, 0.22, 0.05), leather, Enum.Material.Leather, BALL, "Helmet")
	for _, sx in { -1, 1 } do
		P(m, V(0.2, 0.75, 0.6), H * CF(sx * 0.7, -0.2, 0.08), leather, Enum.Material.Leather)
		P(m, V(0.26, 0.5, 0.5), H * CF(sx * 0.32, 0.42, -0.72) * A(0, PI / 2, 0), p.visor, nil, CYL, "Visor").Reflectance = 0.3
	end
	P(m, V(1.45, 0.12, 0.2), H * CF(0, 0.42, -0.66), DARK)
end

------------------------------------------------------------------ sommets (H = centre du casque)
local TOPS: { [string]: (Model, PilotConfig.Pilot, CFrame) -> () } = {}

TOPS.fin = function(m, p, H)
	P(m, V(0.18, 0.75, 1.6), H * CF(0, 1.05, 0.25), p.accent, nil, WEDGE)
end
TOPS.horns = function(m, p, H)
	for _, sx in { -1, 1 } do
		local base = H * CF(sx * 0.72, 0.62, 0) * A(0, 0, -sx * 0.55)
		P(m, V(0.34, 0.6, 0.34), base, C(240, 230, 205))
		P(m, V(0.22, 0.45, 0.22), base * CF(0, 0.45, 0) * A(0, 0, sx * 0.4), C(240, 230, 205))
	end
end
TOPS.cat = function(m, p, H)
	for _, sx in { -1, 1 } do
		P(m, V(0.62, 0.62, 0.18), H * CF(sx * 0.52, 0.78, 0) * A(0, 0, PI / 4), p.suit)
		P(m, V(0.36, 0.36, 0.2), H * CF(sx * 0.52, 0.78, -0.02) * A(0, 0, PI / 4), p.accent)
	end
end
TOPS.bunny = function(m, p, H)
	for _, sx in { -1, 1 } do
		local cf = H * CF(sx * 0.36, 1.45, 0.05) * A(0, 0, -sx * 0.15)
		P(m, V(0.34, 1.3, 0.16), cf, p.suit)
		P(m, V(0.18, 1.0, 0.18), cf * CF(0, -0.05, -0.01), C(255, 170, 200))
	end
end
TOPS.crown = function(m, p, H)
	P(m, V(0.36, 1.35, 1.35), H * CF(0, 0.92, 0) * A(0, 0, PI / 2), GOLD, METAL, CYL)
	for i = 0, 4 do
		local a = i / 5 * PI * 2
		P(m, V(0.34, 0.34, 0.12), H * A(0, a, 0) * CF(0, 1.2, -0.6) * A(0, 0, PI / 4), GOLD, METAL)
		P(m, V(0.18, 0.18, 0.18), H * A(0, a, 0) * CF(0, 0.92, -0.69), C(220, 30, 60), NEON, BALL)
	end
end
TOPS.halo = function(m, p, H)
	for i = 0, 13 do
		local a = i / 14 * PI * 2
		P(m, V(0.26, 0.26, 0.26), H * CF(math.cos(a) * 0.8, 1.45, math.sin(a) * 0.8), C(255, 240, 170), NEON, BALL)
	end
end
TOPS.mohawk = function(m, p, H)
	for i = -2, 2 do
		local h = 0.55 - math.abs(i) * 0.08
		P(m, V(0.2, h, 0.3), H * CF(0, 0.95 + h / 2 - 0.1, i * 0.3) * A(-i * 0.25, 0, 0), p.accent)
	end
end
TOPS.antenna = function(m, p, H)
	P(m, V(0.9, 0.08, 0.08), H * CF(0.45, 1.2, 0.1) * A(0, 0, PI / 2), GREY, METAL, CYL)
	P(m, V(0.28, 0.28, 0.28), H * CF(0.45, 1.68, 0.1), p.accent, NEON, BALL)
end
TOPS.star = function(m, p, H)
	for _, r in { 0, PI / 4 } do
		P(m, V(0.72, 0.72, 0.14), H * CF(0, 1.4, 0) * A(0, 0, r), p.accent, NEON)
	end
end
TOPS.flame = function(m, p, H)
	P(m, V(0.95, 0.5, 0.95), H * CF(0, 0.98, 0.05), C(255, 110, 30), NEON)
	P(m, V(0.62, 0.45, 0.62), H * CF(0, 1.38, 0.1) * A(0, PI / 4, 0), C(255, 190, 40), NEON)
	P(m, V(0.3, 0.4, 0.3), H * CF(0, 1.72, 0.15), C(255, 245, 200), NEON)
end
TOPS.plume = function(m, p, H)
	for i, s in { 0.55, 0.5, 0.42, 0.34 } do
		local t = (i - 1) / 3
		P(m, V(s, s, s * 1.2), H * CF(0, 1.0 + math.sin(t * PI * 0.8) * 0.5, 0.1 + t * 1.2), p.accent, nil, BALL)
	end
end
TOPS.nemes = function(m, p, H)
	for _, sx in { -1, 1 } do
		for j = 0, 3 do
			P(m, V(0.16, 0.32, 0.95), H * CF(sx * 0.98, 0.15 - j * 0.32, 0.1), if j % 2 == 0 then p.accent else p.suit)
		end
	end
	P(m, V(0.3, 1.98, 1.98), H * CF(0, 0.55, 0) * A(0, 0, PI / 2), p.accent, METAL, CYL)
	P(m, V(0.3, 0.3, 0.3), H * CF(0, 0.55, -0.98), C(40, 120, 220), NEON, BALL)
end
TOPS.kabuto = function(m, p, H)
	for _, sx in { -1, 1 } do
		P(m, V(0.12, 1.15, 0.22), H * CF(sx * 0.38, 1.0, -0.72) * A(0, 0, -sx * 0.5), GOLD, METAL)
	end
	P(m, V(0.34, 0.34, 0.34), H * CF(0, 0.62, -0.9), C(230, 40, 40), NEON, BALL)
end
TOPS.tricorn = function(m, p, H)
	P(m, V(0.18, 2.4, 2.4), H * CF(0, 0.72, 0) * A(0, 0, PI / 2), DARK, nil, CYL)
	P(m, V(1.3, 0.55, 1.3), H * CF(0, 1.05, 0), DARK)
	P(m, V(1.34, 0.1, 1.34), H * CF(0, 0.84, 0), GOLD, METAL)
	P(m, V(0.5, 0.5, 0.06), H * CF(0, 1.05, -0.66), C(245, 245, 240))
end
TOPS.spikes = function(m, p, H)
	for i = -1, 1 do
		P(m, V(0.3, 0.55, 0.55), H * CF(0, 0.98, i * 0.48) * A(PI / 4, 0, 0), C(70, 72, 80), METAL)
	end
end
TOPS.crystal = function(m, p, H)
	P(m, V(0.38, 1.1, 0.38), H * CF(0, 1.25, 0) * A(0, PI / 4, 0), p.accent, NEON)
	for _, sx in { -1, 1 } do
		P(m, V(0.28, 0.75, 0.28), H * CF(sx * 0.4, 1.05, 0.1) * A(0, PI / 4, -sx * 0.4), p.accent:Lerp(C(255, 255, 255), 0.3), NEON)
	end
end
TOPS.wingtips = function(m, p, H)
	for _, sx in { -1, 1 } do
		P(m, V(0.1, 0.45, 1.0), H * CF(sx * 1.0, 0.35, 0.2) * A(0.35, 0, -sx * 0.45), p.accent, METAL)
		P(m, V(0.1, 0.3, 0.7), H * CF(sx * 1.08, 0.62, 0.35) * A(0.45, 0, -sx * 0.6), p.accent:Lerp(C(255, 255, 255), 0.35), METAL)
	end
end
TOPS.gear = function(m, p, H)
	local c = H * CF(0, 1.2, 0.1)
	P(m, V(0.22, 1.0, 1.0), c * A(0, PI / 2, 0), p.accent, METAL, CYL)
	for i = 0, 7 do
		P(m, V(0.24, 0.26, 0.2), c * A(0, 0, i / 8 * PI * 2) * CF(0, 0.55, 0), p.accent, METAL)
	end
	P(m, V(0.26, 0.36, 0.36), c * A(0, PI / 2, 0), DARK, nil, CYL)
end

------------------------------------------------------------------ accessoires de dos
local BACKS: { [string]: (Model, PilotConfig.Pilot) -> () } = {}

BACKS.cape = function(m, p)
	P(m, V(2.0, 3.0, 0.12), CF(0, 2.45, 0.8) * A(-0.14, 0, 0), p.accent, Enum.Material.Fabric)
	P(m, V(2.2, 0.3, 0.4), CF(0, 3.85, 0.65), p.accent:Lerp(DARK, 0.3))
end
BACKS.wings = function(m, p)
	for _, sx in { -1, 1 } do
		for j, len in { 2.4, 1.9, 1.4 } do
			local y = 3.7 - j * 0.38
			P(m, V(len, 0.34, 0.12), CF(sx * (0.9 + len / 2), y, 0.85) * A(0, -sx * 0.35, sx * (0.45 - j * 0.12)), if j == 1 then p.accent else p.accent:Lerp(C(255, 255, 255), j * 0.2))
		end
	end
end
BACKS.jetpack = function(m, p)
	P(m, V(1.4, 1.5, 0.7), CF(0, 3.0, 0.95), GREY, METAL)
	for _, sx in { -1, 1 } do
		P(m, V(1.7, 0.6, 0.6), CF(sx * 0.48, 2.85, 1.38) * A(0, 0, PI / 2), C(200, 205, 215), METAL, CYL)
		P(m, V(0.5, 0.5, 0.5), CF(sx * 0.48, 1.85, 1.38), C(255, 140, 40), NEON, BALL)
	end
end
BACKS.scarf = function(m, p)
	P(m, V(0.32, 1.5, 1.5), CF(0, 3.88, 0) * A(0, 0, PI / 2), p.accent, Enum.Material.Fabric, CYL)
	P(m, V(0.5, 0.14, 1.7), CF(0.35, 3.7, 1.35) * A(0.3, 0.15, 0), p.accent, Enum.Material.Fabric)
	P(m, V(0.4, 0.14, 1.2), CF(-0.2, 3.55, 1.2) * A(0.5, -0.2, 0), p.accent:Lerp(DARK, 0.2), Enum.Material.Fabric)
end
BACKS.flag = function(m, p)
	P(m, V(3.4, 0.1, 0.1), CF(0.75, 4.1, 0.9) * A(0, 0, PI / 2), GREY, METAL, CYL)
	for i = 0, 2 do
		for j = 0, 1 do
			P(m, V(0.06, 0.45, 0.48), CF(0.75, 5.35 - j * 0.45, 1.2 + i * 0.48), if (i + j) % 2 == 0 then C(250, 250, 250) else C(25, 25, 30))
		end
	end
end
BACKS.tail = function(m, p)
	local pts = { { 0.5, 2.15, 0.85 }, { 0.42, 1.85, 1.35 }, { 0.34, 1.7, 1.85 }, { 0.26, 1.8, 2.3 } }
	for i, t in pts do
		P(m, V(t[1], t[1], 0.6), CF(0, t[2], t[3]) * A(0.2 * i, 0, 0), if i % 2 == 0 then p.accent else p.suit)
	end
	P(m, V(0.3, 0.55, 0.3), CF(0, 2.15, 2.5) * A(-0.3, 0, 0), p.accent, nil, WEDGE)
end
BACKS.shield = function(m, p)
	P(m, V(0.25, 1.9, 1.9), CF(0, 3.0, 0.85) * A(0, PI / 2, 0), p.accent, METAL, CYL)
	P(m, V(0.28, 1.4, 1.4), CF(0, 3.0, 0.9) * A(0, PI / 2, 0), p.suit, METAL, CYL)
	P(m, V(0.5, 0.5, 0.5), CF(0, 3.0, 1.0), GOLD, METAL, BALL)
end
BACKS.katana = function(m, p)
	local cf = CF(0, 3.0, 0.78) * A(0, 0, 0.6)
	P(m, V(0.12, 2.6, 0.32), cf * CF(0, -0.3, 0), C(225, 230, 240), METAL)
	P(m, V(0.5, 0.1, 0.42), cf * CF(0, 1.02, 0), GOLD, METAL)
	P(m, V(0.2, 0.8, 0.26), cf * CF(0, 1.47, 0), p.accent)
end
BACKS.exhaust = function(m, p)
	P(m, V(1.5, 1.2, 0.55), CF(0, 3.0, 0.85), DARK, METAL)
	for _, sx in { -1, 1 } do
		P(m, V(1.6, 0.36, 0.36), CF(sx * 0.5, 4.0, 0.95) * A(0, 0, PI / 2), C(190, 195, 205), METAL, CYL)
		P(m, V(0.3, 0.38, 0.38), CF(sx * 0.5, 4.85, 0.95) * A(0, 0, PI / 2), p.accent, NEON, CYL)
	end
end
BACKS.orbs = function(m, p)
	for _, at in { V(-1.7, 4.4, 0.3), V(1.7, 4.1, 0.3), V(0, 6.2, 0.6) } do
		P(m, V(0.55, 0.55, 0.55), CF(at), p.accent, NEON, BALL, "Orb")
	end
end

------------------------------------------------------------------ effets de rareté
local function effects(m: Model, p: PilotConfig.Pilot, torso: BasePart)
	local rarity = RarityConfig.byId[p.rarity]
	local index = rarity.index
	if index >= 4 then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Visor" and d.Transparency < 0.5 then
				d.Material = NEON
			end
		end
	end
	if index >= 3 then
		local e = Instance.new("ParticleEmitter")
		e.Name = "Sparkle"
		e.Color = ColorSequence.new(rarity.color, C(255, 255, 255))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.8, 1.4)
		e.Rate = 3 + index * 2
		e.Speed = NumberRange.new(0.6, 1.4)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Parent = torso
	end
	if index >= 5 then
		local light = Instance.new("PointLight")
		light.Color = rarity.color
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = torso
		local ring = Instance.new("ParticleEmitter")
		ring.Name = "Aura"
		ring.Color = ColorSequence.new(rarity.color)
		ring.LightEmission = 0.8
		ring.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		ring.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.4) })
		ring.Lifetime = NumberRange.new(1, 1.6)
		ring.Rate = 10
		ring.Speed = NumberRange.new(1, 2)
		ring.Acceleration = V(0, 2.5, 0)
		ring.SpreadAngle = Vector2.new(25, 25)
		ring.EmissionDirection = Enum.NormalId.Top
		ring.Parent = torso
	end
	if p.rarity == "Secret" then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "Void"
		smoke.Color = ColorSequence.new(C(20, 0, 20), p.accent)
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.2) })
		smoke.Lifetime = NumberRange.new(1.2, 2)
		smoke.Rate = 12
		smoke.Speed = NumberRange.new(0.5, 1.2)
		smoke.SpreadAngle = Vector2.new(180, 180)
		smoke.Parent = torso
	end
end

-- Modèle d'un pilote, pivot aux pieds, l'avant vers -Z.
function PilotFactory.build(pilotId: string): Model
	local p = PilotConfig.byId[pilotId]
	assert(p, "PilotFactory : pilote inconnu " .. tostring(pilotId))
	local m = Instance.new("Model")
	m.Name = "Pilot_" .. p.id
	m:SetAttribute("PilotId", p.id)
	m:SetAttribute("Rarity", p.rarity)
	local boots = p.suit:Lerp(DARK, 0.7)
	for _, sx in { -1, 1 } do
		P(m, V(0.9, 0.45, 1.1), CF(sx * 0.5, 0.225, -0.05), boots)
		P(m, V(0.85, 1.6, 0.95), CF(sx * 0.5, 1.25, 0), p.suit)
		P(m, V(0.12, 1.4, 0.97), CF(sx * 0.9, 1.3, 0), p.accent) -- bande sur le côté de la jambe
		local arm = CF(sx * 1.42, 2.95, 0) * A(0, 0, sx * 0.08)
		P(m, V(0.66, 1.7, 0.76), arm, p.suit)
		P(m, V(0.72, 0.45, 0.82), arm * CF(0, -0.85, 0), p.accent:Lerp(DARK, 0.25)) -- gant
		P(m, V(0.8, 0.35, 0.86), arm * CF(0, 0.75, 0), p.accent) -- épaulette
	end
	local torso = P(m, V(2.1, 1.8, 1.15), CF(0, 2.95, 0), p.suit, nil, nil, "Torso")
	P(m, V(2.14, 0.3, 1.19), CF(0, 2.2, 0), p.accent:Lerp(DARK, 0.15)) -- ceinture
	P(m, V(0.5, 0.25, 0.08), CF(0, 2.2, -0.62), GOLD, METAL) -- boucle
	local patch = P(m, V(0.95, 0.85, 0.06), CF(0, 3.15, -0.6), C(250, 250, 250), nil, nil, "Number")
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(100, 90)
	sg.LightInfluence = 0
	sg.Parent = patch
	local num = Instance.new("TextLabel")
	num.BackgroundTransparency = 1
	num.Size = UDim2.fromScale(1, 1)
	num.Font = Enum.Font.FredokaOne
	num.TextScaled = true
	num.Text = tostring(p.number)
	num.TextColor3 = p.suit:Lerp(DARK, 0.2)
	num.Parent = sg
	P(m, V(0.9, 0.3, 0.9), CF(0, 3.95, 0), p.accent:Lerp(DARK, 0.3), nil, CYL).CFrame = CF(0, 3.95, 0) * A(0, 0, PI / 2) -- col
	local H = CF(0, 4.95, 0)
	local helmet = HELMETS[p.helmet] or HELMETS.full
	helmet(m, p, H)
	if p.top and TOPS[p.top] then
		TOPS[p.top](m, p, H)
	end
	if p.back and BACKS[p.back] then
		BACKS[p.back](m, p)
	end
	effects(m, p, torso)
	m.PrimaryPart = torso
	torso.PivotOffset = torso.CFrame:Inverse() -- pivot du modèle aux pieds (avec un PrimaryPart, WorldPivot ne compte pas)
	if p.scale and p.scale ~= 1 then
		m:ScaleTo(p.scale)
	end
	return m
end

------------------------------------------------------------------ œufs
-- Bande autour de l'œuf à la hauteur h (depuis le centre) : ellipsoïde de demi-axes a (x, z) et b (y)
local function band(m: Model, center: CFrame, a: number, b: number, h: number, thick: number, color: Color3, material: Enum.Material?)
	local r = a * math.sqrt(math.max(0, 1 - (h / b) ^ 2)) + 0.05
	return P(m, V(thick, r * 2, r * 2), center * CF(0, h, 0) * A(0, 0, PI / 2), color, material, CYL)
end

local function onShell(center: CFrame, a: number, b: number, h: number, angle: number, out: number?): CFrame
	local r = a * math.sqrt(math.max(0, 1 - (h / b) ^ 2)) + (out or 0)
	return center * A(0, angle, 0) * CF(0, h, -r)
end

-- Modèle d'un œuf, pivot en bas au centre, ~4.2 studs de haut.
function PilotFactory.egg(eggId: string): Model
	local egg = PilotConfig.eggById[eggId]
	assert(egg, "PilotFactory : œuf inconnu " .. tostring(eggId))
	local m = Instance.new("Model")
	m.Name = "Egg_" .. egg.id
	m:SetAttribute("EggId", egg.id)
	local a, b = 1.6, 2.1
	local center = CF(0, b, 0)
	local shell = P(m, V(a * 2, b * 2, a * 2), center, egg.color, METAL, nil, "Shell")
	shell.Reflectance = 0.12
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = shell
	if egg.id == "bronze" then
		for _, h in { -0.55, 0.45 } do
			band(m, center, a, b, h, 0.32, egg.accent, METAL)
			for i = 0, 9 do
				P(m, V(0.2, 0.2, 0.2), onShell(center, a, b, h, i / 10 * PI * 2, 0.08), C(240, 190, 120), METAL, BALL)
			end
		end
		P(m, V(0.5, 0.25, 0.5), center * CF(0, b - 0.05, 0), egg.accent, METAL, CYL).CFrame = center * CF(0, b - 0.05, 0) * A(0, 0, PI / 2)
	elseif egg.id == "silver" then
		band(m, center, a, b, -0.25, 0.42, egg.accent, METAL)
		band(m, center, a, b, -0.25, 0.14, C(90, 170, 255), NEON)
		for i = 0, 3 do
			P(m, V(0.48, 0.48, 0.2), onShell(center, a, b, 0.75, i / 4 * PI * 2 + PI / 4, 0.02) * A(0, 0, PI / 4), C(110, 190, 255), NEON)
		end
		for _, r in { 0, PI / 4 } do
			P(m, V(0.55, 0.55, 0.1), center * CF(0, b + 0.12, 0) * A(PI / 2, 0, r), C(200, 230, 255), NEON)
		end
	else
		band(m, center, a, b, -0.1, 0.4, egg.accent, METAL)
		for i = 0, 11 do
			P(m, V(0.32, 0.32, 0.12), onShell(center, a, b, 0.22, i / 12 * PI * 2, -0.02) * A(0, 0, PI / 4), egg.accent, METAL)
		end
		for i = 0, 2 do
			P(m, V(0.42, 0.42, 0.42), onShell(center, a, b, 0.85, i / 3 * PI * 2, -0.05), C(230, 30, 60), NEON, BALL)
		end
		for i = 0, 4 do
			local ang = i / 5 * PI * 2
			P(m, V(0.24, 0.24, 0.1), center * A(0, ang, 0) * CF(0, b - 0.05, -0.32) * A(0, 0, PI / 4), C(255, 240, 160), NEON)
		end
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(C(255, 230, 120))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.8, 1.2)
		e.Rate = 6
		e.Speed = NumberRange.new(0.5, 1)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Parent = shell
	end
	m.PrimaryPart = shell
	shell.PivotOffset = shell.CFrame:Inverse() -- pivot en bas au centre
	return m
end

return PilotFactory
