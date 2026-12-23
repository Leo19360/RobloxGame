--!strict
-- Mise en scène du lancer du crochet (côté client, purement visuel ; le serveur décide de tout).
--   1. Le joueur entre sur la plateforme : petite cinématique, la dépanneuse arrive en marche arrière
--      et se gare à côté de lui (bandes noires, caméra basse qui la suit). Elle disparaît quand il sort ;
--      chaque joueur ne voit que la sienne.
--   2. Le crochet descend de la grue jusqu'à sa main : il le tient, la barre de puissance apparaît.
--   3. Il clique : le serveur envoie "windup".
--   4. Le joueur fait tourner le crochet au-dessus de sa tête puis le lance (vu par tous ; caméra
--      en orbite pour le lanceur). Le vol est ensuite géré par HookController.
-- Les courbes viennent de Blender (blender/throwmotion.py -> Config/ThrowMotion).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Motion = require(Shared.Config.ThrowMotion)
local GameConfig = require(Shared.Config.GameConfig)
local HookConfig = require(Shared.Config.HookConfig)
local Remotes = require(Shared.Remotes)

local UI = require(script.Parent.UIController)
local Sfx = require(script.Parent.Sfx)
local CameraController = require(script.Parent.CameraController)
local HookArt = require(script.Parent.HookArt)
local HookRope = require(script.Parent.HookRope)
local State = require(script.Parent.State)

local player = Players.LocalPlayer

local ThrowScene = {}

local ARRIVE_TIME = 2.4 -- durée de "arrive" dans Blender (72 images à 30 i/s)
local GRAB_TIME = 1.0 -- durée de "grab" (30 images)
local TRUCK_SCALE = 1.4 -- échelle de la dépanneuse posée par WorldBuilder
local PARK_SIDE = 16 -- la dépanneuse se gare à droite du joueur...
local PARK_BACK = 2 -- ...grue juste derrière lui
local ARRIVE_FROM = 70 -- elle arrive de la place, en marche arrière
local REPLAY_AFTER = 90 -- la grande cinématique ne revient qu'après ce délai
local ROPE = 5.5 -- longueur de corde du moulinet (studs, × canal radius)
local HOOK_SCALE = 1.8 -- le crochet du moulinet est grossi pour être lisible à l'écran
local HELD_SCALE = 1.15 -- le crochet tenu en main (il ne doit pas toucher le sol)
local HOOK_LEN = 3.49 -- longueur du crochet à l'échelle 1 (de l'oeil à la pointe)

local rad = math.rad
local TAU = math.pi * 2

------------------------------------------------------------------ courbes
local function curve(values: { number }, u: number): number
	local n = #values
	local x = math.clamp(u, 0, 1) * (n - 1)
	local i = math.floor(x)
	if i >= n - 1 then
		return values[n]
	end
	local f = x - i
	return values[i + 1] + (values[i + 2] - values[i + 1]) * f
end

-- Studio seulement : Workspace.ThrowTestU fige les séquences à cet instant (0..1) pour les captures
local IS_STUDIO = RunService:IsStudio()
local function testU(u: number): number
	if IS_STUDIO then
		local v = Workspace:GetAttribute("ThrowTestU")
		if type(v) == "number" then
			return v
		end
	end
	return u
end

local function ease(a: number): number
	return a * a * (3 - 2 * a)
end

------------------------------------------------------------------ objets locaux
local folder = Instance.new("Folder")
folder.Name = "ThrowScene"
folder.Parent = Workspace

local function anchorAttachment(name: string): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = Workspace.Terrain
	return a
end

local function rope(a0: Attachment, a1: Attachment, width: number, color: Color3): Beam
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = width
	b.Width1 = width
	b.Segments = 24
	b.FaceCamera = true
	b.LightInfluence = 1
	b.Color = ColorSequence.new(color)
	b.Enabled = false
	b.Parent = Workspace.Terrain
	return b
end

