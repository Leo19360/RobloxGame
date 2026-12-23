--!strict
-- Dynamique visuelle des voitures du Grand Prix (client seulement) : la position de chaque voiture
-- vient de la course tirée par le serveur (Shared/Race) et n'est jamais modifiée ; ce module ajoute
-- par-dessus ce qu'on attend d'une vraie voiture :
--   * caisse suspendue sur ressorts (roulis dans les virages, cabrage à l'accélération, plongée au
--     freinage), avec un léger dépassement puis retour, comme un vrai amortisseur ;
--   * survirage dans les virages serrés (le nez rentre dans la courbe), fumée des pneus et traces de
--     gomme au sol ;
--   * feux stop qui s'allument avant les virages, flammes d'échappement au départ ;
--   * moteur et pneus qui s'entendent : accélération, frein moteur, rapports, dérapage ;
-- Le coût est borné : quelques calculs par voiture et par image, particules allégées avec FxSettings.

local Workspace = game:GetService("Workspace")

local FxSettings = require(script.Parent.FxSettings)
local CarAnimator = require(script.Parent.CarAnimator)

local RaceFx = {}

local C = Color3.fromRGB

-- Son de chaque voiture : trois boucles mélangées à chaque image selon ce qu'elle fait (RaceFx.step)
type Loop = { id: string, volume: number, region: NumberRange }
local GAS: Loop = { id = "rbxassetid://9112782186", volume = 2, region = NumberRange.new(1, 25) } -- pied au plancher (Formule 1)
local COAST: Loop = { id = "rbxassetid://9113002150", volume = 3, region = NumberRange.new(2, 8) } -- pied levé, frein moteur (voiture de circuit)
local TIRES: Loop = { id = "rbxassetid://9126158447", volume = 2, region = NumberRange.new(6, 9.3) } -- pneus qui crissent
local GEARS = { 25, 45, 68, 95, 130, 175 } -- vitesse au bout de chaque rapport (studs/s) : le régime retombe au suivant
local SHIFT_TIME = 0.12 -- secondes sans gaz pendant un changement de rapport

export type State = {
	model: Model,
	length: number,
	width: number,
	height: number,
	roll: number,
	rollV: number,
	pitch: number,
	pitchV: number,
	slip: number,
	lat: number,
	acc: number,
	smoke: ParticleEmitter,
	flames: ParticleEmitter,
	skids: { Trail },
	brakes: { Part },
	braking: number,
	host: Part,
	gas: Sound,
	coast: Sound,
	tires: Sound,
	tone: number, -- timbre propre à chaque voiture
	started: boolean, -- feu vert passé
	gear: number,
	shift: number, -- temps restant du changement de rapport (s)
	rpm: number, -- régime moteur, 0..1
	throttle: number, -- gaz, 0..1
}

