--!strict
-- Effets de la capture d'une voiture (révélation), de plus en plus forts avec la rareté.
-- Visibles par tous ; le lanceur a en plus flash d'écran, secousse et coup de zoom.
--
--   suspense : pendant la montée de la silhouette, une colonne d'énergie tourbillonne et grossit
--              (plus la voiture est rare, plus ça charge fort).
--   burst    : au moment où la voiture apparaît. Par rareté (index de RarityConfig) :
--     1 Commun      onde de choc, gerbe d'étincelles
--     2 Peu commun  + étincelles qui montent autour de la voiture
--     3 Rare        + deuxième onde, étoiles, flash d'écran
--     4 Épique      + rayons de lumière qui jaillissent, anneau en orbite
--     5 Légendaire  + pluie de confettis, deuxième anneau, zoom
--     6 Mythique    + anneaux et rayons arc-en-ciel
--     7 Secret      + implosion noire puis explosion rouge, éclairs
--     8 Divin       + flash blanc, rayons divins tournants, auréole
--   La fonction rendue par burst est appelée à chaque image pour animer l'aura autour de la voiture.

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local RevealFx = {}

type Ring = { beads: { Part }, radius: number, tilt: number, speed: number, rainbow: boolean, y: number }

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local RAINBOW = {
	Color3.fromRGB(255, 70, 70),
	Color3.fromRGB(255, 170, 40),
	Color3.fromRGB(255, 240, 60),
	Color3.fromRGB(70, 230, 110),
	Color3.fromRGB(60, 170, 255),
	Color3.fromRGB(170, 90, 255),
}

