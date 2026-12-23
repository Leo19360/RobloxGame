--!strict
-- Effets spectaculaires d'une voiture (client) : thème de sa zone, puissance selon sa rareté
-- (Config/CarFx.TIER) et signatures propres aux voitures les plus rares (CarFx.overrides).
-- Tout est accroché à la racine invisible de la voiture (Root), donc suit la voiture sans calcul ;
-- seuls les cercles, comètes, éclairs et ondes de choc sont recalculés à chaque image (update).
-- CarAnimator crée les effets (attach), les allume pour les voitures proches (setActive) et les fait vivre.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local CarFx = require(Shared.Config.CarFx) :: any

local CarVfx = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local GLOW = "rbxasset://textures/particles/forcefield_glow_main.dds"
local TAU = math.pi * 2
local K = 0.5523 -- quart de cercle en courbe de Bézier

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 120)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 50)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 140)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(60, 190, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 90, 255)),
})

export type Fx = {
	hover: number,
	setActive: (boolean) -> (),
	update: (t: number, dt: number, speed: number, hoverNow: number) -> (),
}

local function seq(a: number, b: number): NumberSequence
	return NumberSequence.new(a, b)
end

local function att(root: BasePart, name: string, pos: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos
	a.Parent = root
	return a
end

local function particles(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "CarVfx"
	e.Rate = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function beam(a0: Attachment, a1: Attachment, color: ColorSequence, width: number, parent: Instance): Beam
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Color = color
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Width0 = width
	b.Width1 = width
	b.FaceCamera = true
	b.Segments = 16
	b.Enabled = false
	b.Parent = parent
	return b
end

-- Cercle de 4 courbes de Bézier (attachements dont l'axe X suit la tangente)
type Ring = { atts: { Attachment }, beams: { Beam } }
local function ring(root: BasePart, color: ColorSequence, width: number): Ring
	local r: Ring = { atts = {}, beams = {} }
	for i = 1, 4 do
		r.atts[i] = att(root, "VfxRing", Vector3.zero)
	end
	for i = 1, 4 do
		r.beams[i] = beam(r.atts[i], r.atts[i % 4 + 1], color, width, root)
	end
	return r
end
local function placeRing(r: Ring, center: Vector3, radius: number, a0: number)
	for i = 1, 4 do
		local a = a0 + (i - 1) * TAU / 4
		local pos = center + Vector3.new(math.cos(a), 0, math.sin(a)) * radius
		local tan = Vector3.new(-math.sin(a), 0, math.cos(a))
		r.atts[i].CFrame = CFrame.fromMatrix(pos, tan, Vector3.yAxis)
	end
	for _, b in r.beams do
		b.CurveSize0 = K * radius
		b.CurveSize1 = K * radius
	end
end

-- Ambiance du thème (particules qui sortent de la caisse)
local AMBIENT: { [string]: (ParticleEmitter, any) -> number } = {
	sand = function(e, th)
		e.Texture = SMOKE
		e.Color = ColorSequence.new(th.dust)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
		e.Transparency = seq(0.45, 1)
		e.Lifetime = NumberRange.new(1.6, 2.6)
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(70, 70)
		e.Acceleration = Vector3.new(3, 0.6, 0)
		e.RotSpeed = NumberRange.new(-120, 120)
		return 8
	end,
	snow = function(e, th)
		e.Texture = SPARK
		e.Color = ColorSequence.new(th.alt, th.main)
		e.LightEmission = 0.6
		e.Size = seq(0.35, 0.1)
		e.Lifetime = NumberRange.new(2, 3)
		e.Speed = NumberRange.new(1, 2.5)
		e.SpreadAngle = Vector2.new(60, 60)
		e.Acceleration = Vector3.new(0.4, -0.6, 0)
		e.RotSpeed = NumberRange.new(-90, 90)
		return 14
	end,
	embers = function(e, th)
		e.Texture = SPARK
		e.Color = ColorSequence.new(th.alt, th.main)
		e.LightEmission = 1
		e.Size = seq(0.3, 0)
		e.Lifetime = NumberRange.new(1, 1.8)
		e.Speed = NumberRange.new(3, 6)
		e.SpreadAngle = Vector2.new(30, 30)
		e.Acceleration = Vector3.new(0, 2, 0)
		return 18
	end,
	spores = function(e, th)
		e.Texture = GLOW
		e.Color = ColorSequence.new(th.main, th.alt)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(2.5, 3.5)
		e.Speed = NumberRange.new(0.6, 1.6)
		e.SpreadAngle = Vector2.new(80, 80)
		e.Drag = 0.5
		return 10
	end,
	candy = function(e, _th)
		e.Texture = SPARK
		e.Color = RAINBOW
		e.LightEmission = 0.8
		e.Size = seq(0.5, 0.1)
		e.Lifetime = NumberRange.new(1.2, 2)
		e.Speed = NumberRange.new(3, 5)
		e.SpreadAngle = Vector2.new(50, 50)
		e.Acceleration = Vector3.new(0, -3, 0)
		e.RotSpeed = NumberRange.new(-200, 200)
		return 14
	end,
	relic = function(e, th)
		e.Texture = SPARK
		e.Color = ColorSequence.new(th.main, th.alt)
		e.LightEmission = 1
		e.Size = seq(0.4, 0)
		e.Lifetime = NumberRange.new(2, 3)
		e.Speed = NumberRange.new(1, 2)
		e.SpreadAngle = Vector2.new(20, 20)
		e.Acceleration = Vector3.new(0, 1.2, 0)
		return 12
	end,
	stars = function(e, th)
		e.Texture = SPARK
		e.Color = ColorSequence.new(Color3.new(1, 1, 1), th.main)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(1.5, 2.5)
		e.Speed = NumberRange.new(0.3, 1)
		e.SpreadAngle = Vector2.new(90, 90)
		return 16
	end,
	feathers = function(e, th)
		e.Texture = GLOW
		e.Color = ColorSequence.new(th.alt, th.main)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.7), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(2, 3)
		e.Speed = NumberRange.new(1, 2)
		e.SpreadAngle = Vector2.new(40, 40)
		e.Acceleration = Vector3.new(0, 1, 0)
		return 12
	end,
}

function CarVfx.attach(model: Model, root: BasePart, info: any): Fx?
	local car = CarConfig.byId[model:GetAttribute("CarId") :: string? or ""]
	if not car or model:GetAttribute("Mystery") then
		return nil
	end
	local rarity = RarityConfig.byId[car.rarity]
	local tier = rarity and rarity.index or 1
	local base = CarFx.themes[car.zone] or CarFx.themes[1]
	local ov = CarFx.overrides[car.id] or {}
	local th = {
		main = ov.main or base.main,
		alt = ov.alt or base.alt,
		dust = ov.dust or base.dust,
		ambient = ov.ambient or base.ambient,
	}
	local T = CarFx.TIER
	local scale = model:GetScale()
	local size = (info.size :: Vector3) * scale
	local W, H, L = size.X, size.Y, size.Z
	local R = math.max(W, L) * 0.56
	local mainSeq = if ov.rainbow then RAINBOW else ColorSequence.new(th.main, th.alt)

	-- l'ancien effet de rareté (serveur) laisse la place à celui-ci
	for _, d in model:GetDescendants() do
		if d.Name == "RarityParticles" or d.Name == "DivineRays" then
			(d :: ParticleEmitter).Enabled = false
		elseif d.Name == "UnderGlow" and d:IsA("BasePart") then
			d.Transparency = 1
		elseif d.Name == "RarityFx" then
			for _, l in d:GetChildren() do
				if l:IsA("PointLight") then
					l.Enabled = false
				end
			end
		end
	end

	local emits: { { e: ParticleEmitter, rate: number, moving: boolean? } } = {}
	local toggles: { Instance } = {} -- Beams, Trails, lumières
	local function addEmit(e: ParticleEmitter, rate: number, moving: boolean?)
		table.insert(emits, { e = e, rate = rate, moving = moving })
	end

	-- roues (pivots de CarMeshKit.anim) : poussière et traînées
	local wheels: { Vector3 } = {}
	for _, a in info.anim or {} do
		if a.kind == "wheel" then
			table.insert(wheels, Vector3.new(a.pivot.X, 0, a.pivot.Z) * scale)
		end
	end
	if #wheels == 0 then
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				table.insert(wheels, Vector3.new(sx * W * 0.38, 0, sz * L * 0.32))
			end
		end
	end
	for _, w in wheels do
		local a = att(root, "VfxWheel", w + Vector3.new(0, 0.2, 0))
		a.CFrame = CFrame.lookAt(a.Position, a.Position + Vector3.new(0, 0.6, 1))
		addEmit(particles(a, {
			Texture = SMOKE, Color = ColorSequence.new(th.dust), Size = NumberSequence.new(0.8, 2.6),
			Transparency = seq(0.5, 1), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(2, 4),
			SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Front, RotSpeed = NumberRange.new(-90, 90),
		}), 16, true)
		if tier >= T.trails and w.Z > 0 then -- roues arrière : ruban lumineux au sol
			local a0 = att(root, "VfxTrail0", w + Vector3.new(-0.5, 0.08, 0))
			local a1 = att(root, "VfxTrail1", w + Vector3.new(0.5, 0.08, 0))
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Color = mainSeq
			tr.LightEmission = 1
			tr.Lifetime = 0.45 + tier * 0.06
			tr.Transparency = seq(0.1, 1)
			tr.MinLength = 0.05
			tr.Enabled = false
			tr.Parent = root
			table.insert(toggles, tr)
		end
	end

	if tier >= T.ambient then
		local e = particles(root, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, EmissionDirection = Enum.NormalId.Top })
		local rate = (AMBIENT[th.ambient] or AMBIENT.stars)(e, th)
		addEmit(e, rate * (0.6 + tier * 0.12))
	end
	if tier >= T.underglow then
		local l = Instance.new("PointLight")
		l.Color = th.main
		l.Range = math.max(W, L) * 0.9
		l.Brightness = if model:GetAttribute("Showroom") then 0.3 else 1.1 -- plateau sombre de la roulette : simple reflet
		l.Shadows = false
		l.Enabled = false
		l.Parent = att(root, "VfxGlow", Vector3.new(0, 0.5, 0))
		table.insert(toggles, l)
	end
	if tier >= T.aura then
		addEmit(particles(root, {
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top,
			Texture = SPARK, Color = mainSeq, LightEmission = 1, Size = NumberSequence.new(0.7, 0),
			Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(3, 6), Acceleration = Vector3.new(0, 4, 0),
			SpreadAngle = Vector2.new(20, 20),
		}), 14 + tier * 5)
		addEmit(particles(root, {
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, EmissionDirection = Enum.NormalId.Top,
			Texture = GLOW, Color = ColorSequence.new(th.main), LightEmission = 1, Transparency = seq(0.6, 1),
			Size = NumberSequence.new(H * 0.5, H * 0.9), Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(1, 2),
		}), 6)
	end
	if ov.lava then -- flammes qui lèchent la caisse et sol rougeoyant
		addEmit(particles(root, {
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, EmissionDirection = Enum.NormalId.Top,
			Texture = FIRE, Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 60, 10)), LightEmission = 1,
			Size = NumberSequence.new(1.4, 0), Transparency = seq(0.2, 1), Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(3, 6),
		}), 40)
	end

	-- éléments mobiles
	local groundRing: Ring? = nil
	local innerRing: Ring? = nil
	if tier >= T.ring then
		groundRing = ring(root, mainSeq, 0.35)
		innerRing = ring(root, ColorSequence.new(th.alt), 0.18)
		for _, b in (groundRing :: Ring).beams do
			table.insert(toggles, b)
		end
		for _, b in (innerRing :: Ring).beams do
			table.insert(toggles, b)
		end
	end
	local burst: ParticleEmitter? = nil
	if tier >= T.bursts then
		burst = particles(att(root, "VfxBurst", Vector3.new(0, H * 0.6, 0)), {
			Texture = SPARK, Color = mainSeq, LightEmission = 1, Size = NumberSequence.new(0.8, 0),
			Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(180, 180), Drag = 2,
		})
	end
	type Orb = { a: Attachment, b: Attachment, k: number }
	local orbs: { Orb } = {}
	if tier >= T.orbit then
		for k = 1, 3 do
			local a = att(root, "VfxOrb", Vector3.zero)
			local b = att(root, "VfxOrb", Vector3.zero)
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a, b
			tr.Color = mainSeq
			tr.LightEmission = 1
			tr.Lifetime = 0.6
			tr.Transparency = seq(0, 1)
			tr.WidthScale = seq(1, 0)
			tr.Enabled = false
			tr.Parent = root
			table.insert(toggles, tr)
			table.insert(orbs, { a = a, b = b, k = k })
		end
	end
	type Bolt = { pts: { Attachment }, beams: { Beam } }
	local bolts: { Bolt } = {}
	if tier >= T.lightning then
		local col = ColorSequence.new(ov.lightning or th.alt)
		for _ = 1, 2 do
			local bolt: Bolt = { pts = {}, beams = {} }
			for i = 1, 4 do
				bolt.pts[i] = att(root, "VfxBolt", Vector3.zero)
			end
			for i = 1, 3 do
				local b = beam(bolt.pts[i], bolt.pts[i + 1], col, 0.18, root)
				b.Segments = 2
				table.insert(bolt.beams, b)
			end
			table.insert(bolts, bolt)
		end
	end
	local wave: Ring? = nil
	if tier >= T.shockwave then
		wave = ring(root, ColorSequence.new(th.alt), 0.6)
	end
	if tier >= T.pillar then
		local a0 = att(root, "VfxPillar0", Vector3.new(0, 0, 0))
		local a1 = att(root, "VfxPillar1", Vector3.new(0, 40, 0))
		local b = beam(a0, a1, ColorSequence.new(ov.pillar or th.main), W * 1.1, root)
		b.Width1 = W * 0.25
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(1, 1) })
		table.insert(toggles, b)
		addEmit(particles(a0, {
			Texture = SPARK, Color = ColorSequence.new(Color3.new(1, 1, 1), th.main), LightEmission = 1,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(1.5, 2.2), Speed = NumberRange.new(10, 16), SpreadAngle = Vector2.new(8, 8),
			EmissionDirection = Enum.NormalId.Top,
		}), 14)
	end

	local active = false
	local nextBurst, nextBolt, waveT = 0, 0, -10
	local fx: Fx
	fx = {
		hover = if tier >= T.hover then (ov.hover or CarFx.HOVER[tier] or 0.5) * scale else 0,
		setActive = function(on: boolean)
			active = on
			for _, x in toggles do
				(x :: any).Enabled = on
			end
			for _, em in emits do
				em.e.Rate = if on and not em.moving then em.rate else 0
			end
			if not on then
				for _, bolt in bolts do
					for _, b in bolt.beams do
						b.Enabled = false
					end
				end
				if wave then
					for _, b in (wave :: Ring).beams do
						b.Enabled = false
					end
				end
			end
		end,
		update = function(t: number, _dt: number, speed: number, hoverNow: number)
			if not active then
				return
			end
			local moving = math.abs(speed) > 2
			for _, em in emits do
				if em.moving then
					local want = if moving then em.rate * math.clamp(math.abs(speed) / 20, 0.4, 2) else 0
					if math.abs(em.e.Rate - want) > 0.5 then
						em.e.Rate = want
					end
				end
			end
			if groundRing then
				placeRing(groundRing, Vector3.new(0, 0.15, 0), R, t * 0.8)
				placeRing(innerRing :: Ring, Vector3.new(0, 0.2, 0), R * 0.72, -t * 1.3)
			end
			if burst and t >= nextBurst then
				nextBurst = t + 2.2 + math.random() * 1.5
				burst:Emit(24 + tier * 6)
			end
			for _, o in orbs do
				local a = t * 2.4 + o.k * TAU / 3
				local y = H * 0.55 + hoverNow + math.sin(t * 3 + o.k) * H * 0.35
				local p = Vector3.new(math.cos(a) * R * 1.05, y, math.sin(a) * R * 1.05)
				o.a.Position = p
				o.b.Position = p + Vector3.new(0, 0.45, 0)
			end
			if #bolts > 0 and t >= nextBolt then
				nextBolt = t + 0.06
				for _, bolt in bolts do
					local on = math.random() < 0.45
					if on then
						local p = Vector3.new((math.random() - 0.5) * W, hoverNow + H * (0.3 + math.random() * 0.8), (math.random() - 0.5) * L)
						local q = Vector3.new((math.random() - 0.5) * W * 1.3, hoverNow + H * (0.2 + math.random() * 1.1), (math.random() - 0.5) * L * 1.2)
						for i = 1, 4 do
							local u = (i - 1) / 3
							local jitter = if i == 1 or i == 4 then Vector3.zero else Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.4
							bolt.pts[i].Position = p:Lerp(q, u) + jitter
						end
					end
					for _, b in bolt.beams do
						b.Enabled = on
					end
				end
			end
			if wave then
				if t - waveT > 3.2 then
					waveT = t
				end
				local u = (t - waveT) / 0.9
				local w = wave :: Ring
				if u <= 1 then
					placeRing(w, Vector3.new(0, 0.1, 0), R * (0.3 + 1.9 * u), 0)
					for _, b in w.beams do
						b.Enabled = true
						b.Transparency = NumberSequence.new(u)
						b.Width0 = 0.9 * (1 - u) + 0.1
						b.Width1 = b.Width0
					end
				else
					for _, b in w.beams do
						b.Enabled = false
					end
				end
			end
		end,
	}
	return fx
end

return CarVfx
