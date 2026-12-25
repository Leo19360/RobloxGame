--!strict
-- Tuto du nouveau joueur, une minute environ : aller lancer, lancer le crochet, garder la voiture, gagner de la Force.
-- Une consigne à la fois en haut de l'écran, une flèche sur le bouton à toucher ou un chemin jusqu'au tapis de la base.
-- Rien n'est sauvegardé : l'étape se déduit du profil (captures, Force), donc un joueur parti en route
-- reprend au bon endroit et un joueur déjà avancé ne voit jamais le tuto.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TrainingConfig = require(Shared.Config.TrainingConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local WorldLayout = require(Shared.WorldLayout)

local Panel = require(script.Parent.Panel)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)

local player = Players.LocalPlayer
local C = Color3.fromRGB
local GOLD = C(255, 214, 70)
local FORCE_GOAL = 20 -- 10 tractions sans cliquer
local PAD_NEAR = 170 -- studs : le bouton « Ma base » pose le joueur à 132 studs du tapis
local END_TIME = 10 -- secondes d'affichage du dernier message

local TutorialController = {}

local gui = UI.gui :: ScreenGui
local travel = gui:WaitForChild("TravelBar") :: Frame
local card = gui:WaitForChild("CarCard") :: Frame
local place = gui:WaitForChild("ZoneIndicator") :: GuiObject -- nom du lieu : la flèche des boutons du haut passe dessus
local toasts = gui:WaitForChild("Toasts") :: Frame

local running = false
local endsAt: number? = nil -- dernier message affiché jusqu'à cet instant
local cinematic = false

------------------------------------------------------------------ consigne et flèches
local H = 88
local bar = Ui.plate(C(56, 62, 92), H, { Name = "Tutorial", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(640, H), Visible = false, ZIndex = 35, Parent = gui })
local title = Ui.heavy({ Name = "Title", Position = UDim2.fromOffset(34, 8), Size = UDim2.new(1, -194, 0, 26), Text = "", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 36, Parent = bar }, 2.5)
local text = Ui.label({ Name = "Text", Position = UDim2.fromOffset(34, 35), Size = UDim2.new(1, -194, 0, 42), Text = "", Font = Ui.BODY, TextScaled = false, TextSize = 19, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 36, Parent = bar })
-- toute la hauteur de la plaque : assez grand pour le doigt sur téléphone
local skip: TextButton = Ui.new("TextButton", { Name = "Skip", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 136, 1, 0), ZIndex = 37, Parent = bar })
local skipPlate = Ui.plate(C(110, 118, 150), 48, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.new(1, -8, 0, 48), ZIndex = 37, Parent = skip })
local skipText = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.new(1, -34, 0, 20), Text = "PASSER", ZIndex = 38, Parent = skipPlate }, 2)

local pointer = Ui.art("pointer", GOLD, { Name = "TutorialPointer", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(68, 51), Visible = false, ZIndex = 60, Parent = gui })

-- Chemin au sol jusqu'au tapis de tir, avec une flèche au-dessus
local goal: Part = Ui.new("Part", { Name = "TutorialGoal", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one })
local stops: { Attachment } = {}
local lines: { Beam } = {}
for i = 1, 3 do
	stops[i] = Ui.new("Attachment", { Parent = goal })
	lines[i] = Ui.new("Beam", { Attachment0 = stops[i - 1], Attachment1 = stops[i], Color = ColorSequence.new(GOLD), Transparency = NumberSequence.new(0.2), LightEmission = 0.15, LightInfluence = 0, Width0 = 1.2, Width1 = 1.2, FaceCamera = true, Parent = goal })
end
local above: BillboardGui = Ui.new("BillboardGui", { Name = "TutorialArrow", Adornee = goal, AlwaysOnTop = true, LightInfluence = 0, Size = UDim2.fromScale(7, 7), Parent = goal })
Ui.art("pointer", GOLD, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.75), Rotation = -90, Parent = above })

