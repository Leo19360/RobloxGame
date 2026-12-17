--!strict
-- Scènes signature de la zone 6, Ruines oubliées : une mise en scène par voiture.
-- Accessoires Blender : blender/scenekit_z6.py. Moteur et repère : voir Signature/init.luau.
-- Durées : Commun 3,0 s, Peu commun 3,4 s, Rare 4,0 s, Épique 4,8 s, Légendaire 5,6 s, Mythique 6,4 s,
-- Secret 7,2 s, Divin 8,0 s.
-- Les statues du kit regardent vers -Z : on les tourne de 180° (FACE) pour qu'elles regardent la caméra.

local C = Color3.fromRGB
local V = Vector3.new
local TAU = math.pi * 2
local FACE = CFrame.Angles(0, math.pi, 0)

local GOLD = C(226, 168, 50)
local PALEGOLD = C(250, 214, 130)
local TURQ = C(60, 214, 200)
local JADE = C(61, 158, 107)
local STONE = C(158, 148, 128)
local OBSID = C(30, 24, 44)
local VIOLET = C(160, 90, 250)
local EMBER = C(255, 120, 40)
local LEAFC = C(96, 170, 70)
local WHITE = Color3.new(1, 1, 1)
local SANDG = { color = C(150, 126, 92), mat = Enum.Material.Sand }
local STONEG = { color = C(112, 106, 98), mat = Enum.Material.Slate }
local MOSSG = { color = C(84, 106, 74), mat = Enum.Material.Sand }
local NIGHTG = { color = C(92, 84, 108), mat = Enum.Material.Sand }
local ASHG = { color = C(74, 68, 70), mat = Enum.Material.Slate }
local NOON = { C(84, 150, 216), C(160, 204, 226), C(244, 226, 184) }
local JUNGLE = { C(40, 110, 104), C(120, 180, 140), C(226, 232, 170) }
local DUSK = { C(60, 40, 96), C(180, 90, 90), C(250, 180, 104) }
local TOMB = { C(14, 10, 24), C(56, 36, 44), C(130, 84, 50) }
local NIGHT = { C(8, 12, 38), C(28, 40, 92), C(96, 84, 136) }
local STORM = { C(14, 16, 28), C(40, 46, 70), C(96, 100, 124) }
local ASHSKY = { C(26, 22, 26), C(92, 56, 46), C(214, 116, 56) }
local TIME = { C(8, 6, 34), C(50, 30, 104), C(200, 150, 96) }

local function dayMood(sc: any)
	sc.mood({ ambient = C(204, 196, 180), outdoor = C(204, 196, 180), ccTint = C(255, 250, 240) })
	sc.expose(0)
end
local function duskMood(sc: any)
	sc.mood({ ambient = C(156, 132, 132), outdoor = C(156, 132, 132), ccTint = C(255, 240, 230) })
	sc.expose(0)
end
local function nightMood(sc: any)
	sc.mood({ ambient = C(104, 108, 148), outdoor = C(104, 108, 148), ccTint = C(236, 240, 255) })
	sc.expose(0)
end

local function polar(r: number, deg: number): (number, number)
	local a = math.rad(deg)
	return r * math.cos(a), r * math.sin(a)
end
-- fait sortir du sol un accessoire posé en cf
local function rise(sc: any, p: any, cf: CFrame, scale: any, depth: number, t0: number, t1: number, ease: any?)
	p:place(cf * CFrame.new(0, -depth, 0), scale)
	sc.span(t0, t1, function(k: number)
		p:place(cf * CFrame.new(0, -depth * (1 - k), 0), scale)
	end, ease or sc.E.outCubic)
end
local function sink(sc: any, p: any, cf: CFrame, scale: any, depth: number, t0: number, t1: number)
	sc.span(t0, t1, function(k: number)
		p:place(cf * CFrame.new(0, -depth * k, 0), scale)
		if k >= 1 then
			p:alpha(1)
		end
	end, sc.E.inCubic)
end
-- cap du monde de la pose de départ, et repère de la voiture (-Z = le nez, +X = son flanc droit)
local function homeYaw(sc: any): number
	return -sc.heading(0, -1)
end
local function carCF(sc: any): CFrame
	local c = sc.car
	return sc.cf(c.x + c.dx, c.y + c.dy, c.z + c.dz) * CFrame.Angles(0, c.yaw + c.dyaw - sc.heading(0, -1), 0)
end
-- le même avec le tangage et le roulis
local function fullCF(sc: any): CFrame
	local c = sc.car
	return carCF(sc) * CFrame.Angles(c.pitch + c.dpitch, 0, 0) * CFrame.Angles(0, 0, c.roll + c.droll)
end
-- longueur, largeur, hauteur de la voiture
local function carSize(sc: any): (number, number, number)
	local s = sc.model:GetExtentsSize()
	return math.clamp(math.max(s.X, s.Z), 5, 12), math.clamp(math.min(s.X, s.Z), 2.5, 6), math.clamp(s.Y, 1.6, 5)
end
-- point du monde -> coordonnées de la scène
local function toScene(sc: any, world: Vector3): Vector3
	return sc.cf(0, 0, 0):PointToObjectSpace(world)
end
-- tend entre deux points du monde une pièce d'un stud de long sur son axe Z
local function seg(p: any, a: Vector3, b: Vector3, w: number)
	local d = b - a
	local len = d.Magnitude
	if len < 0.02 then
		return
	end
	local up = if math.abs(d.Y) > len * 0.97 then V(1, 0, 0) else V(0, 1, 0)
	p:place(CFrame.lookAt(a + d / 2, b, up), V(w, w, len * 1.1))
end
-- dresse de a vers b une pièce d'un stud de haut, origine en bas (liane, avant-bras)
local function col(p: any, a: Vector3, b: Vector3, w: number)
	local d = b - a
	local len = d.Magnitude
	if len < 0.02 then
		return
	end
	local up = if math.abs(d.Y) > len * 0.97 then V(1, 0, 0) else V(0, 1, 0)
	p:place(CFrame.lookAt(a, b, up) * CFrame.Angles(-math.pi / 2, 0, 0), V(w, len, w))
end
-- rayon de lumière : bloc néon tendu entre deux points du monde
local function ray(sc: any, color: Color3, alpha: number): any
	local _ = alpha
	return sc.part({ Name = "Rayon", Material = Enum.Material.Neon, Color = color, Transparency = 1, Size = V(0.2, 0.2, 0.2), CFrame = sc.cf(0, -200, 0) })
end
local function aimRay(part: any, a: Vector3, b: Vector3, w: number, alpha: number)
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 then
		part.Transparency = 1
		return
	end
	local up = if math.abs(d.Y) > len * 0.97 then V(1, 0, 0) else V(0, 1, 0)
	part.Size = V(w, w, len)
	part.CFrame = CFrame.lookAt(a + d / 2, b, up)
	part.Transparency = alpha
end
-- courbe lisse passant par des points datés { t, Vector3 } ; rend la position à l'instant t
local function spline(keys: { any }): (number) -> Vector3
	return function(t: number): Vector3
		local n = #keys
		if t <= keys[1][1] then
			return keys[1][2]
		end
		if t >= keys[n][1] then
			return keys[n][2]
		end
		local i = 1
		while i < n - 1 and t > keys[i + 1][1] do
			i += 1
		end
		local p0, p1, p2, p3 = keys[math.max(1, i - 1)][2], keys[i][2], keys[i + 1][2], keys[math.min(n, i + 2)][2]
		local u = (t - keys[i][1]) / (keys[i + 1][1] - keys[i][1])
		local u2, u3 = u * u, u * u * u
		return (p1 * 2 + (p2 - p0) * u + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * u2 + (p1 * 3 - p0 - p2 * 3 + p3) * u3) * 0.5
	end
end
-- lacet et tangage à donner à une tête (qui regarde vers -Z) posée en neck pour viser un point du monde
local function aim(neck: CFrame, target: Vector3): (number, number)
	local l = neck:PointToObjectSpace(target)
	return math.atan2(-l.X, -l.Z), math.atan2(l.Y, math.sqrt(l.X * l.X + l.Z * l.Z))
end
-- poussière dorée qui flotte sur toute la scène ; rend l'émetteur
local function motes(sc: any, color: Color3, rate: number): any
	local e = sc.sparks(V(0, 0.5, -2), color, 0, 2.2, 0.28, 3.0, -1.0)
	e.Parent.Size = V(54, 0.5, 30)
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(40, 40)
	sc.rate(e, rate)
	return e
end
-- décor de fond : { nom, x, z, échelle, cap en degrés, { partie = couleur } } ; pousse au début, rentre à out
local function decor(sc: any, list: { any }, out: number)
	for i, d in list do
		local p = sc.prop(d[1])
		if d[6] then
			for tag, color in d[6] do
				p:tint(color, if tag == "all" then nil else tag)
			end
		end
		sc.grow(p, sc.cf(d[2], 0, d[3]) * CFrame.Angles(0, math.rad(d[5] or 0), 0), d[4], 0.06 + i * 0.05, 0.4)
		sc.shrink(p, out + i * 0.02, 0.24)
	end
end
-- nombre pseudo-aléatoire stable (0..1) pour l'élément i
local function rnd(i: number, salt: number?): number
	return (math.sin(i * 12.9898 + (salt or 0) * 78.233) * 43758.5453) % 1
end

local Z: { [string]: any } = {}