-- Bandes noires du mode cinéma
local bars = Instance.new("ScreenGui")
bars.Name = "CinemaBars"
bars.ScreenInsets = Enum.ScreenInsets.None -- encoches comprises (voir Cinematics)
bars.DisplayOrder = 50
bars.ResetOnSpawn = false
bars.Parent = player:WaitForChild("PlayerGui")
local function bar(top: boolean): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0, if top then 0 else 1)
	f.Position = UDim2.fromScale(0, if top then 0 else 1)
	f.Size = UDim2.fromScale(1, 0)
	f.Parent = bars
	return f
end
local barTop, barBottom = bar(true), bar(false)
local barsOn = false
local function setBars(on: boolean)
	if barsOn == on then
		return
	end
	barsOn = on
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, f in { barTop, barBottom } do
		TweenService:Create(f, info, { Size = UDim2.fromScale(1, if on then 0.11 else 0) }):Play()
	end
end

------------------------------------------------------------------ la dépanneuse
type Truck = {
	model: Model,
	home: CFrame,
	parts: { BasePart },
	rest: { CFrame }, -- relatif au pivot
	collide: { boolean },
	wheels: { [number]: boolean },
	tip: Vector3, -- bout de la grue, relatif au pivot
	cf: CFrame, -- pivot actuel (sans tangage)
}
local truck: Truck? = nil

