--!strict
-- Menus du joueur : des tuiles à coins coupés à gauche de l'écran (icône du pack Simulator au-dessus,
-- nom sur la bande sombre), rangées sur 2 colonnes sous les pastilles voitures et jetons (4 sur téléphone).
-- UIController fixe le parent (attach) ; chaque contrôleur ajoute sa tuile avec MenuDock.tile.

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local MenuDock = {}

local TILE = 84
local GAP = 9
-- Haut de la colonne (unités de l'interface à l'échelle 1) : sous les pastilles et la ligne « Dernière : … ».
-- Plus haut sur écran tactile, pour laisser le bas gauche au pouce. En bas : la place de l'argent et de la Force.
local TOUCH = game:GetService("UserInputService").TouchEnabled
local TOP = if TOUCH then 128 else 205
local BOTTOM = if TOUCH then 10 else 172
MenuDock.TOP = TOP
local PHONE_SIDE = 500 -- petit côté de l'écran utile, en pixels : en dessous, un téléphone

local dock: Frame = Ui.new("Frame", { Name = "MenuDock", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, TOP) })
local grid: UIGridLayout = Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(TILE, TILE), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = dock })
local fit: UIScale = Ui.new("UIScale", { Parent = dock })
local count = 0
MenuDock.frame = dock

-- Sur téléphone, 4 colonnes : les tuiles restent au-dessus du joystick, qui occupe le bas gauche.
-- Ailleurs, la colonne rétrécit si l'écran n'est pas assez haut pour toutes les tuiles.
local function refit()
	local gui = dock.Parent
	local columns = if TOUCH and gui and gui:IsA("ScreenGui") and math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= PHONE_SIDE then 4 else 2
	grid.FillDirectionMaxCells = columns
	local rows = math.ceil(count / columns)
	local height = rows * TILE + math.max(rows - 1, 0) * GAP
	dock.Size = UDim2.fromOffset(columns * TILE + (columns - 1) * GAP, height)
	local global = gui and gui:FindFirstChildOfClass("UIScale")
	local s = if global then global.Scale else 1
	-- hauteur réelle de l'interface (sans la barre du haut de Roblox ni les encoches)
	local h = if gui and gui:IsA("ScreenGui") then gui.AbsoluteSize.Y else (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.Y or 720)
	local available = h / s - TOP - BOTTOM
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

local HudIcons = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.HudIcons)

-- Une tuile (style brique du kit UIverse) : name (nom de l'instance), label (texte sous l'icône),
-- icon (emoji, remplacé par l'image du pack d'icônes quand HudIcons en a une), couleur, ordre
function MenuDock.tile(name: string, label: string, icon: string, color: Color3, order: number): TextButton
	local button: TextButton = Ui.new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
		Parent = dock,
	})
	button.BackgroundTransparency = 1
	Ui.art("tile", color, { Name = "Face", Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = button })
	local scale: UIScale = Ui.new("UIScale", { Parent = button })
	Ui.icon(HudIcons.tiles[name] or icon, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 4, Parent = button })
	Ui.heavy({ Name = "Label", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.775), Size = UDim2.fromScale(0.86, 0.21), Text = label, ZIndex = 5, Parent = button }, 2.5)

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
