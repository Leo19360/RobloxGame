--!strict
-- Lancer du crochet : entrée du joueur, caméra qui suit le crochet, impact et révélation.
-- Entrée : sur la plateforme de lancer, la jauge de puissance monte et descend en continu ;
-- un clic (ou E, ou le bouton LANCER sur mobile) envoie l'instant du clic. Le serveur décide de
-- tout (distance, zone, voiture) ; ce script ne fait qu'afficher.
-- Effets visibles par tous (HookFx) : crochet et câble, explosion à l'impact, voiture qui sort
-- du cratère dans un rayon de lumière.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZoneConfig = require(Shared.Config.ZoneConfig)
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local GameConfig = require(Shared.Config.GameConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local WorldLayout = require(Shared.WorldLayout)
local Ambience = require(Shared.Config.Ambience)
local CarFactory = require(Shared.CarFactory)
local Remotes = require(Shared.Remotes)
local ThrowMotion = require(Shared.Config.ThrowMotion)
local ShowMotion = require(Shared.Config.ShowMotion)
local ShowKit = require(Shared.ShowKit)
local HookConfig = require(Shared.Config.HookConfig)

local UI = require(script.Parent.UIController)
local Sfx = require(script.Parent.Sfx)
local CameraController = require(script.Parent.CameraController)
local ThrowScene = require(script.Parent.ThrowScene)
local HookRope = require(script.Parent.HookRope)
local RevealFx = require(script.Parent.RevealFx)
local Cinematics = require(script.Parent.Cinematics)
local CaptureReel = require(script.Parent.CaptureReel)
local HookArt = require(script.Parent.HookArt)
local State = require(script.Parent.State)

local curve = ShowKit.curve
local FLIGHT = ShowMotion.flight
local SLAM = ShowMotion.slam
local SLAM_TIME = 1.2 -- durée (s) des courbes d'impact
local BASE_FOV = 70

local SUPER_LUCK = EconomyConfig.PERKS.SUPER_LUCK
local luckText: string? = nil -- chance du lancer en cours (jauge), affichée pendant le vol et la révélation

local player = Players.LocalPlayer

local HookController = {}

-- idle | windup | flying | impact | reveal | card
local phase = "idle"
local lastClick = 0

local function root(): BasePart?
	local character = player.Character
	local r = character and character:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function inLaunchZone(): boolean
	local r = root()
	return r ~= nil and WorldLayout.inLaunchZone(r.Position)
end


-- Trajectoire du crochet : même calcul pour le crochet, la caméra et le serveur (WorldLayout)
local hookPosition = WorldLayout.hookArc

-- Sons du décrochage pour le lanceur : plus aigus et plus riches selon la qualité
local function playBoostSound(quality: string, boosted: boolean)
	Sfx.play("boost_" .. quality)
	if quality == "perfect" then
		Sfx.play("boost_perfect_ping")
	end
	if boosted then
		Sfx.play("boost_whoosh")
	end
end

------------------------------------------------------------------ entrée
-- Vol en cours : le premier clic pendant le vol est le Décrochage (un seul par vol).
type FlightInfo = { startedAt: number, duration: number, released: boolean }
local flightInfo: FlightInfo? = nil

local function release()
	local f = flightInfo
	if not f or f.released then
		return
	end
	f.released = true
	Remotes.Launch:FireServer("release", Workspace:GetServerTimeNow())
	Sfx.play("release")
	UI.setRelease((Workspace:GetServerTimeNow() - f.startedAt) / f.duration)
end

local function click()
	if phase == "flying" then
		release()
		return
	end
	if phase ~= "idle" or UI.raceWatching or not inLaunchZone() or player:GetAttribute("AutoLaunch") == true then
		return
	end
	-- Cinématique d'arrivée en cours : le clic la passe
	if not ThrowScene.isReady() then
		ThrowScene.skip()
		return
	end
	if os.clock() - lastClick < GameConfig.COOLDOWN then
		return
	end
	lastClick = os.clock()
	Remotes.Launch:FireServer("click", Workspace:GetServerTimeNow())
end

-- Passe la cinématique d'une voiture déjà obtenue (nil quand il n'y a rien à passer)
local skipReveal: (() -> ())? = nil
UI.skipButton.Activated:Connect(function()
	if skipReveal then
		skipReveal()
	end
end)

UI.launchButton.Activated:Connect(click)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if skipReveal and (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonB) then
		skipReveal()
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.UserInputType == Enum.UserInputType.MouseButton1 then
		click()
	end
end)

------------------------------------------------------------------ caméra cinématique
type Shot = { kind: string, from: Vector3?, to: Vector3?, duration: number?, startedAt: number?, at: Vector3?, angle: number, cine: boolean?, angle0: number?, zone: number?, prev: Vector3?, color: Color3?, boosted: boolean?, kickAt: number?, born: number? }
local shot: Shot? = nil
local stopReveal: (() -> ())? = nil
local revealTicket = 0

local function startShot(s: Shot)
	shot = s
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	UI.setCinematic(true)
end

local function endShot()
	shot = nil
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
	if math.abs(camera.FieldOfView - BASE_FOV) > 0.5 then
		TweenService:Create(camera, TweenInfo.new(0.2), { FieldOfView = BASE_FOV }):Play()
	end
	UI.setCinematic(false)
end

local camRay = RaycastParams.new()
camRay.FilterType = Enum.RaycastFilterType.Exclude

