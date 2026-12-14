--!strict
-- Interface principale : argent, Force, stats du treuil, menu, bouton LANCER, barre de retour, messages.
-- Les panneaux (boutique, garage, index, probabilités) s'enregistrent ici et un seul est ouvert à la fois.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Upgrades = require(Shared.Config.Upgrades)
local Training = require(Shared.Config.Training)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Hud = {}

local gui: ScreenGui = Ui.new("ScreenGui", {
	Name = "HookHud",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})
Hud.gui = gui

-- Mise à l'échelle : la maquette est pensée pour 1280 x 720.
local scale: UIScale = Ui.new("UIScale", { Parent = gui })
local function rescale()
	local size = Workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.55, 1.25)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()
Hud.scale = scale

------------------------------------------------------------------ Stats (gauche)
local statsPanel = Ui.panel({
	Name = "Stats", Size = UDim2.fromOffset(250, 186), Position = UDim2.new(0, 12, 0, 64),
	BackgroundTransparency = 0.15, Parent = gui,
})
Ui.padding(10).Parent = statsPanel
Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = statsPanel })

local moneyLabel = Ui.label({ Name = "Money", Size = UDim2.new(1, 0, 0, 38), Text = "0 $", TextColor3 = Color3.fromRGB(120, 240, 120), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = statsPanel })
local forceLabel = Ui.label({ Name = "Force", Size = UDim2.new(1, 0, 0, 26), Text = "Force 0", TextColor3 = Color3.fromRGB(255, 140, 70), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = statsPanel })
local function smallLine(name: string, order: number): TextLabel
	return Ui.label({ Name = name, Size = UDim2.new(1, 0, 0, 20), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(220, 225, 240), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, Parent = statsPanel })
end
local levelLabel = smallLine("Level", 3)
local rangeLabel = smallLine("Range", 4)
local speedLabel = smallLine("Speed", 5)
local luckLabel = smallLine("Luck", 6)
local boostLabel = smallLine("Boosts", 7)
boostLabel.TextColor3 = Color3.fromRGB(255, 220, 90)

local function refreshStats(profile: any)
	if not profile then
		return
	end
	moneyLabel.Text = Ui.formatMoney(profile.money)
	forceLabel.Text = string.format("Force %s  ·  niv. %d", Ui.formatNumber(profile.force), Training.level(profile.force))
	local up = profile.upgrades
	local total = 0
	for _, u in Upgrades.list do
		total += up[u.id] or 1
	end
	levelLabel.Text = string.format("Treuil niv. %d", total - #Upgrades.list + 1)
	local range = math.min(Upgrades.byId.power.value(up.power), Upgrades.byId.cable.value(up.cable))
	rangeLabel.Text = string.format("Portée %d  ·  Traction %d", range, up.traction)
	speedLabel.Text = string.format("Vitesse %d studs/s", Upgrades.byId.winch.value(up.winch))
	local luck = Upgrades.byId.luck.value(up.luck)
	if State.boostLeft("lucky") > 0 then
		luck *= 1.5
	end
	luckLabel.Text = string.format("Chance x%.2f", luck)
	local boosts = {}
	local lucky = State.boostLeft("lucky")
	local money = State.boostLeft("money")
	if lucky > 0 then
		table.insert(boosts, string.format("Lucky %d:%02d", lucky // 60, lucky % 60))
	end
	if money > 0 then
		table.insert(boosts, string.format("Argent x2 %d:%02d", money // 60, money % 60))
	end
	boostLabel.Text = table.concat(boosts, "  ")
end
State.observe(refreshStats)
task.spawn(function()
	while true do
		task.wait(1)
		refreshStats(State.profile)
	end
end)

------------------------------------------------------------------ Menu (droite)
local menu = Ui.new("Frame", {
	Name = "Menu", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.42, 0), Size = UDim2.fromOffset(96, 330), Parent = gui,
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = menu })

local panels: { [string]: GuiObject } = {}
local openName: string? = nil

function Hud.registerPanel(name: string, panel: GuiObject)
	panels[name] = panel
	panel.Visible = false
end

function Hud.openPanel(name: string?)
	for n, p in panels do
		p.Visible = n == name and openName ~= name
	end
	openName = if name and openName ~= name then name else nil
end

function Hud.isOpen(name: string): boolean
	return openName == name
end

function Hud.addMenuButton(text: string, color: Color3, order: number, onClick: () -> ()): TextButton
	return Ui.button({ Name = text, Text = text, Size = UDim2.fromOffset(96, 48), BackgroundColor3 = color, LayoutOrder = order, Parent = menu }, onClick)
end

-- Fenêtre centrale standard avec titre et bouton fermer.
function Hud.makeWindow(name: string, title: string, color: Color3, size: Vector2?): (Frame, Frame)
	local s = size or Vector2.new(620, 430)
	local win = Ui.panel({
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(s.X, s.Y), BackgroundColor3 = Ui.DARK, Parent = gui,
	})
	local winStroke = win:FindFirstChildOfClass("UIStroke") :: UIStroke
	winStroke.Color = color
	local header = Ui.new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = color, Parent = win }, { Ui.corner(14) })
	Ui.label({ Size = UDim2.new(1, -70, 1, -10), Position = UDim2.fromOffset(16, 5), Text = title, TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	Ui.button({ Name = "Close", Text = "X", Size = UDim2.fromOffset(44, 40), Position = UDim2.new(1, -50, 0, 6), BackgroundColor3 = Ui.RED, Parent = header }, function()
		Hud.openPanel(nil)
	end)
	local body = Ui.new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -24, 1, -74), Parent = win })
	Hud.registerPanel(name, win)
	return win, body
end

------------------------------------------------------------------ Bouton LANCER + indice
local launchButton = Ui.button({
	Name = "Launch", Text = "LANCER", AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(220, 72),
	BackgroundColor3 = Color3.fromRGB(255, 120, 30), Parent = gui,
}, function() end)
Hud.launchButton = launchButton

local hint = Ui.label({
	Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -98),
	Size = UDim2.fromOffset(520, 26), Font = Ui.BODY, Text = "", Parent = gui,
})
function Hud.setHint(text: string)
	hint.Text = text
