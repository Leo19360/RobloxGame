--!strict
-- Roulette de capture (lanceur seulement) : à la place de l'orbite autour du cratère, le joueur est
-- emmené sur un plateau de studio (construit sur le client, très au-dessus de la carte) où défilent
-- de gauche à droite de vraies voitures de la zone, chacune sur sa plaque tournante. Le défilement
-- part très vite, ralentit longuement, puis s'arrête exactement sur la voiture que le serveur a
-- tirée (result.carId). Le serveur a déjà décidé : la roulette ne fait que la mettre en scène.
--
-- Horaire : tout est calculé depuis startedAt (heure du serveur) et suspense (durée envoyée par le
-- serveur) : l'arrêt tombe sur startedAt + suspense, quand la carte de la voiture s'ouvre.
--
-- Mise en scène par rareté (DIRECTION) : nombre de voitures, courbe de ralentissement, « faux arrêt »
-- avant la dernière voiture, assombrissement du plateau, effacement des autres voitures, silhouette,
-- puis à l'arrêt une composition propre à chaque rareté (lumière, rayons, particules, caméra, titre).
-- Les effets coûteux (ombres des projecteurs, profondeur de champ, particules denses) suivent
-- FxSettings. Tout ce qui est créé est rangé dans le plateau et détruit à la fermeture.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local RarityConfig = require(Shared.Config.RarityConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local CarConfig = require(Shared.Config.CarConfig)
local CarFactory = require(Shared.CarFactory)
local Odds = require(Shared.Odds)
local ShowKit = require(Shared.ShowKit)
local ShowMotion = require(Shared.Config.ShowMotion)

local Ui = require(script.Parent.Ui)
local FxSettings = require(script.Parent.FxSettings)
local AmbienceController = require(script.Parent.AmbienceController)
local Signature = require(script.Parent.Signature)
local Sfx = require(script.Parent.Sfx)

local CaptureReel = {}

local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local RAINBOW = { C(255, 70, 70), C(255, 170, 40), C(255, 240, 60), C(70, 230, 110), C(60, 170, 255), C(170, 90, 255) }
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local ORIGIN = CFrame.new(0, 2600, 0) -- centre du plateau, loin de la carte
local SPACING = 17 -- studs entre deux voitures
local CAR_LENGTH = 10.5 -- les voitures sont mises à cette longueur pour se lire pareil
local INTRO = 0.28 -- instant (s) où l'on coupe sur le plateau, caché par le volet
local REEL_START = 0.32

------------------------------------------------------------------ direction par rareté (index 1..8)
type Direction = {
	slots: number, -- voitures qui défilent avant la gagnante
	curve: number, -- plus grand = queue de ralentissement plus longue
	tease: number, -- part d'écart où la roulette semble s'arrêter avant la dernière voiture (0 = non)
	dim: number, -- assombrissement du plateau pendant le ralentissement (0..1)
	fadeOthers: boolean, -- les autres voitures s'effacent à la fin
	silhouette: boolean, -- la gagnante arrive en ombre noire, révélée à l'arrêt
	present: number, -- secondes de mise en scène avant la carte
}
local DIRECTION: { Direction } = {
	{ slots = 24, curve = 2.4, tease = 0, dim = 0, fadeOthers = false, silhouette = false, present = 0.75 },
	{ slots = 26, curve = 2.6, tease = 0, dim = 0.1, fadeOthers = false, silhouette = false, present = 0.9 },
	{ slots = 28, curve = 2.9, tease = 0, dim = 0.3, fadeOthers = false, silhouette = false, present = 1.3 },
	{ slots = 30, curve = 3.2, tease = 0, dim = 0.5, fadeOthers = false, silhouette = false, present = 1.7 },
	{ slots = 32, curve = 3.6, tease = 0.28, dim = 0.72, fadeOthers = false, silhouette = false, present = 2.4 },
	{ slots = 34, curve = 3.9, tease = 0.42, dim = 0.92, fadeOthers = true, silhouette = true, present = 3.0 },
	{ slots = 34, curve = 4.0, tease = 0.42, dim = 1, fadeOthers = true, silhouette = true, present = 3.0 },
	{ slots = 36, curve = 4.3, tease = 0.46, dim = 0.6, fadeOthers = true, silhouette = true, present = 3.6 },
}
CaptureReel.DIRECTION = DIRECTION

-- Apparition de la voiture à l'arrêt (courbes Blender ShowMotion.reveal) : durée par rareté, et part de
-- cette durée où les griffes s'ouvrent (l'éclat : sons, éclairs, titre de la rareté).
local REVEAL = { 0.5, 0.6, 0.9, 1.15, 1.5, 1.8, 1.8, 2.2 }
local BURST_AT = 38 / 60
local LAND_AT = 47 / 60
local POD_TOP = 0.8 -- hauteur du dessus du podium Blender (la voiture s'y pose)
local CLAW_COUNT, CLAW_RADIUS, CLAW_OPEN, CLAW_CLOSED = 6, 7.45, math.rad(-68), math.rad(24)
local BLADE_MAX, BLADE_RADIUS = 14, 9.4
local curve = ShowKit.curve

-- Durée de la mise en scène après l'arrêt, avant la carte de choix. sceneTime : durée de la scène
-- signature annoncée par le serveur (0 ou nil : pas de scène, présentation courte d'origine).
local SCENE_GAP = 0.05
function CaptureReel.presentTime(result: any, sceneTime: number?): number
	local r = RarityConfig.byId[result.rarity]
	local index = if r then r.index else 1
	if sceneTime and sceneTime > 0 and Signature.has(result.carId) then
		return (REVEAL[index] or 1) + SCENE_GAP + sceneTime + 0.1
	end
	return DIRECTION[index].present
end

------------------------------------------------------------------ petits outils
local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function smooth(a: number, b: number, x: number): number
	local u = clamp01((x - a) / (b - a))
	return u * u * (3 - 2 * u)
end

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function tween(i: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

-- Sons sous licence Roblox (Pro Sound Effects / APM) ou intégrés, voir assets/LICENSES.md
local SND = {
	tick = "rbxassetid://15675059323",
	whoosh = "rbxassetid://15675012262",
	clack = "rbxassetid://9117060347",
	riser = "rbxassetid://9117297453",
	riserLong = "rbxassetid://9125626779",
	suck = "rbxassetid://9119707271",
	low = "rbxassetid://9116329674",
	sub = "rbxassetid://9126009582",
	boom = "rbxassetid://9125404320",
	ding = "rbxassetid://16480570609",
	chime = "rbxassetid://15675043410",
	chimes = "rbxassetid://9114302300",
	powered = "rbxassetid://1839901345",
	prize = "rbxassetid://1845411858",
	triumph = "rbxassetid://85130118995016",
	shimmer = "rbxassetid://1841209502",
	sparkle = "rbxassetid://9125986205",
	thunder = "rbxassetid://9120016037",
	bighit = "rbxassetid://9043338036",
	choir = "rbxassetid://9114791989",
	angels = "rbxassetid://1846115906",
	zip = "rbxassetid://9125648149",
}

local playing: { Sound } = {}
local function sfx(name: string, volume: number, pitch: number?, maxLength: number?, delay: number?): Sound?
	local id = (SND :: any)[name]
	if not id then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = pitch or 1
	s.Parent = SoundService
	table.insert(playing, s)
	local function start()
		if s.Parent then
			s:Play()
		end
	end
	if delay and delay > 0 then
		task.delay(delay, start)
	else
		start()
	end
	local len = (maxLength or 4) + (delay or 0)
	task.delay(len, function()
		if s.Parent then
			tween(s, 0.25, { Volume = 0 })
		end
	end)
	task.delay(len + 0.3, function()
		s:Destroy()
	end)
	return s
end

local function silence(fade: number)
	for _, s in playing do
		if s.Parent then
			tween(s, fade, { Volume = 0 })
		end
	end
	local list = playing
	playing = {}
	task.delay(fade + 0.05, function()
		for _, s in list do
			s:Destroy()
		end
	end)
end

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function at(x: number, y: number, z: number): CFrame
	return ORIGIN * CFrame.new(x, y, z)
end

------------------------------------------------------------------ le plateau (construit une fois)
type Stage = {
	model: Model,
	decor: { BasePart },
	fx: Folder,
	floor: Part,
	cols: { BasePart },
	colLights: { BasePart },
	dashes: { Part },
	beams: { Beam },
	beamEnds: { Attachment },
	beamHome: { Vector3 },
	spotPart: Part,
	spot: SpotLight,
	rimL: PointLight,
	rimR: PointLight,
	fill: PointLight,
	gate: { BasePart },
	pointer: Part,
	ring: BasePart,
	dust: ParticleEmitter,
	sweep: Part,
	sweepLight: SpotLight,
	carLight: PointLight,
	decorLights: { Light },
	carLightPart: Part,
	-- pièces Blender (ShowKit) ; listes vides sans le kit
	kit: boolean,
	scanBar: Part,
	claws: { { arm: BasePart, glow: BasePart, yaw: number } },
	blades: { BasePart },
	liftCol: BasePart?,
	liftGlow: BasePart?,
	shock: BasePart?,
}
local stage: Stage? = nil

local FLOOR = C(16, 17, 23)
local WALL = C(20, 22, 30)
local COL_OFF = C(30, 34, 48)

local function buildStage(): Stage
	local model = Instance.new("Model")
	model.Name = "CaptureStage"
	local fx = Instance.new("Folder")
	fx.Name = "Fx"
	fx.Parent = model

	-- Boîte fermée : sol brillant sombre, mur de fond, plafond, côtés
	local floor = part(model, { Name = "Floor", Size = Vector3.new(190, 1, 90), CFrame = at(0, -0.5, -10), Color = FLOOR, Reflectance = 0.06 })
	part(model, { Name = "Back", Size = Vector3.new(190, 60, 1), CFrame = at(0, 28, -32), Color = WALL })
	part(model, { Name = "Ceiling", Size = Vector3.new(190, 1, 90), CFrame = at(0, 40, -10), Color = C(10, 11, 15) })
	part(model, { Name = "Left", Size = Vector3.new(1, 60, 90), CFrame = at(-95, 28, -10), Color = WALL })
	part(model, { Name = "Right", Size = Vector3.new(1, 60, 90), CFrame = at(95, 28, -10), Color = WALL })
	part(model, { Name = "Front", Size = Vector3.new(190, 60, 1), CFrame = at(0, 28, 60), Color = WALL })
	-- Estrade : bande plus claire où roulent les plaques, liserés au bord
	part(model, { Name = "Runway", Size = Vector3.new(190, 0.2, 17), CFrame = at(0, 0.05, 0), Color = C(24, 26, 34) })
	part(model, { Name = "EdgeFront", Material = Enum.Material.Neon, Size = Vector3.new(190, 0.12, 0.18), CFrame = at(0, 0.16, 8.6), Color = C(70, 80, 110) })
	part(model, { Name = "EdgeBack", Material = Enum.Material.Neon, Size = Vector3.new(190, 0.12, 0.18), CFrame = at(0, 0.16, -8.6), Color = C(70, 80, 110) })

	-- Colonnes de lumière du fond (elles réagissent au défilement)
	local kit = ShowKit.ready()
	local cols: { BasePart }, colLights: { BasePart } = {}, {}
	for i = -12, 12 do
		local x = i * 6.5
		local c: BasePart
		local panel = if kit then ShowKit.piece("Wall_Panel", model, { Color = C(17, 19, 27), Material = Enum.Material.Metal, Reflectance = 0.04 }) else nil
		local tube = if panel then ShowKit.piece("Wall_Tube", model, { Name = "Col", Material = Enum.Material.Neon, Color = COL_OFF }) else nil
		if panel and tube then
			-- panneau nervuré Blender et son tube de lumière
			ShowKit.place(panel, "Wall_Panel", at(x, 0, -31))
			ShowKit.place(tube, "Wall_Tube", at(x, 0, -31))
			c = tube
		else
			part(model, { Name = "ColFrame", Size = Vector3.new(1.6, 30, 0.6), CFrame = at(x, 15, -31), Color = C(12, 13, 18) })
			c = part(model, { Name = "Col", Material = Enum.Material.Neon, Size = Vector3.new(0.55, 26, 0.3), CFrame = at(x, 15, -30.6), Color = COL_OFF })
		end
		table.insert(cols, c)
		-- un éclairage d'appoint sur une colonne sur quatre (les autres ne coûtent rien)
		if i % 4 == 0 then
			local l = Instance.new("PointLight")
			l.Range = 16
			l.Brightness = 0
			l.Shadows = false
			l.Parent = c
			table.insert(colLights, c)
		end
	end

	-- Tirets lumineux qui filent au bord de l'estrade (sensation de vitesse)
	local dashes = {}
	for i = 1, 34 do
		table.insert(dashes, part(model, { Name = "Dash", Material = Enum.Material.Neon, Size = Vector3.new(2.6, 0.08, 0.35), CFrame = at(0, 0.17, 9.4), Color = WHITE, Transparency = 1 }))
		local _ = i
	end

	-- Cônes de lumière (faux volumétrique) depuis trois projecteurs du plafond
	local beams, beamEnds, beamHome = {}, {}, {}
	-- Ponts de projecteurs Blender : un au-dessus de l'estrade, un au fond ; cinq lampes chacun, tournées
	-- vers le centre (on les voit à la descente de la caméra et dans les contre-plongées)
	if kit then
		for _, z in { 2, -15 } do
			local truss = ShowKit.piece("Truss", model, { Color = C(46, 49, 60), Material = Enum.Material.Metal })
			if truss then
				ShowKit.place(truss, "Truss", at(0, 34.6, z))
			end
			for _, x in { -20, -10, 0, 10, 20 } do
				local aim = CFrame.lookAt(at(x, 32.2, z).Position, at(x * 0.55, 0, z * 0.2).Position) * CFrame.Angles(math.rad(90), 0, 0)
				local body = ShowKit.piece("Lamp_Body", model, { Color = C(26, 28, 36), Material = Enum.Material.Metal })
				local lens = ShowKit.piece("Lamp_Lens", model, { Color = C(255, 250, 235), Material = Enum.Material.Neon })
				if body and lens then
					ShowKit.place(body, "Lamp_Body", aim)
					ShowKit.place(lens, "Lamp_Lens", aim)
				end
			end
		end
	end
	for _, x in { -20, 0, 20 } do
		local top = part(model, { Name = "Lamp", Size = Vector3.new(2.4, 1.2, 2.4), CFrame = at(x, if kit then 31.2 else 33, 2), Color = C(30, 32, 40), Material = Enum.Material.Metal, Transparency = if kit then 1 else 0 })
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, -0.7, 0)
		a0.Parent = top
		local a1 = Instance.new("Attachment")
		a1.Parent = top
		a1.WorldPosition = (at(x * 0.6, 0, 0)).Position
		table.insert(beamEnds, a1)
		table.insert(beamHome, a1.WorldPosition)
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.FaceCamera = true
		b.Width0 = 1.4
		b.Width1 = 15
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 1
		b.Color = ColorSequence.new(WHITE)
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.6, 0.86), NumberSequenceKeypoint.new(1, 0.97) })
		b.Parent = top
		table.insert(beams, b)
	end

	-- Projecteur principal sur la voiture du centre
	local spotPart = part(model, { Name = "KeySpot", Size = Vector3.new(1, 1, 1), Transparency = 1, CFrame = at(0, 30, 7) * CFrame.Angles(math.rad(-12), 0, 0) })
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 42
	spot.Range = 45
	spot.Brightness = 0
	spot.Parent = spotPart

	-- Contre-jours colorés et lumière de face douce
	local rimLPart = part(model, { Name = "RimL", Size = Vector3.one, Transparency = 1, CFrame = at(-11, 7, -9) })
	local rimRPart = part(model, { Name = "RimR", Size = Vector3.one, Transparency = 1, CFrame = at(11, 7, -9) })
	local fillPart = part(model, { Name = "Fill", Size = Vector3.one, Transparency = 1, CFrame = at(0, 9, 20) })
	local function point(p: Part, range: number): PointLight
		local l = Instance.new("PointLight")
		l.Range = range
		l.Brightness = 0
		l.Shadows = false
		l.Parent = p
		return l
	end
	local rimL, rimR, fill = point(rimLPart, 22), point(rimRPart, 22), point(fillPart, 30)
	local carLightPart = part(model, { Name = "CarLight", Size = Vector3.one, Transparency = 1, CFrame = at(0, 4, 0) })
	local carLight = point(carLightPart, 18)

	-- Portique de sélection au centre, flèche au-dessus, cercle au sol
	local gate: { BasePart }
	local pointer = part(model, { Name = "Pointer", Material = Enum.Material.Neon, Size = Vector3.new(0.3, 1.4, 1.8), Color = WHITE })
	local ring: BasePart
	local gateZ = if kit then -10 else -8
	local frame = if kit then ShowKit.piece("Gate_Frame", model, { Color = C(30, 32, 42), Material = Enum.Material.Metal, CastShadow = true }) else nil
	local glow = if frame then ShowKit.piece("Gate_Glow", model, { Color = WHITE, Material = Enum.Material.Neon }) else nil
	local chrome = if glow then ShowKit.piece("Gate_Chrome", model, { Color = C(170, 176, 190), Material = Enum.Material.Metal, Reflectance = 0.2 }) else nil
	local kitRing = if chrome then ShowKit.piece("Scan_Ring", model, { Name = "Ring", Color = WHITE, Material = Enum.Material.Neon, Transparency = 0.2 }) else nil
	if frame and glow and chrome and kitRing then
		-- portique scanner Blender (structure, néons, boulonnerie) ; sa flèche fait partie des néons
		ShowKit.place(frame, "Gate_Frame", at(0, 0, gateZ))
		ShowKit.place(glow, "Gate_Glow", at(0, 0, gateZ))
		ShowKit.place(chrome, "Gate_Chrome", at(0, 0, gateZ))
		gate = { glow }
		pointer.Transparency = 1
		pointer.CFrame = at(0, -6, gateZ)
		ShowKit.place(kitRing, "Scan_Ring", at(0, 0.14, 0), Vector3.new(8.6, 2, 8.6))
		ring = kitRing
	else
		gate = {
			part(model, { Name = "GateL", Material = Enum.Material.Neon, Size = Vector3.new(0.45, 15, 0.45), CFrame = at(-8.6, 7.5, -8), Color = WHITE }),
			part(model, { Name = "GateR", Material = Enum.Material.Neon, Size = Vector3.new(0.45, 15, 0.45), CFrame = at(8.6, 7.5, -8), Color = WHITE }),
			part(model, { Name = "GateTop", Material = Enum.Material.Neon, Size = Vector3.new(17.6, 0.45, 0.45), CFrame = at(0, 15, -8), Color = WHITE }),
		}
		pointer.CFrame = at(0, 13.9, -8) * CFrame.Angles(0, 0, math.rad(45))
		pointer.Size = Vector3.new(1.3, 1.3, 0.3)
		ring = part(model, { Name = "Ring", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Size = Vector3.new(0.06, 15.2, 15.2), CFrame = at(0, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = WHITE, Transparency = 0.2 })
		part(model, { Name = "RingCut", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 14.4, 14.4), CFrame = at(0, 0.19, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = C(24, 26, 34) })
	end
	-- Rayon du scanner : monte et descend dans le portique pendant le défilement
	local scanBar = part(model, { Name = "ScanBar", Material = Enum.Material.Neon, Size = Vector3.new(if kit then 17.4 else 16.6, 0.1, 0.16), CFrame = at(0, 2, gateZ), Color = WHITE, Transparency = 1 })

	-- Machinerie de l'apparition (cachée jusqu'à l'arrêt) : griffes autour du podium, lames de lumière
	-- en couronne, colonne de levage, anneau de choc
	local claws: { { arm: BasePart, glow: BasePart, yaw: number } } = {}
	local blades: { BasePart } = {}
	local liftCol: BasePart?, liftGlow: BasePart?, shock: BasePart? = nil, nil, nil
	if kit then
		for i = 1, CLAW_COUNT do
			local arm = ShowKit.piece("Claw_Arm", model, { Color = C(58, 62, 76), Material = Enum.Material.Metal, Reflectance = 0.12, Transparency = 1 })
			local cg = ShowKit.piece("Claw_Glow", model, { Color = WHITE, Material = Enum.Material.Neon, Transparency = 1 })
			if arm and cg then
				table.insert(claws, { arm = arm, glow = cg, yaw = (i - 1) / CLAW_COUNT * math.pi * 2 + math.pi / 6 })
			end
		end
		for _ = 1, BLADE_MAX do
			local b = ShowKit.piece("Blade", model, { Color = WHITE, Material = Enum.Material.Neon, Transparency = 1 })
			if b then
				table.insert(blades, b)
			end
		end
		liftCol = ShowKit.piece("Lift_Col", model, { Color = C(52, 55, 68), Material = Enum.Material.Metal, Reflectance = 0.1, Transparency = 1 })
		liftGlow = ShowKit.piece("Lift_Glow", model, { Color = WHITE, Material = Enum.Material.Neon, Transparency = 1 })
		shock = ShowKit.piece("Scan_Ring", model, { Name = "Shock", Color = WHITE, Material = Enum.Material.Neon, Transparency = 1 })
	end

	-- Poussière en suspension, éclairée par les projecteurs (profondeur)
	local dustBox = part(model, { Name = "Dust", Size = Vector3.new(80, 26, 34), CFrame = at(0, 13, -4), Transparency = 1 })
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = SPARK
	dust.Rate = 0
	dust.Lifetime = NumberRange.new(5, 8)
	dust.Speed = NumberRange.new(0.2, 0.6)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Size = NumberSequence.new(0.14)
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1) })
	dust.LightInfluence = 1
	dust.LightEmission = 0.4
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	dust.Parent = dustBox

	-- Lumière qui balaie la carrosserie au moment de l'arrêt (reflet qui glisse)
	local sweep = part(model, { Name = "Sweep", Size = Vector3.one, Transparency = 1, CFrame = at(-14, 5, 10) })
	local sweepLight = Instance.new("SpotLight")
	sweepLight.Face = Enum.NormalId.Front
	sweepLight.Angle = 35
	sweepLight.Range = 20
	sweepLight.Brightness = 0
	sweepLight.Parent = sweep

	-- décor estompé pendant une scène signature : tout sauf la boîte (sol, murs, plafond)
	local decor: { BasePart } = {}
	local box = { Floor = true, Back = true, Ceiling = true, Left = true, Right = true, Front = true }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not box[d.Name] then
			table.insert(decor, d)
		end
	end

	local decorLights: { Light } = {}
	for _, d in model:GetDescendants() do
		-- lumières colorées du studio (liserés, colonnes) : le projecteur principal reste, il modèle la scène
		if d:IsA("Light") and d.Parent and (d.Parent.Name == "RimL" or d.Parent.Name == "RimR" or d.Parent.Name == "Col") then
			table.insert(decorLights, d)
		end
	end

	return {
		model = model,
		decor = decor,
		decorLights = decorLights,
		fx = fx,
		floor = floor,
		cols = cols,
		colLights = colLights,
		dashes = dashes,
		beams = beams,
		beamEnds = beamEnds,
		beamHome = beamHome,
		kit = kit,
		scanBar = scanBar,
		claws = claws,
		blades = blades,
		liftCol = liftCol,
		liftGlow = liftGlow,
		shock = shock,
		carLightPart = carLightPart,
		spotPart = spotPart,
		spot = spot,
		rimL = rimL,
		rimR = rimR,
		fill = fill,
		gate = gate,
		pointer = pointer,
		ring = ring,
		dust = dust,
		sweep = sweep,
		sweepLight = sweepLight,
		carLight = carLight,
	}