local function loadTruck(): Truck?
	if truck then
		return truck
	end
	local map = Workspace:FindFirstChild("Map")
	local alley = map and map:FindFirstChild("MainAlley")
	local zone = alley and alley:FindFirstChild("LaunchZone")
	local model = zone and zone:FindFirstChild("TowTruck")
	if not model or not model:IsA("Model") then
		return nil
	end
	local home = model:GetPivot()
	local t: Truck = { model = model, home = home, parts = {}, rest = {}, collide = {}, wheels = {}, tip = Vector3.new(0, 18.6, 21.7), cf = home }
	local cable: BasePart? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(t.parts, d)
			table.insert(t.rest, home:ToObjectSpace(d.CFrame))
			table.insert(t.collide, d.CanCollide)
			local s = d.Size / TRUCK_SCALE
			if d:GetAttribute("Wheel") then
				t.wheels[#t.parts] = true
			elseif d:IsA("Part") and d.Shape == Enum.PartType.Cylinder and s.Y > 1.7 and s.Y < 3.5 and math.abs(home:ToObjectSpace(d.CFrame).Y - 1.7 * TRUCK_SCALE) < 0.5 then
				t.wheels[#t.parts] = true
			end
			-- Le câble de la grue : fin et long, il pend sous le bout de la flèche
			if s.X < 0.3 and s.Z < 0.3 and s.Y > 4 and s.Y < 5 then
				cable = d
			end
		end
	end
	local kitTip = model:GetAttribute("CraneTip")
	if typeof(kitTip) == "Vector3" then
		-- Dépanneuse Blender : le bout de la flèche est donné, et elle n'a pas de crochet décoratif
		t.tip = kitTip - Vector3.new(0, 0.8, 0)
		truck = t
		return t
	elseif cable then
		local c = home:ToObjectSpace(cable.CFrame)
		t.tip = c.Position + Vector3.new(0, cable.Size.Y / 2, 0)
	end
	-- Le crochet décoratif de la grue est caché : c'est le joueur qui le tient
	for i, p in t.parts do
		local r = t.rest[i].Position
		if math.abs(r.X) < 1.5 and math.abs(r.Z - t.tip.Z) < 2.5 and r.Y < t.tip.Y + 0.1 and r.Y > t.tip.Y - 12 then
			p:SetAttribute("HiddenByThrowScene", true)
		end
	end
	truck = t
	return t
end

local wheelSpin = 0
local function poseTruck(t: Truck, cf: CFrame, pitch: number, roll: number)
	t.cf = cf
	local body = cf * CFrame.new(0, 3, 0) * CFrame.Angles(rad(pitch), 0, rad(roll)) * CFrame.new(0, -3, 0)
	local cfs = table.create(#t.parts)
	for i, r in t.rest do
		if t.wheels[i] then
			cfs[i] = cf * r * CFrame.Angles(wheelSpin, 0, 0)
		else
			cfs[i] = body * r
		end
	end
	Workspace:BulkMoveTo(t.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Chaque joueur ne voit que SA dépanneuse : celle de la map est cachée chez lui tant qu'il n'est
-- pas sur la plateforme (les autres joueurs ne la voient jamais garée à côté de lui).
local function setTruckVisible(t: Truck, on: boolean)
	for _, p in t.parts do
		p.LocalTransparencyModifier = if on and not p:GetAttribute("HiddenByThrowScene") then 0 else 1
		p.CanCollide = false
		p.CastShadow = on
	end
end

local function tipWorld(t: Truck): Vector3
	return (t.cf * CFrame.new(t.tip)).Position
end

local function parkFor(pos: Vector3, t: Truck): CFrame
	-- Même orientation qu'à sa place : cabine vers la place (+Z), grue au-dessus de la route (-Z)
	local rot = t.home.Rotation
	return CFrame.new(pos.X + PARK_SIDE, t.home.Y, pos.Z + PARK_BACK + t.tip.Z) * rot
end

------------------------------------------------------------------ pose du personnage
-- Écrit chaque pas physique (PreSimulation) : épaule et coude droits, taille.
type Pose = { sh: CFrame, el: CFrame, waist: CFrame? }
local poses: { [Model]: () -> Pose? } = {}

local function joint(character: Model, part: string, name: string): any
	local p = character:FindFirstChild(part)
	return p and p:FindFirstChild(name)
end

local function clearPose(character: Model)
	poses[character] = nil
	for _, j in { joint(character, "RightUpperArm", "RightShoulder"), joint(character, "RightLowerArm", "RightElbow"), joint(character, "UpperTorso", "Waist") } do
		if j then
			pcall(function()
				j.Transform = CFrame.identity
			end)
		end
	end
end

RunService.PreSimulation:Connect(function()
	for character, fn in poses do
		if not character.Parent then
			poses[character] = nil
			continue
		end
		local pose = fn()
		if not pose then
			clearPose(character)
			continue
		end
		local sh = joint(character, "RightUpperArm", "RightShoulder")
		local el = joint(character, "RightLowerArm", "RightElbow")
		local waist = joint(character, "UpperTorso", "Waist")
		pcall(function()
			if sh then
				sh.Transform = pose.sh
			end
			if el then
				el.Transform = pose.el
			end
			if waist and pose.waist then
				waist.Transform = pose.waist
			end
		end)
	end
end)

local function gripOf(character: Model): CFrame?
	local hand = character:FindFirstChild("RightHand")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local att = hand:FindFirstChild("RightGripAttachment")
	if att and att:IsA("Attachment") then
		return att.WorldCFrame
	end
	return hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, 0)
end

------------------------------------------------------------------ crochet
local function equippedHook(): string
	local data = State.data
	return (data and data.hook) or HookConfig.DEFAULT
end

local function buildHook(hookId: string, scale: number?): Model
	local m = HookArt.build(hookId)
	m:ScaleTo(scale or HOOK_SCALE)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	m.Parent = folder
	return m
end

-- Crochet pendu (oeil en haut) placé à pos, corde vers dir (unitaire, du centre vers le crochet)
local function hookAt(m: Model, pos: Vector3, dir: Vector3)
	if dir.Magnitude < 0.01 then
		dir = Vector3.new(0, -1, 0)
	end
	local up = if math.abs(dir.Y) > 0.98 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
	m:PivotTo(CFrame.lookAt(pos, pos + dir, up) * CFrame.Angles(rad(90), 0, 0))
end

-- Direction du crochet tenu : il pend sous la main si la place le permet ; sinon le joueur le tient
-- dressé, pointe en l'air, comme une ancre (il ne touche jamais le sol).
local function heldDir(grip: Vector3, sway: number): Vector3
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local down = Vector3.new(sway, -1, 0).Unit
	if not root or not hum then
		return down
	end
	local ground = root.Position.Y - hum.HipHeight - root.Size.Y / 2
	if grip.Y - ground - 0.35 >= HOOK_LEN * HELD_SCALE then
		return down
	end
	local out = (root.CFrame.LookVector * 0.35 + root.CFrame.RightVector * 0.45)
	return (Vector3.new(sway * 0.5, 1, 0) + out).Unit
end

local function addTrail(m: Model, color: Color3): Trail?
	local host = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	if not host then
		return nil
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.7, 0)
	a0.Parent = host
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.7, 0)
	a1.Parent = host
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.28
	tr.LightEmission = 0.8
	tr.FaceCamera = true
	tr.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	tr.Transparency = NumberSequence.new(0.25, 1)
	tr.WidthScale = NumberSequence.new(1, 0.2)
	tr.Parent = host
	return tr
end

------------------------------------------------------------------ état du joueur local
-- away | arriving | grabbing | ready | windup | thrown
local stage = "away"
local stageT = 0
local truckState = "hidden" -- hidden | driving | parked
local driveFrom: CFrame = CFrame.identity
local driveTo: CFrame = CFrame.identity
local lastCinematic = -math.huge

local held: Model? = nil
local tipAtt = anchorAttachment("ThrowCraneTip")
local hookAtt = anchorAttachment("ThrowHookTop")
local handAtt = anchorAttachment("ThrowHand")
local craneEndAtt = anchorAttachment("ThrowCraneEnd")
local craneRope = rope(tipAtt, craneEndAtt, 0.3, Color3.fromRGB(40, 36, 34))
local swingRope = rope(handAtt, hookAtt, 0.32, Color3.fromRGB(70, 60, 50))
-- Les traits ne sont plus dessinés : de vraies chaînes suivent leurs deux bouts
HookRope.follow(craneRope, 34)
HookRope.follow(swingRope, 12)

local function myCharacter(): (Model?, BasePart?, Humanoid?)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if c and root and root:IsA("BasePart") and hum and hum.Health > 0 then
		return c, root, hum
	end
	return nil, nil, nil
end

local cinematic = false -- la caméra est à nous (déclaré tôt : camera() le lit)
local function camera(): Camera
	local cam = Workspace.CurrentCamera
	if cinematic and cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	return cam
end

local function takeCamera()
	if not cinematic then
		cinematic = true
		camera().CameraType = Enum.CameraType.Scriptable
		UI.setCinematic(true)
		setBars(true)
	end
end

local function giveCamera()
	if cinematic then
		cinematic = false
		local cam = camera()
		cam.CameraType = Enum.CameraType.Custom
		local _, _, hum = myCharacter()
		if hum then
			cam.CameraSubject = hum
		end
		cam.FieldOfView = 70
		UI.setCinematic(false)
	end
	setBars(false)
end

local function dropHeld()
	if held then
		held:Destroy()
		held = nil
	end
	craneRope.Enabled = false
	swingRope.Enabled = false
	local c = player.Character
	if c then
		clearPose(c)
	end
end

local frozen: { walk: number, jump: number, auto: boolean }? = nil
local function freeze(on: boolean)
	local _, root, hum = myCharacter()
	if on and hum and root and not frozen then
		frozen = { walk = hum.WalkSpeed, jump = hum.JumpHeight, auto = hum.AutoRotate }
		hum.WalkSpeed = 0
		hum.JumpHeight = 0
		hum.AutoRotate = false
		-- Face à la route (le crochet part vers -Z)
		root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(0, 0, -1))
	elseif not on and frozen then
		if hum then
			hum.WalkSpeed = frozen.walk
			hum.JumpHeight = frozen.jump
			hum.AutoRotate = frozen.auto
		end
		frozen = nil
	end
