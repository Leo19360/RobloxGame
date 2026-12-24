--!strict
-- Petits outils pour créer une interface cohérente (panneaux sombres, coins arrondis, contours colorés).

local TweenService = game:GetService("TweenService")

local Ui = {}

Ui.FONT = Enum.Font.FredokaOne
Ui.BODY = Enum.Font.GothamBold
Ui.DARK = Color3.fromRGB(22, 24, 32)
Ui.PANEL = Color3.fromRGB(32, 35, 46)
Ui.ACCENT = Color3.fromRGB(255, 190, 30)
Ui.GREEN = Color3.fromRGB(70, 200, 100)
Ui.RED = Color3.fromRGB(230, 70, 60)
Ui.WHITE = Color3.new(1, 1, 1)

function Ui.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Ui.corner(radius: number?): UICorner
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function Ui.stroke(color: Color3?, thickness: number?): UIStroke
	return Ui.new("UIStroke", {
		Color = color or Color3.fromRGB(0, 0, 0),
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Ui.padding(px: number): UIPadding
	local u = UDim.new(0, px)
	return Ui.new("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

function Ui.panel(props: { [string]: any }): Frame
	local frame = Ui.new("Frame", props, { Ui.corner(14), Ui.stroke(Color3.fromRGB(70, 75, 95), 2) })
	if props.BackgroundColor3 == nil then
		frame.BackgroundColor3 = Ui.PANEL
	end
	return frame
end

function Ui.label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		Font = Ui.FONT,
		TextColor3 = Ui.WHITE,
		TextScaled = true,
	}
	for k, v in props do
		defaults[k] = v
	end
	local l = Ui.new("TextLabel", defaults)
	Ui.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.2, Parent = l })
	return l
end

function Ui.button(props: { [string]: any }, onClick: () -> ()): TextButton
	local defaults = {
		AutoButtonColor = true,
		Font = Ui.FONT,
		TextColor3 = Ui.WHITE,
		TextScaled = true,
		BackgroundColor3 = Ui.ACCENT,
	}
	for k, v in props do
		defaults[k] = v
	end
	local b = Ui.new("TextButton", defaults, { Ui.corner(12), Ui.stroke(Color3.fromRGB(0, 0, 0), 2.5) })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = b })
	b.Activated:Connect(onClick)
	return b
end

-- Croix d'une fenêtre : trop petite pour un pouce sur téléphone, une zone invisible plus large (derrière les autres
-- boutons de la fenêtre) ferme aussi.
function Ui.onClose(button: TextButton, action: () -> ())
	button.Activated:Connect(action)
	local area: TextButton = Ui.new("TextButton", { Name = "Area", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(96, 92), Parent = button })
	area.Activated:Connect(action)
end

-- Bouton qui demande un 2e clic avant d'agir (vente). set(texte, clé, actif) à chaque rendu : si la clé change
-- entre les deux clics (autre voiture choisie, autre somme), il faut confirmer de nouveau.
export type Confirm = { button: TextButton, set: (text: string, key: string, enabled: boolean?) -> () }
function Ui.confirmButton(props: { [string]: any }, onConfirm: () -> ()): Confirm
	local label, key, enabled = props.Text or "", "", true
	local armed: string? = nil
	local token = 0
	local button: TextButton
	local function show()
		button.Text = if armed then "SÛR ? RECLIQUE" else label
	end
	button = Ui.button(props, function()
		if not enabled then
			return
		end
		token += 1
		if armed then
			armed = nil
			show()
			onConfirm()
			return
		end
		armed = key
		show()
		local mine = token
		task.delay(2.5, function()
			if token == mine then
				armed = nil
				show()
			end
		end)
	end)
	return {
		button = button,
		set = function(text: string, newKey: string, on: boolean?)
			label, key, enabled = text, newKey, on ~= false
			if armed and (armed ~= key or not enabled) then
				armed = nil
			end
			show()
		end,
	}
end

