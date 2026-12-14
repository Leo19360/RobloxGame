--!strict
-- Lancer du crochet (entrée du joueur) et effets du crochet de tous les joueurs.
-- Entrée : maintenir LANCER (ou la touche E, ou le clic dans le monde) dans la zone de lancer,
-- relâcher au bon moment : la jauge choisit la distance, donc la zone. Le serveur recalcule tout.
-- Effets (HookFx) : crochet et câble (Beam entre deux Attachments), voiture tractée par le treuil.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local GameConfig = require(Shared.Config.GameConfig)
local WorldLayout = require(Shared.WorldLayout)
local CarFactory = require(Shared.CarFactory)
local Remotes = require(Shared.Remotes)

local UI = require(script.Parent.UIController)
local Sfx = require(script.Parent.Sfx)
local CameraController = require(script.Parent.CameraController)

local player = Players.LocalPlayer

local HookController = {}

local charging = false
local chargeStart = 0
local busy = false
local revealOpen = false

local function root(): BasePart?
	local character = player.Character
	local r = character and character:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function inLaunchZone(): boolean
	local r = root()
	return r ~= nil and WorldLayout.inLaunchZone(r.Position)
end

local function distanceFor(g: number): number
	local range = GameConfig.rangeFor(nil)
	return GameConfig.MIN_RANGE + g * (range - GameConfig.MIN_RANGE)
end

------------------------------------------------------------------ entrée
local function startCharge()
	if charging or busy or revealOpen or not inLaunchZone() then
		return
	end
	charging = true
	chargeStart = os.clock()
	Remotes.Launch:FireServer("start")
	Sfx.play("click")
end

local function release()
	if not charging then
		return
	end
	charging = false
	busy = true
	UI.setGauge(false)
	Remotes.Launch:FireServer("release")
	Sfx.play("throw")
	CameraController.kick()
	task.delay(2, function()
		if busy and not HookController.phase then
			busy = false
		end
	end)
end

UI.launchButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		startCharge()
	end
end)
UI.launchButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		release()
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.UserInputType == Enum.UserInputType.MouseButton1 then
		startCharge()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.E or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		release()
	end
end)

------------------------------------------------------------------ étapes du crochet du joueur
HookController.phase = nil :: string?

Remotes.Hook.OnClientEvent:Connect(function(event)
	HookController.phase = event.phase
	if event.phase == "flying" then
		busy = true
		local zone = ZoneConfig.list[event.zone]
		UI.setZone(string.format("Crochet → %s (%d m)", zone.name, event.distance), zone.color)
	elseif event.phase == "pulling" then
		local rarity = RarityConfig.byId[event.rarity]
		UI.showProgress("Le treuil ramène la voiture", event.duration, event.startedAt, rarity and rarity.color)
		CameraController.shake(0.25)
	elseif event.phase == "reveal" then
		UI.hideProgress()
		revealOpen = true
		UI.showReveal(event.result)
	elseif event.phase == "closed" then
		revealOpen = false
		busy = false
		HookController.phase = nil
		UI.hideReveal()
	elseif event.phase == "missed" or event.phase == "cancel" then
		busy = false
		HookController.phase = nil
		UI.hideProgress()
	end
end)

------------------------------------------------------------------ boucle d'affichage
local function locationText(r: BasePart): (string, Color3?)
	local p = r.Position
	if WorldLayout.inLaunchZone(p) then
		return "Zone de lancer", Color3.fromRGB(255, 196, 60)
	end
	if math.abs(p.X) <= WorldLayout.ALLEY_HALF and p.Z < WorldLayout.LAUNCH_Z then
		local zone = ZoneConfig.atDistance(WorldLayout.distanceOf(p.Z))
		if zone then
			return zone.name, zone.color
		end
	end
	if math.abs(p.X) <= WorldLayout.HUB_SIZE / 2 and math.abs(p.Z) <= WorldLayout.HUB_SIZE / 2 then
		return "Île d'accueil", nil
	end
	if (p - WorldLayout.TRAINING_CENTER).Magnitude < WorldLayout.TRAINING_SIZE * 0.75 then
		return "Zone d'entraînement", Color3.fromRGB(90, 160, 255)
	end
	local base = player:GetAttribute("BaseIndex") :: number?
	if base and (p - WorldLayout.baseCFrame(base).Position).Magnitude < WorldLayout.BASE_SIZE * 0.7 then
		return "Ta base", Color3.fromRGB(90, 200, 110)
	end
	return "", nil
end

RunService.RenderStepped:Connect(function()
	local r = root()
	local inZone = r ~= nil and WorldLayout.inLaunchZone(r.Position)
	UI.launchButton.Visible = inZone and not revealOpen
	if charging then
		if not inZone then
			charging = false
			UI.setGauge(false)
			return
		end
		local g = WorldLayout.gauge(os.clock() - chargeStart)
		UI.setGauge(true, g)
		local zone = ZoneConfig.atDistance(distanceFor(g)) or ZoneConfig.list[1]
		UI.setZone(string.format("Visée : %s", zone.name), zone.color)
		UI.setHint("Relâche pour lancer !")
		return
	end
	if busy or revealOpen then
		UI.setHint(if revealOpen then "Garde-la pour ta base ou vends-la" else "")
		return
	end
	if r then
		local text, color = locationText(r)
		UI.setZone(text, color)
	end
	if inZone then
		UI.setHint(if UserInputService.TouchEnabled then "Maintiens LANCER, relâche au bon moment" else "Maintiens LANCER (ou E / clic), relâche au bon moment")
	else
		UI.setHint("")
	end
end)

