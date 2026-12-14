--!strict
-- Suivi du crochet (barre de retour) et révélation de la voiture, avec une mise en scène
-- qui grandit avec la rareté. Puis choix GARDER / VENDRE envoyé au serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared.Config.Rarities)
local CarBuilder = require(Shared.CarBuilder)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Sfx = require(script.Parent.Sfx)

local Reveal = {}

local gui = Hud.gui

-- Voile plein écran pour les grandes raretés
local overlay = Ui.new("Frame", {
	Name = "RevealOverlay", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 1, ZIndex = 20, Parent = gui,
})

local window = Ui.panel({
	Name = "Reveal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.fromOffset(500, 380), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 30, Parent = gui,
})
local stroke = window:FindFirstChildOfClass("UIStroke") :: UIStroke
stroke.Thickness = 4

local glow = Ui.new("Frame", { Name = "Glow", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, ZIndex = 30, Parent = window }, { Ui.corner(14) })
local gradient: UIGradient = Ui.new("UIGradient", { Rotation = 90, Parent = glow })

local viewport: ViewportFrame = Ui.new("ViewportFrame", {
	Name = "Viewport", Size = UDim2.new(1, -20, 0, 190), Position = UDim2.fromOffset(10, 10),
	BackgroundTransparency = 1, ZIndex = 31, Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), Parent = window,
})
local vpCamera = Instance.new("Camera")
vpCamera.FieldOfView = 40
vpCamera.Parent = viewport
viewport.CurrentCamera = vpCamera

local mystery = Ui.label({ Name = "Mystery", Size = UDim2.new(1, 0, 0, 120), Position = UDim2.fromOffset(0, 50), Text = "?", TextColor3 = Color3.fromRGB(200, 130, 255), ZIndex = 32, Parent = window })
local rarityLabel = Ui.label({ Name = "Rarity", Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 200), Text = "", ZIndex = 32, Parent = window })
local nameLabel = Ui.label({ Name = "CarName", Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 240), Text = "", ZIndex = 32, Parent = window })
local valueLabel = Ui.label({ Name = "Value", Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 272), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(140, 240, 140), ZIndex = 32, Parent = window })

local buttons = Ui.new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 58), Position = UDim2.new(0, 10, 1, -66), ZIndex = 32, Visible = false, Parent = window })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = buttons })
local keepButton = Ui.button({ Name = "Keep", Text = "GARDER", Size = UDim2.new(0.47, 0, 1, 0), BackgroundColor3 = Ui.GREEN, ZIndex = 33, Parent = buttons }, function()
	Remotes.Decide:FireServer("keep")
end)
local sellButton = Ui.button({ Name = "Sell", Text = "VENDRE", Size = UDim2.new(0.47, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 140, 30), ZIndex = 33, Parent = buttons }, function()
	Remotes.Decide:FireServer("sell")
end)

-- Dernière capture, sous les stats
local lastCapture = Ui.label({
	Name = "LastCapture", Position = UDim2.new(0, 12, 0, 258), Size = UDim2.fromOffset(250, 22),
	Font = Ui.BODY, Text = "", TextXAlignment = Enum.TextXAlignment.Left, Parent = gui,
})

local spinConn: RBXScriptConnection? = nil
local revealToken = 0

local function showCar(carId: string)
	viewport:ClearAllChildren()
	vpCamera = Instance.new("Camera")
	vpCamera.FieldOfView = 40
	vpCamera.Parent = viewport
	viewport.CurrentCamera = vpCamera
	local model = CarBuilder.build(carId, false)
	model:PivotTo(CFrame.new())
	model.Parent = viewport
	local length = (model:GetAttribute("Length") :: number) or 9
	local angle = 0
	if spinConn then
		spinConn:Disconnect()
	end
	spinConn = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 0.8
		local dist = length * 1.25 + 2
		local pos = Vector3.new(math.sin(angle) * dist, length * 0.45 + 2, math.cos(angle) * dist)
		vpCamera.CFrame = CFrame.lookAt(pos, Vector3.new(0, 1.5, 0))
	end)
end