RunService:BindToRenderStep("HookCinematic", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local s = shot
	if not s or s.kind == "reel" then
		return -- la roulette de capture tient la caméra elle-même
	end
	local camera = Workspace.CurrentCamera
	local target: CFrame
	if s.kind == "flight" and s.from and s.to and s.duration and s.startedAt then
		-- Vol du crochet, cadré par les courbes Blender ShowMotion.flight : la caméra part du flanc, collée
		-- au crochet, passe derrière en reculant, puis plonge sur la voiture visée.
		local a = math.clamp((Workspace:GetServerTimeNow() - s.startedAt) / s.duration, 0, 1)
		-- après un décrochage, la trajectoire repart de 0 : on reprend les courbes derrière le crochet
		local ca = if s.boosted then 0.27 + 0.73 * a else a
		local p = hookPosition(s.from, s.to, a)
		local ahead = hookPosition(s.from, s.to, math.min(1, a + 0.05))
		local dir = ahead - p
		dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, -1)
		local flat = Vector3.new(dir.X, 0, dir.Z)
		flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
		local right = flat:Cross(Vector3.yAxis)
		local side = curve(FLIGHT.side, ca) * math.pi * 2
		local dist = 9 + 19 * curve(FLIGHT.dist, ca)
		local height = 1.5 + 8.5 * curve(FLIGHT.height, ca)
		local offset = (right * math.sin(side) - flat * math.cos(side)) * dist + Vector3.new(0, height, 0)
		-- un mur entre le crochet et la caméra (ruelle du départ) : on la rapproche
		local ignore: { Instance } = {}
		for _, inst in { Workspace:FindFirstChild("HookVisuals"), Workspace:FindFirstChild("ThrowScene"), player.Character } do
			table.insert(ignore, inst)
		end
		camRay.FilterDescendantsInstances = ignore
		local hit = Workspace:Raycast(p, offset, camRay)
		if hit then
			offset *= math.max(0.25, (hit.Position - p).Magnitude / offset.Magnitude - 0.08)
		end
		local pos = p + offset
		pos = Vector3.new(pos.X, math.max(pos.Y, math.min(s.from.Y, s.to.Y) + 2), pos.Z)
		local look = (p + dir * 12):Lerp(s.to + Vector3.new(0, 2, 0), curve(FLIGHT.aim, ca))
		target = CFrame.lookAt(pos, look) * CFrame.Angles(0, 0, math.rad(curve(FLIGHT.tilt, ca) * 7))
		local d = math.max(0, WorldLayout.distanceOf(p.Z))
		local zone = ZoneConfig.atDistance(d)
		UI.setFlight(d, zone and zone.index)
		-- Lignes de vitesse selon la vitesse réelle du crochet ; bannière à l'entrée d'une nouvelle zone
		if s.prev and dt > 0 then
			local v = (p - s.prev).Magnitude / dt
			Cinematics.setSpeed(math.clamp(0.25 + v / 160, 0.25, 1), s.color)
		end
		s.prev = p
		if zone and zone.index ~= s.zone then
			Cinematics.zoneBanner(zone.index, zone.name, zone.color)
			s.zone = zone.index
		end
		camera.CFrame = camera.CFrame:Lerp(target, math.min(1, dt * 10))
		-- champ : s'ouvre avec la vitesse, se resserre sur la cible ; coup de zoom à chaque décrochage
		local kick = if s.kickAt then 7 * math.exp(-(os.clock() - s.kickAt) * 4) else 0
		camera.FieldOfView = BASE_FOV + 13 * curve(FLIGHT.fov, ca) + kick
		return
	end
	local at = s.at or Vector3.zero
	-- Révélation des grandes raretés (Épique+) : contre-plongée sous la silhouette qui monte, puis passe
	-- rapprochée qui tourne autour d'elle ; à la révélation, on rejoint l'orbite normale.
	if s.kind == "reveal" and s.cine and s.startedAt and s.duration and s.angle0 then
		local t = Workspace:GetServerTimeNow() - s.startedAt
		local a = t / s.duration
		local focus = at + Vector3.new(0, 2.5, 0)
		local split = 0.45 * s.duration * 0.35
		local pos: Vector3
		if a < 0.45 then
			local ang = s.angle0 + t * 0.35
			pos = at + Vector3.new(math.sin(ang) * 15, 0.8, math.cos(ang) * 15)
		elseif a < 1 then
			local u = (a - 0.45) / 0.55
			local ang = s.angle0 + split + u * 1.6
			local r = 14 - 5.5 * u
			pos = at + Vector3.new(math.sin(ang) * r, 1.2 + 3 * u, math.cos(ang) * r)
		else
			s.cine = false
			s.angle = s.angle0 + split + 1.6
			pos = camera.CFrame.Position
		end
		if s.cine then
			camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(pos, focus), math.min(1, dt * 5))
			return
		end
	end
	local speed = if s.kind == "impact" then 0.5 else 0.25
	local radius = if s.kind == "impact" then 26 else 28
	local height = if s.kind == "impact" then 10 else 9
	local fov = BASE_FOV
	if s.kind == "impact" and s.born then
		-- coup de caméra à l'impact (courbe Blender slam.punch) : on fonce sur la voiture, puis on recule
		local punch = curve(SLAM.punch, (os.clock() - s.born) / SLAM_TIME)
		radius -= 8 * punch
		height -= 3 * punch
		fov += 9 * punch
	end
	camera.FieldOfView += (fov - camera.FieldOfView) * math.min(1, dt * 12)
	s.angle += dt * speed
	-- Pendant la révélation on vise sous la voiture : elle reste au-dessus de la carte
	local aim = if s.kind == "reveal" then at + Vector3.new(0, -2, 0) else at + Vector3.new(0, 4, 0)
	target = CFrame.lookAt(at + Vector3.new(math.sin(s.angle) * radius, height, math.cos(s.angle) * radius), aim)
	camera.CFrame = camera.CFrame:Lerp(target, math.min(1, dt * 4))
