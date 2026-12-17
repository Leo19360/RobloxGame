--!strict
-- Scènes signature de la zone 5, Pays des bonbons : une mise en scène par voiture.
-- Accessoires Blender : blender/scenekit_z5.py. Moteur et repère : voir Signature/init.luau.
-- Durées : Commun 3,0 s, Peu commun 3,4 s, Rare 4,0 s, Épique 4,8 s, Légendaire 5,6 s, Mythique 6,4 s,
-- Secret 7,2 s, Divin 8,0 s.

local C = Color3.fromRGB
local V = Vector3.new
local TAU = math.pi * 2

local PINK = C(255, 120, 180)
local HOT = C(240, 60, 130)
local MINT = C(120, 226, 190)
local LEMON = C(250, 220, 90)
local SKYB = C(110, 186, 250)
local LILAC = C(180, 140, 246)
local ORANGE = C(250, 150, 60)
local RED = C(226, 40, 50)
local WHITE = Color3.new(1, 1, 1)
local CREAM = C(250, 236, 204)
local CHOC = C(84, 46, 26)
local CARAMEL = C(214, 136, 40)
local GOLD = C(206, 150, 40)
local CANDY = { HOT, LEMON, MINT, SKYB, LILAC, ORANGE, RED, PINK }
local RAINBOW = { C(235, 50, 50), C(250, 140, 40), C(250, 216, 60), C(80, 210, 90), C(70, 140, 250), C(160, 90, 240) }
local SUGAR = { color = C(166, 110, 146), mat = Enum.Material.SmoothPlastic }
local MINTG = { color = C(84, 146, 132), mat = Enum.Material.SmoothPlastic }
local LILACG = { color = C(118, 100, 164), mat = Enum.Material.SmoothPlastic }
local CHOCG = { color = C(110, 74, 54), mat = Enum.Material.SmoothPlastic }
local BISCUIT = { color = C(136, 98, 64), mat = Enum.Material.Sand }
local NIGHTG = { color = C(70, 60, 104), mat = Enum.Material.SmoothPlastic }
local COTTON = { C(120, 170, 240), C(190, 180, 246), C(250, 190, 226), C(255, 226, 214) }
local SORBET = { C(250, 150, 130), C(255, 190, 150), C(255, 226, 170) }
local MINTSKY = { C(60, 150, 170), C(130, 214, 200), C(214, 250, 226) }
local STORM = { C(26, 14, 34), C(70, 24, 60), C(150, 40, 70) }
local AMBER = { C(44, 20, 16), C(116, 54, 24), C(206, 130, 56) }
local COCOA = { C(50, 26, 30), C(120, 66, 60), C(230, 170, 150) }
local GALA = { C(14, 10, 40), C(60, 30, 100), C(170, 80, 160) }
local DREAM = { C(90, 110, 220), C(190, 150, 240), C(255, 200, 230), C(255, 236, 200) }

local function mood(sc: any)
	sc.mood({ ambient = C(210, 198, 206), outdoor = C(210, 198, 206), ccTint = C(255, 244, 250) })
	sc.expose(0)
end
local function eveMood(sc: any)
	sc.mood({ ambient = C(140, 124, 160), outdoor = C(140, 124, 160), ccTint = C(250, 232, 250) })
	sc.expose(0)
end

local function polar(r: number, deg: number): (number, number)
	local a = math.rad(deg)
	return r * math.cos(a), r * math.sin(a)
