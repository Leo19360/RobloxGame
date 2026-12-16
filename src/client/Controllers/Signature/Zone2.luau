--!strict
-- Scènes signature de la zone 2, Vallée de glace : une mise en scène par voiture.
-- Accessoires Blender : blender/scenekit_z2.py. Moteur et repère : voir Signature/init.luau.
-- Durées : Commun 3,0 s, Peu commun 3,4 s, Rare 4,0 s, Épique 4,8 s, Légendaire 5,6 s, Mythique 6,4 s.

local C = Color3.fromRGB
local V = Vector3.new
local TAU = math.pi * 2

local SNOW = C(240, 246, 255)
local ICE = C(160, 218, 255)
local DEEP = C(92, 158, 230)
local FROST = C(210, 240, 255)
local GOLD = C(255, 214, 110)
local WHITE = Color3.new(1, 1, 1)
local SNOWGROUND = { color = C(232, 240, 250), mat = Enum.Material.Snow }
local ICEGROUND = { color = C(150, 205, 240), mat = Enum.Material.Ice }
local DAY = { C(58, 128, 216), C(140, 196, 240), C(226, 240, 252) }
local DUSK = { C(30, 36, 92), C(96, 96, 170), C(236, 170, 190), C(255, 226, 214) }
local NIGHT = { C(6, 10, 34), C(14, 30, 74), C(30, 70, 110) }
local WHITEOUT = { C(150, 170, 196), C(206, 218, 232), C(240, 244, 250) }
local GREYSKY = { C(44, 58, 92), C(104, 124, 164), C(186, 200, 222) }

local function mood(sc: any)
	sc.mood({ ambient = C(170, 184, 206), outdoor = C(170, 184, 206), ccTint = C(232, 242, 255) })
	sc.expose(0)
end
local function nightMood(sc: any)
	sc.mood({ ambient = C(96, 112, 156), outdoor = C(96, 112, 156), ccTint = C(214, 228, 255) })
	sc.expose(0.05)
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
-- neige qui tombe sur toute la scène ; rend l'émetteur (débit à régler avec sc.rate)
local function snowfall(sc: any, size: number, speed: number): any
	local e = sc.sparks(V(0, 17, 0), SNOW, 0, speed, size, 2.4, 6)
	e.Parent.Size = V(60, 0.5, 34)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(14, 14)
	return e
end

local Z: { [string]: any } = {}

