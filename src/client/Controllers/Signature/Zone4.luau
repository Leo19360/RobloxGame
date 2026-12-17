--!strict
-- Scènes signature de la zone 4, Forêt des champignons : une mise en scène par voiture.
-- Accessoires Blender : blender/scenekit_z4.py. Moteur et repère : voir Signature/init.luau.
-- Durées : Commun 3,0 s, Peu commun 3,4 s, Rare 4,0 s, Épique 4,8 s, Légendaire 5,6 s, Mythique 6,4 s, Secret 7,2 s.

local C = Color3.fromRGB
local V = Vector3.new
local TAU = math.pi * 2

local TEAL = C(30, 200, 170)
local LIME = C(140, 230, 40)
local VIOLET = C(150, 80, 240)
local PINK = C(255, 100, 190)
local GOLD = C(255, 206, 90)
local SPECTRAL = C(110, 220, 255)
local CREAM = C(236, 226, 200)
local MOSSC = C(86, 140, 50)
local DIRTC = C(92, 66, 44)
local WHITE = Color3.new(1, 1, 1)
local CAPS = { C(214, 48, 44), C(240, 150, 40), C(200, 60, 150), C(70, 150, 220) }
local MOSSY = { color = C(62, 100, 64), mat = Enum.Material.Grass }
local LOAM = { color = C(96, 76, 58), mat = Enum.Material.Ground }
local PALE = { color = C(150, 150, 186), mat = Enum.Material.Slate }
local GLADE = { C(8, 24, 34), C(20, 70, 72), C(70, 160, 120), C(190, 230, 150) }
local DUSKV = { C(18, 10, 38), C(64, 30, 96), C(160, 76, 170) }
local TOXIC = { C(8, 22, 12), C(34, 78, 24), C(130, 200, 44) }
local NIGHT = { C(4, 6, 20), C(14, 24, 56), C(44, 70, 120) }
local DAWN = { C(44, 52, 116), C(150, 124, 204), C(255, 196, 214) }

local function mood(sc: any)
	sc.mood({ ambient = C(196, 206, 190), outdoor = C(196, 206, 190), ccTint = C(240, 255, 240) })
	sc.expose(0)
end
local function nightMood(sc: any)
	sc.mood({ ambient = C(120, 140, 152), outdoor = C(120, 140, 152), ccTint = C(220, 240, 255) })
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
-- repère dont le +X local va de a vers b (pièces Beam et RainbowFan)
local function aimX(a: Vector3, b: Vector3): CFrame
	return CFrame.lookAt(a, b) * CFrame.Angles(0, math.pi / 2, 0)
end
-- spores qui flottent sur toute la scène ; rend l'émetteur
local function motes(sc: any, color: Color3, rate: number): any
	local e = sc.sparks(V(0, 0.5, -2), color, 0, 2.6, 0.32, 3.2, -1.2)
	e.Parent.Size = V(54, 0.5, 30)
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(40, 40)
	sc.rate(e, rate)
	return e
end
-- pose un champignon écrasé de q (q > 0 : tassé et élargi ; q < 0 : étiré)
local function squash(p: any, cf: CFrame, s: number, q: number, g: number, wide: number?, tall: number?)
	local w = (wide or 1) * s
	p:place(cf, V(w * (1 + 0.3 * q), (tall or 1) * s * (1 - 0.5 * q), w * (1 + 0.3 * q)) * math.max(0.001, g))
end

local Z: { [string]: any } = {}