end

------------------------------------------------------------------ Barre de retour du véhicule
local progress = Ui.panel({
	Name = "Progress", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.fromOffset(420, 46), BackgroundColor3 = Ui.DARK, Visible = false, Parent = gui,
})
local fill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(160, 90, 255), Parent = progress }, { Ui.corner(14) })
local progressText = Ui.label({ Size = UDim2.new(1, -16, 1, -12), Position = UDim2.fromOffset(8, 6), Text = "", ZIndex = 2, Parent = progress })

local progressToken = 0
function Hud.showProgress(text: string, duration: number?, startedAt: number?)
	progressToken += 1
	local token = progressToken
	progress.Visible = true
	progressText.Text = text
	if not duration then
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = Color3.fromRGB(80, 85, 110)
		return
	end
	fill.BackgroundColor3 = Color3.fromRGB(160, 90, 255)
	task.spawn(function()
		local begin = startedAt or Workspace:GetServerTimeNow()
		while progressToken == token do
			local a = math.clamp((Workspace:GetServerTimeNow() - begin) / duration, 0, 1)
			fill.Size = UDim2.fromScale(a, 1)
			progressText.Text = string.format("%s  %d %%", text, math.floor(a * 100))
			if a >= 1 then
				break
			end
			task.wait()
		end
	end)
end

function Hud.hideProgress()
	progressToken += 1
	progress.Visible = false
end

------------------------------------------------------------------ Messages
local toasts = Ui.new("Frame", {
	Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 88),
	Size = UDim2.fromOffset(560, 200), BackgroundTransparency = 1, Parent = gui,
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = toasts })
local toastOrder = 0

local openers: { [string]: () -> () } = {}
function Hud.registerOpener(name: string, fn: () -> ())
	openers[name] = fn
end

function Hud.notify(text: string, color: Color3?)
	local openName = string.match(text, "^@open:(%w+)")
	if openName then
		if openers[openName] and not Hud.isOpen(openName) then
			openers[openName]()
		end
		return
	end
	toastOrder += 1
	local t = Ui.label({
		Size = UDim2.fromOffset(560, 30), Text = text, Font = Ui.BODY, TextColor3 = color or Ui.WHITE,
		LayoutOrder = toastOrder, Parent = toasts,
	})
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
	Hud.notify(text, color)
end)

return Hud