end

------------------------------------------------------------------ voitures sur leur plaque
-- disc = plateau qui tourne avec la voiture, rim = liseré lumineux ; avec le kit Blender s'ajoutent
-- le socle (base) et les repères lumineux du plateau (mark)
type Rig = { id: string, car: Model, disc: BasePart, rim: BasePart, base: BasePart?, mark: BasePart?, parts: { BasePart }, highlight: Highlight?, muted: { Instance }? }
local RIM_IDLE = C(90, 100, 130)
local MARK_IDLE = C(60, 68, 96)
local free: { [string]: { Rig } } = {}

local function makeRig(id: string, parent: Instance): Rig
	local car = CarFactory.build(id, false, false)
	car:SetAttribute("Showroom", true) -- pas de fumée d'échappement en défilant
	car:SetAttribute("Silhouette", true) -- effets de rareté éteints tant qu'elle est en ombre
	local ext = car:GetExtentsSize()
	local length = math.max(ext.X, ext.Z, 1)
	car:ScaleTo(math.clamp(CAR_LENGTH / length, 0.55, 1.6))
	local parts = {}
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			-- presque blanc (jantes chromées, carrosseries claires) : sous le projecteur du plateau ça brûle
			-- en halo ; on descend juste ces teintes pour garder le détail
			if d.Material ~= Enum.Material.Neon and d.Material ~= Enum.Material.Glass then
				local _, sat, val = d.Color:ToHSV()
				if val > 0.8 and sat < 0.35 then
					d.Color = d.Color:Lerp(C(0, 0, 0), 0.4)
				end
			end
		end
	end
	-- Podium Blender : socle, liseré, plateau tournant nervuré et ses repères ; sinon deux cylindres
	local top = ShowKit.piece("Pod_Top", parent, { Name = "Disc", Color = C(44, 47, 60), Material = Enum.Material.Metal, Reflectance = 0.08 })
	local glow = if top then ShowKit.piece("Pod_Glow", parent, { Name = "DiscRim", Color = RIM_IDLE, Material = Enum.Material.Neon }) else nil
	local base = if glow then ShowKit.piece("Pod_Base", parent, { Name = "DiscBase", Color = C(24, 26, 35), Material = Enum.Material.Metal }) else nil
	local mark = if base then ShowKit.piece("Pod_Mark", parent, { Name = "DiscMark", Color = MARK_IDLE, Material = Enum.Material.Neon }) else nil
	car.Parent = parent
	if top and glow and base and mark then
		return { id = id, car = car, disc = top, rim = glow, base = base, mark = mark, parts = parts }
	end
	for _, p in { top, glow, base, mark } do
		p:Destroy()
	end
	local disc = part(parent, { Name = "Disc", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal, Color = C(34, 36, 46), Size = Vector3.new(0.5, 13, 13) })
	local rim = part(parent, { Name = "DiscRim", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = RIM_IDLE, Size = Vector3.new(0.3, 13.5, 13.5) })
	return { id = id, car = car, disc = disc, rim = rim, parts = parts }
end

-- Les pièces du podium d'une voiture (2 sans le kit, 4 avec)
local function podParts(r: Rig): { BasePart }
	local list: { BasePart } = { r.disc, r.rim }
	if r.base then
		table.insert(list, r.base)
	end
	if r.mark then
		table.insert(list, r.mark)
	end
	return list
end

local function takeRig(id: string, parent: Instance): Rig
	local list = free[id]
	if list and #list > 0 then
		local r = table.remove(list) :: Rig
		r.car.Parent = parent
		for _, p in podParts(r) do
			p.Parent = parent
		end
		return r
	end
	return makeRig(id, parent)
end