end

local function setStage(s: string)
	stage = s
	stageT = os.clock()
	if s == "grabbing" then
		Sfx.play("grab")
	end
end

-- Pose quand le joueur tient le crochet (bras un peu levé)
local function readyPose(): Pose
	local t = os.clock()
	return { sh = CFrame.Angles(rad(62 + math.sin(t * 2) * 3), 0, rad(10)), el = CFrame.Angles(rad(58), 0, 0), waist = nil }
end

local function startArrival(withCamera: boolean)
	local t = loadTruck()
	local _, root = myCharacter()
	if not t or not root then
		setStage("ready")
		return
	end
	local target = parkFor(root.Position, t)
	if truckState == "parked" and (t.cf.Position - target.Position).Magnitude < 12 then
		-- Déjà garée ici : on passe directement au crochet
		setStage("grabbing")
		if held then
			held:Destroy()
		end
		held = buildHook(equippedHook(), HELD_SCALE)
		return
	end
	driveFrom = if truckState == "hidden" then target * CFrame.new(0, 0, -ARRIVE_FROM) else t.cf
	driveTo = target
	truckState = "driving"
	setTruckVisible(t, true)
	setStage("arriving")
	if withCamera then
		lastCinematic = os.clock()
		takeCamera()
	end
end

local function finishArrival()
	local t = truck
	if t and (truckState == "driving") then
		poseTruck(t, driveTo, 0, 0)
		truckState = "parked"
	end
	if not held then
		held = buildHook(equippedHook(), HELD_SCALE)
	end
	giveCamera()
	setStage("ready")