---------------------------------------------------------------------------------------------------
-- Toadstool Kart (Commun) : sept amanites sortent de terre en cercle autour de lui ; une vague de
-- rebonds court de l'une à l'autre pendant qu'il fait un tour, puis toutes le lancent en l'air d'un
-- même coup et il retombe en vrille au centre.
Z.toadstool_kart = {
	ground = MOSSY,
	sky = GLADE,
	needs = { "Toadstool", "ShroomTuft", "Fern" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		motes(sc, C(255, 240, 190), 14)
		local shrooms = {}
		for i = 1, 7 do
			local x, z = polar(1, 140 + (i - 1) * 260 / 6)
			x, z = x * 9.8, z * 7.4
			local p = sc.prop("Toadstool")
			p:tint(CAPS[(i - 1) % #CAPS + 1], "cap")
			p:alpha(1)
			shrooms[i] = { p = p, cf = sc.cf(x, 0, z) * CFrame.Angles(0, i * 1.7, 0), s = if z > 3 then 0.95 else 1.3 + 0.2 * (i % 3), x = x, z = z, t0 = 0.12 + (i - 1) * 0.085 }
		end
		for i, s in { { -15, -9, "Fern", 1.5 }, { 14, -10, "Fern", 1.3 }, { -4, -13, "ShroomTuft", 1.6 }, { 6, -12, "ShroomTuft", 1.2 }, { -17, 1, "ShroomTuft", 1.3 } } do
			local p = sc.prop(s[3])
			sc.grow(p, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 2.1, 0), s[4], 0.1 + i * 0.06, 0.35)
			sc.shrink(p, 2.48 + i * 0.03, 0.25)
		end
		sc.every(function(t: number)
			for i, m in shrooms do
				local g = E.outBack(math.clamp((t - m.t0) / 0.3, 0, 1)) * (1 - sc.smooth(2.5, 2.8, t))
				if g <= 0.003 then
					m.p:alpha(1)
				else
					m.p:alpha(0)
					local q = -(sc.bounce(t, m.t0 + 0.3, 0.2, 26, 8) + sc.bounce(t, 0.98 + i * 0.085, 0.42, 24, 7) + sc.bounce(t, 1.62 + i * 0.07, 0.42, 24, 7) + sc.bounce(t, 2.14, 0.62, 22, 6))
					squash(m.p, m.cf, m.s, q, g)
				end
			end
			-- le kart : sursaute à chaque sortie de terre, fait son tour, puis vrille
			car.dy = sc.hop(t, 0.3, 0.2, 0.5) + sc.hop(t, 0.55, 0.2, 0.7) + sc.hop(t, 2.14, 0.42, 3.4) + sc.bounce(t, 2.56, 0.25, 20)
			local k = math.clamp((t - 2.14) / 0.42, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutCubic(k) else 0
			car.droll = math.sin(t * 9) * 0.03 * sc.smooth(0.2, 0.5, t) * (1 - sc.smooth(0.8, 0.9, t))
		end)
		for i, m in shrooms do
			sc.on(m.t0, function()
				sc.dust(V(m.x, 0.3, m.z), DIRTC, 6, 7, 1.6, 0.5)
				sc.sfx("tick", 0.35, 0.9 + i * 0.08, 0.25)
			end)
			for w, wt in { 0.98 + i * 0.085, 1.62 + i * 0.07 } do
				sc.on(wt, function()
					sc.sparks(V(m.x, 4 * m.s, m.z), CREAM, 8, 9, 0.45, 0.6, 8)
					sc.sfx("zip", 0.22, 0.8 + i * 0.09 + w * 0.2, 0.25)
				end)
			end
		end
		local lap = sc.path({ { 0.85, 0, 0 }, { 1.05, 3.6, 1.7 }, { 1.25, 5.2, -1.4 }, { 1.45, 2.6, -4.6 }, { 1.65, -2.6, -4.6 }, { 1.85, -5.2, -1.2 }, { 2.0, -3.6, 1.8 }, { 2.14, -1.2, 2.4 } })
		sc.drive(lap, 0.85, 2.14, { bank = 0.03 })
		sc.home(2.14, 2.56, E.outCubic)
		sc.on(0.85, function()
			sc.sfx("powered", 0.3, 1.3, 0.6)
		end)
		sc.on(2.14, function()
			for _, m in shrooms do
				sc.sparks(V(m.x, 4 * m.s, m.z), GOLD, 10, 12, 0.5, 0.7, 10)
			end
			sc.ring(V(0, 0.1, 0), CREAM, 2, 16, 0.5, 2)
			sc.sfx("whoosh", 0.5, 1.1, 0.6)
			sc.sfx("ding", 0.4, 1.2, 0.8)
			sc.shake(0.8)
		end)
		sc.on(2.56, function()
			sc.dust(V(0, 0.3, 0), MOSSC, 14, 9, 2.4, 0.6)
			sc.sfx("low", 0.35, 1.3, 0.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 5, 22) }, { 1.5, V(4, 4, 21), E.inOutSine }, { 2.14, V(-3, 3, 20), E.inOutSine }, { 2.6, V(0, 3.6, 21), E.inOutSine }, { 3, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 1.6, -1) }, { 2.14, V(0, 1.8, 0) }, { 2.35, V(0, 3.4, 0) }, { 2.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 54 }, { 2.14, 50 }, { 2.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Firefly Buggy (Peu commun) : la nuit tombe, des dizaines de lucioles sortent des fougères, tournent
-- autour de lui puis se posent une à une sur sa silhouette et la dessinent en pointillés de lumière ;
-- il démarre, et son contour le suit comme une comète avant de s'envoler.
Z.firefly_buggy = {
	ground = MOSSY,
	sky = NIGHT,
	needs = { "Firefly", "Fern", "Bush" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		nightMood(sc)
		local L, _, H = carSize(sc)
		local nests = { { -12, -6, "Bush", 1.3 }, { 11, -8, "Bush", 1.5 }, { -7, -11, "Fern", 1.6 }, { 6, -12, "Fern", 1.4 }, { 15, -1, "Fern", 1.2 }, { -15, 0, "Fern", 1.2 } }
		for i, s in nests do
			local p = sc.prop(s[3])
			sc.grow(p, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 1.3, 0), s[4], 0.05 + i * 0.05, 0.4)
			sc.shrink(p, 2.72 + i * 0.03, 0.22)
		end
		-- silhouette de profil (u le long de la voiture, v en hauteur), fermée, rééchantillonnée
		local prof = { { -0.55, 0.25 }, { -0.55, 0.62 }, { -0.38, 0.7 }, { -0.22, 1.08 }, { 0.08, 1.1 }, { 0.26, 0.72 }, { 0.55, 0.6 }, { 0.57, 0.25 }, { 0.45, 0.12 }, { 0.34, 0.4 }, { 0.22, 0.12 }, { 0, 0.1 }, { -0.22, 0.12 }, { -0.34, 0.4 }, { -0.46, 0.12 } }
		local N = 34
		local lens, total = {}, 0
		for i = 1, #prof do
			local a, b = prof[i], prof[i % #prof + 1]
			lens[i] = math.sqrt(((b[1] - a[1]) * L) ^ 2 + ((b[2] - a[2]) * H) ^ 2)
			total += lens[i]
		end
		local flies = {}
		for j = 1, N do
			local d = (j - 1) / N * total
			local i = 1
			while d > lens[i] do
				d -= lens[i]
				i += 1
			end
			local a, b = prof[i], prof[i % #prof + 1]
			local f = d / lens[i]
			local nest = nests[(j - 1) % #nests + 1]
			local p = sc.prop("Firefly")
			p:alpha(1)
			flies[j] = {
				p = p,
				u = (a[1] + (b[1] - a[1]) * f) * L * 1.16,
				v = (a[2] + (b[2] - a[2]) * f) * H * 1.14 + 0.15,
				pos = sc.pos(nest[1], 1.2, nest[2]),
				out = 0.4 + ((j * 0.618) % 1) * 0.55,
				lock = 1.0 + ((j * 0.37) % 1) * 0.5,
				ph = j * 1.7,
				away = V(math.sin(j * 2.4) * 9, 7 + (j % 5) * 2, math.cos(j * 2.4) * 6),
			}
		end
		local pulse = E.track({ { 1.5, 0 }, { 1.55, 1 }, { 1.72, 0 }, { 1.78, 1 }, { 1.95, 0 } })
		sc.every(function(t: number, dt: number)
			local base = carCF(sc)
			local centre = base.Position + V(0, H * 0.6, 0)
			local gone = sc.smooth(2.9, 3.02, t)
			for j, f in flies do
				if t < f.out or gone >= 1 then
					f.p:alpha(1)
					continue
				end
				local target: Vector3
				local rate: number
				if t > 2.9 then
					target, rate = f.pos + f.away, 3
				elseif t > f.lock then
					target = base * V(0, f.v, -f.u)
					rate = if t > 1.9 then 9 - j * 0.14 else 7
				else -- ronde autour de la voiture
					local a = f.ph + t * 3.2
					target, rate = centre + V(math.cos(a) * 6.5, 1.5 + math.sin(a * 1.7) * 1.6, math.sin(a) * 5), 3.2
				end
				f.pos += (target - f.pos) * math.min(1, dt * rate)
				local wob = V(math.sin(t * 7 + f.ph), math.cos(t * 6 + f.ph * 1.3), math.sin(t * 5 + f.ph * 0.7)) * (if t > f.lock then 0.06 else 0.3)
				local glow = 0.55 + 0.45 * math.sin(t * 9 + f.ph) ^ 2 + pulse(t)
				f.p:alpha(gone)
				f.p:tint(C(120, 150, 20):Lerp(C(250, 255, 140), math.clamp(glow, 0, 1)), "glow")
				f.p:place(CFrame.new(f.pos + wob) * CFrame.Angles(0, f.ph + t * 2, 0), 0.9 + 0.5 * pulse(t))
			end
			-- le buggy : suit la ronde des yeux, sursaute aux deux éclats
			car.dyaw = math.sin(t * 3.2) * 0.14 * sc.smooth(0.5, 0.8, t) * (1 - sc.smooth(1.3, 1.5, t))
			car.dy = sc.hop(t, 1.5, 0.2, 0.5) + sc.hop(t, 1.74, 0.2, 0.7) + sc.bounce(t, 1.94, 0.12, 22)
		end)
		local glowL = sc.light(V(0, 3, 2), C(230, 255, 140), 18, 0)
		sc.every(function(t: number)
			glowL.Parent.CFrame = sc.cf(car.x, 3, car.z + 2)
			glowL.Brightness = (0.5 * sc.smooth(1.0, 1.5, t) + 1.4 * pulse(t)) * (1 - sc.smooth(2.9, 3.0, t))
		end)
		sc.on(0.4, function()
			sc.sfx("shimmer", 0.35, 1.2, 1.4)
		end)
		for i, bt in { 1.5, 1.74 } do
			sc.on(bt, function()
				sc.sfx("chime", 0.45, 1.1 + i * 0.25, 0.7)
				sc.ring(V(0, 0.1, 0), C(220, 255, 120), 2, 11, 0.4, 1.4)
			end)
		end
		local loop = sc.path({ { 1.95, 0, 0 }, { 2.15, 5, 2.5 }, { 2.35, 6.2, -2.6 }, { 2.52, 0.5, -5 }, { 2.68, -5, -2 }, { 2.8, -2.6, 1.2 }, { 2.9, 0, 0 } })
		sc.drive(loop, 1.95, 2.9, { bank = 0.035, drift = function(t: number)
			return sc.smooth(2.2, 2.35, t) * (1 - sc.smooth(2.6, 2.8, t)) * 0.5
		end })
		sc.home(2.9, 3.06)
		sc.on(1.95, function()
			sc.sfx("powered", 0.35, 1.2, 0.7)
		end)
		sc.on(2.9, function()
			sc.sfx("sparkle", 0.4, 1.3, 0.6)
			sc.sparks(V(0, 2, 0), C(230, 255, 140), 30, 14, 0.4, 0.7, -6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(-3, 3.6, 22) }, { 1.9, V(0, 2.6, 17), E.inOutSine }, { 2.5, V(3, 4.4, 24), E.inOutSine }, { 3.0, V(0, 3.6, 21), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 2.2, 0) }, { 1.9, V(0, 1.8, 0) }, { 2.5, V(0, 1.6, -1) }, { 3.0, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 50 }, { 1.9, 40 }, { 2.5, 52 }, { 3.0, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Moss Mover (Peu commun) : un tapis de mousse avance vers lui plaque après plaque, grimpe sur ses
-- quatre roues et l'englue ; il patine, s'enfonce, puis met les gaz : la mousse vole en mottes et le
-- tapis se retire comme il était venu.
Z.moss_mover = {
	ground = LOAM,
	sky = GLADE,
	needs = { "MossPatch", "MossClump", "ShroomTuft", "Leaf" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local L, W, _ = carSize(sc)
		local spots = {
			{ -15, -9, 4.2 }, { -11, -5, 3.8 }, { -12, -11, 3.4 }, { -7.5, -7, 3.6 }, { -8, -2, 3.2 }, { -4, -4.5, 3.4 }, { -4.5, 0.5, 3 },
			{ -1, -2, 3.6 }, { 0.5, 2.5, 3.2 }, { 2.5, -2, 3.4 }, { 4, 1.5, 3 }, { -1.5, 4.5, 2.6 }, { 5.5, -3, 2.6 }, { 3, 4.5, 2.4 },
		}
		for i, s in spots do
			local p = sc.prop("MossPatch")
			local cf = sc.cf(s[1], 0.02 + i * 0.004, s[2]) * CFrame.Angles(0, i * 2.3, 0)
			local t0 = 0.15 + i * 0.07
			p:tint(C(52, 104, 38):Lerp(C(84, 128, 44), (i % 3) * 0.3))
			sc.grow(p, cf, V(s[3], 1.6, s[3]), t0, 0.4, E.outCubic)
			sc.shrink(p, 2.5 + (#spots - i) * 0.03, 0.3, E.inCubic)
			if i % 3 == 1 then
				local tuft = sc.prop("ShroomTuft")
				sc.grow(tuft, sc.cf(s[1] + 0.8, 0.1, s[2] - 0.5), 1.0 + (i % 2) * 0.4, t0 + 0.3, 0.3)
				sc.shrink(tuft, 2.42, 0.2)
			end
			sc.on(t0, function()
				if i % 2 == 0 then
					sc.sfx("tick", 0.18, 0.6 + i * 0.03, 0.2)
				end
			end)
		end
		-- la mousse sur les quatre roues
		local wheels = {}
		for i, w in { { 1, -1 }, { -1, -1 }, { 1, 1 }, { -1, 1 } } do
			local p = sc.prop("MossClump")
			p:alpha(1)
			wheels[i] = { p = p, x = w[1] * W * 0.44, z = w[2] * L * 0.31, t0 = 1.22 + i * 0.09 }
		end
		local shell = sc.ghost(MOSSC, Enum.Material.Grass, 1)
		local stuck = E.track({ { 1.3, 0 }, { 1.8, 1 }, { 2.38, 1 }, { 2.44, 0 } })
		local rev = E.track({ { 1.95, 0 }, { 2.38, 1 }, { 2.46, 0 } })
		sc.every(function(t: number)
			local base = carCF(sc)
			for _, w in wheels do
				local g = E.outBack(math.clamp((t - w.t0) / 0.4, 0, 1)) * (1 - sc.smooth(2.38, 2.44, t))
				if g <= 0.003 then
					w.p:alpha(1)
				else
					w.p:alpha(0)
					w.p:place(base * CFrame.new(w.x, 0.75, w.z) * CFrame.Angles(t * 0.6, w.z, 0), V(0.5, 0.72, 0.72) * g)
				end
			end
			-- il recule devant la mousse, s'englue, patine, puis s'arrache
			car.dz = -1.2 * sc.smooth(0.7, 1.2, t) * (1 - sc.smooth(2.4, 2.5, t)) * (if t < 2.45 then 1 else 0)
			car.dx = 0.9 * sc.smooth(0.7, 1.2, t) * (1 - sc.smooth(2.4, 2.5, t)) * (if t < 2.45 then 1 else 0)
			car.dy = -0.32 * stuck(t)
			car.droll = math.sin(t * 52) * (0.012 + 0.05 * rev(t)) * stuck(t)
			car.dpitch = math.sin(t * 38) * 0.03 * rev(t) + 0.05 * stuck(t)
			sc.poseGhost(shell, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw, car.dpitch, car.droll)
			sc.ghostAlpha(shell, 1 - 0.8 * sc.smooth(1.45, 1.9, t) * (1 - sc.smooth(2.38, 2.44, t)))
		end)
		local spin = sc.dust(V(1, 0.4, -1), MOSSC, 0, 14, 2, 0.5)
		sc.every(function(t: number)
			sc.rate(spin, if t > 1.95 and t < 2.4 then 50 else 0)
		end)
		sc.on(0.2, function()
			sc.sfx("low", 0.3, 0.9, 1.2)
		end)
		sc.on(1.25, function()
			sc.sfx("suck", 0.4, 0.8, 0.6)
		end)
		sc.on(1.95, function()
			sc.sfx("riser", 0.45, 1.2, 0.5)
		end)
		sc.on(2.4, function()
			local p = V(car.x + 0.9, 1.2, car.z - 1.2)
			sc.debris(p, 10, { "MossClump" }, MOSSC, 22, 0.42, 0.8)
			sc.debris(p, 10, { "Leaf" }, C(120, 190, 60), 20, 0.7, 0.9)
			sc.dust(p, MOSSC, 40, 20, 4, 0.8)
			sc.ring(V(p.X, 0.1, p.Z), C(170, 220, 90), 2, 15, 0.45, 2)
			sc.shake(1.4)
			sc.sfx("boom", 0.4, 1.4, 0.6)
			sc.sfx("powered", 0.4, 1.1, 0.6)
		end)
		local out = sc.path({ { 2.44, 0.9, -1.2 }, { 2.6, 4.5, 1.5, 1.4 }, { 2.78, 6, -2 }, { 2.92, 3, -3.2 }, { 3.04, 0.8, -1 } })
		sc.drive(out, 2.44, 3.04, { bank = 0.03, drift = function(t: number)
			return sc.smooth(2.6, 2.75, t) * 0.8
		end })
		sc.home(3.04, 3.12, E.outCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(-4, 5, 24) }, { 1.7, V(2, 2.4, 15), E.inOutSine }, { 2.38, V(3, 2.2, 14) }, { 2.7, V(2, 4.2, 23), E.outCubic }, { 3.1, V(0, 3.6, 21), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(-3, 1, -2) }, { 1.7, V(0.8, 1.2, -1) }, { 2.38, V(0.8, 1.2, -1) }, { 2.7, V(2, 1.8, 0) }, { 3.1, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 52 }, { 1.7, 40 }, { 2.38, 37 }, { 2.7, 50 }, { 3.1, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Fungal Racer (Rare) : quatre champignons-trampolines de plus en plus hauts sortent en arc ; il
-- rebondit de l'un à l'autre, avec un salto arrière puis un tonneau, et le dernier le renvoie au
-- centre dans une grande vrille.
Z.fungal_racer = {
	ground = MOSSY,
	sky = DUSKV,
	needs = { "Trampoline", "Fern", "ShroomTuft" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		motes(sc, PINK, 12)
		local spec = { { 7.5, 1.5, 1.0 }, { 4.5, -7.5, 1.55 }, { -4.5, -8, 2.15 }, { -8.5, -0.5, 2.8 } }
		local caps = { C(240, 110, 160), C(250, 160, 60), C(120, 200, 230), C(170, 110, 240) }
		local stops = { V(0, 0, 0) }
		local hopT = { 0.62, 1.02, 1.45, 1.92, 2.42, 3.14 }
		local hopH = { 2.2, 3.0, 3.4, 3.4, 6.5 }
		local pads = {}
		for i, s in spec do
			local p = sc.prop("Trampoline")
			p:tint(caps[i], "cap")
			p:alpha(1)
			pads[i] = { p = p, cf = sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 1.1, 0), h = s[3], t0 = 0.12 + i * 0.1, hit = hopT[i + 1] }
			stops[i + 1] = V(s[1], 2.2 * s[3] + 0.05, s[2])
		end
		stops[6] = V(0, 0, 0)
		for i, s in { { -14, -10, "Fern", 1.6 }, { 13, -9, "Fern", 1.4 }, { 14, 3, "ShroomTuft", 1.5 }, { -1, -14, "ShroomTuft", 1.8 } } do
			local p = sc.prop(s[3])
			sc.grow(p, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 2.1, 0), s[4], 0.1 + i * 0.06, 0.35)
			sc.shrink(p, 3.2 + i * 0.03, 0.25)
		end
		local yaw, yaw0 = 0, 0
		sc.every(function(t: number, dt: number)
			for _, m in pads do
				local g = E.outBack(math.clamp((t - m.t0) / 0.32, 0, 1)) * (1 - sc.smooth(3.22, 3.5, t))
				if g <= 0.003 then
					m.p:alpha(1)
				else
					m.p:alpha(0)
					local q = -(sc.bounce(t, m.t0 + 0.32, 0.2, 24, 8) + sc.bounce(t, m.hit, 0.75, 20, 6))
					squash(m.p, m.cf, 1, q, g, 1.3, m.h)
				end
			end
			-- l'élan, puis les cinq bonds
			car.dy = -0.28 * sc.smooth(0.4, 0.58, t) * (1 - sc.smooth(0.6, 0.64, t))
			car.dpitch = 0.1 * sc.smooth(0.4, 0.58, t) * (1 - sc.smooth(0.6, 0.64, t))
			for i = 1, 5 do
				local t0, t1 = hopT[i], hopT[i + 1]
				if t >= t0 and t < t1 then
					local u = (t - t0) / (t1 - t0)
					local a, b = stops[i], stops[i + 1]
					local p = a:Lerp(b, u)
					car.x, car.z = p.X, p.Z
					car.y = p.Y + hopH[i] * 4 * u * (1 - u)
					if i < 5 then
						local target = sc.near(yaw, sc.heading(b.X - a.X, b.Z - a.Z))
						yaw += (target - yaw) * math.min(1, dt * 12)
						yaw0 = yaw
						car.yaw = yaw
						car.pitch = 0.4 * math.cos(u * math.pi) + (if i == 3 then TAU * E.inOutSine(u) else 0)
						car.roll = if i == 4 then TAU * E.inOutSine(u) else 0
					else -- le grand retour en vrille : un tour et demi de plus, cap ramené à zéro
						local yawEnd = math.floor(yaw0 / TAU + 0.5) * TAU + TAU
						car.yaw = sc.lerp(yaw0, yawEnd, E.inOutSine(u))
						car.pitch = 0.3 * math.cos(u * math.pi)
						car.roll = 0
					end
				end
			end
			if t >= hopT[6] then
				car.x, car.y, car.z, car.pitch, car.roll = 0, 0, 0, 0, 0
				car.yaw = math.floor(yaw0 / TAU + 0.5) * TAU + TAU
				car.dy = sc.bounce(t, hopT[6], 0.3, 20)
				car.dpitch = sc.bounce(t, hopT[6], 0.05, 16)
			end
		end)
		for _, m in pads do
			sc.on(m.t0, function()
				sc.dust(toScene(sc, m.cf.Position) + V(0, 0.3, 0), DIRTC, 8, 8, 2, 0.5)
				sc.sfx("tick", 0.3, 0.8 + m.h * 0.2, 0.25)
			end)
		end
		sc.on(0.62, function()
			sc.sfx("whoosh", 0.4, 1.3, 0.5)
			sc.dust(V(0, 0.3, 0), MOSSC, 10, 8, 2, 0.5)
		end)
		for i, m in pads do
			sc.on(m.hit, function()
				local top = stops[i + 1]
				sc.ring(V(top.X, top.Y + 0.1, top.Z), caps[i], 1.5, 7 + i, 0.4, 1.6)
				sc.sparks(top, caps[i]:Lerp(WHITE, 0.4), 24, 14 + i * 2, 0.5, 0.7, 14)
				sc.dust(top, caps[i]:Lerp(WHITE, 0.5), 8, 6, 1.8, 0.5)
				sc.sfx("zip", 0.4, 0.8 + i * 0.16, 0.35)
				sc.sfx("low", 0.3, 1.2 + i * 0.1, 0.4)
				sc.shake(0.4 + i * 0.2)
			end)
		end
		sc.on(2.42, function()
			sc.sfx("whoosh", 0.55, 0.9, 0.9)
			sc.sfx("shimmer", 0.35, 1.3, 0.8)
		end)
		sc.on(3.14, function()
			sc.dust(V(0, 0.3, 0), MOSSC, 26, 14, 3, 0.7)
			sc.ring(V(0, 0.1, 0), PINK, 2, 18, 0.5, 2.4)
			sc.sparks(V(0, 1, 0), GOLD, 30, 18, 0.5, 0.8)
			sc.shake(1.5)
			sc.sfx("boom", 0.4, 1.3, 0.6)
			sc.sfx("ding", 0.45, 1.3, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(2, 4.5, 22) }, { 1.45, V(3, 5.5, 23), E.inOutSine }, { 2.42, V(-3, 6, 24), E.inOutSine }, { 2.8, V(-2, 5, 24) }, { 3.2, V(0, 3, 19), E.inOutSine }, { 3.6, V(0, 3.6, 21), E.inOutSine }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.6, V(1, 2, -1) }, { 1.45, V(1, 3.2, -4) }, { 2.42, V(-4, 5.2, -3) }, { 2.8, V(-3, 8, -1) }, { 3.2, V(0, 1.6, 0) }, { 3.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.6, 50 }, { 1.45, 52 }, { 2.42, 54 }, { 3.2, 44 }, { 3.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Glowcap Coupe (Rare) : la nuit tombe et son toit s'allume en chapeau de champignon fluorescent. À
-- chaque battement, une onde de lumière part de lui et fait pousser un cercle de lumicapes de plus ;
-- au quatrième, tout le sous-bois change de couleur et la porte en lévitation le temps d'un tour.
Z.glowcap_coupe = {
	ground = MOSSY,
	sky = NIGHT,
	needs = { "CapDome", "GlowCap" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		nightMood(sc)
		local L, W, H = carSize(sc)
		local beats = { 0.9, 1.4, 1.85, 2.5 }
		local hues = { TEAL, C(70, 170, 255), PINK, GOLD }
		local dome = sc.prop("CapDome")
		dome:alpha(1)
		local caps = {}
		for ring, spec in { { 5.6, 7 }, { 9.2, 10 }, { 12.8, 13 } } do
			for i = 1, spec[2] do
				local deg = (i + ring * 0.37) * 360 / spec[2]
				local x, z = polar(spec[1], deg)
				z *= 0.8
				if z < 3.2 then
					local p = sc.prop("GlowCap")
					p:alpha(1)
					table.insert(caps, { p = p, cf = sc.cf(x, 0, z) * CFrame.Angles(0, deg, 0), s = 0.8 + ((i * 0.618) % 1) * 0.7, r = spec[1], born = beats[ring] + spec[1] / 26, ring = ring })
				end
			end
		end
		local glow = sc.light(V(0, 4, 0), TEAL, 26, 0)
		local function beat(t: number): (number, number) -- force du battement en cours et son rang
			local f, n = 0, 0
			for i, bt in beats do
				if t >= bt then
					f, n = math.exp(-(t - bt) * 5), i
				end
			end
			return f, n
		end
		sc.every(function(t: number)
			local f, n = beat(t)
			local col = if n > 0 then hues[n] else hues[1]
			local base = carCF(sc)
			local g = E.outBack(math.clamp((t - 0.3) / 0.4, 0, 1)) * (1 - sc.smooth(3.32, 3.52, t))
			if g <= 0.003 then
				dome:alpha(1)
			else
				dome:alpha(0.12)
				dome:tint(col:Lerp(WHITE, 0.1 + 0.35 * f), "cap")
				dome:place(base * CFrame.new(0, H * 0.8, L * 0.04), V(W * 0.66 * (1 + 0.16 * f), (0.9 + 0.5 * f) * g, L * 0.36 * (1 + 0.16 * f)) * g)
			end
			glow.Parent.CFrame = base * CFrame.new(0, H + 2, 0)
			glow.Color = col
			glow.Brightness = (0.5 + 1.6 * f) * g
			for _, c in caps do
				local gg = E.outBack(math.clamp((t - c.born) / 0.3, 0, 1)) * (1 - sc.smooth(3.15 + (3 - c.ring) * 0.08, 3.4 + (3 - c.ring) * 0.08, t))
				if gg <= 0.003 then
					c.p:alpha(1)
				else
					-- l'éclat de chaque onde arrive avec son retard
					local flare, hue = 0, hues[c.ring]
					for i, bt in beats do
						local u = t - bt - c.r / 26
						if u >= 0 then
							flare, hue = math.exp(-u * 5), hues[i]
						end
					end
					c.p:alpha(0)
					c.p:tint(hue:Lerp(WHITE, 0.3 * flare), "cap")
					c.p:place(c.cf, c.s * gg * (1 + 0.28 * flare))
				end
			end
			-- la voiture : se tasse à chaque battement ; au quatrième, lévitation et tour complet
			local lift = sc.smooth(2.5, 2.85, t) * (1 - sc.smooth(3.25, 3.5, t))
			car.dy = -0.16 * f * (1 - lift) + 1.5 * lift + math.sin(t * 6) * 0.08 * lift + sc.bounce(t, 3.5, 0.18, 20)
			local k = math.clamp((t - 2.5) / 0.95, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutSine(k) else 0
			car.droll = math.sin(t * 4) * 0.04 * lift
		end)
		for i, bt in beats do
			sc.on(bt, function()
				sc.ring(V(car.x, 0.1, car.z), hues[i], 2, 20 + i * 4, 0.6 + i * 0.05, 1.6 + i * 0.4)
				sc.sfx("chime", 0.4 + i * 0.05, 0.8 + i * 0.15, 0.9)
				sc.sfx("sub", 0.3, 1.2, 0.4)
				if i == 4 then
					sc.flash(GOLD, 0.25, 0.3)
					sc.sfx("shimmer", 0.5, 1, 1.4)
					sc.sparks(V(0, 3, 0), GOLD, 50, 16, 0.5, 1.2, -3)
					sc.shake(0.9)
				end
			end)
		end
		sc.on(0.3, function()
			sc.sfx("powered", 0.3, 1.5, 0.5)
		end)
		local cruise = sc.path({ { 0.5, 0, 0 }, { 0.85, 3.2, 1.6 }, { 1.2, 4.2, -1.6 }, { 1.55, 0.8, -3.6 }, { 1.9, -3.2, -1.6 }, { 2.15, -2.2, 1 }, { 2.36, 0, 0 } })
		sc.drive(cruise, 0.5, 2.36, { bank = 0.02 })
		sc.home(2.36, 2.5)
		sc.on(3.5, function()
			sc.dust(V(0, 0.3, 0), C(120, 150, 130), 10, 8, 2, 0.5)
			sc.sfx("low", 0.3, 1.3, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 6, 25) }, { 1.85, V(4, 7.5, 27), E.inOutSine }, { 2.5, V(0, 3, 20), E.inOutSine }, { 3.2, V(-3, 3.4, 22) }, { 3.6, V(0, 3.6, 21), E.inOutSine }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 1.2, -1) }, { 1.85, V(0, 1, -1) }, { 2.5, V(0, 2, 0) }, { 3.2, V(0, 3, 0) }, { 3.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 54 }, { 1.85, 56 }, { 2.5, 46 }, { 3.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Spore Rover (Rare) : douze spores de toutes les couleurs se mettent en orbite autour de lui et le
-- suivent dans son huit ; elles éclatent l'une après l'autre en bouffées qui le bousculent, et les
-- trois dernières ensemble le font décoller dans un nuage de paillettes.
Z.spore_rover = {
	ground = MOSSY,
	sky = DUSKV,
	needs = { "Spore", "SporeBurst", "ShroomTuft" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local cols = { VIOLET, PINK, TEAL, LIME, GOLD, C(90, 150, 255) }
		for i, s in { { -13, -9, 1.8 }, { 12, -10, 1.5 }, { 15, 1, 1.2 }, { -16, 2, 1.3 } } do
			local p = sc.prop("ShroomTuft")
			sc.grow(p, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 2, 0), s[3], 0.1 + i * 0.06, 0.35)
			sc.shrink(p, 3.2 + i * 0.03, 0.25)
		end
		local N = 12
		local spores = {}
		for i = 1, N do
			local p = sc.prop("Spore")
			local col = cols[(i - 1) % #cols + 1]
			p:tint(col)
			p:alpha(1)
			local burst = sc.prop("SporeBurst")
			burst:tint(col)
			burst:alpha(1)
			spores[i] = {
				p = p, burst = burst, col = col,
				r = 3.4 + (i % 3) * 0.8, h = 1.4 + ((i * 0.618) % 1) * 2.6, w = 2.2 + (i % 4) * 0.5, ph = i * TAU / N, tilt = 0.35 * math.sin(i * 1.9),
				born = 0.15 + i * 0.05, pop = if i > 9 then 2.62 else 1.45 + (i - 1) * 0.118, at = V(0, 0, 0), dir = V(0, 0, 0),
			}
		end
		sc.every(function(t: number)
			local centre = sc.pos(car.x, car.y, car.z)
			local pushX, pushZ, tilt = 0, 0, 0
			for _, s in spores do
				if t < s.pop then
					local a = s.ph + t * s.w
					local swell = sc.smooth(s.pop - 0.22, s.pop, t)
					local off = V(math.cos(a) * s.r, s.h + math.sin(a * 1.3 + s.ph) * 0.5 + math.sin(a) * s.r * s.tilt, math.sin(a) * s.r * 0.85)
					s.at = centre + off
					s.dir = V(-off.X, 0, -off.Z).Unit
					local g = E.outBack(math.clamp((t - s.born) / 0.3, 0, 1))
					if g <= 0.003 then
						s.p:alpha(1)
					else
						s.p:alpha(0)
						s.p:place(CFrame.new(s.at) * CFrame.Angles(t * 2 + s.ph, t * 3, 0), (2.1 + 1.5 * swell + 0.2 * math.sin(t * 30) * swell) * g)
					end
				else
					s.p:alpha(1)
					local u = (t - s.pop) / 0.38
					if u < 1 then
						s.burst:alpha(u ^ 1.5)
						s.burst:place(CFrame.new(s.at) * CFrame.Angles(u * 2, s.ph, u), 1.2 + 3.2 * E.outCubic(u))
					else
						s.burst:alpha(1)
					end
					-- chaque éclat pousse la voiture à l'opposé
					local j = -sc.bounce(t, s.pop, 0.55, 17, 7)
					pushX += s.dir.X * j
					pushZ += s.dir.Z * j
					tilt += j * s.dir.X
				end
			end
			car.dx, car.dz = pushX, pushZ
			car.droll = math.clamp(tilt * 0.22, -0.3, 0.3)
			car.dy = sc.hop(t, 2.62, 0.52, 2.8) + sc.bounce(t, 3.14, 0.25, 20)
			local k = math.clamp((t - 2.62) / 0.52, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutSine(k) else 0
		end)
		for i, s in spores do
			sc.on(s.pop, function()
				local p = toScene(sc, s.at)
				sc.dust(p, s.col, 10, 9, 2.4, 0.7)
				sc.sparks(p, s.col:Lerp(WHITE, 0.4), 16, 16, 0.45, 0.7, 10)
				if i <= 9 then
					sc.sfx("tick", 0.4, 0.8 + i * 0.09, 0.25)
					sc.sfx("zip", 0.2, 1 + i * 0.07, 0.2)
					sc.shake(0.35)
				end
			end)
		end
		sc.on(0.2, function()
			sc.sfx("shimmer", 0.35, 1.1, 1.2)
		end)
		sc.on(2.62, function()
			sc.ring(V(car.x, 0.1, car.z), PINK, 2, 24, 0.6, 2.6)
			sc.ring(V(car.x, 0.1, car.z), TEAL, 2, 16, 0.6, 2, 0.08)
			sc.flash(C(255, 190, 240), 0.3, 0.25)
			sc.shake(1.8)
			sc.sfx("boom", 0.45, 1.3, 0.7)
			sc.sfx("sparkle", 0.5, 1, 1.2)
			local rain = sc.sparks(V(0, 11, 0), WHITE, 0, 6, 0.5, 1.4, 16)
			rain.Parent.Size = V(22, 0.5, 14)
			rain.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, PINK), ColorSequenceKeypoint.new(0.5, GOLD), ColorSequenceKeypoint.new(1, TEAL) })
			sc.emit(rain, 90)
		end)
		sc.on(3.14, function()
			sc.dust(V(0, 0.3, 0), C(200, 170, 220), 14, 10, 2.6, 0.6)
			sc.sfx("low", 0.3, 1.3, 0.4)
		end)
		local eight = sc.path({ { 0.4, 0, 0 }, { 0.65, 4.5, 2 }, { 0.85, 6, -0.5 }, { 1.05, 3.5, -3 }, { 1.3, 0, 0 }, { 1.5, -3.5, 2.8 }, { 1.7, -6, 0.3 }, { 1.9, -3.8, -2.8 }, { 2.12, 0, 0 } })
		sc.drive(eight, 0.4, 2.12, { bank = 0.03 })
		sc.home(2.12, 2.4)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 4.6, 21) }, { 1.6, V(-4, 4, 20), E.inOutSine }, { 2.55, V(3, 3, 18), E.inOutSine }, { 2.9, V(2, 4, 22), E.outCubic }, { 3.4, V(0, 3.6, 21), E.inOutSine }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 2, 0) }, { 2.55, V(0, 2, 0) }, { 2.9, V(0, 3.6, 0) }, { 3.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 54 }, { 2.55, 46 }, { 2.9, 54 }, { 3.4, 42 } },
			0.5
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Emerald Striker (Épique) : huit racines crèvent le sol autour de lui, se recourbent et se referment
-- en dôme ; trois spores géantes s'écrasent dessus sans le toucher, puis la cage s'ouvre en corolle et
-- il en sort d'un trait avant qu'elle ne rentre sous terre.
Z.emerald_striker = {
	ground = LOAM,
	sky = TOXIC,
	needs = { "Root", "RootSpike", "Spore", "SporeBurst", "Leaf" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local EMER = C(40, 220, 110)
		local roots = {}
		for k = 1, 8 do
			local x, z = polar(6.7, 22.5 + (k - 1) * 45)
			local p = sc.prop("Root")
			p:alpha(1)
			roots[k] = { p = p, cf = CFrame.lookAt(sc.pos(x, 0, z), sc.pos(0, 0, 0)), x = x, z = z, t0 = 0.35 + ((k * 5) % 8) * 0.07 }
		end
		for i = 1, 6 do
			local x, z = polar(11 + (i % 2) * 2.5, 200 + i * 28)
			local sp = sc.prop("RootSpike")
			sc.grow(sp, sc.cf(x, 0, z) * CFrame.Angles(0, i * 1.9, 0), 1.2 + (i % 3) * 0.4, 0.5 + i * 0.08, 0.3)
			sc.shrink(sp, 3.7 + i * 0.03, 0.25)
		end
		local open = E.track({ { 0.3, 0.55 }, { 1.2, 0.5 }, { 1.5, 0, E.inOutCubic }, { 3.0, 0 }, { 3.32, 1.05, E.outBack }, { 4.1, 1.15 } })
		local hits = { { 1.95, -1.6, 1 }, { 2.25, 1.8, -1 }, { 2.55, 0, 0.6 } }
		local bombs = {}
		for i, h in hits do
			local b = sc.prop("Spore")
			b:tint(VIOLET)
			b:alpha(1)
			local burst = sc.prop("SporeBurst")
			burst:tint(VIOLET)
			burst:alpha(1)
			bombs[i] = { p = b, burst = burst }
		end
		local glow = sc.light(V(0, 4, 0), EMER, 22, 0)
		local shield = E.track({ { 1.4, 0 }, { 1.6, 1 }, { 2.9, 1 }, { 3.2, 0 } })
		sc.every(function(t: number)
			local jolt = 0
			for _, h in hits do
				jolt += -sc.bounce(t, h[1], 1, 30, 9)
			end
			for _, r in roots do
				local g = E.outBack(math.clamp((t - r.t0) / 0.45, 0, 1)) * (1 - E.inCubic(math.clamp((t - 3.62) / 0.38, 0, 1)))
				if g <= 0.003 then
					r.p:alpha(1)
				else
					r.p:alpha(0)
					r.p:place(r.cf * CFrame.Angles(open(t) + 0.03 * jolt, 0, 0), 1.06 * g)
					r.p:tint(C(60, 150, 40):Lerp(C(170, 255, 120), math.clamp(0.25 + 0.5 * shield(t) * (0.6 + 0.4 * math.sin(t * 8)) + math.abs(jolt), 0, 1)), "leaf")
				end
			end
			for i, h in hits do
				local b = bombs[i]
				local k = (t - (h[1] - 0.55)) / 0.55
				if k > 0 and k < 1 then
					b.p:alpha(0)
					b.p:place(sc.cf(h[2] + 12 * (1 - k) * (if i % 2 == 0 then 1 else -1), 8.4 + 28 * (1 - k), h[3] - 8 * (1 - k)) * CFrame.Angles(t * 5, t * 3, 0), 4.5)
				else
					b.p:alpha(1)
				end
				local u = (t - h[1]) / 0.45
				if u > 0 and u < 1 then
					b.burst:alpha(u ^ 1.5)
					b.burst:place(sc.cf(h[2], 8.6, h[3]) * CFrame.Angles(u, i, u * 2), 2 + 5 * E.outCubic(u))
				else
					b.burst:alpha(1)
				end
			end
			glow.Brightness = (0.9 * shield(t) + 1.6 * math.abs(jolt)) * (1 - sc.smooth(3.0, 3.3, t))
			-- la voiture : sursaute, regarde à gauche et à droite, se tasse sous les chocs, puis klaxonne
			car.dyaw = math.sin((t - 0.4) * 11) * 0.3 * sc.smooth(0.4, 0.55, t) * (1 - sc.smooth(1.0, 1.3, t))
			car.dy = sc.hop(t, 0.36, 0.22, 0.8) - 0.22 * math.max(0, jolt) + sc.hop(t, 2.82, 0.22, 0.6)
			car.droll = 0.03 * jolt
		end)
		sc.on(0.3, function()
			sc.sfx("sub", 0.5, 0.9, 1.2)
			sc.shake(1.2)
		end)
		for _, r in roots do
			sc.on(r.t0, function()
				sc.dust(V(r.x, 0.4, r.z), DIRTC, 12, 10, 2.6, 0.7)
				sc.debris(V(r.x, 0.6, r.z), 2, { "Leaf" }, C(120, 200, 70), 16, 0.6, 0.7)
				sc.sfx("clack", 0.3, 0.6 + (r.t0 - 0.35) * 0.8, 0.3)
			end)
		end
		sc.on(1.5, function()
			sc.sfx("clack", 0.7, 0.5, 0.5)
			sc.sfx("chime", 0.4, 0.8, 0.8)
			sc.ring(V(0, 0.1, 0), EMER, 3, 14, 0.5, 2)
			sc.sparks(V(0, 7.8, 0), C(170, 255, 120), 30, 12, 0.5, 0.7, 12)
			sc.shake(1)
		end)
		for i, h in hits do
			sc.on(h[1], function()
				local p = V(h[2], 8.4, h[3])
				sc.dust(p, VIOLET, 26, 16, 4, 0.8)
				sc.sparks(p, PINK, 30, 26, 0.5, 0.8, 30)
				sc.sparks(p, C(170, 255, 120), 20, 18, 0.5, 0.6, 20)
				sc.ring(V(h[2], 8.6, h[3]), EMER, 2, 12, 0.4, 2)
				sc.flash(C(160, 255, 170), 0.22, 0.18)
				sc.shake(1.7)
				sc.sfx("boom", 0.5, 0.9 + i * 0.1, 0.7)
			end)
		end
		sc.on(2.82, function()
			local l = sc.light(V(car.x + 2, 1.5, car.z + 2.5), C(255, 244, 210), 14, 3)
			sc.tw(l, 0.3, { Brightness = 0 })
			sc.sfx("ding", 0.5, 1.4, 0.5)
		end)
		sc.on(3.0, function()
			sc.sfx("whoosh", 0.6, 0.8, 0.8)
			sc.sfx("powered", 0.4, 1, 0.7)
			sc.ring(V(0, 0.2, 0), EMER, 3, 26, 0.6, 3)
			sc.debris(V(0, 7, 0), 12, { "Leaf" }, C(120, 220, 80), 22, 0.8, 1.0)
		end)
		local exit = sc.path({ { 3.08, 0, 0 }, { 3.32, 1.5, 6.5 }, { 3.55, 7, 9.5 }, { 3.8, 10.5, 3.5 }, { 4.0, 8, -2.5 }, { 4.2, 3, -1.5 }, { 4.34, 0, 0 } })
		sc.drive(exit, 3.08, 4.34, { bank = 0.035, drift = function(t: number)
			return sc.smooth(3.5, 3.7, t) * (1 - sc.smooth(4.05, 4.3, t)) * 1.0
		end })
		sc.home(4.34, 4.48, E.outCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 3.6, 26) }, { 1.5, V(-4, 3, 24), E.inOutSine }, { 2.6, V(4, 5, 28), E.inOutSine }, { 3.3, V(2, 4.5, 29), E.inOutSine }, { 4.3, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 3, 0) }, { 1.5, V(0, 3.6, 0) }, { 2.6, V(0, 4.6, 0) }, { 3.3, V(1, 2.6, 3) }, { 4.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 54 }, { 1.5, 50 }, { 2.6, 56 }, { 3.3, 54 }, { 4.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Spore Stinger (Épique) : une plante carnivore géante sort de terre dans son dos, ouvre grand la
-- gueule, aspire, puis lui crache un nuage de spores violettes qui le propulse. Il fait demi-tour et
-- tourne autour d'elle ; elle claque deux fois dans le vide, se tord en le suivant et s'effondre, étourdie.
Z.spore_stinger = {
	ground = LOAM,
	sky = DUSKV,
	needs = { "Flytrap", "FlytrapJaw", "Spore", "SmokeCloud", "Fern" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local S, JS = 1.3, 1.45
		local BX, BZ = -1.5, -8.5
		local stalk, lower, upper = sc.prop("Flytrap"), sc.prop("FlytrapJaw"), sc.prop("FlytrapJaw")
		for i, s in { { -13, -8, 1.6 }, { 11, -10, 1.5 }, { 15, 0, 1.2 } } do
			local p = sc.prop("Fern")
			sc.grow(p, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 2, 0), s[3], 0.1 + i * 0.06, 0.35)
			sc.shrink(p, 4.0 + i * 0.03, 0.25)
		end
		local depth = E.track({ { 0.3, 13 }, { 0.95, 0, E.outBack }, { 3.95, 0 }, { 4.35, 14, E.inCubic } })
		local jaw = E.track({
			{ 1.1, 0.06 }, { 1.4, 0.8, E.outBack }, { 1.85, 0.9 }, { 1.92, 1.0 }, { 2.3, 0.15, E.inOutSine }, { 2.95, 0.7, E.outCubic },
			{ 3.08, 0, E.inCubic }, { 3.3, 0.7, E.outCubic }, { 3.43, 0, E.inCubic }, { 3.7, 0.35 }, { 3.95, 0.5 },
		})
		local nod = E.track({ { 0.9, -0.5 }, { 1.4, 0.25 }, { 1.85, 0.4 }, { 1.95, -0.75, E.outCubic }, { 2.4, -0.4 }, { 3.0, -0.6 }, { 3.7, -0.5 }, { 3.95, -1.0 } })
		local lean = E.track({ { 0.9, 0 }, { 1.85, 0.12 }, { 1.95, -0.2, E.outCubic }, { 2.5, -0.1 }, { 3.7, -0.1 }, { 3.95, -0.25 } })
		local clouds = {}
		for i = 1, 3 do
			local c = sc.prop("SmokeCloud")
			c:tint(VIOLET:Lerp(PINK, (i - 1) * 0.25))
			c:alpha(1)
			clouds[i] = c
		end
		local coat = sc.ghost(VIOLET, Enum.Material.Neon, 1)
		local headYaw = 0
		local mouth = V(0, 10, -5)
		local blown = E.track({ { 1.3, 0 }, { 1.85, -1.6 }, { 1.92, -1.5 }, { 2.1, 3.4, E.outCubic }, { 2.5, 2.0, E.inOutSine } })
		sc.every(function(t: number, dt: number)
			-- la plante : sa tête suit la voiture jusqu'à se vriller
			local dx, dz = car.x + car.dx - BX, car.z + car.dz - BZ
			local want = if t < 2.4 then 0 elseif t < 3.75 then sc.near(headYaw, math.atan2(dx, dz)) else headYaw + math.sin(t * 9) * 0.6
			headYaw += (want - headYaw) * math.min(1, dt * 9)
			local base = sc.cf(BX, -depth(t), BZ) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(lean(t), headYaw * 0.35, 0)
			local head = base * CFrame.new(0, 6.2 * S, -1.6 * S) * CFrame.Angles(0, headYaw * 0.65, 0) * CFrame.Angles(nod(t), 0, 0)
			local a = jaw(t)
			if depth(t) > 12.9 then
				stalk:alpha(1)
				lower:alpha(1)
				upper:alpha(1)
			else
				stalk:alpha(0)
				lower:alpha(0)
				upper:alpha(0)
				stalk:place(base, S)
				lower:place(head * CFrame.Angles(-a * 0.55, 0, 0), JS)
				upper:place(head * CFrame.Angles(a * 0.8, 0, 0) * CFrame.Angles(0, 0, math.pi), JS)
			end
			mouth = toScene(sc, (head * CFrame.new(0, 0, -2.6 * JS)).Position)
			-- le nuage craché
			for i, c in clouds do
				local u = (t - 1.92 - (i - 1) * 0.06) / 0.85
				if u > 0 and u < 1 then
					local from = V(BX, 7.4, BZ + 6)
					local to = V(-3 + i * 3, 2.4 + i, 6 + i * 2)
					c:alpha(0.15 + 0.85 * u ^ 2)
					c:place(sc.cf(0, 0, 0) * CFrame.new(from:Lerp(to, E.outCubic(u))) * CFrame.Angles(u * 2, i, u), 0.5 + 2.1 * E.outCubic(u))
				else
					c:alpha(1)
				end
			end
			-- la voiture : aspirée en arrière, soufflée en avant, teintée de violet
			if t < 2.52 then
				car.dz = blown(t) * 0.85
				car.dx = blown(t) * 0.25
			end
			car.dpitch = -0.14 * sc.smooth(1.35, 1.8, t) * (1 - sc.smooth(1.9, 1.96, t)) + 0.1 * sc.hop(t, 1.92, 0.4, 1)
			car.droll = math.sin(t * 40) * 0.03 * sc.smooth(1.35, 1.85, t) * (1 - sc.smooth(1.9, 2.0, t)) + sc.bounce(t, 1.96, 0.12, 16, 5)
			car.dyaw = math.sin(t * 5) * 0.2 * sc.smooth(0.5, 0.8, t) * (1 - sc.smooth(1.2, 1.4, t))
			car.dy = sc.hop(t, 1.94, 0.3, 0.9) + sc.hop(t, 3.08, 0.2, 0.5) + sc.hop(t, 3.43, 0.2, 0.5)
			sc.poseGhost(coat, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.dpitch, car.droll)
			sc.ghostAlpha(coat, 1 - 0.55 * sc.smooth(1.95, 2.1, t) * (1 - sc.smooth(2.4, 3.0, t)))
		end)
		local suck = sc.sparks(V(0, 2, 2), C(220, 200, 255), 0, 16, 0.4, 0.5, -20)
		sc.every(function(t: number)
			sc.rate(suck, if t > 1.35 and t < 1.88 then 60 else 0)
		end)
		sc.on(0.3, function()
			sc.sfx("sub", 0.5, 0.8, 1.2)
			sc.dust(V(BX, 0.5, BZ), DIRTC, 40, 14, 4, 0.9)
			sc.shake(1.4)
		end)
		sc.on(1.35, function()
			sc.sfx("suck", 0.6, 0.8, 0.6)
		end)
		sc.on(1.92, function()
			sc.debris(mouth, 9, { "Spore" }, nil, 26, 1.0, 1.0)
			sc.dust(mouth, VIOLET, 50, 26, 4.5, 1.0)
			sc.sparks(mouth, PINK, 50, 30, 0.6, 0.9, 12)
			sc.flash(C(200, 150, 255), 0.3, 0.2)
			sc.shake(2)
			sc.sfx("bighit", 0.5, 0.9, 0.8)
			sc.sfx("whoosh", 0.7, 0.7, 0.9)
		end)
		sc.on(2.1, function()
			sc.dust(V(1, 1.2, 3), VIOLET, 30, 12, 4, 1.0)
		end)
		for _, ct in { 3.08, 3.43 } do
			sc.on(ct, function()
				sc.sfx("clack", 0.7, 0.6, 0.35)
				sc.sparks(mouth, WHITE, 14, 14, 0.4, 0.4, 20)
				sc.shake(0.9)
			end)
		end
		sc.on(3.75, function()
			sc.sfx("zip", 0.4, 0.6, 0.6)
			sc.sparks(mouth + V(0, 1.5, 0), GOLD, 18, 8, 0.5, 0.9, -4)
		end)
		sc.on(4.0, function()
			sc.dust(V(BX, 0.5, BZ), DIRTC, 30, 12, 4, 0.8)
			sc.sfx("low", 0.4, 0.8, 0.8)
		end)
		local circle = sc.path({ { 2.52, 0.5, 1.7 }, { 2.78, 5.5, 1 }, { 3.02, 7.5, -5.5 }, { 3.28, 2.5, -13.5 }, { 3.52, -6.5, -12 }, { 3.78, -9, -4.5 }, { 4.02, -4.5, 0.8 }, { 4.2, 0, 0 } })
		sc.drive(circle, 2.52, 4.2, { bank = 0.035, drift = function(t: number)
			return sc.smooth(2.7, 2.9, t) * (1 - sc.smooth(3.9, 4.15, t)) * 0.7
		end })
		sc.home(4.2, 4.4, E.outCubic)
		sc.on(2.52, function()
			sc.sfx("powered", 0.4, 1.1, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(3, 3, 23) }, { 1.85, V(4, 2.6, 21), E.inOutSine }, { 2.3, V(2, 4, 25), E.outCubic }, { 3.3, V(-2, 6.5, 27), E.inOutSine }, { 4.2, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(-1, 3.6, -4) }, { 1.85, V(-1, 4, -4) }, { 2.3, V(0, 3, -1) }, { 3.3, V(-1, 3, -6) }, { 4.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 54 }, { 1.85, 52 }, { 2.3, 56 }, { 3.3, 54 }, { 4.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Toxic Viper (Épique) : un serpent de lianes sort de terre, ondule jusqu'à lui et s'enroule trois
-- fois autour de sa carrosserie en le soulevant ; il se dresse au-dessus du capot, siffle, puis plonge
-- et file vers son trou en laissant derrière lui une traînée de flaques de poison.
Z.toxic_viper = {
	ground = LOAM,
	sky = TOXIC,
	needs = { "VineSeg", "ViperHead", "LavaPool", "Clod_1", "Leaf" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local L, W, H = carSize(sc)
		local base0 = sc.cf(0, 0, 0):ToObjectSpace(carCF(sc))
		local nose, side = base0.LookVector, base0.RightVector
		local holeA, holeB = V(-11.5, 0.45, -6), V(13, 0.45, -7)
		-- le trajet de la tête : approche en S, trois spires, cabrage, plongeon, fuite
		local pts: { Vector3 } = {}
		local rw, rh, cy = W / 2 + 0.55, H / 2 + 0.55, H / 2 + 0.15
		local function helix(f: number): Vector3
			local u = sc.lerp(-L / 2 + 0.2, L / 2 - 1.0, f)
			local phi = math.pi + f * 3 * TAU
			local p = nose * u + side * (rw * math.cos(phi)) + V(0, cy + rh * math.sin(phi), 0)
			return V(p.X, math.max(0.4, p.Y), p.Z)
		end
		local start = helix(0)
		local perp = V(-(start.Z - holeA.Z), 0, start.X - holeA.X).Unit
		for i = 0, 20 do
			local f = i / 20
			table.insert(pts, holeA:Lerp(start, f) + perp * math.sin(f * TAU * 1.5) * 1.7 * (1 - f) + V(0, -1.6 * (1 - sc.smooth(0, 0.12, f)), 0))
		end
		for i = 1, 72 do
			table.insert(pts, helix(i / 72))
		end
		local coilEnd = #pts
		local top = nose * (L / 2 - 0.3) + V(0, H + 2.6, 0) + side * 0.6
		for i = 1, 8 do
			local f = i / 8
			table.insert(pts, pts[coilEnd]:Lerp(top, E.outCubic(f)) + V(0, math.sin(f * math.pi) * 0.6, 0))
		end
		local reared = #pts
		local land = nose * (L / 2 + 3.5) + V(0, 0.45, 0)
		for i = 1, 8 do
			local f = i / 8
			table.insert(pts, top:Lerp(land, f) + V(0, math.sin(f * math.pi) * 1.4, 0))
		end
		local landed = #pts
		local perp2 = V(-(holeB.Z - land.Z), 0, holeB.X - land.X).Unit
		for i = 1, 22 do
			local f = i / 22
			table.insert(pts, land:Lerp(holeB, f) + perp2 * math.sin(f * TAU * 1.5) * 1.8 * (1 - f) + V(0, -1.8 * sc.smooth(0.9, 1, f), 0))
		end
		local dist = { 0 }
		for i = 2, #pts do
			dist[i] = dist[i - 1] + (pts[i] - pts[i - 1]).Magnitude
		end
		local total = dist[#pts]
		local function at(d: number): Vector3
			if d <= 0 then
				return pts[1]
			elseif d >= total then
				return pts[#pts]
			end
			local lo, hi = 1, #pts
			while hi - lo > 1 do
				local mid = (lo + hi) // 2
				if dist[mid] <= d then
					lo = mid
				else
					hi = mid
				end
			end
			return pts[lo]:Lerp(pts[hi], (d - dist[lo]) / math.max(1e-4, dist[hi] - dist[lo]))
		end
		local NSEG, GAP = 24, 0.98
		local headD = E.track({ { 0.35, 0 }, { 0.95, dist[21], E.inOutSine }, { 2.15, dist[coilEnd] }, { 2.4, dist[reared], E.outCubic }, { 2.92, dist[reared] }, { 3.2, dist[landed], E.inCubic }, { 4.0, total + NSEG * GAP + 2 } })
		local head = sc.prop("ViperHead")
		head:alpha(1)
		local segs = {}
		for i = 1, NSEG do
			local p = sc.prop("VineSeg")
			p:alpha(1)
			segs[i] = p
		end
		local O = sc.cf(0, 0, 0)
		-- les flaques de poison sur le chemin de fuite
		local pools = {}
		for i = 1, 7 do
			local d = dist[landed] + (total - dist[landed]) * (i - 0.5) / 7.6
			local p = sc.prop("LavaPool")
			p:tint(C(96, 190, 20))
			p:alpha(1)
			local q = at(d)
			pools[i] = { p = p, d = d, cf = sc.cf(q.X, 0.04, q.Z) * CFrame.Angles(0, i * 1.3, 0), r = 1.5 + (i % 3) * 0.5, on = false, t0 = 9 }
		end
		sc.every(function(t: number)
			local d = headD(t)
			local sway = sc.smooth(2.35, 2.5, t) * (1 - sc.smooth(2.85, 2.95, t))
			if d <= 0.05 or d >= total then
				head:alpha(1)
			else
				local p = at(d) + side * math.sin(t * 6) * 0.7 * sway
				local ahead = at(d + 0.6) + side * math.sin(t * 6 + 0.4) * 0.7 * sway + (if sway > 0.5 then nose * 0.6 - V(0, 0.5, 0) else V(0, 0, 0))
				head:alpha(0)
				head:place(O * CFrame.lookAt(p, if (ahead - p).Magnitude > 0.01 then ahead else p + nose), 1.15 + 0.12 * sway)
			end
			for i, s in segs do
				local di = d - 1.0 - (i - 1) * GAP
				if di <= 0.05 or di >= total then
					s:alpha(1)
				else
					local p, q = at(di), at(di + 0.5)
					local thin = 1 - 0.55 * (i / NSEG) ^ 2
					s:alpha(0)
					s:place(O * CFrame.lookAt(p, q) * CFrame.Angles(0, 0, i * 0.9), V(1.12 * thin, 1.12 * thin, 1.05))
				end
			end
			local tail = d - 1.0 - NSEG * GAP
			for _, pl in pools do
				if not pl.on and tail > pl.d - 4 and t > 3.2 then
					pl.on, pl.t0 = true, t
				end
				if pl.on then
					local g = E.outBack(math.clamp((t - pl.t0) / 0.3, 0, 1)) * (1 - sc.smooth(4.05, 4.38, t))
					pl.p:alpha(if g <= 0.003 then 1 else 0)
					pl.p:place(pl.cf, V(pl.r * g, 1, pl.r * g))
				end
			end
			-- la voiture : soulevée et serrée, puis relâchée ; elle s'ébroue en vrille
			local grip = sc.smooth(1.5, 2.15, t) * (1 - sc.smooth(3.0, 3.25, t))
			car.dy = 0.5 * grip + sc.bounce(t, 3.25, 0.22, 20) + sc.hop(t, 3.6, 0.5, 1.8) + sc.bounce(t, 4.1, 0.16, 20)
			car.droll = math.sin(t * 44) * 0.03 * grip + math.sin(t * 3) * 0.05 * grip
			car.dpitch = 0.04 * grip
			local k = math.clamp((t - 3.6) / 0.5, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutSine(k) else 0
		end)
		local drip = sc.sparks(V(0, 1, 0), C(150, 240, 40), 0, 5, 0.4, 0.7, 30)
		sc.every(function(t: number)
			local d = headD(t)
			local p = at(math.clamp(d, 0, total))
			drip.Parent.CFrame = sc.cf(p.X, p.Y, p.Z)
			sc.rate(drip, if t > 0.5 and t < 3.9 and d < total then 26 else 0)
		end)
		sc.on(0.35, function()
			sc.dust(V(holeA.X, 0.4, holeA.Z), DIRTC, 30, 12, 3, 0.8)
			sc.debris(V(holeA.X, 0.6, holeA.Z), 6, { "Clod_1" }, nil, 18, 0.6, 0.9)
			sc.sfx("sub", 0.4, 1, 0.8)
			sc.shake(0.9)
		end)
		sc.on(0.5, function()
			sc.sfx("zip", 0.35, 0.5, 1.2)
		end)
		sc.on(1.5, function()
			sc.sfx("riser", 0.4, 0.8, 0.8)
		end)
		sc.on(2.4, function()
			sc.sfx("suck", 0.6, 1.4, 0.5)
			sc.sparks(top, C(170, 255, 60), 24, 10, 0.5, 0.6, 10)
		end)
		sc.on(2.7, function()
			local l = sc.light(V(car.x + 2, 1.5, car.z + 2.5), C(255, 244, 210), 14, 3)
			sc.tw(l, 0.25, { Brightness = 0 })
			sc.sfx("ding", 0.45, 1.5, 0.4)
		end)
		sc.on(3.2, function()
			sc.dust(land, C(120, 200, 40), 20, 10, 3, 0.7)
			sc.sfx("whoosh", 0.5, 1.2, 0.6)
			sc.shake(0.8)
		end)
		sc.on(3.25, function()
			sc.dust(V(0, 0.3, 0), DIRTC, 14, 9, 2.4, 0.6)
			sc.sfx("low", 0.4, 1.2, 0.5)
		end)
		sc.on(3.6, function()
			sc.sparks(V(0, 1.6, 0), C(170, 255, 60), 40, 20, 0.5, 0.7, 30)
			sc.debris(V(0, 1.6, 0), 8, { "Leaf" }, C(120, 220, 60), 20, 0.6, 0.8)
			sc.sfx("powered", 0.4, 1.3, 0.6)
		end)
		sc.on(3.95, function()
			sc.dust(V(holeB.X, 0.4, holeB.Z), DIRTC, 24, 10, 3, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(-4, 4.2, 21) }, { 2.1, V(3, 3.4, 19), E.inOutSine }, { 2.9, V(4, 3.8, 19) }, { 3.4, V(3, 5, 24), E.outCubic }, { 4.2, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(-3, 1.2, -2) }, { 2.1, V(0, 2.2, 0) }, { 2.9, V(1, 2.6, 1) }, { 3.4, V(3, 1.4, 0) }, { 4.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 52 }, { 2.1, 44 }, { 2.9, 46 }, { 3.4, 54 }, { 4.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Truffle Tank (Épique) : il recule, un mur de terre se dresse entre lui et nous ; deux coups de
-- boutoir le font trembler, puis il le traverse de part en part, nez en l'air, dans une explosion de
-- mottes, de racines et de truffes. Les deux pans restants s'effondrent derrière lui.
Z.truffle_tank = {
	ground = LOAM,
	sky = GLADE,
	needs = { "EarthWall", "WallSide", "Clod_1", "Clod_2", "RootBit", "Truffle", "Bush" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local base0 = sc.cf(0, 0, 0):ToObjectSpace(carCF(sc))
		local d = base0.LookVector
		local far = d * -13.5
		local wc = d * -6.2
		local wallCF = CFrame.lookAt(sc.pos(wc.X, 0, wc.Z), sc.pos(wc.X + d.X, 0, wc.Z + d.Z))
		local wall, sideA, sideB = sc.prop("EarthWall"), sc.prop("WallSide"), sc.prop("WallSide")
		sideA:alpha(1)
		sideB:alpha(1)
		for i, s in { { 14, -9, 1.5 }, { -16, 2, 1.2 }, { 12, 6, 0.9 } } do
			local p = sc.prop("Bush")
			sc.grow(p, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 2, 0), s[3], 0.1 + i * 0.06, 0.35)
			sc.shrink(p, 4.0 + i * 0.03, 0.25)
		end
		local up = E.track({ { 0.62, 8.6 }, { 1.08, 0, E.outBack } })
		local fallA = E.track({ { 2.55, 0 }, { 3.0, 1.5, E.inQuad } })
		local fallB = E.track({ { 2.85, 0 }, { 3.3, 1.5, E.inQuad } })
		local sinkT = E.track({ { 3.75, 0 }, { 4.2, 3.2, E.inCubic } })
		local broken = false
		sc.every(function(t: number)
			local thump = -(sc.bounce(t, 1.25, 0.3, 30, 9) + sc.bounce(t, 1.5, 0.45, 30, 9))
			if not broken then
				if t < 0.6 then
					wall:alpha(1)
				else
					wall:alpha(0)
					wall:place(wallCF * CFrame.new(0, -up(t), -thump) * CFrame.Angles(-0.04 * thump, 0, 0), 1)
				end
			else
				local gone = t > 4.2
				sideA:alpha(if gone then 1 else 0)
				sideB:alpha(if gone then 1 else 0)
				sideA:place(wallCF * CFrame.new(0, -sinkT(t), 0) * CFrame.Angles(fallA(t), 0, 0), 1)
				sideB:place(wallCF * CFrame.new(0, -sinkT(t), 0) * CFrame.Angles(fallB(t), 0, 0) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, 0), 1)
			end
			car.dy = sc.bounce(t, 2.42, 0.3, 18, 6)
			car.dpitch = sc.bounce(t, 2.42, 0.08, 14, 5) - 0.06 * math.max(0, thump)
			local k = math.clamp((t - 3.3) / 0.8, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutCubic(k) else 0
		end)
		local back = sc.path({ { 0.25, 0, 0 }, { 0.6, wc.X, wc.Z }, { 1.0, far.X, far.Z } })
		sc.drive(back, 0.25, 1.0, { reverse = true })
		-- deux coups de boutoir contre le mur, puis la charge
		local ram = sc.path({ { 1.05, far.X, far.Z }, { 1.25, wc.X - d.X * 3.6, wc.Z - d.Z * 3.6 }, { 1.38, far.X * 0.9, far.Z * 0.9 }, { 1.5, wc.X - d.X * 3.4, wc.Z - d.Z * 3.4 }, { 1.7, far.X, far.Z } })
		sc.every(function(t: number)
			if t >= 1.05 and t <= 1.7 then
				local x, _, z = ram(t)
				car.x, car.z = x, z
			end
		end)
		local charge = sc.path({ { 1.72, far.X, far.Z }, { 1.98, wc.X, wc.Z, 0.5 }, { 2.2, d.X * -1, d.Z * -1, 1.9 }, { 2.42, d.X * 3, d.Z * 3, 0 }, { 2.8, d.X * 6.5, d.Z * 6.5 } })
		sc.drive(charge, 1.72, 2.8, { pitch = 0.9, drift = function(t: number)
			return sc.smooth(2.45, 2.6, t) * 0.7
		end })
		sc.home(3.3, 4.1, E.inOutCubic)
		local trail = sc.dust(V(0, 0.4, 0), DIRTC, 0, 8, 2.4, 0.6)
		sc.every(function(t: number)
			trail.Parent.CFrame = sc.cf(car.x, 0.4, car.z)
			sc.rate(trail, if (t > 0.3 and t < 1.0) or (t > 1.72 and t < 2.0) or (t > 2.42 and t < 2.8) then 40 else 0)
		end)
		sc.on(0.25, function()
			sc.sfx("powered", 0.35, 0.8, 0.8)
		end)
		sc.on(0.62, function()
			sc.sfx("sub", 0.5, 0.8, 1.0)
			sc.dust(V(wc.X, 0.5, wc.Z), DIRTC, 50, 14, 5, 0.9)
			sc.shake(1.5)
		end)
		for i, bt in { 1.25, 1.5 } do
			sc.on(bt, function()
				local p = V(wc.X + d.X * 1.4, 3.5, wc.Z + d.Z * 1.4)
				sc.dust(p, DIRTC, 18, 10, 3, 0.6)
				sc.debris(p, 3 + i * 2, { "Clod_1", "Clod_2" }, nil, 14, 0.5, 0.8)
				sc.sfx("boom", 0.35 + i * 0.1, 0.8, 0.5)
				sc.shake(0.8 + i * 0.4)
			end)
		end
		sc.on(1.72, function()
			sc.sfx("riser", 0.5, 1.3, 0.3)
		end)
		sc.on(1.98, function()
			broken = true
			wall:alpha(1)
			local p = V(wc.X, 3.4, wc.Z)
			sc.debris(p, 18, { "Clod_1", "Clod_2", "RootBit", "Truffle" }, nil, 28, 0.95, 1.4)
			sc.debris(p + d * 2, 8, { "Clod_2", "RootBit" }, nil, 34, 0.7, 1.2)
			sc.dust(p, DIRTC, 70, 26, 6, 1.1)
			sc.dust(p + d * 3, C(140, 110, 80), 40, 20, 5, 0.9)
			sc.ring(V(wc.X, 0.2, wc.Z), C(200, 170, 120), 3, 24, 0.5, 3)
			sc.flash(C(255, 230, 190), 0.3, 0.2)
			sc.shake(2.8)
			sc.sfx("bighit", 0.6, 0.8, 0.9)
			sc.sfx("boom", 0.6, 0.7, 0.9)
		end)
		sc.on(2.42, function()
			sc.dust(V(car.x, 0.3, car.z), DIRTC, 30, 16, 3.5, 0.7)
			sc.sfx("low", 0.5, 1, 0.6)
			sc.shake(1.4)
		end)
		for i, ft in { 3.0, 3.3 } do
			sc.on(ft, function()
				local s = if i == 1 then 1 else -1
				local right = wallCF.RightVector * s * 5.4
				local p = V(wc.X + right.X - d.X * 3.5, 0.6, wc.Z + right.Z - d.Z * 3.5)
				sc.dust(p, DIRTC, 40, 16, 5, 0.9)
				sc.debris(p, 7, { "Clod_1", "Clod_2", "Truffle" }, nil, 16, 0.7, 1.0)
				sc.sfx("boom", 0.45, 0.6 + i * 0.1, 0.7)
				sc.shake(1.3)
			end)
		end
		sc.on(3.3, function()
			sc.sfx("powered", 0.35, 1.2, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(4, 3.4, 22) }, { 1.9, V(6, 2.4, 17), E.inOutSine }, { 2.3, V(7, 2.6, 19) }, { 3.0, V(4, 5, 27), E.inOutSine }, { 4.1, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(-3, 2.6, -2) }, { 1.9, V(-3, 3, -2) }, { 2.3, V(1, 2.4, 0.5) }, { 3.0, V(-1, 2, -1) }, { 4.1, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 52 }, { 1.9, 46 }, { 2.3, 50 }, { 3.0, 56 }, { 4.1, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Mycelium Wraith (Légendaire) : des filaments lumineux partent de sous ses roues et tissent un
-- réseau spectral ; il se dissout dedans, voyage comme une lueur le long des filaments et ressurgit
-- à deux nœuds du réseau en laissant un écho de lui-même, avant de jaillir du centre.
Z.mycelium_wraith = {
	ground = { color = C(54, 62, 80), mat = Enum.Material.Slate },
	sky = NIGHT,
	needs = { "Mycelium", "MyceliumNode", "GlowCap", "Orb" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(104, 124, 150), outdoor = C(104, 124, 150), ccTint = C(214, 236, 255) })
		sc.expose(0)
		motes(sc, SPECTRAL, 16)
		local DIM, BRIGHT = C(20, 110, 110), C(150, 255, 235)
		local angles = { 0, 55, 95, 140, 200, 235, 300, 335, 170 }
		local web = {}
		for k, deg in angles do
			local a = math.rad(deg)
			local s = 1.05 + (k % 3) * 0.16
			local dir = V(-math.sin(a), 0, -math.cos(a))
			local p = sc.prop("Mycelium")
			p:alpha(1)
			local node, cap = sc.prop("MyceliumNode"), sc.prop("GlowCap")
			node:alpha(1)
			cap:alpha(1)
			cap:tint(SPECTRAL, "cap")
			web[k] = { p = p, node = node, cap = cap, cf = sc.cf(0, 0.03 + k * 0.004, 0) * CFrame.Angles(0, a, 0), s = s, tip = dir * 8.6 * s, t0 = 0.2 + ((k * 4) % 9) * 0.07 }
		end
		local S1, S2 = web[2].tip, web[7].tip
		local legs = { { 2.15, 2.45, V(0, 0, 0), S1 }, { 3.15, 3.4, S1, S2 }, { 4.05, 4.3, S2, V(0, 0, 0) } }
		local hideT = E.track({ { 1.9, 0 }, { 2.15, 1 }, { 2.45, 1 }, { 2.7, 0 }, { 2.95, 0 }, { 3.15, 1 }, { 3.4, 1 }, { 3.62, 0 }, { 3.85, 0 }, { 4.05, 1 }, { 4.3, 1 }, { 4.46, 0 } })
		local orb = sc.prop("Orb")
		orb:set({ Material = Enum.Material.Neon })
		orb:tint(BRIGHT)
		orb:alpha(1)
		local orbL = sc.light(V(0, 1, 0), SPECTRAL, 22, 0)
		local echoA, echoB = sc.ghost(SPECTRAL, Enum.Material.Neon, 1), sc.ghost(SPECTRAL, Enum.Material.Neon, 1)
		local yawS1, yawS2 = sc.heading(-S1.X, -S1.Z), sc.heading(-S2.X, -S2.Z)
		sc.every(function(t: number)
			-- le réseau : pousse depuis le centre, palpite, se rétracte
			local wave = 0.5 + 0.5 * math.sin(t * 5)
			for k, w in web do
				local g = E.outCubic(math.clamp((t - w.t0) / 0.9, 0, 1)) * (1 - E.inCubic(math.clamp((t - 4.75) / 0.4, 0, 1)))
				if g <= 0.003 then
					w.p:alpha(1)
					w.node:alpha(1)
					w.cap:alpha(1)
				else
					local lit = math.clamp(0.25 + 0.3 * math.sin(t * 5 - k * 0.7) + 0.6 * sc.hop(t, 4.3, 0.5, 1), 0, 1)
					w.p:alpha(0)
					w.p:tint(DIM:Lerp(BRIGHT, lit))
					w.p:place(w.cf, V(w.s * (0.4 + 0.6 * g), 1, w.s * g))
					local ng = E.outBack(math.clamp((t - w.t0 - 0.75) / 0.3, 0, 1)) * (if g < 0.98 and t > 4 then g else 1)
					if ng <= 0.003 then
						w.node:alpha(1)
						w.cap:alpha(1)
					else
						w.node:alpha(0)
						w.cap:alpha(0.15)
						w.node:place(sc.cf(w.tip.X, 0.05, w.tip.Z), (1.6 + 0.5 * wave) * ng)
						w.cap:place(sc.cf(w.tip.X, 0, w.tip.Z) * CFrame.Angles(0, k, 0), (if w.tip.Z > 2 then 0.42 else 0.8 + 0.2 * lit) * ng)
					end
				end
			end
			-- la lueur qui voyage
			local travelling = false
			for i, l in legs do
				if t >= l[1] and t < l[2] then
					local u = E.inOutSine((t - l[1]) / (l[2] - l[1]))
					local p: Vector3
					if i == 2 then
						p = if u < 0.5 then l[3]:Lerp(V(0, 0, 0), u * 2) else V(0, 0, 0):Lerp(l[4], u * 2 - 1)
					else
						p = l[3]:Lerp(l[4], u)
					end
					orb:alpha(0)
					orb:place(sc.cf(p.X, 0.6, p.Z), 1.3 + 0.3 * math.sin(t * 40))
					orbL.Parent.CFrame = sc.cf(p.X, 1.2, p.Z)
					travelling = true
				end
			end
			if not travelling then
				orb:alpha(1)
			end
			orbL.Brightness = if travelling then 2.2 else 0
			-- la voiture : fondue dans le réseau, rendue ailleurs
			local h = hideT(t)
			car.hide = h
			if t >= 2.3 and t < 3.27 then
				car.x, car.z, car.yaw = S1.X, S1.Z, yawS1
			elseif t >= 3.27 and t < 4.17 then
				car.x, car.z, car.yaw = S2.X, S2.Z, yawS2
			else
				car.x, car.z, car.yaw = 0, 0, 0
			end
			car.dy = -1.3 * h + sc.hop(t, 4.32, 0.56, 3.0) + sc.bounce(t, 4.88, 0.25, 20) - 0.1 * sc.smooth(0.3, 0.6, t) * (1 - sc.smooth(1.7, 1.9, t))
			local k = math.clamp((t - 4.32) / 0.56, 0, 1)
			car.dyaw = (if k > 0 and k < 1 then TAU * E.inOutSine(k) else 0) + math.sin(t * 2.4) * 0.12 * sc.smooth(0.4, 0.8, t) * (1 - sc.smooth(1.6, 1.9, t))
			car.droll = math.sin(t * 30) * 0.02 * sc.smooth(1.5, 1.9, t) * (1 - sc.smooth(1.9, 2.1, t))
			-- les échos laissés derrière lui
			sc.poseGhost(echoA, 0, 0, 0, 0)
			if t >= 3.85 then
				sc.poseGhost(echoA, S2.X, 0, S2.Z, yawS2)
				sc.ghostAlpha(echoA, sc.lerp(0.35, 1, math.clamp((t - 3.85) / 0.65, 0, 1)))
			elseif t >= 1.95 then
				sc.ghostAlpha(echoA, sc.lerp(0.35, 1, math.clamp((t - 1.95) / 0.75, 0, 1)))
			else
				sc.ghostAlpha(echoA, 1)
			end
			sc.poseGhost(echoB, S1.X, 0, S1.Z, yawS1)
			sc.ghostAlpha(echoB, if t >= 2.95 then sc.lerp(0.35, 1, math.clamp((t - 2.95) / 0.7, 0, 1)) else 1)
		end)
		sc.on(0.2, function()
			sc.sfx("shimmer", 0.4, 0.8, 1.6)
			sc.sfx("sub", 0.3, 1.2, 0.8)
		end)
		for k, w in web do
			sc.on(w.t0 + 0.75, function()
				sc.sparks(V(w.tip.X, 0.6, w.tip.Z), BRIGHT, 10, 6, 0.4, 0.8, -4)
				sc.sfx("tick", 0.25, 1 + k * 0.08, 0.25)
			end)
		end
		for i, st in { { 1.92, V(0, 0, 0) }, { 2.97, S1 }, { 3.87, S2 } } do
			sc.on(st[1], function()
				sc.sparks(V(st[2].X, 1.4, st[2].Z), BRIGHT, 40, 12, 0.5, 0.7, 24)
				sc.ring(V(st[2].X, 0.1, st[2].Z), SPECTRAL, 4, 1, 0.3, 1.5)
				sc.sfx("suck", 0.45, 1.2 + i * 0.1, 0.4)
			end)
		end
		for i, st in { { 2.47, S1 }, { 3.42, S2 } } do
			sc.on(st[1], function()
				sc.ring(V(st[2].X, 0.1, st[2].Z), SPECTRAL, 1, 10, 0.4, 2)
				sc.sparks(V(st[2].X, 1, st[2].Z), BRIGHT, 30, 14, 0.5, 0.7, -6)
				sc.flash(SPECTRAL, 0.15, 0.15)
				sc.sfx("chime", 0.45, 0.9 + i * 0.2, 0.8)
				sc.sfx("zip", 0.3, 1.4, 0.3)
			end)
		end
		sc.on(4.32, function()
			sc.ring(V(0, 0.1, 0), BRIGHT, 2, 28, 0.7, 3)
			sc.ring(V(0, 0.1, 0), SPECTRAL, 2, 18, 0.6, 2, 0.1)
			sc.sparks(V(0, 1, 0), BRIGHT, 80, 24, 0.6, 1.0, -4)
			sc.flash(C(190, 240, 255), 0.4, 0.3)
			sc.shake(1.8)
			sc.sfx("bighit", 0.45, 1.2, 0.8)
			sc.sfx("choir", 0.4, 1.2, 1.2)
		end)
		sc.on(4.88, function()
			sc.dust(V(0, 0.3, 0), C(120, 150, 170), 16, 10, 2.6, 0.6)
			sc.sfx("low", 0.35, 1.2, 0.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.2, V(0, 9, 24) }, { 1.9, V(0, 5, 22), E.inOutSine }, { 2.45, V(-5, 4, 22), E.inOutSine }, { 3.4, V(5, 4, 22), E.inOutSine }, { 4.3, V(0, 2.8, 20), E.inOutSine }, { 4.9, V(0, 3.6, 21), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.2, V(0, 0.5, -1) }, { 1.9, V(0, 1.2, 0) }, { 2.45, V(S1.X, 1.4, S1.Z) }, { 2.95, V(S1.X, 1.4, S1.Z) }, { 3.4, V(S2.X, 1.4, S2.Z) }, { 3.85, V(S2.X, 1.4, S2.Z) }, { 4.3, V(0, 1.8, 0) }, { 4.6, V(0, 3.4, 0) }, { 4.9, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.2, 56 }, { 1.9, 50 }, { 2.45, 46 }, { 3.4, 46 }, { 4.3, 50 }, { 4.9, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Prism Phantom (Légendaire) : cinq prismes se matérialisent en orbite autour de lui ; un rai de
-- lumière blanche les frappe et chacun projette un éventail de spectre qui balaie la clairière. Il
-- tourne en laissant des doubles de couleur, puis les prismes se rejoignent au-dessus de lui et un
-- arc-en-ciel se lève, sous lequel il passe.
Z.prism_phantom = {
	ground = PALE,
	sky = DAWN,
	needs = { "Prism", "RainbowFan", "RainbowArc", "Beam", "Glint" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(190, 190, 214), outdoor = C(190, 190, 214), ccTint = C(250, 244, 255) })
		sc.expose(0)
		local SUN = V(-18, 26, -10)
		local NP = 5
		local prisms = {}
		for i = 1, NP do
			local p, fan, beam = sc.prop("Prism"), sc.prop("RainbowFan"), sc.prop("Beam")
			p:alpha(1)
			fan:alpha(1)
			beam:alpha(1)
			prisms[i] = { p = p, fan = fan, beam = beam, t0 = 0.3 + (i - 1) * 0.12, lit = 1.0 + (i - 1) * 0.14, h = 3.4 + (i % 2) * 1.6 }
		end
		local turn = E.track({ { 0, 0 }, { 1.0, 0.9 }, { 2.0, 3.2 }, { 3.0, 7.4 }, { 3.45, 9.6 } })
		local radius = E.track({ { 0, 7.8 }, { 3.0, 7.8 }, { 3.42, 2.2, E.inOutCubic } })
		local height = E.track({ { 0, 0 }, { 3.0, 0 }, { 3.42, 1, E.inOutCubic } })
		local shell = sc.ghost(WHITE, Enum.Material.Neon, 1)
		local doubles = {}
		for i, col in { C(255, 70, 80), C(255, 220, 60), C(60, 220, 110), C(70, 130, 255) } do
			doubles[i] = { g = sc.ghost(col, Enum.Material.Neon, 1), t0 = 1.9 + (i - 1) * 0.25, set = false, x = 0, y = 0, z = 0, yaw = 0 }
		end
		local arcs = { sc.prop("RainbowArc"), sc.prop("RainbowArc") }
		arcs[1]:alpha(1)
		arcs[2]:alpha(1)
		local arcCF = { sc.cf(0, -0.4, -4), sc.cf(2, -0.4, -9) * CFrame.Angles(0, 0.25, 0) }
		sc.every(function(t: number)
			local centre = sc.pos(car.x, car.y + 1.4, car.z)
			local burst = sc.smooth(3.5, 3.78, t)
			for i, pr in prisms do
				local g = E.outBack(math.clamp((t - pr.t0) / 0.35, 0, 1)) * (1 - burst)
				if g <= 0.003 then
					pr.p:alpha(1)
					pr.fan:alpha(1)
					pr.beam:alpha(1)
					continue
				end
				local a = i * TAU / NP + turn(t)
				local r, hk = radius(t), height(t)
				local pos = sc.pos(math.cos(a) * r, sc.lerp(pr.h + math.sin(t * 2 + i) * 0.5, 9.5, hk), math.sin(a) * r * 0.8)
				pr.p:alpha(0.25)
				pr.p:place(CFrame.new(pos) * CFrame.Angles(t * 1.6 + i, t * 2.2, i), 0.95 * g)
				local on = sc.smooth(pr.lit, pr.lit + 0.12, t) * (1 - sc.smooth(3.46, 3.52, t))
				if on <= 0.01 then
					pr.fan:alpha(1)
					pr.beam:alpha(1)
				else
					-- le rai blanc qui arrive du ciel, et le spectre qui en sort vers la voiture
					local from = sc.pos(SUN.X, SUN.Y, SUN.Z)
					pr.beam:alpha(1 - 0.75 * on)
					pr.beam:place(aimX(from, pos), V((pos - from).Magnitude, 2.2, 2.2))
					local aim = if t < 3.0 then centre + V(math.cos(a + 2) * 2.5, -0.9 + math.sin(t * 3 + i) * 1.2, math.sin(a + 2) * 2.5) else centre
					local len = (aim - pos).Magnitude * (if t < 3.0 then 2.1 else 1.05)
					pr.fan:alpha(1 - 0.72 * on)
					pr.fan:place(aimX(pos, aim), V(len / 12, 0.75 + 0.25 * math.sin(t * 5 + i), 1))
				end
			end
			-- la voiture irisée, et ses doubles de couleur
			sc.poseGhost(shell, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.pitch, car.roll)
			for _, d in shell:GetDescendants() do
				if d:IsA("BasePart") then
					d.Color = Color3.fromHSV((t * 0.9) % 1, 0.6, 1)
				end
			end
			sc.ghostAlpha(shell, 1 - 0.5 * sc.smooth(1.05, 1.3, t) * (1 - sc.smooth(3.5, 3.9, t)))
			for _, d in doubles do
				if t >= d.t0 then
					if not d.set then
						d.set, d.x, d.y, d.z, d.yaw = true, car.x, car.y, car.z, car.yaw
						sc.poseGhost(d.g, d.x, d.y, d.z, d.yaw)
					end
					sc.ghostAlpha(d.g, sc.lerp(0.3, 1, math.clamp((t - d.t0) / 0.75, 0, 1)))
				end
			end
			-- l'arc-en-ciel
			for i, arc in arcs do
				local t0 = 3.46 + (i - 1) * 0.16
				local g = E.outBack(math.clamp((t - t0) / 0.55, 0, 1))
				local fade = sc.smooth(4.72, 5.14, t)
				if g <= 0.003 or fade >= 1 then
					arc:alpha(1)
				else
					arc:alpha(0.1 + 0.9 * fade)
					arc:place(arcCF[i], V(1.35, 1.35 * g, 1.35) * (if i == 1 then 1 else 0.72))
				end
			end
			car.dy = sc.hop(t, 3.5, 0.4, 2.2) + sc.bounce(t, 3.9, 0.22, 20)
			local k = math.clamp((t - 3.5) / 0.4, 0, 1)
			car.dyaw = if k > 0 and k < 1 then TAU * E.inOutSine(k) else 0
		end)
		for i, pr in prisms do
			sc.on(pr.t0, function()
				sc.sfx("chime", 0.35, 0.9 + i * 0.14, 0.7)
			end)
			sc.on(pr.lit, function()
				sc.sfx("ding", 0.35, 1 + i * 0.12, 0.5)
				if i == 1 then
					sc.flash(WHITE, 0.2, 0.2)
					sc.sfx("shimmer", 0.45, 1, 2)
				end
			end)
		end
		local lap = sc.path({ { 1.7, 0, 0 }, { 1.95, 3.6, 1.6 }, { 2.2, 4.4, -2.2 }, { 2.45, 0, -4.2 }, { 2.7, -4.2, -1.6 }, { 2.88, -2.4, 1.2 }, { 3.02, 0, 0 } })
		sc.drive(lap, 1.7, 3.02, { bank = 0.03, drift = function(t: number)
			return sc.smooth(1.9, 2.1, t) * (1 - sc.smooth(2.7, 2.95, t)) * 0.5
		end })
		sc.home(3.02, 3.3)
		sc.on(1.7, function()
			sc.sfx("powered", 0.35, 1.3, 0.8)
		end)
		sc.on(3.0, function()
			sc.sfx("riser", 0.5, 1.2, 0.5)
		end)
		sc.on(3.48, function()
			sc.flash(WHITE, 0.55, 0.3)
			sc.ring(V(0, 0.1, 0), WHITE, 2, 30, 0.7, 3)
			sc.sparks(V(0, 9.5, 0), WHITE, 80, 30, 0.6, 1.0, 20)
			sc.debris(V(0, 9.5, 0), 10, { "Glint" }, nil, 26, 0.7, 0.9)
			sc.shake(1.8)
			sc.sfx("bighit", 0.4, 1.3, 0.8)
			sc.sfx("triumph", 0.5, 1, 2)
			sc.sfx("sparkle", 0.5, 1, 1.4)
		end)
		sc.on(3.9, function()
			sc.dust(V(0, 0.3, 0), C(210, 200, 230), 12, 9, 2.4, 0.5)
		end)
		local under = sc.path({ { 3.95, 0, 0 }, { 4.18, 5, 2 }, { 4.38, 5.6, -3.4 }, { 4.56, 1.5, -7.6 }, { 4.76, -4.4, -7 }, { 4.94, -6, -2.6 }, { 5.08, -3.4, 0.6 }, { 5.2, 0, 0 } })
		sc.drive(under, 3.95, 5.2, { bank = 0.035, drift = function(t: number)
			return sc.smooth(4.15, 4.35, t) * (1 - sc.smooth(4.9, 5.15, t)) * 0.8
		end })
		sc.home(5.2, 5.3, E.outCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(0, 4.6, 22) }, { 2.4, V(4, 5.4, 23), E.inOutSine }, { 3.4, V(0, 3, 21), E.inOutSine }, { 4.0, V(0, 4.4, 26), E.outCubic }, { 4.8, V(-3, 5, 25), E.inOutSine }, { 5.25, V(0, 3.6, 21), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 2.6, 0) }, { 2.4, V(0, 2.6, 0) }, { 3.4, V(0, 4.6, 0) }, { 4.0, V(0, 5, -3) }, { 4.8, V(0, 4, -3) }, { 5.25, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 54 }, { 2.4, 56 }, { 3.4, 54 }, { 4.0, 58 }, { 4.8, 56 }, { 5.25, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Bio-Volt Apex (Mythique) : quatre plantes électriques se dressent et se renvoient des arcs de plus
-- en plus vite, puis déchargent tout sur lui. Les éclairs verts courent sur sa carrosserie, il s'élève
-- dans trois anneaux en gyroscope, et relâche une onde circulaire qui grille les plantes ; survolté,
-- il enchaîne deux tours éclair.
Z.bio_volt_apex = {
	ground = { color = C(46, 62, 58), mat = Enum.Material.Slate },
	sky = TOXIC,
	needs = { "VoltPod", "VoltRing", "Leaf" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(150, 176, 150), outdoor = C(150, 176, 150), ccTint = C(232, 255, 226) })
		sc.expose(0)
		local L, W, H = carSize(sc)
		local VOLT, HOT = C(120, 235, 40), C(220, 255, 150)
		local PS = 1.5
		local pods = {}
		for i, s in { { -10.5, 2 }, { -6.8, -8.2 }, { 6.8, -8.2 }, { 10.5, 2 } } do
			local p = sc.prop("VoltPod")
			local cf = sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 1.4, 0)
			rise(sc, p, cf, PS, 9, 0.3 + i * 0.1, 0.8 + i * 0.1, E.outBack)
			pods[i] = { p = p, cf = cf, top = V(s[1], 4.4 * PS, s[2]), x = s[1], z = s[2], dead = false }
		end
		local shell = sc.ghost(VOLT, Enum.Material.Neon, 1)
		local gyro = {}
		for i = 1, 3 do
			local r = sc.prop("VoltRing")
			r:alpha(1)
			gyro[i] = r
		end
		local waves = {}
		for i = 1, 3 do
			local r = sc.prop("VoltRing")
			r:alpha(1)
			waves[i] = { p = r, t0 = 3.62 + (i - 1) * 0.13 }
		end
		local lift = E.track({ { 2.3, 0 }, { 3.3, 3.3, E.inOutSine }, { 3.62, 3.6 }, { 3.78, 3.9 }, { 3.96, 0, E.inCubic } })
		local charge = E.track({ { 1.0, 0 }, { 2.0, 0.5 }, { 3.6, 1 }, { 3.66, 0 } })
		local glow = sc.light(V(0, 3, 0), VOLT, 24, 0)
		-- suiveur invisible pour la traînée électrique des deux tours
		local rear = sc.part({ Name = "Rear", Transparency = 1, Size = V(1, 1, 1) })
		local tr = sc.trail(rear, V(-W * 0.4, 0, 0), V(W * 0.4, 0, 0), ColorSequence.new(HOT, VOLT), 0.35, 1)
		tr.FaceCamera = false
		tr.Enabled = false
		local acc, accPod, podTurn = 0, 0, 0
		sc.every(function(t: number, dt: number)
			local base = carCF(sc)
			local c = charge(t)
			for i, pd in pods do
				if not pd.dead and t > 0.9 + i * 0.1 then
					pd.p:tint(VOLT:Lerp(HOT, c * (0.6 + 0.4 * math.sin(t * 20 + i))), "bulb")
					pd.p:place(pd.cf * CFrame.Angles(math.sin(t * 30 + i) * 0.02 * c, 0, 0), PS)
				elseif pd.dead then
					local wilt = sc.smooth(3.75, 4.1, t)
					local gone = sc.smooth(4.3, 4.65, t)
					pd.p:alpha(if gone >= 1 then 1 else 0)
					pd.p:place(pd.cf * CFrame.Angles(0.5 * wilt, 0, 0.3 * wilt), V(PS, PS * (1 - 0.45 * wilt), PS) * (1 - gone))
				end
			end
			-- éclairs sur la carrosserie
			local live = (t > 2.0 and t < 3.62) or (t > 3.96 and t < 5.3)
			acc += dt
			if live and acc > (if t < 3.62 then 0.05 else 0.09) then
				acc = 0
				local function pick(): Vector3
					return toScene(sc, base * V((math.random() - 0.5) * W, 0.3 + math.random() * H, (math.random() - 0.5) * L))
				end
				sc.bolt(pick(), pick(), HOT, 0.1, 0.1, 0.5)
			end
			accPod += dt
			if t > 2.0 and t < 3.6 and accPod > 0.11 then
				accPod = 0
				podTurn = podTurn % 4 + 1
				sc.bolt(pods[podTurn].top, toScene(sc, base * V(0, H * 0.7, 0)), VOLT, 0.24, 0.14, 1.6)
			end
			sc.poseGhost(shell, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.pitch + car.dpitch, car.roll + car.droll)
			sc.ghostAlpha(shell, if live then 0.62 + 0.3 * math.sin(t * 47) ^ 2 else 1)
			-- gyroscope
			local gk = E.outBack(math.clamp((t - 2.4) / 0.4, 0, 1)) * (1 - sc.smooth(3.6, 3.66, t))
			for i, r in gyro do
				if gk <= 0.003 then
					r:alpha(1)
				else
					r:alpha(0)
					local sp = t * (5 + i * 2) * (0.5 + c)
					r:place(CFrame.new(base.Position + V(0, H * 0.5, 0)) * CFrame.Angles(sp * (if i == 1 then 1 else 0.3), i * 1.1, sp * (if i == 2 then 1 else 0.4)), (L * 0.62 + i * 0.5) * gk)
				end
			end
			-- l'onde circulaire
			for _, w in waves do
				local u = (t - w.t0) / 0.75
				if u > 0 and u < 1 then
					local r = sc.lerp(2, 38, E.outCubic(u))
					w.p:alpha(u ^ 2)
					w.p:place(sc.cf(0, 0.25, 0) * CFrame.Angles(0, u * 2, 0), V(r, 6, r))
				else
					w.p:alpha(1)
				end
			end
			glow.Parent.CFrame = base * CFrame.new(0, H + 1, 0)
			glow.Brightness = 2.2 * c + (if live and t > 3.9 then 0.8 else 0)
			-- la voiture : frémit, s'élève en tournant, retombe
			car.dy = lift(t) + sc.bounce(t, 3.96, 0.4, 18, 5) + math.sin(t * 60) * 0.03 * c
			car.dyaw = (if t > 2.3 and t < 3.96 then (t - 2.3) ^ 2 * 2.3 else 0)
			car.droll = math.sin(t * 50) * 0.04 * c + math.sin(t * 3.3) * 0.1 * sc.smooth(2.4, 3.2, t) * (1 - sc.smooth(3.6, 3.9, t))
			car.dpitch = math.sin(t * 2.7) * 0.1 * sc.smooth(2.4, 3.2, t) * (1 - sc.smooth(3.6, 3.9, t))
			rear.CFrame = base * CFrame.new(0, 0.4, L * 0.42)
			tr.Enabled = t > 4.05 and t < 5.3
		end)
		-- les arcs entre les plantes, de plus en plus serrés
		do
			local bt, gap, i = 1.0, 0.2, 0
			while bt < 2.0 do
				local a, b = i % 4 + 1, (i + 1) % 4 + 1
				local n = i
				sc.on(bt, function()
					sc.bolt(pods[a].top, pods[b].top, VOLT, 0.26, 0.16, 1.8)
					sc.sparks(pods[b].top, HOT, 8, 10, 0.4, 0.4, 20)
					sc.sfx("tick", 0.4, 0.8 + n * 0.07, 0.2)
				end)
				bt += gap
				gap = math.max(0.06, gap * 0.86)
				i += 1
			end
		end
		sc.on(0.3, function()
			sc.sfx("sub", 0.45, 0.9, 1.0)
		end)
		sc.on(1.0, function()
			sc.sfx("riserLong", 0.5, 1, 2.7)
		end)
		sc.on(2.0, function()
			sc.sfx("thunder", 0.5, 1.3, 1.0)
			sc.flash(HOT, 0.3, 0.2)
			sc.shake(1.4)
		end)
		sc.on(3.62, function()
			sc.flash(HOT, 0.65, 0.35)
			sc.ring(V(0, 0.2, 0), HOT, 2, 40, 0.7, 4)
			sc.sparks(V(0, 4, 0), HOT, 120, 40, 0.6, 0.9, 20)
			sc.shake(3)
			sc.sfx("bighit", 0.6, 0.9, 1.0)
			sc.sfx("thunder", 0.6, 0.8, 1.6)
			sc.sfx("boom", 0.5, 0.7, 1.0)
		end)
		for i, pd in pods do
			sc.on(3.72 + i * 0.03, function()
				pd.dead = true
				pd.p:tint(C(40, 50, 30), "bulb")
				sc.sparks(pd.top, HOT, 40, 26, 0.5, 0.8, 40)
				sc.dust(pd.top, C(60, 70, 60), 14, 8, 2.6, 0.9)
				sc.debris(pd.top, 4, { "Leaf" }, C(90, 130, 50), 18, 0.7, 0.9)
				sc.sfx("clack", 0.4, 0.8 + i * 0.1, 0.3)
			end)
		end
		sc.on(3.96, function()
			sc.dust(V(0, 0.3, 0), C(90, 110, 100), 30, 16, 3.4, 0.7)
			sc.ring(V(0, 0.1, 0), VOLT, 2, 16, 0.4, 2)
			sc.shake(1.8)
			sc.sfx("boom", 0.45, 1.2, 0.6)
			sc.sfx("powered", 0.5, 1.4, 1.2)
		end)
		local pts = { { 4.05, 0, 0 } }
		for i = 1, 12 do
			local a = -math.pi / 2 + i * TAU / 6
			table.insert(pts, { 4.05 + i * 0.095, math.cos(a) * 5.4, 5.4 + math.sin(a) * 5.4 - 5.4 + (math.sin(a) + 1) * 0 })
		end
		pts[#pts] = { 5.19, 0, 0 }
		for i = 2, #pts - 1 do -- cercle de rayon 5 passant par le centre, parcouru deux fois
			local a = -math.pi / 2 + (i - 1) * TAU / 6
			pts[i] = { pts[i][1], math.cos(a) * 5, -5 - math.sin(a) * 5 + 0 }
			pts[i][3] = -(5 + math.sin(a) * 5)
			pts[i][2] = math.cos(a) * 5
		end
		local laps = sc.path(pts)
		sc.drive(laps, 4.05, 5.19, { bank = 0.04, drift = function(t: number)
			return sc.smooth(4.1, 4.3, t) * (1 - sc.smooth(5.0, 5.19, t)) * 0.9
		end })
		sc.home(5.19, 5.42, E.outCubic)
		for _, lt in { 4.3, 4.6, 4.9, 5.2 } do
			sc.on(lt, function()
				sc.bolt(V(car.x, 0.4, car.z), V(car.x + (math.random() - 0.5) * 8, 0.2, car.z + (math.random() - 0.5) * 8), VOLT, 0.2, 0.16, 1.2)
				sc.sfx("zip", 0.3, 1.5, 0.25)
			end)
		end
		sc.on(5.42, function()
			sc.sparks(V(0, 1.4, 0), HOT, 40, 16, 0.5, 0.8, 20)
			sc.sfx("ding", 0.4, 1.4, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(0, 4.4, 24) }, { 2.0, V(-4, 3.4, 22), E.inOutSine }, { 3.3, V(3, 2.4, 20), E.inOutSine }, { 3.62, V(3, 2.4, 19) }, { 3.9, V(0, 6, 32), E.outCubic }, { 4.6, V(4, 6, 28), E.inOutSine }, { 5.4, V(0, 3.6, 21), E.inOutSine }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 4, -2) }, { 2.0, V(0, 3, 0) }, { 3.3, V(0, 4.6, 0) }, { 3.62, V(0, 5, 0) }, { 3.9, V(0, 2.5, 0) }, { 4.6, V(0, 1.4, -3) }, { 5.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 56 }, { 2.0, 50 }, { 3.3, 46 }, { 3.62, 44 }, { 3.9, 62 }, { 4.6, 56 }, { 5.4, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Shroom Sovereign (Mythique) : une estrade de souche le soulève, six champignons géants poussent en
-- hémicycle et une arche se dresse dans son dos ; les guirlandes s'allument, la couronne descend dans
-- un rayon d'or, et tout le palais s'incline pendant qu'il fait son tour d'honneur.
Z.shroom_sovereign = {
	ground = MOSSY,
	sky = DUSKV,
	needs = { "Dais", "GiantShroom", "ShroomArch", "Garland", "ShroomCrown", "GlowCap", "Pillar", "Leaf" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		motes(sc, GOLD, 22)
		local _, _, H = carSize(sc)
		local DS = 1.3
		local TOP = 2.2 * DS + 0.06
		local dais = sc.prop("Dais")
		local up = E.track({ { 0.4, 0 }, { 1.2, 1, E.inOutCubic }, { 5.0, 1 }, { 5.7, 0, E.inOutCubic } })
		local arch = sc.prop("ShroomArch")
		local archCF = sc.cf(0, 0, -9.5)
		rise(sc, arch, archCF, 1.5, 22, 0.9, 1.7, E.outBack)
		sink(sc, arch, archCF, 1.5, 22, 5.3, 5.85)
		local capsCol = { C(110, 44, 160), C(190, 50, 140), C(60, 90, 190), C(60, 90, 190), C(190, 50, 140), C(110, 44, 160) }
		local giants = {}
		for i, s in { { 196, 17, 1.0 }, { 222, 17.5, 1.25 }, { 250, 16.5, 1.5 }, { 290, 16.5, 1.5 }, { 318, 17.5, 1.25 }, { 344, 17, 1.0 } } do
			local x, z = polar(s[2], s[1])
			local p = sc.prop("GiantShroom")
			p:tint(capsCol[i], "cap")
			p:alpha(1)
			giants[i] = { p = p, cf = CFrame.lookAt(sc.pos(x, 0, z), sc.pos(0, 0, 0)), s = s[3], x = x, z = z, t0 = 0.8 + ((i * 3) % 6) * 0.16 }
		end
		local garlands = {}
		for i = 1, 5 do
			local a, b = giants[i], giants[i + 1]
			local pa, pb = V(a.x, 9.4 * a.s, a.z), V(b.x, 9.4 * b.s, b.z)
			local g = sc.prop("Garland")
			g:alpha(1)
			local mid = (pa + pb) / 2
			garlands[i] = { p = g, cf = sc.cf(mid.X, mid.Y, mid.Z) * CFrame.Angles(0, math.atan2(-(pb.Z - pa.Z), pb.X - pa.X), 0), len = (pb - pa).Magnitude / 10, t0 = 2.0 + i * 0.1 }
		end
		for i, s in { { -8, 6, 1.2 }, { 8, 6, 1.2 }, { -10.5, 1.5, 1.6 }, { 10.5, 1.5, 1.6 }, { -12, -4, 2 }, { 12, -4, 2 } } do
			local c = sc.prop("GlowCap")
			c:tint(C(206, 140, 30), "cap")
			sc.grow(c, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i * 2, 0), s[3], 1.6 + i * 0.07, 0.3)
			sc.shrink(c, 5.2 + i * 0.03, 0.25)
		end
		local crown, beam = sc.prop("ShroomCrown"), sc.prop("Pillar")
		crown:alpha(1)
		beam:alpha(1)
		beam:tint(GOLD)
		local drop = E.track({ { 2.85, 24 }, { 3.6, 0, E.outCubic }, { 4.85, 0 }, { 5.25, 9, E.inCubic } })
		local bow = E.track({ { 3.62, 0 }, { 4.1, 1, E.inOutSine }, { 4.55, 1 }, { 4.95, 0, E.inOutSine } })
		local glow = sc.light(V(0, 8, 2), GOLD, 30, 0)
		sc.every(function(t: number)
			local k = up(t)
			local gone = t > 5.72
			dais:alpha(if t < 0.38 or gone then 1 else 0)
			dais:place(sc.cf(0, -TOP * (1 - k) - 0.1 * (1 - k), 0), DS)
			car.y = TOP * k
			for i, gsh in giants do
				local g = E.outBack(math.clamp((t - gsh.t0) / 0.7, 0, 1)) * (1 - E.inCubic(math.clamp((t - 5.2 - i * 0.03) / 0.5, 0, 1)))
				if g <= 0.003 then
					gsh.p:alpha(1)
				else
					local flare = sc.hop(t, 3.6, 0.6, 1)
					local q = -(sc.bounce(t, gsh.t0 + 0.7, 0.14, 18, 6) + sc.bounce(t, 3.62 + i * 0.05, 0.2, 16, 5))
					gsh.p:alpha(0)
					gsh.p:tint(TEAL:Lerp(C(190, 255, 235), 0.2 + 0.2 * math.sin(t * 4 + i) + 0.6 * flare), "gills")
					gsh.p:place(gsh.cf * CFrame.Angles(-0.2 * bow(t), 0, 0), V(gsh.s * (1 + 0.2 * q), gsh.s * (1 - 0.3 * q), gsh.s * (1 + 0.2 * q)) * g)
				end
			end
			for _, gl in garlands do
				local g = E.outBack(math.clamp((t - gl.t0) / 0.4, 0, 1)) * (1 - sc.smooth(5.1, 5.35, t))
				if g <= 0.003 then
					gl.p:alpha(1)
				else
					gl.p:alpha(0)
					gl.p:tint(C(150, 110, 30):Lerp(C(255, 226, 140), 0.5 + 0.5 * math.sin(t * 6 + gl.t0 * 9)), "bulbs")
					gl.p:place(gl.cf * CFrame.Angles(math.sin(t * 2 + gl.t0 * 5) * 0.12, 0, 0), V(gl.len, g * 1.3, 1.3))
				end
			end
			-- la couronne et son rayon
			local base = carCF(sc)
			if t > 2.85 and t < 5.25 then
				crown:alpha(sc.smooth(4.95, 5.25, t))
				crown:place(CFrame.new(base.Position + V(0, H + 1.0 + drop(t) + math.sin(t * 3) * 0.12, 0)) * CFrame.Angles(0, t * 2.4, 0) * CFrame.Angles(0.08, 0, 0), 1.4)
			else
				crown:alpha(1)
			end
			local bk = sc.smooth(2.75, 3.0, t) * (1 - sc.smooth(3.75, 4.1, t))
			if bk <= 0.01 then
				beam:alpha(1)
			else
				beam:alpha(1 - 0.45 * bk)
				beam:place(sc.cf(0, TOP, 0), V(2.6 + 0.4 * math.sin(t * 14), 34, 2.6 + 0.4 * math.sin(t * 14)))
			end
			glow.Brightness = 0.6 * sc.smooth(2.0, 2.6, t) * (1 - sc.smooth(5.0, 5.4, t)) + 1.8 * sc.hop(t, 3.6, 0.5, 1)
			-- la voiture : se présente de face pendant la montée, sacre, tour d'honneur
			local face = sc.heading(0.25, 1)
			local turnIn = E.inOutSine(math.clamp((t - 0.5) / 1.4, 0, 1)) * (1 - E.inOutSine(math.clamp((t - 4.9) / 0.7, 0, 1)))
			local k2 = math.clamp((t - 3.7) / 1.1, 0, 1)
			car.dyaw = (sc.near(0, face)) * turnIn + (if k2 > 0 and k2 < 1 then TAU * E.inOutSine(k2) else 0)
			car.dy = sc.hop(t, 3.6, 0.3, 0.9) + sc.bounce(t, 3.9, 0.12, 20) + sc.bounce(t, 5.7, 0.12, 20)
			car.droll = math.sin(t * 5) * 0.035 * sc.smooth(1.3, 1.6, t) * (1 - sc.smooth(2.6, 2.9, t))
		end)
		sc.on(0.4, function()
			sc.sfx("sub", 0.5, 0.8, 1.4)
			sc.dust(V(0, 0.4, 0), DIRTC, 40, 12, 6, 0.9)
			sc.shake(1.2)
		end)
		for i, gsh in giants do
			sc.on(gsh.t0, function()
				sc.dust(V(gsh.x, 0.5, gsh.z), DIRTC, 20, 12, 4, 0.8)
				sc.sfx("low", 0.35, 0.8 + i * 0.06, 0.6)
				sc.shake(0.6)
			end)
		end
		for i, gl in garlands do
			sc.on(gl.t0, function()
				sc.sfx("chime", 0.3, 0.9 + i * 0.12, 0.5)
			end)
		end
		sc.on(2.75, function()
			sc.sfx("choir", 0.5, 1, 2.6)
			sc.sfx("shimmer", 0.4, 1, 1.6)
		end)
		sc.on(3.6, function()
			sc.flash(GOLD, 0.45, 0.3)
			sc.ring(V(0, TOP + 0.1, 0), GOLD, 2, 22, 0.6, 2.4)
			sc.ring(V(0, 0.1, 0), PINK, 6, 34, 0.8, 3, 0.1)
			sc.sparks(V(0, TOP + H + 1.5, 0), GOLD, 90, 22, 0.6, 1.2, 6)
			sc.debris(V(0, TOP + H + 2, 0), 12, { "Leaf" }, GOLD, 22, 0.7, 1.2)
			sc.shake(1.6)
			sc.sfx("triumph", 0.6, 1, 2.4)
			sc.sfx("bighit", 0.35, 1.3, 0.7)
		end)
		sc.on(5.0, function()
			sc.sparks(V(0, TOP + H + 3, 0), GOLD, 50, 14, 0.5, 1.0, -4)
			sc.sfx("sparkle", 0.4, 1.1, 1.0)
		end)
		sc.on(5.7, function()
			sc.dust(V(0, 0.3, 0), DIRTC, 20, 10, 4, 0.7)
			sc.sfx("low", 0.35, 1.2, 0.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.2, V(0, 5, 24) }, { 2.6, V(0, 8, 31), E.inOutSine }, { 3.6, V(-3, 3.4, 21), E.inOutSine }, { 4.8, V(4, 3.8, 21), E.inOutSine }, { 5.75, V(0, 3.6, 21), E.inOutSine }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.2, V(0, 4.5, 0) }, { 2.6, V(0, 8, -4) }, { 3.6, V(0, 6, 0) }, { 4.8, V(0, 5.5, 0) }, { 5.75, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.2, 50 }, { 2.6, 58 }, { 3.6, 48 }, { 4.8, 46 }, { 5.75, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Lumina Morel (Secret) : des milliers de petites lumières montent du sol et des tiges de lumière
-- poussent autour de lui ; elles se rassemblent dans le ciel en constellations de champignons, une
-- morille géante s'illumine dans son dos, il s'élève, les constellations le relient de leurs rayons,
-- et tout éclate en une nova d'étoiles filantes.
Z.lumina_morel = {
	ground = { color = C(40, 46, 70), mat = Enum.Material.Slate },
	sky = { C(2, 3, 12), C(8, 12, 36), C(26, 36, 84) },
	needs = { "LightStalk", "StarShroom", "Morel", "Beam", "Glint" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(104, 116, 150), outdoor = C(104, 116, 150), ccTint = C(226, 232, 255) })
		sc.expose(0)
		local STAR = C(255, 236, 170)
		local up = motes(sc, STAR, 0)
		up.Parent.Size = V(60, 0.5, 36)
		up.Lifetime = NumberRange.new(2.5, 4.5)
		up.Speed = NumberRange.new(2, 6)
		local tints = { STAR, C(120, 230, 220), C(255, 150, 210), C(150, 170, 255) }
		local stalks = {}
		for ring, spec in { { 7.5, 9 }, { 11.5, 12 }, { 15.5, 15 } } do
			for i = 1, spec[2] do
				local deg = (i + ring * 0.4) * 360 / spec[2]
				local x, z = polar(spec[1], deg)
				z *= 0.8
				if not (z > 4 and math.abs(x) < 6) then
					local p = sc.prop("LightStalk")
					p:tint(tints[(i + ring) % #tints + 1])
					p:alpha(1)
					table.insert(stalks, { p = p, cf = sc.cf(x, 0, z) * CFrame.Angles(0, deg, 0), s = 0.8 + ((i * 0.618) % 1) * 1.0, t0 = 0.3 + ring * 0.25 + ((i * 0.37) % 1) * 0.6, ph = i * 1.3 + ring, away = V(x, 0, z).Unit })
				end
			end
		end
		local skyShrooms = {}
		for i, s in { { -17, 4, -8, 1.8 }, { 17, 4, -8, 1.8 }, { -11, 11, -13, 2.2 }, { 11, 11, -13, 2.2 }, { -4.5, 20, -15, 1.5 }, { 5, 21, -15, 1.4 }, { -22, 10, -2, 1.4 }, { 22, 10, -2, 1.4 } } do
			local p = sc.prop("StarShroom")
			p:alpha(1)
			local beam = sc.prop("Beam")
			beam:tint(STAR)
			beam:alpha(1)
			skyShrooms[i] = { p = p, beam = beam, pos = V(s[1], s[2], s[3]), cf = sc.cf(s[1], s[2], s[3]) * CFrame.Angles(0, -s[1] * 0.02, 0), s = s[4], t0 = 1.6 + i * 0.17, link = 3.9 + i * 0.06, out = 5.6 + i * 0.09 }
		end
		local morel = sc.prop("Morel")
		morel:alpha(1)
		local morelCF = sc.cf(0, 0, -12)
		local halo = sc.ghost(STAR, Enum.Material.Neon, 1)
		local orbit = {}
		for i = 1, 10 do
			local g = sc.prop("Glint")
			g:tint(tints[i % #tints + 1])
			g:alpha(1)
			orbit[i] = g
		end
		local lift = E.track({ { 2.4, 0 }, { 3.6, 4.2, E.inOutSine }, { 4.8, 4.6 }, { 5.0, 5.0 }, { 6.25, 0, E.inOutSine } })
		local glow = sc.light(V(0, 5, 2), STAR, 30, 0)
		sc.every(function(t: number)
			sc.rate(up, if t > 0.2 and t < 5.6 then 70 else 0)
			local nova = sc.hop(t, 4.8, 0.7, 1)
			for _, st in stalks do
				local g = E.outBack(math.clamp((t - st.t0) / 0.5, 0, 1)) * (1 - E.inCubic(math.clamp((t - 5.9 - st.ph * 0.01) / 0.45, 0, 1)))
				if g <= 0.003 then
					st.p:alpha(1)
				else
					st.p:alpha(0)
					st.p:place(st.cf * CFrame.Angles(math.sin(t * 2 + st.ph) * 0.12 + 0.5 * nova, 0, 0), V(1 + 0.6 * nova, st.s * g * (1 + 0.25 * math.sin(t * 3 + st.ph) * 0.3), 1 + 0.6 * nova))
				end
			end
			local carAt = sc.pos(car.x + car.dx, car.y + car.dy + 1.4, car.z + car.dz)
			for i, sh in skyShrooms do
				local a = sc.smooth(sh.t0, sh.t0 + 0.5, t) * (1 - sc.smooth(sh.out, sh.out + 0.5, t))
				if a <= 0.01 then
					sh.p:alpha(1)
					sh.beam:alpha(1)
				else
					local line = sc.smooth(sh.t0 + 0.3, sh.t0 + 0.75, t) * (1 - sc.smooth(sh.out, sh.out + 0.5, t))
					local twinkle = 1 + 0.12 * math.sin(t * 9 + i * 2) + 0.4 * nova
					sh.p:part("stars").Transparency = 1 - a
					sh.p:part("lines").Transparency = 1 - 0.8 * line
					sh.p:place(sh.cf, sh.s * twinkle)
					local lk = sc.smooth(sh.link, sh.link + 0.12, t) * (1 - sc.smooth(4.82, 4.9, t))
					if lk <= 0.01 then
						sh.beam:alpha(1)
					else
						local from = sh.cf.Position + V(0, 4 * sh.s, 0)
						sh.beam:alpha(1 - 0.6 * lk)
						sh.beam:place(aimX(from, carAt), V((carAt - from).Magnitude, 1.6 + math.sin(t * 30 + i), 1.6))
					end
				end
			end
			-- la morille géante
			local mg = E.outBack(math.clamp((t - 2.2) / 1.0, 0, 1)) * (1 - E.inCubic(math.clamp((t - 5.95) / 0.5, 0, 1)))
			if mg <= 0.003 then
				morel:alpha(1)
			else
				morel:alpha(0)
				morel:tint(C(230, 120, 30):Lerp(C(255, 236, 170), 0.35 + 0.3 * math.sin(t * 3.5) + 0.6 * nova), "cells")
				morel:place(morelCF * CFrame.Angles(0, t * 0.2, 0), V(3, 3 * (1 + 0.04 * math.sin(t * 3.5)), 3) * mg)
			end
			-- la voiture : promenade, lévitation, halo
			local lv = lift(t)
			car.dy = lv + math.sin(t * 2.2) * 0.25 * sc.smooth(3.4, 3.8, t) * (1 - sc.smooth(5.6, 6.1, t)) + sc.bounce(t, 6.25, 0.2, 18)
			car.dyaw = if t > 2.4 and t < 6.25 then TAU * E.inOutSine((t - 2.4) / 3.85) else 0
			car.droll = math.sin(t * 1.7) * 0.07 * sc.smooth(2.8, 3.4, t) * (1 - sc.smooth(5.6, 6.1, t))
			car.dpitch = math.sin(t * 1.3) * 0.06 * sc.smooth(2.8, 3.4, t) * (1 - sc.smooth(5.6, 6.1, t))
			car.dx = math.cos(t * 2.6) * 1.2 * sc.smooth(5.0, 5.3, t) * (1 - sc.smooth(5.7, 6.2, t))
			car.dz = math.sin(t * 2.6) * 1.2 * sc.smooth(5.0, 5.3, t) * (1 - sc.smooth(5.7, 6.2, t))
			sc.poseGhost(halo, car.x + car.dx, car.y + car.dy, car.z + car.dz, car.yaw + car.dyaw, car.dpitch, car.droll)
			sc.ghostAlpha(halo, 1 - (0.35 * sc.smooth(3.9, 4.6, t) + 0.3 * nova) * (1 - sc.smooth(5.2, 5.8, t)))
			for i, g in orbit do
				local k = sc.smooth(2.4 + i * 0.06, 2.9 + i * 0.06, t)
				local fly = math.clamp((t - 4.8) / 0.6, 0, 1)
				if k <= 0.01 or fly >= 1 then
					g:alpha(1)
				else
					local a = i * TAU / 10 + t * (2 + (i % 3) * 0.6)
					local r = (3.6 + (i % 3) * 0.9) * (1 + 7 * E.outCubic(fly))
					g:alpha(fly)
					g:place(CFrame.new(carAt + V(math.cos(a) * r, math.sin(a * 1.4 + i) * 1.6 + 6 * fly, math.sin(a) * r * 0.8)) * CFrame.Angles(0, 0, t * 3 + i), (0.55 + 0.2 * math.sin(t * 8 + i)) * k)
				end
			end
			glow.Parent.CFrame = CFrame.new(carAt + V(0, 2, 2))
			glow.Brightness = 0.5 * sc.smooth(2.4, 3.6, t) * (1 - sc.smooth(5.4, 6.2, t)) + 2.6 * nova
		end)
		local walk = sc.path({ { 0.4, 0, 0 }, { 0.8, 3.5, 2 }, { 1.2, 4.5, -2 }, { 1.6, 0, -3.4 }, { 2.0, -3.2, -0.8 }, { 2.3, 0, 0 } })
		sc.drive(walk, 0.4, 2.3, { bank = 0.02 })
		sc.home(2.3, 2.42)
		sc.on(0.2, function()
			sc.sfx("shimmer", 0.45, 0.8, 2.4)
		end)
		sc.on(1.6, function()
			sc.sfx("chimes", 0.4, 1, 2.2)
		end)
		for i, sh in skyShrooms do
			sc.on(sh.t0, function()
				sc.sparks(sh.pos + V(0, 3 * sh.s, 0), STAR, 14, 8, 0.45, 0.9, 2)
				sc.sfx("ding", 0.28, 0.8 + i * 0.09, 0.6)
			end)
			sc.on(sh.link, function()
				sc.sfx("tick", 0.3, 1.2 + i * 0.1, 0.2)
			end)
		end
		sc.on(2.2, function()
			sc.sfx("sub", 0.4, 1, 1.2)
			sc.sfx("choir", 0.45, 0.9, 2.8)
		end)
		sc.on(3.9, function()
			sc.sfx("riserLong", 0.5, 1.2, 0.95)
		end)
		sc.on(4.8, function()
			local c = V(0, car.y + car.dy + 1.4, 0)
			sc.flash(C(255, 248, 220), 0.75, 0.45)
			sc.ring(V(0, 0.2, 0), STAR, 2, 44, 0.9, 4)
			sc.ring(V(0, 0.2, 0), C(120, 230, 220), 2, 30, 0.8, 3, 0.1)
			sc.ring(V(0, 0.2, 0), WHITE, 2, 20, 0.7, 2, 0.2)
			local e = sc.sparks(c, STAR, 0, 46, 0.8, 1.8, 6)
			e.Drag = 0.6
			sc.emit(e, 220)
			sc.sparks(c, C(150, 170, 255), 90, 30, 0.6, 1.4, 4)
			sc.debris(c, 14, { "Glint" }, nil, 34, 0.8, 1.2)
			sc.shake(2.4)
			sc.sfx("bighit", 0.55, 1.1, 1.0)
			sc.sfx("angels", 0.55, 1, 2.4)
			sc.sfx("prize", 0.4, 1, 1.6)
		end)
		sc.on(5.6, function()
			sc.sfx("sparkle", 0.4, 0.9, 1.4)
		end)
		sc.on(6.25, function()
			sc.dust(V(0, 0.3, 0), C(120, 130, 170), 14, 8, 2.6, 0.6)
			sc.sparks(V(0, 1, 0), STAR, 30, 10, 0.5, 0.9, -3)
			sc.sfx("ding", 0.4, 1.5, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.4, V(0, 5.4, 22) }, { 2.6, V(0, 5, 27), E.inOutSine }, { 3.9, V(-4, 6, 29), E.inOutSine }, { 4.75, V(0, 5, 22), E.inOutSine }, { 5.0, V(0, 7, 31), E.outCubic }, { 6.3, V(0, 3.6, 21), E.inOutSine }, { 7.2, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.4, V(0, 1.4, -1) }, { 2.6, V(0, 6, -5) }, { 3.9, V(0, 8, -5) }, { 4.75, V(0, 6, 0) }, { 5.0, V(0, 8, -4) }, { 6.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.4, 52 }, { 2.6, 60 }, { 3.9, 62 }, { 4.75, 50 }, { 5.0, 64 }, { 6.3, 42 } }
		)
	end,
}

return Z
