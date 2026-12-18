--!strict
-- Scènes signature de la zone 7, Nuit étoilée : une mise en scène par voiture.
-- Accessoires Blender : blender/scenekit_z7.py. Moteur et repère : voir Signature/init.luau.
-- Durées : Peu commun 3,4 s, Rare 4,0 s, Épique 4,8 s, Légendaire 5,6 s, Mythique 6,4 s,
-- Secret 7,2 s, Divin 8,0 s.
-- Les figures du kit regardent vers -Z : on les tourne de 180° (FACE) pour qu'elles regardent la caméra.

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

local SILVER = C(220, 230, 255)
local CYAN = C(90, 216, 255)
local PINK = C(255, 116, 204)
local SUNC = C(255, 158, 36)
local FIRE = C(255, 92, 26)
local MOONG = { color = C(104, 108, 128), mat = Enum.Material.Slate }
local DEEPG = { color = C(74, 68, 108), mat = Enum.Material.Slate }
local HOTG = { color = C(120, 84, 70), mat = Enum.Material.Slate }
local SPACE = { C(4, 5, 20), C(16, 18, 56), C(60, 44, 110) }
local DEEP = { C(2, 2, 10), C(10, 8, 34), C(40, 22, 78) }
local NEBSKY = { C(10, 6, 34), C(60, 24, 96), C(196, 80, 150) }
local SUNSKY = { C(20, 8, 10), C(110, 36, 16), C(250, 150, 50) }

local function spaceMood(sc: any)
	sc.mood({ ambient = C(120, 124, 170), outdoor = C(120, 124, 170), ccTint = C(232, 236, 255) })
	sc.expose(0)
end
-- ciel d'étoiles : n étoiles au fond qui scintillent ; elles s'éteignent à out
local function stars(sc: any, n: number, out: number, color: Color3?): { any }
	local list = {}
	for i = 1, n do
		local p = sc.prop("StarNode")
		if color then
			p:tint(color)
		end
		p:alpha(1)
		list[i] = { p, sc.cf((rnd(i, 1) - 0.5) * 76, 6 + rnd(i, 2) * 24, -24 - rnd(i, 3) * 5), 0.3 + rnd(i, 4) * 0.55, rnd(i, 5) * TAU }
	end
	sc.every(function(t: number)
		local on = sc.smooth(0.05, 0.5, t) * (1 - sc.smooth(out, out + 0.3, t))
		for i, s in list do
			local tw = 0.7 + 0.3 * math.sin(t * (3 + i % 4) + s[4])
			s[1]:place(s[2], s[3] * tw * (0.2 + 0.8 * on))
			s[1]:alpha(1 - on)
		end
	end)
	return list
