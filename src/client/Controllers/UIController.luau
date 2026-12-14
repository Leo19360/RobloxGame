--!strict
-- Interface minimale de la phase 1 : argent et voitures possédées, indicateur de zone, bouton LANCER
-- avec jauge, barre du treuil, fenêtre GARDER / VENDRE, déplacements rapides et messages.
-- Maquette pensée pour 1280 x 720, mise à l'échelle pour les téléphones et les grands écrans.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local GameConfig = require(Shared.Config.GameConfig)
local CarFactory = require(Shared.CarFactory)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)

local player = Players.LocalPlayer

local UI = {}

local gui: ScreenGui = Ui.new("ScreenGui", {
	Name = "MainHUD", ResetOnSpawn = false, IgnoreGuiInset = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
UI.gui = gui
local scale: UIScale = Ui.new("UIScale", { Parent = gui })
local function rescale()
	local size = Workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.5, 1.3)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

------------------------------------------------------------------ stats (haut gauche)
local stats = Ui.panel({ Name = "Stats", Size = UDim2.fromOffset(240, 118), Position = UDim2.fromOffset(12, 62), BackgroundTransparency = 0.12, Parent = gui })
Ui.padding(10).Parent = stats
Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = stats })
local moneyLabel = Ui.label({ Name = "Money", Size = UDim2.new(1, 0, 0, 40), Text = "0 $", TextColor3 = Color3.fromRGB(120, 240, 120), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = stats })
local carsLabel = Ui.label({ Name = "Cars", Size = UDim2.new(1, 0, 0, 26), Text = "0 voiture", TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = stats })
local incomeLabel = Ui.label({ Name = "Income", Size = UDim2.new(1, 0, 0, 20), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(255, 220, 120), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = stats })
local lastLabel = Ui.label({ Name = "LastCar", Size = UDim2.fromOffset(300, 22), Position = UDim2.fromOffset(14, 186), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, Parent = gui })

local function refreshMoney()
	moneyLabel.Text = Ui.formatMoney((player:GetAttribute("Money") :: number?) or 0)
	local n = (player:GetAttribute("CarCount") :: number?) or 0
	carsLabel.Text = string.format("%d voiture%s", n, if n > 1 then "s" else "")
end
player:GetAttributeChangedSignal("Money"):Connect(refreshMoney)
player:GetAttributeChangedSignal("CarCount"):Connect(refreshMoney)
refreshMoney()
State.observe(function(data)
	incomeLabel.Text = if data.income > 0 then string.format("+%s $/s sur ta base", Ui.formatNumber(data.income)) else "Garde des voitures pour gagner de l'argent"
end)

------------------------------------------------------------------ indicateur de zone (haut centre)
local zonePill = Ui.panel({ Name = "ZoneIndicator", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(380, 44), BackgroundColor3 = Ui.DARK, Parent = gui })
local zoneStroke = zonePill:FindFirstChildOfClass("UIStroke") :: UIStroke
zoneStroke.Thickness = 3
local zoneText = Ui.label({ Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 5), Text = "", Parent = zonePill })

function UI.setZone(text: string, color: Color3?)
	zoneText.Text = text
	zoneStroke.Color = color or Color3.fromRGB(70, 75, 95)
	zonePill.Visible = text ~= ""
end

------------------------------------------------------------------ messages
local toasts = Ui.new("Frame", { Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 112), Size = UDim2.fromOffset(600, 200), BackgroundTransparency = 1, Parent = gui })
Ui.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = toasts })
local toastOrder = 0
function UI.notify(text: string, color: Color3?)
	toastOrder += 1
	local t = Ui.label({ Size = UDim2.fromOffset(600, 30), Text = text, Font = Ui.BODY, TextColor3 = color or Ui.WHITE, LayoutOrder = toastOrder, Parent = toasts })
	local items = {}
	for _, c in toasts:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(items, c)
		end
	end
	if #items > 4 then
		items[1]:Destroy()
	end
	task.delay(3.5, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			task.wait(0.4)
			t:Destroy()
		end
	end)
end
Remotes.Notify.OnClientEvent:Connect(function(text: string, color: Color3?)
	UI.notify(text, color)
end)