end

------------------------------------------------------------------ boucle
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	-- La map est construite par le serveur : dès qu'elle est là, la dépanneuse est cachée chez nous
	if not truck then
		local loaded = loadTruck()
		if loaded then
			setTruckVisible(loaded, false)
		end
	end
	local t = truck
	-- Dépanneuse
	if t and truckState == "driving" then
		local u = (now - stageT) / ARRIVE_TIME
		if stage == "arriving" then
			u = testU(u)
		end
		local m = Motion.arrive
		local p = curve(m.p, u)
		local before = t.cf.Position
		local cf = driveFrom:Lerp(driveTo, p)
		wheelSpin += (cf.Position - before).Magnitude / (2.38) * (if p < 1 then 1 else -1)
		poseTruck(t, cf, curve(m.pitch, u) * 2.6, curve(m.roll, u) * 1.2)
		if u >= 1 then
			truckState = "parked"
			Sfx.play("brake")
		end
	end
	Sfx.sustain("truck", truckState == "driving")
	if t and truckState ~= "hidden" then
		tipAtt.Position = tipWorld(t)
	end

	local character, root = myCharacter()
	if not character or not root then
		return
	end
	local grip = gripOf(character)
	-- Caméra de l'arrivée
	if stage == "arriving" then
		local u = testU((now - stageT) / ARRIVE_TIME)
		if cinematic and t then
			local c = curve(Motion.arrive.cam, u)
			local base = CFrame.lookAt(root.Position, root.Position + Vector3.new(0, 0, -1))
			-- Plan bas au ras de la route, qui suit la dépanneuse puis se relève vers le joueur
			local pos = (base * CFrame.new(-17 + c * 5, 2.2 + c * 3.5, -12 + c * 2)).Position
			local look = (t.cf * CFrame.new(0, 7, 0)).Position:Lerp(root.Position + Vector3.new(4, 5, 0), ease(math.clamp((c - 0.55) / 0.45, 0, 1)))
			camera().CFrame = CFrame.lookAt(pos, look)
			camera().FieldOfView = 62 - c * 6
		end
		if u >= 1 then
			setStage("grabbing")
			if held then
				held:Destroy()
			end
			held = buildHook(equippedHook(), HELD_SCALE)
		end
	end
	if stage == "grabbing" and held and t and grip then
		local u = testU((now - stageT) / GRAB_TIME)
		local g = Motion.grab
		local d = curve(g.d, u)
		local tip = tipWorld(t)
		local pos = tip:Lerp(grip.Position, d) + Vector3.new(curve(g.sway, u) * 1.2, 0, 0)
		hookAt(held, pos, heldDir(pos, 0))
		craneEndAtt.Position = pos
		craneRope.Enabled = true
		local arm = curve(g.arm, u)
		poses[character] = function()
			return { sh = CFrame.Angles(rad(arm * 70), 0, rad(10)), el = CFrame.Angles(rad(20 + arm * 15), 0, 0), waist = nil }
		end
		if cinematic then
			local base = CFrame.lookAt(root.Position, root.Position + Vector3.new(0, 0, -1))
			local pos2 = (base * CFrame.new(-6, 4.5, 8)).Position
			local look = grip.Position:Lerp(tip, 0.35)
			camera().CFrame = camera().CFrame:Lerp(CFrame.lookAt(pos2, look), math.min(1, dt * 6))
		end
		if u >= 1 then
			finishArrival()
		end
	elseif stage == "ready" and held and grip then
		local sway = math.sin(now * 2.2) * 0.12
		hookAt(held, grip.Position, heldDir(grip.Position, sway))
		craneEndAtt.Position = grip.Position + Vector3.new(0, 0.2, 0)
		craneRope.Enabled = t ~= nil
		poses[character] = readyPose
	end