---------------------------------------------------------------------------------------------------
-- Frost Rally (Commun) : une piste de glace se dessine en anneau, des fanions se plantent, et la
-- voiture en fait le tour dans un long dérapage tenu avant de finir en toupie.
Z.frost_rally = {
	ground = SNOWGROUND,
	sky = DAY,
	needs = { "IceArc", "Flag" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local R = 10.5
		for i = 1, 4 do
			local arc = sc.prop("IceArc")
			local cf = sc.cf(0, 0.06, -1) * CFrame.Angles(0, (i - 1) * math.pi / 2, 0)
			arc:place(cf, V(0.01, 1, 0.01))
			sc.span(0.08 + i * 0.1, 0.5 + i * 0.1, function(k: number)
				arc:place(cf, V(R * math.max(0.01, k), 1, R * math.max(0.01, k)))
			end, E.outBack)
			sc.fadeOut(arc, 2.32, 0.26)
			local flag = sc.prop("Flag")
			local a = (i - 0.5) * math.pi / 2
			local fcf = sc.cf(math.cos(a) * (R + 2.2), 0, -1 + math.sin(a) * (R + 2.2)) * CFrame.Angles(0, -a, 0)
			sc.grow(flag, fcf, 1.1, 0.3 + i * 0.1, 0.3, E.outBack)
			sc.shrink(flag, 2.3, 0.25)
			sc.on(0.3 + i * 0.1, function()
				sc.sfx("tick", 0.35, 1 + i * 0.1, 0.3)
			end)
		end
		sc.on(0.1, function()
			sc.sfx("shimmer", 0.3, 1.2, 1.4)
		end)
		-- un tour complet sur l'anneau, tout en glisse
		local lap = sc.path({ { 0.42, 0, 0 }, { 0.68, 6.5, 2.5 }, { 0.9, 9.3, -1.5 }, { 1.15, 6, -8 }, { 1.4, -1, -10.2 }, { 1.65, -7.5, -6.5 }, { 1.88, -9.3, 0 }, { 2.1, -5, 5.8 }, { 2.3, 0, 4.5 }, { 2.46, 0, 0 } })
		sc.drive(lap, 0.42, 2.46, { bank = 0.03, drift = function(t: number)
			return sc.smooth(0.6, 0.85, t) * (1 - sc.smooth(2.2, 2.44, t)) * 0.95
		end })
		local spray = sc.sparks(V(0, 0.3, 0), FROST, 0, 14, 0.4, 0.5, 30)
		local top = E.track({ { 2.4, 0 }, { 2.7, TAU, E.outCubic } })
		sc.every(function(t: number)
			spray.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(spray, if t > 0.6 and t < 2.4 then 90 else 0)
			car.dyaw = top(t)
			car.dy = sc.bounce(t, 2.66, 0.2, 20)
		end)
		sc.home(2.46, 2.66, E.outCubic)
		sc.on(0.42, function()
			sc.sfx("whoosh", 0.5, 1.2, 1.2)
		end)
		sc.on(2.46, function()
			sc.ring(V(0, 0.1, 0), ICE, 2, 11, 0.45)
			sc.sparks(V(0, 0.4, 0), FROST, 30, 20, 0.5, 0.7, 30)
			sc.sfx("ding", 0.4, 1.3, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(4, 13, 26) }, { 1.9, V(-6, 10, 26), E.inOutSine }, { 2.5, V(0, 3.4, 20), E.inOutCubic }, { 3, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 0.5, -1.5) }, { 1.9, V(0, 0.5, -1) }, { 2.5, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 52 }, { 2.5, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Penguin Puff (Commun) : six pingouins arrivent en glissant sur le ventre, se relèvent en haie
-- d'honneur, et la voiture défile entre eux pendant qu'ils sautillent et battent des ailerons.
Z.penguin_puff = {
	ground = SNOWGROUND,
	sky = DAY,
	needs = { "Penguin" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local birds = {}
		for i = 1, 6 do
			local side = if i % 2 == 0 then 1 else -1
			local row = math.floor((i - 1) / 2)
			local p = sc.prop("Penguin")
			local spot = V(side * 5, 0, -1 + row * 5)
			local from = V(side * 26, 0, spot.Z + (row - 1) * 4)
			birds[i] = { p = p, spot = spot, from = from, side = side, t0 = 0.08 + i * 0.07 }
			p:place(sc.cf(from.X, 0, from.Z), 1.25)
		end
		sc.every(function(t: number)
			for i, b in birds do
				local slide = E.outCubic(math.clamp((t - b.t0) / 0.62, 0, 1))
				local up = E.outBack(math.clamp((t - b.t0 - 0.62) / 0.22, 0, 1))
				local leave = E.inCubic(math.clamp((t - 2.26 - i * 0.02) / 0.34, 0, 1))
				local pos = b.from:Lerp(b.spot, slide):Lerp(V(b.side * 28, 0, b.spot.Z - 6), leave)
				local lying = (1 - up) + leave
				-- à plat ventre il regarde où il va ; debout il se tourne vers l'allée
				local yaw = b.side * (math.pi / 2 + (math.pi / 2 - 0.6) * up)
				if leave > 0 then
					yaw = -b.side * math.pi / 2
				end
				local near = math.clamp(1 - math.abs(car.z - b.spot.Z) / 4.5, 0, 1) * (if t > 1.05 and t < 2.26 then 1 else 0)
				local hopY = math.abs(math.sin(t * 16 + i)) * 0.9 * near
				local flap = math.sin(t * 30 + i) * 0.22 * near
				b.p:place(sc.cf(pos.X, hopY + lying * 0.5, pos.Z) * CFrame.Angles(0, yaw, flap) * CFrame.Angles(-lying * math.pi / 2, 0, 0), 1.25)
				if t > 2.62 then
					b.p:alpha(1)
				end
			end
		end)
		for i, b in birds do
			sc.on(b.t0 + 0.62, function()
				sc.dust(V(b.spot.X, 0.3, b.spot.Z), SNOW, 6, 6, 1.6, 0.5)
				sc.sfx("tick", 0.3, 1.3 + i * 0.08, 0.3)
			end)
		end
		-- défilé : la voiture descend l'allée vers la caméra, salue, puis revient en marche arrière
		local parade = sc.path({ { 1.05, 0, 0 }, { 1.3, 0, 3 }, { 1.75, 0, 10.5 } })
		sc.drive(parade, 1.05, 1.75, { bank = 0.01 })
		local back = sc.path({ { 1.95, 0, 10.5 }, { 2.4, 0, 2 }, { 2.52, 0, 0 } })
		sc.drive(back, 1.95, 2.52, { reverse = true })
		sc.every(function(t: number)
			car.dy = sc.hop(t, 1.75, 0.2, 0.7) + sc.bounce(t, 1.95, 0.15, 22)
			car.droll = math.sin(t * 22) * 0.05 * sc.hop(t, 1.05, 0.7, 1)
		end)
		sc.home(2.52, 2.7, E.outCubic)
		sc.on(1.05, function()
			sc.sfx("chime", 0.35, 1.2, 1.2)
		end)
		sc.on(1.78, function()
			sc.sparks(V(0, 2.5, 10.5), GOLD, 20, 14, 0.5, 0.8, 12)
			sc.sfx("ding", 0.4, 1.5, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 6.5, 29) }, { 1.75, V(3.5, 2.2, 22), E.inOutSine }, { 2.55, V(0, 3.6, 21) }, { 3, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 1.4, 3) }, { 1.75, V(0, 1.6, 8) }, { 2.55, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 50 }, { 1.75, 44 }, { 2.55, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Snowball Buggy (Commun) : une boule de neige géante dévale du fond en grossissant, avale le buggy
-- qui tentait de fuir, tremble, puis éclate ; le buggy en ressort en vrille et s'ébroue.
Z.snowball_buggy = {
	ground = SNOWGROUND,
	sky = DAY,
	needs = { "Snowball", "SnowChunk_1", "SnowChunk_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local ball = sc.prop("Snowball")
		local zTrack = E.track({ { 0.1, -30 }, { 1.0, 0.5, E.inQuad }, { 1.25, 3.2, E.outCubic }, { 1.7, 3.2 } })
		local rTrack = E.track({ { 0.1, 1.6 }, { 1.0, 5.2, E.linear }, { 1.25, 5.6 }, { 1.7, 5.6 } })
		local rolled = 0
		local lastZ = -30
		local trail = sc.dust(V(0, 0.3, -30), SNOW, 0, 7, 2.6, 0.7)
		local look = E.track({ { 0.25, 0 }, { 0.5, 2.6, E.outBack }, { 0.72, 2.6 }, { 0.95, 0, E.inOutCubic } })
		sc.every(function(t: number)
			if t < 1.7 then
				local z, r = zTrack(t), rTrack(t)
				rolled += (z - lastZ) / r
				lastZ = z
				local wob = if t > 1.25 then 1 + math.sin(t * 46) * 0.04 * sc.smooth(1.25, 1.7, t) else 1
				ball:place(sc.cf(math.sin(t * 40) * 0.25 * sc.smooth(1.25, 1.7, t), r * 0.96, z) * CFrame.Angles(rolled, 0, 0), r * wob)
				trail.Parent.CFrame = sc.cf(0, 0.3, z)
				sc.rate(trail, if t > 0.15 and t < 1.25 then 40 else 0)
			end
			-- le buggy : se retourne, panique, tente de fuir, avalé de 1,0 à 1,7
			car.yaw = look(t) * (1 - sc.smooth(1.7, 1.75, t))
			car.droll = math.sin(t * 44) * 0.05 * sc.hop(t, 0.5, 0.5, 1)
			if t < 1.7 then
				car.z = 3.2 * sc.smooth(0.8, 1.2, t)
			end
			car.hide = if t > 1.02 and t < 1.7 then 1 else 0
			-- sortie en vrille
			local air = sc.hop(t, 1.7, 0.62, 5.2)
			car.dy = air + sc.bounce(t, 2.32, 0.4, 20, 7)
			car.droll += E.outCubic(math.clamp((t - 1.7) / 0.6, 0, 1)) * TAU * (if t < 2.32 then 1 else 0)
			car.droll += math.sin(t * 34) * 0.1 * sc.hop(t, 2.36, 0.3, 1)
		end)
		sc.on(0.12, function()
			sc.sfx("low", 0.5, 0.8, 1.6)
			sc.sfx("riser", 0.3, 1, 1.2)
		end)
		sc.on(1.02, function()
			sc.sfx("suck", 0.5, 1.2, 0.5)
			sc.shake(0.9)
			sc.dust(V(0, 1, 2), SNOW, 20, 12, 3.2, 0.7)
		end)
		sc.on(1.7, function()
			ball:alpha(1)
			sc.debris(V(0, 4, 3.2), 14, { "SnowChunk_1", "SnowChunk_2" }, SNOW, 26, 0.9, 0.9)
			sc.sparks(V(0, 4, 3.2), SNOW, 90, 34, 0.6, 1.2, 26)
			sc.dust(V(0, 3, 3.2), SNOW, 40, 22, 5, 1.0)
			sc.ring(V(0, 0.1, 3.2), SNOW, 3, 22, 0.6, 3)
			sc.flash(WHITE, 0.45, 0.3)
			sc.shake(1.6)
			sc.sfx("boom", 0.6, 1.2, 1)
			sc.sfx("sparkle", 0.4, 1, 1.5)
		end)
		sc.on(2.32, function()
			sc.dust(V(0, 0.3, 3.2), SNOW, 14, 10, 2.4)
			sc.sfx("low", 0.35, 1.4, 0.5)
		end)
		local homeRun = sc.path({ { 2.42, 0, 3.2 }, { 2.68, 0, 0 } })
		sc.drive(homeRun, 2.42, 2.68, { reverse = true })
		sc.home(2.68, 2.72)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(6, 3, 24) }, { 1.6, V(5, 4.5, 27) }, { 2.0, V(-2, 5, 26), E.outCubic }, { 2.7, V(0, 3.6, 21) }, { 3, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 3, -5) }, { 1.6, V(0, 4.5, 3) }, { 2.0, V(0, 5, 3) }, { 2.7, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 48 }, { 1.6, 52 }, { 2.7, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Icicle Coupe (Peu commun) : des stalactites poussent au-dessus, tombent une à une autour de la
-- voiture qui les esquive, puis se brisent en cristaux qui gravitent autour d'elle et se rejoignent.
Z.icicle_coupe = {
	ground = ICEGROUND,
	sky = DUSK,
	needs = { "Icicle", "Crystal", "Glint" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local n = 7
		local items = {}
		for i = 1, n do
			local a = (i - 1) / n * TAU + 0.4
			local r = 7.5 + (i % 2) * 1.5
			local x, z = math.cos(a) * r, math.sin(a) * r * 0.8 - 1
			local ic = sc.prop("Icicle")
			local cr = sc.prop("Crystal")
			cr:alpha(1)
			local drop = 1.0 + (i - 1) * 0.11
			items[i] = { ic = ic, cr = cr, x = x, z = z, a = a, drop = drop, sc = 1.1 + (i % 3) * 0.2 }
			sc.on(0.12 + i * 0.07, function()
				sc.sfx("tick", 0.3, 1.6 + i * 0.1, 0.25)
			end)
			sc.on(drop + 0.16, function()
				sc.dust(V(x, 0.3, z), FROST, 8, 8, 1.8, 0.5)
				sc.sparks(V(x, 0.4, z), ICE, 10, 14, 0.35, 0.5, 30)
				sc.sfx("clack", 0.4, 1.4 + i * 0.05, 0.3)
				sc.shake(0.35)
			end)
		end
		local gather = E.track({ { 1.9, 0 }, { 2.75, 0, E.linear }, { 2.98, 1, E.inCubic } })
		sc.every(function(t: number)
			for i, it in items do
				if t < 1.9 then
					local grow = E.outBack(math.clamp((t - 0.1 - i * 0.07) / 0.45, 0, 1))
					local fall = E.inQuad(math.clamp((t - it.drop) / 0.16, 0, 1))
					local shiver = math.sin(t * 50 + i) * 0.06 * sc.smooth(0.7, 1.0, t) * (1 - fall)
					local h = 6 * it.sc
					it.ic:place(sc.cf(it.x + shiver, 19 - (19 - h) * fall, it.z), V(it.sc, math.max(0.01, grow) * it.sc, it.sc))
				else
					local k = sc.smooth(1.9, 2.25, t)
					local ang = it.a + (t - 1.9) * (2.4 + 1.6 * k)
					local g = gather(t)
					local rr = (7 - 1.5 * k) * (1 - g)
					local pos = V(math.cos(ang) * rr, 3 + math.sin(t * 3 + i) * 0.8 + 3.2 * g, math.sin(ang) * rr * 0.85)
					it.cr:place(sc.cf(pos.X, pos.Y, pos.Z) * CFrame.Angles(t * 3 + i, t * 2, 0.4), 1.1 * (1 - g * 0.6))
				end
			end
			-- la voiture esquive chaque chute, puis tourne sur elle-même au milieu des cristaux
			local dx, dz = 0, 0
			for _, it in items do
				local w = sc.hop(t, it.drop - 0.02, 0.3, 1)
				dx -= it.x * 0.09 * w
				dz -= it.z * 0.09 * w
			end
			car.dx, car.dz = dx, dz
			car.dy = sc.hop(t, 1.9, 0.3, 0.8) + sc.smooth(2.05, 2.5, t) * (1 - sc.smooth(2.85, 3.05, t)) * 1.1 + sc.bounce(t, 3.05, 0.2, 20)
			car.yaw = E.inOutCubic(math.clamp((t - 2.0) / 0.95, 0, 1)) * TAU
			car.droll = math.sin(t * 2.5) * 0.05 * sc.smooth(2.05, 2.5, t) * (1 - sc.smooth(2.85, 3.05, t))
		end)
		sc.on(1.9, function()
			for _, it in items do
				it.ic:alpha(1)
				it.cr:alpha(0)
				sc.sparks(V(it.x, 3, it.z), ICE, 12, 16, 0.4, 0.6, 20)
			end
			sc.flash(ICE, 0.3, 0.25)
			sc.sfx("bighit", 0.4, 1.6, 0.8)
			sc.sfx("chimes", 0.4, 1.1, 2)
			sc.shake(0.9)
		end)
		sc.on(2.98, function()
			for _, it in items do
				it.cr:alpha(1)
			end
			sc.sparks(V(0, 6.2, 0), FROST, 60, 26, 0.5, 0.9, 14)
			sc.ring(V(0, 0.1, 0), ICE, 2, 14, 0.5)
			sc.sfx("ding", 0.5, 1.4, 1)
		end)
		local glow = sc.light(V(0, 5, 0), ICE, 26, 0)
		sc.every(function(t: number)
			glow.Brightness = 2.5 * sc.smooth(1.9, 2.2, t) * (1 - sc.smooth(2.95, 3.1, t))
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(0, 2.4, 26) }, { 1.85, V(5, 4, 27) }, { 2.7, V(-5, 6, 25), E.inOutSine }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 8, 0) }, { 1.85, V(0, 3, 0) }, { 2.7, V(0, 3.4, 0) }, { 3.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 56 }, { 1.85, 50 }, { 3.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sled Runner (Peu commun) : une pente enneigée se lève au fond entre les sapins ; il la remonte en
-- marche arrière, la dévale en laissant un ruban de lumière, décolle et fait un tour complet en l'air.
Z.sled_runner = {
	ground = SNOWGROUND,
	sky = DUSK,
	needs = { "SnowSlope", "Pine" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local slope = sc.prop("SnowSlope")
		local scf = sc.cf(0, 0, -4) * CFrame.Angles(0, math.pi, 0)
		slope:place(scf, V(1, 0.001, 1))
		sc.span(0.08, 0.6, function(k: number)
			slope:place(scf, V(1, math.max(0.001, k), 1))
		end, E.outBack)
		sc.span(2.72, 3.0, function(k: number)
			slope:place(scf, V(1, math.max(0.001, 1 - k), 1))
			if k >= 1 then
				slope:alpha(1)
			end
		end, E.inCubic)
		for i, s in { { -11, -8, 1.0 }, { 11.5, -12, 1.2 }, { -13, -20, 1.35 }, { 12.5, -24, 1.1 }, { -9.5, 4, 0.8 } } do
			local pine = sc.prop("Pine")
			sc.grow(pine, sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, i, 0), s[3], 0.15 + i * 0.07, 0.4, E.outBack)
			sc.shrink(pine, 2.7 + i * 0.02, 0.26)
		end
		-- hauteur de la pente sous la voiture (même profil que la pièce Blender)
		local function slopeY(z: number): number
			local u = math.clamp((-4 - z) / 26, 0, 1)
			return 9 * u * u * (3 - 2 * u)
		end
		local climb = sc.path({ { 0.3, 0, 0 }, { 0.55, 0, -6 }, { 1.05, 0, -27 } })
		sc.drive(climb, 0.3, 1.05, { reverse = true })
		local run = sc.path({ { 1.2, 0, -27 }, { 1.5, 0, -18 }, { 1.78, 0, -4 }, { 1.9, 0, 1 }, { 2.5, 0, 12 } })
		sc.drive(run, 1.2, 2.5, { bank = 0.01 })
		local root = sc.model.PrimaryPart or sc.model:FindFirstChildWhichIsA("BasePart", true)
		local ribbon = if root then sc.trail(root, V(-1.6, 0, 0), V(1.6, 0, 0), ColorSequence.new(C(150, 240, 255), C(255, 170, 230)), 0.9, 1) else nil
		if ribbon then
			ribbon.Enabled = false
		end
		local spin = E.track({ { 1.9, 0 }, { 2.48, TAU, E.inOutSine } })
		sc.every(function(t: number)
			if t < 1.9 then
				car.dy = slopeY(car.z)
				-- la caisse suit la pente
				local slopeAng = math.atan2(slopeY(car.z - 0.6) - slopeY(car.z + 0.6), 1.2)
				car.dpitch = if t < 1.12 then slopeAng else -slopeAng
			end
			car.dy += sc.hop(t, 1.9, 0.6, 5) + sc.bounce(t, 2.5, 0.4, 20, 7)
			car.dyaw = spin(t)
			if ribbon then
				ribbon.Enabled = t > 1.2 and t < 2.55
			end
		end)
		local back = sc.path({ { 2.62, 0, 12 }, { 2.9, 0, 3 }, { 3.02, 0, 0 } })
		sc.drive(back, 2.62, 3.02, { reverse = true })
		sc.home(3.02, 3.1)
		sc.on(1.2, function()
			sc.sfx("whoosh", 0.6, 0.9, 1.5)
			sc.sfx("riser", 0.3, 1.2, 0.8)
		end)
		sc.on(1.9, function()
			sc.dust(V(0, 0.4, 0), SNOW, 20, 14, 3)
			sc.sfx("zip", 0.4, 1.2, 0.5)
		end)
		sc.on(2.5, function()
			sc.dust(V(0, 0.3, 12), SNOW, 12, 14, 2.2, 0.5)
			sc.sparks(V(0, 0.5, 12), FROST, 40, 24, 0.5, 0.8, 30)
			sc.ring(V(0, 0.1, 12), SNOW, 2, 14, 0.5)
			sc.shake(1.1)
			sc.sfx("boom", 0.45, 1.4, 0.7)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(7, 6, 22) }, { 1.75, V(6, 3, 18), E.inOutSine }, { 2.3, V(8, 2.4, 22) }, { 3.0, V(0, 3.6, 21) }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 8, -24) }, { 1.75, V(0, 2.4, -5), E.inQuad }, { 2.3, V(0, 4, 9) }, { 3.0, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 46 }, { 2.3, 54 }, { 3.0, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Yeti Hauler (Peu commun) : des empreintes géantes s'enfoncent dans la neige en se rapprochant, le
-- yéti surgit derrière le camion et rugit ; soufflé vers l'avant, le camion se retourne et lui répond.
Z.yeti_hauler = {
	ground = SNOWGROUND,
	sky = GREYSKY,
	needs = { "Footprint", "Yeti", "Gust" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		for i = 1, 4 do
			local fp = sc.prop("Footprint")
			local x, z = (if i % 2 == 0 then 3.2 else -3.2), -27 + i * 4.2
			local t0 = 0.12 + (i - 1) * 0.22
			local cf = sc.cf(x, 0.05, z) * CFrame.Angles(0, math.pi + (if i % 2 == 0 then -0.15 else 0.15), 0)
			fp:place(cf, 1.5)
			fp:alpha(1)
			sc.on(t0, function()
				fp:alpha(0)
				sc.dust(V(x, 0.3, z), SNOW, 14, 9, 2.6, 0.7)
				sc.shake(0.6 + i * 0.15)
				sc.sfx("low", 0.4 + i * 0.05, 0.75, 0.6)
			end)
			sc.fadeOut(fp, 2.8, 0.3)
		end
		local yeti = sc.prop("Yeti")
		local ycf = sc.cf(0, 0, -11) * CFrame.Angles(0, math.pi, 0)
		rise(sc, yeti, ycf, 1.15, 17, 1.08, 1.5, E.outBack)
		local lean = E.track({ { 1.5, 0 }, { 1.68, -0.16, E.outCubic }, { 1.8, 0.3, E.outBack }, { 2.25, 0.22 }, { 2.5, -0.22, E.outBack }, { 2.6, -0.1 } })
		sc.every(function(t: number)
			if t > 1.5 and t < 2.62 then
				local roar = if t > 1.78 and t < 2.25 then math.sin(t * 60) * 0.015 else 0
				yeti:place(ycf * CFrame.Angles(lean(t) + roar, 0, roar), 1.15)
			end
		end)
		sink(sc, yeti, ycf, 1.15, 17, 2.62, 2.98)
		sc.on(1.08, function()
			sc.dust(V(0, 0.5, -11), SNOW, 40, 16, 5, 1)
			sc.shake(1.2)
			sc.sfx("sub", 0.5, 1, 1)
		end)
		-- rugissement : souffle de neige vers la caméra
		local gusts = {}
		for i = 1, 6 do
			local g = sc.prop("Gust")
			g:alpha(1)
			gusts[i] = { g = g, x = (i - 3.5) * 3.2, y = 1.5 + (i % 3) * 2.2, d = (i % 3) * 0.05 }
		end
		sc.every(function(t: number)
			for _, g in gusts do
				local k = math.clamp((t - 1.8 - g.d) / 0.5, 0, 1)
				if k > 0 and k < 1 then
					g.g:alpha(0.2 + 0.8 * k)
					g.g:place(sc.cf(g.x * (1 + k), g.y, -8 + 34 * k) * CFrame.Angles(0, math.pi / 2, 0), V(1.6, 1.4, 1.4))
				else
					g.g:alpha(1)
				end
			end
		end)
		sc.on(1.8, function()
			sc.shake(2.2)
			sc.flash(WHITE, 0.3, 0.3)
			sc.sfx("thunder", 0.5, 0.6, 1.4)
			sc.sfx("whoosh", 0.7, 0.6, 1.2)
			sc.dust(V(0, 3, -6), SNOW, 60, 40, 5, 0.9)
			sc.ring(V(0, 0.1, -9), SNOW, 3, 30, 0.6, 4)
		end)
		-- le camion : tremble, se retourne peu à peu, est soufflé en vrille, puis fait face et répond
		local peek = E.track({ { 0.3, 0 }, { 1.0, 0.9, E.inOutSine }, { 1.5, 2.5, E.outBack }, { 1.8, 2.5 } })
		local blown = E.track({ { 1.8, 0 }, { 2.3, 9.5, E.outCubic } })
		local whirl = E.track({ { 1.8, 0 }, { 2.3, TAU * 1.5, E.outCubic } })
		local face = sc.heading(0, -1)
		sc.every(function(t: number)
			if t < 1.8 then
				car.yaw = peek(t)
				car.droll = math.sin(t * 40) * 0.035 * sc.smooth(0.2, 1.0, t)
				car.dy = sc.hop(t, 0.12, 0.14, 0.2) + sc.hop(t, 0.34, 0.14, 0.3) + sc.hop(t, 0.56, 0.14, 0.4) + sc.hop(t, 0.78, 0.14, 0.5) + sc.hop(t, 1.5, 0.25, 1.2)
			elseif t < 2.62 then
				car.z = blown(t)
				car.yaw = sc.near(car.yaw, if t < 2.3 then 2.5 + whirl(t) else face)
				if t >= 2.3 then
					car.yaw = car.yaw + (sc.near(car.yaw, face) - car.yaw) * 0.3
				end
				car.dy = sc.hop(t, 2.36, 0.12, 0.6) + sc.hop(t, 2.5, 0.12, 0.6)
				car.dpitch = -sc.hop(t, 2.36, 0.12, 0.12) - sc.hop(t, 2.5, 0.12, 0.12)
			end
		end)
		local honk = sc.light(V(0, 2, 8), C(255, 240, 190), 30, 0)
		for _, ht in { 2.36, 2.5 } do
			sc.on(ht, function()
				honk.Brightness = 6
				sc.tw(honk, 0.12, { Brightness = 0 })
				sc.sfx("powered", 0.4, 1.6, 0.15)
				sc.ring(V(0, 2, 8), GOLD, 1, 7, 0.25, 1)
			end)
		end
		sc.home(2.66, 3.08, E.inOutCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(-4, 3, 24) }, { 1.6, V(-3, 2.2, 28) }, { 2.3, V(6, 3, 27), E.outCubic }, { 3.05, V(0, 3.6, 21) }, { 3.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 2, -8) }, { 1.6, V(0, 8.5, -10) }, { 2.3, V(0, 5, -2) }, { 3.05, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 46 }, { 1.6, 56 }, { 2.3, 52 }, { 3.05, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Aurora Glide (Rare) : la nuit tombe, des aurores se déroulent dans le ciel, deux rubans descendent
-- s'enrouler autour de la voiture, la soulèvent et l'emmènent planer en huit au-dessus de la neige.
Z.aurora_glide = {
	ground = SNOWGROUND,
	sky = NIGHT,
	needs = { "AuroraRibbon" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		nightMood(sc)
		local colors = { C(90, 255, 180), C(90, 220, 255), C(190, 130, 255), C(120, 255, 210), C(255, 140, 220) }
		local ribbons = {}
		for i = 1, 3 do
			local r = sc.prop("AuroraRibbon")
			r:tint(colors[i])
			ribbons[i] = { r = r, cf = sc.cf((i - 2) * 9, 9 + i * 2.2, -20 - i * 2.5) * CFrame.Angles(0, (i - 2) * 0.22, 0), t0 = 0.1 + i * 0.16 }
		end
		local wraps = {}
		for i = 1, 2 do
			local r = sc.prop("AuroraRibbon")
			r:tint(colors[3 + i])
			r:alpha(1)
			wraps[i] = r
		end
		local lift = E.track({ { 0.9, 0 }, { 1.75, 4.6, E.inOutSine }, { 3.05, 4.6 }, { 3.6, 0, E.inOutSine } })
		local glow = sc.light(V(0, 4, 0), colors[1], 34, 0)
		local sparkle = sc.sparks(V(0, 1, 0), colors[2], 0, 3, 0.45, 1.0, 2)
		sc.every(function(t: number)
			for i, rb in ribbons do
				local k = E.outCubic(math.clamp((t - rb.t0) / 0.9, 0, 1))
				local out = sc.smooth(3.25, 3.6, t)
				rb.r:alpha(math.min(1, 0.62 + 0.08 * math.sin(t * 3 + i) + out + (1 - k) * 0.4))
				rb.r:place(rb.cf * CFrame.new(math.sin(t * 0.9 + i) * 2, math.sin(t * 1.4 + i * 2) * 0.8, 0) * CFrame.Angles(math.sin(t * 1.1 + i) * 0.1, 0, 0), V(math.max(0.02, k) * 1.5, 1.3 + math.sin(t * 2 + i) * 0.2, 1))
			end
			local flight = sc.smooth(1.75, 2.0, t) * (1 - sc.smooth(2.9, 3.1, t))
			local ph = (t - 1.75) * 4.6
			-- huit couché : x large, z plus court
			local fx, fz = math.sin(ph) * 9, math.sin(ph * 2) * 4
			car.x, car.z = fx * flight, fz * flight
			car.y = lift(t)
			local dx, dz = math.cos(ph) * 9, math.cos(ph * 2) * 8
			car.yaw = sc.near(car.yaw, sc.heading(dx, dz)) * flight
			car.droll = -math.cos(ph) * 0.38 * flight + math.sin(t * 2.2) * 0.05 * sc.smooth(0.9, 1.7, t) * (1 - sc.smooth(3.1, 3.6, t))
			car.dpitch = math.sin(t * 1.7) * 0.05 * sc.smooth(0.9, 1.7, t) * (1 - sc.smooth(3.1, 3.6, t))
			car.dy = sc.bounce(t, 3.6, 0.2, 18)
			-- les deux rubans qui portent la voiture tournent autour d'elle
			for i, w in wraps do
				local on = sc.smooth(0.55, 0.95, t) * (1 - sc.smooth(3.15, 3.55, t))
				w:alpha(1 - 0.45 * on)
				local a = t * (2.6 + i * 0.5) + i * math.pi
				w:place(sc.cf(car.x, car.y + 0.4 + i * 0.3, car.z) * CFrame.Angles(0, a, 0) * CFrame.Angles(0.5 * (if i == 1 then 1 else -1), 0, 0) * CFrame.new(0, -1.2, 0), V(0.34, 0.45, 0.6))
			end
			glow.Parent.CFrame = sc.cf(car.x, car.y + 2, car.z)
			glow.Brightness = 1.1 * sc.smooth(0.6, 1.2, t) * (1 - sc.smooth(3.2, 3.6, t))
			glow.Color = colors[1]:Lerp(colors[3], 0.5 + 0.5 * math.sin(t * 2.4))
			sparkle.Parent.CFrame = sc.cf(car.x, car.y + 0.5, car.z)
			sc.rate(sparkle, if t > 1.0 and t < 3.4 then 46 else 0)
		end)
		sc.on(0.1, function()
			sc.sfx("shimmer", 0.4, 0.8, 3.5)
			sc.sfx("choir", 0.25, 1, 3.4)
		end)
		sc.on(0.9, function()
			sc.ring(V(0, 0.1, 0), colors[1], 2, 12, 0.6)
			sc.sfx("riser", 0.3, 0.8, 0.9)
		end)
		sc.on(3.6, function()
			sc.ring(V(0, 0.1, 0), colors[2], 2, 16, 0.6)
			sc.sparks(V(0, 0.6, 0), colors[1], 40, 18, 0.5, 0.9, 8)
			sc.sfx("chime", 0.4, 1, 1)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 2.2, 27) }, { 1.9, V(-6, 4, 29), E.inOutSine }, { 3.0, V(7, 7, 28), E.inOutSine }, { 3.65, V(0, 3.6, 21) }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 7, -6) }, { 1.9, V(0, 5, 0) }, { 3.0, V(0, 4.6, 0) }, { 3.65, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 54 }, { 1.9, 50 }, { 3.65, 42 } },
			0.5
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Frostbite GT (Rare) : le givre rampe depuis les pneus et gagne tout le sol, la voiture se fige
-- sous une coque de glace, puis tout explose en couronne de cristaux et elle part en toupie.
Z.frostbite_gt = {
	ground = { color = C(58, 70, 98), mat = Enum.Material.Slate },
	sky = NIGHT,
	needs = { "FrostPatch", "IceBurst", "IceSpike", "Shard_1", "Shard_2", "Shard_3" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		nightMood(sc)
		local patches = {}
		for i, s in { { 2.4, 1.5, 6 }, { -2.4, 1.5, 6.5 }, { 2.4, -1.5, 5.5 }, { -2.4, -1.5, 6 }, { 0, 0, 17 }, { 9, -6, 8 }, { -10, 5, 9 }, { -8, -9, 7 }, { 10, 7, 7.5 } } do
			local p = sc.prop("FrostPatch")
			local cf = sc.cf(s[1], 0.05 + i * 0.004, s[2]) * CFrame.Angles(0, i * 1.3, 0)
			local t0 = if i <= 4 then 0.15 + i * 0.05 else 0.7 + (i - 5) * 0.12
			p:place(cf, V(0.01, 1, 0.01))
			sc.span(t0, t0 + 1.0, function(k: number)
				p:place(cf, V(s[3] * math.max(0.01, k), 1, s[3] * math.max(0.01, k)))
			end, E.outCubic)
			sc.fadeOut(p, 3.3, 0.3)
			patches[i] = p
		end
		local crackle = sc.sparks(V(0, 0.3, 0), FROST, 0, 6, 0.3, 0.5, 4)
		crackle.Parent.Size = V(16, 0.2, 12)
		local shell = sc.ghost(ICE, Enum.Material.Ice, 1)
		local glow = sc.light(V(0, 2, 0), ICE, 30, 0)
		local donut = E.track({ { 2.42, 0 }, { 3.3, TAU * 2.5, E.outCubic } })
		sc.every(function(t: number)
			sc.rate(crackle, if t > 0.2 and t < 1.9 then 60 else 0)
			-- la voiture lutte (moteur, tremblements), puis se fige
			local fight = sc.smooth(0.2, 0.6, t) * (1 - sc.smooth(1.5, 1.9, t))
			car.droll = math.sin(t * 52) * 0.03 * fight
			car.dpitch = math.sin(t * 9) * 0.04 * fight
			sc.poseGhost(shell, car.x, car.y + car.dy, car.z, car.yaw + car.dyaw)
			local frozen = sc.smooth(1.5, 1.95, t) * (1 - sc.smooth(2.38, 2.42, t))
			sc.ghostAlpha(shell, 1 - 0.75 * frozen)
			glow.Brightness = 1.5 * frozen + 6 * sc.hop(t, 2.4, 0.5, 1)
			-- libérée : toupie sur la glace, en cercle
			local spin = sc.smooth(2.42, 2.55, t) * (1 - sc.smooth(3.15, 3.35, t))
			local a = (t - 2.42) * 7
			car.x, car.z = math.sin(a) * 3.4 * spin, (1 - math.cos(a)) * 2.6 * spin
			car.dyaw = donut(t)
			car.dy = sc.hop(t, 2.42, 0.35, 1.6) + sc.bounce(t, 2.77, 0.25, 20)
		end)
		sc.on(0.15, function()
			sc.sfx("shimmer", 0.4, 1.5, 1.8)
			sc.sfx("riserLong", 0.3, 1.1, 2.2)
		end)
		sc.on(1.9, function()
			sc.sfx("clack", 0.5, 0.8, 0.4)
			sc.flash(ICE, 0.2, 0.2)
		end)
		local burst = sc.prop("IceBurst")
		burst:place(sc.cf(0, 0, 0), V(0.01, 0.01, 0.01))
		burst:alpha(1)
		sc.span(2.4, 2.75, function(k: number)
			burst:alpha(0)
			burst:place(sc.cf(0, 0, 0) * CFrame.Angles(0, k * 0.5, 0), V(8.5 * math.max(0.01, k), 6 * math.max(0.01, k), 8.5 * math.max(0.01, k)))
		end, E.outBack)
		sc.shrink(burst, 3.25, 0.3)
		for i = 1, 6 do
			local a = i / 6 * TAU + 0.3
			local sp = sc.prop("IceSpike")
			local cf = sc.cf(math.cos(a) * 14, 0, math.sin(a) * 10 - 1) * CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, -0.3)
			rise(sc, sp, cf, 1.3 + (i % 2) * 0.5, 12, 2.45 + i * 0.05, 2.7 + i * 0.05, E.outBack)
			sink(sc, sp, cf, 1.3 + (i % 2) * 0.5, 12, 3.25, 3.55)
			sc.on(2.45 + i * 0.05, function()
				sc.sparks(V(math.cos(a) * 14, 1, math.sin(a) * 10 - 1), ICE, 12, 16, 0.4, 0.6, 30)
			end)
		end
		sc.on(2.4, function()
			sc.debris(V(0, 1.5, 0), 16, { "Shard_1", "Shard_2", "Shard_3" }, ICE, 30, 0.6, 0.9)
			sc.sparks(V(0, 2, 0), FROST, 90, 40, 0.5, 1.0, 30)
			sc.ring(V(0, 0.1, 0), ICE, 3, 28, 0.6, 3)
			sc.ring(V(0, 0.1, 0), WHITE, 2, 18, 0.4, 2, 0.08)
			sc.flash(C(200, 236, 255), 0.6, 0.35)
			sc.shake(2.4)
			sc.sfx("bighit", 0.6, 1.2, 1.2)
			sc.sfx("chimes", 0.4, 1.3, 1.6)
		end)
		sc.home(3.3, 3.6, E.outCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(5, 9, 22) }, { 1.9, V(-2, 2, 16), E.inOutSine }, { 2.38, V(-2, 1.8, 15) }, { 2.75, V(-4, 6, 30), E.outCubic }, { 3.6, V(0, 3.6, 21) }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 0.5, 0) }, { 1.9, V(0, 1.6, 0) }, { 2.75, V(0, 2.6, 0) }, { 3.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.0, 50 }, { 1.9, 38 }, { 2.38, 36 }, { 2.75, 58, E.outCubic }, { 3.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Glacier Drift (Rare) : un glacier se soulève sous la voiture, se fend, et ses plaques se mettent
-- à tourner ; la voiture saute de l'une à l'autre en glissant, puis redescend avec la dernière.
Z.glacier_drift = {
	ground = ICEGROUND,
	sky = DAY,
	needs = { "Glacier", "Plate_1", "Plate_2", "Plate_3", "Shard_1", "Shard_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local TOP = 2.55
		local glacier = sc.prop("Glacier")
		local up = E.track({ { 0.15, 0 }, { 0.9, 1, E.outBack } })
		sc.every(function(t: number)
			if t < 1.3 then
				local k = up(t)
				local shiver = if t > 0.95 then math.sin(t * 60) * 0.06 else 0
				glacier:place(sc.cf(shiver, -4 * (1 - k), 0), V(1, 1, 1))
			end
		end)
		sc.on(0.15, function()
			sc.shake(1)
			sc.sfx("sub", 0.5, 0.9, 1.2)
			sc.dust(V(0, 0.4, 0), SNOW, 30, 14, 4, 0.9)
		end)
		for i, ct in { 0.98, 1.1, 1.2 } do
			sc.on(ct, function()
				local a = i * 2.1
				sc.bolt(V(math.cos(a) * 6, TOP + 0.1, math.sin(a) * 4), V(-math.cos(a) * 5, TOP + 0.1, -math.sin(a) * 4), WHITE, 0.25, 0.3, 1.2)
				sc.sfx("clack", 0.4, 1.2 + i * 0.2, 0.3)
			end)
		end
		local plates = {}
		for i = 1, 3 do
			local p = sc.prop("Plate_" .. i)
			p:alpha(1)
			plates[i] = p
		end
		-- sur quelle plaque est la voiture : 1 de 1,3 à 1,85, 2 jusqu'à 2,4, 3 ensuite
		local jumps = { 1.85, 2.4 }
		local down = E.track({ { 2.9, 0 }, { 3.25, 1, E.inOutSine } })
		local function plateAt(i: number, t: number): (number, number, number)
			local open = E.outBack(math.clamp((t - 1.3) / 0.4, 0, 1))
			local a = (t - 1.3) * 2.3 + (i - 1) * TAU / 3
			local r = 6.4 * open
			return math.cos(a) * r, TOP - 0.45 + math.sin(t * 3 + i * 2) * 0.35 - (TOP - 0.45) * down(t), math.sin(a) * r * 0.75
		end
		sc.every(function(t: number)
			if t >= 1.3 then
				for i, p in plates do
					local x, y, z = plateAt(i, t)
					p:place(sc.cf(x, y, z) * CFrame.Angles(0, -t * 1.6 + i, 0), 1.5)
					p:alpha(sc.smooth(3.25, 3.5, t))
				end
			end
			if t < 1.3 then
				car.y = TOP * up(t)
				car.droll = math.sin(t * 48) * 0.03 * sc.smooth(0.95, 1.3, t)
			elseif t < 3.25 then
				local from = if t < jumps[1] then 1 elseif t < jumps[2] then 2 else 3
				local x, y, z = plateAt(from, t)
				-- pendant un saut on glisse de la plaque quittée vers la suivante
				for j, jt in jumps do
					if t >= jt - 0.3 and t < jt then
						local nx, ny, nz = plateAt(j + 1, t)
						local k = E.inOutSine((t - (jt - 0.3)) / 0.3)
						local ox, oy, oz = plateAt(j, t)
						x, y, z = ox + (nx - ox) * k, oy + (ny - oy) * k, oz + (nz - oz) * k
					end
				end
				local first = E.outCubic(math.clamp((t - 1.3) / 0.35, 0, 1))
				car.x, car.z = x * first, z * first
				car.y = TOP * (1 - first) + (y + 0.5) * first
				car.dy = sc.hop(t, jumps[1] - 0.3, 0.3, 2.2) + sc.hop(t, jumps[2] - 0.3, 0.3, 2.2) + sc.bounce(t, jumps[1], 0.2, 22) + sc.bounce(t, jumps[2], 0.2, 22)
				car.dyaw = (t - 1.3) * -2.6 + E.outCubic(math.clamp((t - (jumps[1] - 0.3)) / 0.4, 0, 1)) * TAU
				car.droll = 0.1
			else
				car.dyaw = 0
			end
		end)
		sc.on(1.3, function()
			glacier:alpha(1)
			sc.debris(V(0, 1.5, 0), 14, { "Shard_1", "Shard_2" }, ICE, 22, 0.8, 0.9)
			sc.sparks(V(0, 2, 0), FROST, 60, 30, 0.5, 0.9, 30)
			sc.ring(V(0, 0.1, 0), ICE, 3, 22, 0.55, 3)
			sc.flash(FROST, 0.35, 0.25)
			sc.shake(1.8)
			sc.sfx("bighit", 0.5, 1.3, 1)
			sc.sfx("whoosh", 0.4, 1.3, 1.5)
		end)
		for _, jt in jumps do
			sc.on(jt, function()
				sc.sparks(V(car.x, car.y, car.z), FROST, 16, 14, 0.4, 0.5, 30)
				sc.sfx("ding", 0.35, 1.4, 0.4)
			end)
		end
		sc.on(3.25, function()
			sc.ring(V(car.x, 0.1, car.z), ICE, 2, 12, 0.45)
			sc.dust(V(car.x, 0.3, car.z), FROST, 14, 10, 2.4)
			sc.sfx("low", 0.35, 1.4, 0.5)
		end)
		sc.home(3.28, 3.62, E.inOutCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(5, 4, 24) }, { 1.6, V(0, 12, 26), E.inOutSine }, { 2.8, V(-5, 9, 27), E.linear }, { 3.6, V(0, 3.6, 21) }, { 4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(0, 3.4, 0) }, { 1.6, V(0, 1.8, 0) }, { 2.8, V(0, 1.8, 0) }, { 3.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 46 }, { 1.6, 54 }, { 3.6, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Polar Crawler (Épique) : un tunnel de glace se dresse arche par arche ; il le contourne, s'y
-- engage par le fond, phares allumés, et chaque porte de glace claque derrière lui jusqu'à la sortie.
Z.polar_crawler = {
	ground = ICEGROUND,
	sky = NIGHT,
	needs = { "TunnelArch", "IceDoor", "Shard_1", "Shard_2", "Shard_3" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		nightMood(sc)
		local ZS = { -24, -19, -14, -9, -4 }
		local arches, doors = {}, {}
		for i, z in ZS do
			local a = sc.prop("TunnelArch")
			local cf = sc.cf(0, 0, z)
			rise(sc, a, cf, V(1, 1, 1.02), 8, 0.12 + (5 - i) * 0.12, 0.5 + (5 - i) * 0.12, E.outBack)
			a:alpha(0.3)
			arches[i] = { p = a, cf = cf }
			sc.on(0.14 + (5 - i) * 0.12, function()
				sc.dust(V(0, 0.4, z), FROST, 14, 10, 2.6, 0.6)
				sc.sfx("clack", 0.35, 0.8 + i * 0.08, 0.3)
			end)
			local d = sc.prop("IceDoor")
			d:tint(DEEP)
			d:alpha(1)
			doors[i] = { p = d, z = z - 2.4, shut = 0 }
		end
		-- contournement (0,3 → 1,25), traversée lente (1,45 → 3,3), sortie et demi-tour
		local around = sc.path({ { 0.3, 0, 0 }, { 0.55, 7, 2 }, { 0.8, 11.5, -8 }, { 1.0, 10, -22 }, { 1.15, 5, -30 }, { 1.3, 0, -30.5 } })
		sc.drive(around, 0.3, 1.3, { bank = 0.03, drift = function(t: number)
			return sc.smooth(1.0, 1.15, t) * (1 - sc.smooth(1.22, 1.3, t)) * 0.8
		end })
		local crawl = sc.path({ { 1.42, 0, -30.5 }, { 3.2, 0, -3 }, { 3.5, 0, 6 } })
		sc.drive(crawl, 1.42, 3.5, {})
		local finish = sc.path({ { 3.5, 0, 6 }, { 3.8, 3.5, 8 }, { 4.1, 2, 2 }, { 4.3, 0, 0 } })
		sc.drive(finish, 3.5, 4.3, { bank = 0.03, drift = function(t: number)
			return sc.smooth(3.6, 3.8, t) * (1 - sc.smooth(4.1, 4.3, t)) * 1.1
		end })
		sc.home(4.3, 4.5, E.outCubic)
		local beam = sc.light(V(0, 2, 0), C(255, 244, 210), 16, 0)
		local inside = sc.light(V(0, 4, -14), ICE, 40, 0)
		sc.every(function(t: number)
			beam.Parent.CFrame = sc.cf(car.x, 2.2, car.z + 2)
			beam.Brightness = 2 * sc.smooth(1.3, 1.5, t) * (1 - sc.smooth(3.5, 3.8, t))
			inside.Brightness = 1.5 * sc.smooth(0.6, 1.2, t) * (1 - sc.smooth(3.6, 3.9, t))
			-- il rampe : la caisse tangue sur la glace
			local in_ = sc.smooth(1.45, 1.6, t) * (1 - sc.smooth(3.2, 3.4, t))
			car.droll = math.sin(t * 9) * 0.05 * in_
			car.dy = math.abs(math.sin(t * 12)) * 0.18 * in_ + sc.hop(t, 3.3, 0.3, 1.4) + sc.bounce(t, 3.6, 0.2, 20)
			-- portes : chacune tombe dès que la voiture l'a dépassée
			for i, d in doors do
				if d.shut == 0 and t > 1.45 and car.z > d.z + 5.5 then
					d.shut = t
					sc.sfx("clack", 0.6, 0.7 + i * 0.05, 0.4)
					sc.sfx("low", 0.4, 1.2, 0.4, 0.12)
				end
				if d.shut > 0 and t < 3.75 then
					local k = E.outBounce(math.clamp((t - d.shut) / 0.34, 0, 1))
					d.p:alpha(0.2)
					d.p:place(sc.cf(0, 13 * (1 - k), d.z), V(1.02, 1.05, 1))
					if k > 0.4 and d.shut > 0 and d.dust == nil then
						d.dust = true
						sc.dust(V(0, 0.4, d.z + 0.6), FROST, 16, 12, 2.6, 0.5)
						sc.shake(0.7)
					end
				end
			end
		end)
		sc.on(1.42, function()
			sc.sfx("powered", 0.4, 0.7, 1.8)
		end)
		-- à la sortie, tout le tunnel s'effondre en éclats
		sc.on(3.75, function()
			for i, a in arches do
				a.p:alpha(1)
				doors[i].p:alpha(1)
				sc.debris(V(0, 4, ZS[i]), 6, { "Shard_1", "Shard_2", "Shard_3" }, ICE, 22, 0.9, 0.8)
				sc.sparks(V(0, 4, ZS[i]), FROST, 26, 26, 0.5, 0.8, 30)
			end
			sc.dust(V(0, 2, -12), FROST, 60, 20, 5, 0.9)
			sc.ring(V(0, 0.1, -10), ICE, 4, 30, 0.6, 3)
			sc.flash(FROST, 0.4, 0.3)
			sc.shake(2)
			sc.sfx("boom", 0.55, 1.1, 1.2)
			sc.sfx("chimes", 0.35, 1.4, 1.5)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(-9, 8, 24) }, { 1.5, V(9, 5, 8), E.inOutCubic }, { 3.1, V(7, 3.2, 15), E.linear }, { 3.6, V(-6, 3, 20), E.outCubic }, { 4.4, V(0, 3.6, 21) }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.9, V(2, 2, -12) }, { 1.5, V(0, 2.5, -22) }, { 3.1, V(0, 2, -5) }, { 3.6, V(0, 2, 0) }, { 4.4, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.9, 50 }, { 1.5, 50 }, { 3.1, 52 }, { 3.6, 50 }, { 4.4, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Snowplow Titan (Épique) : une montagne de neige barre le fond ; il prend son élan, la percute et
-- la fend en deux vagues géantes qui s'enroulent de chaque côté, puis revient par la tranchée.
Z.snowplow_titan = {
	ground = SNOWGROUND,
	sky = WHITEOUT,
	needs = { "SnowMound", "SnowWave", "SnowChunk_1", "SnowChunk_2" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local mound = sc.prop("SnowMound")
		local mcf = sc.cf(0, 0, -15)
		mound:place(mcf, V(1.25, 0.001, 1))
		sc.span(0.1, 0.8, function(k: number)
			mound:place(mcf, V(1.25, math.max(0.001, k) * 1.15, 1))
		end, E.outBack)
		sc.on(0.1, function()
			sc.shake(1)
			sc.sfx("sub", 0.5, 0.8, 1.4)
			sc.dust(V(0, 1, -12), SNOW, 40, 16, 5, 1)
		end)
		-- élan en marche arrière vers la caméra, moteur qui gronde, puis charge
		local windup = sc.path({ { 0.45, 0, 0 }, { 1.1, 0, 9.5 } })
		sc.drive(windup, 0.45, 1.1, { reverse = true })
		local charge = sc.path({ { 1.5, 0, 9.5 }, { 1.95, 0, -6 }, { 2.3, 0, -24 }, { 2.5, 0, -29 } })
		sc.drive(charge, 1.5, 2.5, {})
		local comeback = sc.path({ { 2.5, 0, -29 }, { 2.72, 4, -31 }, { 2.9, 2.5, -25 }, { 3.3, 0, -10 }, { 3.75, 0, 3 }, { 4.05, 0, 0 } })
		sc.drive(comeback, 2.5, 4.05, { bank = 0.025, drift = function(t: number)
			return sc.smooth(2.5, 2.65, t) * (1 - sc.smooth(2.85, 3.0, t)) * 1.3
		end })
		sc.home(4.05, 4.4, E.outCubic)
		local plume = sc.dust(V(0, 1, 0), SNOW, 0, 16, 3.4, 0.7)
		sc.every(function(t: number)
			car.droll = math.sin(t * 50) * 0.03 * sc.smooth(1.1, 1.3, t) * (1 - sc.smooth(1.5, 1.6, t))
			car.dpitch = -0.07 * sc.smooth(1.1, 1.45, t) * (1 - sc.smooth(1.5, 1.6, t)) + 0.06 * sc.smooth(1.5, 1.7, t) * (1 - sc.smooth(2.3, 2.5, t))
			car.dy = sc.hop(t, 3.75, 0.3, 1.8) + sc.bounce(t, 4.05, 0.3, 20)
			plume.Parent.CFrame = sc.cf(car.x, 1, car.z)
			sc.rate(plume, if (t > 1.5 and t < 2.5) or (t > 2.9 and t < 3.7) then 70 else 0)
		end)
		sc.on(1.12, function()
			sc.sfx("powered", 0.5, 0.6, 0.5)
			sc.sfx("riser", 0.4, 0.9, 0.5)
		end)
		sc.on(1.5, function()
			sc.sfx("whoosh", 0.7, 0.8, 1)
		end)
		-- percussion (1,95) : la montagne s'ouvre en deux vagues
		local waves = {}
		for i, side in { -1, 1 } do
			local w = sc.prop("SnowWave")
			w:alpha(1)
			waves[i] = { p = w, side = side }
		end
		local open = E.track({ { 1.95, 0 }, { 2.5, 1, E.outCubic } })
		local curl = E.track({ { 1.95, 0 }, { 2.35, 1.3, E.outBack }, { 3.3, 1.15 }, { 3.9, 0, E.inCubic } })
		sc.every(function(t: number)
			if t >= 1.95 and t < 3.95 then
				for _, w in waves do
					local x = w.side * (2.5 + 5.5 * open(t))
					local yaw = if w.side > 0 then math.pi else 0
					w.p:alpha(0)
					w.p:place(sc.cf(x, 0, -14) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, -0.18 * open(t)), V(1.5, math.max(0.01, curl(t)) * 1.7, 1.7))
				end
			elseif t >= 3.95 then
				for _, w in waves do
					w.p:alpha(1)
				end
			end
		end)
		local rain = snowfall(sc, 0.5, 9)
		sc.on(1.95, function()
			mound:alpha(1)
			sc.debris(V(0, 5, -13), 18, { "SnowChunk_1", "SnowChunk_2" }, SNOW, 34, 1.4, 1.1)
			sc.sparks(V(0, 5, -13), SNOW, 100, 46, 0.7, 1.3, 30)
			sc.dust(V(0, 4, -12), SNOW, 70, 30, 7, 1.2)
			sc.ring(V(0, 0.1, -12), SNOW, 4, 34, 0.7, 4)
			sc.flash(WHITE, 0.55, 0.35)
			sc.shake(2.8)
			sc.sfx("boom", 0.7, 0.8, 1.4)
			sc.sfx("bighit", 0.5, 0.9, 1)
			sc.rate(rain, 160)
		end)
		sc.on(3.5, function()
			sc.rate(rain, 0)
		end)
		sc.on(3.9, function()
			sc.dust(V(-9, 1, -14), SNOW, 30, 14, 5, 0.9)
			sc.dust(V(9, 1, -14), SNOW, 30, 14, 5, 0.9)
			sc.sfx("low", 0.4, 0.9, 0.8)
		end)
		sc.on(4.05, function()
			sc.ring(V(0, 0.1, 0), SNOW, 2, 14, 0.5)
			sc.dust(V(0, 0.3, 0), SNOW, 20, 12, 3)
			sc.shake(0.9)
			sc.sfx("ding", 0.4, 1, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.8, V(-3, 5, 26) }, { 1.45, V(-8, 2.6, 20), E.inOutSine }, { 1.95, V(-5, 3, 14), E.linear }, { 2.5, V(0, 7, 16), E.outCubic }, { 3.4, V(0, 3.4, 22), E.inOutSine }, { 4.3, V(0, 3.6, 21) }, { 4.8, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 0.8, V(0, 5, -12) }, { 1.45, V(0, 2, 6) }, { 1.95, V(0, 4, -12) }, { 2.5, V(0, 5, -16) }, { 3.4, V(0, 2.4, -8) }, { 4.3, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 0.8, 50 }, { 1.45, 46 }, { 1.95, 62, E.inQuad }, { 2.5, 56 }, { 4.3, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Blizzard Phantom (Légendaire) : le blizzard se lève et l'efface ; son double de glace surgit en
-- trois endroits, la tempête se referme, éclate, et il réapparaît sous une coque de givre qui s'évapore.
Z.blizzard_phantom = {
	ground = { color = C(176, 194, 222), mat = Enum.Material.Snow },
	sky = GREYSKY,
	needs = { "Gust", "StormWall", "Snowflake" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		local fog = E.track({ { 0.1, 0 }, { 1.1, 1, E.inQuad }, { 3.75, 1 }, { 4.1, 0, E.outCubic } })
		local gusts = {}
		for i = 1, 10 do
			local g = sc.prop("Gust")
			g:alpha(1)
			gusts[i] = { g = g, y = 1 + (i * 1.7) % 9, z = -16 + (i * 5.3) % 26, sp = 46 + (i % 4) * 14, off = i * 0.37 }
		end
		local snow = sc.sparks(V(-30, 8, 0), SNOW, 0, 46, 0.6, 1.3, 2)
		snow.Parent.Size = V(1, 18, 34)
		snow.EmissionDirection = Enum.NormalId.Right
		snow.SpreadAngle = Vector2.new(8, 8)
		local walls = {}
		for i = 1, 4 do
			local w = sc.prop("StormWall")
			w:tint(SNOW)
			w:set({ Material = Enum.Material.Snow })
			w:alpha(1)
			walls[i] = w
		end
		local radius = E.track({ { 2.9, 34 }, { 3.7, 9, E.inCubic }, { 3.78, 9 }, { 4.25, 40, E.outCubic } })
		local phantom = sc.ghost(C(120, 220, 255), Enum.Material.Neon, 1)
		-- trois apparitions : { début, fin, x0, z0, x1, z1, hauteur }
		local shows = { { 1.35, 1.95, -16, -7, 4, -5, 0 }, { 2.0, 2.6, 15, 6, -5, 8, 0 }, { 2.62, 3.2, -11, -2, 11, -2, 6.5 } }
		local shell = sc.ghost(FROST, Enum.Material.Ice, 1)
		local glow = sc.light(V(0, 3, 0), ICE, 34, 0)
		sc.every(function(t: number, dt: number)
			local f = fog(t)
			sc.mood({ ambient = C(150, 166, 196):Lerp(C(176, 188, 212), f), outdoor = C(150, 166, 196):Lerp(C(176, 188, 212), f), ccTint = C(226, 238, 255) })
			sc.expose(-0.15)
			sc.rate(snow, 120 * f)
			for _, g in gusts do
				local ph = ((t + g.off) * g.sp) % 80 - 40
				g.g:alpha(1 - 0.5 * f)
				g.g:place(sc.cf(ph, g.y, g.z) * CFrame.Angles(0, 0, 0.05), V(2.2, 1.6, 1.6))
			end
			-- la voiture s'efface dans le blanc
			car.droll = math.sin(t * 40) * 0.03 * sc.smooth(0.3, 1.0, t) * (1 - sc.smooth(1.1, 1.15, t))
			car.hide = if t > 1.12 and t < 3.78 then 1 else 0
			-- le double de glace
			local vis = 1
			for _, s in shows do
				if t >= s[1] and t < s[2] then
					local k = (t - s[1]) / (s[2] - s[1])
					local x, z = s[3] + (s[5] - s[3]) * E.outCubic(k), s[4] + (s[6] - s[4]) * E.outCubic(k)
					local y = s[7] * math.sin(k * math.pi)
					sc.poseGhost(phantom, x, y, z, sc.heading(s[5] - s[3], s[6] - s[4]) + 0.7 * (1 - k), if s[7] > 0 then (0.5 - k) * 0.8 else 0, (1 - k) * 0.2)
					vis = 1 - 0.85 * math.sin(k * math.pi) ^ 0.5
				end
			end
			sc.ghostAlpha(phantom, vis)
			-- la tempête se referme puis éclate
			if t > 2.9 and t < 4.25 then
				for i, w in walls do
					w:alpha(0.55 + 0.45 * sc.smooth(3.8, 4.25, t))
					w:place(sc.cf(0, 0, 0) * CFrame.Angles(0, t * 5 + i * math.pi / 2, 0), V(radius(t), 1.2, radius(t)))
				end
			elseif t >= 4.25 then
				for _, w in walls do
					w:alpha(1)
				end
			end
			-- retour : coque de givre qui s'évapore, puis tour d'honneur lent
			sc.poseGhost(shell, car.x, car.y + car.dy, car.z, car.yaw + car.dyaw)
			sc.ghostAlpha(shell, 1 - 0.7 * sc.smooth(3.76, 3.8, t) * (1 - sc.smooth(4.25, 4.75, t)))
			car.dyaw = E.inOutSine(math.clamp((t - 4.3) / 0.85, 0, 1)) * TAU
			car.dy = sc.hop(t, 3.78, 0.4, 1.4) + sc.bounce(t, 4.18, 0.25, 20)
			glow.Brightness = 2 * sc.hop(t, 3.7, 1.1, 1)
		end)
		for i, s in shows do
			sc.on(s[1], function()
				sc.sfx("whoosh", 0.5, 1.3 + i * 0.15, 0.7)
				sc.sfx("shimmer", 0.3, 1.5, 0.7)
				sc.sparks(V(s[3], 2 + s[7] * 0.3, s[4]), ICE, 20, 18, 0.5, 0.6, 6)
			end)
			sc.on(s[2], function()
				sc.sparks(V(s[5], 2 + s[7] * 0.3, s[6]), FROST, 26, 20, 0.5, 0.7, 6)
				sc.dust(V(s[5], 1.5, s[6]), SNOW, 14, 12, 3, 0.6)
			end)
		end
		sc.on(0.1, function()
			sc.sfx("riserLong", 0.4, 0.8, 3.4)
			sc.sfx("whoosh", 0.6, 0.5, 3)
		end)
		sc.on(1.12, function()
			sc.dust(V(0, 1.5, 0), SNOW, 30, 14, 4, 0.7)
			sc.sfx("suck", 0.4, 1.4, 0.5)
		end)
		sc.on(3.78, function()
			sc.flash(WHITE, 0.5, 0.35)
			sc.shake(2.6)
			sc.ring(V(0, 0.1, 0), ICE, 4, 38, 0.7, 4)
			sc.ring(V(0, 0.1, 0), WHITE, 2, 24, 0.5, 2, 0.1)
			sc.sparks(V(0, 3, 0), FROST, 120, 50, 0.6, 1.2, 14)
			sc.sfx("bighit", 0.7, 1, 1.4)
			sc.sfx("angels", 0.4, 1, 1.8)
		end)
		local flakes = {}
		for i = 1, 8 do
			local fl = sc.prop("Snowflake")
			fl:alpha(1)
			flakes[i] = { p = fl, x = (i - 4.5) * 4.6, z = -6 + (i * 3.1) % 10, t0 = 4.0 + (i % 4) * 0.08 }
		end
		sc.every(function(t: number)
			for i, fl in flakes do
				local k = math.clamp((t - fl.t0) / 1.0, 0, 1)
				if k > 0 and k < 1 then
					fl.p:alpha(0.1 + 0.9 * k * k)
					fl.p:place(sc.cf(fl.x + math.sin(t * 2 + i) * 1.2, 14 - 12 * k, fl.z) * CFrame.Angles(math.pi / 2, t * 2 + i, 0), 1.3)
				else
					fl.p:alpha(1)
				end
			end
		end)
		sc.on(4.3, function()
			sc.sfx("chimes", 0.4, 0.9, 1.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.1, V(0, 3, 25) }, { 1.9, V(-4, 3.5, 27), E.inOutSine }, { 2.6, V(5, 3, 26), E.inOutSine }, { 3.2, V(0, 5, 30), E.inOutSine }, { 3.75, V(0, 2.4, 17), E.inCubic }, { 4.3, V(-3, 3, 19), E.outCubic }, { 5.2, V(0, 3.6, 21) }, { 5.6, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.1, V(0, 2, 0) }, { 1.9, V(-3, 2, -5) }, { 2.6, V(2, 2, 6) }, { 3.2, V(0, 4, -1) }, { 3.75, V(0, 2, 0) }, { 5.2, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.1, 48 }, { 3.2, 54 }, { 3.75, 38, E.inCubic }, { 4.3, 46, E.outCubic }, { 5.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Glacial Sovereign (Mythique) : un trône de glace s'élève, ses flèches poussent, une allée de pics
-- se dresse ; la voiture recule jusqu'au trône, une couronne descend dans une colonne de lumière,
-- la neige royale tombe, puis elle redescend l'allée, couronnée.
Z.glacial_sovereign = {
	ground = ICEGROUND,
	sky = NIGHT,
	needs = { "Throne", "Crown", "IceSpike", "AuroraRibbon", "Pillar", "Snowflake", "Glint" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		nightMood(sc)
		local tcf = sc.cf(0, 0, -14) * CFrame.Angles(0, math.pi, 0)
		local TS = 1.5
		local ice = sc.prop("Throne__ice")
		local spires = sc.prop("Throne__spires")
		local trim = sc.prop("Throne__trim")
		rise(sc, ice, tcf, TS, 26, 0.15, 1.2, E.outCubic)
		spires:place(tcf, V(TS, 0.001, TS))
		spires:alpha(1)
		sc.span(1.15, 1.9, function(k: number)
			spires:alpha(0)
			spires:place(tcf * CFrame.new(0, 13 * (1 - k), 0), V(TS, math.max(0.001, k) * TS, TS))
		end, E.outBack)
		trim:place(tcf, TS)
		trim:alpha(1)
		sc.fadeIn(trim, 1.9, 0.4)
		sink(sc, ice, tcf, TS, 32, 5.35, 5.95)
		sink(sc, spires, tcf, TS, 32, 5.35, 5.95)
		sink(sc, trim, tcf, TS, 32, 5.35, 5.95)
		sc.on(0.15, function()
			sc.shake(1.2)
			sc.sfx("sub", 0.6, 0.7, 1.8)
			sc.sfx("riserLong", 0.3, 0.7, 3)
			sc.dust(V(0, 0.5, -15), FROST, 50, 16, 5, 1.1)
		end)
		sc.on(1.15, function()
			sc.sfx("chimes", 0.4, 0.8, 1.6)
			sc.shake(0.8)
		end)
		sc.on(1.9, function()
			sc.flash(ICE, 0.25, 0.3)
			sc.sfx("ding", 0.5, 0.8, 1.2)
		end)
		-- allée de pics de glace
		for i = 1, 6 do
			local side = if i % 2 == 0 then 1 else -1
			local row = math.floor((i - 1) / 2)
			local sp = sc.prop("IceSpike")
			local cf = sc.cf(side * 11, 0, -8 + row * 7) * CFrame.Angles(0, i, 0) * CFrame.Angles(0, 0, side * -0.12)
			rise(sc, sp, cf, 1.25 - row * 0.15, 10, 1.5 + i * 0.09, 1.78 + i * 0.09, E.outBack)
			sink(sc, sp, cf, 1.25 - row * 0.15, 10, 5.3 + i * 0.03, 5.7 + i * 0.03)
			sc.on(1.5 + i * 0.09, function()
				sc.sparks(V(side * 11, 1, -8 + row * 7), ICE, 10, 14, 0.4, 0.6, 30)
				sc.sfx("tick", 0.3, 1.2 + i * 0.1, 0.3)
			end)
		end
		-- aurores derrière le trône
		local colors = { C(90, 255, 190), C(120, 200, 255), C(190, 140, 255) }
		local auroras = {}
		for i = 1, 3 do
			local r = sc.prop("AuroraRibbon")
			r:tint(colors[i])
			auroras[i] = { r = r, cf = sc.cf((i - 2) * 6, 14 + i * 2.4, -24 - i * 2) }
		end
		-- la voiture : regarde le trône se lever, puis recule jusqu'à lui et fait face à la caméra
		local faceCam = sc.heading(0, 1)
		local watch = E.track({ { 0.35, 0 }, { 0.9, sc.near(0, sc.heading(0, -1)), E.inOutCubic }, { 2.2, sc.near(0, sc.heading(0, -1)) } })
		local toThrone = sc.path({ { 2.3, 0, 0 }, { 2.7, 2.5, -3 }, { 3.1, 0, -7.5 } })
		local crown = sc.prop("Crown")
		crown:alpha(1)
		local pillar = sc.prop("Pillar")
		pillar:tint(C(190, 236, 255))
		pillar:alpha(1)
		local halo = sc.light(V(0, 7, -7.5), C(200, 236, 255), 22, 0)
		local crownY = E.track({ { 3.2, 22 }, { 3.95, 5.6, E.outCubic }, { 4.7, 5.6 }, { 5.45, 5.6 }, { 5.8, 12, E.inCubic } })
		local hover = E.track({ { 3.95, 0 }, { 4.3, 1.3, E.outCubic }, { 4.6, 1.3 }, { 4.8, 0, E.inOutSine } })
		local parade = sc.path({ { 4.8, 0, -7.5 }, { 5.55, 0, 0 } })
		sc.every(function(t: number)
			for i, a in auroras do
				local k = E.outCubic(math.clamp((t - 1.9 - i * 0.15) / 1.0, 0, 1))
				a.r:alpha(math.min(1, 0.62 + 0.4 * (1 - k) + sc.smooth(5.3, 5.7, t)))
				a.r:place(a.cf * CFrame.new(math.sin(t * 0.8 + i) * 2, math.sin(t * 1.3 + i) * 0.7, 0), V(math.max(0.02, k) * 1.6, 1.5 + math.sin(t * 2 + i) * 0.2, 1))
			end
			if t < 2.3 then
				car.yaw = watch(t)
				car.dy = sc.hop(t, 0.15, 0.2, 0.4)
			elseif t < 3.1 then
				-- sc.drive (plus bas) mène la marche arrière
			elseif t < 4.8 then
				car.yaw = sc.near(car.yaw, faceCam)
				car.y = hover(t)
				car.droll = math.sin(t * 2.4) * 0.04 * sc.smooth(3.95, 4.3, t)
			end
			car.dy += sc.bounce(t, 4.8, 0.15, 20)
			if t >= 3.2 and t < 5.8 then
				crown:alpha(sc.smooth(5.55, 5.8, t))
				crown:place(sc.cf(car.x, crownY(t) + car.y, car.z) * CFrame.Angles(0.08 * math.sin(t * 3), t * 1.6, 0), 3.1)
				local beam = sc.smooth(3.2, 3.6, t) * (1 - sc.smooth(4.5, 4.9, t))
				pillar:alpha(1 - 0.3 * beam)
				pillar:place(sc.cf(0, 0, -7.5), V(3 + math.sin(t * 9) * 0.3, 30, 3 + math.sin(t * 9) * 0.3))
				halo.Brightness = 1.6 * beam
			elseif t >= 5.8 then
				crown:alpha(1)
				pillar:alpha(1)
			end
		end)
		sc.drive(toThrone, 2.3, 3.1, { reverse = true, bank = 0.01 })
		sc.drive(parade, 4.8, 5.55, {})
		sc.home(5.55, 5.9, E.outCubic)
		sc.on(3.2, function()
			sc.sfx("choir", 0.45, 1, 2.6)
			sc.sfx("shimmer", 0.4, 1.2, 1.6)
		end)
		-- couronnement
		local royal = snowfall(sc, 0.55, 6)
		royal.Color = ColorSequence.new(WHITE, C(180, 230, 255))
		sc.on(3.95, function()
			sc.flash(C(210, 240, 255), 0.35, 0.35)
			sc.ring(V(0, 0.2, -7.5), ICE, 3, 30, 0.8, 3)
			sc.ring(V(0, 5.6, -7.5), GOLD, 2, 12, 0.5, 2)
			sc.sparks(V(0, 6, -7.5), GOLD, 70, 30, 0.6, 1.2, 10)
			sc.sparks(V(0, 6, -7.5), FROST, 70, 36, 0.6, 1.2, 10)
			sc.shake(1.6)
			sc.sfx("triumph", 0.5, 1, 2.2)
			sc.sfx("angels", 0.4, 1, 2)
			sc.rate(royal, 110)
		end)
		sc.on(5.35, function()
			sc.rate(royal, 0)
		end)
		local flakes = {}
		for i = 1, 12 do
			local fl = sc.prop("Snowflake")
			fl:tint(if i % 3 == 0 then GOLD else C(200, 240, 255))
			fl:alpha(1)
			flakes[i] = { p = fl, x = (i - 6.5) * 3.6, z = -12 + (i * 3.7) % 16, t0 = 3.95 + (i % 5) * 0.14 }
		end
		sc.every(function(t: number)
			for i, fl in flakes do
				local k = math.clamp((t - fl.t0) / 1.25, 0, 1)
				if k > 0 and k < 1 then
					fl.p:alpha(0.05 + 0.95 * k ^ 3)
					fl.p:place(sc.cf(fl.x + math.sin(t * 1.6 + i) * 1.4, 16 - 14 * k, fl.z) * CFrame.Angles(math.pi / 2, t * 1.8 + i, 0), 1.6)
				else
					fl.p:alpha(1)
				end
			end
		end)
		sc.on(5.8, function()
			sc.sparks(V(0, 10, 0), GOLD, 50, 26, 0.5, 0.9, 10)
			sc.sfx("ding", 0.5, 1.2, 1)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.2, V(0, 2.2, 27) }, { 2.2, V(6, 5, 26), E.inOutSine }, { 3.1, V(-5, 3, 20), E.inOutSine }, { 3.9, V(3, 3, 13), E.inOutSine }, { 4.7, V(-3, 6, 18), E.inOutSine }, { 5.6, V(0, 3.6, 21), E.inOutCubic }, { 6.4, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.2, V(0, 9, -14) }, { 2.2, V(0, 7, -12) }, { 3.1, V(0, 4, -8) }, { 3.9, V(0, 5, -8) }, { 4.7, V(0, 4, -8) }, { 5.6, V(0, 1.6, 0) } },
			{ { 0, 42 }, { 1.2, 56 }, { 2.2, 52 }, { 3.9, 50 }, { 4.7, 58 }, { 5.6, 42 } }
		)
	end,
}

return Z
