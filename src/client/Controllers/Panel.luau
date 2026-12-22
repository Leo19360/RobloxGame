--!strict
-- Panneaux de l'étape 6 (index, quêtes, classements, renaissance) : un bouton dans la 2e colonne à gauche, un panneau centré
-- avec titre et bouton X, petite animation d'ouverture. Un seul de ces panneaux ouvert à la fois. Un panneau
-- trop grand pour l'écran (téléphone) rétrécit. Active : un clic dans la fenêtre ne touche pas ce qui est dessous.

local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)
local HudIcons = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.HudIcons)
local UI = require(script.Parent.UIController)
local Sfx = require(script.Parent.Sfx)
local MenuDock = require(script.Parent.MenuDock)
local Shop = require(script.Parent.ShopController)

local gui = UI.gui :: ScreenGui

local Panel = {}

export type Handle = {
	panel: Frame,
	body: Frame,
	button: TextButton,
	subtitle: TextLabel,
	setOpen: (boolean) -> (),
	isOpen: () -> boolean,
	onOpen: (() -> ())?,
}

local all: { Handle } = {}

-- Un menu est ouvert ou refermé. La liste des joueurs de Roblox (en haut à droite) est masquée tant qu'un
-- menu est ouvert : sur téléphone elle prenait le toucher à la place de la croix.
local changed = Instance.new("BindableEvent")
Panel.changed = changed.Event -- (un menu est ouvert ?)
local anyOpen = false
function Panel.anyOpen(): boolean
	return anyOpen
end
local function refreshOpen()
	local now = Shop.isOpen()
	for _, handle in all do
		now = now or handle.isOpen()
	end
	if now == anyOpen then
		return
	end
	anyOpen = now
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not now)
	end)
	changed:Fire(now)
end
Shop.panel:GetPropertyChangedSignal("Visible"):Connect(refreshOpen)

-- La boutique du Mécano et ces panneaux ne s'ouvrent jamais l'un sur l'autre
Shop.opened:Connect(function()
	for _, handle in all do
		handle.setOpen(false)
	end
end)

-- order : place de la tuile dans la colonne de menus (MenuDock) ; icon : emoji de la tuile
function Panel.create(name: string, title: string, buttonText: string, color: Color3, size: Vector2, order: number, icon: string?): Handle
	local button = MenuDock.tile(name .. "Button", buttonText, icon or "⭐", color, order)
	-- Fenêtre façon kit UIverse : bandeau coloré à picots (icône, titre ombré, X rouge), corps sombre à picots
	local panel: Frame = Ui.new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Color3.fromRGB(50, 50, 65), BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 40, Parent = gui }, {
		Ui.corner(12),
		Ui.new("UIStroke", { Name = "EdgeStroke", Color = Color3.fromRGB(82, 82, 107), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	Ui.new("ImageLabel", { Name = "BodyStuds", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = HudIcons.bodyStuds, ImageTransparency = 0.75, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(75, 75), ZIndex = 40, Parent = panel }, { Ui.corner(12) })
	local header: Frame = Ui.new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, 58), ZIndex = 41, Parent = panel })
	Ui.brick(header, color, 0, 12)
	local iconGui = Ui.icon(HudIcons.tiles[name .. "Button"] or icon or "⭐", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(38, 29), Size = UDim2.fromOffset(62, 62), ZIndex = 43, Parent = header })
	iconGui.Rotation = -8
	Ui.heavy({ Name = "TitleShadow", Position = UDim2.fromOffset(78, 13), Size = UDim2.new(0.55, -78, 0, 38), Text = title, TextColor3 = Color3.new(0, 0, 0), TextTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = header }, 3)
	Ui.heavy({ Name = "Title", Position = UDim2.fromOffset(78, 9), Size = UDim2.new(0.55, -78, 0, 38), Text = title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = header }, 3)
	local subtitle = Ui.heavy({ Name = "Subtitle", Size = UDim2.new(0.45, -80, 0, 22), Position = UDim2.new(0.55, 0, 0, 18), Text = "", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43, Parent = header }, 2)
	local close: TextButton = Ui.new("TextButton", { Name = "Close", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, 29), Size = UDim2.fromOffset(46, 46), ZIndex = 44, Parent = header })
	Ui.brick(close, Color3.fromRGB(230, 40, 60), 4, 6)
	Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromScale(0.6, 0.6), Text = "X", ZIndex = 46, Parent = close }, 2.5)
	local body = Ui.new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 64), Size = UDim2.new(1, -32, 1, -80), ZIndex = 41, Parent = panel }) :: Frame

	-- place disponible à l'échelle de l'interface ; 0,96 : le panneau est centré à 52 % de la hauteur
	local fit: UIScale = Ui.new("UIScale", { Parent = panel })
	local function fitScale(): number
		local global = gui:FindFirstChildOfClass("UIScale")
		local screen = gui.AbsoluteSize / (if global then global.Scale else 1)
		return math.min(1, (screen.X - 20) / size.X, (screen.Y * 0.96 - 8) / size.Y)
	end
	local function refit()
		fit.Scale = fitScale()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(refit) -- après l'échelle globale (UIController)
	end)
	refit()

	local handle: Handle
	local function setOpen(open: boolean)
		if open == panel.Visible then
			return
		end
		if open then
			Shop.setOpen(false)
			for _, other in all do
				if other ~= handle then
					other.setOpen(false)
				end
			end
		end
		panel.Visible = open
		if open then
			if handle.onOpen then
				handle.onOpen()
			end
			local full = fitScale()
			fit.Scale = full * 0.85
			TweenService:Create(fit, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = full }):Play()
		end
	end
	handle = {
		panel = panel,
		body = body,
		button = button,
		subtitle = subtitle,
		setOpen = setOpen,
		isOpen = function()
			return panel.Visible
		end,
		onOpen = nil,
	}
	button.Activated:Connect(function()
		Sfx.play("click")
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		Sfx.play("click")
		setOpen(false)
	end)
	table.insert(all, handle)
	panel:GetPropertyChangedSignal("Visible"):Connect(refreshOpen)
	return handle
end

-- Pastille « ! » sur une tuile (quelque chose à réclamer)
function Panel.badge(button: TextButton): Frame
	return MenuDock.badge(button)
end

return Panel
