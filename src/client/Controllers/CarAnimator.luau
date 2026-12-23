--!strict
-- Animations des voitures maillées, calculées uniquement sur le client (le serveur ne bouge rien).
-- Les pièces animées sont des MeshParts séparés dans Blender (blender/carmesh.py : c.anim, roues),
-- marqués par l'attribut « Anim » (nom du groupe). Leur mouvement est décrit dans CarMeshKit[id].anim :
--   wheel  : la roue tourne selon la vitesse de la voiture (et doucement à l'arrêt, en vitrine)
--   flap   : battement d'aile autour d'un axe (amp en degrés, dir = côté)
--   spin   : rotation continue (anneaux)        halo : rotation et flottement (halos, couronnes)
--   bob    : flottement (nuages)                wobble : balancement (champignons, palmiers)
--   flicker: flammes qui vacillent              puff : boule de fumée qui monte et s'efface
--   blink  : gyrophare qui clignote
-- Plus : pièces néon qui respirent, et émetteurs de particules (CarMeshKit[id].emit : fumée, braises,
-- feu, échappement quand la voiture roule). Seules les voitures proches de la caméra sont animées.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CarMeshKit = require(ReplicatedStorage:WaitForChild("Shared").Config.CarMeshKitAll) :: any
local CarFx = require(ReplicatedStorage.Shared.Config.CarFx) :: any
local CarTuning = require(ReplicatedStorage.Shared.CarTuning)
local Tuning = require(ReplicatedStorage.Shared.Config.TuningConfig)
local CarVfx = require(script.Parent.CarVfx)
-- courbes animées dans Blender (blender/carmotion.py) : un cycle par type de mouvement
local Motion = require(ReplicatedStorage.Shared.Config.CarMotion) :: any

local CarAnimator = {}

local RADIUS = 200 -- au-delà : rien ne bouge
local FX_RADIUS = CarFx.FX_RADIUS -- particules et effets allumés en deçà
local MOTION = CarFx.MOTION
local WHEEL_MAX = 32 -- rad/s : au-delà, les rayons sembleraient tourner à l'envers à l'écran
local HOVER_SPEED = 8 -- studs/s : une voiture qui lévite se pose dès qu'elle roule
local IDLE_SPIN = 1.2 -- rad/s : roues des voitures à l'arrêt (vitrines, bases)
-- suspension (voitures proches seulement) : plongée au freinage, cabrage à l'accélération, roulis en virage
local PITCH_PER_ACCEL = 0.0028 -- rad par stud/s²
local PITCH_MAX = 0.08
local ROLL_PER_TURN = 0.0016 -- rad par (rad/s × stud/s)
local ROLL_MAX = 0.07
local STEER_PER_TURN = 0.45 -- braquage des roues avant (rad par rad/s de lacet)
local STEER_MAX = 0.5
local CYCLE_TIME = 1.4 -- secondes entre deux couleurs d'une peinture animée (TuningConfig.cycle)
local TAU = math.pi * 2

type Group = { name: string, a: any, parts: { BasePart }, rest: { CFrame }, transp: { number }, angle: number }
type Emit = { e: ParticleEmitter, kind: string, rate: number }
type Entry = {
	model: Model,
	root: BasePart,
	groups: { Group },
	neon: { { part: BasePart, base: number, phase: number } },
	emits: { Emit },
	lastPos: Vector3?,
	speed: number,
	seed: number,
	frame: number,
	vfx: CarVfx.Fx?,
	fxOn: boolean,
	cycle: { colors: { Color3 }, parts: { BasePart }, shade: { number } }?, -- peinture animée
	statics: { BasePart }, -- pièces fixes : déplacées pour la suspension et la lévitation
	staticRest: { CFrame },
	accel: number,
	lastLook: Vector3?,
	yawRate: number,
	steer: number,
	pitch: number,
	roll: number,
	moved: boolean, -- pièces fixes hors de leur place (à remettre si la voiture s'éloigne)
	kickT: number, -- démarrage : salut des ailerons
	prevSpeed: number?,
	float: number, -- part de la lévitation (1 à l'arrêt, 0 quand la voiture roule)
	lean: { pitch: number, roll: number }?, -- inclinaison de la caisse donnée par la course (RaceFx)
	still: boolean, -- à l'arrêt (pour détecter le démarrage)
}

local ranked: { [Model]: boolean } = {} -- les FX_MAX_CARS voitures les plus proches (effets complets)

local entries: { [Model]: Entry } = {}
CarAnimator.entries = entries -- lecture seule (tests en Play)

------------------------------------------------------------------ particules
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local function emitter(kind: string, size: number, color: Color3?): (ParticleEmitter, number)
	local e = Instance.new("ParticleEmitter")
	e.Name = "CarFx_" .. kind
	e.EmissionDirection = Enum.NormalId.Front
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rotation = NumberRange.new(0, 360)
	local rate = 6
	if kind == "smoke" then
		e.Texture = SMOKE
		e.Color = ColorSequence.new(color or Color3.fromRGB(80, 76, 74))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 3) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.7, 0.7), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(2.4, 3.4)
		e.Speed = NumberRange.new(3, 5)
		e.SpreadAngle = Vector2.new(10, 10)
		e.Acceleration = Vector3.new(0.6, 1.2, 0)
		e.Drag = 0.6
		rate = 7
	elseif kind == "embers" then
		e.Texture = SPARK
		e.Color = ColorSequence.new(color or Color3.fromRGB(255, 140, 40))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(1, 1.6)
		e.Speed = NumberRange.new(4, 7)
		e.SpreadAngle = Vector2.new(25, 25)
		e.Acceleration = Vector3.new(0, -2, 0)
		rate = 9
	elseif kind == "fire" then
		e.Texture = FIRE
		e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 70, 20))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0.2, 1)
		e.Lifetime = NumberRange.new(0.25, 0.45)
		e.Speed = NumberRange.new(4, 7)
		e.SpreadAngle = Vector2.new(12, 12)
		rate = 28
	else -- exhaust : petites bouffées grises, seulement quand la voiture roule
		e.Texture = SMOKE
		e.Color = ColorSequence.new(Color3.fromRGB(150, 150, 155))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 4) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.8, 1.3)
		e.Speed = NumberRange.new(2, 4)
		e.SpreadAngle = Vector2.new(15, 15)
		rate = 14
	end
	e.Rate = 0
	return e, rate