local function root(): BasePart?
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- points : du prochain passage au but (3 au plus)
local function setPath(points: { Vector3 }?)
	local r = root()
	local from = r and r:FindFirstChild("RootAttachment")
	if points and from and from:IsA("Attachment") then
		goal.Position = points[#points]
		lines[1].Attachment0 = from
		for i, line in lines do
			line.Enabled = points[i] ~= nil
			stops[i].WorldPosition = points[i] or goal.Position
		end
		goal.Parent = Workspace
	else
		goal.Parent = nil
	end
end

-- Du portail au tapis : le podium des œufs et la piste de tir occupent le milieu de la base, on passe sur le côté
local SIDE = 28
local function padPath(base: CFrame, from: Vector3): { Vector3 }
	local at = base:PointToObjectSpace(from)
	local side = if at.X > 4 then SIDE else -SIDE
	local points = {}
	if at.Z < -30 then
		table.insert(points, Vector3.new(side, 0, -26))
	end
	if at.Z < 40 then
		table.insert(points, Vector3.new(side, 0, 44))
	end
	table.insert(points, TrainingConfig.PAD)
	for i, p in points do
		points[i] = base:PointToWorldSpace(p + Vector3.new(0, 1.5, 0))
	end
	return points
end

-- Flèche qui rebondit contre un bouton : dessous pour ceux du haut de l'écran, à sa gauche pour GARDER et LANCER
-- (au-dessus, elle cacherait le gain de la voiture ou le bouton AUTO)
local function pointAt(button: GuiObject?)
	pointer.Visible = button ~= nil
	if not button then
		return
	end
	local s = (gui:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	local centre = button.AbsolutePosition + button.AbsoluteSize / 2 - gui.AbsolutePosition
	local bounce = (38 + 9 * math.abs(math.sin(os.clock() * 5))) * s
	if button == UI.keepButton or button == UI.launchButton then
		pointer.Rotation = 180
		pointer.Position = UDim2.fromOffset((centre.X - button.AbsoluteSize.X / 2 - bounce - 12 * s) / s, centre.Y / s)
		return
	end
	pointer.Rotation = 90
	pointer.Position = UDim2.fromOffset(centre.X / s, (centre.Y + button.AbsoluteSize.Y / 2 + bounce) / s)
end

------------------------------------------------------------------ étapes
type Step = { id: string, title: string, text: string, button: GuiObject?, path: { Vector3 }? }

local function current(): Step?
	local r = root()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	if card.Visible then
		return { id = "keep", title = "3/4 · GARDE TA VOITURE", text = "Elle roule sur ta base et te rapporte de l'argent.", button = UI.keepButton }
	elseif State.data.stats.captures == 0 then
		if r and WorldLayout.inLaunchZone(r.Position) then
			return { id = "throw", title = "2/4 · LANCE LE CROCHET", text = if touch then "Touche LANCER, flèche tout en haut !" else "Clique quand la flèche est tout en haut !", button = if UI.launchButton.Visible then UI.launchButton else nil }
		end
		return { id = "go", title = "1/4 · VA LANCER", text = "Attrape ta première voiture ! Appuie sur « Lancer ».", button = travel:FindFirstChild("alley") :: GuiObject }
	end
	local force = (player:GetAttribute("Force") :: number?) or 0
	local base = player:GetAttribute("BaseIndex") :: number?
	if force >= FORCE_GOAL or not base then
		return nil
	end
	local head = "4/4 · GAGNE DE LA FORCE"
	if player:GetAttribute("TrainStart") then
		return { id = "pull", title = string.format("%s : %d / %d", head, math.floor(force), FORCE_GOAL), text = if touch then "Touche l'écran quand la voiture avance : Force en plus !" else "Clique quand la voiture avance : Force en plus !" }
	end
	local pivot = WorldLayout.baseCFrame(base)
	local pad = pivot:PointToWorldSpace(TrainingConfig.PAD)
	if r and (r.Position - pad).Magnitude < PAD_NEAR then
		return { id = "pad", title = head, text = "Suis la ligne jaune et arrête-toi sous la flèche.", path = padPath(pivot, r.Position) }
	end
	return { id = "base", title = head, text = "La Force ouvre de nouvelles zones. Appuie sur « Ma base ».", button = travel:FindFirstChild("base") :: GuiObject }
end

local toastsAt, placeAt = toasts.Position, place.Position
-- Feux et classement du Grand Prix : au même endroit que la consigne, ils attendent la fin du tuto
local function showRace(on: boolean)
	local overlay = gui:FindFirstChild("RaceOverlay") :: Frame?
	if overlay then
		overlay.Visible = on
	end
end
local function stop()
	running = false
	bar.Visible = false
	pointAt(nil)
	setPath(nil)
	toasts.Position, place.Position = toastsAt, placeAt
	showRace(not Panel.anyOpen())
end

function TutorialController.active(): boolean
	return running
end

skip.Activated:Connect(function()
	Sfx.play("click")
	stop()
end)

local setCinematic = UI.setCinematic
UI.setCinematic = function(on: boolean)
	setCinematic(on)
	cinematic = on
end

local lastId = ""
local function update()
	if not running then
		return
	end
	local step: Step? = nil
	if not endsAt then
		step = current()
		if not step then
			endsAt = os.clock() + END_TIME
			Sfx.play("reveal_Rare")
			skipText.Text = "OK"
			local zone = ZoneConfig.list[2]
			step = { id = "end", title = "BRAVO, TU SAIS JOUER !", text = string.format("Atteins %s de Force pour ouvrir la zone 2 et ses meilleures voitures !", Ui.formatNumber(zone.force)) }
		end
	elseif os.clock() > endsAt then
		stop()
		return
	end
	if step then
		if step.id ~= lastId then
			if lastId ~= "" and step.id ~= "end" then
				Sfx.play("pop")
			end
			lastId = step.id
			Ui.show(bar, 0.9)
		end
		title.Text, text.Text = step.title, step.text
		-- sous la flèche des boutons du haut ; pendant le lancer, à gauche de la jauge pour ne pas cacher son sommet
		local aside, under = step.id == "throw", step.id == "go" or step.id == "base"
		-- petit écran : texte plus gros, au moins 12 px réels
		local small = (gui:FindFirstChildOfClass("UIScale") :: UIScale).Scale < 0.7
		text.TextSize = if small then 24 else 19
		text.Size = UDim2.new(1, if small then -178 else -194, 0, if small then 58 else 42)
		bar.Size = UDim2.fromOffset(if aside then 470 else 640, if small then 106 else H)
		bar.Position = UDim2.new(0.5, if aside then -90 else 0, 0, if under then 136 elseif step.id == "keep" then 8 else 72)
	end
	-- pendant une cinématique ou sous une fenêtre, la consigne laisse la place ; la carte de la voiture la garde
	local shown = not Panel.anyOpen() and (not cinematic or (step ~= nil and step.id == "keep"))
	bar.Visible = shown
	showRace(false)
	pointAt(if shown and step then step.button else nil)
	setPath(if shown and step then step.path else nil)
	above.StudsOffsetWorldSpace = Vector3.new(0, 7 + math.abs(math.sin(os.clock() * 4)) * 1.5, 0)
end
RunService.RenderStepped:Connect(update)

-- Une seule fois, au premier état reçu du serveur
local first: RBXScriptConnection? = nil
local decided = false
first = State.observe(function(data)
	if decided then
		return
	end
	decided = true
	if first then
		first:Disconnect()
	end
	if data.rebirths == 0 and (data.force < FORCE_GOAL or data.stats.captures == 0) then
		toasts.Position = toastsAt + UDim2.fromOffset(0, 104)
		place.Position = placeAt - UDim2.fromOffset(0, 400)
		running = true
	end
end)

return TutorialController