-- Sons : bibliothèque sous licence de Roblox (Pro Sound Effects, APM Music), jouables dans tout jeu.
-- Chaque son est coupé (fondu) à sa durée max, pour ne jamais traîner après la carte.
local SND: { [string]: number } = {
	riser = 9117297453, -- montée synthé 3 s (suspense court)
	riserLong = 9125626779, -- aspiration + cymbale inversée 5,5 s (suspense long)
	suck = 9119707271, -- aspiration inversée (avant l'explosion Secret)
	low = 9116329674, -- impact grave léger
	sub = 9126009582, -- impact sub qui gronde
	boom = 9125404320, -- gros boum profond
	ding = 9126073001, -- tintement cristal
	chime = 9116394545, -- grappe de clochettes magiques
	chimes = 9116395085, -- clochettes magiques longues
	powered = 1839901345, -- carillon « power up »
	prize = 1845411858, -- jingle gros lot
	triumph = 85130118995016, -- fanfare triomphale
	shimmer = 1841209502, -- miroitement
	sparkle = 9125986205, -- scintillement continu
	thunder = 9120016037, -- coup de tonnerre
	bighit = 9043338036, -- impact cinéma
	choir = 9114791989, -- chœur céleste
	angels = 1846115906, -- voix d'anges
	zip = 9125648149, -- envolée magique (rayons)
}

local folder: Folder? = nil
local function root(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "RevealFx"
	f.Parent = Workspace
	folder = f
	return f
end

local function part(extras: { Instance }, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = root()
	table.insert(extras, p)
	return p
end

-- Son 3D posé à l'endroit de la révélation (les autres joueurs l'entendent de loin, moins fort)
local function sfx(name: string, at: Vector3, volume: number, speed: number?, maxLen: number?, delay: number?)
	local id = SND[name]
	if not id then
		return
	end
	task.delay(delay or 0, function()
		local host = Instance.new("Part")
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.Transparency = 1
		host.Size = Vector3.one * 0.2
		host.CFrame = CFrame.new(at + Vector3.new(0, 3, 0))
		host.Parent = root()
		local snd = Instance.new("Sound")
		snd.SoundId = "rbxassetid://" .. id
		snd.Volume = volume
		snd.PlaybackSpeed = speed or 1
		snd.RollOffMode = Enum.RollOffMode.InverseTapered
		snd.RollOffMinDistance = 45
		snd.RollOffMaxDistance = 400
		snd.Parent = host
		snd:Play()
		local len = maxLen or 5
		task.delay(len, function()
			if snd.Parent then
				TweenService:Create(snd, TweenInfo.new(0.45), { Volume = 0 }):Play()
			end
		end)
		task.delay(len + 0.5, function()
			host:Destroy()
		end)
	end)
end

local function tween(i: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	TweenService:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal):Play()
end

local function fadeOut(p: BasePart, after: number, t: number)
	task.delay(after, function()
		if p.Parent then
			tween(p, t, { Transparency = 1 })
		end
	end)
end

-- Émetteur porté par une petite pièce invisible
local function emitter(extras: { Instance }, at: Vector3, props: { [string]: any }): ParticleEmitter
	local host = part(extras, { Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(at) })
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.LightEmission = 1
	e.Rate = 0
	e.Parent = host
	for k, v in props do
		(e :: any)[k] = v
	end
	return e
end

-- Onde de choc : disque plat qui s'élargit et s'efface
local function shockwave(extras: { Instance }, at: Vector3, color: Color3, radius: number, delay: number, thick: number?)
	task.delay(delay, function()
		local ring = part(extras, { Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.1, Size = Vector3.new(thick or 0.4, 2, 2), CFrame = CFrame.new(at + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
		tween(ring, 0.7, { Size = Vector3.new(0.15, radius * 2, radius * 2), Transparency = 1 }, Enum.EasingStyle.Quint)
	end)
end

-- Rayons de lumière qui jaillissent du centre vers le haut et l'extérieur
local function rays(extras: { Instance }, at: Vector3, count: number, length: number, colorOf: (number) -> Color3, spin: number)
	for i = 1, count do
		local yaw = (i / count) * math.pi * 2 + spin
		local tilt = math.rad(35 + (i % 3) * 12)
		local dir = CFrame.Angles(0, yaw, 0) * CFrame.Angles(tilt, 0, 0)
		local p = part(extras, { Color = colorOf(i), Transparency = 0.05, Size = Vector3.new(0.6, 0.6, 1), CFrame = CFrame.new(at + Vector3.new(0, 2, 0)) * dir })
		local full = CFrame.new(at + Vector3.new(0, 2, 0)) * dir * CFrame.new(0, 0, -length / 2)
		tween(p, 0.35, { Size = Vector3.new(1.2, 1.2, length), CFrame = full }, Enum.EasingStyle.Back)
		fadeOut(p, 0.45, 0.6)
	end
end

local function rarityColor(rarity: any): Color3
	return if rarity then rarity.color else Color3.new(1, 1, 1)
end

-- Montée en charge pendant le suspense. Rend une fonction (a = 0..1, t en s) à appeler à chaque image.
-- Le second résultat éteint la charge au moment de l'explosion.
function RevealFx.suspense(extras: { Instance }, at: Vector3, rarity: any, duration: number?): ((number, number) -> (), () -> ())
	local index = if rarity then rarity.index else 1
	local d = math.max(0.5, duration or 1)
	-- Son de montée calé sur la durée du suspense
	if d < 2.4 then
		sfx("riser", at, 0.45 + index * 0.04, math.clamp(3.16 / d, 1, 2.2), d + 0.1)
	else
		sfx("riserLong", at, 0.5 + index * 0.05, math.clamp(5.54 / d, 0.75, 1.4), d + 0.1)
	end
	if index >= 7 then
		sfx("suck", at, 0.9, 0.8, 1.2, math.max(0, d - 1.1))
	end
	-- L'énergie est aspirée vers le centre : particules venues d'une grande sphère
	local inward = emitter(extras, at + Vector3.new(0, 3, 0), {
		Color = ColorSequence.new(if index >= 7 then Color3.fromRGB(255, 40, 60) else Color3.new(1, 1, 1)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 0.1) }),
		Lifetime = NumberRange.new(0.55, 0.7),
		Speed = NumberRange.new(22, 28),
		Transparency = NumberSequence.new(0.2, 0),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	});
	(inward.Parent :: BasePart).Size = Vector3.one * 30
	local swirl = emitter(extras, at + Vector3.new(0, 1, 0), {
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(10, 18),
		SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0, 10, 0),
		RotSpeed = NumberRange.new(-200, 200),
		Transparency = NumberSequence.new(0, 1),
		EmissionDirection = Enum.NormalId.Top,
	})
	local orb = part(extras, { Shape = Enum.PartType.Ball, Color = Color3.new(1, 1, 1), Transparency = 0.3, Size = Vector3.one * 0.5, CFrame = CFrame.new(at + Vector3.new(0, 3, 0)) })
	local dark = index >= 7
	local function stop()
		swirl.Rate = 0
		inward.Rate = 0
		tween(orb, 0.15, { Size = Vector3.one * 0.1, Transparency = 1 })
	end
	return function(a: number, t: number)
		swirl.Rate = (10 + index * 12) * a
		inward.Rate = (8 + index * 10) * a * a
		local k = 0.5 + a * (2 + index * 0.6) + math.sin(t * (8 + a * 20)) * 0.25 * a
		orb.Size = Vector3.one * k
		orb.Color = if dark then Color3.new(0.05, 0.02, 0.05):Lerp(Color3.fromRGB(255, 40, 60), (math.sin(t * 14) + 1) / 2 * a) else RAINBOW[(math.floor(t * (5 + a * 12)) % #RAINBOW) + 1]
		orb.Transparency = 0.45 - a * 0.25
	end, stop
end

-- Éclair : ligne brisée de néon du ciel jusqu'au point visé, qui s'éteint vite
local function bolt(extras: { Instance }, from: Vector3, to: Vector3, color: Color3, width: number)
	local steps = 7
	local prev = from
	for i = 1, steps do
		local k = i / steps
		local p = from:Lerp(to, k)
		if i < steps then
			p += Vector3.new(math.random() * 5 - 2.5, 0, math.random() * 5 - 2.5)
		end
		local len = (p - prev).Magnitude
		local seg = part(extras, { Color = color, Transparency = 0, Size = Vector3.new(width, width, len), CFrame = CFrame.lookAt((prev + p) / 2, p) })
		tween(seg, 0.3, { Transparency = 1, Size = Vector3.new(width * 0.3, width * 0.3, len) })
		task.delay(0.32, function()
			seg:Destroy()
		end)
		prev = p
	end
end

-- Coup de couleur à l'écran du lanceur (contraste, saturation, teinte), qui revient en douceur
local function colorPunch(color: Color3, index: number)
	local cc = Lighting:FindFirstChild("RevealPunch") :: ColorCorrectionEffect?
	if not cc then
		local c = Instance.new("ColorCorrectionEffect")
		c.Name = "RevealPunch"
		c.Parent = Lighting
		cc = c
	end
	assert(cc)
	local k = math.min(1, 0.25 + index * 0.1)
	cc.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.35 * k)
	cc.Brightness = 0.12 * k
	cc.Contrast = 0.35 * k
	cc.Saturation = 0.6 * k
	TweenService:Create(cc, TweenInfo.new(0.9 + index * 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TintColor = Color3.new(1, 1, 1), Brightness = 0, Contrast = 0, Saturation = 0 }):Play()
end

-- Explosion de la révélation. Rend la fonction d'aura (t en s depuis l'apparition, cf de la voiture).
function RevealFx.burst(extras: { Instance }, at: Vector3, rarity: any, mine: boolean, ui: any, camera: any, car: Model?): (number, CFrame) -> ()
	local index = if rarity then rarity.index else 1
	local color = rarityColor(rarity)
	local rainbow = index >= 6 and index ~= 7
	local colorOf = function(i: number): Color3
		return if rainbow then RAINBOW[(i % #RAINBOW) + 1] elseif index == 7 then (if i % 2 == 0 then Color3.fromRGB(255, 30, 50) else Color3.fromRGB(30, 0, 20)) else color
	end

	-- Sons de l'explosion, empilés par rareté
	sfx(if index >= 5 then "boom" elseif index >= 3 then "sub" else "low", at, 0.7 + index * 0.06, if index >= 7 then 0.8 else 1, 2.5)
	local layer = ({ "ding", "chime", "chimes", "powered", "prize", "triumph", "bighit", "choir" })[index] or "ding"
	sfx(layer, at, 0.55 + index * 0.05, 1, ({ 1.2, 1.4, 2.6, 3.5, 4.8, 5.5, 1.8, 5.5 })[index] or 2)
	if index >= 4 then
		sfx("zip", at, 0.6, 1, 0.8)
	end
	if index >= 5 then
		sfx("sparkle", at, 0.25 + (index - 5) * 0.08, 1, 3.5, 0.3)
	end
	if index == 6 then
		sfx("shimmer", at, 0.5, 1, 4, 0.2)
	elseif index == 7 then
		sfx("thunder", at, 0.85, 1, 4.5, 0.05)
	elseif index >= 8 then
		sfx("angels", at, 0.6, 1, 5.5, 0.25)
		sfx("boom", at, 0.9, 0.8, 2.5)
	end

	-- La voiture s'illumine à la couleur de la rareté puis garde un liseré (Épique et plus)
	if car then
		local hl = Instance.new("Highlight")
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor = Color3.new(1, 1, 1):Lerp(color, 0.4)
		hl.FillTransparency = 0
		hl.OutlineColor = color
		hl.OutlineTransparency = 0
		hl.Parent = car
		tween(hl, 0.7, { FillTransparency = 1, OutlineTransparency = if index >= 4 then 0.15 else 1 })
	end

	-- Poussière soulevée au sol
	local dust = emitter(extras, at + Vector3.new(0, 0.6, 0), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		LightEmission = 0.1,
		Color = ColorSequence.new(Color3.fromRGB(235, 225, 210)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6 + index * 0.5) }),
		Lifetime = NumberRange.new(0.8, 1.4),
		Speed = NumberRange.new(16 + index * 2, 26 + index * 3),
		SpreadAngle = Vector2.new(90, 5),
		Drag = 4,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		RotSpeed = NumberRange.new(-60, 60),
		EmissionDirection = Enum.NormalId.Right,
	})
	local dustHost = dust.Parent :: BasePart
	for i = 0, 7 do
		dustHost.CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, i * math.pi / 4, 0)
		dust:Emit(3)
	end

	-- Éclairs (Secret) et pluie d'étoiles (Divin)
	if index == 7 then
		for i = 0, 3 do
			task.delay(0.25 + i * 0.12, function()
				local sky = at + Vector3.new(math.random(-14, 14), 60, math.random(-14, 14))
				bolt(extras, sky, at + Vector3.new(0, 2, 0), if i % 2 == 0 then Color3.fromRGB(255, 40, 60) else Color3.fromRGB(255, 220, 230), 0.7)
			end)
		end
	end
	if index >= 8 then
		local stars = emitter(extras, at + Vector3.new(0, 40, 0), {
			Color = ColorSequence.new(Color3.fromRGB(255, 240, 190)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0.2) }),
			Lifetime = NumberRange.new(1.5, 2.2),
			Speed = NumberRange.new(14, 22),
			Transparency = NumberSequence.new(0, 0.6),
			EmissionDirection = Enum.NormalId.Bottom,
			Shape = Enum.ParticleEmitterShape.Disc,
			Rate = 45,
		});
		(stars.Parent :: BasePart).Size = Vector3.new(26, 0.2, 26)
	end

	-- Secret : implosion noire avant l'explosion
	if index == 7 then
		local void = part(extras, { Shape = Enum.PartType.Ball, Material = Enum.Material.SmoothPlastic, Color = Color3.new(0.02, 0, 0.03), Transparency = 0, Size = Vector3.one * 14, CFrame = CFrame.new(at + Vector3.new(0, 3, 0)) })
		tween(void, 0.25, { Size = Vector3.one * 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.26, function()
			void:Destroy()
		end)
	end

	-- Onde(s) de choc et gerbe d'étincelles (toutes raretés)
	shockwave(extras, at, colorOf(1), 8 + index * 5, 0)
	if index >= 3 then
		shockwave(extras, at, colorOf(2), 6 + index * 4, 0.15, 0.6)
	end
	if index >= 5 then
		shockwave(extras, at, Color3.new(1, 1, 1), 14 + index * 5, 0.3, 0.25)
	end
	local burst = emitter(extras, at + Vector3.new(0, 2.5, 0), {
		Color = if rainbow then ColorSequence.new(RAINBOW[1], RAINBOW[5]) else ColorSequence.new(Color3.new(1, 1, 1), color),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 + index * 0.25), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.6, 1.2 + index * 0.1),
		Speed = NumberRange.new(18 + index * 4, 34 + index * 6),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 3,
		Acceleration = Vector3.new(0, -18, 0),
		RotSpeed = NumberRange.new(-300, 300),
		Transparency = NumberSequence.new(0, 1),
	})
	burst:Emit(14 + index * 14)

	-- Lumière portée par la voiture
	local glow = part(extras, { Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(at + Vector3.new(0, 4, 0)) })
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 10 + index * 4
	light.Brightness = 0
	light.Shadows = false
	light.Parent = glow
	tween(light, 0.2, { Brightness = 2 + index * 0.6 })

	-- Disque lumineux au sol
	local disc = part(extras, { Shape = Enum.PartType.Cylinder, Color = colorOf(1), Transparency = 0.45, Size = Vector3.new(0.12, 2, 2), CFrame = CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	tween(disc, 0.4, { Size = Vector3.new(0.12, 12 + index * 1.5, 12 + index * 1.5) }, Enum.EasingStyle.Back)

	-- Étincelles qui montent autour de la voiture
	local rise: ParticleEmitter? = nil
	if index >= 2 then
		rise = emitter(extras, at, {
			Color = if rainbow then ColorSequence.new(RAINBOW[2], RAINBOW[6]) else ColorSequence.new(color),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(1.2, 2),
			Speed = NumberRange.new(3, 7),
			SpreadAngle = Vector2.new(30, 30),
			Acceleration = Vector3.new(0, 3, 0),
			Transparency = NumberSequence.new(0.1, 1),
			Rate = 6 * index,
			EmissionDirection = Enum.NormalId.Top,
			Shape = Enum.ParticleEmitterShape.Disc,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		})
		local host = rise.Parent :: BasePart
		host.Size = Vector3.new(10, 0.2, 10)
	end

	-- Rayons
	if index >= 4 then
		rays(extras, at, 6 + index, 18 + index * 3, colorOf, 0)
	end
	if index >= 6 then
		task.delay(0.18, function()
			rays(extras, at, 6 + index, 24 + index * 3, function(i)
				return colorOf(i + 3)
			end, math.pi / (6 + index))
		end)
	end

	-- Pluie de confettis (Légendaire et plus)
	if index >= 5 then
		local confetti = emitter(extras, at + Vector3.new(0, 28, 0), {
			Texture = "",
			Color = if rainbow then ColorSequence.new(RAINBOW[1], RAINBOW[4]) else ColorSequence.new(color, Color3.new(1, 1, 1)),
			Size = NumberSequence.new(0.35),
			Lifetime = NumberRange.new(2.5, 3.5),
			Speed = NumberRange.new(4, 10),
			SpreadAngle = Vector2.new(70, 70),
			Acceleration = Vector3.new(0, -9, 0),
			RotSpeed = NumberRange.new(-400, 400),
			Rotation = NumberRange.new(0, 360),
			LightEmission = 0.3,
			EmissionDirection = Enum.NormalId.Top,
		})
		confetti:Emit(60 + index * 15)
	end

	-- Anneaux de perles lumineuses en orbite (Épique et plus) ; auréole au-dessus de la voiture (Divin)
	local rings: { Ring } = {}
	local function ring(count: number, radius: number, size: number, color: Color3, tilt: number, speed: number, y: number)
		local r: Ring = { beads = {}, radius = radius, tilt = tilt, speed = speed, rainbow = rainbow, y = y }
		for _ = 1, count do
			table.insert(r.beads, part(extras, { Shape = Enum.PartType.Ball, Color = color, Transparency = 0.05, Size = Vector3.one * size, CFrame = CFrame.new(at) }))
		end
		table.insert(rings, r)
	end
	if index >= 4 then
		ring(14, 8, 0.7, colorOf(1), math.rad(20), 1.6, 2.5)
	end
	if index >= 5 then
		ring(18, 10, 0.55, colorOf(2), math.rad(-35), -1.1, 3)
	end
	if index >= 8 then
		ring(16, 3.2, 0.5, Color3.fromRGB(255, 240, 190), 0, 0.8, 8)
	end

	-- Spirale de lumière qui monte autour de la voiture (Épique et plus)
	local helix: { Part } = {}
	if index >= 4 then
		for i = 1, 10 + index * 2 do
			table.insert(helix, part(extras, { Shape = Enum.PartType.Ball, Color = colorOf(i), Transparency = 0.1, Size = Vector3.one * 0.45, CFrame = CFrame.new(at) }))
		end
	end
	local nextBolt = 1.4

	-- Le lanceur : flash, secousse, zoom
	if mine then
		colorPunch(colorOf(1), index)
		if index >= 3 then
			ui.flash(if index == 7 then Color3.fromRGB(255, 30, 50) elseif index >= 8 then Color3.new(1, 1, 1) else color, math.min(0.85, 0.2 + index * 0.08), 0.5 + index * 0.05)
		end
		camera.shake(0.4 + index * 0.18)
		if index >= 5 then
			camera.kickBy(6 + index * 2, 0.6)
		end
	end

	local rays8 = 0.0
	return function(t: number, carCf: CFrame)
		local center = carCf.Position
		for ri, r in rings do
			local n = #r.beads
			for bi, bead in r.beads do
				local ang = (bi / n) * math.pi * 2 + t * r.speed
				local local_ = Vector3.new(math.cos(ang) * r.radius, 0, math.sin(ang) * r.radius)
				local tilted = CFrame.Angles(r.tilt, t * 0.3 * ri, 0):VectorToWorldSpace(local_)
				bead.CFrame = CFrame.new(center + Vector3.new(0, r.y - 3, 0) + tilted)
				if r.rainbow then
					bead.Color = RAINBOW[((bi + math.floor(t * 8)) % #RAINBOW) + 1]
				end
			end
		end
		local nh = #helix
		for i, bead in helix do
			local k = ((i / nh) + t * 0.35) % 1
			local ang = k * math.pi * 6 + t * 2
			local r = 5.5 - k * 2.5
			bead.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * r, -2.5 + k * 11, math.sin(ang) * r))
			bead.Transparency = 0.1 + k * 0.85
		end
		if index == 7 and t > nextBolt then
			nextBolt = t + 1.1 + math.random() * 0.8
			bolt(extras, at + Vector3.new(math.random(-12, 12), 55, math.random(-12, 12)), center, Color3.fromRGB(255, 40, 60), 0.5)
			sfx("thunder", at, 0.35, 1.1, 1.5)
		end
		if index >= 8 and #rings > 0 then
			rays8 += 1
			if rays8 % 45 == 0 then
				rays(extras, at, 12, 30, function()
					return Color3.fromRGB(255, 245, 210)
				end, t)
			end
		end
		if rarity and rarity.index >= 6 then
			light.Color = RAINBOW[(math.floor(t * 4) % #RAINBOW) + 1]
		end
		glow.CFrame = CFrame.new(center + Vector3.new(0, 2, 0))
	end
end

return RevealFx