-- Fumée, mirage, étincelles et phares d'une voiture ne suivent pas la transparence de ses pièces :
-- une voisine effacée laisserait flotter ses effets à côté de la gagnante
local function mute(r: Rig, on: boolean)
	if on == (r.muted ~= nil) then
		return
	end
	if on then
		local list: { Instance } = {}
		for _, d in r.car:GetDescendants() do
			if (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light")) and (d :: any).Enabled then
				(d :: any).Enabled = false
				if d:IsA("ParticleEmitter") then
					d:Clear()
				end
				table.insert(list, d)
			end
		end
		r.muted = list
	else
		for _, d in r.muted :: { Instance } do
			(d :: any).Enabled = true
		end
		r.muted = nil
	end
end

local function releaseRig(r: Rig)
	mute(r, false)
	r.car.Parent = nil
	for _, p in podParts(r) do
		p.Parent = nil
		p.LocalTransparencyModifier = 0
	end
	for _, p in r.parts do
		p.LocalTransparencyModifier = 0
	end
	if r.highlight then
		r.highlight:Destroy()
		r.highlight = nil
	end
	r.car:SetAttribute("Silhouette", true)
	r.rim.Color = RIM_IDLE
	if r.mark then
		r.mark.Color = MARK_IDLE
	end
	local list = free[r.id]
	if not list then
		list = {}
		free[r.id] = list
	end
	table.insert(list, r)
end

-- x : place sur l'estrade ; yaw : cap de la voiture et de son plateau ; lift : saut de la voiture ;
-- tilt : plongée au freinage ; pod : hauteur du plateau (colonne de levage) ; pitch : cabrage.
local function placeRig(r: Rig, x: number, yaw: number, lift: number, tilt: number, pod: number?, pitch: number?)
	local base = at(x, 0, 0)
	local py = pod or 0
	local turn = CFrame.Angles(0, yaw, 0)
	if r.base and r.mark then
		ShowKit.place(r.base, "Pod_Base", base)
		ShowKit.place(r.rim, "Pod_Glow", base)
		local top = base * CFrame.new(0, py, 0) * turn
		ShowKit.place(r.disc, "Pod_Top", top)
		ShowKit.place(r.mark, "Pod_Mark", top)
		r.car:PivotTo(base * CFrame.new(0, POD_TOP + py + lift, 0) * CFrame.Angles(0, 0, tilt) * turn * CFrame.Angles(pitch or 0, 0, 0))
		return
	end
	r.disc.CFrame = base * CFrame.new(0, 0.3 + py, 0) * CFrame.Angles(0, yaw, math.rad(90))
	r.rim.CFrame = base * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.rad(90))
	r.car:PivotTo(base * CFrame.new(0, 0.55 + py + lift, 0) * CFrame.Angles(0, 0, tilt) * turn * CFrame.Angles(pitch or 0, 0, 0))
end

-- Ombre chinoise : pendant le défilement aucune voiture n'est montrée, seulement sa forme noire
-- et un liseré ; la gagnante est révélée à l'arrêt
local SHADOW_FILL = C(4, 5, 8)
local SHADOW_EDGE = C(150, 170, 230)
local function shade(r: Rig)
	if r.highlight then
		return
	end
	local hl = Instance.new("Highlight")
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillColor = SHADOW_FILL
	hl.FillTransparency = 0
	hl.OutlineColor = SHADOW_EDGE
	hl.OutlineTransparency = 0.55
	hl.Parent = r.car
	r.highlight = hl
end

local function fade(r: Rig, k: number)
	-- une Highlight ne se dessine pas sur une pièce rendue transparente : une voisine en ombre reste
	-- opaque et noire (son liseré s'éteint), puis disparaît d'un coup quand elle n'est plus lisible
	local hl = r.highlight
	local body = if hl then (if k >= 0.95 then 1 else 0) else k
	for _, p in r.parts do
		p.LocalTransparencyModifier = body
	end
	if hl then
		hl.Enabled = k < 0.95
		hl.OutlineTransparency = math.max(0.55, k)
	end
	mute(r, k >= 0.95)
	for _, p in podParts(r) do
		p.LocalTransparencyModifier = k
	end
end

------------------------------------------------------------------ voitures qui défilent
-- Ordre des voitures : tirées selon les vraies chances de la zone, aplaties pour montrer de la
-- variété ; la gagnante à la place `slots` ; juste après elle, une voiture « presque » (plus rare
-- pour une petite prise, plus commune pour une grande, qui fait ressortir la gagnante).
local function buildOrder(result: any, dir: Direction, level: number): { string }
	local rng = Random.new((result.uid or 1) * 7919 + #result.carId)
	local entries = Odds.carChances(result.zone or 1, 1)
	local ids, weights = {}, {}
	for _, e in entries do
		table.insert(ids, e.car.id)
		table.insert(weights, e.p ^ 0.35)
	end
	if #ids == 0 then
		ids = { result.carId }
		weights = { 1 }
	end
	local function pick(pool: { string }, w: { number }, avoid: string?): string
		local total = 0
		for i, id in pool do
			if id ~= avoid then
				total += w[i]
			end
		end
		local x = rng:NextNumber() * total
		for i, id in pool do
			if id ~= avoid then
				x -= w[i]
				if x <= 0 then
					return id
				end
			end
		end
		return pool[1]
	end
	-- au plus 8 modèles différents dans la partie rapide (chacun est construit une fois)
	local fast, fastW = {}, {}
	local seen = {}
	for _ = 1, 40 do
		if #fast >= 8 then
			break
		end
		local id = pick(ids, weights, nil)
		if not seen[id] then
			seen[id] = true
			table.insert(fast, id)
			table.insert(fastW, 1)
		end
	end
	local order = {}
	local prev: string? = nil
	for k = 1, dir.slots + 4 do
		local id = pick(fast, fastW, prev)
		order[k] = id
		prev = id
	end
	order[dir.slots] = result.carId
	-- voisines de la gagnante
	local byRarity = {}
	for _, id in ids do
		local car = CarConfig.byId[id]
		local r = car and RarityConfig.byId[car.rarity]
		table.insert(byRarity, { id = id, index = if r then r.index else 1 })
	end
	table.sort(byRarity, function(a, b)
		return a.index > b.index
	end)
	local rarest = byRarity[1] and byRarity[1].id or result.carId
	local commonest = byRarity[#byRarity] and byRarity[#byRarity].id or result.carId
	if level <= 3 and rarest ~= result.carId then
		order[dir.slots + 1] = rarest -- la suivante était une rare : « presque ! »
	elseif level >= 5 then
		order[dir.slots + 1] = commonest
		order[dir.slots - 1] = commonest
	end
	if order[dir.slots - 1] == result.carId then
		order[dir.slots - 1] = commonest
	end
	return order
end

-- Position du ruban (en places) à l'instant u (0..1) : départ très rapide, ralentissement long ;
-- pour les grandes raretés, un faux arrêt juste avant la gagnante puis la dernière bascule.
local function reelAt(u: number, dir: Direction, jitter: number): number
	local K = dir.slots
	if dir.tease <= 0 then
		return K * (1 - (1 - clamp01(u)) ^ dir.curve)
	end
	local u1, u2 = 0.84, 0.93
	local hold = K - dir.tease
	if u < u1 then
		return hold * (1 - (1 - u / u1) ^ dir.curve)
	elseif u < u2 then
		-- la voiture tremble au bord du portique : va-t-elle passer ?
		local k = (u - u1) / (u2 - u1)
		return hold + math.sin(k * math.pi * 3) * 0.015 * jitter + k * 0.05
	end
	local k = clamp01((u - u2) / (1 - u2))
	-- bascule : accélère puis se pose avec un léger dépassement
	local back = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2
	return lerp(hold + 0.05, K, back)
end

------------------------------------------------------------------ interface du plateau
local gui = Instance.new("ScreenGui")
gui.Name = "ReelGui"
gui.ScreenInsets = Enum.ScreenInsets.None -- encoches comprises (voir Cinematics)
gui.ResetOnSpawn = false
gui.DisplayOrder = 56
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function layer(name: string, z: number): Frame
	return Ui.new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z, Parent = gui })
end
local streakLayer = layer("Streaks", 1)
local vignetteLayer = layer("Vignette", 2)
local titleLayer = layer("Title", 3)
local glitchLayer = layer("Glitch", 4)
local flashLayer = layer("Flash", 5)
local wipeLayer = layer("Wipe", 6)

-- Vignette : bords assombris (et teintés pour les grandes raretés)
local EDGES = { { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), 90 }, { UDim2.fromScale(0, 0.8), UDim2.fromScale(1, 0.2), -90 }, { UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0 }, { UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180 } }
-- bords noirs (vignette), plus marqués quand la tension monte
local darkEdges: { Frame } = {}
for i, spec in EDGES do
	local f = Ui.new("Frame", { Position = spec[1], Size = spec[2], BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = vignetteLayer })
	Ui.new("UIGradient", { Rotation = spec[3], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = f })
	darkEdges[i] = f
end
local edgeFrames: { Frame } = {}
for i, spec in { { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), 90 }, { UDim2.fromScale(0, 0.8), UDim2.fromScale(1, 0.2), -90 }, { UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0 }, { UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180 } } do
	local f = Ui.new("Frame", { Position = spec[1], Size = spec[2], BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = vignetteLayer })
	Ui.new("UIGradient", { Rotation = spec[3], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = f })
	edgeFrames[i] = f
end

-- Bandes cinéma (format large) : entrent avec le plateau, se resserrent avec la tension,
-- s'affinent à l'arrêt et s'ouvrent quand la carte de choix arrive
local barTop = Ui.new("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 5, Parent = vignetteLayer }) :: Frame
local barBottom = Ui.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 5, Parent = vignetteLayer }) :: Frame
local function setBars(h: number)
	barTop.Size = UDim2.fromScale(1, h)
	barBottom.Size = UDim2.fromScale(1, h)
end

-- Traînées horizontales (flou de mouvement pendant le défilement rapide)
type Streak = { f: Frame, y: number, x: number, len: number, speed: number }
local streaks: { Streak } = {}
for i = 1, 16 do
	local f = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = streakLayer }, {
		Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	streaks[i] = { f = f, y = 0, x = 2, len = 0.2, speed = 1 }
end

-- Volet de transition : bandes diagonales qui balaient l'écran
local wipeBars: { Frame } = {}
for i = 1, 7 do
	local f = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.24, 2.4), Rotation = 18, BackgroundColor3 = if i % 2 == 0 then C(14, 15, 20) else C(24, 26, 34), BorderSizePixel = 0, Position = UDim2.fromScale(-0.4, 0.5), Parent = wipeLayer })
	Ui.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0, Parent = f })
	wipeBars[i] = f
end
-- k : 0 = ouvert à gauche, 1 = fermé (écran couvert), 2 = ouvert à droite
local function setWipe(k: number)
	for i, f in wipeBars do
		local lag = (i - 1) * 0.06
		local x: number
		if k <= 1 then
			local e = smooth(lag, lag + 0.58, k)
			x = lerp(-0.45, 0.02 + (i - 1) * 0.16, e)
		else
			local e = smooth(lag, lag + 0.58, k - 1)
			x = lerp(0.02 + (i - 1) * 0.16, 1.55 + (i - 1) * 0.16, e)
		end
		f.Position = UDim2.fromScale(x, 0.5)
	end
end
setWipe(0)

local flash = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = flashLayer }) :: Frame
local function flashScreen(color: Color3, strength: number, duration: number)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 1 - strength
	tween(flash, duration, { BackgroundTransparency = 1 })
end

-- Reflet d'objectif anamorphique : trait horizontal qui traverse l'écran au moment de la révélation
local function lensFlare(color: Color3, strength: number, duration: number, y: number?)
	local yy = y or 0.55
	local soft = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	local glow = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, yy), Size = UDim2.fromScale(0.3, 0.05), BackgroundColor3 = color, BackgroundTransparency = 1 - strength * 0.45, BorderSizePixel = 0, Parent = glitchLayer }, { Ui.new("UIGradient", { Transparency = soft }) })
	local core = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, yy), Size = UDim2.fromScale(0.2, 0.006), BackgroundColor3 = WHITE, BackgroundTransparency = 1 - strength, BorderSizePixel = 0, Parent = glitchLayer }, { Ui.new("UIGradient", { Transparency = soft }) })
	tween(core, duration, { Size = UDim2.fromScale(2.2, 0.002), BackgroundTransparency = 1 }, Enum.EasingStyle.Quart)
	tween(glow, duration * 1.3, { Size = UDim2.fromScale(1.6, 0.012), BackgroundTransparency = 1 }, Enum.EasingStyle.Quart)
	task.delay(duration * 1.4, function()
		glow:Destroy()
		core:Destroy()
	end)
end

------------------------------------------------------------------ titres
local TITLE_FONT = Enum.Font.GothamBlack

type Letter = { l: TextLabel, scale: UIScale, x: number, w: number }
-- Mot écrit lettre par lettre (chaque lettre est animable) centré à la hauteur y (part de l'écran)
local function letterRow(parent: Instance, text: string, y: number, height: number, color: Color3, stroke: number?): ({ Letter }, Frame)
	local vp = Workspace.CurrentCamera.ViewportSize
	local px = math.max(14, math.floor(vp.Y * height))
	local chars = {}
	for _, code in utf8.codes(text) do
		table.insert(chars, utf8.char(code))
	end
	local widths, total = {}, 0
	for i, ch in chars do
		local w = if ch == " " then px * 0.32 else TextService:GetTextSize(ch, px, TITLE_FONT, Vector2.new(9999, 9999)).X + px * 0.02
		widths[i] = w
		total += w
	end
	local row = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, y, 0), Size = UDim2.fromOffset(total, px), BackgroundTransparency = 1, Parent = parent }) :: Frame
	local out: { Letter } = {}
	local x = 0
	for i, ch in chars do
		local l = Ui.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + widths[i] / 2, px / 2), Size = UDim2.fromOffset(widths[i] * 1.4, px * 1.3), BackgroundTransparency = 1, Font = TITLE_FONT, TextSize = px, Text = ch, TextColor3 = color, Parent = row }) :: TextLabel
		if stroke and stroke > 0 then
			Ui.new("UIStroke", { Color = BLACK, Thickness = stroke, Parent = l })
		end
		local s = Ui.new("UIScale", { Parent = l }) :: UIScale
		table.insert(out, { l = l, scale = s, x = x + widths[i] / 2, w = widths[i] })
		x += widths[i]
	end
	return out, row
end

local function plainLine(parent: Instance, text: string, y: number, height: number, color: Color3): TextLabel
	return Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(0.8, height), Text = text, TextColor3 = color, Parent = parent }, 3)
end

