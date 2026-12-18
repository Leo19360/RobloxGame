--!strict
-- Scènes signature : une mise en scène propre à chacune des 116 voitures, jouée sur le plateau de
-- capture juste après l'apparition (CaptureReel), avant la carte de choix.
--
-- Chaque scène est une fonction play(sc) rangée par zone (Zone1.luau … Zone8.luau, une entrée par
-- identifiant de voiture). Elle décrit sa chorégraphie sur une ligne de temps :
--   sc.on(t, fn)                un événement à l'instant t (secondes depuis le début de la scène)
--   sc.span(t0, t1, fn, ease)   fn(k) à chaque image entre t0 et t1, k de 0 à 1 (puis une fois à 1)
--   sc.every(fn)                fn(t, dt) à chaque image
--   sc.car                      pose de la voiture par rapport à sa place sur le podium
--   sc.cam(fn)                  caméra : fn(t) rend (position, cible, champ) dans le repère du plateau
--   sc.prop(nom)                accessoire Blender (shared/SceneKit)
-- Le moteur garantit le reste : sol de la zone qui recouvre le podium puis se retire, décor du
-- plateau estompé, retour de la voiture à sa pose de départ, nettoyage de tout ce que la scène a
-- créé (y compris quand elle est interrompue), effets réduits si le joueur l'a demandé.
--
-- Repère du plateau : origine au centre du dessus du podium, +X à droite de l'image, +Y en haut,
-- +Z vers la caméra. La voiture regarde vers (0,85 ; 0 ; 0,52) : trois-quarts avant droit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SceneKit = require(Shared.SceneKit)
local Ease = require(script.Ease)

local Signature = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
Signature.SPARK, Signature.SMOKE, Signature.FIRE = SPARK, SMOKE, FIRE

local HOME_YAW = -math.pi / 2 - 0.55
local GROUND_IN, GROUND_OUT = 0.42, 0.4

export type Host = {
	carId: string,
	level: number,
	color: Color3,
	reduced: boolean,
	duration: number,
	folder: Instance,
	car: Model,
	origin: CFrame, -- centre du dessus du podium au repos
	sfx: (name: string, volume: number, pitch: number?, maxLength: number?, delay: number?) -> Sound?,
	flash: (color: Color3, strength: number, duration: number) -> (),
	kick: (amp: number) -> (),
}
export type Handle = {
	duration: number,
	car: { x: number, y: number, z: number, yaw: number, pitch: number, roll: number, hide: number },
	camW: number,
	camCf: CFrame,
	fov: number,
	clear: number, -- 0..1 : décor du plateau estompé
	podHide: number, -- 0..1 : podium caché (recouvert par le sol de la scène)
	exposure: number,
	mood: { [string]: any }, -- surcharges d'ambiance (ambient, outdoor, ccTint…), déjà dosées
	step: (since: number, dt: number) -> boolean, -- faux quand la scène est finie
	stop: () -> (),
}
export type SceneDef = { ground: { color: Color3, mat: Enum.Material? }?, sky: { Color3 }?, needs: { string }?, play: (sc: any) -> () }

local scenes: { [string]: SceneDef } = {}
for _, m in script:GetChildren() do
	if m:IsA("ModuleScript") and string.match(m.Name, "^Zone%d$") then
		for id, def in require(m) :: any do
			scenes[id] = def
		end
	end
end

function Signature.has(carId: string): boolean
	local def = scenes[carId]
	if not def or not SceneKit.ready() then
		return false
	end
	if def.needs then
		return SceneKit.has(table.unpack(def.needs))
	end
	return true
end

function Signature.count(): number
	local n = 0
	for _ in scenes do
		n += 1
	end
	return n
end

