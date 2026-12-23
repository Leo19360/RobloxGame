--!strict
-- Boutique des crochets (étape 2.9) : ouverte en parlant au mécano, dans le petit garage devant chaque base
-- (ProximityPrompt « HookShopPrompt », ShopStation), panneau avec
-- la liste des crochets à gauche et la fiche du crochet choisi à droite (nom, description, chance,
-- prix, bouton). L'achat et l'équipement sont décidés par le serveur (HookShopService) ; l'interface
-- ne fait qu'afficher l'état reçu (State.hook, State.hooks).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HookConfig = require(Shared.Config.HookConfig)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local HookArt = require(script.Parent.HookArt)

local player = Players.LocalPlayer
local gui = UI.gui :: ScreenGui

local Shop = {}

-- Branché par l'étape 2.10 (aperçu 3D) et 2.11 (achat / équipement)
Shop.onSelect = nil :: ((HookConfig.Hook) -> ())?
Shop.request = nil :: ((action: string, id: string) -> ())?
Shop.request = function(action: string, id: string)
	Remotes.Hooks:FireServer(action, id)
end

local selected: HookConfig.Hook = HookConfig.byId[HookConfig.DEFAULT]
local owned: { [string]: boolean } = { [HookConfig.DEFAULT] = true }
local equipped: string = HookConfig.DEFAULT

-- Prévenu à chaque ouverture (une seule fenêtre à la fois : Panel ferme les autres menus)
local opened = Instance.new("BindableEvent")
Shop.opened = opened.Event

------------------------------------------------------------------ panneau
local panel = Ui.panel({ Name = "HookShop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(820, 500), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 40, Parent = gui })
Ui.label({ Size = UDim2.new(1, -120, 0, 44), Position = UDim2.fromOffset(20, 10), Text = "CROCHETS", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, Parent = panel })
Ui.label({ Size = UDim2.new(1, -260, 0, 20), Position = UDim2.fromOffset(220, 22), Text = "Un meilleur crochet rend les voitures rares plus probables", Font = Ui.BODY, TextColor3 = Color3.fromRGB(190, 195, 215), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, Parent = panel })
local closeButton = Ui.button({ Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Ui.RED, ZIndex = 42, Parent = panel }, function() end)

-- Liste (gauche)
local list = Ui.new("ScrollingFrame", {
	Name = "List", Position = UDim2.fromOffset(16, 66), Size = UDim2.new(0, 360, 1, -82), BackgroundTransparency = 1,
	ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 41, Parent = panel,
})
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(170, 96), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

-- Fiche (droite)
local detail = Ui.panel({ Name = "Detail", Position = UDim2.fromOffset(392, 66), Size = UDim2.new(1, -408, 1, -82), ZIndex = 41, Parent = panel })
local detailStroke = detail:FindFirstChildOfClass("UIStroke") :: UIStroke
detailStroke.Thickness = 3
local preview = Ui.new("Frame", { Name = "Preview", Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 190), BackgroundColor3 = Color3.fromRGB(46, 50, 66), ZIndex = 42, Parent = detail }, { Ui.corner(10) })
Shop.preview = preview
local nameLabel = Ui.label({ Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 210), Text = "", ZIndex = 42, Parent = detail })
local descLabel = Ui.label({ Size = UDim2.new(1, -24, 0, 40), Position = UDim2.fromOffset(12, 248), Text = "", Font = Ui.BODY, TextScaled = false, TextSize = 15, TextWrapped = true, TextColor3 = Color3.fromRGB(205, 210, 225), ZIndex = 42, Parent = detail })
local luckLabel = Ui.label({ Size = UDim2.new(0.5, -12, 0, 30), Position = UDim2.fromOffset(12, 296), Text = "", TextColor3 = Color3.fromRGB(150, 255, 170), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = detail })
local priceLabel = Ui.label({ AnchorPoint = Vector2.new(1, 0), Size = UDim2.new(0.5, -12, 0, 30), Position = UDim2.new(1, -12, 0, 296), Text = "", TextColor3 = Color3.fromRGB(255, 220, 110), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 42, Parent = detail })
local actionButton = Ui.button({ Name = "Action", Text = "", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -24, 0, 52), ZIndex = 42, Parent = detail }, function() end)