------------------------------------------------------------------ session en cours
type Session = {
	token: number,
	result: any,
	rarity: any,
	level: number,
	dir: Direction,
	order: { string },
	startedAt: number,
	suspense: number,
	stopAt: number,
	visible: { [number]: Rig },
	lastIndex: number,
	lastTick: number,
	prevS: number,
	prevV: number,
	stopped: boolean,
	stopTime: number,
	anims: { (number, number) -> boolean },
	updates: { (number, number) -> () },
	camShot: (number, number) -> (CFrame, number),
	camCf: CFrame,
	fov: number,
	firstFrame: boolean,
	reduced: boolean,
	stageFx: { [string]: any },
	dof: DepthOfFieldEffect?,
	winner: Rig?,
	riser: Sound?,
	breath: boolean,
	calm: number, -- 0 → 1 quand la carte de choix arrive : les gros effets se retirent
	closing: boolean,
	prebuild: { string },
	-- apparition (après l'arrêt) : pose de la gagnante calculée depuis les courbes Blender
	revealDur: number,
	pose: { pod: number, yaw: number, drop: number, pitch: number },
	kickAt: number,
	kickAmp: number,
	pingAt: number,
	scanPhase: number,
	-- scène signature de la voiture (Signature) : jouée après l'apparition, avant la carte
	sceneDur: number,
	sceneAt: number,
	scene: Signature.Handle?,
	sceneTried: boolean,
	present: number,
	cleared: number,
	skipped: boolean, -- le joueur a passé la cinématique (CaptureReel.skip)
}
local current: Session? = nil
local token = 0

local function colorOf(rarity: any, i: number): Color3
	if rarity.index == 6 or rarity.index == 8 and false then
		return RAINBOW[(i % #RAINBOW) + 1]
	end
	return rarity.color
end

-- Anneau qui s'élargit au sol (SurfaceGui : un vrai cercle à bord constant)
local function floorRing(s: Session, color: Color3, radius: number, duration: number, delay: number?)
	local function go()
		local st = stage
		if not st or not current or current.token ~= s.token then
			return
		end
		local p = part(st.fx, { Size = Vector3.new(3, 0.1, 3), CFrame = at(0, 0.32, 0), Transparency = 1 })
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Top
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 8
		sg.LightInfluence = 0
		sg.Brightness = 3
		sg.Parent = p
		local ring = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = sg }, { Ui.corner(9999) })
		local stroke = Ui.stroke(color, 10)
		stroke.Parent = ring
		tween(p, duration, { Size = Vector3.new(radius * 2, 0.1, radius * 2) }, Enum.EasingStyle.Quart)
		tween(stroke, duration, { Transparency = 1, Thickness = 3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(duration + 0.05, function()
			p:Destroy()
		end)
	end
	if delay and delay > 0 then
		task.delay(delay, go)
	else
		go()
	end
end

local function emitter(s: Session, cf: CFrame, size: Vector3, props: { [string]: any }): ParticleEmitter
	local st = stage :: Stage
	local host = part(st.fx, { Size = size, CFrame = cf, Transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.Rate = 0
	e.LightEmission = 1
	e.LightInfluence = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	if s.reduced and props.Rate then
		e.Rate = props.Rate * 0.4
	end
	e.Parent = host
	return e
end

local function emit(s: Session, e: ParticleEmitter, n: number)
	e:Emit(math.max(1, math.floor(n * (if s.reduced then 0.4 else 1))))
end

-- Rayons de lumière depuis l'arrière de la voiture (Beams qui tournent lentement)
local function godRays(s: Session, count: number, length: number, colorFn: (number) -> Color3, width: number, speed: number)
	local st = stage :: Stage
	local hub = part(st.fx, { Size = Vector3.one, Transparency = 1, CFrame = at(0, 3.5, -5) })
	local a0 = Instance.new("Attachment")
	a0.Parent = hub
	local rays = {}
	for i = 1, count do
		local a1 = Instance.new("Attachment")
		a1.Parent = hub
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.FaceCamera = true
		b.Width0 = 0.4
		b.Width1 = 0
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 1
		b.Color = ColorSequence.new(colorFn(i))
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
		b.Parent = hub
		table.insert(rays, { a1 = a1, b = b, base = (i / count) * math.pi * 2 })
	end
	local born = os.clock()
	table.insert(s.updates, function(_t: number)
		local life = os.clock() - born
		local grow = 1 - (1 - math.min(1, life / 0.6)) ^ 3
		for i, r in rays do
			local ang = r.base + life * speed
			local len = length * grow * (0.75 + 0.25 * math.sin(life * 2 + i))
			r.a1.Position = Vector3.new(math.cos(ang) * len, math.sin(ang) * len, -2)
			r.b.Width1 = width * grow * (1 - s.calm * 0.6)
			if s.calm > 0 then
				r.b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 + 0.65 * s.calm), NumberSequenceKeypoint.new(1, 1) })
			end
		end
	end)
end

-- Éclair brisé du plafond jusqu'à la voiture
local function lightning(s: Session, color: Color3)
	local st = stage :: Stage
	local from = Vector3.new(math.random(-14, 14), 34, math.random(-12, 2))
	local to = Vector3.new(0, 3, 0)
	local prev = from
	for i = 1, 7 do
		local k = i / 7
		local p = from:Lerp(to, k)
		if i < 7 then
			p += Vector3.new(math.random() * 4 - 2, 0, math.random() * 4 - 2)
		end
		local len = (p - prev).Magnitude
		local seg = part(st.fx, { Material = Enum.Material.Neon, Color = color, Size = Vector3.new(0.35, 0.35, len), CFrame = ORIGIN * CFrame.lookAt((prev + p) / 2, p) })
		tween(seg, 0.28, { Transparency = 1, Size = Vector3.new(0.08, 0.08, len) })
		task.delay(0.3, function()
			seg:Destroy()
		end)
		prev = p
	end
	local _ = s
end

-- Cercle lumineux au-dessus de la voiture (auréole), vu de dessous et de dessus
local function halo(s: Session, color: Color3, y: number, radius: number): Part
	local st = stage :: Stage
	local p = part(st.fx, { Size = Vector3.new(radius * 2, 0.05, radius * 2), CFrame = at(0, y, 0), Transparency = 1 })
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 10
		sg.LightInfluence = 0
		sg.Brightness = 4
		sg.Parent = p
		local ring = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = sg }, { Ui.corner(9999) })
		Ui.stroke(color, 5).Parent = ring
	end
	local _ = s
	return p
end

------------------------------------------------------------------ titres par rareté
local function shineGradient(label: GuiObject, base: ColorSequence): UIGradient
	return Ui.new("UIGradient", { Color = base, Parent = label })
end

local function buildTitle(s: Session)
	titleLayer:ClearAllChildren()
	local r = s.rarity
	local level = s.level
	local word = Format.upper(r.name)
	local yWord, yName, yOdds = 0.13, 0.215, 0.268
	local group = Ui.new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = titleLayer }) :: CanvasGroup
	-- bandeau sombre derrière le titre (lisibilité sur tous les fonds)
	local band = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.195), Size = UDim2.fromScale(0, 0.21), BackgroundColor3 = BLACK, BackgroundTransparency = if s.sceneDur > 0 then 0.86 else 0.45, BorderSizePixel = 0, Parent = group })
	Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) }), Parent = band })
	tween(band, 0.35, { Size = UDim2.fromScale(0.9, 0.21) }, Enum.EasingStyle.Quint)

	local name = plainLine(group, s.result.name, yName, 0.06, WHITE)
	local nameScale = Ui.new("UIScale", { Scale = 0, Parent = name }) :: UIScale
	local odds = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, yOdds), Size = UDim2.fromScale(0.6, 0.034), Text = "", TextColor3 = Ui.tint(r.color, 1.35), TextTransparency = 1, Parent = group }, 2)
	odds.Text = "Chance : " .. Odds.oneIn(s.result.chance or 1) .. (if s.result.isNew then "   ·   NOUVELLE VOITURE !" else "")
	local oddsStroke = odds:FindFirstChildOfClass("UIStroke")
	if oddsStroke then
		oddsStroke.Transparency = 1
	end
	local function showName(delay: number)
		task.delay(delay, function()
			tween(nameScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(0.2, function()
				tween(odds, 0.3, { TextTransparency = 0 })
				if oddsStroke then
					tween(oddsStroke, 0.3, { Transparency = 0 })
				end
			end)
		end)
	end

	local vp = Workspace.CurrentCamera.ViewportSize
	if level <= 2 then
		-- Pastille simple qui saute
		local tag = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, yWord), Size = UDim2.fromScale(0.2, 0.055), BackgroundColor3 = r.color, Parent = group }, { Ui.corner(10), Ui.stroke(BLACK, 3) })
		plainLine(tag, word, 0.5, 0.8, WHITE).Size = UDim2.fromScale(0.9, 0.8)
		local sc = Ui.new("UIScale", { Scale = 0.4, Parent = tag }) :: UIScale
		tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		showName(0.08)
	elseif level == 3 then
		-- Lettres qui montent une à une, reflet bleu qui traverse
		local letters = letterRow(group, word, yWord, 0.075, WHITE, 3)
		for i, L in letters do
			L.l.TextTransparency = 1
			L.l.Position += UDim2.fromOffset(0, 30)
			task.delay((i - 1) * 0.035, function()
				tween(L.l, 0.3, { TextTransparency = 0, Position = L.l.Position - UDim2.fromOffset(0, 30) }, Enum.EasingStyle.Back)
			end)
			local g = shineGradient(L.l, ColorSequence.new({ ColorSequenceKeypoint.new(0, r.color), ColorSequenceKeypoint.new(0.45, r.color), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(0.55, r.color), ColorSequenceKeypoint.new(1, r.color) }))
			g.Offset = Vector2.new(-1, 0)
			task.delay(0.35 + i * 0.03, function()
				tween(g, 0.45, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			end)
		end
		showName(0.25)
	elseif level == 4 then
		-- Lettres qui tombent avec rebond, liseré violet lumineux
		local letters = letterRow(group, word, yWord, 0.085, r.color, 3.5)
		for i, L in letters do
			L.l.TextTransparency = 1
			local final = L.l.Position
			L.l.Position = final - UDim2.fromOffset(0, vp.Y * 0.12)
			L.l.Rotation = (if i % 2 == 0 then 1 else -1) * 25
			task.delay((i - 1) * 0.045, function()
				tween(L.l, 0.42, { TextTransparency = 0, Position = final, Rotation = 0 }, Enum.EasingStyle.Bounce)
			end)
			Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Ui.tint(r.color, 1.6), r.color), Parent = L.l })
		end
		showName(0.45)
	elseif level == 5 then
		-- Le mot s'écrase sur l'écran, éclat anamorphique, reflet or qui balaie en boucle
		local streak = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, yWord), Size = UDim2.fromScale(0.05, 0.012), BackgroundColor3 = Ui.tint(r.color, 1.7), BorderSizePixel = 0, Parent = group })
		Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = streak })
		tween(streak, 0.5, { Size = UDim2.fromScale(1.4, 0.006) }, Enum.EasingStyle.Quint)
		task.delay(0.6, function()
			tween(streak, 0.6, { BackgroundTransparency = 1 })
		end)
		local letters, row = letterRow(group, word, yWord, 0.1, WHITE, 4)
		local rs = Ui.new("UIScale", { Scale = 2.8, Parent = row }) :: UIScale
		row.Rotation = -4
		for _, L in letters do
			L.l.TextTransparency = 1
		end
		tween(rs, 0.16, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(row, 0.16, { Rotation = 0 })
		for _, L in letters do
			tween(L.l, 0.1, { TextTransparency = 0 })
			local g = shineGradient(L.l, ColorSequence.new({ ColorSequenceKeypoint.new(0, Ui.tint(r.color, 0.8)), ColorSequenceKeypoint.new(0.4, r.color), ColorSequenceKeypoint.new(0.5, C(255, 250, 225)), ColorSequenceKeypoint.new(0.6, r.color), ColorSequenceKeypoint.new(1, Ui.tint(r.color, 0.8)) }))
			g.Rotation = 20
			local x0 = (L.x / row.Size.X.Offset) * 2
			table.insert(s.updates, function(t: number)
				local cycle = (t * 0.7 - x0 * 0.25) % 1.6
				g.Offset = Vector2.new(cycle * 2.4 - 1.6, 0)
			end)
		end
		showName(0.35)
	elseif level == 6 then
		-- Lettres écartées qui se resserrent, doublées en rouge et cyan (aberration) qui se rejoignent,
		-- arc-en-ciel qui coule dans le mot
		local yy = yWord
		local main, row = letterRow(group, word, yy, 0.1, WHITE, 4)
		local red = letterRow(group, word, yy, 0.1, C(255, 60, 90), 0)
		local cyan = letterRow(group, word, yy, 0.1, C(60, 230, 255), 0)
		local width = row.Size.X.Offset
		local born = os.clock()
		for i, L in main do
			local hueG = Ui.new("UIGradient", { Color = ColorSequence.new(RAINBOW[1]), Rotation = 90, Parent = L.l })
			local base = L.l.Position
			local spread = (L.x - width / 2) * 1.8
			for _, copy in { red[i], cyan[i] } do
				copy.l.ZIndex = 0
				copy.l.TextTransparency = 0.25
			end
			table.insert(s.updates, function(_t: number)
				local life = os.clock() - born
				local k = 1 - (1 - math.min(1, life / 0.9)) ^ 4
				local off = spread * (1 - k)
				local ab = vp.Y * 0.012 * (1 - k) + vp.Y * 0.0025 * math.sin(life * 9)
				L.l.Position = base + UDim2.fromOffset(off, 0)
				L.l.TextTransparency = 1 - math.min(1, life / 0.35)
				red[i].l.Position = base + UDim2.fromOffset(off - ab, 0)
				cyan[i].l.Position = base + UDim2.fromOffset(off + ab, 0)
				red[i].l.TextTransparency = 0.35 + 0.65 * math.min(1, life / 1.6)
				cyan[i].l.TextTransparency = 0.35 + 0.65 * math.min(1, life / 1.6)
				local h = (i * 0.09 - life * 0.45) % 1
				hueG.Color = ColorSequence.new(Color3.fromHSV(h, 0.55, 1), Color3.fromHSV((h + 0.15) % 1, 0.75, 1))
			end)
		end
		showName(0.7)
	elseif level == 7 then
		-- Apparition en glitch : lettres qui sautent, caractères parasites, barres de balayage
		local letters = letterRow(group, word, yWord, 0.1, C(255, 60, 70), 4)
		local born = os.clock()
		local junk = { "#", "%", "@", "&", "?", "!", "/", "*" }
		for i, L in letters do
			local final = L.l.Text
			local base = L.l.Position
			table.insert(s.updates, function(_t: number)
				local life = os.clock() - born
				if life < 0.9 then
					local settled = life > 0.2 + i * 0.06
					L.l.Text = if settled or math.random() < 0.3 then final else junk[math.random(1, #junk)]
					L.l.Position = base + UDim2.fromOffset(math.random(-8, 8) * (1 - life), math.random(-5, 5) * (1 - life))
					L.l.TextColor3 = if math.random() < 0.15 then WHITE else C(255, 60, 70)
				else
					L.l.Text = final
					L.l.Position = base
					L.l.TextColor3 = if math.random() < 0.02 then WHITE else C(255, 60, 70)
				end
			end)
		end
		showName(0.9)
	else
		-- Divin : lettres qui naissent de la lumière une à une, rayons qui tournent derrière
		local raysFrame = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, yWord), Size = UDim2.fromScale(0.5, 0.5), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Parent = group }) :: Frame
		for i = 1, 10 do
			local bar = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.6, 0.05), Rotation = i * 18, BackgroundColor3 = C(255, 236, 170), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = raysFrame })
			Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }), Parent = bar })
			tween(bar, 0.8, { BackgroundTransparency = 0.2 })
		end
		table.insert(s.updates, function(t: number)
			raysFrame.Rotation = t * 12
		end)
		local letters = letterRow(group, word, yWord, 0.1, C(255, 246, 215), 3)
		for i, L in letters do
			L.l.TextTransparency = 1
			L.scale.Scale = 1.8
			Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, C(255, 205, 90)), Parent = L.l })
			task.delay(0.15 + (i - 1) * 0.08, function()
				tween(L.l, 0.5, { TextTransparency = 0 })
				tween(L.scale, 0.6, { Scale = 1 }, Enum.EasingStyle.Quint)
			end)
		end
		showName(0.9)
	end
