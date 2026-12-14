--!strict
-- Mini-jeu de tir à la corde. Appuie (clic, Espace, ou bouton TIRER) quand le curseur est dans la zone verte.
-- Le serveur décide si la traction est réussie et calcule la Force gagnée ; ici on ne fait qu'afficher.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Training = require(Shared.Config.Training)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)

local player = Players.LocalPlayer
local TrainingController = {}

local session: any = nil
local cooldownUntil = 0

------------------------------------------------------------------ Fenêtre du mini-jeu
local panel = Ui.panel({
	Name = "Training", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.fromOffset(560, 250), BackgroundColor3 = Ui.DARK, Visible = false, Parent = Hud.gui,
})
Ui.label({ Size = UDim2.new(1, -20, 0, 32), Position = UDim2.fromOffset(10, 6), Text = "TIR À LA CORDE", TextColor3 = Color3.fromRGB(255, 140, 70), Parent = panel })
local timerLabel = Ui.label({ Size = UDim2.fromOffset(90, 28), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Text = "20 s", Font = Ui.BODY, Parent = panel })

-- Barre de la corde : gauche = toi, droite = l'adversaire
local ropeBar = Ui.new("Frame", { Name = "Rope", Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 48), BackgroundColor3 = Color3.fromRGB(60, 40, 40), Parent = panel }, { Ui.corner(8) })
Ui.new("Frame", { Name = "MySide", Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = Color3.fromRGB(50, 120, 70), Parent = ropeBar }, { Ui.corner(8) })
Ui.new("Frame", { Name = "Center", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = ropeBar })
local ropeMarker = Ui.new("Frame", { Name = "Marker", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 38), BackgroundColor3 = Color3.fromRGB(255, 60, 60), ZIndex = 3, Parent = ropeBar }, { Ui.corner(6), Ui.stroke(Color3.new(0, 0, 0), 2) })
Ui.label({ Size = UDim2.fromOffset(60, 18), Position = UDim2.new(0, 0, 1, 2), Text = "TOI", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, Parent = ropeBar })
Ui.label({ Size = UDim2.fromOffset(100, 18), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 1, 2), Text = "ADVERSAIRE", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Right, Parent = ropeBar })

-- Barre de rythme
local rhythm = Ui.new("Frame", { Name = "Rhythm", Size = UDim2.new(1, -40, 0, 34), Position = UDim2.fromOffset(20, 104), BackgroundColor3 = Color3.fromRGB(45, 48, 62), ClipsDescendants = true, Parent = panel }, { Ui.corner(8) })
local zoneFrame = Ui.new("Frame", { Name = "Zone", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.3, 1), BackgroundColor3 = Color3.fromRGB(70, 220, 100), Parent = rhythm }, { Ui.corner(6) })
local cursor = Ui.new("Frame", { Name = "Cursor", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3, Parent = rhythm }, { Ui.stroke(Color3.new(0, 0, 0), 1.5) })

local feedback = Ui.label({ Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 142), Text = "", Parent = panel })
local pullButton = Ui.button({ Name = "Pull", Text = "TIRER !", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(240, 62), BackgroundColor3 = Color3.fromRGB(255, 120, 30), Parent = panel }, function()
	TrainingController.pull()
end)
Ui.label({ Size = UDim2.fromOffset(120, 20), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Text = "Espace / clic", Font = Ui.BODY, TextColor3 = Color3.fromRGB(170, 175, 195), Parent = panel })

------------------------------------------------------------------ Récapitulatif
local summary = Ui.panel({
	Name = "TrainingSummary", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(420, 250), BackgroundColor3 = Ui.DARK, Visible = false, Parent = Hud.gui,
})
local sumTitle = Ui.label({ Size = UDim2.new(1, -20, 0, 44), Position = UDim2.fromOffset(10, 10), Text = "", Parent = summary })
local sumGain = Ui.label({ Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 60), Text = "", TextColor3 = Color3.fromRGB(255, 140, 70), Parent = summary })
local sumTotal = Ui.label({ Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 100), Text = "", Font = Ui.BODY, Parent = summary })
local levelBar = Ui.new("Frame", { Size = UDim2.new(1, -40, 0, 18), Position = UDim2.fromOffset(20, 134), BackgroundColor3 = Color3.fromRGB(50, 52, 66), Parent = summary }, { Ui.corner(6) })
local levelFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 140, 70), Parent = levelBar }, { Ui.corner(6) })
local levelText = Ui.label({ Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 156), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(200, 205, 220), Parent = summary })
Ui.button({ Text = "OK", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(140, 44), BackgroundColor3 = Ui.GREEN, Parent = summary }, function()
	summary.Visible = false
end)

------------------------------------------------------------------ Logique
function TrainingController.pull()
	if not session or Workspace:GetServerTimeNow() < session.startedAt then
		return
	end
	Remotes.Train:FireServer("pull")
	local pop = TweenService:Create(pullButton, TweenInfo.new(0.08), { Size = UDim2.fromOffset(228, 58) })
	pop:Play()
	pop.Completed:Once(function()
		pullButton.Size = UDim2.fromOffset(240, 62)
	end)
