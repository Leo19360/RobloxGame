--!strict
-- Scènes signature de la zone 3, Terres du volcan : une mise en scène par voiture.
-- Accessoires Blender : blender/scenekit_z3.py. Moteur et repère : voir Signature/init.luau.
-- Durées : Commun 3,0 s, Peu commun 3,4 s, Rare 4,0 s, Épique 4,8 s, Légendaire 5,6 s, Mythique 6,4 s, Secret 7,2 s.

local C = Color3.fromRGB
local V = Vector3.new
local TAU = math.pi * 2

local FIRE = C(255, 120, 30)
local CORE = C(255, 220, 110)
local LAVA = C(255, 92, 16)
local EMBER = C(255, 150, 50)
local ASHC = C(120, 114, 112)
local ROCKC = C(62, 54, 56)
local WHITE = Color3.new(1, 1, 1)
local GOLD = C(255, 206, 90)
local POOL = C(226, 62, 8) -- le néon éclaircit beaucoup : orange sombre pour une lave qui reste orange
local BASALT = { color = C(92, 78, 82), mat = Enum.Material.Slate }
local ASHGROUND = { color = C(124, 116, 114), mat = Enum.Material.Sand }
local DUSK = { C(38, 14, 22), C(120, 40, 30), C(226, 110, 48), C(255, 190, 110) }
local SMOG = { C(40, 34, 40), C(92, 70, 66), C(176, 120, 90) }
local HELL = { C(14, 4, 8), C(70, 12, 12), C(180, 50, 20) }

local function mood(sc: any)
	sc.mood({ ambient = C(206, 178, 166), outdoor = C(206, 178, 166), ccTint = C(255, 236, 220) })
	sc.expose(0)