local function hostPart(parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = "RaceFx"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Parent = parent
	return p
end

local function loop(host: Part, cue: Loop): Sound
	local s = Instance.new("Sound")
	s.SoundId = cue.id
	s.Looped = true
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = cue.region
	s.LoopRegion = cue.region
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 16
	s.RollOffMaxDistance = 220
	s.Parent = host
	s:Play()
	return s
end

function RaceFx.attach(model: Model, parent: Instance): State
	local length = (model:GetAttribute("Length") :: number?) or 10
	local width = (model:GetAttribute("Width") :: number?) or 5
	local height = model:GetExtentsSize().Y
	local host = hostPart(parent)
	local function att(x: number, y: number, z: number): Attachment
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(x, y, z)
		a.Parent = host
		return a
	end
	local rear = length * 0.42

	-- Fumée des pneus arrière (dérapage)
	local smokeAtt = att(0, 0.4, rear)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(C(240, 240, 244), C(180, 180, 190))
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 6) })
	smoke.Lifetime = NumberRange.new(0.9, 1.5)
	smoke.Speed = NumberRange.new(1, 3)
	smoke.SpreadAngle = Vector2.new(40, 20)
	smoke.Drag = 2
	smoke.RotSpeed = NumberRange.new(-40, 40)
	smoke.Rate = 0
	smoke.LightInfluence = 1
	smoke.EmissionDirection = Enum.NormalId.Back
	smoke.Parent = smokeAtt

	-- Flammes d'échappement (départ)
	local flameAtt = att(0, 0.9, length * 0.5)
	local flames = Instance.new("ParticleEmitter")
	flames.Texture = "rbxasset://textures/particles/fire_main.dds"
	flames.Color = ColorSequence.new(C(255, 230, 140), C(255, 90, 30))
	flames.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	flames.Transparency = NumberSequence.new(0.1, 1)
	flames.Lifetime = NumberRange.new(0.12, 0.22)
	flames.Speed = NumberRange.new(14, 20)
	flames.SpreadAngle = Vector2.new(8, 8)
	flames.LightEmission = 1
	flames.Rate = 0
	flames.EmissionDirection = Enum.NormalId.Back
	flames.Parent = flameAtt

	-- Traces de gomme : une traînée par roue arrière, posée au sol
	local skids = {}
	for _, side in { -1, 1 } do
		local x = side * width * 0.36
		local a0, a1 = att(x - 0.3, 0.06, rear), att(x + 0.3, 0.06, rear)
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Color = ColorSequence.new(C(18, 18, 20))
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		tr.Lifetime = 2.2
		tr.MinLength = 0.4
		tr.FaceCamera = false
		tr.LightInfluence = 1
		tr.Enabled = false
		tr.Parent = host
		table.insert(skids, tr)
	end

	-- Feux stop : deux lamelles de néon à l'arrière, éteintes au repos
	local brakes = {}
	for _, side in { -1, 1 } do
		local b = Instance.new("Part")
		b.Name = "BrakeLight"
		b.Anchored = true
		b.CanCollide = false
		b.CanQuery = false
		b.CanTouch = false
		b.CastShadow = false
		b.Material = Enum.Material.Neon
		b.Color = C(255, 30, 40)
		b.Transparency = 1
		b.Size = Vector3.new(width * 0.22, 0.25, 0.1)
		b:SetAttribute("Side", side)
		b.Parent = parent
		table.insert(brakes, b)
	end

	return {
		model = model,
		length = length,
		width = width,
		height = height,
		roll = 0,
		rollV = 0,
		pitch = 0,
		pitchV = 0,
		slip = 0,
		lat = 0,
		acc = 0,
		smoke = smoke,
		flames = flames,
		skids = skids,
		brakes = brakes,
		braking = 0,
		host = host,
		gas = loop(host, GAS),
		coast = loop(host, COAST),
		tires = loop(host, TIRES),
		tone = 0.9 + 0.2 * math.random(),
		started = false,
		gear = 1,
		shift = 0,
		rpm = 0.25,
		throttle = 0,
	}
end