end

function TrainingController.isActive(): boolean
	return session ~= nil
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not session then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		TrainingController.pull()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
		TrainingController.pull()
	end
end)

local function setRope(progress: number)
	ropeMarker.Position = UDim2.fromScale(0.5 - progress * 0.5, 0.5)
end

Remotes.Train.OnClientEvent:Connect(function(event)
	if event.phase == "start" then
		session = event
		summary.Visible = false
		Hud.openPanel(nil)
		panel.Visible = true
		Hud.launchButton.Visible = false
		zoneFrame.Size = UDim2.fromScale(event.zoneWidth, 1)
		zoneFrame.Position = UDim2.fromScale(event.zone, 0)
		setRope(0)
		feedback.Text = "Prêt..."
		feedback.TextColor3 = Ui.WHITE
	elseif event.phase == "update" and session then
		session.progress = event.progress
		session.zone = event.zone
		zoneFrame.Position = UDim2.fromScale(event.zone, 0)
		setRope(event.progress)
		if event.hit then
			Sfx.play("pull", 1 + math.random() * 0.2)
			feedback.Text = "Bien tiré !"
			feedback.TextColor3 = Color3.fromRGB(90, 240, 120)
		else
			Sfx.play("click", 0.6)
			feedback.Text = "Raté..."
			feedback.TextColor3 = Color3.fromRGB(255, 100, 90)
		end
	elseif event.phase == "end" then
		session = nil
		panel.Visible = false
		cooldownUntil = os.clock() + (event.cooldown or 0)
		if event.cancelled then
			return
		end
		Sfx.play(if event.won then "reveal_Epic" else "fail")
		sumTitle.Text = if event.won then "VICTOIRE !" else "Temps écoulé"
		sumTitle.TextColor3 = if event.won then Color3.fromRGB(90, 240, 120) else Color3.fromRGB(255, 200, 80)
		sumGain.Text = string.format("+%d Force", event.gain)
		sumTotal.Text = string.format("Force totale : %s  ·  précision %d %%", Ui.formatNumber(event.force), math.floor(event.accuracy * 100))
		local lo = Training.forceForLevel(event.level)
		local hi = Training.forceForLevel(event.level + 1)
		levelFill.Size = UDim2.fromScale(math.clamp((event.force - lo) / (hi - lo), 0, 1), 1)
		levelText.Text = (if event.levelUp then "Niveau supérieur ! " else "") .. string.format("Niveau %d  ·  %d / %d Force", event.level, event.force, hi)
		summary.Visible = true
		task.delay(6, function()
			summary.Visible = false
		end)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if not session then
		return
	end
	local t = Workspace:GetServerTimeNow()
	local elapsed = t - session.startedAt
	if elapsed < 0 then
		timerLabel.Text = string.format("%d s", session.duration)
		return
	end
	cursor.Position = UDim2.fromScale(Training.cursor(elapsed, session.period), 0)
	-- l'adversaire tire : on prédit le recul entre deux messages du serveur
	session.progress = math.max(-1, session.progress - session.drift * dt)
	setRope(session.progress)
	timerLabel.Text = string.format("%d s", math.max(0, math.ceil(session.duration - elapsed)))
end)

------------------------------------------------------------------ Stations : seule la tienne est utilisable
local function setupStation(station: Instance)
	local base = station:FindFirstChild("Base")
	local prompt = base and base:FindFirstChild("TrainPrompt") :: ProximityPrompt?
	local indicator = base and base:FindFirstChild("Indicator")
	local label = indicator and indicator:FindFirstChild("Text") :: TextLabel?
	if not prompt or not label then
		return
	end
	local mine = station:GetAttribute("OwnerId") == player.UserId
	prompt.Enabled = mine
	if not mine then
		label.Text = "TIR À LA CORDE"
		label.TextColor3 = Color3.fromRGB(200, 200, 210)
		return
	end
	local left = cooldownUntil - os.clock()
	if session then
		label.Text = "ALLEZ !"
	elseif left > 0 then
		label.Text = string.format("REPOS %d s", math.ceil(left))
		label.TextColor3 = Color3.fromRGB(255, 200, 80)
	else
		label.Text = "PRÊT : ENTRAÎNE-TOI !"
		label.TextColor3 = Color3.fromRGB(90, 240, 120)
	end
end

task.spawn(function()
	while true do
		local map = Workspace:FindFirstChild("Map")
		local plots = map and map:FindFirstChild("Plots")
		if plots then
			for _, plot in plots:GetChildren() do
				local station = plot:FindFirstChild("TrainingStation")
				if station then
					setupStation(station)
				end
			end
		end
		task.wait(0.5)
	end
end)

return TrainingController