------------------------------------------------------------------ cartes de la liste
local AMBIENT, LIGHT, LIGHT_DIR = Color3.fromRGB(165, 165, 180), Color3.fromRGB(255, 245, 230), Vector3.new(-0.6, -1, -1)

-- Fond teinté : les crochets sombres restent lisibles
local function plate(hook: HookConfig.Hook): Color3
	return hook.color:Lerp(Color3.fromRGB(70, 76, 100), 0.6)
end

-- Pose le crochet dans la vue, cadré en entier ; rend le modèle et son centre
local function show(view: ViewportFrame, hookId: string): (Model, Vector3)
	local model = HookArt.build(hookId)
	local cf, size = model:GetBoundingBox()
	local camera = view.CurrentCamera or Instance.new("Camera")
	camera.FieldOfView = 30
	local wide = math.max(size.X, size.Z) / math.max(0.1, math.min(1, view.AbsoluteSize.X / math.max(1, view.AbsoluteSize.Y)))
	camera.CFrame = CFrame.new(0, 0, math.max(size.Y, wide) * 0.5 / math.tan(math.rad(15)) * 1.12)
	camera.Parent = view
	view.CurrentCamera = camera
	model:PivotTo(CFrame.Angles(0, -0.5, 0) * CFrame.new(-cf.Position))
	model.Parent = view
	return model, cf.Position
end
local cards: { [string]: { frame: TextButton, stroke: UIStroke, status: TextLabel, view: ViewportFrame } } = {}

local function money(): number
	return (player:GetAttribute("Money") :: number?) or 0
end

local function luckText(hook: HookConfig.Hook): string
	return string.format("Chance x%s", (tostring(hook.luck):gsub("%.", ",")))
end

local refresh: () -> ()

for _, hook in HookConfig.list do
	local card = Ui.new("TextButton", { Name = hook.id, Text = "", AutoButtonColor = true, BackgroundColor3 = Ui.PANEL, LayoutOrder = hook.index, ZIndex = 42, Parent = list }, { Ui.corner(10) })
	local stroke = Ui.stroke(Color3.fromRGB(70, 75, 95), 2)
	stroke.Parent = card
	local view = Ui.new("ViewportFrame", { Size = UDim2.fromOffset(56, 84), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = plate(hook), Ambient = AMBIENT, LightColor = LIGHT, LightDirection = LIGHT_DIR, ZIndex = 43, Parent = card }, { Ui.corner(8) }) :: ViewportFrame
	Ui.label({ Size = UDim2.new(1, -72, 0, 40), Position = UDim2.fromOffset(66, 6), Text = hook.name, Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = card })
	Ui.label({ Size = UDim2.new(1, -72, 0, 18), Position = UDim2.fromOffset(66, 48), Text = luckText(hook), Font = Ui.BODY, TextColor3 = Color3.fromRGB(150, 255, 170), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = card })
	local status = Ui.label({ Size = UDim2.new(1, -72, 0, 18), Position = UDim2.fromOffset(66, 70), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = card })
	card.Activated:Connect(function()
		Sfx.play("click")
		selected = hook
		refresh()
		if Shop.onSelect then
			Shop.onSelect(hook)
		end
	end)
	cards[hook.id] = { frame = card, stroke = stroke, status = status, view = view }
end

------------------------------------------------------------------ mise à jour
local function actionFor(hook: HookConfig.Hook): (string, Color3, string?)
	if equipped == hook.id then
		return "ÉQUIPÉ", Color3.fromRGB(80, 84, 100), nil
	elseif owned[hook.id] then
		return "ÉQUIPER", Ui.GREEN, "equip"
	elseif money() >= hook.price then
		return "ACHETER " .. Ui.formatMoney(hook.price), Ui.ACCENT, "buy"
	end
	return string.format("IL MANQUE %s", Ui.formatMoney(hook.price - money())), Color3.fromRGB(80, 84, 100), nil
end