end)

------------------------------------------------------------------ moulinet (tous les joueurs)
type Swing = { owner: number, character: Model, hook: Model, trail: Trail?, startedAt: number, duration: number, mine: boolean, conn: RBXScriptConnection? }
local swings: { [number]: Swing } = {}

local function endSwing(owner: number)
	local s = swings[owner]
	if not s then
		return
	end
	swings[owner] = nil
	if s.conn then
		s.conn:Disconnect()
	end
	s.hook:Destroy()
	clearPose(s.character)
	if s.mine then
		swingRope.Enabled = false
	end
end

local function windupPose(u: number, spin: number): Pose
	local w = Motion.windup
	local arm = curve(w.arm, u)
	local twist = curve(w.twist, u)
	local lean = curve(w.lean, u)
	-- Petit cercle de l'épaule qui accompagne la rotation du crochet
	local circle = math.min(1, arm)
	return {
		sh = CFrame.Angles(rad(arm * 165 + math.sin(spin) * 8 * circle), rad(math.cos(spin) * 10 * circle), rad(14 * circle)),
		el = CFrame.Angles(rad(15 + math.sin(spin + 1) * 12 * circle), 0, 0),
		waist = CFrame.Angles(rad(-lean * 14), rad(-twist * 38), 0),
	}
end

local function startSwing(owner: number, startedAt: number, duration: number)
	endSwing(owner)
	local p = Players:GetPlayerByUserId(owner)
	local character = p and p.Character
	if not character then
		return
	end
	local mine = owner == player.UserId
	local hookId = equippedHook()
	if not mine then
		hookId = (p and p:GetAttribute("Hook") :: string?) or HookConfig.DEFAULT
	end
	local hook = buildHook(hookId)
	local hookDef = HookConfig.byId[hookId] or HookConfig.byId[HookConfig.DEFAULT]
	local s: Swing = { owner = owner, character = character, hook = hook, trail = addTrail(hook, hookDef.color), startedAt = startedAt, duration = duration, mine = mine, conn = nil }
	swings[owner] = s
	local u = 0
	local spin = 0
	local turns = 0
	poses[character] = function()
		return windupPose(u, spin)
	end
	s.conn = RunService.RenderStepped:Connect(function()
		u = math.clamp(testU((Workspace:GetServerTimeNow() - startedAt) / duration), 0, 1)
		local w = Motion.windup
		spin = curve(w.spin, u) * TAU
		-- un souffle par tour, de plus en plus aigu
		if mine and math.floor(spin / TAU) > turns then
			turns = math.floor(spin / TAU)
			Sfx.play("spin", 0.8 + u * 0.5)
		end
		local grip = gripOf(character)
		local root = character:FindFirstChild("HumanoidRootPart")
		if not grip or not root or not root:IsA("BasePart") then
			return
		end
		local lift = curve(w.lift, u)
		local r = ROPE * curve(w.radius, u)
		local basis = root.CFrame.Rotation * CFrame.Angles(rad(-14), 0, 0)
		local around = basis * Vector3.new(math.cos(spin), 0, math.sin(spin))
		local dir = (Vector3.new(0, -1, 0) * (1 - lift) + around * lift)
		dir = if dir.Magnitude > 0.01 then dir.Unit else around
		local center = grip.Position + Vector3.new(0, 0.6 * lift, 0)
		local pos = center + dir * math.max(0.6, r)
		hookAt(hook, pos, dir)
		if mine then
			handAtt.Position = grip.Position
			hookAtt.Position = pos
			swingRope.Enabled = true
			-- Caméra : orbite de face (bas) vers derrière l'épaule, léger zoom
			local c = curve(w.cam, u)
			local base = CFrame.lookAt(root.Position, root.Position + Vector3.new(0, 0, -1))
			-- côté gauche : la dépanneuse est garée à droite
			local yaw = rad(-168) + (rad(-24) - rad(-168)) * c
			local dist = 13 - c * 4
			local offset = CFrame.Angles(0, yaw, 0) * Vector3.new(0, 1.2 + c * 3.8, dist)
			local camPos = (base * CFrame.new(offset)).Position
			-- On regarde le crochet qui tourne au-dessus de la tête, puis la route au moment du lâcher
			local turn = ease(math.clamp((c - 0.72) / 0.28, 0, 1))
			local look = (base * CFrame.new(0, 4.6, 0)).Position:Lerp((base * CFrame.new(0, 4, -40)).Position, turn)
			local cam = camera()
			cam.CFrame = if u < 0.05 then CFrame.lookAt(camPos, look) else cam.CFrame:Lerp(CFrame.lookAt(camPos, look), 0.35)
			cam.FieldOfView = 66 - c * 10
		end
		if u >= 1 then
			-- Lâcher : le vol (HookController) prend le relais
			if mine then
				Sfx.play("throw")
				CameraController.kick()
				camera().FieldOfView = 70
			end
			endSwing(owner)
		end
	end)
