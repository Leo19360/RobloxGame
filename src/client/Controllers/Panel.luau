--!strict
-- Panneaux de l'étape 6 (index, quêtes, classements) : un bouton dans la 2e colonne à gauche, un panneau centré
-- avec titre et bouton X, petite animation d'ouverture. Un seul de ces panneaux ouvert à la fois.

local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local Sfx = require(script.Parent.Sfx)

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

-- slot : rang du bouton dans la 2e colonne à gauche, à côté de CROCHETS / RENAISSANCE (0 = le plus haut)
function Panel.create(name: string, title: string, buttonText: string, color: Color3, size: Vector2, slot: number): Handle
	local button = Ui.button({ Name = name .. "Button", Text = buttonText, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 170, 0.58, 130 + 56 * slot), Size = UDim2.fromOffset(150, 48), BackgroundColor3 = color, Parent = gui }, function() end)
	local panel = Ui.panel({ Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 40, Parent = gui })
	local stroke = panel:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Color = color
	stroke.Thickness = 3
	Ui.label({ Size = UDim2.new(0.5, 0, 0, 44), Position = UDim2.fromOffset(20, 10), Text = title, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, Parent = panel })
	local subtitle = Ui.label({ Size = UDim2.new(0.5, -90, 0, 22), Position = UDim2.new(0.5, 0, 0, 22), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(200, 205, 220), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 41, Parent = panel })
	local close = Ui.button({ Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Ui.RED, ZIndex = 42, Parent = panel }, function() end)
	local body = Ui.new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 64), Size = UDim2.new(1, -32, 1, -80), ZIndex = 41, Parent = panel }) :: Frame

	local handle: Handle
	local function setOpen(open: boolean)
		if open == panel.Visible then
			return
		end
		if open then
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
			local s = Instance.new("UIScale")
			s.Scale = 0.85
			s.Parent = panel
			TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			task.delay(0.3, function()
				s:Destroy()
			end)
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
	return handle
end

-- Petit point rouge sur un bouton (quelque chose à réclamer)
function Panel.badge(button: TextButton): Frame
	local dot = Ui.new("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 0, 4), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Ui.RED, Visible = false, ZIndex = (button.ZIndex or 1) + 1, Parent = button }, { Ui.corner(9), Ui.stroke(Color3.new(1, 1, 1), 2) })
	return dot
end

return Panel