end

------------------------------------------------------------------ suivi des voitures
local function register(inst: Instance)
	if not inst:IsA("Model") or entries[inst] then
		return
	end
	local model = inst :: Model
	local info = CarMeshKit[model:GetAttribute("CarId") :: string? or ""]
	local root = model.PrimaryPart
	if not (info and root) then
		return
	end
	local anim = info.anim or {}
	local extra = CarTuning.anim(model:GetAttribute("CarId") :: string, model:GetAttribute("Spoiler") :: string?)
	if extra then -- aileron de l'atelier
		anim = table.clone(anim)
		for name, a in extra do
			anim[name] = a
		end
	end
	local paint = Tuning.byId.paint[model:GetAttribute("Paint") :: string? or ""]
	local cycle = if paint and paint.cycle then { colors = paint.cycle, parts = {}, shade = {} } else nil
	local byName: { [string]: Group } = {}
	local groups: { Group } = {}
	local neon = {}
	local inGroup: { [BasePart]: boolean } = {}
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local name = d:GetAttribute("Anim") :: string?
		local shade = d:GetAttribute("Cycle")
		if cycle and type(shade) == "number" then
			table.insert(cycle.parts, d)
			table.insert(cycle.shade, shade)
		end
		if name and anim[name] then
			local g = byName[name]
			if not g then
				local a = table.clone(anim[name])
				local m = MOTION[a.kind]
				if m then -- mouvements amplifiés (Config/CarFx.MOTION)
					if a.kind == "flap" or a.kind == "wobble" then
						a.amp = (a.amp or 15) * m
						a.speed = (a.speed or 2) * (0.75 + m * 0.15)
					elseif a.kind == "spin" then
						a.speed = (a.speed or 1) * m
					elseif a.kind == "puff" then
						a.rise = (a.rise or 1.5) * m
					else
						a.amp = (a.amp or 0.15) * m
					end
				end
				g = { name = name, a = a, parts = {}, rest = {}, transp = {}, angle = 0 }
				byName[name] = g
				table.insert(groups, g)
			end
			table.insert(g.parts, d)
			table.insert(g.rest, root.CFrame:ToObjectSpace(d.CFrame))
			table.insert(g.transp, d.Transparency)
			local k = g.a.kind
			if k == "puff" or k == "blink" or k == "flicker" then
				inGroup[d] = true
			end
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon and not inGroup[d] and d.Name ~= "light" and d.Name ~= "tail" and d.Name ~= "UnderGlow" then
			table.insert(neon, { part = d, base = d.Transparency, phase = math.random() * TAU })
		end
	end
	local emits: { Emit } = {}
	local scale = model:GetScale()
	for i, em in info.emit or {} do
		local att = Instance.new("Attachment")
		att.Name = "CarFx" .. i
		local p = em.pos * scale
		att.CFrame = CFrame.lookAt(p, p + em.dir)
		att.Parent = root
		-- moteur au maximum : flammes à l'échappement quand la voiture roule
		local nitro = em.kind == "exhaust" and (model:GetAttribute("Engine") :: number? or 0) >= Tuning.ENGINE_MAX
		local e, rate = emitter(if nitro then "fire" else em.kind, (em.size or 1) * scale, em.color)
		e.Parent = att
		table.insert(emits, { e = e, kind = em.kind, rate = rate })
	end
	local vfx = CarVfx.attach(model, root, info)
	if #groups == 0 and #neon == 0 and #emits == 0 and not vfx and not cycle then
		return
	end
	local statics, staticRest = {}, {}
	do
		local grouped: { [BasePart]: boolean } = {}
		for _, g in groups do
			for _, p in g.parts do
				grouped[p] = true
			end
		end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d ~= root and not grouped[d] and d.Name ~= "UnderGlow" then
				table.insert(statics, d)
				table.insert(staticRest, root.CFrame:ToObjectSpace(d.CFrame))
			end
		end
	end
	model.Destroying:Once(function()
		entries[model] = nil
	end)
	entries[model] = {
		model = model,
		root = root,
		groups = groups,
		neon = neon,
		emits = emits,
		lastPos = nil,
		speed = 0,
		seed = math.random() * 100,
		frame = 0,
		vfx = vfx,
		fxOn = false,
		cycle = cycle,
		statics = statics,
		staticRest = staticRest,
		accel = 0,
		lastLook = nil,
		yawRate = 0,
		steer = 0,
		pitch = 0,
		roll = 0,
		moved = false,
		kickT = -10,
		float = 0,
		lean = nil,
		still = true,
	}