end)

------------------------------------------------------------------ étapes du lancer du joueur
Remotes.Hook.OnClientEvent:Connect(function(event)
	if event.phase == "windup" then
		phase = "windup"
		ThrowScene.windup(event.startedAt, event.duration)
		if typeof(event.tier) == "number" and typeof(event.luck) == "number" then
			Cinematics.throwCard(event.tier, event.luck * (if event.super then SUPER_LUCK else 1), event.startedAt, event.duration)
		end
	elseif event.phase == "flying" then
		phase = "flying"
		ThrowScene.flying()
		UI.hideCard()
		if typeof(event.tier) == "number" and typeof(event.luck) == "number" then
			luckText = string.format("CHANCE x%.1f  (palier %d/%d%s)", event.luck * (if event.super then SUPER_LUCK else 1), event.tier, GameConfig.LUCK_GAUGE.TIERS, if event.super then " · SUPER LANCER" else "")
		end
		UI.showFlight(true)
		UI.setFlight(0, nil)
		local tier = if typeof(event.tier) == "number" then event.tier else 0
		local rank = Cinematics.rankOf(tier)
		Cinematics.cancelThrow()
		Cinematics.impactFrame(rank.color, tier / GameConfig.LUCK_GAUGE.TIERS)
		startShot({ kind = "flight", from = event.from, to = event.to, duration = event.duration, startedAt = event.startedAt, angle = 0, color = rank.color })
		if event.canRelease then
			flightInfo = { startedAt = event.startedAt, duration = event.duration, released = false }
			UI.showRelease(event.duration, UserInputService.TouchEnabled)
		else
			flightInfo = nil
			UI.hideRelease()
		end
	elseif event.phase == "boost" then
		UI.releaseResult(event.quality, event.capped)
		playBoostSound(event.quality, event.to ~= nil)
		local s = shot
		if event.to and s and s.kind == "flight" then
			-- Le crochet repart plus loin : la caméra suit la nouvelle trajectoire
			s.from, s.to, s.duration, s.startedAt = event.from, event.to, event.duration, event.startedAt
			s.boosted = true
			s.kickAt = os.clock()
		end
	elseif event.phase == "reveal" then
		phase = "reveal"
		flightInfo = nil
		UI.hideRelease()
		UI.showFlight(false)
		UI.hideCard()
		local at = event.at :: Vector3
		local result = event.result
		Cinematics.setSpeed(0)
		-- Roulette de capture sur le plateau de studio : le lanceur quitte le cratère des yeux, les
		-- autres joueurs voient toujours la voiture sortir du sol (revealFx)
		startShot({ kind = "reel", at = at, angle = 0 })
		if stopReveal then
			stopReveal()
		end
		stopReveal = CaptureReel.play(result, event.startedAt, event.suspense, event.scene)
		local wait = math.max(0, event.suspense + CaptureReel.presentTime(result, event.scene) - (Workspace:GetServerTimeNow() - event.startedAt))
		revealTicket += 1
		local ticket = revealTicket
		local function showCard()
			if phase == "reveal" and revealTicket == ticket then -- une relance a pu ouvrir une autre roulette
				phase = "card"
				skipReveal = nil
				UI.showCard(result, event.tokens)
			end
		end
		task.delay(wait, showCard)
		-- déjà obtenue : la cinématique peut être passée ; une nouvelle voiture garde toute sa mise en scène
		skipReveal = if result.isNew
			then nil
			else function()
				if CaptureReel.skip() then
					skipReveal = nil
					Sfx.play("click")
					Remotes.Decide:FireServer("skip") -- lancer auto : le choix automatique avance d'autant
					task.delay(CaptureReel.SKIP_TIME, showCard)
				end
			end
	elseif event.phase == "closed" or event.phase == "cancel" then
		phase = "idle"
		skipReveal = nil
		ThrowScene.closed()
		Cinematics.setSpeed(0)
		Cinematics.cancelThrow()
		local wasReel = stopReveal ~= nil and CaptureReel.active()
		if stopReveal then
			stopReveal()
			stopReveal = nil
		end
		flightInfo = nil
		UI.hideRelease()
		UI.hideSuspense()
		UI.hideCard()
		UI.showFlight(false)
		if wasReel then
			-- on rend la caméra sous le volet de sortie de la roulette
			task.delay(0.26, function()
				if phase == "idle" then
					endShot()
				end
			end)
		else
			endShot()
		end
	end
end)

------------------------------------------------------------------ boucle d'affichage
local function locationText(r: BasePart): (string, Color3?)
	local p = r.Position
	if WorldLayout.inLaunchZone(p) then
		return "Plateforme de lancer", Color3.fromRGB(255, 196, 60)
	end
	local base = player:GetAttribute("BaseIndex") :: number?
	if base and (p - WorldLayout.baseCFrame(base).Position).Magnitude < WorldLayout.BASE_SIZE * 0.6 then
		return "Ta base", Color3.fromRGB(90, 200, 110)
	end
	-- sur la route : le nom de la zone où l'on marche
	local zone = if p.Z < WorldLayout.ALLEY_START_Z then Ambience.alleyZoneAt(p.Z) else nil
	if zone then
		return string.format("Zone %d · %s", zone.index, zone.name), zone.color
	end
	local area = Ambience.areaAt(p)
	if area.id == "sky" then
		return "", nil
	end
	return area.label, area.color
end

