--!strict
-- Scènes signature de la zone 1, Canyon du désert : une mise en scène par voiture.
-- Accessoires Blender : blender/scenekit_z1.py. Moteur et repère : voir Signature/init.luau.
-- Durées (GameConfig.SCENE_TIME) : Commun 3,0 s, Peu commun 3,4 s, Rare 4,0 s, Épique 4,8 s, Légendaire 5,6 s.

local C = Color3.fromRGB
local V = Vector3.new
local TAU = math.pi * 2

local SAND = C(226, 186, 120)
local DUST = C(214, 176, 122)
local ROCK = C(196, 106, 68)
local PINK = C(255, 120, 170)
local GOLD = C(255, 204, 84)
local WHITE = Color3.new(1, 1, 1)
local GROUND = { color = SAND, mat = Enum.Material.Sand }
local SUNSET = { C(52, 38, 92), C(196, 92, 84), C(255, 170, 92), C(255, 222, 150) }
local NOON = { C(64, 132, 214), C(140, 196, 236), C(246, 226, 176) }
local STORM = { C(48, 30, 22), C(128, 78, 40), C(190, 130, 70) }

local function mood(sc: any)
	sc.mood({ ambient = C(178, 160, 142), outdoor = C(178, 160, 142), ccTint = C(255, 242, 226) })
	sc.expose(0)
end

local Z: { [string]: any } = {}