------------------------------------------------------------------ style « briques » (kit UIverse)
-- Bouton en brique : fond coloré à picots, dégradé clair -> couleur, liseré blanc intérieur,
-- reflets en biais, lèvre sombre en bas et gros contour noir.
Ui.HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local STUDS = "rbxassetid://6927295847"

function Ui.tint(c: Color3, k: number): Color3
	if k >= 1 then
		return c:Lerp(Color3.new(1, 1, 1), math.min(k - 1, 1))
	end
	return c:Lerp(Color3.new(0, 0, 0), 1 - k)
end

-- Texte épais blanc à contour noir (titres et libellés des briques)
function Ui.heavy(props: { [string]: any }, outline: number?): TextLabel
	local defaults = { BackgroundTransparency = 1, FontFace = Ui.HEAVY, TextColor3 = Ui.WHITE, TextScaled = true }
	for k, v in props do
		defaults[k] = v
	end
	local l = Ui.new("TextLabel", defaults)
	Ui.new("UIStroke", { Name = "TextOutline", Color = Color3.new(0, 0, 0), Thickness = outline or 2.5, Parent = l })
	return l
end

-- Habille un GuiObject (souvent un TextButton) en brique. lip : hauteur de la lèvre en pixels.
function Ui.brick(root: GuiObject, color: Color3, lip: number?, corner: number?): ImageLabel
	local l = lip or 6
	root.BackgroundColor3 = Ui.tint(color, 0.55)
	root.BackgroundTransparency = 0
	root.BorderSizePixel = 0
	if corner then
		Ui.corner(corner).Parent = root
	end
	Ui.new("UIStroke", { Name = "OuterStroke", Color = Color3.new(0, 0, 0), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = root })
	local bg: ImageLabel = Ui.new("ImageLabel", {
		Name = "ButtonBackground", Size = UDim2.new(1, 0, 1, -l), BackgroundColor3 = Ui.WHITE, BorderSizePixel = 0,
		Image = STUDS, ImageTransparency = 0.5, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(46, 46),
		ZIndex = root.ZIndex, Parent = root,
	}, {
		Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Ui.tint(color, 1.4), color) }),
	})
	if corner then
		Ui.corner(corner).Parent = bg
	end
	local inner = Ui.new("UIStroke", { Name = "InnerStroke", Color = Ui.WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = bg })
	Ui.new("UIGradient", { Rotation = -90, Color = ColorSequence.new(Ui.tint(color, 1.15), Ui.WHITE), Parent = inner })
	local hl: CanvasGroup = Ui.new("CanvasGroup", { Name = "BackgroundHighlights", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = root.ZIndex, Parent = bg })
	if corner then
		Ui.corner(corner).Parent = hl
	end
	for _, h in { { 0.12, 10, 0.6 }, { 0.55, 22, 0.75 } } do
		Ui.new("Frame", { Position = UDim2.fromScale(h[1], -0.5), Size = UDim2.new(0, h[2], 2, 0), Rotation = 18, BackgroundColor3 = Ui.WHITE, BackgroundTransparency = h[3], BorderSizePixel = 0, ZIndex = root.ZIndex, Parent = hl })
	end
	return bg
end

-- Change la couleur d'une brique déjà posée
function Ui.repaint(root: GuiObject, color: Color3)
	root.BackgroundColor3 = Ui.tint(color, 0.55)
	local bg = root:FindFirstChild("ButtonBackground") :: ImageLabel?
	local inner = bg and bg:FindFirstChild("InnerStroke")
	if bg and inner then
		(bg:FindFirstChildOfClass("UIGradient") :: UIGradient).Color = ColorSequence.new(Ui.tint(color, 1.4), color);
		(inner:FindFirstChildOfClass("UIGradient") :: UIGradient).Color = ColorSequence.new(Ui.tint(color, 1.15), Ui.WHITE)
	end
end

