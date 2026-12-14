--!strict
-- Menus du joueur : des tuiles carrées à gauche de l'écran (icône au-dessus, nom en dessous,
-- fond coloré avec rayons, gros contour sombre), rangées sur 2 colonnes sous le cadre d'argent.
-- UIController fixe le parent (attach) ; chaque contrôleur ajoute sa tuile avec MenuDock.tile.

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local MenuDock = {}

local TILE = 80
local GAP = 7
local COLUMNS = 2
local TOP = 272 -- sous le cadre d'argent et la ligne « Dernière : … » (unités de l'interface à l'échelle 1)

local dock: Frame = Ui.new("Frame", { Name = "MenuDock", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, TOP), Size = UDim2.fromOffset(COLUMNS * TILE + (COLUMNS - 1) * GAP, 0) })
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(TILE, TILE), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = COLUMNS, Parent = dock })
local fit: UIScale = Ui.new("UIScale", { Parent = dock })
local count = 0
MenuDock.frame = dock

-- La colonne rétrécit si l'écran n'est pas assez haut pour toutes les tuiles
local function refit()
	local rows = math.ceil(count / COLUMNS)
	local height = rows * TILE + math.max(rows - 1, 0) * GAP
	dock.Size = UDim2.fromOffset(COLUMNS * TILE + (COLUMNS - 1) * GAP, height)
	local gui = dock.Parent
	local global = gui and gui:FindFirstChildOfClass("UIScale")
	local s = if global then global.Scale else 1
	-- hauteur réelle de l'interface (sans la barre du haut de Roblox ni les encoches)
	local h = if gui and gui:IsA("ScreenGui") then gui.AbsoluteSize.Y else (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.Y or 720)
	local available = h / s - TOP - 10
	fit.Scale = if height > 0 then math.clamp(available / height, 0.55, 1) else 1
end

function MenuDock.attach(gui: ScreenGui)
	dock.Parent = gui
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(refit)
	end)
	refit()
end

function MenuDock.setVisible(on: boolean)
	dock.Visible = on
end

local function tint(c: Color3, k: number): Color3
	if k >= 1 then
		return c:Lerp(Color3.new(1, 1, 1), k - 1)
	end
	return c:Lerp(Color3.new(0, 0, 0), 1 - k)
end

-- Une tuile : name (nom de l'instance), label (texte sous l'icône), icon (emoji), couleur, ordre dans la colonne
function MenuDock.tile(name: string, label: string, icon: string, color: Color3, order: number): TextButton
	local button: TextButton = Ui.new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = order,
		Parent = dock,
	}, {
		Ui.corner(16),
		Ui.new("UIStroke", { Color = Color3.fromRGB(28, 22, 30), Thickness = 3.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Ui.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, tint(color, 1.28)),
				ColorSequenceKeypoint.new(0.45, color),
				ColorSequenceKeypoint.new(1, tint(color, 0.62)),
			}),
		}),
	})
	local scale: UIScale = Ui.new("UIScale", { Parent = button })

	-- rayons de lumière derrière l'icône (le CanvasGroup les coupe aux bords arrondis)
	local rays: CanvasGroup = Ui.new("CanvasGroup", { Name = "Rays", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), GroupTransparency = 0.55, ZIndex = 2, Parent = button }, { Ui.corner(14) })
	for i = 0, 7 do
		Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.new(0, 13, 2.2, 0),
			Rotation = i * 22.5,
			BackgroundColor3 = tint(color, 1.6),
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = rays,
		}, {
			Ui.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }),
		})
	end
	-- halo clair au centre et liseré intérieur
	Ui.new("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.62, 0.62), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 2, Parent = button }, { Ui.corner(40) })
	Ui.new("Frame", { Name = "Rim", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, ZIndex = 3, Parent = button }, {
		Ui.corner(13),
		Ui.new("UIStroke", { Color = tint(color, 1.5), Thickness = 1.5, Transparency = 0.35 }),
	})

	Ui.new("TextLabel", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.62, 0.58), BackgroundTransparency = 1, Text = icon, TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), ZIndex = 4, Parent = button })
	local text = Ui.label({ Name = "Label", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, -8, 0.27, 0), Text = label, ZIndex = 5, Parent = button })
	local stroke = text:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = 2
		stroke.Transparency = 0
		stroke.Color = Color3.fromRGB(28, 22, 30)
	end

	-- petit rebond au survol et au clic
	local function to(v: number, t: number)
		TweenService:Create(scale, TweenInfo.new(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = v }):Play()
	end
	button.MouseEnter:Connect(function()
		to(1.07, 0.15)
	end)
	button.MouseLeave:Connect(function()
		to(1, 0.15)
	end)
	button.Activated:Connect(function()
		scale.Scale = 0.9
		to(1, 0.25)
	end)

	count += 1
	task.defer(refit)
	return button
end

-- Pastille rouge « ! » en haut à droite d'une tuile (quelque chose à faire)
function MenuDock.badge(button: GuiObject): Frame
	local dot: Frame = Ui.new("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Color3.fromRGB(225, 35, 55), Visible = false, ZIndex = 8, Parent = button }, {
		Ui.corner(13),
		Ui.new("UIStroke", { Color = Color3.fromRGB(28, 22, 30), Thickness = 2.5 }),
	})
	Ui.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "!", Font = Ui.FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), ZIndex = 9, Parent = dot }, { Ui.padding(3) })
	return dot
end

return MenuDock