---------------------------------------------------------------------------------------------------
-- Cactus Cruiser (Commun) : des cactus poussent autour de la voiture, qui sursaute à chacun, puis
-- fleurissent ensemble ; elle fête ça d'une pirouette sous une pluie de pétales.
Z.cactus_cruiser = {
	ground = GROUND,
	sky = NOON,
	needs = { "Cactus", "Barrel" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local spots = { { -9.5, -3.5, 1.0, 0.3 }, { 8.8, -5.5, 1.15, 2.9 }, { -4.2, -9, 0.85, 0.2 }, { 12.5, 1.5, 0.8, 3.3 }, { -13, 3.8, 0.72, -0.3 } }
		for i, s in spots do
			local t0 = 0.28 + (i - 1) * 0.15
			local body, flower = sc.prop("Cactus__body"), sc.prop("Cactus__flower")
			local cf = sc.cf(s[1], 0, s[2]) * CFrame.Angles(0, s[4], 0)
			sc.grow(body, cf, s[3], t0, 0.5)
			flower:place(cf, s[3])
			flower:alpha(1)
			sc.on(t0, function()
				sc.dust(V(s[1], 0.3, s[2]), DUST, 9, 8, 2.2, 0.8)
				sc.sfx("tick", 0.4, 0.7 + i * 0.1, 0.3)
			end)
			local tb = 1.4 + (i - 1) * 0.07
			sc.span(tb, tb + 0.3, function(k: number)
				flower:alpha(0)
				flower:puff(math.max(0.01, k))
			end, E.outBack)
			sc.on(tb, function()
				sc.sparks(V(s[1], 8.4 * s[3], s[2]), PINK, 12, 13, 0.6, 0.8, 16)
				sc.sfx("ding", 0.25, 1 + i * 0.12, 0.6)
			end)
			sc.shrink(body, 2.3 + (i - 1) * 0.04, 0.28)
			sc.shrink(flower, 2.3 + (i - 1) * 0.04, 0.28)
		end
		for i, s in { { 5.5, 6.5, 0.8 }, { -6.5, 6, 0.65 }, { 2, -7.5, 0.9 } } do
			local b = sc.prop("Barrel")
			sc.grow(b, sc.cf(s[1], 0, s[2]), s[3], 0.5 + i * 0.2, 0.4)
			sc.shrink(b, 2.32, 0.28)
		end
		local petals = sc.emitter(V(0, 13, -1), {
			_size = V(26, 0.5, 16),
			Color = ColorSequence.new(PINK, C(255, 210, 225)),
			Size = sc.seq(0.45, 0.3),
			Lifetime = NumberRange.new(1.2, 1.6),
			Speed = NumberRange.new(6, 9),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(20, 20),
			RotSpeed = NumberRange.new(-180, 180),
			Rotation = NumberRange.new(0, 360),
			LightEmission = 0.4,
		})
		sc.on(1.4, function()
			sc.rate(petals, 70)
		end)
		sc.on(2.0, function()
			sc.rate(petals, 0)
		end)
		-- la voiture : regards à gauche et à droite, petits sursauts, puis pirouette
		local look = E.track({ { 0, 0 }, { 0.42, -0.38, E.outBack }, { 0.7, 0.32, E.outBack }, { 0.98, -0.2, E.outBack }, { 1.3, 0 }, { 1.45, -0.25, E.inQuad }, { 2.12, TAU, E.outCubic } })
		sc.every(function(t: number)
			car.yaw = look(t)
			car.y = sc.hop(t, 0.28, 0.2, 0.4) + sc.hop(t, 0.58, 0.2, 0.35) + sc.hop(t, 0.88, 0.2, 0.3) + sc.hop(t, 1.47, 0.6, 2.1) + sc.bounce(t, 2.07, 0.3)
			car.pitch = sc.hop(t, 1.47, 0.6, 0.16) + sc.bounce(t, 2.07, 0.05, 20)
			car.roll = math.sin(t * 30) * 0.02 * sc.hop(t, 0.2, 1.0, 1)
		end)
		sc.on(2.07, function()
			sc.dust(V(0, 0.3, 0), DUST, 14, 12, 2.5)
			sc.ring(V(0, 0.1, 0), SAND, 3, 12, 0.5)
			sc.shake(0.5)
			sc.sfx("low", 0.4, 1.3, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.25, V(7, 7, 27) }, { 2.15, V(-3, 3.4, 19), E.inOutCubic }, { 3, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.25, V(0, 3.6, -1) }, { 2.15, V(0, 1.8, 0) } },
			{ { 0, 42 }, { 1.25, 50 }, { 2.15, 40 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Canyon Runner (Commun) : deux parois surgissent, la voiture recule au fond du canyon, fonce vers
-- la caméra en montant sur la paroi, et ressort dans un nuage de poussière.
Z.canyon_runner = {
	ground = GROUND,
	sky = SUNSET,
	needs = { "CanyonWall" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		for i, side in { -1, 1 } do
			local w = sc.prop("CanyonWall")
			local cf = sc.cf(side * 11.5, 0, -6) * CFrame.Angles(0, -side * math.pi / 2, 0)
			w:place(cf, V(1.15, 0.001, 1))
			sc.span(0.1 + i * 0.08, 0.75 + i * 0.08, function(k: number)
				w:place(cf, V(1.15, math.max(0.001, k), 1))
			end, E.outBack)
			sc.span(2.3, 2.6, function(k: number)
				w:place(cf, V(1.15, math.max(0.001, 1 - k), 1))
				if k >= 1 then
					w:alpha(1)
				end
			end, E.inCubic)
		end
		sc.on(0.15, function()
			sc.shake(0.7)
			sc.sfx("low", 0.5, 0.7, 1)
			sc.dust(V(-10, 0.4, -4), DUST, 16, 9, 3)
			sc.dust(V(10, 0.4, -4), DUST, 16, 9, 3)
		end)
		-- recul au fond (0,35 → 1,05), charge avec passage sur la paroi (1,1 → 2,0), dérapage de retour
		local back = sc.path({ { 0.35, 0, 0 }, { 0.6, 0.5, -3 }, { 1.05, 0, -15 } })
		local charge = sc.path({ { 1.12, 0, -15 }, { 1.36, 3.5, -9, 0.4 }, { 1.56, 6.6, -3, 2.9 }, { 1.74, 5.4, 3, 1.6 }, { 1.92, 2.5, 8, 0 }, { 2.16, -2.5, 6.5 }, { 2.44, 0, 0 } })
		sc.drive(back, 0.35, 1.08, { reverse = true, bank = 0.01 })
		local wallRoll = E.track({ { 1.26, 0 }, { 1.54, -0.85, E.outCubic }, { 1.78, -0.3 }, { 1.92, 0 } })
		sc.drive(charge, 1.12, 2.44, {
			bank = 0.02,
			pitch = 0.25,
			roll = wallRoll,
			drift = function(t: number)
				return sc.smooth(1.9, 2.12, t) * (1 - sc.smooth(2.25, 2.44, t)) * 0.7
			end,
		})
		sc.home(2.44, 2.68, E.outCubic)
		local trail = sc.dust(V(0, 0, 0), DUST, 0, 6, 2.2, 0.9)
		sc.every(function(t: number)
			trail.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(trail, if t > 1.1 and t < 2.4 then 46 else (if t > 0.4 and t < 1.05 then 16 else 0))
			car.dy = sc.bounce(t, 1.94, 0.3)
		end)
		sc.on(1.1, function()
			sc.sfx("whoosh", 0.6, 0.8, 1)
			sc.sfx("zip", 0.3, 0.7, 1)
		end)
		sc.on(1.92, function()
			sc.dust(V(2.5, 0.5, 8), DUST, 30, 16, 4, 1.1)
			sc.shake(0.9)
			sc.debris(V(4, 0.5, 4), 7, { "Pebble_1", "Pebble_2", "Shard_2" }, ROCK, 16, 0.55, 0.8)
			sc.sfx("low", 0.55, 1, 0.8)
		end)
		-- caméra dans l'axe du canyon, au ras du sol ; elle encaisse le passage de la voiture
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(-1.5, 1.6, 20) }, { 1.9, V(-2.2, 1.3, 17.5) }, { 2.5, V(0, 3.4, 21) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 2.4, -12) }, { 1.55, V(5, 3.2, -3) }, { 1.95, V(2, 1.4, 6), E.outCubic }, { 2.5, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.0, 34 }, { 1.9, 58, E.inCubic }, { 2.5, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Dune Hopper (Commun) : s'enfonce dans le sable, file sous la surface, puis jaillit et saute
-- par-dessus une dune avant une réception sur les suspensions.
Z.dune_hopper = {
	ground = GROUND,
	sky = NOON,
	needs = { "Dune" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local dune = sc.prop("Dune")
		local dcf = sc.cf(0.5, 0, -1)
		dune:place(dcf, V(1, 0.001, 1))
		sc.span(0.72, 1.2, function(k: number)
			dune:place(dcf, V(0.95, math.max(0.001, k) * 1.15, 1.2))
		end, E.outBack)
		sc.span(2.25, 2.6, function(k: number)
			dune:place(dcf, V(0.95, math.max(0.001, 1 - k) * 1.15, 1.2))
			if k >= 1 then
				dune:alpha(1)
			end
		end, E.inCubic)
		-- plongée : la voiture frétille et s'enfonce
		local sink = E.track({ { 0.15, 0 }, { 0.3, 0.35, E.outQuad }, { 0.7, -4.4, E.inBack } })
		local furrow = sc.dust(V(0, 0.2, 0), DUST, 0, 5, 1.8, 0.7)
		local jump = sc.path({ { 1.2, -13, 1.5, -3.5 }, { 1.36, -10, 1.2, 1.5 }, { 1.64, -2.5, 0.6, 7.8 }, { 1.86, 4, 0.3, 6.2 }, { 2.1, 10, 0, 0 } })
		local back = sc.path({ { 2.2, 10, 0 }, { 2.4, 6, 2.6 }, { 2.62, 0, 0 } })
		sc.every(function(t: number)
			if t < 0.72 then
				car.y = sink(t)
				car.roll = math.sin(t * 34) * 0.07 * sc.smooth(0.15, 0.4, t)
				car.pitch = -0.22 * sc.smooth(0.3, 0.7, t)
			elseif t < 1.2 then
				-- sous le sable : seul le sillon file vers la gauche
				local k = (t - 0.72) / 0.48
				car.x, car.y, car.z, car.roll, car.pitch = sc.lerp(0, -13, k), -4.4, 1.5 * k, 0, 0
				car.yaw = sc.near(0, sc.heading(1, 0))
				car.hide = 1
				furrow.Parent.CFrame = sc.cf(car.x, 0.2, car.z)
			else
				car.hide = 0
			end
			sc.rate(furrow, if t > 0.7 and t < 1.2 then 60 else 0)
			car.dy = sc.bounce(t, 2.1, 0.42, 24, 9)
		end)
		sc.drive(jump, 1.2, 2.1, { pitch = 0.55, bank = 0 })
		sc.drive(back, 2.2, 2.62, { reverse = true, bank = 0.01 })
		sc.home(2.62, 2.7)
		sc.on(0.3, function()
			sc.ring(V(0, 0.1, 0), SAND, 2, 9, 0.5)
			sc.dust(V(0, 0.3, 0), DUST, 16, 7, 3)
			sc.sfx("suck", 0.35, 0.8, 0.6)
		end)
		sc.on(1.2, function()
			sc.dust(V(-13, 0.5, 1.5), DUST, 34, 20, 3.5, 1.1)
			sc.sparks(V(-13, 0.6, 1.5), SAND, 30, 30, 0.5, 0.9, 50)
			sc.shake(0.8)
			sc.sfx("boom", 0.35, 1.4, 0.8)
			sc.sfx("whoosh", 0.55, 1, 1)
		end)
		sc.on(2.1, function()
			sc.dust(V(10, 0.4, 0), DUST, 28, 15, 3.4, 0.9)
			sc.ring(V(10, 0.1, 0), SAND, 2, 11, 0.5)
			sc.shake(1)
			sc.sfx("low", 0.6, 1.1, 0.8)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.7, V(-2, 2.2, 19) }, { 1.25, V(-5, 2.6, 25) }, { 2.1, V(4, 3, 26) }, { 2.75, V(0, 4, 22) } },
			{ { 0, V(0, 1.4, 0) }, { 0.7, V(0, 0.2, 0) }, { 1.2, V(-11, 1, 1) }, { 1.66, V(-1, 5.6, 0), E.outQuad }, { 2.1, V(9, 1.6, 0) }, { 2.7, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.25, 48 }, { 2.1, 44 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Mesa Wagon (Commun) : deux piliers de grès sortent du sol, un linteau s'abat dessus pour former
-- une arche ; un rayon de soleil la traverse et le break fait son tour d'honneur dessous.
Z.mesa_wagon = {
	ground = GROUND,
	sky = SUNSET,
	needs = { "ArchLeg", "ArchTop" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		for i, side in { -1, 1 } do
			local leg = sc.prop("ArchLeg")
			local cf = sc.cf(side * 8, 0, -1) * CFrame.Angles(0, if side > 0 then math.pi else 0, 0)
			local t0 = 0.15 + (i - 1) * 0.22
			leg:place(cf * CFrame.new(0, -10.5, 0), 1.05)
			sc.span(t0, t0 + 0.55, function(k: number)
				leg:place(cf * CFrame.new(0, -10.5 * (1 - k), 0), 1.05)
			end, E.outBack)
			sc.on(t0, function()
				sc.dust(V(side * 8, 0.4, -1), DUST, 18, 9, 3.2)
				sc.sfx("low", 0.45, 0.75 + i * 0.1, 0.8)
				sc.shake(0.5)
			end)
			sc.span(2.28 + (i - 1) * 0.05, 2.6, function(k: number)
				leg:place(cf * CFrame.new(0, -10.5 * k, 0), 1.05)
				if k >= 1 then
					leg:alpha(1)
				end
			end, E.inCubic)
		end
		local top = sc.prop("ArchTop")
		local rest = sc.cf(0, 10.3, -1)
		top:place(rest * CFrame.new(0, 30, 0), 1.3)
		sc.span(0.78, 1.12, function(k: number)
			top:place(rest * CFrame.new(0, 30 * (1 - k), 0) * CFrame.Angles(0, (1 - k) * 2.2, (1 - k) * 0.5), 1.3)
		end, E.inQuad)
		sc.span(1.12, 1.5, function(k: number)
			top:place(rest * CFrame.new(0, -0.5 * math.sin(k * math.pi) * (1 - k), 0), 1.3)
		end)
		sc.span(2.2, 2.55, function(k: number)
			top:place(rest * CFrame.new(0, 34 * k * k, 0) * CFrame.Angles(0, k * 1.5, 0), 1.3)
			if k >= 1 then
				top:alpha(1)
			end
		end)
		sc.on(1.12, function()
			sc.shake(1.1)
			sc.sfx("boom", 0.4, 1.1, 1)
			sc.dust(V(-7, 9.5, -1), DUST, 14, 6, 2.4)
			sc.dust(V(7, 9.5, -1), DUST, 14, 6, 2.4)
			sc.debris(V(0, 9.5, -1), 8, { "Pebble_1", "Pebble_2" }, ROCK, 9, 0.45, 0.9)
		end)
		-- rayon de soleil à travers l'arche
		local ray = sc.prop("LightCone")
		ray:tint(C(255, 226, 150))
		ray:alpha(1)
		local rcf = sc.cf(0, 0, 1) * CFrame.Angles(math.rad(28), 0, math.rad(-10))
		sc.span(1.2, 1.55, function(k: number)
			ray:place(rcf, V(5.5, 22 * math.max(0.01, k), 5.5))
			ray:alpha(1 - 0.2 * k)
		end)
		sc.span(2.1, 2.35, function(k: number)
			ray:alpha(0.8 + 0.2 * k)
		end)
		local motes = sc.sparks(V(0, 5, 0), C(255, 236, 180), 0, 2, 0.3, 1, -1)
		motes.Parent.Size = V(8, 8, 6)
		sc.on(1.3, function()
			sc.rate(motes, 30)
			sc.sfx("shimmer", 0.25, 1.2, 1.2)
		end)
		sc.on(2.0, function()
			sc.rate(motes, 0)
		end)
		-- le break tremble sous les secousses, puis fait un petit cercle d'honneur sous l'arche
		local lap = sc.path({ { 1.3, 0, 0 }, { 1.5, 3, 1.5 }, { 1.72, 1.5, 4.5 }, { 1.92, -2.5, 3.2 }, { 2.1, -2.6, -0.2 }, { 2.3, 0, 0 } })
		sc.every(function(t: number)
			car.droll = math.sin(t * 40) * 0.03 * (sc.hop(t, 0.15, 0.4, 1) + sc.hop(t, 0.37, 0.4, 1) + sc.hop(t, 1.12, 0.3, 1.6))
			car.dy = sc.hop(t, 1.12, 0.22, 0.45)
		end)
		sc.drive(lap, 1.3, 2.3, { bank = 0.018 })
		sc.home(2.3, 2.55, E.outCubic)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.1, V(3, 2.2, 31) }, { 2.2, V(-5, 5, 27) }, { 2.75, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.1, V(0, 8, -1) }, { 2.2, V(0, 5.5, 0) }, { 2.75, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.1, 56 }, { 2.2, 46 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sand Scooter (Commun) : une spirale de sable s'enroule sous les roues et fait tournoyer le
-- scooter comme une toupie, de plus en plus penché, avant qu'il se redresse d'un coup.
Z.sand_scooter = {
	ground = GROUND,
	sky = NOON,
	needs = { "SandSwirl", "Funnel" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local swirl = sc.prop("SandSwirl")
		local grow = E.track({ { 0.1, 0.001 }, { 0.7, 0.95, E.outBack }, { 2.1, 1.05, E.linear }, { 2.5, 0.001, E.inBack } })
		-- vitesse de rotation de la toupie (tours par seconde) : lance, tient, s'essouffle
		local speed = E.track({ { 0.15, 0 }, { 0.9, 3.4, E.inQuad }, { 1.6, 3.6, E.linear }, { 2.25, 0.5, E.outQuad }, { 2.4, 0 } })
		local lift = E.track({ { 0.3, 0 }, { 1.0, 1.7, E.outCubic }, { 1.7, 1.9, E.inOutSine }, { 2.3, 0.25, E.inQuad }, { 2.42, 0, E.inQuad } })
		local cones = {}
		for i = 1, 3 do
			local f = sc.prop("Funnel")
			f:set({ Transparency = 0.35 })
			table.insert(cones, f)
		end
		local angle, spin = 0, 0
		local fling = sc.sparks(V(0, 0.5, 0), SAND, 0, 26, 0.5, 0.7, 40)
		fling.SpreadAngle = Vector2.new(180, 12)
		sc.every(function(t: number, dt: number)
			local v = speed(t)
			angle += v * TAU * dt
			spin += (1.4 + v) * 2 * dt
			local g = grow(t)
			swirl:place(sc.cf(0, 0.06, 0) * CFrame.Angles(0, -spin, 0), V(g, 1 + v * 0.4, g))
			swirl:alpha(if t > 2.5 then 1 else 0)
			local h = lift(t)
			if t >= 2.25 then
				local full = math.floor(angle / TAU + 0.5) * TAU
				angle += (full - angle) * math.min(1, dt * 14)
			end
			-- précession : plus la toupie ralentit, plus elle penche
			local wob = (sc.smooth(1.6, 2.2, t) * 0.32 + 0.06 * sc.smooth(0.3, 0.9, t)) * (1 - sc.smooth(2.25, 2.4, t))
			car.y = h
			car.dy = sc.bounce(t, 2.42, 0.3, 26, 8)
			car.yaw = angle
			car.pitch = math.sin(t * 9) * wob
			car.roll = math.cos(t * 9) * wob
			local k = sc.smooth(0.3, 0.9, t) * (1 - sc.smooth(2.1, 2.4, t))
			for i, f in cones do
				local r = (0.9 + i * 0.75) * k
				f:place(sc.cf(0, (i - 1) * h / 3, 0) * CFrame.Angles(0, spin * (1.5 + i * 0.4), 0), V(math.max(0.001, r), math.max(0.001, h / 3 + 0.05), math.max(0.001, r)))
				f:alpha(if k < 0.02 then 1 else 0)
			end
			sc.rate(fling, v * 22)
		end)
		sc.on(0.15, function()
			sc.sfx("whoosh", 0.5, 0.6, 1.6)
		end)
		sc.on(0.9, function()
			sc.sfx("zip", 0.25, 1.3, 1.2)
		end)
		sc.on(2.42, function()
			sc.ring(V(0, 0.1, 0), SAND, 2, 13, 0.5)
			sc.dust(V(0, 0.3, 0), DUST, 22, 13, 3, 0.9)
			sc.shake(0.7)
			sc.sfx("clack", 0.4, 1, 0.4)
		end)
		-- vue plongeante sur la spirale, puis redescente face au scooter
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.9, V(0, 17, 12) }, { 1.7, V(4, 14, 13), E.linear }, { 2.45, V(0, 3.6, 20) } },
			{ { 0, V(0, 1.5, 0) }, { 0.9, V(0, 1.5, -5) }, { 1.7, V(0, 1.5, -5) }, { 2.45, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 0.9, 50 }, { 2.45, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Oasis Rover (Peu commun) : une oasis naît sous le véhicule (eau, berge, palmiers, roseaux) ; il
-- y fait un tour en éclaboussant avant que l'eau se retire.
Z.oasis_rover = {
	ground = GROUND,
	sky = NOON,
	needs = { "Pool", "PoolRim", "Palm", "Reeds" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local pool, rim = sc.prop("Pool"), sc.prop("PoolRim")
		pool:set({ Transparency = 0.25, Reflectance = 0.25 })
		local size = E.track({ { 0.12, 0.001 }, { 0.85, 11.5, E.outCubic }, { 2.5, 11.5 }, { 2.9, 0.001, E.inCubic } })
		sc.every(function(t: number)
			local r = size(t)
			local wave = 1 + math.sin(t * 5) * 0.012
			pool:place(sc.cf(0, 0.09, 0), V(r * wave, 1, r / wave))
			rim:place(sc.cf(0, 0.07, 0), V(r, 1.6, r))
			pool:alpha(if t > 2.9 then 1 else 0)
			rim:alpha(if t > 2.9 then 1 else 0)
		end)
		local palms = { { -11, -6, 1.0, 0.4 }, { 11, -7.5, 0.85, 2.6 }, { -6, -11.5, 0.7, 1.3 } }
		for i, p in palms do
			local trunk, leaves, nuts = sc.prop("Palm__trunk"), sc.prop("Palm__leaves"), sc.prop("Palm__nuts")
			local base = sc.cf(p[1], 0, p[2]) * CFrame.Angles(0, p[4], 0)
			local t0 = 0.6 + (i - 1) * 0.2
			leaves:alpha(1)
			nuts:alpha(1)
			trunk:place(base, V(p[3], 0.001, p[3]))
			-- le tronc monte en se balançant, la couronne éclot à son sommet
			sc.every(function(t: number)
				local up = E.outBack(math.clamp((t - t0) / 0.55, 0, 1)) * (1 - E.inCubic(math.clamp((t - 2.5) / 0.38, 0, 1)))
				local sway = CFrame.Angles(math.sin(t * 2.2 + i) * 0.035, 0, math.cos(t * 1.7 + i * 2) * 0.035)
				local cf = base * sway
				trunk:place(cf, V(p[3], math.max(0.001, up) * p[3], p[3]))
				trunk:alpha(if t > 2.88 then 1 else 0)
				local crown = E.outBack(math.clamp((t - t0 - 0.4) / 0.4, 0, 1)) * (1 - math.clamp((t - 2.45) / 0.22, 0, 1))
				if crown > 0.01 then
					leaves:alpha(0)
					nuts:alpha(0)
					-- la couronne suit le sommet du tronc, dont la hauteur varie
					local top = cf * CFrame.new(0, 10.6 * p[3] * (up - 1), 0)
					leaves:place(top, p[3])
					nuts:place(top, p[3])
					leaves:puff(crown)
				else
					leaves:alpha(1)
					nuts:alpha(1)
				end
			end)
			sc.on(t0, function()
				sc.sfx("tick", 0.35, 0.6 + i * 0.15, 0.3)
			end)
		end
		for i, r in { { 8, 8, 1 }, { -9, 7, 1.2 }, { 4.5, -10.5, 0.9 }, { -12, 0.5, 0.8 } } do
			local reed = sc.prop("Reeds")
			sc.grow(reed, sc.cf(r[1], 0, r[2]) * CFrame.Angles(0, i * 1.3, 0), r[3], 0.9 + i * 0.1, 0.35)
			sc.shrink(reed, 2.5, 0.28)
		end
		-- tour dans l'eau : gerbe derrière les roues, rides à chaque quart de tour
		local lap = sc.path({ { 1.2, 0, 0 }, { 1.42, 4.5, 1 }, { 1.64, 4.2, 5 }, { 1.86, 0, 6.5 }, { 2.08, -4.4, 4 }, { 2.3, -4, -0.5 }, { 2.55, 0, 0 } })
		sc.drive(lap, 1.2, 2.55, { bank = 0.03, drift = function(t: number)
			return 0.35 * sc.smooth(1.25, 1.5, t) * (1 - sc.smooth(2.3, 2.55, t))
		end })
		sc.home(2.55, 2.8, E.outCubic)
		local spray = sc.sparks(V(0, 0.3, 0), C(190, 236, 255), 0, 16, 0.55, 0.7, 45)
		spray.SpreadAngle = Vector2.new(50, 50)
		spray.EmissionDirection = Enum.NormalId.Top
		local last = 0
		sc.every(function(t: number)
			spray.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(spray, if t > 1.2 and t < 2.5 then 90 else 0)
			car.dy = math.sin(t * 6) * 0.06 * sc.smooth(0.8, 1.2, t) * (1 - sc.smooth(2.5, 2.8, t)) + sc.hop(t, 0.2, 0.3, 0.45)
			if t > 1.2 and t < 2.4 and t - last > 0.22 then
				last = t
				sc.ring(V(car.x, 0.16, car.z), C(210, 242, 255), 1.5, 6, 0.5, 2)
			end
		end)
		sc.on(0.2, function()
			sc.sparks(V(0, 0.5, 0), C(190, 236, 255), 40, 22, 0.6, 1, 40)
			sc.ring(V(0, 0.16, 0), WHITE, 2, 12, 0.8)
			sc.sfx("sparkle", 0.3, 0.9, 1.2)
		end)
		sc.on(1.2, function()
			sc.sfx("whoosh", 0.4, 1.2, 1)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.1, V(-4, 1.5, 21) }, { 2.4, V(7, 8, 25) }, { 3.1, V(0, 4, 22) } },
			{ { 0, V(0, 1.4, 0) }, { 1.1, V(0, 3.5, -2) }, { 2.4, V(0, 2, 0) }, { 3.1, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.1, 54 }, { 2.4, 46 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Scorpion Rider (Peu commun) : une queue de scorpion géante sort du sable derrière la voiture, se
-- cabre, puis frappe le sol juste devant elle ; la voiture fait un écart et lui répond.
Z.scorpion_rider = {
	ground = GROUND,
	sky = SUNSET,
	needs = { "TailSeg", "Stinger", "Fissure" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		local VENOM = C(190, 255, 110)
		local COUNT = 7
		local segs = {}
		for i = 1, COUNT do
			segs[i] = sc.prop("TailSeg")
		end
		local sting = sc.prop("Stinger")
		local base, target = V(-3.2, 0, -6.8), V(4.4, 0, 2.4)
		local yaw = math.atan2(target.X - base.X, target.Z - base.Z)
		-- sortie du sable (0,25 → 1,1), cabrage en arrière (1,1 → 1,62), frappe (1,62 → 1,8), retrait (2,4 → 2,95)
		local rise = E.track({ { 0.25, -19 }, { 1.1, 0, E.outCubic }, { 2.45, 0 }, { 2.95, -19, E.inCubic } })
		local curl = E.track({ { 0.25, 0.6 }, { 1.1, 0.9, E.outCubic }, { 1.62, -0.55, E.inOutCubic }, { 1.8, 3.05, E.inQuint }, { 2.0, 2.85, E.outBack }, { 2.4, 1.2, E.inOutCubic }, { 2.95, 0.4 } })
		sc.every(function(t: number)
			local total = curl(t)
			local cf = sc.cf(base.X, rise(t), base.Z) * CFrame.Angles(0, yaw, 0)
			local gone = t > 2.95
			for i, seg in segs do
				local s = 1.15 - i * 0.055
				-- la frappe se propage : les anneaux du bout se plient davantage
				local a = total / (COUNT + 1) * (0.6 + 0.8 * i / COUNT) + math.sin(t * 3 + i * 0.7) * 0.03
				cf *= CFrame.Angles(a, 0, 0)
				seg:place(cf, s)
				seg:alpha(if gone then 1 else 0)
				cf *= CFrame.new(0, 2.2 * s, 0)
			end
			cf *= CFrame.Angles(total / (COUNT + 1) * 1.4, 0, 0)
			sting:place(cf, 0.95)
			sting:alpha(if gone then 1 else 0)
		end)
		sc.on(0.25, function()
			sc.dust(base + V(0, 0.4, 0), DUST, 26, 11, 3.5, 1.2)
			sc.shake(0.6)
			sc.sfx("low", 0.5, 0.6, 1.2)
		end)
		sc.on(1.15, function()
			sc.sfx("suck", 0.4, 0.9, 0.5)
		end)
		sc.on(1.8, function()
			sc.shake(1.4)
			sc.flash(VENOM, 0.25, 0.25)
			sc.sfx("boom", 0.5, 1, 1)
			sc.ring(target + V(0, 0.1, 0), VENOM, 1, 13, 0.55)
			sc.dust(target + V(0, 0.4, 0), DUST, 30, 16, 3.5, 1.1)
			sc.sparks(target + V(0, 0.6, 0), VENOM, 30, 26, 0.6, 0.8, 40)
			sc.debris(target + V(0, 0.4, 0), 8, { "Pebble_1", "Shard_1", "Shard_3" }, SAND, 17, 0.5, 0.9)
		end)
		for k = 0, 2 do
			local c = sc.prop("Fissure")
			c:tint(C(170, 255, 70))
			c:alpha(1)
			local cf = sc.cf(target.X, 0.08, target.Z) * CFrame.Angles(0, k * 2.1 + 0.4, 0)
			sc.span(1.8, 2.05, function(u: number)
				c:alpha(0)
				c:place(cf, V(0.6, 1, math.max(0.01, u) * 0.75))
			end, E.outCubic)
			sc.span(2.4, 2.85, function(u: number)
				c:alpha(u)
			end)
		end
		-- la voiture : elle sent le sol bouger, sursaute à la frappe en s'écartant, puis nargue la queue
		local dodge = E.track({ { 1.72, 0 }, { 1.95, 1, E.outCubic }, { 2.4, 1 }, { 2.8, 0, E.inOutCubic } })
		sc.every(function(t: number)
			local d = dodge(t)
			car.x, car.z = -3.6 * d, 2.2 * d
			car.yaw = -0.3 * sc.smooth(0.5, 0.9, t) * (1 - sc.smooth(1.6, 1.8, t)) + 0.55 * d
			car.y = sc.hop(t, 1.74, 0.3, 1.3) + sc.bounce(t, 2.04, 0.3) + sc.hop(t, 2.25, 0.16, 0.4) + sc.hop(t, 2.45, 0.16, 0.4)
			car.roll = math.sin(t * 38) * 0.025 * sc.smooth(0.25, 0.5, t) * (1 - sc.smooth(1.0, 1.3, t)) - sc.hop(t, 1.74, 0.34, 0.2)
			car.pitch = 0.12 * sc.smooth(1.1, 1.6, t) * (1 - sc.smooth(1.7, 1.8, t)) + sc.hop(t, 2.25, 0.16, 0.08) + sc.hop(t, 2.45, 0.16, 0.08)
		end)
		sc.on(2.25, function()
			sc.sfx("tick", 0.5, 1.4, 0.3)
			sc.sfx("tick", 0.5, 1.6, 0.3, 0.2)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(6, 2.4, 25) }, { 1.62, V(8, 5.5, 24) }, { 1.86, V(7, 2.2, 18), E.outCubic }, { 2.5, V(3, 4.5, 23) }, { 3.1, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(-2, 7, -5) }, { 1.62, V(-2, 10, -5) }, { 1.86, V(2.5, 1.5, 1.5), E.outCubic }, { 2.5, V(-1, 3, 0) }, { 3.1, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.0, 56 }, { 1.86, 46 }, { 2.5, 48 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Tumbleweed Kart (Peu commun) : une volée de virevoltants traverse le plateau en rebondissant ;
-- le kart slalome entre eux en dérapage et le dernier lui rebondit sur le capot.
Z.tumbleweed_kart = {
	ground = GROUND,
	sky = SUNSET,
	needs = { "Tumbleweed" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		mood(sc)
		-- virevoltants : { départ, couloir z, taille, vitesse, hauteur de rebond }
		local weeds = { { 0.2, -7, 1.3, 19, 2.0 }, { 0.45, 5.5, 1.0, 22, 1.4 }, { 0.7, -2.5, 1.6, 18, 2.6 }, { 0.95, 8, 0.85, 24, 1.2 }, { 1.15, -9.5, 1.15, 21, 1.8 } }
		for i, w in weeds do
			local p = sc.prop("Tumbleweed")
			p:alpha(1)
			sc.every(function(t: number)
				local u = t - w[1]
				local x = 24 - u * w[4]
				if u < 0 or x < -24 then
					p:alpha(1)
					return
				end
				p:alpha(0)
				local y = w[3] * 1.25 + math.abs(math.sin(u * 5.2 + i)) * w[5]
				p:place(sc.cf(x, y, w[2]) * CFrame.Angles(0, 0.3 * i, u * w[4] / w[3] * 0.8), w[3])
			end)
		end
		-- le dernier arrive droit sur le kart, rebondit sur le capot et repart par-dessus
		local last = sc.prop("Tumbleweed")
		last:alpha(1)
		local arc = sc.path({ { 1.9, 22, 0.5, 1.6 }, { 2.2, 9, 0.2, 3.4 }, { 2.4, 2.5, 0, 2.6 }, { 2.58, -3, -0.5, 6.5 }, { 2.9, -22, -2, 9 } })
		sc.every(function(t: number)
			if t < 1.9 or t > 2.9 then
				last:alpha(1)
				return
			end
			last:alpha(0)
			local x, y, z = arc(t)
			last:place(sc.cf(x, y, z) * CFrame.Angles(0, 0, t * 9), 1.5)
		end)
		local slalom = sc.path({ { 0.4, 0, 0 }, { 0.65, 5, -3.5 }, { 0.9, 9, 1 }, { 1.15, 4, 5 }, { 1.4, -4, 2 }, { 1.65, -8, -3.5 }, { 1.9, -3, -5 }, { 2.2, 0, 0 } })
		sc.drive(slalom, 0.4, 2.2, { bank = 0.035, drift = function(t: number)
			return math.sin((t - 0.4) * 6) * 0.5 * (1 - sc.smooth(1.9, 2.2, t))
		end })
		sc.home(2.2, 2.38, E.outCubic)
		local smoke = sc.dust(V(0, 0, 0), DUST, 0, 5, 1.8, 0.7)
		sc.every(function(t: number)
			smoke.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(smoke, if t > 0.4 and t < 2.2 then 40 else 0)
			car.dy = sc.bounce(t, 2.42, 0.4, 24, 8)
			car.dpitch = sc.bounce(t, 2.42, 0.09, 24, 8)
		end)
		sc.on(0.4, function()
			sc.sfx("whoosh", 0.5, 1.1, 1.2)
		end)
		sc.on(2.42, function()
			sc.dust(V(2, 2.4, 0), DUST, 14, 9, 2, 0.8)
			sc.sparks(V(2, 2.6, 0), C(214, 170, 96), 18, 18, 0.4, 0.7, 40)
			sc.shake(0.6)
			sc.sfx("clack", 0.45, 0.8, 0.4)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.6, V(0, 5.5, 26) }, { 2.0, V(-2, 5, 26), E.linear }, { 2.42, V(5, 2.6, 16), E.outCubic }, { 3.1, V(0, 4, 22) } },
			{ { 0, V(0, 1.5, 0) }, { 0.6, V(0, 1.5, 0) }, { 2.0, V(0, 1.5, 0) }, { 2.42, V(0, 2, 0) }, { 3.1, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 0.6, 52 }, { 2.42, 40 } },
			0.45
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Dust Devil (Rare) : une tornade de poussière se forme sous la voiture, l'aspire et la fait
-- tourner sur elle-même en plein ciel, puis s'essouffle et la laisse retomber.
Z.dust_devil = {
	ground = GROUND,
	sky = STORM,
	needs = { "Funnel" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(150, 118, 88), outdoor = C(150, 118, 88), ccTint = C(255, 226, 196) })
		local N = 8
		local slices = {}
		for i = 1, N do
			local f = sc.prop("Funnel")
			f:tint(DUST:Lerp(C(140, 100, 64), i / N * 0.5))
			slices[i] = f
		end
		local power = E.track({ { 0.15, 0 }, { 1.0, 1, E.outCubic }, { 2.5, 1 }, { 3.0, 0, E.inQuad } })
		local lift = E.track({ { 0.6, 0 }, { 1.5, 8.2, E.inOutCubic }, { 2.5, 9, E.inOutSine }, { 2.62, 9.3, E.outQuad }, { 3.0, 0, E.inQuad } })
		local flip = E.track({ { 0.9, 0 }, { 2.6, 2 * TAU, E.inOutCubic } })
		local turn = E.track({ { 0.4, 0 }, { 2.7, 3 * TAU, E.inOutCubic } })
		local spin = 0
		local column = sc.dust(V(0, 4, 0), DUST, 0, 7, 3.2, 1.0)
		column.Parent.Size = V(5, 9, 5)
		local stones = {}
		for i = 1, sc.n(8) do
			local p = sc.prop(if i % 2 == 0 then "Pebble_1" else "Shard_2")
			p:tint(ROCK)
			stones[i] = p
		end
		sc.every(function(t: number, dt: number)
			local p = power(t)
			spin += (3 + p * 9) * dt
			local sway = V(math.sin(t * 2.3), 0, math.cos(t * 1.9)) * 0.9 * p
			for i, f in slices do
				local k = (i - 1) / (N - 1)
				local r = (1.6 + k * k * 8.5) * p * (1 + sc.smooth(2.5, 3.0, t) * 1.2)
				local off = sway * k * 2.2 + V(math.sin(spin * 0.7 + i), 0, math.cos(spin * 0.7 + i)) * 0.5 * k
				f:place(sc.cf(off.X, k * 15 * p, off.Z) * CFrame.Angles(0, spin * (1.6 - k * 0.7) + i, 0), V(math.max(0.001, r), 2.4, math.max(0.001, r)))
				f:alpha(math.max(0.3, math.clamp(1 - p * 1.6, 0, 1), sc.smooth(2.6, 3.0, t)))
			end
			for i, s in stones do
				local a = spin * (0.9 + i * 0.07) + i * 0.8
				local h = ((t * (1.4 + i * 0.13) + i * 0.37) % 1) * 14 * p
				local r = 2 + h * 0.55
				s:place(sc.cf(math.cos(a) * r, h, math.sin(a) * r) * CFrame.Angles(a, a * 1.3, 0), 0.45 * p + 0.001)
				s:alpha(if p < 0.03 then 1 else 0)
			end
			sc.rate(column, 50 * p)
			-- la voiture : aspirée en spirale, deux loopings, puis la chute
			local a = turn(t)
			local orbit = sc.smooth(0.6, 1.4, t) * (1 - sc.smooth(2.5, 2.9, t)) * 2
			car.x, car.z = math.cos(a * 1.2) * orbit, math.sin(a * 1.2) * orbit
			car.y = lift(t)
			car.dy = sc.bounce(t, 3.0, 0.55, 22, 6)
			car.yaw = a
			car.pitch = flip(t)
			car.dpitch = sc.bounce(t, 3.0, 0.1, 22, 6)
			car.roll = math.sin(t * 7) * 0.25 * p * sc.smooth(0.6, 1.2, t)
		end)
		sc.on(0.15, function()
			sc.sfx("whoosh", 0.6, 0.5, 2.6)
			sc.sfx("riser", 0.25, 1, 2.2)
		end)
		sc.on(2.6, function()
			sc.sfx("suck", 0.4, 0.7, 0.6)
		end)
		sc.on(3.0, function()
			sc.shake(1.4)
			sc.sfx("boom", 0.5, 1.1, 1)
			sc.ring(V(0, 0.1, 0), SAND, 2, 16, 0.6)
			sc.ring(V(0, 0.1, 0), WHITE, 1, 10, 0.45)
			sc.dust(V(0, 0.4, 0), DUST, 40, 18, 4, 0.8)
			sc.debris(V(0, 0.5, 0), 8, { "Pebble_1", "Pebble_2" }, ROCK, 16, 0.5, 0.6)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.3, V(-6, 1.4, 18) }, { 2.5, V(7, 2, 19), E.inOutSine }, { 3.05, V(3, 2.2, 19), E.outCubic }, { 3.7, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.3, V(0, 6, 0) }, { 2.5, V(0, 8.5, 0) }, { 3.05, V(0, 1.2, 0), E.inQuad }, { 3.7, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.3, 58 }, { 2.5, 56 }, { 3.05, 44 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Red Rock V8 (Rare) : le moteur rugit, à chaque coup de gaz des fissures rouges s'ouvrent plus loin
-- sous la voiture ; au dernier, elle se cabre et le sol crache pierres et flammes.
Z.red_rock_v8 = {
	ground = { color = C(170, 92, 62), mat = Enum.Material.Slate },
	sky = SUNSET,
	needs = { "Fissure" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(160, 120, 104), outdoor = C(160, 120, 104), ccTint = C(255, 226, 210) })
		local RED = C(255, 70, 30)
		local revs = { 0.45, 0.95, 1.45, 2.15 }
		local cracks = {}
		for i = 1, 7 do
			local c = sc.prop("Fissure")
			c:alpha(1)
			cracks[i] = { p = c, cf = sc.cf(0, 0.08, 0) * CFrame.Angles(0, i * TAU / 7 + 0.3, 0) * CFrame.new(0, 0, 1.5) }
		end
		local reach = E.track({ { 0.45, 0 }, { 0.6, 0.35, E.outCubic }, { 0.95, 0.35 }, { 1.1, 0.7, E.outCubic }, { 1.45, 0.7 }, { 1.6, 1.0, E.outCubic }, { 2.15, 1.0 }, { 2.3, 1.55, E.outCubic }, { 3.0, 1.55 }, { 3.45, 0.001, E.inCubic } })
		local rear = E.track({ { 2.15, 0 }, { 2.32, 0.42, E.outBack }, { 2.55, 0.34 }, { 2.68, 0, E.inQuad } })
		local surge = E.track({ { 2.15, 0 }, { 2.5, 1, E.outCubic }, { 2.85, 1 }, { 3.3, 0, E.inOutCubic } })
		local glow = sc.light(V(0, 1.5, 0), RED, 30, 0)
		sc.every(function(t: number)
			local r = reach(t)
			local heat = 0
			for _, rv in revs do
				if t >= rv then
					heat = math.max(heat, math.exp(-(t - rv) * 4))
				end
			end
			for i, c in cracks do
				c.p:alpha(if r <= 0.002 then 1 else 0)
				c.p:place(c.cf, V(0.8 + heat * 0.5, 1, math.max(0.01, r * (0.85 + (i % 3) * 0.12))))
				c.p:tint(C(120, 20, 10):Lerp(C(255, 150, 60), math.clamp(0.25 + heat, 0, 1)))
			end
			glow.Brightness = (0.6 + heat * 3) * math.clamp(r * 2, 0, 1) * (1 - sc.smooth(3.0, 3.4, t))
			-- vibration du moteur, cabrage au dernier coup de gaz, retour
			local idle = sc.smooth(0.2, 0.4, t) * (1 - sc.smooth(2.9, 3.2, t))
			car.roll = math.sin(t * 52) * (0.012 + heat * 0.03) * idle
			car.y = math.abs(math.sin(t * 52)) * 0.03 * idle + sc.hop(t, 2.15, 0.5, 0.7) + sc.bounce(t, 2.68, 0.3, 22, 7)
			car.pitch = heat * 0.06 * (if t < 2.15 then 1 else 0) + rear(t) + sc.bounce(t, 2.68, 0.07, 22, 7)
			local s = surge(t)
			car.x, car.z = 0.85 * 4.5 * s, 0.52 * 4.5 * s
		end)
		for i, rv in revs do
			sc.on(rv, function()
				local big = i == #revs
				sc.sfx("low", 0.45 + i * 0.08, 0.7 + i * 0.12, 0.8)
				sc.shake(if big then 1.6 else 0.5 + i * 0.15)
				sc.ring(V(0, 0.12, 0), RED, 2, 8 + i * 4, 0.5)
				sc.debris(V(0, 0.4, 0), if big then 14 else 4, { "Shard_1", "Shard_2", "Pebble_1" }, ROCK, if big then 24 else 12, 0.5, 0.9)
				if big then
					sc.flash(C(255, 120, 60), 0.35, 0.3)
					sc.sfx("boom", 0.55, 0.9, 1.2)
					sc.sfx("thunder", 0.3, 1.2, 1.5)
					for k = 1, 7 do
						local a = k * TAU / 7 + 0.3
						local f = sc.flames(V(math.sin(a) * 6, 0.4, math.cos(a) * 6), 2.2, 26)
						sc.on(2.9, function()
							sc.rate(f, 0)
						end)
					end
					sc.dust(V(0, 0.5, 0), C(90, 60, 50), 30, 16, 4, 1.1)
				end
			end)
		end
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 0.5, V(8.5, 1.1, 10.5) }, { 2.1, V(9.5, 1.0, 11.5), E.linear }, { 2.4, V(13, 2.2, 17), E.outCubic }, { 3.1, V(4, 3.5, 22) }, { 3.7, V(0, 4, 22) } },
			{ { 0, V(0, 1.5, 0) }, { 0.5, V(0, 1.4, 0) }, { 2.4, V(2, 2.2, 1) }, { 3.7, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 0.5, 50 }, { 2.1, 46 }, { 2.4, 58, E.outCubic }, { 3.1, 44 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sunbaked Coupe (Rare) : un soleil énorme monte derrière la voiture jusqu'à tout blanchir ; elle
-- disparaît dans l'éblouissement et revient en glissant hors du disque, dans les voiles de chaleur.
Z.sunbaked_coupe = {
	ground = { color = C(236, 196, 128), mat = Enum.Material.Sand },
	sky = { C(255, 150, 70), C(255, 196, 110), C(255, 236, 190) },
	needs = { "SunDisc", "SunRays", "HeatWave" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(186, 150, 110), outdoor = C(186, 150, 110), ccTint = C(255, 228, 190) })
		sc.expose(0)
		local disc, rays = sc.prop("SunDisc"), sc.prop("SunRays")
		local rise = E.track({ { 0.1, -14 }, { 1.4, 7, E.outCubic }, { 2.9, 7.5, E.linear }, { 3.5, -15, E.inCubic } })
		local big = E.track({ { 0.1, 7 }, { 1.4, 10.5, E.outCubic }, { 1.75, 13, E.inQuad }, { 2.3, 10.5 }, { 3.5, 8 } })
		sc.every(function(t: number)
			local cf = sc.cf(0, rise(t), -24)
			local s = big(t)
			disc:place(cf, s)
			rays:place(cf * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, 0, t * 0.5), s * (1 + math.sin(t * 6) * 0.03))
			disc:alpha(if t > 3.5 then 1 else 0)
			rays:alpha(if t > 3.5 then 1 else 0.3)
		end)
		-- voiles de chaleur qui montent devant et derrière la voiture
		local waves = {}
		for i = 1, sc.n(9) do
			local w = sc.prop("HeatWave")
			-- le verre rend noir devant le ciel peint : voile lumineux à la place
			w:set({ Material = Enum.Material.Neon })
			w:tint(C(255, 236, 196))
			waves[i] = { p = w, x = -15 + i * 3.3 + (i % 2) * 0.8, z = if i % 2 == 0 then 5 else -6, ph = i * 1.7 }
		end
		sc.every(function(t: number)
			local k = sc.smooth(0.4, 1.2, t) * (1 - sc.smooth(2.8, 3.3, t))
			for _, w in waves do
				local y = ((t * 1.1 + w.ph) % 2) * 1.5 - 1
				w.p:place(sc.cf(w.x + math.sin(t * 2.4 + w.ph) * 0.6, y, w.z) * CFrame.Angles(0, math.sin(t * 1.3 + w.ph) * 0.5, 0), V(1.6, 1.25 * k + 0.001, 1))
				w.p:alpha(1 - 0.16 * k)
			end
		end)
		-- la voiture ondule dans la chaleur, s'efface dans l'éblouissement, revient du fond en glissant
		local slide = sc.path({ { 1.95, 0, -19 }, { 2.4, 1.5, -7 }, { 2.75, 1.2, -1.5 }, { 3.05, 0, 0 } })
		sc.every(function(t: number)
			if t < 1.7 then
				local k = sc.smooth(0.5, 1.4, t)
				car.x = math.sin(t * 7) * 0.22 * k
				car.roll = math.sin(t * 7 + 1) * 0.035 * k
				car.y = 0.12 * k
			end
			car.hide = if t > 1.7 and t < 1.97 then 1 else 0
		end)
		sc.drive(slide, 1.95, 3.05, { bank = 0.02, drift = function(t: number)
			return sc.smooth(2.35, 2.7, t) * (1 - sc.smooth(2.85, 3.05, t)) * 1.1
		end })
		sc.home(3.05, 3.3, E.outCubic)
		local smoke = sc.dust(V(0, 0, 0), C(255, 236, 200), 0, 4, 2.2, 0.8)
		sc.every(function(t: number)
			smoke.Parent.CFrame = sc.cf(car.x, 0.3, car.z)
			sc.rate(smoke, if t > 2.0 and t < 3.0 then 50 else 0)
		end)
		sc.on(0.2, function()
			sc.sfx("riser", 0.3, 0.9, 1.6)
			sc.sfx("shimmer", 0.3, 0.8, 2)
		end)
		sc.on(1.55, function()
			sc.flash(C(255, 250, 230), 1, 0.9)
			sc.sfx("choir", 0.3, 1.2, 1.5)
			sc.sfx("sub", 0.4, 1, 1)
		end)
		sc.on(1.97, function()
			sc.sfx("whoosh", 0.55, 0.8, 1.2)
		end)
		sc.on(3.05, function()
			sc.ring(V(0, 0.1, 0), C(255, 226, 150), 2, 13, 0.6)
			sc.shake(0.6)
		end)
		-- longue focale très basse : le soleil paraît immense derrière la voiture
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.2, V(0, 1.2, 34) }, { 2.9, V(2, 1.5, 32), E.linear }, { 3.7, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.2, V(0, 3.2, 0) }, { 2.9, V(0, 2.4, 0) }, { 3.7, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.2, 24 }, { 2.9, 26 }, { 3.7, 40 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Sandstorm Raider (Épique) : une tempête de sable se referme sur le véhicule et l'engloutit ; on ne
-- voit plus que ses phares qui tournent dans les éclairs, puis il crève le mur de sable vers la
-- caméra et la tempête éclate derrière lui.
Z.sandstorm_raider = {
	ground = GROUND,
	sky = STORM,
	needs = { "StormWall" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(128, 98, 70), outdoor = C(128, 98, 70), ccTint = C(255, 214, 170) })
		sc.expose(-0.05)
		local walls = {}
		for i = 1, 8 do
			local w = sc.prop("StormWall")
			w:tint(DUST:Lerp(C(120, 84, 50), (i % 3) / 3))
			w:alpha(1)
			walls[i] = w
		end
		local radius = E.track({ { 0.1, 30 }, { 1.1, 14.5, E.outCubic }, { 2.9, 13, E.linear }, { 3.05, 13 }, { 3.6, 34, E.outCubic } })
		local alpha = E.track({ { 0.1, 1 }, { 0.6, 0.5 }, { 3.05, 0.5 }, { 3.6, 1, E.outQuad } })
		local rot = 0
		local inner = sc.dust(V(0, 5, 0), DUST, 0, 9, 5, 1.0)
		inner.Parent.Size = V(20, 10, 20)
		local headlight = sc.light(V(0, 2, 0), C(255, 240, 200), 22, 0)
		sc.every(function(t: number, dt: number)
			rot += dt * (1.2 + sc.smooth(0.3, 1.2, t) * 3.2)
			local r, a = radius(t), alpha(t)
			for i, w in walls do
				local layer = if i > 4 then 1 else 0
				local ang = rot * (if layer == 1 then -0.8 else 1) + i * math.pi / 2 + layer * 0.6
				w:place(sc.cf(0, 0, 0) * CFrame.Angles(0, ang, 0), V(r * (1 - layer * 0.14), 1.15 + layer * 0.25, r * (1 - layer * 0.14)))
				w:alpha(a)
			end
			sc.rate(inner, if t > 0.5 and t < 2.9 then 34 else 0)
			-- dans la tempête : la voiture tourne en dérapage, on suit ses phares
			if t > 1.0 and t < 2.75 then
				local ang = (t - 1.0) * 4.6
				local rr = 6.5 * sc.smooth(1.0, 1.45, t)
				car.x, car.z = math.cos(ang) * rr, math.sin(ang) * rr
				car.yaw = sc.near(car.yaw, sc.heading(-math.sin(ang), math.cos(ang)) + 0.6)
				car.roll = -0.08
			end
			headlight.Parent.CFrame = sc.cf(car.x, 2 + car.y, car.z)
			headlight.Brightness = 7 * sc.smooth(0.9, 1.2, t) * (1 - sc.smooth(2.9, 3.1, t))
			car.dy = sc.bounce(t, 3.3, 0.5, 22, 7)
		end)
		-- éclairs dans la tempête
		for _, bt in { 1.25, 1.7, 2.05, 2.45, 2.7 } do
			sc.on(bt, function()
				local a = math.random() * TAU
				sc.bolt(V(math.cos(a) * 9, 15, math.sin(a) * 9), V(math.cos(a + 0.6) * 6, 0.5, math.sin(a + 0.6) * 6), C(255, 232, 150), 0.35, 0.22, 2.2)
				sc.flash(C(255, 232, 170), 0.22, 0.15)
				sc.sfx("thunder", 0.25, 1.3 + math.random() * 0.4, 0.9)
			end)
		end
		-- sortie : il fonce vers la caméra, crève le mur, atterrit devant, puis tête-à-queue de retour
		local burst = sc.path({ { 2.75, 6.5, 0 }, { 2.9, 4, 5, 0.4 }, { 3.08, 1, 10.5, 2.6 }, { 3.3, 0, 14.5, 0 }, { 3.65, -2.5, 10 }, { 4.05, 0, 0 } })
		sc.drive(burst, 2.75, 4.05, { bank = 0.025, pitch = 0.5, drift = function(t: number)
			return sc.smooth(3.4, 3.65, t) * (1 - sc.smooth(3.85, 4.05, t)) * 1.2
		end })
		sc.home(4.05, 4.3, E.outCubic)
		sc.on(0.15, function()
			sc.sfx("whoosh", 0.7, 0.45, 3)
			sc.sfx("riserLong", 0.25, 1, 3)
		end)
		sc.on(3.05, function()
			sc.shake(1.8)
			sc.flash(C(255, 224, 170), 0.4, 0.35)
			sc.sfx("boom", 0.6, 0.9, 1.2)
			sc.dust(V(1, 2, 10), DUST, 50, 26, 5, 1.2)
			sc.sparks(V(1, 2, 10), SAND, 50, 40, 0.6, 1, 50)
			sc.ring(V(0, 0.1, 0), SAND, 10, 34, 0.7, 5)
		end)
		sc.on(3.3, function()
			sc.dust(V(0, 0.4, 14.5), DUST, 24, 14, 3.4, 0.9)
			sc.shake(0.9)
			sc.sfx("low", 0.5, 1.1, 0.8)
		end)
		local rain = sc.sparks(V(0, 16, 0), SAND, 0, 3, 0.35, 1.0, 30)
		rain.Parent.Size = V(40, 0.5, 30)
		sc.on(3.1, function()
			sc.rate(rain, 120)
		end)
		sc.on(3.7, function()
			sc.rate(rain, 0)
		end)
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(0, 5, 31) }, { 2.7, V(-5, 4, 32), E.linear }, { 3.1, V(-4, 1.4, 25), E.outCubic }, { 3.7, V(-6, 2.6, 25) }, { 4.5, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 6, 0) }, { 2.7, V(0, 5, 0) }, { 3.1, V(0.5, 2.6, 10), E.outCubic }, { 3.7, V(-1, 1.5, 10) }, { 4.2, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.0, 52 }, { 2.7, 48 }, { 3.1, 60, E.outCubic }, { 4.2, 42 } }
		)
	end,
}

---------------------------------------------------------------------------------------------------
-- Golden Mirage (Légendaire) : une pyramide sort des dunes, quatre doubles dorés de la voiture
-- apparaissent chacun à sa manière, puis filent vers l'originale et fusionnent avec elle dans une
-- colonne d'or à laquelle le sommet de la pyramide répond.
Z.golden_mirage = {
	ground = { color = C(240, 200, 120), mat = Enum.Material.Sand },
	sky = { C(40, 26, 70), C(150, 70, 80), C(255, 170, 80), C(255, 226, 150) },
	needs = { "Pyramid", "Dune", "Pillar", "Glint", "HeatWave" },
	play = function(sc: any)
		local E, car = sc.E, sc.car
		sc.mood({ ambient = C(172, 142, 104), outdoor = C(172, 142, 104), ccTint = C(255, 234, 196) })
		sc.expose(0)
		-- décor : pyramide et dunes au fond
		local pyr = sc.prop("Pyramid")
		local pcf = sc.cf(-13, 0, -20) * CFrame.Angles(0, 0.5, 0)
		pyr:place(pcf * CFrame.new(0, -19, 0), 1.25)
		sc.span(0.1, 1.2, function(k: number)
			pyr:place(pcf * CFrame.new(0, -19 * (1 - k), 0), 1.25)
		end, E.outCubic)
		sc.span(4.75, 5.15, function(k: number)
			pyr:place(pcf * CFrame.new(0, -19 * k, 0), 1.25)
			if k >= 1 then
				pyr:alpha(1)
			end
		end, E.inCubic)
		for i, d in { { 14, -17, 1.2, 0.3 }, { -2, -24, 1.5, 2.8 } } do
			local dune = sc.prop("Dune")
			local cf = sc.cf(d[1], 0, d[2]) * CFrame.Angles(0, d[4], 0)
			dune:place(cf, V(d[3], 0.001, d[3]))
			sc.span(0.2 + i * 0.1, 1.0 + i * 0.1, function(k: number)
				dune:place(cf, V(d[3], math.max(0.001, k) * 1.3, d[3]))
			end, E.outBack)
			sc.span(4.75, 5.15, function(k: number)
				dune:place(cf, V(d[3], math.max(0.001, 1 - k) * 1.3, d[3]))
				if k >= 1 then
					dune:alpha(1)
				end
			end)
		end
		sc.on(0.1, function()
			sc.shake(0.5)
			sc.sfx("low", 0.45, 0.6, 1.4)
			sc.sfx("shimmer", 0.35, 0.7, 3)
		end)
		-- les quatre mirages : { apparition, x, z, hauteur, cap }
		local mirages = { { 0.9, -11, 3, 0, 0.9 }, { 1.3, 11.5, -3, 0, -1.2 }, { 1.7, -5, -10, 2.6, 2.4 }, { 2.1, 8, 7.5, 0, 3.6 } }
		local ghosts = {}
		local trails = {}
		for i, m in mirages do
			local g = sc.ghost(GOLD, Enum.Material.Neon, 1)
			local wave = sc.prop("HeatWave")
			wave:set({ Material = Enum.Material.Neon })
			wave:tint(GOLD)
			wave:alpha(1)
			ghosts[i] = { g = g, m = m, hit = 3.25 + (i - 1) * 0.22 }
			trails[i] = sc.sparks(V(0, 0, 0), GOLD, 0, 4, 0.55, 0.6, 0)
			sc.on(m[1], function()
				sc.sfx("chime", 0.3, 0.8 + i * 0.12, 1.2)
				sc.sparks(V(m[2], 2 + m[4], m[3]), GOLD, 16, 10, 0.5, 0.8, 4)
			end)
			sc.span(m[1], m[1] + 0.5, function(k: number)
				wave:alpha(if k >= 1 then 1 else 1 - 0.5 * math.sin(k * math.pi))
				wave:place(sc.cf(m[2], m[4] - 1 + k * 2, m[3]), V(3, 1.2, 1))
			end)
		end
		sc.every(function(t: number)
			for i, gh in ghosts do
				local m = gh.m
				local born = sc.smooth(m[1], m[1] + 0.45, t)
				local go = E.inCubic(math.clamp((t - (gh.hit - 0.55)) / 0.55, 0, 1))
				-- chacun vit à sa manière avant la fusion : dérive, cercle, flottement, cabrage
				local x, y, z, yaw, pitch = m[2], m[4], m[3], m[5], 0
				local life = math.max(0, t - m[1])
				if i == 1 then
					x += math.sin(life * 1.4) * 2.5
					yaw += math.cos(life * 1.4) * 0.3
				elseif i == 2 then
					x += math.cos(life * 2.2) * 2
					z += math.sin(life * 2.2) * 2
					yaw = sc.heading(-math.sin(life * 2.2), math.cos(life * 2.2))
				elseif i == 3 then
					y += math.sin(life * 2) * 0.8
					yaw += life * 0.9
				else
					pitch = 0.25 + math.sin(life * 3) * 0.08
				end
				-- course vers l'originale en spirale
				local swirl = (1 - go) * go * 4
				x = sc.lerp(x, car.x, go) + math.cos(i * 1.6 + go * 5) * swirl * 2.5
				z = sc.lerp(z, car.z, go) + math.sin(i * 1.6 + go * 5) * swirl * 2.5
				y = sc.lerp(y, car.y, go) + swirl * 1.2
				yaw = sc.lerp(yaw, sc.near(yaw, car.yaw) + TAU, go)
				sc.poseGhost(gh.g, x, y, z, yaw, pitch * (1 - go))
				local alpha = if t >= gh.hit or born <= 0 then 1 else sc.lerp(1, 0.35 + math.sin(t * 9 + i) * 0.12, born)
				sc.ghostAlpha(gh.g, alpha)
				trails[i].Parent.CFrame = sc.cf(x, y + 1.5, z)
				sc.rate(trails[i], if go > 0 and t < gh.hit then 80 else 0)
			end
		end)
		-- la vraie voiture cherche ses doubles du regard, puis encaisse chaque fusion et s'élève
		local glow = sc.light(V(0, 2.5, 0), GOLD, 26, 0)
		local look = E.track({ { 0.9, 0 }, { 1.2, -1.2, E.outBack }, { 1.6, 0.9, E.inOutBack }, { 2.0, -0.6, E.inOutBack }, { 2.4, 0.5, E.inOutBack }, { 2.9, 0, E.inOutCubic } })
		local ascend = E.track({ { 3.9, 0 }, { 4.4, 3.6, E.outCubic }, { 4.7, 3.9, E.inOutSine }, { 4.95, 0, E.inQuad } })
		local spin = E.track({ { 3.95, 0 }, { 4.92, TAU, E.inOutCubic } })
		local hits = 0
		sc.every(function(t: number)
			local y, pitch = 0, 0
			for _, gh in ghosts do
				y += sc.hop(t, gh.hit, 0.2, 0.5)
				pitch += sc.hop(t, gh.hit, 0.2, 0.06)
			end
			car.y = ascend(t)
			car.dy = y + sc.bounce(t, 4.95, 0.4, 22, 7)
			car.yaw = look(t) + spin(t)
			car.pitch = pitch
			car.dpitch = sc.bounce(t, 4.95, 0.07, 22, 7)
			glow.Parent.CFrame = sc.cf(0, 2.5 + car.y, 0)
			glow.Brightness = hits * 0.9 * (1 - sc.smooth(4.8, 5.15, t))
		end)
		for i, gh in ghosts do
			sc.on(gh.hit, function()
				hits = i
				sc.flash(GOLD, 0.2 + i * 0.06, 0.18)
				sc.ring(V(0, 0.1, 0), GOLD, 2, 9 + i * 3, 0.45)
				sc.sparks(V(0, 2, 0), GOLD, 26, 22, 0.6, 0.8, 20)
				sc.shake(0.4 + i * 0.15)
				sc.sfx("ding", 0.4, 0.9 + i * 0.15, 0.8)
				sc.sfx("low", 0.35, 1 + i * 0.1, 0.6)
			end)
		end
		-- fusion : colonne d'or, le sommet de la pyramide répond
		local pillar = sc.prop("Pillar")
		pillar:tint(GOLD)
		pillar:alpha(1)
		local width = E.track({ { 3.95, 0.001 }, { 4.15, 2.8, E.outBack }, { 4.6, 2.2 }, { 4.92, 0.001, E.inCubic } })
		sc.span(3.95, 4.92, function(k: number, t: number)
			local w = width(t)
			pillar:place(sc.cf(0, 0, 0), V(w, 46, w))
			pillar:alpha(if k >= 1 then 1 else 0.45 + 0.25 * math.sin(t * 20))
		end)
		local beam = sc.prop("Pillar")
		beam:tint(C(255, 236, 170))
		beam:alpha(1)
		local capAt = pcf * CFrame.new(0, 13.3 * 1.25, 0)
		sc.span(4.15, 4.85, function(k: number)
			local w = math.sin(k * math.pi) * 0.8 + 0.001
			beam:place(capAt, V(w, 40, w))
			beam:alpha(if k >= 1 then 1 else 0.3)
		end)
		local glints = {}
		for i = 1, sc.n(14) do
			local gl = sc.prop("Glint")
			gl:tint(C(255, 240, 190))
			gl:alpha(1)
			glints[i] = { p = gl, a = i * 2.4, r = 5 + (i % 5) * 2.2, h = 2 + (i % 4) * 2.6, s = 0.6 + (i % 3) * 0.35 }
		end
		sc.every(function(t: number)
			local k = sc.smooth(3.95, 4.3, t) * (1 - sc.smooth(4.65, 5.0, t))
			for _, g in glints do
				local a = g.a + t * 1.6
				g.p:alpha(if k <= 0.01 then 1 else 0)
				g.p:place(sc.cf(math.cos(a) * g.r, g.h + math.sin(t * 3 + g.a) * 0.8, math.sin(a) * g.r) * CFrame.Angles(0, -a, t * 3), g.s * k * (0.7 + 0.3 * math.sin(t * 11 + g.a)) + 0.001)
			end
		end)
		sc.on(3.95, function()
			sc.flash(C(255, 236, 170), 0.6, 0.5)
			sc.shake(1.5)
			sc.sfx("boom", 0.5, 1, 1.2)
			sc.sfx("triumph", 0.35, 1, 2)
			sc.ring(V(0, 0.1, 0), GOLD, 3, 30, 0.8, 5)
			sc.ring(V(0, 0.1, 0), WHITE, 2, 18, 0.6)
			sc.sparks(V(0, 3, 0), GOLD, 80, 34, 0.7, 1.0, 14)
		end)
		sc.on(4.95, function()
			sc.ring(V(0, 0.1, 0), GOLD, 2, 14, 0.4)
			sc.dust(V(0, 0.3, 0), C(250, 214, 140), 20, 12, 3, 0.6)
			sc.shake(0.8)
			sc.sfx("low", 0.5, 1.2, 0.8)
		end)
		-- large pour découvrir les mirages, tour lent, poussée sur la fusion, grue à la fin
		sc.shots(
			{ { 0, V(0, 3.2, 21) }, { 1.0, V(3, 7, 31) }, { 3.1, V(-9, 6, 29), E.inOutSine }, { 3.9, V(-5, 2.2, 19), E.inCubic }, { 4.7, V(-7, 1.6, 22), E.outCubic }, { 5.3, V(0, 4, 22) } },
			{ { 0, V(0, 1.6, 0) }, { 1.0, V(0, 2.5, -2) }, { 3.1, V(0, 2, 0) }, { 3.9, V(0, 2, 0) }, { 4.5, V(0, 6.5, 0) }, { 5.2, V(0, 1.5, 0) } },
			{ { 0, 42 }, { 1.0, 56 }, { 3.1, 50 }, { 3.9, 40 }, { 4.7, 58 }, { 5.3, 42 } }
		)
	end,
}

return Z