end

-- Course : inclinaison de la caisse calculée par RaceFx (les roues ne bougent pas)
function CarAnimator.lean(model: Model, pitch: number, roll: number)
	local e = entries[model]
	if e then
		local lean = e.lean
		if lean then
			lean.pitch, lean.roll = pitch, roll
		else
			e.lean = { pitch = pitch, roll = roll }
		end
	end
end

local function unregister(inst: Instance)
	entries[inst :: any] = nil
end

------------------------------------------------------------------ pose d'un groupe
local function curve(arr: { number }?, u: number): number
	if not arr then
		return 0
	end
	local n = #arr
	local x = (u % 1) * n
	local i = math.floor(x)
	local f = x - i
	local a0 = arr[i % n + 1]
	local a1 = arr[(i + 1) % n + 1]
	return a0 + (a1 - a0) * f
end

local function setTransp(g: Group, add: number)
	for i, p in g.parts do
		p.Transparency = math.clamp(g.transp[i] + add, 0, 1)
	end
end

local function groupRot(g: Group, t: number, dt: number, speed: number, scale: number, e: Entry): CFrame
	local a = g.a
	local k = a.kind
	local ph = (a.phase or 0) * TAU + e.seed
	local mo = Motion[k]
	if mo and k ~= "wheel" then
		-- cycle animé dans Blender : u avance de 1 par période (2π / speed, comme l'ancien sinus)
		local u = (t * (a.speed or 1) + ph) / TAU
		if k == "puff" then
			u = t * (a.speed or 0.5) + (a.phase or 0)
		elseif k == "blink" then
			u = t * (a.speed or 4) / 2 + (a.phase or 0)
		end
		local ang = curve(mo.a, u)
		local lift = curve(mo.l, u)
		local tilt = curve(mo.s, u)
		if mo.o then
			setTransp(g, curve(mo.o, u) * (if k == "puff" then 0.98 else 1))
		end
		if k == "flap" then
			return CFrame.new(Vector3.yAxis * lift * 0.35 * scale)
				* CFrame.fromAxisAngle(a.axis, math.rad(a.amp or 15) * ang * (a.dir or 1))
				* CFrame.Angles(0, 0, tilt * (a.dir or 1))
		elseif k == "halo" then
			return CFrame.new(a.axis * (a.amp or 0.15) * scale * lift)
				* CFrame.fromAxisAngle(a.axis, (t * (a.speed or 1)) % TAU)
				* CFrame.Angles(tilt, 0, tilt * 0.6)
		elseif k == "wobble" then
			return CFrame.fromAxisAngle(a.axis, math.rad(a.amp or 5) * ang) * CFrame.Angles(0, tilt, 0)
		elseif k == "bob" then
			return CFrame.new(a.axis * (a.amp or 0.15) * scale * lift)
		elseif k == "puff" then
			return CFrame.new(a.axis * (a.rise or 1.5) * scale * lift) * CFrame.Angles(0, tilt, 0)
		elseif k == "spin" then
			local turns = math.floor(u) + ang
			return CFrame.fromAxisAngle(a.axis, turns * TAU * (if (a.speed or 1) < 0 then -1 else 1)) * CFrame.Angles(tilt, 0, 0)
		elseif k == "blink" then
			return CFrame.identity
		end
	end
	if k == "spoiler" then
		-- aileron : aérofrein au freinage, s'incline avec la vitesse, salut (courbe Blender) au démarrage
		local amp = math.rad(a.amp or 18)
		local want = math.clamp(math.abs(speed) / 45, 0, 1) * 0.35
		if e.accel < -10 and math.abs(speed) > 3 then
			want = 1
		end
		local since = t - e.kickT
		if since < 1.2 and Motion.spoiler_kick then
			want = math.max(want, curve(Motion.spoiler_kick.a, since / 1.2 * 0.999))
		end
		g.angle += (want - g.angle) * math.min(1, dt * 6)
		return CFrame.fromAxisAngle(a.axis, amp * g.angle)
	elseif k == "wheel" then
		local r = (a.r or 1) * scale
		local rate = if math.abs(speed) > 0.4 then math.clamp(speed / r, -WHEEL_MAX, WHEEL_MAX) else IDLE_SPIN
		g.angle = (g.angle - rate * dt) % TAU
		return CFrame.Angles(g.angle, 0, 0)
	elseif k == "flap" then
		return CFrame.fromAxisAngle(a.axis, math.rad(a.amp or 15) * math.sin(t * (a.speed or 2) + e.seed) * (a.dir or 1))
	elseif k == "spin" then
		return CFrame.fromAxisAngle(a.axis, (t * (a.speed or 1) + e.seed) % TAU)
	elseif k == "halo" then
		local up = a.axis * (a.amp or 0.15) * scale * math.sin(t * (a.speed or 1) * 1.7 + ph)
		return CFrame.new(up) * CFrame.fromAxisAngle(a.axis, (t * (a.speed or 1)) % TAU)
	elseif k == "bob" then
		return CFrame.new(a.axis * (a.amp or 0.15) * scale * math.sin(t * (a.speed or 1.5) + ph))
	elseif k == "wobble" then
		return CFrame.fromAxisAngle(a.axis, math.rad(a.amp or 5) * math.sin(t * (a.speed or 2) + ph))
	elseif k == "flicker" then
		local n = math.noise(t * (a.speed or 12), e.seed, ph)
		local n2 = math.noise(e.seed, t * (a.speed or 12), ph)
		for i, p in g.parts do
			p.Transparency = math.clamp(g.transp[i] + 0.15 + 0.25 * n, 0, 1)
		end
		return CFrame.new(a.axis * (a.amp or 0.2) * scale * n) * CFrame.Angles(n2 * 0.12, 0, n * 0.12)
	elseif k == "puff" then
		local u = (t * (a.speed or 0.5) + (a.phase or 0)) % 1
		for i, p in g.parts do
			p.Transparency = math.clamp(g.transp[i] + 0.95 * u ^ 1.6, 0, 1)
		end
		return CFrame.new(a.axis * (a.rise or 1.5) * scale * (u - 0.3)) * CFrame.Angles(0, u * 2, 0)
	elseif k == "blink" then
		local on = math.sin(t * (a.speed or 4) * TAU / 2 + (a.phase or 0) * TAU) > 0
		for i, p in g.parts do
			p.Transparency = if on then g.transp[i] else 0.75
		end
		return CFrame.identity
	end
	return CFrame.identity
end

------------------------------------------------------------------ boucle
local parts: { BasePart } = {}
local cfs: { CFrame } = {}

RunService.RenderStepped:Connect(function(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local t = os.clock()
	table.clear(parts)
	table.clear(cfs)
	for model, e in entries do
		if not model.Parent or not e.root.Parent then
			continue
		end
		local rootCF = e.root.CFrame
		local inWorld = model:IsDescendantOf(Workspace)
		local dist = if inWorld then (rootCF.Position - eye).Magnitude else 0
		-- vitesse le long de l'avant de la voiture (l'avant regarde vers -Z, comme LookVector)
		local pos = rootCF.Position
		if e.lastPos and dt > 0 then
			local v = (pos - e.lastPos :: Vector3) / dt
			local s = v:Dot(rootCF.LookVector)
			if math.abs(s) > 400 then
				s = 0 -- téléportation
			end
			e.speed += (s - e.speed) * math.min(1, dt * 8)
		end
		e.lastPos = pos
		-- accélération et lacet (pour la suspension, les ailerons et le braquage)
		if dt > 0 then
			local prevSpeed = e.speed -- vitesse lissée de cette image
			e.accel += (((prevSpeed - (e.prevSpeed or prevSpeed)) / dt) - e.accel) * math.min(1, dt * 5)
			e.prevSpeed = prevSpeed
			local look = rootCF.LookVector
			if e.lastLook then
				local cross = (e.lastLook :: Vector3):Cross(look)
				local yaw = math.asin(math.clamp(cross.Y, -1, 1)) / dt
				if math.abs(yaw) > 6 then
					yaw = 0 -- demi-tour instantané
				end
				e.yawRate += (yaw - e.yawRate) * math.min(1, dt * 6)
			end
			e.lastLook = look
			if e.still and math.abs(e.speed) > 3 then
				e.kickT = t -- elle démarre
				e.still = false
			elseif math.abs(e.speed) < 1 then
				e.still = true
			end
		end
		-- « Silhouette » : voiture en ombre dans la roulette, ses effets trahiraient sa rareté
		local fxOn = dist < FX_RADIUS and (ranked[model] == true or not inWorld) and not model:GetAttribute("Silhouette")
		if e.vfx and fxOn ~= e.fxOn then
			e.vfx.setActive(fxOn)
		end
		e.fxOn = fxOn
		for _, em in e.emits do
			local want = if not fxOn then 0 elseif em.kind == "exhaust" then (if math.abs(e.speed) > 2 and not model:GetAttribute("Showroom") then em.rate else 0) else em.rate
			if em.e.Rate ~= want then
				em.e.Rate = want
			end
		end
		if dist > RADIUS then
			continue
		end
		-- voitures lointaines : une image sur deux
		e.frame += 1
		local step = dt
		if dist > 90 then
			if e.frame % 2 == 1 then
				continue
			end
			step = dt * 2
		end
		local scale = model:GetScale()
		-- lévitation des voitures les plus rares : monte, flotte et tangue doucement
		local base = rootCF
		local hoverNow = 0
		local vfx = e.vfx
		if vfx and vfx.hover > 0 and fxOn then
			-- elle roule (ou elle est en course, « Grounded ») : roues au sol ; à l'arrêt elle remonte
			local want = if model:GetAttribute("Grounded") then 0 else 1 - math.clamp(math.abs(e.speed) / HOVER_SPEED, 0, 1)
			e.float += (want - e.float) * math.min(1, step * 3)
			local k = e.float
			hoverNow = vfx.hover * (1 + 0.25 * math.sin(t * 1.6 + e.seed)) * k
			base = rootCF * CFrame.new(0, hoverNow, 0) * CFrame.Angles(math.sin(t * 1.1 + e.seed) * 0.035 * k, 0, math.sin(t * 1.3 + e.seed) * 0.045 * k)
		end
		local axles = base -- repère des roues : la caisse bouge sur ses suspensions, les roues restent au sol
		local suspend = fxOn and inWorld
		if suspend then
			local sp = math.abs(e.speed)
			local wantPitch = math.clamp(e.accel * PITCH_PER_ACCEL, -PITCH_MAX, PITCH_MAX)
			local wantRoll = math.clamp(e.yawRate * e.speed * ROLL_PER_TURN, -ROLL_MAX, ROLL_MAX)
			-- ressort amorti : dépasse un peu puis se pose
			local lean = e.lean
			if lean then
				wantPitch, wantRoll = lean.pitch, lean.roll
			end
			e.pitch += (wantPitch - e.pitch) * math.min(1, step * 7)
			e.roll += (wantRoll - e.roll) * math.min(1, step * 6)
			local rumble = if sp < 1 then 0.012 else 0.004 + math.min(sp / 40, 1) * 0.02
			local bounce = math.noise(t * 9, e.seed) * rumble * scale
			local shake = math.noise(e.seed, t * 23) * (if sp < 1 then 0.006 else 0.003)
			base = base * CFrame.new(0, bounce, 0) * CFrame.Angles(e.pitch + shake, 0, e.roll)
			e.steer += (math.clamp(e.yawRate * STEER_PER_TURN, -STEER_MAX, STEER_MAX) - e.steer) * math.min(1, step * 8)
		end
		if suspend or hoverNow > 0 or e.moved then
			local back = not (suspend or hoverNow > 0)
			for i, p in e.statics do
				local cf = (if back then rootCF else base) * e.staticRest[i]
				if inWorld then
					table.insert(parts, p)
					table.insert(cfs, cf)
				else
					p.CFrame = cf
				end
			end
			e.moved = not back
		end
		if vfx and fxOn then
			vfx.update(t, step, e.speed, hoverNow)
		end
		for _, g in e.groups do
			local rot = groupRot(g, t, step, e.speed, scale, e)
			local piv = CFrame.new(g.a.pivot * scale)
			if g.a.kind == "wheel" and g.a.pivot.Z < 0 and e.steer ~= 0 then
				rot = CFrame.Angles(0, e.steer, 0) * rot -- roues avant : braquage
			end
			local m = (if g.a.kind == "wheel" then axles else base) * piv * rot * piv:Inverse()
			for i, p in g.parts do
				local cf = m * g.rest[i]
				if inWorld then
					table.insert(parts, p)
					table.insert(cfs, cf)
				else
					p.CFrame = cf
				end
			end
		end
		for _, n in e.neon do
			n.part.Transparency = math.clamp(n.base + 0.22 * (0.5 + 0.5 * math.sin(t * 2.2 + n.phase)), 0, 1)
		end
		local cycle = e.cycle
		if cycle then
			local n = #cycle.colors
			local u = t / CYCLE_TIME + e.seed
			local i = math.floor(u)
			local color = cycle.colors[i % n + 1]:Lerp(cycle.colors[(i + 1) % n + 1], u - i)
			for j, p in cycle.parts do
				p.Color = CarTuning.shade(color, cycle.shade[j])
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- classement des voitures proches : seules les FX_MAX_CARS plus proches ont tous leurs effets
task.spawn(function()
	while true do
		local camera = Workspace.CurrentCamera
		if camera then
			local eye = camera.CFrame.Position
			local list = {}
			for model, e in entries do
				if e.vfx and model:IsDescendantOf(Workspace) then
					table.insert(list, { m = model, d = (e.root.Position - eye).Magnitude })
				end
			end
			table.sort(list, function(a, b)
				return a.d < b.d
			end)
			table.clear(ranked)
			for i = 1, math.min(#list, CarFx.FX_MAX_CARS) do
				ranked[list[i].m] = true
			end
		end
		task.wait(0.4)
	end
end)

for _, inst in CollectionService:GetTagged("CarAnim") do
	task.spawn(register, inst)
end
CollectionService:GetInstanceAddedSignal("CarAnim"):Connect(function(inst)
	-- le modèle arrive parfois avant ses pièces (réplication) : on attend une image
	task.defer(register, inst)
end)
CollectionService:GetInstanceRemovedSignal("CarAnim"):Connect(unregister)

return CarAnimator