local function smooth(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

function Signature.start(host: Host): Handle?
	local def = scenes[host.carId]
	if not def or not Signature.has(host.carId) then
		return nil
	end
	local T = host.duration
	local folder = Instance.new("Folder")
	folder.Name = "Signature_" .. host.carId
	folder.Parent = host.folder
	local origin = host.origin
	local reduced = host.reduced
	local alive = true
	local conns: { RBXScriptConnection } = {}
	local tweens: { Tween } = {}

	local events: { { t: number, fn: () -> (), done: boolean } } = {}
	local spans: { { t0: number, t1: number, fn: (number, number) -> (), ease: ((number) -> number)?, done: boolean } } = {}
	local everies: { (number, number) -> () } = {}
	local camFn: ((number) -> (Vector3, Vector3, number, number?))? = nil
	local mood: { [string]: any } = {}
	local moodBase: { [string]: any } = { ambient = Color3.fromRGB(18, 18, 24), outdoor = Color3.fromRGB(22, 22, 30), ccTint = Color3.new(1, 1, 1) }
	local now = 0

	local handle: Handle = {
		duration = T,
		car = { x = 0, y = 0, z = 0, yaw = 0, pitch = 0, roll = 0, hide = 0 },
		camW = 0,
		camCf = CFrame.identity,
		fov = 40,
		clear = 0,
		podHide = 0,
		exposure = 0,
		mood = {},
		step = function()
			return false
		end,
		stop = function() end,
	}

	-- Pose écrite par la scène. Les champs d* sont une couche additive remise à zéro à chaque image
	-- (rebonds, secousses) : on peut y écrire sans se soucier de qui pilote la pose de base.
	local pose = { x = 0, y = 0, z = 0, yaw = 0, pitch = 0, roll = 0, hide = 0, dx = 0, dy = 0, dz = 0, dyaw = 0, dpitch = 0, droll = 0 }
	local sc: any = {}
	sc.T = T
	sc.level = host.level
	sc.color = host.color
	sc.reduced = reduced
	sc.car = pose
	sc.model = host.car
	sc.folder = folder
	sc.E = Ease
	sc.SPARK, sc.SMOKE, sc.FIRE = SPARK, SMOKE, FIRE
	sc.smooth, sc.lerp = smooth, lerp

	------------------------------------------------------------ repère
	function sc.cf(x: number, y: number, z: number): CFrame
		return origin * CFrame.new(x, y, z)
	end
	function sc.pos(x: number, y: number, z: number): Vector3
		return (origin * CFrame.new(x, y, z)).Position
	end
	-- cap (relatif à la pose de départ) pour que le nez pointe vers (dx, dz)
	function sc.heading(dx: number, dz: number): number
		return math.atan2(-dx, -dz) - HOME_YAW
	end
	-- même angle que `target`, ramené au plus près de `prev` (évite les demi-tours parasites)
	function sc.near(prev: number, target: number): number
		local d = (target - prev + math.pi) % (2 * math.pi) - math.pi
		return prev + d
	end
	-- position du monde de la voiture (centre, au niveau des roues)
	function sc.carPos(dy: number?): Vector3
		local c = pose
		return sc.pos(c.x, c.y + (dy or 0), c.z)
	end

	------------------------------------------------------------ ligne de temps
	function sc.on(t: number, fn: () -> ())
		table.insert(events, { t = t, fn = fn, done = false })
	end
	function sc.span(t0: number, t1: number, fn: (number, number) -> (), ease: ((number) -> number)?)
		table.insert(spans, { t0 = t0, t1 = t1, fn = fn, ease = ease, done = false })
	end
	function sc.every(fn: (number, number) -> ())
		table.insert(everies, fn)
	end
	function sc.cam(fn: (number) -> (Vector3, Vector3, number, number?))
		camFn = fn
	end
	-- caméra par pistes : positions, cibles et champ, chacun { { t, valeur, courbe? }, … }
	function sc.shots(posKeys: { { any } }, lookKeys: { { any } }, fovKeys: { { any } }, follow: number?)
		local pos, look, fov = Ease.vtrack(posKeys), Ease.vtrack(lookKeys), Ease.track(fovKeys)
		local f = follow or 0
		camFn = function(t: number)
			local c = pose
			local off = Vector3.new(c.x, c.y, c.z) * f
			return pos(t) + off * 0.5, look(t) + off, fov(t)
		end
	end
	function sc.tw(inst: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
		local tw = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
		table.insert(tweens, tw)
		tw:Play()
		return tw
	end
	function sc.mood(values: { [string]: any })
		for k, v in values do
			mood[k] = v
		end
	end
	function sc.expose(v: number)
		mood._exposure = v
	end

	------------------------------------------------------------ accessoires
	function sc.prop(name: string, cf: CFrame?, scale: (number | Vector3)?): SceneKit.Prop
		local p = SceneKit.prop(name, folder)
		if not p then
			error("accessoire absent du kit : " .. name)
		end
		p:place(cf or sc.cf(0, -200, 0), scale or 1)
		return p
	end
	function sc.part(props: { [string]: any }): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		for k, v in props do
			(p :: any)[k] = v
		end
		p.Parent = folder
		return p
	end
	-- un accessoire qui pousse du sol (échelle 0 → scale avec dépassement), au temps t0
	function sc.grow(p: SceneKit.Prop, cf: CFrame, scale: number | Vector3, t0: number, dur: number, ease: ((number) -> number)?)
		local full: Vector3 = if typeof(scale) == "number" then Vector3.one * scale else scale
		p:place(cf, 0.001)
		p:alpha(1)
		sc.span(t0, t0 + dur, function(k: number)
			p:alpha(0)
			p:place(cf, full * math.max(0.001, k))
		end, ease or Ease.outBack)
	end
	-- … et qui rentre dans le sol (ou se dissout) au temps t0
	function sc.shrink(p: SceneKit.Prop, t0: number, dur: number, ease: ((number) -> number)?)
		local from: Vector3? = nil
		sc.span(t0, t0 + dur, function(k: number)
			from = from or p.scale
			p:place(nil, (from :: Vector3) * math.max(0.001, 1 - k))
			if k >= 1 then
				p:alpha(1)
			end
		end, ease or Ease.inBack)
	end
	function sc.fadeOut(p: SceneKit.Prop, t0: number, dur: number)
		sc.span(t0, t0 + dur, function(k: number)
			p:alpha(k)
		end)
	end
	function sc.fadeIn(p: SceneKit.Prop, t0: number, dur: number)
		p:alpha(1)
		sc.span(t0, t0 + dur, function(k: number)
			p:alpha(1 - k)
		end)
	end

	------------------------------------------------------------ effets
	local function n(count: number): number
		return if reduced then math.ceil(count * 0.5) else count
	end
	sc.n = n
	-- émetteur de particules sur un point du plateau (éteint : on l'utilise avec sc.emit ou Rate)
	function sc.emitter(where: Vector3 | BasePart, props: { [string]: any }): ParticleEmitter
		local hostPart: BasePart
		if typeof(where) == "Vector3" then
			local size = props._size or Vector3.one
			hostPart = sc.part({ Name = "Emit", Transparency = 1, Size = size, CFrame = origin * CFrame.new(where) * (props._rot or CFrame.identity) })
		else
			hostPart = where
		end
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		e.Rate = 0
		e.Texture = SPARK
		e.LightInfluence = 0
		for k, v in props do
			if string.sub(k, 1, 1) ~= "_" then
				(e :: any)[k] = v
			end
		end
		e.Parent = hostPart
		return e
	end
	function sc.emit(e: ParticleEmitter, count: number)
		e:Emit(n(count))
	end
	function sc.rate(e: ParticleEmitter, rate: number)
		e.Rate = if reduced then rate * 0.5 else rate
		e.Enabled = rate > 0
	end
	local function seq(a: number, b: number, c: number?): NumberSequence
		if c then
			return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b), NumberSequenceKeypoint.new(1, c) })
		end
		return NumberSequence.new(a, b)
	end
	sc.seq = seq
	-- nuage de poussière / fumée qui s'étale
	function sc.dust(pos: Vector3, color: Color3, count: number, speed: number?, size: number?, life: number?): ParticleEmitter
		local sz = size or 3
		local e = sc.emitter(pos, {
			_size = Vector3.new(sz, 0.4, sz),
			Texture = SMOKE,
			Color = ColorSequence.new(color),
			Size = seq(sz * 0.6, sz * 1.6, sz * 2.4),
			Transparency = seq(0.35, 0.6, 1),
			Lifetime = NumberRange.new((life or 1.2) * 0.7, life or 1.2),
			Speed = NumberRange.new((speed or 10) * 0.5, speed or 10),
			SpreadAngle = Vector2.new(75, 75),
			Drag = 3,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-40, 40),
			LightInfluence = 1,
			LightEmission = 0,
		})
		if count > 0 then
			sc.emit(e, count)
		end
		return e
	end
	-- gerbe d'étincelles / paillettes
	function sc.sparks(pos: Vector3, color: Color3, count: number, speed: number?, size: number?, life: number?, gravity: number?): ParticleEmitter
		local e = sc.emitter(pos, {
			Texture = SPARK,
			Color = ColorSequence.new(color),
			Size = seq(size or 0.7, 0),
			Lifetime = NumberRange.new((life or 0.9) * 0.6, life or 0.9),
			Speed = NumberRange.new((speed or 22) * 0.4, speed or 22),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -(gravity or 30), 0),
			Drag = 2,
			LightEmission = 1,
			Rotation = NumberRange.new(0, 360),
		})
		if count > 0 then
			sc.emit(e, count)
		end
		return e
	end
	-- flammes
	function sc.flames(pos: Vector3, size: number, rate: number, color: ColorSequence?): ParticleEmitter
		local e = sc.emitter(pos, {
			_size = Vector3.new(size, 0.3, size),
			Texture = FIRE,
			Color = color or ColorSequence.new(Color3.fromRGB(255, 220, 110), Color3.fromRGB(255, 70, 15)),
			Size = seq(size * 0.9, size * 0.6, 0),
			Transparency = seq(0.1, 0.4, 1),
			Lifetime = NumberRange.new(0.4, 0.8),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(14, 14),
			Rotation = NumberRange.new(0, 360),
			LightEmission = 1,
		})
		sc.rate(e, rate)
		return e
	end
	-- onde au sol : anneau Blender qui s'élargit et s'efface
	function sc.ring(pos: Vector3, color: Color3, r0: number, r1: number, dur: number, thick: number?, delay: number?)
		local p = SceneKit.prop("Ring", folder)
		if not p then
			return
		end
		p:tint(color)
		p:alpha(1)
		local cf = origin * CFrame.new(pos)
		local t0 = now + (delay or 0)
		sc.span(t0, t0 + dur, function(k: number)
			local r = lerp(r0, r1, 1 - (1 - k) ^ 3)
			p:place(cf, Vector3.new(r, (thick or 3) * (1 - k * 0.7), r))
			p:alpha(if k >= 1 then 1 else 0.05 + k * 0.9)
			if k >= 1 then
				p:destroy()
			end
		end)
	end
	function sc.light(pos: Vector3, color: Color3, range: number, brightness: number): PointLight
		local p = sc.part({ Name = "Light", Transparency = 1, Size = Vector3.one, CFrame = origin * CFrame.new(pos) })
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range
		l.Brightness = brightness
		l.Shadows = false
		l.Parent = p
		return l
	end
	-- éclair en ligne brisée entre deux points du plateau
	function sc.bolt(a: Vector3, b: Vector3, color: Color3, width: number, life: number?, jag: number?)
		local parts = {}
		local steps = 6
		local prev = a
		for i = 1, steps do
			local k = i / steps
			local p = a:Lerp(b, k)
			if i < steps then
				local j = jag or 1.2
				p += Vector3.new((math.random() - 0.5) * j * 2, (math.random() - 0.5) * j, (math.random() - 0.5) * j * 2)
			end
			local wa, wb = origin * prev, origin * p
			local seg = sc.part({ Name = "Bolt", Material = Enum.Material.Neon, Color = color, Size = Vector3.new(width, width, (wb - wa).Magnitude), CFrame = CFrame.lookAt((wa + wb) / 2, wb) })
			table.insert(parts, seg)
			prev = p
		end
		local t0 = now
		local d = life or 0.18
		sc.span(t0, t0 + d, function(k: number)
			for _, seg in parts do
				seg.Transparency = k
				if k >= 1 then
					seg:Destroy()
				end
			end
		end)
	end
	-- éclats qui volent sous la gravité, rebondissent sur le sol de la scène, puis s'effacent
	function sc.debris(from: Vector3, count: number, names: { string }, color: Color3?, speed: number, size: number, life: number?)
		local bits = {}
		for i = 1, n(count) do
			local p = SceneKit.prop(names[(i - 1) % #names + 1], folder)
			if p then
				if color then
					p:tint(color)
				end
				local ang = math.random() * math.pi * 2
				local sp = speed * (0.45 + math.random() * 0.75)
				table.insert(bits, {
					p = p,
					pos = from,
					v = Vector3.new(math.cos(ang) * sp, speed * (0.6 + math.random() * 0.9), math.sin(ang) * sp),
					rot = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
					spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
					s = size * (0.5 + math.random() * 0.8),
					age = 0,
				})
			end
		end
		local keep = life or 1.5
		sc.every(function(_t: number, dt: number)
			for i = #bits, 1, -1 do
				local b = bits[i]
				b.age += dt
				b.v += Vector3.new(0, -58 * dt, 0)
				b.pos += b.v * dt
				if b.pos.Y < b.s * 0.3 and b.v.Y < 0 then
					b.pos = Vector3.new(b.pos.X, b.s * 0.3, b.pos.Z)
					b.v = Vector3.new(b.v.X * 0.55, -b.v.Y * 0.3, b.v.Z * 0.55)
					b.spin *= 0.6
				end
				b.rot *= CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
				local fade = math.clamp((b.age - keep) / 0.4, 0, 1)
				b.p:place(origin * CFrame.new(b.pos) * b.rot, b.s * (1 - fade))
				if fade >= 1 then
					b.p:destroy()
					table.remove(bits, i)
				end
			end
		end)
	end
	function sc.flash(color: Color3, strength: number, dur: number)
		host.flash(color, if reduced then strength * 0.5 else strength, dur)
	end
	function sc.shake(amp: number)
		host.kick(amp)
	end
	function sc.sfx(name: string, volume: number, pitch: number?, maxLength: number?, delay: number?): Sound?
		return host.sfx(name, volume, pitch, maxLength, delay)
	end
	-- traînée accrochée à une pièce (entre deux points locaux)
	function sc.trail(part: BasePart, a: Vector3, b: Vector3, color: ColorSequence, life: number, width: number?): Trail
		local a0 = Instance.new("Attachment")
		a0.Position = a
		a0.Parent = part
		local a1 = Instance.new("Attachment")
		a1.Position = b
		a1.Parent = part
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = color
		tr.Lifetime = life
		tr.LightEmission = 1
		tr.Transparency = NumberSequence.new(0.2, 1)
		tr.WidthScale = NumberSequence.new(width or 1, 0)
		tr.FaceCamera = true
		tr.Parent = part
		return tr
	end
	-- copie fantôme de la voiture (mirages, doubles) : même forme, une seule matière, sans effets
	function sc.ghost(color: Color3, material: Enum.Material, transparency: number): Model
		local g = host.car:Clone()
		for _, d in g:GetDescendants() do
			if d.Name == "UnderGlow" then
				d:Destroy() -- plaque de lumière sous la caisse, éteinte sur la vraie voiture
			elseif d:IsA("BasePart") then
				if d.Transparency > 0.99 then
					d:SetAttribute("GhostOff", true) -- pièce invisible de la voiture (Root) : le reste aussi sur le fantôme
				end
				d.Color = color
				d.Material = material
				d.Transparency = if d:GetAttribute("GhostOff") then 1 else transparency
				d.LocalTransparencyModifier = 0
				d.CastShadow = false
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				if d:IsA("MeshPart") then
					d.TextureID = ""
				end
			elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Highlight") or d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture") or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("Script") or d:IsA("LocalScript") then
				d:Destroy()
			end
		end
		for _, tag in game:GetService("CollectionService"):GetTags(g) do
			game:GetService("CollectionService"):RemoveTag(g, tag)
		end
		g.Name = "Ghost"
		g.Parent = folder
		return g
	end
	-- pose d'une copie fantôme dans le même repère que sc.car
	function sc.poseGhost(g: Model, x: number, y: number, z: number, yaw: number, pitch: number?, roll: number?)
		g:PivotTo(origin * CFrame.new(x, y, z) * CFrame.Angles(0, HOME_YAW + yaw, 0) * CFrame.Angles(pitch or 0, 0, 0) * CFrame.Angles(0, 0, roll or 0))
	end
	function sc.ghostAlpha(g: Model, transparency: number)
		for _, d in g:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = if d:GetAttribute("GhostOff") then 1 else transparency
			end
		end
	end

	------------------------------------------------------------ conduite
	-- Trajet : points { t, x, z, y? } reliés par une courbe lisse ; rend (x, y, z) à l'instant t.
	function sc.path(points: { { number } }): (number) -> (number, number, number)
		local count = #points
		local function at(i: number): { number }
			return points[math.clamp(i, 1, count)]
		end
		local function cr(p0: number, p1: number, p2: number, p3: number, u: number): number
			return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u * u * u)
		end
		return function(t: number): (number, number, number)
			if t <= points[1][1] then
				return points[1][2], points[1][4] or 0, points[1][3]
			end
			if t >= points[count][1] then
				return points[count][2], points[count][4] or 0, points[count][3]
			end
			local i = 1
			while i < count - 1 and points[i + 1][1] < t do
				i += 1
			end
			local a, b = points[i], points[i + 1]
			local u = (t - a[1]) / (b[1] - a[1])
			u = u * u * (3 - 2 * u)
			local p0, p3 = at(i - 1), at(i + 2)
			return cr(p0[2], a[2], b[2], p3[2], u), cr(p0[4] or 0, a[4] or 0, b[4] or 0, p3[4] or 0, u), cr(p0[3], a[3], b[3], p3[3], u)
		end
	end
	-- Fait rouler la voiture sur un trajet entre t0 et t1 : cap dans le sens de la marche (+ dérive),
	-- roulis dans les virages, tangage selon la pente. Rend une fonction pour lire la vitesse.
	function sc.drive(pathFn: (number) -> (number, number, number), t0: number, t1: number, opts: { drift: ((number) -> number)?, bank: number?, pitch: number?, reverse: boolean?, roll: ((number) -> number)? }?)
		local o = opts or {}
		local yaw, roll, lastYaw = 0, 0, 0
		local entered = false
		sc.every(function(t: number, dt: number)
			if t < t0 or t > t1 then
				return
			end
			if not entered then
				entered = true
				yaw, lastYaw = pose.yaw, pose.yaw
			end
			local c = pose
			local x, y, z = pathFn(t)
			local x2, y2, z2 = pathFn(t + 0.03)
			local dx, dy, dz = x2 - x, y2 - y, z2 - z
			local flat = math.sqrt(dx * dx + dz * dz)
			c.x, c.y, c.z = x, y, z
			if flat > 0.004 then
				if o.reverse then
					dx, dz = -dx, -dz
				end
				local target = sc.near(yaw, sc.heading(dx, dz) + (if o.drift then o.drift(t) else 0))
				yaw += (target - yaw) * math.min(1, dt * 14)
			end
			local turn = if dt > 0 then (yaw - lastYaw) / dt else 0
			lastYaw = yaw
			roll += (math.clamp(-turn * (o.bank or 0.035), -0.5, 0.5) - roll) * math.min(1, dt * 8)
			c.yaw = yaw
			c.roll = roll + (if o.roll then o.roll(t) else 0)
			c.pitch = (if o.reverse then -1 else 1) * math.clamp(math.atan2(dy, math.max(flat, 0.05)) * (o.pitch or 0.8), -1.2, 1.2)
		end)
	end
	-- retour en douceur à la pose de départ entre t0 et t1 (cap ramené au tour le plus proche)
	function sc.home(t0: number, t1: number, ease: ((number) -> number)?)
		local from: any = nil
		sc.span(t0, t1, function(k: number)
			local c = pose
			if not from then
				from = { x = c.x, y = c.y, z = c.z, yaw = c.yaw, pitch = c.pitch, roll = c.roll }
				from.yawTo = math.floor(c.yaw / (2 * math.pi) + 0.5) * 2 * math.pi
			end
			c.x, c.y, c.z = lerp(from.x, 0, k), lerp(from.y, 0, k), lerp(from.z, 0, k)
			c.yaw = lerp(from.yaw, from.yawTo, k)
			c.pitch, c.roll = lerp(from.pitch, 0, k), lerp(from.roll, 0, k)
		end, ease or Ease.inOutCubic)
	end
	-- petit saut en cloche : 0 hors de [t0, t0 + dur], h au sommet
	function sc.hop(t: number, t0: number, dur: number, h: number): number
		local u = (t - t0) / dur
		if u <= 0 or u >= 1 then
			return 0
		end
		return h * 4 * u * (1 - u)
	end
	-- rebond de suspension amorti (à ajouter à car.y / car.pitch) : vaut 0 avant t0
	function sc.bounce(t: number, t0: number, amp: number, freq: number?, damp: number?): number
		if t < t0 then
			return 0
		end
		local u = t - t0
		return -amp * math.exp(-u * (damp or 7)) * math.cos(u * (freq or 22))
	end

	------------------------------------------------------------ sol et ciel de la scène
	local ground: SceneKit.Prop? = nil
	if def.ground then
		ground = SceneKit.prop("Ground", folder)
		if ground then
			ground:tint(def.ground.color)
			ground:set({ Material = def.ground.mat or Enum.Material.Sand })
			ground:place(origin * CFrame.new(0, 0.03, 0), Vector3.new(0.01, 1.4, 0.01))
		end
	end
	sc.ground = ground
	-- Ciel : un panneau dégradé au fond, deux sur les côtés et un plafond uni, devant les murs du studio.
	local sky: Part? = nil
	local skyFrame: Frame? = nil
	local skyFrames: { Frame } = {}
	if def.sky then
		local function panel(name: string, size: Vector3, cf: CFrame, face: Enum.NormalId, flat: boolean): Part
			local p = sc.part({ Name = name, Size = size, CFrame = origin * cf, Transparency = 1 })
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			sg.LightInfluence = 0
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(200, 132)
			sg.Parent = p
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(1, 1)
			f.BorderSizePixel = 0
			f.BackgroundColor3 = if flat then def.sky[1]:Lerp(def.sky[math.min(2, #def.sky)], 0.4) else Color3.new(1, 1, 1)
			f.BackgroundTransparency = 1
			f.Parent = sg
			if not flat then
				local g = Instance.new("UIGradient")
				g.Rotation = 90
				local keys = {}
				for i, c in def.sky do
					table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(1, #def.sky - 1), c))
				end
				g.Color = ColorSequence.new(keys)
				g.Parent = f
			end
			table.insert(skyFrames, f)
			return p
		end
		-- le dégradé couvre du plafond (y = 39,5) jusque sous l'horizon
		sky = panel("Sky", Vector3.new(190, 46, 0.4), CFrame.new(0, 16.5, -30.6), Enum.NormalId.Back, false)
		panel("SkyLeft", Vector3.new(0.4, 46, 90), CFrame.new(-94.2, 16.5, -10), Enum.NormalId.Right, false)
		panel("SkyRight", Vector3.new(0.4, 46, 90), CFrame.new(94.2, 16.5, -10), Enum.NormalId.Left, false)
		panel("SkyTop", Vector3.new(190, 0.4, 90), CFrame.new(0, 37.6, -10), Enum.NormalId.Bottom, true)
		skyFrame = skyFrames[1]
	end
	sc.sky = sky
	sc.skyFrame = skyFrame

	------------------------------------------------------------ déroulé
	local ok, err = pcall(def.play, sc)
	if not ok then
		warn("[Signature] " .. host.carId .. " : " .. tostring(err))
		folder:Destroy()
		return nil
	end
	table.sort(events, function(a, b)
		return a.t < b.t
	end)

	local function stop()
		if not alive then
			return
		end
		alive = false
		for _, tw in tweens do
			tw:Cancel()
		end
		for _, c in conns do
			c:Disconnect()
		end
		local c = handle.car
		c.x, c.y, c.z, c.yaw, c.pitch, c.roll, c.hide = 0, 0, 0, 0, 0, 0, 0
		handle.camW, handle.clear, handle.podHide, handle.exposure = 0, 0, 0, 0
		table.clear(handle.mood)
		folder:Destroy()
	end
	handle.stop = stop

	handle.step = function(since: number, dt: number): boolean
		if not alive then
			return false
		end
		if since >= T then
			stop()
			return false
		end
		now = since
		pose.dx, pose.dy, pose.dz, pose.dyaw, pose.dpitch, pose.droll = 0, 0, 0, 0, 0, 0
		local okStep, stepErr = pcall(function()
			for _, e in events do
				if not e.done and since >= e.t then
					e.done = true
					e.fn()
				end
			end
			for _, sp in spans do
				if not sp.done and since >= sp.t0 then
					local k = math.clamp((since - sp.t0) / math.max(1e-4, sp.t1 - sp.t0), 0, 1)
					if k >= 1 then
						sp.done = true
					end
					sp.fn(if sp.ease and k < 1 then sp.ease(k) else k, since)
				end
			end
			for _, f in everies do
				f(since, dt)
			end
		end)
		if not okStep then
			warn("[Signature] " .. host.carId .. " : " .. tostring(stepErr))
			stop()
			return false
		end
		do
			local c = handle.car
			c.x, c.y, c.z = pose.x + pose.dx, pose.y + pose.dy, pose.z + pose.dz
			c.yaw, c.pitch, c.roll, c.hide = pose.yaw + pose.dyaw, pose.pitch + pose.dpitch, pose.roll + pose.droll, pose.hide
		end
		-- enveloppe : entrée et sortie de la scène
		local env = smooth(0, GROUND_IN, since) * (1 - smooth(T - GROUND_OUT, T - 0.03, since))
		if ground then
			local g = Ease.outCubic(math.clamp(since / GROUND_IN, 0, 1)) * (1 - Ease.inCubic(math.clamp((since - (T - GROUND_OUT)) / (GROUND_OUT - 0.04), 0, 1)))
			ground:place(nil, Vector3.new(math.max(0.01, g) * 3.1, 1.4, math.max(0.01, g) * 1.45))
			handle.podHide = if g > 0.2 then 1 else 0
		end
		for _, f in skyFrames do
			f.BackgroundTransparency = 1 - env
		end
		handle.clear = env
		handle.exposure = (mood._exposure or 0) * env
		for k, base in moodBase do
			local v = mood[k]
			if v then
				handle.mood[k] = (base :: Color3):Lerp(v, env)
			end
		end
		-- la pose de la voiture revient d'elle-même à zéro en toute fin de scène (filet de sécurité)
		local back = 1 - smooth(T - 0.28, T - 0.02, since)
		if back < 1 then
			local c = handle.car
			c.x, c.y, c.z, c.pitch, c.roll = c.x * back, c.y * back, c.z * back, c.pitch * back, c.roll * back
			local full = math.floor(c.yaw / (2 * math.pi) + 0.5) * 2 * math.pi
			c.yaw = full + (c.yaw - full) * back
			c.hide *= back
		end
		-- caméra
		if camFn then
			local pos, look, fov, tilt = camFn(since)
			local cf = CFrame.lookAt(origin * pos, origin * look)
			if tilt then
				cf *= CFrame.Angles(0, 0, tilt)
			end
			handle.camCf = cf
			handle.fov = fov
			handle.camW = smooth(0, 0.45, since) * (1 - smooth(T - 0.6, T - 0.05, since))
		end
		return true
	end
	return handle
end

return Signature