end

------------------------------------------------------------------ mise en scène de l'arrêt
-- L'éclat : l'instant où les griffes s'ouvrent sur la voiture révélée (voir onStop plus bas).
-- Chaque rareté a sa propre composition.
local function onBurst(s: Session)
	local st = stage :: Stage
	local r = s.rarity
	local level = s.level
	local color = r.color
	local w = s.winner
	-- Commun : étincelles, cercle discret
	local dim = if st.kit then 0.42 else 0 -- néons du kit : grandes surfaces, on retient le halo
	for _, g in st.gate do
		g.Color = WHITE
		tween(g, 0.6, { Color = color:Lerp(BLACK, dim) })
	end
	st.pointer.Color = color
	st.ring.Color = color:Lerp(BLACK, dim)
	if w then
		w.rim.Color = WHITE
		tween(w.rim, 0.3, { Color = color:Lerp(BLACK, dim) })
		if w.mark then
			tween(w.mark, 0.3, { Color = color:Lerp(BLACK, dim * 0.6) })
		end
	end
	local sparks = emitter(s, at(0, 2.5, 0), Vector3.new(6, 1, 3), {
		Color = ColorSequence.new(WHITE, color),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 + level * 0.12), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.5, 1 + level * 0.12),
		Speed = NumberRange.new(10 + level * 3, 20 + level * 4),
		SpreadAngle = Vector2.new(70, 70),
		Drag = 3,
		Acceleration = Vector3.new(0, -20, 0),
		EmissionDirection = Enum.NormalId.Top,
	})
	emit(s, sparks, 18 + level * 14)
	floorRing(s, color, 10 + level * 3, 0.9)
	sfx(({ "ding", "chime", "chimes", "powered", "prize", "triumph", "bighit", "angels" })[level] or "ding", ({ 0.35, 0.45, 1, 1, 0.85, 0.85, 0.75, 8 })[level] or 0.35, 1, ({ 1.2, 1.5, 2.6, 3.5, 4.8, 5.5, 2, 6 })[level])
	sfx(if level >= 5 then "boom" elseif level >= 3 then "sub" else "low", if level < 3 then 0.3 else 0.45 + level * 0.05, if level == 7 then 0.8 else 1, 2.5)
	flashScreen(if level == 7 then C(255, 40, 60) else WHITE, math.min(0.9, 0.12 + level * 0.1), 0.25 + level * 0.08)

	-- Reflet qui glisse sur la carrosserie
	st.sweepLight.Color = Ui.tint(color, 1.5)
	st.sweepLight.Brightness = 6 + level
	st.sweep.CFrame = at(-15, 5.5, 10) * CFrame.lookAt(Vector3.zero, Vector3.new(15, -2.5, -10))
	local sweepBorn = os.clock()
	table.insert(s.updates, function(_t: number)
		local k = math.min(1, (os.clock() - sweepBorn) / 0.9)
		local x = lerp(-15, 15, k * k * (3 - 2 * k)) -- le reflet part et s'arrête en douceur
		st.sweep.CFrame = CFrame.lookAt(at(x, 5.5, 10).Position, at(0, 1.2, 0).Position)
		st.sweepLight.Brightness = (6 + level) * math.sin(k * math.pi)
	end)

	-- Lumière portée par la voiture
	st.carLight.Color = color
	if w then
		CarFactory.addEffect(w.car, r.id)
		-- les lumières d'effet de la voiture sont réglées pour le monde en plein jour : sur le plateau
		-- sombre elles délavent la carrosserie, on les garde en simple reflet coloré
		local car = w.car
		task.defer(function()
			for _, d in car:GetDescendants() do
				if d:IsA("Light") then
					d.Brightness *= 0.3
				end
			end
		end)
	end

	-- Reflet d'objectif à l'ouverture des griffes ; un second, plus doux, pour les grandes prises
	lensFlare(Ui.tint(color, 1.3), math.min(1, 0.55 + level * 0.06), 0.45 + level * 0.09)
	if level >= 5 then
		task.delay(0.5, function()
			if current == s then
				lensFlare(color, 0.6, 0.7, 0.5)
				sfx("shimmer", 0.35, 1.2, 1.5)
			end
		end)
	end

	-- Rare : halo au sol qui pulse, contre-jours à la couleur, cône de lumière coloré
	if level >= 3 then
		floorRing(s, Ui.tint(color, 1.4), 18, 1.2, 0.15)
		st.rimL.Color, st.rimR.Color = color, color
		tween(st.rimL, 0.4, { Brightness = 1.8 })
		tween(st.rimR, 0.4, { Brightness = 1.8 })
		st.beams[2].Color = ColorSequence.new(Ui.tint(color, 1.5))
	end
	-- Épique : traînée de rayons derrière la voiture, colonnes qui s'allument du centre vers les bords,
	-- poussière d'étoiles qui monte, mise au point sur la voiture
	if level >= 4 then
		godRays(s, 8 + (level - 4) * 3, 22 + level * 2, function(i)
			return if level == 6 then RAINBOW[(i % #RAINBOW) + 1] elseif level == 7 then (if i % 2 == 0 then C(255, 40, 60) else C(60, 0, 10)) else Ui.tint(color, 1.3)
		end, 3 + level * 0.4, if level == 7 then 0.6 else 0.25)
		local cols = st.cols
		for i, c in cols do
			local d = math.abs(i - (#cols + 1) / 2)
			task.delay(d * 0.045, function()
				if current == s then
					c.Color = WHITE
					tween(c, 0.4, { Color = if level == 6 then RAINBOW[(i % #RAINBOW) + 1] else color })
				end
			end)
		end
		local rise = emitter(s, at(0, 0.5, 0), Vector3.new(14, 0.2, 10), {
			Color = ColorSequence.new(Ui.tint(color, 1.5), color),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(1.6, 2.6),
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 2, 0),
			Rate = 18 + level * 6,
			EmissionDirection = Enum.NormalId.Top,
			Shape = Enum.ParticleEmitterShape.Box,
		})
		local _ = rise
		if s.dof then
			s.dof.InFocusRadius = 9
			tween(s.dof, 0.6, { FarIntensity = 0.5, NearIntensity = 0.6 })
		end
	end
	-- Légendaire : souffle d'implosion puis explosion de lumière dorée, onde de choc, braises
	-- qui montent, confettis or du plafond, double anneau
	if level >= 5 then
		floorRing(s, WHITE, 34, 1.3, 0.05)
		floorRing(s, color, 28, 1.6, 0.25)
		local embers = emitter(s, at(0, 0.5, -4), Vector3.new(60, 0.2, 20), {
			Color = ColorSequence.new(Ui.tint(color, 1.6), color),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(2.5, 4),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 1.5, 0),
			Rate = 40,
			EmissionDirection = Enum.NormalId.Top,
			Shape = Enum.ParticleEmitterShape.Box,
		})
		local _ = embers
		local confetti = emitter(s, at(0, 30, 0), Vector3.new(40, 0.2, 20), {
			Texture = "",
			Color = if level == 6 then ColorSequence.new(RAINBOW[1], RAINBOW[5]) else ColorSequence.new(color, WHITE),
			Size = NumberSequence.new(0.3),
			Lifetime = NumberRange.new(3.5, 4.5),
			Speed = NumberRange.new(2, 6),
			Acceleration = Vector3.new(0, -5, 0),
			RotSpeed = NumberRange.new(-300, 300),
			Rotation = NumberRange.new(0, 360),
			LightEmission = 0.3,
			EmissionDirection = Enum.NormalId.Bottom,
			Shape = Enum.ParticleEmitterShape.Box,
		})
		if level ~= 7 then
			emit(s, confetti, 140)
		end
		sfx("sparkle", 0.3, 1, 3.5, 0.3)
		for _, e in edgeFrames do
			e.BackgroundColor3 = color
			tween(e, 0.5, { BackgroundTransparency = 0.55 })
		end
	end
	-- Mythique : la silhouette noire se dévoile, rayons arc-en-ciel, hélice de lumière
	if level >= 6 then
		local helix = {}
		for i = 1, (if s.reduced then 10 else 22) do
			table.insert(helix, part(st.fx, { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Size = Vector3.one * 0.4, Color = RAINBOW[(i % #RAINBOW) + 1] }))
		end
		local born = os.clock()
		table.insert(s.updates, function(_t: number)
			local life = os.clock() - born
			local n = #helix
			for i, b in helix do
				local k = ((i / n) + life * 0.3) % 1
				local ang = k * math.pi * 5 + life * 2.2
				local rr = 7.5 - k * 3
				b.CFrame = at(math.cos(ang) * rr, 0.5 + k * 10, math.sin(ang) * rr)
				b.Transparency = 0.1 + k * 0.85
				if level == 7 then
					b.Color = if i % 2 == 0 then C(255, 30, 50) else C(40, 0, 8)
				end
			end
		end)
		sfx(if level == 7 then "thunder" else "shimmer", 0.6, 1, 4, 0.1)
	end
	-- Secret : éclairs rouges à répétition, écran qui grésille
	if level == 7 then
		for i = 0, 3 do
			task.delay(0.05 + i * 0.13, function()
				if current == s then
					lightning(s, if i % 2 == 0 then C(255, 40, 60) else C(255, 220, 230))
				end
			end)
		end
		local nextBolt = 1.2
		table.insert(s.updates, function(t: number)
			local since = t - s.stopTime
			if since > nextBolt then
				nextBolt = since + 0.9 + math.random() * 0.8
				lightning(s, C(255, 40, 60))
				sfx("thunder", 0.3, 1.1, 1.5)
				flashScreen(C(255, 40, 60), 0.25, 0.2)
			end
		end)
		for i = 1, 6 do
			local bar = Ui.new("Frame", { Size = UDim2.fromScale(1, 0.02), BackgroundColor3 = if i % 2 == 0 then C(255, 40, 60) else WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = glitchLayer })
			table.insert(s.updates, function(t: number)
				if math.random() < 0.08 then
					bar.Position = UDim2.fromScale(0, math.random())
					bar.Size = UDim2.fromScale(1, math.random() * 0.03)
					bar.BackgroundTransparency = 0.55
				else
					bar.BackgroundTransparency = math.min(1, bar.BackgroundTransparency + 0.12)
				end
				local _ = t
			end)
		end
		sfx("suck", 0.6, 1.2, 1)
	end
	-- Divin : le plateau devient blanc et or, auréole au-dessus de la voiture, pluie d'étoiles
	if level >= 8 then
		halo(s, C(255, 236, 170), 9.5, 3.2)
		tween(st.floor, 1.2, { Color = C(96, 76, 42) }) -- or sombre : un sol crème délavait toute l'image
		local stars = emitter(s, at(0, 30, 0), Vector3.new(30, 0.2, 18), {
			Color = ColorSequence.new(C(255, 240, 190)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.1) }),
			Lifetime = NumberRange.new(3, 4),
			Speed = NumberRange.new(5, 9),
			Rate = 30,
			EmissionDirection = Enum.NormalId.Bottom,
			Shape = Enum.ParticleEmitterShape.Box,
		})
		local _ = stars
		sfx("choir", 0.6, 1, 6, 0.2)
		sfx("boom", 0.8, 0.8, 2.5)
	end

	buildTitle(s)
end

------------------------------------------------------------------ apparition de la voiture (à l'arrêt)
-- Animée dans Blender (blender/showmotion.py → ShowMotion.reveal) : les griffes jaillissent du sol et se
-- referment sur l'ombre de la voiture, la colonne soulève le plateau, la voiture vrille pendant que le
-- rayon du scanner la dévoile de bas en haut, les lames de lumière montent en couronne ; puis les
-- griffes claquent en s'ouvrant (l'éclat, onBurst), les lames tombent en corolle et la voiture
-- redescend se caler sur ses suspensions. Durée par rareté : REVEAL.
local function resetProps(st: Stage)
	for _, c in st.claws do
		c.arm.Transparency = 1
		c.glow.Transparency = 1
	end
	for _, b in st.blades do
		b.Transparency = 1
	end
	for _, p in { st.liftCol, st.liftGlow, st.shock } do
		p.Transparency = 1
	end
	st.scanBar.Transparency = 1
	st.carLightPart.CFrame = at(0, 4, 0)
	if st.kit then
		ShowKit.place(st.ring, "Scan_Ring", at(0, 0.14, 0), Vector3.new(8.6, 2, 8.6))
		st.ring.Transparency = 0.2
	end
end

local function onStop(s: Session)
	local st = stage :: Stage
	local level = s.level
	local color = s.rarity.color
	local R = ShowMotion.reveal
	local dur = s.revealDur
	s.stopped = true
	s.kickAt, s.kickAmp = s.stopTime, 0.5
	if s.riser then
		tween(s.riser, 0.15, { Volume = 0 })
	end
	local big = level >= 3
	local liftAmp = if big then 3 else 1.5
	local turns = if big then 1 else 0.5 -- la courbe finit à 2 : deux tours, un seul pour les petites prises
	local bladeScale = if big then 1 + (level - 3) * 0.07 else 0.6
	local bladeCount = math.min(#st.blades, math.floor((if big then 5 + level else 6) * (if s.reduced then 0.6 else 1)))
	local glowColor = Ui.tint(color, 1.3)
	-- les néons du kit sont de grandes surfaces : on les assombrit, sinon le halo brûle toute l'image
	local softColor = color:Lerp(BLACK, 0.4)
	local function bladeColor(i: number): Color3
		local c = if level == 6 then RAINBOW[(i % #RAINBOW) + 1] elseif level == 7 then (if i % 2 == 0 then C(255, 40, 60) else C(90, 0, 16)) else color
		return c:Lerp(BLACK, 0.3)
	end

	-- prise : les griffes claquent sur l'ombre, la colonne démarre
	sfx("tick", 0.6, 0.55, 0.3)
	sfx("clack", 0.28, 0.8, 0.3)
	sfx("zip", 0.26 + level * 0.03, math.clamp(1.1 / dur, 0.6, 1.6), dur * BURST_AT + 0.15)
	for _, g in st.gate do
		g.Color = if st.kit then softColor else WHITE
	end
	for _, c in st.claws do
		c.arm.Transparency = 0
		c.glow.Transparency = 0
		c.glow.Color = softColor
	end
	if st.liftCol and st.liftGlow then
		st.liftCol.Transparency = 0
		st.liftGlow.Transparency = 0
		st.liftGlow.Color = softColor
	end
	if w then
		w.rim.Color = RIM_IDLE
	end
	st.carLight.Color = color
	local w = s.winner
	if w and w.highlight then
		w.highlight.OutlineColor = Ui.tint(color, 1.4)
		w.highlight.OutlineTransparency = 0
	end

	local scan = part(st.fx, { Name = "Scan", Material = Enum.Material.Neon, Color = glowColor, Transparency = 1 })
	local scanRing = ShowKit.piece("Scan_Ring", st.fx, { Color = glowColor, Material = Enum.Material.Neon, Transparency = 1 })
	local scanLight = Instance.new("PointLight")
	scanLight.Color = color
	scanLight.Range = 14
	scanLight.Brightness = 0
	scanLight.Parent = scan

	local burst, landed, unveiled = false, false, false
	local burstTime = 0
	local outline = 0
	table.insert(s.updates, function(t: number, dt: number)
		local since = t - s.stopTime
		local u = clamp01(since / dur)
		local claw = math.max(-0.22, curve(R.claw, u))
		local pod = curve(R.lift, u) * liftAmp
		local show = curve(R.show, u)
		local blade = curve(R.blade, u)
		local fan = curve(R.fan, u)
		local orbit = curve(R.orbit, u) * math.pi * 2
		local glowK = curve(R.burst, u)
		s.pose.pod = pod
		s.pose.yaw = curve(R.spin, u) * turns * math.pi * 2
		s.pose.drop = -0.16 * curve(R.squash, u)
		s.pose.pitch = math.rad(curve(R.pitch, u) * (if big then 5 else 3))

		-- griffes : jaillissent du sol (premier dixième), puis suivent le plateau
		-- ouvertes, elles se rétractent dans leur charnière : la voiture reste seule sur son podium
		local rise = -2.6 * (1 - smooth(0, 0.1, u))
		local hinge = lerp(CLAW_OPEN, CLAW_CLOSED, claw)
		local center = at(0, pod + rise, 0)
		local fold = if burst then smooth(0.16, 0.55, since - burstTime) else 0
		for _, c in st.claws do
			if fold >= 1 then
				c.arm.Transparency = 1
				c.glow.Transparency = 1
				continue
			end
			local cf = center * CFrame.Angles(0, c.yaw, 0) * CFrame.new(0, 0.55, CLAW_RADIUS) * CFrame.Angles(-hinge, 0, 0)
			ShowKit.place(c.arm, "Claw_Arm", cf, 1 - fold * 0.95)
			ShowKit.place(c.glow, "Claw_Glow", cf, 1 - fold * 0.95)
		end
		-- colonne de levage sous le plateau
		if st.liftCol and st.liftGlow then
			local cf = at(0, pod + 0.34, 0)
			ShowKit.place(st.liftCol, "Lift_Col", cf)
			ShowKit.place(st.liftGlow, "Lift_Glow", cf)
		end
		-- lames de lumière : montent en couronne, tournent, puis tombent en corolle
		for i, b in st.blades do
			if i > bladeCount or blade <= 0.001 then
				b.Transparency = 1
				continue
			end
			local a = (i / bladeCount) * math.pi * 2 + orbit
			local cf = at(0, -10 * bladeScale * (1 - blade), 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, BLADE_RADIUS) * CFrame.Angles(fan * math.rad(72), 0, 0)
			ShowKit.place(b, "Blade", cf, Vector3.new(0.5, bladeScale, 1))
			b.Color = bladeColor(i)
			b.Transparency = math.min(1, lerp(0.9, 0.35, clamp01(blade * 1.6)) + s.calm * 0.5)
		end
		-- lumière portée par la voiture
		st.carLightPart.CFrame = at(0, 4 + pod, 0)
		st.carLight.Brightness = (if burst then 0.35 + level * 0.1 else 0.15) + glowK * (1.2 + level * 0.25)

		-- l'ombre se dévoile : le rayon du scanner remonte la voiture, la couleur apparaît derrière lui
		local car = if w then w.car else nil
		local hl = if w then w.highlight else nil
		if hl and hl.Parent then
			if show <= 0 then
				if level == 7 then
					-- Secret : l'ombre grésille entre rouge, noir et blanc avant de céder
					local roll = math.random()
					hl.FillColor = if roll < 0.4 then C(255, 40, 60) elseif roll < 0.75 then BLACK else WHITE
				end
			else
				if not unveiled then
					unveiled = true
					hl.FillColor = WHITE
					if car then
						car:SetAttribute("Silhouette", false)
					end
				end
				hl.FillTransparency = clamp01(show) ^ 1.5
				if show >= 1 then
					outline = math.min(1, outline + dt / 0.7)
					hl.OutlineTransparency = outline
				end
			end
		end
		if car and car.Parent and show > 0 and show < 1 then
			local bcf, bsize = car:GetBoundingBox()
			local y = -bsize.Y / 2 + lerp(0.1, bsize.Y + 0.4, show)
			scan.Size = Vector3.new(bsize.X + 1.2, 0.08, bsize.Z + 1.2)
			scan.CFrame = bcf * CFrame.new(0, y, 0)
			scan.Transparency = 0.1 + show * 0.7
			scanLight.Brightness = 5 * (1 - show)
			if scanRing then
				ShowKit.place(scanRing, "Scan_Ring", CFrame.new((bcf * CFrame.new(0, y, 0)).Position), Vector3.new(7.3, 3, 7.3))
				scanRing.Transparency = 0.05 + show * 0.5
			end
		elseif show >= 1 then
			scan.Transparency = 1
			scanLight.Brightness = 0
			if scanRing then
				scanRing.Transparency = 1
			end
		end
		st.scanBar.Transparency = math.min(1, st.scanBar.Transparency + dt * 4)

		-- l'éclat : les griffes s'ouvrent
		if not burst and u >= BURST_AT then
			burst = true
			burstTime = since
			s.kickAt, s.kickAmp = t, 1
			onBurst(s)
		end
		-- onde de choc à hauteur du plateau
		if burst and st.shock then
			local k = clamp01((since - burstTime) / 0.55)
			local rad = lerp(7.5, 30 + level * 2, 1 - (1 - k) ^ 3)
			ShowKit.place(st.shock, "Scan_Ring", at(0, POD_TOP + pod + 0.6, 0), Vector3.new(rad, 6 * (1 - k) + 1, rad))
			st.shock.Color = WHITE:Lerp(color, k)
			st.shock.Transparency = if k >= 1 then 1 else 0.05 + k * 0.9
		end
		-- la voiture retombe sur ses suspensions
		if not landed and u >= LAND_AT then
			landed = true
			sfx("low", 0.4 + level * 0.04, 1.25, 0.8)
			floorRing(s, glowColor, 11 + level, 0.55)
			s.kickAt, s.kickAmp = t, 0.6
		end
	end)
end

-- Scène signature : le décor du plateau (portique, colonnes, lames, faisceaux) s'efface (k = 1) pour
-- laisser la place au décor de la voiture, puis revient.
local function clearStage(st: Stage, k: number)
	for _, p in st.decor do
		p.LocalTransparencyModifier = k
	end
	for _, b in st.beams do
		b.Enabled = k < 0.5
	end
	st.dust.Enabled = k < 0.5
	-- les projecteurs du studio ne doivent pas colorer le sol de la scène
	for _, l in st.decorLights do
		l.Enabled = k < 0.5
	end
end

------------------------------------------------------------------ caméra par rareté (après l'arrêt)
-- Rend (CFrame, champ de vision) à l'instant `since` après l'arrêt, depuis la position de fin de défilement.
local function presentShot(s: Session, since: number): (CFrame, number)
	local level = s.level
	local aim = at(0, 1.4, 0).Position
	local function orbit(dist: number, height: number, ang: number): Vector3
		return at(math.sin(ang) * dist * 0.75, height * 0.85, math.cos(ang) * dist * 0.75).Position
	end
	local e = 1 - (1 - math.min(1, since / 1.2)) ^ 3
	if level <= 2 then
		return CFrame.lookAt(orbit(lerp(30, 25, e), lerp(5.5, 4.6, e), math.sin(since * 0.4) * 0.15), aim), lerp(38, 36, e)
	elseif level == 3 then
		return CFrame.lookAt(orbit(lerp(30, 24, e), lerp(5.5, 4.2, e), e * 0.35 + since * 0.05), aim), 36
	elseif level == 4 then
		return CFrame.lookAt(orbit(lerp(30, 22, e), lerp(5.5, 2.6, e), -e * 0.6 - since * 0.06), aim + Vector3.new(0, 1, 0)), lerp(38, 40, e)
	elseif level == 5 then
		-- grue : de très bas (contre-plongée héroïque) vers une vue de trois-quarts haute
		local k = smooth(0, 2.6, since)
		return CFrame.lookAt(orbit(lerp(19, 24, k), lerp(1.4, 6.5, k), 0.25 + k * 0.7 + since * 0.03), aim + Vector3.new(0, lerp(2, 0.4, k), 0)), lerp(44, 36, k)
	elseif level == 6 then
		-- approche lente jusqu'au gros plan, puis tour autour de la voiture
		local k = smooth(0, 2.2, since)
		return CFrame.lookAt(orbit(lerp(28, 15.5, k), lerp(4.5, 2.6, k), since * 0.18), aim + Vector3.new(0, 0.6, 0)), lerp(38, 42, k)
	elseif level == 7 then
		-- caméra à l'épaule, cadre penché, secousses
		local shake = Vector3.new(math.noise(since * 6, 1) , math.noise(since * 6, 2), 0) * 0.35
		local cf = CFrame.lookAt(orbit(17, 2.8, -0.45 + since * 0.05) + shake, aim + Vector3.new(0, 0.8, 0))
		return cf * CFrame.Angles(0, 0, math.rad(-9)), 44
	end
	-- Divin : grue lente qui monte au-dessus de la voiture, sous l'auréole
	local k = smooth(0, 3, since)
	return CFrame.lookAt(orbit(lerp(26, 20, k), lerp(3, 11, k), since * 0.12), aim + Vector3.new(0, 1.5, 0)), lerp(40, 36, k)
end

------------------------------------------------------------------ boucle
local function update(s: Session, dt: number)
	local st = stage :: Stage
	local t = serverNow() - s.startedAt
	local camera = Workspace.CurrentCamera
	local level = s.level
	local dir = s.dir

	-- volet d'entrée
	if t < 0.75 then
		setWipe(if t < INTRO then 0.5 + t / INTRO * 0.5 else math.min(2, 1 + (t - INTRO) / 0.3))
	end

	-- scène signature : démarre quand l'apparition est finie, pilote la voiture, la caméra et l'ambiance
	if s.stopped and s.sceneDur > 0 then
		local sinceStop = t - s.stopTime
		local w = s.winner
		if not s.sceneTried and sinceStop >= s.sceneAt and w then
			s.sceneTried = true
			s.scene = Signature.start({
				carId = s.result.carId,
				level = level,
				color = s.rarity.color,
				reduced = s.reduced,
				duration = s.sceneDur,
				folder = st.fx,
				car = w.car,
				origin = at(0, POD_TOP + s.pose.pod, 0),
				sfx = sfx,
				flash = flashScreen,
				kick = function(amp: number)
					s.kickAt, s.kickAmp = serverNow() - s.startedAt, amp
				end,
			})
		end
		local scene = s.scene
		if scene and not scene.step(sinceStop - s.sceneAt, dt) then
			s.scene = nil
			scene = nil
		end
		local clear = if scene then scene.clear else 0
		if clear ~= s.cleared then
			s.cleared = clear
			clearStage(st, clear)
		end
		if w then
			local hide = if scene then scene.podHide else 0
			for _, p in podParts(w) do
				p.LocalTransparencyModifier = hide
			end
		end
	end

	-- construction progressive des voitures (2 par image) pour ne pas figer l'écran
	for _ = 1, 2 do
		local id = table.remove(s.prebuild)
		if not id then
			break
		end
		releaseRig(makeRig(id, st.model))
	end

	-- position du ruban
	local span = math.max(0.5, s.stopAt - REEL_START)
	local u = clamp01((t - REEL_START) / span)
	local sPos = if s.stopped then dir.slots else reelAt(u, dir, 1)
	local v = if dt > 0 then (sPos - s.prevS) / dt else 0
	local accel = if dt > 0 then (v - s.prevV) / dt else 0
	s.prevS, s.prevV = sPos, v
	local speedK = clamp01(math.abs(v) / 14)
	-- tension : monte dans le dernier tiers, plus fort pour les grandes raretés
	local tension = if s.stopped then 0 else smooth(0.5, 1, u) * dir.dim

	-- voitures visibles
	local first, last = math.floor(sPos) - 3, math.floor(sPos) + 3
	for k, rig in s.visible do
		if k < first or k > last then
			releaseRig(rig)
			s.visible[k] = nil
		end
	end
	local spin = t * lerp(0.2, 0.75, 1 - speedK)
	-- vrille de présentation : chaque voiture tourne sur son plateau au début du défilement, puis se
	-- cale de trois-quarts avant la fin (les nervures du plateau Blender rendent le mouvement lisible)
	local whirl = (1 - clamp01(u / 0.8)) ^ 2
	for k = math.max(1, first), math.min(#s.order, last) do
		local rig = s.visible[k]
		-- une demi-seconde après l'arrêt les voisines sont effacées : on les retire pour de bon (rendues
		-- transparentes, leur ombre noire se détachait encore sur le ciel clair des scènes signature)
		if k ~= dir.slots and (s.skipped or (s.stopped and t - s.stopTime > 0.45)) then
			if rig then
				releaseRig(rig)
				s.visible[k] = nil
			end
			continue
		end
		if not rig then
			rig = takeRig(s.order[k], st.model)
			shade(rig)
			s.visible[k] = rig
			if k == dir.slots then
				s.winner = rig
			end
		end
		local x = (sPos - k) * SPACING
		local center = 1 - clamp01(math.abs(x) / SPACING)
		-- présentation : la plaque tourne, la voiture suit ; légère plongée au freinage, petit
		-- rebond de suspension pendant la course
		-- trois-quarts avant tourné vers la caméra, léger balancement de la plaque en fin de course
		local yaw = -math.pi / 2 - 0.55 + math.sin(spin + k) * 0.18 * (1 - speedK) + whirl * (math.pi * 4 + k * 0.9)
		local tilt = math.clamp(-accel * 0.0025, -0.06, 0.06) * (1 - (if s.stopped then 1 else 0))
		local bob = math.sin(t * 9 + k) * 0.03 * speedK
		-- le plateau se soulève légèrement en passant sous le portique
		local pod = if st.kit then center * center * 0.28 else 0
		local pitch = 0
		if s.stopped and k == dir.slots then
			-- apparition : pose calculée depuis les courbes Blender (onStop), puis lent balancement
			local since = t - s.stopTime
			local pose = s.pose
			bob = pose.drop
			pod = pose.pod
			pitch = pose.pitch
			tilt = 0
			-- le balancement attend la fin de la scène signature (elle rend la voiture dans sa pose de départ)
			local swayAt = if s.sceneDur > 0 then s.sceneAt + s.sceneDur else s.revealDur
			yaw = -math.pi / 2 - 0.55 + pose.yaw + math.sin(math.max(0, since - swayAt) * 0.55) * 0.55
		end
		placeRig(rig, x, yaw, bob, tilt, pod, pitch)
		local scene = s.scene
		if scene and s.stopped and k == dir.slots then
			local c = scene.car
			rig.car:PivotTo(at(x + c.x, POD_TOP + pod + bob + c.y, c.z) * CFrame.Angles(0, yaw + c.yaw, 0) * CFrame.Angles(pitch + c.pitch, 0, 0) * CFrame.Angles(0, 0, c.roll))
			if c.hide ~= (rig :: any).sceneHide then
				(rig :: any).sceneHide = c.hide
				-- toutes les pièces du modèle, y compris celles ajoutées après coup (UnderGlow de rareté)
				for _, p in rig.car:GetDescendants() do
					if p:IsA("BasePart") then
						p.LocalTransparencyModifier = c.hide
					end
				end
				-- voiture escamotée par la scène : ses effets de rareté (faisceaux, particules) s'éteignent avec elle
				rig.car:SetAttribute("Silhouette", c.hide > 0.5)
			end
		end
		-- rim de la plaque : s'allume au centre
		if not (s.stopped and k == dir.slots) then
			if rig.mark then
				rig.rim.Color = RIM_IDLE:Lerp(C(165, 182, 240), center * 0.7)
				rig.mark.Color = MARK_IDLE:Lerp(C(150, 168, 235), center * center)
			else
				rig.rim.Color = RIM_IDLE:Lerp(WHITE, center * 0.8)
			end
		end
		-- les autres voitures s'effacent (Mythique+), ou s'assombrissent à l'arrêt
		if dir.fadeOthers and k ~= dir.slots then
			fade(rig, math.max(smooth(0.72, 0.95, u), if s.stopped then 1 else 0))
		elseif s.stopped and k ~= dir.slots then
			-- à l'arrêt les autres voitures quittent la scène : la gagnante reste seule avec la machinerie
			fade(rig, math.min(1, (t - s.stopTime) * 3))
		end
		-- grandes raretés : le liseré de la gagnante prend la couleur de sa rareté à la fin du ralentissement
		if dir.silhouette and k == dir.slots and not s.stopped and u > 0.55 and rig.highlight then
			rig.highlight.OutlineColor = s.rarity.color
			rig.highlight.OutlineTransparency = 0.2
		end
	end

	-- tic à chaque voiture qui passe sous le portique
	local idx = math.floor(sPos + 0.5)
	if idx ~= s.lastIndex and not s.stopped then
		s.lastIndex = idx
		local clock = os.clock()
		if clock - s.lastTick > 0.045 then
			s.lastTick = clock
			local slow = 1 - speedK
			local car = CarConfig.byId[s.order[idx]]
			Sfx.play("pass_" .. (if car then car.rarity else "Common"), 0.95 + slow * 0.15)
			if level >= 5 and slow > 0.6 then
				sfx("low", 0.25 + tension * 0.4, 1, 0.8) -- battement de cœur des grandes prises
			end
			for _, g in st.gate do
				g.Color = if st.kit then C(196, 210, 255) else WHITE
			end
			s.pingAt = clock
		end
	end
	if not s.stopped then
		-- néons du portique : flash à chaque voiture, puis respiration (courbe Blender cruise.pulse)
		local breath = if st.kit then C(70, 80, 122):Lerp(C(112, 126, 178), curve(ShowMotion.cruise.pulse, (t % 1.4) / 1.4)) else C(150, 160, 190)
		for _, g in st.gate do
			g.Color = g.Color:Lerp(breath, math.min(1, dt * 6))
		end
		-- rayon du scanner : balaie le portique, d'autant plus vite que les voitures défilent
		s.scanPhase += dt * (1.6 + speedK * 9)
		local gz = if st.kit then -10 else -8
		st.scanBar.CFrame = at(0, 1.3 + 12.2 * (0.5 - 0.5 * math.cos(s.scanPhase)), gz)
		st.scanBar.Color = st.gate[1].Color
		st.scanBar.Transparency = lerp(0.25, 0.6, speedK) + (1 - smooth(INTRO, 0.9, t))
		-- anneau au sol : une onde part du centre à chaque voiture qui passe (cruise.ring)
		if st.kit then
			local pu = clamp01((os.clock() - s.pingAt) / 0.42)
			local rad = lerp(8.4, 10.2, curve(ShowMotion.cruise.ring, pu))
			ShowKit.place(st.ring, "Scan_Ring", at(0, 0.14, 0), Vector3.new(rad, 1, rad))
			st.ring.Transparency = lerp(0.4, 0.92, pu)
			st.ring.Color = st.gate[1].Color
		end
		-- les deux projecteurs latéraux balaient l'estrade pendant le défilement rapide
		for i, a1 in st.beamEnds do
			if i ~= 2 then
				a1.WorldPosition = st.beamHome[i] + Vector3.new(math.sin(t * 1.9 + i * 2) * 7 * speedK, 0, math.cos(t * 1.3 + i) * 3 * speedK)
			end
		end
	elseif st.kit then
		st.ring.Transparency = math.max(0.5, st.ring.Transparency - dt * 2)
	end

	-- plateau : colonnes qui ondulent avec le défilement, tirets au sol qui filent
	local dimK = 1 - tension * 0.85
	if not s.stopped then
		for i, c in st.cols do
			local wave = 0.5 + 0.5 * math.sin(i * 0.9 - sPos * 2.2)
			local base = C(70, 85, 130):Lerp(C(150, 175, 255), wave * speedK)
			if level >= 5 then
				base = base:Lerp(s.rarity.color, tension) -- l'ambiance vire à la couleur de la rareté
			end
			c.Color = COL_OFF:Lerp(base, math.min(1, t * 2) * dimK)
		end
	elseif level <= 3 then
		for _, c in st.cols do
			c.Color = c.Color:Lerp(Ui.tint(s.rarity.color, 0.7), math.min(1, dt * 3))
		end
	end
	for _, c in st.colLights do
		local l = c:FindFirstChildOfClass("PointLight")
		if l then
			l.Color = c.Color
			l.Brightness = (if s.reduced then 0 else 1.2) * dimK
		end
	end
	for i, d in st.dashes do
		local x = ((i * 5.5 + sPos * SPACING) % 187) - 93.5
		d.CFrame = at(x, 0.17, 9.4)
		d.Size = Vector3.new(1 + speedK * 5, 0.08, 0.35)
		d.Transparency = 1 - speedK * 0.85 * dimK
	end

	-- éclairage
	local power = smooth(INTRO, 0.9, t)
	-- à l'arrêt, la clé baisse : les carrosseries claires ne doivent pas brûler sous le flash et le bloom
	st.spot.Brightness = (if s.stopped then 2.4 + level * 0.15 else 3.4 + tension * 3) * power
	st.spot.Color = WHITE:Lerp(Ui.tint(s.rarity.color, 1.5), if s.stopped or level < 5 then 0 else tension)
	st.fill.Brightness = 0.55 * power * (1 - tension * 0.7)
	if not s.stopped then
		st.rimL.Brightness = 1.6 * power * dimK
		st.rimR.Brightness = 1.6 * power * dimK
		st.rimL.Color, st.rimR.Color = C(120, 150, 255), C(255, 120, 200)
	end
	for i, b in st.beams do
		local side = i ~= 2
		local alpha = power * (if side then dimK else 1)
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.45 * alpha), NumberSequenceKeypoint.new(0.6, 1 - 0.14 * alpha), NumberSequenceKeypoint.new(1, 1 - 0.03 * alpha) })
	end
	st.dust.Rate = if s.reduced then 6 else 18

	-- ambiance du plateau (sombre, contrasté) ; la tension resserre et assombrit l'image
	local stageFx = s.stageFx
	stageFx.ccBrightness = -0.02 - tension * 0.08
	stageFx.ccContrast = 0.12 + tension * 0.25
	stageFx.ccSaturation = 0.08 - (if level >= 6 then tension * 0.5 else 0)
	stageFx.exposure = if s.stopped then (if level >= 8 then -0.4 elseif level >= 6 then -0.1 else 0.05) else 0.15 - tension * 0.25
	stageFx.ambient, stageFx.outdoor, stageFx.ccTint = C(18, 18, 24), C(22, 22, 30), WHITE
	if s.scene then
		stageFx.exposure = lerp(stageFx.exposure, s.scene.exposure, s.scene.clear)
		for key, v in s.scene.mood do
			stageFx[key] = v
		end
		-- le soleil du monde traverse la boîte du studio : on l'éteint pendant la scène, sinon elle
		-- change de luminosité avec l'heure du jour
		local st2 = s :: any
		st2.sunBase = st2.sunBase or game:GetService("Lighting").Brightness
		stageFx.brightness = st2.sunBase * (1 - s.scene.clear)
	elseif stageFx.brightness then
		stageFx.brightness = nil
	end
	if s.dof then
		-- caméra du plateau (s.camCf) : au début de l'image, camera.CFrame est encore celle du personnage
		s.dof.FocusDistance = (s.camCf.Position - at(0, 2, 0).Position).Magnitude
		if s.scene then
			-- scène signature : tout le décor de la voiture reste net
			s.dof.InFocusRadius = 50
			s.dof.FarIntensity = 0.1 * (1 - s.scene.clear)
			local sd = s :: any
			sd.nearBase = sd.nearBase or s.dof.NearIntensity
			s.dof.NearIntensity = sd.nearBase * (1 - s.scene.clear)
		elseif s.stopped then
			local sd = s :: any
			if sd.nearBase then
				s.dof.NearIntensity = sd.nearBase
				sd.nearBase = nil
			end
			-- mise au point serrée sur la gagnante : le décor part dans le flou
			s.dof.InFocusRadius = 7
			s.dof.FarIntensity = 0.6
		else
			s.dof.InFocusRadius = lerp(22, 10, tension)
			s.dof.FarIntensity = 0.25 + tension * 0.35
		end
	end
	for _, e in darkEdges do
		e.BackgroundTransparency = 0.45 - tension * 0.4
	end

	-- traînées horizontales du défilement rapide
	local vp = camera.ViewportSize
	for _, sk in streaks do
		if sk.x > 1.3 and speedK > 0.25 and not s.stopped then
			sk.x = -0.3 - math.random() * 0.5
			sk.y = math.random() * 0.8 + 0.1
			sk.len = 0.15 + math.random() * 0.35
			sk.speed = 2 + math.random() * 3
		end
		sk.x += sk.speed * dt * (0.4 + speedK * 1.6)
		sk.f.Position = UDim2.fromScale(sk.x, sk.y)
		sk.f.Size = UDim2.new(sk.len * (0.5 + speedK), 0, 0, math.max(1, vp.Y * 0.0025))
		sk.f.BackgroundTransparency = 1 - speedK * 0.55
	end

	-- caméra
	local camCf: CFrame
	local fov: number
	local barH: number
	if not s.stopped then
		barH = 0.095 * smooth(INTRO, INTRO + 0.5, t) + tension * 0.025
		local k = smooth(INTRO, 0.95, t)
		local dist = lerp(24, 20.5, tension) - (1 - speedK) * 0.8
		local height = lerp(4.6, 3.4, tension)
		local sway = math.sin(t * 0.45) * 1.4 * (1 - tension)
		local shake = Vector3.new(math.noise(t * 4, 3), math.noise(t * 4, 7), 0) * (0.05 + speedK * 0.12 + (if level >= 5 then tension * 0.18 else 0))
		local pos = at(sway, height, dist).Position + shake
		-- entrée : la caméra descend du haut du plateau
		local from = at(-14, 18, 44).Position
		camCf = CFrame.lookAt(from:Lerp(pos, 1 - (1 - k) ^ 3), at(0, 1.9 - tension * 0.4, 0).Position)
		fov = lerp(50, 44, k) - tension * 7 - (1 - speedK) * 2
	else
		local since = t - s.stopTime
		-- apparition : la caméra plonge en contre-plongée serrée sous la voiture qui monte (courbe
		-- Blender reveal.cam), puis recule vers le plan de présentation à l'ouverture des griffes
		local rv = s.revealDur
		camCf, fov = presentShot(s, math.max(0, since - rv * BURST_AT))
		if since < rv then
			local ru = since / rv
			local ck = clamp01(curve(ShowMotion.reveal.cam, ru))
			if ck > 0 then
				local side = if s.token % 2 == 0 then 1 else -1
				-- elle monte avec le plateau : vue de dessous, le plateau levé cacherait la voiture
				local low = CFrame.lookAt(at(side * 7.5, 1.7 + s.pose.pod * 0.85, 15.5).Position, at(0, 2 + s.pose.pod, 0).Position)
				camCf = camCf:Lerp(low, ck)
				fov = lerp(fov, 52, ck)
			end
			fov += curve(ShowMotion.reveal.fov, ru) * 5
		end
		local scene = s.scene
		if scene and scene.camW > 0 then
			camCf = camCf:Lerp(scene.camCf, scene.camW)
			fov = lerp(fov, scene.fov, scene.camW)
			-- les grands effets de rareté se retirent : la scène prend toute l'image
			s.calm = math.max(s.calm, scene.clear)
		end
		barH = lerp(0.12, 0.06, smooth(0, 0.6, since)) * (1 - smooth(s.present, s.present + 0.5, since))
		-- quand la carte de choix arrive : la voiture remonte dans le cadre (entre le titre et la carte),
		-- le titre du plateau s'efface pour ne pas doubler celui de la carte
		local c = smooth(s.present, s.present + 0.7, since)
		if c > 0 then
			camCf *= CFrame.Angles(math.rad(-7) * c, 0, 0)
			fov += 8 * c
			-- la carte de choix (HUD) passe devant les voiles et éclairs de l'écran du plateau
			gui.DisplayOrder = -1
			s.calm = math.max(s.calm, c)
			-- l'image se pose : voiles colorés des bords éteints, exposition baissée (sinon tout délave)
			for _, e in edgeFrames do
				e.BackgroundTransparency = math.max(e.BackgroundTransparency, lerp(0.55, 1, c))
			end
			s.stageFx.exposure -= 0.3 * c
			for _, ch in titleLayer:GetChildren() do
				if ch:IsA("CanvasGroup") then
					ch.GroupTransparency = math.max(ch.GroupTransparency, c)
				elseif ch:IsA("GuiObject") and c >= 0.99 then
					ch.Visible = false
				end
			end
		end
	end
	if s.firstFrame then
		s.firstFrame = false
		s.camCf, s.fov = camCf, fov
	end
	s.camCf = s.camCf:Lerp(camCf, math.min(1, dt * (if s.scene then 11 elseif s.stopped then 5 else 12)))
	s.fov += (fov - s.fov) * math.min(1, dt * 6)
	-- coup de caméra à l'arrêt : petit zoom sec et secousse qui retombent aussitôt
	local kick = if s.stopped then math.exp(-(t - s.kickAt) * 5) * s.kickAmp else 0
	local amp = 0.3 + level * 0.1
	camera.CFrame = s.camCf * CFrame.Angles(math.noise(t * 22, 11) * 0.03 * amp * kick, math.noise(t * 22, 13) * 0.03 * amp * kick, math.noise(t * 18, 17) * 0.02 * amp * kick)
	camera.Focus = at(0, 2, 0) -- le moteur donne la priorité (éclairage, détail) à la zone du plateau, loin du personnage
	camera.FieldOfView = s.fov - (2 + level * 0.8) * kick
	setBars(barH)

	-- respiration juste avant l'arrêt (Rare et plus) : la montée se coupe, souffle aspiré, puis le coup
	if not s.stopped and not s.breath and level >= 3 and t >= s.stopAt - 0.32 then
		s.breath = true
		if s.riser then
			tween(s.riser, 0.12, { Volume = 0 })
		end
		sfx("suck", 0.25 + level * 0.04, 1.3, 0.4)
	end

	-- arrêt
	if not s.stopped and t >= s.stopAt then
		s.stopTime = t
		onStop(s)
	end
	for _, f in s.updates do
		f(t, dt)
	end
end

------------------------------------------------------------------ API
-- Range le plateau d'une session (voitures rendues au stock, effets détruits). La gagnante n'est pas
-- gardée en stock : elle porte les effets de sa rareté.
local function teardown(s: Session)
	local st = stage
	RunService:UnbindFromRenderStep("CaptureReel")
	if s.scene then
		s.scene.stop()
		s.scene = nil
	end
	if st then
		clearStage(st, 0)
	end
	for _, rig in s.visible do
		if rig == s.winner then
			rig.car:Destroy()
			for _, p in podParts(rig) do
				p:Destroy()
			end
		else
			releaseRig(rig)
		end
	end
	s.visible = {}
	if st then
		st.model.Parent = nil
		st.fx:ClearAllChildren()
		resetProps(st)
	end
	AmbienceController.setStage(nil)
	if s.dof then
		s.dof:Destroy()
		s.dof = nil
	end
	titleLayer:ClearAllChildren()
	glitchLayer:ClearAllChildren()
	setBars(0)
	for _, e in edgeFrames do
		e.BackgroundTransparency = 1
	end
	for _, sk in streaks do
		sk.f.BackgroundTransparency = 1
	end
end

-- Lance la roulette. result : la voiture tirée par le serveur ; startedAt, suspense : horaire du serveur.
-- Rend une fonction qui ferme le plateau (avec le volet de sortie).
function CaptureReel.play(result: any, startedAt: number, suspense: number, sceneTime: number?): () -> ()
	if current then
		local old = current
		current = nil
		old.closing = true
		teardown(old)
	end
	token += 1
	local rarity = RarityConfig.byId[result.rarity] or RarityConfig.list[1]
	local level = rarity.index
	local dir = DIRECTION[level] or DIRECTION[1]
	local st = stage or buildStage()
	stage = st
	st.fx:ClearAllChildren()
	resetProps(st)
	st.floor.Color = FLOOR
	for _, c in st.cols do
		c.Color = COL_OFF
	end
	for _, g in st.gate do
		g.Color = WHITE
	end
	st.ring.Color = WHITE
	st.pointer.Color = WHITE
	st.carLight.Brightness = 0
	st.sweepLight.Brightness = 0
	st.beams[2].Color = ColorSequence.new(WHITE)
	local reduced = FxSettings.reduced()
	st.spot.Shadows = not reduced

	local order = buildOrder(result, dir, level)
	local prebuild = {}
	local seen = {}
	for _, id in order do
		if not seen[id] then
			seen[id] = true
			table.insert(prebuild, id)
		end
	end
	-- l'entrée du ruban d'abord (les premières voitures visibles sont construites en premier)
	table.sort(prebuild, function(a, b)
		return (table.find(order, a) or 0) > (table.find(order, b) or 0)
	end)

	local camera = Workspace.CurrentCamera
	local s: Session = {
		token = token,
		result = result,
		rarity = rarity,
		level = level,
		dir = dir,
		order = order,
		startedAt = startedAt,
		suspense = suspense,
		stopAt = suspense,
		visible = {},
		lastIndex = 0,
		lastTick = 0,
		prevS = 0,
		prevV = 0,
		stopped = false,
		stopTime = 0,
		anims = {},
		updates = {},
		camShot = presentShot,
		camCf = camera.CFrame,
		fov = camera.FieldOfView,
		firstFrame = true,
		reduced = reduced,
		stageFx = { ambient = C(18, 18, 24), outdoor = C(22, 22, 30), envDiffuse = 0.15, envSpecular = 0.4, atmoDensity = 0, atmoHaze = 0, atmoGlare = 0, raysIntensity = 0, bloomIntensity = 0.9, bloomSize = 28, bloomThreshold = 1.4, ccTint = WHITE },
		dof = nil,
		winner = nil,
		riser = nil,
		breath = false,
		calm = 0,
		closing = false,
		prebuild = prebuild,
		revealDur = REVEAL[level] or 1,
		pose = { pod = 0, yaw = 0, drop = 0, pitch = 0 },
		kickAt = 0,
		kickAmp = 0,
		pingAt = 0,
		scanPhase = 0,
		sceneDur = 0,
		sceneAt = (REVEAL[level] or 1) + SCENE_GAP,
		scene = nil,
		sceneTried = false,
		present = CaptureReel.presentTime(result, sceneTime),
		cleared = 0,
		skipped = false,
	}
	if sceneTime and sceneTime > 0 and Signature.has(result.carId) then
		s.sceneDur = sceneTime
	end
	current = s

	gui.Enabled = true
	gui.DisplayOrder = 56
	titleLayer:ClearAllChildren()
	glitchLayer:ClearAllChildren()
	for _, e in edgeFrames do
		e.BackgroundTransparency = 1
	end
	flash.BackgroundTransparency = 1
	setWipe(0)

	-- son : souffle d'entrée, puis montée de tension calée sur l'arrêt
	sfx("whoosh", 0.55, 0.9, 1)
	sfx("low", 0.35, 1.2, 1, INTRO)
	local riserLen = math.max(1, suspense - 0.6)
	if level >= 3 then
		local s2 = sfx(if level >= 5 then "riserLong" else "riser", 0.3 + level * 0.04, if level >= 5 then math.clamp(5.54 / riserLen, 0.75, 1.4) else math.clamp(3.16 / riserLen, 0.8, 1.6), riserLen + 0.2, 0.6)
		s.riser = s2
	end
	if level == 7 then
		sfx("suck", 0.7, 0.9, 1.2, math.max(0, suspense - 1.15))
	end

	-- on coupe sur le plateau à INTRO, caché par le volet
	task.delay(math.max(0, startedAt + INTRO - serverNow()), function()
		if current ~= s then
			return
		end
		st.model.Parent = Workspace
		AmbienceController.setStage(s.stageFx)
		if not reduced then
			local dof = Instance.new("DepthOfFieldEffect")
			dof.Name = "ReelFocus"
			dof.FarIntensity = 0.25
			dof.NearIntensity = 0.3
			dof.FocusDistance = 30
			dof.InFocusRadius = 22
			dof.Parent = Lighting
			s.dof = dof
		end
		-- les colonnes s'allument de gauche à droite avec un claquement
		sfx("clack", 0.18, 0.6, 0.25)
		sfx("clack", 0.14, 0.55, 0.25, 0.18)
	end)

	RunService:BindToRenderStep("CaptureReel", Enum.RenderPriority.Camera.Value + 2, function(dt)
		if current ~= s then
			return
		end
		if serverNow() - startedAt >= INTRO and st.model.Parent then
			update(s, dt)
		elseif serverNow() - startedAt < INTRO then
			setWipe(0.5 + math.max(0, serverNow() - startedAt) / INTRO * 0.5)
		end
	end)

	local closed = false
	return function()
		if closed then
			return
		end
		closed = true
		if current ~= s then
			return
		end
		s.closing = true
		gui.DisplayOrder = 56 -- le volet de sortie couvre tout, HUD compris
		-- volet de sortie, on rend la main sous le volet
		local born = os.clock()
		local conn: RBXScriptConnection
		silence(0.4)
		sfx("whoosh", 0.45, 1.1, 1)
		conn = RunService.RenderStepped:Connect(function()
			local k = (os.clock() - born) / 0.25
			if k < 1 then
				for i, f in wipeBars do
					local lag = (i - 1) * 0.04
					f.Position = UDim2.fromScale(lerp(-0.45, 0.02 + (i - 1) * 0.16, smooth(lag, lag + 0.6, k)), 0.5)
				end
				return
			end
			if current == s then
				current = nil
				teardown(s)
				Workspace.CurrentCamera.FieldOfView = 70
			end
			local k2 = (k - 1) * 0.25 / 0.35
			for i, f in wipeBars do
				local lag = (i - 1) * 0.05
				f.Position = UDim2.fromScale(lerp(0.02 + (i - 1) * 0.16, 1.55 + (i - 1) * 0.16, smooth(lag, lag + 0.6, k2)), 0.5)
			end
			if k2 >= 1.35 then
				conn:Disconnect()
				if current == nil then
					gui.Enabled = false
				end
			end
		end)
	end
end

-- Passe la cinématique : la roulette s'arrête tout de suite sur la gagnante, la scène signature est coupée et la
-- voiture est présentée ; la carte de choix peut arriver SKIP_TIME s plus tard. Rend faux s'il n'y a rien à passer
-- (plateau pas encore en place, fermeture en cours, déjà passé).
CaptureReel.SKIP_TIME = 0.6
function CaptureReel.skip(): boolean
	local s, st = current, stage
	if not s or not st or s.closing or s.skipped or not st.model.Parent then
		return false
	end
	s.skipped = true
	setWipe(2)
	if s.scene then
		s.scene.stop()
		s.scene = nil
	end
	s.sceneDur = 0
	if s.cleared ~= 0 then
		s.cleared = 0
		clearStage(st, 0)
	end
	local w = s.winner :: any
	if w then
		-- la scène a pu cacher la voiture ou son podium
		for _, p in podParts(w) do
			p.LocalTransparencyModifier = 0
		end
		if w.sceneHide and w.sceneHide > 0 then
			w.sceneHide = 0
			for _, p in w.car:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 0
				end
			end
			w.car:SetAttribute("Silhouette", false)
		end
	end
	-- on avance l'horloge de la session : l'arrêt (onStop) et l'apparition se jouent d'un trait
	local t = serverNow() - s.startedAt
	if not s.stopped then
		s.breath = true
		s.revealDur = math.min(s.revealDur, 0.5)
		s.startedAt -= math.max(0, s.stopAt - t)
		s.present = CaptureReel.SKIP_TIME
	else
		local since = t - s.stopTime
		if since < s.revealDur then
			s.startedAt -= s.revealDur - since
			since = s.revealDur
		end
		s.present = math.min(s.present, since)
	end
	return true
end

-- Vrai quand le plateau est en place : la cinématique peut être passée
function CaptureReel.ready(): boolean
	local s, st = current, stage
	return s ~= nil and st ~= nil and st.model.Parent ~= nil and not s.closing and not s.skipped
end

-- Vrai pendant que la roulette tient la caméra
function CaptureReel.active(): boolean
	return current ~= nil
end

local _ = { colorOf, ZoneConfig }
return CaptureReel