------------------------------------------------------------------ bouton LANCER et jauge (bas centre)
local launchButton = Ui.button({ Name = "Launch", Text = "LANCER", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(230, 74), BackgroundColor3 = Color3.fromRGB(255, 120, 30), Parent = gui }, function() end)
launchButton.Visible = false
UI.launchButton = launchButton
local hint = Ui.label({ Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -158), Size = UDim2.fromOffset(560, 26), Font = Ui.BODY, Text = "", Parent = gui })
function UI.setHint(text: string)
	hint.Text = text
end

local gaugeFrame = Ui.panel({ Name = "Gauge", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -100), Size = UDim2.fromOffset(560, 46), BackgroundColor3 = Ui.DARK, Visible = false, Parent = gui })
local segments = Ui.new("Frame", { Name = "Segments", BackgroundTransparency = 1, Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), ClipsDescendants = true, Parent = gaugeFrame })
local needle = Ui.new("Frame", { Name = "Needle", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 6, 1, 14), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3, Parent = gaugeFrame }, { Ui.corner(3), Ui.stroke(Color3.new(0, 0, 0), 2) })

local function buildSegments(range: number)
	segments:ClearAllChildren()
	local span = range - GameConfig.MIN_RANGE
	for _, zone in ZoneConfig.list do
		local a = math.clamp((zone.from - GameConfig.MIN_RANGE) / span, 0, 1)
		local b = math.clamp((zone.to - GameConfig.MIN_RANGE) / span, 0, 1)
		if b > a then
			local seg = Ui.new("Frame", { Size = UDim2.new(b - a, -2, 1, 0), Position = UDim2.new(a, 1, 0, 0), BackgroundColor3 = zone.color, Parent = segments }, { Ui.corner(6) })
			Ui.label({ Size = UDim2.new(1, -6, 0.7, 0), Position = UDim2.new(0, 3, 0.15, 0), Text = tostring(zone.index), TextColor3 = Color3.new(1, 1, 1), Parent = seg })
		end
	end
end
buildSegments(GameConfig.rangeFor(nil))

function UI.setGauge(visible: boolean, g: number?)
	gaugeFrame.Visible = visible
	if g then
		needle.Position = UDim2.new(0, 6 + g * 548, 0.5, 0)
	end
end

------------------------------------------------------------------ barre du treuil
local progress = Ui.panel({ Name = "WinchBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(420, 42), BackgroundColor3 = Ui.DARK, Visible = false, Parent = gui })
local fill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 190, 40), Parent = progress }, { Ui.corner(14) })
local progressText = Ui.label({ Size = UDim2.new(1, -16, 1, -12), Position = UDim2.fromOffset(8, 6), Text = "", ZIndex = 2, Parent = progress })
local progressToken = 0
function UI.showProgress(text: string, duration: number, startedAt: number, color: Color3?)
	progressToken += 1
	local token = progressToken
	progress.Visible = true
	fill.BackgroundColor3 = color or Color3.fromRGB(255, 190, 40)
	task.spawn(function()
		while progressToken == token do
			local a = math.clamp((Workspace:GetServerTimeNow() - startedAt) / duration, 0, 1)
			fill.Size = UDim2.fromScale(a, 1)
			progressText.Text = string.format("%s  %d %%", text, math.floor(a * 100))
			if a >= 1 then
				break
			end
			task.wait()
		end
	end)
end
function UI.hideProgress()
	progressToken += 1
	progress.Visible = false
end

------------------------------------------------------------------ déplacements rapides (gauche)
local travel = Ui.new("Frame", { Name = "Travel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.55, 0), Size = UDim2.fromOffset(150, 170), Parent = gui })
Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = travel })
for i, item in { { "MA BASE", "base", Color3.fromRGB(90, 200, 110) }, { "ALLÉE", "alley", Color3.fromRGB(255, 140, 40) }, { "ENTRAÎNEMENT", "training", Color3.fromRGB(90, 160, 255) } } do
	Ui.button({ Name = item[2], Text = item[1], Size = UDim2.fromOffset(150, 48), BackgroundColor3 = item[3], LayoutOrder = i, Parent = travel }, function()
		Sfx.play("click")
		Remotes.Travel:FireServer(item[2])
	end)