end
-- fait sortir du sol (ou y rentrer) un accessoire posé en cf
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
-- repère monde de la voiture (pose + décalages de l'image en cours) : -Z = le nez, +X = son flanc droit
local function carCF(sc: any): CFrame
	local c = sc.car
	return sc.cf(c.x + c.dx, c.y + c.dy, c.z + c.dz) * CFrame.Angles(0, c.yaw + c.dyaw - sc.heading(0, -1), 0)
end
-- longueur, largeur, hauteur de la voiture
local function carSize(sc: any): (number, number, number)
	local s = sc.model:GetExtentsSize()
	return math.clamp(math.max(s.X, s.Z), 5, 12), math.clamp(math.min(s.X, s.Z), 2.5, 6), math.clamp(s.Y, 1.6, 5)
end
-- point du monde -> coordonnées de la scène (pour sc.bolt, sc.sparks, sc.dust…)
local function toScene(sc: any, world: Vector3): Vector3
	return sc.cf(0, 0, 0):PointToObjectSpace(world)
end
-- tend entre deux points du monde une pièce d'un stud de long sur son axe Z (réglisse, crème)
local function seg(p: any, a: Vector3, b: Vector3, w: number)
	local d = b - a
	local len = d.Magnitude
	if len < 0.02 then
		return
	end
	local up = if math.abs(d.Y) > len * 0.97 then V(1, 0, 0) else V(0, 1, 0)
	p:place(CFrame.lookAt(a + d / 2, b, up), V(w, w, len * 1.1))
end
-- dresse de a vers b une pièce d'un stud de haut, origine en bas (bâton, coulée, fil de gomme)
local function col(p: any, a: Vector3, b: Vector3, w: number)
	local d = b - a
	local len = d.Magnitude
	if len < 0.02 then
		return
	end
	local up = if math.abs(d.Y) > len * 0.97 then V(1, 0, 0) else V(0, 1, 0)
	p:place(CFrame.lookAt(a, b, up) * CFrame.Angles(-math.pi / 2, 0, 0), V(w, len, w))
end
-- paillettes de sucre qui flottent sur toute la scène ; rend l'émetteur
local function sparkle(sc: any, color: Color3, rate: number): any
	local e = sc.sparks(V(0, 0.5, -2), color, 0, 2.4, 0.3, 3.0, -1.0)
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
-- chute libre avec rebonds, en coordonnées de scène. Chaque élément : { p, pos, v, t0, s, out? } ;
-- o : { g, rest, rad, out, car (rebondit sur la carrosserie), onCar(b), onGround(b) }
local function fall(sc: any, items: { any }, o: any)
	local L, W, H = carSize(sc)
	local g, rest, rad = o.g or 60, o.rest or 0.45, o.rad or 0.5
	sc.every(function(t: number, dt: number)
		local origin = sc.cf(0, 0, 0)
		local ccf = if o.car then carCF(sc) else nil
		for _, b in items do
			if b.dead or t < b.t0 then
				continue
			end
			if not b.live then
				b.live = true
				b.rot = b.rot or CFrame.Angles(b.t0 * 7, b.t0 * 13, b.t0 * 5)
				b.spin = b.spin or V(math.sin(b.t0 * 31), math.sin(b.t0 * 17), math.cos(b.t0 * 23)) * 9
				b.p:alpha(0)
			end
			local fade = math.clamp((t - (b.out or o.out or 99)) / 0.3, 0, 1)
			if fade >= 1 then
				b.dead = true
				b.p:alpha(1)
				continue
			end
			b.v += V(0, -g * dt, 0)
			b.pos += b.v * dt
			local floor = b.s * rad
			if ccf and b.v.Y < 0 then
				local l = ccf:PointToObjectSpace(origin * b.pos)
				local roof = H * 0.86 + floor
				if math.abs(l.X) < W * 0.5 and math.abs(l.Z) < L * 0.5 and l.Y < roof and l.Y > roof - 1.8 then
					local push = V(l.X, 0, l.Z * 0.3)
					push = if push.Magnitude < 0.05 then V(1, 0, 0) else push.Unit
					local away = origin:VectorToObjectSpace(ccf:VectorToWorldSpace(push))
					b.pos += V(0, roof - l.Y, 0)
					b.v = V(b.v.X * 0.4 + away.X * 7, -b.v.Y * 0.5, b.v.Z * 0.4 + away.Z * 7)
					if o.onCar then
						o.onCar(b)
					end
				end
			end
			if b.pos.Y < floor and b.v.Y < 0 then
				b.pos = V(b.pos.X, floor, b.pos.Z)
				if not b.hit then
					b.hit = true
					if o.onGround then
						o.onGround(b)
					end
				end
				b.v = V(b.v.X * 0.6, if b.v.Y > -4 then 0 else -b.v.Y * rest, b.v.Z * 0.6)
				b.spin *= 0.55
			end
			b.rot *= CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
			b.p:place(origin * CFrame.new(b.pos) * b.rot, b.s * (1 - fade))
		end
	end)
end

local Z: { [string]: any } = {}

---------------------------------------------------------------------------------------------------
-- Gumdrop Buggy (Commun) : neuf gélifiés tombent du ciel en rebondissant autour de lui, puis roulent
-- un à un sous ses roues (il tressaute sur chacun comme sur des dos-d'âne) ; ils se tassent tous
-- ensemble et sautent d'un même élan, et le buggy saute avec eux en faisant un tour sur lui-même.
Z.gumdrop_buggy = {
	ground = SUGAR,
	sky = COTTON,
	needs = { "Gumdrop", "Lollipop", "CandyCane" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		sparkle(sc, C(255, 236, 246), 10)
		decor(sc, { { "Lollipop", -15, -10, 0.9, 0 }, { "Lollipop", 14, -11, 0.74, 0, { a = MINT } }, { "CandyCane", -9, -13, 0.8, 90 }, { "CandyCane", 10, -13, 0.7, -90 } }, 2.42)
		local N = 9
		local gums = {}
		for i = 1, N do
			local x, z = polar(1, 150 + (i - 1) * 240 / (N - 1))
			x, z = x * 9, z * 6
			local p = sc.prop("Gumdrop")
			p:tint(CANDY[(i - 1) % #CANDY + 1], "body")
			p:alpha(1)
			gums[i] = { p = p, x = x, z = z, s = 0.82 + 0.26 * ((i * 0.618) % 1), t0 = 0.1 + (i - 1) * 0.07, tB = 1.12 + ((i * 4) % N) * 0.085, ph = i * 1.9 }
		end
		local function squashed(m: any, pos: Vector3, rot: CFrame, q: number, g: number)
			m.p:place(sc.cf(pos.X, pos.Y, pos.Z) * rot, V(m.s * (1 + 0.3 * q), m.s * (1 - 0.5 * q), m.s * (1 + 0.3 * q)) * math.max(0.001, g))
		end
		sc.every(function(t: number)
			local dy, droll, dpitch = 0, 0, 0
			for i, m in gums do
				local u = t - m.t0
				if u < 0 or t > 2.6 then
					m.p:alpha(1)
					continue
				end
				m.p:alpha(0)
				if t < m.tB then -- chute et rebonds sur place
					local y = 12 * math.exp(-3.6 * u) * math.abs(math.cos(u * 7.2))
					local q = math.clamp(1 - y / 0.9, 0, 1) * math.exp(-2.2 * u) * 0.9
					squashed(m, V(m.x, y, m.z), CFrame.Angles(0, m.ph, 0), q, 1)
				elseif t < m.tB + 0.55 then -- roule sous la voiture et ressort de l'autre côté
					local k = E.inOutSine((t - m.tB) / 0.55)
					local x, z = m.x * (1 - 1.9 * k), m.z * (1 - 1.9 * k)
					local axis = V(-m.z, 0, m.x).Unit
					local turn = CFrame.fromAxisAngle(axis, k * 1.9 * math.sqrt(m.x * m.x + m.z * m.z) / (0.6 * m.s))
					m.p:place(sc.cf(x, 0.6 * m.s, z) * turn * CFrame.new(0, -0.6 * m.s, 0), m.s)
					local h = sc.hop(t, m.tB + 0.2, 0.16, 1)
					dy += h * 0.42
					droll += h * 0.07 * (if i % 2 == 0 then 1 else -1)
					dpitch += h * 0.05 * (if i % 3 == 0 then 1 else -1)
				else -- de l'autre côté : se tasse puis saute
					local x, z = -m.x * 0.9, -m.z * 0.9
					local q = 0.6 * sc.smooth(2.02, 2.14, t) * (1 - sc.smooth(2.14, 2.2, t)) - 0.4 * sc.hop(t, 2.14, 0.3, 1)
					local y = sc.hop(t, 2.14, 0.44, 6 + (i % 3))
					squashed(m, V(x, y, z), CFrame.Angles(0, m.ph + sc.smooth(2.14, 2.58, t) * 5, 0), q, 1 - sc.smooth(2.4, 2.58, t))
				end
			end
			-- le buggy : regarde tomber les bonbons, tressaute sur chacun, puis saute avec eux
			local k = math.clamp((t - 2.14) / 0.44, 0, 1)
			car.dy = dy + sc.hop(t, 2.14, 0.44, 3.2) + sc.bounce(t, 2.58, 0.24, 20) - 0.18 * sc.smooth(2.02, 2.14, t) * (1 - sc.smooth(2.14, 2.18, t))
			car.droll = droll
			car.dpitch = dpitch
			car.dyaw = (if k > 0 and k < 1 then TAU * E.inOutCubic(k) else 0) + math.sin(t * 5) * 0.12 * sc.smooth(0.1, 0.4, t) * (1 - sc.smooth(0.9, 1.1, t))
		end)
		for i, m in gums do
			sc.on(m.t0 + 0.218, function()
				sc.dust(V(m.x, 0.3, m.z), C(255, 220, 236), 5, 6, 1.4, 0.45)
				sc.sfx("tick", 0.3, 0.8 + i * 0.07, 0.25)
			end)
			sc.on(m.tB + 0.25, function()
				sc.sfx("clack", 0.2, 1.2 + (i % 4) * 0.12, 0.2)
				sc.sparks(V(0, 0.4, 0), m.p:part("body").Color, 6, 9, 0.4, 0.4, 20)
			end)
		end
		sc.on(2.14, function()
			sc.ring(V(0, 0.1, 0), PINK, 2, 15, 0.45, 2)
			sc.sfx("whoosh", 0.45, 1.2, 0.6)
			sc.sfx("ding", 0.4, 1.3, 0.8)
			sc.shake(0.7)
		end)
		sc.on(2.44, function()
			for _, m in gums do
				sc.sparks(V(-m.x * 0.9, 5, -m.z * 0.9), m.p:part("body").Color, 9, 10, 0.5, 0.5, 12)
			end
			sc.sfx("sparkle", 0.35, 1.3, 0.5)
		end)
		sc.on(2.58, function()
			sc.dust(V(0, 0.3, 0), C(255, 214, 232), 12, 9, 2.2, 0.5)
			sc.sfx("low", 0.3, 1.4, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 5.4, 22) }, { 1.6, V(-3.5, 2.6, 19), E.inOutSine }, { 2.14, V(2, 3, 20), E.inOutSine }, { 2.6, V(0, 3.6, 21), E.inOutSine }, { 3, V(0, 4, 22) } },
			{ { 0, V(0, 2.4, 0) }, { 0.9, V(0, 1.6, 0) }, { 2.14, V(0, 1.6, 0) }, { 2.36, V(0, 3.4, 0) }, { 2.6, V(0, 1.6, 0) } },
			{ { 0, 44 }, { 0.9, 48 }, { 1.6, 46 }, { 2.14, 52 }, { 2.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Lollipop Racer (Peu commun) : une sucette géante pousse derrière lui et se met à tourner de plus en
-- plus vite ; son disque se décroche, tombe sur la tranche et part faire le tour de la piste comme
-- une roue : il la prend en chasse pour un tour, puis elle bondit et éclate en confettis sucrés.
Z.lollipop_racer = {
	ground = MINTG,
	sky = COTTON,
	needs = { "Swirl", "Stick", "Confetti", "Sprinkle", "Gumdrop", "CandyCane" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		sparkle(sc, C(240, 250, 255), 8)
		decor(sc, { { "CandyCane", -15, -9, 0.85, 90 }, { "CandyCane", 15, -9, 0.85, -90 }, { "Gumdrop", -11, -12, 1.6, 20, { body = LEMON } }, { "Gumdrop", 9, -13, 1.9, 60, { body = LILAC } }, { "Gumdrop", 13, -12, 1.2, 0, { body = MINT } } }, 2.82)
		local R, RX, RZ = 2.6, 9, 6.4
		local stick = sc.prop("Stick")
		local disc = sc.prop("Swirl")
		disc:tint(SKYB, "a")
		disc:alpha(1)
		local stickCF = sc.cf(0, 0, -RZ)
		rise(sc, stick, stickCF, V(2.6, 5.4, 2.6), 5.6, 0.1, 0.45, E.outBack)
		sink(sc, stick, stickCF, V(2.6, 5.4, 2.6), 5.8, 1.0, 1.25)
		local lapA = E.track({ { 1.12, 0 }, { 2.14, TAU, E.inOutSine } })
		local height = E.track({ { 0.1, -2 }, { 0.45, 5.6 + R, E.outBack }, { 0.95, 5.6 + R }, { 1.1, R, E.inQuad }, { 2.14, R }, { 2.34, 6.6, E.outQuad } })
		local rate = E.track({ { 0.45, 0 }, { 0.95, 16, E.inQuad }, { 1.12, 6 }, { 1.7, 10 }, { 2.14, 5 }, { 2.34, 30 } })
		local spin = 0
		local discPart = disc:part("a")
		sc.trail(discPart, V(0, R * 0.9, 0), V(0, -R * 0.9, 0), ColorSequence.new(SKYB, WHITE), 0.22, 1)
		sc.every(function(t: number, dt: number)
			if t < 0.1 or t > 2.35 then
				disc:alpha(1)
				return
			end
			disc:alpha(0)
			spin += rate(t) * dt
			local a = -math.pi / 2 + lapA(t)
			local x, z = RX * math.cos(a), RZ * math.sin(a)
			local d = V(-RX * math.sin(a), 0, RZ * math.cos(a)).Unit
			local grow = math.clamp((t - 0.1) / 0.3, 0.05, 1)
			local y = height(t) + sc.bounce(t, 1.1, 0.5, 20, 8)
			disc:place(CFrame.lookAt(sc.pos(x, y, z), sc.pos(x + d.Z, y, z - d.X)) * CFrame.Angles(0, 0, -spin), R * grow)
		end)
		-- il la prend en chasse : même tour, sur une ellipse plus serrée, un peu derrière elle
		local pts: { { number } } = { { 1.14, 0, 0 } }
		for k = 1, 9 do
			local tt = 1.14 + k * 0.105
			local a = -math.pi / 2 + lapA(tt) - 0.75
			table.insert(pts, { tt, 5.2 * math.cos(a), 3.3 * math.sin(a) })
		end
		table.insert(pts, { 2.2, 0.6, -0.6 })
		sc.drive(sc.path(pts), 1.14, 2.2, { bank = 0.04, drift = function(t: number)
			return 0.3 * sc.smooth(1.3, 1.5, t) * (1 - sc.smooth(1.95, 2.15, t))
		end })
		sc.home(2.2, 2.42)
		sc.every(function(t: number)
			car.dy = sc.hop(t, 0.45, 0.2, 0.5) + sc.hop(t, 1.1, 0.18, 0.4) + sc.hop(t, 2.36, 0.3, 1.2) + sc.bounce(t, 2.66, 0.14, 22)
			car.dyaw = -0.3 * sc.smooth(0.45, 0.7, t) * (1 - sc.smooth(0.95, 1.14, t))
			car.dpitch = -0.12 * sc.hop(t, 2.36, 0.3, 1)
		end)
		sc.on(0.45, function()
			sc.dust(V(0, 0.3, -RZ), C(220, 240, 236), 8, 7, 2, 0.5)
			sc.sfx("low", 0.35, 1.3, 0.4)
			sc.sfx("riser", 0.3, 1.3, 0.6)
		end)
		sc.on(1.1, function()
			sc.dust(V(0, 0.3, -RZ), C(220, 240, 236), 10, 9, 2.2, 0.5)
			sc.sfx("clack", 0.45, 0.8, 0.3)
			sc.sfx("powered", 0.35, 1.25, 1.0)
			sc.shake(0.5)
		end)
		local dustE = sc.dust(V(0, 0.2, 0), C(226, 244, 240), 0, 5, 1.2, 0.4)
		sc.every(function(t: number)
			local a = -math.pi / 2 + lapA(t)
			dustE.Parent.CFrame = sc.cf(RX * math.cos(a), 0.2, RZ * math.sin(a))
			sc.rate(dustE, if t > 1.14 and t < 2.14 then 30 else 0)
		end)
		sc.on(2.35, function()
			local p = V(0, 6.6, -RZ)
			sc.debris(p, 22, { "Confetti" }, nil, 20, 1.0, 0.22)
			sc.debris(p, 8, { "Confetti" }, HOT, 24, 1.1, 0.22)
			sc.debris(p, 8, { "Confetti" }, SKYB, 16, 0.9, 0.22)
			sc.debris(p, 10, { "Sprinkle" }, nil, 22, 1.2, 0.22)
			sc.debris(p, 6, { "Sprinkle" }, LEMON, 18, 1.2, 0.22)
			sc.sparks(p, WHITE, 40, 26, 0.7, 0.6, 20)
			sc.sparks(p, SKYB, 24, 18, 0.6, 0.6, 14)
			sc.ring(V(0, 0.1, -RZ), SKYB, 2, 16, 0.5, 2)
			sc.flash(WHITE, 0.25, 0.25)
			sc.sfx("prize", 0.45, 1.2, 0.8)
			sc.sfx("boom", 0.3, 1.5, 0.5)
			sc.shake(0.9)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 3.6, 23) }, { 1.3, V(0, 12, 21), E.inOutSine }, { 2.0, V(0, 13.5, 20) }, { 2.4, V(0, 4.4, 23), E.inOutSine }, { 3.0, V(0, 3.6, 21), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 4.2, -3) }, { 1.3, V(0, 1.2, 0) }, { 2.0, V(0, 1.2, 0) }, { 2.4, V(0, 4.4, -3) }, { 3.0, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 50 }, { 1.3, 52 }, { 2.0, 52 }, { 2.4, 52 }, { 3.0, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Jellybean Jeep (Rare) : trois dragées tapent sa carrosserie, puis c'est l'averse : quarante dragées
-- tombent du ciel et rebondissent sur son toit et son capot, la suspension encaisse chaque choc. Une
-- dragée géante s'écrase sur lui, rebondit haut ; il recule, bondit en vrille et la renvoie d'un coup
-- de pare-chocs, et l'onde balaie toutes les autres.
Z.jellybean_jeep = {
	ground = LILACG,
	sky = SORBET,
	needs = { "JellyBean", "Gumdrop", "Lollipop" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local _, _, H = carSize(sc)
		decor(sc, { { "Lollipop", -16, -8, 0.8, 0, { a = HOT } }, { "Lollipop", 16, -9, 0.9, 0, { a = ORANGE } }, { "Gumdrop", -8, -13, 1.8, 30, { body = MINT } }, { "Gumdrop", 7, -13, 1.5, 0, { body = LEMON } } }, 3.4)
		-- suspension : un ressort amorti que chaque dragée enfonce
		local sy, svy, sroll, svroll = 0, 0, 0, 0
		local beans = {}
		local rng = Random.new(505)
		for i = 1, 44 do
			local near = i % 3 ~= 0
			local x = if near then rng:NextNumber(-3.4, 3.4) else rng:NextNumber(-11, 11)
			local z = if near then rng:NextNumber(-2.4, 2.4) else rng:NextNumber(-6, 3)
			local p = sc.prop("JellyBean")
			p:tint(CANDY[rng:NextInteger(1, #CANDY)])
			p:alpha(1)
			beans[i] = { p = p, pos = V(x, 15 + rng:NextNumber(0, 5), z), v = V(rng:NextNumber(-1, 1), -14, rng:NextNumber(-1, 1)), t0 = if i <= 3 then 0.12 + i * 0.14 else 0.62 + (i - 3) * 0.033, s = rng:NextNumber(0.8, 1.15) }
		end
		fall(sc, beans, {
			car = true,
			rest = 0.4,
			rad = 0.4,
			out = 3.25,
			onCar = function(b: any)
				svy -= 5.5
				svroll += (if b.pos.X > car.x then -1 else 1) * 0.5
				sc.sparks(b.pos, b.p:part().Color, 4, 8, 0.35, 0.3, 20)
				sc.sfx("tick", 0.22, 0.7 + (b.s % 0.1) * 6, 0.2)
			end,
		})
		-- la dragée géante
		local big = sc.prop("JellyBean")
		big:tint(HOT)
		big:alpha(1)
		local bigY = E.track({ { 2.0, 17 }, { 2.3, H * 0.86 + 1.2, E.inQuad }, { 2.62, 9.5, E.outQuad }, { 2.95, H + 2.4, E.inQuad }, { 3.3, 12, E.outQuad } })
		local bigX = E.track({ { 2.95, 0 }, { 3.3, 17, E.outQuad } })
		sc.every(function(t: number, dt: number)
			if t >= 2.0 and t < 3.3 then
				big:alpha(0)
				local sq = 1 - 0.35 * sc.hop(t, 2.26, 0.14, 1)
				big:place(sc.cf(car.x * (1 - sc.smooth(2.95, 3.0, t)) + bigX(t), bigY(t), car.z) * CFrame.Angles(t * 5, 0.5, math.pi / 2 + t * 3), V(3.6, 3.6 * sq, 3.6) * (1 - sc.smooth(3.12, 3.3, t)))
			else
				big:alpha(1)
			end
			-- ressort de la suspension
			svy += (-170 * sy - 13 * svy) * dt
			sy = math.clamp(sy + svy * dt, -0.55, 0.5)
			svroll += (-150 * sroll - 11 * svroll) * dt
			sroll = math.clamp(sroll + svroll * dt, -0.12, 0.12)
			local k = math.clamp((t - 2.86) / 0.44, 0, 1)
			car.dy = sy + sc.hop(t, 2.86, 0.44, 3.0) + sc.bounce(t, 3.3, 0.22, 20)
			car.droll = sroll
			car.dpitch = -0.1 * sc.smooth(0.05, 0.3, t) * (1 - sc.smooth(0.55, 0.7, t)) + 0.2 * sc.hop(t, 2.3, 0.3, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutCubic(k) else 0
		end)
		-- il recule sous le rebond de la géante, puis revient la cueillir
		local back = sc.path({ { 2.4, 0, 0 }, { 2.62, 2.6, 2.2 }, { 2.86, 0.4, 0.4 }, { 2.95, 0, 0 } })
		sc.drive(back, 2.4, 2.6, { reverse = true, bank = 0.02 })
		sc.drive(back, 2.62, 2.9, { bank = 0.02 })
		sc.home(2.9, 3.3)
		sc.on(0.62, function()
			sc.sfx("shimmer", 0.3, 0.9, 1.4)
		end)
		sc.on(2.3, function()
			svy -= 16
			sc.ring(V(0, 0.1, 0), HOT, 2, 13, 0.45, 2.4)
			sc.dust(V(0, 0.4, 0), C(236, 220, 250), 14, 12, 2.6, 0.6)
			sc.flash(WHITE, 0.2, 0.2)
			sc.sfx("boom", 0.5, 1.1, 0.6)
			sc.shake(1.4)
			for _, b in beans do
				if b.live and not b.dead then
					b.v += V(0, 9 + (b.s % 0.1) * 40, 0)
				end
			end
		end)
		sc.on(2.95, function()
			sc.sparks(V(0, H + 2, 0), WHITE, 34, 24, 0.7, 0.5, 20)
			sc.sparks(V(0, H + 2, 0), HOT, 20, 18, 0.6, 0.5, 20)
			sc.ring(V(0, 0.1, 0), WHITE, 2, 20, 0.5, 2.6)
			sc.sfx("bighit", 0.5, 1.2, 0.6)
			sc.sfx("whoosh", 0.4, 1.3, 0.5)
			sc.shake(1.2)
			for _, b in beans do
				if b.live and not b.dead then
					local flat = V(b.pos.X, 0, b.pos.Z)
					local dir = if flat.Magnitude < 0.1 then V(1, 0, 0) else flat.Unit
					b.v = dir * 16 + V(0, 14, 0)
					b.spin = V(8, 5, 7)
				end
			end
		end)
		sc.on(3.3, function()
			sc.dust(V(0, 0.3, 0), C(236, 220, 250), 10, 8, 2, 0.4)
			sc.sfx("low", 0.3, 1.3, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 2.4, 19) }, { 1.6, V(-3, 5, 22), E.inOutSine }, { 2.3, V(0, 3.4, 22), E.inOutSine }, { 2.62, V(2, 3, 24) }, { 3.0, V(0, 4, 22), E.inOutSine }, { 3.5, V(0, 3.6, 21), E.inOutSine }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 3, 0) }, { 1.6, V(0, 2, 0) }, { 2.3, V(0, 2.2, 0) }, { 2.62, V(0, 4.6, 0) }, { 3.0, V(0, 3, 0) }, { 3.5, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 50 }, { 1.6, 54 }, { 2.3, 50 }, { 2.62, 56 }, { 3.5, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Marshmallow Mobile (Rare) : une guimauve géante sort du sol sous ses roues et le soulève. Il s'y
-- enfonce, des fils de guimauve le retiennent quand il tente d'en sortir, il s'enfonce plus bas encore ;
-- la guimauve se tasse à fond… et se détend comme un ressort : il est catapulté en salto avant, des
-- mini-guimauves sautent comme du pop-corn, et il retombe sur le coussin qui le repose au sol.
Z.marshmallow_mobile = {
	ground = SUGAR,
	sky = DREAM,
	needs = { "Marshmallow", "GumStrand", "Macaron", "Lollipop" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local L, W, _ = carSize(sc)
		sparkle(sc, WHITE, 8)
		decor(sc, { { "Macaron", -14, -9, 2.2, 0, { shell = MINT } }, { "Macaron", 13, -10, 2.6, 0, { shell = LILAC } }, { "Lollipop", -9, -13, 0.8, 0, { a = PINK } }, { "Lollipop", 17, -6, 0.7, 0, { a = LEMON } } }, 3.38)
		local mm = sc.prop("Marshmallow")
		mm:tint(C(204, 150, 178))
		mm:alpha(1)
		local RAD = 4.4 -- rayon de la guimauve (pièce de rayon 1,5)
		-- hauteur du dessus (au repos 2,6) et tassement
		local top = E.track({ { 0.15, 0 }, { 0.6, 2.6, E.outBack }, { 0.9, 2.6 }, { 1.5, 2.1, E.inOutSine }, { 1.78, 2.5, E.outQuad }, { 2.2, 1.5, E.inOutSine }, { 2.55, 0.8, E.inCubic }, { 2.68, 3.9, E.outQuad }, { 2.95, 2.6, E.outElastic }, { 3.25, 2.6 }, { 3.3, 1.9, E.outQuad }, { 3.42, 2.6, E.outBack }, { 3.62, 0, E.inCubic } })
		-- profondeur de la voiture dans la guimauve
		local dig = E.track({ { 0.9, 0 }, { 1.5, 1.0, E.inOutSine }, { 1.78, -0.8, E.outQuad }, { 2.2, 1.5, E.inOutSine }, { 2.55, 1.7 }, { 2.6, 0 } })
		local air = E.track({ { 2.58, 0 }, { 2.92, 8.5, E.outQuad }, { 3.25, 0, E.inQuad } })
		local strands = {}
		for i, w in { { 1, -1 }, { -1, -1 }, { 1, 1 }, { -1, 1 } } do
			local p = sc.prop("GumStrand")
			p:tint(C(204, 150, 178))
			p:alpha(1)
			strands[i] = { p = p, lx = w[1] * W * 0.42, lz = w[2] * L * 0.32 }
		end
		sc.every(function(t: number)
			local h = top(t)
			if t < 0.15 or t > 3.62 then
				mm:alpha(1)
			else
				mm:alpha(0)
				local wide = RAD / 1.5 * (1 + 0.16 * math.clamp((2.6 - h) / 2.6, -0.5, 1))
				mm:place(sc.cf(0, 0, 0), V(wide, math.max(0.02, h / 2), wide))
			end
			car.y = math.max(0, h - dig(t)) + air(t)
			local k = math.clamp((t - 2.58) / 0.67, 0, 1)
			car.pitch = if k > 0 and k < 1 then -TAU * E.inOutSine(k) else 0
			car.dy = math.sin(t * 30) * 0.05 * sc.smooth(1.5, 1.62, t) * (1 - sc.smooth(1.74, 1.8, t)) + math.sin(t * 46) * 0.04 * sc.smooth(2.2, 2.5, t) * (1 - sc.smooth(2.55, 2.58, t))
			car.droll = math.sin(t * 8) * 0.05 * sc.smooth(0.6, 0.7, t) * (1 - sc.smooth(0.9, 1.1, t)) + math.sin(t * 5) * 0.06 * sc.smooth(1.0, 1.4, t) * (1 - sc.smooth(2.4, 2.55, t))
			car.dpitch = -0.16 * sc.smooth(1.5, 1.7, t) * (1 - sc.smooth(1.78, 1.9, t))
			-- fils de guimauve entre le coussin et les roues, tendus quand il tire
			local base = carCF(sc)
			local pull = sc.smooth(1.5, 1.6, t) * (1 - sc.smooth(1.8, 1.95, t)) + sc.smooth(2.56, 2.6, t) * (1 - sc.smooth(2.7, 2.78, t))
			for _, s in strands do
				if pull <= 0.02 then
					s.p:alpha(1)
				else
					s.p:alpha(0)
					local wheel = base * V(s.lx, 0.3, s.lz)
					col(s.p, V(wheel.X, sc.pos(0, h - 0.5, 0).Y, wheel.Z), wheel, 0.8 * pull)
				end
			end
		end)
		sc.on(0.15, function()
			sc.sfx("low", 0.4, 0.9, 0.6)
			sc.dust(V(0, 0.3, 0), WHITE, 14, 9, 3, 0.6)
		end)
		sc.on(0.9, function()
			sc.sfx("suck", 0.35, 0.9, 0.8)
		end)
		sc.on(1.5, function()
			sc.sfx("powered", 0.35, 1.4, 0.4)
		end)
		sc.on(1.8, function()
			sc.sfx("suck", 0.4, 0.75, 0.8)
		end)
		sc.on(2.2, function()
			sc.sfx("riser", 0.4, 1.2, 0.4)
		end)
		sc.on(2.58, function()
			sc.debris(V(0, 3, 0), 12, { "Marshmallow" }, C(204, 150, 178), 22, 0.34, 0.2)
			sc.debris(V(0, 3, 0), 6, { "Marshmallow" }, PINK, 18, 0.3, 0.2)
			sc.ring(V(0, 0.1, 0), WHITE, 4, 18, 0.5, 2.4)
			sc.sparks(V(0, 3, 0), WHITE, 30, 20, 0.6, 0.6, 16)
			sc.flash(WHITE, 0.2, 0.2)
			sc.sfx("zip", 0.5, 0.8, 0.5)
			sc.sfx("boom", 0.35, 1.5, 0.5)
			sc.shake(1.2)
		end)
		sc.on(3.25, function()
			sc.sfx("low", 0.4, 1.2, 0.4)
			sc.dust(V(0, 2.4, 0), WHITE, 10, 8, 2.4, 0.4)
			sc.shake(0.6)
		end)
		sc.on(3.62, function()
			sc.sfx("ding", 0.35, 1.3, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 5, 23) }, { 1.5, V(-4, 3.4, 20), E.inOutSine }, { 2.5, V(3, 2.6, 19), E.inOutSine }, { 2.9, V(0, 5, 26), E.outQuad }, { 3.3, V(0, 4.4, 23), E.inOutSine }, { 3.7, V(0, 3.6, 21), E.inOutSine }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 3.4, 0) }, { 2.5, V(0, 2.2, 0) }, { 2.9, V(0, 8, 0), E.outQuad }, { 3.3, V(0, 3.6, 0) }, { 3.7, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 52 }, { 2.5, 46 }, { 2.9, 58 }, { 3.3, 52 }, { 3.7, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Cupcake Cruiser (Épique) : un cupcake géant sort de terre derrière lui, sa crème monte à la douille
-- et une cerise tombe dessus. Puis la crème se déroule : un long ruban part du sommet, descend en
-- spirale autour de la voiture qui tourne pour le suivre, et se pose en couronne au sol, ponctuée de
-- rosaces. La cerise roule du cupcake, rebondit et atterrit sur son toit : il se cabre de joie.
Z.cupcake_cruiser = {
	ground = SUGAR,
	sky = COTTON,
	needs = { "Cupcake", "Frosting", "FrostingSeg", "Cherry", "Sprinkle", "Macaron", "CandyCane" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local _, _, H = carSize(sc)
		sparkle(sc, C(255, 230, 244), 10)
		decor(sc, { { "Macaron", -15, -6, 2.2, 0, { shell = LEMON } }, { "Macaron", 15, -6, 2.4, 0, { shell = MINT } }, { "CandyCane", -11, -11, 0.8, 90 }, { "CandyCane", 11, -11, 0.8, -90 } }, 4.15)
		local CZ, S = -8.5, 1.45
		local cupCF = sc.cf(0, 0, CZ)
		local cup = sc.prop("Cupcake")
		rise(sc, cup, cupCF, S, 7, 0.15, 0.62, E.outBack)
		sink(sc, cup, cupCF, S, 7, 3.95, 4.3)
		local TOPY = 3.3 * S -- la crème repose à cette hauteur
		local frost = sc.prop("Frosting")
		frost:alpha(1)
		-- le ruban : s = 0 au sommet du cupcake, s = 1 au bout de la couronne posée au sol
		local function ribbon(s: number): Vector3
			local zc = CZ * (1 - sc.smooth(0, 0.3, s))
			local a = -math.pi / 2 + s * TAU * 3
			local r = sc.lerp(1.4, 5.6, sc.smooth(0, 0.3, s))
			local y = sc.lerp(TOPY + 3.4 * S * 0.8, 0.5, sc.smooth(0, 0.68, s))
			return sc.pos(r * math.cos(a) * 1.2, y, zc + r * math.sin(a) * 0.82)
		end
		local NS = 48
		local segs = {}
		for i = 1, NS do
			local p = sc.prop("FrostingSeg")
			p:tint(PINK:Lerp(C(255, 190, 220), (i % 2) * 0.5))
			p:alpha(1)
			segs[i] = p
		end
		local head = E.track({ { 1.45, 0 }, { 3.05, 1, E.inOutSine } })
		local tail = E.track({ { 3.5, 0 }, { 4.05, 1, E.inQuad } })
		local cherry = sc.prop("Cherry")
		cherry:alpha(1)
		local CH0 = TOPY + 3.3 * S * 0.95
		local chFall = E.track({ { 0.95, 20 }, { 1.2, CH0, E.inQuad } })
		local chRoll = E.track({ { 3.0, TOPY + 3.3 * S * 0.24 }, { 3.18, TOPY + 3, E.outQuad }, { 3.42, H + 0.55, E.inQuad }, { 3.52, H + 1.4, E.outQuad }, { 3.62, H + 0.55, E.inQuad }, { 4.0, H + 0.55 } })
		local chZ = E.track({ { 3.0, CZ }, { 3.42, 0, E.linear } })
		sc.every(function(t: number)
			-- la crème monte à la douille, puis se vide dans le ruban
			if t > 0.6 and t < 3.1 then
				frost:alpha(0)
				local g = E.outBack(math.clamp((t - 0.6) / 0.45, 0, 1)) * (1 - 0.75 * head(t))
				frost:place(cupCF * CFrame.new(0, TOPY, 0) * CFrame.Angles(0, t * 3, 0), V(S * 0.95, S * 0.95 * g, S * 0.95) * math.max(0.05, math.min(1, g * 1.4)))
			else
				frost:alpha(1)
			end
			local h, tl = head(t), tail(t)
			for i, p in segs do
				local s0, s1 = (i - 1) / NS, i / NS
				if s0 >= h or s1 <= tl or t > 4.05 then
					p:alpha(1)
				else
					p:alpha(0)
					local w = 1.05 * math.clamp((h - s0) * NS, 0.2, 1) * math.clamp((s1 - tl) * NS, 0.2, 1)
					seg(p, ribbon(s0), ribbon(math.min(s1, h)), w)
				end
			end
			-- la cerise
			if t > 0.95 and t < 4.0 then
				cherry:alpha(0)
				local onCar = t > 3.42
				local x = if onCar then car.x else 0
				local z = if onCar then car.z else chZ(t)
				local y = if t < 1.2 then chFall(t) elseif t < 3.0 then TOPY + 3.3 * S * 0.95 * (1 - 0.75 * head(t)) else chRoll(t) + (if onCar then car.dy else 0)
				cherry:place(sc.cf(x, y, z) * CFrame.Angles(0, 0, if t > 3.0 and t < 3.42 then -(t - 3.0) * 16 else 0), 1.5 * (1 - sc.smooth(3.86, 4.0, t)))
			else
				cherry:alpha(1)
			end
			-- la voiture : sursaute, suit le ruban du regard, se cabre quand la cerise se pose
			car.dy = sc.hop(t, 0.62, 0.2, 0.6) + sc.hop(t, 1.2, 0.16, 0.3) - 0.2 * sc.hop(t, 3.42, 0.16, 1) + sc.hop(t, 3.62, 0.36, 1.3) + sc.bounce(t, 3.98, 0.16, 22)
			car.dpitch = -0.26 * sc.hop(t, 3.62, 0.36, 1)
		end)
		-- il fait un tour à l'intérieur de la spirale, sous la tête du ruban
		local pts: { { number } } = { { 1.7, 0, 0 } }
		for k = 1, 8 do
			local tt = 1.7 + k * 0.14
			local a = -math.pi / 2 + head(tt) * TAU * 1.2
			table.insert(pts, { tt, 2.6 * math.cos(a), 1.7 * math.sin(a) })
		end
		table.insert(pts, { 3.0, 0, 0.4 })
		sc.drive(sc.path(pts), 1.7, 3.0, { bank = 0.03 })
		sc.home(3.0, 3.36)
		-- rosaces de crème posées sur la couronne
		for i = 1, 6 do
			local s = 0.68 + (i - 0.5) / 6 * 0.32
			local a = -math.pi / 2 + s * TAU * 3
			local x, z = 5.6 * math.cos(a) * 1.2, 5.6 * math.sin(a) * 0.82
			local t0 = 2.3 + i * 0.13
			local p = sc.prop("Frosting")
			p:tint(C(255, 244, 236))
			sc.grow(p, sc.cf(x, 0.4, z), 0.42, t0, 0.25)
			sc.shrink(p, 3.6 + i * 0.07, 0.2)
			sc.on(t0, function()
				sc.sfx("tick", 0.25, 1.0 + i * 0.1, 0.2)
				sc.sparks(V(x, 1.4, z), WHITE, 5, 6, 0.35, 0.4, 10)
			end)
		end
		sc.on(0.62, function()
			sc.dust(V(0, 0.4, CZ), C(255, 226, 240), 14, 10, 3, 0.6)
			sc.sfx("low", 0.45, 1.0, 0.6)
			sc.shake(0.8)
		end)
		sc.on(1.2, function()
			sc.sparks(V(0, TOPY + 5, CZ), RED, 12, 10, 0.5, 0.5, 20)
			sc.sfx("clack", 0.4, 1.4, 0.3)
		end)
		sc.on(1.45, function()
			sc.sfx("whoosh", 0.35, 0.8, 1.6)
			sc.sfx("shimmer", 0.3, 1.1, 1.6)
		end)
		sc.on(3.42, function()
			sc.sparks(V(0, H + 1, 0), RED, 14, 12, 0.5, 0.5, 20)
			sc.sfx("ding", 0.5, 1.4, 0.8)
		end)
		sc.on(3.62, function()
			sc.debris(V(0, H + 1.5, 0), 16, { "Sprinkle" }, nil, 20, 1.0, 0.1)
			sc.debris(V(0, H + 1.5, 0), 8, { "Sprinkle" }, LEMON, 16, 1.0, 0.1)
			sc.ring(V(0, 0.1, 0), PINK, 2, 14, 0.45, 2)
			sc.sfx("prize", 0.4, 1.2, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(0, 4.6, 25) }, { 1.4, V(0, 5.4, 27) }, { 2.4, V(5, 8, 24), E.inOutSine }, { 3.1, V(-3, 5.4, 24), E.inOutSine }, { 3.6, V(0, 3, 19), E.inOutSine }, { 4.3, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.7, V(0, 4.6, -3) }, { 1.4, V(0, 5.4, -4) }, { 2.4, V(0, 2, -1) }, { 3.1, V(0, 3.4, -2) }, { 3.6, V(0, 2.2, 0) }, { 4.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.7, 54 }, { 1.4, 58 }, { 2.4, 56 }, { 3.1, 54 }, { 3.6, 44 }, { 4.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Licorice Lightning (Épique) : sous un ciel d'orage, quatre lanières de réglisse, deux noires et deux
-- rouges, se dressent autour de lui et claquent tour à tour comme des fouets : chaque claquement lâche
-- un éclair rouge, et il esquive d'un écart. Elles s'abattent ensemble, s'enroulent autour de lui et
-- se chargent de foudre ; il rugit, tourne sur lui-même et les fait voler en morceaux.
Z.licorice_lightning = {
	ground = NIGHTG,
	sky = STORM,
	needs = { "LicoriceSeg", "LicoriceTip", "CandyCane" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		eveMood(sc)
		local _, _, H = carSize(sc)
		local BOLT = C(255, 70, 90)
		local INK, CRIMSON = C(26, 22, 28), C(190, 30, 44)
		decor(sc, { { "CandyCane", -16, -8, 0.9, 90, { white = C(60, 54, 64) } }, { "CandyCane", 16, -8, 0.9, -90, { white = C(60, 54, 64) } } }, 4.1)
		local NS = 15
		local cracks = { 1.0, 1.5, 1.9, 2.22 }
		local whips = {}
		for i, w in { { -10, -5 }, { 10, -5 }, { -11.5, 1.5 }, { 11.5, 1.5 } } do
			local order = ({ 1, 4, 2, 3 })[i]
			local parts = {}
			for j = 1, NS do
				local p = sc.prop(if j == NS then "LicoriceTip" else "LicoriceSeg")
				p:tint(if i == 1 or i == 4 then INK else CRIMSON)
				p:alpha(1)
				parts[j] = p
			end
			whips[i] = { parts = parts, ax = w[1], az = w[2], tc = cracks[order], t0 = 0.12 + i * 0.09, ph = i * 1.7, side = if w[1] < 0 then -1 else 1, base = if i == 1 or i == 4 then INK else CRIMSON }
		end
		local wrap = E.track({ { 2.6, 0 }, { 2.95, 1, E.inOutCubic } })
		local function whipPoint(w: any, u: number, t: number): Vector3
			local a = V(w.ax, 0, w.az)
			-- au repos : dressée, penchée vers la voiture, qui ondule
			local sway = math.sin(t * 3 + w.ph)
			local tip = a + V(-w.side * (2.4 + sway * 0.8), 8.6, 0.8 * math.cos(t * 2.3 + w.ph))
			local ctrl = a + V(w.side * 1.6, 5.5, 0)
			-- le claquement : armé en arrière, détendu vers la voiture, puis rappelé
			local arm = sc.smooth(w.tc - 0.3, w.tc - 0.08, t) * (1 - sc.smooth(w.tc - 0.08, w.tc, t))
			local hit = sc.smooth(w.tc - 0.07, w.tc, t) * (1 - sc.smooth(w.tc + 0.05, w.tc + 0.4, t))
			tip = tip:Lerp(a + V(w.side * 4.5, 10, -1), arm):Lerp(V(car.x + w.side * 2.6, H * 0.7, car.z + (if w.az > 0 then 1 else -0.6)), hit)
			ctrl = ctrl:Lerp(a + V(w.side * 3, 8.5, 0), arm):Lerp(a + V(-w.side * 3.4, 6.5, 0), hit)
			local p = a:Lerp(ctrl, u):Lerp(ctrl:Lerp(tip, u), u)
			local wave = math.sin(u * 9 - t * 9 + w.ph) * 0.45 * u * (1 - hit)
			p += V(0, 0, wave)
			-- enroulée autour de la voiture
			local k = wrap(t)
			if k > 0 then
				local ang = w.ph * 2 + u * 7.5 + t * 2.2
				local r = 3.9 - 0.6 * sc.smooth(3.0, 3.4, t)
				local coil = V(car.x + r * math.cos(ang) * 1.15, 0.6 + u * (H + 1.2), car.z + r * math.sin(ang) * 0.8)
				p = p:Lerp(coil, k * sc.smooth(0.12, 0.4, u))
			end
			return p
		end
		sc.every(function(t: number)
			for _, w in whips do
				local g = E.outBack(math.clamp((t - w.t0) / 0.4, 0, 1))
				if g <= 0.01 or t > 3.5 then
					for _, p in w.parts do
						p:alpha(1)
					end
					continue
				end
				local charge = sc.smooth(2.95, 3.45, t)
				for j, p in w.parts do
					p:alpha(0)
					local u0, u1 = (j - 1) / NS * g, j / NS * g
					local a, b = whipPoint(w, u0, t), whipPoint(w, u1, t)
					seg(p, sc.pos(a.X, a.Y, a.Z), sc.pos(b.X, b.Y, b.Z), 1.25 - 0.5 * u0)
					-- la foudre remonte la lanière
					local pulse = math.clamp(1 - math.abs((t * 3.2 + j / NS) % 1 - 0.5) * 5, 0, 1) * charge
					p:tint(w.base:Lerp(BOLT, pulse))
					p:set({ Material = if pulse > 0.4 then Enum.Material.Neon else Enum.Material.SmoothPlastic })
				end
			end
			-- la voiture : un écart à chaque claquement, puis se débat et tourne
			local dx, droll = 0, 0
			for _, w in whips do
				local e = sc.smooth(w.tc - 0.06, w.tc + 0.02, t) * (1 - sc.smooth(w.tc + 0.12, w.tc + 0.36, t))
				dx -= w.side * 1.7 * e
				droll += w.side * 0.14 * e
			end
			car.dx = dx
			car.droll = droll + math.sin(t * 34) * 0.04 * sc.smooth(2.95, 3.3, t) * (1 - sc.smooth(3.48, 3.5, t))
			car.dy = sc.hop(t, 3.5, 0.5, 2.2) + sc.bounce(t, 4.0, 0.2, 20) - 0.15 * sc.smooth(2.95, 3.4, t) * (1 - sc.smooth(3.48, 3.52, t))
			local k = math.clamp((t - 3.46) / 0.56, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * 2 * E.outCubic(k) else 0
		end)
		for i, w in whips do
			sc.on(w.t0, function()
				sc.dust(V(w.ax, 0.3, w.az), C(90, 70, 100), 6, 7, 1.8, 0.5)
				sc.sfx("zip", 0.25, 0.6 + i * 0.08, 0.4)
			end)
			sc.on(w.tc, function()
				local tip = V(car.x + w.side * 2.6, H * 0.7, car.z)
				sc.bolt(tip + V(w.side * 1.5, 9, -2), tip, BOLT, 0.5, 0.16, 1.4)
				sc.bolt(tip, V(tip.X + w.side * 1.5, 0.2, tip.Z + 1), BOLT, 0.3, 0.14, 1)
				sc.sparks(tip, BOLT, 22, 22, 0.6, 0.4, 20)
				sc.flash(C(255, 150, 160), 0.22, 0.14)
				sc.sfx("clack", 0.6, 0.7 + i * 0.06, 0.35)
				sc.sfx("thunder", 0.3, 1.5, 0.5)
				sc.shake(0.9)
			end)
		end
		sc.on(2.6, function()
			sc.sfx("whoosh", 0.5, 0.8, 0.7)
		end)
		sc.on(2.95, function()
			sc.sfx("riserLong", 0.45, 1.3, 0.6)
			sc.sfx("powered", 0.4, 0.9, 0.6)
		end)
		local glow = sc.light(V(0, 3, 2), BOLT, 20, 0)
		sc.every(function(t: number)
			glow.Brightness = 2.2 * sc.smooth(2.95, 3.45, t) * (1 - sc.smooth(3.5, 3.7, t))
		end)
		sc.on(3.5, function()
			local p = V(0, H * 0.6, 0)
			sc.debris(p, 16, { "LicoriceSeg" }, INK, 30, 0.9, 0.2)
			sc.debris(p, 16, { "LicoriceSeg" }, CRIMSON, 26, 0.9, 0.2)
			sc.debris(p, 4, { "LicoriceTip" }, CRIMSON, 34, 0.9, 0.2)
			for i = 1, 5 do
				local x, z = polar(9, i * 72 + 20)
				sc.bolt(V(0, H, 0), V(x, 0.2, z * 0.6), BOLT, 0.55, 0.22, 1.6)
			end
			sc.bolt(V(0, 24, -3), V(0, H, 0), WHITE, 0.9, 0.2, 2)
			sc.ring(V(0, 0.1, 0), BOLT, 2, 22, 0.55, 3)
			sc.sparks(p, BOLT, 50, 30, 0.8, 0.6, 14)
			sc.flash(C(255, 200, 210), 0.5, 0.3)
			sc.sfx("thunder", 0.6, 1.0, 1.0)
			sc.sfx("bighit", 0.5, 0.9, 0.7)
			sc.shake(1.8)
		end)
		sc.on(4.0, function()
			sc.dust(V(0, 0.3, 0), C(120, 90, 120), 12, 9, 2.4, 0.5)
			sc.sfx("low", 0.35, 1.2, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 5, 26) }, { 1.5, V(-4, 4, 24), E.inOutSine }, { 2.22, V(4, 3.6, 23), E.inOutSine }, { 2.95, V(0, 3, 19), E.inOutSine }, { 3.45, V(0, 2.6, 17) }, { 3.6, V(0, 4.6, 25), E.outQuad }, { 4.3, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 4, 0) }, { 2.22, V(0, 3, 0) }, { 2.95, V(0, 2.2, 0) }, { 3.45, V(0, 2, 0) }, { 3.6, V(0, 3, 0) }, { 4.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 58 }, { 2.22, 56 }, { 2.95, 48 }, { 3.45, 44 }, { 3.6, 58 }, { 4.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Mint Cruiser (Épique) : des feuilles de menthe poussent en cercle, se détachent et montent en
-- tourbillon autour de lui, trois bonbons à la menthe tournent en sens inverse comme des hélices. Le
-- givre gagne le sol et sa carrosserie, il glisse sur la glace en pirouette dans la brume ; les trois
-- bonbons se rejoignent au-dessus de lui et claquent : le givre éclate, les feuilles retombent.
Z.mint_cruiser = {
	ground = MINTG,
	sky = MINTSKY,
	needs = { "MintLeaf", "Peppermint", "FrostPatch", "Snowflake", "CandyCane", "Shard_1", "Shard_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(186, 210, 206), outdoor = C(186, 210, 206), ccTint = C(230, 255, 250) })
		sc.expose(0)
		local _, _, H = carSize(sc)
		local ICE = C(170, 236, 226)
		decor(sc, { { "CandyCane", -16, -8, 0.9, 90, { red = C(50, 170, 110) } }, { "CandyCane", 16, -8, 0.9, -90, { red = C(50, 170, 110) } }, { "CandyCane", -8, -13, 0.7, 90, { red = C(50, 170, 110) } }, { "CandyCane", 8, -13, 0.7, -90, { red = C(50, 170, 110) } } }, 4.1)
		local N = 26
		local leaves = {}
		for i = 1, N do
			local p = sc.prop("MintLeaf")
			p:tint(C(60, 170, 100):Lerp(C(130, 220, 140), (i % 3) * 0.4))
			p:alpha(1)
			leaves[i] = { p = p, a0 = i / N * TAU, sa = math.rad(155 + 230 * (i - 1) / (N - 1)), lift = (i - 1) / (N - 1), s = 1.2 + 0.5 * ((i * 0.618) % 1), ph = i * 2.3, t0 = 0.1 + i * 0.02 }
		end
		local omega = E.track({ { 0.7, 0 }, { 1.3, 4 }, { 2.2, 9 }, { 3.3, 9 }, { 3.5, 2 } })
		local radius = E.track({ { 0.7, 6.4 }, { 2.2, 4.5, E.inOutSine }, { 3.3, 4.7 }, { 3.45, 3.2, E.inQuad }, { 3.65, 11, E.outCubic } })
		local whirl = 0
		local mints = {}
		for i = 1, 3 do
			local p = sc.prop("Peppermint")
			p:tint(C(40, 170, 110), "red")
			p:alpha(1)
			mints[i] = p
		end
		local frost = sc.prop("FrostPatch")
		frost:tint(C(120, 196, 190))
		frost:set({ Transparency = 0.25 })
		sc.grow(frost, sc.cf(0, 0.04, -0.5), V(12, 1, 8.4), 1.4, 0.7, E.outCubic)
		sc.shrink(frost, 3.9, 0.35, E.inCubic)
		local shell = sc.ghost(ICE, Enum.Material.Ice, 1)
		local mist = sc.dust(V(0, 0.4, -1), C(214, 250, 244), 0, 3, 3.4, 1.3)
		mist.Parent.Size = V(22, 0.4, 12)
		sc.every(function(t: number, dt: number)
			whirl += omega(t) * dt
			local cx, cz = car.x, car.z
			local r = radius(t)
			local up = sc.smooth(0.7, 2.0, t)
			local fallK = sc.smooth(3.6, 4.2, t)
			for i, f in leaves do
				local g = E.outBack(math.clamp((t - f.t0) / 0.3, 0, 1)) * (1 - sc.smooth(3.95, 4.3, t))
				if g <= 0.01 then
					f.p:alpha(1)
					continue
				end
				f.p:alpha(0)
				local a = f.a0 + whirl
				local y = (0.5 + f.lift * 6.2 * up + math.sin(t * 4 + f.ph) * 0.3 * up) * (1 - fallK) + 0.3 * fallK
				local standing = sc.cf(6.4 * math.cos(f.sa) * 1.25, 0, 6.4 * math.sin(f.sa) * 0.8) * CFrame.Angles(0, -f.sa + math.pi / 2, 0) * CFrame.Angles(-math.pi / 2 + 0.3, 0, 0)
				local flying = sc.cf(cx + r * math.cos(a) * 1.2, y, cz + r * math.sin(a) * 0.8) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.sin(t * 9 + f.ph) * 0.7 + fallK * 1.2, 0, 0.5)
				f.p:place(standing:Lerp(flying, sc.smooth(0.7, 1.0, t)), f.s * g)
			end
			-- les trois bonbons : en hélice autour de lui, puis rassemblés au-dessus
			local join = sc.smooth(3.3, 3.45, t)
			for i, p in mints do
				local g = E.outBack(math.clamp((t - 0.9 - i * 0.1) / 0.3, 0, 1)) * (1 - sc.smooth(3.5, 3.75, t))
				if g <= 0.01 then
					p:alpha(1)
					continue
				end
				p:alpha(0)
				local a = i * TAU / 3 - whirl * 0.4
				local rr = sc.lerp(7.8, 1.0, join)
				local y = sc.lerp(3.6 + math.sin(t * 3 + i) * 0.5, H + 3.8, join) + 9 * sc.smooth(3.5, 3.75, t)
				p:place(sc.cf(cx + rr * math.cos(a) * 1.15, y, cz + rr * math.sin(a) * 0.75) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(0, 0, t * 12), 1.3 * g)
			end
			sc.poseGhost(shell, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.pitch, car.roll)
			sc.ghostAlpha(shell, 1 - 0.6 * sc.smooth(1.5, 2.1, t) * (1 - sc.smooth(3.45, 3.5, t)))
			sc.rate(mist, if t > 1.4 and t < 3.6 then 26 else 0)
			-- la voiture : suit les feuilles des yeux, frissonne quand le givre monte
			car.dyaw = math.sin(t * 2.6) * 0.2 * sc.smooth(0.7, 1.0, t) * (1 - sc.smooth(1.9, 2.1, t))
			car.dx = math.sin(t * 60) * 0.05 * sc.smooth(1.5, 1.8, t) * (1 - sc.smooth(2.0, 2.1, t))
			car.dy = sc.hop(t, 3.45, 0.3, 0.9) + sc.bounce(t, 3.75, 0.14, 22)
		end)
		-- glissade sur la glace : un grand arc pendant qu'il fait un tour complet sur lui-même
		local glide = sc.path({ { 2.1, 0, 0 }, { 2.4, 4.6, 1.4 }, { 2.7, 5.6, -2.6 }, { 3.0, -1, -4.2 }, { 3.2, -4.6, -1.2 }, { 3.32, -3, 0.5 } })
		sc.drive(glide, 2.1, 3.32, { bank = 0.01, drift = function(t: number)
			return TAU * sc.smooth(2.2, 3.2, t)
		end })
		sc.home(3.32, 3.62)
		sc.on(0.1, function()
			sc.sfx("shimmer", 0.3, 1.3, 1.2)
		end)
		sc.on(0.7, function()
			sc.sfx("whoosh", 0.4, 0.9, 1.6)
		end)
		sc.on(1.4, function()
			sc.sfx("chimes", 0.3, 1.4, 1.4)
			sc.ring(V(0, 0.1, 0), ICE, 1, 12, 0.7, 1.4)
		end)
		sc.on(2.1, function()
			sc.sfx("zip", 0.4, 0.7, 0.8)
		end)
		sc.on(3.45, function()
			local p = V(0, H + 3.8, 0)
			sc.debris(p, 10, { "Snowflake" }, WHITE, 22, 0.7, 0.2)
			sc.debris(V(0, H * 0.6, 0), 10, { "Shard_1", "Shard_2" }, ICE, 24, 0.5, 0.2)
			sc.sparks(p, WHITE, 40, 26, 0.7, 0.6, 12)
			sc.sparks(V(0, H * 0.6, 0), ICE, 30, 20, 0.6, 0.5, 20)
			sc.ring(V(0, 0.1, 0), WHITE, 2, 22, 0.55, 2.6)
			sc.ring(V(0, 0.1, 0), ICE, 2, 14, 0.5, 2, 0.08)
			sc.flash(C(220, 255, 250), 0.35, 0.25)
			sc.sfx("bighit", 0.45, 1.5, 0.5)
			sc.sfx("chime", 0.5, 1.3, 0.9)
			sc.shake(1.2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(0, 4.4, 23) }, { 2.1, V(-4, 6.4, 24), E.inOutSine }, { 3.3, V(3, 5, 23), E.inOutSine }, { 3.45, V(0, 4, 22) }, { 3.7, V(0, 4.6, 25), E.outQuad }, { 4.3, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.7, V(0, 2.4, 0) }, { 2.1, V(0, 3.4, 0) }, { 3.3, V(0, 2.6, 0) }, { 3.7, V(0, 3.2, 0) }, { 4.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.7, 52 }, { 2.1, 56 }, { 3.3, 54 }, { 3.7, 56 }, { 4.3, 42 } },
			0.5
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sugar Kart (Épique) : une pluie de sucre cristal tombe en scintillant, et là où elle touche le sol
-- les dalles d'un circuit se posent une à une, bordures allumées en chenillard. Quatre sucres candis
-- donnent le départ : il s'élance pour deux tours de piste de plus en plus rapides ; au second, les
-- dalles s'envolent derrière lui, et il saute de la dernière en vrille pour retomber au centre.
Z.sugar_kart = {
	ground = LILACG,
	sky = DREAM,
	needs = { "SugarCrystal", "TrackSeg", "RockCandy" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		sparkle(sc, WHITE, 16)
		local RX, RZ, NT = 9.6, 4.9, 14
		local EDGE = { C(214, 70, 140), C(50, 120, 214), C(206, 150, 30), C(50, 170, 130) }
		local tiles = {}
		for i = 1, NT do
			local a = (i - 1) / NT * TAU
			local pos = sc.pos(RX * math.cos(a), 0.02, RZ * math.sin(a))
			local tan = V(-RX * math.sin(a), 0, RZ * math.cos(a)).Unit
			local p = sc.prop("TrackSeg")
			p:alpha(1)
			-- la pluie les pose dans le désordre ; le kart les fait sauter dans l'ordre au second tour
			tiles[i] = { p = p, cf = CFrame.lookAt(pos, pos + tan), t0 = 0.5 + ((i * 5) % NT) * 0.085, gone = 3.0 + (i - 1) / NT * 0.7 + 0.1, x = RX * math.cos(a), z = RZ * math.sin(a) }
		end
		local lapA = E.track({ { 2.0, 0 }, { 3.0, TAU }, { 3.7, TAU * 2 } })
		sc.every(function(t: number)
			local chase = t * 9
			for i, m in tiles do
				local g = E.outBack(math.clamp((t - m.t0) / 0.28, 0, 1))
				local off = math.clamp((t - m.gone) / 0.3, 0, 1)
				if g <= 0.01 or off >= 1 then
					m.p:alpha(1)
					continue
				end
				m.p:alpha(0)
				m.p:place(m.cf * CFrame.new(0, 3 * (1 - g) + 5 * off * off, 0) * CFrame.Angles(off * 2.4, 0, off * 1.2), V(0.86, 1, 0.9) * g * (1 - off))
				-- bordure : chenillard, puis s'allume franchement au passage du kart
				local lit = math.clamp(1 - ((chase - i) % NT) / 3, 0, 1)
				local d = ((lapA(t) - (i - 1) / NT * TAU) % TAU)
				if t > 2.0 and d < 0.9 then
					lit = 1
				end
				m.p:tint(EDGE[(i - 1) % #EDGE + 1]:Lerp(C(250, 250, 255), lit * 0.35), "edge")
			end
		end)
		for i, m in tiles do
			sc.on(m.t0, function()
				sc.sparks(V(m.x, 0.6, m.z), WHITE, 8, 9, 0.4, 0.4, 16)
				sc.sfx("tick", 0.25, 0.8 + i * 0.05, 0.2)
			end)
			sc.on(m.gone, function()
				sc.debris(V(m.x, 0.6, m.z), 2, { "SugarCrystal" }, nil, 16, 0.5, 0.15)
				sc.sparks(V(m.x, 0.6, m.z), EDGE[(i - 1) % #EDGE + 1], 8, 12, 0.45, 0.4, 14)
			end)
		end
		-- la pluie de sucre
		local grains = {}
		local rng = Random.new(808)
		for i = 1, 30 do
			local a = rng:NextNumber(0, TAU)
			local k = rng:NextNumber(0.7, 1.25)
			local p = sc.prop("SugarCrystal")
			p:tint(if i % 4 == 0 then C(255, 210, 236) else C(226, 244, 255))
			p:alpha(1)
			grains[i] = { p = p, pos = V(RX * math.cos(a) * k, 16 + rng:NextNumber(0, 4), RZ * math.sin(a) * k), v = V(0, -18, 0), t0 = 0.15 + i * 0.045, s = rng:NextNumber(0.5, 0.95) }
		end
		fall(sc, grains, { rest = 0.3, rad = 0.4, out = 1.75, onGround = function(b: any)
			sc.sparks(b.pos, WHITE, 3, 7, 0.3, 0.3, 14)
		end })
		-- les sucres candis du départ
		local posts = {}
		for i, s in { { -13.5, -7, PINK }, { 13.5, -7, SKYB }, { -15.5, 0.5, MINT }, { 15.5, 0.5, C(230, 190, 60) } } do
			local p = sc.prop("RockCandy")
			p:tint(s[3], "crystal")
			sc.grow(p, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 1.1, 0), 1.45, 1.15 + i * 0.07, 0.35)
			sc.shrink(p, 4.08 + i * 0.03, 0.22)
			posts[i] = { p = p, color = s[3] }
		end
		local beat = E.track({ { 1.68, 0 }, { 1.7, 1 }, { 1.78, 0 }, { 1.8, 1 }, { 1.88, 0 }, { 1.9, 1 }, { 1.97, 0 }, { 2.0, 1 }, { 2.3, 0 } })
		sc.every(function(t: number)
			for _, m in posts do
				m.p:tint(m.color:Lerp(WHITE, beat(t) * 0.7), "crystal")
			end
			local k = math.clamp((t - 3.7) / 0.35, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutCubic(k) else 0
			car.dy = sc.hop(t, 0.6, 0.18, 0.35) + sc.hop(t, 1.0, 0.18, 0.35) + sc.bounce(t, 4.05, 0.2, 20)
			car.dpitch = -0.1 * sc.smooth(1.7, 1.95, t) * (1 - sc.smooth(2.0, 2.12, t))
		end)
		for i, bt in { 1.7, 1.8, 1.9 } do
			sc.on(bt, function()
				sc.sfx("tick", 0.45, 0.9 + i * 0.05, 0.2)
			end)
		end
		-- entrée sur la piste, deux tours, saut de la dernière dalle
		local pts: { { number } } = { { 1.7, 0, 0, 0 }, { 1.86, 5.4, -2.6, 0.1 }, { 2.0, RX, 0, 0.24 } }
		for k = 1, 16 do
			local a = k / 16 * TAU
			table.insert(pts, { 2.0 + k / 16, RX * math.cos(a), RZ * math.sin(a), 0.24 })
		end
		for k = 1, 12 do
			local a = k / 12 * TAU
			table.insert(pts, { 3.0 + k / 12 * 0.7, RX * math.cos(a), RZ * math.sin(a), 0.24 })
		end
		table.insert(pts, { 3.88, 4.8, 0.6, 3.4 })
		table.insert(pts, { 4.05, 0, 0, 0 })
		sc.drive(sc.path(pts), 1.7, 4.05, { bank = 0.04, pitch = 0.5, drift = function(t: number)
			return 0.22 * sc.smooth(3.0, 3.1, t) * (1 - sc.smooth(3.6, 3.7, t))
		end })
		sc.home(4.05, 4.32)
		local wake = sc.sparks(V(0, 0.5, 0), C(255, 236, 250), 0, 6, 0.45, 0.5, 4)
		sc.every(function(t: number)
			wake.Parent.CFrame = sc.cf(car.x, 0.5, car.z)
			sc.rate(wake, if t > 2.0 and t < 3.9 then 46 else 0)
		end)
		sc.on(0.15, function()
			sc.sfx("shimmer", 0.35, 1.3, 1.6)
		end)
		sc.on(2.0, function()
			sc.sfx("ding", 0.5, 1.4, 0.6)
			sc.sfx("powered", 0.4, 1.1, 1.0)
			sc.ring(V(RX, 0.1, 0), WHITE, 1, 9, 0.4, 1.6)
		end)
		sc.on(3.0, function()
			sc.sfx("powered", 0.45, 1.4, 0.8)
			sc.sfx("whoosh", 0.4, 1.3, 0.6)
		end)
		sc.on(3.7, function()
			sc.sfx("zip", 0.45, 1.2, 0.5)
		end)
		sc.on(4.05, function()
			sc.ring(V(0, 0.1, 0), PINK, 2, 18, 0.5, 2.4)
			sc.sparks(V(0, 1, 0), WHITE, 44, 22, 0.6, 0.6, 14)
			sc.debris(V(0, 1, 0), 10, { "SugarCrystal" }, nil, 22, 0.5, 0.05)
			sc.dust(V(0, 0.3, 0), C(240, 236, 255), 12, 9, 2.4, 0.5)
			sc.sfx("prize", 0.45, 1.2, 0.8)
			sc.sfx("low", 0.35, 1.3, 0.4)
			sc.shake(1.0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 6, 24) }, { 1.7, V(0, 8.5, 25), E.inOutSine }, { 2.6, V(-4, 9.5, 25), E.inOutSine }, { 3.6, V(4, 10, 25), E.inOutSine }, { 4.05, V(0, 4, 22), E.inOutSine }, { 4.4, V(0, 3.6, 21) }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 1.4, 0) }, { 1.7, V(0, 0.8, 0) }, { 3.6, V(0, 0.8, 0) }, { 3.9, V(0, 2.6, 0) }, { 4.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 54 }, { 1.7, 56 }, { 3.6, 56 }, { 4.05, 50 }, { 4.4, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Bubblegum Bolt (Légendaire) : il patine dans une flaque de chewing-gum qui colle à ses roues, puis
-- une bulle rose gonfle autour de lui, l'englobe et le soulève. Il flotte dedans en tournant, de
-- petites bulles montent autour ; la grosse enfle encore, sa peau pâlit, tremble… et éclate en
-- lambeaux roses. Il retombe, la gomme le retient par des fils, et il les casse d'un sprint éclair.
Z.bubblegum_bolt = {
	ground = SUGAR,
	sky = COTTON,
	needs = { "Bubble", "GumStrand", "Splat", "ShellShard", "Gumdrop", "Lollipop" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local L, W, H = carSize(sc)
		local GUM = C(250, 110, 176)
		sparkle(sc, C(255, 220, 240), 8)
		decor(sc, { { "Lollipop", -17, -7, 0.85, 0, { a = HOT } }, { "Lollipop", 17, -8, 0.8, 0, { a = LILAC } }, { "Gumdrop", -11, -12, 1.7, 0, { body = PINK } }, { "Gumdrop", 10, -13, 1.5, 40, { body = LILAC } } }, 4.9)
		local puddle = sc.prop("Splat")
		puddle:tint(GUM)
		sc.grow(puddle, sc.cf(0, 0.03, 0), V(6.2, 1, 5), 0.15, 0.35)
		sc.shrink(puddle, 4.72, 0.3, E.inCubic)
		local strands = {}
		for i, w in { { 1, -1 }, { -1, -1 }, { 1, 1 }, { -1, 1 } } do
			local p = sc.prop("GumStrand")
			p:tint(GUM)
			p:alpha(1)
			strands[i] = { p = p, lx = w[1] * W * 0.42, lz = w[2] * L * 0.32 }
		end
		local bubble = sc.prop("Bubble")
		bubble:set({ Transparency = 0.45 })
		bubble:alpha(1)
		local rB = E.track({ { 1.1, 0.3 }, { 2.0, 5.6, E.outCubic }, { 3.0, 6.2, E.inOutSine }, { 3.6, 7.4, E.inQuad } })
		local lift = E.track({ { 1.5, 0 }, { 2.3, 3.4, E.inOutSine }, { 3.6, 4.0 }, { 3.98, 0, E.inQuad } })
		local minis = {}
		for i = 1, 7 do
			local p = sc.prop("Bubble")
			p:set({ Transparency = 0.4 })
			p:tint(GUM:Lerp(WHITE, 0.25 + (i % 3) * 0.15))
			p:alpha(1)
			local x, z = polar(9 + (i % 3) * 2.2, 160 + i * 38)
			minis[i] = { p = p, x = x, z = math.min(z * 0.6, 1.5), t0 = 1.9 + i * 0.14, pop = 3.66 + i * 0.07, r = 0.55 + ((i * 0.618) % 1) * 0.6 }
		end
		sc.every(function(t: number)
			car.y = lift(t)
			local k = math.clamp((t - 1.6) / 2.0, 0, 1)
			car.dyaw = (if k > 0 and k < 1 then TAU * E.inOutSine(k) else 0) + math.sin(t * 22) * 0.1 * sc.smooth(0.5, 0.6, t) * (1 - sc.smooth(1.0, 1.1, t))
			local float = sc.smooth(1.9, 2.3, t) * (1 - sc.smooth(3.58, 3.62, t))
			car.dy = sc.hop(t, 0.55, 0.16, 0.7) + sc.hop(t, 0.75, 0.16, 0.8) + sc.hop(t, 0.95, 0.16, 0.9) + math.sin(t * 3) * 0.25 * float + sc.bounce(t, 3.98, 0.26, 20)
			car.droll = math.sin(t * 2.2) * 0.12 * float
			car.dpitch = math.sin(t * 1.7) * 0.08 * float
			-- la grosse bulle
			if t > 1.1 and t < 3.6 then
				bubble:alpha(0)
				local r = rB(t)
				local tense = sc.smooth(3.0, 3.6, t)
				local wob = (0.05 + 0.05 * tense) * math.sin(t * (7 + 26 * tense))
				bubble:tint(GUM:Lerp(WHITE, 0.4 * tense))
				bubble:set({ Transparency = 0.45 + 0.2 * tense })
				bubble:place(sc.cf(car.x, car.y + car.dy + H * 0.5, car.z), V(r * (1 + wob), r * (1 - wob), r * (1 + wob * 0.6)))
			else
				bubble:alpha(1)
			end
			for i, m in minis do
				if t < m.t0 or t > m.pop then
					m.p:alpha(1)
				else
					m.p:alpha(0)
					local u = t - m.t0
					m.p:place(sc.cf(m.x + math.sin(u * 2 + i) * 0.8, 0.6 + u * 2.4, m.z), m.r * E.outBack(math.clamp(u / 0.3, 0, 1)) * (1 + 0.06 * math.sin(t * 9 + i)))
				end
			end
			-- fils de gomme entre la flaque et les roues
			local base = carCF(sc)
			local gy = sc.pos(0, 0.05, 0).Y
			local vis = sc.smooth(0.5, 0.55, t) * (1 - sc.smooth(2.2, 2.5, t)) + sc.smooth(3.62, 3.7, t) * (1 - sc.smooth(4.2, 4.42, t))
			for _, s in strands do
				local wheel = base * V(s.lx, 0.35, s.lz)
				if vis <= 0.02 or wheel.Y - gy < 0.25 and t < 4.0 then
					s.p:alpha(1)
				else
					s.p:alpha(0)
					local flat = toScene(sc, wheel)
					local d = math.sqrt(flat.X * flat.X + flat.Z * flat.Z)
					local kk = if d > 4 then 4 / d else 1
					col(s.p, sc.pos(flat.X * kk, 0.05, flat.Z * kk), wheel, 0.9 * vis)
				end
			end
		end)
		sc.on(0.15, function()
			sc.sfx("suck", 0.35, 1.1, 0.5)
		end)
		sc.on(0.5, function()
			sc.sfx("powered", 0.4, 1.3, 0.6)
			sc.dust(V(0, 0.3, 0), C(255, 200, 226), 10, 8, 2.2, 0.5)
		end)
		sc.on(1.1, function()
			sc.sfx("riserLong", 0.4, 0.9, 2.4)
		end)
		for _, m in minis do
			sc.on(m.pop, function()
				sc.sparks(V(m.x, 0.6 + (m.pop - m.t0) * 2.4, m.z), GUM, 8, 9, 0.4, 0.35, 10)
				sc.sfx("tick", 0.3, 1.5, 0.15)
			end)
		end
		sc.on(3.0, function()
			sc.sfx("riser", 0.45, 1.4, 0.6)
		end)
		local splats = {}
		for i = 1, 7 do
			local x, z = polar(8.5 + (i % 2) * 3, 150 + i * 40)
			z = math.min(z * 0.65, 2.5)
			local p = sc.prop("Splat")
			p:tint(GUM:Lerp(WHITE, (i % 3) * 0.12))
			sc.grow(p, sc.cf(x, 0.04 + i * 0.004, z) * CFrame.Angles(0, i * 1.9, 0), V(2.4 + (i % 3) * 0.7, 1, 2.4 + (i % 3) * 0.7), 3.78 + i * 0.03, 0.2)
			sc.shrink(p, 4.74 + i * 0.03, 0.25)
			splats[i] = p
		end
		sc.on(3.6, function()
			local p = V(0, 4 + H * 0.5, 0)
			sc.debris(p, 22, { "ShellShard" }, GUM, 32, 1.1, 0.25)
			sc.debris(p, 9, { "ShellShard" }, C(255, 180, 214), 24, 0.9, 0.25)
			sc.sparks(p, GUM, 50, 34, 0.9, 0.6, 12)
			sc.sparks(p, WHITE, 30, 26, 0.6, 0.5, 12)
			sc.ring(V(0, 0.1, 0), GUM, 3, 22, 0.55, 3)
			sc.flash(C(255, 190, 220), 0.4, 0.28)
			sc.sfx("boom", 0.55, 1.3, 0.6)
			sc.sfx("clack", 0.6, 0.7, 0.3)
			sc.shake(1.6)
		end)
		sc.on(3.98, function()
			sc.dust(V(0, 0.3, 0), C(255, 200, 226), 14, 10, 2.6, 0.5)
			sc.sfx("low", 0.4, 1.2, 0.4)
			sc.shake(0.6)
		end)
		-- le sprint éclair qui casse les fils
		local dash = sc.path({ { 4.1, 0, 0 }, { 4.3, 6, 2 }, { 4.48, 7, -3 }, { 4.66, -2, -5 }, { 4.82, -5.4, -1 }, { 4.94, -1.5, 0.6 } })
		sc.drive(dash, 4.1, 4.94, { bank = 0.045, drift = function(t: number)
			return 0.4 * sc.smooth(4.3, 4.45, t) * (1 - sc.smooth(4.7, 4.9, t))
		end })
		sc.home(4.94, 5.16)
		local streak = sc.sparks(V(0, 0.8, 0), GUM, 0, 5, 0.5, 0.4, 2)
		sc.every(function(t: number)
			streak.Parent.CFrame = sc.cf(car.x, 0.8, car.z)
			sc.rate(streak, if t > 4.1 and t < 4.95 then 50 else 0)
		end)
		sc.on(4.1, function()
			sc.sfx("zip", 0.5, 1.1, 0.6)
			sc.sfx("powered", 0.4, 1.4, 0.8)
		end)
		sc.on(4.42, function()
			sc.sfx("clack", 0.4, 1.5, 0.2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.1, V(0, 3, 19) }, { 2.0, V(0, 4.6, 25), E.inOutSine }, { 3.5, V(0, 5.4, 30), E.inOutSine }, { 3.62, V(0, 5.4, 31) }, { 4.0, V(0, 3.4, 22), E.inOutSine }, { 4.6, V(3, 5, 24), E.inOutSine }, { 5.2, V(0, 3.6, 21), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.1, V(0, 1.6, 0) }, { 2.0, V(0, 3.4, 0) }, { 3.5, V(0, 5.2, 0) }, { 4.0, V(0, 1.8, 0) }, { 5.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.1, 44 }, { 2.0, 52 }, { 3.5, 56 }, { 4.0, 50 }, { 4.6, 54 }, { 5.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Caramel GT (Légendaire) : un filet de caramel tombe du ciel et dessine un cercle de flaques autour
-- de lui, puis trois coulées s'abattent sur sa carrosserie : un cocon doré monte, l'enferme et durcit
-- en fonçant. Il se débat, la coque se fend de traits de lumière et vole en deux moitiés : il en sort
-- glacé d'or, s'élève en tournant, retombe et signe le sol d'un dérapage.
Z.caramel_gt = {
	ground = BISCUIT,
	sky = AMBER,
	needs = { "Stream", "Splat", "CocoonHalf", "ShellShard", "Drop", "WaferRoll", "Macaron" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(196, 180, 164), outdoor = C(196, 180, 164), ccTint = C(255, 246, 232) })
		sc.expose(0)
		local L, W, H = carSize(sc)
		local SOFT, HARD = C(204, 118, 30), C(120, 64, 18)
		decor(sc, { { "WaferRoll", -15, -8, 1.6, 0 }, { "WaferRoll", -13, -10, 1.2, 0 }, { "WaferRoll", 15, -8, 1.7, 0 }, { "Macaron", 10, -12, 2.2, 0, { shell = CARAMEL } }, { "Macaron", -8, -13, 1.8, 0, { shell = C(120, 70, 40) } } }, 4.9)
		local TOP = 19
		-- le filet qui dessine le cercle
		local s1 = sc.prop("Stream")
		s1:tint(SOFT)
		s1:alpha(1)
		local function ringPoint(k: number): (number, number)
			local a = -math.pi / 2 + TAU * k
			return 6.4 * math.cos(a) * 1.2, 6.4 * math.sin(a) * 0.8
		end
		local lapK = E.track({ { 0.45, 0 }, { 1.5, 1, E.inOutSine } })
		local NP = 12
		for i = 1, NP do
			local k = (i - 0.5) / NP
			local x, z = ringPoint(k)
			local t0 = 0.45 + 1.05 * math.acos(1 - 2 * k) / math.pi
			local p = sc.prop("Splat")
			p:tint(SOFT:Lerp(HARD, (i % 3) * 0.2))
			local s = 2.4 + (i % 3) * 0.5
			sc.grow(p, sc.cf(x, 0.03 + i * 0.004, z) * CFrame.Angles(0, i * 2.2, 0), V(s, 1, s), t0, 0.3, E.outCubic)
			sc.shrink(p, 4.72 + i * 0.02, 0.26)
			sc.on(t0, function()
				if i % 2 == 0 then
					sc.sfx("tick", 0.2, 0.7 + i * 0.03, 0.2)
				end
			end)
		end
		-- les trois coulées sur la voiture
		local pours = {}
		for i, o in { { -1.6, -0.8 }, { 1.7, 0.2 }, { 0.2, 0.9 } } do
			local p = sc.prop("Stream")
			p:tint(SOFT)
			p:alpha(1)
			pours[i] = { p = p, x = o[1], z = o[2], t0 = 1.5 + (i - 1) * 0.1 }
		end
		local halves = { sc.prop("CocoonHalf"), sc.prop("CocoonHalf") }
		halves[1]:alpha(1)
		halves[2]:alpha(1)
		local glaze = sc.ghost(C(240, 176, 60), Enum.Material.Foil, 1)
		local ext = V(W * 0.74, H * 0.86, L * 0.63)
		sc.every(function(t: number)
			-- filet du cercle : tombe du ciel, tourne, puis remonte
			if t > 0.2 and t < 1.72 then
				s1:alpha(0)
				local x, z = ringPoint(lapK(t))
				local low = TOP * (1 - math.clamp((t - 0.2) / 0.25, 0, 1)) + TOP * sc.smooth(1.5, 1.72, t)
				col(s1, sc.pos(x, low, z), sc.pos(x * 0.9, TOP + 0.5, z * 0.9), 0.42 + 0.06 * math.sin(t * 24))
			else
				s1:alpha(1)
			end
			local shellTop = H * 0.5 + ext.Y * math.clamp((t - 1.55) / 0.8, 0.15, 1)
			for _, m in pours do
				if t > m.t0 and t < 2.5 then
					m.p:alpha(0)
					local low = math.max(shellTop * 0.8, TOP * (1 - math.clamp((t - m.t0) / 0.2, 0, 1))) + TOP * sc.smooth(2.25, 2.5, t)
					col(m.p, sc.pos(m.x, low, m.z), sc.pos(m.x * 1.4, TOP + 0.5, m.z * 1.4 - 1), 0.5 + 0.07 * math.sin(t * 22 + m.x))
				else
					m.p:alpha(1)
				end
			end
			-- le cocon : monte, durcit, tremble, puis s'ouvre en deux
			if t > 1.55 and t < 3.8 then
				local g = E.outCubic(math.clamp((t - 1.55) / 0.8, 0, 1))
				local open = E.outCubic(math.clamp((t - 3.1) / 0.5, 0, 1))
				local rock = math.sin(t * 38) * 0.035 * sc.smooth(2.6, 3.05, t) * (1 - sc.smooth(3.08, 3.12, t))
				local centre = carCF(sc) * CFrame.new(0, H * 0.5 * g, 0) * CFrame.Angles(0, 0, rock)
				local color = SOFT:Lerp(HARD, sc.smooth(2.35, 3.0, t))
				for i, h in halves do
					local side = if i == 1 then -1 else 1
					h:alpha(0)
					h:tint(color)
					h:place(centre * CFrame.new(side * 7.5 * open, -H * 0.5 * open, 0) * CFrame.Angles(0, 0, -side * 1.3 * open) * CFrame.Angles(0, if i == 1 then 0 else math.pi, 0), ext * math.max(0.15, g) * (1 - sc.smooth(3.5, 3.8, t)))
				end
			else
				halves[1]:alpha(1)
				halves[2]:alpha(1)
			end
			sc.poseGhost(glaze, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.pitch + car.dpitch, car.roll + car.droll)
			sc.ghostAlpha(glaze, 1 - 0.7 * sc.smooth(1.7, 2.4, t) * (1 - sc.smooth(3.4, 4.4, t)))
			-- la voiture : se débat dans la coque, sort en s'élevant
			car.droll = math.sin(t * 38) * 0.03 * sc.smooth(2.6, 3.05, t) * (1 - sc.smooth(3.08, 3.12, t))
			local k = math.clamp((t - 3.1) / 0.8, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutSine(k) else 0
			car.dy = sc.hop(t, 3.1, 0.8, 2.8) + sc.bounce(t, 3.9, 0.22, 20)
		end)
		sc.on(0.2, function()
			sc.sfx("shimmer", 0.3, 0.7, 1.4)
		end)
		sc.on(1.5, function()
			sc.sfx("riser", 0.4, 0.8, 0.9)
			sc.sfx("suck", 0.3, 0.8, 0.9)
		end)
		for i, ct in { 2.72, 2.88, 3.0 } do
			sc.on(ct, function()
				local base = carCF(sc) * CFrame.new(0, H * 0.5, 0)
				local a = toScene(sc, base * V(-ext.X * 0.7, ext.Y * (0.9 - i * 0.2), (i - 2) * ext.Z * 0.5))
				local b = toScene(sc, base * V(ext.X * 0.7, -ext.Y * 0.2, (2 - i) * ext.Z * 0.6))
				sc.bolt(a + V(0, 0, 1.6), b + V(0, 0, 1.6), C(255, 236, 160), 0.28, 3.1 - ct + 0.05, 1.0)
				sc.sfx("clack", 0.45, 1.0 + i * 0.15, 0.25)
				sc.shake(0.4 + i * 0.15)
			end)
		end
		local warm = sc.light(V(0, 3, 3), C(255, 200, 110), 20, 0)
		local sparksE = sc.sparks(V(0, 1.5, 0), C(255, 214, 120), 0, 7, 0.45, 0.6, 6)
		sc.every(function(t: number)
			warm.Brightness = 1.6 * sc.smooth(3.05, 3.2, t) * (1 - sc.smooth(4.3, 4.9, t))
			sparksE.Parent.CFrame = sc.cf(car.x, car.y + car.dy + 1.5, car.z)
			sc.rate(sparksE, if t > 3.1 and t < 4.9 then 34 else 0)
		end)
		sc.on(3.1, function()
			local p = V(0, H * 0.6, 0)
			sc.debris(p, 20, { "ShellShard" }, HARD, 30, 1.2, 0.3)
			sc.debris(p, 8, { "Drop" }, SOFT, 22, 0.6, 0.3)
			sc.sparks(p, C(255, 220, 130), 60, 32, 0.8, 0.7, 14)
			sc.ring(V(0, 0.1, 0), C(240, 180, 70), 3, 22, 0.6, 3)
			sc.flash(C(255, 226, 160), 0.45, 0.3)
			sc.sfx("bighit", 0.55, 1.0, 0.7)
			sc.sfx("chimes", 0.45, 1.0, 1.6)
			sc.shake(1.7)
		end)
		sc.on(3.9, function()
			sc.dust(V(0, 0.3, 0), C(240, 200, 140), 12, 9, 2.4, 0.5)
			sc.sfx("low", 0.4, 1.2, 0.4)
		end)
		local lap = sc.path({ { 4.0, 0, 0 }, { 4.2, 4.6, 1.8 }, { 4.4, 5.6, -2.4 }, { 4.6, 0, -4.6 }, { 4.76, -4.8, -2 }, { 4.9, -2.2, 0.8 } })
		sc.drive(lap, 4.0, 4.9, { bank = 0.04, drift = function(t: number)
			return 0.55 * sc.smooth(4.15, 4.3, t) * (1 - sc.smooth(4.7, 4.88, t))
		end })
		sc.home(4.9, 5.14)
		sc.on(4.0, function()
			sc.sfx("powered", 0.4, 1.1, 0.9)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(0, 4.4, 24) }, { 1.5, V(-3, 6, 25), E.inOutSine }, { 2.4, V(0, 3.6, 22), E.inOutSine }, { 3.05, V(0, 3, 18) }, { 3.2, V(0, 4.4, 25), E.outQuad }, { 3.9, V(3, 3.6, 22), E.inOutSine }, { 4.6, V(-3, 5, 24), E.inOutSine }, { 5.2, V(0, 3.6, 21), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.5, V(0, 4, 0) }, { 1.5, V(0, 2.4, 0) }, { 2.4, V(0, 3, 0) }, { 3.05, V(0, 2, 0) }, { 3.5, V(0, 3.6, 0) }, { 3.9, V(0, 1.8, 0) }, { 5.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.5, 56 }, { 1.5, 58 }, { 2.4, 52 }, { 3.05, 42 }, { 3.2, 56 }, { 3.9, 50 }, { 5.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Choco Lava GT (Légendaire) : le sol de tablettes tremble, un geyser de chocolat fondu crève la piste
-- et une nappe s'étale. Une première vague traverse le fond et le secoue ; la seconde, énorme, se
-- lève derrière lui, le soulève, et il la surfe d'un bord à l'autre sur sa crête avant qu'elle ne
-- s'écroule en gerbes. Il retombe dans le lac et en ressort d'un dérapage sous une pluie de gouttes.
Z.choco_lava_gt = {
	ground = CHOCG,
	sky = COCOA,
	needs = { "ChocoWave", "ChocoBar", "Stream", "Splat", "SplashCrown", "Drop" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(200, 176, 166), outdoor = C(200, 176, 166), ccTint = C(255, 236, 226) })
		sc.expose(0)
		local MILK, DARK = C(98, 56, 36), C(60, 32, 20)
		local GX, GZ = -7.5, -6.5
		-- les tablettes du sol
		local bars = {}
		for i, b in { { -11, -8, 20 }, { -3, -10, -10 }, { 5, -9, 14 }, { 12.5, -6.5, -24 }, { -15, -1.5, 80 }, { 15, -0.5, 96 }, { -6.5, -4, 8 } } do
			local p = sc.prop("ChocoBar")
			p:tint(if i % 2 == 0 then MILK else DARK)
			local cf = sc.cf(b[1], 0.02, b[2]) * CFrame.Angles(0, math.rad(b[3]), 0)
			sc.grow(p, cf, 1.5, 0.08 + i * 0.05, 0.35)
			sc.shrink(p, 4.86 + i * 0.02, 0.24)
			bars[i] = { p = p, cf = cf, d = math.sqrt((b[1] - GX) ^ 2 + (b[2] - GZ) ^ 2) }
		end
		sc.every(function(t: number)
			if t < 0.6 or t > 4.8 then
				return
			end
			for i, b in bars do
				local near = math.clamp(1 - b.d / 14, 0, 1)
				local k = sc.smooth(0.8, 1.0, t) * near
				b.p:place(b.cf * CFrame.new(0, 0.9 * k + sc.hop(t, 0.8 + b.d * 0.02, 0.3, 1.2 * near), 0) * CFrame.Angles(0.34 * k * (if i % 2 == 0 then 1 else -1), 0, 0.26 * k), 1.5)
			end
		end)
		-- le geyser et la nappe
		local jet = sc.prop("Stream")
		jet:tint(MILK)
		jet:alpha(1)
		local jetH = E.track({ { 0.8, 0 }, { 1.05, 12, E.outQuad }, { 3.2, 10 }, { 3.5, 0, E.inQuad } })
		local crown = sc.prop("SplashCrown")
		crown:tint(MILK)
		crown:alpha(1)
		for i, s in { { GX, GZ, 9, 8, 0.85 }, { 1, -1, 15, 10.5, 1.0 } } do
			local p = sc.prop("Splat")
			p:tint(if i == 1 then DARK else MILK)
			sc.grow(p, sc.cf(s[1], 0.03 + i * 0.01, s[2]) * CFrame.Angles(0, i * 2, 0), V(s[3], 1, s[4]), s[5], 0.8, E.outCubic)
			sc.shrink(p, 4.78 + i * 0.04, 0.3, E.inCubic)
		end
		-- les deux vagues
		local w1, w2 = sc.prop("ChocoWave"), sc.prop("ChocoWave")
		w1:tint(MILK)
		w2:tint(C(86, 48, 30))
		w1:alpha(1)
		w2:alpha(1)
		local w2z = E.track({ { 2.0, -15 }, { 2.75, -1.4, E.outQuad }, { 3.3, -0.8 } })
		local w2h = E.track({ { 2.0, 0.1 }, { 2.5, 1.0, E.outQuad }, { 3.3, 0.96 }, { 3.56, 0.06, E.inQuad } })
		sc.every(function(t: number)
			if t > 0.8 and t < 3.5 then
				jet:alpha(0)
				crown:alpha(0)
				col(jet, sc.pos(GX, 0, GZ), sc.pos(GX + math.sin(t * 5) * 0.4, math.max(0.2, jetH(t)), GZ), 1.25 + 0.15 * math.sin(t * 19))
				crown:place(sc.cf(GX, 0, GZ) * CFrame.Angles(0, t * 2, 0), V(2.6, 2.2 + 0.4 * math.sin(t * 15), 2.6) * math.clamp(jetH(t) / 8, 0, 1))
			else
				jet:alpha(1)
				crown:alpha(1)
			end
			if t > 1.2 and t < 2.1 then
				local k = (t - 1.2) / 0.9
				w1:alpha(0)
				w1:place(sc.cf(-21 + 42 * k, 0, -9) * CFrame.Angles(0, -math.pi / 2, 0), V(1.3, 0.78 * math.sin(math.pi * k) ^ 0.6, 0.8))
			else
				w1:alpha(1)
			end
			if t > 2.0 and t < 3.56 then
				w2:alpha(0)
				w2:place(sc.cf(0, 0, w2z(t)) * CFrame.Angles(0, math.pi, 0), V(2.7, 1.25 * w2h(t), 1.25))
			else
				w2:alpha(1)
			end
			-- la voiture : secouée par la première vague, puis surf sur la seconde
			local swell = sc.hop(t, 1.5, 0.4, 1)
			car.dy = sc.hop(t, 0.8, 0.22, 0.7) + 0.55 * swell + sc.bounce(t, 3.7, 0.3, 18)
			car.droll = 0.14 * swell * math.sin((t - 1.5) * 16) + math.sin(t * 7) * 0.05 * sc.smooth(2.7, 2.8, t) * (1 - sc.smooth(3.3, 3.5, t))
		end)
		local surf = sc.path({ { 2.45, 0, 0, 0 }, { 2.75, -4.6, 0.6, 5.5 }, { 3.02, 0, 1.2, 6.1 }, { 3.3, 4.8, 1.0, 5.5 }, { 3.55, 2.6, 0.4, 0.6 }, { 3.7, 0.6, 0, 0 } })
		sc.drive(surf, 2.45, 3.7, { bank = 0.03, pitch = 0.45 })
		local lap = sc.path({ { 3.7, 0.6, 0 }, { 3.95, 5, 2 }, { 4.18, 6.4, -2.6 }, { 4.4, 0, -5 }, { 4.56, -5.4, -2 }, { 4.7, -2, 0.8 } })
		sc.drive(lap, 3.7, 4.7, { bank = 0.04, drift = function(t: number)
			return 0.5 * sc.smooth(3.9, 4.05, t) * (1 - sc.smooth(4.5, 4.68, t))
		end })
		sc.home(4.7, 5.0)
		local spray = sc.dust(V(0, 0.4, 0), MILK, 0, 7, 1.6, 0.45)
		sc.every(function(t: number)
			spray.Parent.CFrame = sc.cf(car.x, 0.4, car.z)
			sc.rate(spray, if t > 3.75 and t < 4.7 then 30 elseif t > 2.7 and t < 3.4 then 16 else 0)
		end)
		-- pluie de gouttes après l'écroulement
		local drops = {}
		for i = 1, 18 do
			local x, z = polar(3 + (i * 1.7) % 9, i * 67)
			local p = sc.prop("Drop")
			p:tint(if i % 2 == 0 then MILK else DARK)
			p:alpha(1)
			drops[i] = { p = p, pos = V(x, 13 + (i % 4), math.min(z * 0.6, 2)), v = V(0, -6, 0), t0 = 3.42 + i * 0.045, s = 0.7 + (i % 3) * 0.2, rot = CFrame.identity, spin = V(0, 0, 0), out = 4.6 }
		end
		fall(sc, drops, { rest = 0, rad = 0.1, g = 70, onGround = function(b: any)
			sc.sparks(b.pos, MILK, 4, 6, 0.35, 0.3, 24)
			b.out = 0
		end })
		sc.on(0.3, function()
			sc.sfx("low", 0.4, 0.7, 0.8)
			sc.shake(0.5)
		end)
		sc.on(0.8, function()
			sc.debris(V(GX, 1, GZ), 12, { "Drop" }, MILK, 30, 0.7, 0.5)
			sc.dust(V(GX, 0.4, GZ), DARK, 14, 12, 3, 0.6)
			sc.ring(V(GX, 0.1, GZ), MILK, 1, 14, 0.5, 2.4)
			sc.sfx("boom", 0.5, 0.9, 0.7)
			sc.sfx("suck", 0.35, 0.7, 1.0)
			sc.shake(1.3)
		end)
		sc.on(1.3, function()
			sc.sfx("whoosh", 0.4, 0.7, 0.9)
		end)
		sc.on(2.0, function()
			sc.sfx("riserLong", 0.45, 0.8, 1.2)
		end)
		sc.on(2.75, function()
			sc.sfx("powered", 0.4, 1.1, 0.7)
		end)
		local crashes = {}
		for i, x in { -9, -3.5, 3.5, 9 } do
			local p = sc.prop("SplashCrown")
			p:tint(if i % 2 == 0 then MILK else DARK)
			p:alpha(1)
			crashes[i] = { p = p, x = x }
		end
		sc.every(function(t: number)
			for i, m in crashes do
				local k = (t - 3.4 - i * 0.03) / 0.5
				if k <= 0 or k >= 1 then
					m.p:alpha(1)
				else
					m.p:alpha(0)
					m.p:place(sc.cf(m.x, 0, 0.6) * CFrame.Angles(0, i * 1.3, 0), V(2.6 + 1.6 * k, 4.2 * math.sin(math.pi * k) ^ 0.7, 2.6 + 1.6 * k))
				end
			end
		end)
		sc.on(3.42, function()
			sc.debris(V(0, 3, 0.5), 14, { "Drop" }, MILK, 30, 0.8, 0.35)
			sc.ring(V(0, 0.1, 0), MILK, 3, 24, 0.6, 3)
			sc.dust(V(0, 0.6, 0), DARK, 18, 14, 3.4, 0.6)
			sc.flash(C(255, 220, 200), 0.2, 0.2)
			sc.sfx("boom", 0.55, 0.8, 0.8)
			sc.sfx("bighit", 0.4, 0.8, 0.6)
			sc.shake(1.7)
		end)
		sc.on(3.7, function()
			sc.dust(V(0, 0.3, 0), MILK, 12, 10, 2.6, 0.5)
			sc.sfx("low", 0.4, 1.1, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(2, 4, 24) }, { 1.6, V(0, 4.6, 25), E.inOutSine }, { 2.4, V(0, 5.4, 27), E.inOutSine }, { 3.0, V(0, 8, 29), E.inOutSine }, { 3.4, V(0, 7.4, 28) }, { 3.8, V(0, 4, 23), E.inOutSine }, { 4.4, V(-3, 5, 24), E.inOutSine }, { 5.1, V(0, 3.6, 21), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(-2, 3.4, -2) }, { 1.6, V(0, 2.4, -2) }, { 2.4, V(0, 3.4, -1) }, { 3.0, V(0, 6, 0) }, { 3.4, V(0, 5, 0) }, { 3.8, V(0, 1.8, 0) }, { 5.1, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 56 }, { 2.4, 58 }, { 3.4, 58 }, { 3.8, 52 }, { 5.1, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Cotton Candy Coupe (Légendaire) : il tourne sur place comme le bol d'une machine à barbe à papa, et
-- des flocons pastel s'accumulent autour de lui jusqu'à former un nuage qui le soulève. Le nuage se
-- défait en une grande spirale à deux bras qui tourne lentement autour de la voiture ; puis les
-- flocons vont se piquer sur un cornet géant, il en fait le tour, et la barbe à papa éclate en sucre.
Z.cotton_candy_coupe = {
	ground = LILACG,
	sky = DREAM,
	needs = { "CottonPuff", "PaperCone", "Lollipop" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local _, _, H = carSize(sc)
		local PASTEL = { C(255, 166, 208), C(150, 204, 255), C(206, 176, 255), C(255, 232, 160) }
		sparkle(sc, C(255, 226, 244), 14)
		decor(sc, { { "Lollipop", -17, -8, 0.85, 0, { a = PINK } }, { "Lollipop", -12, -12, 0.7, 0, { a = LILAC } } }, 4.95)
		local KX, KZ = 9.5, -4
		local cone = sc.prop("PaperCone")
		cone:tint(C(255, 244, 236))
		rise(sc, cone, sc.cf(KX, 0, KZ), 2, 6.4, 3.25, 3.6, E.outBack)
		sc.shrink(cone, 4.86, 0.22)
		local N = 26
		local puffs = {}
		for i = 1, N do
			local p = sc.prop("CottonPuff")
			p:tint(PASTEL[(i - 1) % #PASTEL + 1])
			p:alpha(1)
			local layer = (i - 1) % 5
			puffs[i] = { p = p, arm = i % 2, j = (i - 1) // 2, s = 1.15 + 0.6 * ((i * 0.618) % 1), ph = i * 2.4, t0 = 0.2 + i * 0.04, layer = layer }
		end
		sc.every(function(t: number)
			local cy = car.y + car.dy
			for i, f in puffs do
				local g = E.outBack(math.clamp((t - f.t0) / 0.35, 0, 1))
				local pop = sc.smooth(4.76, 5.08, t)
				if g <= 0.01 or pop >= 1 then
					f.p:alpha(1)
					continue
				end
				f.p:alpha(0)
				-- 1 : tournent avec lui ; 2 : coussin sous la voiture ; 3 : spirale ; 4 : sur le cornet
				local a1 = f.ph + t * 5
				local pos = V((4.2 + (i % 3) * 0.5) * math.cos(a1) * 1.15, 0.8 + (i % 5) * 0.9, (4.2 + (i % 3) * 0.5) * math.sin(a1) * 0.8)
				pos = pos:Lerp(V(3.2 * math.cos(f.ph) * 1.2, cy - 0.5 + (i % 3) * 0.4, 2.3 * math.sin(f.ph)), sc.smooth(1.3, 1.8, t))
				local r = 3.2 + f.j * 0.8
				local th = f.arm * math.pi + f.j * 0.42 + (t - 2.0) * 1.5
				pos = pos:Lerp(V(r * math.cos(th) * 1.1, 3.6 - 0.28 * r * math.sin(th), r * math.sin(th) * 0.8), sc.smooth(2.0, 2.55 + f.j * 0.03, t))
				local rk = 2.3 - math.abs(f.layer - 2) * 0.55
				local onCone = V(KX + rk * math.cos(f.ph), 5.8 + f.layer * 0.95, KZ + rk * math.sin(f.ph) * 0.8)
				pos = pos:Lerp(onCone, E.inOutSine(math.clamp((t - 3.5 - i * 0.03) / 0.5, 0, 1)))
				pos = pos:Lerp(V(KX, 7.7, KZ) + (onCone - V(KX, 7.7, KZ)) * 2.6, pop)
				local big = 1 + 0.45 * sc.smooth(2.0, 2.5, t) * (1 - sc.smooth(3.5, 4.0, t))
				f.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(t * 0.8 + i, t * 0.6 + f.ph, 0), f.s * g * big * (1 - pop))
			end
		end)
		local lift = E.track({ { 1.3, 0 }, { 2.0, 3.2, E.inOutSine }, { 3.3, 3.4 }, { 3.9, 0, E.inOutSine } })
		sc.every(function(t: number)
			car.y = lift(t)
			local k1 = math.clamp((t - 0.2) / 1.1, 0, 1)
			local k2 = math.clamp((t - 2.0) / 1.6, 0, 1)
			car.dyaw = (if k1 > 0 and k1 < 1 then TAU * 2 * E.inOutSine(k1) else 0) + (if k2 > 0 and k2 < 1 then -TAU * E.inOutSine(k2) else 0)
			local float = sc.smooth(1.8, 2.1, t) * (1 - sc.smooth(3.5, 3.9, t))
			car.dy = math.sin(t * 2.6) * 0.3 * float + sc.bounce(t, 3.9, 0.14, 20) + sc.hop(t, 4.78, 0.26, 0.9)
			car.droll = math.sin(t * 1.9) * 0.1 * float
		end)
		local round = sc.path({ { 3.95, 0, 0 }, { 4.12, 5.6, -0.6 }, { 4.26, 9.6, 0.4 }, { 4.4, 13.2, -2.6 }, { 4.52, 12.4, -6.6 }, { 4.62, 8, -7.4 }, { 4.72, 4.6, -4 }, { 4.8, 2, -1.4 } })
		sc.drive(round, 3.95, 4.8, { bank = 0.04 })
		sc.home(4.8, 5.06)
		sc.on(0.2, function()
			sc.sfx("powered", 0.35, 1.3, 1.0)
			sc.sfx("shimmer", 0.3, 1.2, 1.4)
		end)
		sc.on(1.3, function()
			sc.sfx("riser", 0.35, 1.1, 0.7)
		end)
		sc.on(2.0, function()
			sc.sfx("chimes", 0.4, 1.1, 1.8)
			sc.ring(V(0, 0.1, 0), C(255, 190, 226), 2, 16, 0.8, 1.6)
		end)
		sc.on(3.5, function()
			sc.sfx("whoosh", 0.4, 1.1, 0.7)
		end)
		sc.on(3.95, function()
			sc.sfx("powered", 0.35, 1.2, 0.8)
		end)
		sc.on(4.76, function()
			local p = V(KX, 7.7, KZ)
			for i, c in PASTEL do
				sc.sparks(p + V(0, i - 2, 0), c, 22, 20, 0.7, 0.7, 8)
			end
			sc.ring(V(KX, 0.1, KZ), C(255, 190, 226), 2, 16, 0.5, 2.2)
			sc.flash(C(255, 226, 244), 0.25, 0.25)
			sc.sfx("prize", 0.5, 1.2, 0.8)
			sc.sfx("sparkle", 0.45, 1.2, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.2, V(0, 3.4, 20) }, { 2.0, V(0, 5, 23), E.inOutSine }, { 2.8, V(0, 10.5, 26), E.inOutSine }, { 3.5, V(0, 9.5, 27) }, { 4.0, V(3, 5.4, 26), E.inOutSine }, { 4.7, V(4, 4.6, 26) }, { 5.2, V(0, 3.6, 21), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.2, V(0, 1.8, 0) }, { 2.0, V(0, 3.6, 0) }, { 3.5, V(0, 3.4, 0) }, { 4.0, V(4, 3.4, -2) }, { 4.7, V(5, 4, -2) }, { 5.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.2, 46 }, { 2.0, 54 }, { 2.8, 58 }, { 3.5, 58 }, { 4.7, 56 }, { 5.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Berry Blitz (Mythique) : une fraise, une myrtille et une framboise géantes tombent autour de lui,
-- puis se mettent à tourner de plus en plus vite en laissant des traînées de leur couleur, une ronde
-- de petits fruits tourne en sens inverse et il s'élève au centre. Les trois géantes s'écrasent
-- tour à tour en gerbes de jus qui le projettent d'un bord à l'autre ; les petits fruits pleuvent
-- dans les flaques, et il traverse les trois d'un trait, peint de chaque couleur à son passage.
Z.berry_blitz = {
	ground = LILACG,
	sky = { C(56, 18, 66), C(170, 50, 110), C(255, 150, 150) },
	needs = { "Strawberry", "Blueberry", "Raspberry", "SplashCrown", "Splat", "Drop" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(190, 170, 196), outdoor = C(190, 170, 196), ccTint = C(255, 236, 244) })
		sc.expose(0)
		local _, _, H = carSize(sc)
		local KIND = {
			{ name = "Strawberry", color = C(226, 40, 50), s = 2.4, rad = 2.6, land = V(-8, 0, -3), spot = V(-8.5, 0, -2.5) },
			{ name = "Blueberry", color = C(70, 90, 226), s = 3.0, rad = 2.4, land = V(8, 0, -3), spot = V(8.5, 0, -2.5) },
			{ name = "Raspberry", color = C(214, 40, 116), s = 3.0, rad = 2.5, land = V(0, 0, -7), spot = V(0, 0, -7.5) },
		}
		local omega = E.track({ { 0.95, 0 }, { 1.6, 5 }, { 2.4, 13 }, { 3.2, 13 } })
		local shrinkR = E.track({ { 0.95, 1 }, { 2.4, 0.78, E.inOutSine } })
		local phi = 0
		local bigs: { any } = {}
		for i, kd in KIND do
			local p = sc.prop(kd.name)
			p:alpha(1)
			local part = p:part()
			sc.trail(part, V(0, kd.rad * 0.8, 0), V(0, -kd.rad * 0.8, 0), ColorSequence.new(kd.color, kd.color:Lerp(WHITE, 0.5)), 0.28, 1)
			bigs[i] = { p = p, kd = kd, t0 = 0.2 + (i - 1) * 0.25, ts = 2.6 + (i - 1) * 0.25, th0 = math.atan2(kd.land.Z / 5.5, kd.land.X / 8.5) }
			-- sa flaque et sa gerbe
			local pool = sc.prop("Splat")
			pool:tint(kd.color:Lerp(C(40, 20, 50), 0.2))
			sc.grow(pool, sc.cf(kd.spot.X, 0.03 + i * 0.006, kd.spot.Z) * CFrame.Angles(0, i * 2.1, 0), V(6.6, 1, 5.6), bigs[i].ts, 0.3, E.outCubic)
			sc.shrink(pool, 5.56 + i * 0.04, 0.3, E.inCubic)
			bigs[i].crown = sc.prop("SplashCrown")
			bigs[i].crown:tint(kd.color)
			bigs[i].crown:alpha(1)
		end
		local cross = { 4.55, 5.3, 4.95 } -- instants où il traverse chaque flaque
		local smalls = {}
		for i = 1, 10 do
			local kd = KIND[(i - 1) % 3 + 1]
			local p = sc.prop(kd.name)
			p:alpha(1)
			smalls[i] = { p = p, kd = kd, t0 = 1.0 + i * 0.05, tf = 3.35 + i * 0.08, off = V(math.cos(i * 2.4) * 1.8, 0, math.sin(i * 2.4) * 1.4), from = V(0, 0, 0) }
		end
		sc.every(function(t: number, dt: number)
			phi += omega(t) * dt
			local rk = shrinkR(t)
			for i, b in bigs do
				local kd = b.kd
				local u = t - b.t0
				if u < 0 or t >= b.ts then
					b.p:alpha(1)
				else
					b.p:alpha(0)
					local th = b.th0 + phi
					local orbit = V(8.5 * rk * math.cos(th), kd.rad + 1.2 * sc.smooth(0.95, 1.3, t) + math.sin(t * 5 + i * 2) * 0.5, 5.5 * rk * math.sin(th))
					local drop = V(kd.land.X, kd.rad + 15 * math.exp(-3.4 * u) * math.abs(math.cos(u * 7)), kd.land.Z)
					local pos = drop:Lerp(orbit, sc.smooth(0.95, 1.2, t))
					-- quitte la ronde, monte au-dessus de sa cible et s'écrase
					local up = sc.smooth(b.ts - 0.34, b.ts - 0.14, t)
					pos = pos:Lerp(kd.spot + V(0, 9, 0), up)
					pos = V(pos.X, sc.lerp(pos.Y, kd.rad, E.inQuad(math.clamp((t - (b.ts - 0.14)) / 0.14, 0, 1))), pos.Z)
					b.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(t * 3 + i, phi * 1.5, 0), kd.s)
				end
				-- gerbe : à l'écrasement, puis au passage de la voiture
				local k1, k2 = (t - b.ts) / 0.55, (t - cross[i]) / 0.45
				local k = if k1 > 0 and k1 < 1 then k1 elseif k2 > 0 and k2 < 1 then k2 else -1
				if k < 0 then
					b.crown:alpha(1)
				else
					b.crown:alpha(0)
					b.crown:place(sc.cf(kd.spot.X, 0, kd.spot.Z) * CFrame.Angles(0, i * 1.1, 0), V(2.6 + 2 * k, 4.4 * math.sin(math.pi * k) ^ 0.7, 2.6 + 2 * k))
				end
			end
			for i, m in smalls do
				local g = E.outBack(math.clamp((t - m.t0) / 0.3, 0, 1))
				local kf = (t - m.tf) / 0.34
				if g <= 0.01 or kf >= 1 then
					m.p:alpha(1)
					continue
				end
				m.p:alpha(0)
				local a = i / 10 * TAU - phi * 0.6
				local pos = V(car.x + 4.6 * math.cos(a) * 1.15, 4.6 + math.sin(t * 4 + i) * 0.7, car.z + 4.6 * math.sin(a) * 0.8)
				if kf > 0 then
					local target = KIND[(i - 1) % 3 + 1].spot + m.off
					pos = m.from:Lerp(target, kf) + V(0, 3 * 4 * kf * (1 - kf), 0)
				else
					m.from = pos
				end
				m.p:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(t * 5 + i, t * 3, 0), 0.85 * g)
			end
		end)
		for i, m in smalls do
			sc.on(m.tf + 0.34, function()
				local target = KIND[(i - 1) % 3 + 1].spot + m.off
				sc.sparks(target + V(0, 0.5, 0), m.kd.color, 10, 12, 0.5, 0.4, 26)
				sc.sfx("tick", 0.3, 0.8 + i * 0.07, 0.2)
			end)
		end
		-- la voiture : toupie à contresens, soulevée, puis ballottée par les trois gerbes
		local lift = E.track({ { 1.2, 0 }, { 2.2, 2.4, E.inOutSine }, { 2.6, 2.4 }, { 3.25, 0, E.inQuad } })
		local kickX = E.track({ { 2.6, 0 }, { 2.72, 2.4, E.outQuad }, { 2.85, 2.2 }, { 2.97, -2.4, E.outQuad }, { 3.1, -2.2 }, { 3.3, 0, E.outQuad } })
		local kickZ = E.track({ { 3.1, 0 }, { 3.22, 1.8, E.outQuad }, { 3.5, 1.6 }, { 3.9, 0, E.inOutSine } })
		sc.every(function(t: number)
			if t < 4.3 then
				car.y = lift(t)
				car.x = kickX(t)
				car.z = kickZ(t)
			end
			local k = math.clamp((t - 1.0) / 1.55, 0, 1)
			car.dyaw = if k > 0 and k < 1 then -TAU * 2 * E.inOutSine(k) else 0
			car.droll = -0.2 * sc.hop(t, 2.6, 0.25, 1) + 0.2 * sc.hop(t, 2.85, 0.25, 1) + math.sin(t * 3) * 0.06 * sc.smooth(1.4, 2.0, t) * (1 - sc.smooth(2.5, 2.6, t))
			car.dpitch = -0.16 * sc.hop(t, 3.1, 0.3, 1)
			car.dy = sc.hop(t, 0.45, 0.16, 0.4) + sc.hop(t, 0.7, 0.16, 0.4) + sc.hop(t, 0.95, 0.16, 0.5) + sc.bounce(t, 3.25, 0.2, 20) + sc.hop(t, 5.76, 0.3, 1.2) + sc.bounce(t, 6.06, 0.14, 22)
		end)
		for i, b in bigs do
			sc.on(b.t0 + 0.224, function()
				sc.dust(b.kd.land + V(0, 0.3, 0), b.kd.color:Lerp(WHITE, 0.6), 10, 9, 2.4, 0.5)
				sc.sfx("low", 0.4, 0.9 + i * 0.12, 0.4)
				sc.shake(0.6)
			end)
			sc.on(b.ts, function()
				local p = b.kd.spot + V(0, 1, 0)
				sc.debris(p, 12, { "Drop" }, b.kd.color, 30, 0.7, 0.4)
				sc.sparks(p, b.kd.color, 46, 30, 0.9, 0.6, 26)
				sc.ring(V(b.kd.spot.X, 0.1, b.kd.spot.Z), b.kd.color, 2, 18, 0.5, 2.8)
				sc.flash(b.kd.color:Lerp(WHITE, 0.4), 0.3, 0.2)
				sc.sfx("boom", 0.5, 0.9 + i * 0.15, 0.6)
				sc.sfx("bighit", 0.35, 1.1 + i * 0.1, 0.5)
				sc.shake(1.5)
			end)
		end
		sc.on(0.95, function()
			sc.sfx("riserLong", 0.45, 1.0, 1.7)
			sc.sfx("whoosh", 0.35, 0.8, 1.6)
		end)
		-- le trait final à travers les trois flaques
		local s1, s2, s3 = KIND[1].spot, KIND[2].spot, KIND[3].spot
		local blitz = sc.path({ { 4.3, 0, 0 }, { 4.55, s1.X, s1.Z }, { 4.78, -4.4, -7.4 }, { 4.95, s3.X, s3.Z }, { 5.14, 5.6, -6.4 }, { 5.3, s2.X, s2.Z }, { 5.42, 5.2, 0.6 }, { 5.52, 1.6, 0.4 } })
		sc.drive(blitz, 4.3, 5.52, { bank = 0.05, drift = function(t: number)
			return 0.35 * sc.smooth(4.6, 4.75, t) * (1 - sc.smooth(5.3, 5.45, t))
		end })
		sc.home(5.52, 5.76)
		local paints = {}
		for i, kd in KIND do
			paints[i] = sc.sparks(V(0, 1, 0), kd.color, 0, 6, 0.75, 0.5, 4)
		end
		local order = { { 4.55, 4.95, 1 }, { 4.95, 5.3, 3 }, { 5.3, 5.76, 2 } }
		sc.every(function(t: number)
			for _, o in order do
				local e = paints[o[3]]
				e.Parent.CFrame = sc.cf(car.x, car.y + 1, car.z)
				sc.rate(e, if t > o[1] and t < o[2] then 70 else 0)
			end
		end)
		sc.on(4.3, function()
			sc.sfx("zip", 0.5, 1.0, 0.6)
			sc.sfx("powered", 0.45, 1.3, 1.2)
		end)
		for i, ct in cross do
			sc.on(ct, function()
				local kd = KIND[i]
				sc.sparks(kd.spot + V(0, 1, 0), kd.color, 36, 26, 0.8, 0.5, 26)
				sc.debris(kd.spot + V(0, 1, 0), 6, { "Drop" }, kd.color, 24, 0.6, 0.25)
				sc.sfx("clack", 0.4, 0.9 + i * 0.2, 0.25)
				sc.shake(0.7)
			end)
		end
		sc.on(5.76, function()
			for i, kd in KIND do
				sc.ring(V(0, 0.1, 0), kd.color, 2, 14 + i * 4, 0.55, 2.4, (i - 1) * 0.07)
				sc.sparks(V(0, H, 0), kd.color, 30, 24, 0.8, 0.7, 14)
			end
			sc.flash(C(255, 220, 236), 0.35, 0.3)
			sc.sfx("triumph", 0.5, 1.1, 1.0)
			sc.shake(1.1)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 4.4, 23) }, { 1.8, V(-3, 6.4, 23), E.inOutSine }, { 2.55, V(0, 5, 23), E.inOutSine }, { 3.2, V(0, 5.4, 24) }, { 4.2, V(0, 6, 24), E.inOutSine }, { 4.9, V(-3, 8, 24), E.inOutSine }, { 5.5, V(2, 5, 23), E.inOutSine }, { 5.9, V(0, 3.6, 21), E.inOutSine }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 2.6, -1) }, { 1.8, V(0, 3.4, 0) }, { 2.55, V(0, 3, -1) }, { 3.2, V(0, 2, -2) }, { 4.2, V(0, 1.6, -2) }, { 5.5, V(0, 1.4, -2) }, { 5.9, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 52 }, { 2.55, 54 }, { 5.5, 54 }, { 5.9, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sundae Supreme (Mythique) : trois boules de glace tombent l'une après l'autre sur son toit, la
-- suspension s'écrase un peu plus à chaque fois ; le nappage coule, une gaufrette et un biscuit se
-- plantent, les vermicelles pleuvent, puis la cerise géante descend dans un rai de lumière et couronne
-- la tour. Il fait un tour en équilibriste, la tour penchant dans le virage, freine sec : tout s'envole
-- par-dessus son capot et retombe, dans l'ordre, dans une coupe géante. Coupe glacée parfaite.
Z.sundae_supreme = {
	ground = SUGAR,
	sky = DREAM,
	needs = { "Scoop", "SauceCap", "Cherry", "Wafer", "WaferRoll", "SundaeCup", "Sprinkle", "Stream", "Pillar", "Macaron" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local _, _, H = carSize(sc)
		sparkle(sc, C(255, 236, 246), 8)
		decor(sc, { { "Macaron", -15, -8, 2.4, 0, { shell = C(250, 150, 180) } }, { "Macaron", -11, -12, 1.8, 0, { shell = MINT } }, { "Macaron", 16, -10, 2.0, 0, { shell = LEMON } } }, 5.75)
		local SC, STEP = 0.9, 2.0
		local CUP = V(9.5, 0, -3)
		local cup = sc.prop("SundaeCup")
		cup:tint(C(110, 180, 236))
		rise(sc, cup, sc.cf(CUP.X, 0, CUP.Z), 1.0, 6, 4.15, 4.6, E.outBack)
		sink(sc, cup, sc.cf(CUP.X, 0, CUP.Z), 1.0, 6, 5.72, 6.0)
		-- la pile : { pièce, chute, échelle, étage, décalage local, ordre de départ }
		local FLAV = { C(230, 204, 138), C(96, 54, 34), C(226, 96, 140) }
		local items = {}
		local function add(name: string, tFall: number, scale: number, level: number, offset: CFrame, launch: number, slot: Vector3, tint: Color3?)
			local p = sc.prop(name)
			if tint then
				p:tint(tint)
			end
			p:alpha(1)
			table.insert(items, { p = p, name = name, tFall = tFall, scale = scale, level = level, offset = offset, launch = launch, slot = slot, from = CFrame.identity })
			return p
		end
		for k = 1, 3 do
			add("Scoop", ({ 0.3, 0.8, 1.3 })[k], SC, k - 1, CFrame.identity, 4.75 + (3 - k) * 0.13, V(0, 1.9 + (3 - k) * 1.8, 0), FLAV[k])
		end
		add("SauceCap", 1.75, SC, 2, CFrame.identity, 4.75, V(0, 1.9, 0), C(70, 38, 24))
		add("Wafer", 2.2, 0.85, 2, CFrame.new(0.8, 1.3, 0) * CFrame.Angles(0, 0, -0.45), 5.08, V(1.8, 5.6, 0))
		add("WaferRoll", 2.35, 0.7, 2, CFrame.new(-0.8, 1.0, 0.2) * CFrame.Angles(0, 0, 0.5), 5.1, V(-1.8, 5.2, 0.2))
		local cherry = add("Cherry", 2.95, 1.7, 2, CFrame.new(0, 2.85 * SC + 0.8, 0), 5.14, V(0, 8.3, 0))
		local sauceJet = sc.prop("Stream")
		sauceJet:tint(C(96, 52, 30))
		sauceJet:alpha(1)
		local beam = sc.prop("Pillar")
		beam:tint(C(255, 236, 190))
		beam:set({ Transparency = 0.8 })
		beam:alpha(1)
		local sway = 0
		sc.every(function(t: number, dt: number)
			-- repères des étages : la pile penche avec le roulis et balance
			local lean = (car.roll + car.droll) * 1.6 + math.sin(t * 2.3) * 0.035 * sc.smooth(1.3, 1.8, t) + sway
			local base = carCF(sc) * CFrame.Angles(car.pitch + car.dpitch, 0, 0) * CFrame.new(0, H * 0.84, 0)
			local levels = { base }
			for k = 2, 4 do
				levels[k] = levels[k - 1] * CFrame.Angles(0, 0, lean) * CFrame.new(0, STEP, 0)
			end
			local sinkK = E.inCubic(math.clamp((t - 5.72) / 0.28, 0, 1))
			for _, m in items do
				if t < m.tFall or t > 6.0 then
					m.p:alpha(1)
					continue
				end
				m.p:alpha(0)
				local rest = levels[m.level + 1] * m.offset
				local fallDur = if m.p == cherry then 0.4 else 0.28
				local kf = math.clamp((t - m.tFall) / fallDur, 0, 1)
				local grow = if m.name == "SauceCap" or m.name == "Wafer" or m.name == "WaferRoll" then E.outBack(math.clamp((t - m.tFall) / 0.3, 0, 1)) else 1
				local cf = rest
				if grow == 1 and kf < 1 then
					cf = rest + V(0, 17 * (1 - kf * kf), 0)
				end
				local squash = 1 - 0.28 * sc.hop(t, m.tFall + fallDur, 0.16, 1) - 0.2 * sc.hop(t, 3.35, 0.2, 1)
				if t < m.launch then
					m.from = cf
				else
					-- envol vers la coupe
					local kl = math.clamp((t - m.launch) / 0.42, 0, 1)
					local target = sc.cf(CUP.X + m.slot.X, m.slot.Y - 6 * sinkK, CUP.Z + m.slot.Z)
					cf = m.from:Lerp(target, kl) + V(0, 5 * 4 * kl * (1 - kl), 0)
					if kl < 1 and m.level < 3 then
						cf *= CFrame.Angles(kl * TAU, 0, 0)
					end
					squash = 1 - 0.25 * sc.hop(t, m.launch + 0.42, 0.16, 1)
				end
				m.p:place(cf, V(m.scale, m.scale * squash, m.scale) * math.max(0.02, grow) * (1 - sinkK))
			end
			-- filet de nappage et rai de lumière
			if t > 1.6 and t < 2.3 then
				sauceJet:alpha(0)
				local top = levels[3] * V(0, 2.85 * SC, 0)
				local low = top.Y + 16 * (1 - math.clamp((t - 1.6) / 0.15, 0, 1)) + 16 * sc.smooth(2.1, 2.3, t)
				col(sauceJet, V(top.X, low, top.Z), top + V(0.4, 17, -0.6), 0.28)
			else
				sauceJet:alpha(1)
			end
			local lightK = sc.smooth(2.9, 3.2, t) * (1 - sc.smooth(4.3, 4.7, t))
			if lightK > 0.01 then
				beam:alpha(0)
				beam:set({ Transparency = 1 - 0.22 * lightK })
				beam:place(sc.cf(car.x, 0, car.z), V(1.7, 30, 1.7))
			else
				beam:alpha(1)
			end
			-- la voiture : chaque boule enfonce la suspension ; freinage sec avant l'envol
			local load = sc.smooth(0.58, 0.62, t) + sc.smooth(1.08, 1.12, t) + sc.smooth(1.58, 1.62, t) + sc.smooth(3.33, 3.37, t)
			load *= 1 - sc.smooth(4.75, 5.1, t)
			car.dy = -0.09 * load + sc.bounce(t, 0.58, 0.16, 22) + sc.bounce(t, 1.08, 0.2, 22) + sc.bounce(t, 1.58, 0.24, 22) + sc.bounce(t, 3.35, 0.32, 20) + sc.hop(t, 5.56, 0.3, 1.3) + sc.bounce(t, 5.86, 0.14, 22)
			car.dpitch = 0.2 * sc.hop(t, 4.66, 0.3, 1)
			sway += ((0.12 * sc.hop(t, 4.4, 0.5, 1)) - sway) * math.min(1, dt * 6)
		end)
		local round = sc.path({ { 3.55, 0, 0 }, { 3.85, 3.6, 1.6 }, { 4.12, 4.4, -2 }, { 4.36, 0, -3.8 }, { 4.56, -3.8, -1.6 }, { 4.72, -2.4, 0.5 } })
		sc.drive(round, 3.55, 4.72, { bank = 0.06 })
		sc.home(4.72, 5.1)
		-- vermicelles
		local bits = {}
		local rng = Random.new(1414)
		for i = 1, 26 do
			local p = sc.prop("Sprinkle")
			p:tint(CANDY[rng:NextInteger(1, #CANDY)])
			p:alpha(1)
			bits[i] = { p = p, pos = V(rng:NextNumber(-2.4, 2.4), 14 + rng:NextNumber(0, 4), rng:NextNumber(-1.8, 1.8)), v = V(0, -8, 0), t0 = 2.0 + i * 0.03, s = 0.9 }
		end
		fall(sc, bits, { car = true, rest = 0.3, rad = 0.12, out = 3.3 })
		for k, tl in { 0.58, 1.08, 1.58 } do
			sc.on(tl, function()
				sc.sparks(V(0, H + k * STEP, 0), FLAV[k]:Lerp(WHITE, 0.3), 14, 12, 0.5, 0.4, 20)
				sc.sfx("low", 0.35 + k * 0.05, 1.5 - k * 0.15, 0.4)
				sc.sfx("clack", 0.25, 0.9 + k * 0.15, 0.2)
				sc.shake(0.3 + k * 0.2)
			end)
		end
		sc.on(1.6, function()
			sc.sfx("suck", 0.3, 1.0, 0.7)
		end)
		sc.on(2.2, function()
			sc.sfx("tick", 0.35, 1.2, 0.2)
		end)
		sc.on(2.35, function()
			sc.sfx("tick", 0.35, 1.5, 0.2)
			sc.sfx("shimmer", 0.3, 1.3, 0.9)
		end)
		sc.on(2.9, function()
			sc.sfx("riser", 0.4, 1.2, 0.5)
		end)
		sc.on(3.35, function()
			sc.ring(V(0, 0.1, 0), C(255, 120, 130), 2, 18, 0.6, 2.6)
			sc.sparks(V(0, H + 7.2, 0), RED, 24, 16, 0.6, 0.6, 14)
			sc.sparks(V(0, H + 7.2, 0), WHITE, 30, 22, 0.6, 0.7, 10)
			sc.flash(C(255, 240, 220), 0.3, 0.3)
			sc.sfx("ding", 0.55, 1.2, 1.0)
			sc.sfx("triumph", 0.45, 1.2, 1.0)
			sc.shake(1.0)
		end)
		sc.on(3.55, function()
			sc.sfx("powered", 0.3, 0.9, 1.1)
		end)
		sc.on(4.66, function()
			sc.sfx("zip", 0.45, 0.8, 0.4)
			sc.dust(V(car.x, 0.3, car.z), C(255, 226, 240), 10, 8, 2.2, 0.4)
		end)
		for i, tl in { 5.17, 5.3, 5.43 } do
			sc.on(tl, function()
				sc.sparks(CUP + V(0, 2 + i * 1.8, 0), FLAV[4 - i]:Lerp(WHITE, 0.3), 12, 12, 0.5, 0.4, 20)
				sc.sfx("clack", 0.35, 0.8 + i * 0.15, 0.2)
			end)
		end
		sc.on(5.56, function()
			sc.sparks(CUP + V(0, 8.6, 0), WHITE, 40, 22, 0.7, 0.7, 10)
			sc.sparks(CUP + V(0, 8.6, 0), RED, 20, 16, 0.6, 0.6, 14)
			sc.ring(V(CUP.X, 0.1, CUP.Z), C(255, 150, 180), 2, 16, 0.5, 2.4)
			sc.sfx("prize", 0.5, 1.2, 0.9)
			sc.sfx("ding", 0.45, 1.5, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 3.6, 22) }, { 1.6, V(-3, 4.6, 24), E.inOutSine }, { 2.9, V(0, 5, 25), E.inOutSine }, { 3.4, V(0, 5.6, 25) }, { 4.3, V(-3, 5, 25), E.inOutSine }, { 4.8, V(3, 4.6, 25), E.inOutSine }, { 5.5, V(4.5, 4.6, 25) }, { 5.9, V(0, 3.6, 21), E.inOutSine }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(0, 3.4, 0) }, { 1.6, V(0, 5.4, 0) }, { 2.9, V(0, 7, 0) }, { 3.4, V(0, 7, 0) }, { 4.3, V(0, 6.4, 0) }, { 4.8, V(4, 5.6, -1) }, { 5.5, V(5.5, 5, -2) }, { 5.9, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 50 }, { 2.9, 54 }, { 4.8, 56 }, { 5.5, 56 }, { 5.9, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Rainbow Gobstopper (Secret) : tout est blanc. Un gobstopper géant descend en tournant et lâche six
-- anneaux, un par couche : chacun traverse la voiture, la fait pivoter d'un cran, l'élève un peu, et
-- repeint d'un coup le ciel, le sol et tous les bonbons du décor de sa couleur. Le bonbon usé jusqu'au
-- cœur disparaît ; les six anneaux reviennent tourner autour d'elle comme un gyroscope, se fondent en
-- blanc, implosent, et la nova rend ses couleurs au monde sous deux arcs-en-ciel.
Z.rainbow_gobstopper = {
	ground = { color = C(170, 170, 182), mat = Enum.Material.SmoothPlastic },
	sky = { C(70, 70, 92), C(160, 160, 180), C(236, 236, 244) },
	needs = { "Gobstopper", "CandyRing", "Gumdrop", "Lollipop", "CandyCane", "RainbowArc" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(196, 196, 206), outdoor = C(196, 196, 206), ccTint = WHITE })
		sc.expose(0)
		local _, _, H = carSize(sc)
		local GREY = C(206, 206, 214)
		local NR = #RAINBOW
		-- le décor, blanc au départ
		local scenery = {}
		for i, d in { { "Lollipop", -16, -7, 0.9, "a" }, { "Lollipop", 16, -7, 0.9, "a" }, { "CandyCane", -11, -11, 0.85, "red", 90 }, { "CandyCane", 11, -11, 0.85, "red", -90 }, { "Gumdrop", -13, -3, 1.7, "body" }, { "Gumdrop", 13, -3, 1.7, "body" }, { "Gumdrop", -6, -13, 2.1, "body" }, { "Gumdrop", 6, -13, 2.1, "body" }, { "Lollipop", -20, -11, 0.7, "a" }, { "Lollipop", 20, -11, 0.7, "a" } } do
			local p = sc.prop(d[1])
			p:tint(GREY)
			sc.grow(p, sc.cf(d[2], 0, d[3]) * CFrame.Angles(0, math.rad(d[6] or 0), 0), d[4], 0.1 + i * 0.05, 0.4)
			sc.shrink(p, 6.5 + i * 0.02, 0.24)
			scenery[i] = { p = p, tag = d[5] }
		end
		local emit, pass = {}, {}
		for k = 1, NR do
			emit[k] = 1.2 + (k - 1) * 0.55
			pass[k] = emit[k] + 0.375
		end
		-- couleur du monde : passe de l'une à l'autre à chaque anneau
		local from, to, tc = GREY, GREY, 0
		local final = false
		sc.every(function(t: number)
			local c = from:Lerp(to, sc.smooth(tc, tc + 0.22, t))
			local back = sc.smooth(6.5, 6.9, t)
			for i, m in scenery do
				m.p:tint(if final then c:Lerp(RAINBOW[(i - 1) % NR + 1], sc.smooth(5.6, 5.8, t)) else c, m.tag)
			end
			if sc.ground then
				sc.ground:tint(C(170, 170, 182):Lerp(c, 0.6 * (1 - sc.smooth(5.6, 5.9, t))):Lerp(C(170, 150, 206), sc.smooth(5.6, 5.9, t)))
			end
			if sc.skyFrame then
				sc.skyFrame.BackgroundColor3 = WHITE:Lerp(c, 0.6 * (1 - sc.smooth(5.6, 5.9, t))):Lerp(C(255, 210, 240), sc.smooth(5.6, 5.9, t) * (1 - back))
			end
			sc.mood({ ccTint = WHITE:Lerp(c, 0.22 * (1 - sc.smooth(5.6, 5.9, t))) })
		end)
		-- le gobstopper
		local gob = sc.prop("Gobstopper")
		gob:alpha(1)
		local gobY = E.track({ { 0.2, 22 }, { 1.0, 7.8, E.outCubic }, { 4.3, 7.8 } })
		local layer = 0
		sc.every(function(t: number)
			if t < 0.2 or t > 4.5 then
				gob:alpha(1)
				return
			end
			gob:alpha(0)
			local size = 3.4
			for k = 1, NR do
				size -= 0.34 * sc.smooth(emit[k], emit[k] + 0.15, t)
			end
			size *= 1 + 0.12 * sc.hop(t, emit[math.clamp(layer + 1, 1, NR)] - 0.12, 0.12, 1)
			gob:place(sc.cf(0, gobY(t) + math.sin(t * 2.4) * 0.3, -9) * CFrame.Angles(t * 1.5, t * 2.2, 0.4), size * (1 - sc.smooth(4.3, 4.5, t)))
		end)
		-- les anneaux
		local rings = {}
		for k = 1, NR do
			local p = sc.prop("CandyRing")
			p:tint(RAINBOW[k])
			p:alpha(1)
			rings[k] = p
		end
		local shell = sc.ghost(WHITE, Enum.Material.Neon, 1)
		local yawK = {}
		for k = 1, NR do
			table.insert(yawK, { pass[k], (k - 1) * TAU / NR })
			table.insert(yawK, { pass[k] + 0.3, k * TAU / NR, E.outBack })
		end
		local yawT = E.track(yawK)
		local lift = E.track({ { 1.5, 0 }, { 4.4, 2.6 }, { 5.5, 3.3, E.inOutSine }, { 5.66, 3.3 }, { 5.96, 0, E.inQuad } })
		sc.every(function(t: number)
			local centreY = car.y + car.dy + H * 0.5
			for k, p in rings do
				local u = (t - emit[k]) / 0.75
				if u > 0 and u < 1 then -- lâché par le bonbon, traverse la voiture
					p:alpha(u * u * u)
					local r = sc.lerp(2.4, 7.2, u)
					p:place(sc.cf(0, sc.lerp(gobY(t), centreY, sc.smooth(0, 0.5, u)), sc.lerp(-9, 9, u)), V(r, r, 4))
				elseif t > 4.5 and t < 5.96 then -- gyroscope, implosion, nova
					local g = sc.smooth(4.5 + k * 0.04, 4.9 + k * 0.04, t)
					local imp = sc.smooth(5.42, 5.6, t)
					local nova = E.outCubic(math.clamp((t - 5.6) / 0.36, 0, 1))
					local r = sc.lerp(sc.lerp(10, 4.0 + k * 0.28, g), 1.6, imp) + 16 * nova
					local sp = (t - 4.5) * (2 + k * 0.7) * (1 + 2.5 * sc.smooth(4.9, 5.5, t))
					p:alpha(math.max(1 - g, nova))
					p:tint(RAINBOW[k]:Lerp(WHITE, imp * (1 - nova)))
					p:place(sc.cf(car.x, centreY, car.z) * CFrame.Angles(k * math.pi / NR + sp, sp * 0.7 + k, 0), V(r, r, 2.4))
				else
					p:alpha(1)
				end
			end
			-- la voiture : un cran de rotation par anneau, flash de la couleur, puis toupie dans le gyroscope
			local flash, hit = 0, WHITE
			for k = 1, NR do
				local f = sc.smooth(pass[k] - 0.05, pass[k], t) * (1 - sc.smooth(pass[k], pass[k] + 0.4, t))
				if f > flash then
					flash, hit = f, RAINBOW[k]
				end
			end
			local white = sc.smooth(5.2, 5.6, t) * (1 - sc.smooth(5.6, 5.75, t))
			local hue = sc.smooth(5.62, 5.75, t) * (1 - sc.smooth(6.1, 6.7, t))
			car.y = lift(t)
			local ks = math.clamp((t - 4.5) / 1.46, 0, 1)
			car.yaw = if t < 4.5 then yawT(t) elseif ks < 1 then TAU + TAU * 2 * E.inOutSine(ks) else 0
			local dy = sc.bounce(t, 5.96, 0.24, 20)
			for k = 1, NR do
				dy += sc.hop(t, pass[k], 0.3, 0.5)
			end
			car.dy = dy + math.sin(t * 2.6) * 0.16 * sc.smooth(2, 3, t) * (1 - sc.smooth(5.6, 5.9, t))
			sc.poseGhost(shell, car.x, car.y + car.dy, car.z, car.yaw, 0, 0)
			local a = math.max(flash * 0.7, white * 0.75, hue * 0.5)
			sc.ghostAlpha(shell, 1 - a)
			if a > 0.01 then
				local c = if white > flash and white > hue * 0.5 then WHITE elseif hue > 0.01 and flash <= 0.01 then Color3.fromHSV((t * 1.4) % 1, 0.7, 1) else hit
				for _, d in shell:GetDescendants() do
					if d:IsA("BasePart") then
						d.Color = c
					end
				end
			end
		end)
		for k = 1, NR do
			sc.on(emit[k], function()
				layer = k
				gob:tint(RAINBOW[k % NR + 1], "a")
				gob:tint(RAINBOW[(k + 1) % NR + 1], "b")
				gob:tint(RAINBOW[(k + 2) % NR + 1], "c")
				sc.sparks(V(0, 7.5, -9), RAINBOW[k], 20, 16, 0.6, 0.5, 8)
				sc.sfx("zip", 0.3, 0.8 + k * 0.08, 0.4)
			end)
			sc.on(pass[k], function()
				from, to, tc = to, RAINBOW[k], pass[k]
				sc.ring(V(0, 0.1, 0), RAINBOW[k], 2, 20, 0.6, 2.4)
				sc.sparks(V(0, H, 0), RAINBOW[k], 26, 20, 0.7, 0.5, 10)
				sc.sfx("chime", 0.5, 0.75 + k * 0.11, 0.7)
				sc.shake(0.5)
			end)
		end
		sc.on(4.3, function()
			sc.sparks(V(0, 7.5, -9), WHITE, 40, 22, 0.7, 0.7, 8)
			sc.sfx("sparkle", 0.4, 1.3, 0.6)
		end)
		sc.on(4.5, function()
			sc.sfx("riserLong", 0.5, 1.2, 1.2)
			sc.sfx("whoosh", 0.4, 0.9, 1.0)
		end)
		local nova = sc.light(V(0, 4, 3), WHITE, 26, 0)
		sc.every(function(t: number)
			nova.Brightness = 2.4 * sc.smooth(5.2, 5.6, t) * (1 - sc.smooth(5.6, 5.9, t))
		end)
		-- la nova et les arcs-en-ciel
		local arcs = { sc.prop("RainbowArc"), sc.prop("RainbowArc") }
		rise(sc, arcs[1], sc.cf(0, 0, -12), 1.35, 12.5, 5.6, 6.1, E.outCubic)
		rise(sc, arcs[2], sc.cf(0, 0, -9), 0.85, 8, 5.7, 6.15, E.outCubic)
		sink(sc, arcs[1], sc.cf(0, 0, -12), 1.35, 12.5, 6.35, 6.75)
		sink(sc, arcs[2], sc.cf(0, 0, -9), 0.85, 8, 6.3, 6.7)
		sc.on(5.6, function()
			final = true
			from, to, tc = to, WHITE, 5.6
			for k = 1, NR do
				sc.sparks(V(0, 3.3 + H * 0.5, 0), RAINBOW[k], 26, 30 + k * 2, 0.9, 0.8, 8)
				sc.ring(V(0, 0.1, 0), RAINBOW[k], 2, 10 + k * 3, 0.6, 2.2, k * 0.035)
			end
			sc.flash(WHITE, 0.7, 0.4)
			sc.sfx("bighit", 0.6, 1.0, 0.8)
			sc.sfx("angels", 0.5, 1.0, 1.4)
			sc.sfx("triumph", 0.5, 1.0, 1.2)
			sc.shake(2.0)
		end)
		sc.on(5.96, function()
			sc.dust(V(0, 0.3, 0), C(240, 230, 250), 14, 10, 2.6, 0.5)
			sc.sfx("low", 0.4, 1.2, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(0, 4.4, 25) }, { 1.4, V(0, 4, 24) }, { 4.3, V(0, 4.6, 26) }, { 4.9, V(3.5, 4.4, 21), E.inOutSine }, { 5.5, V(-2, 4, 19), E.inOutSine }, { 5.66, V(0, 5, 27), E.outQuad }, { 6.3, V(0, 5, 27) }, { 6.8, V(0, 3.6, 21), E.inOutSine }, { 7.2, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 4.6, -3) }, { 1.4, V(0, 3.6, -2) }, { 4.3, V(0, 3.8, -1) }, { 4.9, V(0, 4.2, 0) }, { 5.5, V(0, 4.6, 0) }, { 5.66, V(0, 4.4, -2) }, { 6.3, V(0, 3.6, -2) }, { 6.8, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 58 }, { 4.3, 58 }, { 4.9, 52 }, { 5.5, 48 }, { 5.66, 58 }, { 6.3, 56 }, { 6.8, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Wafer Rocket (Secret) : une capsule géante sort du sol sous ses roues, deux gaufrettes roulées se
-- fixent à ses flancs comme des propulseurs. Trois bonbons à la menthe plongent dans le soda sous la
-- piste : la mousse monte, tout tremble, et un jet de soda énorme le propulse dans le ciel, nez en
-- l'air, nuages filant vers le bas. Au sommet, capsule et propulseurs se détachent, il fait un tonneau
-- en apesanteur parmi les bulles, pique, et s'écrase dans une gerbe de mousse pétillante.
Z.wafer_rocket = {
	ground = { color = C(92, 116, 168), mat = Enum.Material.SmoothPlastic },
	sky = { C(30, 70, 190), C(100, 170, 250), C(220, 244, 255) },
	needs = { "BottleCap", "WaferRoll", "Peppermint", "Foam", "Stream", "Bubble", "Splat", "SplashCrown", "Drop", "SodaBottle" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(196, 206, 220), outdoor = C(196, 206, 220), ccTint = C(240, 248, 255) })
		sc.expose(0)
		local _, W, H = carSize(sc)
		local COLA, FOAMC = C(104, 52, 28), C(212, 202, 190)
		decor(sc, { { "SodaBottle", -16, -10, 0.85, 0 }, { "SodaBottle", 16, -10, 0.85, 0, { label = C(40, 150, 90) } }, { "SodaBottle", -12, -13, 0.6, 0, { label = ORANGE } } }, 6.5)
		local function full(): CFrame
			return carCF(sc) * CFrame.Angles(car.pitch + car.dpitch, 0, 0) * CFrame.Angles(0, 0, car.roll + car.droll)
		end
		-- altitude (de la capsule puis de la voiture seule)
		local alt = E.track({ { 0.2, 0 }, { 0.7, 1.0, E.outBack }, { 2.3, 1.0 }, { 3.3, 13.5, E.outCubic }, { 4.4, 14.2 }, { 5.1, 0, E.inQuad } })
		local pad = sc.prop("BottleCap")
		pad:alpha(1)
		local boosters = {}
		for i, side in { -1, 1 } do
			local p = sc.prop("WaferRoll")
			p:alpha(1)
			local fl = sc.flames(V(0, 0, 0), 1.1, 0, ColorSequence.new(C(255, 236, 170), C(255, 120, 40)))
			boosters[i] = { p = p, side = side, fl = fl, cf = CFrame.identity, v = V(0, 0, 0), spin = 0 }
		end
		local jet = sc.prop("Stream")
		jet:tint(COLA)
		jet:alpha(1)
		local jetFoam = sc.prop("Foam")
		jetFoam:tint(FOAMC)
		jetFoam:alpha(1)
		local padFree = CFrame.identity
		sc.every(function(t: number, dt: number)
			local a = alt(t)
			car.y = a
			-- attitude : nez en l'air à la poussée, tonneau au sommet, piqué
			local up = sc.smooth(2.3, 2.5, t) * (1 - sc.smooth(3.1, 3.5, t))
			local dive = sc.smooth(4.3, 4.6, t) * (1 - sc.smooth(5.05, 5.14, t))
			car.pitch = -0.55 * up + 0.7 * dive
			local kr = math.clamp((t - 3.5) / 0.9, 0, 1)
			car.roll = if kr > 0 and kr < 1 then TAU * E.inOutSine(kr) else 0
			local rattle = sc.smooth(1.5, 2.3, t) * (1 - sc.smooth(2.3, 2.34, t))
			car.dy = math.sin(t * 52) * 0.07 * rattle + sc.bounce(t, 5.1, 0.5, 15, 5) + math.sin(t * 2.4) * 0.3 * sc.smooth(3.3, 3.5, t) * (1 - sc.smooth(4.3, 4.5, t))
			car.droll = math.sin(t * 41) * 0.03 * rattle + math.sin(t * 6) * 0.07 * sc.smooth(5.1, 5.2, t) * (1 - sc.smooth(5.6, 6.0, t))
			-- la capsule : sous les roues jusqu'au sommet, puis retombe
			if t > 0.2 and t < 4.3 then
				pad:alpha(0)
				local cf = sc.cf(0, a - 0.5 + car.dy, 0) * CFrame.Angles(math.sin(t * 47) * 0.04 * rattle, t * 0.6, math.cos(t * 39) * 0.04 * rattle)
				if t < 3.4 then
					padFree = cf
				else
					local u = t - 3.4
					cf = padFree * CFrame.new(-4.5 * u, -16 * u * u, -3 * u) * CFrame.Angles(u * 5, 0, u * 3)
				end
				pad:place(cf, V(4.4, 2, 4.4) * (1 - sc.smooth(4.0, 4.3, t)))
			else
				pad:alpha(1)
			end
			-- les propulseurs
			local base = full()
			for _, b in boosters do
				local g = E.outBack(math.clamp((t - 0.5 - (b.side + 1) * 0.06) / 0.3, 0, 1))
				if g <= 0.01 or t > 4.3 then
					b.p:alpha(1)
					sc.rate(b.fl, 0)
					continue
				end
				b.p:alpha(0)
				if t < 3.6 then
					b.cf = base * CFrame.new(b.side * (W * 0.5 + 0.4), H * 0.42, 1.2) * CFrame.Angles(-math.pi / 2, 0, 0)
					b.v = V(b.side * 7, 5, -2)
				else
					b.v += V(0, -40 * dt, 0)
					b.cf = (b.cf + b.v * dt) * CFrame.Angles(9 * dt, 0, 5 * dt * b.side)
				end
				b.p:place(b.cf, V(0.62, 0.62, 0.62) * g * (1 - sc.smooth(4.05, 4.3, t)))
				b.fl.Parent.CFrame = b.cf * CFrame.new(0, -0.2, 0) * CFrame.Angles(math.pi, 0, 0)
				sc.rate(b.fl, if t > 2.3 and t < 3.5 then 50 else 0)
			end
			-- le jet de soda
			if t > 2.3 and t < 3.9 then
				jet:alpha(0)
				jetFoam:alpha(0)
				local top = math.max(0.3, (a - 0.6) * (1 - sc.smooth(3.45, 3.9, t)))
				col(jet, sc.pos(0, 0, 0), sc.pos(math.sin(t * 9) * 0.2, top, 0), 2.3 + 0.2 * math.sin(t * 23))
				jetFoam:place(sc.cf(0, top - 1.2, 0) * CFrame.Angles(0, t * 4, 0), V(1.7, 1.2, 1.7) * (1 - sc.smooth(3.45, 3.9, t)))
			else
				jet:alpha(1)
				jetFoam:alpha(1)
			end
		end)
		-- les trois bonbons à la menthe et la mousse qui monte
		local SPOTS = { V(-5.6, 0, 1.4), V(5.6, 0, 1.4), V(0, 0, -5.8) }
		local mints, foams = {}, {}
		for i, s in SPOTS do
			local p = sc.prop("Peppermint")
			p:alpha(1)
			mints[i] = { p = p, t0 = 0.8 + (i - 1) * 0.35, s = s }
		end
		for i = 1, 11 do
			local s: Vector3
			local t0: number
			if i <= 3 then
				s, t0 = SPOTS[i], 1.05 + (i - 1) * 0.35
			else
				local x, z = polar(5.2, (i - 4) * 45 + 20)
				s, t0 = V(x, 0, math.min(z * 0.8, 2.4)), 1.5 + (i - 4) * 0.08
			end
			local p = sc.prop("Foam")
			p:tint(FOAMC)
			p:alpha(1)
			foams[i] = { p = p, s = s, t0 = t0, ph = i * 1.7 }
		end
		sc.every(function(t: number)
			for i, m in mints do
				local k = (t - m.t0) / 0.25
				if k <= 0 or k >= 1.25 then
					m.p:alpha(1)
				else
					m.p:alpha(0)
					m.p:place(sc.cf(m.s.X, 15 * (1 - math.min(1, k) ^ 2) + 0.4, m.s.Z) * CFrame.Angles(0, i, t * 14), 1.2 * (1 - math.clamp((k - 1) / 0.25, 0, 1)))
				end
			end
			for _, f in foams do
				local g = E.outBack(math.clamp((t - f.t0) / 0.35, 0, 1)) * (1 - sc.smooth(2.5, 3.0, t))
				if g <= 0.01 then
					f.p:alpha(1)
				else
					f.p:alpha(0)
					local swell = 0.8 + 0.45 * sc.smooth(1.5, 2.3, t) + 0.08 * math.sin(t * 14 + f.ph)
					local burst = sc.smooth(2.3, 2.5, t)
					f.p:place(sc.cf(f.s.X * (1 + 0.5 * burst), 3 * sc.hop(t, 2.3, 0.5, 1), f.s.Z * (1 + 0.5 * burst)) * CFrame.Angles(0, f.ph, 0), swell * g)
				end
			end
		end)
		for i, m in mints do
			sc.on(m.t0 + 0.25, function()
				sc.sparks(m.s + V(0, 0.5, 0), FOAMC, 16, 12, 0.5, 0.5, 14)
				sc.dust(m.s + V(0, 0.3, 0), FOAMC, 6, 6, 1.8, 0.5)
				sc.sfx("clack", 0.4, 1.0 + i * 0.15, 0.25)
				sc.sfx("suck", 0.3, 1.2 + i * 0.1, 0.5)
				sc.shake(0.3 + i * 0.2)
			end)
		end
		-- nuages qui filent, bulles au sommet
		local clouds = {}
		for i = 1, 8 do
			local p = sc.prop("Foam")
			p:set({ Transparency = 0.35 })
			p:alpha(1)
			clouds[i] = { p = p, x = (if i % 2 == 0 then 1 else -1) * (6 + (i * 1.9) % 8), z = -3 - (i * 2.3) % 6, ph = i * 3.7 }
		end
		local bubbles = {}
		for i = 1, 8 do
			local p = sc.prop("Bubble")
			p:set({ Transparency = 0.5 })
			p:tint(C(230, 240, 255))
			p:alpha(1)
			local x, z = polar(5 + (i % 3) * 1.6, i * 47)
			bubbles[i] = { p = p, x = x, z = math.min(z * 0.7, 2), t0 = 3.2 + i * 0.07, r = 0.5 + ((i * 0.618) % 1) * 0.6 }
		end
		local travel = 0
		sc.every(function(t: number, dt: number)
			-- vitesse apparente : positive en montée, négative en piqué
			local speed = 46 * sc.smooth(2.3, 2.5, t) * (1 - sc.smooth(3.1, 3.4, t)) - 40 * sc.smooth(4.4, 4.6, t) * (1 - sc.smooth(4.95, 5.1, t))
			travel += speed * dt
			local show = sc.smooth(2.4, 2.6, t) * (1 - sc.smooth(4.95, 5.1, t))
			for _, c in clouds do
				if show <= 0.02 then
					c.p:alpha(1)
				else
					c.p:alpha(0)
					local y = car.y + ((c.ph * 7 - travel) % 30) - 15
					c.p:place(sc.cf(c.x, y, c.z) * CFrame.Angles(0, c.ph, 0), V(1.5, 1.0, 1.5) * show)
				end
			end
			for i, b in bubbles do
				if t < b.t0 or t > 4.5 + i * 0.04 then
					b.p:alpha(1)
				else
					b.p:alpha(0)
					local u = t - b.t0
					b.p:place(sc.cf(b.x + math.sin(u * 2 + i) * 0.6, 11.5 + u * 2.2 + (i % 3), b.z), b.r * E.outBack(math.clamp(u / 0.3, 0, 1)))
				end
			end
		end)
		-- le lac de soda et la gerbe
		local lake = sc.prop("Splat")
		lake:tint(COLA)
		sc.grow(lake, sc.cf(0, 0.03, 0), V(12, 1, 8.6), 3.7, 0.6, E.outCubic)
		sc.shrink(lake, 6.3, 0.35, E.inCubic)
		local crown = sc.prop("SplashCrown")
		crown:tint(FOAMC)
		crown:alpha(1)
		local burst = {}
		for i = 1, 12 do
			local p = sc.prop("Foam")
			p:tint(FOAMC)
			p:alpha(1)
			burst[i] = { p = p, a = i / 12 * TAU + 0.2, s = 1.0 + (i % 3) * 0.35 }
		end
		sc.every(function(t: number)
			local k = (t - 5.1) / 0.7
			if k <= 0 or k >= 1 then
				crown:alpha(1)
			else
				crown:alpha(0)
				crown:place(sc.cf(0, 0, 0) * CFrame.Angles(0, 0.4, 0), V(3.4 + 3 * k, 6.5 * math.sin(math.pi * k) ^ 0.7, 3.4 + 3 * k))
			end
			local kb = (t - 5.1) / 0.85
			for i, b in burst do
				if kb <= 0 or kb >= 1 then
					b.p:alpha(1)
				else
					b.p:alpha(0)
					local r = 2 + 8.5 * E.outCubic(kb)
					b.p:place(sc.cf(r * math.cos(b.a) * 1.15, 0.4 + 3.4 * 4 * kb * (1 - kb) * (0.6 + (i % 3) * 0.3), math.min(r * math.sin(b.a) * 0.75, 3)) * CFrame.Angles(kb * 3, b.a, 0), b.s * (1 - kb * kb))
				end
			end
		end)
		local fizz = sc.sparks(V(0, 0.4, 0), WHITE, 0, 5, 0.4, 0.9, -8)
		fizz.Parent.Size = V(20, 0.4, 13)
		fizz.EmissionDirection = Enum.NormalId.Top
		sc.every(function(t: number)
			sc.rate(fizz, if t > 5.1 and t < 6.25 then 60 elseif t > 1.5 and t < 2.3 then 20 else 0)
		end)
		sc.on(0.2, function()
			sc.sfx("low", 0.4, 0.9, 0.6)
			sc.dust(V(0, 0.3, 0), FOAMC, 12, 9, 3, 0.5)
		end)
		sc.on(0.5, function()
			sc.sfx("clack", 0.35, 1.3, 0.25)
		end)
		sc.on(1.5, function()
			sc.sfx("riserLong", 0.5, 1.0, 0.9)
		end)
		sc.on(2.3, function()
			sc.debris(V(0, 1, 0), 14, { "Drop" }, COLA, 30, 0.7, 0.4)
			sc.ring(V(0, 0.1, 0), FOAMC, 3, 24, 0.6, 3)
			sc.dust(V(0, 0.5, 0), FOAMC, 20, 16, 3.6, 0.7)
			sc.flash(WHITE, 0.4, 0.25)
			sc.sfx("boom", 0.6, 0.9, 0.8)
			sc.sfx("whoosh", 0.55, 0.7, 1.4)
			sc.sfx("powered", 0.45, 1.5, 1.0)
			sc.shake(2.0)
		end)
		sc.on(3.4, function()
			sc.sfx("clack", 0.35, 0.8, 0.3)
		end)
		sc.on(3.6, function()
			sc.sparks(V(0, 14 + H * 0.5, 0), C(255, 220, 150), 20, 14, 0.5, 0.5, 10)
			sc.sfx("zip", 0.35, 1.3, 0.4)
			sc.sfx("shimmer", 0.35, 1.2, 1.0)
		end)
		sc.on(4.4, function()
			sc.sfx("whoosh", 0.5, 1.2, 0.7)
		end)
		sc.on(5.1, function()
			sc.debris(V(0, 1, 0), 16, { "Drop" }, COLA, 32, 0.7, 0.4)
			sc.sparks(V(0, 1, 0), WHITE, 60, 34, 0.8, 0.8, 16)
			sc.ring(V(0, 0.1, 0), FOAMC, 3, 26, 0.6, 3.2)
			sc.ring(V(0, 0.1, 0), COLA, 2, 16, 0.55, 2.4, 0.08)
			sc.flash(WHITE, 0.45, 0.3)
			sc.sfx("boom", 0.6, 1.0, 0.8)
			sc.sfx("bighit", 0.5, 0.9, 0.7)
			sc.sfx("sparkle", 0.4, 1.0, 1.0)
			sc.shake(2.0)
		end)
		-- il ressort de la mousse d'une glissade
		local slide = sc.path({ { 5.45, 0, 0 }, { 5.7, 4.8, 1.8 }, { 5.92, 5.6, -2.6 }, { 6.12, 0, -4.4 }, { 6.26, -4.4, -1.6 }, { 6.36, -1.8, 0.6 } })
		sc.drive(slide, 5.45, 6.36, { bank = 0.035, drift = function(t: number)
			return 0.5 * sc.smooth(5.6, 5.75, t) * (1 - sc.smooth(6.15, 6.32, t))
		end })
		sc.home(6.36, 6.62)
		local wake = sc.dust(V(0, 0.4, 0), FOAMC, 0, 6, 1.6, 0.45)
		sc.every(function(t: number)
			wake.Parent.CFrame = sc.cf(car.x, 0.4, car.z)
			sc.rate(wake, if t > 5.45 and t < 6.36 then 30 else 0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(0, 4, 23) }, { 2.2, V(0, 3, 20), E.inOutSine }, { 2.3, V(0, 2.4, 22) }, { 3.3, V(0, -1.5, 27), E.outCubic }, { 4.4, V(3, -3, 27), E.inOutSine }, { 5.1, V(0, 4.4, 25), E.inQuad }, { 5.6, V(0, 4, 23) }, { 6.6, V(0, 3.6, 21), E.inOutSine }, { 7.2, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.7, V(0, 1.2, 0) }, { 2.2, V(0, 1.0, 0) }, { 3.3, V(0, 3.4, 0) }, { 4.4, V(0, 3.2, 0) }, { 5.1, V(0, 2, 0) }, { 6.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.7, 52 }, { 2.2, 46 }, { 2.3, 56 }, { 4.4, 56 }, { 5.1, 58 }, { 5.6, 54 }, { 6.6, 42 } },
			1
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Royal Confection (Divin) : six sucres d'orge se dressent en haie d'honneur. Derrière elle, la pièce
-- montée s'élève : le premier étage sort du sol, les deux autres tombent du ciel, une rosace et une
-- couronne d'or viennent la coiffer, et les bougies s'allument une à une. Des rubans se tendent d'un
-- sucre d'orge à l'autre, deux serpentins s'enroulent autour de la voiture et la soulèvent, un macaron
-- géant monte la recevoir et la présente en tournant sous une pluie de confettis d'or et de feux
-- d'artifice. La couronne quitte le gâteau, se pose sur son toit, et toutes les bougies s'éteignent.
Z.royal_confection = {
	ground = { color = C(110, 84, 136), mat = Enum.Material.SmoothPlastic },
	sky = GALA,
	needs = { "CakeTier", "Candle", "Ribbon", "Bow", "Confetti", "CandyCane", "Frosting", "FrostingSeg", "Macaron", "Crown", "Pillar" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(130, 112, 146), outdoor = C(130, 112, 146), ccTint = C(255, 240, 230) })
		sc.expose(-0.55)
		local _, _, H = carSize(sc)
		local ROSE, GILT = C(214, 56, 124), C(190, 134, 34)
		sparkle(sc, C(255, 226, 170), 12)
		-- la haie d'honneur
		local canes = {}
		for i, c in { { -9, 1 }, { -12.5, -3 }, { -16, -7 }, { 9, 1 }, { 12.5, -3 }, { 16, -7 } } do
			local side = if c[1] < 0 then -1 else 1
			local p = sc.prop("CandyCane")
			p:tint(ROSE, "red")
			p:tint(C(204, 190, 200), "white")
			p:alpha(1)
			canes[i] = { p = p, x = c[1], z = c[2], side = side, t0 = 0.15 + ((i - 1) % 3) * 0.16 + (if side > 0 then 0.08 else 0), top = V(c[1] - side * 0.75, 5.75, c[2]) }
		end
		sc.every(function(t: number)
			for _, m in canes do
				local up = E.outBack(math.clamp((t - m.t0) / 0.4, 0, 1))
				local down = E.inCubic(math.clamp((t - 7.2) / 0.3, 0, 1))
				if up <= 0.01 or down >= 1 then
					m.p:alpha(1)
					continue
				end
				m.p:alpha(0)
				local bow = 0.5 * sc.smooth(6.9, 7.15, t)
				m.p:place(sc.cf(m.x, -6.4 * (1 - up) - 6.6 * down, m.z) * CFrame.Angles(0, -m.side * math.pi / 2, 0) * CFrame.Angles(-bow, 0, 0), 0.8)
			end
		end)
		for i, m in canes do
			sc.on(m.t0, function()
				sc.dust(V(m.x, 0.3, m.z), C(200, 170, 210), 6, 6, 1.6, 0.4)
				sc.sfx("tick", 0.35, 0.8 + i * 0.07, 0.25)
			end)
		end
		-- la pièce montée
		local CZ = -10.5
		local TIER = {
			{ s = 1.2, y = 0, t0 = 0.9, t1 = 1.4, sponge = C(196, 84, 136), out = 7.2 },
			{ s = 0.86, y = 3.6, t0 = 1.55, t1 = 1.8, sponge = C(124, 96, 196), out = 7.1 },
			{ s = 0.56, y = 6.18, t0 = 2.05, t1 = 2.3, sponge = C(196, 84, 136), out = 7.0 },
		}
		local TOPY = 7.86
		local tiers = {}
		for i, td in TIER do
			local p = sc.prop("CakeTier")
			p:tint(td.sponge, "sponge")
			p:tint(C(214, 196, 204), "icing")
			p:tint(GILT, "pearls")
			p:alpha(1)
			tiers[i] = p
		end
		local spin = E.track({ { 4.6, 0 }, { 6.9, 2.2, E.inOutSine } })
		local function tierCF(i: number, t: number): (CFrame, number)
			local td = TIER[i]
			local y: number
			if i == 1 then
				y = -4.6 * (1 - E.outCubic(math.clamp((t - td.t0) / (td.t1 - td.t0), 0, 1)))
			else
				y = td.y + 20 * (1 - E.inQuad(math.clamp((t - td.t0) / (td.t1 - td.t0), 0, 1)))
			end
			local down = E.inCubic(math.clamp((t - td.out) / 0.34, 0, 1))
			return sc.cf(0, y - (td.y + 5) * down, CZ) * CFrame.Angles(0, spin(t) * (if i % 2 == 0 then -1 else 1), 0), down
		end
		-- bougies : dix sur le premier étage, six sur le deuxième
		local candles = {}
		for j = 1, 16 do
			local onTier = if j <= 10 then 1 else 2
			local n = if onTier == 1 then 10 else 6
			local a = ((if onTier == 1 then j else j - 10) - 0.5) / n * TAU
			local p = sc.prop("Candle")
			p:tint(if j % 2 == 0 then C(250, 170, 200) else C(170, 200, 250), "wax")
			p:set({ Transparency = 1 }, "flame")
			p:alpha(1)
			local r = if onTier == 1 then 5.3 else 3.9
			-- allumées de l'avant vers l'arrière ; éteintes dans le même ordre
			local front = (1 - math.sin(a)) / 2
			candles[j] = { p = p, tier = onTier, a = a, r = r, lit = 2.7 + front * 0.55 + (onTier - 1) * 0.12, off = 6.85 + front * 0.2, t0 = TIER[onTier].t1 + 0.1 + j * 0.02 }
		end
		local rosette = sc.prop("Frosting")
		rosette:tint(C(214, 196, 204))
		rosette:alpha(1)
		local crown = sc.prop("Crown")
		crown:alpha(1)
		local beam = sc.prop("Pillar")
		beam:tint(C(255, 226, 150))
		beam:alpha(1)
		local crownPath = E.vtrack({ { 2.55, V(0, 22, CZ) }, { 2.9, V(0, TOPY + 1.35, CZ), E.outCubic }, { 6.2, V(0, TOPY + 1.35, CZ) }, { 6.5, V(0, 11, -5), E.outQuad }, { 6.8, V(0, 1.24 + H * 0.92, 0), E.inQuad }, { 7.0, V(0, 1.24 + H * 0.92, 0) }, { 7.35, V(0, H * 0.92, 0) } })
		local cakeLight = sc.light(V(0, 6, CZ + 7), C(255, 200, 130), 26, 0)
		sc.every(function(t: number)
			local litCount = 0
			for i, p in tiers do
				local cf, down = tierCF(i, t)
				if t < TIER[i].t0 or down >= 1 then
					p:alpha(1)
				else
					p:alpha(0)
					local sq = 1 - 0.16 * sc.hop(t, TIER[i].t1, 0.18, 1) - 0.08 * sc.hop(t, TIER[math.min(i + 1, 3)].t1, 0.18, 1)
					p:place(cf, V(TIER[i].s, TIER[i].s * sq, TIER[i].s))
				end
			end
			for _, c in candles do
				local cf, down = tierCF(c.tier, t)
				local g = E.outBack(math.clamp((t - c.t0) / 0.25, 0, 1))
				if g <= 0.01 or down >= 1 then
					c.p:alpha(1)
					continue
				end
				c.p:alpha(0)
				local on = t > c.lit and t < c.off
				if on then
					litCount += 1
				end
				c.p:set({ Transparency = if on then 0 else 1 }, "flame")
				c.p:place(cf * CFrame.new(c.r * math.cos(c.a), 3.16 * TIER[c.tier].s, c.r * math.sin(c.a)), V(1.3, 1.3 + (if on then 0.12 * math.sin(t * 20 + c.a * 5) else 0), 1.3) * g)
			end
			cakeLight.Brightness = litCount / 16 * 0.9
			-- rosace et couronne au sommet
			local _, down3 = tierCF(3, t)
			local gR = E.outBack(math.clamp((t - 2.42) / 0.3, 0, 1)) * (1 - down3)
			if gR <= 0.01 then
				rosette:alpha(1)
			else
				rosette:alpha(0)
				rosette:place(sc.cf(0, TOPY - 0.2, CZ) * CFrame.Angles(0, t, 0), 0.5 * gR)
			end
			if t > 2.55 and t < 7.5 then
				crown:alpha(0)
				local p = crownPath(t)
				crown:place(sc.cf(p.X, p.Y + (if t > 6.8 then car.dy else 0), p.Z) * CFrame.Angles(0, t * 1.6, 0), sc.lerp(1.5, 1.2, sc.smooth(6.2, 6.8, t)) * (1 - sc.smooth(7.35, 7.5, t)))
			else
				crown:alpha(1)
			end
			local bk = sc.smooth(2.5, 2.7, t) * (1 - sc.smooth(2.95, 3.3, t)) + sc.smooth(6.4, 6.7, t) * (1 - sc.smooth(7.0, 7.3, t))
			if bk > 0.01 then
				beam:alpha(0)
				beam:set({ Transparency = 1 - 0.3 * bk })
				local onCar = t > 5
				beam:place(sc.cf(0, 0, if onCar then 0 else CZ), V(if onCar then 1.8 else 1.3, 34, if onCar then 1.8 else 1.3))
			else
				beam:alpha(1)
			end
		end)
		for i, td in TIER do
			sc.on(td.t1, function()
				sc.ring(V(0, 0.1, CZ), GILT, 3, 16 - i * 2, 0.5, 2.4)
				sc.dust(V(0, td.y + 0.4, CZ + 4), C(250, 236, 244), 12, 10, 3, 0.5)
				sc.sparks(V(0, td.y + 2, CZ + 4), C(255, 220, 130), 20, 16, 0.5, 0.5, 14)
				sc.sfx("boom", 0.4 + i * 0.05, 1.3 - i * 0.12, 0.5)
				sc.shake(0.6 + i * 0.3)
			end)
		end
		sc.on(2.55, function()
			sc.sfx("shimmer", 0.4, 1.0, 1.0)
		end)
		sc.on(2.9, function()
			sc.sparks(V(0, TOPY + 2, CZ), C(255, 220, 130), 30, 18, 0.6, 0.7, 8)
			sc.sfx("ding", 0.55, 1.2, 1.0)
		end)
		for j, c in candles do
			sc.on(c.lit, function()
				if j % 2 == 0 then
					sc.sfx("tick", 0.22, 1.0 + j * 0.04, 0.15)
				end
			end)
		end
		-- rubans tendus de sucre d'orge en sucre d'orge, et jusqu'au gâteau ; nœuds aux sommets
		local spans = { { 1, 2 }, { 2, 3 }, { 4, 5 }, { 5, 6 } }
		local ribbons: { any } = {}
		for i, sp in spans do
			ribbons[i] = { a = canes[sp[1]].top, b = canes[sp[2]].top, t0 = 3.4 + (i - 1) % 2 * 0.2 }
		end
		ribbons[5] = { a = canes[3].top, b = V(-4.4, 6.6, CZ + 1.5), t0 = 3.8 }
		ribbons[6] = { a = canes[6].top, b = V(4.4, 6.6, CZ + 1.5), t0 = 3.8 }
		for i, r in ribbons do
			local p = sc.prop("Ribbon")
			p:tint(if i % 2 == 0 then GILT else ROSE)
			p:alpha(1)
			r.p = p
		end
		sc.every(function(t: number)
			for _, r in ribbons do
				local k = E.outCubic(math.clamp((t - r.t0) / 0.4, 0, 1)) * (1 - sc.smooth(6.95, 7.15, t))
				if k <= 0.02 then
					r.p:alpha(1)
				else
					r.p:alpha(0)
					local a, b = sc.pos(r.a.X, r.a.Y, r.a.Z), sc.pos(r.b.X, r.b.Y, r.b.Z)
					local d = b - a
					r.p:place(CFrame.lookAt(a + d * (k / 2), a + d) * CFrame.Angles(0, math.pi / 2, 0), V(d.Magnitude / 10 * k, 0.7 + 0.1 * math.sin(t * 3 + r.t0 * 9), 1))
				end
			end
		end)
		for i, m in canes do
			local p = sc.prop("Bow")
			p:tint(if i % 2 == 0 then ROSE else GILT)
			sc.grow(p, sc.cf(m.top.X, m.top.Y + 0.2, m.top.Z + 0.5), 0.7, 3.9 + i * 0.05, 0.25)
			sc.shrink(p, 6.92 + i * 0.02, 0.2)
		end
		sc.on(3.4, function()
			sc.sfx("whoosh", 0.35, 1.2, 0.7)
		end)
		-- deux serpentins qui s'enroulent autour d'elle et la soulèvent
		local NS = 18
		local streams = {}
		for h = 1, 2 do
			streams[h] = {}
			for j = 1, NS do
				local p = sc.prop("FrostingSeg")
				p:tint(if h == 1 then GILT else ROSE)
				p:alpha(1)
				streams[h][j] = p
			end
		end
		local head = E.track({ { 4.0, 0 }, { 4.6, 1, E.outQuad } })
		local tail = E.track({ { 4.9, 0 }, { 5.35, 1, E.inQuad } })
		local function helix(h: number, s: number, t: number): Vector3
			local a = h * math.pi + s * TAU * 2.2 + t * 4
			return sc.pos(3.7 * math.cos(a) * 1.1, 0.3 + s * 8.5 + 6 * tail(t), 3.7 * math.sin(a) * 0.8)
		end
		-- le macaron de présentation
		local dais = sc.prop("Macaron")
		dais:tint(C(196, 110, 150), "shell")
		dais:tint(C(206, 190, 170), "cream")
		dais:alpha(1)
		local daisTop = E.track({ { 4.9, 0 }, { 5.3, 1.24, E.outBack }, { 7.0, 1.24 }, { 7.35, 0, E.inCubic } })
		local lift = E.track({ { 4.2, 0 }, { 4.9, 2.8, E.inOutSine }, { 5.15, 2.8 }, { 5.45, 1.24, E.inQuad } })
		sc.every(function(t: number)
			local hd, tl = head(t), tail(t)
			for h = 1, 2 do
				for j, p in streams[h] do
					local s0, s1 = (j - 1) / NS, j / NS
					if s0 >= hd or s1 <= tl or t > 5.35 or t < 4.0 then
						p:alpha(1)
					else
						p:alpha(0)
						seg(p, helix(h, s0, t), helix(h, math.min(s1, hd), t), 0.5)
					end
				end
			end
			local dt = daisTop(t)
			if dt <= 0.01 then
				dais:alpha(1)
			else
				dais:alpha(0)
				dais:place(sc.cf(0, dt - 0.62, 0) * CFrame.Angles(0, t * 0.9, 0), V(4.6, 1.3, 4.6))
			end
			car.y = if t < 5.45 then lift(t) else dt
			-- lente présentation sur le macaron
			local k1 = math.clamp((t - 4.2) / 1.0, 0, 1)
			local k2 = math.clamp((t - 5.5) / 1.4, 0, 1)
			car.dyaw = (if k1 > 0 and k1 < 1 then TAU * E.inOutSine(k1) else 0) + (if k2 > 0 and k2 < 1 then TAU * E.inOutSine(k2) else 0)
			car.dy = sc.hop(t, 0.9, 0.2, 0.4) + sc.hop(t, 1.8, 0.2, 0.5) + sc.hop(t, 2.3, 0.2, 0.6) + sc.bounce(t, 5.45, 0.16, 20) - 0.12 * sc.hop(t, 6.8, 0.2, 1) + sc.bounce(t, 7.35, 0.1, 22)
			car.droll = math.sin(t * 2.2) * 0.06 * sc.smooth(4.4, 4.8, t) * (1 - sc.smooth(5.2, 5.45, t))
		end)
		sc.on(4.0, function()
			sc.sfx("riser", 0.4, 1.0, 0.9)
			sc.sfx("chimes", 0.4, 1.0, 1.8)
		end)
		sc.on(5.45, function()
			sc.ring(V(0, 0.1, 0), GILT, 3, 18, 0.6, 2.6)
			sc.sparks(V(0, 1.6, 0), C(255, 220, 130), 30, 18, 0.6, 0.6, 12)
			sc.sfx("low", 0.4, 1.2, 0.4)
			sc.sfx("choir", 0.5, 1.0, 1.6)
		end)
		-- pluie de confettis d'or et feux d'artifice
		local confetti = {}
		local rng = Random.new(1717)
		for i = 1, 48 do
			local p = sc.prop("Confetti")
			p:tint(if i % 5 == 0 then ROSE elseif i % 7 == 0 then WHITE else C(226, 170, 50))
			p:alpha(1)
			confetti[i] = { p = p, pos = V(rng:NextNumber(-13, 13), 15 + rng:NextNumber(0, 5), rng:NextNumber(-8, 2.5)), v = V(rng:NextNumber(-1.5, 1.5), -3, 0), t0 = 4.6 + i * 0.04, s = rng:NextNumber(0.9, 1.5), out = 6.95 }
		end
		fall(sc, confetti, { g = 12, rest = 0, rad = 0.1 })
		local gold = sc.sparks(V(0, 15, -3), C(255, 214, 120), 0, 3, 0.4, 2.2, 8)
		gold.Parent.Size = V(30, 0.4, 14)
		gold.EmissionDirection = Enum.NormalId.Bottom
		sc.every(function(t: number)
			sc.rate(gold, if t > 4.6 and t < 6.9 then 40 else 0)
		end)
		for i, f in { { 4.8, -10, 13, GILT }, { 5.3, 11, 14.5, ROSE }, { 5.8, -6, 16, WHITE }, { 6.2, 8, 13, GILT }, { 6.5, 0, 17, ROSE } } do
			sc.on(f[1], function()
				local p = V(f[2], f[3], -14)
				sc.sparks(p, f[4], 50, 22, 0.8, 0.9, 10)
				sc.sparks(p, WHITE, 20, 12, 0.5, 0.7, 10)
				sc.sfx("sparkle", 0.35, 0.9 + i * 0.08, 0.6)
				sc.sfx("boom", 0.2, 1.6, 0.4)
			end)
		end
		sc.on(6.2, function()
			sc.sfx("angels", 0.5, 1.0, 1.4)
		end)
		sc.on(6.8, function()
			sc.ring(V(0, 0.1, 0), GILT, 3, 24, 0.7, 3)
			sc.sparks(V(0, 1.24 + H, 0), C(255, 220, 130), 60, 26, 0.8, 0.8, 10)
			sc.flash(C(255, 236, 190), 0.5, 0.35)
			sc.sfx("triumph", 0.6, 1.0, 1.2)
			sc.sfx("ding", 0.5, 1.0, 1.0)
			sc.shake(1.4)
		end)
		sc.on(6.9, function()
			for _, c in candles do
				local p = V(c.r * math.cos(c.a), TIER[c.tier].y + 3.16 * TIER[c.tier].s + 2, CZ + c.r * math.sin(c.a))
				sc.sparks(p, C(255, 214, 120), 5, 8, 0.4, 0.6, -6)
			end
			sc.sfx("whoosh", 0.4, 1.3, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 4, 24) }, { 1.4, V(0, 5, 26), E.inOutSine }, { 2.4, V(0, 6.4, 27), E.inOutSine }, { 3.4, V(0, 6, 27) }, { 4.2, V(-4, 4.4, 25), E.inOutSine }, { 5.2, V(4, 4, 23), E.inOutSine }, { 6.2, V(0, 4.8, 27), E.inOutSine }, { 6.9, V(0, 3.4, 20), E.inOutSine }, { 7.5, V(0, 3.6, 21), E.inOutSine }, { 8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 2.4, -2) }, { 1.4, V(0, 5, -5) }, { 2.4, V(0, 7, -6) }, { 3.4, V(0, 6.6, -5) }, { 4.2, V(0, 3, -1) }, { 5.2, V(0, 2.8, 0) }, { 6.2, V(0, 3.6, -2) }, { 6.9, V(0, 2.8, 0) }, { 7.5, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 52 }, { 2.4, 58 }, { 3.4, 58 }, { 4.2, 54 }, { 5.2, 50 }, { 6.2, 56 }, { 6.9, 46 }, { 7.5, 42 } }
		)
	end,
}

return Z