RunService.RenderStepped:Connect(function()
	local r = root()
	local inZone = r ~= nil and WorldLayout.inLaunchZone(r.Position)
	local auto = player:GetAttribute("AutoLaunch") == true
	ThrowScene.update(inZone and not auto, phase)
	local ready = inZone and phase == "idle" and (auto or ThrowScene.isReady()) and not UI.raceWatching
	local f = flightInfo
	if f and not f.released and phase == "flying" then
		local a = (Workspace:GetServerTimeNow() - f.startedAt) / f.duration
		UI.setRelease(a)
		if a > 1 then
			-- Fin du premier vol sans clic : décrochage raté
			f.released = true
			UI.releaseResult("miss")
			playBoostSound("miss", false)
		end
	end
	local scene = ThrowScene.isCinematic()
	UI.autoButton.Visible = (inZone or auto) and not scene and not CaptureReel.active() and not UI.raceWatching
	local armed = player:GetAttribute("SuperArmed") == true
	UI.superButton.Visible = UI.autoButton.Visible and (UI.superLeft > 0 or armed)
	UI.skipButton.Visible = skipReveal ~= nil and phase == "reveal" and CaptureReel.ready()
	local canRelease = f ~= nil and not f.released and phase == "flying"
	UI.launchButton.Visible = (ready and not auto or canRelease) and UserInputService.TouchEnabled
	UI.launchButton.Text = if canRelease then "DÉCROCHE !" else "LANCER"
	if ready then
		UI.setGauge(true, WorldLayout.gauge(Workspace:GetServerTimeNow()))
		if auto then
			UI.setCallout("LANCER AUTOMATIQUE", Color3.fromRGB(120, 255, 160))
			UI.setHint("Garde les Rares et mieux, et tout ce qui améliore ta base")
		else
			UI.setCallout(if UserInputService.TouchEnabled then "TOUCHE LANCER !" else "CLIQUE POUR LANCER !", Color3.fromRGB(255, 220, 90))
			UI.setHint(if armed then "Super lancer armé : chance x" .. SUPER_LUCK .. " en plus de la jauge" else "Vise le haut de la jauge : palier 20 = chance x" .. GameConfig.LUCK_GAUGE.MAX)
		end
	else
		UI.setGauge(false)
		UI.setCallout("")
		UI.setHint(if CaptureReel.active() then "" elseif phase == "card" then "Garde-la pour ta base, vends-la ou relance" elseif (phase == "flying" or phase == "impact" or phase == "reveal") and luckText then luckText else "")
	end
	if phase == "idle" and r and not scene and not UI.raceWatching then
		local text, color = locationText(r)
		UI.setZone(text, color)
	end
end)

------------------------------------------------------------------ effets visibles par tous
type Path = { from: Vector3, to: Vector3, startedAt: number, duration: number }
type Visual = { hook: Model?, a0: Attachment?, beam: Beam?, conn: RBXScriptConnection?, extras: { Instance }, path: Path?, target: Model?, targetCF: CFrame?, targetTop: number?, liftY: number?, hookDrop: number?, art: boolean?, nextRing: number? }
local visuals: { [number]: Visual } = {}
local fxFolder = Instance.new("Folder")
fxFolder.Name = "HookVisuals"
fxFolder.Parent = Workspace

local function getVisual(owner: number): Visual
	local existing = visuals[owner]
	if existing then
		return existing
	end
	local v: Visual = { hook = nil, a0 = nil, beam = nil, conn = nil, extras = {}, path = nil, target = nil, targetCF = nil, targetTop = nil, liftY = nil, hookDrop = nil, art = nil, nextRing = nil }
	visuals[owner] = v
	return v
end

local function clear(owner: number)
	local v = visuals[owner]
	if not v then
		return
	end
	visuals[owner] = nil
	if v.conn then
		v.conn:Disconnect()
	end
	for _, inst in { v.hook :: Instance?, v.a0 :: Instance?, v.target :: Instance? } do
		if inst then
			inst:Destroy()
		end
	end
	for _, e in v.extras do
		e:Destroy()
	end
end

local function fxPart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	for k, val in props do
		(p :: any)[k] = val
	end
	p.Parent = fxFolder
	return p
end

local function makeHook(): (Model, Attachment)
	local model = Instance.new("Model")
	model.Name = "Hook"
	local function piece(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
		local p = fxPart({ Material = Enum.Material.Metal, Color = color, Size = size, CFrame = cf })
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		return p
	end
	local core = piece(Vector3.new(1.6, 1.6, 1.6), CFrame.new(), Color3.fromRGB(255, 196, 40), Enum.PartType.Ball)
	model.PrimaryPart = core
	piece(Vector3.new(0.6, 1.8, 0.6), CFrame.new(0, 1.2, 0), Color3.fromRGB(70, 70, 80))
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		piece(Vector3.new(0.4, 1.6, 0.4), CFrame.Angles(0, a, 0) * CFrame.new(0, -0.9, 0.7) * CFrame.Angles(math.rad(35), 0, 0), Color3.fromRGB(90, 90, 100))
		piece(Vector3.new(0.4, 0.4, 0.9), CFrame.Angles(0, a, 0) * CFrame.new(0, -1.6, 1.0), Color3.fromRGB(90, 90, 100))
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 210, 120)
	light.Range = 14
	light.Parent = core
	-- Traînée lumineuse derrière le crochet
	local t0 = Instance.new("Attachment")
	t0.Position = Vector3.new(0, 0.6, 0)
	t0.Parent = core
	local t1 = Instance.new("Attachment")
	t1.Position = Vector3.new(0, -0.6, 0)
	t1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = t0
	trail.Attachment1 = t1
	trail.Lifetime = 0.5
	trail.LightEmission = 1
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 230, 140), Color3.fromRGB(255, 140, 40))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Parent = core
	local att = Instance.new("Attachment")
	att.Name = "CableEnd"
	att.Position = Vector3.new(0, 2, 0)
	att.Parent = core
	model.Parent = fxFolder
	return model, att