end
local function darkMood(sc: any)
	sc.mood({ ambient = C(170, 134, 126), outdoor = C(170, 134, 126), ccTint = C(255, 228, 212) })
	sc.expose(0)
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
-- repère monde de la voiture (pose + décalages de l'image en cours)
local function carCF(sc: any): CFrame
	local c = sc.car
	return sc.cf(c.x + c.dx, c.y + c.dy, c.z + c.dz) * CFrame.Angles(0, c.yaw + c.dyaw - sc.heading(0, -1), 0)
end
-- longueur, largeur, hauteur de la voiture
local function carSize(sc: any): (number, number, number)
	local s = sc.model:GetExtentsSize()
	return math.clamp(math.max(s.X, s.Z), 5, 12), math.clamp(math.min(s.X, s.Z), 2.5, 6), math.clamp(s.Y, 1.6, 5)
end
-- braises qui montent sur toute la scène ; rend l'émetteur
local function embers(sc: any, rate: number): any
	local e = sc.sparks(V(0, 0.5, -2), EMBER, 0, 7, 0.35, 2.2, -4)
	e.Parent.Size = V(56, 0.5, 30)
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(24, 24)
	sc.rate(e, rate)
	return e
end

local Z: { [string]: any } = {}

---------------------------------------------------------------------------------------------------
-- Ash Crawler (Commun) : il rampe entre les tas de cendres, une vague grise le rattrape et le fige en
-- statue de cendre ; il s'ébroue comme un chien et tout repart en nuage.
Z.ash_crawler = {
	ground = ASHGROUND,
	sky = SMOG,
	needs = { "AshPile", "Puff", "RockChunk_1" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		for i, s in { { -11, -7, 1.0, 0.4 }, { 12, -9, 1.25, 2.6 }, { -4, -17, 1.5, 1.2 }, { 15, 2, 0.7, 4.0 } } do
			local pile = sc.prop("AshPile")
			local cf = sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, s[4], 0)
			pile:place(cf, V(s[3], 0.001, s[3]))
			sc.span(0.08 + i * 0.05, 0.5 + i * 0.05, function(k: number)
				pile:place(cf, V(s[3], math.max(0.001, k) * s[3], s[3]))
			end, E.outBack)
			sc.span(2.5, 2.82, function(k: number)
				pile:place(cf, V(s[3], math.max(0.001, 1 - k) * s[3], s[3]))
				if k >= 1 then
					pile:alpha(1)
				end
			end, E.inCubic)
		end
		-- il rampe en S, lentement, en soulevant la cendre
		local crawl = sc.path({ { 0.3, 0, 0 }, { 0.6, 2.5, 1.5 }, { 0.9, 5, 0 }, { 1.2, 6.5, -2 } })
		sc.drive(crawl, 0.3, 1.2, { bank = 0.02 })
		local wake = sc.dust(V(0, 0.3, 0), ASHC, 0, 5, 2.2, 0.8)
		-- la vague de cendre
		local wave = {}
		for i = 1, 4 do
			local p = sc.prop("Puff")
			p:tint(ASHC:Lerp(WHITE, 0.08 * i))
			p:alpha(1)
			wave[i] = { p = p, z = -5 + i * 2.4, y = 1.6 + (i % 2) * 1.6, d = i * 0.04 }
		end
		local shell = sc.ghost(ASHC, Enum.Material.Sand, 1)
		local shake = E.track({ { 1.95, 0 }, { 2.05, 1 }, { 2.42, 1 }, { 2.5, 0 } })
		sc.every(function(t: number)
			wake.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(wake, if t > 0.35 and t < 1.2 then 40 else 0)
			for _, w in wave do
				local k = math.clamp((t - 0.85 - w.d) / 0.95, 0, 1)
				if k > 0 and k < 1 then
					w.p:alpha(0.12 + 0.88 * math.abs(k * 2 - 1) ^ 3)
					w.p:place(sc.cf(-26 + 50 * k, w.y, w.z) * CFrame.Angles(0, 0, -k * 3), 3.4)
				else
					w.p:alpha(1)
				end
			end
			-- statue de cendre, puis il s'ébroue
			sc.poseGhost(shell, car.x, car.y, car.z, car.yaw)
			sc.ghostAlpha(shell, 1 - sc.smooth(1.15, 1.4, t) * (1 - sc.smooth(2.4, 2.46, t)))
			car.droll = math.sin(t * 46) * 0.2 * shake(t)
			car.dyaw = math.sin(t * 31) * 0.12 * shake(t)
			car.dy = sc.hop(t, 2.44, 0.3, 1.5) + sc.bounce(t, 2.74, 0.2, 20)
			sc.poseGhost(shell, car.x, car.y + car.dy, car.z, car.yaw + car.dyaw, 0, car.droll)
		end)
		sc.on(0.3, function()
			sc.sfx("low", 0.3, 1.2, 0.9)
		end)
		sc.on(0.85, function()
			sc.sfx("whoosh", 0.6, 0.6, 1.2)
		end)
		sc.on(1.3, function()
			sc.dust(V(car.x, 1.5, car.z), ASHC, 30, 10, 4, 0.8)
			sc.sfx("suck", 0.3, 0.8, 0.5)
		end)
		for i, bt in { 1.6, 1.78 } do -- deux clins de phares sous la cendre
			sc.on(bt, function()
				local l = sc.light(V(car.x, 1.5, car.z + 3), C(255, 240, 200), 12, 3)
				sc.tw(l, 0.12, { Brightness = 0 })
				sc.sfx("tick", 0.4, 1.4 + i * 0.2, 0.2)
			end)
		end
		sc.on(1.95, function()
			sc.sfx("zip", 0.4, 0.8, 0.5)
		end)
		sc.on(2.44, function()
			sc.dust(V(car.x, 1.6, car.z), ASHC, 60, 24, 4.5, 0.9)
			sc.debris(V(car.x, 1.6, car.z), 8, { "RockChunk_1" }, ASHC, 20, 0.35, 0.7)
			sc.ring(V(car.x, 0.1, car.z), ASHC:Lerp(WHITE, 0.4), 2, 14, 0.5, 2)
			sc.shake(1)
			sc.sfx("boom", 0.4, 1.5, 0.6)
		end)
		local back = sc.path({ { 2.5, 6.5, -2 }, { 2.72, 2.5, -0.5 }, { 2.82, 0, 0 } })
		sc.drive(back, 2.5, 2.82, { reverse = true })
		sc.home(2.82, 2.9)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(3, 4.4, 24) }, { 1.5, V(8, 3, 15), E.inOutSine }, { 2.4, V(9, 2.6, 13) }, { 2.8, V(0, 3.6, 21), E.inOutCubic }, { 3, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(3, 1.6, 0) }, { 1.5, V(6.5, 1.6, -2) }, { 2.4, V(6.5, 1.8, -2) }, { 2.8, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 50 }, { 1.5, 40 }, { 2.4, 38 }, { 2.8, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Ember Hatch (Commun) : en un tour serré, les braises de son échappement tracent un cercle qui
-- s'embrase ; elle bondit au centre, tourne sur elle-même, et l'anneau se referme sur elle.
Z.ember_hatch = {
	ground = BASALT,
	sky = DUSK,
	needs = { "Ember", "FireRing" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local R, CZ = 7, -1
		local a0 = math.atan2(0 - CZ, 0) -- la voiture part de (0, 0) : angle sur le cercle = +90°
		local lap = {}
		table.insert(lap, { 0.3, 0, 0 })
		for i = 0, 10 do
			local a = a0 + 0.5 + (TAU - 0.5) * i / 10
			table.insert(lap, { 0.5 + 1.3 * i / 10, math.cos(a) * R, CZ + math.sin(a) * R })
		end
		sc.drive(sc.path(lap), 0.3, 1.8, { bank = 0.03, drift = function(t: number)
			return sc.smooth(0.5, 0.7, t) * (1 - sc.smooth(1.6, 1.8, t)) * 0.7
		end })
		-- les braises se déposent derrière elle
		local dots = {}
		for i = 1, 18 do
			local a = a0 + 0.5 + (TAU - 0.5) * (i - 0.5) / 18
			local p = sc.prop("Ember")
			p:alpha(1)
			local t0 = 0.5 + 1.3 * (i - 0.5) / 18 + 0.06
			dots[i] = { p = p, a = a, t0 = t0 }
			sc.on(t0, function()
				sc.sparks(V(math.cos(a) * R, 0.3, CZ + math.sin(a) * R), EMBER, 5, 8, 0.3, 0.4, 20)
			end)
		end
		local exhaust = sc.sparks(V(0, 0.4, 0), EMBER, 0, 9, 0.4, 0.5, 14)
		local ring = sc.prop("FireRing")
		ring:alpha(1)
		local ringR = E.track({ { 1.85, R }, { 2.5, R }, { 2.78, 0.6, E.inCubic } })
		local ringH = E.track({ { 1.85, 0.02 }, { 2.1, 4.6, E.outBack }, { 2.5, 5.4 }, { 2.78, 9, E.inQuad } })
		local glow = sc.light(V(0, 2, CZ), FIRE, 30, 0)
		local spin = E.track({ { 1.95, 0 }, { 2.75, TAU * 2, E.inOutSine } })
		sc.every(function(t: number)
			exhaust.Parent.CFrame = sc.cf(car.x, 0.4, car.z)
			sc.rate(exhaust, if t > 0.4 and t < 1.85 then 60 else 0)
			for i, d in dots do
				if t >= d.t0 and t < 1.9 then
					local pulse = 0.38 + 0.1 * math.sin(t * 14 + i)
					d.p:alpha(0)
					d.p:place(sc.cf(math.cos(d.a) * R, 0.2, CZ + math.sin(d.a) * R) * CFrame.Angles(t * 2 + i, i, 0), pulse)
				elseif t >= 1.9 then
					d.p:alpha(1)
				end
			end
			if t >= 1.85 and t < 2.8 then
				ring:alpha(0.1)
				ring:place(sc.cf(0, 0, CZ) * CFrame.Angles(0, t * 2.4, 0), V(ringR(t), ringH(t), ringR(t)))
			elseif t >= 2.8 then
				ring:alpha(1)
			end
			glow.Brightness = 2.2 * sc.smooth(1.85, 2.1, t) * (1 - sc.smooth(2.7, 2.9, t))
			-- bond au centre et toupie
			car.dy = sc.hop(t, 1.8, 0.34, 2.4) + sc.bounce(t, 2.14, 0.25, 20) + sc.hop(t, 2.74, 0.2, 0.9)
			car.dyaw = spin(t)
		end)
		local toCenter = sc.path({ { 1.8, 0, CZ + R }, { 2.14, 0, 0 } })
		sc.drive(toCenter, 1.8, 2.14, {})
		sc.home(2.14, 2.3)
		sc.on(0.3, function()
			sc.sfx("whoosh", 0.5, 1.3, 1.4)
		end)
		sc.on(1.85, function()
			sc.flash(FIRE, 0.3, 0.25)
			sc.ring(V(0, 0.1, CZ), FIRE, R - 1, R + 6, 0.5, 2)
			sc.sfx("powered", 0.5, 1.2, 0.8)
			sc.sfx("riser", 0.3, 1.3, 0.9)
			sc.shake(0.8)
		end)
		sc.on(2.78, function()
			sc.sparks(V(0, 2, 0), EMBER, 70, 30, 0.5, 0.9, 20)
			sc.sparks(V(0, 5, 0), CORE, 30, 14, 0.5, 0.8, -6)
			sc.ring(V(0, 0.1, 0), CORE, 1, 12, 0.4, 2)
			sc.flash(CORE, 0.3, 0.2)
			sc.sfx("boom", 0.4, 1.6, 0.6)
			sc.sfx("ding", 0.4, 1.2, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(3, 12, 24) }, { 1.8, V(-4, 9, 25), E.inOutSine }, { 2.4, V(0, 3, 19), E.inOutSine }, { 3, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 0.5, -1) }, { 1.8, V(0, 0.8, -1) }, { 2.4, V(0, 2.2, 0) }, { 2.9, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 52 }, { 2.4, 44 }, { 2.9, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Lava Lurker (Peu commun) : une flaque de lave s'ouvre sous lui, il s'y enfonce, rôde sous la
-- surface, puis émerge lentement du côté de la caméra pendant que la lave se fige derrière lui.
Z.lava_lurker = {
	ground = BASALT,
	sky = HELL,
	needs = { "LavaPool", "LavaCrust" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		local pool = sc.prop("LavaPool")
		local hot = sc.prop("LavaPool")
		hot:tint(C(244, 104, 14))
		local pcf = sc.cf(0, 0.06, 4)
		local function poolSize(k: number)
			k = math.max(0.01, k)
			pool:place(pcf, V(7.5 * k, 1, 11 * k))
			hot:place(pcf * CFrame.new(0, 0.03, 0), V(4.6 * k, 1, 7.4 * k))
		end
		poolSize(0)
		sc.span(0.1, 0.5, poolSize, E.outCubic)
		local glow = sc.light(V(0, 2.5, 3), LAVA, 34, 0)
		local bubbles = sc.sparks(V(0, 0.3, 3), EMBER, 0, 6, 0.5, 0.6, 16)
		bubbles.Parent.Size = V(8, 0.2, 12)
		-- la croûte se fige de l'arrière vers l'avant : trois dalles qui se recouvrent
		local crusts = {}
		for i, s in { { 0.4, -2.5, 6.2 }, { -1.2, 3.5, 6.6 }, { 1.0, 9.0, 6.0 } } do
			local c = sc.prop("LavaCrust")
			local ccf = sc.cf(s[1], 0.1, s[2]) * CFrame.Angles(0, i * 1.9, 0)
			c:place(ccf, V(s[3], 0.4, s[3]))
			c:alpha(1)
			local t0 = 1.55 + (i - 1) * 0.22
			sc.span(t0, t0 + 0.3, function(k: number)
				c:alpha(1 - k)
				c:place(ccf, V(s[3], 0.4 + 1.6 * k, s[3]))
			end, E.outCubic)
			sc.on(t0, function()
				sc.dust(V(s[1], 0.6, s[2]), C(70, 60, 60), 10, 5, 3, 0.7)
				sc.sfx("clack", 0.3, 0.7 + i * 0.1, 0.4)
			end)
			crusts[i] = c
		end
		local depth = E.track({ { 0.5, 0 }, { 0.95, -3.8, E.inOutSine }, { 1.25, -3.8 }, { 1.95, 0, E.outCubic } })
		local zpos = E.track({ { 0.95, 0 }, { 1.25, 9, E.inOutSine }, { 1.95, 9.5 } })
		local faceCam = sc.near(0, sc.heading(0, 1))
		local nose = E.track({ { 0.5, 0 }, { 0.9, -0.3, E.inOutSine }, { 1.25, 0.42 }, { 1.95, 0, E.outCubic } })
		local ripple = sc.prop("LavaPool")
		ripple:tint(CORE)
		ripple:alpha(1)
		sc.every(function(t: number)
			glow.Brightness = 2.2 * sc.smooth(0.15, 0.5, t) * (1 - sc.smooth(1.6, 2.4, t))
			sc.rate(bubbles, if t > 0.4 and t < 1.8 then 46 else 0)
			if t < 1.97 then
				car.y = depth(t)
				car.z = zpos(t)
				car.pitch = nose(t)
				car.yaw = faceCam * sc.smooth(0.95, 1.2, t)
				car.droll = math.sin(t * 7) * 0.06 * sc.smooth(0.5, 0.75, t) * (1 - sc.smooth(1.7, 1.95, t))
			end
			car.hide = if t > 0.97 and t < 1.27 then 1 else 0
			-- le sillage lumineux de celui qui rôde sous la surface
			if t > 0.9 and t < 1.4 then
				ripple:alpha(0.2 + 0.6 * math.abs((t - 0.9) / 0.5 * 2 - 1))
				ripple:place(sc.cf(math.sin(t * 9) * 0.6, 0.12, zpos(t) - 0.5), V(2.6, 1, 3.6))
			else
				ripple:alpha(1)
			end
			-- la lave refroidit
			local cool = sc.smooth(1.55, 2.4, t)
			pool:tint(POOL:Lerp(C(96, 22, 8), cool))
			hot:alpha(cool)
			car.dy = sc.bounce(t, 1.95, 0.18, 18)
		end)
		sc.on(0.1, function()
			sc.sfx("sub", 0.5, 0.9, 1.4)
			sc.sfx("shimmer", 0.25, 0.6, 1.4)
		end)
		sc.on(0.5, function()
			sc.sfx("suck", 0.4, 0.6, 0.9)
		end)
		sc.on(0.95, function()
			sc.ring(V(0, 0.15, 0), CORE, 1, 6, 0.5, 2)
			sc.sparks(V(0, 0.4, 0), EMBER, 24, 12, 0.5, 0.7, 26)
		end)
		sc.on(1.27, function()
			sc.ring(V(0, 0.15, 9), CORE, 1, 8, 0.6, 2)
			sc.sparks(V(0, 0.4, 9), LAVA, 40, 16, 0.6, 0.9, 30)
			sc.sfx("riser", 0.35, 0.7, 0.9)
			sc.shake(0.6)
		end)
		local drip = sc.sparks(V(0, 1.4, 9), LAVA, 0, 3, 0.45, 0.6, 40)
		sc.every(function(t: number)
			drip.Parent.CFrame = sc.cf(car.x, car.y + 1.6, car.z)
			sc.rate(drip, if t > 1.3 and t < 2.3 then 50 else 0)
		end)
		-- il regagne sa place en marche arrière sur la croûte, qui craque sous ses roues
		local back = sc.path({ { 2.35, 0, 9.5 }, { 2.85, 0, 2 }, { 3.0, 0, 0 } })
		sc.drive(back, 2.35, 3.0, { reverse = true })
		for i, ct in { 2.5, 2.7 } do
			sc.on(ct, function()
				sc.sparks(V(0, 0.3, 8 - i * 3), EMBER, 16, 12, 0.35, 0.5, 30)
				sc.bolt(V(-3, 0.3, 8 - i * 3), V(3, 0.3, 7 - i * 3), C(255, 140, 40), 0.3, 0.4, 1.2)
				sc.sfx("clack", 0.4, 1.3, 0.3)
			end)
		end
		sc.home(3.0, 3.08)
		sc.span(2.9, 3.1, function(k: number)
			pool:alpha(k)
			for _, c in crusts do
				c:alpha(k)
			end
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(-5, 6, 22) }, { 1.25, V(-3, 2.2, 21), E.inOutSine }, { 1.95, V(5, 3.4, 23), E.inOutSine }, { 2.6, V(6, 5, 23) }, { 3.05, V(0, 3.6, 21), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.7, V(0, 0.4, 1) }, { 1.25, V(0, 0.6, 8) }, { 1.95, V(0, 1.6, 8) }, { 2.6, V(0, 1.2, 5) }, { 3.05, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.7, 48 }, { 1.25, 40 }, { 1.95, 46 }, { 3.05, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Scoria Ram (Peu commun) : des plaques de roche se décollent du sol et viennent se river sur sa
-- carrosserie ; blindé, il charge un rocher, le pulvérise, et l'armure vole en éclats.
Z.scoria_ram = {
	ground = BASALT,
	sky = DUSK,
	needs = { "RockPlate_1", "RockPlate_2", "RockPlate_3", "Boulder", "RockChunk_1", "RockChunk_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local L, W, H = carSize(sc)
		-- cibles sur la carrosserie (repère voiture : -Z = avant)
		local slots = {
			CFrame.new(0, H * 0.72, -L * 0.3) * CFrame.Angles(-0.25, 0, 0),
			CFrame.new(0, H + 0.1, L * 0.05),
			CFrame.new(W * 0.5 + 0.1, H * 0.5, -L * 0.14) * CFrame.Angles(0, 0, -math.pi / 2),
			CFrame.new(-W * 0.5 - 0.1, H * 0.5, -L * 0.14) * CFrame.Angles(0, 0, math.pi / 2),
			CFrame.new(W * 0.5 + 0.1, H * 0.5, L * 0.24) * CFrame.Angles(0, 0, -math.pi / 2),
			CFrame.new(-W * 0.5 - 0.1, H * 0.5, L * 0.24) * CFrame.Angles(0, 0, math.pi / 2),
			CFrame.new(0, H * 0.55, -L * 0.5 - 0.1) * CFrame.Angles(-math.pi / 2, 0, 0),
			CFrame.new(0, H * 0.7, L * 0.42) * CFrame.Angles(0.5, 0, 0),
		}
		local plates = {}
		for i, slot in slots do
			local p = sc.prop("RockPlate_" .. ((i - 1) % 3 + 1))
			local a = i / #slots * TAU + 0.4
			local from = sc.cf(math.cos(a) * 9, 0.18, math.sin(a) * 7 - 1) * CFrame.Angles(0, i * 1.3, 0)
			local t0 = 0.55 + (i - 1) * 0.1
			p:place(from * CFrame.new(0, -0.6, 0), 1.25)
			sc.span(0.1 + i * 0.04, 0.35 + i * 0.04, function(k: number)
				p:place(from * CFrame.new(0, -0.6 * (1 - k), 0), 1.25)
			end, E.outBack)
			plates[i] = { p = p, from = from, slot = slot, t0 = t0, on = false }
			sc.on(t0, function()
				sc.dust((from.Position - sc.cf(0, 0, 0).Position), ROCKC, 6, 5, 1.6, 0.4)
			end)
			sc.on(t0 + 0.3, function()
				sc.sparks(V(car.x, 1.6, car.z), EMBER, 8, 12, 0.3, 0.35, 30)
				sc.sfx("clack", 0.45, 0.8 + i * 0.07, 0.3)
			end)
		end
		local boulder = sc.prop("Boulder")
		local bcf = sc.cf(15, 0, -2)
		rise(sc, boulder, bcf, 1.25, 9, 0.5, 1.0, E.outBack)
		sc.on(0.5, function()
			sc.dust(V(15, 0.5, -2), ROCKC, 20, 9, 3.4, 0.8)
			sc.shake(0.7)
			sc.sfx("low", 0.4, 0.8, 0.8)
		end)
		-- recul, charge, impact
		local windup = sc.path({ { 1.5, 0, 0 }, { 1.72, -3, -0.4 }, { 1.95, -8, -1.2 } })
		sc.drive(windup, 1.5, 1.95, { reverse = true })
		local charge = sc.path({ { 2.2, -8, -1.2 }, { 2.52, 10.5, -2 } })
		sc.drive(charge, 2.2, 2.52, {})
		local recoil = sc.path({ { 2.52, 10.5, -2 }, { 2.7, 8.5, -1.8 }, { 3.05, 2, -0.4 }, { 3.15, 0, 0 } })
		sc.drive(recoil, 2.52, 3.15, { reverse = true })
		sc.home(3.15, 3.22)
		local broke = false
		sc.every(function(t: number)
			-- chaque plaque qui se rive fait tressaillir la caisse
			local flinch = 0
			for i, pl in plates do
				flinch += sc.hop(t, pl.t0 + 0.3, 0.12, 1) * (if i % 2 == 0 then 1 else -1)
			end
			car.droll = flinch * 0.07
			car.dy = math.abs(flinch) * 0.12 + sc.bounce(t, 2.52, 0.3, 22)
			car.dpitch = -0.1 * sc.smooth(1.95, 2.15, t) * (1 - sc.smooth(2.2, 2.3, t)) + 0.12 * sc.hop(t, 2.52, 0.3, 1)
			car.droll += math.sin(t * 50) * 0.03 * sc.smooth(1.95, 2.2, t) * (1 - sc.smooth(2.2, 2.25, t))
			if t < 2.52 then
				local cf = carCF(sc)
				for _, pl in plates do
					local k = E.inOutCubic(math.clamp((t - pl.t0) / 0.3, 0, 1))
					if k > 0 then
						local target = cf * pl.slot
						local lift = math.sin(k * math.pi) * 3.5
						pl.p:place(pl.from:Lerp(target, k) + V(0, lift, 0), 1.25 - 0.45 * k)
					end
				end
			elseif not broke then
				broke = true
				for _, pl in plates do
					pl.p:alpha(1)
				end
			end
		end)
		sc.on(1.95, function()
			sc.sfx("powered", 0.5, 0.7, 0.4)
		end)
		sc.on(2.2, function()
			sc.sfx("whoosh", 0.7, 0.9, 0.6)
			sc.dust(V(-8, 0.4, -1.2), ROCKC, 20, 16, 3, 0.6)
		end)
		sc.on(2.52, function()
			boulder:alpha(1)
			sc.debris(V(14, 3, -2), 14, { "RockChunk_1", "RockChunk_2" }, ROCKC, 34, 1.2, 1.0)
			sc.debris(V(10.5, 2, -2), 8, { "RockPlate_1", "RockPlate_2", "RockPlate_3" }, nil, 26, 0.9, 0.9)
			sc.sparks(V(13, 2.5, -2), EMBER, 80, 40, 0.5, 0.9, 30)
			sc.dust(V(14, 2, -2), ROCKC, 50, 26, 5, 1.0)
			sc.ring(V(13, 0.1, -2), C(255, 200, 140), 2, 22, 0.5, 3)
			sc.flash(C(255, 220, 180), 0.5, 0.3)
			sc.shake(2.6)
			sc.sfx("bighit", 0.7, 0.9, 1.2)
			sc.sfx("boom", 0.5, 0.8, 1)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(-3, 5, 22) }, { 1.5, V(-2, 3, 17), E.inOutSine }, { 2.15, V(-14, 2.4, 13), E.inOutSine }, { 2.55, V(4, 4, 24), E.outCubic }, { 3.15, V(0, 3.6, 21) }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.7, V(0, 1.6, 0) }, { 1.5, V(0, 1.8, 0) }, { 2.15, V(2, 2, -1.5) }, { 2.55, V(10, 2.5, -2) }, { 3.15, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.7, 48 }, { 1.5, 40 }, { 2.15, 52 }, { 2.55, 56 }, { 3.15, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Cinder Buggy (Rare) : un lac de lave s'ouvre au fond ; il saute de colonne en colonne en trois
-- bonds, chaque réception crache des étincelles, puis revient d'un grand saut en tonneau.
Z.cinder_buggy = {
	ground = BASALT,
	sky = HELL,
	needs = { "LavaPool", "BasaltColumn", "HexGlow", "LavaSplash" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		local lake = sc.prop("LavaPool")
		lake:tint(POOL)
		local crust = sc.prop("LavaCrust")
		local lcf = sc.cf(0, 0.06, -12)
		local function lakeSize(k: number)
			k = math.max(0.01, k)
			lake:place(lcf, V(19 * k, 1, 10 * k))
			crust:place(lcf * CFrame.Angles(0, 0.4, 0), V(18.5 * k, 1.5, 9.6 * k))
		end
		lakeSize(0)
		sc.span(0.1, 0.55, lakeSize, E.outCubic)
		sc.span(3.4, 3.65, function(k: number)
			lakeSize(1 - k)
			if k >= 1 then
				lake:alpha(1)
				crust:alpha(1)
			end
		end, E.inCubic)
		local glow = sc.light(V(0, 4, -12), LAVA, 40, 0)
		local stones = {}
		for i, s in { { -9, -11, 2.6 }, { -0.5, -14.5, 4.2 }, { 8, -10.5, 5.8 } } do
			local col = sc.prop("BasaltColumn")
			local top = sc.prop("HexGlow")
			top:alpha(1)
			stones[i] = { col = col, top = top, x = s[1], z = s[2], h = s[3], land = 1.3 + (i - 1) * 0.46 }
			sc.on(0.3 + i * 0.12, function()
				sc.sparks(V(s[1], 0.4, s[2]), LAVA, 16, 14, 0.5, 0.7, 30)
				sc.sfx("clack", 0.35, 0.7 + i * 0.12, 0.3)
			end)
		end
		local up = function(i: number, t: number): number
			return E.outBack(math.clamp((t - 0.3 - i * 0.12) / 0.4, 0, 1))
		end
		-- points de passage : berge, trois colonnes, retour
		local W = { V(-16, 0, -6), V(-9, 2.6, -11), V(-0.5, 4.2, -14.5), V(8, 5.8, -10.5), V(0, 0, 0) }
		local hops = { { 0.95, 1.3, 1, 2, 3.2 }, { 1.48, 1.76, 2, 3, 3.4 }, { 1.94, 2.22, 3, 4, 3.6 }, { 2.62, 3.28, 4, 5, 6.5 } }
		local toBank = sc.path({ { 0.3, 0, 0 }, { 0.55, -6, 1 }, { 0.8, -13, -2 }, { 0.95, -16, -6 } })
		sc.drive(toBank, 0.3, 0.95, { bank = 0.03 })
		local roll = E.track({ { 2.62, 0 }, { 3.24, -TAU, E.inOutSine } })
		sc.every(function(t: number)
			glow.Brightness = 2.2 * sc.smooth(0.1, 0.5, t) * (1 - sc.smooth(3.4, 3.65, t))
			for i, s in stones do
				-- la colonne s'enfonce un peu à la réception, puis coule une fois quittée
				local dip = sc.hop(t, s.land, 0.22, 0.5)
				local leave = sc.smooth(s.land + (if i == 3 then 0.45 else 0.2), s.land + (if i == 3 then 0.9 else 0.65), t)
				local hgt = s.h * up(i, t) - dip - (s.h + 0.6) * leave
				s.col:place(sc.cf(s.x, hgt - 10, s.z), V(2.3, 1, 2.3))
				local lit = sc.hop(t, s.land, 0.5, 1)
				s.top:alpha(1 - lit)
				s.top:place(sc.cf(s.x, hgt + 0.02, s.z), V(2.7, 1, 2.7))
				if leave >= 1 then
					s.col:alpha(1)
				end
			end
			if t >= 0.95 and t < 3.28 then
				local seg = hops[1]
				for _, hp in hops do
					if t >= hp[1] then
						seg = hp
					end
				end
				local k = math.clamp((t - seg[1]) / (seg[2] - seg[1]), 0, 1)
				local a, b = W[seg[3]], W[seg[4]]
				local p = a:Lerp(b, k)
				local landed = stones[seg[4] - 1]
				local dip = if k >= 1 and landed then sc.hop(t, landed.land, 0.22, 0.5) else 0
				car.x, car.z = p.X, p.Z
				car.y = p.Y + math.sin(k * math.pi) * seg[5] - dip
				local hd = sc.near(car.yaw, sc.heading(b.X - a.X, b.Z - a.Z))
				car.yaw += (hd - car.yaw) * 0.25
				car.pitch = if k < 1 then (0.5 - k) * 0.7 else 0
				car.roll = 0
				car.droll = roll(t)
				-- à l'arrêt sur une colonne : il se ramasse avant de sauter
				local crouch = if k >= 1 then math.clamp((t - seg[2]) / 0.18, 0, 1) else 0
				car.dy = -0.25 * math.sin(crouch * math.pi)
			end
			car.dy += sc.bounce(t, 3.28, 0.35, 20, 7)
		end)
		for i, s in stones do
			sc.on(s.land, function()
				sc.sparks(V(s.x, s.h + 0.5, s.z), EMBER, 40, 26, 0.45, 0.6, 40)
				sc.sparks(V(s.x, s.h + 0.5, s.z), CORE, 14, 16, 0.4, 0.4, 30)
				sc.ring(V(s.x, 0.15, s.z), CORE, 1.5, 7, 0.45, 2)
				sc.sfx("clack", 0.5, 1 + i * 0.15, 0.3)
				sc.sfx("ding", 0.3, 0.9 + i * 0.2, 0.4)
				sc.shake(0.6 + i * 0.2)
				local sp = sc.prop("LavaSplash")
				local cf = sc.cf(s.x, 0.1, s.z)
				sc.grow(sp, cf, V(3.2, 2.6, 3.2), s.land, 0.2, E.outBack)
				sc.shrink(sp, s.land + 0.25, 0.25)
			end)
		end
		sc.on(0.1, function()
			sc.sfx("sub", 0.4, 1, 1.2)
		end)
		sc.on(0.95, function()
			sc.sfx("zip", 0.4, 1, 0.4)
		end)
		sc.on(2.62, function()
			sc.sfx("whoosh", 0.6, 1.1, 0.9)
			sc.sparks(V(8, 6, -10.5), EMBER, 20, 14, 0.4, 0.5, 30)
		end)
		sc.on(3.28, function()
			sc.sparks(V(0, 0.4, 0), EMBER, 70, 34, 0.5, 0.8, 40)
			sc.dust(V(0, 0.3, 0), ROCKC, 16, 12, 2.6, 0.6)
			sc.ring(V(0, 0.1, 0), FIRE, 2, 16, 0.5, 2)
			sc.flash(FIRE, 0.25, 0.2)
			sc.shake(1.5)
			sc.sfx("boom", 0.5, 1.3, 0.7)
		end)
		sc.home(3.3, 3.55, E.outCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(-6, 6, 22) }, { 1.76, V(-2, 7, 16), E.inOutSine }, { 2.5, V(6, 6.5, 14), E.inOutSine }, { 3.3, V(0, 3.4, 20), E.inOutSine }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(-10, 1.6, -8) }, { 1.76, V(-1, 5, -13) }, { 2.5, V(7, 6.5, -10) }, { 3.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 50 }, { 2.5, 48 }, { 3.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Fire Salamander (Rare) : une salamandre de feu jaillit d'une flaque, court deux tours autour de la
-- voiture en semant des flammes, bondit par-dessus son toit et replonge ; la voiture, qui la suivait
-- des phares, finit par tourner sur elle-même.
Z.fire_salamander = {
	ground = BASALT,
	sky = DUSK,
	needs = { "Salamander", "Flame", "LavaPool" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local R = 8
		local HOLE = V(0, 0, -R - 1)
		local pool = sc.prop("LavaPool")
		sc.grow(pool, sc.cf(HOLE.X, 0.06, HOLE.Z), V(3.4, 1, 3.4), 0.1, 0.35, E.outBack)
		sc.shrink(pool, 3.35, 0.3)
		local sal = sc.prop("Salamander")
		sal:alpha(1)
		-- angle sur le cercle : part du fond (-90°), deux tours dans le sens inverse des aiguilles
		local A0 = -math.pi / 2
		local ang = E.track({ { 0.55, A0 }, { 2.45, A0 + TAU * 2, E.inOutSine } })
		local flames = {}
		for i = 1, 16 do
			local a = A0 + TAU * (i - 0.5) / 16
			local f = sc.prop("Flame")
			f:alpha(1)
			flames[i] = { p = f, a = a, t0 = 0, s = 0.9 + (i % 3) * 0.25 }
		end
		local trail = sc.flames(V(0, 0.4, 0), 1.6, 0)
		local glow = sc.light(V(0, 2, 0), FIRE, 26, 0)
		local dizzy = E.track({ { 2.9, 0 }, { 3.5, TAU, E.outCubic } })
		local lastYaw = 0
		sc.every(function(t: number)
			local sx, sy, sz, syaw, spitch = 0, 0, 0, 0, 0
			if t >= 0.4 and t < 0.55 then
				-- sort de la flaque
				local k = (t - 0.4) / 0.15
				sx, sy, sz = HOLE.X, -1.5 + 1.5 * k, HOLE.Z + 1 * k
				syaw, spitch = math.pi / 2, 0.8 * (1 - k)
			elseif t >= 0.55 and t < 2.45 then
				local a = ang(t)
				local a2 = ang(t + 0.02)
				sx, sz = math.cos(a) * R, math.sin(a) * R * 0.85
				local vx, vz = math.cos(a2) * R - sx, math.sin(a2) * R * 0.85 - sz
				syaw = math.atan2(-vx, -vz) + math.sin(t * 22) * 0.3
				sx += math.cos(a) * math.sin(t * 22) * 0.35
				-- allume les flammes sur son passage
				for _, f in flames do
					if f.t0 == 0 and ((a - f.a) % TAU) < 0.5 and a > f.a then
						f.t0 = t
					end
				end
			elseif t >= 2.45 and t < 3.0 then
				-- bond par-dessus le toit, du fond vers la caméra puis retour dans la flaque
				local k = (t - 2.45) / 0.55
				local from, to = V(0, 0, -R * 0.85), V(0, 0, R * 0.7)
				local turn = E.inOutSine(k)
				sx, sz = math.sin(turn * math.pi) * 5.5, from.Z + (to.Z - from.Z) * math.sin(k * math.pi)
				sy = math.sin(k * math.pi) * 6
				syaw = math.pi + k * TAU * 0.5 + math.pi / 2 * math.sin(k * math.pi)
				spitch = (0.5 - k) * 1.6
			elseif t >= 3.0 and t < 3.2 then
				local k = (t - 3.0) / 0.2
				sx, sy, sz = HOLE.X, -2.2 * k, HOLE.Z + 1 - k
				syaw, spitch = 0, -0.9 * k
			end
			if t >= 0.4 and t < 3.2 then
				sal:alpha(0)
				sal:place(sc.cf(sx, sy, sz) * CFrame.Angles(0, syaw, 0) * CFrame.Angles(spitch, 0, 0), 1.35)
				trail.Parent.CFrame = sc.cf(sx, sy + 0.5, sz)
				sc.rate(trail, 26)
			else
				sal:alpha(1)
				sc.rate(trail, 0)
			end
			for i, f in flames do
				if f.t0 > 0 then
					local up = E.outBack(math.clamp((t - f.t0) / 0.25, 0, 1))
					local out = sc.smooth(3.0 + i * 0.012, 3.3 + i * 0.012, t)
					local flare = 1 + 0.8 * sc.hop(t, 2.95, 0.4, 1)
					f.p:alpha(out)
					f.p:place(sc.cf(math.cos(f.a) * R, 0, math.sin(f.a) * R * 0.85) * CFrame.Angles(0, t * 3 + i, 0), V(f.s, f.s * up * flare * (1 + 0.15 * math.sin(t * 17 + i)) * (1 - out), f.s))
				end
			end
			glow.Brightness = 2 * sc.smooth(0.6, 1.2, t) * (1 - sc.smooth(3.0, 3.4, t))
			-- la voiture la suit du capot, de plus en plus vite, puis tourne sur elle-même
			if t >= 0.55 and t < 2.45 then
				local target = sc.near(lastYaw, sc.heading(sx, sz))
				lastYaw += (target - lastYaw) * 0.2
				car.yaw = lastYaw * sc.smooth(0.55, 0.8, t)
			elseif t >= 2.45 and t < 2.9 then
				car.yaw = lastYaw
				car.dpitch = -0.16 * math.sin((t - 2.45) / 0.45 * math.pi) -- il se tasse quand elle passe au-dessus
				car.dy = -0.15 * math.sin((t - 2.45) / 0.45 * math.pi)
			elseif t >= 2.9 then
				car.yaw = lastYaw
				car.dyaw = dizzy(t) + math.sin(t * 20) * 0.08 * sc.hop(t, 3.5, 0.3, 1)
			end
			car.dy += sc.hop(t, 3.2, 0.25, 0.9) + sc.bounce(t, 3.45, 0.15, 20)
		end)
		sc.home(3.5, 3.75, E.inOutCubic)
		sc.on(0.4, function()
			sc.sparks(V(HOLE.X, 0.5, HOLE.Z), LAVA, 30, 18, 0.5, 0.7, 30)
			sc.sfx("zip", 0.5, 1.4, 0.4)
			sc.sfx("shimmer", 0.3, 1.6, 1.8)
		end)
		sc.on(2.45, function()
			sc.sfx("whoosh", 0.5, 1.5, 0.7)
		end)
		sc.on(3.0, function()
			sc.sparks(V(HOLE.X, 0.5, HOLE.Z), LAVA, 40, 20, 0.5, 0.8, 30)
			sc.ring(V(HOLE.X, 0.1, HOLE.Z), CORE, 1, 7, 0.4, 2)
			sc.sfx("suck", 0.4, 1.4, 0.5)
			sc.ring(V(0, 0.1, 0), FIRE, R - 1, R + 5, 0.5, 2)
			sc.sfx("powered", 0.35, 1.5, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(2, 9, 24) }, { 2.3, V(-3, 8, 25), E.inOutSine }, { 2.8, V(0, 2.6, 22), E.inOutSine }, { 3.6, V(0, 3.6, 21) }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 0.8, -1) }, { 2.3, V(0, 0.8, -1) }, { 2.8, V(0, 3.4, 0) }, { 3.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 50 }, { 2.3, 50 }, { 2.8, 46 }, { 3.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Smokestack Hauler (Rare) : à chaque à-coup du moteur il souffle un anneau de fumée ; les anneaux
-- montent, se changent en nuages, se rassemblent en orage de cendres qui le fait sursauter, puis
-- tout retombe en neige grise pendant son tour d'honneur.
Z.smokestack_hauler = {
	ground = ASHGROUND,
	sky = SMOG,
	needs = { "SmokeRing", "SmokeCloud" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local _, _, H = carSize(sc)
		local puffs = {}
		for i = 1, 5 do
			local ring = sc.prop("SmokeRing")
			local cloud = sc.prop("SmokeCloud")
			ring:tint(C(206, 200, 204))
			ring:alpha(1)
			cloud:alpha(1)
			local t0 = 0.32 + (i - 1) * 0.26
			local side = if i % 2 == 0 then 1 else -1
			puffs[i] = { ring = ring, cloud = cloud, t0 = t0, x = side * (2 + i * 1.5), y = 7.5 + (i % 3) * 2, z = -2 - (i % 2) * 3 }
			sc.on(t0, function()
				sc.sfx("low", 0.35, 1.5 + i * 0.1, 0.25)
				sc.dust(V(0, H + 0.6, 0), C(90, 88, 92), 6, 5, 1.6, 0.5)
			end)
		end
		local MERGE = V(0, 11.5, -4)
		local ash = sc.sparks(V(0, 14, -3), C(170, 166, 166), 0, 5, 0.5, 2.2, 5)
		ash.Parent.Size = V(40, 0.5, 26)
		ash.EmissionDirection = Enum.NormalId.Bottom
		local lap = sc.path({ { 3.0, 0, 0 }, { 3.2, 5, 2 }, { 3.4, 6, -3 }, { 3.58, 1.5, -4.5 }, { 3.72, -1, -2 }, { 3.82, 0, 0 } })
		sc.drive(lap, 3.0, 3.82, { bank = 0.03 })
		sc.home(3.82, 3.9)
		sc.every(function(t: number)
			-- à-coups : la caisse s'écrase puis rebondit à chaque anneau
			local chug = 0
			for _, p in puffs do
				chug += sc.hop(t, p.t0 - 0.06, 0.2, 1)
			end
			car.dy = -0.22 * chug + sc.hop(t, 2.46, 0.3, 1.8) + sc.bounce(t, 2.76, 0.25, 20)
			car.dpitch = 0.05 * chug
			car.droll = math.sin(t * 40) * 0.05 * sc.hop(t, 2.46, 0.4, 1)
			for i, p in puffs do
				local age = t - p.t0
				if age >= 0 and t < 1.85 then
					-- anneau qui monte en s'élargissant et en tournant
					local k = math.clamp(age / 1.2, 0, 1)
					local pos = V(0, H + 0.6, 0):Lerp(V(p.x, p.y, p.z), E.outCubic(k))
					p.ring:alpha(0.05 + 0.2 * k)
					p.ring:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(0.5 + 0.25 * math.sin(t * 3 + i), t * 1.4, 0.2 * math.cos(t * 2.4 + i)), 0.7 + 3.3 * E.outCubic(k))
				elseif t >= 1.85 and t < 2.95 then
					-- nuage qui rejoint les autres
					p.ring:alpha(1)
					local k = E.inOutSine(math.clamp((t - 1.95) / 0.45, 0, 1))
					local pos = V(p.x, p.y, p.z):Lerp(MERGE + V((i - 3) * 2.6, (i % 2) * 1.2, (i % 3) - 1), k)
					local dark = sc.smooth(2.1, 2.45, t)
					p.cloud:tint(C(196, 190, 194):Lerp(C(74, 68, 78), dark))
					p.cloud:alpha(0.08 + 0.92 * sc.smooth(2.75, 2.95, t))
					p.cloud:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(0, i, 0), (0.75 + 0.5 * E.outBack(math.clamp((t - 1.85) / 0.25, 0, 1))) * (1 + 0.04 * math.sin(t * 30 + i) * dark))
				else
					p.ring:alpha(1)
					p.cloud:alpha(1)
				end
			end
		end)
		sc.on(0.1, function()
			sc.sfx("powered", 0.35, 0.6, 1.6)
		end)
		sc.on(1.85, function()
			for _, p in puffs do
				sc.dust(V(p.x, p.y, p.z), C(120, 118, 124), 10, 6, 3.2, 0.6)
			end
			sc.sfx("suck", 0.4, 0.7, 0.6)
		end)
		for i, bt in { 2.46, 2.62 } do
			sc.on(bt, function()
				local x = if i == 1 then 5 else -6
				sc.bolt(MERGE + V(x * 0.4, -1, 0), V(x, 0, 2 - i * 2), C(255, 170, 70), 0.45, 0.22, 2.2)
				sc.sparks(V(x, 0.4, 2 - i * 2), EMBER, 30, 22, 0.45, 0.6, 40)
				sc.ring(V(x, 0.1, 2 - i * 2), FIRE, 1, 8, 0.35, 2)
				sc.flash(C(255, 200, 140), 0.35, 0.18)
				sc.shake(1.4)
				sc.sfx("thunder", 0.5, 1.2, 0.9)
			end)
		end
		sc.on(2.8, function()
			sc.rate(ash, 130)
			sc.dust(MERGE, C(120, 118, 124), 50, 16, 5, 1.0)
			sc.sfx("whoosh", 0.4, 0.7, 1)
		end)
		sc.on(3.5, function()
			sc.rate(ash, 0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(-3, 2.6, 21) }, { 1.9, V(-2, 2.2, 23), E.inOutSine }, { 2.7, V(3, 2.6, 23) }, { 3.2, V(2, 6, 24), E.inOutSine }, { 3.82, V(0, 3.6, 21) }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 5, -1) }, { 1.9, V(0, 7, -2) }, { 2.7, V(0, 6, -2) }, { 3.2, V(2, 2, -1) }, { 3.82, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 52 }, { 1.9, 58 }, { 3.2, 50 }, { 3.82, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Basalt Bruiser (Épique) : il se cabre et frappe le sol, un premier cercle d'orgues de basalte
-- jaillit ; second coup, un second cercle plus haut ; une colonne le soulève au centre, il rugit, puis
-- saute et son atterrissage fait tout s'écrouler en vague.
Z.basalt_bruiser = {
	ground = BASALT,
	sky = HELL,
	needs = { "BasaltColumn", "BasaltCluster", "HexGlow", "RockChunk_1", "RockChunk_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		local cols = {}
		for i = 1, 8 do -- premier cercle : colonnes seules
			local a = (i - 0.5) / 8 * TAU
			-- côté caméra, les colonnes restent basses : la voiture doit rester visible
			local h = if math.sin(a) > 0.2 then 1.1 + (i % 2) * 0.6 else 4.5 + (i % 3) * 1.4
			local p = sc.prop("BasaltColumn")
			local g = sc.prop("HexGlow")
			g:alpha(1)
			cols[#cols + 1] = { p = p, g = g, x = math.cos(a) * 8.5, z = math.sin(a) * 7 - 1, h = h, t0 = 0.72 + i * 0.045, a = a, r = 8.5, s = V(1.25, 1, 1.25), full = 10, gs = 1.45 }
		end
		for i = 1, 7 do -- second cercle : grappes d'orgues, plus hautes au fond
			local a = math.pi + (i - 1) / 6 * math.pi -- demi-cercle arrière
			local back = math.sin(a) < -0.3
			local p = sc.prop("BasaltCluster")
			local s = if back then 1.7 else 1.25
			cols[#cols + 1] = { p = p, x = math.cos(a) * 15.5, z = math.sin(a) * 12 - 2, h = 9 * s, t0 = 1.72 + i * 0.05, a = a, r = 15.5, s = V(s, s, s), full = 9 * s, yaw = i * 1.1 }
		end
		local lift = sc.prop("BasaltCluster")
		lift:place(sc.cf(0, -12, 0), 1.2)
		local liftGlow = sc.prop("HexGlow")
		liftGlow:alpha(1)
		local LH = 9 * 1.2
		local liftY = E.track({ { 2.35, 0 }, { 2.9, 7.2, E.outBack }, { 3.5, 7.2 } })
		local roar = sc.light(V(0, 9, 2), C(255, 200, 130), 30, 0)
		local turn = E.track({ { 2.9, 0 }, { 3.5, sc.near(0, sc.heading(0, 1)), E.inOutSine } })
		local pulse = E.track({ { 3.1, 0 }, { 3.22, 1 }, { 3.45, 0 } })
		local wreck = 99
		sc.every(function(t: number)
			-- 1er coup (0,72), 2e coup (1,72), montée (2,35 → 2,9), saut (3,5 → 3,95)
			car.dpitch = -0.32 * sc.hop(t, 0.3, 0.42, 1) - 0.4 * sc.hop(t, 1.25, 0.47, 1)
			car.dy = sc.hop(t, 0.3, 0.42, 1.2) + sc.hop(t, 1.25, 0.47, 2.6) + sc.bounce(t, 0.72, 0.25, 22) + sc.bounce(t, 1.72, 0.3, 22) + sc.bounce(t, 3.95, 0.45, 20, 6)
			if t >= 2.35 and t < 3.5 then
				car.y = liftY(t)
				car.yaw = turn(t)
				car.droll = math.sin(t * 44) * 0.04 * pulse(t)
				car.dpitch = -0.18 * pulse(t)
			elseif t >= 3.5 and t < 3.95 then
				local k = (t - 3.5) / 0.45
				car.y = 7.2 * (1 - k * k) + math.sin(k * math.pi) * 3
				car.z = 5 * math.sin(k * math.pi) * 0.4
				car.dpitch = k * 0.5 - 0.25
			elseif t >= 3.95 then
				car.y = 0
				car.z = 0
			end
			local ly = if t < 3.5 then liftY(t) else 7.2 - 14 * E.inCubic(math.clamp((t - 3.5) / 0.4, 0, 1))
			if t >= 2.3 and t < 3.95 then
				lift:place(sc.cf(0, ly - LH, 0), 1.2)
				liftGlow:alpha(1 - 0.9 * sc.smooth(2.9, 3.1, t) * (1 - sc.smooth(3.5, 3.6, t)))
				liftGlow:place(sc.cf(0, ly + 0.03, 0), 1.45)
			elseif t >= 3.95 then
				lift:alpha(1)
				liftGlow:alpha(1)
			end
			roar.Brightness = 3 * pulse(t)
			for _, c in cols do
				local up = E.outBack(math.clamp((t - c.t0) / 0.26, 0, 1))
				-- écroulement en vague depuis le centre, à l'atterrissage
				local fall = E.inCubic(math.clamp((t - 3.95 - c.r * 0.012) / 0.32, 0, 1))
				local top = c.h * up * (1 - fall) - (if fall > 0 then 1.5 * fall else 0)
				c.p:place(sc.cf(c.x, top - c.full, c.z) * CFrame.Angles(0, c.yaw or 0, 0), c.s)
				if c.g then
					local lit = sc.smooth(2.9, 3.2, t) * (1 - sc.smooth(3.9, 4.0, t))
					c.g:alpha(1 - 0.9 * lit)
					c.g:place(sc.cf(c.x, top + 0.03, c.z), c.gs)
				end
				if fall >= 1 then
					c.p:alpha(1)
				end
			end
			if t >= 3.95 and wreck == 99 then
				wreck = t
			end
		end)
		for _, c in cols do
			sc.on(c.t0, function()
				sc.dust(V(c.x, 0.5, c.z), ROCKC, 8, 9, 2.6, 0.6)
				sc.sparks(V(c.x, 0.5, c.z), EMBER, 8, 16, 0.4, 0.5, 40)
			end)
		end
		for i, st in { 0.72, 1.72 } do
			sc.on(st, function()
				sc.ring(V(0, 0.1, 0), FIRE, 2, 12 + i * 8, 0.5, 3)
				sc.dust(V(0, 0.4, 0), ROCKC, 24, 14, 3, 0.6)
				sc.shake(1.4 + i * 0.6)
				sc.flash(FIRE, 0.15 + i * 0.1, 0.2)
				sc.sfx("bighit", 0.45 + i * 0.1, 0.8, 0.9)
				sc.sfx("sub", 0.5, 0.9 + i * 0.1, 0.9)
			end)
		end
		sc.on(2.35, function()
			sc.sfx("riser", 0.4, 0.7, 0.7)
			sc.dust(V(0, 0.4, 0), ROCKC, 30, 12, 3.4, 0.8)
			sc.shake(1.2)
		end)
		sc.on(3.12, function()
			sc.ring(V(0, 0.2, 0), C(255, 210, 150), 6, 30, 0.6, 3)
			sc.sparks(V(0, 8.6, 0), CORE, 50, 30, 0.5, 0.8, 10)
			sc.sfx("thunder", 0.5, 0.7, 1.2)
			sc.sfx("powered", 0.5, 0.6, 0.6)
			sc.shake(1.6)
		end)
		sc.on(3.95, function()
			sc.debris(V(0, 1.5, 0), 16, { "RockChunk_1", "RockChunk_2" }, ROCKC, 36, 1.2, 1.0)
			sc.sparks(V(0, 1, 0), EMBER, 110, 46, 0.5, 1.0, 40)
			sc.dust(V(0, 1, 0), ROCKC, 70, 30, 6, 1.0)
			sc.ring(V(0, 0.1, 0), FIRE, 3, 34, 0.65, 4)
			sc.ring(V(0, 0.1, 0), CORE, 2, 22, 0.45, 2, 0.08)
			sc.flash(C(255, 200, 150), 0.55, 0.35)
			sc.shake(3)
			sc.sfx("boom", 0.7, 0.7, 1.4)
			sc.sfx("bighit", 0.6, 0.6, 1.2)
		end)
		sc.home(4.0, 4.35, E.inOutCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(-4, 2.2, 19) }, { 1.7, V(5, 3, 24), E.inOutSine }, { 2.9, V(-6, 4, 26), E.inOutSine }, { 3.45, V(-3, 9, 22), E.inOutSine }, { 3.95, V(0, 3, 24), E.inCubic }, { 4.4, V(0, 3.6, 21) }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.7, V(0, 2, 0) }, { 1.7, V(0, 3, -2) }, { 2.9, V(0, 7, -1) }, { 3.45, V(0, 8.4, 0) }, { 3.95, V(0, 2, 0) }, { 4.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.7, 46 }, { 1.7, 54 }, { 2.9, 56 }, { 3.45, 46 }, { 3.95, 58 }, { 4.4, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Eruption Rover (Épique) : le sol se fissure, un cratère se soulève sous ses roues et un geyser de
-- lave le propulse tout en haut ; il y tourne en équilibre sous la pluie de bombes, puis le geyser
-- retombe et il redescend en salto.
Z.eruption_rover = {
	ground = BASALT,
	sky = HELL,
	needs = { "Crater", "Geyser", "LavaSplash", "LavaBomb", "RockChunk_1" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		local crater = sc.prop("Crater")
		local ccf = sc.cf(0, 0.02, 0)
		crater:place(ccf, V(0.01, 0.01, 0.01))
		sc.span(0.5, 1.0, function(k: number)
			crater:place(ccf, V(8 * math.max(0.01, k), 6 * math.max(0.01, k), 8 * math.max(0.01, k)))
		end, E.outBack)
		sc.span(4.05, 4.4, function(k: number)
			crater:place(ccf, V(8, 6 * math.max(0.01, 1 - k), 8) * V(1 - 0.6 * k, 1, 1 - 0.6 * k))
			if k >= 1 then
				crater:alpha(1)
			end
		end, E.inCubic)
		for i = 1, 5 do -- fissures incandescentes
			sc.on(0.12 + i * 0.07, function()
				local a = i * 1.26
				sc.bolt(V(0, 0.15, 0), V(math.cos(a) * (7 + i), 0.15, math.sin(a) * (5 + i)), C(255, 150, 50), 0.4, 0.9, 1.6)
				sc.sfx("clack", 0.35, 0.6 + i * 0.08, 0.3)
				sc.shake(0.4 + i * 0.12)
			end)
		end
		local geyser = sc.prop("Geyser")
		geyser:alpha(1)
		local splash = sc.prop("LavaSplash")
		splash:alpha(1)
		local TOP = 13
		local gh = E.track({ { 1.1, 0.02 }, { 1.45, 1.08, E.outBack }, { 1.7, 1 }, { 3.05, 1 }, { 3.3, 0.02, E.inCubic } })
		local glow = sc.light(V(0, 8, 2), LAVA, 46, 0)
		local rain = embers(sc, 0)
		local flip = E.track({ { 3.05, 0 }, { 3.6, TAU, E.inOutSine } })
		sc.every(function(t: number)
			-- avant l'éruption : il tressaute sur le sol qui gonfle
			car.dy = math.abs(math.sin(t * 26)) * 0.3 * sc.smooth(0.15, 0.9, t) * (1 - sc.smooth(1.05, 1.1, t))
			car.droll = math.sin(t * 33) * 0.06 * sc.smooth(0.15, 0.9, t) * (1 - sc.smooth(1.05, 1.1, t))
			if t >= 0.5 and t < 1.1 then
				car.y = 1.2 * E.outBack(math.clamp((t - 0.5) / 0.5, 0, 1))
			elseif t >= 1.1 and t < 3.05 then
				local h = gh(t)
				car.y = 1.2 + (TOP * h - 1.2) * sc.smooth(1.1, 1.4, t) + math.sin(t * 9) * 0.35 * sc.smooth(1.5, 1.8, t)
				car.yaw = (t - 1.1) * 3.6
				car.droll = math.sin(t * 5.5) * 0.2 * sc.smooth(1.4, 1.7, t)
				car.dpitch = math.cos(t * 4.3) * 0.16 * sc.smooth(1.4, 1.7, t)
			elseif t >= 3.05 and t < 3.6 then
				local k = (t - 3.05) / 0.55
				car.y = TOP * (1 - k * k)
				car.yaw = sc.near(0, (3.05 - 1.1) * 3.6) + (0 - sc.near(0, (3.05 - 1.1) * 3.6)) * E.inOutSine(k)
				car.dpitch = flip(t)
			elseif t >= 3.6 then
				car.y = 0
				car.yaw = 0
				car.dy = sc.bounce(t, 3.6, 0.5, 20, 6)
			end
			if t >= 1.1 and t < 3.32 then
				geyser:alpha(0)
				geyser:place(sc.cf(math.sin(t * 40) * 0.08, 0, 0) * CFrame.Angles(0, t * 2, 0), V(1.15, gh(t), 1.15))
				splash:alpha(0)
				splash:place(sc.cf(0, 0.6, 0) * CFrame.Angles(0, -t * 1.5, 0), V(5.2, 2.5 + math.sin(t * 13) * 0.5, 5.2) * math.min(1, gh(t) * 2))
			elseif t >= 3.32 then
				geyser:alpha(1)
				splash:alpha(1)
			end
			glow.Brightness = 2.6 * sc.smooth(1.1, 1.4, t) * (1 - sc.smooth(3.1, 3.5, t)) + 0.8 * sc.smooth(0.2, 1.0, t) * (1 - sc.smooth(1.1, 1.2, t))
		end)
		sc.on(0.12, function()
			sc.sfx("sub", 0.6, 0.7, 1.6)
			sc.sfx("riserLong", 0.4, 1.1, 1.1)
		end)
		sc.on(1.1, function()
			sc.flash(C(255, 190, 110), 0.6, 0.35)
			sc.shake(3)
			sc.ring(V(0, 0.2, 0), FIRE, 3, 32, 0.6, 4)
			sc.debris(V(0, 2, 0), 9, { "LavaBomb" }, nil, 40, 0.7, 1.4)
			sc.debris(V(0, 2, 0), 8, { "RockChunk_1" }, ROCKC, 34, 0.8, 1.2)
			sc.sparks(V(0, 2, 0), LAVA, 120, 50, 0.6, 1.2, 40)
			sc.sfx("boom", 0.75, 0.7, 1.5)
			sc.sfx("bighit", 0.6, 0.7, 1.2)
			sc.rate(rain, 70)
		end)
		for i, bt in { 1.7, 2.1, 2.5, 2.85 } do
			sc.on(bt, function()
				sc.debris(V(0, TOP * 0.85, 0), 3, { "LavaBomb" }, nil, 26, 0.6, 1.2)
				sc.sparks(V(0, TOP, 0), CORE, 26, 26, 0.5, 0.8, 30)
				sc.sfx("low", 0.3, 1.3 + i * 0.1, 0.4)
				sc.shake(0.7)
			end)
		end
		sc.on(3.05, function()
			sc.sfx("whoosh", 0.6, 0.8, 0.8)
			sc.rate(rain, 0)
		end)
		sc.on(3.6, function()
			sc.sparks(V(0, 0.6, 0), LAVA, 80, 36, 0.5, 0.9, 40)
			sc.dust(V(0, 0.5, 0), ROCKC, 40, 20, 4.5, 0.9)
			sc.ring(V(0, 0.2, 0), CORE, 2, 20, 0.5, 3)
			sc.flash(FIRE, 0.3, 0.25)
			sc.shake(2)
			sc.sfx("boom", 0.5, 1.2, 0.8)
		end)
		sc.home(3.7, 4.0)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(3, 2.4, 18) }, { 1.5, V(5, 5, 26), E.outCubic }, { 2.9, V(-6, 11, 25), E.inOutSine }, { 3.6, V(-2, 4, 24), E.inOutSine }, { 4.3, V(0, 3.6, 21) }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 1.8, 0) }, { 1.5, V(0, 9, 0) }, { 2.9, V(0, 10.5, 0) }, { 3.6, V(0, 2.5, 0) }, { 4.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 40 }, { 1.5, 60, E.outCubic }, { 2.9, 54 }, { 3.6, 50 }, { 4.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Magma Interceptor (Épique) : un portail de magma s'ouvre à droite ; il recule, s'y engouffre à
-- pleine vitesse, ressort par un second portail au fond à gauche et finit sur un long freinage tenu.
Z.magma_interceptor = {
	ground = BASALT,
	sky = HELL,
	needs = { "Portal" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		-- portail A : à droite, sa face regarde vers la gauche ; portail B : au fond à gauche, regarde à droite
		local A = { p = sc.prop("Portal"), cf = sc.cf(15, 0, -1) * CFrame.Angles(0, math.pi / 2, 0), t0 = 0.15, t1 = 1.95 }
		local B = { p = sc.prop("Portal"), cf = sc.cf(-17, 0, -15) * CFrame.Angles(0, -math.pi / 2, 0), t0 = 1.7, t1 = 3.1 }
		for _, P in { A, B } do
			P.p:place(P.cf, V(0.01, 0.01, 0.01))
			P.p:alpha(1)
			P.light = sc.light((P.cf * CFrame.new(0, 5.6, 0)).Position - sc.cf(0, 0, 0).Position, LAVA, 30, 0)
			sc.on(P.t0, function()
				sc.sfx("riser", 0.35, 0.8, 0.8)
				sc.sfx("shimmer", 0.3, 0.7, 1.2)
			end)
		end
		local swirlA, swirlB = A.p:part("swirl"), B.p:part("swirl")
		sc.every(function(t: number)
			for _, P in { A, B } do
				local open = E.outBack(math.clamp((t - P.t0) / 0.45, 0, 1)) * (1 - E.inCubic(math.clamp((t - P.t1) / 0.3, 0, 1)))
				if t >= P.t0 and open > 0.01 then
					P.p:alpha(0)
					P.p:place(P.cf, V(open, open, 1))
					P.open = open
					P.light.Brightness = 2.4 * open
				elseif t > P.t1 + 0.3 then
					P.p:alpha(1)
					P.light.Brightness = 0
				end
			end
			-- le tourbillon tourne dans son plan
			for i, sw in { swirlA, swirlB } do
				local P = if i == 1 then A else B
				local h = 5.6 * (P.open or 0)
				sw.CFrame = P.cf * CFrame.new(0, h, 0) * CFrame.Angles(0, 0, t * 5 * (if i == 1 then 1 else -1)) * CFrame.new(0, -h, 0) * (P.cf:Inverse() * sw.CFrame)
			end
		end)
		-- recul, lancement, traversée, sortie et freinage
		local back = sc.path({ { 0.45, 0, 0 }, { 0.75, -6, -0.6 }, { 1.05, -11, -1 } })
		sc.drive(back, 0.45, 1.05, { reverse = true })
		local launch = sc.path({ { 1.3, -11, -1 }, { 1.62, 15, -1 } })
		sc.drive(launch, 1.3, 1.62, {})
		local out = sc.path({ { 2.2, -17, -15 }, { 2.45, 2, -15 }, { 2.75, 12, -11 }, { 3.1, 12.5, -2 }, { 3.5, 6, 3 }, { 3.85, 0, 0 } })
		sc.drive(out, 2.2, 3.85, { bank = 0.04, drift = function(t: number)
			return sc.smooth(2.5, 2.75, t) * (1 - sc.smooth(3.5, 3.85, t)) * 1.25
		end })
		sc.home(3.85, 4.1, E.outCubic)
		local streak = sc.sparks(V(0, 1, 0), CORE, 0, 4, 0.4, 0.35, 0)
		local brake = sc.dust(V(0, 0.3, 0), C(90, 80, 80), 0, 8, 2.4, 0.6)
		local skid = sc.sparks(V(0, 0.3, 0), EMBER, 0, 14, 0.35, 0.4, 30)
		sc.every(function(t: number)
			car.hide = if t > 1.6 and t < 2.22 then 1 else 0
			car.dpitch = -0.14 * sc.smooth(1.05, 1.28, t) * (1 - sc.smooth(1.3, 1.4, t)) + 0.1 * sc.smooth(2.5, 2.8, t) * (1 - sc.smooth(3.6, 3.85, t))
			car.droll = math.sin(t * 52) * 0.03 * sc.smooth(1.05, 1.28, t) * (1 - sc.smooth(1.3, 1.34, t))
			car.dy = sc.bounce(t, 3.85, 0.18, 20)
			streak.Parent.CFrame = sc.cf(car.x, 1, car.z)
			sc.rate(streak, if (t > 1.3 and t < 1.62) or (t > 2.2 and t < 2.6) then 160 else 0)
			brake.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			skid.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(brake, if t > 2.55 and t < 3.7 then 50 else 0)
			sc.rate(skid, if t > 2.55 and t < 3.7 then 70 else 0)
		end)
		sc.on(1.08, function()
			sc.sfx("powered", 0.5, 0.8, 0.4)
		end)
		sc.on(1.3, function()
			sc.sfx("whoosh", 0.8, 1.1, 0.5)
			sc.dust(V(-11, 0.4, -1), ROCKC, 20, 16, 3, 0.5)
			sc.ring(V(-11, 0.1, -1), FIRE, 1, 9, 0.3, 2)
		end)
		sc.on(1.6, function()
			sc.flash(C(255, 180, 100), 0.5, 0.25)
			sc.sparks(V(15, 5, -1), CORE, 70, 34, 0.5, 0.7, 6)
			sc.ring(V(13, 0.1, -1), LAVA, 2, 16, 0.4, 3)
			sc.shake(1.8)
			sc.sfx("suck", 0.6, 1.3, 0.5)
			sc.sfx("bighit", 0.5, 1.3, 0.8)
		end)
		sc.on(2.2, function()
			sc.flash(C(255, 200, 120), 0.5, 0.25)
			sc.sparks(V(-17, 5, -15), CORE, 80, 40, 0.5, 0.8, 6)
			sc.ring(V(-15, 0.1, -15), LAVA, 2, 18, 0.45, 3)
			sc.shake(2)
			sc.sfx("boom", 0.6, 1.2, 0.8)
			sc.sfx("whoosh", 0.7, 1.4, 0.7)
		end)
		sc.on(2.55, function()
			sc.sfx("zip", 0.5, 0.7, 1.0)
		end)
		sc.on(3.85, function()
			sc.ring(V(0, 0.1, 0), FIRE, 2, 13, 0.45, 2)
			sc.sparks(V(0, 0.4, 0), EMBER, 30, 18, 0.4, 0.6, 30)
			sc.sfx("ding", 0.4, 0.9, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(-4, 4, 24) }, { 1.6, V(2, 3.4, 22), E.inOutSine }, { 2.2, V(-4, 5, 16), E.inOutCubic }, { 3.1, V(4, 5, 17), E.inOutSine }, { 3.9, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 2.4, -1) }, { 1.6, V(13, 3.5, -1) }, { 2.2, V(-13, 3.5, -14) }, { 3.1, V(9, 1.6, -5) }, { 3.9, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 52 }, { 1.6, 50 }, { 2.2, 52 }, { 3.1, 46 }, { 3.9, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Vulcan Fang (Épique) : deux mâchoires de roche sortent du sol de chaque côté ; quand les bombes de
-- lave tombent du ciel elles se referment sur lui et encaissent, puis se rouvrent d'un coup ; il en
-- sort en dérapage pendant qu'elles claquent derrière lui.
Z.vulcan_fang = {
	ground = BASALT,
	sky = HELL,
	needs = { "Jaw", "LavaBomb", "RockChunk_1", "RockChunk_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		local JS = 1.05
		local jawA, jawB = sc.prop("Jaw"), sc.prop("Jaw")
		-- angle d'ouverture : 1,75 rad = enfouies, 0,85 = ouvertes, 0 = fermées
		local open = E.track({
			{ 0.2, 1.75 }, { 0.85, 0.85, E.outBack }, { 1.35, 0.95 }, { 1.5, 0, E.inCubic }, { 2.55, 0 }, { 2.75, 1.0, E.outBack },
			{ 3.3, 0.9 }, { 3.42, 0.3, E.inCubic }, { 3.55, 0.9, E.outCubic }, { 3.67, 0.3, E.inCubic }, { 3.8, 0.9, E.outCubic }, { 4.3, 1.8, E.inCubic },
		})
		local veins = E.track({ { 1.5, 0 }, { 2.5, 1 }, { 2.8, 0.3 }, { 4.2, 0 } })
		local hits = { { 1.75, -3.2, 1 }, { 1.95, 3.6, -2 }, { 2.15, -1.2, -3 }, { 2.35, 2.2, 2.5 } }
		local bombs = {}
		for i, h in hits do
			local b = sc.prop("LavaBomb")
			b:alpha(1)
			bombs[i] = b
		end
		local glow = sc.light(V(0, 9, 4), LAVA, 34, 0)
		sc.every(function(t: number)
			local a = open(t)
			local jolt = 0
			for _, h in hits do
				jolt += sc.hop(t, h[1], 0.14, 1)
			end
			local shiver = math.sin(t * 70) * 0.012 * jolt
			jawA:place(sc.cf(0, -0.25 * jolt, 0) * CFrame.Angles(0, 0, a + shiver), JS)
			jawB:place(sc.cf(0, -0.25 * jolt, 0) * CFrame.Angles(0, 0, -a - shiver) * CFrame.Angles(0, math.pi, 0), JS)
			local v = veins(t)
			jawA:tint(C(120, 30, 10):Lerp(C(255, 190, 80), v), "glow")
			jawB:tint(C(120, 30, 10):Lerp(C(255, 190, 80), v), "glow")
			if a >= 1.74 and t > 4 then
				jawA:alpha(1)
				jawB:alpha(1)
			end
			for i, h in hits do
				local k = (t - (h[1] - 0.5)) / 0.5
				if k > 0 and k < 1 then
					bombs[i]:alpha(0)
					bombs[i]:place(sc.cf(h[2] + 14 * (1 - k) * (if i % 2 == 0 then 1 else -1), 8 + 26 * (1 - k), h[3] - 6 * (1 - k)) * CFrame.Angles(t * 6, t * 4, 0), 1.3)
				else
					bombs[i]:alpha(1)
				end
			end
			glow.Brightness = 1.2 * sc.smooth(1.5, 2.5, t) * (1 - sc.smooth(2.6, 3.0, t)) + 2.2 * jolt
			-- la voiture : lève le nez vers le ciel, se tasse à chaque impact, puis sort
			car.dpitch = -0.14 * sc.smooth(0.9, 1.3, t) * (1 - sc.smooth(1.45, 1.6, t))
			car.dy = -0.2 * jolt + sc.hop(t, 2.62, 0.3, 1.4)
			car.droll = math.sin(t * 60) * 0.03 * jolt
		end)
		for i, h in hits do
			sc.on(h[1], function()
				sc.debris(V(h[2], 8, h[3]), 5, { "RockChunk_1", "RockChunk_2" }, ROCKC, 22, 0.6, 0.8)
				sc.sparks(V(h[2], 8, h[3]), LAVA, 50, 34, 0.55, 0.8, 40)
				sc.sparks(V(h[2], 8, h[3]), CORE, 20, 20, 0.5, 0.5, 20)
				sc.ring(V(h[2], 8.4, h[3]), FIRE, 1, 9, 0.35, 2)
				sc.flash(C(255, 170, 90), 0.3, 0.18)
				sc.shake(1.6)
				sc.sfx("boom", 0.55, 0.9 + i * 0.08, 0.7)
			end)
		end
		sc.on(0.2, function()
			sc.sfx("sub", 0.5, 0.8, 1.2)
			sc.dust(V(-7, 0.5, 0), ROCKC, 24, 10, 3.6, 0.8)
			sc.dust(V(7, 0.5, 0), ROCKC, 24, 10, 3.6, 0.8)
			sc.shake(1)
		end)
		sc.on(1.2, function()
			sc.sfx("riser", 0.4, 0.9, 0.5)
		end)
		sc.on(1.5, function()
			sc.sfx("clack", 0.8, 0.5, 0.5)
			sc.sfx("bighit", 0.5, 0.7, 0.8)
			sc.shake(2)
			sc.sparks(V(0, 7.6, 0), EMBER, 40, 22, 0.4, 0.6, 30)
			sc.dust(V(0, 7, 0), ROCKC, 16, 10, 2.6, 0.6)
		end)
		sc.on(2.55, function()
			sc.sfx("thunder", 0.5, 0.6, 1.2)
			sc.sfx("whoosh", 0.6, 0.7, 0.8)
			sc.ring(V(0, 0.2, 0), FIRE, 3, 30, 0.6, 3)
			sc.flash(FIRE, 0.35, 0.3)
			sc.shake(1.8)
		end)
		for _, ct in { 3.42, 3.67 } do
			sc.on(ct, function()
				sc.sfx("clack", 0.6, 0.7, 0.3)
				sc.sparks(V(0, 5.5, 0), EMBER, 16, 16, 0.4, 0.4, 30)
				sc.shake(0.7)
			end)
		end
		local exit = sc.path({ { 2.9, 0, 0 }, { 3.2, 0, 9 }, { 3.45, 4, 12 }, { 3.7, 6.5, 8 }, { 3.95, 4, 2 }, { 4.2, 0, 0 } })
		sc.drive(exit, 2.9, 4.2, { bank = 0.03, drift = function(t: number)
			return sc.smooth(3.2, 3.4, t) * (1 - sc.smooth(3.95, 4.2, t)) * 1.1
		end })
		sc.home(4.2, 4.42, E.outCubic)
		sc.on(2.9, function()
			sc.sfx("powered", 0.4, 1, 0.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 3, 26) }, { 1.5, V(0, 2.4, 22), E.inOutSine }, { 2.5, V(4, 4, 27), E.inOutSine }, { 3.2, V(-7, 4.5, 28), E.inOutSine }, { 4.25, V(0, 3.6, 21), E.inOutSine }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 3, 0) }, { 1.5, V(0, 3.6, 0) }, { 2.5, V(0, 5, 0) }, { 3.2, V(1, 2.5, 5) }, { 4.25, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 54 }, { 1.5, 48 }, { 2.5, 56 }, { 3.2, 52 }, { 4.25, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Phoenix Blaze (Légendaire) : les braises se rassemblent en un œuf de feu derrière lui ; l'œuf
-- éclate, un phénix s'élève, déploie ses ailes et bat trois fois, puis plonge par-dessus la voiture,
-- remonte en chandelle et se défait en pluie de plumes de braise.
Z.phoenix_blaze = {
	ground = BASALT,
	sky = HELL,
	needs = { "Phoenix", "PhoenixWing", "PhoenixTail", "Feather", "Orb", "Ember" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		local NEST = V(0, 4, -13)
		-- les braises convergent vers l'œuf
		local motes = {}
		for i = 1, 14 do
			local e = sc.prop("Ember")
			local a = i / 14 * TAU
			motes[i] = { p = e, from = V(math.cos(a) * (18 + (i % 3) * 4), 0.4 + (i % 4) * 2, NEST.Z + math.sin(a) * 9), d = (i % 5) * 0.06 }
			e:alpha(1)
		end
		local egg = sc.prop("Orb")
		egg:set({ Material = Enum.Material.Neon, Transparency = 0.1 })
		egg:tint(C(255, 150, 40))
		egg:alpha(1)
		local body, wingL, wingR, tail = sc.prop("Phoenix"), sc.prop("PhoenixWing"), sc.prop("PhoenixWing"), sc.prop("PhoenixTail")
		for _, p in { body, wingL, wingR, tail } do
			p:alpha(1)
		end
		local PS = 1.5
		-- trajectoire du phénix : monte, plane, plonge vers la caméra par-dessus la voiture, remonte
		local px = E.track({ { 1.25, 0 }, { 3.2, 0 }, { 3.9, 0 }, { 4.45, 0 } })
		local py = E.track({ { 1.25, NEST.Y }, { 2.0, 13, E.outCubic }, { 3.2, 13.5 }, { 3.75, 6.2, E.inOutSine }, { 4.45, 21, E.inCubic } })
		local pz = E.track({ { 1.25, NEST.Z }, { 2.0, -11 }, { 3.2, -10 }, { 3.75, 3, E.inOutSine }, { 4.45, 7, E.outCubic } })
		local ppitch = E.track({ { 1.25, -0.5 }, { 2.0, -0.1 }, { 3.2, -0.1 }, { 3.5, 0.7, E.inOutSine }, { 3.85, -0.2 }, { 4.45, -1.3, E.inCubic } })
		local spread = E.track({ { 1.25, 0 }, { 1.95, 1, E.outBack }, { 4.45, 1 } })
		local glow = sc.light(V(0, 8, -6), FIRE, 50, 0)
		local rain = sc.sparks(V(0, 17, 2), EMBER, 0, 8, 0.5, 2.0, 8)
		rain.Parent.Size = V(46, 0.5, 26)
		rain.EmissionDirection = Enum.NormalId.Bottom
		local wake = sc.flames(V(0, 0, 0), 2.6, 0)
		local flaps = { 2.1, 2.5, 2.9 }
		sc.every(function(t: number)
			for i, m in motes do
				local k = E.inCubic(math.clamp((t - 0.15 - m.d) / 0.85, 0, 1))
				if k < 1 and t > 0.15 + m.d then
					local p = m.from:Lerp(NEST, k)
					m.p:alpha(0)
					m.p:place(sc.cf(p.X, p.Y + math.sin(k * math.pi) * 3, p.Z) * CFrame.Angles(t * 5, i, 0), 0.5 * (1 - k * 0.6))
				else
					m.p:alpha(1)
				end
			end
			if t >= 0.5 and t < 1.25 then
				local k = (t - 0.5) / 0.75
				egg:alpha(0.1)
				local throb = 1 + 0.12 * math.sin(t * (14 + 30 * k)) * k
				egg:place(sc.cf(NEST.X + math.sin(t * 50) * 0.1 * k, NEST.Y, NEST.Z), V(2.2, 2.9, 2.2) * E.outBack(math.min(1, k * 2.2)) * throb)
			elseif t >= 1.25 then
				egg:alpha(1)
			end
			if t >= 1.25 and t < 4.45 then
				-- battement : -1 (ailes hautes) à 1 (ailes basses)
				local beat = math.sin((t - 1.25) * 3.2) * 0.25
				for _, ft in flaps do
					local k = (t - ft) / 0.4
					if k > 0 and k < 1 then
						beat = -math.cos(k * TAU) * 0.75
					end
				end
				if t > 3.2 then
					beat = -0.35 + math.sin(t * 16) * 0.12
				end
				local s = spread(t)
				local cf = sc.cf(px(t), py(t), pz(t)) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(ppitch(t), 0, 0)
				local fold = (1 - s) * 1.25
				body:alpha(0)
				wingL:alpha(0)
				wingR:alpha(0)
				tail:alpha(0)
				body:place(cf, PS)
				tail:place(cf * CFrame.Angles(0.25 * beat, 0, 0), PS)
				local ws = V(PS * (0.25 + 0.75 * s) * 1.25, PS * 1.25, PS)
				wingL:place(cf * CFrame.new(-0.7 * PS, 0.4 * PS, 0) * CFrame.Angles(0, 0, fold + beat * 0.8), ws)
				wingR:place(cf * CFrame.new(0.7 * PS, 0.4 * PS, 0) * CFrame.Angles(0, 0, -fold - beat * 0.8) * CFrame.Angles(0, math.pi, 0), ws)
				wake.Parent.CFrame = cf
				sc.rate(wake, 30)
			elseif t >= 4.45 then
				for _, p in { body, wingL, wingR, tail } do
					p:alpha(1)
				end
				sc.rate(wake, 0)
			end
			glow.Parent.CFrame = sc.cf(px(t), py(t), pz(t))
			glow.Brightness = 1.2 * sc.smooth(0.5, 1.2, t) + 1.4 * sc.smooth(1.25, 1.6, t) * (1 - sc.smooth(4.4, 4.9, t)) - 1.2 * sc.smooth(4.4, 4.9, t)
			-- la voiture : se retourne vers l'œuf, encaisse chaque coup d'aile, se tasse sous le piqué
			local push = 0
			for _, ft in flaps do
				push += sc.hop(t, ft + 0.18, 0.3, 1)
			end
			if t < 4.6 then
				car.yaw = sc.near(0, sc.heading(1, -0.7)) * sc.smooth(0.6, 1.1, t) * (1 - sc.smooth(3.2, 3.6, t))
				car.z = 1.6 * (sc.smooth(2.28, 2.5, t) + sc.smooth(2.68, 2.9, t) + sc.smooth(3.08, 3.3, t)) * (1 - sc.smooth(4.5, 4.6, t))
			end
			car.dpitch = 0.1 * push - 0.2 * sc.hop(t, 3.5, 0.5, 1)
			car.dy = 0.35 * push - 0.3 * sc.hop(t, 3.5, 0.5, 1) + sc.bounce(t, 4.0, 0.2, 18)
			car.dyaw = E.inOutSine(math.clamp((t - 4.55) / 0.75, 0, 1)) * TAU
		end)
		sc.home(4.6, 5.3, E.inOutSine)
		sc.on(0.15, function()
			sc.sfx("riserLong", 0.4, 0.9, 1.2)
			sc.sfx("shimmer", 0.35, 0.8, 1.2)
		end)
		for i = 1, 3 do
			sc.on(0.85 + i * 0.1, function()
				local a = i * 2.1
				sc.bolt(NEST + V(math.cos(a) * 2, math.sin(a) * 2.6, 0.5), NEST - V(math.cos(a) * 1.5, math.sin(a) * 2, -0.5), CORE, 0.3, 0.3, 0.9)
				sc.sfx("clack", 0.4, 1.2 + i * 0.2, 0.25)
			end)
		end
		sc.on(1.25, function()
			sc.flash(C(255, 200, 120), 0.7, 0.45)
			sc.sparks(NEST, CORE, 100, 44, 0.6, 1.0, 10)
			sc.sparks(NEST, LAVA, 60, 30, 0.6, 1.2, 20)
			sc.ring(V(0, 0.2, NEST.Z), FIRE, 2, 30, 0.7, 4)
			sc.shake(2.4)
			sc.sfx("bighit", 0.7, 0.9, 1.4)
			sc.sfx("angels", 0.45, 0.9, 3)
		end)
		for i, ft in flaps do
			sc.on(ft + 0.18, function()
				sc.ring(V(0, 0.2, -9), C(255, 170, 80), 4, 30, 0.6, 3)
				sc.dust(V(0, 0.5, -4), C(120, 70, 50), 20, 26, 3.6, 0.6)
				sc.sparks(V(0, 10, -10), EMBER, 40, 30, 0.5, 0.9, 8)
				sc.shake(1.1)
				sc.sfx("whoosh", 0.7, 0.6 + i * 0.08, 0.8)
			end)
		end
		sc.on(3.25, function()
			sc.sfx("thunder", 0.45, 1.3, 1.2)
			sc.sfx("riser", 0.4, 1.2, 0.8)
		end)
		-- au sommet de la chandelle : pluie de plumes
		local feathers = {}
		for i = 1, 14 do
			local f = sc.prop("Feather")
			f:tint(if i % 3 == 0 then CORE else C(255, 140, 40))
			f:alpha(1)
			feathers[i] = { p = f, x = (i - 7.5) * 3.2 + math.sin(i * 7) * 1.5, z = -8 + (i * 4.3) % 16, t0 = 4.45 + (i % 6) * 0.07, s = 1 + (i % 3) * 0.3 }
		end
		sc.every(function(t: number)
			for i, f in feathers do
				local k = math.clamp((t - f.t0) / 0.9, 0, 1)
				if k > 0 and k < 1 then
					f.p:alpha(k ^ 4)
					f.p:place(sc.cf(f.x + math.sin(t * 5 + i) * 1.6, 19 - 18 * k, f.z) * CFrame.Angles(math.sin(t * 5 + i) * 0.7, t * 2 + i, 0.6), f.s)
				else
					f.p:alpha(1)
				end
			end
		end)
		sc.on(4.45, function()
			sc.flash(C(255, 210, 140), 0.6, 0.4)
			sc.sparks(V(0, 19, 6), CORE, 120, 50, 0.6, 1.2, 14)
			sc.ring(V(0, 0.2, 0), CORE, 3, 36, 0.8, 4)
			sc.shake(1.6)
			sc.rate(rain, 150)
			sc.sfx("boom", 0.5, 1.3, 1)
			sc.sfx("chimes", 0.45, 0.8, 1.6)
			sc.sfx("triumph", 0.4, 1, 1.4)
		end)
		sc.on(5.0, function()
			sc.rate(rain, 0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(4, 3, 20) }, { 1.9, V(3, 2.2, 23), E.inOutSine }, { 3.2, V(-4, 2.4, 24), E.inOutSine }, { 3.8, V(-6, 2.4, 21), E.inOutSine }, { 4.45, V(0, 3, 25), E.inOutSine }, { 5.3, V(0, 3.6, 21), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 3.4, -10) }, { 1.9, V(0, 9, -9) }, { 3.2, V(0, 9.5, -7) }, { 3.8, V(0, 5, 1) }, { 4.45, V(0, 11, 4) }, { 5.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 44 }, { 1.9, 60 }, { 3.2, 60 }, { 3.8, 54 }, { 4.45, 62 }, { 5.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Pyro Dragster (Légendaire) : feux orange un à un au sapin de départ ; burnout, deux lignes de
-- flammes s'allongent derrière lui ; au vert il part comme l'éclair en laissant une piste de feu,
-- puis revient en long dérapage et s'arrête en toupie.
Z.pyro_dragster = {
	ground = { color = C(44, 42, 48), mat = Enum.Material.Asphalt },
	sky = DUSK,
	needs = { "StartTree", "FlameStrip", "Checker" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local LANE = -1
		local tree = sc.prop("StartTree")
		local tcf = sc.cf(2, 0, -6.5)
		rise(sc, tree, tcf, 1.3, 9, 0.1, 0.5, E.outBack)
		sink(sc, tree, tcf, 1.3, 9, 4.6, 4.95)
		local line = sc.prop("Checker")
		local lcf = sc.cf(-3.5, 0.06, LANE) * CFrame.Angles(0, math.pi / 2, 0)
		sc.grow(line, lcf, V(1.1, 1, 1.4), 0.15, 0.3, E.outBack)
		sc.shrink(line, 4.6, 0.3)
		-- lampes du sapin : trois orange, puis les vertes
		local lamps = {}
		for row = 1, 4 do
			for _, sx in { -1, 1 } do
				local l = sc.part({ Shape = Enum.PartType.Ball, Size = V(0.75, 0.75, 0.75), Material = Enum.Material.Neon, Color = C(50, 40, 30), Transparency = 1 })
				table.insert(lamps, { p = l, row = row, off = V(sx * 0.62, 7.4 - row * 0.95, 0.36) })
			end
		end
		local times = { 1.0, 1.25, 1.5, 1.85 }
		sc.every(function(t: number)
			local shown = sc.smooth(0.4, 0.55, t) * (1 - sc.smooth(4.6, 4.7, t))
			for _, l in lamps do
				l.p.CFrame = tcf * CFrame.new(l.off)
				l.p.Transparency = 1 - shown
				local on = t >= times[l.row] and (l.row == 4 or t < 1.85)
				if t > 4.2 then
					on = math.sin(t * 26 + l.row) > 0
				end
				l.p.Color = if on then (if l.row == 4 then C(70, 255, 110) else C(255, 170, 40)) else C(50, 40, 30)
			end
		end)
		for i = 1, 3 do
			sc.on(times[i], function()
				sc.sfx("tick", 0.6, 1.0, 0.3)
			end)
		end
		-- mise en place, burnout, départ
		local stage = sc.path({ { 0.3, 0, 0 }, { 0.6, -3, LANE + 0.4 }, { 0.85, -6, LANE } })
		sc.drive(stage, 0.3, 0.85, { reverse = true })
		local faceR = sc.heading(1, 0)
		local strips = {}
		for i, dz in { -1.5, 1.5 } do
			local s = sc.prop("FlameStrip")
			s:alpha(1)
			strips[i] = { p = s, dz = dz }
		end
		local burn = E.track({ { 1.0, 0 }, { 1.85, 1, E.inQuad }, { 2.5, 1 }, { 3.3, 0, E.inQuad } })
		local smoke = sc.dust(V(-9, 0.5, LANE), C(210, 205, 200), 0, 9, 3.6, 0.9)
		local track = {}
		for i = 1, 5 do -- piste de feu laissée au départ
			local s = sc.prop("FlameStrip")
			s:alpha(1)
			track[i] = { p = s, x = -1 + (i - 1) * 9.5, t0 = 1.9 + (i - 1) * 0.07 }
		end
		local launch = sc.path({ { 1.85, -6, LANE }, { 2.0, 4, LANE }, { 2.3, 46, LANE } })
		local comeback = sc.path({ { 2.9, 46, LANE - 9 }, { 3.3, 20, LANE - 10 }, { 3.6, 8, LANE - 6 }, { 3.9, 4, 1 }, { 4.2, 0, 0 } })
		local topspin = E.track({ { 3.95, 0 }, { 4.5, TAU, E.outCubic } })
		local glow = sc.light(V(-12, 2, LANE), FIRE, 30, 0)
		sc.every(function(t: number)
			if t >= 0.85 and t < 1.85 then
				car.yaw = sc.near(car.yaw, faceR)
				-- burnout : l'arrière chasse, la caisse vibre
				local b = burn(t)
				car.dyaw = math.sin(t * 11) * 0.09 * b
				car.droll = math.sin(t * 58) * 0.025 * b
				car.dpitch = -0.05 * b
				car.dz = math.sin(t * 11) * 0.3 * b
			end
			car.dpitch += -0.2 * sc.hop(t, 1.85, 0.4, 1)
			car.dy = 0.45 * sc.hop(t, 1.85, 0.4, 1) + sc.bounce(t, 4.5, 0.15, 20)
			car.hide = if t > 2.32 and t < 2.9 then 1 else 0
			car.dyaw += topspin(t)
			local b = burn(t)
			for _, s in strips do
				if b > 0.01 then
					local len = 2.2 * b
					s.p:alpha(0.08)
					s.p:place(sc.cf(-6 - 4 - len * 5, 0, LANE + s.dz) * CFrame.Angles(0, 0, 0), V(len, 0.9 + 0.5 * b + 0.15 * math.sin(t * 30), 1))
				else
					s.p:alpha(1)
				end
			end
			for i, tr in track do
				local up = E.outBack(math.clamp((t - tr.t0) / 0.18, 0, 1))
				local out = sc.smooth(3.1 + i * 0.08, 3.5 + i * 0.08, t)
				if t >= tr.t0 and out < 1 then
					tr.p:alpha(0.08 + 0.9 * out)
					tr.p:place(sc.cf(tr.x + 4.75, 0, LANE), V(0.95, (1.1 + 0.2 * math.sin(t * 24 + i)) * up * (1 - out), 1.5))
				else
					tr.p:alpha(1)
				end
			end
			sc.rate(smoke, if t > 1.0 and t < 1.9 then 70 else 0)
			glow.Brightness = 2.2 * b
		end)
		sc.drive(launch, 1.85, 2.3, {})
		sc.drive(comeback, 2.9, 4.2, { bank = 0.04, drift = function(t: number)
			return sc.smooth(3.1, 3.3, t) * (1 - sc.smooth(3.95, 4.2, t)) * 1.3
		end })
		sc.home(4.2, 4.6, E.outCubic)
		local skid = sc.sparks(V(0, 0.3, 0), EMBER, 0, 14, 0.4, 0.4, 30)
		sc.every(function(t: number)
			skid.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(skid, if t > 3.1 and t < 4.2 then 80 else 0)
		end)
		sc.on(1.0, function()
			sc.sfx("powered", 0.6, 0.7, 0.9)
			sc.sfx("riser", 0.4, 0.8, 0.85)
		end)
		sc.on(1.85, function()
			sc.flash(C(255, 220, 160), 0.5, 0.25)
			sc.ring(V(-6, 0.1, LANE), CORE, 2, 22, 0.4, 3)
			sc.ring(V(-2, 3, LANE), WHITE, 1, 10, 0.3, 2)
			sc.sparks(V(-8, 1, LANE), EMBER, 80, 40, 0.5, 0.7, 20)
			sc.shake(2.6)
			sc.sfx("ding", 0.5, 1.6, 0.5)
			sc.sfx("bighit", 0.7, 1.1, 1)
			sc.sfx("whoosh", 0.9, 1.3, 0.7)
		end)
		sc.on(2.9, function()
			sc.sfx("zip", 0.5, 0.7, 1.2)
		end)
		sc.on(4.5, function()
			sc.ring(V(0, 0.1, 0), FIRE, 2, 14, 0.45, 2)
			sc.sparks(V(0, 0.5, 0), CORE, 40, 20, 0.45, 0.7, 20)
			sc.sfx("prize", 0.4, 1.1, 1.0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(-9, 2.4, 13) }, { 1.8, V(-12, 2, 10), E.inOutSine }, { 2.1, V(-8, 3.4, 20), E.outCubic }, { 2.9, V(6, 6, 27), E.inOutSine }, { 3.9, V(3, 5, 24), E.inOutSine }, { 4.6, V(0, 3.6, 21), E.inOutSine }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(-6, 1.6, -1) }, { 1.8, V(-7, 1.6, -1) }, { 2.1, V(8, 2, -1) }, { 2.9, V(14, 1.6, -6) }, { 3.9, V(3, 1.6, -1) }, { 4.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 44 }, { 1.8, 40 }, { 2.1, 64, E.outCubic }, { 2.9, 56 }, { 3.9, 48 }, { 4.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Inferno GT (Mythique) : un anneau de feu gigantesque naît à l'horizon et se referme sur elle
-- pendant qu'elle tourne en rond ; l'anneau se dresse en colonne, l'emporte dans les airs, explose en
-- huit traînées de flammes, et elle redescend lentement, intacte, dans un halo.
Z.inferno_gt = {
	ground = BASALT,
	sky = HELL,
	needs = { "FireRing", "FireColumn", "FlameStrip", "Ember" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		local ring = sc.prop("FireRing")
		local ring2 = sc.prop("FireRing")
		ring:alpha(1)
		ring2:alpha(1)
		local rr = E.track({ { 0.3, 30 }, { 2.3, 6.5, E.inOutSine }, { 2.7, 5.2 }, { 3.0, 5.2 } })
		local rh = E.track({ { 0.3, 5 }, { 2.3, 9 }, { 2.7, 16, E.inQuad }, { 3.0, 3 } })
		local col = sc.prop("FireColumn")
		col:alpha(1)
		local ch = E.track({ { 2.6, 0.02 }, { 3.15, 30, E.outCubic }, { 4.15, 30 } })
		local cr = E.track({ { 2.6, 5.2 }, { 3.6, 5.6 }, { 4.05, 4.2 }, { 4.15, 9, E.inCubic } })
		local hoops = {}
		for i = 1, 3 do
			local h = sc.prop("FireRing")
			h:alpha(1)
			hoops[i] = h
		end
		local rays = {}
		for i = 1, 8 do
			local s = sc.prop("FlameStrip")
			s:alpha(1)
			rays[i] = { p = s, a = (i - 0.5) / 8 * TAU }
		end
		local glow = sc.light(V(0, 6, 0), FIRE, 54, 0)
		local halo = sc.ghost(C(255, 190, 90), Enum.Material.Neon, 1)
		local rain = embers(sc, 0)
		-- la voiture : cercles de plus en plus serrés, puis portée par la colonne
		local orbitR = E.track({ { 0.5, 0 }, { 0.9, 9 }, { 2.2, 3.2, E.inOutSine }, { 2.6, 0, E.inOutSine } })
		local lift = E.track({ { 2.75, 0 }, { 3.5, 15, E.outCubic }, { 4.15, 16.5 }, { 4.6, 15.5, E.outCubic }, { 5.45, 0, E.inOutSine } })
		local orbitA = 0
		sc.every(function(t: number, dt: number)
			-- anneau à l'horizon qui se referme
			if t >= 0.3 and t < 3.0 then
				local r = rr(t)
				ring:alpha(0.05)
				ring:place(sc.cf(0, 0, 0) * CFrame.Angles(0, t * 1.1, 0), V(r, rh(t), r))
				ring2:alpha(0.3)
				ring2:place(sc.cf(0, 0, 0) * CFrame.Angles(0, -t * 0.8 + 0.4, 0), V(r * 1.06, rh(t) * 0.6, r * 1.06))
			elseif t >= 3.0 then
				ring:alpha(1)
				ring2:alpha(1)
			end
			if t >= 2.6 and t < 4.17 then
				col:alpha(0.62)
				col:place(sc.cf(0, 0, 0) * CFrame.Angles(0, -t * 4, 0), V(cr(t), ch(t), cr(t)))
				for i, h in hoops do
					local k = ((t - 2.7) * 0.9 + i / 3) % 1
					h:alpha(0.1 + 0.9 * math.abs(k * 2 - 1) ^ 4)
					h:place(sc.cf(0, k * math.min(ch(t), 28), 0) * CFrame.Angles(0, t * 5 + i, 0), V(cr(t) * 1.12, 2.2, cr(t) * 1.12))
				end
			elseif t >= 4.17 then
				col:alpha(1)
				for _, h in hoops do
					h:alpha(1)
				end
			end
			-- huit traînées qui partent du centre à l'explosion
			for i, ry in rays do
				local k = math.clamp((t - 4.15) / 0.35, 0, 1)
				local out = sc.smooth(5.2 + i * 0.03, 5.6 + i * 0.03, t)
				if t >= 4.15 and out < 1 then
					local len = 2.3 * E.outCubic(k)
					ry.p:alpha(0.1 + 0.9 * out)
					ry.p:place(sc.cf(math.cos(ry.a) * (4 + len * 5), 0, math.sin(ry.a) * (4 + len * 5)) * CFrame.Angles(0, -ry.a, 0), V(len, (1.3 + 0.25 * math.sin(t * 20 + i)) * (1 - out), 1.3))
				else
					ry.p:alpha(1)
				end
			end
			local r = orbitR(t)
			orbitA += dt * (2.6 + 5 * sc.smooth(0.9, 2.3, t))
			if t >= 0.5 and t < 2.62 then
				car.x, car.z = math.cos(orbitA) * r, math.sin(orbitA) * r * 0.85
				local hd = sc.near(car.yaw, sc.heading(-math.sin(orbitA), math.cos(orbitA) * 0.85) + 0.6 * sc.smooth(0.9, 1.4, t))
				car.yaw += (hd - car.yaw) * math.min(1, dt * 12)
				car.roll = -0.12 * sc.smooth(0.9, 1.4, t) * (1 - sc.smooth(2.3, 2.6, t))
			elseif t >= 2.62 and t < 5.45 then
				car.x, car.z, car.roll = 0, 0, 0
				car.y = lift(t)
				-- vrille dans la colonne, puis descente lente face à la caméra
				local spin = sc.smooth(2.75, 3.0, t) * (1 - sc.smooth(4.15, 4.6, t))
				car.yaw += dt * 9 * spin
				if t > 4.6 then
					local target = sc.near(car.yaw, 0)
					car.yaw += (target - car.yaw) * math.min(1, dt * 3)
				end
				car.dpitch = -0.22 * spin + math.sin(t * 2.2) * 0.05 * sc.smooth(4.3, 4.7, t)
				car.droll = math.sin(t * 1.7) * 0.06 * sc.smooth(4.3, 4.7, t) * (1 - sc.smooth(5.2, 5.45, t))
			elseif t >= 5.45 then
				car.y = 0
			end
			car.dy = sc.bounce(t, 5.45, 0.25, 18)
			sc.poseGhost(halo, car.x, car.y + car.dy, car.z, car.yaw, car.pitch + car.dpitch, car.roll + car.droll)
			sc.ghostAlpha(halo, 1 - math.max(0.6 * sc.smooth(2.75, 3.0, t) * (1 - sc.smooth(4.1, 4.15, t)), 0.55 * sc.smooth(4.12, 4.2, t) * (1 - sc.smooth(4.9, 5.5, t))))
			glow.Parent.CFrame = sc.cf(0, 4 + car.y * 0.8, 0)
			glow.Brightness = 1.4 * sc.smooth(0.4, 2.3, t) + 1.2 * sc.smooth(2.6, 3.1, t) - 1.4 * sc.smooth(4.3, 5.6, t) - 1.2 * sc.smooth(5.2, 5.8, t)
		end)
		sc.home(5.5, 5.85, E.inOutCubic)
		sc.on(0.3, function()
			sc.sfx("riserLong", 0.45, 0.7, 2.3)
			sc.sfx("sub", 0.45, 0.8, 2)
			sc.rate(rain, 40)
		end)
		sc.on(0.5, function()
			sc.sfx("whoosh", 0.5, 1, 2)
		end)
		sc.on(2.6, function()
			sc.flash(C(255, 170, 80), 0.5, 0.35)
			sc.ring(V(0, 0.2, 0), CORE, 3, 28, 0.6, 3)
			sc.shake(2.2)
			sc.sfx("bighit", 0.6, 0.8, 1.2)
			sc.sfx("powered", 0.6, 0.6, 1.5)
			sc.sfx("choir", 0.4, 0.8, 2.6)
			sc.rate(rain, 110)
		end)
		sc.on(4.15, function()
			sc.flash(WHITE, 0.75, 0.5)
			sc.ring(V(0, 0.2, 0), FIRE, 4, 40, 0.8, 5)
			sc.ring(V(0, 0.2, 0), CORE, 3, 28, 0.6, 3, 0.1)
			sc.ring(V(0, 16, 0), CORE, 2, 30, 0.7, 3)
			sc.sparks(V(0, 16, 0), CORE, 140, 56, 0.6, 1.3, 14)
			sc.sparks(V(0, 8, 0), LAVA, 100, 50, 0.6, 1.2, 30)
			sc.debris(V(0, 12, 0), 14, { "Ember" }, nil, 40, 0.5, 1.3)
			sc.shake(3.2)
			sc.sfx("boom", 0.8, 0.7, 1.6)
			sc.sfx("thunder", 0.5, 0.8, 1.4)
			sc.sfx("angels", 0.45, 1, 2)
			sc.rate(rain, 30)
		end)
		sc.on(5.45, function()
			sc.ring(V(0, 0.2, 0), CORE, 2, 22, 0.6, 3)
			sc.sparks(V(0, 0.6, 0), EMBER, 50, 22, 0.5, 0.9, 16)
			sc.shake(1)
			sc.sfx("triumph", 0.45, 1, 1.2)
			sc.rate(rain, 0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(0, 13, 30) }, { 2.3, V(5, 8, 25), E.inOutSine }, { 2.9, V(4, 3, 24), E.inOutSine }, { 3.6, V(2, 2.4, 30), E.inOutSine }, { 4.15, V(-2, 6, 33) }, { 4.7, V(-5, 12, 28), E.outCubic }, { 5.5, V(0, 3.4, 21), E.inOutSine }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 0.6, 0) }, { 2.3, V(0, 1.4, 0) }, { 2.9, V(0, 4, 0) }, { 3.6, V(0, 13, 0) }, { 4.15, V(0, 15, 0) }, { 4.7, V(0, 15, 0) }, { 5.5, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 62 }, { 2.3, 52 }, { 2.9, 50 }, { 3.6, 58 }, { 4.15, 62 }, { 4.7, 46, E.outCubic }, { 5.5, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Molten Monarch (Secret) : un volcan se referme autour de lui, gronde, fume, puis entre en éruption ;
-- la montagne se fend en deux et s'écarte, un trône de magma monte de ses entrailles avec la voiture
-- dessus, une couronne de lave descend, puis le trône la ramène doucement au sol.
Z.molten_monarch = {
	ground = BASALT,
	sky = HELL,
	needs = { "VolcanoHalf", "MagmaThrone", "Geyser", "LavaBomb", "SmokeCloud", "Crown", "FireRing", "Pillar", "RockChunk_1", "RockChunk_2", "Feather" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		darkMood(sc)
		local VS = 1.05
		local halfA, halfB = sc.prop("VolcanoHalf"), sc.prop("VolcanoHalf")
		local up = E.track({ { 0.2, -17 }, { 1.3, 0, E.outCubic }, { 3.55, 0 } })
		local apart = E.track({ { 3.55, 0 }, { 3.75, 1.2, E.outCubic }, { 4.5, 19, E.inOutSine } })
		local down = E.track({ { 3.9, 0 }, { 4.7, -18, E.inCubic } })
		local TS = 0.92
		local PLAT = 4.0 * TS
		local throne = sc.prop("MagmaThrone")
		throne:alpha(1)
		local trise = E.track({ { 3.6, -24 }, { 4.6, 0, E.outCubic }, { 6.0, 0 }, { 6.2, -PLAT, E.inOutSine }, { 6.75, -26, E.inCubic } })
		local geyser = sc.prop("Geyser")
		geyser:alpha(1)
		local gh = E.track({ { 2.5, 0.02 }, { 2.85, 1.7, E.outBack }, { 3.4, 1.5 }, { 3.7, 0.02, E.inCubic } })
		local smokes = {}
		for i = 1, 4 do
			local s = sc.prop("SmokeCloud")
			s:tint(C(132, 120, 122))
			s:alpha(1)
			smokes[i] = { p = s, t0 = 1.2 + (i - 1) * 0.3, dx = (i - 2.5) * 1.6 }
		end
		local crown = sc.prop("Crown")
		crown:tint(GOLD, "band")
		crown:tint(C(255, 110, 30), "gems")
		crown:alpha(1)
		local crownY = E.track({ { 4.7, 22 }, { 5.35, 5.2, E.outCubic }, { 5.9, 5.2 }, { 6.15, 5.2 }, { 6.5, 13, E.inCubic } })
		local pillar = sc.prop("Pillar")
		pillar:tint(C(255, 170, 80))
		pillar:alpha(1)
		local rings = {}
		for i = 1, 2 do
			local r = sc.prop("FireRing")
			r:alpha(1)
			rings[i] = r
		end
		local glow = sc.light(V(0, 12, 6), LAVA, 60, 0)
		local rain = embers(sc, 0)
		local faceCam = sc.near(0, sc.heading(0, 1))
		sc.every(function(t: number)
			-- le volcan : monte, tremble, se fend, s'écarte et s'enfonce
			if t < 4.72 then
				local rumble = sc.smooth(1.3, 2.5, t) * (1 - sc.smooth(2.6, 2.9, t))
				local sx = math.sin(t * 60) * 0.1 * rumble
				local y = up(t) + down(t)
				local d = apart(t)
				halfA:place(sc.cf(-d + sx, y, 0), VS)
				halfB:place(sc.cf(d + sx, y, 0) * CFrame.Angles(0, math.pi, 0), VS)
				local heat = sc.smooth(1.3, 2.5, t)
				halfA:tint(C(150, 40, 10):Lerp(C(255, 120, 30), heat), "lava")
				halfB:tint(C(150, 40, 10):Lerp(C(255, 120, 30), heat), "lava")
			else
				halfA:alpha(1)
				halfB:alpha(1)
			end
			for i, s in smokes do
				local k = math.clamp((t - s.t0) / 1.3, 0, 1)
				if k > 0 and k < 1 then
					s.p:alpha(0.15 + 0.85 * k ^ 2)
					s.p:place(sc.cf(s.dx * k * 3, 15.5 * VS + k * 13, -k * 3) * CFrame.Angles(0, i + t, 0), 0.6 + 1.4 * k)
				else
					s.p:alpha(1)
				end
			end
			if t >= 2.5 and t < 3.72 then
				geyser:alpha(0)
				geyser:place(sc.cf(0, 14 * VS, 0) * CFrame.Angles(0, t * 3, 0), V(1.5, gh(t), 1.5))
			elseif t >= 3.72 then
				geyser:alpha(1)
			end
			-- le trône monte du cœur de la montagne, la voiture dessus
			local ty = trise(t)
			if t >= 3.6 and t < 6.76 then
				throne:alpha(0)
				throne:place(sc.cf(0, ty, 0) * CFrame.Angles(0, math.pi, 0), TS)
			elseif t >= 6.76 then
				throne:alpha(1)
			end
			car.hide = if t > 1.1 and t < 3.62 then 1 else 0
			if t >= 3.6 then
				car.y = math.max(0, ty + PLAT)
				car.yaw = faceCam * sc.smooth(3.6, 4.4, t) * (1 - sc.smooth(6.2, 6.7, t))
			end
			-- avant d'être englouti : il regarde les parois monter
			car.droll = math.sin(t * 38) * 0.04 * sc.smooth(0.2, 0.6, t) * (1 - sc.smooth(1.0, 1.1, t))
			car.dy = sc.hop(t, 5.35, 0.5, 0.9) + sc.bounce(t, 6.2, 0.12, 18)
			car.dpitch = -0.07 * sc.hop(t, 5.35, 0.7, 1)
			-- couronnement
			if t >= 4.7 and t < 6.5 then
				local beam = sc.smooth(4.7, 5.0, t) * (1 - sc.smooth(5.7, 6.1, t))
				crown:alpha(sc.smooth(6.3, 6.5, t))
				crown:place(sc.cf(0, car.y + car.dy + crownY(t), 0) * CFrame.Angles(0.06 * math.sin(t * 3), t * 1.5, 0), 3.2)
				pillar:alpha(1 - 0.28 * beam)
				pillar:place(sc.cf(0, 0, 0), V(3.4 + 0.3 * math.sin(t * 10), 34, 3.4 + 0.3 * math.sin(t * 10)))
			elseif t >= 6.5 then
				crown:alpha(1)
				pillar:alpha(1)
			end
			for i, r in rings do
				local on = sc.smooth(4.5 + i * 0.2, 5.0 + i * 0.2, t) * (1 - sc.smooth(6.1, 6.55, t))
				if on > 0.01 then
					r:alpha(0.1)
					r:place(sc.cf(0, 0, -1) * CFrame.Angles(0, t * (if i == 1 then 1.3 else -1), 0), V(12 + i * 5, (3 + i) * on, 10 + i * 4))
				else
					r:alpha(1)
				end
			end
			glow.Brightness = 1.2 * sc.smooth(1.3, 2.5, t) + 1.6 * sc.smooth(2.5, 2.7, t) - 1.2 * sc.smooth(3.6, 4.4, t) - 1.6 * sc.smooth(6.1, 6.8, t)
		end)
		sc.home(6.72, 6.9)
		sc.on(0.2, function()
			sc.sfx("sub", 0.6, 0.6, 2.2)
			sc.dust(V(0, 0.5, 0), ROCKC, 60, 22, 6, 1.2)
			sc.shake(1.6)
		end)
		for i = 1, 4 do
			sc.on(1.4 + i * 0.25, function()
				local a = i * 1.7
				sc.bolt(V(math.cos(a) * 12, 0.2, math.sin(a) * 9), V(math.cos(a) * (20 + i * 2), 0.2, math.sin(a) * 14), C(255, 140, 40), 0.45, 1.0, 1.8)
				sc.shake(0.6 + i * 0.3)
				sc.sfx("low", 0.4, 0.6 + i * 0.06, 0.5)
			end)
		end
		sc.on(1.3, function()
			sc.sfx("riserLong", 0.5, 1.0, 1.25)
		end)
		sc.on(2.5, function()
			sc.flash(C(255, 180, 100), 0.75, 0.5)
			sc.shake(3.4)
			sc.debris(V(0, 17, 0), 12, { "LavaBomb" }, nil, 34, 0.9, 1.6)
			sc.debris(V(0, 17, 0), 10, { "RockChunk_1", "RockChunk_2" }, ROCKC, 30, 1.1, 1.4)
			sc.sparks(V(0, 18, 0), LAVA, 160, 60, 0.7, 1.5, 36)
			sc.sparks(V(0, 20, 0), CORE, 80, 40, 0.6, 1.2, 20)
			sc.ring(V(0, 16, 0), FIRE, 3, 36, 0.8, 4)
			sc.ring(V(0, 0.2, 0), LAVA, 12, 44, 0.9, 4)
			sc.rate(rain, 120)
			sc.sfx("boom", 0.85, 0.6, 1.8)
			sc.sfx("bighit", 0.7, 0.6, 1.4)
			sc.sfx("thunder", 0.5, 0.7, 1.6)
		end)
		for i, bt in { 2.85, 3.15 } do
			sc.on(bt, function()
				sc.debris(V(0, 20, 0), 5, { "LavaBomb" }, nil, 30, 0.8, 1.4)
				sc.sparks(V(0, 22, 0), CORE, 40, 34, 0.6, 1.0, 26)
				sc.shake(1.4)
				sc.sfx("boom", 0.45, 0.9 + i * 0.1, 0.7)
			end)
		end
		sc.on(3.55, function()
			sc.bolt(V(0, 16, 6), V(0, 0.3, 12), CORE, 0.6, 0.5, 1.6)
			sc.flash(WHITE, 0.5, 0.3)
			sc.shake(2.6)
			sc.dust(V(0, 4, 4), ROCKC, 60, 24, 6, 1.1)
			sc.sfx("bighit", 0.7, 0.5, 1.4)
			sc.sfx("clack", 0.8, 0.4, 0.6)
			sc.sfx("choir", 0.45, 0.7, 3.2)
			sc.rate(rain, 50)
		end)
		sc.on(4.6, function()
			sc.ring(V(0, 0.2, 0), LAVA, 6, 40, 0.8, 4)
			sc.sparks(V(0, 1, 0), LAVA, 80, 40, 0.6, 1.0, 30)
			sc.shake(1.8)
			sc.sfx("sub", 0.6, 0.8, 1)
			sc.sfx("shimmer", 0.4, 0.8, 1.4)
		end)
		sc.on(5.35, function()
			sc.flash(C(255, 220, 150), 0.6, 0.45)
			sc.ring(V(0, PLAT + 0.2, 0), GOLD, 2, 20, 0.7, 3)
			sc.ring(V(0, 0.2, 0), FIRE, 6, 44, 0.9, 4)
			sc.sparks(V(0, PLAT + 5, 0), GOLD, 100, 34, 0.6, 1.3, 12)
			sc.sparks(V(0, PLAT + 5, 0), CORE, 60, 44, 0.6, 1.1, 10)
			sc.shake(2)
			sc.sfx("triumph", 0.55, 0.9, 2.2)
			sc.sfx("angels", 0.45, 0.9, 2.2)
			sc.sfx("bighit", 0.5, 1.2, 1)
		end)
		local feathers = {}
		for i = 1, 12 do
			local f = sc.prop("Feather")
			f:tint(if i % 3 == 0 then GOLD else C(255, 130, 40))
			f:alpha(1)
			feathers[i] = { p = f, x = (i - 6.5) * 3.8, z = -6 + (i * 3.7) % 14, t0 = 5.35 + (i % 5) * 0.08 }
		end
		sc.every(function(t: number)
			for i, f in feathers do
				local k = math.clamp((t - f.t0) / 1.0, 0, 1)
				if k > 0 and k < 1 then
					f.p:alpha(k ^ 4)
					f.p:place(sc.cf(f.x + math.sin(t * 4 + i) * 1.5, 20 - 19 * k, f.z) * CFrame.Angles(math.sin(t * 4 + i) * 0.7, t * 2 + i, 0.5), 1.3)
				else
					f.p:alpha(1)
				end
			end
		end)
		sc.on(6.2, function()
			sc.rate(rain, 0)
			sc.sfx("low", 0.5, 0.6, 0.9)
			sc.dust(V(0, 0.5, 0), ROCKC, 50, 18, 5, 0.9)
			sc.shake(1.2)
		end)
		sc.on(6.72, function()
			sc.ring(V(0, 0.2, 0), GOLD, 2, 22, 0.5, 3)
			sc.sparks(V(0, 0.6, 0), GOLD, 50, 22, 0.5, 0.8, 14)
			sc.sfx("ding", 0.5, 0.8, 1)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.2, V(0, 5, 34) }, { 2.4, V(6, 4, 37), E.inOutSine }, { 2.9, V(4, 3, 40), E.outCubic }, { 3.6, V(-3, 5, 36), E.inOutSine }, { 4.6, V(-5, 6, 27), E.inOutSine }, { 5.35, V(0, 5.5, 18), E.inOutSine }, { 6.0, V(4, 8, 23), E.inOutSine }, { 6.75, V(0, 3.6, 21), E.inOutSine }, { 7.2, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.2, V(0, 7, 0) }, { 2.4, V(0, 10, 0) }, { 2.9, V(0, 15, 0) }, { 3.6, V(0, 9, 0) }, { 4.6, V(0, 8, 0) }, { 5.35, V(0, 6, 0) }, { 6.0, V(0, 6, 0) }, { 6.75, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.2, 54 }, { 2.4, 50 }, { 2.9, 64, E.outCubic }, { 3.6, 58 }, { 4.6, 56 }, { 5.35, 46 }, { 6.0, 54 }, { 6.75, 42 } }
		)
	end,
}

return Z