-- Bouton en brique avec son texte, qui s'enfonce au clic. Rend le bouton et set(texte, couleur?).
function Ui.brickButton(props: { [string]: any }, color: Color3, onClick: () -> ()): (TextButton, (string, Color3?) -> ())
	local own = table.clone(props)
	own.Text, own.AutoButtonColor = "", false
	local button: TextButton = Ui.new("TextButton", own)
	Ui.brick(button, color, 5, 8)
	local label = Ui.heavy({ Name = "Label", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.new(1, -18, 0.6, 0), Text = props.Text or "", ZIndex = button.ZIndex + 1, Parent = button }, 2.5)
	local scale: UIScale = Ui.new("UIScale", { Parent = button })
	button.Activated:Connect(function()
		scale.Scale = 0.93
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		onClick()
	end)
	return button, function(text: string, newColor: Color3?)
		label.Text = text
		if newColor then
			Ui.repaint(button, newColor)
		end
	end
end

------------------------------------------------------------------ style « plaques de course » (HUD)
local HudIcons = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.HudIcons)
local ART = HudIcons.art

-- Image du HUD teintée : « tile », « slash » ou « pointer »
function Ui.art(name: string, color: Color3, props: { [string]: any }): ImageLabel
	local defaults = { BackgroundTransparency = 1, Image = (ART :: any)[name], ImageColor3 = color }
	for k, v in props do
		defaults[k] = v
	end
	return Ui.new("ImageLabel", defaults)
end

-- Plaque inclinée de largeur libre ; height = hauteur en pixels (les bouts gardent leur forme)
function Ui.plate(color: Color3, height: number, props: { [string]: any }): ImageLabel
	local plate = Ui.art("plate", color, props)
	plate.ScaleType = Enum.ScaleType.Slice
	plate.SliceCenter = Rect.new(100, 63, 220, 65)
	plate.SliceScale = height / 128
	return plate
end

-- Habille un bouton de Ui.button en plaque (small : bouton presque carré, sans bouts étirables) ; la plaque suit son BackgroundColor3
function Ui.skinPlate(button: TextButton, small: boolean?)
	for _, c in button:GetChildren() do
		if c:IsA("UIStroke") or c:IsA("UICorner") or c:IsA("UIPadding") then
			c:Destroy()
		end
	end
	button.BackgroundTransparency = 1
	button.TextTransparency = 1 -- le texte passerait sous la plaque : il est recopié au-dessus
	local look = { Name = "Plate", Size = UDim2.fromScale(1, 1), Parent = button }
	local plate = if small then Ui.art("slash", button.BackgroundColor3, look) else Ui.plate(button.BackgroundColor3, 64, look)
	local label = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = if small then UDim2.fromScale(0.6, 0.4) else UDim2.new(1, -36, 0.42, 0), Text = button.Text, ZIndex = 3, Parent = button }, 2.5)
	local function fit()
		plate.SliceScale = button.Size.Y.Offset / 128
	end
	button:GetPropertyChangedSignal("Size"):Connect(fit)
	fit()
	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	button:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		plate.ImageColor3 = button.BackgroundColor3
	end)
end

