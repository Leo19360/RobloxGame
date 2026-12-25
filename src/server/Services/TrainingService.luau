--!strict
-- Force et tir à la corde (serveur).
-- * Entraînement : un joueur sur le tapis de tir de SA base s'entraîne tout seul. Le serveur compte
--   les tractions avec TrainingConfig.cycle (même horloge que l'animation des clients) et ajoute la
--   Force du palier à chaque traction. Attributs du joueur : Force, TrainLevel, TrainStart.
-- * Amélioration : Remotes.Train("upgrade") ou l'invite du panneau de la station ; payée en argent.
-- * Accès aux zones : chaque zone demande une Force minimale (ZoneConfig.force). Un mur de force
--   barre l'entrée de chaque zone (les clients le rendent traversable pour les zones qu'ils ont
--   débloquées) et le serveur ramène devant le mur un joueur qui serait passé quand même.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local WorldLayout = require(Shared.WorldLayout)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local TrainingConfig = require(Shared.Config.TrainingConfig)

local PlayerDataService = require(script.Parent.PlayerDataService)
local PerksService = require(script.Parent.PerksService)
local BaseService = require(script.Parent.BaseService)

local TrainingService = {}

-- tapped : numéro de la dernière bulle touchée ou ratée (une bulle ne compte qu'une fois) ; combo : TrainingConfig.comboMult
type Session = { start: number?, credited: number, tapped: number, combo: number }
local sessions: { [Player]: Session } = {}
local lastUpgrade: { [Player]: number } = {}
local lastPushBack: { [Player]: number } = {}

local TICK = 0.2

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

local function fmt(n: number): string
	return require(game:GetService("ReplicatedStorage").Shared.Format).number(n)
end

------------------------------------------------------------------ entraînement
local function stopSession(player: Player, session: Session)
	if session.start then
		session.start = nil
		session.credited = 0
		player:SetAttribute("TrainStart", nil)
	end
end

-- Le joueur s'arrête sur le tapis : l'entraînement commence. (Son client le place au centre, face à la voiture :
-- TrainingController.holdPlace. Le serveur ne le téléporte pas : traverser le tapis en courant l'arrêtait net.)
local START_SPEED = 4 -- studs/s
local function startSession(player: Player, session: Session, root: BasePart)
	local v = root.AssemblyLinearVelocity
	if Vector2.new(v.X, v.Z).Magnitude > START_SPEED then
		return
	end
	local now = workspace:GetServerTimeNow()
	session.start = now
	session.credited = 0
	session.tapped = 0
	session.combo = 0
	player:SetAttribute("TrainCombo", 0)
	player:SetAttribute("TrainStart", now)
end

-- Ajoute de la Force telle quelle (achat, pass de combat, pilote en double) et annonce les zones ouvertes
function TrainingService.give(player: Player, profile: PlayerDataService.Profile, amount: number)
	local before = ZoneConfig.unlockedFor(profile.force)
	profile.force += amount
	player:SetAttribute("Force", profile.force)
	local after = ZoneConfig.unlockedFor(profile.force)
	for i = before + 1, after do
		local zone = ZoneConfig.list[i]
		Remotes.Notify:FireClient(player, string.format("Zone %d débloquée : %s !", zone.index, zone.name), zone.color)
	end
	PlayerDataService.changed(player)
end

-- Force que ce joueur gagnerait en tant de minutes de tir à la corde
function TrainingService.minutes(profile: PlayerDataService.Profile, minutes: number): number
	return math.floor(TrainingConfig.perMinute(profile.trainLevel, PerksService.forceMult(profile)) * minutes)
end

-- Force d'une traction : × les bonus du joueur et le boost du serveur (panneau admin, attribut ServerForceBoost)
local function addForce(player: Player, profile: PlayerDataService.Profile, amount: number)
	local boost = workspace:GetAttribute("ServerForceBoost")
	TrainingService.give(player, profile, amount * PerksService.forceMult(profile) * (if type(boost) == "number" and boost > 1 then boost else 1))
end

local TAP_TOLERANCE = 0.3 -- retard accepté d'un clic
local function updateTraining(player: Player, now: number)
	local session = sessions[player]
	local profile = PlayerDataService.get(player)
	local base = BaseService.baseOf(player)
	local root = rootOf(player)
	if not session or not profile then
		return
	end
	if not base or not root then
		stopSession(player, session)
		return
	end
	local pivot = base:GetAttribute("Pivot") :: CFrame
	local onPad = TrainingConfig.onPad(pivot:PointToObjectSpace(root.Position))
	if not onPad then
		stopSession(player, session)
		return
	end
	if not session.start then
		startSession(player, session, root)
		return
	end
	-- bulles disparues sans être touchées (on laisse au clic le temps d'arriver) : le combo redescend d'un cran chacune
	local gone = TrainingConfig.bubblesGone(now - (session.start :: number) - TAP_TOLERANCE - 0.1)
	while session.tapped < gone do
		session.tapped += 1
		session.combo = TrainingConfig.comboMiss(session.combo)
		player:SetAttribute("TrainCombo", session.combo)
	end
	local cycle = TrainingConfig.cycle(now - (session.start :: number))
	if cycle.pulls > session.credited then
		local tier = TrainingConfig.tier(profile.trainLevel)
		addForce(player, profile, tier.gain * (cycle.pulls - session.credited))
		PlayerDataService.track(player, "train", cycle.pulls - session.credited)
		session.credited = cycle.pulls
	end
end

-- Bulle : le client envoie l'instant de son clic ; le serveur vérifie qu'une bulle était là et qu'elle n'a pas déjà servi.
local function tap(player: Player, clickTime: number)
	local session = sessions[player]
	local profile = PlayerDataService.get(player)
	if not session or not session.start or not profile then
		return
	end
	local now = workspace:GetServerTimeNow()
	local t = if clickTime > now + 0.05 or now - clickTime > TAP_TOLERANCE then now else clickTime
	local bubble = TrainingConfig.bubble(t - session.start :: number)
	if not bubble or bubble <= session.tapped then
		return
	end
	local mult = TrainingConfig.comboMult(session.combo) -- celui affiché sur la bulle
	session.tapped = bubble
	session.combo = TrainingConfig.comboHit(session.combo)
	player:SetAttribute("TrainCombo", session.combo)
	addForce(player, profile, TrainingConfig.tier(profile.trainLevel).gain * (mult - 1))
end

------------------------------------------------------------------ amélioration
function TrainingService.upgrade(player: Player)
	local now = os.clock()
	if now - (lastUpgrade[player] or 0) < 0.5 then
		return
	end
	lastUpgrade[player] = now
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	local nextTier = TrainingConfig.tiers[profile.trainLevel + 1]
	if not nextTier then
		Remotes.Notify:FireClient(player, "Ton tir à la corde est déjà au niveau maximum !", Color3.fromRGB(255, 214, 90))
		return
	end
	if profile.money < nextTier.cost then
		Remotes.Notify:FireClient(player, string.format("Il te manque %s $ pour le niveau %d (%s).", fmt(nextTier.cost - profile.money), nextTier.level, nextTier.name), Color3.fromRGB(255, 120, 100))
		return
	end
	profile.money -= nextTier.cost
	profile.trainLevel = nextTier.level
	player:SetAttribute("Money", profile.money)
	player:SetAttribute("TrainLevel", profile.trainLevel)
	-- Nouvelle voiture : le passage en cours recommence depuis le départ
	local session = sessions[player]
	if session and session.start then
		session.start = workspace:GetServerTimeNow()
		session.credited = 0
		session.tapped = 0 -- le combo continue
		player:SetAttribute("TrainStart", session.start)
	end
	Remotes.Notify:FireClient(player, string.format("Tir à la corde niveau %d : %s !", nextTier.level, nextTier.name), Color3.fromRGB(120, 230, 140))
	PlayerDataService.changed(player)
end

------------------------------------------------------------------ murs de force des zones
local GATE_HEIGHT = 70

local function gateZ(index: number): number
	local zNear = WorldLayout.zoneSpan(index)
	return zNear + 1
end

local function buildGates(alley: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "ForceGates"
	for index = 2, ZoneConfig.count do
		local zone = ZoneConfig.list[index]
		local z = gateZ(index)
		local model = Instance.new("Model")
		model.Name = "ForceGate" .. index
		model:SetAttribute("Zone", index)
		model:SetAttribute("Force", zone.force)
		local wall = Instance.new("Part")
		wall.Name = "Wall"
		wall.Anchored = true
		wall.CanCollide = true
		wall.CanQuery = false
		wall.CanTouch = false
		wall.CastShadow = false
		wall.Material = Enum.Material.ForceField
		wall.Color = zone.color
		wall.Transparency = 0.15
		wall.Size = Vector3.new(WorldLayout.ISLAND_HALF * 2 + 40, GATE_HEIGHT, 1)
		wall.CFrame = CFrame.new(0, GATE_HEIGHT / 2 - 2, z)
		wall.Parent = model
		-- Voile coloré : le champ de force se voit de loin, sous tous les angles
		local veil = Instance.new("Part")
		veil.Name = "Veil"
		veil.Anchored = true
		veil.CanCollide = false
		veil.CanQuery = false
		veil.CanTouch = false
		veil.CastShadow = false
		veil.Material = Enum.Material.SmoothPlastic
		veil.Color = zone.color
		veil.Transparency = 0.78
		veil.Size = Vector3.new(WorldLayout.ISLAND_HALF * 2 + 40, GATE_HEIGHT, 0.6)
		veil.CFrame = wall.CFrame * CFrame.new(0, 0, 0.6)
		veil.Parent = model
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanQuery = false
		glow.CanTouch = false
		glow.CastShadow = false
		glow.Material = Enum.Material.Neon
		glow.Color = zone.color
		glow.Size = Vector3.new(WorldLayout.ISLAND_HALF * 2 + 40, 0.5, 0.5)
		glow.CFrame = CFrame.new(0, 0.6, z)
		glow.Parent = model
		-- Panneau au-dessus de la route, lisible des deux côtés
		local sign = Instance.new("Part")
		sign.Name = "LockSign"
		sign.Anchored = true
		sign.CanCollide = false
		sign.CanQuery = false
		sign.CanTouch = false
		sign.Transparency = 1
		sign.Size = Vector3.new(30, 9, 0.2)
		sign.CFrame = CFrame.new(0, 11, z + 0.8)
		sign.Parent = model
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.CanvasSize = Vector2.new(900, 270)
			gui.LightInfluence = 0
			gui.Parent = sign
			local box = Instance.new("Frame")
			box.Size = UDim2.fromScale(1, 1)
			box.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
			box.BackgroundTransparency = 0.15
			box.Parent = gui
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 26)
			corner.Parent = box
			local stroke = Instance.new("UIStroke")
			stroke.Color = zone.color
			stroke.Thickness = 8
			stroke.Parent = box
			local lines = {
				{ string.format("ZONE %d VERROUILLÉE", index), 0.06, 0.4, zone.color:Lerp(Color3.new(1, 1, 1), 0.35) },
				{ "FORCE REQUISE : " .. fmt(zone.force), 0.46, 0.3, Color3.fromRGB(255, 255, 255) },
				{ "Entraîne-toi au tir à la corde dans ta base", 0.78, 0.17, Color3.fromRGB(200, 205, 220) },
			}
			for _, l in lines do
				local t = Instance.new("TextLabel")
				t.BackgroundTransparency = 1
				t.Position = UDim2.fromScale(0.04, l[2] :: number)
				t.Size = UDim2.fromScale(0.92, l[3] :: number)
				t.Font = Enum.Font.FredokaOne
				t.TextScaled = true
				t.TextColor3 = l[4] :: Color3
				t.Text = l[1] :: string
				t.Parent = box
			end
		end
		model.Parent = folder
	end
	folder.Parent = alley
end

-- Un joueur au-delà du mur d'une zone qu'il n'a pas débloquée est ramené devant le mur.
local function guardZones(player: Player, now: number)
	local profile = PlayerDataService.get(player)
	local root = rootOf(player)
	-- un admin téléporté vers une zone par le panneau (AdminService.tpZone) passe les murs
	if not profile or not root or player:GetAttribute("AdminZonePass") then
		return
	end
	local locked = ZoneConfig.unlockedFor(profile.force) + 1
	if locked > ZoneConfig.count then
		return
	end
	local z = gateZ(locked)
	if root.Position.Z < z - 1 and math.abs(root.Position.X) < WorldLayout.ISLAND_HALF + 20 then
		local character = player.Character
		if character then
			character:PivotTo(CFrame.lookAt(Vector3.new(root.Position.X, math.max(root.Position.Y, 4), z + 10), Vector3.new(root.Position.X, math.max(root.Position.Y, 4), z + 40)))
		end
		if now - (lastPushBack[player] or 0) > 3 then
			lastPushBack[player] = now
			local zone = ZoneConfig.list[locked]
			Remotes.Notify:FireClient(player, string.format("Il te faut %s de Force pour la zone %d. Entraîne-toi dans ta base !", fmt(zone.force), locked), zone.color)
		end
	end
end

------------------------------------------------------------------ démarrage
function TrainingService.init(alley: Instance)
	buildGates(alley)
	Remotes.Train.OnServerEvent:Connect(function(player, action, value)
		if action == "upgrade" then
			TrainingService.upgrade(player)
		elseif action == "tap" and typeof(value) == "number" and value == value then
			tap(player, value)
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < TICK then
			return
		end
		acc = 0
		local now = workspace:GetServerTimeNow()
		local clock = os.clock()
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("Loaded") then
				updateTraining(player, now)
				guardZones(player, clock)
			end
		end
	end)
end

function TrainingService.onLoaded(player: Player, profile: PlayerDataService.Profile)
	sessions[player] = { start = nil, credited = 0, tapped = 0, combo = 0 }
	player:SetAttribute("Force", profile.force)
	player:SetAttribute("TrainLevel", profile.trainLevel)
end

function TrainingService.onLeave(player: Player)
	sessions[player] = nil
	lastUpgrade[player] = nil
	lastPushBack[player] = nil
end

return TrainingService