---------------------------------------------------------------------------------------------------
-- Rubble Runner (Commun) : les pierres éparses s'envolent et montent une arche derrière lui pendant
-- qu'il recule à travers. La clef de voûte tombe en place, il s'élance : l'arche tremble et s'écroule
-- pierre par pierre juste derrière son pare-chocs, et il ressort de la poussière en dérapage.
Z.rubble_runner = {
	ground = SANDG,
	sky = NOON,
	needs = { "RuinBlock_1", "RuinBlock_2", "RuinBlock_3", "Voussoir", "ColumnBroken", "PavingStone" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		dayMood(sc)
		motes(sc, C(250, 230, 190), 6)
		decor(sc, { { "ColumnBroken", -16, -13, 1.3, 20 }, { "ColumnBroken", 16.5, -12, 1.1, -30 }, { "PavingStone", -10, -2, 1.7, 10 }, { "PavingStone", 10, -3, 1.5, 70 }, { "RuinBlock_3", 13, -7, 1.5, 25 } }, 2.34)
		local AZ, S, LEG = -6, 1.5, 4.2
		local COLLAPSE = 1.54
		-- les pierres : six blocs de piédroit, neuf claveaux (la clef en dernier)
		local stones = {}
		for side = -1, 1, 2 do
			for j = 0, 2 do
				table.insert(stones, { name = "RuinBlock_2", s = 1.4, off = V(0, 0, 0), pos = V(side * 6.0, 0.7 + j * 1.4, AZ), rot = CFrame.Angles(0, (j % 2) * math.pi / 2, 0), t0 = 0.1 + j * 0.1 + (side + 1) * 0.02, key = false, rad = 0.8, fallAt = 0.1 + j * 0.03 })
			end
		end
		for k = -4, 4 do
			local key = k == 0
			table.insert(stones, { name = "Voussoir", s = S, off = V(0, 4.0 * S, 0), pos = V(0, LEG, AZ), rot = CFrame.Angles(0, 0, math.rad(k * 20)), t0 = if key then 0.96 else 0.4 + (4 - math.abs(k)) * 0.1 + (if k > 0 then 0.03 else 0), key = key, rad = 0.9, fallAt = math.abs(k) * 0.03 })
		end
		for i, m in stones do
			m.p = sc.prop(m.name)
			m.p:alpha(1)
			m.final = CFrame.new(m.pos) * m.rot * CFrame.new(m.off)
			local x, z = polar(11 + rnd(i) * 5, 200 + rnd(i, 1) * 140)
			m.start = if m.key then V(0, 24, AZ) else V(x, 0.4, z * 0.6 - 3)
			m.spin = CFrame.Angles(rnd(i, 2) * 5, rnd(i, 3) * 5, rnd(i, 4) * 5)
			m.dur = if m.key then 0.16 else 0.34
		end
		sc.every(function(t: number, dt: number)
			for i, m in stones do
				if t < m.t0 then
					continue
				end
				local cf: CFrame
				local size = m.s
				if t < COLLAPSE + m.fallAt then
					local k = math.clamp((t - m.t0) / m.dur, 0, 1)
					if k >= 1 and not m.set then
						m.set = true
						sc.sfx("clack", if m.key then 0.5 else 0.22, if m.key then 0.7 else 0.9 + i * 0.05, 0.2)
						local f = m.final.Position
						sc.dust(V(f.X, f.Y, f.Z), C(214, 196, 160), if m.key then 12 else 4, 5, 1.6, 0.4)
						if m.key then
							sc.shake(0.5)
						end
					end
					local e = if m.key then E.inQuad(k) else E.outCubic(k)
					local c = (m.start :: Vector3):Lerp(m.final.Position, e) + V(0, (if m.key then 0 else 5.5) * math.sin(math.pi * k), 0)
					local shiver = sc.smooth(1.34, 1.5, t)
					c += V(math.sin(t * 71 + i) * 0.07, math.sin(t * 57 + i * 2) * 0.04, math.cos(t * 63 + i) * 0.05) * shiver
					cf = sc.cf(c.X, c.Y, c.Z) * m.final.Rotation * (CFrame.identity :: CFrame):Lerp(m.spin, 1 - e)
					m.p:alpha(0)
					size = m.s * (0.4 + 0.6 * math.min(1, k * 3))
				else
					if not m.c then
						m.c = m.final.Position
						m.r = m.final.Rotation
						m.v = V(m.c.X * 0.5 + (rnd(i, 5) - 0.5) * 6, 1 + rnd(i, 6) * 5, 1.5 + rnd(i, 7) * 6)
						m.w = V(rnd(i, 8) - 0.5, rnd(i, 9) - 0.5, rnd(i, 10) - 0.5) * 9
					end
					m.v += V(0, -64 * dt, 0)
					m.c += m.v * dt
					if m.c.Y < m.rad and m.v.Y < 0 then
						m.c = V(m.c.X, m.rad, m.c.Z)
						if not m.hit then
							m.hit = true
							if i % 3 == 0 then
								sc.dust(V(m.c.X, 0.3, m.c.Z), C(214, 196, 160), 8, 7, 2.2, 0.5)
								sc.sfx("clack", 0.3, 0.6 + rnd(i) * 0.3, 0.25)
							end
						end
						m.v = V(m.v.X * 0.55, if m.v.Y > -5 then 0 else -m.v.Y * 0.35, m.v.Z * 0.55)
						m.w *= 0.5
					end
					m.r *= CFrame.Angles(m.w.X * dt, m.w.Y * dt, m.w.Z * dt)
					cf = sc.cf(m.c.X, m.c.Y, m.c.Z) * m.r
					size = m.s * (1 - sc.smooth(2.26, 2.56, t))
					if t > 2.56 then
						m.p:alpha(1)
					end
				end
				m.p:place(cf * CFrame.new(-m.off), math.max(0.001, size))
			end
		end)
		-- la voiture : marche arrière sous l'arche en chantier, élan, sortie en dérapage
		local back = sc.path({ { 0.2, 0, 0 }, { 0.52, 0, -5 }, { 0.92, 0, -13.5 } })
		sc.drive(back, 0.2, 0.92, { reverse = true })
		local run = sc.path({ { 1.24, 0, -13.5 }, { 1.5, 0, -6.5 }, { 1.7, -1, 1 }, { 1.88, -5, 4 }, { 2.06, -8.5, 0.5 }, { 2.22, -5.5, -2.6 }, { 2.4, -0.6, -0.3 } })
		sc.drive(run, 1.24, 2.4, { bank = 0.04, drift = function(t: number)
			return 0.45 * sc.smooth(1.8, 1.95, t) * (1 - sc.smooth(2.2, 2.38, t))
		end })
		sc.home(2.4, 2.68)
		local tail = sc.dust(V(0, 0.3, 0), C(220, 200, 160), 0, 6, 2.0, 0.5)
		sc.every(function(t: number)
			local rev = sc.smooth(0.95, 1.0, t) * (1 - sc.smooth(1.22, 1.26, t))
			car.dyaw = math.sin(t * 40) * 0.025 * rev
			car.dpitch = -0.05 * rev + 0.09 * sc.smooth(1.24, 1.34, t) * (1 - sc.smooth(1.5, 1.7, t))
			car.dy = math.sin(t * 46) * 0.04 * rev + sc.bounce(t, 2.4, 0.12, 20)
			tail.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(tail, if t > 1.24 and t < 2.4 then 40 else 0)
		end)
		sc.on(0.1, function()
			sc.sfx("riser", 0.3, 1.0, 0.9)
		end)
		sc.on(0.96, function()
			sc.sfx("powered", 0.4, 1.0, 0.5)
		end)
		sc.on(1.24, function()
			sc.sfx("zip", 0.45, 1.0, 0.6)
		end)
		sc.on(COLLAPSE, function()
			sc.sfx("boom", 0.5, 0.9, 0.9)
			sc.sfx("low", 0.45, 0.8, 0.8)
			sc.shake(1.5)
			sc.dust(V(-6, 1, AZ), C(214, 196, 160), 16, 10, 3.2, 0.8)
			sc.dust(V(6, 1, AZ), C(214, 196, 160), 16, 10, 3.2, 0.8)
			sc.dust(V(0, 7, AZ), C(214, 196, 160), 14, 8, 3.0, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(3, 4.4, 26), E.inOutSine }, { 1.3, V(1.5, 3.2, 24), E.inOutSine }, { 1.72, V(0, 2.4, 20), E.outCubic }, { 2.3, V(-2, 3.6, 22), E.inOutSine }, { 3.0, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 5.4, -6) }, { 1.3, V(0, 4.6, -6) }, { 1.72, V(0, 2.6, -2) }, { 2.3, V(-3, 1.6, 0) }, { 2.75, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 56 }, { 1.3, 54 }, { 1.72, 56 }, { 2.3, 48 }, { 2.8, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Vine Wagon (Peu commun) : quatre lianes sortent du sol, se penchent et se nouent aux quatre coins
-- de son toit, une cinquième s'enroule autour de sa caisse. Elles le soulèvent comme une marionnette :
-- il penche à gauche, à droite, salue du nez, puis elles le reposent et rentrent sous terre.
Z.vine_wagon = {
	ground = { color = C(120, 100, 76), mat = Enum.Material.Sand },
	sky = { C(60, 130, 150), C(150, 196, 170), C(246, 232, 180) },
	needs = { "VineSeg", "VineLeaf", "VineCoil", "Blossom", "ColumnBroken", "RuinBlock_1", "Fern" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(184, 184, 164), outdoor = C(184, 184, 164), ccTint = C(250, 255, 244) })
		sc.expose(0)
		local L, W, H = carSize(sc)
		local VINE, LEAF = C(44, 96, 40), C(78, 140, 56)
		motes(sc, C(214, 240, 150), 9)
		decor(sc, { { "ColumnBroken", -15, -12, 1.2, 15 }, { "Fern", -11, -10, 1.9, 0, { all = C(50, 110, 56) } }, { "Fern", 12, -11, 2.2, 90, { all = C(50, 110, 56) } }, { "RuinBlock_1", 15, -8, 1.5, 30 }, { "Fern", 4, -14, 1.7, 40, { all = C(60, 120, 60) } } }, 2.84)
		local SEGS = 7
		local lift = E.track({ { 1.05, 0 }, { 1.55, 4.4, E.inOutSine }, { 2.4, 4.4 }, { 2.68, 0, E.inQuad } })
		local roll = E.track({ { 1.45, 0 }, { 1.75, 0.36, E.inOutSine }, { 2.05, -0.36, E.inOutSine }, { 2.3, 0, E.inOutSine } })
		local pitch = E.track({ { 1.05, 0 }, { 1.3, 0.16, E.outCubic }, { 1.5, 0, E.inOutSine }, { 2.2, 0 }, { 2.4, -0.26, E.inOutSine }, { 2.58, 0, E.inOutSine } })
		local sway = E.track({ { 1.5, 0 }, { 1.75, 2.2, E.inOutSine }, { 2.05, -2.2, E.inOutSine }, { 2.35, 0, E.inOutSine } })
		local turn = E.track({ { 1.5, 0 }, { 1.78, 0.4, E.inOutSine }, { 2.08, -0.4, E.inOutSine }, { 2.36, 0, E.inOutSine } })
		-- coin du toit (côté, bout) -> pied de la liane : avant droit, avant gauche, arrière droit, arrière gauche
		local vines = {}
		for i, c in { { 1, -1, 10.5, -0.5 }, { -1, -1, 8, -7.5 }, { 1, 1, -10.5, -0.5 }, { -1, 1, -8, -7.5 } } do
			local v = { sx = c[1], sz = c[2], base = V(c[3], 0, c[4]), segs = {}, leaves = {}, latched = false }
			for j = 1, SEGS do
				v.segs[j] = sc.prop("VineSeg")
				v.segs[j]:tint(VINE)
				v.segs[j]:alpha(1)
			end
			for j = 1, 3 do
				v.leaves[j] = sc.prop("VineLeaf")
				v.leaves[j]:tint(LEAF)
				v.leaves[j]:alpha(1)
			end
			v.flower = sc.prop("Blossom")
			v.flower:tint(if i % 2 == 0 then C(240, 120, 60) else C(236, 80, 130), "petals")
			v.flower:alpha(1)
			v.g = E.track({ { 0.12 + i * 0.05, 0 }, { 0.84 + i * 0.04, 1, E.outCubic }, { 2.72, 1 }, { 3.0, 0, E.inCubic } })
			vines[i] = v
		end
		local coil = sc.prop("VineCoil")
		coil:tint(VINE, "stem")
		coil:tint(LEAF, "leaves")
		coil:alpha(1)
		local wrap = E.track({ { 0.7, 0 }, { 1.05, 1, E.outCubic }, { 2.5, 1 }, { 2.72, 0, E.inCubic } })
		sc.every(function(t: number)
			car.y = lift(t)
			car.roll = roll(t)
			car.pitch = pitch(t)
			car.x = sway(t)
			car.yaw = turn(t)
			local fight = sc.smooth(0.45, 0.55, t) * (1 - sc.smooth(1.0, 1.1, t))
			car.dyaw = math.sin(t * 31) * 0.05 * fight
			car.dy = sc.hop(t, 0.5, 0.2, 0.7) + sc.hop(t, 0.78, 0.18, 0.5) + sc.bounce(t, 2.68, 0.3, 18) + math.sin(t * 5) * 0.12 * sc.smooth(1.55, 1.7, t) * (1 - sc.smooth(2.3, 2.45, t))
			local body = fullCF(sc)
			local up = math.clamp(car.y / 4.4, 0, 1)
			for i, v in vines do
				local g = v.g(t)
				local tip = body * V(v.sx * W * 0.4, H * 0.92, v.sz * L * 0.34)
				local base = sc.pos(v.base.X, 0, v.base.Z)
				local top = sc.pos(v.base.X * 0.6 + math.sin(t * 2.3 + i) * 0.5, 9.5 + up * 3 + math.sin(t * 3.1 + i * 2) * 0.3, v.base.Z * 0.6 - 1)
				local ctrl = top * 2 - (base + tip) / 2
				local function at(u: number): Vector3
					return base * ((1 - u) * (1 - u)) + ctrl * (2 * u * (1 - u)) + tip * (u * u)
				end
				for j, s in v.segs do
					local u0 = (j - 1) / SEGS
					if g <= u0 + 0.01 then
						s:alpha(1)
					else
						s:alpha(0)
						col(s, at(u0), at(math.min(j / SEGS, g)), 0.85 - 0.4 * u0)
					end
				end
				for j, lf in v.leaves do
					local u = 0.22 + j * 0.2
					if g <= u then
						lf:alpha(1)
					else
						lf:alpha(0)
						lf:place(CFrame.new(at(u)) * CFrame.Angles(0, i * 1.7 + j * 2.1, 0) * CFrame.Angles(0, 0, (if j % 2 == 0 then 1 else -1) * (0.8 + math.sin(t * 4 + j) * 0.12)), 1.25 * math.min(1, (g - u) * 6))
					end
				end
				local bloom = E.outBack(math.clamp((t - 1.0 - i * 0.06) / 0.3, 0, 1)) * (1 - sc.smooth(2.6, 2.74, t))
				if bloom <= 0.01 then
					v.flower:alpha(1)
				else
					v.flower:alpha(0)
					v.flower:place(CFrame.new(at(0.5) + V(0, 0.4, 0)) * CFrame.Angles(0.5, t * 0.8 + i, 0), 1.7 * bloom)
				end
				if g >= 0.999 and not v.latched then
					v.latched = true
					sc.sfx("clack", 0.3, 1.2 + i * 0.1, 0.15)
					local p = toScene(sc, tip)
					sc.sparks(p, LEAFC, 8, 7, 0.35, 0.4, 14)
				end
			end
			local w = wrap(t)
			if w <= 0.01 then
				coil:alpha(1)
			else
				coil:alpha(0)
				coil:place(body * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, t * 0.5, 0), V(W * 0.64, H * 0.85 * w, L * 0.58))
			end
		end)
		sc.on(0.12, function()
			sc.sfx("riser", 0.3, 0.8, 0.9)
			for _, v in vines do
				sc.dust(V(v.base.X, 0.3, v.base.Z), C(120, 150, 90), 8, 6, 2.0, 0.5)
			end
		end)
		sc.on(1.05, function()
			sc.sfx("whoosh", 0.4, 0.8, 0.7)
			sc.sfx("sparkle", 0.3, 1.0, 0.8)
		end)
		sc.on(1.6, function()
			sc.sfx("whoosh", 0.3, 1.1, 0.4)
		end)
		sc.on(1.9, function()
			sc.sfx("whoosh", 0.3, 1.25, 0.4)
		end)
		sc.on(2.3, function()
			sc.sfx("chime", 0.35, 1.1, 0.6)
		end)
		sc.on(2.68, function()
			sc.sfx("low", 0.35, 1.3, 0.4)
			sc.dust(V(0, 0.3, 0), C(150, 170, 110), 12, 8, 2.4, 0.5)
			sc.sparks(V(0, 1, 0), LEAFC, 16, 12, 0.4, 0.6, 20)
			sc.shake(0.5)
		end)
		sc.on(2.74, function()
			sc.sfx("zip", 0.3, 0.8, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(0, 3.6, 22), E.inOutSine }, { 1.6, V(1.5, 5, 25), E.inOutSine }, { 2.4, V(-1.5, 5, 25), E.inOutSine }, { 2.9, V(0, 3.6, 22), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 2.6, 0) }, { 1.6, V(0, 5.6, 0) }, { 2.4, V(0, 5.6, 0) }, { 2.85, V(0, 1.8, 0) }, { 3.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 46 }, { 1.6, 56 }, { 2.4, 56 }, { 2.9, 44 }, { 3.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Scarab Scout (Rare) : le sable se soulève et un scarabée d'or géant en jaillit, élytres ouverts. Il
-- tourne autour de lui de plus en plus vite et de plus en plus haut en laissant un ruban de lumière,
-- et lui pivote sur place pour ne pas le lâcher du regard, le nez de plus en plus levé. Le scarabée
-- pique, se pose sur son toit, sa gemme s'allume, et il se défait en poussière d'or.
Z.scarab_scout = {
	ground = SANDG,
	sky = DUSK,
	needs = { "Scarab", "ScarabWing", "Obelisk", "RuinBlock_3", "PavingStone" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		duskMood(sc)
		local _, _, H = carSize(sc)
		motes(sc, C(255, 220, 150), 8)
		decor(sc, { { "Obelisk", -16, -12, 1.6, 180 }, { "Obelisk", 16, -13, 1.4, 180 }, { "RuinBlock_3", 9, -9, 1.7, 20 }, { "PavingStone", -7, -8, 1.6, 0 } }, 3.4)
		local S = 2.0
		local bug = sc.prop("Scarab")
		bug:alpha(1)
		local wings = { sc.prop("ScarabWing"), sc.prop("ScarabWing") }
		for _, w in wings do
			w:alpha(1)
		end
		local T0, T1, T2 = 0.75, 2.85, 3.15
		local A0 = math.atan2(-4, -9)
		local function orbit(t: number): Vector3
			local k = math.clamp((t - T0) / (T1 - T0), 0, 1)
			local a = A0 + TAU * 2.6 * (0.4 * k + 0.6 * k * k)
			local r = 9.5 - 4 * k
			return V(r * math.cos(a), 2.4 + 4.6 * k + math.sin(t * 5) * 0.5, r * math.sin(a) * 0.75 - 1)
		end
		local function flight(t: number): Vector3
			if t < T0 then
				return V(-9, -1.5, -4):Lerp(orbit(T0), E.outCubic(math.clamp((t - 0.5) / (T0 - 0.5), 0, 1)))
			elseif t < T1 then
				return orbit(t)
			end
			local k = E.inOutSine(math.clamp((t - T1) / (T2 - T1), 0, 1))
			local a, b, c = orbit(T1), V(0, H + 9, -1), V(car.x, car.y + H * 0.95 + 0.45 * S, car.z)
			return a * ((1 - k) * (1 - k)) + b * (2 * k * (1 - k)) + c * (k * k)
		end
		local glow = sc.light(V(-9, 2, -4), C(255, 200, 90), 26, 0)
		local trail = sc.trail(bug:part("body"), V(0, 0.3, 1.6), V(0, -0.3, 1.6), ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 200, 90)), ColorSequenceKeypoint.new(0.5, C(250, 150, 40)), ColorSequenceKeypoint.new(1, C(40, 200, 190)) }), 1.5, 1)
		trail.LightEmission = 0.35
		trail.Transparency = NumberSequence.new(0.3, 1)
		trail.Enabled = false
		local nextRing = 1.0
		local gone = false
		sc.every(function(t: number, dt: number)
			if t < 0.5 or gone then
				return
			end
			local p = flight(t)
			local cf: CFrame
			local landed = t >= T2
			if landed then
				cf = carCF(sc) * CFrame.new(0, H * 0.95 + 0.45 * S, 0)
			else
				local d = flight(t + 0.03) - p
				if d.Magnitude < 0.001 then
					d = V(1, 0, 0)
				end
				cf = CFrame.lookAt(sc.pos(p.X, p.Y, p.Z), sc.pos(p.X + d.X, p.Y + d.Y, p.Z + d.Z)) * CFrame.Angles(0, 0, 0.45 * sc.smooth(T0, T0 + 0.3, t) * (1 - sc.smooth(T1, T2, t)))
			end
			local size = S * E.outBack(math.clamp((t - 0.5) / 0.25, 0, 1))
			bug:alpha(0)
			bug:place(cf, size)
			trail.Enabled = t > T0 and t < T2 - 0.05
			local open = 1 - sc.smooth(T2, T2 + 0.12, t)
			local flap = 0.3 + 0.55 * math.sin(t * 44)
			for i, w in wings do
				if open <= 0.02 then
					w:alpha(1)
				else
					w:alpha(0.35)
					local side = if i == 1 then -1 else 1
					local root = cf * CFrame.new(side * 0.45 * size, 0.5 * size, 0.1 * size)
					w:place(if i == 1 then root * CFrame.Angles(0, 0, -flap * open) else root * CFrame.Angles(0, 0, math.pi) * CFrame.Angles(0, 0, flap * open), V(size, size, size * open))
				end
			end
			glow.Parent.CFrame = cf
			glow.Brightness = 2.2 * math.min(1, (t - 0.5) * 4)
			-- la voiture ne le quitte pas des yeux
			if t > 0.7 and t < 2.95 then
				local target = sc.near(car.yaw, sc.heading(p.X - car.x, p.Z - car.z))
				car.yaw += (target - car.yaw) * math.min(1, dt * 7)
				car.pitch = 0.16 * sc.smooth(1.2, 2.8, t)
			end
			if not landed and t > nextRing then
				nextRing = t + 0.3
				sc.ring(V(p.X, 0.1, p.Z), C(255, 200, 90), 0.5, 3.2, 0.5, 2)
			end
		end)
		sc.home(2.95, 3.36)
		sc.every(function(t: number)
			car.dy = sc.hop(t, 0.5, 0.22, 0.8) + sc.bounce(t, T2, 0.14, 24) + sc.hop(t, 3.44, 0.24, 0.9) + sc.bounce(t, 3.68, 0.12, 22)
			car.dz = 1.2 * sc.smooth(0.5, 0.7, t) * (1 - sc.smooth(0.9, 1.4, t))
		end)
		local mound = sc.dust(V(-9, 0.3, -4), C(226, 196, 140), 0, 6, 2.6, 0.6)
		sc.every(function(t: number)
			sc.rate(mound, if t > 0.1 and t < 0.55 then 30 else 0)
		end)
		sc.on(0.1, function()
			sc.sfx("low", 0.4, 1.0, 0.6)
		end)
		sc.on(0.5, function()
			sc.sfx("boom", 0.4, 1.4, 0.5)
			sc.dust(V(-9, 0.4, -4), C(226, 196, 140), 22, 12, 3, 0.7)
			sc.sparks(V(-9, 1, -4), GOLD, 20, 16, 0.4, 0.5, 30)
			sc.shake(0.7)
		end)
		sc.on(T0, function()
			sc.sfx("riserLong", 0.35, 1.0, 2.2)
			sc.sfx("shimmer", 0.3, 1.0, 2.0)
		end)
		for i, tt in { 1.25, 1.75, 2.15, 2.5 } do
			sc.on(tt, function()
				sc.sfx("whoosh", 0.28, 0.9 + i * 0.12, 0.4)
			end)
		end
		sc.on(T2, function()
			sc.sfx("clack", 0.4, 1.3, 0.2)
			sc.sparks(V(car.x, H + 1, car.z), GOLD, 12, 9, 0.35, 0.4, 20)
		end)
		sc.on(3.42, function()
			gone = true
			bug:alpha(1)
			for _, w in wings do
				w:alpha(1)
			end
			glow.Brightness = 0
			local p = V(car.x, H + 1, car.z)
			sc.sparks(p, GOLD, 60, 22, 0.6, 0.7, 14)
			sc.sparks(p, TURQ, 24, 16, 0.4, 0.6, 10)
			sc.ring(V(car.x, 0.1, car.z), C(255, 200, 90), 2, 18, 0.55, 3)
			sc.flash(C(255, 220, 140), 0.35, 0.3)
			sc.sfx("chimes", 0.45, 1.0, 1.0)
			sc.sfx("ding", 0.4, 1.2, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(-2, 3, 22), E.inOutSine }, { 1.2, V(0, 4.6, 25), E.inOutSine }, { 2.8, V(0, 6, 26), E.inOutSine }, { 3.2, V(0, 4, 19), E.inOutSine }, { 3.6, V(0, 3.6, 20) }, { 4.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(-4, 1.5, -2) }, { 1.2, V(0, 3, -1) }, { 2.8, V(0, 4.8, -1) }, { 3.2, V(0, 2.6, 0) }, { 3.8, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.2, 54 }, { 2.8, 56 }, { 3.2, 44 }, { 3.8, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Totem Trekker (Rare) : cinq totems de pierre sortent de terre l'un après l'autre, des bords vers le
-- centre, et il se tourne vers chacun. Leurs yeux s'allument, ils se balancent en cadence et lui saute
-- sur les temps, fait un tour complet. Puis ils s'inclinent tous vers lui, en vague, et il leur rend
-- le salut d'un coup de nez.
Z.totem_trekker = {
	ground = STONEG,
	sky = DUSK,
	needs = { "Totem", "Brazier", "PavingStone", "Fern" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		duskMood(sc)
		motes(sc, C(255, 200, 130), 7)
		decor(sc, { { "Fern", -17, -9, 2.0, 0 }, { "Fern", 17, -10, 2.2, 60 }, { "PavingStone", -5, -4, 1.6, 0 }, { "PavingStone", 5, -5, 1.8, 50 } }, 3.4)
		local spots = { { -13.5, -4, 1.2 }, { -7.3, -8.5, 1.36 }, { 0, -10.5, 1.56 }, { 7.3, -8.5, 1.36 }, { 13.5, -4, 1.2 } }
		local order = { 1, 5, 2, 4, 3 }
		local DARK = C(24, 40, 40)
		local totems = {}
		local yawKeys: { any } = { { 0.1, 0 } }
		local prev = 0
		for n, i in order do
			local s = spots[i]
			local p = sc.prop("Totem")
			p:tint(DARK, "eyes")
			p:alpha(1)
			local t0 = 0.15 + (n - 1) * 0.3
			totems[i] = { p = p, s = s[3], x = s[1], z = s[2], t0 = t0, depth = 7.6 * s[3], base = CFrame.lookAt(sc.pos(s[1], 0, s[2]), sc.pos(0, 0, 3)), awake = false, bow = 2.62 + math.abs(i - 3) * -0.05 + 0.1, side = if i % 2 == 0 then 1 else -1 }
			prev = sc.near(prev, sc.heading(s[1], s[2]))
			table.insert(yawKeys, { t0 + 0.04, yawKeys[#yawKeys][2] })
			table.insert(yawKeys, { t0 + 0.24, prev, E.outCubic })
		end
		local look = E.track(yawKeys)
		local BEATS = { 1.85, 2.05, 2.25, 2.45 }
		local function beat(t: number): number
			local b = 0
			for _, tb in BEATS do
				b += sc.hop(t, tb, 0.18, 1)
			end
			return b
		end
		sc.every(function(t: number)
			local b = beat(t)
			local dance = sc.smooth(1.75, 1.85, t) * (1 - sc.smooth(2.55, 2.65, t))
			for i, m in totems do
				if t < m.t0 then
					continue
				end
				local k = E.outCubic(math.clamp((t - m.t0) / 0.38, 0, 1))
				local down = E.inCubic(math.clamp((t - 3.28) / 0.3, 0, 1))
				local y = -m.depth * (1 - k) - m.depth * down
				local shake = (1 - k) * math.sin(t * 60 + i) * 0.08
				local rock = 0.13 * math.sin((t - 1.85) * math.pi / 0.2) * m.side * dance
				local bow = 0.5 * (E.inOutSine(math.clamp((t - m.bow) / 0.3, 0, 1)) - E.inOutSine(math.clamp((t - 3.1) / 0.2, 0, 1)))
				m.p:alpha(if down >= 1 then 1 else 0)
				m.p:place(m.base * CFrame.new(shake, y + b * 0.35 * dance, 0) * CFrame.Angles(-bow, 0, rock), m.s)
				if k >= 0.9 and not m.awake then
					m.awake = true
					m.p:tint(TURQ, "eyes")
					sc.sparks(V(m.x, 5 * m.s, m.z + 1.5), TURQ, 14, 10, 0.4, 0.5, 8)
					sc.sfx("ding", 0.3, 0.7 + i * 0.08, 0.5)
				end
				if m.awake then
					m.p:tint(TURQ:Lerp(WHITE, 0.6 * b * dance + 0.5 * sc.smooth(m.bow, m.bow + 0.3, t) * (1 - sc.smooth(3.05, 3.2, t))), "eyes")
				end
			end
			-- la voiture : un regard pour chacun, la danse, le salut
			if t < 3.2 then
				local kspin = math.clamp((t - 2.22) / 0.4, 0, 1)
				car.yaw = look(t) + (if kspin > 0 and kspin < 1 then TAU * E.inOutSine(kspin) else 0)
			end
			local nod = sc.hop(t, 2.78, 0.36, 1)
			car.dpitch = -0.15 * nod
			car.dy = b * 0.8 * dance + sc.bounce(t, 2.65, 0.1, 22) - 0.1 * nod
			for _, m in totems do
				car.dy += sc.hop(t, m.t0 + 0.02, 0.2, 0.4)
			end
		end)
		sc.home(3.2, 3.62)
		-- braseros
		local fires = {}
		for i, x in { -10.5, 10.5 } do
			local p = sc.prop("Brazier")
			sc.grow(p, sc.cf(x, 0, 2), 1.6, 0.12 + i * 0.05, 0.35)
			sc.shrink(p, 3.42, 0.2)
			fires[i] = sc.flames(V(x, 3.4, 2), 1.5, 0, ColorSequence.new(C(255, 230, 150), C(255, 110, 40)))
		end
		sc.every(function(t: number)
			for _, f in fires do
				sc.rate(f, if t > 1.72 and t < 3.3 then 26 else 0)
			end
		end)
		for _, m in totems do
			sc.on(m.t0, function()
				sc.sfx("low", 0.4, 0.8 + (m.t0 - 0.15) * 0.4, 0.5)
				sc.dust(V(m.x, 0.3, m.z), C(170, 160, 140), 12, 8, 2.6, 0.6)
				sc.shake(0.5)
			end)
		end
		sc.on(1.72, function()
			sc.sfx("powered", 0.35, 0.9, 0.5)
			sc.flash(C(120, 255, 240), 0.22, 0.25)
		end)
		for i, tb in BEATS do
			sc.on(tb, function()
				sc.sfx("low", 0.45, if i % 2 == 0 then 1.25 else 1.0, 0.3)
				sc.sfx("clack", 0.3, 0.8, 0.15)
				sc.ring(V(0, 0.1, 0), TURQ, 2, 11, 0.35, 2)
			end)
		end
		sc.on(2.62, function()
			sc.sfx("whoosh", 0.4, 0.7, 0.7)
			sc.sfx("choir", 0.3, 1.0, 1.0)
		end)
		sc.on(2.96, function()
			sc.ring(V(0, 0.1, 0), TURQ, 3, 22, 0.5, 3)
			sc.flash(C(120, 255, 240), 0.25, 0.3)
			sc.sfx("chime", 0.4, 1.0, 0.7)
		end)
		sc.on(3.28, function()
			sc.sfx("low", 0.4, 0.7, 0.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.5, V(0, 4.4, 25), E.inOutSine }, { 2.6, V(0, 4.2, 24) }, { 3.0, V(0, 3.4, 23), E.inOutSine }, { 3.5, V(0, 3.6, 22), E.inOutSine }, { 4.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.5, V(0, 4.6, -4) }, { 3.0, V(0, 3.8, -3) }, { 3.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.5, 56 }, { 3.0, 54 }, { 3.6, 44 }, { 4.0, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Jade Idol (Épique) : une idole couverte de mousse sort du sol du temple derrière lui. Sa pierre
-- redevient jade, ses anneaux d'or s'allument, ses yeux s'ouvrent : deux rayons verts le balaient du
-- nez à la queue et le soulèvent. Puis l'idole lâche son onde : un anneau d'énergie le traverse, le
-- retourne en saut périlleux, et il retombe chargé d'étincelles de jade pour un tour sur place.
Z.jade_idol = {
	ground = STONEG,
	sky = { C(10, 16, 36), C(24, 64, 74), C(96, 160, 124) },
	needs = { "Idol", "IdolEye", "Hoop", "Shard_1", "Shard_2", "Column", "ColumnBroken" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(108, 126, 122), outdoor = C(108, 126, 122), ccTint = C(240, 255, 246) })
		sc.expose(0)
		local L, _, H = carSize(sc)
		motes(sc, C(170, 255, 190), 8)
		decor(sc, { { "Column", -16, -9, 1.3, 0 }, { "ColumnBroken", 16, -10, 1.6, -20 }, { "ColumnBroken", -11, -15, 1.2, 30 }, { "Column", 12, -16, 1.2, 0 } }, 4.2)
		local S = 2.3
		local BASE = sc.cf(0, 0, -11) * FACE
		local MOSS, BEAMC = C(92, 108, 92), C(90, 240, 140)
		local idol = sc.prop("Idol")
		local jade0, gold0, base0 = idol:part("jade").Color, idol:part("gold").Color, idol:part("base").Color
		idol:tint(MOSS)
		idol:alpha(1)
		local eyes = { sc.prop("IdolEye"), sc.prop("IdolEye") }
		for _, e in eyes do
			e:tint(BEAMC)
			e:alpha(1)
		end
		local beams = { ray(sc, BEAMC, 0.2), ray(sc, BEAMC, 0.2) }
		local halos = { ray(sc, BEAMC, 0.78), ray(sc, BEAMC, 0.78) }
		local glow = sc.light(V(0, 11, -8), C(110, 255, 150), 48, 0)
		local up = E.track({ { 0.1, -15 }, { 0.95, 0, E.outCubic }, { 1.95, 0 }, { 2.6, 0.9, E.inOutSine }, { 3.9, 0.9 }, { 4.02, 0, E.inQuad }, { 4.38, -15.5, E.inCubic } })
		local open = E.track({ { 1.6, 0 }, { 1.86, 1, E.outBack }, { 2.74, 1 }, { 2.8, 1.5 }, { 3.0, 1, E.outCubic }, { 3.85, 1 }, { 4.02, 0, E.inQuad } })
		local yawF = sc.near(0, sc.heading(0, -1))
		local yaw = E.track({ { 0.3, 0 }, { 0.9, yawF, E.inOutSine }, { 1.95, yawF }, { 2.75, yawF + 1.2, E.linear }, { 3.6, yawF + 3.0, E.outCubic }, { 4.05, yawF + 3.0 + TAU, E.inOutSine } })
		local alt = E.track({ { 1.95, 0 }, { 2.4, 2.6, E.inOutSine }, { 2.76, 2.8 }, { 3.15, 6.6, E.outCubic }, { 3.6, 0, E.inQuad } })
		local slide = E.track({ { 1.4, 0 }, { 1.9, 2.4, E.outCubic }, { 2.76, 2.4 }, { 3.6, 0.6, E.outCubic } })
		local wave = {}
		for i = 1, 2 do
			wave[i] = sc.prop("Hoop")
			wave[i]:tint(BEAMC)
			wave[i]:alpha(1)
		end
		local orbit = sc.sparks(V(0, 1, 0), BEAMC, 0, 4, 0.5, 0.5, 0)
		sc.every(function(t: number)
			-- l'idole
			local wake = sc.smooth(0.95, 1.56, t) * (1 - sc.smooth(3.95, 4.3, t))
			idol:tint(MOSS:Lerp(jade0, wake), "jade")
			idol:tint(MOSS:Lerp(gold0, wake), "gold")
			idol:tint(MOSS:Lerp(base0, wake * 0.6), "base")
			local cf = BASE * CFrame.new(math.sin(t * 58) * 0.06 * (1 - sc.smooth(0.8, 0.95, t)), up(t) + math.sin(t * 2.4) * 0.15 * sc.smooth(2.4, 2.6, t) * (1 - sc.smooth(3.8, 3.95, t)), 0)
			idol:alpha(if t > 4.37 then 1 else 0)
			idol:place(cf, S)
			local o = open(t)
			local eyeAt = {}
			for i, e in eyes do
				local side = if i == 1 then -1 else 1
				local ecf = cf * CFrame.new(side * 0.45 * S, 4.75 * S, -1.12 * S)
				eyeAt[i] = ecf.Position
				if o <= 0.02 then
					e:alpha(1)
				else
					e:alpha(0)
					e:place(ecf, V(S * 1.2, S * 1.3 * o, S * 1.2))
				end
			end
			glow.Brightness = 2.6 * math.min(o, 1.2) + 4 * sc.hop(t, 2.74, 0.3, 1)
			-- la voiture
			car.yaw = yaw(t)
			car.y = alt(t)
			car.z = slide(t)
			local kf = math.clamp((t - 2.8) / 0.74, 0, 1)
			car.pitch = if kf > 0 and kf < 1 then TAU * E.inOutSine(kf) else 0
			local held = sc.smooth(1.95, 2.3, t) * (1 - sc.smooth(2.7, 2.76, t))
			car.dy = math.sin(t * 3.2) * 0.2 * held + sc.bounce(t, 3.6, 0.4, 16, 5) + sc.hop(t, 0.12, 0.2, 0.5)
			car.droll = math.sin(t * 2.6) * 0.1 * held
			car.dyaw = math.sin(t * 33) * 0.03 * sc.smooth(1.4, 1.5, t) * (1 - sc.smooth(1.9, 1.95, t))
			-- les rayons balaient la caisse
			local scan = sc.smooth(1.95, 2.05, t) * (1 - sc.smooth(2.66, 2.74, t))
			local body = carCF(sc)
			for i = 1, 2 do
				local target = body * V(0, H * 0.5, L * 0.45 * math.sin((t - 1.95) * 8 + i * math.pi))
				if scan <= 0.02 then
					beams[i].Transparency = 1
					halos[i].Transparency = 1
				else
					aimRay(beams[i], eyeAt[i], target, 0.3 * scan, 0.15)
					aimRay(halos[i], eyeAt[i], target, 1.1 * scan, 0.8)
				end
			end
			-- l'onde
			for i, w in wave do
				local k = math.clamp((t - 2.76 - (i - 1) * 0.12) / 0.5, 0, 1)
				if k <= 0 or k >= 1 then
					w:alpha(1)
				else
					w:alpha(k * k)
					local r = 1 + 15 * E.outCubic(k)
					w:place(sc.cf(0, 7, -9 + 17 * E.outCubic(k)) * CFrame.Angles(math.pi / 2, 0, 0), V(r, 4 * (1 - k * 0.6), r))
				end
			end
			orbit.Parent.CFrame = sc.cf(car.x + math.cos(t * 16) * 4, 1.4 + car.y, car.z + math.sin(t * 16) * 4)
			sc.rate(orbit, if t > 3.6 and t < 4.25 then 60 else 0)
		end)
		sc.home(4.05, 4.48)
		sc.on(0.1, function()
			sc.sfx("low", 0.5, 0.7, 1.0)
			sc.shake(0.9)
			sc.dust(V(-4, 0.3, -9), C(120, 150, 110), 16, 10, 3, 0.8)
			sc.dust(V(4, 0.3, -9), C(120, 150, 110), 16, 10, 3, 0.8)
		end)
		sc.on(0.95, function()
			sc.sfx("shimmer", 0.35, 0.9, 1.0)
		end)
		for i, tt in { 1.1, 1.25, 1.4 } do
			sc.on(tt, function()
				sc.sparks(V((i - 2) * 3, 7.5 + i * 1.5, -9), GOLD, 14, 10, 0.4, 0.5, 10)
				sc.sfx("ding", 0.3, 0.9 + i * 0.15, 0.4)
			end)
		end
		sc.on(1.6, function()
			sc.sfx("choir", 0.4, 0.9, 1.4)
			sc.sfx("powered", 0.35, 0.7, 0.6)
			sc.flash(C(120, 255, 160), 0.25, 0.3)
		end)
		sc.on(1.95, function()
			sc.sfx("riser", 0.4, 1.1, 0.8)
			sc.sfx("suck", 0.3, 1.0, 0.6)
		end)
		sc.on(2.76, function()
			sc.sfx("boom", 0.6, 1.0, 0.9)
			sc.sfx("bighit", 0.5, 1.0, 0.8)
			sc.flash(C(140, 255, 170), 0.5, 0.35)
			sc.shake(2.0)
			sc.ring(V(0, 0.1, -8), BEAMC, 3, 30, 0.7, 4)
			sc.ring(V(0, 0.1, -8), JADE, 2, 22, 0.8, 3, 0.1)
			sc.debris(V(0, 1.5, -6), 14, { "Shard_1", "Shard_2" }, JADE, 26, 0.8, 0.5)
			sc.sparks(V(0, 5, -6), BEAMC, 60, 34, 0.7, 0.7, 6)
		end)
		sc.on(3.6, function()
			sc.sfx("low", 0.45, 1.1, 0.5)
			sc.sfx("powered", 0.4, 1.2, 0.7)
			sc.dust(V(car.x, 0.3, car.z), C(130, 180, 130), 14, 10, 2.6, 0.5)
			sc.sparks(V(car.x, 1, car.z), BEAMC, 30, 18, 0.5, 0.6, 20)
			sc.ring(V(car.x, 0.1, car.z), BEAMC, 2, 14, 0.5, 3)
			sc.shake(0.9)
		end)
		sc.on(4.02, function()
			sc.sfx("low", 0.4, 0.7, 0.6)
			sc.dust(V(0, 0.3, -9), C(120, 150, 110), 18, 10, 3, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 4.6, 27), E.inOutSine }, { 1.9, V(0, 4.2, 26) }, { 2.6, V(2.5, 3.6, 24), E.inOutSine }, { 2.82, V(0, 4.6, 29), E.outCubic }, { 3.6, V(0, 3.6, 24), E.inOutSine }, { 4.8, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 7, -6) }, { 1.9, V(0, 6.6, -5) }, { 2.6, V(0, 5, -2) }, { 2.82, V(0, 6, -3) }, { 3.6, V(0, 2.4, 0) }, { 4.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 56 }, { 2.6, 52 }, { 2.82, 58 }, { 3.6, 48 }, { 4.4, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Stone Chariot (Épique) : deux roues de pierre géantes tombent du ciel de part et d'autre, puis se
-- mettent à rouler en cercle autour de lui, de plus en plus vite et de plus en plus près, jusqu'à se
-- caler contre ses flancs. Attelé, il part pour un tour d'arène cabré comme un char antique ; au
-- freinage les roues le dépassent, vacillent et se couchent dans la poussière.
Z.stone_chariot = {
	ground = SANDG,
	sky = NOON,
	needs = { "StoneWheel", "Column", "ColumnBroken", "Obelisk", "PavingStone" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		dayMood(sc)
		local L, W, _ = carSize(sc)
		motes(sc, C(250, 226, 180), 6)
		decor(sc, { { "Column", -17, -13, 1.2, 0 }, { "Column", 17, -13, 1.2, 0 }, { "ColumnBroken", -12, -15, 1.3, 30 }, { "Obelisk", 11, -16, 1.5, 180 }, { "PavingStone", 0, -15, 2.0, 0 } }, 4.24)
		local S = 1.6
		local R, HALF = 2.05 * S, 0.36 * S
		local OFF = W * 0.5 + 1.25
		local OFFZ = L * 0.5 + R * 0.75
		local WOOD = C(104, 74, 44)
		local axle = sc.part({ Name = "Essieu", Material = Enum.Material.Wood, Color = WOOD, Transparency = 1, Size = V(OFF * 2, 0.5, 0.5), CFrame = sc.cf(0, -200, 0) })
		local pole = sc.part({ Name = "Timon", Material = Enum.Material.Wood, Color = WOOD, Transparency = 1, Size = V(0.4, 0.4, 1), CFrame = sc.cf(0, -200, 0) })
		local LOCK, FREE = 1.95, 3.56
		local HOME = homeYaw(sc)
		local wheels = {}
		for i, side in { -1, 1 } do
			local p = sc.prop("StoneWheel")
			p:tint(C(132, 120, 100), "stone")
			p:alpha(1)
			wheels[i] = { p = p, side = side, land = 0.12 + (i - 1) * 0.14, spin = 0, last = nil :: Vector3?, dust = sc.dust(V(0, 0.3, 0), C(224, 204, 160), 0, 5, 2.2, 0.5), down = false }
		end
		local free: any = nil
		sc.every(function(t: number, dt: number)
			local q = math.clamp((t - 0.5) / (LOCK - 0.5), 0, 1)
			local beta = -TAU * 1.75 * (1 - q * q)
			local r = sc.lerp(9, OFF, sc.smooth(1.5, LOCK, t))
			local rot = CFrame.Angles(0, car.yaw + HOME, 0)
			local base = sc.cf(car.x, 0, car.z) * rot
			if t >= FREE and not free then
				free = { pos = V(car.x, 0, car.z), rot = rot, d = rot * V(0, 0, -1), lat = rot * V(1, 0, 0) }
			end
			local back = OFFZ * sc.smooth(1.5, LOCK, t)
			local hitched = t >= LOCK and not free
			axle.Transparency = if hitched then 0 else 1
			pole.Transparency = axle.Transparency
			if hitched then
				axle.CFrame = base * CFrame.new(0, R, OFFZ)
				local a, b = base * V(0, 1.0, L * 0.4), base * V(0, R, OFFZ)
				pole.Size = V(0.4, 0.4, (b - a).Magnitude)
				pole.CFrame = CFrame.lookAt((a + b) / 2, b)
			end
			for _, m in wheels do
				local cf: CFrame
				local size = S
				if t < m.land - 0.3 then
					continue
				end
				m.p:alpha(0)
				if not free then
					local y = R
					if t < m.land then
						y += 20 * (1 - E.inQuad((t - (m.land - 0.3)) / 0.3))
					else
						y += 1.3 * math.abs(math.sin((t - m.land) * 11)) * math.exp(-(t - m.land) * 6)
					end
					cf = base * CFrame.Angles(0, beta, 0) * CFrame.new(m.side * r, y, back) * CFrame.Angles(0, math.pi / 2, 0)
				else
					local u = t - FREE
					local v0 = 38
					local ub = math.min(u, 0.55)
					local dist = v0 * ub - v0 / 1.1 * ub * ub - OFFZ
					local g = free.pos + free.d * dist + free.lat * (m.side * (OFF + 3.2 * ub * ub))
					local fall = (math.pi / 2) * E.inQuad(math.clamp((u - 0.2) / 0.3, 0, 1))
					local wob = math.sin(u * 30) * 0.06 * sc.smooth(0.5, 0.52, u) * (1 - sc.smooth(0.52, 0.8, u))
					local gw = sc.pos(g.X, 0, g.Z)
					cf = CFrame.new(0, HALF * math.sin(fall), 0) * CFrame.new(gw) * CFrame.fromAxisAngle(free.d, m.side * (fall + wob)) * CFrame.new(0, R, 0) * free.rot * CFrame.Angles(0, math.pi / 2, 0)
					size = S * (1 - sc.smooth(4.16, 4.4, t))
					if u >= 0.5 and not m.down then
						m.down = true
						sc.dust(V(g.X + free.lat.X * m.side * R, 0.3, g.Z + free.lat.Z * m.side * R), C(224, 204, 160), 20, 12, 3.2, 0.7)
						sc.sfx("boom", 0.4, 1.2 + m.side * 0.1, 0.5)
						sc.sfx("clack", 0.4, 0.6, 0.3)
						sc.shake(1.0)
					end
					if t > 4.4 then
						m.p:alpha(1)
					end
				end
				local here = cf.Position
				if m.last and t > m.land then
					m.spin -= (here - m.last):Dot(cf.XVector) / R
				end
				m.last = here
				m.p:place(cf * CFrame.Angles(0, 0, m.spin), math.max(0.001, size))
				local c = toScene(sc, here)
				m.dust.Parent.CFrame = sc.cf(c.X, 0.3, c.Z)
				sc.rate(m.dust, if t > 0.5 and t < FREE + 0.45 then 26 else 0)
			end
		end)
		local lap = sc.path({ { 2.05, 0, 0 }, { 2.24, 5, 2 }, { 2.44, 9, -2.5 }, { 2.66, 6, -8 }, { 2.86, 0, -9.5 }, { 3.06, -6, -8 }, { 3.28, -9, -2.5 }, { 3.46, -5.5, 2 }, { 3.62, 0, 0.3 } })
		sc.drive(lap, 2.05, 3.62, { bank = 0.03 })
		sc.home(3.62, 3.98)
		sc.every(function(t: number)
			local watch = sc.smooth(0.5, 0.7, t) * (1 - sc.smooth(1.7, 1.95, t))
			car.dyaw = math.sin(t * 7) * 0.22 * watch
			car.dpitch = 0.11 * sc.smooth(2.05, 2.2, t) * (1 - sc.smooth(3.4, 3.6, t)) - 0.1 * sc.hop(t, 3.56, 0.3, 1)
			car.dy = sc.hop(t, 0.12, 0.2, 0.6) + sc.hop(t, 0.26, 0.2, 0.7) + sc.bounce(t, LOCK, 0.16, 24) + math.sin(t * 38) * 0.03 * sc.smooth(2.05, 2.2, t) * (1 - sc.smooth(3.5, 3.6, t))
		end)
		for _, m in wheels do
			sc.on(m.land, function()
				local x, z = polar(9, 0)
				sc.dust(V(m.side * x, 0.3, z), C(224, 204, 160), 20, 12, 3.2, 0.7)
				sc.sfx("boom", 0.5, 0.8 + m.side * 0.08, 0.6)
				sc.shake(1.2)
				sc.ring(V(m.side * 9, 0.1, 0), C(240, 214, 160), 1, 9, 0.4, 2)
			end)
		end
		sc.on(0.5, function()
			sc.sfx("riserLong", 0.4, 0.9, 1.6)
			sc.sfx("low", 0.35, 0.9, 1.2)
		end)
		sc.on(LOCK, function()
			sc.sfx("clack", 0.6, 0.7, 0.3)
			sc.sfx("bighit", 0.4, 1.2, 0.5)
			sc.sparks(V(0, 2, 0), GOLD, 30, 20, 0.5, 0.5, 30)
			sc.shake(0.9)
			sc.flash(C(255, 230, 170), 0.2, 0.2)
		end)
		sc.on(2.05, function()
			sc.sfx("zip", 0.5, 0.8, 0.8)
			sc.sfx("powered", 0.45, 1.0, 1.4)
		end)
		sc.on(2.86, function()
			sc.sfx("whoosh", 0.35, 0.9, 0.5)
		end)
		sc.on(FREE, function()
			sc.sfx("whoosh", 0.4, 0.7, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(0, 4.6, 26), E.inOutSine }, { 1.9, V(0, 5.6, 28) }, { 2.12, V(0, 3.8, 24), E.inOutSine }, { 3.5, V(0, 5, 27), E.inOutSine }, { 4.1, V(2, 3.8, 24), E.inOutSine }, { 4.8, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(0, 3.6, 0) }, { 1.9, V(0, 3.8, 0) }, { 2.12, V(0, 2.8, 0) }, { 3.5, V(0, 2.6, -3) }, { 4.1, V(3, 2.2, 0) }, { 4.5, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 54 }, { 1.9, 56 }, { 2.12, 50 }, { 3.5, 56 }, { 4.1, 50 }, { 4.6, 42 } },
			0.25
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sunstone Cruiser (Épique) : dans la pénombre du temple, un disque solaire se lève au fond. Son
-- premier rayon frappe la pierre de soleil sur son piédestal, la gemme s'embrase et renvoie le rayon
-- vers lui : sa carrosserie se couvre d'or. Il part faire le tour de la salle et la gemme le suit
-- comme un projecteur, puis elle éclate en six rayons et il saute en vrille dans la lumière.
Z.sunstone_cruiser = {
	ground = STONEG,
	sky = { C(20, 16, 44), C(120, 60, 70), C(250, 170, 90) },
	needs = { "Sunstone", "SunDisc", "Column", "ColumnBroken" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.expose(0)
		local _, _, H = carSize(sc)
		motes(sc, C(255, 220, 150), 7)
		decor(sc, { { "Column", -18, -14, 1.3, 0 }, { "Column", 5, -18, 1.3, 0 }, { "ColumnBroken", 17, -10, 1.4, 0 } }, 4.22)
		local SUNC, GOLDL = C(255, 190, 70), C(255, 214, 120)
		local SUNX, SUNZ = 14, -25
		local sun = sc.prop("SunDisc")
		sun:alpha(1)
		local sunY = E.track({ { 0.2, -7 }, { 1.0, 15, E.outCubic }, { 3.9, 16.5, E.linear }, { 4.38, -9, E.inCubic } })
		local PED, SP = V(-11, 0, -8), 1.5
		local stone = sc.prop("Sunstone")
		local DIM, LIT = C(110, 70, 30), C(255, 180, 50)
		stone:tint(DIM, "gem")
		rise(sc, stone, sc.cf(PED.X, 0, PED.Z), SP, 10.5, 0.1, 0.85)
		sink(sc, stone, sc.cf(PED.X, 0, PED.Z), SP, 10.5, 4.02, 4.38)
		local GEM = V(PED.X, 5.5 * SP, PED.Z)
		local inRay, inHalo = ray(sc, GOLDL, 0.1), ray(sc, GOLDL, 0.75)
		local outRay, outHalo = ray(sc, SUNC, 0.1), ray(sc, SUNC, 0.72)
		local fan = {}
		for i = 1, 6 do
			fan[i] = ray(sc, GOLDL, 0.3)
		end
		local gemLight = sc.light(GEM, SUNC, 30, 0)
		local spot = sc.light(V(0, 3, 0), SUNC, 20, 0)
		local gilt = sc.ghost(C(255, 190, 70), Enum.Material.Neon, 1)
		gilt:ScaleTo(1.03)
		local hit = sc.sparks(V(0, 1, 0), GOLDL, 0, 6, 0.4, 0.5, 4)
		local yG = sc.near(0, sc.heading(PED.X, PED.Z))
		local look = E.track({ { 0.5, 0 }, { 0.95, yG * 0.7, E.inOutSine }, { 1.7, yG * 0.7 }, { 1.9, 0, E.inOutSine } })
		local function w(x: number, y: number, z: number): Vector3
			return sc.pos(x, y, z)
		end
		sc.every(function(t: number)
			local day = sc.smooth(1.0, 1.9, t)
			local amb = C(96, 84, 104):Lerp(C(196, 176, 150), day)
			sc.mood({ ambient = amb, outdoor = amb, ccTint = C(255, 240, 226) })
			local sy = sunY(t)
			sun:alpha(if t < 0.2 then 1 else 0)
			sun:place(sc.cf(SUNX, sy, SUNZ) * CFrame.Angles(0, 0, t * 0.3), 2.4 + 0.3 * sc.hop(t, 3.5, 0.5, 1))
			local lit = sc.smooth(1.22, 1.3, t) * (1 - sc.smooth(3.95, 4.1, t))
			stone:tint(DIM:Lerp(LIT, lit), "gem")
			gemLight.Brightness = 3 * lit + 4 * sc.hop(t, 3.5, 0.4, 1)
			-- rayon du soleil vers la gemme
			local kin = sc.smooth(1.0, 1.22, t) * (1 - sc.smooth(3.95, 4.05, t))
			if kin <= 0.01 then
				inRay.Transparency, inHalo.Transparency = 1, 1
			else
				local a = w(SUNX, sy, SUNZ)
				local b = a:Lerp(w(GEM.X, GEM.Y, GEM.Z), math.min(1, (t - 1.0) / 0.22))
				aimRay(inRay, a, b, 0.4, 0.1)
				aimRay(inHalo, a, b, 1.4, 0.78)
			end
			-- rayon de la gemme vers la voiture
			local kout = sc.smooth(1.3, 1.36, t) * (1 - sc.smooth(3.46, 3.52, t))
			local target = carCF(sc) * V(0, H * 0.6, 0)
			if kout <= 0.01 then
				outRay.Transparency, outHalo.Transparency = 1, 1
				sc.rate(hit, 0)
				spot.Brightness = 0
			else
				local reach = sc.smooth(1.3, 1.7, t)
				local b = w(-8, 0.2, 4):Lerp(target, reach)
				aimRay(outRay, w(GEM.X, GEM.Y, GEM.Z), b, 0.45, 0.1)
				aimRay(outHalo, w(GEM.X, GEM.Y, GEM.Z), b, 1.6, 0.76)
				local s = toScene(sc, b)
				hit.Parent.CFrame = sc.cf(s.X, s.Y, s.Z)
				sc.rate(hit, 40)
				spot.Parent.CFrame = sc.cf(s.X, s.Y + 1.5, s.Z)
				spot.Brightness = 2.4
			end
			-- la dorure
			local gl = sc.smooth(1.68, 1.86, t) * (1 - sc.smooth(3.95, 4.2, t))
			sc.poseGhost(gilt, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.pitch + car.dpitch, car.roll + car.droll)
			sc.ghostAlpha(gilt, 1 - gl * (0.3 + 0.14 * math.sin(t * 9) + 0.3 * sc.hop(t, 3.5, 0.4, 1)))
			-- l'éventail final
			local kf = math.clamp((t - 3.5) / 0.55, 0, 1)
			for i, f in fan do
				if kf <= 0 or kf >= 1 then
					f.Transparency = 1
				else
					local a = i * TAU / 6 + t * 1.6
					local g = w(GEM.X, GEM.Y, GEM.Z)
					aimRay(f, g, g + V(math.cos(a), math.sin(a), 0.25) * (46 * E.outCubic(kf)), 0.7 * (1 - kf), 0.25 + 0.7 * kf)
				end
			end
			-- la voiture
			if t < 1.9 then
				car.yaw = look(t)
			end
			local kspin = math.clamp((t - 3.52) / 0.42, 0, 1)
			car.dyaw = (if kspin > 0 and kspin < 1 then TAU * E.inOutSine(kspin) else 0) + math.sin(t * 36) * 0.03 * sc.smooth(1.7, 1.75, t) * (1 - sc.smooth(1.88, 1.92, t))
			car.dy = sc.hop(t, 1.7, 0.2, 0.7) + sc.hop(t, 3.52, 0.42, 2.4) + sc.bounce(t, 3.94, 0.3, 18)
		end)
		local loop = sc.path({ { 1.9, 0, 0 }, { 2.15, 5.5, -1 }, { 2.45, 8, -5 }, { 2.75, 4, -9.5 }, { 3.05, -3, -8 }, { 3.3, -3.5, -3 }, { 3.5, 0, 0 } })
		sc.drive(loop, 1.9, 3.5, { bank = 0.04 })
		sc.home(3.5, 3.6)
		sc.on(0.1, function()
			sc.sfx("low", 0.4, 0.8, 0.8)
			sc.dust(V(PED.X, 0.3, PED.Z), C(170, 150, 130), 12, 8, 2.4, 0.6)
		end)
		sc.on(0.25, function()
			sc.sfx("riserLong", 0.3, 0.8, 1.0)
		end)
		sc.on(1.22, function()
			sc.sfx("chime", 0.45, 1.0, 0.8)
			sc.sfx("ding", 0.4, 1.3, 0.5)
			sc.sparks(GEM, GOLDL, 30, 16, 0.5, 0.6, 6)
			sc.flash(C(255, 220, 140), 0.3, 0.3)
		end)
		sc.on(1.7, function()
			sc.sfx("shimmer", 0.4, 1.1, 1.2)
			sc.sfx("powered", 0.4, 1.1, 0.5)
			sc.ring(V(0, 0.1, 0), SUNC, 2, 14, 0.5, 3)
		end)
		sc.on(1.9, function()
			sc.sfx("zip", 0.4, 1.0, 0.6)
		end)
		sc.on(3.5, function()
			sc.sfx("bighit", 0.5, 1.2, 0.8)
			sc.sfx("chimes", 0.5, 1.0, 1.0)
			sc.flash(C(255, 226, 150), 0.5, 0.4)
			sc.shake(1.2)
			sc.sparks(GEM, GOLDL, 60, 30, 0.6, 0.7, 6)
			sc.ring(V(0, 0.1, 0), SUNC, 2, 24, 0.6, 4)
			sc.sparks(V(0, 1.5, 0), GOLDL, 40, 22, 0.5, 0.7, 12)
		end)
		sc.on(3.94, function()
			sc.sfx("low", 0.4, 1.2, 0.4)
			sc.dust(V(0, 0.3, 0), C(200, 180, 150), 12, 9, 2.4, 0.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(2, 4.2, 26), E.inOutSine }, { 1.7, V(0, 3.6, 23), E.inOutSine }, { 2.7, V(0, 5, 26), E.inOutSine }, { 3.5, V(0, 3.8, 23), E.inOutSine }, { 3.8, V(0, 4.6, 27), E.outCubic }, { 4.8, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 6, -8) }, { 1.7, V(-2, 3, -2) }, { 2.7, V(1, 2.6, -4) }, { 3.5, V(0, 2.4, 0) }, { 3.8, V(-2, 5, -3) }, { 4.5, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 56 }, { 1.7, 50 }, { 2.7, 54 }, { 3.5, 50 }, { 3.8, 58 }, { 4.5, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Temple Striker (Épique) : six colonnes crèvent le sol deux par deux, du fond vers lui, et le font
-- sauter à chaque fois. Trois linteaux tombent sur leurs chapiteaux, puis le fronton au soleil d'or
-- se pose sur l'entrée. Il contourne le temple, s'y engouffre par l'arrière et ressort par le
-- portail en plein saut, droit sur la caméra.
Z.temple_striker = {
	ground = SANDG,
	sky = DUSK,
	needs = { "Column", "Lintel", "Pediment", "Brazier", "PavingStone", "RuinBlock_1", "Pebble_1", "Pebble_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		duskMood(sc)
		motes(sc, C(255, 214, 150), 6)
		decor(sc, { { "PavingStone", 0, -13, 2.4, 0 }, { "PavingStone", 0.5, -7, 2.4, 40 }, { "RuinBlock_1", -14, -8, 1.5, 20 }, { "RuinBlock_1", 15, -13, 1.4, 50 } }, 4.2)
		local S, X = 1.1, 5.3
		local CH = 8.8 * S
		local rows = { -16, -10, -4 }
		local cols = {}
		for r, z in rows do
			for i, side in { -1, 1 } do
				local p = sc.prop("Column")
				p:alpha(1)
				local t0 = 0.15 + (r - 1) * 0.3 + (i - 1) * 0.12
				local cf = sc.cf(side * X, 0, z)
				table.insert(cols, { p = p, t0 = t0, x = side * X, z = z, cf = cf })
				p:place(cf * CFrame.new(0, -CH - 1, 0), S)
				sc.span(t0, t0 + 0.3, function(k: number)
					p:alpha(0)
					p:place(cf * CFrame.new(0, -(CH + 1) * (1 - k), 0), S)
				end, E.outBack)
				sink(sc, p, cf, S, CH + 1, 4.08 + r * 0.03, 4.38)
				sc.on(t0, function()
					sc.debris(V(side * X, 0.5, z), 5, { "Pebble_1", "Pebble_2" }, C(170, 150, 120), 18, 0.7, 0.4)
					sc.dust(V(side * X, 0.3, z), C(226, 200, 160), 14, 10, 3, 0.6)
					sc.sfx("boom", 0.4, 0.9 + r * 0.12, 0.5)
					sc.shake(0.9)
				end)
			end
		end
		-- linteaux et fronton
		local tops = {}
		for r, z in rows do
			local p = sc.prop("Lintel")
			p:alpha(1)
			tops[r] = { p = p, t0 = 0.98 + r * 0.08, cf = sc.cf(0, CH, z), s = S }
		end
		local ped = sc.prop("Pediment")
		ped:alpha(1)
		tops[4] = { p = ped, t0 = 1.38, cf = sc.cf(0, CH + 1.4 * S, rows[3]) * FACE, s = S, big = true }
		for _, m in tops do
			sc.span(m.t0, m.t0 + 0.16, function(k: number)
				m.p:alpha(0)
				m.p:place(m.cf * CFrame.new(0, 18 * (1 - k), 0), m.s)
			end, E.inQuad)
			sc.on(m.t0 + 0.16, function()
				local p = toScene(sc, m.cf.Position)
				sc.dust(V(-X, p.Y, p.Z), C(226, 200, 160), 8, 8, 2.4, 0.5)
				sc.dust(V(X, p.Y, p.Z), C(226, 200, 160), 8, 8, 2.4, 0.5)
				sc.sfx("clack", 0.5, if m.big then 0.6 else 0.8, 0.3)
				sc.shake(if m.big then 1.6 else 0.7)
				if m.big then
					sc.sfx("bighit", 0.5, 0.9, 0.8)
					sc.flash(C(255, 220, 150), 0.35, 0.3)
					sc.sparks(V(0, p.Y + 1.3, p.Z + 1), GOLD, 40, 18, 0.5, 0.6, 16)
				end
			end)
			sc.shrink(m.p, 4.06, 0.26)
		end
		sc.every(function(t: number)
			for _, m in tops do
				if t > m.t0 + 0.16 and t < 4.06 then
					m.p:place(m.cf * CFrame.new(0, sc.bounce(t, m.t0 + 0.16, -0.25, 26, 9), 0), m.s)
				end
			end
		end)
		-- braseros et lumière du sanctuaire
		local fires = {}
		for i, x in { -9.5, 9.5 } do
			local p = sc.prop("Brazier")
			sc.grow(p, sc.cf(x, 0, -1.5), 1.6, 1.2 + i * 0.06, 0.3)
			sc.shrink(p, 4.1, 0.24)
			fires[i] = sc.flames(V(x, 3.4, -1.5), 1.5, 0, ColorSequence.new(C(255, 230, 150), C(255, 110, 40)))
		end
		local inner = sc.light(V(0, 5, -9), C(255, 200, 110), 40, 0)
		sc.every(function(t: number)
			for _, f in fires do
				sc.rate(f, if t > 1.6 and t < 4.0 then 26 else 0)
			end
			inner.Brightness = 2.6 * sc.smooth(1.54, 1.8, t) * (1 - sc.smooth(3.9, 4.1, t)) + 3 * sc.hop(t, 3.36, 0.4, 1)
		end)
		-- la voiture
		local shy = E.track({ { 0.2, 0 }, { 0.95, 2, E.outCubic } })
		local run = sc.path({ { 1.7, 0, 2 }, { 1.98, 8, 2 }, { 2.28, 13.5, -6 }, { 2.56, 10, -18 }, { 2.8, 2, -22.5 }, { 2.98, 0, -18 }, { 3.3, 0, -6 }, { 3.52, 0.4, 2.6 }, { 3.72, 1.6, 2.4 }, { 3.9, 0.6, 0.6 } })
		sc.drive(run, 1.7, 3.9, { bank = 0.035, drift = function(t: number)
			return 1.1 * sc.smooth(3.5, 3.7, t)
		end })
		sc.home(3.9, 4.26)
		sc.every(function(t: number)
			if t < 1.7 then
				car.z = shy(t)
			end
			local dy, dyaw = 0, 0
			for i, m in cols do
				dy += sc.hop(t, m.t0, 0.22, 0.5)
				dyaw += sc.hop(t, m.t0, 0.3, 0.2) * (if i % 2 == 0 then 1 else -1)
			end
			car.dyaw = dyaw
			car.dy = dy + sc.hop(t, 3.36, 0.26, 2.4) + sc.bounce(t, 3.62, 0.4, 17, 5)
			car.dpitch = 0.16 * sc.hop(t, 3.36, 0.26, 1) - 0.12 * sc.hop(t, 3.62, 0.2, 1)
		end)
		sc.on(1.7, function()
			sc.sfx("zip", 0.45, 0.9, 0.7)
			sc.sfx("powered", 0.4, 1.0, 1.4)
		end)
		sc.on(1.56, function()
			sc.sfx("choir", 0.35, 1.0, 1.4)
		end)
		sc.on(2.9, function()
			sc.sfx("riser", 0.45, 1.2, 0.5)
		end)
		sc.on(3.36, function()
			sc.sfx("triumph", 0.5, 1.0, 1.2)
			sc.sfx("whoosh", 0.4, 0.8, 0.5)
			sc.flash(C(255, 226, 160), 0.4, 0.3)
			sc.sparks(V(0, 2, -3), GOLD, 50, 26, 0.6, 0.7, 14)
			sc.ring(V(0, 0.1, -3), C(255, 210, 120), 2, 20, 0.6, 3)
		end)
		sc.on(3.62, function()
			sc.dust(V(car.x, 0.3, car.z), C(226, 200, 160), 20, 13, 3, 0.6)
			sc.sfx("low", 0.45, 1.1, 0.5)
			sc.shake(1.1)
		end)
		sc.on(4.08, function()
			sc.sfx("low", 0.4, 0.7, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 2.6, 27), E.inOutSine }, { 1.6, V(0, 2.4, 30), E.inOutSine }, { 2.3, V(4, 4, 29), E.inOutSine }, { 3.0, V(-3, 2, 21), E.inOutSine }, { 3.6, V(-2, 2.6, 20) }, { 4.2, V(0, 3.6, 22), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 6, -6) }, { 1.6, V(0, 8, -4) }, { 2.3, V(2, 6, -8) }, { 3.0, V(0, 4, -5) }, { 3.6, V(0, 2.4, 0) }, { 4.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 56 }, { 1.6, 58 }, { 3.0, 54 }, { 3.6, 50 }, { 4.4, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Gargoyle GT (Légendaire) : nuit d'orage. Sur sa colonne, une gargouille de pierre ; la foudre tombe,
-- ses yeux s'allument, elle frémit, déploie ses ailes et s'élance. Elle le survole en rase-mottes (il
-- s'écrase et fait un écart), vire au fond du plateau et se pose lourdement derrière lui, ailes
-- grandes ouvertes sous les éclairs. Il fait un tour de burn devant elle ; elle se replie et
-- redevient pierre.
Z.gargoyle_gt = {
	ground = STONEG,
	sky = STORM,
	needs = { "Gargoyle", "GargoyleWing", "Column", "ColumnBroken", "RuinBlock_1", "RuinBlock_2", "Pebble_1", "Pebble_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(100, 106, 134), outdoor = C(100, 106, 134), ccTint = C(230, 236, 255) })
		sc.expose(0)
		local _, _, H = carSize(sc)
		decor(sc, { { "ColumnBroken", 15, -12, 1.5, 20 }, { "RuinBlock_1", 11, -7, 1.6, 30 }, { "RuinBlock_2", -15, -3, 1.5, 10 }, { "ColumnBroken", 5, -17, 1.2, 0 } }, 4.9)
		local S = 1.5
		local PX, PZ, PH = -10, -8, 8.8
		local perch = sc.prop("Column")
		rise(sc, perch, sc.cf(PX, 0, PZ), 1, 9.5, 0.05, 0.4)
		sink(sc, perch, sc.cf(PX, 0, PZ), 1, 9.5, 4.86, 5.16)
		local garg = sc.prop("Gargoyle")
		local stone0 = garg:part("stone").Color
		local PALE, EYE0, EYE1 = C(150, 146, 140), C(40, 20, 20), C(255, 80, 30)
		garg:tint(PALE, "stone")
		garg:tint(EYE0, "eyes")
		local wingL, wingR = sc.prop("GargoyleWing"), sc.prop("GargoyleWing")
		wingL:tint(PALE)
		wingR:tint(PALE)
		local rest = CFrame.lookAt(sc.pos(PX, PH, PZ), sc.pos(0, PH, 3))
		local LAND = sc.cf(0, 0, -8.5) * FACE
		local T0, T1 = 1.5, 3.6
		local fly = spline({ { 1.5, V(PX, PH + 0.6, PZ) }, { 1.85, V(-7, 11.5, -5) }, { 2.3, V(-1, H + 4.5, 0) }, { 2.7, V(8, 9.5, -3) }, { 3.05, V(11, 10, -10) }, { 3.35, V(5, 8, -12) }, { 3.6, V(0, 0, -8.5) } })
		local fold = E.track({ { 1.2, 1.25 }, { 1.5, 0, E.outBack }, { 4.66, 0 }, { 4.92, 1.25, E.inOutSine } })
		local eyeGlow = sc.light(V(PX, PH + 5, PZ), C(255, 80, 40), 9, 0)
		local gpos = V(PX, PH, PZ)
		sc.every(function(t: number, dt: number)
			local awake = sc.smooth(0.5, 0.56, t) * (1 - sc.smooth(4.7, 4.95, t))
			local live = sc.smooth(0.6, 1.2, t) * (1 - sc.smooth(4.7, 4.95, t))
			local skin = PALE:Lerp(stone0, live)
			garg:tint(skin, "stone")
			wingL:tint(skin)
			wingR:tint(skin)
			garg:tint(EYE0:Lerp(EYE1, awake), "eyes")
			local body: CFrame
			local flap = 0.0
			if t < T0 then
				local sh = sc.smooth(0.6, 0.7, t) * (1 - sc.smooth(1.15, 1.25, t))
				body = rest * CFrame.new(math.sin(t * 64) * 0.05 * sh, 0, math.cos(t * 51) * 0.05 * sh)
				flap = 0.25 * sc.hop(t, 1.22, 0.3, 1)
			elseif t < T1 then
				local p = fly(t)
				local d = fly(t + 0.03) - p
				local flat = V(d.X, d.Y * 0.35, d.Z)
				if flat.Magnitude < 0.001 then
					flat = V(0, 0, 1)
				end
				local air = sc.smooth(T0, T0 + 0.2, t) * (1 - sc.smooth(3.3, T1, t))
				local flight = CFrame.lookAt(sc.pos(p.X, p.Y, p.Z), sc.pos(p.X + flat.X, p.Y + flat.Y, p.Z + flat.Z)) * CFrame.Angles(-0.8 * air, 0, 0)
				body = flight:Lerp(CFrame.new(sc.pos(p.X, p.Y, p.Z)) * LAND.Rotation, sc.smooth(3.3, T1, t))
				gpos = p
				flap = 0.5 * math.sin((t - T0) * 9.5) + 0.2 - 0.5 * sc.smooth(2.1, 2.3, t) * (1 - sc.smooth(2.4, 2.6, t))
			else
				local sinkK = E.inCubic(math.clamp((t - 4.9) / 0.28, 0, 1))
				body = LAND * CFrame.new(0, -9.5 * sinkK + sc.bounce(t, T1, 0.5, 14, 6), 0)
				gpos = V(0, 0, -8.5)
				flap = 0.3 * sc.hop(t, T1, 0.5, 1) + 0.14 * math.sin(t * 3.2) * (1 - sc.smooth(4.6, 4.7, t))
			end
			local hide = t > 5.17
			garg:alpha(if hide then 1 else 0)
			wingL:alpha(if hide then 1 else 0)
			wingR:alpha(if hide then 1 else 0)
			local s = S * (1 + 0.07 * sc.hop(t, 3.8, 0.5, 1))
			garg:place(body, s)
			local f = fold(t)
			wingL:place(body * CFrame.new(-0.9 * s, 3.3 * s, 0.5 * s) * CFrame.Angles(0, f, 0) * CFrame.Angles(0, 0, -flap), s)
			wingR:place(body * CFrame.new(0.9 * s, 3.3 * s, 0.5 * s) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, -f, 0) * CFrame.Angles(0, 0, -flap), s)
			eyeGlow.Parent.CFrame = body * CFrame.new(0, 4 * s, -2.4 * s)
			eyeGlow.Brightness = 0.9 * awake + 1.5 * sc.hop(t, 3.8, 0.5, 1)
			-- la voiture ne la quitte pas des yeux
			if t > 0.62 and t < 3.86 then
				local target = sc.near(car.yaw, sc.heading(gpos.X - car.x, gpos.Z - car.z))
				car.yaw += (target - car.yaw) * math.min(1, dt * 6)
			end
		end)
		local dodgeX = E.track({ { 0.7, 0 }, { 1.2, 2.5, E.outCubic }, { 2.14, 2.5 }, { 2.42, -2.6, E.outCubic }, { 3.4, -2.6 }, { 3.6, -1, E.inOutSine }, { 3.86, 0, E.inOutSine } })
		local dodgeZ = E.track({ { 0.7, 0 }, { 1.2, 1, E.outCubic }, { 3.58, 1 }, { 3.7, 2.4, E.outCubic }, { 3.86, 1.5, E.inOutSine } })
		local donut = sc.path({ { 3.86, 0, 1.5 }, { 4.02, 2.6, 2.2 }, { 4.18, 3.4, -0.6 }, { 4.34, 0.6, -2.4 }, { 4.5, -2.4, -0.6 }, { 4.64, -1.4, 0.6 } })
		sc.drive(donut, 3.86, 4.64, { bank = 0.05, drift = function(_t: number)
			return 0.7
		end })
		sc.home(4.64, 5.0)
		local smoke = sc.dust(V(0, 0.3, 0), C(170, 170, 184), 0, 5, 2.4, 0.6)
		sc.every(function(t: number)
			if t < 3.86 then
				car.x = dodgeX(t)
				car.z = dodgeZ(t)
			end
			local duck = sc.hop(t, 2.16, 0.36, 1)
			car.dpitch = -0.1 * duck
			car.droll = 0.16 * duck + math.sin(t * 30) * 0.02 * sc.smooth(0.5, 0.6, t) * (1 - sc.smooth(1.1, 1.3, t))
			car.dy = sc.hop(t, 0.5, 0.2, 0.6) + sc.hop(t, 3.62, 0.26, 1.2) + sc.bounce(t, 3.88, 0.2, 20)
			smoke.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(smoke, if t > 3.86 and t < 4.64 then 40 else 0)
		end)
		local function strike(x: number, z: number, top: number)
			sc.bolt(V(x + 3, 34, z - 2), V(x, top, z), C(214, 226, 255), 0.5, 0.2, 2.4)
			sc.flash(C(210, 220, 255), 0.5, 0.25)
			sc.sfx("thunder", 0.5, 1.0, 1.4)
		end
		sc.on(0.5, function()
			strike(PX, PZ - 3, PH + 9)
			sc.sparks(V(PX, PH + 6, PZ), EYE1, 12, 8, 0.3, 0.4, 10)
			sc.shake(0.9)
		end)
		sc.on(0.62, function()
			sc.dust(V(PX, PH, PZ), C(160, 160, 170), 16, 6, 2.4, 0.8)
			sc.sfx("low", 0.4, 0.9, 0.7)
		end)
		sc.on(1.22, function()
			sc.sfx("bighit", 0.5, 0.7, 0.8)
			sc.sfx("whoosh", 0.5, 0.6, 0.8)
			sc.debris(V(PX, PH + 1, PZ), 8, { "Pebble_1", "Pebble_2" }, C(120, 118, 114), 14, 0.6, 0.4)
			sc.shake(0.8)
		end)
		sc.on(2.14, function()
			sc.sfx("whoosh", 0.55, 0.8, 0.7)
		end)
		sc.on(3.0, function()
			sc.sfx("whoosh", 0.4, 0.6, 0.8)
		end)
		sc.on(T1, function()
			sc.sfx("boom", 0.6, 0.8, 1.0)
			sc.sfx("low", 0.5, 0.7, 0.8)
			sc.shake(2.2)
			sc.ring(V(0, 0.1, -8.5), C(190, 196, 220), 2, 24, 0.6, 3)
			sc.dust(V(-3, 0.3, -8), C(160, 160, 176), 18, 14, 3.4, 0.8)
			sc.dust(V(3, 0.3, -8), C(160, 160, 176), 18, 14, 3.4, 0.8)
			sc.debris(V(0, 0.5, -7.5), 12, { "Pebble_1", "Pebble_2" }, C(120, 118, 114), 22, 0.8, 0.5)
		end)
		sc.on(3.82, function()
			strike(-7, -16, 0)
			sc.sfx("bighit", 0.45, 0.6, 0.9)
			sc.sfx("powered", 0.45, 1.0, 0.9)
		end)
		sc.on(4.26, function()
			strike(8, -15, 0)
		end)
		sc.on(4.9, function()
			sc.sfx("low", 0.4, 0.7, 0.6)
			sc.dust(V(0, 0.3, -8.5), C(160, 160, 176), 20, 10, 3.2, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(1, 3.6, 24), E.inOutSine }, { 1.4, V(2, 4, 26), E.inOutSine }, { 2.3, V(0, 4.4, 26), E.inOutSine }, { 3.3, V(-2, 4.6, 27), E.inOutSine }, { 3.7, V(0, 2.8, 26), E.inOutSine }, { 4.6, V(0, 3.4, 25) }, { 5.1, V(0, 3.6, 22), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(-5, 6, -5) }, { 1.4, V(-6, 8, -5) }, { 2.3, V(0, 6, -1) }, { 3.3, V(4, 7, -6) }, { 3.7, V(0, 5.6, -5) }, { 4.6, V(0, 5, -4) }, { 5.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 54 }, { 1.4, 56 }, { 3.3, 58 }, { 3.7, 58 }, { 4.6, 56 }, { 5.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Jackal Sentinel (Légendaire) : deux chacals noirs sortent du sable de part et d'autre, sceptre
-- planté devant eux. Leurs yeux s'allument et leurs têtes pivotent ensemble vers lui, puis d'un même
-- geste vers le ciel : des éclats d'obsidienne tombent. Les sceptres se croisent, un dôme d'or se
-- ferme sur lui, les éclats s'y brisent un à un, et leurs regards foudroient le dernier. Il fait un
-- tour d'honneur entre ses deux gardiens.
Z.jackal_sentinel = {
	ground = NIGHTG,
	sky = NIGHT,
	needs = { "Jackal", "JackalHead", "Staff", "Dome", "ObsidianShard_1", "ObsidianShard_2", "ObsidianShard_3", "ObsidianSpire", "Brazier" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		nightMood(sc)
		local _, _, H = carSize(sc)
		motes(sc, C(220, 226, 255), 8)
		local S, SS = 1.45, 1.35
		local EYE0, EYE1 = C(40, 30, 16), C(255, 204, 80)
		local SKY, LAST = sc.pos(0, 24, -4), sc.pos(0, 14.5, -1)
		local CARP = sc.pos(0, 2, 0)
		local guards = {}
		for i, side in { -1, 1 } do
			local body = sc.prop("Jackal")
			local head = sc.prop("JackalHead")
			head:tint(EYE0, "eyes")
			local staff = sc.prop("Staff")
			local at = sc.pos(side * 11, 0, -3)
			local cf = CFrame.lookAt(at, at + V(-side * 0.4, 0, 1))
			local neck = cf * CFrame.new(0, 3.7 * S, -1.5 * S)
			local cy, cp = aim(neck, CARP)
			local sy, sp = aim(neck, SKY)
			local ly, lp = aim(neck, LAST)
			local g = {
				side = side, body = body, head = head, staff = staff, cf = cf,
				yaw = E.track({ { 1.3, 0 }, { 1.52, cy, E.outBack }, { 1.95, cy }, { 2.12, sy, E.outBack }, { 3.3, sy }, { 3.42, ly, E.outCubic }, { 3.8, ly }, { 4.05, cy, E.inOutSine }, { 4.35, cy }, { 4.6, 0, E.inOutSine } }),
				pitch = E.track({ { 1.3, 0 }, { 1.52, cp, E.outBack }, { 1.95, cp }, { 2.12, sp, E.outBack }, { 3.3, sp }, { 3.42, lp, E.outCubic }, { 3.8, lp }, { 4.05, cp, E.inOutSine }, { 4.35, cp }, { 4.6, 0, E.inOutSine } }),
				rays = { ray(sc, EYE1, 0.1), ray(sc, EYE1, 0.1) },
				eyes = { neck.Position, neck.Position },
			}
			guards[i] = g
		end
		local up = E.track({ { 0.1, -9.8 }, { 1.0, 0, E.outCubic }, { 4.78, 0 }, { 5.18, -9.8, E.inCubic } })
		local cross = E.track({ { 2.1, 0 }, { 2.34, 0.62, E.outBack }, { 3.75, 0.62 }, { 4.05, 0, E.inOutSine } })
		local dome = sc.prop("Dome")
		dome:set({ Material = Enum.Material.Neon })
		dome:tint(C(255, 196, 70))
		dome:alpha(1)
		local domeR = E.track({ { 2.25, 0.2 }, { 2.5, 7.6, E.outBack }, { 3.8, 7.6 }, { 4.1, 9, E.outCubic } })
		local domeHit = 0
		local shield = sc.light(V(0, 5, 0), C(255, 200, 90), 26, 0)
		sc.every(function(t: number, dt: number)
			local y = up(t)
			local awake = sc.smooth(1.26, 1.34, t) * (1 - sc.smooth(4.6, 4.8, t))
			local hide = t > 5.17
			for _, g in guards do
				local cf = g.cf * CFrame.new(math.sin(t * 55) * 0.05 * (1 - sc.smooth(0.85, 1.0, t)), y, 0)
				g.body:alpha(if hide then 1 else 0)
				g.head:alpha(if hide then 1 else 0)
				g.staff:alpha(if hide then 1 else 0)
				g.body:place(cf, S)
				local hcf = cf * CFrame.new(0, 3.7 * S, -1.5 * S) * CFrame.Angles(0, g.yaw(t), 0) * CFrame.Angles(g.pitch(t), 0, 0)
				g.head:place(hcf, S)
				g.head:tint(EYE0:Lerp(EYE1, awake):Lerp(WHITE, 0.6 * sc.smooth(3.4, 3.5, t) * (1 - sc.smooth(3.62, 3.7, t))), "eyes")
				g.eyes[1], g.eyes[2] = hcf * V(-0.31 * S, 0.72 * S, -0.7 * S), hcf * V(0.31 * S, 0.72 * S, -0.7 * S)
				g.staff:place(sc.cf(g.side * 6.3, y * 1.15, 0.2) * CFrame.Angles(0, 0, g.side * cross(t)), SS)
			end
			domeHit = math.max(0, domeHit - dt * 5)
			local fade = sc.smooth(3.8, 4.1, t)
			if t < 2.25 or fade >= 1 then
				dome:alpha(1)
				shield.Brightness = 0
			else
				dome:alpha(1 - (1 - fade) * (0.26 + 0.3 * domeHit))
				local r = domeR(t) * (1 + 0.03 * domeHit)
				dome:tint(C(255, 196, 70):Lerp(WHITE, 0.6 * domeHit))
				dome:place(sc.cf(0, 0, 0) * CFrame.Angles(0, t * 0.6, 0), V(r, r * 0.92, r))
				shield.Brightness = (1.2 + 3 * domeHit) * (1 - fade)
			end
		end)
		-- les éclats qui tombent sur le dôme
		local bolts = {}
		for i, tt in { 2.5, 2.72, 2.92, 3.08, 3.22 } do
			local th, ph = math.rad(24 + (i * 37) % 30), math.rad(30 + i * 68)
			local hitP = V(math.sin(th) * math.cos(ph), math.cos(th), math.sin(th) * math.sin(ph)) * 7.5
			local p = sc.prop("ObsidianShard_" .. ((i - 1) % 3 + 1))
			p:alpha(1)
			bolts[i] = { p = p, t1 = tt, hit = hitP, from = hitP + V(hitP.X * 0.6, 22, hitP.Z * 0.4 - 4) }
			sc.on(tt, function()
				domeHit = 1
				p:alpha(1)
				sc.sparks(hitP, VIOLET, 24, 16, 0.4, 0.5, 20)
				sc.sparks(hitP, PALEGOLD, 16, 12, 0.4, 0.4, 20)
				sc.debris(hitP, 4, { "ObsidianShard_3" }, OBSID, 14, 0.5, 0.3)
				sc.sfx("clack", 0.5, 0.8 + i * 0.1, 0.3)
				sc.sfx("ding", 0.3, 0.7 + i * 0.12, 0.4)
				sc.shake(0.6)
			end)
		end
		local spire = sc.prop("ObsidianSpire")
		spire:alpha(1)
		sc.every(function(t: number)
			for _, b in bolts do
				local k = (t - (b.t1 - 0.34)) / 0.34
				if k > 0 and k < 1 then
					b.p:alpha(0)
					local pos = (b.from :: Vector3):Lerp(b.hit, E.inQuad(k))
					local dir = (b.hit - b.from).Unit
					b.p:place(CFrame.lookAt(sc.pos(pos.X, pos.Y, pos.Z), sc.pos(pos.X + dir.X, pos.Y + dir.Y, pos.Z + dir.Z)) * CFrame.Angles(-math.pi / 2, 0, 0), 1.7)
				end
			end
			local firing = t > 3.42 and t < 3.62
			if t > 3.22 and t < 3.62 then
				spire:alpha(0)
				local sy = sc.lerp(32, 14.5, E.outCubic(math.clamp((t - 3.22) / 0.2, 0, 1)))
				local jit = if firing then V(math.sin(t * 90), 0, math.cos(t * 77)) * 0.15 else V(0, 0, 0)
				spire:place(sc.cf(jit.X, sy + 5, -1 + jit.Z) * CFrame.Angles(math.pi, t * 2, 0), 2.0)
			else
				spire:alpha(1)
			end
			for _, g in guards do
				for j, r in g.rays do
					if firing then
						aimRay(r, g.eyes[j], LAST, 0.28, 0.1)
					else
						r.Transparency = 1
					end
				end
			end
		end)
		-- braseros du fond
		local fires = {}
		for i, x in { -5, 5 } do
			local p = sc.prop("Brazier")
			sc.grow(p, sc.cf(x, 0, -10), 1.5, 0.2 + i * 0.06, 0.35)
			sc.shrink(p, 4.9, 0.24)
			fires[i] = sc.flames(V(x, 3.2, -10), 1.4, 0, ColorSequence.new(C(255, 230, 150), C(255, 110, 40)))
		end
		-- la voiture
		local glance = E.track({ { 0.2, 0 }, { 0.5, 0.55, E.inOutSine }, { 0.9, -0.55, E.inOutSine }, { 1.25, 0, E.inOutSine } })
		local lap = sc.path({ { 3.95, 0, 0 }, { 4.15, 3.2, 1.6 }, { 4.35, 4.2, -2 }, { 4.55, 0, -4 }, { 4.75, -4.2, -2 }, { 4.95, -3.2, 1.6 }, { 5.1, -0.4, 0.2 } })
		sc.drive(lap, 3.95, 5.1, { bank = 0.045 })
		sc.home(5.1, 5.3)
		sc.every(function(t: number)
			for _, f in fires do
				sc.rate(f, if t > 1.0 and t < 4.8 then 24 else 0)
			end
			if t < 1.3 then
				car.yaw = glance(t)
			end
			local fear = sc.smooth(1.3, 1.4, t) * (1 - sc.smooth(2.3, 2.5, t))
			local kspin = math.clamp((t - 3.62) / 0.33, 0, 1)
			car.dyaw = math.sin(t * 34) * 0.03 * fear + (if kspin > 0 and kspin < 1 then TAU * E.inOutSine(kspin) else 0)
			car.dpitch = 0.16 * sc.smooth(1.95, 2.1, t) * (1 - sc.smooth(3.6, 3.7, t))
			local dy = -0.12 * fear + sc.hop(t, 3.62, 0.33, 2.0) + sc.bounce(t, 3.95, 0.25, 20)
			for i, b in bolts do
				dy += sc.hop(t, b.t1, 0.18, 0.2 + i * 0.12)
			end
			car.dy = dy
		end)
		sc.on(0.1, function()
			sc.sfx("low", 0.5, 0.7, 1.0)
			sc.shake(0.8)
			sc.dust(V(-11, 0.3, -3), C(170, 160, 190), 18, 9, 3.2, 0.9)
			sc.dust(V(11, 0.3, -3), C(170, 160, 190), 18, 9, 3.2, 0.9)
		end)
		sc.on(1.28, function()
			sc.sfx("ding", 0.4, 0.8, 0.6)
			sc.sfx("clack", 0.5, 0.7, 0.3)
		end)
		sc.on(1.95, function()
			sc.sfx("clack", 0.5, 0.9, 0.3)
			sc.sfx("riser", 0.4, 0.8, 0.9)
		end)
		sc.on(2.25, function()
			sc.sfx("shimmer", 0.45, 1.0, 1.4)
			sc.sfx("powered", 0.35, 1.3, 0.5)
			sc.ring(V(0, 0.1, 0), C(255, 200, 90), 1, 8.5, 0.35, 2)
		end)
		sc.on(3.42, function()
			sc.sfx("riser", 0.5, 1.5, 0.3)
			sc.sfx("zip", 0.4, 1.2, 0.3)
		end)
		sc.on(3.62, function()
			local p = V(0, 14.5, -1)
			sc.debris(p, 18, { "ObsidianShard_1", "ObsidianShard_2", "ObsidianShard_3" }, OBSID, 28, 0.8, 0.4)
			sc.sparks(p, PALEGOLD, 70, 34, 0.7, 0.8, 10)
			sc.sparks(p, VIOLET, 30, 26, 0.5, 0.6, 10)
			sc.ring(V(0, 0.1, 0), C(255, 200, 90), 3, 26, 0.6, 4)
			sc.flash(C(255, 226, 150), 0.55, 0.35)
			sc.sfx("boom", 0.6, 1.0, 0.9)
			sc.sfx("bighit", 0.5, 1.0, 0.8)
			sc.shake(2.0)
		end)
		sc.on(3.95, function()
			sc.sfx("triumph", 0.45, 1.0, 1.2)
			sc.sfx("zip", 0.35, 1.0, 0.5)
		end)
		sc.on(4.05, function()
			sc.sfx("clack", 0.45, 0.6, 0.3)
			sc.dust(V(-6.3, 0.3, 0.2), C(170, 160, 190), 8, 6, 2, 0.4)
			sc.dust(V(6.3, 0.3, 0.2), C(170, 160, 190), 8, 6, 2, 0.4)
		end)
		sc.on(4.78, function()
			sc.sfx("low", 0.45, 0.7, 0.7)
		end)
		local _ = H
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(0, 4, 26), E.inOutSine }, { 1.9, V(0, 3.6, 25) }, { 2.4, V(0, 4.6, 28), E.inOutSine }, { 3.6, V(0, 4.2, 28) }, { 4.0, V(0, 3.8, 25), E.inOutSine }, { 5.0, V(0, 3.8, 23), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 4.4, -1) }, { 1.9, V(0, 4.6, -1) }, { 2.4, V(0, 6.6, -1) }, { 3.6, V(0, 7, -1) }, { 4.0, V(0, 4, 0) }, { 5.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 56 }, { 2.4, 58 }, { 3.6, 58 }, { 4.0, 54 }, { 5.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Obsidian Stalker (Légendaire) : douze éclats d'obsidienne sortent du sol et tournent autour de lui
-- de plus en plus vite ; il tente deux fois de forcer le cercle. Les éclats filent se planter à
-- l'écart et y dessinent son double, noir, qui imite chacun de ses gestes en miroir. Ils se tournent
-- autour, reculent, se chargent : il traverse son double, qui vole en éclats.
Z.obsidian_stalker = {
	ground = { color = C(96, 84, 120), mat = Enum.Material.Slate },
	sky = { C(24, 14, 50), C(90, 50, 130), C(220, 130, 190) },
	needs = { "ObsidianShard_1", "ObsidianShard_2", "ObsidianShard_3", "ObsidianSpire" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(176, 160, 200), outdoor = C(176, 160, 200), ccTint = C(248, 240, 255) })
		sc.expose(0.15)
		local L, W, H = carSize(sc)
		motes(sc, C(200, 150, 255), 8)
		decor(sc, { { "ObsidianSpire", -15, -10, 1.7, 0 }, { "ObsidianSpire", 15, -11, 2.0, 60 }, { "ObsidianSpire", -5, -15, 1.4, 120 }, { "ObsidianSpire", 8, -14, 1.6, 200 } }, 4.96)
		local N = 12
		local CX, CZ = -4.5, 0
		local hx, hz = math.sin(homeYaw(sc)) * -1, math.cos(homeYaw(sc)) * -1
		local twin = sc.ghost(C(84, 40, 170), Enum.Material.Neon, 1)
		local twinLight = sc.light(V(-9, 2.5, 0), VIOLET, 18, 0)
		local rim = sc.light(V(0, 4, 3), C(200, 170, 255), 22, 1.2)
		local shards = {}
		for i = 1, N do
			local p = sc.prop("ObsidianShard_" .. ((i - 1) % 3 + 1))
			p:set({ Material = Enum.Material.Neon })
			p:tint(C(110, 60, 210))
			p:alpha(1)
			shards[i] = { p = p, a = (i - 1) / N * TAU, leave = 2.2 + (i - 1) * 0.045, to = V(-9 + (rnd(i) - 0.5) * L * 0.8, 0.5 + rnd(i, 1) * H, (rnd(i, 2) - 0.5) * W), last = V(0, 0, 0), done = false, s = 1.5 + rnd(i, 3) * 0.7 }
		end
		local arrived = 0
		local broken = false
		sc.every(function(t: number)
			local ko = math.clamp((t - 0.6) / 1.6, 0, 1)
			local theta = TAU * 1.7 * ko * ko
			local r = 7.2 - 2 * ko
			for i, m in shards do
				if m.done or t < 0.1 + i * 0.03 then
					continue
				end
				m.p:alpha(0)
				local a = m.a + theta
				local up = E.outCubic(math.clamp((t - 0.1 - i * 0.03) / 0.5, 0, 1))
				local orbit = V(r * math.cos(a), -2 + up * (4.6 + 1.4 * math.sin(theta * 0.7 + i * 1.3)), r * math.sin(a) * 0.8)
				local pos = orbit
				local kf = (t - m.leave) / 0.24
				if kf > 0 then
					pos = orbit:Lerp(m.to, E.inQuad(math.min(1, kf)))
				end
				local dir = pos - m.last
				m.last = pos
				local cf = CFrame.new(sc.pos(pos.X, pos.Y, pos.Z))
				if dir.Magnitude > 0.02 and ko > 0.3 then
					cf = CFrame.lookAt(cf.Position, cf.Position + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
				else
					cf *= CFrame.Angles(t * 2 + i, t * 1.3, i)
				end
				m.p:place(cf, m.s)
				if kf >= 1 then
					m.done = true
					m.p:alpha(1)
					arrived += 1
					sc.sparks(m.to, VIOLET, 10, 9, 0.35, 0.4, 6)
					sc.sfx("tick", 0.3, 0.8 + arrived * 0.07, 0.15)
				end
			end
			-- le double : symétrique de la voiture par rapport au centre du duel
			if not broken then
				sc.poseGhost(twin, 2 * CX - (car.x + car.dx), car.y + car.dy, 2 * CZ - (car.z + car.dz), car.yaw + car.dyaw + math.pi, car.pitch + car.dpitch, car.roll + car.droll)
				sc.ghostAlpha(twin, 1 - 0.97 * arrived / N)
				twinLight.Parent.CFrame = sc.cf(2 * CX - car.x, 2.5, 2 * CZ - car.z)
				twinLight.Brightness = 2.6 * arrived / N * (1 + 0.5 * math.sin(t * 12))
			end
			rim.Parent.CFrame = sc.cf(car.x, 4, car.z + 3)
		end)
		-- la voiture : deux tentatives, le face-à-face, la ronde, la charge
		local faceTwin = sc.near(0, sc.heading(-1, 0))
		local turn = E.track({ { 2.25, 0 }, { 2.7, faceTwin, E.inOutSine } })
		local circle: { any } = {}
		for k = 0, 8 do
			local a = k / 8 * TAU
			table.insert(circle, { 3.0 + 0.9 * k / 8, CX + 4.5 * math.cos(a), CZ + 4.5 * math.sin(a) })
		end
		sc.drive(sc.path(circle), 3.0, 3.9, { bank = 0.04 })
		sc.drive(sc.path({ { 3.9, 0, 0 }, { 4.1, 3.6, 0.2 } }), 3.9, 4.1, { reverse = true })
		local charge = sc.path({ { 4.12, 3.6, 0.2 }, { 4.42, -4.5, 0 }, { 4.6, -9, -1 }, { 4.78, -10, -5.5 }, { 4.98, -5, -6.5 }, { 5.15, -0.8, -1.2 } })
		sc.drive(charge, 4.12, 5.15, { bank = 0.04, drift = function(t: number)
			return 0.5 * sc.smooth(4.6, 4.75, t) * (1 - sc.smooth(4.95, 5.12, t))
		end })
		sc.home(5.15, 5.32)
		sc.every(function(t: number)
			if t < 2.2 then
				local f = 3 * sc.hop(t, 1.12, 0.42, 1) - 2.6 * sc.hop(t, 1.66, 0.42, 1)
				car.x, car.z = hx * f, hz * f
				car.dpitch = -0.1 * sc.hop(t, 1.3, 0.2, 1) + 0.1 * sc.hop(t, 1.84, 0.2, 1)
			elseif t < 3.0 then
				car.x, car.z = 0, 0
				car.yaw = turn(t)
			end
			local rev = sc.smooth(2.8, 2.86, t) * (1 - sc.smooth(2.98, 3.02, t)) + sc.smooth(4.0, 4.04, t) * (1 - sc.smooth(4.1, 4.14, t))
			car.dyaw = math.sin(t * 42) * 0.03 * rev
			car.dy = math.sin(t * 50) * 0.04 * rev + sc.hop(t, 4.42, 0.24, 1.0) + sc.bounce(t, 4.66, 0.2, 20) + sc.hop(t, 0.3, 0.2, 0.4)
			car.droll = 0.2 * sc.hop(t, 4.42, 0.3, 1)
		end)
		sc.on(0.1, function()
			sc.sfx("low", 0.45, 0.8, 0.8)
			sc.sfx("riserLong", 0.4, 0.7, 2.1)
		end)
		sc.on(1.3, function()
			sc.sfx("clack", 0.4, 1.2, 0.2)
			sc.sparks(V(hx * 5.4, 2, hz * 5.4), VIOLET, 14, 10, 0.3, 0.3, 20)
		end)
		sc.on(1.84, function()
			sc.sfx("clack", 0.4, 1.0, 0.2)
			sc.sparks(V(-hx * 5, 2, -hz * 5), VIOLET, 14, 10, 0.3, 0.3, 20)
		end)
		sc.on(2.2, function()
			sc.sfx("zip", 0.4, 0.7, 0.8)
		end)
		sc.on(2.8, function()
			sc.sfx("low", 0.5, 0.6, 0.6)
			sc.sfx("powered", 0.4, 0.8, 0.4)
			sc.flash(C(170, 110, 255), 0.25, 0.25)
			sc.ring(V(-9, 0.1, 0), VIOLET, 1, 9, 0.4, 2)
		end)
		sc.on(3.0, function()
			sc.sfx("whoosh", 0.4, 0.8, 0.9)
		end)
		sc.on(4.12, function()
			sc.sfx("zip", 0.5, 0.9, 0.5)
			sc.sfx("riser", 0.45, 1.5, 0.3)
		end)
		sc.on(4.42, function()
			broken = true
			sc.ghostAlpha(twin, 1)
			twinLight.Brightness = 0
			local p = V(CX, H * 0.5, CZ)
			sc.debris(p, 26, { "ObsidianShard_1", "ObsidianShard_2", "ObsidianShard_3" }, OBSID, 30, 0.9, 0.5)
			sc.sparks(p, VIOLET, 80, 36, 0.7, 0.7, 10)
			sc.sparks(p, WHITE, 24, 26, 0.4, 0.4, 10)
			sc.ring(V(CX, 0.1, CZ), VIOLET, 2, 26, 0.6, 4)
			sc.flash(C(190, 130, 255), 0.55, 0.3)
			sc.sfx("boom", 0.6, 1.1, 0.9)
			sc.sfx("clack", 0.6, 0.6, 0.4)
			sc.sfx("bighit", 0.5, 1.1, 0.8)
			sc.shake(2.2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 4.6, 25), E.inOutSine }, { 2.2, V(0, 5, 26) }, { 2.8, V(-4.5, 3.6, 24), E.inOutSine }, { 3.9, V(-4.5, 5.4, 27), E.inOutSine }, { 4.4, V(-4.5, 3, 22), E.inOutSine }, { 5.0, V(-2, 3.8, 23), E.inOutSine }, { 5.6, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 2.8, 0) }, { 2.2, V(0, 2.8, 0) }, { 2.8, V(-4.5, 2, 0) }, { 3.9, V(-4.5, 1.8, 0) }, { 4.4, V(-4.5, 2, 0) }, { 5.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 54 }, { 2.2, 54 }, { 2.8, 52 }, { 3.9, 56 }, { 4.4, 52 }, { 5.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Relic Raider (Légendaire) : un coffre sort du sable de la salle au trésor et cogne trois fois de
-- l'intérieur. Il s'approche, recule à chaque coup. Le couvercle saute : une fontaine de pièces, de
-- calices, de croix ansées, de gemmes et un masque d'or jaillit et se met en orbite autour de lui,
-- sur trois anneaux, pendant qu'il s'élève. Puis tout le butin fond sur lui, pièce après pièce.
Z.relic_raider = {
	ground = SANDG,
	sky = TOMB,
	needs = { "Chest", "ChestLid", "Coin", "Goblet", "Ankh", "Urn", "Gem", "Mask", "Brazier", "Column", "Pillar" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(150, 126, 104), outdoor = C(150, 126, 104), ccTint = C(255, 240, 220) })
		sc.expose(-0.4)
		local _, _, H = carSize(sc)
		motes(sc, C(255, 214, 130), 8)
		decor(sc, { { "Column", -17, -13, 1.3, 0 }, { "Column", 17, -13, 1.3, 0 }, { "Urn", 13, -8, 2.0, 0 }, { "Urn", 10.5, -10.5, 1.5, 40 }, { "Urn", -15, -5, 1.7, 0 } }, 4.9)
		local S = 1.8
		local CX, CZ = -8, -7
		local at = sc.pos(CX, 0, CZ)
		local base = CFrame.lookAt(at, at + V(0.5, 0, 1))
		local chest, lid = sc.prop("Chest"), sc.prop("ChestLid")
		chest:tint(C(255, 190, 70), "glow")
		local up = E.track({ { 0.15, -4.4 }, { 0.75, 0, E.outCubic }, { 4.7, 0 }, { 5.15, -4.6, E.inCubic } })
		local open = E.track({ { 1.3, 0 }, { 1.52, 1.95, E.outBack }, { 4.38, 1.95 }, { 4.5, 0, E.inQuad } })
		local KNOCKS = { 0.86, 1.02, 1.18 }
		local pillar = sc.prop("Pillar")
		pillar:tint(C(255, 200, 90))
		pillar:alpha(1)
		local glow = sc.light(V(CX, 4, CZ), C(255, 200, 90), 30, 0)
		local gilt = sc.ghost(C(255, 196, 70), Enum.Material.Neon, 1)
		gilt:ScaleTo(1.03)
		local MOUTH = V(CX, 2.6 * S, CZ)
		-- le butin : { nom, échelle, anneau }
		local RINGS = { { r = 6, tilt = 0, w = 3.2 }, { r = 7.6, tilt = 0.55, w = -2.3 }, { r = 5.0, tilt = -0.6, w = 4.2 } }
		local loot = {}
		local function add(name: string, s: number, ring: number, slot: number, of: number)
			local p = sc.prop(name)
			p:alpha(1)
			local n = #loot + 1
			loot[n] = { p = p, s = s, ring = RINGS[ring], a = slot / of * TAU, t0 = 1.34 + (n * 7 % 23) * 0.026, eat = 3.55 + n * 0.031, n = n, done = false }
		end
		for i = 1, 14 do
			add("Coin", 1.5, 1, i, 14)
		end
		for i, name in { "Goblet", "Ankh", "Urn", "Mask", "Goblet", "Ankh" } do
			add(name, if name == "Urn" then 1.1 else 1.4, 2, i, 6)
		end
		for i = 1, 3 do
			add("Gem", 1.4, 3, i, 3)
		end
		loot[21].p:tint(C(60, 200, 220))
		loot[22].p:tint(C(120, 230, 110))
		local alt = E.track({ { 1.9, 0 }, { 2.5, 2.8, E.inOutSine }, { 4.3, 3.2, E.linear }, { 4.55, 0, E.inQuad } })
		local eaten = 0
		sc.every(function(t: number)
			local y = up(t)
			local knock = 0
			for _, tk in KNOCKS do
				knock += sc.hop(t, tk, 0.14, 1)
			end
			local cf = base * CFrame.new(0, y + knock * 0.5, 0) * CFrame.Angles(0, 0, math.sin(t * 60) * 0.03 * knock)
			local hide = t > 5.14
			chest:alpha(if hide then 1 else 0)
			lid:alpha(if hide then 1 else 0)
			chest:place(cf, S)
			lid:place(cf * CFrame.new(0, 2.0 * S, 1.3 * S) * CFrame.Angles(open(t) + 0.14 * knock, 0, 0), S)
			glow.Parent.CFrame = cf * CFrame.new(0, 3 * S, 0)
			glow.Brightness = 1.6 * knock + 3 * sc.smooth(1.3, 1.5, t) * (1 - sc.smooth(4.35, 4.5, t))
			local beam = sc.smooth(1.3, 1.42, t) * (1 - sc.smooth(2.0, 2.5, t))
			if beam <= 0.02 then
				pillar:alpha(1)
			else
				pillar:alpha(1 - 0.5 * beam)
				pillar:place(cf * CFrame.new(0, 1.2 * S, 0), V(3.2 * S * beam, 26, 2.0 * S * beam))
			end
			-- la voiture au centre des anneaux
			local centre = V(car.x, car.y + H * 0.5, car.z)
			for _, m in loot do
				if m.done or t < m.t0 then
					continue
				end
				m.p:alpha(0)
				local a = m.a + m.ring.w * t
				local flat = V(m.ring.r * math.cos(a), 0, m.ring.r * math.sin(a))
				local orbit = centre + V(flat.X, flat.Z * math.sin(m.ring.tilt) + 0.6, flat.Z * math.cos(m.ring.tilt))
				local k = math.clamp((t - m.t0) / 0.8, 0, 1)
				local pos = MOUTH:Lerp(orbit, E.outCubic(k)) + V(0, 6 * math.sin(math.pi * k) * (1 - k), 0)
				local size = m.s * math.min(1, k * 4)
				local ke = math.clamp((t - m.eat) / 0.3, 0, 1)
				if ke > 0 then
					pos = pos:Lerp(centre, E.inCubic(ke))
					size *= 1 - 0.8 * ke
				end
				m.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(0, t * 4 + m.n, 0) * CFrame.Angles(0.3, 0, 0), size)
				if ke >= 1 then
					m.done = true
					m.p:alpha(1)
					eaten += 1
					sc.sparks(centre, PALEGOLD, 6, 10, 0.35, 0.35, 10)
					if eaten % 3 == 0 then
						sc.sfx("ding", 0.3, 0.8 + eaten * 0.03, 0.3)
					end
				end
			end
			sc.poseGhost(gilt, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.pitch + car.dpitch, car.roll + car.droll)
			sc.ghostAlpha(gilt, 1 - 0.6 * (eaten / #loot) * (1 - sc.smooth(4.5, 4.9, t)))
		end)
		-- la voiture : curiosité, sursauts, envol
		local yC = sc.near(0, sc.heading(CX, CZ))
		local turn = E.track({ { 0.3, 0 }, { 0.7, yC, E.inOutSine }, { 1.9, yC }, { 4.3, yC - 2.6, E.inOutSine }, { 4.56, yC - 2.6 } })
		local creep = E.track({ { 0.6, 0 }, { 0.86, 0.28, E.inOutSine }, { 0.94, 0.12, E.outCubic }, { 1.02, 0.3 }, { 1.1, 0.12, E.outCubic }, { 1.18, 0.3 }, { 1.3, 0.1, E.outCubic }, { 1.5, -0.08, E.outCubic }, { 2.3, 0, E.inOutSine } })
		sc.every(function(t: number)
			if t < 4.56 then
				car.yaw = turn(t)
				local c = creep(t)
				car.x, car.z = CX * c, CZ * c
				car.y = alt(t)
			end
			local float = sc.smooth(2.4, 2.6, t) * (1 - sc.smooth(4.2, 4.3, t))
			car.dy = sc.hop(t, 1.3, 0.24, 0.9) + math.sin(t * 3) * 0.2 * float + sc.bounce(t, 4.55, 0.4, 16, 5)
			car.droll = math.sin(t * 2.2) * 0.08 * float
			car.dpitch = math.sin(t * 1.8) * 0.06 * float
		end)
		sc.home(4.6, 5.0)
		-- braseros
		local fires = {}
		for i, x in { -12, 12 } do
			local p = sc.prop("Brazier")
			sc.grow(p, sc.cf(x, 0, -1), 1.5, 0.12 + i * 0.05, 0.35)
			sc.shrink(p, 4.9, 0.24)
			fires[i] = sc.flames(V(x, 3.2, -1), 1.4, 20, ColorSequence.new(C(255, 230, 150), C(255, 110, 40)))
		end
		sc.on(4.8, function()
			for _, f in fires do
				sc.rate(f, 0)
			end
		end)
		sc.on(0.15, function()
			sc.sfx("low", 0.4, 0.9, 0.7)
			sc.dust(V(CX, 0.3, CZ), C(214, 190, 150), 16, 9, 3, 0.7)
		end)
		for i, tk in KNOCKS do
			sc.on(tk, function()
				sc.sfx("clack", 0.45, 0.7 + i * 0.1, 0.25)
				sc.sparks(V(CX, 2.2 * S, CZ + 1), PALEGOLD, 10, 9, 0.35, 0.35, 16)
				sc.shake(0.5)
			end)
		end
		sc.on(1.3, function()
			sc.sfx("boom", 0.5, 1.2, 0.7)
			sc.sfx("prize", 0.5, 1.0, 1.4)
			sc.sfx("sparkle", 0.4, 1.0, 1.4)
			sc.flash(C(255, 220, 140), 0.45, 0.3)
			sc.sparks(MOUTH, PALEGOLD, 60, 30, 0.6, 0.8, 30)
			sc.shake(1.4)
		end)
		sc.on(1.9, function()
			sc.sfx("riserLong", 0.35, 1.0, 1.6)
			sc.sfx("shimmer", 0.35, 1.0, 1.6)
		end)
		sc.on(3.55, function()
			sc.sfx("suck", 0.45, 1.0, 0.8)
			sc.sfx("riser", 0.45, 1.0, 0.8)
		end)
		sc.on(4.3, function()
			sc.flash(C(255, 220, 140), 0.5, 0.35)
			sc.sfx("triumph", 0.5, 1.0, 1.2)
			sc.sfx("chimes", 0.45, 1.0, 1.0)
			sc.sparks(V(0, 3.2 + H * 0.5, 0), PALEGOLD, 70, 28, 0.6, 0.8, 16)
		end)
		sc.on(4.5, function()
			sc.sfx("clack", 0.5, 0.6, 0.3)
		end)
		sc.on(4.55, function()
			sc.debris(V(0, 1, 0), 14, { "Coin" }, nil, 20, 0.8, 0.3)
			sc.ring(V(0, 0.1, 0), C(255, 200, 90), 2, 20, 0.55, 3)
			sc.dust(V(0, 0.3, 0), C(214, 190, 150), 14, 10, 2.6, 0.5)
			sc.sfx("low", 0.45, 1.1, 0.5)
			sc.shake(1.0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(-2, 3.4, 23), E.inOutSine }, { 1.3, V(-2, 3.6, 24) }, { 1.6, V(0, 4.6, 27), E.outCubic }, { 2.6, V(0, 5, 27), E.inOutSine }, { 3.6, V(0, 5, 26) }, { 4.3, V(0, 4.6, 23), E.inOutSine }, { 4.7, V(0, 3.6, 23), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(-4, 2.4, -3) }, { 1.3, V(-4, 3, -3) }, { 1.6, V(-2, 5, -2) }, { 2.6, V(0, 4.6, 0) }, { 4.3, V(0, 5, 0) }, { 4.7, V(0, 2, 0) }, { 5.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 48 }, { 1.6, 58 }, { 3.6, 58 }, { 4.3, 52 }, { 4.8, 46 }, { 5.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Pharaoh Phantom (Mythique) : un tourbillon de sable d'or, puis le buste spectral d'un pharaon se
-- lève derrière lui, trois glyphes tournant autour de sa tête. Ses yeux s'allument : il est soulevé,
-- passé au crible d'un anneau de lumière, jugé digne. Un sarcophage de lumière se dresse alors et
-- aspire le spectre ; il lutte en marche avant contre l'appel, la porte claque, et il repart libre.
Z.pharaoh_phantom = {
	ground = NIGHTG,
	sky = TOMB,
	needs = { "Pharaoh", "Sarco", "SarcoLid", "Glyph_1", "Glyph_2", "Glyph_3", "Ring", "Obelisk" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(120, 110, 130), outdoor = C(120, 110, 130), ccTint = C(255, 240, 226) })
		sc.expose(0)
		local L, _, H = carSize(sc)
		motes(sc, C(255, 214, 130), 10)
		decor(sc, { { "Obelisk", -14, -6, 1.5, 0 }, { "Obelisk", 14, -6, 1.5, 0 } }, 5.7)
		local S = 1.7
		local PZ = -11
		local SPEC = C(40, 190, 180)
		local ph = sc.prop("Pharaoh")
		ph:set({ Material = Enum.Material.Neon })
		ph:tint(C(30, 130, 140), "skin")
		ph:tint(C(24, 70, 150), "nemes")
		ph:tint(C(200, 150, 40), "gold")
		ph:tint(C(60, 50, 30), "eyes")
		ph:alpha(1)
		local phY = E.track({ { 0.8, -15 }, { 1.8, 0, E.outCubic }, { 3.9, 0 } })
		local halo = sc.light(V(0, 10, PZ + 4), SPEC, 40, 0)
		local glyphs = {}
		for i = 1, 3 do
			local g = sc.prop("Glyph_" .. i)
			g:set({ Material = Enum.Material.Neon })
			g:tint(GOLD)
			g:alpha(1)
			glyphs[i] = g
		end
		local scan = sc.prop("Ring")
		scan:tint(C(255, 210, 110))
		scan:alpha(1)
		local eyeRays = { ray(sc, C(160, 255, 240), 0.2), ray(sc, C(160, 255, 240), 0.2) }
		-- le sarcophage de lumière, debout au fond
		local SS = 1.05
		local boxCF = sc.cf(0, 6.3 * SS, -7) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, 0, -math.pi / 2)
		local box, lid = sc.prop("Sarco"), sc.prop("SarcoLid")
		for _, p in { box, lid } do
			p:set({ Material = Enum.Material.Neon })
			p:tint(C(230, 160, 40))
			p:alpha(1)
		end
		local door = E.track({ { 3.8, -1.9 }, { 4.75, -1.9 }, { 5.05, 0, E.inQuad } })
		local whirl = sc.dust(V(0, 0.4, 0), C(226, 180, 90), 0, 12, 2.6, 0.7)
		local pull = sc.sparks(V(0, 3, -2), C(120, 255, 240), 0, 26, 0.5, 0.4, 0)
		pull.EmissionDirection = Enum.NormalId.Back
		sc.every(function(t: number)
			-- sable
			local a = t * 9
			whirl.Parent.CFrame = sc.cf(math.cos(a) * 6, 0.4, math.sin(a) * 4)
			sc.rate(whirl, if t > 0.1 and t < 1.3 then 60 else 0)
			-- spectre
			local gone = sc.smooth(4.0, 4.75, t)
			local vis = sc.smooth(0.8, 1.4, t) * (1 - gone)
			local y = phY(t) + math.sin(t * 2.2) * 0.3
			local s = S * (1 - 0.72 * gone)
			ph:alpha(1 - 0.62 * vis)
			ph:place(sc.cf(0, y + 5 * gone, PZ + 3 * gone) * FACE * CFrame.Angles(0, math.sin(t * 1.3) * 0.08, 0), V(s * (1 - 0.5 * gone), s, s))
			local lit = sc.smooth(2.15, 2.25, t) * (1 - gone)
			ph:tint(C(60, 50, 30):Lerp(C(200, 255, 245), lit), "eyes")
			halo.Brightness = 2.2 * vis + 2 * sc.hop(t, 3.4, 0.5, 1)
			for i, g in glyphs do
				local ga = t * 2.4 + i * TAU / 3
				g:alpha(1 - 0.9 * vis)
				g:place(sc.cf(math.cos(ga) * 6.5, y + 11.5 + math.sin(ga * 2) * 0.6, PZ + math.sin(ga) * 3), 1.5)
			end
			-- le jugement : rayons des yeux et anneau qui balaie la voiture
			local judging = sc.smooth(2.2, 2.3, t) * (1 - sc.smooth(3.4, 3.5, t))
			local target = carCF(sc) * V(0, H * 0.5, 0)
			for i, r in eyeRays do
				if judging > 0.02 then
					aimRay(r, sc.pos((i * 2 - 3) * 0.45 * S, y + 6.62 * S, PZ + 1.5 * S), target, 0.22, 0.25)
				else
					r.Transparency = 1
				end
			end
			if judging > 0.02 then
				scan:alpha(0.1)
				local sweep = 0.5 + 0.5 * math.sin((t - 2.3) * 9)
				scan:place(carCF(sc) * CFrame.new(0, -0.3 + sweep * (H + 0.8), 0), V(L * 0.42, 3, L * 0.42))
			else
				scan:alpha(1)
			end
			-- sarcophage
			local sv = sc.smooth(3.8, 4.1, t) * (1 - sc.smooth(5.12, 5.3, t))
			if sv <= 0.01 then
				box:alpha(1)
				lid:alpha(1)
			else
				local g = SS * (0.4 + 0.6 * sc.smooth(3.8, 4.1, t)) * (1 + 0.5 * sc.smooth(5.12, 5.3, t))
				box:alpha(1 - 0.55 * sv)
				lid:alpha(1 - 0.7 * sv)
				box:place(boxCF, g)
				lid:place(boxCF * CFrame.new(0, 2.4 * g, 3.3 * g) * CFrame.Angles(door(t), 0, 0) * CFrame.new(0, -2.4 * g, -3.3 * g), g)
			end
			local sucking = t > 4.0 and t < 5.05
			pull.Parent.CFrame = sc.cf(car.x, 2.5, car.z - 1)
			sc.rate(pull, if sucking then 50 else 0)
		end)
		-- la voiture
		local yF = sc.near(0, sc.heading(0, 1))
		local lift = E.track({ { 2.2, 0 }, { 2.7, 4.2, E.outCubic }, { 3.4, 4.6, E.linear }, { 3.62, 0, E.inQuad } })
		local turn = E.track({ { 0.3, 0 }, { 0.6, 0.5, E.inOutSine }, { 1.0, -0.5, E.inOutSine }, { 1.4, 0, E.inOutSine }, { 2.3, 0 }, { 3.4, TAU, E.inOutSine }, { 3.8, TAU }, { 4.1, TAU + yF, E.inOutSine }, { 5.4, TAU + yF } })
		local drag = E.track({ { 4.0, 0 }, { 4.35, -2.2, E.inOutSine }, { 4.5, -1.2, E.outCubic }, { 4.8, -3.6, E.inOutSine }, { 4.95, -2.6, E.outCubic }, { 5.05, -3.4 }, { 5.3, 5.5, E.outCubic }, { 5.45, 5.5 } })
		sc.every(function(t: number)
			if t < 5.45 then
				car.yaw = turn(t)
				car.y = lift(t)
				car.z = drag(t)
			end
			local held = sc.smooth(2.3, 2.6, t) * (1 - sc.smooth(3.35, 3.45, t))
			local fight = sc.smooth(4.0, 4.1, t) * (1 - sc.smooth(5.0, 5.08, t))
			car.droll = math.sin(t * 3.1) * 0.12 * held + math.sin(t * 44) * 0.025 * fight
			car.dpitch = math.sin(t * 2.3) * 0.1 * held + 0.07 * fight - 0.12 * sc.hop(t, 5.08, 0.3, 1)
			car.dy = sc.bounce(t, 3.62, 0.4, 17, 5) + math.sin(t * 50) * 0.04 * fight
		end)
		sc.home(5.45, 5.95)
		sc.on(0.1, function()
			sc.sfx("whoosh", 0.4, 0.6, 1.2)
			sc.sfx("riserLong", 0.4, 0.7, 1.7)
		end)
		sc.on(0.8, function()
			sc.sfx("choir", 0.45, 0.8, 2.6)
			sc.sfx("low", 0.5, 0.6, 1.2)
			sc.shake(0.8)
		end)
		sc.on(2.2, function()
			sc.sfx("bighit", 0.5, 0.7, 0.8)
			sc.sfx("shimmer", 0.4, 1.0, 1.2)
			sc.flash(C(150, 255, 240), 0.3, 0.3)
		end)
		sc.on(3.4, function()
			sc.sfx("triumph", 0.5, 1.0, 1.2)
			sc.sfx("chimes", 0.45, 1.0, 1.0)
			sc.flash(C(255, 224, 150), 0.5, 0.35)
			sc.sparks(V(0, 5 + H * 0.5, 0), PALEGOLD, 80, 30, 0.6, 0.8, 8)
			sc.ring(V(0, 0.1, 0), GOLD, 2, 24, 0.6, 4)
		end)
		sc.on(3.62, function()
			sc.dust(V(0, 0.3, 0), C(200, 180, 190), 16, 11, 2.8, 0.6)
			sc.sfx("low", 0.45, 1.1, 0.5)
			sc.shake(1.1)
		end)
		sc.on(3.8, function()
			sc.sfx("angels", 0.4, 0.9, 1.4)
			sc.sfx("suck", 0.5, 0.7, 1.3)
		end)
		sc.on(5.05, function()
			sc.sfx("boom", 0.6, 0.9, 1.0)
			sc.sfx("clack", 0.6, 0.5, 0.4)
			sc.flash(C(255, 230, 160), 0.6, 0.4)
			sc.shake(2.2)
			sc.sparks(V(0, 7, -6), PALEGOLD, 90, 36, 0.7, 0.8, 10)
			sc.ring(V(0, 0.1, -6), GOLD, 2, 28, 0.6, 4)
			sc.sfx("zip", 0.5, 0.9, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 3.4, 25), E.inOutSine }, { 1.8, V(0, 3.6, 29), E.inOutSine }, { 2.4, V(0, 4, 27), E.inOutSine }, { 3.4, V(0, 4.4, 27) }, { 3.9, V(0, 3.4, 28), E.inOutSine }, { 5.05, V(0, 3, 26), E.inOutSine }, { 5.4, V(0, 3.6, 25), E.outCubic }, { 6.0, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 4, -3) }, { 1.8, V(0, 8.6, -6) }, { 2.4, V(0, 7, -4) }, { 3.4, V(0, 7, -4) }, { 3.9, V(0, 7.4, -5) }, { 5.05, V(0, 6.6, -4) }, { 5.4, V(0, 2.6, 0) }, { 6.0, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 52 }, { 1.8, 58 }, { 3.4, 56 }, { 3.9, 58 }, { 5.05, 56 }, { 6.0, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sarcophagus V12 (Mythique) : des bandelettes s'enroulent sur lui du nez à la queue, un sarcophage
-- à sa taille sort du sol autour de lui et le couvercle retombe. Le cercueil s'élève, bascule, trois
-- coups résonnent de l'intérieur… le couvercle saute, il bondit dehors dans une colonne de lumière
-- et se débarrasse de ses bandelettes en tournant sur lui-même.
Z.sarcophagus_v12 = {
	ground = SANDG,
	sky = TOMB,
	needs = { "Sarco", "SarcoLid", "BandageCoil", "BandageSeg", "Column", "Brazier", "Obelisk", "Pillar" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(150, 128, 110), outdoor = C(150, 128, 110), ccTint = C(255, 240, 224) })
		sc.expose(-0.15)
		local L, W, H = carSize(sc)
		motes(sc, C(255, 214, 130), 8)
		decor(sc, { { "Column", -16, -12, 1.3, 0 }, { "Column", 16, -12, 1.3, 0 }, { "Obelisk", -10, -15, 1.6, 0 }, { "Obelisk", 10, -15, 1.6, 0 } }, 5.6)
		local fires = {}
		for i, x in { -12, 12 } do
			local p = sc.prop("Brazier")
			sc.grow(p, sc.cf(x, 0, -3), 1.5, 0.1 + i * 0.05, 0.35)
			sc.shrink(p, 5.6, 0.24)
			fires[i] = sc.flames(V(x, 3.2, -3), 1.4, 20, ColorSequence.new(C(255, 230, 150), C(255, 110, 40)))
		end
		local BS = math.max(L / 10.2, W / 4.8)
		local coil = sc.prop("BandageCoil")
		coil:set({ Material = Enum.Material.SmoothPlastic })
		coil:tint(C(170, 152, 112))
		coil:alpha(1)
		local wrap = E.track({ { 0.15, 0 }, { 0.9, 1, E.inOutSine }, { 3.9, 1 }, { 5.0, 0, E.inQuad } })
		local box, lid = sc.prop("Sarco"), sc.prop("SarcoLid")
		box:alpha(1)
		lid:alpha(1)
		local boxUp = E.track({ { 0.9, -2.8 }, { 1.4, 0, E.outBack }, { 3.5, 0 }, { 4.0, -3, E.inCubic } })
		local lidDrop = E.track({ { 1.35, 14 }, { 1.7, 0, E.inQuad } })
		local lift = E.track({ { 1.85, 0 }, { 2.4, 3.2, E.inOutSine }, { 2.9, 3.4 }, { 3.05, 0.4, E.inQuad }, { 3.2, 0, E.outCubic } })
		local tilt = E.track({ { 1.85, 0 }, { 2.4, -0.62, E.inOutSine }, { 2.9, -0.62 }, { 3.15, 0, E.outCubic } })
		local KNOCKS = { 2.42, 2.6, 2.78 }
		local pillar = sc.prop("Pillar")
		pillar:tint(C(255, 210, 110))
		pillar:alpha(1)
		local glow = sc.light(V(0, 4, 0), C(255, 200, 100), 34, 0)
		local lidFly: CFrame? = nil
		local boxHome = sc.cf(0, 0, 0) * CFrame.Angles(0, homeYaw(sc), 0) * CFrame.Angles(0, math.pi / 2, 0)
		sc.every(function(t: number)
			for _, f in fires do
				sc.rate(f, if t < 5.5 then 20 else 0)
			end
			-- bandelettes
			local g = wrap(t)
			if g <= 0.01 or t > 5.0 then
				coil:alpha(1)
			else
				coil:alpha(0)
				local shed = sc.smooth(3.9, 5.0, t)
				coil:place(fullCF(sc) * CFrame.new(0, H * 0.5, -L * 0.55 + L * 1.1 * shed * 0) * CFrame.Angles(math.pi / 2, t * 6 * shed, 0), V(W * (0.62 + 0.5 * shed), L * 1.1 * g, H * (0.62 + 0.5 * shed)))
			end
			-- le cercueil
			local knock = 0
			for _, tk in KNOCKS do
				knock += sc.hop(t, tk, 0.14, 1)
			end
			local y, roll = lift(t), tilt(t)
			local cf = boxHome * CFrame.new(0, boxUp(t) + y + knock * 0.35, 0) * CFrame.Angles(roll + math.sin(t * 70) * 0.03 * knock, 0, 0)
			if t < 0.9 or t > 4.0 then
				box:alpha(1)
			else
				box:alpha(0)
				box:place(cf, BS)
			end
			if t < 1.35 or t > 3.9 then
				lid:alpha(1)
			elseif t < 2.9 then
				lid:alpha(0)
				lid:place(cf * CFrame.new(0, lidDrop(t) + 0.3 * knock, 0), BS)
				lidFly = cf
			elseif lidFly then
				local u = t - 2.9
				lid:alpha(sc.smooth(3.6, 3.9, t))
				lid:place(CFrame.new(0, 20 * u - 22 * u * u, -9 * u) * (lidFly :: CFrame) * CFrame.Angles(u * 7, u * 2, u * 3), BS)
			end
			local beam = sc.smooth(2.9, 2.98, t) * (1 - sc.smooth(3.3, 3.8, t))
			if beam <= 0.02 then
				pillar:alpha(1)
			else
				pillar:alpha(1 - 0.55 * beam)
				pillar:place(sc.cf(0, 0.4, 0) * CFrame.Angles(0, homeYaw(sc), 0), V(W * 1.5 * beam, 30, L * 1.1 * beam))
			end
			glow.Brightness = 1.4 * knock + 4 * beam
			-- la voiture : cachée dans le cercueil, puis elle bondit
			car.hide = if t > 1.7 and t < 2.9 then 1 else 0
			car.dy = sc.hop(t, 0.5, 0.2, 0.4) + sc.bounce(t, 3.5, 0.4, 17, 5)
			car.droll = math.sin(t * 34) * 0.03 * sc.smooth(0.2, 0.3, t) * (1 - sc.smooth(0.9, 1.0, t))
		end)
		local leap = sc.path({ { 2.9, 0, 0, 3.6 }, { 3.15, 0.6, 2.4, 7 }, { 3.5, 1, 5, 0 }, { 3.7, 2.6, 5.6, 0 }, { 3.9, 5, 3, 0 }, { 4.1, 5, -1, 0 }, { 4.3, 2.4, -3.4, 0 }, { 4.5, -1.5, -3, 0 }, { 4.7, -3.4, 0, 0 }, { 4.9, -2, 3, 0 }, { 5.1, 1, 3.2, 0 }, { 5.3, 1.4, 1, 0 } })
		sc.drive(leap, 2.9, 5.3, { bank = 0.045, pitch = 0.5, drift = function(t: number)
			return 0.6 * sc.smooth(3.6, 3.8, t) * (1 - sc.smooth(5.0, 5.25, t))
		end })
		sc.home(5.3, 5.85)
		sc.every(function(t: number)
			if t >= 1.85 and t < 2.9 then
				car.y = lift(t)
			end
		end)
		local strips = sc.sparks(V(0, 1.5, 0), C(230, 214, 173), 0, 14, 0.5, 0.6, 14)
		sc.every(function(t: number)
			strips.Parent.CFrame = sc.cf(car.x, 1.5, car.z)
			sc.rate(strips, if t > 3.9 and t < 5.0 then 30 else 0)
		end)
		sc.on(0.15, function()
			sc.sfx("whoosh", 0.4, 1.2, 0.8)
			sc.sfx("zip", 0.35, 0.7, 0.8)
		end)
		sc.on(0.9, function()
			sc.sfx("low", 0.5, 0.8, 0.8)
			sc.shake(0.9)
			sc.dust(V(0, 0.3, 0), C(214, 190, 150), 26, 12, 3.4, 0.8)
		end)
		sc.on(1.7, function()
			sc.sfx("boom", 0.55, 0.8, 0.8)
			sc.sfx("clack", 0.6, 0.5, 0.4)
			sc.shake(1.8)
			sc.dust(V(0, 1.5, 0), C(214, 190, 150), 20, 14, 3, 0.6)
			sc.flash(C(40, 20, 10), 0.3, 0.3)
		end)
		sc.on(1.85, function()
			sc.sfx("riserLong", 0.45, 0.8, 1.1)
		end)
		for i, tk in KNOCKS do
			sc.on(tk, function()
				sc.sfx("clack", 0.55, 0.6 + i * 0.08, 0.3)
				sc.sfx("low", 0.4, 1.2, 0.3)
				sc.shake(0.7 + i * 0.2)
				sc.sparks(V(0, 4.5, 1), PALEGOLD, 12, 12, 0.35, 0.35, 16)
			end)
		end
		sc.on(2.9, function()
			sc.sfx("boom", 0.65, 1.0, 1.0)
			sc.sfx("bighit", 0.55, 1.0, 0.8)
			sc.sfx("triumph", 0.5, 1.0, 1.4)
			sc.flash(C(255, 230, 160), 0.6, 0.4)
			sc.shake(2.4)
			sc.sparks(V(0, 5, 0), PALEGOLD, 90, 36, 0.7, 0.8, 16)
			sc.debris(V(0, 4, 0), 10, { "BandageSeg" }, C(230, 214, 173), 22, 1.6, 0.5)
		end)
		sc.on(3.5, function()
			sc.dust(V(1, 0.3, 5), C(214, 190, 150), 20, 13, 3, 0.6)
			sc.sfx("low", 0.45, 1.1, 0.5)
			sc.shake(1.2)
			sc.sfx("powered", 0.4, 1.0, 1.5)
		end)
		sc.on(4.2, function()
			sc.debris(V(car.x, 2, car.z), 8, { "BandageSeg" }, C(230, 214, 173), 18, 1.6, 0.5)
		end)
		sc.on(5.0, function()
			sc.debris(V(car.x, 2, car.z), 8, { "BandageSeg" }, C(230, 214, 173), 20, 1.6, 0.5)
			sc.ring(V(car.x, 0.1, car.z), GOLD, 2, 24, 0.6, 4)
			sc.sparks(V(car.x, 1.5, car.z), PALEGOLD, 50, 24, 0.6, 0.7, 12)
			sc.sfx("chimes", 0.45, 1.0, 1.0)
			sc.sfx("ding", 0.4, 1.2, 0.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 3.6, 23), E.inOutSine }, { 1.7, V(0, 4, 25), E.inOutSine }, { 2.4, V(0, 4.4, 26), E.inOutSine }, { 2.9, V(0, 4.4, 25) }, { 3.2, V(0, 5, 29), E.outCubic }, { 4.5, V(0, 5.4, 28), E.inOutSine }, { 5.3, V(0, 4, 24), E.inOutSine }, { 6.0, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 1.8, 0) }, { 1.7, V(0, 2.4, 0) }, { 2.4, V(0, 5, 0) }, { 2.9, V(0, 5.2, 0) }, { 3.2, V(0, 5.6, 1) }, { 4.5, V(0.5, 2.4, 1) }, { 5.9, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 46 }, { 1.7, 52 }, { 2.9, 54 }, { 3.2, 58 }, { 4.5, 56 }, { 5.9, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Ancient Guardian (Secret) : le colosse de pierre se lève derrière lui, ses runes passent du noir au
-- turquoise. Le ciel s'assombrit, les ruines pleuvent : le géant étend le bras et sa main encaisse
-- les blocs au-dessus de lui. Puis elle se pose, paume ouverte ; il y grimpe, le colosse le lève
-- jusqu'à son visage, le regarde tourner, et le repose avant de retourner à la terre.
Z.ancient_guardian = {
	ground = MOSSG,
	sky = JUNGLE,
	needs = { "Colossus", "ColossusHand", "ColossusArm", "RuinBlock_1", "RuinBlock_2", "RuinBlock_3", "ColumnBroken", "Pebble_1", "Pebble_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.expose(0)
		local _, _, H = carSize(sc)
		motes(sc, C(190, 255, 230), 10)
		decor(sc, { { "ColumnBroken", -17, -6, 1.6, 10 }, { "ColumnBroken", 18, -9, 1.9, -20 }, { "RuinBlock_1", -13, -2, 1.7, 30 }, { "RuinBlock_3", 15, -3, 1.6, 70 } }, 6.5)
		local S = 1.75
		local GZ = -14
		local giant = sc.prop("Colossus")
		local DARK = C(30, 40, 40)
		giant:tint(DARK, "runes")
		giant:tint(C(124, 116, 100), "stone")
		local gY = E.track({ { 0.1, -23.5 }, { 1.5, 0, E.outCubic }, { 6.35, 0 }, { 6.85, -23.5, E.inCubic } })
		local lean = E.track({ { 2.0, 0 }, { 2.8, 0.14, E.inOutSine }, { 3.7, 0.14 }, { 4.3, 0, E.inOutSine }, { 4.7, 0 }, { 5.4, 0.1, E.inOutSine }, { 5.7, 0.1 }, { 6.2, 0, E.inOutSine } })
		local hand = sc.prop("ColossusHand")
		hand:tint(DARK, "runes")
		hand:tint(C(124, 116, 100), "stone")
		hand:alpha(1)
		local HS = 1.5
		local arm1, arm2 = sc.prop("ColossusArm"), sc.prop("ColossusArm")
		arm1:tint(C(124, 116, 100))
		arm2:tint(C(118, 110, 96))
		arm1:alpha(1)
		arm2:alpha(1)
		local over = V(0, H + 3.2, 0.5)
		local palm = V(9.5, 1.3, 1.5)
		local handAt = spline({ { 2.0, V(11, 2, -11) }, { 2.4, V(11, 13, -7) }, { 2.8, over }, { 3.7, over }, { 3.95, V(7, 7, 2) }, { 4.2, palm }, { 4.75, palm }, { 5.4, V(4.5, 9.5, -5) }, { 5.75, V(4.5, 9.5, -5) }, { 6.2, V(0, 1.3, 0) }, { 6.3, V(0, 1.3, 0) }, { 6.7, V(0, -5, 0) } })
		local flip = E.track({ { 3.7, 0 }, { 4.15, math.pi, E.inOutSine } })
		local HITS = { 2.82, 3.02, 3.2, 3.38, 3.56 }
		local glow = sc.light(V(0, 9, GZ + 5), TURQ, 40, 0)
		local eyeL = sc.light(V(0, 6, 0), TURQ, 20, 0)
		local hpos = V(11, 2, -11)
		sc.every(function(t: number)
			local dark = sc.smooth(2.3, 2.8, t) * (1 - sc.smooth(3.7, 4.4, t))
			local amb = C(176, 196, 176):Lerp(C(84, 96, 110), dark)
			sc.mood({ ambient = amb, outdoor = amb, ccTint = C(244, 255, 246):Lerp(C(200, 214, 240), dark) })
			local y = gY(t)
			local awake = sc.smooth(1.5, 2.0, t) * (1 - sc.smooth(6.2, 6.5, t))
			local pulse = 1 + 0.5 * sc.hop(t, 5.5, 0.5, 1)
			local rune = DARK:Lerp(TURQ, awake):Lerp(WHITE, 0.4 * (pulse - 1) * 2)
			giant:tint(rune, "runes")
			hand:tint(rune, "runes")
			giant:alpha(if t > 6.84 then 1 else 0)
			local gcf = sc.cf(math.sin(t * 48) * 0.06 * (1 - sc.smooth(1.3, 1.5, t)), y, GZ) * FACE * CFrame.Angles(-lean(t), 0, 0)
			giant:place(gcf, S)
			glow.Brightness = 0.7 * awake * pulse
			-- la main et le bras
			local on = t >= 2.0 and t < 6.7
			hand:alpha(if on then 0 else 1)
			arm1:alpha(if on then 0 else 1)
			arm2:alpha(if on then 0 else 1)
			if on then
				local dip = 0
				for _, th in HITS do
					dip += sc.hop(t, th, 0.16, 0.9)
				end
				hpos = handAt(t) - V(0, dip, 0)
				local hcf = sc.cf(hpos.X, hpos.Y, hpos.Z) * FACE * CFrame.Angles(0, 0, flip(t)) * CFrame.Angles(0.12 * sc.smooth(2.4, 2.8, t) * (1 - sc.smooth(3.7, 3.9, t)), 0, 0)
				hand:place(hcf, HS)
				local wrist = hcf * V(0, 0, 3.2 * HS)
				local shoulder = gcf * V(-6.0 * S, 6.2 * S, 0)
				local d = wrist - shoulder
				local len = math.min(d.Magnitude, 27.6)
				local A, B = 14, 14
				local along = (A * A - B * B + len * len) / (2 * len)
				local off = math.sqrt(math.max(0, A * A - along * along))
				local dir = d.Unit
				local side = (V(0.5, 1, 0.3) - dir * dir:Dot(V(0.5, 1, 0.3))).Unit
				local elbow = shoulder + dir * along + side * off
				col(arm1, shoulder, elbow, 3.4)
				col(arm2, elbow, wrist, 3.0)
				eyeL.Parent.CFrame = sc.cf(hpos.X, hpos.Y + 2, hpos.Z)
				eyeL.Brightness = 0.6 * awake
			else
				eyeL.Brightness = 0
			end
		end)
		-- les blocs qui tombent sur la main
		for i, th in HITS do
			local p = sc.prop("RuinBlock_" .. ((i - 1) % 3 + 1))
			p:alpha(1)
			local ox, oz = (rnd(i) - 0.5) * 6, (rnd(i, 1) - 0.5) * 4 - 1
			sc.span(th - 0.36, th, function(k: number)
				p:alpha(0)
				p:place(sc.cf(ox, over.Y + 1.6 + 26 * (1 - k), over.Z + oz) * CFrame.Angles(k * 5 + i, k * 3, i), 1.9)
			end, E.inQuad)
			sc.on(th, function()
				p:alpha(1)
				local at = V(ox, over.Y + 1.5, over.Z + oz)
				sc.debris(at, 7, { "Pebble_1", "Pebble_2", "RuinBlock_2" }, C(140, 132, 116), 20, 0.8, 0.4)
				sc.dust(at, C(170, 166, 150), 16, 14, 3.2, 0.7)
				sc.sfx("boom", 0.5, 0.8 + i * 0.08, 0.6)
				sc.sfx("clack", 0.45, 0.6, 0.3)
				sc.shake(1.2 + i * 0.15)
			end)
		end
		-- la voiture
		local toPalm = sc.path({ { 4.25, 0, 0, 0 }, { 4.45, 4, 2.6, 0 }, { 4.6, 7.4, 2, 1.2 }, { 4.75, palm.X, palm.Z, 2.1 } })
		sc.drive(toPalm, 4.25, 4.75, { bank = 0.03, pitch = 0.6 })
		local spin = E.track({ { 4.9, 0 }, { 5.75, TAU, E.inOutSine } })
		local yaw0 = 0
		local peek = E.track({ { 1.0, 0 }, { 1.5, 0.9, E.inOutSine }, { 2.2, 0.9 }, { 2.6, 0, E.inOutSine } })
		sc.every(function(t: number)
			if t < 2.6 then
				car.yaw = peek(t)
			end
			if t >= 4.75 and t < 6.7 then
				if yaw0 == 0 then
					yaw0 = car.yaw
				end
				car.pitch, car.roll = 0, 0
				car.x, car.z = hpos.X, hpos.Z
				car.y = math.max(0, hpos.Y + 0.8)
				car.yaw = yaw0 + spin(t) + (sc.near(yaw0, 0) - yaw0) * sc.smooth(5.75, 6.2, t)
			end
			local cower = sc.smooth(2.5, 2.7, t) * (1 - sc.smooth(3.7, 3.9, t))
			local dy = -0.14 * cower
			for _, th in HITS do
				dy -= 0.1 * sc.hop(t, th, 0.2, 1)
			end
			car.dy = dy + sc.hop(t, 0.2, 0.25, 0.7) + sc.hop(t, 4.0, 0.2, 0.5) + sc.bounce(t, 6.55, 0.2, 18)
			car.droll = math.sin(t * 46) * 0.025 * (cower + (1 - sc.smooth(1.3, 1.5, t)))
			car.dpitch = -0.05 * cower
		end)
		sc.on(0.1, function()
			sc.sfx("low", 0.55, 0.6, 1.5)
			sc.sfx("riserLong", 0.4, 0.6, 1.5)
			sc.shake(1.2)
			sc.dust(V(-6, 0.3, GZ + 3), C(150, 160, 130), 24, 12, 4, 1.0)
			sc.dust(V(6, 0.3, GZ + 3), C(150, 160, 130), 24, 12, 4, 1.0)
		end)
		sc.on(1.5, function()
			sc.sfx("bighit", 0.55, 0.6, 0.9)
			sc.sfx("powered", 0.45, 0.7, 1.0)
			sc.shake(1.6)
			sc.flash(C(120, 255, 240), 0.3, 0.4)
		end)
		sc.on(2.3, function()
			sc.sfx("thunder", 0.45, 0.8, 1.6)
			sc.sfx("whoosh", 0.5, 0.5, 0.8)
		end)
		sc.on(4.18, function()
			sc.sfx("boom", 0.5, 0.7, 0.7)
			sc.shake(1.4)
			sc.dust(V(palm.X, 0.3, palm.Z), C(150, 160, 130), 20, 12, 3.4, 0.7)
		end)
		sc.on(4.75, function()
			sc.sfx("riserLong", 0.4, 0.9, 0.9)
			sc.sfx("choir", 0.4, 0.9, 1.6)
		end)
		sc.on(5.5, function()
			sc.sfx("triumph", 0.5, 0.9, 1.4)
			sc.sfx("shimmer", 0.45, 1.0, 1.0)
			sc.flash(C(140, 255, 240), 0.4, 0.4)
			sc.sparks(V(4.5, 11, -5), TURQ, 70, 26, 0.6, 0.8, 6)
		end)
		sc.on(6.2, function()
			sc.sfx("low", 0.5, 0.8, 0.6)
			sc.dust(V(0, 0.3, 0), C(150, 160, 130), 20, 12, 3.2, 0.7)
			sc.shake(1.0)
		end)
		sc.on(6.35, function()
			sc.sfx("low", 0.5, 0.6, 0.9)
			sc.shake(1.0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.5, V(0, 3, 30), E.inOutSine }, { 2.4, V(0, 3.4, 29) }, { 2.8, V(-2, 3, 25), E.inOutSine }, { 3.7, V(-2, 3, 25) }, { 4.3, V(1, 4.4, 29), E.inOutSine }, { 5.5, V(2, 5.6, 29), E.inOutSine }, { 6.2, V(0, 4, 26), E.inOutSine }, { 6.8, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 1.5, V(0, 10.5, -7) }, { 2.4, V(0, 10.5, -7) }, { 2.8, V(0, 6.5, -1) }, { 3.7, V(0, 6.5, -1) }, { 4.3, V(4, 6, -1) }, { 5.5, V(3, 10, -5) }, { 6.2, V(0, 3, 0) }, { 6.8, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.5, 60 }, { 2.4, 60 }, { 2.8, 56 }, { 4.3, 58 }, { 5.5, 58 }, { 6.8, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Colossus of Ash (Secret) : sous une pluie de cendres, des blocs calcinés roulent de partout, le
-- frôlent et s'empilent derrière lui en une silhouette qui se soude en géant. Ses fissures s'embrasent,
-- il saute, retombe (la voiture part en salto), rugit. Elle lui tourne entre les jambes ; il se tord,
-- s'étire et se défait en une tornade de cendres et de braises qui se disperse.
Z.colossus_of_ash = {
	ground = ASHG,
	sky = ASHSKY,
	needs = { "AshGiant", "AshClump_1", "AshClump_2", "ColumnBroken", "RuinBlock_1" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(150, 130, 124), outdoor = C(150, 130, 124), ccTint = C(255, 236, 224) })
		sc.expose(0)
		local ash = motes(sc, C(190, 186, 186), 26)
		ash.EmissionDirection = Enum.NormalId.Bottom
		ash.Parent.CFrame = sc.cf(0, 22, -4)
		decor(sc, { { "ColumnBroken", -18, -8, 1.7, 10, { all = C(70, 64, 64) } }, { "ColumnBroken", 19, -10, 1.9, -20, { all = C(70, 64, 64) } }, { "RuinBlock_1", 14, -3, 1.6, 40, { all = C(70, 64, 64) } } }, 6.6)
		local GZ, S = -10, 1.0
		local anchors: { Vector3 } = {}
		for _, sx in { -3.2, 3.2 } do
			for k = 0, 3 do
				table.insert(anchors, V(sx, 1 + k * 2, 0))
			end
		end
		for _, ty in { 9, 11.5 } do
			for _, tx in { -2.6, 0, 2.6 } do
				table.insert(anchors, V(tx, ty, 0))
			end
		end
		for _, a in { V(-6, 10.5, 0), V(-6.6, 7.5, 0), V(6, 10.5, 0), V(6.6, 7.5, 0), V(-4.6, 13, 0), V(4.6, 13, 0), V(0, 14, 0), V(0, 16, 0) } do
			table.insert(anchors, a)
		end
		local N = #anchors
		local clumps = {}
		for i = 1, N do
			local p = sc.prop("AshClump_" .. (i % 2 + 1))
			p:alpha(1)
			local side = if i % 2 == 0 then 1 else -1
			clumps[i] = { p = p, t0 = 0.25 + i * 0.085, from = V(side * (24 + rnd(i) * 6), 1, 6 - rnd(i, 1) * 12), s = 1.5 + rnd(i, 2) * 0.7, to = anchors[i] + V(0, 0, GZ) }
		end
		local FUSE, MELT = 2.6, 4.7
		local giant = sc.prop("AshGiant")
		local COLD = C(60, 30, 20)
		giant:tint(COLD, "embers")
		giant:alpha(1)
		local glow = sc.light(V(0, 11, GZ + 5), EMBER, 44, 0)
		local embers = sc.sparks(V(0, 8, GZ), EMBER, 0, 16, 0.5, 0.9, -6)
		embers.Parent.Size = V(8, 14, 4)
		local hopY = E.track({ { 3.0, 0 }, { 3.18, 3, E.outQuad }, { 3.3, 0, E.inQuad } })
		local lean = E.track({ { 3.45, 0 }, { 3.6, 0.3, E.outBack }, { 3.95, 0.3 }, { 4.2, 0, E.inOutSine } })
		local carAng = 0
		sc.every(function(t: number)
			-- les blocs qui roulent et s'empilent
			for i, m in clumps do
				if t < m.t0 then
					continue
				end
				if t < FUSE then
					local k = math.clamp((t - m.t0) / 0.85, 0, 1)
					local roll = math.min(1, k / 0.6)
					local ground = (m.from :: Vector3):Lerp(V(m.to.X, 1, m.to.Z + 1.5), E.outQuad(roll))
					local pos = ground
					if k > 0.6 then
						local u = (k - 0.6) / 0.4
						pos = ground:Lerp(m.to, E.outCubic(u)) + V(0, 2.5 * math.sin(math.pi * u), 0)
					end
					m.p:alpha(0)
					m.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(0, 0, -t * 7 * (if m.from.X > 0 then -1 else 1) * (1 - k)), m.s * (1 + 0.15 * sc.hop(t, m.t0 + 0.85, 0.2, 1)))
				elseif t < MELT + 0.1 then
					m.p:alpha(1)
				else
					-- la tornade
					local k = math.clamp((t - MELT) / 1.9, 0, 1)
					local out = sc.smooth(5.9, 6.6, t)
					local a = i * 2.4 + (t - MELT) * (5 + 6 * k)
					local r = (5.5 - 3.6 * sc.smooth(MELT, 5.8, t)) * (0.4 + 0.6 * i / N) + 16 * out
					local h = (i / N) * 15 + 5 * k + 9 * out
					m.p:alpha(sc.smooth(MELT + 0.1, MELT + 0.4, t) * 0 + out)
					m.p:place(sc.cf(math.cos(a) * r, h, GZ + math.sin(a) * r * 0.7) * CFrame.Angles(a, a * 0.7, 0), m.s * (1 - 0.5 * k) * (1 - out))
				end
			end
			-- le géant
			local alive = t >= FUSE and t < 5.5
			if not alive then
				giant:alpha(1)
			else
				local melt = sc.smooth(MELT, 5.45, t)
				giant:alpha(melt)
				local hot = sc.smooth(FUSE, 3.0, t)
				giant:tint(COLD:Lerp(EMBER, hot):Lerp(C(255, 220, 150), 0.6 * sc.hop(t, 3.6, 0.5, 1)), "embers")
				local twist = carAng * 0.25 * (1 - melt) + melt * melt * 9
				local pop = 1 + 0.12 * sc.hop(t, FUSE, 0.3, 1)
				giant:place(sc.cf(0, hopY(t), GZ) * FACE * CFrame.Angles(0, twist, 0) * CFrame.Angles(-lean(t), 0, 0), V(S * pop * (1 - 0.6 * melt), S * pop * (1 + 0.35 * melt), S * pop * (1 - 0.6 * melt)))
			end
			glow.Brightness = if alive then 2.6 * sc.smooth(FUSE, 3.0, t) * (1 - sc.smooth(MELT, 5.4, t)) + 3 * sc.hop(t, 3.6, 0.5, 1) else 0
			sc.rate(embers, if t > MELT and t < 6.2 then 70 elseif alive then 14 else 0)
		end)
		-- la voiture
		local dodge = E.track({ { 0.4, 0 }, { 0.7, 1.6, E.outCubic }, { 1.1, -1.4, E.inOutSine }, { 1.6, 1.0, E.inOutSine }, { 2.1, 0, E.inOutSine } })
		local look = E.track({ { 0.4, 0 }, { 0.8, 0.4, E.inOutSine }, { 1.3, -0.5, E.inOutSine }, { 2.0, 0, E.inOutSine }, { 2.4, 0 }, { 2.8, sc.near(0, sc.heading(0, -1)), E.inOutSine } })
		local pushed = E.track({ { 3.3, 0 }, { 3.5, 2.4, E.outCubic }, { 3.95, 3.2, E.linear } })
		local lap: { any } = { { 3.95, 0, 3.2 }, { 4.1, 3, -1 } }
		for k = 0, 8 do
			local a = -math.pi / 2 + math.pi + k / 8 * TAU
			table.insert(lap, { 4.22 + 0.62 * k / 8, 0 + 6.5 * math.sin(a + math.pi), GZ + 6.5 * math.cos(a + math.pi) * -1 })
		end
		table.insert(lap, { 4.98, -2, -1 })
		table.insert(lap, { 5.15, -0.4, 0.4 })
		sc.drive(sc.path(lap), 3.95, 5.15, { bank = 0.045 })
		sc.home(5.15, 5.5)
		sc.every(function(t: number)
			if t < 3.3 then
				car.x = dodge(t)
				car.yaw = look(t)
			elseif t < 3.95 then
				car.z = pushed(t)
			end
			carAng = math.atan2(car.x, car.z - GZ)
			local kflip = math.clamp((t - 3.3) / 0.55, 0, 1)
			car.dpitch = (if kflip > 0 and kflip < 1 then TAU * E.outQuad(kflip) else 0)
			local roar = sc.smooth(3.5, 3.6, t) * (1 - sc.smooth(3.9, 4.0, t))
			local wind = sc.smooth(MELT + 0.3, 5.2, t) * (1 - sc.smooth(6.0, 6.5, t))
			car.droll = math.sin(t * 44) * 0.03 * roar + math.sin(t * 5) * 0.07 * wind
			car.dyaw = math.sin(t * 3.3) * 0.16 * wind
			car.dz = -1.2 * wind * (0.6 + 0.4 * math.sin(t * 4))
			car.dy = sc.hop(t, 0.62, 0.3, 1.5) + sc.hop(t, 1.5, 0.26, 1.0) + sc.hop(t, 3.3, 0.55, 4) + sc.bounce(t, 3.85, 0.4, 17, 5)
		end)
		sc.on(0.2, function()
			sc.sfx("low", 0.5, 0.7, 2.2)
			sc.sfx("riserLong", 0.4, 0.6, 2.3)
		end)
		for i = 1, 6 do
			sc.on(0.9 + i * 0.28, function()
				sc.sfx("clack", 0.35, 0.5 + i * 0.07, 0.3)
				sc.dust(V((i % 2 * 2 - 1) * 3, 1 + i * 1.5, GZ + 1), C(90, 84, 84), 8, 7, 2.4, 0.5)
			end)
		end
		sc.on(FUSE, function()
			sc.sfx("boom", 0.6, 0.6, 1.0)
			sc.sfx("bighit", 0.55, 0.6, 0.9)
			sc.flash(C(255, 150, 70), 0.45, 0.35)
			sc.shake(2.0)
			sc.dust(V(0, 8, GZ + 2), C(90, 84, 84), 40, 22, 5, 1.0)
			sc.sparks(V(0, 10, GZ + 3), EMBER, 60, 28, 0.6, 0.8, 10)
		end)
		sc.on(3.3, function()
			sc.sfx("boom", 0.65, 0.5, 1.0)
			sc.shake(2.6)
			sc.ring(V(0, 0.1, GZ + 3), EMBER, 3, 30, 0.6, 4)
			sc.dust(V(-4, 0.3, GZ + 3), C(90, 84, 84), 24, 18, 4, 0.8)
			sc.dust(V(4, 0.3, GZ + 3), C(90, 84, 84), 24, 18, 4, 0.8)
		end)
		sc.on(3.55, function()
			sc.sfx("thunder", 0.55, 0.6, 1.2)
			sc.sfx("low", 0.6, 0.5, 0.9)
			sc.shake(1.8)
			sc.sparks(V(0, 14, GZ + 4), EMBER, 60, 34, 0.6, 0.7, 4)
		end)
		sc.on(3.85, function()
			sc.dust(V(0, 0.3, 3), C(90, 84, 84), 14, 10, 2.6, 0.5)
			sc.sfx("low", 0.4, 1.1, 0.4)
		end)
		sc.on(3.95, function()
			sc.sfx("zip", 0.45, 0.9, 0.7)
			sc.sfx("powered", 0.4, 0.9, 1.0)
		end)
		sc.on(MELT, function()
			sc.sfx("whoosh", 0.6, 0.5, 1.8)
			sc.sfx("suck", 0.45, 0.6, 1.5)
		end)
		sc.on(5.9, function()
			sc.sfx("boom", 0.5, 1.0, 0.8)
			sc.sfx("shimmer", 0.4, 0.8, 1.0)
			sc.flash(C(255, 170, 90), 0.4, 0.4)
			sc.ring(V(0, 0.1, GZ), EMBER, 3, 34, 0.7, 4)
			sc.sparks(V(0, 12, GZ), EMBER, 90, 40, 0.6, 0.9, 10)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.2, V(0, 4, 27), E.inOutSine }, { 2.6, V(0, 5, 31), E.inOutSine }, { 3.3, V(0, 4, 30) }, { 3.6, V(0, 3, 28), E.inOutSine }, { 4.6, V(0, 5.4, 31), E.inOutSine }, { 5.9, V(0, 5.4, 31) }, { 6.7, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 1.2, V(0, 4, -4) }, { 2.6, V(0, 9.4, -7) }, { 3.6, V(0, 9, -6) }, { 4.6, V(0, 9.4, -7) }, { 5.9, V(0, 10.5, -7) }, { 6.7, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.2, 54 }, { 2.6, 60 }, { 5.9, 60 }, { 6.7, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Chronos Relic (Divin) : il part trop vite, percute une colonne qui s'effondre en blocs, part en
-- tête-à-queue… et le temps se fige. Un cadran d'or s'assemble dans le ciel, ses aiguilles repartent
-- à l'envers : les blocs remontent, la colonne se redresse, il refait son trajet en marche arrière,
-- suivi de ses images bleues. Le temps reprend ; il refait la course en maître, escorté de ses
-- reflets d'or, saute au travers du cadran, qui se brise en éclats tournant autour de lui.
Z.chronos_relic = {
	ground = STONEG,
	sky = TIME,
	needs = { "DialShard", "HandLong", "HandShort", "Gear_1", "Gear_2", "Hourglass", "Column", "RuinBlock_1", "RuinBlock_2", "RuinBlock_3", "Obelisk" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.expose(0)
		motes(sc, C(255, 224, 150), 10)
		decor(sc, { { "Obelisk", -17, -14, 1.7, 0 }, { "Obelisk", 17, -14, 1.7, 0 } }, 7.3)
		-- l'horloge du monde
		local function tau(t: number): number
			if t <= 2.3 then
				return t
			elseif t <= 3.0 then
				return 2.3 + 0.02 * (t - 2.3) / 0.7
			elseif t <= 5.0 then
				return sc.lerp(2.32, 0.5, E.inOutSine((t - 3.0) / 2.0))
			end
			return 0.5
		end
		-- le trajet raté : table des poses en fonction du temps du monde
		local road = sc.path({ { 0.5, 0, 0 }, { 0.8, 6, 0.5 }, { 1.1, 9, -5 }, { 1.35, 3.5, -9 }, { 1.55, -2.6, -8.6 }, { 1.9, -8, -5.5 }, { 2.3, -10.5, -2.5 } })
		local STEP = 0.02
		local poses: { any } = {}
		do
			local yaw = 0
			local w = 0.5
			while w <= 2.34 do
				local x, _, z = road(w)
				local x2, _, z2 = road(w + 0.03)
				if math.abs(x2 - x) + math.abs(z2 - z) > 0.004 then
					yaw = sc.near(yaw, sc.heading(x2 - x, z2 - z))
				end
				local spin = if w > 1.55 then TAU * 2 * E.outCubic(math.min(1, (w - 1.55) / 0.75)) else 0
				table.insert(poses, { x, z, yaw * sc.smooth(0.5, 0.62, w) + spin })
				w += STEP
			end
		end
		local function poseAt(w: number): (number, number, number)
			local f = math.clamp((w - 0.5) / STEP, 0, #poses - 1.001)
			local i = math.floor(f)
			local u = f - i
			local a, b = poses[i + 1], poses[i + 2]
			return a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
		end
		-- la colonne et ses blocs
		local CX, CZ = -4.6, -10.4
		local column = sc.prop("Column")
		sc.grow(column, sc.cf(CX, 0, CZ), 1, 0.05, 0.35)
		local blocks = {}
		for i = 1, 5 do
			local p = sc.prop("RuinBlock_" .. ((i - 1) % 3 + 1))
			p:alpha(1)
			local vy = 9 + i * 2
			blocks[i] = { p = p, p0 = V(CX - 1.2 - i * 1.5, 0.8, CZ), v = V(-3 - i, vy, (i - 3) * 2.6), land = (vy + math.sqrt(vy * vy + 16)) / 40 }
		end
		-- le cadran
		local DC, DS = V(0, 11.5, -14), 1.9
		local shards = {}
		for i = 1, 6 do
			local p = sc.prop("DialShard")
			p:alpha(1)
			shards[i] = { p = p, a = (i - 1) * TAU / 6, from = V((rnd(i) - 0.5) * 30, -7, -6 - rnd(i, 1) * 10), t0 = 2.32 + i * 0.07 }
		end
		local long, short = sc.prop("HandLong"), sc.prop("HandShort")
		long:alpha(1)
		short:alpha(1)
		local gears = {}
		for i, g in { { "Gear_1", -13, 6, 2.6, 1 }, { "Gear_2", -10.2, 9.4, 2.6, -1.5 }, { "Gear_1", 13, 7, 2.2, -1 }, { "Gear_2", 10.6, 4.4, 2.4, 1.5 } } do
			local p = sc.prop(g[1])
			p:alpha(1)
			gears[i] = { p = p, x = g[2], y = g[3], s = g[4], w = g[5] }
		end
		local glass = sc.prop("Hourglass")
		glass:alpha(1)
		local blue = { sc.ghost(C(90, 170, 255), Enum.Material.Neon, 1), sc.ghost(C(90, 170, 255), Enum.Material.Neon, 1), sc.ghost(C(90, 170, 255), Enum.Material.Neon, 1) }
		local gold = { sc.ghost(C(255, 200, 80), Enum.Material.Neon, 1), sc.ghost(C(255, 200, 80), Enum.Material.Neon, 1), sc.ghost(C(255, 200, 80), Enum.Material.Neon, 1) }
		local history: { any } = {}
		local dialLight = sc.light(DC + V(0, 0, 4), C(255, 210, 120), 46, 0)
		local BREAK = 6.38
		sc.every(function(t: number)
			local w = tau(t)
			local clock = if t < 5 then w else 0.5 + (t - 5)
			local frozen = sc.smooth(2.3, 2.4, t) * (1 - sc.smooth(4.95, 5.1, t))
			local amb = C(170, 156, 150):Lerp(C(96, 116, 176), frozen)
			sc.mood({ ambient = amb, outdoor = amb, ccTint = C(255, 244, 230):Lerp(C(190, 214, 255), frozen) })
			-- colonne : debout, qui bascule, ou en morceaux
			local broken = w >= 2.05
			if t > 0.4 and t < 7.3 then
				column:alpha(if broken then 1 else 0)
				local ang = math.pi / 2 * E.inQuad(math.clamp((w - 1.55) / 0.5, 0, 1))
				column:place(sc.cf(CX, 0, CZ) * CFrame.Angles(0, 0, ang), 1)
			end
			for i, b in blocks do
				if not broken then
					b.p:alpha(1)
				else
					local u = math.min(w - 2.05, b.land)
					local pos = b.p0 + b.v * u - V(0, 20 * u * u, 0)
					b.p:alpha(0)
					b.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(u * 3 * i, u * 2, i), 1.5)
				end
			end
			-- cadran
			local whole = t < BREAK
			local cpos = V(car.x, car.y + 2, car.z)
			for i, m in shards do
				if t < m.t0 or t > 7.35 then
					m.p:alpha(1)
					continue
				end
				m.p:alpha(0)
				if whole then
					local k = E.outBack(math.clamp((t - m.t0) / 0.45, 0, 1))
					local pos = (m.from :: Vector3):Lerp(DC, k)
					m.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(0, 0, m.a + (1 - k) * 3), DS * (0.4 + 0.6 * k))
				else
					local k = math.clamp((t - BREAK) / 0.95, 0, 1)
					local oa = m.a + (t - BREAK) * 7
					local orbit = cpos + V(math.cos(oa) * 7 * (1 - k * 0.85), 1 + math.sin(oa * 1.7) * 2 * (1 - k), math.sin(oa) * 6 * (1 - k * 0.85))
					local burst = DC + V(math.cos(m.a + math.pi / 2) * 9, math.sin(m.a + math.pi / 2) * 6, 3)
					local pos = burst:Lerp(orbit, E.outCubic(math.min(1, k * 2.2)))
					if k < 0.2 then
						pos = DC:Lerp(burst, k / 0.2)
					end
					m.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(oa, oa * 0.6, m.a), DS * (0.55 - 0.5 * k))
				end
			end
			local hv = sc.smooth(2.85, 3.0, t) * (1 - sc.smooth(BREAK, BREAK + 0.15, t))
			long:alpha(1 - hv)
			short:alpha(1 - hv)
			long:place(sc.cf(DC.X, DC.Y, DC.Z + 0.5) * CFrame.Angles(0, 0, -6 * clock), DS)
			short:place(sc.cf(DC.X, DC.Y, DC.Z + 0.7) * CFrame.Angles(0, 0, -0.8 * clock), DS)
			dialLight.Brightness = 2.4 * hv + 4 * sc.hop(t, BREAK, 0.4, 1)
			local gv = sc.smooth(2.5, 2.9, t) * (1 - sc.smooth(7.0, 7.4, t))
			for _, g in gears do
				g.p:alpha(if gv <= 0.01 then 1 else 0)
				g.p:place(sc.cf(g.x, g.y, -15) * CFrame.Angles(0, 0, 3 * clock * g.w), g.s * gv)
			end
			glass:alpha(if gv <= 0.01 then 1 else 0)
			glass:place(sc.cf(0, DC.Y - 0.2, DC.Z + 1) * CFrame.Angles(0, 0, math.pi * E.inOutSine(math.clamp((t - 3.0) / 0.6, 0, 1)) + math.pi * E.inOutSine(math.clamp((t - 5.0) / 0.4, 0, 1))), 1.5 * gv * (1 - sc.smooth(BREAK - 0.2, BREAK, t)))
			-- la voiture sur l'horloge du monde
			if t >= 0.5 and t < 5.3 then
				local x, z, yaw = poseAt(w)
				car.x, car.z, car.yaw = x, z, yaw
				car.y, car.pitch = 0, 0
				car.roll = 0.14 * sc.smooth(1.55, 1.7, w) * (1 - sc.smooth(2.1, 2.3, w))
				car.dy = sc.hop(w, 1.55, 0.3, 0.9)
			end
			-- images bleues pendant le retour
			for i, g in blue do
				if t > 3.05 and t < 4.95 then
					local x, z, yaw = poseAt(math.min(2.32, w + i * 0.1))
					sc.poseGhost(g, x, 0, z, yaw)
					sc.ghostAlpha(g, 0.5 + i * 0.13)
				else
					sc.ghostAlpha(g, 1)
				end
			end
			-- reflets d'or pendant la course parfaite
			table.insert(history, { t, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.pitch + car.dpitch, car.roll + car.droll })
			while #history > 2 and history[2][1] < t - 0.4 do
				table.remove(history, 1)
			end
			for i, g in gold do
				local want = t - i * 0.08
				local h = history[1]
				for _, e in history do
					if e[1] <= want then
						h = e
					end
				end
				if t > 5.4 and t < 7.0 then
					sc.poseGhost(g, h[2], h[3], h[4], h[5], h[6], h[7])
					sc.ghostAlpha(g, 0.55 + i * 0.12)
				else
					sc.ghostAlpha(g, 1)
				end
			end
		end)
		-- la course parfaite
		local master = sc.path({ { 5.3, 0, 0, 0 }, { 5.55, 6, 0.5, 0 }, { 5.8, 10, -6, 0 }, { 6.02, 6, -15, 0 }, { 6.2, 0, -19, 0 }, { 6.3, 0, -17, 5 }, { 6.38, 0, -14, 10.5 }, { 6.62, 0, -5, 7 }, { 6.86, 0, 1.6, 0 }, { 7.0, 0.3, 1.2, 0 }, { 7.12, 0, 0.2, 0 } })
		sc.drive(master, 5.3, 7.12, { bank = 0.04, pitch = 0.7 })
		sc.home(7.12, 7.4)
		sc.every(function(t: number)
			if t >= 5.3 then
				car.dy = sc.bounce(t, 6.86, 0.5, 16, 5)
			end
		end)
		sc.on(0.5, function()
			sc.sfx("zip", 0.5, 1.0, 0.8)
			sc.sfx("powered", 0.4, 1.1, 1.0)
		end)
		sc.on(1.55, function()
			sc.sfx("boom", 0.55, 1.0, 0.7)
			sc.sfx("clack", 0.6, 0.6, 0.4)
			sc.shake(1.8)
			sc.dust(V(CX, 1, CZ), C(170, 160, 150), 20, 14, 3, 0.6)
		end)
		sc.on(2.05, function()
			sc.sfx("boom", 0.5, 0.7, 0.6)
			sc.dust(V(CX - 5, 0.5, CZ), C(170, 160, 150), 20, 14, 3.4, 0.25)
			sc.shake(1.4)
		end)
		sc.on(2.3, function()
			sc.sfx("suck", 0.5, 0.6, 0.8)
			sc.sfx("sub", 0.5, 0.8, 0.8)
			sc.flash(C(120, 170, 255), 0.4, 0.4)
		end)
		sc.on(2.4, function()
			sc.sfx("chimes", 0.45, 0.7, 1.0)
			sc.sfx("choir", 0.4, 0.8, 2.6)
		end)
		sc.on(3.0, function()
			sc.sfx("riserLong", 0.5, 1.3, 2.0)
			sc.sfx("tick", 0.5, 0.8, 0.3)
		end)
		for i = 1, 9 do
			sc.on(3.0 + i * 0.2, function()
				sc.sfx("tick", 0.4, 0.8 + i * 0.06, 0.15)
			end)
		end
		sc.on(5.0, function()
			sc.sfx("bighit", 0.6, 1.0, 0.9)
			sc.sfx("triumph", 0.5, 1.0, 1.6)
			sc.flash(C(255, 226, 150), 0.6, 0.4)
			sc.ring(V(0, 0.1, 0), GOLD, 2, 30, 0.6, 4)
			sc.shake(1.6)
		end)
		sc.on(5.3, function()
			sc.sfx("zip", 0.5, 1.1, 0.8)
			sc.sfx("angels", 0.4, 1.0, 2.0)
		end)
		sc.on(BREAK, function()
			sc.sfx("boom", 0.65, 1.1, 1.0)
			sc.sfx("chimes", 0.5, 1.2, 1.0)
			sc.sfx("sparkle", 0.45, 1.0, 1.2)
			sc.flash(C(255, 236, 170), 0.6, 0.4)
			sc.shake(2.2)
			sc.sparks(DC, PALEGOLD, 110, 40, 0.7, 0.9, 10)
			sc.sparks(DC, TURQ, 40, 30, 0.5, 0.7, 10)
		end)
		sc.on(6.86, function()
			sc.dust(V(0, 0.3, 1.6), C(190, 180, 170), 22, 14, 3, 0.6)
			sc.ring(V(0, 0.1, 1.6), GOLD, 2, 22, 0.55, 3)
			sc.sfx("low", 0.5, 1.0, 0.5)
			sc.shake(1.4)
		end)
		sc.on(7.3, function()
			sc.sfx("ding", 0.45, 1.3, 0.6)
			sc.sparks(V(0, 2, 0), PALEGOLD, 50, 22, 0.5, 0.7, 8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(1, 4.4, 26), E.inOutSine }, { 2.3, V(-3, 4.4, 27), E.inOutSine }, { 3.0, V(0, 4, 30), E.inOutSine }, { 5.0, V(0, 4.4, 30) }, { 5.9, V(2, 4.6, 29), E.inOutSine }, { 6.38, V(0, 4, 28), E.inOutSine }, { 6.86, V(0, 3, 25), E.inOutSine }, { 7.5, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(2, 2.4, -3) }, { 2.3, V(-5, 3, -5) }, { 3.0, V(0, 8.6, -8) }, { 5.0, V(0, 8, -7) }, { 5.9, V(2, 6, -6) }, { 6.38, V(0, 9, -8) }, { 6.86, V(0, 3, 0) }, { 7.5, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 54 }, { 2.3, 54 }, { 3.0, 60 }, { 5.0, 60 }, { 6.38, 60 }, { 6.86, 54 }, { 7.5, 42 } }
		)
	end,
}

return Z