end

-- On voit voler le vrai crochet du lanceur (celui qu'il a équipé, modèle de HookArt) ; le grappin générique
-- ci-dessus ne sert que si le kit manque.
local ART_SCALE = 1.8
local ART_LENGTH = 3.49 -- de l'oeil à la pointe, à l'échelle 1
local function makeArtHook(hookId: string): (Model?, Attachment?)
	local ok, model = pcall(HookArt.build, hookId)
	if not ok or not model then
		return nil, nil
	end
	local host = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not host then
		model:Destroy()
		return nil, nil
	end
	model.Name = "Hook"
	model:ScaleTo(ART_SCALE)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	local hook = HookConfig.byId[hookId] or HookConfig.byId[HookConfig.DEFAULT]
	local pivot = model:GetPivot()
	local function attach(name: string, offset: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Parent = host
		a.WorldCFrame = pivot * CFrame.new(offset)
		return a
	end
	local cable = attach("CableEnd", Vector3.zero)
	local t0 = attach("Trail0", Vector3.new(0.9, -ART_LENGTH * ART_SCALE * 0.6, 0))
	local t1 = attach("Trail1", Vector3.new(-0.9, -ART_LENGTH * ART_SCALE * 0.6, 0))
	local trail = Instance.new("Trail")
	trail.Attachment0 = t0
	trail.Attachment1 = t1
	trail.Lifetime = 0.55
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(hook.color, 0.35), hook.color)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.Parent = host
	local light = Instance.new("PointLight")
	light.Color = Color3.new(1, 1, 1):Lerp(hook.color, 0.5)
	light.Range = 16
	light.Brightness = 1.4
	light.Parent = host
	model.Parent = fxFolder
	return model, cable
end

local function cableStart(owner: number): Attachment?
	local p = Players:GetPlayerByUserId(owner)
	local character = p and p.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or character:FindFirstChild("HumanoidRootPart"))
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "WinchCable"
	a.Parent = hand
	return a
end

-- Anneau de vitesse laissé par le crochet en vol (pièce Scan_Ring du kit Blender), face à la trajectoire
local function speedRing(at: Vector3, dir: Vector3, color: Color3)
	local ring = ShowKit.piece("Scan_Ring", fxFolder, { Material = Enum.Material.Neon, Color = color, Transparency = 0.15 })
	if not ring then
		return
	end
	local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(math.rad(90), 0, 0)
	ShowKit.place(ring, "Scan_Ring", cf, Vector3.new(1.4, 5, 1.4))
	TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.new(2.07 * 6.5, 0.12, 2.07 * 6.5), Transparency = 1 }):Play()
	task.delay(0.55, function()
		ring:Destroy()
	end)
end

-- Impact modélisé et animé dans Blender (ShowKit : fissure, gravats, anneau ; ShowMotion.slam) :
-- le sol se fend sous la voiture, une onde part au ras du sol, des gravats sont projetés.
local function slamFx(at: Vector3)
	if not ShowKit.ready() then
		return
	end
	local ground = CFrame.new(at + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local crack = ShowKit.piece("Crack", fxFolder, { Color = Color3.fromRGB(14, 12, 12) })
	local ember = ShowKit.piece("Crack", fxFolder, { Color = Color3.fromRGB(255, 150, 50), Material = Enum.Material.Neon })
	local wave = ShowKit.piece("Scan_Ring", fxFolder, { Color = Color3.fromRGB(255, 236, 190), Material = Enum.Material.Neon })
	local chunks = {}
	local count = if ShowKit.ready() then 9 else 0
	for i = 1, count do
		local piece = ShowKit.piece("Debris_" .. ((i % 3) + 1), fxFolder, { Color = Color3.fromRGB(74, 70, 66):Lerp(Color3.fromRGB(40, 38, 40), math.random()), Material = Enum.Material.Slate })
		if piece then
			local ang = (i / count) * math.pi * 2 + math.random() * 0.5
			table.insert(chunks, { p = piece, name = "Debris_" .. ((i % 3) + 1), dir = Vector3.new(math.cos(ang), 0, math.sin(ang)), reach = 6 + math.random() * 9, high = 3 + math.random() * 5, size = 0.35 + math.random() * 0.55, spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14 })
		end
	end
	local born = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local life = os.clock() - born
		local u = life / SLAM_TIME
		if u >= 1.6 then
			conn:Disconnect()
			for _, inst in { crack :: Instance?, ember, wave } do
				if inst then
					inst:Destroy()
				end
			end
			for _, c in chunks do
				c.p:Destroy()
			end
			return
		end
		local spread = curve(SLAM.crack, u)
		local fade = curve(SLAM.fade, u)
		if crack then
			ShowKit.place(crack, "Crack", ground, Vector3.new(13 * spread + 0.1, 1, 13 * spread + 0.1))
			crack.Transparency = math.clamp((u - 1) / 0.6, 0, 1)
		end
		if ember then
			-- braise au fond de la fissure : s'éteint vite
			ShowKit.place(ember, "Crack", ground * CFrame.new(0, 0.02, 0), Vector3.new(12.4 * spread + 0.1, 1, 12.4 * spread + 0.1))
			ember.Transparency = math.clamp(0.15 + u * 3.4 + fade, 0, 1)
		end
		if wave then
			local r = 2 + 26 * curve(SLAM.wave, u)
			ShowKit.place(wave, "Scan_Ring", CFrame.new(at + Vector3.new(0, 0.35, 0)), Vector3.new(r, 5, r))
			wave.Transparency = math.clamp(0.1 + curve(SLAM.wave, u) * 0.9, 0, 1)
		end
		local throw, arc = curve(SLAM.throw, u), curve(SLAM.arc, u)
		for _, c in chunks do
			local pos = at + c.dir * (1.5 + c.reach * throw) + Vector3.new(0, 0.3 + c.high * arc, 0)
			local turn = c.spin * life * (1 - throw * 0.7)
			ShowKit.place(c.p, c.name, CFrame.new(pos) * CFrame.Angles(turn.X, turn.Y, turn.Z), c.size)
			c.p.Transparency = math.clamp((u - 1) / 0.6, 0, 1)
		end
	end)