------------------------------------------------------------------ effets visibles par tous
type Visual = { hook: Model, a0: Attachment, beam: Beam, car: Model?, conn: RBXScriptConnection? }
local visuals: { [number]: Visual } = {}
local fxFolder = Instance.new("Folder")
fxFolder.Name = "HookVisuals"
fxFolder.Parent = Workspace

local function clear(owner: number)
	local v = visuals[owner]
	if not v then
		return
	end
	visuals[owner] = nil
	if v.conn then
		v.conn:Disconnect()
	end
	v.hook:Destroy()
	v.a0:Destroy()
	if v.car then
		v.car:Destroy()
	end
end

local function makeHook(): (Model, Attachment)
	local model = Instance.new("Model")
	model.Name = "Hook"
	local function piece(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Material = Enum.Material.Metal
		p.Color = color
		p.Size = size
		p.CFrame = cf
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		return p
	end
	local core = piece(Vector3.new(1.4, 1.4, 1.4), CFrame.new(), Color3.fromRGB(255, 196, 40), Enum.PartType.Ball)
	model.PrimaryPart = core
	piece(Vector3.new(0.5, 1.6, 0.5), CFrame.new(0, 1.1, 0), Color3.fromRGB(70, 70, 80))
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		piece(Vector3.new(0.35, 1.4, 0.35), CFrame.Angles(0, a, 0) * CFrame.new(0, -0.8, 0.6) * CFrame.Angles(math.rad(35), 0, 0), Color3.fromRGB(90, 90, 100))
		piece(Vector3.new(0.35, 0.35, 0.8), CFrame.Angles(0, a, 0) * CFrame.new(0, -1.4, 0.9), Color3.fromRGB(90, 90, 100))
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 210, 120)
	light.Range = 10
	light.Parent = core
	local att = Instance.new("Attachment")
	att.Name = "CableEnd"
	att.Position = Vector3.new(0, 1.8, 0)
	att.Parent = core
	model.Parent = fxFolder
	return model, att
end

local function cableStart(owner: number): Attachment?
	local p = Players:GetPlayerByUserId(owner)
	local character = p and p.Character
	if not character then
		return nil
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or character:FindFirstChild("HumanoidRootPart")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "WinchCable"
	a.Parent = hand
	return a
end

local function startVisual(owner: number): Visual?
	local existing = visuals[owner]
	if existing then
		return existing
	end
	local a0 = cableStart(owner)
	if not a0 then
		return nil
	end
	local hook, a1 = makeHook()
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = 0.28
	beam.Width1 = 0.28
	beam.Segments = 24
	beam.FaceCamera = true
	beam.LightInfluence = 1
	beam.Color = ColorSequence.new(Color3.fromRGB(60, 52, 44))
	beam.Parent = hook.PrimaryPart
	local v: Visual = { hook = hook, a0 = a0, beam = beam, car = nil, conn = nil }
	visuals[owner] = v
	return v
end

local function ease(a: number): number
	return if a < 0.5 then 2 * a * a else 1 - (-2 * a + 2) ^ 2 / 2
end

Remotes.HookFx.OnClientEvent:Connect(function(event)
	local owner = event.owner :: number
	if event.phase == "throw" then
		clear(owner)
		local v = startVisual(owner)
		if not v then
			return
		end
		local from, to = event.from :: Vector3, event.to :: Vector3
		local arc = 8 + (to - from).Magnitude * 0.05
		v.conn = RunService.RenderStepped:Connect(function()
			local a = math.clamp((Workspace:GetServerTimeNow() - event.startedAt) / event.duration, 0, 1)
			local pos = from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * arc, 0)
			v.hook:PivotTo(CFrame.lookAt(pos, to) * CFrame.Angles(math.rad(-90), 0, 0))
			-- Le câble se tend en fin de course
			v.beam.CurveSize0 = (1 - a) * 3
		end)
	elseif event.phase == "pull" then
		local v = visuals[owner] or startVisual(owner)
		if not v then
			return
		end
		if v.conn then
			v.conn:Disconnect()
		end
		Sfx.play("hook")
		local car = CarFactory.build(event.carId, false, true)
		car.Parent = fxFolder
		v.car = car
		local length = (car:GetAttribute("Length") :: number?) or 10
		local from, to = event.from :: CFrame, event.to :: CFrame
		local lastClick = 0
		v.beam.CurveSize0 = 0
		v.conn = RunService.RenderStepped:Connect(function()
			local a = math.clamp((Workspace:GetServerTimeNow() - event.startedAt) / event.duration, 0, 1)
			local e = ease(a)
			local pos = from.Position:Lerp(to.Position, e)
			local yaw = from.Rotation:Lerp(CFrame.lookAt(Vector3.zero, Vector3.new(to.LookVector.X, 0, to.LookVector.Z)), math.clamp((a - 0.75) * 4, 0, 1))
			local bounce = math.abs(math.sin(a * 30)) * 0.25 * (1 - a)
			local cf = CFrame.new(pos + Vector3.new(0, bounce, 0)) * yaw
			car:PivotTo(cf)
			v.hook:PivotTo(cf * CFrame.new(0, 2.4, -length / 2 - 0.3))
			if os.clock() - lastClick > 0.18 and a < 1 then
				lastClick = os.clock()
				if owner == player.UserId then
					Sfx.play("pull")
				end
			end
		end)
	elseif event.phase == "done" or event.phase == "cancel" then
		clear(owner)
	end
end)

Players.PlayerRemoving:Connect(function(p)
	clear(p.UserId)
end)

return HookController