end

------------------------------------------------------------------ fenêtre de récupération : GARDER / VENDRE
local overlay = Ui.new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 20, Parent = gui })
local window = Ui.panel({ Name = "CarReward", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(500, 400), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 30, Parent = gui })
local windowStroke = window:FindFirstChildOfClass("UIStroke") :: UIStroke
windowStroke.Thickness = 4
local glow = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7, ZIndex = 30, Parent = window }, { Ui.corner(14) })
local gradient: UIGradient = Ui.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.2, 1), Parent = glow })
local viewport: ViewportFrame = Ui.new("ViewportFrame", { Size = UDim2.new(1, -20, 0, 200), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1, ZIndex = 31, Ambient = Color3.fromRGB(200, 200, 210), LightColor = Color3.new(1, 1, 1), Parent = window })
local rarityLabel = Ui.label({ Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 206), Text = "", ZIndex = 32, Parent = window })
local nameLabel = Ui.label({ Size = UDim2.new(1, -20, 0, 32), Position = UDim2.fromOffset(10, 246), Text = "", ZIndex = 32, Parent = window })
local valueLabel = Ui.label({ Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 280), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(150, 240, 150), ZIndex = 32, Parent = window })
local buttons = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 62), Position = UDim2.new(0, 10, 1, -72), ZIndex = 32, Parent = window })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = buttons })
local keepButton = Ui.button({ Name = "Keep", Text = "GARDER", Size = UDim2.new(0.47, 0, 1, 0), BackgroundColor3 = Ui.GREEN, ZIndex = 33, Parent = buttons }, function()
	Sfx.play("click")
	Remotes.Decide:FireServer("keep")
end)
local sellButton = Ui.button({ Name = "Sell", Text = "VENDRE", Size = UDim2.new(0.47, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 140, 30), ZIndex = 33, Parent = buttons }, function()
	Sfx.play("buy")
	Remotes.Decide:FireServer("sell")
end)
UI.keepButton, UI.sellButton = keepButton, sellButton

local spin: RBXScriptConnection? = nil

local function flash(color: Color3, strength: number, duration: number)
	overlay.BackgroundColor3 = color
	overlay.BackgroundTransparency = 1 - strength
	TweenService:Create(overlay, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

function UI.showReveal(result: any)
	local rarity = RarityConfig.byId[result.rarity]
	viewport:ClearAllChildren()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local model = CarFactory.build(result.carId, false, false)
	model.Parent = viewport
	local length = (model:GetAttribute("Length") :: number?) or 10
	local angle = 0
	if spin then
		spin:Disconnect()
	end
	spin = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 0.8
		local dist = length * 1.15 + 3
		camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle) * dist, length * 0.4 + 2, math.cos(angle) * dist), Vector3.new(0, 1.6, 0))
	end)
	windowStroke.Color = rarity.color
	glow.BackgroundColor3 = rarity.color
	gradient.Color = if rarity.effect == "rainbow" or rarity.effect == "void"
		then ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 140)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 230, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 220, 60)),
		})
		else ColorSequence.new(rarity.color)
	rarityLabel.Text = string.upper(rarity.name)
	rarityLabel.TextColor3 = rarity.color
	nameLabel.Text = result.name
	valueLabel.Text = string.format("Valeur %s  ·  revenu +%s $/s", Ui.formatMoney(result.value), Ui.formatNumber(result.income))
	sellButton.Text = "VENDRE " .. Ui.formatMoney(result.value)
	window.Visible = true
	local pop = Instance.new("UIScale")
	pop.Scale = 0.6
	pop.Parent = window
	TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.4, function()
		pop:Destroy()
	end)
	flash(rarity.color, 0.15 + rarity.index * 0.08, 0.4 + rarity.index * 0.2)
	Sfx.play("reveal_" .. rarity.id)
	lastLabel.Text = string.format("Dernière : %s (%s)", result.name, rarity.name)
	lastLabel.TextColor3 = rarity.color
end

function UI.hideReveal()
	window.Visible = false
	if spin then
		spin:Disconnect()
		spin = nil
	end
	viewport:ClearAllChildren()
end

return UI