end

------------------------------------------------------------------ API pour HookController
-- Appelé à chaque image : le joueur peut-il viser (sur la plateforme, rien en cours) ?
function ThrowScene.update(canAim: boolean, phase: string)
	Sfx.sustain("wind", phase == "flying")
	if canAim and phase == "idle" then
		if stage == "away" or stage == "thrown" then
			local first = truckState == "hidden" and os.clock() - lastCinematic > REPLAY_AFTER
			startArrival(first)
		end
	elseif not canAim and phase == "idle" then
		if stage ~= "away" then
			if stage == "arriving" or stage == "grabbing" then
				finishArrival()
			end
			dropHeld()
			giveCamera()
			setStage("away")
		end
		-- Hors de la plateforme : la dépanneuse disparaît
		if truckState ~= "hidden" and truck then
			setTruckVisible(truck, false)
			truckState = "hidden"
		end
	end
end

function ThrowScene.isCinematic(): boolean
	return cinematic
end

function ThrowScene.isReady(): boolean
	return stage == "ready"
end

-- Clic pendant la cinématique : on la passe
function ThrowScene.skip()
	if stage == "arriving" or stage == "grabbing" then
		finishArrival()
	end
end

-- Le serveur a accepté le clic : prise d'élan
function ThrowScene.windup(startedAt: number, duration: number)
	if held then
		held:Destroy()
		held = nil
	end
	craneRope.Enabled = truck ~= nil
	setStage("windup")
	freeze(true)
	takeCamera()
	startSwing(player.UserId, startedAt, duration)
end

-- Le crochet est parti (vol) : on rend les commandes peu après
function ThrowScene.flying()
	endSwing(player.UserId)
	setStage("thrown")
	cinematic = false -- HookController a pris la caméra
	setBars(false)
	task.delay(0.6, function()
		freeze(false)
	end)
end

-- Fin du lancer ou annulation
function ThrowScene.closed()
	endSwing(player.UserId)
	freeze(false)
	if stage == "windup" then
		giveCamera()
	end
	craneRope.Enabled = false
	setStage("thrown")
end

-- Pendant le vol, le câble de la grue suit la main du joueur
RunService.Heartbeat:Connect(function()
	if stage == "thrown" or stage == "windup" then
		local c = player.Character
		local grip = c and gripOf(c)
		if grip and truck and craneRope.Enabled then
			craneEndAtt.Position = grip.Position
		end
	end
end)

------------------------------------------------------------------ moulinet des autres joueurs
Remotes.HookFx.OnClientEvent:Connect(function(event)
	local owner = event.owner :: number
	if owner == player.UserId then
		if event.phase == "cancel" then
			endSwing(owner)
		end
		return
	end
	if event.phase == "windup" then
		startSwing(owner, event.startedAt, event.duration)
	elseif event.phase == "throw" or event.phase == "cancel" then
		endSwing(owner)
	end
end)

Players.PlayerRemoving:Connect(function(p)
	endSwing(p.UserId)
end)

player.CharacterAdded:Connect(function()
	endSwing(player.UserId)
	dropHeld()
	frozen = nil
	cinematic = false
	setBars(false)
	setStage("away")
end)

ThrowScene.WINDUP = GameConfig.WINDUP

return ThrowScene