local function yawOf(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function angleDiff(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

-- Ressort amorti : rend la nouvelle valeur et sa vitesse
local function spring(x: number, v: number, target: number, dt: number, k: number, c: number): (number, number)
	local a = k * (target - x) - c * v
	v += a * dt
	x += v * dt
	return x, v
end

-- Moteur : gaz ouverts à l'accélération (son plein), coupés au freinage et entre deux rapports (frein moteur) ;
-- le régime monte dans chaque rapport puis retombe. Pneus : au dérapage, et plus bas au gros freinage.
local function engineSound(st: State, v: number, acc: number, drift: number, dt: number)
	st.started = st.started or v > 1
	st.shift -= dt
	if v > GEARS[st.gear] and st.gear < #GEARS then
		st.gear += 1
		st.shift = SHIFT_TIME
	elseif st.gear > 1 and v < GEARS[st.gear - 1] * 0.85 then
		st.gear -= 1
	end
	local rpm, throttle
	if not st.started then
		-- sur la grille : coups d'accélérateur, chacun à son rythme
		throttle = math.max(0, math.sin(os.clock() * 4.5 * st.tone + st.tone * 40)) ^ 2
		rpm = 0.25 + 0.5 * throttle
	else
		rpm = math.clamp(v / GEARS[st.gear], 0.25, 1)
		throttle = if st.shift > 0 or acc < -8 or v < 2 then 0 else math.clamp(0.65 + acc / 60, 0.65, 1)
	end
	st.rpm += (rpm - st.rpm) * math.min(1, dt * 12)
	st.throttle += (throttle - st.throttle) * math.min(1, dt * 15)
	local pitch = st.tone * (0.35 + 0.85 * st.rpm)
	st.gas.PlaybackSpeed = pitch
	st.gas.Volume = GAS.volume * st.throttle
	st.coast.PlaybackSpeed = pitch * 1.2
	st.coast.Volume = COAST.volume * (1 - st.throttle) * (0.4 + 0.6 * st.rpm)
	st.tires.PlaybackSpeed = 0.8 + 0.25 * drift
	st.tires.Volume = if v > 12 then TIRES.volume * math.max(drift, math.clamp((-acc - 25) / 100, 0, 0.5)) else 0
end

-- frameAt(s) : repère du tracé ; s, v, acc : distance, vitesse et accélération le long du tracé.
-- Rend le repère à donner à la voiture (à plat : les roues restent sur la route ; seule la caisse s'incline).
function RaceFx.step(st: State, frameAt: (number) -> CFrame, s: number, v: number, acc: number, dt: number, racing: boolean): CFrame
	local frame = frameAt(s)
	dt = math.min(dt, 1 / 20)
	if dt <= 0 then
		return frame
	end
	local reduced = FxSettings.reduced()
	-- courbure : variation du cap sur les 0,12 s qui viennent
	local lookDist = math.max(2, v * 0.12)
	local yawRate = angleDiff(yawOf(frame), yawOf(frameAt(s + lookDist))) / 0.12
	-- accélération latérale (positive : virage à gauche), lissée : le tracé est fait de segments
	st.lat += (v * yawRate - st.lat) * math.min(1, dt * 8)
	local lat = st.lat
	st.acc += (acc - st.acc) * math.min(1, dt * 7)
	-- virage serré plus loin : on freine (feux stop, la caisse plonge)
	local farA = yawOf(frameAt(s + math.max(4, v * 0.35)))
	local farB = yawOf(frameAt(s + math.max(8, v * 0.8)))
	local braking = if racing and math.abs(angleDiff(farA, farB)) > 0.32 and v > 20 then 1 else 0
	st.braking += (braking - st.braking) * math.min(1, dt * 10)

	-- suspension
	local rollTarget = math.clamp(-lat * 0.0009, -0.085, 0.085)
	local pitchTarget = math.clamp(st.acc * 0.0016, -0.05, 0.07) - st.braking * 0.02
	st.roll, st.rollV = spring(st.roll, st.rollV, rollTarget, dt, 140, 13)
	st.pitch, st.pitchV = spring(st.pitch, st.pitchV, pitchTarget, dt, 120, 12)

	-- survirage : le nez rentre dans le virage quand l'adhérence est dépassée
	local drift = if racing then math.clamp((math.abs(lat) - 55) / 70, 0, 1) else 0
	local slipTarget = drift * 0.32 * (if lat >= 0 then 1 else -1)
	st.slip += (slipTarget - st.slip) * math.min(1, dt * (if math.abs(slipTarget) > math.abs(st.slip) then 4 else 2.5))

	st.smoke.Rate = drift * (if reduced then 18 else 55)
	for _, tr in st.skids do
		tr.Enabled = drift > 0.35
	end

	engineSound(st, v, acc, drift, dt)

	-- la caisse tourne autour du centre des roues arrière pendant le survirage (l'arrière glisse)
	local rearPivot = CFrame.new(0, 0, st.length * 0.35)
	local body = frame * rearPivot * CFrame.Angles(0, st.slip, 0) * rearPivot:Inverse()
	CarAnimator.lean(st.model, st.pitch, st.roll)

	st.host.CFrame = body
	for _, b in st.brakes do
		local side = b:GetAttribute("Side") :: number
		b.CFrame = body * CFrame.new(side * st.width * 0.32, math.max(0.8, st.height * 0.45), st.length * 0.5 + 0.02)
		b.Transparency = 1 - st.braking * 0.95
	end
	return body
end

-- Départ : la caisse se cabre, flammes d'échappement
function RaceFx.launch(st: State)
	st.started = true
	st.rpm = 1
	st.pitchV += 1.4
	st.flames:Emit(if FxSettings.reduced() then 4 else 12)
end

function RaceFx.destroy(st: State)
	st.host:Destroy()
	for _, b in st.brakes do
		b:Destroy()
	end
end

local _ = Workspace
return RaceFx
