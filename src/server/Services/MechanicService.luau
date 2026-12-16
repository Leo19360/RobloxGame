--!strict
-- Le mécano : un PNJ à l'entrée de la plateforme de lancer qui vend les crochets. Il remplace la tuile
-- « Crochets » du menu. Son ProximityPrompt « HookShopPrompt » ouvre la boutique côté client
-- (ShopController) ; l'achat reste décidé par le serveur (HookShopService).

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Env = require(script.Parent.Env)

local MechanicService = {}

local C = Color3.fromRGB
local V = Vector3.new

local SPOT = V(-24.5, 0, -71) -- au coin de la plateforme de lancer, sur le trottoir de gauche de la route qui vient de la place
local LOOK_AT = V(-24.5, 0, -30) -- face à la ville : les joueurs qui arrivent le voient de face
local IDLE_ANIM = "rbxassetid://507766388" -- attente R15 par défaut de Roblox

local SKIN = C(234, 184, 146)
local OVERALLS = C(40, 80, 160)
local SHIRT = C(235, 235, 235)
local CAP = C(255, 140, 40)

-- Hauteur du sol sous un point (le décor de la ville n'est pas toujours à y = 0)
local function groundY(p: Vector3, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(p + V(0, 6, 0), V(0, -40, 0), params)
	return if hit then hit.Position.Y else 0
end

-- Le constructeur de corps renvoie parfois des AnimationConstraint : avec la racine ancrée, les membres
-- tombent côté client. Des Motor6D aux mêmes attaches tiennent le corps et jouent l'animation.
local function toMotors(rig: Model)
	for _, joint in rig:GetDescendants() do
		if joint:IsA("AnimationConstraint") then
			local a0, a1 = joint.Attachment0, joint.Attachment1
			if a0 and a1 and a0.Parent and a1.Parent then
				local m = Instance.new("Motor6D")
				m.Name = joint.Name
				m.Part0 = a0.Parent :: BasePart
				m.Part1 = a1.Parent :: BasePart
				m.C0 = a0.CFrame
				m.C1 = a1.CFrame
				m.Parent = a1.Parent
			end
			joint:Destroy()
		end
	end
end

local function weldTo(part: BasePart, to: BasePart)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = part
	w.Parent = part
end

local function buildRig(): Model?
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = SKIN
	desc.LeftArmColor = SKIN
	desc.RightArmColor = SKIN
	desc.TorsoColor = OVERALLS
	desc.LeftLegColor = OVERALLS
	desc.RightLegColor = OVERALLS
	desc.HeightScale = 1.05
	desc.WidthScale = 1.1
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not rig then
		warn("[Mécano] corps impossible à créer : " .. tostring(rig))
		return nil
	end
	return rig :: Model
end

-- Casquette, bavette de salopette, clé à molette et chiffon : ce qui fait « mécano » de loin
local function dress(rig: Model)
	local head = rig:FindFirstChild("Head") :: BasePart?
	local torso = rig:FindFirstChild("UpperTorso") :: BasePart?
	local hand = rig:FindFirstChild("RightHand") :: BasePart?
	local lowerTorso = rig:FindFirstChild("LowerTorso") :: BasePart?
	if head then
		local cap = Env.part(rig, V(0.5, 1.3, 1.3), head.CFrame * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), CAP, Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
		cap.Name = "Cap"
		weldTo(cap, head)
		local brim = Env.part(rig, V(1.1, 0.12, 0.8), head.CFrame * CFrame.new(0, 0.38, -0.75), CAP, Enum.Material.SmoothPlastic)
		brim.Name = "CapBrim"
		weldTo(brim, head)
	end
	if torso then
		-- t-shirt blanc sur les épaules, bretelles et poche de salopette devant
		local collar = Env.part(rig, V(torso.Size.X + 0.02, 0.5, torso.Size.Z + 0.02), torso.CFrame * CFrame.new(0, torso.Size.Y / 2 - 0.25, 0), SHIRT, Enum.Material.Fabric)
		weldTo(collar, torso)
		for _, x in { -0.45, 0.45 } do
			local strap = Env.part(rig, V(0.28, torso.Size.Y * 0.6, 0.05), torso.CFrame * CFrame.new(x, torso.Size.Y * 0.18, -torso.Size.Z / 2 - 0.02), C(30, 60, 125), Enum.Material.Fabric)
			weldTo(strap, torso)
			local button = Env.part(rig, V(0.16, 0.16, 0.06), torso.CFrame * CFrame.new(x, torso.Size.Y * 0.4, -torso.Size.Z / 2 - 0.06), C(255, 210, 70), Enum.Material.Metal)
			weldTo(button, torso)
		end
		local pocket = Env.part(rig, V(0.8, 0.55, 0.05), torso.CFrame * CFrame.new(0, -0.15, -torso.Size.Z / 2 - 0.02), C(30, 60, 125), Enum.Material.Fabric)
		weldTo(pocket, torso)
	end
	if lowerTorso then
		local rag = Env.part(rig, V(0.35, 0.7, 0.1), lowerTorso.CFrame * CFrame.new(0.75, -0.3, -0.1), C(220, 60, 50), Enum.Material.Fabric)
		weldTo(rag, lowerTorso)
	end
	if hand then
		local grey = C(175, 180, 190)
		local wrench = Env.model(rig, "Wrench")
		local base = hand.CFrame * CFrame.new(0, -0.6, -0.2)
		local shaft = Env.part(wrench, V(0.22, 1.6, 0.12), base, grey, Enum.Material.Metal)
		weldTo(shaft, hand)
		for _, x in { -0.2, 0.2 } do
			local jaw = Env.part(wrench, V(0.14, 0.4, 0.12), base * CFrame.new(x, -0.9, 0), grey, Enum.Material.Metal)
			weldTo(jaw, hand)
		end
	end
end

-- Établi avec trois crochets accrochés, et l'enseigne au-dessus
local function stand(parent: Instance, cf: CFrame)
	local bench = Env.model(parent, "MechanicBench")
	local wood = C(150, 95, 55)
	local metal = C(70, 75, 90)
	local top = cf * CFrame.new(5, 0, 0)
	Env.part(bench, V(6, 0.5, 2.6), top * CFrame.new(0, 3, 0), wood, Enum.Material.WoodPlanks)
	for _, x in { -2.6, 2.6 } do
		for _, z in { -1, 1 } do
			Env.part(bench, V(0.4, 3, 0.4), top * CFrame.new(x, 1.5, z), metal, Enum.Material.Metal)
		end
	end
	Env.deco(bench, V(1.6, 0.9, 1), top * CFrame.new(-1.6, 3.7, 0.2), C(220, 50, 45), Enum.Material.Metal) -- caisse à outils
	Env.deco(bench, V(1.7, 0.15, 1.1), top * CFrame.new(-1.6, 4.2, 0.2), C(180, 35, 35), Enum.Material.Metal)
	-- panneau perforé derrière l'établi, avec des crochets
	local board = Env.part(bench, V(6.4, 4, 0.3), top * CFrame.new(0, 5.6, 1.4), C(200, 170, 120), Enum.Material.Wood)
	local colors = { C(200, 200, 210), C(255, 196, 60), C(120, 220, 255) }
	for i, x in { -2, 0, 2 } do
		local col = colors[i]
		Env.deco(bench, V(0.25, 1.4, 0.25), board.CFrame * CFrame.new(x, 0.3, -0.3), col, Enum.Material.Metal)
		Env.deco(bench, V(0.25, 0.25, 0.8), board.CFrame * CFrame.new(x, -0.4, -0.6), col, Enum.Material.Metal)
		Env.deco(bench, V(0.25, 0.6, 0.25), board.CFrame * CFrame.new(x, -0.15, -0.95), col, Enum.Material.Metal)
	end
	-- enseigne
	local sign = Env.part(bench, V(7, 1.6, 0.3), top * CFrame.new(0, 8.6, 1.4), C(255, 140, 40), Enum.Material.SmoothPlastic)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(700, 160)
	g.LightInfluence = 0
	g.Parent = sign
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "🔧 MÉCANO · CROCHETS"
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.Color = C(60, 30, 10)
	s.Parent = t
	t.Parent = g
	for _, x in { -3.3, 3.3 } do
		Env.part(bench, V(0.3, 1.6, 0.3), top * CFrame.new(x, 7.4, 1.4), metal, Enum.Material.Metal)
	end
end

function MechanicService.init(alley: Instance)
	task.spawn(function()
		local launch = alley:FindFirstChild("LaunchZone") or alley
		local folder = Instance.new("Model")
		folder.Name = "Mechanic"
		folder.Parent = launch
		local y = groundY(SPOT, { folder })
		local base = CFrame.lookAt(V(SPOT.X, y, SPOT.Z), V(LOOK_AT.X, y, LOOK_AT.Z))
		stand(folder, base)

		local rig = buildRig()
		if not rig then
			return
		end
		rig.Name = "Mecano"
		toMotors(rig)
		local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
		local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.BreakJointsOnDeath = false
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		root.Anchored = true
		rig:PivotTo(base * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
		dress(rig)
		rig.Parent = folder

		-- nom au-dessus de la tête
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromOffset(220, 60)
		tag.StudsOffset = V(0, 3.4, 0)
		tag.MaxDistance = 90
		tag.AlwaysOnTop = false
		tag.Adornee = rig:FindFirstChild("Head") :: BasePart
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Size = UDim2.fromScale(1, 0.6)
		name.Text = "Mécano"
		name.TextScaled = true
		name.Font = Enum.Font.FredokaOne
		name.TextColor3 = C(255, 170, 60)
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Parent = name
		name.Parent = tag
		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.fromScale(0, 0.6)
		sub.Size = UDim2.fromScale(1, 0.4)
		sub.Text = "Vend des crochets"
		sub.TextScaled = true
		sub.Font = Enum.Font.GothamBold
		sub.TextColor3 = Color3.new(1, 1, 1)
		local st2 = Instance.new("UIStroke")
		st2.Thickness = 2
		st2.Parent = sub
		sub.Parent = tag
		tag.Parent = rig

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "HookShopPrompt"
		prompt.ActionText = "Acheter des crochets"
		prompt.ObjectText = "Mécano"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = root

		-- attente en boucle (animation Roblox par défaut, jouée par le serveur : tout le monde la voit)
		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
		local anim = Instance.new("Animation")
		anim.AnimationId = IDLE_ANIM
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(anim)
		end)
		if ok and track then
			track.Looped = true
			track:Play()
		end
	end)
end

return MechanicService