-- Icône : image (rbxassetid://...) ou emoji
function Ui.icon(icon: string, props: { [string]: any }): GuiObject
	if icon:sub(1, 13) == "rbxassetid://" then
		local defaults = { BackgroundTransparency = 1, Image = icon, ScaleType = Enum.ScaleType.Fit }
		for k, v in props do
			defaults[k] = v
		end
		return Ui.new("ImageLabel", defaults)
	end
	local defaults = { BackgroundTransparency = 1, Text = icon, TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = Ui.WHITE }
	for k, v in props do
		defaults[k] = v
	end
	return Ui.new("TextLabel", defaults)
end

-- Fenêtre façon kit UIverse : bandeau coloré à picots (icône, titre ombré, X rouge), corps sombre à picots.
-- Rend la fenêtre (cachée), le petit texte à droite du bandeau et le bouton X.
function Ui.window(name: string, title: string, color: Color3, size: Vector2, icon: string, parent: Instance): (Frame, TextLabel, TextButton)
	local panel: Frame = Ui.new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Color3.fromRGB(50, 50, 65), BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 40, Parent = parent }, {
		Ui.corner(12),
		Ui.new("UIStroke", { Name = "EdgeStroke", Color = Color3.fromRGB(82, 82, 107), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	Ui.new("ImageLabel", { Name = "BodyStuds", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = HudIcons.bodyStuds, ImageTransparency = 0.75, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(75, 75), ZIndex = 40, Parent = panel }, { Ui.corner(12) })
	local header: Frame = Ui.new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, 58), ZIndex = 41, Parent = panel })
	Ui.brick(header, color, 0, 12)
	local iconGui = Ui.icon(icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(38, 29), Size = UDim2.fromOffset(62, 62), ZIndex = 43, Parent = header })
	iconGui.Rotation = -8
	Ui.heavy({ Name = "TitleShadow", Position = UDim2.fromOffset(78, 13), Size = UDim2.new(0.55, -78, 0, 38), Text = title, TextColor3 = Color3.new(0, 0, 0), TextTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = header }, 3)
	Ui.heavy({ Name = "Title", Position = UDim2.fromOffset(78, 9), Size = UDim2.new(0.55, -78, 0, 38), Text = title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = header }, 3)
	local subtitle = Ui.heavy({ Name = "Subtitle", Size = UDim2.new(0.45, -80, 0, 22), Position = UDim2.new(0.55, 0, 0, 18), Text = "", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43, Parent = header }, 2)
	local close: TextButton = Ui.new("TextButton", { Name = "Close", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, 29), Size = UDim2.fromOffset(46, 46), ZIndex = 44, Parent = header })
	Ui.brick(close, Color3.fromRGB(230, 40, 60), 4, 6)
	Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromScale(0.6, 0.6), Text = "X", ZIndex = 46, Parent = close }, 2.5)
	return panel, subtitle, close
end

local Format = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Format"))

function Ui.formatMoney(n: number): string
	return Format.money(n)
end

-- Revenu par seconde : une décimale tant qu'il est petit et pas entier (multiplicateur de renaissance)
function Ui.formatRate(n: number): string
	if n < 100 and n ~= math.floor(n) then
		return (string.format("%.1f", n):gsub("%.", ","))
	end
	return Ui.formatNumber(n)
end

function Ui.formatNumber(n: number): string
	return Format.number(n)
end

------------------------------------------------------------------ mouvements (23/12)
-- Règle du jeu : une entrée décélère (Out), une sortie accélère (In), l'interface arrive en ressort avec un léger
-- dépassement (Back Out), rien n'est linéaire.
Ui.ENTER = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
Ui.EXIT = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
Ui.SPRING = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
Ui.SPRING_OUT = TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.In)

local function motionScale(target: GuiObject): UIScale
	local s = target:FindFirstChild("Motion")
	if s and s:IsA("UIScale") then
		return s
	end
	return Ui.new("UIScale", { Name = "Motion", Parent = target })
end

-- Vrai si l'élément est affiché et pas en train de sortir
function Ui.shown(target: GuiObject): boolean
	return target.Visible and target:GetAttribute("MotionOut") ~= true
end

-- Fait apparaître un élément d'interface : ressort depuis `from` (0,82 par défaut)
function Ui.show(target: GuiObject, from: number?)
	local s = motionScale(target)
	target:SetAttribute("MotionOut", nil)
	if not target.Visible then
		s.Scale = from or 0.82
		target.Visible = true
	end
	TweenService:Create(s, Ui.SPRING, { Scale = 1 }):Play()
end

-- Fait sortir un élément : il se rétracte en accélérant, puis disparaît
function Ui.hide(target: GuiObject)
	if not Ui.shown(target) then
		return
	end
	target:SetAttribute("MotionOut", true)
	local s = motionScale(target)
	local tween = TweenService:Create(s, Ui.SPRING_OUT, { Scale = 0.82 })
	tween.Completed:Once(function()
		if target:GetAttribute("MotionOut") == true then
			target.Visible = false
			target:SetAttribute("MotionOut", nil)
			s.Scale = 1
		end
	end)
	tween:Play()
end

-- Bascule
function Ui.setShown(target: GuiObject, on: boolean, from: number?)
	if on then
		Ui.show(target, from)
	else
		Ui.hide(target)
	end
end

return Ui
