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

export type Window = {
	panel: Frame,
	setOpen: (boolean) -> (),
	isOpen: () -> boolean,
	onOpen: (() -> ())?,
}
export type Handle = Window & {
	body: Frame,
	button: TextButton, -- la tuile du menu (hors de l'écran si la fenêtre n'a pas de tuile)
	subtitle: TextLabel,
}

local all: { Window } = {}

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
	UI.setWindowOpen(now)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not now)
	end)
	changed:Fire(now)
end
Shop.panel:GetPropertyChangedSignal("Visible"):Connect(refreshOpen)
Shop.panel:GetAttributeChangedSignal("MotionOut"):Connect(refreshOpen)

-- La boutique du Mécano et ces panneaux ne s'ouvrent jamais l'un sur l'autre
Shop.opened:Connect(function()
	for _, handle in all do
		handle.setOpen(false)
	end
end)

-- Range une fenêtre déjà dessinée parmi les menus : taille réduite sur petit écran, petite animation, une
-- seule fenêtre ouverte à la fois. maxHeight : part de la hauteur de l'écran qu'elle peut prendre ;
-- phoneScale : agrandissement sur téléphone, pour une petite fenêtre qui a la place.
function Panel.window(panel: Frame, size: Vector2, maxHeight: number?, phoneScale: number?): Window
	-- place disponible à l'échelle de l'interface ; 0,96 : un panneau est centré à 52 % de la hauteur
	local fit: UIScale = Ui.new("UIScale", { Parent = panel })
	local function fitScale(): number
		local global = gui:FindFirstChildOfClass("UIScale")
		local s = if global then global.Scale else 1
		local screen = gui.AbsoluteSize / s
		return math.min(if phoneScale and s < 0.7 then phoneScale else 1, (screen.X - 20) / size.X, (screen.Y * (maxHeight or 0.96) - 8) / size.Y)
	end
	local function refit()
		fit.Scale = fitScale()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(refit) -- après l'échelle globale (UIController)
	end)
	refit()

	local opened = panel.Visible
	local window: Window
	window = {
		panel = panel,
		setOpen = function(open: boolean)
			if open == opened then
				return
			end
			opened = open
			if open then
				Shop.setOpen(false)
				for _, other in all do
					if other ~= window then
						other.setOpen(false)
					end
				end
			end
			local full = fitScale()
			if open then
				-- entrée : ressort, léger dépassement
				if not panel.Visible then
					fit.Scale = full * 0.85
					panel.Visible = true
				end
				if window.onOpen then
					window.onOpen()
				end
				TweenService:Create(fit, Ui.SPRING, { Scale = full }):Play()
			else
				-- sortie : la fenêtre se rétracte en accélérant, puis disparaît
				local tween = TweenService:Create(fit, Ui.SPRING_OUT, { Scale = full * 0.85 })
				tween.Completed:Once(function()
					if not opened then
						panel.Visible = false
						fit.Scale = fitScale()
					end
				end)
				tween:Play()
			end
			refreshOpen()
		end,
		isOpen = function()
			return opened
		end,
		onOpen = nil,
	}
	table.insert(all, window)
	panel:GetPropertyChangedSignal("Visible"):Connect(refreshOpen)
	return window
end

-- order : place de la tuile dans la colonne de menus (MenuDock) ; sans order, pas de tuile (fenêtre ouverte par un
-- personnage) ; icon : emoji ou image de la tuile ; phoneScale : voir Panel.window
function Panel.create(name: string, title: string, buttonText: string, color: Color3, size: Vector2, order: number?, icon: string?, phoneScale: number?): Handle
	local button = if order then MenuDock.tile(name .. "Button", buttonText, icon or "⭐", color, order) else Instance.new("TextButton")
	local panel, subtitle, close = Ui.window(name, title, color, size, HudIcons.tiles[name .. "Button"] or icon or "⭐", gui)
	local body = Ui.new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 64), Size = UDim2.new(1, -32, 1, -80), ZIndex = 41, Parent = panel }) :: Frame

	local handle = Panel.window(panel, size, nil, phoneScale) :: Handle
	handle.body = body
	handle.button = button
	handle.subtitle = subtitle
	button.Activated:Connect(function()
		Sfx.play("click")
		handle.setOpen(not panel.Visible)
	end)
	Ui.onClose(close, function()
		Sfx.play("click")
		handle.setOpen(false)
	end)
	return handle
end

-- Pastille « ! » sur une tuile (quelque chose à réclamer)
function Panel.badge(button: TextButton): Frame
	return MenuDock.badge(button)
end

return Panel