function refresh()
	for id, c in cards do
		local hook = HookConfig.byId[id]
		local isSel = id == selected.id
		c.stroke.Color = if isSel then hook.color else Color3.fromRGB(70, 75, 95)
		c.stroke.Thickness = if isSel then 3 else 2
		if equipped == id then
			c.status.Text = "ÉQUIPÉ"
			c.status.TextColor3 = Color3.fromRGB(120, 220, 255)
		elseif owned[id] then
			c.status.Text = "Possédé"
			c.status.TextColor3 = Color3.fromRGB(200, 200, 210)
		else
			c.status.Text = Ui.formatMoney(hook.price)
			c.status.TextColor3 = if money() >= hook.price then Color3.fromRGB(255, 220, 110) else Color3.fromRGB(230, 110, 100)
		end
	end
	nameLabel.Text = selected.name
	nameLabel.TextColor3 = selected.color:Lerp(Color3.new(1, 1, 1), 0.35)
	descLabel.Text = selected.description
	luckLabel.Text = luckText(selected)
	priceLabel.Text = if selected.price == 0 then "Offert" elseif owned[selected.id] then "Possédé" else Ui.formatMoney(selected.price)
	detailStroke.Color = selected.color
	local text, color = actionFor(selected)
	actionButton.Text = text
	actionButton.BackgroundColor3 = color
end

actionButton.Activated:Connect(function()
	local _, _, action = actionFor(selected)
	if action and Shop.request then
		Sfx.play(if action == "buy" then "buy" else "click")
		Shop.request(action, selected.id)
	else
		Sfx.play("fail")
	end
end)

------------------------------------------------------------------ ouverture / fermeture
function Shop.setOpen(open: boolean)
	if open == Ui.shown(panel) then
		return
	end
	Ui.setShown(panel, open, 0.85)
	if open then
		opened:Fire()
		selected = HookConfig.byId[equipped] or selected
		refresh()
		if Shop.onSelect then
			Shop.onSelect(selected)
		end
		for id, c in cards do
			if not c.view.CurrentCamera then
				show(c.view, id)
			end
		end
	end
end

function Shop.isOpen(): boolean
	return Ui.shown(panel)
end

-- Le mécano : sa bulle « Acheter des crochets » ouvre la boutique ; s'éloigner de lui la referme
local mechanicRoot: BasePart? = nil
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == "HookShopPrompt" then
		Sfx.play("click")
		mechanicRoot = prompt.Parent :: BasePart
		Shop.setOpen(true)
	end
end)
RunService.Heartbeat:Connect(function()
	local root = mechanicRoot
	if not panel.Visible or not root then
		return
	end
	local character = player.Character
	local me = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if me and (me.Position - root.Position).Magnitude > 22 then
		mechanicRoot = nil
		Shop.setOpen(false)
	end
end)
Ui.onClose(closeButton, function()
	Sfx.play("click")
	Shop.setOpen(false)
end)

-- Pendant le vol et la révélation : boutique fermée
local setCinematic = UI.setCinematic
UI.setCinematic = function(on: boolean)
	setCinematic(on)
	if on then
		Shop.setOpen(false)
	end
end

State.observe(function(data)
	owned = {}
	for id, has in data.hooks or {} do
		if has and HookConfig.byId[id] then
			owned[id] = true
		end
	end
	owned[HookConfig.DEFAULT] = true
	equipped = if data.hook and HookConfig.byId[data.hook] then data.hook else HookConfig.DEFAULT
	refresh()
end)
player:GetAttributeChangedSignal("Money"):Connect(refresh)
refresh()

------------------------------------------------------------------ aperçu 3D (étape 2.10)
local viewport = Ui.new("ViewportFrame", { Name = "View", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = AMBIENT, LightColor = LIGHT, LightDirection = LIGHT_DIR, ZIndex = 43, Parent = preview }) :: ViewportFrame
local shown: Model? = nil
local spin = 0
local pivotOffset = Vector3.zero

Shop.onSelect = function(hook: HookConfig.Hook)
	if shown then
		shown:Destroy()
	end
	preview.BackgroundColor3 = plate(hook)
	shown, pivotOffset = show(viewport, hook.id)
end

RunService.RenderStepped:Connect(function(dt)
	local model = shown
	if not model or not panel.Visible then
		return
	end
	spin += dt * 0.9
	model:PivotTo(CFrame.Angles(0, spin, 0) * CFrame.new(-pivotOffset))
end)

Shop.panel = panel

return Shop