end

local function impactFx(v: Visual, at: Vector3, mine: boolean)
	slamFx(at)
	-- Explosion visuelle (sans dégâts), onde de choc, poussière et cratère
	local boom = Instance.new("Explosion")
	boom.Position = at
	boom.BlastRadius = 0
	boom.BlastPressure = 0
	boom.DestroyJointRadiusPercent = 0
	boom.ExplosionType = Enum.ExplosionType.NoCraters
	boom.Parent = Workspace
	local ring = fxPart({ Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 230, 160), Size = Vector3.new(0.4, 4, 4), CFrame = CFrame.new(at + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.2 })
	TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.4, 60, 60), Transparency = 1 }):Play()
	task.delay(0.8, function()
		ring:Destroy()
	end)
	local dustHost = fxPart({ Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(at), Transparency = 1 })
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(220, 200, 170))
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 14) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime = NumberRange.new(1.2, 2.2)
	dust.Speed = NumberRange.new(18, 34)
	dust.SpreadAngle = Vector2.new(70, 70)
	dust.Drag = 3
	dust.Rate = 0
	dust.Parent = dustHost
	dust:Emit(40)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(1.2, 0)
	sparks.Lifetime = NumberRange.new(0.6, 1)
	sparks.Speed = NumberRange.new(30, 60)
	sparks.SpreadAngle = Vector2.new(80, 80)
	sparks.Acceleration = Vector3.new(0, -60, 0)
	sparks.Rate = 0
	sparks.Parent = dustHost
	sparks:Emit(60)
	task.delay(3, function()
		dustHost:Destroy()
	end)
	if mine then
		Sfx.play("impact")
		CameraController.shake(1.2)
		UI.flash(Color3.fromRGB(255, 240, 210), 0.5, 0.5)
	end
end

------------------------------------------------------------------ voiture accrochée
-- Le crochet tombe toujours sur une voiture : une silhouette d'une voiture de la zone visée attend au
-- point d'arrivée pendant le vol ; à l'impact le crochet l'accroche et la soulève (courbes Blender
-- ThrowMotion.lift), puis la révélation montre la voiture tirée par le serveur.
local LIFT_HEIGHT = 7 -- studs de levage

local function makeTarget(v: Visual, to: Vector3)
	if v.target then
		v.target:Destroy()
	end
	local zone = ZoneConfig.atDistance(math.max(0, WorldLayout.distanceOf(to.Z))) or ZoneConfig.list[1]
	local pool = {}
	for _, c in CarConfig.list do
		if c.zone == zone.index then
			table.insert(pool, c.id)
		end
	end
	local id = if #pool > 0 then pool[math.random(#pool)] else CarConfig.list[1].id
	local m = CarFactory.build(id, true, false)
	m.Name = "HookTarget"
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
		end
	end
	m.Parent = fxFolder
	-- Posée sur la route, de travers comme une voiture abandonnée
	local yaw = math.rad(math.random(-35, 35))
	m:PivotTo(CFrame.new(to) * CFrame.Angles(0, yaw, 0))
	local bb, size = m:GetBoundingBox()
	local up = to.Y - (bb.Position.Y - size.Y / 2)
	local cf = CFrame.new(to + Vector3.new(0, up, 0)) * CFrame.Angles(0, yaw, 0)
	m:PivotTo(cf)
	v.target = m
	v.targetCF = cf
	v.targetTop = bb.Position.Y + up + size.Y / 2
end