local function flash(color: Color3, strength: number, duration: number)
	overlay.BackgroundColor3 = color
	overlay.BackgroundTransparency = 1 - strength
	TweenService:Create(overlay, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

local function close()
	revealToken += 1
	window.Visible = false
	buttons.Visible = false
	if spinConn then
		spinConn:Disconnect()
		spinConn = nil
	end
	viewport:ClearAllChildren()
end

local function reveal(result: any, revealTime: number)
	revealToken += 1
	local token = revealToken
	local rarity = Rarities.byId[result.rarity]
	Hud.openPanel(nil)
	Hud.hideProgress()

	window.Visible = true
	buttons.Visible = false
	viewport.Visible = false
	mystery.Visible = true
	mystery.Text = "?"
	rarityLabel.Text = ""
	nameLabel.Text = ""
	valueLabel.Text = ""
	stroke.Color = Color3.fromRGB(160, 90, 255)
	glow.BackgroundColor3 = Color3.fromRGB(120, 60, 200)
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1))
	Sfx.play("reveal_build", 0.8 + rarity.index * 0.05)

	-- Phase 1 : suspense (le point d'interrogation tremble et change de couleur vers la rareté)
	local suspense = revealTime * 0.65
	local t0 = os.clock()
	while os.clock() - t0 < suspense and token == revealToken do
		local a = (os.clock() - t0) / suspense
		local shake = math.floor((2 + a * 10) * (if rarity.index >= 4 then 1.5 else 1))
		window.Position = UDim2.new(0.5, math.random(-shake, shake), 0.48, math.random(-shake, shake))
		mystery.TextColor3 = Color3.fromRGB(200, 130, 255):Lerp(rarity.color, a)
		glow.BackgroundColor3 = Color3.fromRGB(120, 60, 200):Lerp(rarity.color, a)
		mystery.Rotation = math.sin(os.clock() * 20) * 8 * a
		task.wait()
	end
	if token ~= revealToken then
		return
	end
	window.Position = UDim2.fromScale(0.5, 0.48)
	mystery.Rotation = 0

	-- Phase 2 : révélation
	mystery.Visible = false
	viewport.Visible = true
	showCar(result.carId)
	stroke.Color = rarity.color
	glow.BackgroundColor3 = rarity.color
	rarityLabel.Text = string.upper(rarity.name) .. (if result.secret then " · SECRET" else "")
	rarityLabel.TextColor3 = rarity.color
	nameLabel.Text = result.name
	valueLabel.Text = string.format("Valeur %s   ·   bonus de capture +%s", Ui.formatMoney(result.value), Ui.formatMoney(result.bonus))
	sellButton.Text = "VENDRE " .. Ui.formatMoney(result.value)

	flash(rarity.color, 0.15 + rarity.index * 0.1, 0.4 + rarity.index * 0.25)
	Sfx.play("reveal_" .. rarity.id)
	if rarity.index >= 5 then
		-- Légendaire / Mythique : arc-en-ciel ou or qui tourne, plusieurs flashs
		local colors = if rarity.id == "Mythic"
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 120)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(120, 80, 255)),
				ColorSequenceKeypoint.new(0.66, Color3.fromRGB(60, 220, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 220, 60)),
			})
			else ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 160, 20))
		gradient.Color = colors
		task.spawn(function()
			for i = 1, (if rarity.id == "Mythic" then 6 else 3) do
				if token ~= revealToken then
					return
				end
				gradient.Rotation = (gradient.Rotation + 60) % 360
				flash(rarity.color, 0.35, 0.5)
				task.wait(0.45)
			end
			while token == revealToken and window.Visible do
				gradient.Rotation = (gradient.Rotation + 2) % 360
				task.wait()
			end
		end)
	end
	local pop = Instance.new("UIScale")
	pop.Scale = 0.7
	pop.Parent = window
	TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.4, function()
		pop:Destroy()
	end)

	task.wait(0.4)
	if token == revealToken then
		buttons.Visible = true
		keepButton.Text = "GARDER"
	end
	lastCapture.Text = string.format("Dernière : %s (%s) %s", result.name, rarity.name, Ui.formatMoney(result.value))
	lastCapture.TextColor3 = rarity.color
end

Remotes.Hook.OnClientEvent:Connect(function(event)
	local phase = event.phase
	if phase == "flying" then
		Sfx.play("throw")
		Hud.showProgress("Lancer...")
	elseif phase == "hooked" then
		Sfx.play("hook")
		Hud.showProgress("Accroché !")
	elseif phase == "returning" then
		Hud.showProgress("Retour du véhicule ???", event.duration, event.startedAt)
	elseif phase == "missed" then
		Hud.hideProgress()
	elseif phase == "reveal" then
		task.spawn(reveal, event.result, event.revealTime)
	elseif phase == "done" then
		close()
	end
end)

return Reveal