end
-- pose un objet qui file : il regarde là où il va (la traîne du kit part vers l'arrière)
local function flying(sc: any, p: Vector3, d: Vector3): CFrame
	if d.Magnitude < 0.001 then
		d = V(0, 0, -1)
	end
	local up = if math.abs(d.Unit.Y) > 0.97 then V(1, 0, 0) else V(0, 1, 0)
	return CFrame.lookAt(sc.pos(p.X, p.Y, p.Z), sc.pos(p.X + d.X, p.Y + d.Y, p.Z + d.Z), up)
end

local Z: { [string]: any } = {}

---------------------------------------------------------------------------------------------------
-- Moonbeam Buggy (Peu commun) : la lune se lève derrière les rochers et braque sur lui un rayon
-- pâle. Il file en zigzag pour lui échapper ; le rayon le poursuit avec un temps de retard, cinq
-- petites étoiles dansent dans la lumière. Il revient au centre, le rayon le rattrape : petit saut
-- de joie, la lune se couche.
Z.moonbeam_buggy = {
	ground = MOONG,
	sky = SPACE,
	needs = { "Moon", "LightCone", "Star", "StarNode", "MoonRock1", "MoonRock2", "MoonRock3", "Ring" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		spaceMood(sc)
		stars(sc, 18, 2.7)
		decor(sc, { { "MoonRock1", -15, -9, 1.8, 0 }, { "MoonRock2", 13, -11, 2.4, 40 }, { "MoonRock3", 7, -16, 1.6, 0 } }, 2.75)
		local moon = sc.prop("Moon")
		local MX, MZ = -9, -21
		local moonY = E.track({ { 0, -5 }, { 0.7, 15, E.outCubic }, { 2.6, 15 }, { 2.98, -5, E.inCubic } })
		local beam = sc.prop("LightCone")
		beam:tint(C(214, 226, 255))
		beam:set({ Transparency = 0.68 })
		local spot = sc.prop("Ring")
		spot:tint(C(226, 234, 255))
		local glow = sc.light(V(0, 3, 0), C(200, 214, 255), 16, 0)
		local px, pz = -7, -7
		local run = sc.path({ { 0.8, 0, 0 }, { 1.1, 4.5, 1.5 }, { 1.4, 6.5, -1.5 }, { 1.75, 2, -4 }, { 2.1, -4.5, -2.5 }, { 2.4, -5, 1.5 }, { 2.7, -1.5, 1.5 }, { 2.9, 0, 0 } })
		sc.drive(run, 0.8, 2.9, { bank = 0.05 })
		sc.home(2.9, 3.08)
		local pets = {}
		for i = 1, 5 do
			pets[i] = sc.prop("Star")
			pets[i]:tint(C(255, 240, 170))
		end
		sc.every(function(t: number, dt: number)
			local my = moonY(t)
			moon:place(sc.cf(MX, my, MZ) * CFrame.Angles(0, t * 0.25, 0.2), 1.5)
			local on = sc.smooth(0.5, 0.8, t) * (1 - sc.smooth(2.6, 2.8, t))
			local k = math.min(1, dt * (if t < 0.8 then 3 elseif t > 2.7 then 12 else 5))
			px += (car.x - px) * k
			pz += (car.z - pz) * k
			local from, to = sc.pos(MX, my, MZ), sc.pos(px, 0, pz)
			beam:place(CFrame.lookAt(from, to) * CFrame.Angles(-math.pi / 2, 0, 0), V(4.4, (to - from).Magnitude, 4.4))
			beam:alpha(1 - on)
			spot:place(sc.cf(px, 0.12, pz), 4.3)
			spot:alpha(1 - on)
			glow.Parent.CFrame = sc.cf(px, 3, pz)
			glow.Brightness = 1.8 * on
			for i, p in pets do
				local a = t * 2.6 + i * TAU / 5
				local r = 3.3 + 0.5 * math.sin(t * 3 + i)
				p:place(sc.cf(px + r * math.cos(a), 1.6 + 0.8 * math.sin(t * 4 + i * 1.7), pz + r * math.sin(a)) * CFrame.Angles(0, 0, t * 2 + i), 0.02 + 0.5 * on)
				p:alpha(1 - on)
			end
			car.dy = sc.hop(t, 0.62, 0.2, 0.6) + sc.hop(t, 2.94, 0.26, 1.1) + sc.bounce(t, 3.2, 0.12, 20)
			car.dpitch = 0.12 * sc.hop(t, 2.94, 0.26, 1)
		end)
		sc.on(0.5, function()
			sc.sfx("shimmer", 0.5, 1.0, 1.4)
		end)
		sc.on(0.8, function()
			sc.sfx("zip", 0.4, 1.1, 0.6)
			sc.dust(V(0, 0.3, 0), C(170, 174, 196), 10, 6, 2, 0.5)
		end)
		sc.on(2.94, function()
			sc.sfx("chime", 0.5, 1.2, 1.0)
			sc.sparks(V(0, 2, 0), C(230, 236, 255), 18, 9, 0.35, 0.6, 6)
			sc.ring(V(0, 0.12, 0), C(220, 230, 255), 1, 10, 0.45, 2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(2, 4.4, 26), E.inOutSine }, { 2.6, V(-1, 4.6, 27), E.inOutSine }, { 3.1, V(0, 3.6, 22), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.7, V(-2, 5, -4) }, { 2.6, V(-1, 4.4, -3) }, { 3.1, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.7, 56 }, { 2.6, 56 }, { 3.1, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Night Owl (Peu commun) : le noir tombe ; deux yeux d'or s'allument sur une branche. La chouette
-- se dessine, déploie ses ailes et plonge en silence : il s'aplatit quand elle le rase, elle vire
-- et se pose sur son toit (la suspension s'écrase). Elle fait un tour complet de la tête, hulule,
-- puis s'envole dans la nuit.
Z.night_owl = {
	ground = DEEPG,
	sky = DEEP,
	needs = { "Owl", "OwlWing", "Branch", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(92, 92, 140), outdoor = C(92, 92, 140), ccTint = C(224, 228, 255) })
		sc.expose(-0.15)
		stars(sc, 14, 2.7)
		local _, _, H = carSize(sc)
		local S = 1.0
		local PX, PY, PZ = -9, 6.6, -6
		local branch = sc.prop("Branch")
		branch:tint(C(112, 92, 132))
		sc.grow(branch, sc.cf(PX - 8, PY - 0.5, PZ) * CFrame.Angles(0, 0, 0.06), 2.6, 0.02, 0.3)
		sc.shrink(branch, 2.8, 0.2)
		local owl = sc.prop("Owl")
		local wingL, wingR = sc.prop("OwlWing"), sc.prop("OwlWing")
		local BODY, FACEC = C(126, 104, 176), C(206, 196, 240)
		local eye = sc.light(V(PX, PY + 4, PZ + 1), C(255, 200, 80), 9, 0)
		local T0, T1, T2 = 1.05, 1.98, 2.62
		local roof = V(0, H * 0.84, 0.2)
		local fly = spline({ { T0, V(PX, PY, PZ) }, { 1.28, V(-5, 7.4, -2) }, { 1.5, V(1.5, H + 2, 3.5) }, { 1.7, V(6, 5, -0.5) }, { 1.86, V(2.6, H + 1.4, -1.2) }, { T1, roof } })
		local away = spline({ { T2, roof }, { 2.78, V(3, H + 4, -3) }, { 3.0, V(13, 15, -12) } })
		local fold = E.track({ { 0.8, 1.2 }, { T0, 0, E.outBack }, { T1 - 0.05, 0 }, { T1 + 0.2, 1.2, E.inOutSine }, { T2 - 0.12, 1.2 }, { T2, 0, E.outBack } })
		local gpos = V(PX, PY, PZ)
		sc.every(function(t: number, dt: number)
			local seen = sc.smooth(0.55, 0.85, t)
			local gone = sc.smooth(2.86, 3.0, t)
			owl:set({ Transparency = 1 - seen * (1 - gone) }, "body")
			owl:set({ Transparency = 1 - seen * (1 - gone) }, "face")
			owl:set({ Transparency = 1 - seen * (1 - gone) }, "beak")
			owl:set({ Transparency = if t < 0.22 or gone >= 1 then 1 else gone }, "eyes")
			owl:tint(BODY, "body")
			owl:tint(FACEC, "face")
			wingL:tint(BODY)
			wingR:tint(BODY)
			wingL:alpha(1 - seen * (1 - gone))
			wingR:alpha(1 - seen * (1 - gone))
			local body: CFrame
			local flap = 0.0
			if t < T0 then
				body = sc.cf(PX, PY, PZ) * FACE * CFrame.Angles(0, 0, 0.1 * math.sin(t * 5) * sc.smooth(0.2, 0.4, t))
			elseif t < T1 then
				local p = fly(t)
				gpos = p
				local land = sc.smooth(T1 - 0.14, T1, t)
				body = (flying(sc, p, fly(t + 0.03) - p) * CFrame.Angles(-0.5 * (1 - land), 0, 0)):Lerp(CFrame.new(sc.pos(p.X, p.Y, p.Z)) * (sc.cf(0, 0, 0) * FACE).Rotation, land)
				flap = 0.45 * math.sin((t - T0) * 13) + 0.15
			elseif t < T2 then
				local sq = sc.bounce(t, T1, 0.3, 16, 7)
				local turn = E.inOutCubic(math.clamp((t - 2.2) / 0.32, 0, 1)) * TAU
				body = sc.cf(roof.X, roof.Y + car.dy, roof.Z) * FACE * CFrame.Angles(0, turn, 0) * CFrame.new(0, sq * 0.3, 0)
				gpos = roof
			else
				local p = away(t)
				gpos = p
				body = flying(sc, p, away(t + 0.03) - p) * CFrame.Angles(-0.5, 0, 0)
				flap = 0.5 * math.sin((t - T2) * 14) + 0.2
			end
			owl:place(body, S)
			local f = fold(t)
			wingL:place(body * CFrame.new(-1.05 * S, 2.6 * S, 0) * CFrame.Angles(0, f, 0) * CFrame.Angles(0, 0, -flap), S)
			wingR:place(body * CFrame.new(1.05 * S, 2.6 * S, 0) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, -f, 0) * CFrame.Angles(0, 0, -flap), S)
			eye.Parent.CFrame = body * CFrame.new(0, 3.5 * S, -2.2 * S)
			eye.Brightness = (if t > 0.22 then 1.1 else 0) * (1 - gone)
			-- il ne la quitte pas des yeux tant qu'elle est en l'air
			if t > 0.3 and t < 1.9 then
				local target = sc.near(car.yaw, 0.6 * sc.near(0, sc.heading(gpos.X - car.x, gpos.Z - car.z)))
				car.yaw += (target - car.yaw) * math.min(1, dt * 5)
			elseif t >= 1.9 and t < 3.0 then
				car.yaw += (sc.near(car.yaw, 0) - car.yaw) * math.min(1, dt * 5)
			end
			local duck = sc.hop(t, 1.4, 0.3, 1)
			car.dpitch = -0.09 * duck
			car.dy = -0.2 * duck - 0.3 * (sc.smooth(T1 - 0.02, T1 + 0.06, t) - sc.smooth(T2, T2 + 0.1, t)) - sc.bounce(t, T1, 0.2, 18, 7) + sc.hop(t, T2 + 0.05, 0.24, 0.8)
			car.droll = 0.03 * math.sin(t * 34) * sc.smooth(0.24, 0.3, t) * (1 - sc.smooth(0.6, 0.8, t)) + 0.05 * math.sin(t * 40) * sc.hop(t, 2.2, 0.4, 1)
		end)
		sc.on(0.22, function()
			sc.sfx("ding", 0.45, 0.7, 0.8)
		end)
		sc.on(0.9, function()
			sc.sfx("whoosh", 0.3, 0.7, 0.7)
		end)
		sc.on(1.4, function()
			sc.sfx("whoosh", 0.4, 0.9, 0.6)
		end)
		sc.on(T1, function()
			sc.sfx("clack", 0.5, 0.7, 0.4)
			sc.sparks(V(roof.X, roof.Y, roof.Z), C(190, 170, 255), 10, 6, 0.3, 0.5, 8)
		end)
		sc.on(2.3, function()
			sc.sfx("chime", 0.5, 0.6, 0.9)
			sc.ring(V(0, H + 3, 0.3), C(200, 180, 255), 1, 7, 0.4, 1.4)
		end)
		sc.on(T2, function()
			sc.sfx("whoosh", 0.45, 0.8, 0.7)
			sc.sparks(V(roof.X, roof.Y + 1, roof.Z), C(214, 200, 255), 14, 7, 0.3, 0.7, 4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(-1, 4.4, 24), E.inOutSine }, { 1.9, V(1, 6, 25), E.inOutSine }, { 2.6, V(0, 6, 23), E.inOutSine }, { 3.1, V(0, 3.6, 22), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(-5, 6, -4) }, { 1.2, V(-4, 6, -3) }, { 1.9, V(0, 5.6, 0) }, { 2.6, V(0, 5.4, 0) }, { 3.1, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 54 }, { 1.9, 48 }, { 2.6, 46 }, { 3.1, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Comet Dash (Rare) : une comète raye le fond du ciel, revient par la droite et rase le plateau.
-- Il se jette dans sa traîne et la suit à la trace, en glisse dans la poussière de glace, sur deux
-- grandes boucles ; elle remonte en chandelle et éclate en pluie d'étincelles pendant qu'il freine.
Z.comet_dash = {
	ground = MOONG,
	sky = SPACE,
	needs = { "Comet", "StarNode", "MoonRock1", "MoonRock2", "Glint" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		spaceMood(sc)
		stars(sc, 20, 3.3)
		decor(sc, { { "MoonRock2", -16, -11, 2.2, 0 }, { "MoonRock1", 15, -9, 1.7, 30 } }, 3.4)
		local comet = sc.prop("Comet")
		comet:set({ Transparency = 0.5 }, "coma")
		local fly = spline({ { 0.15, V(-36, 21, -24) }, { 0.9, V(32, 15, -23) }, { 1.25, V(26, 7, -6) }, { 1.6, V(9, 2.6, 2.5) }, { 1.95, V(-6, 2.4, 3) }, { 2.3, V(-9.5, 3, -3.5) }, { 2.65, V(-1, 2.6, -7) }, { 3.0, V(8.5, 3.2, -2) }, { 3.2, V(5, 6, 3) }, { 3.42, V(-6, 19, -8) }, { 3.55, V(-10, 26, -12) } })
		local glow = sc.light(V(0, 5, 0), C(150, 220, 255), 22, 0)
		local ice = sc.sparks(V(0, 0, 0), C(180, 232, 255), 0, 4, 0.45, 0.7, 2)
		local wake = sc.dust(V(0, 0.3, 0), C(170, 214, 240), 0, 5, 2.2, 0.5)
		local function chase(t: number): (number, number, number)
			local p = fly(t - 0.2)
			local k = sc.smooth(1.55, 1.95, t)
			return math.clamp(p.X, -9.5, 9.5) * k, 0, math.clamp(p.Z, -7, 4) * k
		end
		sc.drive(chase, 1.55, 3.2, { bank = 0.07, drift = function(_t: number)
			return 0.3
		end })
		sc.home(3.2, 3.58)
		sc.every(function(t: number, dt: number)
			local p = fly(t)
			local show = t > 0.15 and t < 3.52
			comet:place(flying(sc, p, fly(t + 0.03) - p) * CFrame.Angles(0, 0, t * 5), 0.5 + 0.5 * sc.smooth(0.9, 1.4, t))
			comet:alpha(if show then 0 else 1)
			glow.Parent.CFrame = CFrame.new(sc.pos(p.X, p.Y, p.Z))
			glow.Brightness = if show then 2.4 * sc.smooth(1.0, 1.4, t) else 0
			ice.Parent.CFrame = CFrame.new(sc.pos(p.X, p.Y, p.Z))
			sc.rate(ice, if show and t > 1.0 then 70 else 0)
			wake.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(wake, if t > 1.6 and t < 3.25 then 36 else 0)
			if t > 0.3 and t < 1.55 then
				local target = sc.near(car.yaw, sc.heading(p.X - car.x, p.Z - car.z))
				car.yaw += (target - car.yaw) * math.min(1, dt * 5)
			end
			car.dy = sc.hop(t, 1.5, 0.2, 0.7) + sc.hop(t, 2.3, 0.34, 1.6) + sc.bounce(t, 2.64, 0.16, 20) + sc.bounce(t, 3.56, 0.14, 20)
			car.dpitch = 0.2 * sc.hop(t, 2.3, 0.34, 1)
		end)
		sc.on(0.15, function()
			sc.sfx("whoosh", 0.3, 1.3, 0.9)
		end)
		sc.on(1.2, function()
			sc.sfx("riser", 0.4, 1.1, 0.6)
		end)
		sc.on(1.55, function()
			sc.sfx("zip", 0.5, 1.0, 0.7)
			sc.sfx("whoosh", 0.55, 0.9, 0.8)
			sc.shake(0.8)
		end)
		sc.on(2.3, function()
			sc.sfx("whoosh", 0.45, 1.1, 0.7)
		end)
		sc.on(3.2, function()
			sc.sfx("whoosh", 0.5, 1.4, 0.7)
		end)
		sc.on(3.52, function()
			sc.flash(C(190, 230, 255), 0.4, 0.3)
			sc.sfx("sparkle", 0.55, 1.1, 1.2)
			sc.sfx("ding", 0.45, 1.3, 0.8)
			sc.sparks(V(-9, 24, -11), C(200, 236, 255), 40, 20, 0.5, 1.0, 14)
			sc.ring(V(0, 0.12, 0), C(170, 226, 255), 1, 12, 0.5, 2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(0, 3.4, 25), E.inOutSine }, { 1.4, V(3, 4.4, 27), E.inOutSine }, { 3.0, V(-1, 5, 28), E.inOutSine }, { 3.6, V(0, 3.6, 22), E.inOutSine }, { 4.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(0, 8, -8) }, { 1.0, V(6, 7, -8) }, { 1.5, V(2, 2.5, 0) }, { 3.0, V(0, 2.4, -1) }, { 3.35, V(-2, 6, -3) }, { 3.7, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 58 }, { 1.5, 58 }, { 3.0, 60 }, { 3.7, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Lunar Rover (Rare) : la pesanteur lâche. Un cratère se creuse sous ses roues, il décolle au
-- ralenti et fait un salto arrière paresseux ; les rochers se soulèvent et tournent autour de lui,
-- un drapeau se plante, la Terre se lève à l'horizon. Puis tout retombe d'un coup : lui d'abord,
-- les rochers en rafale.
Z.lunar_rover = {
	ground = MOONG,
	sky = SPACE,
	needs = { "LunarCrater", "MoonRock1", "MoonRock2", "MoonRock3", "LunarFlag", "PlanetOcean", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		spaceMood(sc)
		stars(sc, 16, 3.3)
		local earth = sc.prop("PlanetOcean")
		local earthY = E.track({ { 0.2, -4 }, { 2.6, 13, E.outCubic }, { 3.2, 13 }, { 3.55, -4, E.inCubic } })
		local crater = sc.prop("LunarCrater")
		crater:tint(C(96, 100, 120), "rim")
		crater:tint(C(62, 64, 82), "floor")
		crater:tint(C(62, 64, 82), "cracks")
		sc.grow(crater, sc.cf(0, 0, 0), 1.55, 0.6, 0.3, E.outBack)
		sc.shrink(crater, 3.42, 0.16)
		local flag = sc.prop("LunarFlag")
		sc.grow(flag, sc.cf(7, 0, -4.5) * CFrame.Angles(0, 0.4, 0), 1.5, 1.3, 0.3, E.outBack)
		sc.shrink(flag, 3.4, 0.18)
		local names = { "MoonRock1", "MoonRock2", "MoonRock3" }
		local rocks = {}
		for i = 1, 8 do
			local p = sc.prop(names[i % 3 + 1])
			local a0 = i * TAU / 8 + 0.3
			local r = 6 + rnd(i, 1) * 4
			rocks[i] = { p, a0, r, 2 + rnd(i, 2) * 5.5, 0.5 + rnd(i, 3) * 0.7, 0.72 + i * 0.07, 3.02 + i * 0.035 }
			p:place(sc.cf(r * math.cos(a0), 0.2, r * math.sin(a0) * 0.6 - 2), rocks[i][5])
			sc.shrink(p, 3.44, 0.14)
		end
		local carY = E.track({ { 0.6, 0 }, { 1.5, 5.0, E.outQuad }, { 2.5, 5.5, E.inOutSine }, { 3.25, 0, E.inQuad } })
		sc.every(function(t: number)
			earth:place(sc.cf(13, earthY(t), -22) * CFrame.Angles(0.3, t * 0.3, 0), 3.4)
			for i, r in rocks do
				local up = E.outQuad(math.clamp((t - r[6]) / 0.9, 0, 1))
				local down = E.inQuad(math.clamp((t - r[7]) / 0.26, 0, 1))
				local a = r[2] + 0.55 * math.max(0, t - r[6]) * (1 - down)
				local y = 0.2 + r[4] * up * (1 - down) + 0.3 * math.sin(t * 1.6 + i) * up * (1 - down)
				if t < 3.44 then
					r[1]:place(sc.cf(r[3] * math.cos(a), y, r[3] * math.sin(a) * 0.6 - 2) * CFrame.Angles(t * 0.7 * up + i, t * 0.5 * up, 0), r[5])
				end
			end
			car.y = carY(t)
			local float = sc.smooth(0.6, 1.2, t) * (1 - sc.smooth(2.8, 3.25, t))
			if t > 0.8 and t < 2.5 then
				car.pitch = TAU * E.inOutSine((t - 0.8) / 1.7)
			elseif t >= 2.5 then
				car.pitch = 0
			end
			car.yaw = 0.7 * math.sin((t - 0.6) * 1.7) * float
			car.x = 1.6 * math.sin((t - 0.6) * 1.3) * float
			car.droll = 0.12 * math.sin(t * 2.3) * float
			car.dy = sc.bounce(t, 3.25, 0.3, 16, 6) - 0.25 * sc.hop(t, 0.5, 0.12, 1)
		end)
		sc.on(0.6, function()
			sc.sfx("boom", 0.45, 0.7, 0.9)
			sc.sfx("suck", 0.4, 0.6, 1.0)
			sc.shake(1.2)
			sc.dust(V(0, 0.3, 0), C(176, 180, 200), 26, 9, 3.4, 1.2)
			sc.ring(V(0, 0.12, 0), C(200, 206, 230), 2, 13, 0.6, 2.4)
		end)
		sc.on(1.3, function()
			sc.sfx("clack", 0.4, 1.0, 0.4)
		end)
		sc.on(1.5, function()
			sc.sfx("shimmer", 0.4, 0.7, 1.6)
		end)
		for i, r in rocks do
			sc.on(r[7] + 0.26, function()
				if i % 2 == 0 then
					sc.sfx("clack", 0.3, 0.6 + i * 0.04, 0.3)
				end
				sc.dust(V(r[3] * math.cos(r[2] + 1.2), 0.3, r[3] * math.sin(r[2] + 1.2) * 0.6 - 2), C(176, 180, 200), 5, 4, 1.6, 0.5)
			end)
		end
		sc.on(3.25, function()
			sc.sfx("bighit", 0.5, 0.8, 0.8)
			sc.shake(1.6)
			sc.dust(V(0, 0.3, 0), C(176, 180, 200), 22, 12, 3.2, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 3, 24), E.inOutSine }, { 1.6, V(3, 4, 27), E.inOutSine }, { 2.8, V(-2, 5, 28), E.inOutSine }, { 3.3, V(0, 3, 23), E.inOutSine }, { 4.0, V(0, 4, 22), E.inOutSine } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 1.6, 0) }, { 1.6, V(0, 5.5, -1) }, { 2.6, V(0, 6, -1) }, { 3.3, V(0, 1.8, 0) } },
			{ { 0, 42 }, { 0.6, 50 }, { 1.6, 58 }, { 2.8, 58 }, { 3.4, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Eclipse GT (Épique) : un disque noir glisse devant le soleil ; le jour baisse, il se tourne pour
-- regarder. À la totalité la couronne jaillit, l'anneau de diamant s'allume et il n'est plus qu'une
-- silhouette ourlée de blanc qui trace un grand cercle en glisse dans la pénombre. Le diamant
-- éclate, la lumière revient d'un coup : saut, et le disque s'en va.
Z.eclipse_gt = {
	ground = DEEPG,
	sky = { C(12, 14, 44), C(60, 60, 120), C(236, 170, 110) },
	needs = { "Eclipse", "Sun", "StarNode", "Ray" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		local SX, SY, SZ = 0, 13, -24
		local sun = sc.prop("Sun__body")
		sun:tint(C(255, 214, 120))
		local disc = sc.prop("Eclipse__disc")
		local corona = sc.prop("Eclipse__corona")
		local ringp = sc.prop("Eclipse__ring")
		corona:alpha(1)
		ringp:alpha(1)
		local night = stars(sc, 16, 3.7)
		local TOT, END = 1.9, 3.7
		local slide = E.track({ { 0.4, -17 }, { TOT, 0, E.inOutSine }, { END + 0.1, 0 }, { 4.35, 17, E.inSine } })
		local rim = sc.light(V(0, 4, -7), C(255, 244, 220), 20, 0)
		local trail = sc.sparks(V(0, 0.4, 0), C(255, 244, 214), 0, 2, 0.4, 0.7, 0)
		local lap = sc.path({ { 2.2, 0, 0 }, { 2.45, 4, 1.8 }, { 2.75, 5.4, -2.5 }, { 3.05, 0, -5 }, { 3.3, -5.4, -2.5 }, { 3.52, -4, 1.8 }, { 3.72, 0, 1.2 } })
		sc.drive(lap, 2.2, 3.72, { bank = 0.06, drift = function(_t: number)
			return 0.55
		end })
		sc.home(4.0, 4.4)
		sc.every(function(t: number, dt: number)
			local x = slide(t)
			local cover = 1 - math.clamp(math.abs(x) / 9, 0, 1)
			local dark = E.inOutSine(cover) * (1 - sc.smooth(END, END + 0.12, t))
			sc.expose(-1.15 * dark)
			sc.mood({ ambient = C(170, 166, 190):Lerp(C(60, 58, 96), dark), outdoor = C(170, 166, 190):Lerp(C(60, 58, 96), dark), ccTint = C(255, 248, 240) })
			sun:place(sc.cf(SX, SY, SZ), 1.5)
			sun:alpha(if t > 4.4 then 1 else 0)
			disc:place(sc.cf(SX + x, SY, SZ + 5.0), 1.62)
			disc:alpha(if t < 0.4 or t > 4.35 then 1 else 0)
			local tot = sc.smooth(TOT - 0.04, TOT + 0.06, t) * (1 - sc.smooth(END, END + 0.1, t))
			local pop = E.outBack(math.clamp((t - TOT) / 0.4, 0, 1))
			corona:place(sc.cf(SX + x, SY, SZ + 4.8) * CFrame.Angles(0, 0, t * 0.25), 1.62 * (0.7 + 0.3 * pop) * (1 + 0.04 * math.sin(t * 7)))
			corona:alpha(1 - tot)
			ringp:place(sc.cf(SX + x, SY, SZ + 5.2) * CFrame.Angles(0, 0, -0.6 + t * 0.1), 1.62)
			ringp:alpha(1 - math.max(tot * 0.9, sc.hop(t, TOT - 0.2, 0.3, 1), sc.hop(t, END - 0.1, 0.3, 1)))
			for _, s in night do
				s[1]:alpha(1 - dark)
			end
			rim.Brightness = 3.2 * tot
			trail.Parent.CFrame = sc.cf(car.x, 0.4, car.z)
			sc.rate(trail, if t > 2.2 and t < 3.72 then 50 else 0)
			if t > 0.5 and t < 2.2 then
				local target = sc.near(car.yaw, sc.heading(0.4, -1) * sc.smooth(0.5, 1.2, t))
				car.yaw += (target - car.yaw) * math.min(1, dt * 4)
			elseif t > 3.72 and t < 4.0 then
				car.yaw += (sc.near(car.yaw, 0) - car.yaw) * math.min(1, dt * 6)
			end
			car.dy = sc.hop(t, END + 0.02, 0.36, 1.8) + sc.bounce(t, END + 0.38, 0.2, 18)
			car.dpitch = 0.16 * sc.hop(t, END + 0.02, 0.36, 1) - 0.04 * sc.hop(t, TOT, 0.3, 1)
		end)
		sc.on(0.4, function()
			sc.sfx("riserLong", 0.4, 0.8, 1.6)
		end)
		sc.on(TOT, function()
			sc.flash(C(255, 250, 236), 0.35, 0.3)
			sc.sfx("sub", 0.5, 0.8, 1.2)
			sc.sfx("choir", 0.4, 1.0, 1.8)
			sc.shake(1.0)
			sc.ring(V(0, 0.12, 0), C(255, 244, 220), 2, 18, 0.7, 2)
		end)
		sc.on(2.2, function()
			sc.sfx("whoosh", 0.4, 0.8, 0.8)
		end)
		sc.on(END, function()
			sc.flash(C(255, 252, 240), 0.8, 0.45)
			sc.sfx("bighit", 0.55, 1.0, 0.9)
			sc.sfx("chimes", 0.5, 1.0, 1.2)
			sc.sparks(V(1.6, 16.4, -20), C(255, 250, 230), 30, 16, 0.5, 0.8, 4)
			sc.shake(1.4)
		end)
		sc.on(END + 0.4, function()
			sc.dust(V(0, 0.3, 0), C(180, 176, 200), 14, 9, 2.6, 0.6)
			sc.ring(V(0, 0.12, 0), C(255, 236, 190), 1, 13, 0.5, 2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 2.6, 25), E.inOutSine }, { TOT, V(0, 2.2, 28), E.inOutSine }, { 2.8, V(3, 3, 28), E.inOutSine }, { 3.6, V(-2, 3, 28), E.inOutSine }, { 4.3, V(0, 3.6, 22), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 6, -6) }, { TOT, V(0, 6.5, -6) }, { 3.6, V(0, 5, -4) }, { 4.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 54 }, { TOT, 60 }, { 3.6, 60 }, { 4.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Meteor Crusher (Épique) : pluie de météores. Quatre s'écrasent autour de lui, il les esquive un
-- à un entre les cratères en feu ; le cinquième, énorme, se plante au fond du plateau. Il fait
-- demi-tour, recule, fait hurler le moteur et fonce droit dedans : le rocher vole en éclats et il
-- ressort à travers les flammes.
Z.meteor_crusher = {
	ground = HOTG,
	sky = { C(10, 6, 18), C(60, 22, 40), C(210, 96, 50) },
	needs = { "Meteor", "MeteorShard1", "MeteorShard2", "MeteorShard3", "LunarCrater", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(150, 124, 130), outdoor = C(150, 124, 130), ccTint = C(255, 238, 226) })
		sc.expose(0)
		stars(sc, 12, 4.1, C(255, 220, 190))
		local SHARDS = { "MeteorShard1", "MeteorShard2", "MeteorShard3" }
		local hits = { { 0.75, 8, -6, 1.0 }, { 1.1, -8.5, -4, 1.1 }, { 1.45, 6.5, 3, 0.9 }, { 1.8, -5, -8.5, 1.2 } }
		local fires = {}
		for i, h in hits do
			local m = sc.prop("Meteor")
			m:set({ Transparency = 0.35 }, "flame")
			m:alpha(1)
			local crater = sc.prop("LunarCrater")
			crater:tint(C(92, 70, 66), "rim")
			crater:tint(C(40, 30, 32), "floor")
			sc.grow(crater, sc.cf(h[2], 0, h[3]) * CFrame.Angles(0, i, 0), 0.62 * h[4], h[1], 0.16, E.outBack)
			sc.shrink(crater, 4.2 + i * 0.02, 0.16)
			fires[i] = sc.flames(V(h[2], 0.6, h[3]), 1.6, 0, ColorSequence.new(C(255, 220, 140), C(255, 90, 30)))
			local from, to = V(h[2] + 11, 27, h[3] - 7), V(h[2], 0.8, h[3])
			sc.every(function(t: number)
				local k = (t - (h[1] - 0.45)) / 0.45
				if k > 0 and k < 1 then
					local p = from:Lerp(to, k * k)
					m:place(flying(sc, p, to - from) * CFrame.Angles(0, 0, t * 9), h[4])
					m:alpha(0)
				else
					m:alpha(1)
				end
				sc.rate(fires[i], if t > h[1] and t < 4.1 then 22 else 0)
			end)
			sc.on(h[1], function()
				sc.sfx("boom", 0.5, 0.9 + i * 0.06, 0.8)
				sc.shake(1.3)
				sc.flash(C(255, 170, 90), 0.25, 0.2)
				sc.debris(to, 7, SHARDS, C(92, 80, 82), 20, 0.55, 0.45)
				sc.dust(to, C(150, 120, 110), 14, 10, 2.8, 0.7)
				sc.sparks(to, C(255, 150, 60), 16, 16, 0.4, 0.5, 30)
			end)
		end
		-- le gros
		local BT, BZ, BS = 2.5, -8, 2.3
		local rock, veins, flame = sc.prop("Meteor__rock"), sc.prop("Meteor__veins"), sc.prop("Meteor__flame")
		flame:set({ Transparency = 0.35 })
		local bigCrater = sc.prop("LunarCrater")
		bigCrater:tint(C(92, 70, 66), "rim")
		bigCrater:tint(C(40, 30, 32), "floor")
		sc.grow(bigCrater, sc.cf(0, 0, BZ), 1.35, BT, 0.2, E.outBack)
		sc.shrink(bigCrater, 4.22, 0.16)
		local heat = sc.light(V(0, 3, BZ), C(255, 130, 50), 22, 0)
		local SMASH = 3.5
		local bFrom, bTo = V(13, 32, BZ - 9), V(0, 1.9, BZ)
		local dodge = sc.path({ { 0.5, 0, 0 }, { 0.75, -3.2, 1.5 }, { 1.1, 3.6, 2.2 }, { 1.45, -2.2, -2.6 }, { 1.8, 4.2, -1 }, { 2.2, 0.5, 0.5 }, { 2.5, 0, 2.6 } })
		sc.drive(dodge, 0.5, 2.5, { bank = 0.06 })
		local back = sc.path({ { 3.64, 0, -10.5 }, { 3.86, 4.6, -9.5 }, { 4.06, 5, -4 }, { 4.26, 1.6, -0.6 }, { 4.36, 0, 0 } })
		sc.drive(back, 3.64, 4.36, { bank = 0.06, drift = function(_t: number)
			return 0.4
		end })
		sc.home(4.36, 4.5)
		local runZ = E.track({ { 2.5, 2.6 }, { 3.2, 5.4, E.inOutSine }, { 3.28, 5.4 }, { 3.64, -10.5, E.inQuad } })
		local smoke = sc.dust(V(0, 0.3, 0), C(170, 160, 160), 0, 5, 2.2, 0.5)
		sc.every(function(t: number, dt: number)
			local k = (t - (BT - 0.5)) / 0.5
			if k > 0 and k < 1 then
				local p = bFrom:Lerp(bTo, k * k)
				local cf = flying(sc, p, bTo - bFrom)
				rock:place(cf, BS)
				veins:place(cf, BS)
				flame:place(cf, BS)
				flame:alpha(0)
			elseif t >= BT and t < SMASH then
				local cf = sc.cf(0, 1.9 - 0.5 * sc.bounce(t, BT, 0.5, 14, 6), BZ) * CFrame.Angles(0.4, 0.3, 0)
				rock:place(cf, BS)
				veins:place(cf, BS * (1 + 0.02 * math.sin(t * 16)))
				flame:alpha(1)
			end
			local live = t >= BT - 0.5 and t < SMASH
			rock:alpha(if live then 0 else 1)
			veins:alpha(if live then 0 else 1)
			heat.Brightness = if t >= BT and t < 4.1 then 2 + 0.6 * math.sin(t * 20) else 0
			if t >= 2.5 and t < 3.64 then
				car.x = 0
				car.z = runZ(t)
				local target = sc.near(car.yaw, sc.heading(0, -1))
				car.yaw += (target - car.yaw) * math.min(1, dt * 11)
				car.roll = 0
				car.pitch = 0
			end
			local rev = sc.smooth(2.9, 3.2, t) * (1 - sc.smooth(3.28, 3.34, t))
			car.droll = 0.03 * math.sin(t * 60) * rev
			car.dpitch = 0.06 * rev - 0.1 * sc.hop(t, 3.28, 0.2, 1) + 0.14 * sc.hop(t, SMASH, 0.24, 1)
			car.dy = sc.hop(t, SMASH, 0.3, 1.5) + sc.bounce(t, SMASH + 0.3, 0.16, 20)
			smoke.Parent.CFrame = sc.cf(car.x, 0.3, car.z + 2)
			sc.rate(smoke, if t > 2.9 and t < 3.5 then 44 else 0)
		end)
		sc.on(BT - 0.5, function()
			sc.sfx("riser", 0.5, 0.7, 0.6)
		end)
		sc.on(BT, function()
			sc.sfx("bighit", 0.6, 0.6, 1.2)
			sc.sfx("sub", 0.5, 0.7, 1.2)
			sc.shake(2.6)
			sc.flash(C(255, 150, 70), 0.5, 0.3)
			sc.ring(V(0, 0.12, BZ), C(255, 150, 70), 2, 22, 0.6, 3)
			sc.debris(V(0, 1, BZ), 12, SHARDS, C(92, 80, 82), 24, 0.7, 0.5)
			sc.dust(V(0, 0.4, BZ), C(150, 120, 110), 26, 14, 3.6, 0.9)
		end)
		sc.on(2.9, function()
			sc.sfx("powered", 0.5, 0.8, 0.7)
		end)
		sc.on(3.28, function()
			sc.sfx("zip", 0.55, 0.8, 0.6)
		end)
		sc.on(SMASH, function()
			sc.sfx("boom", 0.65, 0.7, 1.2)
			sc.sfx("bighit", 0.6, 0.8, 1.0)
			sc.shake(3.0)
			sc.flash(C(255, 200, 130), 0.7, 0.35)
			sc.debris(V(0, 2.2, BZ), 26, SHARDS, C(92, 80, 82), 34, 1.0, 0.7)
			sc.sparks(V(0, 2.2, BZ), C(255, 150, 60), 50, 26, 0.5, 0.7, 30)
			sc.dust(V(0, 1, BZ), C(255, 140, 70), 20, 16, 3.4, 0.6)
			sc.ring(V(0, 2, BZ), C(255, 170, 90), 2, 20, 0.5, 3)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 4.4, 26), E.inOutSine }, { 2.3, V(1, 5, 28), E.inOutSine }, { 2.9, V(5, 3, 24), E.inOutSine }, { 3.4, V(7, 3, 20), E.inOutSine }, { 4.0, V(2, 4, 26), E.inOutSine }, { 4.4, V(0, 3.6, 22), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 3, -2) }, { 2.3, V(0, 4, -4) }, { 2.9, V(0, 2.4, -3) }, { 3.5, V(0, 2.4, -7) }, { 4.0, V(1, 2, -4) }, { 4.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 58 }, { 2.3, 60 }, { 3.4, 54 }, { 4.0, 58 }, { 4.4, 42 } }
		)
	end,
}

-- teinte toutes les pièces d'un fantôme de voiture
local function ghostParts(g: Model): { BasePart }
	local list = {}
	for _, d in g:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end
local function tintAll(list: { BasePart }, color: Color3)
	for _, p in list do
		p.Color = color
	end
end
-- pose un fantôme exactement sur la voiture
local function overlay(sc: any, g: Model)
	local c = sc.car
	sc.poseGhost(g, c.x + c.dx, c.y + c.dy, c.z + c.dz, c.yaw + c.dyaw, c.pitch + c.dpitch, c.roll + c.droll)
end

---------------------------------------------------------------------------------------------------
-- Constellation Coupe (Légendaire) : un astrolabe se dresse au fond. Il trace sa route d'étoile en
-- étoile : à chaque virage, un trait de lumière part de son toit et allume une étoile dans le ciel,
-- reliée à la précédente. La figure se referme et brille, puis descend en tournant pour devenir une
-- couronne d'étoiles au-dessus de lui ; il fait un tour sur lui-même et la renvoie au ciel.
Z.constellation_coupe = {
	ground = DEEPG,
	sky = SPACE,
	needs = { "Astrolabe", "StarNode", "MoonRock1", "MoonRock2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		spaceMood(sc)
		stars(sc, 18, 5.0)
		decor(sc, { { "MoonRock1", -17, -7, 1.6, 0 }, { "MoonRock2", 17, -9, 2.0, 50 } }, 5.0)
		local _, _, H = carSize(sc)
		local astro = sc.prop("Astrolabe")
		rise(sc, astro, sc.cf(0, 0, -17), 1.5, 9, 0.1, 0.7)
		sink(sc, astro, sc.cf(0, 0, -17), 1.5, 9, 4.86, 5.16)
		local SKY = { V(-9, 7.5, -13), V(-4.5, 11.5, -13), V(2.5, 12.2, -13), V(8.5, 9.5, -13), V(5.5, 5.6, -13), V(-2.5, 5.2, -13) }
		local WP = { { 0.85, -6, -3 }, { 1.3, -2.5, -6 }, { 1.75, 2.5, -6.2 }, { 2.2, 6.5, -2.5 }, { 2.65, 3.5, 2.4 }, { 3.1, -3, 2.4 } }
		local DONE, CROWN, SEND = 3.55, 4.0, 4.82
		local pts = { { 0.5, 0, 0 } }
		for _, w in WP do
			table.insert(pts, { w[1], w[2], w[3] })
		end
		table.insert(pts, { 3.45, -1, 0.6 })
		table.insert(pts, { 3.65, 0, 0 })
		sc.drive(sc.path(pts), 0.5, 3.65, { bank = 0.05 })
		local nodes, lines = {}, {}
		for i = 1, 6 do
			nodes[i] = sc.prop("StarNode")
			nodes[i]:tint(C(236, 242, 255))
			nodes[i]:alpha(1)
			lines[i] = ray(sc, C(170, 200, 255), 0)
		end
		local beam = ray(sc, C(230, 236, 255), 0)
		local glow = sc.light(V(0, 9, -12), C(190, 210, 255), 30, 0)
		local DUSTC = sc.sparks(V(0, 8, -13), C(200, 216, 255), 0, 1, 0.25, 1.2, 0)
		local spin = E.track({ { CROWN, 0 }, { SEND, 4.2, E.inOutSine } })
		local carSpin = E.track({ { 4.12, 0 }, { 4.78, TAU, E.inOutCubic } })
		sc.home(4.8, 5.22)
		local face = sc.cf(0, 0, 0).Rotation
		sc.every(function(t: number)
			local gather = E.inOutCubic(math.clamp((t - CROWN) / 0.62, 0, 1))
			local fly = E.inCubic(math.clamp((t - SEND) / 0.3, 0, 1))
			local pos = {}
			local cen = V(0, 0, 0)
			local lit = 0
			for i = 1, 6 do
				local d = SKY[i] - V(0, 8.6, -13)
				local a = spin(t)
				local hx, hz = d.X * 0.27, -d.Y * 0.27
				local c, s = math.cos(a), math.sin(a)
				local halo = V(car.x + hx * c - hz * s, H + 2.4 + fly * 14, car.z + hz * c + hx * s)
				pos[i] = SKY[i]:Lerp(halo, gather)
				cen += pos[i] / 6
				local on = sc.smooth(WP[i][1] - 0.02, WP[i][1] + 0.12, t) * (1 - sc.smooth(SEND + 0.2, SEND + 0.3, t))
				lit += on
				local pop = E.outBack(math.clamp((t - WP[i][1]) / 0.3, 0, 1))
				local tw = 1 + 0.15 * math.sin(t * 9 + i) + 0.6 * sc.hop(t, DONE, 0.4, 1)
				nodes[i]:place(CFrame.new(sc.pos(pos[i].X, pos[i].Y, pos[i].Z)) * face * CFrame.Angles(0, 0, t * 1.5 + i), math.max(0.01, pop * tw * (1.9 - 1.2 * gather)))
				nodes[i]:alpha(1 - on)
			end
			for i = 1, 6 do
				local prev = if i == 1 then 6 else i - 1
				local t0 = if i == 1 then 3.25 else WP[i][1]
				local grow = E.outCubic(math.clamp((t - t0) / 0.3, 0, 1))
				local a, b = pos[prev], pos[i]
				local alive = grow > 0.001 and t < SEND + 0.25
				local m = a:Lerp(b, grow)
				aimRay(lines[i], sc.pos(a.X, a.Y, a.Z), sc.pos(m.X, m.Y, m.Z), 0.32 - 0.18 * gather, if alive then 0.15 - 0.15 * sc.hop(t, DONE, 0.5, 1) else 1)
			end
			local shown = false
			for i = 1, 6 do
				local k = (t - WP[i][1]) / 0.32
				if k > 0 and k < 1 then
					local top = sc.pos(car.x, H + 0.2, car.z)
					aimRay(beam, top, sc.pos(SKY[i].X, SKY[i].Y, SKY[i].Z), 0.32 * (1 - k), 0.15 + 0.85 * k)
					shown = true
				end
			end
			if not shown then
				beam.Transparency = 1
			end
			glow.Parent.CFrame = sc.cf(cen.X, cen.Y, cen.Z + 2)
			glow.Brightness = 0.3 * lit + 2.2 * sc.hop(t, DONE, 0.5, 1)
			car.dyaw = carSpin(t)
			car.dy = sc.hop(t, DONE, 0.36, 0.9) + sc.hop(t, 4.12, 0.3, 0.7)
		end)
		for i = 1, 6 do
			sc.on(WP[i][1], function()
				sc.sfx("chime", 0.45, 0.85 + i * 0.09, 0.9)
				sc.sparks(SKY[i], C(220, 232, 255), 12, 6, 0.3, 0.5, 0)
				sc.sparks(V(car.x, H, car.z), C(220, 232, 255), 6, 4, 0.25, 0.4, 0)
			end)
		end
		sc.on(3.25, function()
			sc.sfx("chimes", 0.5, 1.0, 1.0)
		end)
		sc.on(DONE, function()
			sc.flash(C(200, 220, 255), 0.35, 0.3)
			sc.sfx("powered", 0.5, 1.0, 1.0)
			sc.ring(V(0, 0.12, 0), C(190, 214, 255), 1, 13, 0.5, 2)
		end)
		sc.on(CROWN, function()
			sc.sfx("shimmer", 0.5, 1.0, 1.2)
		end)
		sc.on(4.62, function()
			sc.sfx("ding", 0.45, 1.2, 0.7)
		end)
		sc.on(SEND, function()
			sc.sfx("sparkle", 0.55, 1.0, 1.0)
			sc.sparks(V(0, H + 3, 0), C(220, 232, 255), 26, 14, 0.4, 0.7, -2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 4.2, 27), E.inOutSine }, { 3.6, V(1, 4.4, 28), E.inOutSine }, { 4.0, V(0, 4.6, 22), E.inOutSine }, { 4.8, V(0, 4.6, 20), E.inOutSine }, { 5.3, V(0, 3.6, 22), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 6.5, -5) }, { 3.6, V(0, 6.8, -5) }, { 4.0, V(0, 4, -1) }, { 4.8, V(0, 3.4, 0) }, { 5.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 60 }, { 3.6, 60 }, { 4.0, 52 }, { 4.8, 50 }, { 5.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Starlight GT (Légendaire) : dans le noir complet, des étoiles s'allument une à une sur sa
-- carrosserie, du capot au coffre, pendant qu'il pivote lentement. Il fait vrombir le moteur : les
-- étoiles se détachent, montent en tourbillon, se rassemblent en un astre au-dessus du plateau qui
-- éclate en étoiles filantes. Il trace un huit sous la pluie de lumière.
Z.starlight_gt = {
	ground = DEEPG,
	sky = DEEP,
	needs = { "StarNode", "StarBurst" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(104, 106, 150), outdoor = C(104, 106, 150), ccTint = C(232, 236, 255) })
		sc.expose(-0.1)
		stars(sc, 16, 5.0)
		local L, W, H = carSize(sc)
		local N = 30
		local pts = {}
		for i = 1, N do
			local side = i % 3
			local lp: Vector3
			if side == 0 then
				lp = V((rnd(i, 1) - 0.5) * W * 0.7, H * 0.9, (rnd(i, 2) - 0.5) * L * 0.8)
			else
				lp = V((if side == 1 then -1 else 1) * W * 0.53, 0.5 + rnd(i, 3) * H * 0.5, (rnd(i, 4) - 0.5) * L * 0.92)
			end
			local p = sc.prop("StarNode")
			p:tint(C(255, 246, 214))
			p:alpha(1)
			table.insert(pts, { lp = lp, p = p, r = rnd(i, 5), s = 0.2 + rnd(i, 6) * 0.14, rel = V(0, 1, 0), vort = V(0, 1, 0), done = false })
		end
		table.sort(pts, function(a: any, b: any): boolean
			return a.lp.Z < b.lp.Z
		end)
		local IGN0, IGN1, REV, FREE, GATHER, BURST = 0.4, 1.75, 1.85, 2.15, 3.35, 3.62
		for i, s in pts do
			s.ti = IGN0 + (IGN1 - IGN0) * (i - 1) / (N - 1)
			s.land = V((rnd(i, 8) - 0.5) * 24, 0.3, -10 + rnd(i, 9) * 14)
			s.tf = BURST + rnd(i, 10) * 0.35
		end
		local skin = sc.ghost(C(255, 246, 214), Enum.Material.Neon, 1)
		local cluster = sc.prop("StarBurst")
		cluster:tint(C(255, 244, 210))
		cluster:alpha(1)
		local CL = V(0, 11, -7)
		local glow = sc.light(V(0, 2, 0), C(255, 240, 200), 14, 0)
		local sparkle = sc.sparks(V(0, 0.5, 0), C(255, 244, 210), 0, 2.5, 0.35, 0.8, -1)
		local pop = sc.sparks(V(0, 0.3, 0), C(255, 244, 210), 0, 4, 0.3, 0.4, 0)
		local turn = E.track({ { 0.3, 0 }, { 1.8, -0.75, E.inOutSine } })
		local eight = sc.path({ { 3.7, 0, 0 }, { 3.9, 3.6, -2.4 }, { 4.1, 6.4, 0 }, { 4.3, 3.6, 2.4 }, { 4.45, 0, 0 }, { 4.6, -3.6, -2.4 }, { 4.75, -6.4, 0 }, { 4.92, -3.4, 2.2 }, { 5.05, -1.2, 0.6 } })
		sc.drive(eight, 3.7, 5.05, { bank = 0.06, drift = function(_t: number)
			return 0.45
		end })
		sc.home(5.05, 5.3)
		local face = sc.cf(0, 0, 0).Rotation
		sc.every(function(t: number)
			if t < 3.7 then
				car.yaw = turn(t)
			end
			local shake = sc.smooth(REV, REV + 0.05, t) * (1 - sc.smooth(FREE, FREE + 0.05, t))
			car.droll = 0.04 * math.sin(t * 70) * shake
			car.dpitch = 0.05 * shake - 0.12 * sc.hop(t, FREE, 0.3, 1)
			car.dy = sc.hop(t, FREE, 0.3, 0.7) + sc.bounce(t, FREE + 0.3, 0.12, 20)
			local carF = fullCF(sc)
			local lit = 0
			for i, s in pts do
				local on = sc.smooth(s.ti, s.ti + 0.08, t)
				lit += on
				local wp: Vector3
				local size = s.s
				if t < FREE then
					wp = (carF * CFrame.new(s.lp)).Position
					s.rel = toScene(sc, wp)
					s.vort = s.rel
					size = s.s * E.outBack(math.clamp((t - s.ti) / 0.2, 0, 1)) * (1 + 0.3 * math.sin(t * 12 + i) * shake)
				elseif t < GATHER then
					local u = t - FREE
					local p0 = s.rel
					local r0 = math.sqrt(p0.X * p0.X + p0.Z * p0.Z)
					local a = math.atan2(p0.Z, p0.X) + u * (2.4 + s.r)
					local r = r0 + u * (2.2 + s.r * 2)
					s.vort = V(r * math.cos(a), p0.Y + u * u * (3.2 + s.r * 2.5) + u * 1.5, r * math.sin(a))
					wp = sc.pos(s.vort.X, s.vort.Y, s.vort.Z)
					size = s.s * 1.2
				elseif t < s.tf then
					local k = E.inCubic(math.clamp((t - GATHER) / (BURST - GATHER), 0, 1))
					local p = s.vort:Lerp(CL, k)
					wp = sc.pos(p.X, p.Y, p.Z)
					size = s.s * (1.2 - 0.6 * k)
				else
					local u = math.clamp((t - s.tf) / 0.75, 0, 1)
					local p = CL:Lerp(s.land, u) + V(0, 3.6 * math.sin(u * math.pi), 0)
					wp = sc.pos(p.X, p.Y, p.Z)
					size = s.s * 1.4
					if u >= 1 then
						size = 0.01
						if not s.done then
							s.done = true
							pop.Parent.CFrame = sc.cf(s.land.X, 0.4, s.land.Z)
							sc.emit(pop, 4)
						end
					end
				end
				s.p:place(CFrame.new(wp) * face * CFrame.Angles(0, 0, t * 3 + i), math.max(0.01, size))
				s.p:alpha(if on > 0 and t < 4.95 then 1 - on else 1)
			end
			overlay(sc, skin)
			local coat = 1 - 0.45 * (lit / N)
			if t >= FREE then
				coat = 0.5 + 0.5 * sc.smooth(FREE, 2.7, t)
				if t > BURST then
					coat = 0.72 + 0.28 * sc.smooth(4.6, 5.0, t)
				end
			end
			sc.ghostAlpha(skin, coat)
			local ck = E.outBack(math.clamp((t - GATHER) / (BURST - GATHER), 0, 1))
			local blast = sc.smooth(BURST, BURST + 0.14, t)
			cluster:place(sc.cf(CL.X, CL.Y, CL.Z) * face * CFrame.Angles(0, 0, t * 2), math.max(0.01, 2.4 * ck * (1 + 0.5 * blast) * (1 - sc.smooth(BURST + 0.1, BURST + 0.2, t))))
			cluster:alpha(if t > GATHER and t < BURST + 0.2 then 0 else 1)
			glow.Parent.CFrame = if t < FREE then sc.cf(car.x, 2.5, car.z) else sc.cf(CL.X, CL.Y, CL.Z + 2)
			glow.Brightness = if t < FREE then 1.6 * lit / N else 2.5 * ck * (1 - blast)
			sparkle.Parent.CFrame = sc.cf(car.x, 0.5, car.z)
			sc.rate(sparkle, if t > 3.7 and t < 5.0 then 60 else 0)
		end)
		sc.on(IGN0, function()
			sc.sfx("sparkle", 0.4, 0.9, 1.6)
		end)
		sc.on(1.2, function()
			sc.sfx("riser", 0.4, 1.0, 0.8)
		end)
		sc.on(REV, function()
			sc.sfx("powered", 0.5, 0.9, 0.6)
		end)
		sc.on(FREE, function()
			sc.sfx("whoosh", 0.5, 1.0, 0.8)
			sc.sfx("shimmer", 0.45, 1.1, 1.2)
			sc.flash(C(255, 248, 230), 0.3, 0.2)
			sc.ring(V(0, 0.12, 0), C(255, 240, 200), 1, 9, 0.45, 2)
		end)
		sc.on(GATHER, function()
			sc.sfx("suck", 0.45, 1.1, 0.5)
		end)
		sc.on(BURST, function()
			sc.flash(C(255, 250, 236), 0.6, 0.35)
			sc.sfx("boom", 0.45, 1.2, 0.8)
			sc.sfx("chimes", 0.55, 1.0, 1.2)
			sc.sparks(CL, C(255, 244, 210), 40, 18, 0.45, 0.8, 8)
			sc.shake(1.2)
		end)
		sc.on(3.7, function()
			sc.sfx("zip", 0.5, 1.0, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.3, V(6, 2.6, 13), E.inOutSine }, { 1.8, V(-5, 3, 12.5), E.inOutSine }, { 2.2, V(0, 4, 22), E.inOutSine }, { 3.3, V(0, 4.5, 26), E.inOutSine }, { 5.0, V(0, 4.4, 25), E.inOutSine }, { 5.3, V(0, 3.6, 22), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.3, V(0, 1.2, 0) }, { 1.8, V(0, 1.4, 0) }, { 2.2, V(0, 4, -1) }, { 3.3, V(0, 7.5, -5) }, { 3.7, V(0, 6, -4) }, { 4.2, V(0, 2, -1) }, { 5.0, V(0, 2, 0) }, { 5.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.3, 40 }, { 1.8, 40 }, { 2.2, 54 }, { 3.3, 60 }, { 4.2, 58 }, { 5.0, 56 }, { 5.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Galaxy Glider (Mythique) : une galaxie spirale se déroule à plat sous ses roues et il plane en
-- tournant sur son cœur. Elle se redresse au fond, un portail d'étoiles s'ouvre en son centre. Il
-- recule, s'élance et décolle droit dedans ; un éclair violet, puis il ressort du portail en plané
-- et redescend en spirale jusqu'au sol. La galaxie se referme sur elle-même.
Z.galaxy_glider = {
	ground = DEEPG,
	sky = NEBSKY,
	needs = { "Galaxy", "StarGate", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		spaceMood(sc)
		stars(sc, 18, 5.8)
		local gal = sc.prop("Galaxy")
		gal:set({ Transparency = 0.12 }, "arms")
		gal:set({ Transparency = 0.2 }, "arms2")
		local gate = sc.prop("StarGate")
		gate:set({ Transparency = 0.35 }, "veil")
		gate:alpha(1)
		local GP = V(0, 7.6, -10)
		local IN, OUT, LAND = 4.1, 4.7, 5.62
		local grow = E.track({ { 0.3, 0.01 }, { 1.3, 1.7, E.outCubic }, { 2.6, 1.35, E.inOutSine }, { 5.2, 1.35 }, { 5.75, 0.01, E.inCubic } })
		local gateS = E.track({ { 2.5, 0.01 }, { 3.0, 1.1, E.outBack }, { 5.2, 1.1 }, { 5.6, 0.01, E.inCubic } })
		local spin = 0
		local hum = sc.light(V(0, 1, 0), C(170, 120, 255), 18, 0)
		local zip = sc.sparks(V(0, 0.4, 0), C(200, 170, 255), 0, 3, 0.4, 0.7, 0)
		sc.drive(sc.path({ { 3.0, 0, 0 }, { 3.4, 0, 5 } }), 3.0, 3.4, { reverse = true })
		sc.drive(sc.path({ { 3.45, 0, 5, 0 }, { 3.7, 0, 1.5, 0.3 }, { 3.9, 0, -3.5, 2.8 }, { IN, GP.X, GP.Z, GP.Y } }), 3.45, IN, { pitch = 0.9 })
		sc.drive(sc.path({ { OUT, GP.X, GP.Z + 0.5, GP.Y }, { 4.92, -6, -3, 8.2 }, { 5.12, -5, 3.5, 6.2 }, { 5.3, 2.5, 3.6, 3.6 }, { 5.45, 3.5, 0.4, 1.4 }, { LAND, 0, 0, 0 } }), OUT, LAND, { pitch = 0.6, bank = 0.07 })
		sc.home(LAND, 6.0)
		sc.every(function(t: number, dt: number)
			spin += dt * (0.9 + 2.2 * sc.smooth(2.5, 4.1, t) - 1.5 * sc.smooth(4.7, 5.3, t))
			local pk = E.inOutCubic(math.clamp((t - 1.5) / 0.8, 0, 1))
			local tk = E.inOutCubic(math.clamp((t - 1.9) / 0.7, 0, 1))
			local p = V(0, 0.15, 0):Lerp(GP, pk)
			gal:place(sc.cf(p.X, p.Y, p.Z) * CFrame.Angles(-math.pi / 2 * tk, 0, 0) * CFrame.Angles(0, -spin, 0), grow(t))
			gal:alpha(if t > 5.74 then 1 else 0)
			local gs = gateS(t)
			gate:place(sc.cf(GP.X, GP.Y, GP.Z + 0.3) * CFrame.Angles(0, 0, spin * 0.6), gs)
			gate:alpha(if gs < 0.02 then 1 else 0)
			hum.Parent.CFrame = sc.cf(p.X, p.Y + 1, p.Z + 1)
			hum.Brightness = 1.4 * sc.smooth(0.3, 1.0, t) * (1 - sc.smooth(5.3, 5.7, t)) + 3 * sc.hop(t, IN, 0.4, 1) + 3 * sc.hop(t, OUT, 0.4, 1)
			car.hide = if t > IN and t < OUT then 1 else 0
			local hov = 0
			if t < 2.4 then
				hov = sc.smooth(0.3, 0.9, t) * (1 - sc.smooth(1.9, 2.4, t))
				car.yaw += dt * 1.6 * hov
			end
			if t > IN and t < OUT then
				car.x, car.y, car.z = GP.X, GP.Y, GP.Z
			end
			car.dy = 0.7 * hov + 0.12 * math.sin(t * 5) * hov + sc.bounce(t, LAND, 0.2, 16)
			zip.Parent.CFrame = sc.cf(car.x, car.y + 0.4, car.z)
			sc.rate(zip, if (t > 3.45 and t < IN) or (t > OUT and t < LAND) then 60 else 0)
		end)
		sc.on(0.3, function()
			sc.sfx("shimmer", 0.5, 0.9, 1.4)
		end)
		sc.on(1.5, function()
			sc.sfx("riser", 0.45, 0.8, 1.0)
		end)
		sc.on(2.5, function()
			sc.sfx("powered", 0.5, 0.9, 1.0)
			sc.ring(GP, C(190, 150, 255), 1, 10, 0.5, 1.5)
		end)
		sc.on(3.0, function()
			sc.sfx("zip", 0.4, 0.8, 0.5)
		end)
		sc.on(3.45, function()
			sc.sfx("whoosh", 0.55, 0.9, 0.8)
			sc.dust(V(0, 0.3, 5), C(150, 130, 190), 12, 7, 2.4, 0.5)
		end)
		sc.on(IN, function()
			sc.flash(C(190, 140, 255), 0.6, 0.3)
			sc.sfx("suck", 0.55, 1.0, 0.6)
			sc.sparks(GP, C(210, 180, 255), 30, 12, 0.4, 0.6, 0)
		end)
		sc.on(OUT, function()
			sc.flash(C(240, 236, 255), 0.7, 0.35)
			sc.sfx("boom", 0.55, 1.1, 0.9)
			sc.sfx("shimmer", 0.45, 1.2, 1.0)
			sc.ring(GP, C(220, 200, 255), 2, 18, 0.5, 2)
			sc.shake(1.4)
		end)
		sc.on(LAND, function()
			sc.sfx("bighit", 0.5, 0.9, 0.8)
			sc.dust(V(0, 0.3, 0), C(150, 130, 190), 16, 9, 2.6, 0.6)
			sc.ring(V(0, 0.12, 0), C(200, 170, 255), 1, 12, 0.5, 2)
		end)
		sc.on(5.3, function()
			sc.sfx("chimes", 0.45, 1.0, 1.0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(0, 10, 20), E.inOutSine }, { 1.5, V(2, 9.5, 21) }, { 2.6, V(0, 5, 26), E.inOutSine }, { 3.4, V(3, 3.5, 22), E.inOutSine }, { IN, V(2, 5, 20), E.inOutSine }, { OUT, V(0, 5, 24) }, { LAND, V(0, 4, 24), E.inOutSine }, { 6.1, V(0, 3.6, 22), E.inOutSine }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(0, 0, -1) }, { 1.5, V(0, 0.5, -1) }, { 2.6, V(0, 6, -8) }, { 3.4, V(0, 4, -4) }, { IN, V(0, 7, -9) }, { OUT, V(0, 6, -6) }, { LAND, V(0, 2, 0) }, { 6.1, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 56 }, { 2.6, 60 }, { IN, 58 }, { OUT, 60 }, { LAND, 54 }, { 6.1, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Nebula Drift (Mythique) : trois nuages de nébuleuse, rose, violet et cyan, flottent sur le
-- plateau. Il fait chauffer les pneus puis part en glisse à travers chacun : sa carrosserie prend la
-- couleur du nuage traversé, qui s'étire dans son sillage. Il finit par un donut au centre ; les
-- nuages tournent autour de lui de plus en plus serrés puis éclatent en anneaux de couleur.
Z.nebula_drift = {
	ground = DEEPG,
	sky = NEBSKY,
	needs = { "Nebula1", "Nebula2", "Nebula3", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(150, 124, 176), outdoor = C(150, 124, 176), ccTint = C(250, 236, 255) })
		sc.expose(0)
		stars(sc, 14, 5.8)
		local VIO = C(176, 110, 255)
		local DEF = { { "Nebula1", V(-9.5, 2.2, -4), PINK, 1.85 }, { "Nebula2", V(0, 2.6, -11), VIO, 2.5 }, { "Nebula3", V(9.5, 2.2, -3.5), CYAN, 3.15 } }
		local clouds = {}
		for i, d in DEF do
			local p = sc.prop(d[1])
			p:tint(d[3])
			p:set({ Transparency = 0.5 })
			p:alpha(1)
			clouds[i] = { p = p, base = d[2], col = d[3], hit = d[4], pos = d[2] }
		end
		local skin = sc.ghost(PINK, Enum.Material.Neon, 1)
		local skinParts = ghostParts(skin)
		local cur = PINK
		local BURST = 5.22
		sc.drive(sc.path({ { 1.2, 0, 0 }, { 1.5, -4.5, -0.6 }, { 1.85, -9.5, -4 }, { 2.15, -6.5, -8.8 }, { 2.5, 0, -11 }, { 2.85, 6.5, -8.8 }, { 3.15, 9.5, -3.5 }, { 3.5, 6.5, 1.6 }, { 3.85, 1, 2.6 }, { 4.15, -2.6, 0.2 }, { 4.35, 0, -2.6 }, { 4.55, 2.6, 0 }, { 4.75, 0, 2.6 }, { 4.95, -2.6, 0 }, { 5.15, 0, -2.6 }, { 5.32, 1.4, -1.2 } }), 1.2, 5.32, { bank = 0.07, drift = function(t: number)
			return 0.5 + 0.45 * sc.smooth(4.1, 4.4, t)
		end })
		sc.home(5.32, 5.85)
		local hist = {}
		local trail = sc.sparks(V(0, 0.4, 0), C(255, 220, 250), 0, 2.4, 0.5, 0.9, -0.5)
		sc.every(function(t: number, dt: number)
			table.insert(hist, 1, { t, V(car.x, 1.6, car.z) })
			if #hist > 90 then
				table.remove(hist)
			end
			local function past(d: number): Vector3
				for _, h in hist do
					if h[1] <= t - d then
						return h[2]
					end
				end
				return hist[#hist][2]
			end
			local orbit = sc.smooth(4.2, 4.6, t)
			local burst = sc.smooth(BURST, BURST + 0.35, t)
			for i, c in clouds do
				local fadeIn = sc.smooth(0.05 + i * 0.12, 0.6 + i * 0.12, t)
				local wake = sc.smooth(c.hit, c.hit + 0.3, t)
				local target = c.base:Lerp(past(0.32 + i * 0.05), wake)
				local a = t * 4.2 + i * TAU / 3
				local r = 7.5 - 4 * sc.smooth(4.4, 5.1, t)
				local orb = V(car.x + r * math.cos(a), 1.8 + 0.5 * math.sin(t * 3 + i), car.z + r * math.sin(a))
				c.pos = target:Lerp(orb, orbit)
				local s = (1.9 - 0.6 * wake + 0.2 * orbit) * (1 + 1.4 * burst)
				c.p:place(sc.cf(c.pos.X, c.pos.Y, c.pos.Z) * CFrame.Angles(t * 0.4 + i, t * 0.6, 0), s)
				c.p:alpha(1 - fadeIn * (1 - burst))
				if t > c.hit - 0.08 and t < c.hit + 0.25 then
					cur = cur:Lerp(c.col, math.min(1, dt * 12))
				end
			end
			tintAll(skinParts, cur)
			overlay(sc, skin)
			sc.ghostAlpha(skin, 1 - 0.5 * sc.smooth(1.75, 1.9, t) * (1 - sc.smooth(BURST, BURST + 0.4, t)))
			trail.Parent.CFrame = sc.cf(car.x, 0.4, car.z)
			trail.Color = ColorSequence.new(cur)
			sc.rate(trail, if t > 1.3 and t < BURST then 70 else 0)
			car.dy = sc.hop(t, 1.05, 0.2, 0.5)
			car.droll = 0.03 * math.sin(t * 60) * sc.smooth(0.7, 0.8, t) * (1 - sc.smooth(1.15, 1.2, t))
		end)
		sc.on(0.2, function()
			sc.sfx("shimmer", 0.45, 0.8, 1.4)
		end)
		sc.on(0.75, function()
			sc.sfx("powered", 0.5, 0.9, 0.6)
			sc.dust(V(0, 0.3, 1.5), C(170, 150, 190), 10, 5, 2, 0.4)
		end)
		sc.on(1.2, function()
			sc.sfx("zip", 0.5, 1.0, 0.6)
		end)
		for i, d in DEF do
			sc.on(d[4], function()
				sc.sfx("whoosh", 0.45, 0.9 + i * 0.1, 0.6)
				sc.sfx("chime", 0.4, 0.9 + i * 0.12, 0.8)
				sc.sparks(d[2], d[3], 18, 10, 0.4, 0.6, 0)
			end)
		end
		sc.on(4.2, function()
			sc.sfx("riser", 0.45, 1.0, 1.0)
		end)
		sc.on(BURST, function()
			sc.flash(C(255, 240, 255), 0.6, 0.35)
			sc.sfx("boom", 0.55, 1.0, 0.9)
			sc.sfx("chimes", 0.5, 1.0, 1.2)
			sc.ring(V(0, 0.2, 0), PINK, 2, 16, 0.6, 3, 0)
			sc.ring(V(0, 0.6, 0), VIO, 2, 20, 0.7, 3, 0.08)
			sc.ring(V(0, 1.0, 0), CYAN, 2, 24, 0.8, 3, 0.16)
			sc.shake(1.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 11, 23), E.inOutSine }, { 4.1, V(0, 11.5, 24), E.inOutSine }, { 4.4, V(0, 5, 19), E.inOutSine }, { 5.3, V(0, 4.6, 19), E.inOutSine }, { 5.9, V(0, 3.6, 22), E.inOutSine }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 0, -4) }, { 4.1, V(0, 0, -3.5) }, { 4.4, V(0, 1.6, 0) }, { 5.3, V(0, 2, 0) }, { 5.9, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 58 }, { 4.1, 58 }, { 4.4, 52 }, { 5.3, 54 }, { 5.9, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Solar Flare (Mythique) : un soleil énorme se lève à l'horizon, bouillonnant de protubérances. Il
-- crache trois vagues de feu qui balaient le plateau : il saute la première, surfe sur la deuxième
-- qui l'emporte vers l'avant, puis fait face et fonce dans la troisième, la traverse et passe sous
-- une arche de feu jaillie du sol. Demi-tour en glisse ; le soleil se couche.
Z.solar_flare = {
	ground = HOTG,
	sky = SUNSKY,
	needs = { "Sun", "Prominence", "FlareWave", "SunTongue" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(196, 146, 116), outdoor = C(196, 146, 116), ccTint = C(255, 236, 214) })
		local SZ, SR = -26, 5.2
		local sun = sc.prop("Sun")
		sun:tint(C(255, 104, 28), "body")
		sun:tint(C(170, 30, 8), "spots")
		local sunY = E.track({ { 0.1, -17 }, { 1.2, 4, E.outCubic }, { 4.9, 4 }, { 5.7, -18, E.inCubic } })
		local proms, tongues = {}, {}
		local PA = { 0.55, 1.6, 2.6 }
		local TA = { 0.1, 1.05, 2.1, 3.0, -0.35 }
		for i = 1, 3 do
			proms[i] = sc.prop("Prominence")
		end
		for i = 1, 5 do
			tongues[i] = sc.prop("SunTongue")
			tongues[i]:set({ Transparency = 0.2 })
		end
		local WAVES = { 1.8, 2.6, 3.4 }
		local WT = 1.1
		local waves = {}
		for i = 1, 3 do
			waves[i] = sc.prop("FlareWave")
			waves[i]:set({ Transparency = 0.25 })
			waves[i]:alpha(1)
		end
		local H1, H2, H3 = WAVES[1] + 0.695, WAVES[2] + 0.695, WAVES[3] + 0.695
		local arch = sc.prop("Prominence")
		sc.grow(arch, sc.cf(0, 0, -9), 4.2, 3.3, 0.4, E.outBack)
		sc.shrink(arch, 5.25, 0.3)
		local archFire = sc.flames(V(0, 6.6, -9), 2.2, 0, ColorSequence.new(C(255, 220, 140), C(255, 90, 30)))
		local carry = E.track({ { H2 - 0.1, 0 }, { H2 + 0.2, 2.2, E.outQuad }, { H2 + 0.5, 2.4 }, { H2 + 0.72, 0, E.inQuad } })
		local carryZ = E.track({ { H2 - 0.1, 0 }, { H2 + 0.6, 4.5, E.outQuad } })
		sc.drive(sc.path({ { H2 + 0.75, 0, 4.5 }, { H3, 0, 0 }, { H3 + 0.25, 0, -6 }, { H3 + 0.45, 0, -11 }, { H3 + 0.7, -4, -12 }, { H3 + 0.95, -5.5, -7 }, { H3 + 1.25, -2.5, -2 }, { H3 + 1.45, 0, 0 } }), H2 + 0.75, H3 + 1.45, { bank = 0.06, drift = function(t: number)
			return if t > H3 + 0.45 then 0.6 else 0
		end })
		sc.home(H3 + 1.45, H3 + 1.85)
		local heat = sc.light(V(0, 6, -20), C(255, 150, 60), 40, 0)
		local smoke = sc.dust(V(0, 0.3, 0), C(170, 130, 110), 0, 5, 2.2, 0.5)
		sc.every(function(t: number)
			local y = sunY(t)
			local pulse = 0
			for _, w in WAVES do
				pulse += sc.hop(t, w - 0.15, 0.4, 1)
			end
			local R = 3 * SR * (1 + 0.025 * math.sin(t * 6) + 0.06 * pulse)
			sun:place(sc.cf(0, y, SZ) * CFrame.Angles(0, 0, t * 0.15), V(R / 3, R / 3, 1.4))
			local live = sc.smooth(0.9, 1.4, t) * (1 - sc.smooth(4.8, 5.3, t))
			for i, p in proms do
				local a = PA[i]
				local base = V(math.cos(a) * R * 0.94, y + math.sin(a) * R * 0.94, SZ + 4.4)
				p:place(sc.cf(base.X, base.Y, base.Z) * CFrame.Angles(0, 0, a - math.pi / 2), math.max(0.01, 3.6 * live * (1 + 0.15 * math.sin(t * 5 + i))))
				p:alpha(if live > 0.01 then 0 else 1)
			end
			for i, p in tongues do
				local a = TA[i] + 0.1 * math.sin(t * 2 + i)
				local base = V(math.cos(a) * R * 0.97, y + math.sin(a) * R * 0.97, SZ + 4)
				p:place(sc.cf(base.X, base.Y, base.Z) * CFrame.Angles(0, 0, a - math.pi / 2), V(2.4, 1 + 1.1 * live * (1 + 0.4 * math.sin(t * 9 + i * 2)) + 1.4 * pulse, 2.4))
				p:alpha(if live > 0.01 then 0 else 1)
			end
			for i, w in waves do
				local u = (t - WAVES[i]) / WT
				local z = -24 + 38 * u
				local broke = i == 3 and t > H3 + 0.04
				local sz = 0.6 + 0.8 * u
				w:place(sc.cf(0, 2.76 * sz, z) * CFrame.Angles(math.pi / 2, 0, 0), V(1.5 + 2.5 * u, 2, sz))
				w:alpha(if u > 0 and u < 1 and not broke then sc.smooth(0.75, 1, u) else 1)
			end
			heat.Brightness = 1.2 * live + 2.5 * pulse
			heat.Parent.CFrame = sc.cf(0, y, SZ + 10)
			sc.expose(-0.45 + 0.25 * pulse * live)
			sc.rate(archFire, if t > 3.6 and t < 5.2 then 30 else 0)
			if t > H2 - 0.1 and t < H2 + 0.75 then
				car.y = carry(t)
				car.z = carryZ(t)
				car.pitch = -0.18 * sc.smooth(H2 - 0.1, H2 + 0.1, t) * (1 - sc.smooth(H2 + 0.45, H2 + 0.7, t))
			end
			car.dy = sc.hop(t, H1 - 0.12, 0.46, 2.6) + sc.bounce(t, H1 + 0.34, 0.16, 18) + sc.bounce(t, H2 + 0.72, 0.2, 18)
			car.dpitch = 0.25 * sc.hop(t, H1 - 0.12, 0.23, 1) - 0.2 * sc.hop(t, H1 + 0.11, 0.23, 1)
			smoke.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(smoke, if t > H2 + 0.75 and t < H3 + 1.4 then 40 else 0)
		end)
		sc.on(0.2, function()
			sc.sfx("riserLong", 0.45, 0.8, 1.4)
		end)
		for i, w in WAVES do
			sc.on(w - 0.15, function()
				sc.sfx("boom", 0.5, 0.7 + i * 0.08, 1.0)
				sc.sfx("whoosh", 0.45, 0.6, 1.0)
				sc.flash(C(255, 170, 80), 0.25, 0.25)
				sc.shake(0.8)
			end)
		end
		sc.on(H1 - 0.12, function()
			sc.sfx("zip", 0.45, 1.1, 0.5)
		end)
		sc.on(H2, function()
			sc.sfx("whoosh", 0.55, 1.0, 0.7)
		end)
		sc.on(H2 + 0.72, function()
			sc.sfx("bighit", 0.45, 1.0, 0.7)
			sc.dust(V(0, 0.3, 4.5), C(170, 130, 110), 12, 7, 2.4, 0.5)
		end)
		sc.on(H2 + 0.75, function()
			sc.sfx("powered", 0.5, 1.0, 0.7)
		end)
		sc.on(3.3, function()
			sc.sfx("low", 0.45, 0.8, 0.8)
			sc.dust(V(0, 0.3, -9), C(200, 120, 70), 16, 8, 3, 0.6)
		end)
		sc.on(H3 + 0.03, function()
			sc.flash(C(255, 200, 120), 0.7, 0.3)
			sc.sfx("bighit", 0.6, 0.9, 1.0)
			sc.sparks(V(0, 1.5, 0), C(255, 160, 60), 50, 22, 0.5, 0.6, 20)
			sc.shake(2.2)
		end)
		sc.on(H3 + 0.36, function()
			sc.sfx("whoosh", 0.5, 0.8, 0.7)
			sc.sparks(V(0, 4, -9), C(255, 180, 80), 30, 14, 0.4, 0.5, 10)
		end)
		sc.on(5.2, function()
			sc.sfx("chimes", 0.4, 0.8, 1.0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 3.6, 26), E.inOutSine }, { H2 + 0.6, V(2, 4, 26), E.inOutSine }, { H3 - 0.1, V(7, 3.2, 13), E.inOutSine }, { H3 + 0.5, V(4, 4, 8), E.inOutSine }, { H3 + 1.2, V(0, 4.5, 24), E.inOutSine }, { 5.9, V(0, 3.6, 22), E.inOutSine }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 6, -10) }, { H2 + 0.6, V(0, 4, -6) }, { H3 - 0.1, V(0, 3, -10) }, { H3 + 0.5, V(0, 3, -12) }, { H3 + 1.2, V(0, 2, -2) }, { 5.9, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 60 }, { H2 + 0.6, 60 }, { H3 - 0.1, 56 }, { H3 + 0.5, 58 }, { H3 + 1.2, 56 }, { 5.9, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Aether Valkyrie (Secret) : un puits de lumière s'ouvre au fond. Une guerrière céleste y descend
-- en battant des ailes, lance levée ; trois éclairs viennent frapper sa pointe. Elle pique droit
-- sur lui et le traverse : sur ses flancs se déploient deux ailes d'énergie. Il décolle, fait un
-- grand tour du ciel en battant des ailes et se repose ; la lance retombe et se plante derrière lui.
Z.aether_valkyrie = {
	ground = DEEPG,
	sky = { C(6, 8, 26), C(30, 40, 96), C(150, 170, 230) },
	needs = { "Valkyrie", "ValkyrieWing", "Spear", "LightCone", "StarNode", "Ring" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		spaceMood(sc)
		sc.expose(-0.15)
		stars(sc, 16, 6.6)
		local _, W, H = carSize(sc)
		local S = 1.05
		local VZ = -9
		local shaft = sc.prop("LightCone")
		shaft:tint(C(200, 220, 255))
		shaft:set({ Transparency = 0.84 })
		local pool = sc.prop("Ring")
		pool:tint(C(210, 226, 255))
		local body = sc.prop("Valkyrie")
		body:tint(C(104, 120, 196), "body")
		body:tint(PALEGOLD, "armor")
		local wl, wr = sc.prop("ValkyrieWing"), sc.prop("ValkyrieWing")
		for _, w in { wl, wr } do
			w:tint(C(196, 222, 255))
			w:set({ Transparency = 0.25 })
		end
		local spear = sc.prop("Spear")
		local cw1, cw2 = sc.prop("ValkyrieWing"), sc.prop("ValkyrieWing")
		for _, w in { cw1, cw2 } do
			w:tint(CYAN)
			w:set({ Transparency = 0.3 })
			w:alpha(1)
		end
		local glow = sc.light(V(0, 6, VZ), C(200, 220, 255), 26, 0)
		local carGlow = sc.light(V(0, 2, 0), CYAN, 16, 0)
		local trail = sc.sparks(V(0, 1, 0), C(170, 230, 255), 0, 2, 0.4, 0.7, 0)
		local RAISE, DIVE, LIFT, LAND, PLANT = 2.0, 2.78, 3.4, 5.7, 6.0
		local desc = spline({ { 0.7, V(0, 24, VZ) }, { 1.5, V(0, 5, VZ) }, { RAISE, V(0, 2.2, VZ) } })
		local dive = spline({ { 2.55, V(0, 3, VZ - 0.4) }, { DIVE, V(0, 1.4, -1) }, { 3.08, V(2, 2.4, 8) } })
		sc.drive(sc.path({ { LIFT, 0, 0, 0 }, { 3.75, 0, -2.5, 2.4 }, { 4.15, 5.5, -6, 4.6 }, { 4.6, 1, -11, 5.6 }, { 5.05, -6, -7, 4.6 }, { 5.4, -3.5, -0.5, 2 }, { LAND, 0, 0, 0 } }), LIFT, LAND, { bank = 0.09, pitch = 0.6 })
		sc.home(LAND + 0.05, 6.4)
		local spearDrop = E.track({ { PLANT - 0.3, 22 }, { PLANT, 4.2, E.inQuad } })
		sc.every(function(t: number, dt: number)
			-- puits de lumière
			local on = sc.smooth(0.1, 0.6, t) * (1 - sc.smooth(1.5, 2.0, t))
			local top, bot = sc.pos(0, 44, VZ), sc.pos(0, 0, VZ)
			shaft:place(CFrame.lookAt(top, bot) * CFrame.Angles(-math.pi / 2, 0, 0), V(5.5, 44, 5.5))
			shaft:alpha(1 - on)
			pool:place(sc.cf(0, 0.12, VZ), 5.4)
			pool:alpha(1 - on)
			glow.Brightness = 2 * on + 2.5 * sc.hop(t, 2.3, 0.5, 1)
			-- la guerrière
			local cf: CFrame
			local flap = 0.0
			local fold = 0.0
			if t < 2.55 then
				local p = desc(math.max(t, 0.7))
				local bob = 0.25 * math.sin(t * 3) * sc.smooth(1.6, 2.0, t)
				cf = sc.cf(p.X, p.Y + bob, p.Z) * FACE * CFrame.Angles(0.12 * (1 - sc.smooth(1.3, 1.9, t)), 0, 0)
				flap = 0.35 * math.sin(t * (if t < 1.6 then 9 else 5)) + 0.1
				fold = 0.6 * (1 - sc.smooth(0.9, 1.5, t))
			else
				local p = dive(t)
				cf = flying(sc, p, dive(t + 0.03) - p) * CFrame.Angles(-1.25, 0, 0)
				fold = 0.9 * sc.smooth(2.55, 2.7, t)
				flap = -0.2
			end
			local seen = sc.smooth(0.7, 1.0, t) * (1 - sc.smooth(2.9, 3.08, t))
			body:place(cf, S)
			body:alpha(1 - seen)
			wl:place(cf * CFrame.new(-0.7 * S, 6.1 * S, 0.45 * S) * CFrame.Angles(0, fold, 0) * CFrame.Angles(0, 0, -flap), S * 0.8)
			wr:place(cf * CFrame.new(0.7 * S, 6.1 * S, 0.45 * S) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, -fold, 0) * CFrame.Angles(0, 0, -flap), S * 0.8)
			wl:alpha(1 - seen)
			wr:alpha(1 - seen)
			-- la lance : dans sa main, levée, puis plantée derrière lui
			if t < 3.0 then
				local lift = 1.6 * S * sc.smooth(RAISE, RAISE + 0.15, t) * (1 - sc.smooth(2.5, 2.6, t))
				spear:place(cf * CFrame.new(-2.27 * S, 7.6 * S + lift, -0.72 * S), S * 0.9)
				spear:alpha(1 - seen)
			else
				local y = spearDrop(t)
				spear:place(sc.cf(0, y, -7) * CFrame.Angles(0, t * 0.2, 0.06), 1.1)
				spear:alpha(if t > PLANT - 0.3 then 0 else 1)
			end
			-- les ailes d'énergie sur ses flancs
			local wing = sc.smooth(DIVE, DIVE + 0.1, t) * (1 - sc.smooth(LAND + 0.25, LAND + 0.55, t))
			local unf = 1.3 * (1 - E.outBack(math.clamp((t - DIVE) / 0.45, 0, 1))) + 1.3 * sc.smooth(LAND, LAND + 0.3, t)
			local beat = 0.4 * math.sin((t - LIFT) * 11) * sc.smooth(LIFT - 0.1, LIFT + 0.1, t) * (1 - sc.smooth(LAND - 0.2, LAND, t)) + 0.15
			local cc = fullCF(sc)
			cw1:place(cc * CFrame.new(-W * 0.42, H * 0.72, 0.5) * CFrame.Angles(0, unf, 0) * CFrame.Angles(0, 0, -beat), 0.82)
			cw2:place(cc * CFrame.new(W * 0.42, H * 0.72, 0.5) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, -unf, 0) * CFrame.Angles(0, 0, -beat), 0.82)
			cw1:alpha(1 - wing)
			cw2:alpha(1 - wing)
			carGlow.Parent.CFrame = sc.cf(car.x, car.y + 2, car.z)
			carGlow.Brightness = 1.8 * wing
			trail.Parent.CFrame = sc.cf(car.x, car.y + 1, car.z)
			sc.rate(trail, if t > LIFT and t < LAND then 70 else 0)
			-- il lève le nez vers elle, encaisse le passage
			if t > 0.5 and t < LIFT then
				car.dpitch = 0.12 * sc.smooth(0.8, 1.5, t) * (1 - sc.smooth(2.6, 2.8, t)) - 0.2 * sc.hop(t, DIVE + 0.05, 0.3, 1)
			end
			car.dz = 0.6 * sc.hop(t, DIVE + 0.05, 0.3, 1)
			car.dy = sc.bounce(t, LAND, 0.24, 16) - 0.25 * sc.hop(t, DIVE + 0.05, 0.25, 1)
			car.droll = 0.04 * math.sin(t * 40) * sc.hop(t, DIVE + 0.05, 0.4, 1)
			if t < 0.8 then
				car.yaw += (sc.near(car.yaw, 0) - car.yaw) * math.min(1, dt * 4)
			end
		end)
		sc.on(0.1, function()
			sc.sfx("choir", 0.45, 1.0, 2.2)
		end)
		sc.on(0.8, function()
			sc.sfx("whoosh", 0.4, 0.7, 1.0)
		end)
		sc.on(1.6, function()
			sc.sfx("whoosh", 0.35, 0.8, 0.6)
		end)
		for k, tt in { 2.12, 2.28, 2.44 } do
			sc.on(tt, function()
				local tip = toScene(sc, spear:part().CFrame * V(0, 4.2 * S, 0))
				sc.bolt(V((k - 2) * 7, 34, VZ - 4), tip, C(200, 230, 255), 0.35, 0.22, 2.2)
				sc.sfx("thunder", 0.45, 1.0 + k * 0.08, 0.9)
				sc.flash(C(220, 236, 255), 0.35, 0.15)
				sc.shake(0.8)
			end)
		end
		sc.on(2.55, function()
			sc.sfx("riser", 0.45, 1.2, 0.4)
		end)
		sc.on(DIVE, function()
			sc.flash(C(220, 244, 255), 0.8, 0.35)
			sc.sfx("bighit", 0.6, 1.0, 1.0)
			sc.sfx("powered", 0.5, 1.1, 1.0)
			sc.shake(2.2)
			sc.ring(V(0, 0.2, 0), CYAN, 1, 16, 0.6, 3)
			sc.sparks(V(0, 2, 0), C(200, 240, 255), 50, 18, 0.5, 0.7, 0)
		end)
		sc.on(LIFT, function()
			sc.sfx("whoosh", 0.55, 0.8, 1.0)
			sc.dust(V(0, 0.3, 0), C(160, 170, 210), 18, 9, 3, 0.6)
		end)
		sc.on(4.6, function()
			sc.sfx("angels", 0.45, 1.0, 1.4)
		end)
		sc.on(LAND, function()
			sc.sfx("clack", 0.5, 0.8, 0.4)
			sc.dust(V(0, 0.3, 0), C(160, 170, 210), 16, 8, 2.6, 0.5)
		end)
		sc.on(PLANT, function()
			sc.sfx("bighit", 0.55, 0.8, 0.9)
			sc.ring(V(0, 0.15, -7), C(200, 230, 255), 1, 14, 0.5, 2)
			sc.sparks(V(0, 0.5, -7), C(220, 240, 255), 30, 12, 0.4, 0.6, 10)
			sc.shake(1.2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 3.6, 26), E.inOutSine }, { 1.5, V(-3, 4, 20), E.inOutSine }, { RAISE, V(-2, 4.4, 17), E.inOutSine }, { 2.6, V(5, 3, 17), E.inOutSine }, { 3.1, V(3, 3, 14), E.inOutSine }, { 3.5, V(0, 6, 27), E.inOutSine }, { 5.6, V(0, 5.6, 26), E.inOutSine }, { 6.6, V(0, 3.6, 22), E.inOutSine }, { 7.2, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 9, VZ) }, { 1.6, V(0, 7, VZ) }, { RAISE, V(0, 6, VZ) }, { 2.55, V(0, 4, -4) }, { 3.1, V(0, 2, 0) }, { 3.5, V(0, 3.4, -3) }, { 5.6, V(0, 3, -3) }, { 6.1, V(0, 3.6, -5) }, { 6.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 58 }, { 1.5, 50 }, { RAISE, 48 }, { 2.6, 54 }, { 3.1, 50 }, { 3.5, 60 }, { 5.6, 58 }, { 6.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Dark Matter (Secret) : un trou noir naît au-dessus du plateau. Des ondes violettes se resserrent
-- sur lui, les rochers s'y engouffrent en spirale, l'image penche. Il s'arc-boute, recule pied au
-- plancher, puis décolle et tourne sur lui-même jusqu'à disparaître dedans. Une seconde de noir et de
-- silence ; le trou noir explose, le recrache en violet, il retombe en salto et signe un donut sombre.
Z.dark_matter = {
	ground = { color = C(56, 50, 78), mat = Enum.Material.Slate },
	sky = DEEP,
	needs = { "BlackHole", "WarpRing", "MoonRock1", "MoonRock2", "MoonRock3", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(110, 96, 150), outdoor = C(110, 96, 150), ccTint = C(236, 228, 255) })
		stars(sc, 14, 4.2, C(220, 200, 255))
		local BH = V(0, 9, -10)
		local SWALLOW, BURST, LANDT, DONUT = 3.6, 4.3, 5.0, 5.15
		local core, disk, inner, halo = sc.prop("BlackHole__core"), sc.prop("BlackHole__disk"), sc.prop("BlackHole__inner"), sc.prop("BlackHole__halo")
		disk:tint(C(190, 110, 255))
		inner:tint(C(255, 220, 255))
		halo:tint(C(220, 170, 255))
		local g = E.track({ { 0.3, 0.01 }, { 1.4, 1.8, E.outCubic }, { 3.45, 2.4, E.inOutSine }, { 3.7, 1.0, E.inCubic }, { 4.22, 0.7 }, { BURST, 0.01, E.inCubic } })
		local rings = {}
		for i = 1, 5 do
			rings[i] = sc.prop("WarpRing")
			rings[i]:tint(C(190, 120, 255))
			rings[i]:alpha(1)
		end
		local NAMES = { "MoonRock1", "MoonRock2", "MoonRock3" }
		local rocks = {}
		for i = 1, 10 do
			local p = sc.prop(NAMES[i % 3 + 1])
			p:tint(C(120, 112, 140))
			p:alpha(1)
			rocks[i] = { p = p, a0 = rnd(i, 1) * TAU, r0 = 12 + rnd(i, 2) * 6, t0 = 0.9 + rnd(i, 3) * 1.4, dur = 1.0 + rnd(i, 4) * 0.8, s = 0.6 + rnd(i, 5) * 0.8 }
		end
		local suck = sc.sparks(V(0, 0.3, 0), C(190, 140, 255), 0, 3, 0.3, 1.2, -18)
		local purple = sc.light(BH, C(180, 110, 255), 30, 0)
		local smoke = sc.dust(V(0, 0.3, 0), C(90, 60, 130), 0, 5, 2.6, 0.6)
		local skin = sc.ghost(C(170, 90, 255), Enum.Material.Neon, 1)
		local pull = E.track({ { 0.9, 0 }, { 2.6, -2.8, E.inOutSine } })
		local liftK = E.track({ { 2.6, 0 }, { SWALLOW, 1, E.inCubic } })
		local outK = E.track({ { BURST, 0 }, { LANDT, 1, E.outQuad } })
		local pts = { { DONUT, 0, 1.5 } }
		for k = 1, 9 do
			local a = math.pi / 2 - k * math.pi / 3
			table.insert(pts, { DONUT + 0.115 * k, 2.5 * math.cos(a), -1 + 2.5 * math.sin(a) })
		end
		table.insert(pts, { 6.4, 0, 0 })
		sc.drive(sc.path(pts), DONUT, 6.4, { drift = function(_t: number)
			return 1.0
		end })
		sc.home(6.4, 6.8)
		sc.every(function(t: number)
			local s = g(t)
			local live = t > 0.3 and t < BURST
			local spin = t * 2.4
			core:place(sc.cf(BH.X, BH.Y, BH.Z), s)
			disk:place(sc.cf(BH.X, BH.Y, BH.Z) * CFrame.Angles(0.42, 0, 0.18) * CFrame.Angles(0, spin, 0), s)
			inner:place(sc.cf(BH.X, BH.Y, BH.Z) * CFrame.Angles(0.42, 0, 0.18) * CFrame.Angles(0, -spin * 1.6, 0), s)
			halo:place(sc.cf(BH.X, BH.Y, BH.Z + 0.2) * CFrame.Angles(0, 0, spin * 0.3), s * (1 + 0.05 * math.sin(t * 9)))
			for _, p in { core, disk, inner, halo } do
				p:alpha(if live then 0 else 1)
			end
			purple.Brightness = if live then 1.2 + 0.8 * sc.smooth(1, 3, t) else 0
			-- ondes qui se resserrent
			for i, r in rings do
				local act = t > 0.9 and t < 3.55
				local k = ((t - 0.9 - i * 0.19) % 0.95) / 0.95
				local rad = 1.6 + 15 * (1 - k) ^ 1.5
				r:place(sc.cf(BH.X, BH.Y, BH.Z) * CFrame.Angles(math.pi / 2 + 0.25 * math.sin(i), 0.3 * math.cos(i * 2), 0), V(rad, 1.6, rad))
				r:alpha(if act and t > 0.9 + i * 0.19 then 0.2 + 0.8 * (1 - math.sin(math.pi * k)) else 1)
			end
			-- rochers en spirale
			for i, r in rocks do
				local u = (t - r.t0) / r.dur
				if u > 0 and u < 1 then
					local rad = r.r0 * (1 - u) ^ 1.3
					local a = r.a0 + u * 5.5
					r.p:place(sc.cf(BH.X + rad * math.cos(a), BH.Y + rad * math.sin(a) * 0.55, BH.Z + rad * math.sin(a) * 0.3) * CFrame.Angles(t * 3 + i, t * 2, 0), r.s * (0.3 + 0.7 * (1 - u)))
					r.p:alpha(0)
				else
					r.p:alpha(1)
				end
			end
			sc.rate(suck, if t > 1.0 and t < 3.4 then 60 else 0)
			-- lui : il résiste, il est aspiré, recraché
			if t < 2.6 then
				car.z = pull(t)
				car.dpitch = -0.06 * sc.smooth(1.0, 1.4, t)
				car.droll = 0.03 * math.sin(t * 55) * sc.smooth(0.9, 1.2, t)
				smoke.Parent.CFrame = sc.cf(car.x, 0.3, car.z + 1.5)
				sc.rate(smoke, if t > 1.0 then 40 else 0)
			elseif t < BURST then
				local k = liftK(t)
				local p = V(0, 0, -2.8):Lerp(BH, k)
				car.x, car.y, car.z = p.X, p.Y + 2.5 * math.sin(math.pi * k), p.Z
				car.roll = TAU * 1.6 * k
				car.pitch = 0.8 * k
				car.hide = if t > SWALLOW - 0.06 then 1 else 0
				sc.rate(smoke, 0)
			elseif t < LANDT then
				local k = outK(t)
				local p = BH:Lerp(V(0, 0, 1.5), k)
				car.x, car.y, car.z = p.X, p.Y + 5 * math.sin(math.pi * k), p.Z
				car.roll = 0
				car.pitch = -TAU * k
				car.hide = 0
			elseif t < DONUT then
				car.x, car.y, car.z, car.pitch = 0, 0, 1.5, 0
			end
			if t >= DONUT then
				smoke.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
				sc.rate(smoke, if t < 6.4 then 60 else 0)
			end
			car.dy = sc.bounce(t, LANDT, 0.3, 16)
			overlay(sc, skin)
			sc.ghostAlpha(skin, if t > BURST and car.hide == 0 then 0.15 + 0.85 * sc.smooth(BURST, 5.9, t) else 1)
			local dark = sc.smooth(SWALLOW - 0.1, SWALLOW + 0.1, t) * (1 - sc.smooth(BURST - 0.02, BURST + 0.02, t))
			sc.expose(-0.2 - 1.3 * dark)
		end)
		sc.on(0.3, function()
			sc.sfx("sub", 0.5, 0.6, 1.6)
			sc.sfx("suck", 0.4, 0.5, 1.4)
		end)
		sc.on(1.0, function()
			sc.sfx("riserLong", 0.45, 0.6, 2.4)
			sc.sfx("powered", 0.4, 0.7, 0.8)
		end)
		sc.on(2.6, function()
			sc.sfx("whoosh", 0.5, 0.6, 1.0)
		end)
		sc.on(SWALLOW, function()
			sc.sfx("suck", 0.6, 0.8, 0.5)
			sc.flash(C(60, 20, 90), 0.5, 0.25)
		end)
		sc.on(3.95, function()
			sc.sfx("low", 0.45, 0.6, 0.4)
		end)
		sc.on(BURST, function()
			sc.flash(C(230, 200, 255), 1.0, 0.45)
			sc.sfx("boom", 0.7, 0.7, 1.4)
			sc.sfx("bighit", 0.6, 0.8, 1.0)
			sc.shake(3.4)
			sc.ring(BH, C(200, 140, 255), 2, 30, 0.7, 4)
			sc.ring(V(0, 0.2, 0), C(170, 110, 255), 2, 22, 0.6, 3, 0.1)
			sc.debris(BH, 18, NAMES, C(120, 112, 140), 30, 1.0, 0.8)
			sc.sparks(BH, C(210, 170, 255), 60, 26, 0.5, 0.9, 0)
		end)
		sc.on(LANDT, function()
			sc.sfx("bighit", 0.55, 0.9, 0.8)
			sc.dust(V(0, 0.3, 1.5), C(110, 90, 150), 20, 10, 3, 0.6)
		end)
		sc.on(DONUT, function()
			sc.sfx("powered", 0.5, 0.8, 1.0)
		end)
		local P = E.vtrack({ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 3, 25), E.inOutSine }, { 2.6, V(3, 3.6, 24), E.inOutSine }, { SWALLOW, V(0, 6, 25), E.inOutSine }, { BURST, V(0, 6, 25) }, { LANDT, V(0, 4, 22), E.inOutSine }, { 6.3, V(0, 7, 18), E.inOutSine }, { 6.8, V(0, 3.6, 22), E.inOutSine }, { 7.2, V(0, 4, 22) } })
		local Lk = E.vtrack({ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 5, -5) }, { 2.6, V(0, 4, -3) }, { SWALLOW, V(0, 8, -9) }, { BURST, V(0, 8, -9) }, { LANDT, V(0, 1.6, 0) }, { 6.3, V(0, 0, -1) }, { 6.8, V(0, 1.6, 0) } })
		local F = E.track({ { 0, 42 }, { 0.6, 56 }, { 2.6, 58 }, { SWALLOW, 52 }, { BURST, 60 }, { LANDT, 54 }, { 6.3, 52 }, { 6.8, 42 } })
		local R = E.track({ { 0, 0 }, { 1.0, 0 }, { SWALLOW, 0.3, E.inOutSine }, { BURST, 0.34 }, { BURST + 0.35, 0, E.outBack } })
		sc.cam(function(t: number)
			return P(t), Lk(t), F(t), R(t)
		end)
	end,
}

---------------------------------------------------------------------------------------------------
-- Astral Sovereign (Divin) : il devient le soleil d'un système. Une couronne d'or descend sur lui ;
-- autour, six orbites s'allument une à une et leurs planètes s'y mettent à tourner. Elles s'alignent
-- derrière lui, un rayon du ciel les traverse et le couronne. Il part alors faire le tour de son
-- système entre les planètes, revient au centre ; elles se resserrent en spirale puis filent au ciel.
Z.astral_sovereign = {
	ground = DEEPG,
	sky = SPACE,
	needs = { "AstralCrown", "OrbitRing", "PlanetGas", "PlanetRinged", "PlanetOcean", "PlanetLava", "PlanetRock", "PlanetIce", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		spaceMood(sc)
		stars(sc, 22, 7.3)
		local _, _, H = carSize(sc)
		local CEN = V(0, 1.6, 0)
		local TILT = CFrame.Angles(0.3, 0, 0.12)
		local DEF = { { "PlanetRock", 5.5, 0.75, 1.5 }, { "PlanetLava", 7.6, 0.95, 1.15 }, { "PlanetOcean", 9.8, 1.15, 0.92 }, { "PlanetRinged", 12.2, 1.45, 0.74 }, { "PlanetGas", 14.6, 1.75, 0.6 }, { "PlanetIce", 17, 1.2, 0.5 } }
		local ALIGN, BEAM, UNALIGN, LAP0, LAP1, SPIRAL, FLING = 3.3, 3.85, 4.3, 4.4, 6.25, 6.25, 6.7
		local planets = {}
		for i, d in DEF do
			local p = sc.prop(d[1])
			p:alpha(1)
			local orb = sc.prop("OrbitRing")
			orb:tint(C(200, 214, 255))
			orb:alpha(1)
			planets[i] = { p = p, orb = orb, r = d[2], s = d[3], spd = d[4], ang = i * 1.9, t0 = 0.6 + 0.32 * (i - 1), pos = V(0, 0, 0), flung = false }
		end
		local crown = sc.prop("AstralCrown")
		local crownY = E.track({ { 0.2, 16 }, { 1.0, 0, E.outBack } })
		local skin = sc.ghost(C(255, 206, 90), Enum.Material.Neon, 1)
		local sunLight = sc.light(CEN, C(255, 210, 120), 26, 0)
		local beam = ray(sc, C(255, 236, 180), 1)
		local trail = sc.sparks(V(0, 0.4, 0), C(255, 220, 130), 0, 2, 0.45, 0.7, 0)
		sc.drive(sc.path({ { LAP0, 0, 0 }, { 4.7, 6, 2 }, { 5.0, 8.6, -3 }, { 5.3, 3, -7.6 }, { 5.6, -5, -6.4 }, { 5.85, -8.2, -1 }, { 6.05, -4.2, 3 }, { LAP1, 0, 0 } }), LAP0, LAP1, { bank = 0.07, drift = function(_t: number)
			return 0.3
		end })
		sc.home(LAP1, 6.7)
		sc.every(function(t: number, dt: number)
			local align = sc.smooth(ALIGN, ALIGN + 0.45, t) * (1 - sc.smooth(UNALIGN, UNALIGN + 0.4, t))
			local squeeze = sc.smooth(SPIRAL, FLING, t)
			for i, pl in planets do
				pl.ang += dt * pl.spd * (1 - align) * (1 + 3 * squeeze)
				local a = pl.ang
				local target = sc.near(a, -math.pi / 2)
				a = a + (target - a) * E.inOutCubic(align)
				local appear = E.outBack(math.clamp((t - pl.t0) / 0.4, 0, 1))
				local r = pl.r * (1 - 0.72 * squeeze)
				local lp = TILT * V(r * math.cos(a), 0, 0.8 * r * math.sin(a))
				local pos = CEN + lp
				if t > FLING then
					local u = t - FLING - (i - 1) * 0.05
					if u > 0 then
						pos += V(0, u * u * 70, -u * 12)
					end
				end
				pl.pos = pos
				pl.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(0.3, t * (0.8 + i * 0.2), 0), math.max(0.01, pl.s * appear))
				pl.p:alpha(if t > pl.t0 and t < 7.3 then 0 else 1)
				local ok = sc.smooth(pl.t0 - 0.1, pl.t0 + 0.3, t) * (1 - sc.smooth(SPIRAL, FLING, t))
				pl.orb:place(sc.cf(CEN.X, CEN.Y, CEN.Z) * TILT, V(pl.r * (0.3 + 0.7 * appear), 1, 0.8 * pl.r * (0.3 + 0.7 * appear)))
				pl.orb:alpha(1 - ok * (0.55 + 0.45 * align))
			end
			-- couronne et soleil
			local bob = 0.15 * math.sin(t * 3)
			local flare = 1 + 0.5 * sc.hop(t, BEAM, 0.5, 1)
			crown:place(sc.cf(car.x, car.y + H + 1.2 + crownY(t) + bob, car.z) * CFrame.Angles(0, t * 1.1, 0), 0.62 * flare)
			crown:alpha(if t > 0.2 and t < 7.25 then 0 else 1)
			overlay(sc, skin)
			sc.ghostAlpha(skin, 0.78 - 0.18 * math.sin(t * 4) * sc.smooth(0.3, 1, t) - 0.3 * sc.hop(t, BEAM, 0.6, 1) + 0.22 * sc.smooth(6.6, 7.0, t))
			sunLight.Parent.CFrame = sc.cf(car.x, car.y + 2, car.z)
			sunLight.Brightness = 1.4 * sc.smooth(0.3, 1.0, t) + 2.5 * sc.hop(t, BEAM, 0.6, 1)
			-- rayon d'alignement : du ciel, à travers les planètes, jusqu'à lui
			local bk = sc.hop(t, BEAM - 0.1, 0.55, 1)
			if bk > 0.01 then
				local far = planets[6].pos
				aimRay(beam, sc.pos(far.X * 1.6, far.Y + 18, far.Z * 1.6), sc.pos(car.x, H + 0.5, car.z), 0.9 * bk, 1 - 0.75 * bk)
			else
				beam.Transparency = 1
			end
			trail.Parent.CFrame = sc.cf(car.x, 0.4, car.z)
			sc.rate(trail, if t > LAP0 and t < LAP1 then 60 else 0)
			-- un lent tour sur lui-même pendant que le système s'allume
			if t > 0.8 and t < 2.9 then
				car.yaw += dt * 1.2 * sc.smooth(0.8, 1.2, t) * (1 - sc.smooth(2.5, 2.9, t))
			elseif t >= 2.9 and t < LAP0 then
				car.yaw += (sc.near(car.yaw, 0) - car.yaw) * math.min(1, dt * 4)
			end
			car.dy = sc.hop(t, BEAM, 0.4, 1.1) + sc.bounce(t, BEAM + 0.4, 0.18, 18) + 0.2 * sc.smooth(0.8, 1.2, t) * (1 - sc.smooth(2.6, 2.9, t))
		end)
		sc.on(0.2, function()
			sc.sfx("choir", 0.4, 1.0, 2.4)
		end)
		sc.on(1.0, function()
			sc.sfx("chime", 0.45, 0.8, 1.0)
			sc.ring(V(0, H + 1.4, 0), C(255, 210, 110), 0.5, 5, 0.5, 1)
		end)
		for i, pl in planets do
			sc.on(pl.t0, function()
				sc.sfx("ding", 0.35, 0.8 + i * 0.1, 0.7)
			end)
		end
		sc.on(ALIGN, function()
			sc.sfx("riserLong", 0.45, 0.9, 1.4)
		end)
		sc.on(BEAM, function()
			sc.flash(C(255, 240, 200), 0.6, 0.4)
			sc.sfx("triumph", 0.55, 1.0, 1.6)
			sc.sfx("bighit", 0.5, 1.0, 0.8)
			sc.ring(V(0, 0.2, 0), C(255, 214, 120), 2, 22, 0.6, 3)
			sc.sparks(V(0, H + 2, 0), C(255, 230, 150), 50, 18, 0.5, 0.9, 6)
			sc.shake(1.4)
		end)
		sc.on(LAP0, function()
			sc.sfx("zip", 0.5, 1.0, 0.7)
		end)
		sc.on(SPIRAL, function()
			sc.sfx("suck", 0.45, 1.2, 0.6)
		end)
		sc.on(FLING, function()
			sc.sfx("whoosh", 0.55, 1.1, 0.9)
			sc.sfx("chimes", 0.5, 1.0, 1.2)
			sc.flash(C(255, 240, 210), 0.35, 0.3)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 9, 26), E.inOutSine }, { ALIGN, V(4, 11, 28), E.inOutSine }, { BEAM, V(0, 7, 27), E.inOutSine }, { LAP0, V(0, 10, 29), E.inOutSine }, { LAP1, V(-3, 10, 29), E.inOutSine }, { 7.2, V(0, 3.6, 22), E.inOutSine }, { 8.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 1.5, -2) }, { ALIGN, V(0, 2, -3) }, { BEAM, V(0, 4, -4) }, { LAP0, V(0, 1, -3) }, { LAP1, V(0, 2, -2) }, { 7.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 58 }, { ALIGN, 62 }, { BEAM, 58 }, { LAP0, 62 }, { LAP1, 60 }, { 7.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Moonlit Empress (Divin) : un immense croissant de lune se lève derrière elle et lâche une pluie
-- d'étoiles d'argent qui se posent en deux rangées : une allée d'honneur. Elle s'incline ; un
-- diadème descend se poser sur son toit. Le rayon de la lune la soulève pour une lente révolution,
-- puis elle remonte l'allée au pas, les étoiles jaillissant en fontaines à son passage, fait demi-tour
-- et revient. Les étoiles remontent au ciel, la lune se couche.
Z.moonlit_empress = {
	ground = { color = C(96, 98, 130), mat = Enum.Material.Slate },
	sky = { C(6, 8, 28), C(34, 40, 92), C(120, 120, 180) },
	needs = { "Crescent", "SilverStar", "Tiara", "LightCone", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		spaceMood(sc)
		sc.expose(-0.4)
		stars(sc, 18, 7.2)
		local L, W, H = carSize(sc)
		local moon = sc.prop("Crescent")
		moon:tint(C(150, 172, 236))
		local moonY = E.track({ { 0.1, -14 }, { 1.4, 11, E.outCubic }, { 6.8, 11 }, { 7.5, -14, E.inCubic } })
		local MZ = -27
		local BOW, CROWN, LIFT, DOWN, PAR0, PAR1, RISE = 2.0, 2.6, 3.4, 4.6, 5.0, 6.75, 6.75
		local rows = {}
		for i = 1, 20 do
			local side = if i % 2 == 0 then 1 else -1
			local k = math.floor((i - 1) / 2)
			local p = sc.prop("SilverStar")
			p:alpha(1)
			local tl = 1.15 + k * 0.17 + (if side > 0 then 0.06 else 0)
			rows[i] = { p = p, x = side * (W * 0.5 + 2.6), z = 2.5 - k * 2.0, tl = tl, burst = false, ph = rnd(i, 3) * TAU }
		end
		local tiara = sc.prop("Tiara")
		local tiaraDrop = E.track({ { CROWN, 12 }, { CROWN + 0.7, 0, E.outBounce } })
		local beam = sc.prop("LightCone")
		beam:tint(C(220, 228, 255))
		beam:set({ Transparency = 0.88 })
		local moonLight = sc.light(V(0, 10, MZ + 4), C(210, 220, 255), 40, 0)
		local carLight = sc.light(V(0, 3, 0), C(220, 230, 255), 14, 0)
		local fountain = sc.sparks(V(0, 0.5, 0), C(230, 236, 255), 0, 9, 0.35, 0.8, 18)
		local column = sc.sparks(V(0, 0.4, 0), C(230, 236, 255), 0, 2, 0.4, 1.0, -6)
		local liftY = E.track({ { LIFT, 0 }, { 3.9, 2.6, E.outCubic }, { 4.3, 2.8 }, { DOWN, 0, E.inOutSine } })
		local turn = E.track({ { LIFT, 0 }, { DOWN, TAU, E.inOutSine } })
		sc.drive(sc.path({ { PAR0, 0, 0 }, { 5.6, 0, -7 }, { 5.95, 0, -12.5 }, { 6.2, 2.4, -15.6 }, { 6.4, 0, -17.2 }, { 6.58, -2.4, -15.6 }, { PAR1, -0.8, -13 } }), PAR0, PAR1, { bank = 0.04 })
		local back = sc.path({ { PAR1, -0.8, -13 }, { 7.3, 0, 0 } })
		sc.drive(back, PAR1, 7.3, { reverse = true })
		sc.home(7.3, 7.6)
		sc.every(function(t: number)
			local my = moonY(t)
			moon:place(sc.cf(-6, my + 2, MZ) * CFrame.Angles(0, 0, -0.45 + 0.04 * math.sin(t * 0.8)), V(2.1, 2.1, 0.6))
			moon:alpha(if t > 0.1 and t < 7.5 then 0 else 1)
			moonLight.Parent.CFrame = sc.cf(0, my, MZ + 6)
			moonLight.Brightness = 0.8 * sc.smooth(0.4, 1.4, t)
			-- pluie et allée d'étoiles
			for i, s in rows do
				local fall = (t - (s.tl - 0.55)) / 0.55
				local y: number
				if fall < 1 then
					y = 26 - 25.2 * math.clamp(fall, 0, 1) ^ 2
				else
					y = 0.8 + 0.15 * math.sin(t * 3 + s.ph)
				end
				local up = math.max(0, t - (RISE + i * 0.02))
				y += up * up * 60
				local near = math.max(0, 1 - math.abs(car.z - s.z) / 2.2) * (if t > PAR0 and t < 7.3 then 1 else 0)
				s.p:place(sc.cf(s.x, y, s.z) * CFrame.Angles(0, t * 1.5 + s.ph, 0), 0.62 * (1 + 0.5 * near))
				s.p:alpha(if fall > 0 and t < 7.35 then 0 else 1)
				if near > 0.7 and not s.burst then
					s.burst = true
					fountain.Parent.CFrame = sc.cf(s.x, 0.8, s.z)
					sc.emit(fountain, 18)
				end
			end
			-- diadème
			local cc = fullCF(sc)
			local ty = tiaraDrop(t)
			tiara:place(cc * CFrame.new(0, H * 0.94 + ty, 0.2) * CFrame.Angles(0, if ty > 0.05 then t * 3 else 0, 0), math.clamp(W / 5, 0.55, 0.9))
			tiara:alpha(if t > CROWN and t < 7.3 then 0 else 1)
			-- rayon de lune qui la soulève
			local bk = sc.smooth(LIFT - 0.2, LIFT, t) * (1 - sc.smooth(DOWN - 0.1, DOWN + 0.2, t))
			local from, to = sc.pos(0, my, MZ), sc.pos(car.x, 0, car.z)
			beam:place(CFrame.lookAt(from, to) * CFrame.Angles(-math.pi / 2, 0, 0), V(4.4, (to - from).Magnitude, 4.4))
			beam:alpha(1 - bk)
			column.Parent.CFrame = sc.cf(car.x, 0.4, car.z)
			sc.rate(column, 60 * bk)
			carLight.Parent.CFrame = sc.cf(car.x, car.y + 3, car.z)
			carLight.Brightness = 0.5 * sc.smooth(CROWN, CROWN + 0.5, t)
			-- révérence, révolution dans le rayon
			local bow = sc.smooth(BOW, BOW + 0.25, t) * (1 - sc.smooth(CROWN + 0.5, CROWN + 0.8, t))
			car.dpitch = -0.14 * bow
			car.dy = -0.3 * bow + liftY(t) + sc.bounce(t, DOWN, 0.16, 14) + sc.bounce(t, CROWN + 0.7, 0.12, 20)
			car.dyaw = turn(t)
			car.droll = 0.06 * math.sin(t * 2.6) * bk
		end)
		sc.on(0.1, function()
			sc.sfx("shimmer", 0.45, 0.7, 2.0)
		end)
		sc.on(1.0, function()
			sc.sfx("sparkle", 0.5, 0.9, 1.8)
		end)
		for i = 1, 10 do
			sc.on(1.15 + (i - 1) * 0.17, function()
				sc.sfx("ding", 0.3, 0.9 + i * 0.05, 0.4)
			end)
		end
		sc.on(BOW, function()
			sc.sfx("choir", 0.45, 1.0, 2.0)
		end)
		sc.on(CROWN + 0.7, function()
			sc.sfx("chimes", 0.5, 1.1, 1.0)
			sc.sparks(V(0, H + 0.5, 0), C(200, 240, 255), 24, 8, 0.35, 0.6, 0)
		end)
		sc.on(LIFT, function()
			sc.sfx("angels", 0.5, 1.0, 1.6)
		end)
		sc.on(PAR0, function()
			sc.sfx("triumph", 0.5, 0.9, 1.8)
		end)
		sc.on(RISE, function()
			sc.sfx("sparkle", 0.5, 1.2, 1.0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 4.4, 27), E.inOutSine }, { BOW, V(0, 4.6, 24), E.inOutSine }, { CROWN + 0.6, V(4, 4.4, 15), E.inOutSine }, { DOWN, V(-4, 5, 16), E.inOutSine }, { PAR0, V(0, 6, 22), E.inOutSine }, { 6.4, V(0, 10, 16), E.inOutSine }, { 7.4, V(0, 3.6, 22), E.inOutSine }, { 8.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 8, -10) }, { BOW, V(0, 4, -6) }, { CROWN + 0.6, V(0, 2.4, 0) }, { DOWN, V(0, 3, 0) }, { PAR0, V(0, 2, -4) }, { 6.4, V(0, 1, -11) }, { 7.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 58 }, { BOW, 56 }, { CROWN + 0.6, 46 }, { DOWN, 48 }, { PAR0, 56 }, { 6.4, 56 }, { 7.4, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Omnipotence Prime (Divin) : le ciel se fend d'une faille blanche. Un mur d'éclats d'espace se
-- disloque et quatre fenêtres s'ouvrent sur d'autres dimensions ; dans chacune, une autre version
-- de lui (or, glace, magma, néant) bouge à sa façon. Les fenêtres volent en éclats, les quatre
-- doubles en sortent, tournent autour de lui et fusionnent un à un dans sa carrosserie sous un
-- cœur de prisme. Nova arc-en-ciel, il bondit en vrille ; la faille se referme.
Z.omnipotence_prime = {
	ground = { color = C(60, 56, 84), mat = Enum.Material.Slate },
	sky = { C(4, 2, 14), C(26, 12, 54), C(110, 60, 170) },
	needs = { "Rift", "RiftGlow", "SpaceShard1", "SpaceShard2", "SpaceShard3", "SpaceShard4", "SpaceShardEdge1", "SpaceShardEdge2", "SpaceShardEdge3", "SpaceShardEdge4", "DimFrame", "PrismCore", "StarNode" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(120, 110, 160), outdoor = C(120, 110, 160), ccTint = C(240, 236, 255) })
		sc.expose(-0.1)
		stars(sc, 18, 7.2, C(230, 220, 255))
		local _, _, H = carSize(sc)
		local SHATTER, FUSE, NOVA, SEAL = 4.4, 5.55, 6.4, 6.6
		local rift, riftGlow = sc.prop("Rift"), sc.prop("RiftGlow")
		local riftK = E.track({ { 0.2, 0 }, { 0.9, 1, E.outCubic }, { SEAL, 1 }, { 7.25, 0, E.inCubic } })
		local riftLight = sc.light(V(0, 10, -16), C(230, 220, 255), 40, 0)
		local shards = {}
		for i = 1, 4 do
			local p, e = sc.prop("SpaceShard" .. i), sc.prop("SpaceShardEdge" .. i)
			p:tint(C(70, 40, 140))
			p:set({ Transparency = 0.25 })
			p:alpha(1)
			e:alpha(1)
			shards[i] = { p = p, e = e, x0 = -4.5 + (i - 1) * 3, dir = if i <= 2 then -1 else 1, spin = (rnd(i, 7) - 0.5) * 2 }
		end
		local DIMS = {
			{ C(255, 196, 70), V(-14, 4.6, -9), "spin" },
			{ C(160, 226, 255), V(-6.5, 10.5, -17), "slide" },
			{ C(255, 86, 30), V(6.5, 10.5, -17), "hop" },
			{ C(80, 40, 120), V(14, 4.6, -9), "roll" },
		}
		local CAM = V(0, 5, 24)
		local frames = {}
		for i, d in DIMS do
			local f = sc.prop("DimFrame")
			f:tint(d[1], "edge")
			f:tint(d[1]:Lerp(C(20, 10, 40), 0.75), "pane")
			f:set({ Transparency = 0.45 }, "pane")
			f:alpha(1)
			local g = sc.ghost(d[1], Enum.Material.Neon, 1)
			local open = 1.9 + (i - 1) * 0.32
			frames[i] = { f = f, g = g, col = d[1], at = d[2], kind = d[3], open = open, fuse = FUSE + (i - 1) * 0.24, gp = d[2] }
		end
		local prism = sc.prop("PrismCore")
		prism:alpha(1)
		local prismLight = sc.light(V(0, H + 3, 0), WHITE, 20, 0)
		local spinUp = E.track({ { NOVA, 0 }, { NOVA + 0.55, TAU, E.outCubic } })
		sc.every(function(t: number, dt: number)
			-- faille
			local rk = riftK(t)
			local flick = 1 + 0.08 * math.sin(t * 23)
			rift:place(sc.cf(0, 12, -24), V(1.8 * rk * flick, 2.1 * rk, 1.8))
			riftGlow:place(sc.cf(0, 12, -23.8), V(2.6 * rk * flick, 2.1 * rk, 2.6))
			rift:alpha(if rk > 0.01 then 0 else 1)
			riftGlow:alpha(if rk > 0.01 then 0.2 else 1)
			riftLight.Brightness = 1.8 * rk + 3 * sc.hop(t, NOVA, 0.5, 1)
			-- mur d'éclats qui se disloque
			for i, s in shards do
				local show = sc.smooth(0.8, 1.1, t) * (1 - sc.smooth(SHATTER - 0.2, SHATTER, t))
				local apart = E.inOutCubic(math.clamp((t - 1.3) / 1.0, 0, 1))
				local x = s.x0 * 1.7 + s.dir * apart * (7 + i)
				local cf = sc.cf(x, 6.4 + 2 * apart * math.sin(i * 2.1), -13 + apart * 2) * CFrame.Angles(0, s.spin * apart, s.spin * apart * 0.6)
				s.p:place(cf, 1.55)
				s.e:place(cf, 1.55)
				s.p:alpha(if show > 0.01 then 1 - show else 1)
				s.e:alpha(if show > 0.01 then 1 - show else 1)
			end
			-- fenêtres et doubles
			local cc = sc.car
			for i, fr in frames do
				local pop = E.outBack(math.clamp((t - fr.open) / 0.4, 0, 1))
				local live = t > fr.open and t < SHATTER
				local fcf = CFrame.lookAt(sc.pos(fr.at.X, fr.at.Y, fr.at.Z), sc.pos(CAM.X, fr.at.Y, CAM.Z)) * FACE
				fr.f:place(fcf, 2.1 * pop)
				fr.f:alpha(if live then 0 else 1)
				local u = t - fr.open
				local gp: Vector3
				local yaw, pitch, roll = sc.heading(CAM.X - fr.at.X, CAM.Z - fr.at.Z) - 0.9, 0, 0
				if t < SHATTER then
					gp = fr.at + V(0, -2.2, 0.6)
					if fr.kind == "spin" then
						yaw += u * 2.4
					elseif fr.kind == "slide" then
						gp += V(2.2 * math.sin(u * 3.2), 0, 0)
						yaw += 0.9 + 0.5 * math.cos(u * 3.2)
					elseif fr.kind == "hop" then
						gp += V(0, 1.6 * math.abs(math.sin(u * 4.5)), 0)
						pitch = 0.25 * math.cos(u * 4.5)
					else
						roll = u * 2.2
						gp += V(0, 1.2, 0)
					end
				else
					-- sortie, ronde autour de lui, fusion
					local o = math.clamp((t - SHATTER) / 0.45, 0, 1)
					local a = (t - SHATTER) * 2.6 + i * TAU / 4
					local rad = 8 - 4 * sc.smooth(SHATTER + 0.5, fr.fuse, t)
					local orbit = V(rad * math.cos(a), 1.2 + 0.8 * math.sin(t * 3 + i), rad * math.sin(a) * 0.8)
					local start = fr.at + V(0, -2.2, 0.6)
					gp = start:Lerp(orbit, E.inOutCubic(o))
					yaw = a + math.pi
					local fz = E.inCubic(math.clamp((t - (fr.fuse - 0.3)) / 0.3, 0, 1))
					gp = gp:Lerp(V(cc.x, cc.y, cc.z), fz)
					yaw = yaw + (sc.near(yaw, cc.yaw) - yaw) * fz
				end
				fr.gp = gp
				sc.poseGhost(fr.g, gp.X, gp.Y, gp.Z, yaw, pitch, roll)
				local ga = if t > fr.open + 0.15 and t < fr.fuse then 0.15 else 1
				sc.ghostAlpha(fr.g, ga)
			end
			-- prisme
			local pk = E.outBack(math.clamp((t - 5.1) / 0.4, 0, 1)) * (1 - sc.smooth(NOVA, NOVA + 0.15, t))
			prism:place(sc.cf(cc.x, H + 3.4 + 0.2 * math.sin(t * 4), cc.z) * CFrame.Angles(0, t * 3, 0.2), math.max(0.01, 1.1 * pk))
			prism:alpha(if pk > 0.01 then 0 else 1)
			prismLight.Brightness = 2.4 * pk
			local hue = (t * 0.6) % 1
			prism:tint(Color3.fromHSV(hue, 0.35, 1))
			-- lui : il regarde chaque fenêtre s'ouvrir
			if t < SHATTER then
				local look = 0
				for _, fr in frames do
					if t > fr.open - 0.1 then
						look = sc.heading(fr.at.X, fr.at.Z)
					end
				end
				if t < 1.8 then
					look = 0
				end
				local target = sc.near(car.yaw, look * 0.55)
				car.yaw += (target - car.yaw) * math.min(1, dt * 4)
			else
				car.yaw += (sc.near(car.yaw, 0) - car.yaw) * math.min(1, dt * 5)
			end
			local hops = 0
			for _, fr in frames do
				hops += sc.hop(t, fr.open, 0.22, 0.4) + sc.hop(t, fr.fuse, 0.2, 0.5)
			end
			car.dy = hops + sc.hop(t, NOVA, 0.6, 2.4) + sc.bounce(t, NOVA + 0.6, 0.2, 16)
			car.dyaw = spinUp(t)
			car.droll = 0.05 * math.sin(t * 50) * sc.smooth(FUSE - 0.2, FUSE, t) * (1 - sc.smooth(NOVA - 0.1, NOVA, t))
		end)
		sc.on(0.2, function()
			sc.sfx("thunder", 0.5, 0.6, 1.6)
			sc.flash(C(240, 236, 255), 0.4, 0.3)
			sc.shake(1.2)
		end)
		sc.on(0.8, function()
			sc.sfx("powered", 0.45, 0.7, 1.0)
		end)
		sc.on(1.3, function()
			sc.sfx("clack", 0.5, 0.7, 0.6)
			sc.sfx("whoosh", 0.4, 0.6, 1.0)
		end)
		for i, fr in frames do
			sc.on(fr.open, function()
				sc.sfx("shimmer", 0.4, 0.8 + i * 0.12, 0.9)
				sc.ring(fr.at, fr.col, 1, 8, 0.4, 1.2)
			end)
			sc.on(fr.fuse, function()
				sc.flash(fr.col, 0.4, 0.2)
				sc.sfx("ding", 0.5, 0.9 + i * 0.1, 0.6)
				sc.sparks(V(car.x, 1.5, car.z), fr.col, 24, 10, 0.4, 0.5, 0)
			end)
		end
		sc.on(SHATTER, function()
			sc.sfx("bighit", 0.6, 1.1, 0.9)
			sc.sfx("sparkle", 0.5, 0.8, 1.0)
			sc.shake(1.6)
			for _, fr in frames do
				sc.debris(fr.at, 8, { "SpaceShard1", "SpaceShard2", "SpaceShard3", "SpaceShard4" }, fr.col, 16, 0.35, 0.7)
			end
		end)
		sc.on(5.1, function()
			sc.sfx("riserLong", 0.5, 1.0, 1.4)
		end)
		sc.on(NOVA, function()
			sc.flash(WHITE, 1.0, 0.5)
			sc.sfx("boom", 0.6, 1.0, 1.2)
			sc.sfx("triumph", 0.55, 1.0, 1.6)
			sc.shake(2.6)
			sc.ring(V(0, 0.2, 0), C(255, 196, 70), 2, 18, 0.6, 3, 0)
			sc.ring(V(0, 0.6, 0), C(160, 226, 255), 2, 22, 0.65, 3, 0.07)
			sc.ring(V(0, 1.0, 0), C(255, 86, 30), 2, 26, 0.7, 3, 0.14)
			sc.ring(V(0, 1.4, 0), C(180, 120, 255), 2, 30, 0.75, 3, 0.21)
			sc.sparks(V(0, H + 3, 0), WHITE, 60, 26, 0.5, 0.9, 6)
		end)
		sc.on(SEAL, function()
			sc.sfx("suck", 0.45, 0.9, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 5, 27), E.inOutSine }, { 1.8, V(0, 6.5, 29), E.inOutSine }, { SHATTER, V(2, 7, 29), E.inOutSine }, { FUSE, V(0, 5, 21), E.inOutSine }, { NOVA, V(0, 4.4, 19), E.inOutSine }, { 7.3, V(0, 5, 24), E.inOutSine }, { 7.6, V(0, 3.6, 22), E.inOutSine }, { 8.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 10, -18) }, { 1.8, V(0, 7, -10) }, { SHATTER, V(0, 6, -8) }, { FUSE, V(0, 2.4, 0) }, { NOVA, V(0, 3, 0) }, { 7.3, V(0, 2, -2) }, { 7.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 58 }, { 1.8, 64 }, { SHATTER, 62 }, { FUSE, 54 }, { NOVA, 56 }, { 7.3, 52 }, { 7.6, 42 } }
		)
	end,
}

return Z
