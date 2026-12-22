--!strict
-- Tir à la corde (client) : tout ce qui se voit de l'entraînement de la Force.
--   * dans chaque base : la voiture du palier du propriétaire, posée sur la piste, tirée traction
--     après traction ; la corde tressée tendue entre les mains et l'avant de la voiture (molle
--     entre deux tractions, posée au sol quand personne ne tire) ; poussière sous les roues ;
--   * le personnage de chaque joueur qui s'entraîne : il tire la corde un bras après l'autre (une traction
--     par bras), penché en arrière, pieds calés ; bras et jambes sont calculés pour que les mains
--     restent sur la corde et les pieds au sol, quelle que soit la taille de l'avatar ;
--   * les lampes de la piste, une paire allumée par traction ;
--   * le panneau de la station (niveau, gain, amélioration) et les murs de force des zones
--     (traversables pour les zones que ce joueur a débloquées) ;
--   * l'interface d'entraînement du joueur local : Force, gain, prochaine zone, bouton Améliorer.
-- Tout vient des attributs du joueur (Force, TrainLevel, TrainStart) posés par TrainingService et de
-- TrainingConfig.cycle : tous les joueurs voient la même traction au même moment.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TrainingConfig = require(Shared.Config.TrainingConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RebirthConfig = require(Shared.Config.RebirthConfig)

-- Force réellement gagnée par traction : renaissances du joueur et boost de Force du serveur (comme TrainingService)
local function gainOf(owner: Player?, gain: number): number
	local boost = Workspace:GetAttribute("ServerForceBoost")
	return gain * (if type(boost) == "number" and boost > 1 then boost else 1) * RebirthConfig.multiplier(owner and (owner:GetAttribute("Rebirths") :: number?) or 0)
end
local CarFactory = require(Shared.CarFactory)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local Sfx = require(script.Parent.Sfx)
local Cinematics = require(script.Parent.Cinematics)

local player = Players.LocalPlayer
local T = TrainingConfig

local TrainingController = {}

------------------------------------------------------------------ corde
local ROPE_SEGMENTS = 50
local ROPE_STEP = 0.75 -- longueur d'un brin (deux couleurs alternées : on voit la corde défiler)
local ROPE_D = 0.32
local ROPE_A = Color3.fromRGB(214, 178, 112)
local ROPE_B = Color3.fromRGB(160, 118, 66)

local fxFolder = Instance.new("Folder")
fxFolder.Name = "TugOfWar"
fxFolder.Parent = Workspace

type Rope = { parts: { BasePart } }

local function newRope(parent: Instance, count: number): Rope
	local parts: { BasePart } = {}
	for i = 1, count do
		local p = Instance.new("Part")
		p.Name = "Rope"
		p.Shape = Enum.PartType.Cylinder
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = true
		p.Material = Enum.Material.Fabric
		p.Color = if i % 2 == 0 then ROPE_A else ROPE_B
		p.Size = Vector3.new(1, ROPE_D, ROPE_D)
		p.Parent = parent
		parts[i] = p
	end
	return { parts = parts }
end

-- Pose la corde le long d'une suite de points, en brins de longueur fixe. anchor : longueur, depuis le
-- premier point, où tombe une limite entre deux brins ; hold : numéro du point
-- tenu par la main, où la corde se plie net.
local function layRope(rope: Rope, points: { Vector3 }, anchor: number, hold: number?)
	local pair = ROPE_STEP * 2
	local from = anchor % pair - pair -- début du premier brin, avant le premier point
	local nextCut = from + ROPE_STEP
	local odd = false
	while nextCut <= 0.02 do
		nextCut += ROPE_STEP
		odd = not odd
	end
	local used, walked, a = 0, 0, points[1]
	local function strand(b: Vector3)
		used += 1
		local part = rope.parts[used]
		local len = (b - a).Magnitude
		if not part or len < 1e-3 then
			return
		end
		local color = if odd then ROPE_A else ROPE_B
		if part.Color ~= color then
			part.Color = color
		end
		part.Transparency = 0
		part.Size = Vector3.new(len + ROPE_D * 0.35, ROPE_D, ROPE_D)
		part.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
	end
	for i = 2, #points do
		local p, q = points[i - 1], points[i]
		local len = (q - p).Magnitude
		while len > 1e-4 and walked + len >= nextCut do
			local cut = p:Lerp(q, (nextCut - walked) / len)
			strand(cut)
			a = cut
			odd = not odd
			nextCut += ROPE_STEP
		end
		walked += len
		if i == hold and (q - a).Magnitude > 0.05 then
			strand(q)
			a = q
		end
	end
	strand(points[#points])
	for i = used + 1, #rope.parts do
		rope.parts[i].Transparency = 1
	end
end

-- Courbe de corde entre a et b avec un creux (corde plus ou moins tendue).
local function sagCurve(a: Vector3, b: Vector3, sag: number, n: number, floorY: number?): { Vector3 }
	local pts: { Vector3 } = {}
	for i = 0, n do
		local u = i / n
		local p = a:Lerp(b, u) - Vector3.new(0, sag * 4 * u * (1 - u), 0)
		if floorY and p.Y < floorY then
			p = Vector3.new(p.X, floorY, p.Z)
		end
		pts[i + 1] = p
	end
	return pts
end

------------------------------------------------------------------ stations (une par base)
type Station = {
	base: Model,
	pivot: CFrame,
	folder: Folder,
	car: Model?,
	carLevel: number,
	carLength: number,
	rope: Rope,
	ropePhase: number, -- décalage des brins à la main qui tire
	ropeIndex: number,
	ropeProgress: number,
	idle: boolean, -- personne ne tire et tout est déjà posé : rien à refaire
	steps: { { BasePart } }?, -- lampes de progression, par traction
	lit: number,
	dust: ParticleEmitter?,
	owner: Player?,
	lastPull: number,
	lastStart: number, -- TrainStart suivi (il change quand on améliore le palier)
}
local stations: { Station } = {}

local function ownerOf(base: Model): Player?
	local id = base:GetAttribute("Owner") :: number?
	if not id or id == 0 then
		return nil
	end
	return Players:GetPlayerByUserId(id)
end

local function levelOf(p: Player?): number
	return if p then (p:GetAttribute("TrainLevel") :: number?) or 1 else 1
end

local function buildCar(st: Station, level: number)
	if st.car then
		st.car:Destroy()
		st.car = nil
	end
	local tier = T.tier(level)
	local ok, car = pcall(CarFactory.build, tier.carId, false, false)
	if not ok or not car then
		return
	end
	car.Name = "TugCar"
	st.carLevel = level
	st.carLength = (car:GetAttribute("Length") :: number?) or 12
	-- poussière sous les roues arrière (côté départ) pendant les tractions
	local root = car.PrimaryPart
	if root then
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, 0.3, st.carLength * 0.3)
		att.Parent = root
		local dust = Instance.new("ParticleEmitter")
		dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
		dust.Color = ColorSequence.new(Color3.fromRGB(196, 190, 176))
		dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
		dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		dust.Lifetime = NumberRange.new(0.5, 0.9)
		dust.Speed = NumberRange.new(1, 3)
		dust.SpreadAngle = Vector2.new(60, 20)
		dust.EmissionDirection = Enum.NormalId.Back
		dust.Rate = 0
		dust.Parent = att
		st.dust = dust
	end
	car.Parent = st.folder
	st.car = car
	st.idle = false
end

local function addStation(base: Instance)
	if not base:IsA("Model") then
		return
	end
	local pivot = base:GetAttribute("Pivot")
	if typeof(pivot) ~= "CFrame" then
		return
	end
	local f = Instance.new("Folder")
	f.Name = base.Name
	f.Parent = fxFolder
	local st: Station = {
		base = base,
		pivot = pivot,
		folder = f,
		car = nil,
		carLevel = 0,
		carLength = 12,
		rope = newRope(f, ROPE_SEGMENTS),
		ropePhase = 0,
		ropeIndex = -1,
		ropeProgress = 0,
		idle = false,
		steps = nil,
		lit = -1,
		dust = nil,
		owner = nil,
		lastPull = 0,
		lastStart = 0,
	}
	table.insert(stations, st)
end

------------------------------------------------------------------ animation du personnage (R15)
local POSE_JOINTS = {
	"Root", "Waist", "Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow",
	"RightWrist", "LeftWrist", "RightHip", "LeftHip", "RightKnee", "LeftKnee", "RightAnkle", "LeftAnkle",
}

-- Articulations R15 : Motor6D, ou AnimationConstraint avec les articulations d'avatar récentes
-- (mêmes noms, même propriété Transform).
type Joint = Motor6D | AnimationConstraint
type Rig = { [string]: Joint }
local rigs: { [Model]: Rig } = {}
local posed: { [Model]: boolean } = {}

local function rigOf(character: Model): Rig?
	local rig = rigs[character]
	if rig then
		return rig
	end
	local found: Rig = {}
	for _, d in character:GetDescendants() do
		if (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and table.find(POSE_JOINTS, d.Name) then
			found[d.Name] = d :: any
		end
	end
	for _, name in POSE_JOINTS do
		if not found[name] and name ~= "Neck" then
			return nil -- avatar R6 ou pas encore complet
		end
	end
	rigs[character] = found
	character.Destroying:Connect(function()
		rigs[character] = nil
		posed[character] = nil
	end)
	return found
end

local A = CFrame.Angles
local V3 = Vector3.new

-- Ce que fait un tireur à cet instant (repère du HumanoidRootPart)
type Pull = {
	effort: number,
	heave: number,
	index: number,
	stroke: number,
	regrip: number,
	resetting: boolean,
	tow: Vector3, -- accroche de la voiture
	floor: number, -- hauteur du sol
}

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function bezier(a: Vector3, b: Vector3, c: Vector3, u: number): Vector3
	return a:Lerp(b, u):Lerp(b:Lerp(c, u), u)
end

-- Position d'une partie du corps d'après sa parente et la rotation de l'articulation
local function child(parent: CFrame, joint: Joint, transform: CFrame): CFrame
	return parent * joint.C0 * transform * joint.C1:Inverse()
end

-- Corps : bassin et torse (repère du HumanoidRootPart). Le torse tourne pour avancer l'épaule qui tire.
type Body = { root: CFrame, waist: CFrame, lower: CFrame, upper: CFrame, side: number, twist: number, lean: number }
local function bodyOf(rig: Rig, p: Pull, t: number): Body
	local side = if p.index % 2 == 0 then 1 else -1 -- +1 : c'est le bras droit qui tire
	local lean = math.rad(10 + 8 * p.effort + (19 + 7 * p.effort) * p.heave) + math.sin(t * 2.2) * 0.015
	local twist = side * 0.55 * math.cos(math.pi * smooth(p.stroke))
	local shake = math.sin(t * 41) * 0.012 * p.heave * p.effort
	local drop = -0.28 - 0.12 * p.effort - 0.2 * p.heave
	local root = CFrame.new(0, drop, 0.12 + 0.34 * p.heave) * A(lean, twist * 0.25, shake)
	local waist = A(-0.12 + 0.06 * p.heave, twist * 0.75, 0)
	local lower = child(CFrame.identity, rig.Root, root)
	return { root = root, waist = waist, lower = lower, upper = child(lower, rig.Waist, waist), side = side, twist = twist, lean = lean }
end

-- Longueurs d'un membre à deux os : épaule-coude et coude-main (ou hanche-genou, genou-cheville), et
-- décalage de côté du premier os (l'épaule s'accroche au bord intérieur du bras, pas à son axe)
local function lengths(first: Joint, second: Joint, last: Joint, toHand: boolean): (number, number, number)
	local bone = second.C0.Position - first.C1.Position
	return math.abs(bone.Y), (last.C0.Position - second.C1.Position).Magnitude + (if toHand then last.C1.Position.Magnitude else 0), bone.X
end

-- Mains : où chacune tient ou va reprendre la corde. near : contre le ventre ; la corde va de là à la voiture.
type Grips = { right: Vector3, left: Vector3, holding: Vector3, near: Vector3, reach: number }
local function gripsOf(rig: Rig, p: Pull, body: Body): Grips
	local u1, u2 = lengths(rig.RightShoulder, rig.RightElbow, rig.RightWrist, true)
	local near = body.upper * (V3(0, -0.42, -0.8) * ((u1 + u2) / 1.56))
	local dir = (p.tow - near).Unit
	local pullArm = if body.side > 0 then "Right" else "Left"
	local freeArm = if body.side > 0 then "Left" else "Right"
	-- point le plus loin de la corde que la main de ce bras atteint
	local function farOn(arm: string): number
		local s = (body.upper * rig[arm .. "Shoulder"].C0).Position
		local l1, l2, off = lengths(rig[arm .. "Shoulder"], rig[arm .. "Elbow"], rig[arm .. "Wrist"], true)
		local m = near - s
		local r = math.sqrt(((l1 + l2) * 0.97) ^ 2 + off * off)
		local mb = m:Dot(dir)
		return math.max(0.3, -mb + math.sqrt(math.max(0, mb * mb - m:Dot(m) + r * r)))
	end
	local holding = near + dir * farOn(pullArm) * (1 - smooth(p.stroke))
	-- l'autre main : lâche la corde, recule vers la hanche, puis passe par-dessus pour reprendre loin devant
	local rest = body.upper * V3(-body.side * 1.15, -0.7, -0.3)
	local far = near + dir * farOn(freeArm)
	local free: Vector3
	if p.resetting then
		-- la corde file : main posée devant l'autre, puis reprise au loin
		local mid = near:Lerp(far, 0.45)
		free = if p.regrip < 0.3 then far:Lerp(mid, smooth(p.regrip / 0.3)) else mid:Lerp(far, smooth((p.regrip - 0.6) / 0.35))
	elseif p.stroke < 1 then
		free = near:Lerp(rest, smooth(p.stroke * 1.4))
	else
		local over = rest:Lerp(far, 0.5) + V3(-body.side * 0.9, 1.15, 0)
		free = bezier(rest, over, far, smooth((p.regrip - 0.08) / 0.77))
	end
	return {
		right = if body.side > 0 then holding else free,
		left = if body.side > 0 then free else holding,
		holding = holding,
		near = near,
		reach = (holding - near).Magnitude,
	}
end

-- Place un membre à deux os pour que son bout tombe sur `target`, l'articulation du milieu vers `pole`.
-- Rend l'orientation du deuxième os.
local function solve(parent: CFrame, first: Joint, second: Joint, l1: number, l2: number, off: number, target: Vector3, pole: Vector3, knee: boolean): CFrame
	local base = parent * first.C0
	local sign = if knee then -1 else 1
	local to = target - base.Position
	-- axe de pliure, penché pour que le plan du membre, décalé de `off`, passe par la cible
	local flat = (pole - to.Unit * pole:Dot(to.Unit)).Unit
	local k = math.clamp(off / to.Magnitude, -0.9, 0.9)
	local axis = to.Unit * k + flat:Cross(to.Unit) * sign * math.sqrt(1 - k * k)
	to -= axis * off
	local d = math.clamp(to.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.998)
	local dir = to.Unit
	local perp = dir:Cross(axis * sign).Unit
	local x = (d * d + l1 * l1 - l2 * l2) / (2 * d)
	local h = math.sqrt(math.max(0, l1 * l1 - x * x))
	local d1 = (dir * x + perp * h) / l1
	local d2 = (dir * (d - x) - perp * h) / l2
	local r1 = CFrame.fromMatrix(Vector3.zero, axis, -d1, axis:Cross(-d1))
	local r2 = CFrame.fromMatrix(Vector3.zero, axis, -d2, axis:Cross(-d2))
	first.Transform = (base.Rotation:Inverse() * r1 * first.C1.Rotation).Rotation
	second.Transform = ((r1 * second.C0.Rotation):Inverse() * r2 * second.C1.Rotation).Rotation
	return r2
end

local function pose(rig: Rig, p: Pull, t: number)
	local body = bodyOf(rig, p, t)
	rig.Root.Transform = body.root
	rig.Waist.Transform = body.waist
	if rig.Neck then
		-- le regard reste sur la voiture ; le menton rentre pendant l'effort
		rig.Neck.Transform = A(-body.lean * 0.75 - 0.05 + 0.1 * p.heave, -body.twist * 0.9, 0)
	end
	local grips = gripsOf(rig, p, body)
	for _, arm in { { name = "Right", side = 1, target = grips.right }, { name = "Left", side = -1, target = grips.left } } do
		local shoulder, elbow, wrist = rig[arm.name .. "Shoulder"], rig[arm.name .. "Elbow"], rig[arm.name .. "Wrist"]
		local l1, l2, off = lengths(shoulder, elbow, wrist, true)
		solve(body.upper, shoulder, elbow, l1, l2, off, arm.target, V3(arm.side * 0.75, -1, 0.35), false)
		wrist.Transform = CFrame.identity
	end
	-- pieds à plat, fixes : le gauche devant contre le cale-pied, le droit derrière
	for _, leg in { { name = "Left", x = -0.55, z = -0.72 }, { name = "Right", x = 0.6, z = 0.42 } } do
		local hip, knee, ankle = rig[leg.name .. "Hip"], rig[leg.name .. "Knee"], rig[leg.name .. "Ankle"]
		local l1, l2, off = lengths(hip, knee, ankle, false)
		local foot = ankle.Part1
		local height = ankle.C1.Position.Y + (if foot then foot.Size.Y / 2 else 0.15)
		local r2 = solve(body.lower, hip, knee, l1, l2, off, V3(leg.x, p.floor + height, leg.z), V3(leg.x * 0.35, 0.15, -1), true)
		ankle.Transform = ((r2 * ankle.C0.Rotation):Inverse() * A(0, -leg.x * 0.5, 0) * ankle.C1.Rotation).Rotation
	end
end

local function clearPose(character: Model)
	local rig = rigs[character]
	if rig then
		for _, m in rig do
			m.Transform = CFrame.identity
		end
	end
	posed[character] = nil
end

-- Mains du personnage (point d'accroche de la corde)
local function handsOf(character: Model): Vector3?
	local r = character:FindFirstChild("RightHand")
	local l = character:FindFirstChild("LeftHand")
	if r and l and r:IsA("BasePart") and l:IsA("BasePart") then
		return (r.Position + l.Position) / 2
	end
	local arm = character:FindFirstChild("Right Arm")
	if arm and arm:IsA("BasePart") then
		return (arm.CFrame * CFrame.new(0, -1, 0)).Position
	end
	return nil
end

-- Les poses sont appliquées après les animations (Stepped), à chaque image.
local activePoses: { [Model]: Pull } = {}
RunService.Stepped:Connect(function(t)
	for character, p in activePoses do
		if not character.Parent then
			activePoses[character] = nil
			continue
		end
		local rig = character.Parent and rigOf(character)
		if rig then
			pose(rig, p, t)
			posed[character] = true
		end
	end
	for character in posed do
		if not activePoses[character] then
			clearPose(character)
		end
	end
end)

------------------------------------------------------------------ mise à jour de chaque station
local function popGain(amount: number, perfect: boolean?)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(if perfect then 260 else 160, 50)
	bb.StudsOffsetWorldSpace = Vector3.new(math.random(-10, 10) / 10, if perfect then 4 else 2.4, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = head
	bb.Parent = fxFolder
	local l = Ui.label({ Size = UDim2.fromScale(1, 1), Text = (if perfect then "PARFAIT ! +" else "+") .. Ui.formatRate(amount) .. " Force", TextColor3 = if perfect then Color3.fromRGB(255, 214, 70) else Color3.fromRGB(140, 255, 150), Parent = bb })
	TweenService:Create(bb, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = bb.StudsOffsetWorldSpace + Vector3.new(0, 2.6, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	task.delay(1.15, function()
		bb:Destroy()
	end)
end

-- Le joueur local reste planté au centre du tapis pendant qu'il tire (la pose en appui pousserait
-- sinon le personnage hors du tapis) ; dès qu'il veut bouger, il est libéré et peut partir.
local held: Model? = nil

-- Au premier coup de corde, la caméra passe en douceur derrière le joueur, face à la voiture (en entrant
-- par le portail elle est de l'autre côté du portique). Une seule fois : ensuite le joueur la tourne.
local framed = false
local function frameCamera(st: Station, root: BasePart)
	local camera = Workspace.CurrentCamera
	if framed or not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	framed = true
	local focus = root.Position + V3(0, 1.5, 0)
	local goal = CFrame.lookAt(focus + st.pivot:VectorToWorldSpace(V3(0, 4.5, 12)), focus)
	local from, t0 = camera.CFrame, os.clock()
	local con: RBXScriptConnection
	local last = goal.LookVector
	con = RunService.RenderStepped:Connect(function()
		local age = os.clock() - t0
		local u = smooth(age / 0.45)
		if camera.CameraType ~= Enum.CameraType.Custom then
			con:Disconnect()
			return
		end
		if u >= 1 then
			-- Sur téléphone, le script de caméra remet parfois d'un coup son ancienne direction juste après :
			-- on la reprend. Un doigt ne tourne pas la caméra de 50° en une image, le joueur garde la main.
			local now = camera.CFrame.LookVector
			local flipped = now:Dot(last) < 0.64
			last = now
			if not flipped then
				if age > 2.5 then
					con:Disconnect()
				end
				return
			end
			last = goal.LookVector
		end
		local look = from.Rotation:Lerp(goal.Rotation, u)
		camera.CFrame = look + (focus - look.LookVector * (goal.Position - focus).Magnitude)
	end)
end

local function holdPlace(st: Station, character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		return
	end
	if humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump then
		if held == character then
			root.Anchored = false
			held = nil
		end
		return
	end
	if held ~= character then
		local pad = st.pivot * CFrame.new(T.PAD)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(pad.Position.X, root.Position.Y, pad.Position.Z) * st.pivot.Rotation
		root.Anchored = true
		held = character
		frameCamera(st, root)
	end
end

local function releasePlace(_character: Model)
	framed = false
	if held then
		local root = held:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.Anchored = false
		end
		held = nil
	end
end

local function lightSteps(st: Station, lit: number)
	local steps = st.steps
	if not steps then
		local static = st.base:FindFirstChild("Static")
		local station = static and static:FindFirstChild("TugStation")
		if not station then
			return
		end
		local found: { { BasePart } } = {}
		for i = 1, T.PULLS do
			found[i] = {}
		end
		for _, d in station:GetChildren() do
			local i = tonumber(string.match(d.Name, "^Step(%d+)$"))
			if i and found[i] and d:IsA("BasePart") then
				table.insert(found[i], d)
			end
		end
		if #found[T.PULLS] < 2 then
			return -- pas encore arrivé (streaming)
		end
		st.steps = found
		steps = found
	end
	st.lit = lit
	for i, pair in steps :: { { BasePart } } do
		for _, lens in pair do
			local on = i <= lit
			lens.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			lens.Color = if on then (lens:GetAttribute("On") :: Color3?) or Color3.new(1, 1, 1) else Color3.fromRGB(70, 74, 90)
		end
	end
end

local function updateStation(st: Station, now: number)
	local owner = ownerOf(st.base)
	st.owner = owner
	local level = levelOf(owner)
	if st.carLevel ~= level or not st.car then
		buildCar(st, level)
	end
	local car = st.car
	if not car then
		return
	end
	local start = owner and owner:GetAttribute("TrainStart") :: number?
	local character = owner and owner.Character
	local hands = character and handsOf(character)
	local cycle: TrainingConfig.Cycle? = nil
	if start and character and hands then
		cycle = TrainingConfig.cycle(now - start)
	end
	local tier = T.tier(level)
	local progress = if cycle then cycle.progress else 0
	local heave = if cycle then cycle.heave else 0
	if not cycle and st.idle then
		return
	end
	local carCf = st.pivot * T.carLocal(progress, st.carLength)
		* CFrame.new(0, 0.04 * heave, 0) * A(0.012 * heave, 0, 0)
	car:PivotTo(carCf)
	if st.dust then
		st.dust.Rate = if cycle and cycle.taut >= 1 and not cycle.resetting then 26 else 0
	end
	-- point d'accroche à l'avant de la voiture (l'avant regarde le joueur)
	local tow = (carCf * CFrame.new(0, 1.15, -st.carLength / 2 + 0.2)).Position
	local floorY = st.pivot.Position.Y + T.LANE_TOP + ROPE_D / 2
	local coil = (st.pivot * CFrame.new(T.PAD + T.COIL + V3(0, 0.75, 0))).Position
	-- lampes de la piste : une paire par traction faite
	local lit = if cycle then math.floor(cycle.progress * T.PULLS + 0.02) else 0
	if lit ~= st.lit then
		lightSteps(st, lit)
	end
	if cycle and character and hands then
		st.idle = false
		if owner == player then
			holdPlace(st, character)
		end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local rig = rigOf(character)
		local grip, near, reach = hands, hands, 0
		if root and rig then
			local p: Pull = {
				effort = tier.effort,
				heave = cycle.heave,
				index = cycle.index,
				stroke = cycle.stroke,
				regrip = cycle.regrip,
				resetting = cycle.resetting,
				tow = root.CFrame:PointToObjectSpace(tow),
				floor = st.pivot.Position.Y + 0.75 - root.Position.Y,
			}
			activePoses[character] = p
			local grips = gripsOf(rig, p, bodyOf(rig, p, time()))
			grip, near, reach = root.CFrame * grips.holding, root.CFrame * grips.near, grips.reach
		end
		-- les brins suivent la main qui tire ; quand la voiture recule, la corde file entre les mains
		if cycle.index ~= st.ropeIndex then
			st.ropeIndex = cycle.index
			st.ropePhase += reach
		end
		if cycle.resetting then
			st.ropePhase -= (st.ropeProgress - cycle.progress) * T.TRAVEL
		end
		st.ropeProgress = cycle.progress
		local dist = (grip - tow).Magnitude
		local sag = (1 - cycle.taut) * math.clamp(dist * 0.07, 0.4, 1.6) + 0.04
		local pts = sagCurve(tow, grip, sag, 14, floorY)
		-- derrière les mains : la corde passe à la hanche et retourne au rouleau
		local side = st.pivot.RightVector
		local hip = near + side * 1.5 - V3(0, 0.5, 0)
		local ground = V3(coil.X, floorY + 0.3, coil.Z) - side * 0.9
		for i = 0, 8 do
			local u = i / 8
			table.insert(pts, bezier(near, hip, ground, u):Lerp(bezier(hip, ground, coil, u), u))
		end
		layRope(st.rope, pts, dist + st.ropePhase, 15)
		-- son et gain affiché à chaque traction du joueur local
		if start ~= st.lastStart then
			st.lastStart = start :: number
			st.lastPull = 0
		end
		if owner == player and cycle.pulls > st.lastPull then
			Sfx.play("pull", 0.8 + 0.1 * math.random())
			popGain(gainOf(player, tier.gain) * (cycle.pulls - st.lastPull))
			st.lastPull = cycle.pulls
		end
	else
		if character then
			activePoses[character] = nil
			if owner == player then
				releasePlace(character)
			end
		end
		st.lastPull = 0
		st.ropeIndex = -1
		-- personne ne tire : la corde est posée au sol, de la voiture jusqu'au rouleau du podium
		local edge = (st.pivot * CFrame.new(T.PAD + V3(3.4, 0, -T.PAD_RADIUS + 0.9))).Position
		local ground = V3(tow.X, floorY, tow.Z) + st.pivot.LookVector * -1.2
		local pts: { Vector3 } = { tow }
		for i = 0, 24 do
			local v = i / 24
			table.insert(pts, ground:Lerp(V3(edge.X, floorY, edge.Z), v) + st.pivot.RightVector * math.sin(v * math.pi * 3) * 0.5)
		end
		table.insert(pts, V3(edge.X, floorY + 0.4, edge.Z))
		table.insert(pts, V3(coil.X, floorY + 0.4, coil.Z) + st.pivot.LookVector * 1.3)
		table.insert(pts, coil)
		layRope(st.rope, pts, 0)
		st.idle = true
	end
end

------------------------------------------------------------------ panneaux des stations
local function boardOf(base: Model): BasePart?
	local static = base:FindFirstChild("Static")
	local station = static and static:FindFirstChild("TugStation")
	local board = station and station:FindFirstChild("TrainBoard")
	return if board and board:IsA("BasePart") then board else nil
end

local function setText(gui: Instance, name: string, text: string)
	local l = gui:FindFirstChild(name)
	if l and l:IsA("TextLabel") then
		l.Text = text
	end
end

local function updateBoard(st: Station)
	local board = boardOf(st.base)
	if not board then
		return
	end
	local owner = st.owner
	local tier = T.tier(levelOf(owner))
	local nextTier = T.tiers[tier.level + 1]
	local force = Ui.formatNumber(owner and (owner:GetAttribute("Force") :: number?) or 0)
	for _, gui in board:GetChildren() do -- une face vers le podium, une vers l'entrée
		if gui:IsA("SurfaceGui") then
			setText(gui, "Level", string.format("Niveau %d · %s", tier.level, tier.name))
			setText(gui, "Gain", string.format("+%s Force par traction", Ui.formatRate(gainOf(owner, tier.gain))))
			setText(gui, "Next", if nextTier then string.format("Suivant : %s (%s)", nextTier.name, Ui.formatMoney(nextTier.cost)) else "Niveau maximum atteint")
			setText(gui, "Owner", if owner then string.format("%s · Force %s", owner.DisplayName, force) else "Base libre")
		end
	end
	local sign = (board.Parent :: Instance):FindFirstChild("ArchSign")
	local arch = sign and sign:FindFirstChild("ArchBack")
	if arch then
		setText(arch, "Force", if owner then "Force " .. force else "")
	end
	local prompt = board:FindFirstChild("UpgradePrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = owner == player and nextTier ~= nil
		if nextTier then
			prompt.ActionText = "Améliorer (" .. Ui.formatMoney(nextTier.cost) .. ")"
		end
	end
end

------------------------------------------------------------------ murs de force
local function updateGates(alley: Instance?)
	local gates = alley and alley:FindFirstChild("ForceGates")
	if not gates then
		return
	end
	local force = (player:GetAttribute("Force") :: number?) or 0
	for _, gate in gates:GetChildren() do
		local need = (gate:GetAttribute("Force") :: number?) or 0
		local open = force >= need
		local wall = gate:FindFirstChild("Wall")
		if wall and wall:IsA("BasePart") then
			wall.CanCollide = not open
			wall.Transparency = if open then 1 else 0.15
		end
		local veil = gate:FindFirstChild("Veil")
		if veil and veil:IsA("BasePart") then
			veil.Transparency = if open then 1 else 0.78
		end
		local glow = gate:FindFirstChild("Glow")
		if glow and glow:IsA("BasePart") then
			glow.Transparency = if open then 1 else 0
		end
		local sign = gate:FindFirstChild("LockSign")
		if sign then
			for _, g in sign:GetChildren() do
				if g:IsA("SurfaceGui") then
					g.Enabled = not open
				end
			end
		end
	end
end

------------------------------------------------------------------ interface d'entraînement
local panel = Ui.panel({ Name = "Training", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(470, 182), BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.08, Visible = false, Parent = UI.gui })
local title = Ui.label({ Size = UDim2.new(1, -230, 0, 26), Position = UDim2.fromOffset(10, 8), Text = "TIR À LA CORDE", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
local forceText = Ui.label({ AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(200, 34), Position = UDim2.new(1, -12, 0, 4), Text = "0", TextColor3 = Color3.fromRGB(140, 255, 150), TextXAlignment = Enum.TextXAlignment.Right, Parent = panel })
local gainText = Ui.label({ Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 38), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(210, 215, 230), TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
local barBack = Ui.new("Frame", { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 64), BackgroundColor3 = Color3.fromRGB(50, 54, 70), Parent = panel }, { Ui.corner(11) })
local barFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GREEN, Parent = barBack }, { Ui.corner(11) })
local barText = Ui.label({ Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(5, 2), Text = "", Font = Ui.BODY, ZIndex = 2, Parent = barBack })
local upgrade = Ui.button({ Size = UDim2.new(1, -20, 0, 44), Position = UDim2.fromOffset(10, 96), Text = "AMÉLIORER", BackgroundColor3 = Color3.fromRGB(255, 160, 40), Parent = panel }, function()
	Sfx.play("click")
	Remotes.Train:FireServer("upgrade")
end)

-- Coup de rein : cliquer (ou toucher l'écran) pendant que la voiture avance multiplie la Force de la traction
local tapText = Ui.label({ Name = "Tap", Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 148), Text = "", Parent = panel })
local panelStroke = panel:FindFirstChildOfClass("UIStroke") :: UIStroke
local STROKE_IDLE = panelStroke.Color
local GOLD = Color3.fromRGB(255, 214, 70)
local TAP_TEXT = (string.gsub(tostring(T.TAP_BONUS), "%.", ","))
local tapped, tapStart, streak, tapShownUntil = 0, 0, 0, 0

local function tap()
	local start = player:GetAttribute("TrainStart") :: number?
	if not start then
		return
	end
	if start ~= tapStart then
		tapStart, tapped = start, 0
	end
	local now = Workspace:GetServerTimeNow()
	local pull, good = T.tap(now - start)
	if pull <= tapped then
		return
	end
	if pull > tapped + 1 then
		streak = 0 -- une traction sans clic
	end
	tapped = pull
	Remotes.Train:FireServer("tap", now)
	tapShownUntil = os.clock() + 0.9
	if good then
		streak += 1
		tapText.Text = if streak > 1 then string.format("PARFAIT ! Force x%s · série de %d", TAP_TEXT, streak) else string.format("PARFAIT ! Force x%s", TAP_TEXT)
		tapText.TextColor3 = GOLD
		popGain(gainOf(player, T.tier(levelOf(player)).gain) * (T.TAP_BONUS - 1), true)
		Sfx.play("click", 1.1 + math.min(streak, 10) * 0.05)
	else
		streak = 0
		tapText.Text = "Raté : clique pendant que la voiture avance"
		tapText.TextColor3 = Color3.fromRGB(255, 150, 130)
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if not processed and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonX) then
		tap()
	end
end)
UserInputService.TouchTap:Connect(function(_positions: { any }, processed: boolean)
	if not processed then
		tap()
	end
end)

RunService.RenderStepped:Connect(function()
	local start = player:GetAttribute("TrainStart") :: number?
	if not panel.Visible or not start then
		return
	end
	local cycle = T.cycle(Workspace:GetServerTimeNow() - start)
	local now = cycle.taut >= 1 and not cycle.resetting
	panelStroke.Color = if now then GOLD else STROKE_IDLE
	if os.clock() > tapShownUntil then
		tapText.Text = if cycle.resetting then "La voiture repart au départ…" elseif now then "MAINTENANT !" else string.format("%s quand la voiture avance : Force x%s", if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Touche l'écran" else "Clique", TAP_TEXT)
		tapText.TextColor3 = if now then GOLD else Color3.fromRGB(210, 215, 230)
	end
end)

local function refreshPanel()
	local force = (player:GetAttribute("Force") :: number?) or 0
	local tier = T.tier(levelOf(player))
	local nextTier = T.tiers[tier.level + 1]
	forceText.Text = "Force " .. Ui.formatNumber(force)
	title.Text = string.format("TIR À LA CORDE · NIVEAU %d", tier.level)
	gainText.Text = string.format("%s : +%s Force par traction", tier.name, Ui.formatRate(gainOf(player, tier.gain)))
	local unlocked = ZoneConfig.unlockedFor(force)
	local nextZone = ZoneConfig.list[unlocked + 1]
	if nextZone then
		local prev = ZoneConfig.list[unlocked].force
		local a = math.clamp((force - prev) / math.max(1, nextZone.force - prev), 0, 1)
		barFill.Size = UDim2.fromScale(a, 1)
		barFill.BackgroundColor3 = nextZone.color
		barText.Text = string.format("Zone %d : %s / %s", nextZone.index, Ui.formatNumber(force), Ui.formatNumber(nextZone.force))
	else
		barFill.Size = UDim2.fromScale(1, 1)
		barFill.BackgroundColor3 = Color3.fromRGB(255, 214, 90)
		barText.Text = "Toutes les zones sont ouvertes !"
	end
	if nextTier then
		local money = (player:GetAttribute("Money") :: number?) or 0
		upgrade.Text = string.format("AMÉLIORER : %s · %s", nextTier.name, Ui.formatMoney(nextTier.cost))
		upgrade.BackgroundColor3 = if money >= nextTier.cost then Color3.fromRGB(80, 200, 100) else Color3.fromRGB(110, 114, 134)
		upgrade.Active = true
	else
		upgrade.Text = "NIVEAU MAXIMUM"
		upgrade.BackgroundColor3 = Color3.fromRGB(110, 114, 134)
		upgrade.Active = false
	end
end

-- Zone ouverte par la Force : grande bannière à ses couleurs (le serveur envoie aussi un message)
local openZones: number? = nil
player:GetAttributeChangedSignal("Force"):Connect(function()
	local n = ZoneConfig.unlockedFor((player:GetAttribute("Force") :: number?) or 0)
	if openZones and n > openZones then
		local zone = ZoneConfig.list[n]
		Cinematics.zoneBanner(zone.index, zone.name .. " débloquée", zone.color)
		Sfx.play("reveal_Epic")
	end
	openZones = n
end)
Workspace:GetAttributeChangedSignal("ServerForceBoost"):Connect(refreshPanel)
for _, attr in { "Force", "TrainLevel", "Money", "Rebirths" } do
	player:GetAttributeChangedSignal(attr):Connect(refreshPanel)
end
player:GetAttributeChangedSignal("TrainStart"):Connect(function()
	local on = player:GetAttribute("TrainStart") ~= nil
	if on and not panel.Visible then
		panel.Visible = true
		refreshPanel()
		local s = Instance.new("UIScale")
		s.Scale = 0.7
		s.Parent = panel
		TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(0.35, function()
			s:Destroy()
		end)
	elseif not on then
		panel.Visible = false
	end
end)
refreshPanel()

------------------------------------------------------------------ démarrage
task.spawn(function()
	while not Workspace:FindFirstChild("Map") do
		Workspace.ChildAdded:Wait()
	end
	local map = Workspace:FindFirstChild("Map") :: Instance
	local bases = map:WaitForChild("PlayerBases")
	for _, b in bases:GetChildren() do
		addStation(b)
	end
	bases.ChildAdded:Connect(addStation)
	local alley = map:FindFirstChild("MainAlley")

	RunService.RenderStepped:Connect(function()
		local now = Workspace:GetServerTimeNow()
		for _, st in stations do
			updateStation(st, now)
		end
	end)
	-- panneaux et murs : deux fois par seconde suffit (ils peuvent arriver tard avec le streaming)
	while true do
		alley = alley or map:FindFirstChild("MainAlley")
		updateGates(alley)
		for _, st in stations do
			updateBoard(st)
		end
		task.wait(0.5)
	end
end)

return TrainingController