local function liftTarget(v: Visual, duration: number)
	local m, cf0, top = v.target, v.targetCF, v.targetTop
	if not m or not cf0 or not top then
		return
	end
	local p = Vector3.new(cf0.X, top, cf0.Z)
	local rel = CFrame.new(p):ToObjectSpace(cf0)
	local started = os.clock()
	local L = ThrowMotion.lift
	local function sample(values: { number }, u: number): number
		local n = #values
		local x = math.clamp(u, 0, 1) * (n - 1)
		local i = math.floor(x)
		if i >= n - 1 then
			return values[n]
		end
		return values[i + 1] + (values[i + 2] - values[i + 1]) * (x - i)
	end
	if v.conn then
		v.conn:Disconnect()
	end
	v.conn = RunService.RenderStepped:Connect(function()
		local u = (os.clock() - started) / duration
		-- la voiture encaisse le choc (courbe Blender slam.hit : elle s'écrase puis rebondit), puis décolle
		local hit = curve(SLAM.hit, (os.clock() - started) / SLAM_TIME)
		local h = sample(L.h, u) * LIFT_HEIGHT - 0.5 * hit
		local top2 = p + Vector3.new(0, h, 0)
		local car = CFrame.new(top2) * CFrame.Angles(math.rad(sample(L.tilt, u) * 9), 0, math.rad(sample(L.sway, u) * 11)) * rel
		m:PivotTo(car)
		v.liftY = car.Y
		if v.hook then
			v.hook:PivotTo(CFrame.new(top2 + Vector3.new(0, v.hookDrop or 1.3, 0)))
		end
	end)
end

local RAINBOW = { Color3.fromRGB(190, 198, 210), Color3.fromRGB(90, 225, 110), Color3.fromRGB(60, 150, 255), Color3.fromRGB(175, 85, 255), Color3.fromRGB(255, 195, 40), Color3.fromRGB(255, 70, 140) }

local function revealFx(v: Visual, owner: number, carId: string, at: Vector3, suspense: number, startedAt: number)
	if v.conn then
		v.conn:Disconnect()
		v.conn = nil
	end
	for _, e in v.extras do
		if e.Name == "RevealCar" or e.Name == "RevealBeam" then
			e:Destroy()
		end
	end
	-- La voiture accrochée laisse place à la silhouette de la voiture tirée, à la même hauteur
	local startY = if v.liftY then v.liftY - at.Y else -4
	if v.target then
		v.target:Destroy()
		v.target = nil
	end
	local car = CarFactory.build(carId, false, false)
	local mystery = CarFactory.build(carId, true, false)
	mystery.Name = "RevealCar"
	car.Name = "RevealCar"
	mystery.Parent = fxFolder
	table.insert(v.extras, mystery)
	table.insert(v.extras, car)
	local beam = fxPart({ Name = "RevealBeam", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = Color3.new(1, 1, 1), Size = Vector3.new(160, 6, 6), CFrame = CFrame.new(at + Vector3.new(0, 89, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.55 })
	table.insert(v.extras, beam)
	local carInfo = CarConfig.byId[carId]
	local rarity = if carInfo then RarityConfig.byId[carInfo.rarity] else nil
	local revealed = false
	local mine = owner == player.UserId
	local charge, stopCharge = RevealFx.suspense(v.extras, at, rarity, suspense)
	local aura: ((number, CFrame) -> ())? = nil
	local revealAt = 0
	-- Radar : une onde de néon au sol à chaque cran du compteur « 1 en N » (même horaire chez tous)
	local level = if rarity then rarity.index else 1
	local pulses = Cinematics.pulseTimes(level, suspense)
	local pulseDone = 0
	v.conn = RunService.RenderStepped:Connect(function()
		local t = Workspace:GetServerTimeNow() - startedAt
		local a = math.clamp(t / suspense, 0, 1)
		while pulseDone < #pulses and t >= pulses[pulseDone + 1] and a < 1 do
			pulseDone += 1
			local k = pulseDone / (#pulses + 1)
			local shade = RarityConfig.list[math.clamp(1 + math.floor((level - 1) * k + 0.5), 1, level)]
			local ring = Cinematics.radarRing(fxFolder, at, shade.color, 20 + 3 * level)
			table.insert(v.extras, ring)
		end
		if a < 1 then
			-- La silhouette sort du cratère en tournant, le rayon change de couleur
			local lift = 1 - (1 - a) ^ 3
			mystery:PivotTo(CFrame.new(at + Vector3.new(0, startY + lift * (3 - startY), 0)) * CFrame.Angles(0, t * (2 + a * 6), 0))
			local idx = (math.floor(t * (6 + a * 10)) % #RAINBOW) + 1
			beam.Color = RAINBOW[idx]
			charge(a, t)
		elseif not revealed then
			revealed = true
			mystery:Destroy()
			car.Parent = fxFolder
			if rarity then
				CarFactory.addEffect(car, rarity.id)
				beam.Color = rarity.color
				beam.Transparency = 0.35
				TweenService:Create(beam, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(160, 3 + rarity.index * 1.2, 3 + rarity.index * 1.2) }):Play()
			end
			revealAt = t
			stopCharge()
			aura = RevealFx.burst(v.extras, at, rarity, mine and not CaptureReel.active(), UI, CameraController, car)
		end
		if revealed then
			-- La voiture jaillit (petit rebond d'échelle par la hauteur) puis flotte en tournant
			local since = t - revealAt
			local pop = if since < 0.35 then math.sin(since / 0.35 * math.pi) * 1.6 else 0
			local cf = CFrame.new(at + Vector3.new(0, 3 + pop + math.sin(t * 2) * 0.4, 0)) * CFrame.Angles(0, t * 0.6, 0)
			car:PivotTo(cf)
			if aura then
				aura(since, cf)
			end
		end
	end)
end

-- Effets du Décrochage réussi, visibles par tous : onde de choc et gerbe d'étincelles à la couleur
-- de la qualité, traînée du crochet qui s'allonge et prend cette couleur. Pour le lanceur : élan
-- de caméra et léger flash. L'intensité grandit avec la qualité (index dans GameConfig.BOOST.TIERS).
local function boostFx(v: Visual, quality: string, at: Vector3, mine: boolean)
	local tier = GameConfig.boostTierById(quality)
	if tier.bonus <= 0 then
		return
	end
	local power = 1
	for i, t in GameConfig.BOOST.TIERS do
		if t.id == quality then
			power = #GameConfig.BOOST.TIERS - i + 1 -- parfait = 3, excellent = 2, correct = 1
		end
	end
	local ring = fxPart({ Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = tier.color, Size = Vector3.one * 2, CFrame = CFrame.new(at), Transparency = 0.15 })
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * (10 + power * 8), Transparency = 1 }):Play()
	task.delay(0.5, function()
		ring:Destroy()
	end)
	local host = fxPart({ Size = Vector3.one, CFrame = CFrame.new(at), Transparency = 1 })
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(tier.color, Color3.new(1, 1, 1))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(1.4 + power * 0.3, 0)
	sparks.Lifetime = NumberRange.new(0.4, 0.8)
	sparks.Speed = NumberRange.new(25, 45 + power * 10)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 2
	sparks.Rate = 0
	sparks.Parent = host
	sparks:Emit(12 + power * 14)
	task.delay(1.2, function()
		host:Destroy()
	end)
	local core = v.hook and v.hook.PrimaryPart
	local trail = core and core:FindFirstChildOfClass("Trail")
	if trail then
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1), tier.color)
		trail.Lifetime = 0.5 + power * 0.25
		trail.WidthScale = NumberSequence.new(1 + power * 0.5, 0)
	end
	local light = core and core:FindFirstChildOfClass("PointLight")
	if light then
		light.Color = tier.color
		light.Range = 14 + power * 6
	end
	if mine then
		CameraController.kickBy(4 + power * 4, 0.6)
		CameraController.shake(0.2 + power * 0.2)
		UI.flash(tier.color, 0.12 + power * 0.06, 0.35)
	end
end

Remotes.HookFx.OnClientEvent:Connect(function(event)
	local owner = event.owner :: number
	if event.phase == "throw" then
		clear(owner)
		local v = getVisual(owner)
		local mine = owner == player.UserId
		local hook: Model, a1: Attachment
		local thrower = Players:GetPlayerByUserId(owner)
		local hookId = if mine then State.data and State.data.hook else thrower and thrower:GetAttribute("Hook")
		local artHook, artCable = makeArtHook(hookId or HookConfig.DEFAULT)
		if artHook and artCable then
			hook, a1 = artHook, artCable
			v.art = true
			v.hookDrop = ART_LENGTH * ART_SCALE - 0.5
		else
			hook, a1 = makeHook()
		end
		v.hook = hook
		v.nextRing = 0.1
		local a0 = cableStart(owner)
		if a0 then
			v.a0 = a0
			local beam = Instance.new("Beam")
			beam.Attachment0 = a0
			beam.Attachment1 = a1
			beam.Width0 = 0.3
			beam.Width1 = 0.3
			beam.Segments = 30
			HookRope.cable(beam, 0.42) -- câble opaque à bandes jaunes et noires
			beam.Parent = hook.PrimaryPart
			v.beam = beam
		end
		v.path = { from = event.from, to = event.to, startedAt = event.startedAt, duration = event.duration }
		makeTarget(v, event.to)
		v.conn = RunService.RenderStepped:Connect(function()
			local path = v.path :: Path
			local a = math.clamp((Workspace:GetServerTimeNow() - path.startedAt) / path.duration, 0, 1)
			local p = hookPosition(path.from, path.to, a)
			local ahead = hookPosition(path.from, path.to, math.min(1, a + 0.02))
			if (ahead - p).Magnitude > 0.01 then
				-- vrille du crochet (courbe Blender flight.roll) : lancé fort, il se stabilise pointe en avant
				local roll = CFrame.Angles(0, curve(FLIGHT.roll, a) * math.pi * 2, 0)
				hook:PivotTo(CFrame.lookAt(p, ahead) * CFrame.Angles(math.rad(if v.art then 90 else -90), 0, 0) * roll)
				-- anneaux de vitesse semés le long du vol
				if v.nextRing and a >= v.nextRing and a < 0.93 then
					v.nextRing = a + 0.09
					speedRing(p, (ahead - p).Unit, if mine then Color3.fromRGB(255, 236, 190) else Color3.fromRGB(200, 215, 255))
				end
			end
			if v.beam then
				v.beam.CurveSize0 = (1 - a) * 6
			end
		end)
	elseif event.phase == "boost" then
		-- Décrochage réussi : le crochet repart de sa position vers un point plus lointain
		local v = visuals[owner]
		if v and v.path then
			v.path = { from = event.from, to = event.to, startedAt = event.startedAt, duration = event.duration }
			makeTarget(v, event.to) -- le crochet repart plus loin : une autre voiture l'attend là-bas
			v.nextRing = 0.04
		end
		if v then
			boostFx(v, event.quality, event.from, owner == player.UserId)
		end
	elseif event.phase == "impact" then
		local v = getVisual(owner)
		if v.conn then
			v.conn:Disconnect()
			v.conn = nil
		end
		local at = event.at :: Vector3
		if not v.target then
			makeTarget(v, at)
		end
		if v.hook then
			v.hook:PivotTo(CFrame.new(Vector3.new(at.X, v.targetTop or at.Y + 4, at.Z) + Vector3.new(0, v.hookDrop or 1.3, 0)))
		end
		impactFx(v, at, owner == player.UserId)
		liftTarget(v, (event.lift :: number?) or 1.5)
		if owner == player.UserId and phase == "flying" then
			-- Le lanceur regarde son crochet soulever la voiture
			phase = "impact"
			flightInfo = nil
			UI.hideRelease()
			UI.showFlight(false)
			startShot({ kind = "impact", at = at + Vector3.new(0, 4, 0), angle = 0, born = os.clock() })
		end
	elseif event.phase == "reveal" then
		local v = getVisual(owner)
		if v.hook then
			v.hook:Destroy()
			v.hook = nil
		end
		revealFx(v, owner, event.carId, event.at, event.suspense, event.startedAt)
	elseif event.phase == "cancel" or event.phase == "done" then
		clear(owner)
	end
end)

Players.PlayerRemoving:Connect(function(p)
	clear(p.UserId)
end)

-- Si le personnage meurt pendant une cinématique, on rend la caméra
player.CharacterAdded:Connect(function()
	if shot then
		endShot()
	end
end)

HookController.phase = function(): string
	return phase
end

return HookController
