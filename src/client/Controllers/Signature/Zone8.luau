--!strict
-- Scènes signature de la zone 8, Temple céleste : une mise en scène par voiture.
-- Accessoires Blender : blender/scenekit_z8.py. Moteur et repère : voir Signature/init.luau.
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

local Z: { [string]: any } = {}

local MARBLEC = C(236, 232, 220)
local SKYB = C(158, 214, 255)
local SPIRITC = C(140, 230, 255)
local ROYAL = C(52, 76, 200)
local CLOUDG = { color = C(176, 180, 206), mat = Enum.Material.Sand }
local GLORYG = { color = C(196, 176, 140), mat = Enum.Material.Sand }
local HEAVEN = { C(70, 126, 214), C(160, 196, 240), C(255, 228, 176) }
local GLORY = { C(150, 110, 60), C(236, 196, 128), C(255, 244, 214) }
local STORMSKY = { C(18, 22, 42), C(56, 62, 96), C(124, 134, 168) }

local function smoothK(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local function heavenMood(sc: any)
	sc.mood({ ambient = C(206, 204, 200), outdoor = C(206, 204, 200), ccTint = C(255, 248, 236) })
	sc.expose(-0.15)
end
-- îles flottantes et bancs de nuages au loin : ils montent au début et s'effacent à out
local function heavenDecor(sc: any, out: number)
	local list = {
		{ "SkyIsle", -24, 9, -23, 0.9, 20 },
		{ "SkyIsle", 23, 12, -24, 0.7, -30 },
		{ "CloudBank", -15, -1, -22, 1.3, 0 },
		{ "CloudBank", 17, -1, -24, 1.5, 10 },
	}
	local items = {}
	for i, d in list do
		local p = sc.prop(d[1])
		p:alpha(1)
		items[i] = { p = p, d = d }
	end
	sc.every(function(t: number)
		local on = sc.smooth(0.05, 0.6, t) * (1 - sc.smooth(out, out + 0.3, t))
		for i, it in items do
			local d = it.d
			local bob = 0.4 * math.sin(t * 1.2 + i)
			it.p:place(sc.cf(d[2], d[3] + bob - 3 * (1 - on), d[4]) * CFrame.Angles(0, math.rad(d[6]) + t * 0.05, 0), d[5])
			it.p:alpha(1 - on)
		end
	end)
end
-- ailes d'ange sur la voiture : rend les deux CFrame (gauche, droite) des épaules
local function carWings(sc: any, lift: number?): (CFrame, CFrame)
	local _, W, H = carSize(sc)
	local cc = fullCF(sc)
	local y = H * (lift or 0.72)
	return cc * CFrame.new(-W * 0.4, y, 0.6), cc * CFrame.new(W * 0.4, y, 0.6) * CFrame.Angles(0, math.pi, 0)
end
-- pose d'une aile : fold la replie vers l'arrière, flap la lève (radians) ; side -1 à gauche, 1 à droite
local function wingAt(base: CFrame, fold: number, flap: number, side: number): CFrame
	return base * CFrame.Angles(0, -side * fold, 0) * CFrame.Angles(0, 0, -flap)
end

---------------------------------------------------------------------------------------------------
-- Cloud Hopper (Peu commun) : trois nuages moelleux gonflent devant lui, de plus en plus haut. Il
-- saute de l'un à l'autre ; chaque nuage s'écrase sous ses roues et le renvoie plus haut. Du dernier,
-- il plonge en salto jusqu'à sa place, le nuage éclate en bouffées derrière lui.
Z.cloud_hopper = {
	ground = CLOUDG,
	sky = HEAVEN,
	needs = { "CloudPad", "CloudBank", "SkyIsle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		heavenMood(sc)
		heavenDecor(sc, 2.9)
		local PADS = { V(5, 0, -4), V(-5, 2.2, -9), V(1, 4.4, -14) }
		local TOP = 1.7
		local pads = {}
		for i = 1, 3 do
			pads[i] = { p = sc.prop("CloudPad"), born = 0.12 + 0.13 * i, land = 0.0, leave = 99.0, pop = 2.3 + (3 - i) * 0.08 }
		end
		local top = function(i: number): Vector3
			return PADS[i] + V(0, TOP, 0)
		end
		local HOPS = {
			{ 0.55, 0.95, V(0, 0, 0), top(1), 3.0, 1 },
			{ 1.05, 1.45, top(1), top(2), 4.0, 2 },
			{ 1.55, 1.95, top(2), top(3), 4.4, 3 },
			{ 2.08, 2.74, top(3), V(0, 0, 0), 5.2, 0 },
		}
		for k, h in HOPS do
			if h[6] > 0 then
				pads[h[6]].land = h[2]
			end
			if k > 1 then
				pads[HOPS[k - 1][6]].leave = h[1]
			end
		end
		pads[3].pop = 2.12
		sc.every(function(t: number, dt: number)
			-- nuages
			for i, pd in pads do
				local grow = E.outBack(math.clamp((t - pd.born) / 0.35, 0, 1))
				local popK = sc.smooth(pd.pop, pd.pop + 0.16, t)
				local sq = 1 + sc.bounce(t, pd.land, 0.36, 18, 6) - 0.22 * sc.hop(t, pd.leave - 0.14, 0.2, 1)
				local s = math.max(0.001, grow * (1 + 0.5 * popK))
				pd.p:place(sc.cf(PADS[i].X, PADS[i].Y + 0.15 * math.sin(t * 2 + i), PADS[i].Z), V(1.7 * s, 0.8 * s * sq, 1.7 * s))
				pd.p:alpha(if t < pd.born then 1 else popK)
				pd.sq = sq
			end
			-- lui : bonds de nuage en nuage
			local pos: Vector3? = nil
			local on = 0
			for k, h in HOPS do
				if t >= h[1] and t <= h[2] then
					local u = (t - h[1]) / (h[2] - h[1])
					pos = h[3]:Lerp(h[4], u) + V(0, h[5] * 4 * u * (1 - u), 0)
					local d = h[4] - h[3]
					local target = sc.near(car.yaw, if k == 4 then 0 else sc.heading(d.X, d.Z))
					car.yaw += (target - car.yaw) * math.min(1, dt * 10)
					car.pitch = if k == 4 then -TAU * E.inOutCubic(u) else 0.25 * (1 - 2 * u)
					break
				end
			end
			if not pos then
				for k, h in HOPS do
					local nxt = HOPS[k + 1]
					if h[6] > 0 and t > h[2] and nxt and t < nxt[1] then
						on = h[6]
						pos = h[4] + V(0, TOP * ((pads[on].sq or 1) - 1) + 0.15 * math.sin(t * 2 + on), 0)
						car.pitch = 0
					end
				end
			end
			if pos then
				car.x, car.y, car.z = pos.X, pos.Y, pos.Z
			elseif t > 2.74 then
				car.x, car.y, car.z, car.pitch = 0, 0, 0, 0
			end
			car.dy = sc.bounce(t, 2.74, 0.3, 16)
		end)
		sc.home(2.8, 3.0)
		for i, pd in pads do
			sc.on(pd.born, function()
				sc.sfx("tick", 0.5, 0.7 + i * 0.12, 0.3)
			end)
		end
		for k, h in HOPS do
			sc.on(h[1], function()
				sc.sfx("whoosh", 0.4, 1.0 + k * 0.08, 0.5)
				sc.dust(h[3] + V(0, 0.4, 0), C(255, 255, 255), 12, 5, 2.2, 0.6)
			end)
			sc.on(h[2], function()
				sc.sfx(if k == 4 then "bighit" else "clack", 0.45, 1.2 + k * 0.1, 0.4)
				sc.dust(h[4] + V(0, 0.3, 0), C(255, 255, 255), if k == 4 then 22 else 14, 6, 2.6, 0.6)
			end)
		end
		sc.on(2.12, function()
			sc.sfx("suck", 0.4, 1.4, 0.5)
			sc.dust(PADS[3] + V(0, 1.2, 0), C(255, 255, 255), 24, 8, 3, 0.7)
		end)
		sc.on(2.74, function()
			sc.ring(V(0, 0.15, 0), C(255, 255, 255), 1, 12, 0.5, 2)
			sc.sfx("chime", 0.45, 1.2, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(7, 6, 24), E.inOutSine }, { 1.5, V(2, 8.5, 25), E.inOutSine }, { 2.1, V(-1, 10, 22), E.inOutSine }, { 2.74, V(0, 4.4, 21), E.inOutSine }, { 3.1, V(0, 3.6, 22), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(1, 2.4, -5) }, { 1.5, V(-1, 4.5, -8) }, { 2.1, V(0, 6, -11) }, { 2.74, V(0, 1.6, 0) }, { 3.1, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 54 }, { 1.5, 56 }, { 2.1, 54 }, { 2.74, 44 }, { 3.1, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Feather Flyer (Rare) : une pluie de plumes blanches tombe en se balançant. Elles se rassemblent
-- sur ses flancs et se rangent plume à plume en deux ailes, qui battent : il décolle pour un court
-- vol plané, revient se poser, et les ailes se défont en plumes qui s'envolent.
Z.feather_flyer = {
	ground = CLOUDG,
	sky = HEAVEN,
	needs = { "Plume", "AngelWing", "CloudBank", "SkyIsle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		heavenMood(sc)
		heavenDecor(sc, 3.5)
		local N = 36
		local WS = 0.72
		local FORM, GO, LAND, BURST = 2.0, 2.25, 3.3, 3.32
		local wl, wr = sc.prop("AngelWing"), sc.prop("AngelWing")
		wl:alpha(1)
		wr:alpha(1)
		local plumes = {}
		for i = 1, N do
			local p = sc.prop("Plume")
			p:alpha(1)
			local side = if i % 2 == 0 then 1 else -1
			local k = math.floor((i - 1) / 2) / (N / 2 - 1)
			plumes[i] = {
				p = p,
				x0 = (rnd(i, 1) - 0.5) * 26,
				y0 = 17 + rnd(i, 2) * 12,
				z0 = -12 + rnd(i, 3) * 12,
				ph = rnd(i, 4) * TAU,
				fall = 7 + rnd(i, 5) * 3,
				tg = 1.25 + k * 0.5 + rnd(i, 6) * 0.1,
				side = side,
				k = k,
				row = (i % 3),
				vel = V((rnd(i, 7) - 0.5) * 14, 6 + rnd(i, 8) * 8, (rnd(i, 9) - 0.5) * 10),
			}
		end
		local function fallPos(f: any, t: number): Vector3
			local y = math.max(f.y0 - f.fall * t, 1.5 + f.k * 4)
			return V(f.x0 + 1.2 * math.sin(t * 2.6 + f.ph), y, f.z0 + 0.6 * math.cos(t * 2.1 + f.ph))
		end
		local flap = 0.0
		local fold = 1.3
		sc.drive(sc.path({ { GO, 0, 0, 0 }, { 2.55, -3, -5, 2.4 }, { 2.85, 3, -8.5, 3.0 }, { 3.1, 2, -3, 1.4 }, { LAND, 0, 0, 0 } }), GO, LAND, { bank = 0.08, pitch = 0.4 })
		sc.home(LAND, 3.55)
		local sparkle = sc.sparks(V(0, 1, 0), C(255, 255, 255), 0, 2, 0.3, 0.6, 2)
		sc.every(function(t: number)
			flap = if t > FORM and t < BURST then 0.12 + 0.42 * math.sin((t - FORM) * 10) * sc.smooth(FORM, FORM + 0.15, t) else 0.1
			fold = 1.3 * (1 - E.outBack(math.clamp((t - FORM) / 0.3, 0, 1)))
			local L, R = carWings(sc)
			local cl, cr = wingAt(L, fold, flap, -1), wingAt(R, fold, flap, 1)
			local wingOn = sc.smooth(FORM - 0.05, FORM + 0.15, t) * (1 - sc.smooth(BURST - 0.02, BURST + 0.06, t))
			wl:place(cl, WS)
			wr:place(cr, WS)
			wl:alpha(1 - wingOn)
			wr:alpha(1 - wingOn)
			local tL, tR = toScene(sc, cl.Position), toScene(sc, cr.Position)
			for i, f in plumes do
				local base = if f.side < 0 then cl else cr
				local slot = base * CFrame.new(-(0.7 + 5.0 * f.k) * WS, (0.6 + 1.9 * math.sin(f.k * 2.3) - 0.5 * f.row) * WS, 0.05 * f.row)
				local cf: CFrame
				local a = 0
				if t < f.tg then
					local p = fallPos(f, t)
					cf = sc.cf(p.X, p.Y, p.Z) * CFrame.Angles(0.6 * math.sin(t * 3 + f.ph), t * 1.5 + f.ph, 0.5 * math.cos(t * 2.4 + f.ph))
					a = 1 - sc.smooth(0.15, 0.4, t)
				elseif t < FORM + 0.1 then
					local u = E.inOutCubic(math.clamp((t - f.tg) / 0.4, 0, 1))
					local p0 = fallPos(f, f.tg)
					local from = sc.cf(p0.X, p0.Y, p0.Z) * CFrame.Angles(0, f.ph, 0)
					cf = from:Lerp(slot * CFrame.Angles(0, 0, math.pi / 2 + 0.3), u)
					a = 0
				elseif t < BURST then
					cf = slot * CFrame.Angles(0, 0, math.pi / 2 + 0.3)
					a = sc.smooth(FORM + 0.05, FORM + 0.25, t)
				else
					local u = t - BURST
					local from = slot.Position
					cf = CFrame.new(from + sc.cf(0, 0, 0):VectorToWorldSpace(f.vel * u + V(0, 4 * u * u, 0))) * CFrame.Angles(u * 6 + f.ph, u * 4, 0)
					a = sc.smooth(BURST + 0.15, BURST + 0.3, t)
				end
				f.p:place(cf, 0.95)
				f.p:alpha(math.clamp(a, 0, 1))
			end
			sparkle.Parent.CFrame = sc.cf((tL.X + tR.X) / 2, (tL.Y + tR.Y) / 2, (tL.Z + tR.Z) / 2)
			sc.rate(sparkle, if t > GO and t < LAND then 50 else 0)
			if t < GO then
				car.dpitch = -0.08 * sc.smooth(1.3, 1.9, t) * (1 - sc.smooth(1.95, 2.1, t))
				car.dy = sc.hop(t, FORM, 0.2, 0.25)
			end
			car.dy += sc.bounce(t, LAND, 0.22, 16)
		end)
		sc.on(0.2, function()
			sc.sfx("shimmer", 0.45, 1.1, 1.6)
		end)
		sc.on(1.3, function()
			sc.sfx("whoosh", 0.4, 1.3, 0.8)
		end)
		sc.on(FORM, function()
			sc.sfx("chimes", 0.5, 1.0, 0.9)
			sc.flash(C(255, 255, 255), 0.25, 0.2)
			sc.sparks(V(0, 2.2, 0), C(255, 250, 230), 26, 9, 0.35, 0.6, 0)
		end)
		sc.on(GO, function()
			sc.sfx("whoosh", 0.55, 0.9, 0.8)
			sc.dust(V(0, 0.3, 0), C(255, 255, 255), 16, 7, 2.4, 0.6)
		end)
		sc.on(BURST, function()
			sc.sfx("sparkle", 0.5, 1.1, 0.7)
			sc.dust(V(0, 0.3, 0), C(255, 255, 255), 14, 6, 2.2, 0.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(0, 6, 25), E.inOutSine }, { 1.4, V(3, 4.4, 18), E.inOutSine }, { FORM, V(5, 3.6, 15), E.inOutSine }, { GO + 0.1, V(0, 7, 24), E.inOutSine }, { LAND, V(0, 4.6, 22), E.inOutSine }, { 3.7, V(0, 3.6, 22), E.inOutSine }, { 4.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(0, 10, -6) }, { 1.4, V(0, 4, -2) }, { FORM, V(0, 2.4, 0) }, { GO + 0.1, V(0, 3, -4) }, { LAND, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 60 }, { 1.4, 50 }, { FORM, 46 }, { GO + 0.1, 56 }, { LAND, 44 }, { 3.7, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sky Chariot (Rare) : un char d'or tiré par deux chevaux d'esprit descend du ciel au galop ; il le
-- suit des yeux. Le char rase son toit et un lien de lumière s'accroche à son capot : il l'emporte
-- dans les airs pour un tour du plateau, le lâche au-dessus de sa place et file dans les nuages.
Z.sky_chariot = {
	ground = CLOUDG,
	sky = HEAVEN,
	needs = { "SkyChariot", "SpiritHorse", "CloudBank", "SkyIsle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		heavenMood(sc)
		heavenDecor(sc, 3.5)
		local L, _, H = carSize(sc)
		local chariot = sc.prop("SkyChariot")
		local h1, h2 = sc.prop("SpiritHorse"), sc.prop("SpiritHorse")
		for _, h in { h1, h2 } do
			h:set({ Transparency = 0.2 })
		end
		local tether = ray(sc, PALEGOLD, 1)
		local lead = spline({
			{ 0.25, V(-30, 20, -26) }, { 0.8, V(-15, 8, -12) }, { 1.2, V(-4, 4.6, -2) }, { 1.45, V(2, 4.4, 1.5) }, { 1.8, V(9, 6, -3) },
			{ 2.15, V(6, 8.5, -11) }, { 2.5, V(-4, 9, -10) }, { 2.85, V(-8, 8, -1) }, { 3.15, V(0, 8.5, 2) }, { 3.7, V(22, 19, -24) },
		})
		local HOOK, LET, DOWN = 1.45, 3.05, 3.4
		local lag = 0.3
		local released: Vector3? = nil
		local wheelGold = sc.sparks(V(0, 0, 0), PALEGOLD, 0, 2, 0.35, 0.7, -2)
		local cpos = V(0, 0, 0)
		sc.every(function(t: number, dt: number)
			local p = lead(math.max(t, 0.25))
			local d = lead(math.max(t, 0.25) + 0.04) - p
			local cf = flying(sc, p, if d.Magnitude > 0.01 then d else V(1, 0, 0))
			local flat = CFrame.new(cf.Position) * CFrame.Angles(0, select(2, cf:ToOrientation()), 0)
			cf = flat:Lerp(cf, 0.5)
			local on = sc.smooth(0.25, 0.5, t) * (1 - sc.smooth(3.45, 3.65, t))
			chariot:place(cf * CFrame.new(0, 0.1 * math.sin(t * 14), 0), 1.3)
			chariot:alpha(1 - on)
			for k, h in { h1, h2 } do
				local sx = if k == 1 then -1.35 else 1.35
				local gal = math.sin(t * 15 + k * 1.3)
				h:place(cf * CFrame.new(sx, 0.35 * gal + 0.2, -8.0) * CFrame.Angles(0.06 * gal, 0, 0), 0.8)
				h:alpha(1 - on * 0.85)
			end
			wheelGold.Parent.CFrame = cf * CFrame.new(0, 1.2, 0.5)
			sc.rate(wheelGold, 70 * on)
			-- lui : accroché, il suit le char avec un temps de retard
			local tow = sc.smooth(HOOK, HOOK + 0.3, t)
			if t > 0.5 and t <= HOOK then
				-- il suit des yeux le char qui descend sur lui
				local target = sc.near(car.yaw, 0.7 * sc.near(0, sc.heading(p.X - car.x, p.Z - car.z)))
				car.yaw += (target - car.yaw) * math.min(1, dt * 4)
			elseif t > HOOK and t < LET then
				local q = lead(t - lag)
				local target = V(0, 0, 0):Lerp(q, tow)
				cpos = target
				car.x, car.y, car.z = target.X, math.max(0, target.Y - 0.4), target.Z
				local dq = lead(t - lag + 0.04) - q
				if dq.Magnitude > 0.01 and tow > 0.2 then
					local tgt = sc.near(car.yaw, sc.heading(dq.X, dq.Z))
					car.yaw += (tgt - car.yaw) * math.min(1, dt * 8)
					car.pitch = math.clamp(math.atan2(dq.Y, math.sqrt(dq.X * dq.X + dq.Z * dq.Z)) * 0.6, -0.6, 0.6) * tow
				end
			elseif t >= LET and t < DOWN then
				released = released or cpos
				local u = (t - LET) / (DOWN - LET)
				local q = (released :: Vector3):Lerp(V(0, 0, 0), E.inQuad(u))
				car.x, car.y, car.z = q.X, q.Y + 1.5 * math.sin(math.pi * u), q.Z
				car.pitch *= 0.9
			end
			car.dy = sc.bounce(t, DOWN, 0.3, 15)
			car.droll = 0.03 * math.sin(t * 30) * sc.smooth(HOOK, HOOK + 0.2, t) * (1 - sc.smooth(LET - 0.1, LET, t))
			-- lien de lumière : du char au capot
			local hk = sc.smooth(HOOK - 0.1, HOOK + 0.05, t) * (1 - sc.smooth(LET - 0.05, LET + 0.05, t))
			if hk > 0.01 then
				local nose = carCF(sc) * CFrame.new(0, H * 0.45, -L * 0.45)
				aimRay(tether, (cf * CFrame.new(0, 1.3, 1.8)).Position, nose.Position, 0.22, 1 - 0.85 * hk)
			else
				tether.Transparency = 1
			end
		end)
		sc.home(DOWN + 0.05, 3.6)
		sc.on(0.3, function()
			sc.sfx("chimes", 0.45, 0.9, 1.2)
		end)
		sc.on(0.9, function()
			sc.sfx("whoosh", 0.5, 0.8, 0.8)
		end)
		sc.on(1.25, function()
			sc.sfx("whoosh", 0.55, 1.1, 0.6)
			sc.dust(V(0, 0.3, 0), C(255, 255, 255), 14, 7, 2.4, 0.5)
		end)
		sc.on(HOOK, function()
			sc.sfx("powered", 0.45, 1.2, 0.6)
			sc.sparks(V(0, H * 0.6, -L * 0.45), PALEGOLD, 18, 8, 0.3, 0.5, 0)
		end)
		sc.on(1.7, function()
			sc.sfx("riser", 0.4, 1.1, 1.0)
		end)
		sc.on(LET, function()
			sc.sfx("ding", 0.45, 1.1, 0.5)
		end)
		sc.on(DOWN, function()
			sc.sfx("clack", 0.5, 0.9, 0.4)
			sc.dust(V(0, 0.3, 0), C(255, 255, 255), 16, 7, 2.4, 0.6)
			sc.ring(V(0, 0.15, 0), PALEGOLD, 1, 11, 0.5, 2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(-6, 6, 26), E.inOutSine }, { HOOK, V(4, 5, 20), E.inOutSine }, { 2.2, V(0, 9, 28), E.inOutSine }, { LET, V(0, 8, 26), E.inOutSine }, { DOWN, V(0, 4.4, 21), E.inOutSine }, { 3.7, V(0, 3.6, 22), E.inOutSine }, { 4.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(-8, 5, -8) }, { HOOK, V(0, 3, 0) }, { 2.2, V(0, 5, -4) }, { LET, V(-3, 5, -2) }, { DOWN, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 58 }, { HOOK, 52 }, { 2.2, 60 }, { LET, 58 }, { DOWN, 44 }, { 3.7, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Zephyr GT (Épique) : des rafales blanches accourent de partout et se nouent autour de lui en une
-- tornade de rubans bleus. Elle l'arrache du sol et le fait tournoyer, des nuages pris dans le
-- tourbillon. La tornade éclate, il retombe et file en glissade, une traîne de vent derrière lui.
Z.zephyr_gt = {
	ground = CLOUDG,
	sky = { C(84, 140, 210), C(176, 210, 240), C(236, 244, 255) },
	needs = { "Gust", "Tornado", "WindRibbon", "Puff", "CloudBank", "SkyIsle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		heavenMood(sc)
		heavenDecor(sc, 4.3)
		local _, _, H = carSize(sc)
		local FORM, LIFT, BURST, DOWN, DASH = 0.85, 1.25, 3.0, 3.35, 3.45
		local gusts = {}
		for i = 1, 8 do
			local a = TAU * i / 8 + 0.3
			local g = sc.prop("Gust")
			g:tint(if i % 2 == 0 then SKYB else WHITE)
			g:alpha(1)
			gusts[i] = { p = g, a = a, h = 1 + rnd(i, 1) * 5, t0 = 0.15 + rnd(i, 2) * 0.35 }
		end
		local tor = sc.prop("Tornado")
		tor:tint(C(226, 238, 255))
		tor:set({ Transparency = 0.55 })
		local rib = sc.prop("WindRibbon")
		local rib2 = sc.prop("WindRibbon")
		rib2:tint(WHITE)
		local puffs = {}
		for i = 1, 5 do
			puffs[i] = sc.prop("Puff")
			puffs[i]:alpha(1)
		end
		local spinK = E.track({ { LIFT, 0 }, { BURST, TAU * 3, E.inQuad } })
		local liftY = E.track({ { LIFT, 0 }, { 1.9, 3.2, E.outCubic }, { BURST, 4.4, E.inOutSine }, { DOWN, 0, E.inQuad } })
		local wind = sc.dust(V(0, 0.3, 0), C(230, 240, 255), 0, 7, 2.4, 0.7)
		local streak = sc.sparks(V(0, 0.5, 0), C(220, 240, 255), 0, 1, 0.4, 0.6, 0)
		sc.drive(sc.path({ { DASH, 0, 0 }, { 3.75, 5, -4 }, { 4.0, 0, -8 }, { 4.2, -5, -4 }, { 4.4, 0, 0 } }), DASH, 4.4, { drift = function(_t: number)
			return 0.7
		end, bank = 0.06 })
		sc.home(4.4, 4.55)
		sc.every(function(t: number)
			-- rafales qui accourent
			for i, g in gusts do
				local u = math.clamp((t - g.t0) / 0.7, 0, 1)
				local r = 26 * (1 - E.inCubic(u)) + 2
				local a = g.a + u * 1.2
				g.p:place(sc.cf(r * math.cos(a), g.h, r * math.sin(a)) * CFrame.Angles(0, -a + math.pi / 2, 0), V(1 + u, 1, 1))
				g.p:alpha(if u > 0 and u < 1 then 0.1 + 0.9 * u * u else 1)
			end
			-- tornade
			local grow = E.outBack(math.clamp((t - FORM) / 0.45, 0, 1))
			local burst = sc.smooth(BURST, BURST + 0.25, t)
			local s = math.max(0.001, grow * (1 + 1.4 * burst))
			tor:place(sc.cf(0, 0, 0) * CFrame.Angles(0, -t * 6, 0), V(1.7 * s, 1.15 * (grow + 0.001), 1.7 * s))
			tor:alpha(if t > FORM and t < BURST + 0.25 then burst else 1)
			rib:place(sc.cf(0, 0, 0) * CFrame.Angles(0, -t * 9, 0), V(1.5 * s, 1.0 * (grow + 0.001) * (1 + 0.8 * burst), 1.5 * s))
			rib:alpha(if t > FORM and t < BURST + 0.25 then 0.1 + 0.9 * burst else 1)
			rib2:place(sc.cf(0, 0, 0) * CFrame.Angles(0, -t * 7 + 1, 0), V(1.0 * s, 0.85 * (grow + 0.001), 1.0 * s))
			rib2:alpha(if t > FORM and t < BURST + 0.25 then 0.2 + 0.8 * burst else 1)
			for i, p in puffs do
				local a = t * 5 + i * TAU / 5
				local r = 4 + 1.2 * math.sin(t * 3 + i) + 10 * burst
				p:place(sc.cf(r * math.cos(a), 1.5 + i * 1.4 + 3 * burst, r * math.sin(a)) * CFrame.Angles(0, -a, 0), 0.55 * grow)
				p:alpha(if t > FORM + 0.2 and t < BURST + 0.3 then 0.1 + burst * 0.9 else 1)
			end
			sc.rate(wind, if t > 0.3 and t < BURST then 50 else 0)
			-- lui : soulevé et tournoyant
			if t < DASH then
				car.dy = liftY(t) + sc.bounce(t, DOWN, 0.3, 15)
				car.dyaw = spinK(t) * (1 - sc.smooth(BURST, DOWN, t)) + TAU * 3 * sc.smooth(BURST, DOWN, t)
				car.droll = 0.08 * math.sin(t * 9) * sc.smooth(LIFT, LIFT + 0.3, t) * (1 - sc.smooth(BURST - 0.2, BURST, t))
				car.dpitch = 0.05 * math.sin(t * 7) * sc.smooth(LIFT, LIFT + 0.3, t) * (1 - sc.smooth(BURST - 0.2, BURST, t))
			else
				car.dyaw = TAU * 3
			end
			streak.Parent.CFrame = sc.cf(car.x, 0.5, car.z)
			sc.rate(streak, if t > DASH and t < 4.4 then 90 else 0)
		end)
		sc.on(0.15, function()
			sc.sfx("whoosh", 0.5, 0.7, 1.2)
		end)
		sc.on(FORM, function()
			sc.sfx("riserLong", 0.45, 1.1, 2.0)
		end)
		sc.on(LIFT, function()
			sc.sfx("whoosh", 0.5, 1.1, 1.0)
		end)
		sc.on(BURST, function()
			sc.sfx("boom", 0.5, 1.3, 1.0)
			sc.flash(C(220, 240, 255), 0.45, 0.3)
			sc.ring(V(0, 2, 0), SKYB, 2, 26, 0.6, 3)
			sc.shake(1.4)
		end)
		sc.on(DOWN, function()
			sc.sfx("bighit", 0.5, 1.0, 0.6)
			sc.dust(V(0, 0.3, 0), C(255, 255, 255), 22, 8, 2.8, 0.6)
		end)
		sc.on(DASH, function()
			sc.sfx("zip", 0.5, 1.0, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(0, 7, 28), E.inOutSine }, { LIFT, V(6, 2.4, 17), E.inOutSine }, { 2.4, V(-5, 3, 15), E.inOutSine }, { BURST, V(0, 6, 26), E.inOutSine }, { DASH, V(0, 7, 24), E.inOutSine }, { 4.4, V(0, 4.4, 22), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(0, 4, -4) }, { LIFT, V(0, 6, 0) }, { 2.4, V(0, 6, 0) }, { BURST, V(0, 4, 0) }, { DASH, V(0, 1.5, -3) }, { 4.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 60 }, { LIFT, 62 }, { 2.4, 62 }, { BURST, 60 }, { DASH, 56 }, { 4.4, 44 }, { 4.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Halo Runner (Épique) : un immense halo d'or descend du ciel en tournant et se dresse devant lui
-- comme une porte. Il recule, fonce et passe au travers : la carrosserie prend un reflet d'or. Le
-- halo le suit et tourne autour de lui comme un gyroscope pendant qu'il dérape en rond, puis vient
-- se poser au-dessus de son toit et l'y couronne.
Z.halo_runner = {
	ground = GLORYG,
	sky = GLORY,
	needs = { "GrandHalo", "CloudBank", "SkyIsle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		heavenMood(sc)
		heavenDecor(sc, 4.3)
		local _, _, H = carSize(sc)
		local halo = sc.prop("GrandHalo")
		local GZ, GY, S = -9, 5.2, 1.6
		local THRU, ORBIT, CROWN = 1.72, 2.05, 3.55
		local drop = spline({ { 0.15, V(0, 26, GZ) }, { 0.8, V(0, GY + 0.8, GZ) }, { 1.0, V(0, GY, GZ) } })
		local skin = sc.ghost(C(255, 206, 90), Enum.Material.Neon, 1)
		local glow = sc.light(V(0, GY, GZ), C(255, 220, 140), 22, 0)
		sc.drive(sc.path({ { 1.05, 0, 0 }, { 1.3, 0, 3.2 }, { 1.95, 0, -15 }, { 2.3, -7, -11 }, { 2.6, -8, -3 }, { 2.9, -4, 2.5 }, { 3.2, 3, 1 }, { 3.5, 1, -2 } }), 1.05, 3.5, { bank = 0.06, drift = function(t: number)
			return 0.6 * sc.smooth(2.0, 2.3, t)
		end })
		sc.drive(sc.path({ { 1.05, 0, 0 }, { 1.3, 0, 3.2 } }), 1.05, 1.3, { reverse = true })
		sc.home(3.5, 3.85)
		local hp = V(0, GY, GZ)
		sc.every(function(t: number, dt: number)
			local rot: CFrame
			local scale = S
			if t < 1.0 then
				local p = drop(math.max(t, 0.15))
				local stand = sc.smooth(0.55, 0.95, t)
				rot = CFrame.Angles(math.pi / 2 * stand, t * 5 * (1 - stand), 0)
				hp = p
			elseif t < ORBIT then
				rot = CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, t * 1.5, 0)
				hp = V(0, GY + 0.15 * math.sin(t * 4), GZ)
			elseif t < CROWN then
				local k = sc.smooth(ORBIT, ORBIT + 0.4, t)
				local target = V(car.x, H * 0.55 + 1, car.z)
				hp = hp:Lerp(target, math.min(1, dt * (2 + 10 * k)))
				rot = CFrame.Angles(1.1 * math.sin(t * 5), t * 7, 0.7 * math.cos(t * 4))
				scale = S * (1 - 0.25 * k)
			else
				local k = E.outBack(math.clamp((t - CROWN) / 0.4, 0, 1))
				local target = V(car.x, H + 1.4, car.z)
				hp = hp:Lerp(target, math.min(1, dt * 12))
				rot = CFrame.Angles(0.9 * math.sin(t * 5) * (1 - k), t * 1.2, 0)
				scale = S * (0.75 - 0.33 * k)
			end
			local on = sc.smooth(0.15, 0.4, t) * (1 - sc.smooth(4.3, 4.45, t))
			halo:place(sc.cf(hp.X, hp.Y, hp.Z) * rot, math.max(0.001, scale))
			halo:alpha(1 - on)
			glow.Parent.CFrame = sc.cf(hp.X, hp.Y, hp.Z)
			glow.Brightness = 1.5 * on + 2 * sc.hop(t, THRU, 0.4, 1)
			overlay(sc, skin)
			sc.ghostAlpha(skin, 1 - (0.5 * sc.smooth(THRU, THRU + 0.1, t) * (1 - 0.6 * sc.smooth(THRU + 0.2, 2.6, t)) + 0.18 * sc.hop(t, CROWN + 0.3, 0.5, 1)) * (1 - sc.smooth(4.2, 4.4, t)))
			car.dy = sc.hop(t, 3.95, 0.35, 0.8) + sc.bounce(t, 4.3, 0.15, 18)
			car.dpitch = -0.08 * sc.smooth(1.3, 1.45, t) * (1 - sc.smooth(1.5, 1.7, t))
		end)
		sc.on(0.15, function()
			sc.sfx("choir", 0.4, 1.0, 1.6)
		end)
		sc.on(1.0, function()
			sc.sfx("clack", 0.45, 1.3, 0.4)
			sc.ring(V(0, 0.15, GZ), PALEGOLD, 1, 9, 0.4, 2)
		end)
		sc.on(1.3, function()
			sc.sfx("powered", 0.5, 1.0, 0.8)
			sc.dust(V(0, 0.3, 3), C(240, 220, 180), 14, 7, 2.2, 0.5)
		end)
		sc.on(THRU, function()
			sc.flash(C(255, 230, 160), 0.5, 0.3)
			sc.sfx("chimes", 0.55, 1.0, 1.0)
			sc.sparks(V(0, GY, GZ), PALEGOLD, 40, 16, 0.45, 0.7, 0)
		end)
		sc.on(ORBIT, function()
			sc.sfx("zip", 0.45, 0.9, 1.0)
		end)
		sc.on(CROWN + 0.3, function()
			sc.sfx("triumph", 0.5, 1.1, 1.4)
			sc.ring(V(0, 0.15, 0), PALEGOLD, 1, 14, 0.5, 2)
			sc.sparks(V(0, H + 1.4, 0), PALEGOLD, 30, 8, 0.35, 0.8, 6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 6, 28), E.inOutSine }, { 1.3, V(0, 5, 26), E.inOutSine }, { THRU, V(-19, 7, 4), E.inOutSine }, { 2.1, V(-21, 9, -2), E.inOutSine }, { 2.8, V(0, 8, 24), E.inOutSine }, { CROWN, V(0, 6, 23), E.inOutSine }, { 4.3, V(0, 4.4, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 7, GZ) }, { 1.3, V(0, 4, GZ) }, { THRU, V(0, 3, GZ) }, { 2.1, V(-3, 2, -10) }, { 2.8, V(-1, 2, -3) }, { CROWN, V(0, 3, 0) }, { 4.3, V(0, 2.2, 0) } },
			{ { 0, 42 }, { 0.6, 56 }, { 1.3, 52 }, { THRU, 60 }, { 2.1, 58 }, { 2.8, 58 }, { CROWN, 50 }, { 4.3, 44 }, { 4.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Seraph Streak (Légendaire) : une colonne de lumière tombe sur lui. Trois paires d'ailes
-- lumineuses s'allument l'une après l'autre dans son dos, chaque paire le soulève un peu plus. Les
-- six ailes battent ensemble trois grands coups qui le hissent dans la lumière ; elles s'ouvrent en
-- gloire, se referment sur lui comme un cocon et se dissolvent pendant qu'il redescend.
local function seraphBeat(u: number): number
	if u < -0.2 or u > 0.55 then
		return 0
	elseif u < 0 then
		return 0.55 * smoothK(-0.2, 0, u)
	elseif u < 0.12 then
		return 0.55 - 1.15 * (u / 0.12)
	end
	return -0.6 * (1 - smoothK(0.12, 0.55, u))
end
Z.seraph_streak = {
	ground = GLORYG,
	sky = { C(86, 70, 120), C(214, 150, 120), C(255, 226, 186) },
	needs = { "AngelWing", "LightCone", "Ring", "CloudBank", "SkyIsle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		heavenMood(sc)
		sc.expose(-0.3)
		heavenDecor(sc, 5.0)
		local _, W, H = carSize(sc)
		local APPEAR = { 0.8, 1.35, 1.9 }
		local BEATS = { 2.5, 3.1, 3.7 }
		local SPREAD, WRAP, LAND = 3.95, 4.3, 5.0
		local ELEV = { -0.55, 0.05, 0.62 }
		local SIZE = { 0.6, 0.85, 0.72 }
		local wings = {}
		for p = 1, 3 do
			for _, s in { -1, 1 } do
				local w = sc.prop("AngelWing")
				w:set({ Material = Enum.Material.Neon, Transparency = 0.32 })
				w:tint(if p == 2 then C(255, 214, 140) else C(255, 236, 196))
				w:alpha(1)
				table.insert(wings, { p = w, pair = p, side = s })
			end
		end
		local shaft = sc.prop("LightCone")
		shaft:tint(C(255, 232, 176))
		shaft:set({ Transparency = 0.86 })
		local pool = sc.prop("Ring")
		pool:tint(PALEGOLD)
		local glow = sc.light(V(0, 3, 0), C(255, 220, 150), 24, 0)
		local dust = sc.sparks(V(0, 0.5, 0), PALEGOLD, 0, 2.5, 0.3, 1.6, -2)
		dust.Parent.Size = V(10, 0.5, 10)
		local liftY = E.track({
			{ 0.75, 0 }, { 1.0, 0.4, E.outBack }, { 1.55, 1.0, E.outBack }, { 2.1, 1.8, E.outBack }, { 2.5, 1.8 },
			{ 2.75, 3.0, E.outCubic }, { 3.1, 2.8 }, { 3.35, 4.0, E.outCubic }, { 3.7, 3.8 }, { 3.95, 5.0, E.outCubic }, { WRAP, 5.0 }, { LAND, 0, E.inOutCubic },
		})
		local face = sc.heading(0, 1)
		sc.every(function(t: number, dt: number)
			local sh = sc.smooth(0.05, 0.6, t) * (1 - sc.smooth(4.6, 5.1, t))
			shaft:place(sc.cf(0, 30, 0) * CFrame.Angles(math.pi, 0, 0), V(6.5, 30, 6.5))
			shaft:alpha(1 - sh)
			pool:place(sc.cf(0, 0.1, 0), 6.5 + 0.3 * math.sin(t * 4))
			pool:alpha(1 - sh * 0.8)
			glow.Parent.CFrame = sc.cf(car.x, car.y + car.dy + 3, car.z)
			glow.Brightness = 1.2 * sh + 2.5 * sc.hop(t, SPREAD - 0.1, 0.5, 1)
			sc.rate(dust, 30 * sh)
			-- lui : soulevé par paliers, il se tourne vers nous
			car.dy = liftY(t)
			if t > 2.3 and t < LAND then
				local tgt = sc.near(car.yaw, face)
				car.yaw += (tgt - car.yaw) * math.min(1, dt * 3)
			end
			local beat = 0
			for _, b in BEATS do
				beat += seraphBeat(t - b)
			end
			car.dpitch = 0.06 * beat
			car.droll = 0.04 * math.sin(t * 2.2) * sc.smooth(1, 1.5, t) * (1 - sc.smooth(4.4, LAND, t))
			-- les six ailes
			local spread = 0.28 * sc.smooth(SPREAD - 0.1, SPREAD + 0.1, t) * (1 - sc.smooth(WRAP, WRAP + 0.2, t))
			local wrap = 1.35 * E.inOutCubic(math.clamp((t - WRAP) / 0.35, 0, 1))
			local vanish = sc.smooth(4.5, 4.8, t)
			local cc = fullCF(sc)
			for _, w in wings do
				local p, s = w.pair, w.side
				local k = E.outBack(math.clamp((t - APPEAR[p]) / 0.3, 0, 1))
				local base = cc * CFrame.new(s * W * 0.32, H * (0.5 + 0.12 * p), 0.7 + 0.25 * p)
				if s > 0 then
					base *= CFrame.Angles(0, math.pi, 0)
				end
				local idle = 0.08 * math.sin(t * 5 + p)
				local flap = ELEV[p] + idle + beat * (0.7 + 0.15 * p) + spread * (p - 1.5)
				w.p:place(wingAt(base, -wrap + 0.25 * (1 - k), flap, s), math.max(0.001, SIZE[p] * k))
				w.p:alpha(if t < APPEAR[p] then 1 else (1 - sc.smooth(APPEAR[p], APPEAR[p] + 0.12, t)) + vanish)
			end
		end)
		sc.home(LAND, 5.45)
		sc.on(0.1, function()
			sc.sfx("choir", 0.45, 1.0, 2.2)
		end)
		for p, t0 in APPEAR do
			sc.on(t0, function()
				sc.sfx("chime", 0.5, 0.85 + p * 0.15, 1.0)
				sc.sparks(V(0, 1.8 + p * 1.2, 0), C(255, 236, 190), 18, 10, 0.35, 0.5, 0)
				sc.flash(C(255, 236, 190), 0.12, 0.15)
			end)
		end
		for i, b in BEATS do
			sc.on(b, function()
				sc.sfx("whoosh", 0.55, 0.7 + i * 0.1, 0.7)
				sc.sfx("low", 0.35, 1.2, 0.8)
				sc.ring(V(0, 0.15, 0), PALEGOLD, 2, 12 + i * 3, 0.55, 2)
				sc.dust(V(0, 0.3, 0), C(255, 240, 214), 14, 9, 3, 0.7)
				sc.shake(0.4 + i * 0.2)
			end)
		end
		sc.on(SPREAD, function()
			sc.sfx("angels", 0.5, 1.0, 1.6)
			sc.flash(C(255, 230, 170), 0.35, 0.35)
			sc.sparks(V(0, 6.5, 0), PALEGOLD, 40, 14, 0.45, 0.9, 2)
		end)
		sc.on(4.55, function()
			sc.sfx("sparkle", 0.5, 1.0, 1.0)
			sc.sparks(V(0, 6, 0), C(255, 244, 214), 50, 7, 0.4, 0.9, -1)
		end)
		sc.on(LAND, function()
			sc.sfx("clack", 0.45, 0.9, 0.4)
			sc.ring(V(0, 0.15, 0), PALEGOLD, 1, 10, 0.45, 2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(-4, 2.2, 19), E.inOutSine }, { 2.1, V(0, 4, 24), E.inOutSine }, { 2.6, V(5, 3.6, 23), E.inOutSine }, { 3.7, V(0, 5.5, 28), E.inOutSine }, { SPREAD + 0.1, V(0, 6.5, 30), E.inOutSine }, { LAND, V(0, 4.4, 22), E.inOutSine }, { 5.3, V(0, 3.6, 22), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.7, V(0, 6, 0) }, { 2.1, V(0, 3.6, 0) }, { 2.6, V(0, 4.2, 0) }, { 3.7, V(0, 7, 0) }, { SPREAD + 0.1, V(0, 8, 0) }, { LAND, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.7, 58 }, { 2.1, 52 }, { 2.6, 54 }, { 3.7, 58 }, { SPREAD + 0.1, 60 }, { LAND, 44 }, { 5.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Thunder Titan (Légendaire) : l'orage roule au-dessus du plateau et six piliers célestes sortent de
-- terre en demi-cercle. La foudre frappe leurs sommets un à un et l'arc électrique saute de pilier
-- en pilier. Les six piliers déchargent ensemble sur lui : il se soulève, chargé, puis l'éclair
-- géant tombe. Il s'écrase, fait un donut de victoire et les piliers retournent sous terre.
Z.thunder_titan = {
	ground = { color = C(92, 96, 118), mat = Enum.Material.Slate },
	sky = STORMSKY,
	needs = { "SkyPillar", "CloudBank", "LightCone", "Ring" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(112, 118, 156), outdoor = C(112, 118, 156), ccTint = C(222, 230, 255) })
		sc.expose(-0.1)
		local _, _, H = carSize(sc)
		local ELEC = C(150, 206, 255)
		local ANG = { -172, -143, -112, -68, -37, -8 }
		local R, TOP = 12.5, 12.3
		local STRIKE = 1.05
		local ARC, MEGA, SLAM = 2.65, 3.6, 3.75
		local pillars = {}
		for i, a in ANG do
			local x, z = polar(R, a)
			local p = sc.prop("SkyPillar")
			p:tint(C(214, 212, 226), "marble")
			rise(sc, p, sc.cf(x, 0, z) * CFrame.Angles(0, math.rad(a * 2), 0), 1, 13, 0.12 + i * 0.09, 0.62 + i * 0.09)
			sink(sc, p, sc.cf(x, 0, z) * CFrame.Angles(0, math.rad(a * 2), 0), 1, 13, 4.45 + i * 0.03, 4.95)
			pillars[i] = { p = p, x = x, z = z, hit = STRIKE + (i - 1) * 0.24 }
		end
		local clouds = {}
		for i = 1, 3 do
			local c = sc.prop("CloudBank")
			c:tint(C(64, 68, 92))
			c:alpha(1)
			clouds[i] = c
		end
		local sun = sc.prop("LightCone")
		sun:tint(C(255, 236, 190))
		sun:set({ Transparency = 0.84 })
		local skin = sc.ghost(ELEC, Enum.Material.Neon, 1)
		local glow = sc.light(V(0, 4, 0), ELEC, 26, 0)
		local crackle = sc.sparks(V(0, 1.5, 0), ELEC, 0, 9, 0.3, 0.3, 0)
		crackle.Parent.Size = V(5, 2, 5)
		local burn = sc.sparks(V(0, 0.3, 0), ELEC, 0, 4, 0.35, 0.5, 10)
		local liftY = E.track({ { ARC, 0 }, { 3.45, 2.6, E.outCubic }, { MEGA, 2.8 }, { SLAM, 0, E.inQuad } })
		sc.drive(sc.path({ { 3.85, 0, 0 }, { 4.1, 3, -2 }, { 4.35, 0, -5 }, { 4.6, -3, -2 }, { 4.85, 0, 0 } }), 3.85, 4.85, { drift = function(_t: number)
			return 1.0
		end, bank = 0.05 })
		sc.home(4.85, 5.2)
		local nextArc = 0
		sc.every(function(t: number)
			-- l'orage : trois bancs noirs qui se rejoignent au-dessus, puis s'écartent
			local cin = E.outCubic(math.clamp(t / 0.9, 0, 1)) * (1 - E.inCubic(math.clamp((t - 4.3) / 0.7, 0, 1)))
			for i, c in clouds do
				local side = if i == 2 then 0 else (if i == 1 then -1 else 1)
				local x = side * (11 + 22 * (1 - cin))
				c:place(sc.cf(x, 17 + (i % 2) * 1.6 + 0.3 * math.sin(t + i), -6 - i * 2) * CFrame.Angles(0, 0.2 * side, 0), V(1.6, 1.6 + 0.4 * i, 1.6))
				c:alpha(1 - cin * (if i == 2 then sc.smooth(0.3, 0.9, t) else 1))
			end
			-- piliers chargés : leurs bandes d'or virent au bleu électrique une fois frappées
			for _, pl in pillars do
				local charge = sc.smooth(pl.hit, pl.hit + 0.05, t) * (1 - sc.smooth(4.2, 4.5, t))
				local pulse = 0.75 + 0.25 * math.sin(t * 30 + pl.x)
				pl.p:tint(C(226, 168, 50):Lerp(ELEC, charge * pulse), "gold")
				pl.p:set({ Material = if charge > 0.5 then Enum.Material.Neon else Enum.Material.Foil }, "gold")
			end
			-- décharge des six piliers sur lui
			if t > ARC and t < MEGA and t > nextArc then
				nextArc = t + 0.085
				local roof = V(car.x, car.y + car.dy + H * 0.9, car.z)
				for _, pl in pillars do
					sc.bolt(V(pl.x, TOP, pl.z), roof, ELEC, 0.18, 0.09, 1.1)
				end
			end
			-- lui : soulevé, chargé, écrasé
			if t < 3.85 then
				car.dy = liftY(t) + sc.bounce(t, SLAM, 0.45, 14)
				car.droll = 0.05 * math.sin(t * 47) * sc.smooth(ARC, ARC + 0.2, t) * (1 - sc.smooth(MEGA - 0.05, MEGA, t))
			end
			for _, pl in pillars do
				car.droll += 0.06 * sc.bounce(t, pl.hit, 1, 18, 9) * (if pl.x > 0 then 1 else -1)
			end
			car.dpitch = 0.05 * sc.hop(t, SLAM, 0.3, 1) - 0.04 * sc.smooth(2.2, 2.6, t) * (1 - sc.smooth(ARC, ARC + 0.1, t))
			overlay(sc, skin)
			local zap = sc.smooth(ARC, ARC + 0.1, t) * (1 - sc.smooth(SLAM, SLAM + 0.6, t))
			sc.ghostAlpha(skin, 1 - zap * (0.35 + 0.35 * (math.sin(t * 70) * 0.5 + 0.5)))
			glow.Parent.CFrame = sc.cf(car.x, car.y + car.dy + 4, car.z)
			glow.Brightness = 3 * zap + 1.2 * sc.smooth(1.0, 1.2, t) * (1 - sc.smooth(4.2, 4.6, t))
			crackle.Parent.CFrame = sc.cf(car.x, car.y + car.dy + 1.5, car.z)
			sc.rate(crackle, 60 * zap)
			burn.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(burn, if t > 3.85 and t < 4.85 then 80 else 0)
			-- les nuages s'ouvrent : un rayon de soleil sur lui
			local sunK = sc.smooth(4.4, 4.8, t) * (1 - sc.smooth(5.2, 5.5, t))
			sun:place(sc.cf(0, 26, -2) * CFrame.Angles(math.pi, 0, 0), V(5, 26, 5))
			sun:alpha(1 - sunK)
		end)
		sc.on(0.05, function()
			sc.sfx("thunder", 0.4, 0.6, 2.0)
		end)
		for i, pl in pillars do
			sc.on(0.12 + i * 0.09, function()
				sc.dust(V(pl.x, 0.3, pl.z), C(150, 150, 170), 8, 6, 2.6, 0.6)
			end)
			sc.on(pl.hit, function()
				sc.bolt(V(pl.x + (rnd(i) - 0.5) * 6, 30, pl.z - 3), V(pl.x, TOP, pl.z), C(230, 240, 255), 0.5, 0.22, 2.2)
				sc.sparks(V(pl.x, TOP, pl.z), ELEC, 22, 16, 0.4, 0.45, 20)
				sc.sfx("thunder", 0.45, 0.9 + i * 0.05, 1.0)
				sc.flash(C(200, 220, 255), 0.22, 0.12)
				sc.shake(0.5)
				local prev = pillars[i - 1]
				if prev then
					sc.bolt(V(prev.x, TOP - 0.5, prev.z), V(pl.x, TOP - 0.5, pl.z), ELEC, 0.22, 0.5, 1.6)
				end
			end)
		end
		sc.on(ARC, function()
			sc.sfx("riserLong", 0.5, 1.2, 1.0)
			sc.sfx("powered", 0.45, 1.3, 1.0)
		end)
		sc.on(MEGA, function()
			sc.bolt(V(0, 34, -4), V(0, 2.8 + H, 0), WHITE, 1.4, 0.3, 3.5)
			sc.bolt(V(3, 34, -6), V(0, 2.8 + H, 0), ELEC, 0.7, 0.25, 3)
			sc.flash(C(230, 240, 255), 0.85, 0.4)
			sc.sfx("boom", 0.6, 0.9, 2.0)
			sc.sfx("thunder", 0.55, 0.7, 2.0)
			sc.shake(2.6)
		end)
		sc.on(SLAM, function()
			sc.sfx("bighit", 0.55, 0.8, 0.8)
			sc.ring(V(0, 0.15, 0), ELEC, 2, 28, 0.6, 3)
			sc.dust(V(0, 0.3, 0), C(150, 156, 180), 26, 12, 3.4, 0.8)
			sc.sparks(V(0, 0.6, 0), ELEC, 50, 24, 0.45, 0.6, 30)
		end)
		sc.on(3.85, function()
			sc.sfx("zip", 0.5, 0.8, 1.0)
		end)
		sc.on(4.45, function()
			sc.sfx("low", 0.4, 1.0, 1.0)
		end)
		sc.on(4.85, function()
			sc.sfx("triumph", 0.45, 1.0, 1.2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 6, 32), E.inOutSine }, { STRIKE, V(-3, 5, 30), E.inOutSine }, { 2.4, V(3, 4, 28), E.inOutSine }, { ARC, V(0, 3, 22), E.inOutSine }, { MEGA, V(0, 3.4, 20), E.inOutSine }, { 3.9, V(0, 7, 28), E.inOutSine }, { 4.85, V(0, 4.6, 23), E.inOutSine }, { 5.3, V(0, 3.6, 22), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 7, -6) }, { STRIKE, V(-3, 8, -6) }, { 2.4, V(3, 8, -6) }, { ARC, V(0, 4, 0) }, { MEGA, V(0, 4.5, 0) }, { 3.9, V(0, 2, -2) }, { 4.85, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 62 }, { STRIKE, 62 }, { 2.4, 62 }, { ARC, 54 }, { MEGA, 50 }, { 3.9, 58 }, { 4.85, 44 }, { 5.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Pegasus Prime (Mythique) : une étoile filante traverse le ciel doré : c'est un pégase, qui fait
-- demi-tour et se pose devant lui en se cabrant, ailes grandes ouvertes. Il le regarde, s'incline ;
-- le pégase répond d'un coup de sabot qui allume une étoile au sol. Ils s'envolent ensemble : il
-- galope dans le ciel sur un pont d'étoiles qui naît sous ses roues, fait un tonneau au sommet, et
-- ils plongent. Il se pose sur sa place, le pégase le survole et redevient une étoile.
Z.pegasus_prime = {
	ground = GLORYG,
	sky = { C(60, 56, 120), C(200, 140, 150), C(255, 214, 160) },
	needs = { "Pegasus", "AngelWing", "Star", "StarBurst", "Ring", "CloudBank", "SkyIsle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		heavenMood(sc)
		sc.expose(-0.2)
		heavenDecor(sc, 5.9)
		local S, WS = 1.5, 1.15
		local LP = V(8, 0, -8)
		local LAND, BOW, STAMP, LEAP, ROLL, DOWN = 1.25, 2.0, 2.15, 2.45, 3.95, 5.35
		local peg = sc.prop("Pegasus")
		local wl, wr = sc.prop("AngelWing"), sc.prop("AngelWing")
		for _, w in { wl, wr } do
			w:tint(C(255, 250, 240))
		end
		local body = peg:part("body")
		sc.trail(body, V(0, 0.4, 2.4), V(0, 1.6, 2.4), ColorSequence.new(C(255, 230, 150), C(255, 180, 60)), 0.8, 1)
		local glitter = sc.sparks(V(0, 0, 0), PALEGOLD, 0, 3, 0.45, 0.9, 3)
		local intro = spline({ { 0, V(-42, 24, -25) }, { 0.55, V(8, 19, -25) }, { 0.9, V(20, 11, -17) }, { LAND, LP } })
		local ride = sc.path({
			{ LEAP, 0, 0, 0 }, { 2.8, 5, -4, 2 }, { 3.15, 2, -11, 4 }, { 3.5, -6, -9, 5.5 }, { 3.85, -7, -1, 7 }, { 4.15, 0, 2, 8 },
			{ 4.5, 7, -3, 8.5 }, { 4.85, 4, -10, 6.5 }, { 5.15, -2, -7, 3 }, { DOWN, 0, 0, 0 },
		})
		local function rideAt(t: number): Vector3
			local x, y, z = ride(t)
			return V(x, y, z)
		end
		local outro = spline({ { DOWN, V(-4, 5, -5) }, { 5.6, V(2, 5.5, 3) }, { 5.85, V(9, 12, -6) }, { 6.15, V(2, 26, -28) } })
		sc.drive(ride, LEAP, DOWN, { bank = 0.06, pitch = 0.5 })
		sc.home(DOWN + 0.05, 5.95)
		local steps = {}
		for i = 1, 16 do
			steps[i] = { p = sc.prop("Star"), t = -9, pos = V(0, -50, 0) }
			steps[i].p:tint(C(255, 214, 110))
			steps[i].p:alpha(1)
		end
		local nextStep, si = LEAP, 0
		local burst = sc.prop("StarBurst")
		burst:tint(PALEGOLD)
		burst:alpha(1)
		local gone = false
		sc.every(function(t: number, dt: number)
			-- le pégase
			local pos: Vector3
			local cf: CFrame
			local fold, flap = 0.0, 0.0
			if t < LAND then
				pos = intro(t)
				local d = intro(t + 0.03) - pos
				cf = flying(sc, pos, d) * CFrame.Angles(0.12 * math.sin(t * 13), 0, 0)
				fold, flap = 0.3, 0.45 * math.sin(t * 9)
			else
				-- posé devant lui (cabré), puis en vol à côté de lui, puis il s'en va : passages fondus
				local look = sc.pos(0, 0, 0) - sc.pos(LP.X, 0, LP.Z)
				local rear = 0.22 * sc.hop(t, LAND, 0.55, 1) + 0.3 * sc.hop(t, 1.75, 0.4, 1) - 0.14 * sc.hop(t, BOW, 0.4, 1)
				local landCF = CFrame.lookAt(sc.pos(LP.X, 0, LP.Z), sc.pos(LP.X, 0, LP.Z) + look) * CFrame.new(0, 0, 2 * S) * CFrame.Angles(rear, 0, 0) * CFrame.new(0, 0, -2 * S)
				local tt = math.min(t, DOWN - 0.2)
				local cp = rideAt(tt + 0.2)
				local d = rideAt(tt + 0.24) - cp
				local left = if d.Magnitude > 0.01 then -(d.Unit:Cross(Vector3.yAxis)) else V(-1, 0, 0)
				local rp = cp + left * 4.5 + V(0, 2.2, 0)
				local rideCF = flying(sc, rp, if d.Magnitude > 0.01 then d else V(0, 0, -1)) * CFrame.Angles(0.1 * math.sin(t * 14), 0, 0)
				local op = outro(t)
				local outCF = flying(sc, op, outro(t + 0.03) - op)
				cf = landCF:Lerp(rideCF, sc.smooth(LEAP, LEAP + 0.3, t)):Lerp(outCF, sc.smooth(5.1, DOWN, t))
				pos = toScene(sc, cf.Position)
				fold = 1.1 * (1 - sc.smooth(LAND, LAND + 0.25, t))
				flap = if t < LEAP then 0.35 + 0.2 * math.sin(t * 6) else 0.15 + 0.5 * math.sin(t * 10)
			end
			local vis = sc.smooth(0.0, 0.2, t) * (1 - sc.smooth(6.0, 6.12, t))
			peg:place(cf, S)
			peg:alpha(1 - vis)
			local L0 = cf * CFrame.new(-0.5 * S, 3.4 * S, -0.9 * S)
			local R0 = cf * CFrame.new(0.5 * S, 3.4 * S, -0.9 * S) * CFrame.Angles(0, math.pi, 0)
			wl:place(wingAt(L0, fold, flap, -1), WS * S * 0.7)
			wr:place(wingAt(R0, fold, flap, 1), WS * S * 0.7)
			wl:alpha(1 - vis)
			wr:alpha(1 - vis)
			glitter.Parent.CFrame = cf * CFrame.new(0, 2.5 * S, 2.5 * S)
			sc.rate(glitter, 70 * vis)
			if t > 6.0 and not gone then
				gone = true
				local p = toScene(sc, cf.Position)
				sc.sparks(p, PALEGOLD, 40, 10, 0.5, 0.9, 0)
			end
			-- lui : il suit des yeux le pégase, puis s'incline devant lui
			if t > 0.9 and t < LEAP then
				local tgt = sc.near(car.yaw, sc.heading(LP.X - car.x, LP.Z - car.z))
				car.yaw += (tgt - car.yaw) * math.min(1, dt * 4)
				car.dpitch = -0.16 * sc.hop(t, BOW, 0.45, 1) - 0.05 * sc.hop(t, LEAP - 0.25, 0.25, 1)
			end
			-- tonneau au sommet (fini, il est remis à zéro : un tour complet ne se voit pas)
			local u = (t - ROLL) / 0.5
			car.droll = if u > 0 and u < 1 then TAU * E.inOutCubic(u) else 0
			car.dy = sc.bounce(t, DOWN, 0.35, 14)
			-- pont d'étoiles sous ses roues
			if t > LEAP + 0.05 and t < DOWN - 0.05 and t > nextStep then
				nextStep = t + 0.085
				si = si % #steps + 1
				steps[si].t = t
				steps[si].pos = V(car.x, car.y - 0.05, car.z)
			end
			for _, st in steps do
				local age = t - st.t
				if age >= 0 and age < 0.9 then
					st.p:place(sc.cf(st.pos.X, st.pos.Y, st.pos.Z) * CFrame.Angles(-math.pi / 2, 0, age * 2), 1.6 * (1 - 0.6 * age))
					st.p:alpha(math.clamp(age / 0.9, 0, 1) ^ 2)
				else
					st.p:alpha(1)
				end
			end
			-- étoile au sol quand il se pose
			local bk = math.clamp((t - DOWN) / 0.6, 0, 1)
			burst:place(sc.cf(0, 0.2, 0) * CFrame.Angles(0, t * 2, 0), V(1, 0.05, 1) * (2 + 10 * E.outCubic(bk)))
			burst:alpha(if bk > 0 and bk < 1 then 0.2 + 0.8 * bk else 1)
		end)
		sc.on(0.05, function()
			sc.sfx("shimmer", 0.5, 1.0, 1.6)
		end)
		sc.on(0.6, function()
			sc.sfx("whoosh", 0.45, 0.7, 1.0)
		end)
		sc.on(LAND, function()
			sc.sfx("bighit", 0.45, 1.2, 0.5)
			sc.dust(V(LP.X, 0.3, LP.Z), C(255, 240, 214), 18, 8, 3, 0.7)
			sc.sfx("angels", 0.45, 1.1, 1.4)
		end)
		sc.on(BOW, function()
			sc.sfx("chime", 0.45, 0.9, 0.8)
		end)
		sc.on(STAMP, function()
			sc.sfx("clack", 0.55, 0.8, 0.5)
			sc.ring(V(LP.X - 1, 0.15, LP.Z + 1), PALEGOLD, 1, 9, 0.5, 2)
			sc.sparks(V(LP.X - 1, 0.5, LP.Z + 1), PALEGOLD, 24, 10, 0.4, 0.6, 10)
		end)
		sc.on(LEAP, function()
			sc.sfx("whoosh", 0.55, 0.9, 0.8)
			sc.sfx("riserLong", 0.4, 1.0, 2.5)
			sc.dust(V(0, 0.3, 0), C(255, 240, 214), 14, 6, 2.6, 0.6)
		end)
		sc.on(ROLL, function()
			sc.sfx("zip", 0.5, 1.1, 0.8)
			sc.sparks(V(0, 9, 1), PALEGOLD, 30, 12, 0.4, 0.7, 4)
		end)
		sc.on(DOWN, function()
			sc.sfx("triumph", 0.55, 1.0, 1.6)
			sc.flash(C(255, 230, 170), 0.3, 0.3)
			sc.ring(V(0, 0.15, 0), PALEGOLD, 1, 14, 0.55, 2)
			sc.sparks(V(0, 1, 0), PALEGOLD, 40, 14, 0.45, 0.8, 8)
		end)
		sc.on(6.0, function()
			sc.sfx("sparkle", 0.5, 1.2, 1.0)
		end)
		-- caméra : le ciel, puis la rencontre, puis elle accompagne la chevauchée
		local camP = E.vtrack({ { 0, V(0, 3.2, 21) }, { 0.5, V(-6, 4, 26), E.inOutSine }, { LAND, V(-6, 4, 22), E.inOutSine }, { 2.2, V(-3, 3, 18), E.inOutSine }, { LEAP, V(0, 6, 28), E.inOutSine }, { 4.2, V(0, 10, 30), E.inOutSine }, { DOWN, V(0, 5, 24), E.inOutSine }, { 5.8, V(0, 4, 22), E.inOutSine }, { 6.4, V(0, 4, 22) } })
		local camL = E.vtrack({ { 0, V(0, 1.6, 0) }, { 0.5, V(0, 16, -20) }, { LAND, V(5, 2.5, -6) }, { 2.2, V(4, 2.5, -4) }, { LEAP, V(0, 3, -3) }, { 4.2, V(0, 6, -3) }, { DOWN, V(0, 2, 0) }, { 5.8, V(0, 1.6, 0) } })
		local camF = E.track({ { 0, 42 }, { 0.5, 62 }, { LAND, 56 }, { 2.2, 50 }, { LEAP, 58 }, { 4.2, 62 }, { DOWN, 50 }, { 5.8, 42 } })
		sc.cam(function(t: number)
			local f = sc.smooth(LEAP, LEAP + 0.3, t) * (1 - sc.smooth(DOWN - 0.2, DOWN, t))
			local c = V(car.x, car.y, car.z) * f
			return camP(t) + c * 0.35, camL(t) + c * 0.7, camF(t)
		end)
	end,
}

---------------------------------------------------------------------------------------------------
-- Celestial Oracle (Secret) : la nuit tombe et il se dissout dans le noir. Un cercle de runes se
-- trace au sol, deux anneaux s'élèvent au-dessus. Dans le ciel, un œil cosmique s'ouvre, cherche
-- du regard et se fixe sur le cercle : son rayon divin tombe, et dans la lumière il réapparaît,
-- d'abord en lumière pure, puis tel qu'il est, en lévitation au milieu des anneaux qui tournent.
-- L'œil cligne : les anneaux se referment sur lui en un éclair, il se pose, l'œil se ferme.
Z.celestial_oracle = {
	ground = { color = C(54, 48, 84), mat = Enum.Material.Slate },
	sky = { C(6, 4, 22), C(36, 20, 74), C(120, 70, 170) },
	needs = { "CosmicEye", "RuneCircle", "LightCone", "StarNode", "Ring" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(110, 100, 160), outdoor = C(110, 100, 160), ccTint = C(234, 228, 255) })
		sc.expose(-0.2)
		stars(sc, 22, 6.5, C(220, 210, 255))
		local _, _, H = carSize(sc)
		local RUNE, OPEN, LOCK, BEAM, SOLID, BLINK, DROP, CLOSE = 0.5, 1.6, 2.8, 3.0, 3.7, 4.7, 5.0, 5.8
		local EY, EZ, ES = 15.5, -9, 2.0
		local VIOLETC = C(170, 110, 255)
		local circ = sc.prop("RuneCircle")
		local ring1, ring2 = sc.prop("RuneCircle"), sc.prop("RuneCircle")
		for _, r in { circ, ring1, ring2 } do
			r:tint(C(130, 200, 255), "runes")
			r:alpha(1)
		end
		local eye = sc.prop("CosmicEye")
		eye:alpha(1)
		local beam = sc.prop("LightCone")
		beam:tint(C(226, 214, 255))
		beam:set({ Transparency = 0.8 })
		local swirl = {}
		for i = 1, 10 do
			swirl[i] = sc.prop("StarNode")
			swirl[i]:tint(C(210, 190, 255))
			swirl[i]:alpha(1)
		end
		local skin = sc.ghost(C(200, 180, 255), Enum.Material.Neon, 1)
		local glow = sc.light(V(0, 3, 0), VIOLETC, 26, 0)
		local fade = sc.sparks(V(0, 1.5, 0), VIOLETC, 0, 3, 0.35, 1.2, -3)
		fade.Parent.Size = V(5, 2, 5)
		local liftY = E.track({ { BEAM, 0 }, { 4.2, 3.2, E.inOutSine }, { DROP, 3.2 }, { 5.7, 0, E.inOutCubic } })
		local look = E.vtrack({ { OPEN + 0.3, V(0, 0, 0) }, { 1.95, V(-0.7, -0.2, 0) }, { 2.2, V(0.6, 0.15, 0) }, { 2.5, V(0.3, -0.35, 0) }, { LOCK, V(0, -0.45, 0), E.outBack } })
		sc.every(function(t: number)
			-- il se dissout dans le noir, puis renaît dans le rayon
			car.hide = sc.smooth(0.15, 0.6, t) * (1 - sc.smooth(SOLID, SOLID + 0.6, t))
			car.dy = liftY(t) + sc.bounce(t, 5.7, 0.15, 16)
			car.dyaw = TAU * E.inOutSine(math.clamp((t - SOLID) / 1.9, 0, 1))
			overlay(sc, skin)
			local ghostK = sc.smooth(BEAM + 0.1, BEAM + 0.5, t) * (1 - sc.smooth(SOLID + 0.2, SOLID + 0.9, t))
			sc.ghostAlpha(skin, 1 - ghostK * (0.45 + 0.15 * math.sin(t * 20)))
			fade.Parent.CFrame = sc.cf(car.x, car.y + car.dy + 1.5, car.z)
			sc.rate(fade, 40 * sc.smooth(0.15, 0.3, t) * (1 - sc.smooth(0.6, 0.8, t)) + 30 * ghostK)
			-- cercle au sol : il se trace en tournant
			local draw = E.outCubic(math.clamp((t - RUNE) / 0.8, 0, 1))
			local off = sc.smooth(6.3, 6.7, t)
			circ:place(sc.cf(0, 0.08, 0) * CFrame.Angles(0, -t * 0.4 - 2 * (1 - draw), 0), V(1.6 * draw + 0.001, 1, 1.6 * draw + 0.001))
			circ:alpha(if t < RUNE then 1 else off)
			-- anneaux en lévitation : ils montent, puis tournent autour de lui comme une sphère armillaire
			local up = E.outCubic(math.clamp((t - 1.0) / 0.7, 0, 1))
			local orbit = sc.smooth(BEAM, BEAM + 0.6, t)
			local shut = E.inBack(math.clamp((t - BLINK) / 0.3, 0, 1))
			local cy = car.dy + H * 0.5
			for k, r in { ring1, ring2 } do
				local h = up * (2 + 2.6 * k) * (1 - orbit) + cy * orbit
				local tilt = (0.35 * k) * (1 - orbit) + (if k == 1 then math.pi / 2 else 1.1) * orbit
				local spin = t * (if k == 1 then 1.3 else -1.7)
				local s = (1.15 - 0.3 * k) * (1 - orbit * 0.3) * (1 - shut)
				r:place(sc.cf(0, h, 0) * CFrame.Angles(0, spin, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.Angles(0, t * 2, 0), math.max(0.001, s))
				r:alpha(if t < 1.0 or shut >= 1 then 1 else 1 - sc.smooth(1.0, 1.3, t))
			end
			-- l'œil : il s'ouvre, cherche, se fixe ; il cligne au moment de la révélation, puis se ferme
			local open = E.outBack(math.clamp((t - OPEN) / 0.6, 0, 1)) * (1 - E.inCubic(math.clamp((t - CLOSE) / 0.6, 0, 1)))
			local blink = 1 - sc.hop(t, BLINK, 0.26, 1)
			local lid = math.max(0.03, open * blink)
			local ecf = sc.cf(0, EY + 0.3 * math.sin(t * 1.3), EZ) * FACE * CFrame.Angles(-0.25, 0, 0)
			local ev = sc.smooth(OPEN - 0.2, OPEN + 0.2, t) * (1 - sc.smooth(6.2, 6.5, t))
			eye:place(ecf, V(ES, ES * lid, ES))
			eye:alpha(1 - ev)
			local lk = look(t)
			for _, tag in { "iris", "pupil" } do
				local pc = eye:part(tag)
				local dil = if tag == "pupil" then 1 - 0.35 * sc.smooth(LOCK - 0.1, LOCK + 0.1, t) else 1
				pc.Size = pc.Size * V(dil, dil, 1)
				pc.CFrame = ecf * CFrame.new(lk.X * ES, lk.Y * ES * lid, 0) * CFrame.new(0, 0, (if tag == "iris" then -0.975 else -1.02) * ES)
			end
			eye:part("lids").CFrame = ecf * CFrame.new(-0.1508 * ES, 0, -0.09 * ES) * CFrame.Angles(0, 0, t * 0.15)
			-- étoiles aspirées dans l'iris
			for i, s in ipairs(swirl) do
				local u = ((t * 0.55 + i / #swirl) % 1)
				local a = i * 2.4 + u * 5
				local r = 9 * (1 - u)
				local vis = sc.smooth(OPEN, OPEN + 0.4, t) * (1 - sc.smooth(BEAM, BEAM + 0.3, t))
				s:place(ecf * CFrame.new(r * math.cos(a), r * math.sin(a), -2), 0.3 * (1 - u) + 0.05)
				s:alpha(1 - vis * math.sin(u * math.pi))
			end
			-- rayon divin, de l'œil vers le cercle
			local bk = sc.smooth(BEAM, BEAM + 0.15, t) * (1 - sc.smooth(DROP, DROP + 0.4, t))
			local wide = 1 + 0.8 * sc.hop(t, BLINK, 0.4, 1)
			local from = ecf.Position
			local to = sc.pos(0, 0, 0)
			beam:place(CFrame.lookAt(from, to) * CFrame.Angles(-math.pi / 2, 0, 0), V(3.6 * wide, (to - from).Magnitude, 3.6 * wide))
			beam:alpha(1 - bk)
			glow.Parent.CFrame = sc.cf(0, car.dy + 3, 0)
			glow.Brightness = 2.2 * bk + 0.6 * draw * (1 - off)
		end)
		sc.home(5.75, 6.3)
		sc.on(0.1, function()
			sc.sfx("suck", 0.45, 0.6, 1.2)
		end)
		sc.on(RUNE, function()
			sc.sfx("shimmer", 0.45, 0.8, 1.6)
		end)
		sc.on(1.0, function()
			sc.sfx("riser", 0.4, 0.8, 1.2)
		end)
		sc.on(OPEN, function()
			sc.sfx("choir", 0.5, 0.7, 2.4)
			sc.sfx("low", 0.4, 0.8, 1.2)
		end)
		sc.on(LOCK, function()
			sc.sfx("ding", 0.45, 0.7, 0.6)
		end)
		sc.on(BEAM, function()
			sc.sfx("powered", 0.5, 0.9, 1.4)
			sc.flash(C(220, 200, 255), 0.4, 0.3)
			sc.ring(V(0, 0.12, 0), VIOLETC, 1, 12, 0.6, 2)
		end)
		sc.on(SOLID, function()
			sc.sfx("chimes", 0.5, 0.9, 1.2)
		end)
		sc.on(BLINK, function()
			sc.flash(C(255, 250, 255), 0.7, 0.4)
			sc.sfx("boom", 0.5, 1.2, 1.6)
			sc.sfx("angels", 0.5, 1.0, 2.0)
			sc.sparks(V(0, 3.2 + H * 0.5, 0), C(230, 214, 255), 60, 18, 0.5, 0.9, 4)
			sc.ring(V(0, 3.2, 0), VIOLETC, 2, 24, 0.6, 3)
			sc.shake(1.2)
		end)
		sc.on(5.7, function()
			sc.sfx("clack", 0.45, 0.8, 0.4)
			sc.ring(V(0, 0.12, 0), C(130, 200, 255), 1, 10, 0.5, 2)
		end)
		sc.on(CLOSE, function()
			sc.sfx("suck", 0.35, 1.2, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 9, 22), E.inOutSine }, { 1.4, V(-5, 6, 25), E.inOutSine }, { OPEN, V(0, 3, 26), E.inOutSine }, { LOCK, V(0, 2.4, 25), E.inOutSine }, { BEAM, V(3, 4, 22), E.inOutSine }, { 4.5, V(-3, 5, 19), E.inOutSine }, { BLINK, V(0, 5, 21), E.inOutSine }, { 5.8, V(0, 4.5, 22), E.inOutSine }, { 6.5, V(0, 3.6, 22), E.inOutSine }, { 7.2, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 0, -2) }, { 1.4, V(0, 2, -2) }, { OPEN, V(0, 12, -8) }, { LOCK, V(0, 13, -8) }, { BEAM, V(0, 6, -3) }, { 4.5, V(0, 4.2, 0) }, { BLINK, V(0, 4.4, 0) }, { 5.8, V(0, 2, 0) }, { 6.5, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 52 }, { 1.4, 56 }, { OPEN, 60 }, { LOCK, 58 }, { BEAM, 60 }, { 4.5, 50 }, { BLINK, 54 }, { 5.8, 46 }, { 6.5, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Heavenly Throne (Divin) : une mer de nuages monte et l'engloutit. Deux trompettes d'or sortent
-- des nuages et sonnent, les portes du ciel s'élèvent au fond, un trône géant descend du ciel devant
-- elles, son soleil d'or derrière lui. Les portes s'ouvrent : la lumière déborde, et il réapparaît
-- dans une explosion blanche et or qui chasse les nuages. Ailes déployées, couronné d'un halo, il
-- fait un tour d'honneur au-dessus du sol pendant que pleuvent les plumes ; les portes se referment.
Z.heavenly_throne = {
	ground = CLOUDG,
	sky = { C(120, 96, 60), C(236, 190, 120), C(255, 246, 220) },
	needs = { "HeavenGate", "GateDoor", "SkyThrone", "GrandHalo", "Trumpet", "CloudBank", "CloudPad", "AngelWing", "Plume", "LightCone", "Ring", "SkyIsle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		heavenMood(sc)
		sc.expose(-0.9)
		local _, W, H = carSize(sc)
		local SEA, HORNS, GATE, THRONE, OPEN, BOOM, GLORY, END = 0.2, 0.9, 1.3, 1.9, 3.4, 4.45, 5.3, 7.1
		local GZ, GS = -20, 1.3
		local TZ, TS = -12, 1.25
		-- îles au loin
		heavenDecor(sc, 7.4)
		-- mer de nuages
		local sea = {}
		for i = 1, 9 do
			local a = (i / 9) * TAU + 0.4
			local r = 5.5 + (i % 3) * 2.2
			local p = sc.prop("CloudPad")
			p:alpha(1)
			sea[i] = { p = p, x = r * math.cos(a), z = r * math.sin(a) * 0.8, s = 1.4 + rnd(i, 1) * 0.8, ph = rnd(i, 2) * TAU }
		end
		local banks = {}
		for i = 1, 4 do
			local b = sc.prop("CloudBank")
			b:alpha(1)
			banks[i] = { p = b, x = (if i % 2 == 0 then 1 else -1) * (8 + i * 2), z = -6 - i * 3.5 }
		end
		-- trompettes
		local horns = {}
		for i, s in { -1, 1 } do
			local h = sc.prop("Trumpet")
			h:tint(C(240, 190, 70))
			horns[i] = { p = h, s = s }
		end
		-- portes du ciel
		local gate = sc.prop("HeavenGate")
		local doorL, doorR = sc.prop("GateDoor"), sc.prop("GateDoor")
		local gateLight = sc.prop("LightCone")
		gateLight:tint(C(255, 244, 214))
		gateLight:set({ Transparency = 0.82 })
		-- trône et son soleil
		local throne = sc.prop("SkyThrone")
		local sun = sc.prop("GrandHalo")
		-- gloire du héros
		local wl, wr = sc.prop("AngelWing"), sc.prop("AngelWing")
		local crown = sc.prop("GrandHalo")
		for _, w in { wl, wr } do
			w:tint(C(255, 250, 240))
			w:alpha(1)
		end
		crown:alpha(1)
		local plumes = {}
		for i = 1, 18 do
			local p = sc.prop("Plume")
			p:alpha(1)
			plumes[i] = { p = p, x = (rnd(i, 3) - 0.5) * 24, z = -10 + rnd(i, 4) * 14, ph = rnd(i, 5) * TAU, t0 = GLORY + rnd(i, 6) * 0.8 }
		end
		local skin = sc.ghost(C(255, 248, 230), Enum.Material.Neon, 1)
		local glow = sc.light(V(0, 4, 0), C(255, 230, 170), 30, 0)
		local gateGlow = sc.light(V(0, 8, GZ + 2), C(255, 240, 200), 40, 0)
		local horn1 = sc.sparks(V(0, 0, 0), PALEGOLD, 0, 8, 0.4, 0.6, 0)
		local horn2 = sc.sparks(V(0, 0, 0), PALEGOLD, 0, 8, 0.4, 0.6, 0)
		local throneY = E.track({ { THRONE, 34 }, { 3.2, 0, E.outCubic }, { END, 0 }, { 7.7, 30, E.inCubic } })
		local gateY = E.track({ { GATE, -24 }, { 2.4, 0, E.outCubic }, { END, 0 }, { 7.7, -24, E.inCubic } })
		local doorA = E.track({ { OPEN, 0 }, { 4.2, 1.75, E.outCubic }, { END, 1.75 }, { 7.6, 0, E.inOutCubic } })
		local liftY = E.track({ { GLORY, 0 }, { 5.8, 1.6, E.outCubic }, { 6.8, 1.6 }, { 7.3, 0, E.inOutCubic } })
		local flap = 0.0
		sc.every(function(t: number)
			-- nuages : ils montent et l'engloutissent, puis l'explosion les chasse
			local rise = E.outCubic(math.clamp((t - SEA) / 0.7, 0, 1))
			local blow = E.outCubic(math.clamp((t - BOOM) / 0.6, 0, 1))
			local seaOff = sc.smooth(BOOM + 0.3, BOOM + 0.7, t)
			for i, c in sea do
				local push = 1 + 1.6 * blow
				c.p:place(sc.cf(c.x * push, -2.2 + 2.2 * rise + 0.25 * math.sin(t * 1.6 + c.ph) + blow * 1.5, c.z * push) * CFrame.Angles(0, c.ph + t * 0.1, 0), V(c.s, c.s * (0.8 + 0.3 * rise), c.s))
				c.p:alpha(if t < SEA then 1 else seaOff)
			end
			for i, b in banks do
				local on = sc.smooth(SEA, SEA + 0.6, t) * (1 - sc.smooth(7.4, 7.8, t))
				b.p:place(sc.cf(b.x, -1 + 0.3 * math.sin(t + i), b.z) * CFrame.Angles(0, 0.1 * i, 0), 1.3)
				b.p:alpha(1 - on)
			end
			car.hide = sc.smooth(0.5, 0.85, t) * (1 - sc.smooth(BOOM, BOOM + 0.12, t))
			-- trompettes : elles sortent des nuages, sonnent deux fois
			for i, h in horns do
				local up = E.outBack(math.clamp((t - HORNS - i * 0.08) / 0.4, 0, 1)) * (1 - sc.smooth(7.3, 7.7, t))
				local blowK = sc.hop(t, HORNS + 0.45, 0.6, 1) + sc.hop(t, GLORY + 0.1, 0.7, 1)
				local x = h.s * 10
				local cf = sc.cf(x, -3 + 8.5 * up, -3) * CFrame.Angles(0, -h.s * 0.5, 0) * CFrame.Angles(0.75 + 0.08 * blowK, 0, 0) * CFrame.Angles(0, 0, 0.05 * math.sin(t * 20) * blowK)
				h.p:place(cf, 1.6)
				h.p:alpha(if up <= 0.01 then 1 else 0)
				local bell = cf * CFrame.new(0, 0, -4.4 * 1.6)
				local e = if i == 1 then horn1 else horn2
				e.Parent.CFrame = bell
				sc.rate(e, 90 * blowK)
			end
			-- portes du ciel
			local gy = gateY(t)
			local gcf = sc.cf(0, gy, GZ) * FACE
			gate:place(gcf, GS)
			local a = doorA(t)
			doorL:place(gcf * CFrame.new(-4 * GS, 0, 1.3 * GS) * CFrame.Angles(0, math.pi - a, 0), GS)
			doorR:place(gcf * CFrame.new(4 * GS, 0, 1.3 * GS) * CFrame.Angles(0, a, 0), GS)
			local lightK = sc.smooth(OPEN + 0.1, 4.0, t) * (1 - sc.smooth(7.0, 7.5, t))
			gateLight:place(sc.cf(0, 7 * GS + gy, GZ - 1) * CFrame.Angles(math.pi / 2, 0, 0), V(5 + 4 * lightK, 15, 5 + 4 * lightK))
			gateLight:alpha(1 - lightK * 0.9)
			gateGlow.Parent.CFrame = sc.cf(0, 8 + gy, GZ + 2)
			gateGlow.Brightness = 3 * lightK
			-- trône, descendu du ciel devant les portes, son soleil derrière lui
			local ty = throneY(t)
			local tcf = sc.cf(0, ty, TZ) * FACE
			throne:place(tcf * CFrame.Angles(0, 0, 0.04 * math.sin(t * 2.5) * (1 - sc.smooth(2.9, 3.2, t))), TS)
			sun:place(tcf * CFrame.new(0, 10.5 * TS, 1.2) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, t * 0.6, 0), 1.25 + 0.15 * sc.hop(t, BOOM, 0.6, 1))
			-- l'explosion : il revient, blanc puis tel qu'il est
			overlay(sc, skin)
			local white = sc.smooth(BOOM - 0.05, BOOM + 0.05, t) * (1 - sc.smooth(BOOM + 0.35, BOOM + 1.0, t))
			sc.ghostAlpha(skin, 1 - white * 0.85)
			car.dy = liftY(t)
			car.dyaw = TAU * E.inOutSine(math.clamp((t - 5.6) / 1.5, 0, 1))
			-- ailes et halo de gloire
			local wk = E.outBack(math.clamp((t - GLORY) / 0.4, 0, 1)) * (1 - sc.smooth(7.0, 7.35, t))
			flap = 0.25 + 0.3 * math.sin((t - GLORY) * 6) * wk
			local L0, R0 = carWings(sc, 0.75)
			wl:place(wingAt(L0, 1.2 * (1 - wk), flap, -1), math.max(0.001, 0.85 * wk))
			wr:place(wingAt(R0, 1.2 * (1 - wk), flap, 1), math.max(0.001, 0.85 * wk))
			wl:alpha(if wk > 0.01 then 0 else 1)
			wr:alpha(if wk > 0.01 then 0 else 1)
			local ck = E.outBack(math.clamp((t - GLORY - 0.3) / 0.4, 0, 1)) * (1 - sc.smooth(7.0, 7.35, t))
			crown:place(fullCF(sc) * CFrame.new(0, H + 1.2 + 0.15 * math.sin(t * 3), 0) * CFrame.Angles(0, t * 1.5, 0), math.max(0.001, 0.42 * ck))
			crown:alpha(if ck > 0.01 then 0 else 1)
			-- pluie de plumes
			for i, f in plumes do
				local u = t - f.t0
				if u > 0 and u < 2.2 then
					f.p:place(sc.cf(f.x + math.sin(u * 2.2 + f.ph) * 1.4, 16 - u * 6.5, f.z) * CFrame.Angles(0.5 * math.sin(u * 3 + f.ph), u * 1.6 + f.ph, 0.4 * math.cos(u * 2.5)), 1.1)
					f.p:alpha(sc.smooth(1.7, 2.2, u))
				else
					f.p:alpha(1)
				end
			end
			glow.Parent.CFrame = sc.cf(0, 4 + car.dy, 0)
			glow.Brightness = 4 * white + 1.2 * wk
		end)
		sc.home(7.3, 7.75)
		sc.on(SEA, function()
			sc.sfx("whoosh", 0.45, 0.6, 1.2)
		end)
		sc.on(HORNS + 0.45, function()
			sc.sfx("triumph", 0.55, 1.0, 1.8)
		end)
		sc.on(GATE, function()
			sc.sfx("low", 0.45, 0.6, 2.0)
			sc.shake(0.6)
		end)
		sc.on(THRONE, function()
			sc.sfx("choir", 0.5, 0.9, 2.5)
		end)
		sc.on(3.2, function()
			sc.sfx("bighit", 0.5, 0.6, 0.8)
			sc.dust(V(0, 0.5, TZ), C(255, 255, 255), 24, 10, 4, 0.8)
			sc.shake(0.9)
		end)
		sc.on(OPEN, function()
			sc.sfx("riserLong", 0.5, 1.0, 1.2)
			sc.sfx("angels", 0.5, 1.0, 2.5)
		end)
		sc.on(BOOM, function()
			sc.flash(C(255, 252, 240), 0.95, 0.55)
			sc.sfx("boom", 0.65, 1.0, 2.2)
			sc.sfx("prize", 0.5, 1.0, 2.5)
			sc.shake(2.4)
			sc.ring(V(0, 0.2, 0), C(255, 255, 255), 2, 30, 0.7, 3)
			sc.ring(V(0, 0.2, 0), PALEGOLD, 1, 22, 0.9, 2, 0.1)
			sc.ring(V(0, 2.5, 0), PALEGOLD, 1, 16, 0.6, 2, 0.2)
			sc.sparks(V(0, 2, 0), C(255, 250, 230), 70, 26, 0.55, 1.0, 6)
			sc.sparks(V(0, 2, 0), PALEGOLD, 60, 18, 0.45, 1.2, 4)
			sc.dust(V(0, 0.5, 0), C(255, 255, 255), 30, 18, 4, 0.9)
		end)
		sc.on(GLORY, function()
			sc.sfx("chimes", 0.5, 1.0, 1.4)
		end)
		sc.on(GLORY + 0.1, function()
			sc.sfx("triumph", 0.45, 1.2, 1.8)
		end)
		sc.on(7.3, function()
			sc.sfx("clack", 0.4, 0.9, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 6, 26), E.inOutSine }, { HORNS + 0.4, V(-6, 4, 24), E.inOutSine }, { THRONE, V(0, 3, 30), E.inOutSine }, { 3.2, V(0, 5, 32), E.inOutSine }, { OPEN, V(3, 4, 28), E.inOutSine }, { BOOM, V(0, 3.4, 20), E.inOutSine }, { GLORY, V(0, 4, 22), E.inOutSine }, { 6.6, V(0, 7, 34), E.inOutSine }, { 7.4, V(0, 4.4, 22), E.inOutSine }, { 8.0, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 1, -4) }, { HORNS + 0.4, V(0, 5, -4) }, { THRONE, V(0, 14, -14) }, { 3.2, V(0, 9, -12) }, { OPEN, V(0, 8, -14) }, { BOOM, V(0, 2.4, 0) }, { GLORY, V(0, 3, 0) }, { 6.6, V(0, 7, -8) }, { 7.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 54 }, { HORNS + 0.4, 56 }, { THRONE, 60 }, { 3.2, 58 }, { OPEN, 56 }, { BOOM, 54 }, { GLORY, 52 }, { 6.6, 60 }, { 7.4, 44 }, { 8.0, 42 } }
		)
	end,
}

return Z
