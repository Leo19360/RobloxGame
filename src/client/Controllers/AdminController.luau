--!strict
-- Panneau admin (affichage seulement : chaque commande est vérifiée et exécutée par AdminService).
-- N'apparaît que pour les joueurs que le serveur a marqués IsAdmin ; s'ouvre avec la tuile « Admin » ou F2.
-- Une barre de navigation à gauche, six pages :
--  * JOUEURS      : liste du serveur (et « Tout le serveur »), fiche du joueur : donner argent, Force,
--                   jetons, voitures, collection, index, crochets ; déplacements ; sanctions.
--  * VOITURES     : toutes les voitures (recherche, rareté) : donner, poser devant soi, voir la cinématique.
--  * BOOSTS       : boosts du serveur (chance, argent, Force) avec multiplicateur et durée.
--  * ÉVÉNEMENTS   : Grand Prix, aperçu des cinématiques par rareté, annonce, jour suivant.
--  * MOI          : vitesse, saut, téléportations (zones, bases, départ).
--  * SERVEUR      : état, sauvegarde, bannissement par UserId, fermeture, journal des actions.
-- Les actions qui détruisent quelque chose demandent un deuxième clic (« Confirmer ? »).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdminConfig = require(Shared.Config.AdminConfig)
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local GameConfig = require(Shared.Config.GameConfig)
local Odds = require(Shared.Odds)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local MenuDock = require(script.Parent.MenuDock)
local CaptureReel = require(script.Parent.CaptureReel)
local CarFactory = require(Shared.CarFactory)

local AdminController = {}

local player = Players.LocalPlayer

------------------------------------------------------------------ style
local C = Color3.fromRGB
local BG = C(15, 17, 25)
local SIDE = C(10, 11, 17)
local CARD = C(23, 26, 37)
local FIELD = C(33, 37, 53)
local LINE = C(46, 51, 72)
local TEXT = C(240, 242, 250)
local MUTED = C(140, 148, 172)
local ACCENT = C(255, 92, 72)
local BLUE = C(64, 132, 255)
local GREEN = C(52, 190, 110)
local ORANGE = C(255, 150, 40)
local PURPLE = C(150, 95, 255)
local RED = C(225, 60, 70)
local GREY = C(52, 57, 78)
local PINK = C(255, 95, 160)
local YELLOW = C(255, 200, 60)
local BOLD = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
local MEDIUM = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
local HEAVY = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
local W, H = 1000, 620

local started = false

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi" }
local function short(n: number): string
	local a, i = math.abs(n), 1
	while a >= 1000 and i < #SUFFIX do
		a /= 1000
		i += 1
	end
	local txt = if i == 1 then tostring(math.floor(a)) else (string.gsub(string.format("%.1f", a), "%.0$", "")) .. SUFFIX[i]
	return (if n < 0 then "-" else "") .. txt
end

local function duration(s: number): string
	s = math.max(0, math.floor(s))
	local h, m, sec = math.floor(s / 3600), math.floor(s / 60) % 60, s % 60
	if h > 0 then
		return string.format("%d h %02d", h, m)
	end
	return string.format("%d:%02d", m, sec)
end

local function rarityRank(id: string): number
	local r = RarityConfig.byId[id]
	return if r then r.index else 0
end

local function start()
	if started then
		return
	end
	started = true
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminCall") :: RemoteFunction

	------------------------------------------------------------------ éléments de base
	local function new(className: string, props: { [string]: any }, children: { Instance }?): any
		return Ui.new(className, props, children)
	end

	local function corner(r: number?): UICorner
		return new("UICorner", { CornerRadius = UDim.new(0, r or 10) })
	end

	local function stroke(color: Color3?, t: number?): UIStroke
		return new("UIStroke", { Color = color or LINE, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	end

	local function pad(t: number, l: number?, r: number?, b: number?): UIPadding
		return new("UIPadding", { PaddingTop = UDim.new(0, t), PaddingLeft = UDim.new(0, l or t), PaddingRight = UDim.new(0, r or l or t), PaddingBottom = UDim.new(0, b or t) })
	end

	local function vlist(gap: number?): UIListLayout
		return new("UIListLayout", { Padding = UDim.new(0, gap or 8), SortOrder = Enum.SortOrder.LayoutOrder })
	end

	local function hlist(gap: number?): UIListLayout
		return new("UIListLayout", { Padding = UDim.new(0, gap or 8), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Wraps = true })
	end

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local function label(parent: Instance, text: string, size: number, color: Color3?, font: Font?, width: UDim?, height: number?): TextLabel
		return new("TextLabel", {
			BackgroundTransparency = 1,
			Text = text,
			TextSize = size,
			FontFace = font or MEDIUM,
			TextColor3 = color or TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(width or UDim.new(1, 0), UDim.new(0, height or size + 6)),
			LayoutOrder = nextOrder(),
			Parent = parent,
		})
	end

	-- bouton plat : léger éclaircissement au survol, petit enfoncement au clic
	local function button(parent: Instance, text: string, color: Color3, width: number, onClick: () -> (), height: number?): TextButton
		local b: TextButton = new("TextButton", {
			AutoButtonColor = false,
			Text = text,
			TextSize = 14,
			FontFace = BOLD,
			TextColor3 = TEXT,
			BackgroundColor3 = color,
			Size = UDim2.fromOffset(width, height or 34),
			LayoutOrder = nextOrder(),
			Parent = parent,
		}, { corner(8) })
		-- relief : haut un peu plus clair, liseré sombre, léger enfoncement au clic
		new("UIGradient", { Color = ColorSequence.new(C(255, 255, 255), C(205, 208, 218)), Rotation = 90, Parent = b })
		new("UIStroke", { Color = C(0, 0, 0), Transparency = 0.6, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
		local press = new("UIScale", { Parent = b }) :: UIScale
		b.MouseButton1Down:Connect(function()
			TweenService:Create(press, TweenInfo.new(0.06), { Scale = 0.95 }):Play()
		end)
		b.MouseButton1Up:Connect(function()
			TweenService:Create(press, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end)
		b.MouseLeave:Connect(function()
			press.Scale = 1
		end)
		local base = color
		b:SetAttribute("Base", base)
		b.MouseEnter:Connect(function()
			TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = Ui.tint(b:GetAttribute("Base") :: Color3, 1.18) }):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = b:GetAttribute("Base") :: Color3 }):Play()
		end)
		b.Activated:Connect(onClick)
		return b
	end

	local function recolor(b: TextButton, color: Color3)
		b:SetAttribute("Base", color)
		b.BackgroundColor3 = color
	end

	-- bouton à double clic : le 1er clic arme (« Confirmer ? »), le 2e dans les 3 s exécute
	local function danger(parent: Instance, text: string, width: number, onConfirm: () -> ()): TextButton
		local armed = 0
		local b: TextButton
		b = button(parent, text, RED, width, function()
			if os.clock() - armed < 3 then
				armed = 0
				b.Text = text
				onConfirm()
			else
				armed = os.clock()
				b.Text = "CONFIRMER ?"
				task.delay(3, function()
					if os.clock() - armed >= 2.9 then
						b.Text = text
					end
				end)
			end
		end)
		return b
	end

	local function input(parent: Instance, placeholder: string, width: number): TextBox
		local box = new("TextBox", {
			PlaceholderText = placeholder,
			Text = "",
			ClearTextOnFocus = false,
			TextSize = 14,
			FontFace = MEDIUM,
			TextColor3 = TEXT,
			PlaceholderColor3 = MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = FIELD,
			Size = UDim2.fromOffset(width, 34),
			LayoutOrder = nextOrder(),
			Parent = parent,
		}, { corner(8), stroke(LINE), pad(0, 10) }) :: TextBox
		local st = box:FindFirstChildOfClass("UIStroke") :: UIStroke
		box.Focused:Connect(function()
			TweenService:Create(st, TweenInfo.new(0.15), { Color = BLUE, Thickness = 1.5 }):Play()
		end)
		box.FocusLost:Connect(function()
			TweenService:Create(st, TweenInfo.new(0.15), { Color = LINE, Thickness = 1 }):Play()
		end)
		return box
	end

	-- groupe de choix (un seul actif) ; renvoie une fonction qui donne la valeur choisie
	local function choices(parent: Instance, values: { any }, fmt: (any) -> string, width: number, first: number?, onPick: ((any) -> ())?): () -> any
		local current = first or 1
		local buttons: { TextButton } = {}
		for i, v in values do
			buttons[i] = button(parent, fmt(v), if i == current then BLUE else GREY, width, function()
				current = i
				for j, b in buttons do
					recolor(b, if j == i then BLUE else GREY)
				end
				if onPick then
					onPick(v)
				end
			end, 30)
		end
		return function()
			return values[current]
		end
	end

	local function row(parent: Instance, height: number?): Frame
		local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height or 34), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = parent }) :: Frame
		hlist(8).Parent = f
		return f
	end

	-- carte : titre, puis contenu en colonne (taille automatique)
	local cardColor = BLUE -- couleur des badges de titre de la page en cours de construction
	local function card(parent: Instance, title: string, icon: string?, color: Color3?): Frame
		local tint = color or cardColor
		local c = new("Frame", { BackgroundColor3 = CARD, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = parent }, { corner(14), stroke(LINE), pad(14, 16, 16, 16) }) :: Frame
		new("UIGradient", { Color = ColorSequence.new(C(255, 255, 255), C(200, 204, 216)), Rotation = 90, Parent = c })
		vlist(10).Parent = c
		local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = nextOrder(), Parent = c }) :: Frame
		local badge = new("Frame", { BackgroundColor3 = tint, BackgroundTransparency = 0.78, Size = UDim2.fromOffset(30, 30), Parent = head }, { corner(8), new("UIStroke", { Color = tint, Transparency = 0.5, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = icon or "•", TextSize = 16, FontFace = BOLD, TextColor3 = TEXT, Parent = badge })
		new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 1, 0), Text = title, TextSize = 17, FontFace = HEAVY, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = head })
		return c
	end

	local function scrollPage(parent: Instance): ScrollingFrame
		local s = new("ScrollingFrame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = LINE,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Parent = parent,
		}) :: ScrollingFrame
		vlist(12).Parent = s
		pad(2, 2, 12, 12).Parent = s
		return s
	end

	local function clear(frame: Instance)
		for _, c in frame:GetChildren() do
			if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UIGridLayout") then
				c:Destroy()
			end
		end
	end

	------------------------------------------------------------------ fenêtre
	local gui: ScreenGui = new("ScreenGui", { Name = "AdminGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 70, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
	local shade = new("Frame", { Name = "Shade", BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = gui }) :: Frame
	-- support : ombre douce en couches, puis la fenêtre (le UIScale s'applique aux deux)
	local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, Parent = gui }) :: Frame
	for i, t in { 0.86, 0.92, 0.96 } do
		new("Frame", { Name = "Shadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6 + i * 3), Size = UDim2.new(1, i * 14, 1, i * 14), BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = t, Parent = holder }, { corner(16 + i * 7) })
	end
	local window = new("Frame", { Name = "Window", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, Parent = holder }, { corner(18), stroke(C(66, 72, 100), 1.5) }) :: Frame
	new("UIGradient", { Color = ColorSequence.new(C(255, 255, 255), C(185, 188, 200)), Rotation = 90, Parent = window })
	local fit = new("UIScale", { Parent = holder }) :: UIScale
	-- flou du décor derrière le panneau
	local blur = Instance.new("BlurEffect")
	blur.Name = "AdminBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = game:GetService("Lighting")
	local function refit()
		local cam = Workspace.CurrentCamera
		local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
		fit.Scale = math.min(1, (vp.X - 24) / W, (vp.Y - 24) / H)
	end
	refit()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	end

	-- barre latérale
	local side = new("Frame", { Name = "Side", BackgroundColor3 = SIDE, Size = UDim2.new(0, 200, 1, 0), Parent = window }, { corner(18) }) :: Frame
	new("Frame", { BackgroundColor3 = SIDE, BorderSizePixel = 0, Position = UDim2.new(1, -18, 0, 0), Size = UDim2.new(0, 18, 1, 0), Parent = side })
	new("Frame", { BackgroundColor3 = LINE, BackgroundTransparency = 0.4, BorderSizePixel = 0, Position = UDim2.new(1, 0, 0, 16), Size = UDim2.new(0, 1, 1, -32), Parent = side })
	local brand = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 76), Parent = side }) :: Frame
	local logo = new("Frame", { BackgroundColor3 = ACCENT, Position = UDim2.fromOffset(18, 20), Size = UDim2.fromOffset(38, 38), Parent = brand }, { corner(10) })
	new("UIGradient", { Color = ColorSequence.new(C(255, 140, 70), C(235, 50, 90)), Rotation = 45, Parent = logo })
	new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "🛠", TextSize = 20, FontFace = BOLD, TextColor3 = TEXT, Parent = logo })
	new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(66, 18), Size = UDim2.fromOffset(130, 22), Text = "ADMIN", TextSize = 20, FontFace = HEAVY, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = brand })
	new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(66, 40), Size = UDim2.fromOffset(130, 16), Text = "Throw the Car", TextSize = 12, FontFace = MEDIUM, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Parent = brand })
	local nav = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 84), Size = UDim2.new(1, -24, 1, -150), Parent = side }) :: Frame
	vlist(4).Parent = nav
	local serverPill = new("TextLabel", { BackgroundColor3 = CARD, Position = UDim2.new(0, 12, 1, -56), Size = UDim2.new(1, -24, 0, 42), Text = "", TextSize = 12, FontFace = MEDIUM, TextColor3 = MUTED, TextWrapped = true, Parent = side }, { corner(10) }) :: TextLabel

	-- zone de contenu : titre de la page, bouton fermer, pages
	local main = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(200, 0), Size = UDim2.new(1, -200, 1, 0), Parent = window }) :: Frame
	local pageBadge = new("Frame", { Position = UDim2.fromOffset(24, 16), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = BLUE, Parent = main }, { corner(12) }) :: Frame
	local pageBadgeGrad = new("UIGradient", { Color = ColorSequence.new(C(255, 255, 255), C(150, 150, 160)), Rotation = 45, Parent = pageBadge })
	local _ = pageBadgeGrad
	local pageIcon = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", TextSize = 22, FontFace = BOLD, TextColor3 = TEXT, Parent = pageBadge }) :: TextLabel
	local pageTitle = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(84, 15), Size = UDim2.new(1, -160, 0, 28), Text = "", TextSize = 24, FontFace = HEAVY, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = main }) :: TextLabel
	local pageSub = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(84, 44), Size = UDim2.new(1, -160, 0, 18), Text = "", TextSize = 13, FontFace = MEDIUM, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Parent = main }) :: TextLabel
	local underline = new("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(24, 72), Size = UDim2.new(1, -48, 0, 1), BackgroundColor3 = LINE, Parent = main }) :: Frame
	local underlineGrad = new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1) }), Parent = underline })
	local _ = underlineGrad
	local closeBtn = new("TextButton", { AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = FIELD, Text = "X", TextSize = 16, FontFace = HEAVY, TextColor3 = MUTED, Parent = main }, { corner(10), stroke(LINE) }) :: TextButton
	closeBtn.MouseEnter:Connect(function()
		TweenService:Create(closeBtn, TweenInfo.new(0.12), { BackgroundColor3 = RED, TextColor3 = TEXT }):Play()
	end)
	closeBtn.MouseLeave:Connect(function()
		TweenService:Create(closeBtn, TweenInfo.new(0.12), { BackgroundColor3 = FIELD, TextColor3 = MUTED }):Play()
	end)
	local content = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 86), Size = UDim2.new(1, -36, 1, -98), ClipsDescendants = true, Parent = main }) :: Frame

	------------------------------------------------------------------ ouverture
	local isOpen = false
	local onOpen: () -> () = function() end
	local function setOpen(open: boolean)
		if open == isOpen then
			return
		end
		isOpen = open
		if open then
			refit()
			shade.Visible = true
			holder.Visible = true
			fit.Scale *= 0.94
			local target = fit.Scale / 0.94
			TweenService:Create(fit, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = target }):Play()
			TweenService:Create(shade, TweenInfo.new(0.2), { BackgroundTransparency = 0.5 }):Play()
			blur.Enabled = true
			TweenService:Create(blur, TweenInfo.new(0.25), { Size = 14 }):Play()
			onOpen()
		else
			holder.Visible = false
			shade.Visible = false
			shade.BackgroundTransparency = 1
			blur.Size = 0
			blur.Enabled = false
		end
	end
	closeBtn.Activated:Connect(function()
		setOpen(false)
	end)
	local tile = MenuDock.tile("AdminPanelButton", "Admin", "🛠️", RED, 10)
	tile.Activated:Connect(function()
		setOpen(not isOpen)
	end)
	UserInputService.InputBegan:Connect(function(io, processed)
		if not processed and io.KeyCode == Enum.KeyCode.F2 then
			setOpen(not isOpen)
		end
	end)

	------------------------------------------------------------------ appels au serveur
	local function call(action: string, args: any?): any
		local ok, res = pcall(function()
			return remote:InvokeServer(action, args)
		end)
		if not ok or type(res) ~= "table" then
			UI.notify("Admin : pas de réponse du serveur", RED)
			return nil
		end
		if res.msg and res.msg ~= "" and action ~= "snapshot" and action ~= "player" then
			UI.notify(res.msg, if res.ok then GREEN else RED)
		elseif not res.ok and res.msg then
			UI.notify(res.msg, RED)
		end
		return res
	end

	------------------------------------------------------------------ navigation
	local pages: { [string]: CanvasGroup } = {}
	local navButtons: { [string]: TextButton } = {}
	local onShow: { [string]: () -> () } = {}
	local currentPage = ""
	local NAV = {
		{ "players", "👥", "Joueurs", "Donner, gérer et sanctionner les joueurs du serveur", BLUE },
		{ "cars", "🚗", "Voitures", "Donner une voiture, la poser devant toi ou voir sa cinématique", ACCENT },
		{ "boosts", "⚡", "Boosts", "Boosts pour tout le serveur : chance, argent et Force", YELLOW },
		{ "events", "🎬", "Événements", "Grand Prix, cinématiques et annonces", PURPLE },
		{ "me", "🧍", "Moi", "Ton personnage : vitesse, saut et téléportations", GREEN },
		{ "server", "🖥", "Serveur", "État du serveur, sauvegardes, bannissements et journal", C(120, 140, 175) },
	}
	local pageColor: { [string]: Color3 } = {}
	for _, n in NAV do
		pageColor[n[1]] = n[5]
	end
	local function show(id: string)
		currentPage = id
		for _, n in NAV do
			local on = n[1] == id
			local page = pages[n[1]]
			if on and not page.Visible then
				-- arrivée de la page : fondu et petit glissement vers le haut
				page.GroupTransparency = 1
				page.Position = UDim2.fromOffset(0, 10)
				TweenService:Create(page, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }):Play()
			end
			page.Visible = on
			local b = navButtons[n[1]]
			recolor(b, if on then n[5]:Lerp(SIDE, 0.78) else SIDE)
			b.BackgroundTransparency = if on then 0 else 1
			local bar = b:FindFirstChild("Bar") :: Frame
			bar.Visible = on
			local name = b:FindFirstChild("Name") :: TextLabel
			name.TextColor3 = if on then TEXT else MUTED
			local chip = b:FindFirstChild("Chip") :: Frame
			chip.BackgroundTransparency = if on then 0.35 else 0.85
			if on then
				pageTitle.Text = n[3]
				pageSub.Text = n[4]
				pageIcon.Text = n[2]
				pageBadge.BackgroundColor3 = n[5]
				underline.BackgroundColor3 = n[5]
			end
		end
		if onShow[id] then
			onShow[id]()
		end
	end
	for _, n in NAV do
		pages[n[1]] = new("CanvasGroup", { Name = n[1], BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = content })
		local b = button(nav, "", SIDE, 176, function()
			show(n[1])
		end, 46)
		b.Size = UDim2.new(1, 0, 0, 46)
		b.BackgroundTransparency = 1
		b.MouseEnter:Connect(function()
			if currentPage ~= n[1] then
				b.BackgroundTransparency = 0.4
			end
		end)
		b.MouseLeave:Connect(function()
			if currentPage ~= n[1] then
				b.BackgroundTransparency = 1
			end
		end)
		local grad = b:FindFirstChildOfClass("UIGradient")
		if grad then
			grad.Rotation = 0
			grad.Color = ColorSequence.new(C(255, 255, 255), C(150, 150, 160))
		end
		local st = b:FindFirstChildOfClass("UIStroke")
		if st then
			st.Enabled = false
		end
		new("Frame", { Name = "Bar", BackgroundColor3 = n[5], Position = UDim2.fromOffset(0, 11), Size = UDim2.fromOffset(4, 24), Visible = false, Parent = b }, { corner(2) })
		local chip = new("Frame", { Name = "Chip", BackgroundColor3 = n[5], BackgroundTransparency = 0.85, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(30, 30), Parent = b }, { corner(8) })
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = n[2], TextSize = 16, FontFace = BOLD, TextColor3 = TEXT, Parent = chip })
		new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -56, 1, 0), Text = n[3], TextSize = 15, FontFace = BOLD, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Parent = b })
		navButtons[n[1]] = b
	end

	------------------------------------------------------------------ état partagé
	local snapshot: any = nil
	local selected: number? = nil -- UserId du joueur choisi ; nil = personne
	local everyone = false -- « Tout le serveur » choisi
	local detail: any = nil
	local refreshPlayers: () -> () = function() end
	local refreshDetail: () -> () = function() end
	local refreshServer: () -> () = function() end

	local function targetArgs(extra: { [string]: any }?): any?
		if not everyone and not selected then
			UI.notify("Choisis d'abord un joueur", RED)
			return nil
		end
		local args: { [string]: any } = if everyone then { all = true } else { target = selected }
		if extra then
			for k, v in extra do
				args[k] = v
			end
		end
		return args
	end

	local function selectedName(): string
		if everyone then
			return "Tout le serveur"
		end
		if snapshot and selected then
			for _, p in snapshot.players do
				if p.userId == selected then
					return p.name
				end
			end
		end
		return "personne"
	end

	------------------------------------------------------------------ CINÉMATIQUE (aperçu local)
	local previewing = false
	local cutPreview: (() -> ())? = nil
	local function playCinematic(carId: string)
		local car = CarConfig.byId[carId]
		if not car then
			return
		end
		if previewing or CaptureReel.active() then
			UI.notify("Une cinématique est déjà en cours", RED)
			return
		end
		previewing = true
		setOpen(false)
		local rarity = RarityConfig.byId[car.rarity] or RarityConfig.list[1]
		local zone = if car.zone > 0 then car.zone else 1
		local chance = 1
		for _, e in Odds.carChances(zone, 1) do
			if e.car.id == car.id then
				chance = e.p
			end
		end
		local suspense = GameConfig.SUSPENSE_TIME + rarity.revealTime * GameConfig.SUSPENSE_PER_RARITY
		local scene = GameConfig.SCENE_TIME[rarity.index] or 0
		-- Studio : Workspace.PreviewSuspense raccourcit la roulette pour tester les scènes à la chaîne
		local quick = Workspace:GetAttribute("PreviewSuspense")
		if RunService:IsStudio() and typeof(quick) == "number" then
			suspense = quick
		end
		local camera = Workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		UI.setCinematic(true)
		local result = { carId = car.id, uid = math.random(1, 999999), zone = zone, rarity = car.rarity, name = car.name, chance = chance, isNew = false }
		local stop = CaptureReel.play(result, Workspace:GetServerTimeNow(), suspense, scene)
		local done = false
		local function finish()
			if done then
				return
			end
			done = true
			stop()
			task.wait(0.35)
			camera.CameraType = Enum.CameraType.Custom
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				camera.CameraSubject = humanoid
			end
			UI.setCinematic(false)
			previewing = false
		end
		cutPreview = finish
		task.delay(suspense + CaptureReel.presentTime(result, scene) + 1.2, finish)
	end
	-- Studio : Workspace.PreviewCar = identifiant lance l'aperçu sans passer par le panneau (tests des scènes)
	if RunService:IsStudio() then
		-- Workspace.PreviewStop = true coupe l'aperçu en cours (test d'une scène interrompue)
		Workspace:GetAttributeChangedSignal("PreviewStop"):Connect(function()
			if Workspace:GetAttribute("PreviewStop") == true then
				Workspace:SetAttribute("PreviewStop", false)
				if cutPreview then
					task.spawn(cutPreview)
				end
			end
		end)
		Workspace:GetAttributeChangedSignal("PreviewCar"):Connect(function()
			local id = Workspace:GetAttribute("PreviewCar")
			if typeof(id) == "string" and id ~= "" then
				Workspace:SetAttribute("PreviewCar", "")
				playCinematic(id)
			end
		end)
	end

	------------------------------------------------------------------ JOUEURS
	do
		local P = pages.players
		cardColor = BLUE
		local left = new("Frame", { BackgroundColor3 = CARD, Size = UDim2.new(0, 230, 1, 0), Parent = P }, { corner(12), stroke(LINE) }) :: Frame
		local search = new("TextBox", { PlaceholderText = "🔍  Rechercher", Text = "", ClearTextOnFocus = false, TextSize = 14, FontFace = MEDIUM, TextColor3 = TEXT, PlaceholderColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = FIELD, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 34), Parent = left }, { corner(8), pad(0, 10) }) :: TextBox
		local list = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 52), Size = UDim2.new(1, -12, 1, -58), ScrollBarThickness = 4, ScrollBarImageColor3 = LINE, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = left }) :: ScrollingFrame
		vlist(4).Parent = list
		pad(2, 4, 8, 4).Parent = list

		local right = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(244, 0), Size = UDim2.new(1, -244, 1, 0), Parent = P }) :: Frame
		local empty = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "← Choisis un joueur, ou « Tout le serveur »", TextSize = 16, FontFace = MEDIUM, TextColor3 = MUTED, Parent = right }) :: TextLabel
		local sheet = scrollPage(right)
		sheet.Visible = false

		-- en-tête : avatar, nom, statistiques
		local head = new("Frame", { BackgroundColor3 = CARD, Size = UDim2.new(1, 0, 0, 156), LayoutOrder = nextOrder(), ClipsDescendants = true, Parent = sheet }, { corner(14), stroke(LINE) }) :: Frame
		local banner = new("Frame", { BackgroundColor3 = BLUE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 90), Parent = head }) :: Frame
		new("UIGradient", { Color = ColorSequence.new(C(90, 120, 255), C(170, 90, 255)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90, Parent = banner })
		local avatar = new("ImageLabel", { BackgroundColor3 = FIELD, Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(66, 66), Image = "", Parent = head }, { corner(33), new("UIStroke", { Color = TEXT, Thickness = 2, Transparency = 0.2 }) }) :: ImageLabel
		local nameLabel = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(94, 20), Size = UDim2.new(1, -110, 0, 26), Text = "", TextSize = 22, FontFace = HEAVY, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = head }) :: TextLabel
		local subLabel = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(94, 50), Size = UDim2.new(1, -110, 0, 18), Text = "", TextSize = 13, FontFace = MEDIUM, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Parent = head }) :: TextLabel
		local statRow = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 96), Size = UDim2.new(1, -32, 0, 48), Parent = head }) :: Frame
		new("UIGridLayout", { CellSize = UDim2.new(1 / 6, -6, 1, 0), CellPadding = UDim2.fromOffset(6, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = statRow })
		local statLabels: { [string]: TextLabel } = {}
		for i, s in { { "money", "💰 Argent", GREEN }, { "force", "💪 Force", ORANGE }, { "tokens", "🎟 Jetons", PURPLE }, { "cars", "🚗 Voitures", BLUE }, { "rebirths", "🔁 Renaiss.", PINK }, { "income", "📈 Revenu/s", YELLOW } } do
			local cell = new("Frame", { BackgroundColor3 = s[3]:Lerp(CARD, 0.84), LayoutOrder = i, Parent = statRow }, { corner(9), new("UIStroke", { Color = s[3], Transparency = 0.65, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
			new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -12, 0, 14), Text = s[2], TextSize = 11, FontFace = MEDIUM, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Parent = cell })
			statLabels[s[1]] = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 21), Size = UDim2.new(1, -12, 0, 22), Text = "-", TextSize = 17, FontFace = HEAVY, TextColor3 = s[3]:Lerp(TEXT, 0.35), TextXAlignment = Enum.TextXAlignment.Left, Parent = cell })
		end

		-- DONNER : argent, Force, jetons
		local give = card(sheet, "Donner", "🎁")
		for _, g in { { "money", "💰 Argent", GREEN }, { "force", "💪 Force", ORANGE }, { "tokens", "🎟 Jetons", PURPLE } } do
			local r = row(give)
			label(r, g[2], 14, TEXT, BOLD, UDim.new(0, 90), 34)
			for _, v in AdminConfig.GIVE_PRESETS[g[1]] do
				button(r, "+" .. short(v), g[3], 64, function()
					local args = targetArgs({ value = v, mode = "add" })
					if args then
						call(g[1], args)
						refreshDetail()
					end
				end, 30)
			end
			local r2 = row(give)
			label(r2, "", 14, TEXT, BOLD, UDim.new(0, 90), 30)
			local box = input(r2, "Montant libre", 140)
			local function value(): number?
				local v = tonumber((box.Text:gsub("[%s_]", "")))
				if not v then
					UI.notify("Écris un montant (ex. 250000 ou -500)", RED)
				end
				return v
			end
			button(r2, "Donner", GREY, 74, function()
				local v = value()
				local args = v and targetArgs({ value = v, mode = "add" })
				if args then
					call(g[1], args)
					refreshDetail()
				end
			end, 30)
			button(r2, "Fixer", GREY, 60, function()
				local v = value()
				local args = v and targetArgs({ value = v, mode = "set" })
				if args then
					call(g[1], args)
					refreshDetail()
				end
			end, 30)
		end
		local carRow = row(give)
		button(carRow, "🚗  Donner une voiture…", BLUE, 190, function()
			show("cars")
		end)
		local soloOnly: { GuiObject } = {}
		table.insert(soloOnly, button(carRow, "📚  Toute la collection", BLUE, 180, function()
			call("giveCollection", targetArgs())
			refreshDetail()
		end))
		table.insert(soloOnly, button(carRow, "📖  Index complet", BLUE, 150, function()
			call("completeIndex", targetArgs())
			refreshDetail()
		end))
		table.insert(soloOnly, button(carRow, "🎣  Tous les crochets", BLUE, 165, function()
			call("giveHook", targetArgs({ hookId = "all" }))
			refreshDetail()
		end))

		-- PROGRESSION
		local prog = card(sheet, "Progression", "📊")
		table.insert(soloOnly, prog)
		local pr = row(prog)
		label(pr, "Renaissances", 14, TEXT, BOLD, UDim.new(0, 100), 34)
		local rebirthBox = input(pr, "0", 70)
		button(pr, "Fixer", GREY, 60, function()
			local v = tonumber(rebirthBox.Text)
			if v then
				call("rebirths", targetArgs({ value = v }))
				refreshDetail()
			end
		end, 30)
		label(pr, "   Palier de tir", 14, TEXT, BOLD, UDim.new(0, 110), 34)
		local trainBox = input(pr, "1", 70)
		button(pr, "Fixer", GREY, 60, function()
			local v = tonumber(trainBox.Text)
			if v then
				call("trainLevel", targetArgs({ value = v }))
				refreshDetail()
			end
		end, 30)
		local prBase = row(prog)
		label(prBase, "Niveau de base", 14, TEXT, BOLD, UDim.new(0, 110), 34)
		local baseBox = input(prBase, "1", 70)
		button(prBase, "Fixer", GREY, 60, function()
			local v = tonumber(baseBox.Text)
			if v then
				call("baseLevel", targetArgs({ value = v }))
				refreshDetail()
			end
		end, 30)
		local pr2 = row(prog)
		button(pr2, "🔄  Quêtes et cadeau du jour à zéro", GREY, 260, function()
			call("resetDaily", targetArgs())
		end)

		-- DÉPLACER
		local move = card(sheet, "Déplacer", "🧭")
		table.insert(soloOnly, move)
		local mr = row(move)
		button(mr, "📍  Aller vers lui", GREY, 140, function()
			call("goto", targetArgs())
		end)
		button(mr, "🧲  L'amener ici", GREY, 140, function()
			call("bring", targetArgs())
		end)
		button(mr, "🏠  Voir sa base", GREY, 140, function()
			call("tpBase", targetArgs())
		end)
		button(mr, "♻  Réapparaître", GREY, 140, function()
			call("respawn", targetArgs())
		end)

		-- SANCTIONS
		local sanc = card(sheet, "Sanctions", "🚫")
		table.insert(soloOnly, sanc)
		local reasonRow = row(sanc)
		local reason = input(reasonRow, "Raison (montrée au joueur)", 420)
		local sr = row(sanc)
		button(sr, "👢  Expulser", ORANGE, 120, function()
			call("kick", targetArgs({ reason = reason.Text }))
			task.delay(0.5, refreshPlayers)
		end)
		local banHours = AdminConfig.BAN_HOURS
		local banFor = choices(sr, banHours, function(h)
			return if h == 0 then "∞" elseif h >= 24 then (h // 24) .. " j" else h .. " h"
		end, 46, 2)
		danger(sr, "⛔  Bannir", 110, function()
			if selected then
				call("ban", { userId = selected, hours = banFor(), reason = reason.Text })
				task.delay(0.5, refreshPlayers)
			end
		end)
		local sr2 = row(sanc)
		danger(sr2, "🧹  Vider le garage", 160, function()
			call("clearCars", targetArgs())
			refreshDetail()
		end)
		danger(sr2, "💣  Remettre sa partie à zéro", 230, function()
			call("resetData", targetArgs({ confirm = selectedName() }))
			refreshDetail()
		end)

		-- liste des joueurs
		-- photos des joueurs, gardées en cache (une requête par joueur)
		local heads: { [number]: string } = {}
		local function headOf(userId: number, img: ImageLabel)
			if heads[userId] then
				img.Image = heads[userId]
				return
			end
			task.spawn(function()
				local ok, url = pcall(function()
					return Players:GetUserThumbnailAsync(math.max(1, userId), Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
				end)
				if ok then
					heads[userId] = url
					img.Image = url
				end
			end)
		end
		local function entry(text: string, sub: string, isSelected: boolean, onClick: () -> (), userId: number?)
			local b = button(list, "", if isSelected then BLUE:Lerp(CARD, 0.75) else CARD, 200, onClick, 52)
			b.Size = UDim2.new(1, 0, 0, 52)
			local st = b:FindFirstChildOfClass("UIStroke")
			if st and isSelected then
				st.Color = BLUE
				st.Transparency = 0.2
			end
			if isSelected then
				new("Frame", { BackgroundColor3 = BLUE, Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(3, 24), Parent = b }, { corner(2) })
			end
			local pic = new("ImageLabel", { BackgroundColor3 = FIELD, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(36, 36), Image = "", Parent = b }, { corner(18) }) :: ImageLabel
			if userId then
				headOf(userId, pic)
			else
				new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "🌍", TextSize = 18, FontFace = BOLD, TextColor3 = TEXT, Parent = pic })
				pic.BackgroundColor3 = GREEN:Lerp(CARD, 0.6)
			end
			new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(56, 8), Size = UDim2.new(1, -62, 0, 20), Text = text, TextSize = 14, FontFace = BOLD, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = b })
			new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(56, 28), Size = UDim2.new(1, -62, 0, 16), Text = sub, TextSize = 12, FontFace = MEDIUM, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = b })
		end

		local lastThumb: number? = nil
		local function showSheet()
			local any = everyone or selected ~= nil
			empty.Visible = not any
			sheet.Visible = any
			for _, g in soloOnly do
				g.Visible = not everyone
			end
			statRow.Visible = not everyone
			if everyone then
				nameLabel.Text = "🌍  Tout le serveur"
				subLabel.Text = string.format("%d joueur(s) : chaque don va à tout le monde", if snapshot then #snapshot.players else 0)
				avatar.Image = ""
				head.Size = UDim2.new(1, 0, 0, 96)
				lastThumb = nil
			else
				head.Size = UDim2.new(1, 0, 0, 150)
			end
		end

		refreshPlayers = function()
			clear(list)
			if not snapshot then
				return
			end
			local q = search.Text:lower()
			entry("Tout le serveur", #snapshot.players .. " joueur(s)", everyone, function()
				everyone = true
				selected = nil
				refreshPlayers()
				showSheet()
			end)
			for _, p in snapshot.players do
				if q == "" or p.name:lower():find(q, 1, true) or p.display:lower():find(q, 1, true) then
					entry((if p.admin then "⭐ " else "") .. p.display, "@" .. p.name .. "  ·  💰 " .. short(p.money), p.userId == selected and not everyone, function()
						everyone = false
						selected = p.userId
						refreshPlayers()
						showSheet()
						refreshDetail()
					end, p.userId)
				end
			end
		end
		search:GetPropertyChangedSignal("Text"):Connect(refreshPlayers)

		refreshDetail = function()
			if everyone or not selected then
				return
			end
			local res = call("player", { target = selected })
			if not res or not res.ok then
				return
			end
			detail = res.data
			local r = detail.row
			nameLabel.Text = r.display
			subLabel.Text = string.format("@%s  ·  ID %d%s%s  ·  index %d/%d", r.name, r.userId, if r.admin then "  ·  admin" else "", if r.saving then "  ·  sauvegarde…" else "", detail.indexFound, detail.indexTotal)
			statLabels.money.Text = short(r.money)
			statLabels.force.Text = short(r.force)
			statLabels.tokens.Text = short(r.tokens)
			statLabels.cars.Text = tostring(r.cars)
			statLabels.rebirths.Text = tostring(r.rebirths)
			statLabels.income.Text = short(r.income)
			if rebirthBox.Text == "" then
				rebirthBox.PlaceholderText = tostring(r.rebirths)
			end
			trainBox.PlaceholderText = tostring(r.trainLevel)
			baseBox.PlaceholderText = tostring(r.baseLevel)
			if lastThumb ~= r.userId then
				lastThumb = r.userId
				local id = r.userId
				task.spawn(function()
					local ok, img = pcall(function()
						return Players:GetUserThumbnailAsync(math.max(1, id), Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
					end)
					if ok and lastThumb == id then
						avatar.Image = img
					end
				end)
			end
		end
	end

	------------------------------------------------------------------ VOITURES
	do
		local P = pages.cars
		cardColor = ACCENT
		local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 72), Parent = P }) :: Frame
		vlist(6).Parent = top
		local r1 = row(top, 34)
		local search = input(r1, "🔍  Rechercher une voiture", 260)
		local forLabel = label(r1, "", 14, MUTED, MEDIUM, UDim.new(0, 360), 34)
		local r2 = row(top, 28)
		local rarityFilter: string? = nil
		local rarityButtons: { [string]: TextButton } = {}
		local renderCars: () -> () = function() end
		local function setFilter(id: string?)
			rarityFilter = id
			for k, b in rarityButtons do
				local r = RarityConfig.byId[k]
				recolor(b, if k == (id or "all") then (if r then r.color:Lerp(C(0, 0, 0), 0.35) else BLUE) else GREY)
			end
			renderCars()
		end
		rarityButtons.all = button(r2, "Toutes", BLUE, 70, function()
			setFilter(nil)
		end, 26)
		for _, r in RarityConfig.list do
			rarityButtons[r.id] = button(r2, r.name, GREY, math.max(58, utf8.len(r.name) * 8 + 14), function()
				setFilter(r.id)
			end, 26)
			new("Frame", { BackgroundColor3 = r.color, Position = UDim2.new(0, 6, 1, -4), Size = UDim2.new(1, -12, 0, 2), BorderSizePixel = 0, Parent = rarityButtons[r.id] })
		end
		for _, b in rarityButtons do
			b.TextSize = 12
		end

		local grid = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 1, -146), ScrollBarThickness = 5, ScrollBarImageColor3 = LINE, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = P }) :: ScrollingFrame
		new("UIGridLayout", { CellSize = UDim2.new(0.25, -8, 0, 138), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		pad(2, 2, 10, 6).Parent = grid

		-- barre d'action en bas
		local bar = new("Frame", { BackgroundColor3 = CARD, Position = UDim2.new(0, 0, 1, -58), Size = UDim2.new(1, 0, 0, 58), Parent = P }, { corner(12), stroke(LINE), pad(0, 12) }) :: Frame
		hlist(8).Parent = bar
		local pickLabel = label(bar, "Choisis une voiture", 14, TEXT, BOLD, UDim.new(0, 210), 34)
		local count = choices(bar, { 1, 5, 10 }, function(v)
			return "×" .. v
		end, 40)
		local selectedCar: string? = nil
		local function need(): string?
			if not selectedCar then
				UI.notify("Choisis une voiture", RED)
			end
			return selectedCar
		end
		button(bar, "🎁  Donner", GREEN, 104, function()
			local id = need()
			local args = id and targetArgs({ carId = id, count = count() })
			if args then
				call("giveCar", args)
				refreshDetail()
			end
		end)
		button(bar, "📦  Devant moi", GREY, 116, function()
			local id = need()
			if id then
				call("showcase", { carId = id })
			end
		end)
		button(bar, "🎬  Cinématique", PURPLE, 128, function()
			local id = need()
			if id then
				playCinematic(id)
			end
		end)

		local sorted = table.clone(CarConfig.list)
		table.sort(sorted, function(a, b)
			local ra, rb = rarityRank(a.rarity), rarityRank(b.rarity)
			if ra ~= rb then
				return ra > rb
			end
			return a.name < b.name
		end)

		-- une carte par voiture, construite une fois : aperçu 3D, nom, rareté ; le filtre ne fait que masquer
		local cells: { [string]: TextButton } = {}
		local function styleCell(id: string)
			local cell = cells[id]
			if not cell then
				return
			end
			local r = RarityConfig.byId[CarConfig.byId[id].rarity]
			local on = id == selectedCar
			cell.BackgroundColor3 = if on then r.color:Lerp(CARD, 0.7) else CARD
			local st = cell:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Color = if on then r.color else LINE
			st.Thickness = if on then 2 else 1
		end
		local previewQueue: { () -> () } = {}
		local function buildCells()
			for i, car in sorted do
				local r = RarityConfig.byId[car.rarity]
				local cell = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = CARD, LayoutOrder = i, ClipsDescendants = true, Parent = grid }, { corner(12), stroke(LINE) }) :: TextButton
				-- halo de rareté derrière la voiture
				local glow = new("Frame", { BackgroundColor3 = r.color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 86), Parent = cell }) :: Frame
				new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90, Parent = glow })
				local view = new("ViewportFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 0, 84), Ambient = C(200, 200, 215), LightColor = C(255, 248, 235), LightDirection = Vector3.new(-1, -1.2, -0.8), Parent = cell }) :: ViewportFrame
				new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 88), Size = UDim2.new(1, -20, 0, 20), Text = car.name, TextSize = 14, FontFace = BOLD, TextColor3 = TEXT, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, Parent = cell })
				local chip = new("Frame", { BackgroundColor3 = r.color, BackgroundTransparency = 0.75, Position = UDim2.fromOffset(10, 111), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Parent = cell }, { corner(9), pad(0, 8) })
				new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Text = r.name .. (if car.zone > 0 then " · Z" .. car.zone else " · spéciale"), TextSize = 11, FontFace = BOLD, TextColor3 = r.color:Lerp(TEXT, 0.25), Parent = chip })
				cell.MouseEnter:Connect(function()
					if car.id ~= selectedCar then
						TweenService:Create(cell, TweenInfo.new(0.12), { BackgroundColor3 = FIELD }):Play()
					end
				end)
				cell.MouseLeave:Connect(function()
					styleCell(car.id)
				end)
				cell.Activated:Connect(function()
					local old = selectedCar
					selectedCar = car.id
					pickLabel.Text = car.name
					pickLabel.TextColor3 = r.color
					if old then
						styleCell(old)
					end
					styleCell(car.id)
				end)
				cells[car.id] = cell
				table.insert(previewQueue, function()
					local model = CarFactory.build(car.id, false, false)
					local cf, size = model:GetBoundingBox()
					model:PivotTo(CFrame.Angles(0, math.rad(-35), 0) * CFrame.new(-cf.Position))
					model.Parent = view
					local camera = Instance.new("Camera")
					camera.FieldOfView = 30
					camera.Parent = view
					view.CurrentCamera = camera
					local dist = (math.max(size.X, size.Z) * 0.5) / math.tan(math.rad(15)) * 0.86
					camera.CFrame = CFrame.lookAt(Vector3.new(0, dist * 0.33, dist), Vector3.new(0, -size.Y * 0.05, 0))
				end)
			end
			-- les aperçus 3D se construisent par petits paquets pour ne pas figer l'écran
			task.spawn(function()
				for i, job in previewQueue do
					pcall(job)
					if i % 6 == 0 then
						task.wait()
					end
				end
				table.clear(previewQueue)
			end)
		end
		renderCars = function()
			if next(cells) == nil then
				buildCells()
			end
			local q = search.Text:lower()
			for _, car in sorted do
				local cell = cells[car.id]
				cell.Visible = (not rarityFilter or car.rarity == rarityFilter) and (q == "" or car.name:lower():find(q, 1, true) ~= nil or car.id:find(q, 1, true) ~= nil)
			end
		end
		search:GetPropertyChangedSignal("Text"):Connect(renderCars)
		onShow.cars = function()
			forLabel.Text = "Pour : " .. selectedName() .. (if not everyone and not selected then "  (choisis un joueur dans Joueurs)" else "")
			if next(cells) == nil then
				setFilter(nil)
			end
		end
	end

	------------------------------------------------------------------ BOOSTS
	local refreshBoosts: () -> () = function() end
	do
		local page = scrollPage(pages.boosts)
		cardColor = YELLOW
		local KINDS = {
			{ "luck", "🍀", "Chance", "Multiplie la chance du crochet de tout le monde", C(70, 200, 120), "ServerLuck" },
			{ "money", "💰", "Argent", "Multiplie l'argent que rapportent les bases", C(255, 200, 60), "ServerMoneyBoost" },
			{ "force", "💪", "Force", "Multiplie la Force gagnée à l'entraînement", C(255, 120, 60), "ServerForceBoost" },
		}
		local states: { [string]: TextLabel } = {}
		for _, k in KINDS do
			local c = card(page, k[3], k[2], k[5])
			local st = c:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Color = k[5]
			st.Transparency = 0.7
			label(c, k[4], 13, MUTED)
			-- état en pastille : vert vif quand le boost tourne, gris sinon
			local pill = new("Frame", { BackgroundColor3 = FIELD, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = nextOrder(), Parent = c }, { corner(13), pad(0, 12) }) :: Frame
			states[k[1]] = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, Text = "", TextSize = 13, FontFace = BOLD, TextColor3 = MUTED, Parent = pill }) :: TextLabel
			local r = row(c)
			label(r, "Multiplicateur", 13, MUTED, MEDIUM, UDim.new(0, 104), 30)
			local mult = choices(r, AdminConfig.BOOST_MULTS, function(v)
				return "×" .. v
			end, 52)
			label(r, "   Durée", 13, MUTED, MEDIUM, UDim.new(0, 64), 30)
			local minutes = choices(r, AdminConfig.BOOST_MINUTES, function(v)
				return v .. " min"
			end, 66, 2)
			local r2 = row(c)
			button(r2, "⚡  Lancer pour tout le serveur", GREEN, 240, function()
				call("boost", { kind = k[1], mult = mult(), minutes = minutes() })
				refreshBoosts()
			end)
			button(r2, "Arrêter", GREY, 90, function()
				call("boost", { kind = k[1], mult = 1, minutes = 1 })
				refreshBoosts()
			end)
		end
		refreshBoosts = function()
			local now = Workspace:GetServerTimeNow()
			for _, k in KINDS do
				local m = Workspace:GetAttribute(k[6])
				local ends = Workspace:GetAttribute(k[6] .. "Ends")
				if type(m) == "number" and m > 1 and type(ends) == "number" then
					states[k[1]].Text = string.format("● ACTIF  ×%s  ·  encore %s", tostring(m), duration(ends - now))
					states[k[1]].TextColor3 = k[5]:Lerp(TEXT, 0.2);
					(states[k[1]].Parent :: Frame).BackgroundColor3 = k[5]:Lerp(CARD, 0.78)
				else
					states[k[1]].Text = "○ INACTIF"
					states[k[1]].TextColor3 = MUTED;
					(states[k[1]].Parent :: Frame).BackgroundColor3 = FIELD
				end
			end
		end
		onShow.boosts = refreshBoosts
	end

	------------------------------------------------------------------ ÉVÉNEMENTS
	local raceState: TextLabel
	do
		local page = scrollPage(pages.events)
		cardColor = PURPLE
		local gp = card(page, "Grand Prix", "🏁")
		raceState = label(gp, "", 14, MUTED)
		local r = row(gp)
		button(r, "🏁  Lancer le Grand Prix", ACCENT, 220, function()
			call("race")
			task.delay(0.5, refreshServer)
		end)

		local cine = card(page, "Cinématiques", "🎬")
		label(cine, "Regarde la roulette de capture et la mise en scène d'une rareté (seulement sur ton écran).", 13, MUTED)
		local zr = row(cine)
		label(zr, "Zone", 13, MUTED, MEDIUM, UDim.new(0, 50), 30)
		local zoneValues = { 0 }
		for i = 1, ZoneConfig.count do
			table.insert(zoneValues, i)
		end
		local zone = choices(zr, zoneValues, function(v)
			return if v == 0 then "Toutes" else tostring(v)
		end, 46)
		local rr = row(cine)
		for _, rarity in RarityConfig.list do
			local b = button(rr, rarity.name, rarity.color:Lerp(C(0, 0, 0), 0.45), 120, function()
				local pool = {}
				local z = zone()
				for _, car in CarConfig.list do
					if car.rarity == rarity.id and (z == 0 or car.zone == z) then
						table.insert(pool, car.id)
					end
				end
				if #pool == 0 then
					for _, car in CarConfig.list do
						if car.rarity == rarity.id then
							table.insert(pool, car.id)
						end
					end
				end
				if #pool == 0 then
					UI.notify("Aucune voiture de cette rareté", RED)
					return
				end
				playCinematic(pool[math.random(1, #pool)])
			end, 38)
			local st = b:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Color = rarity.color
			st.Thickness = 1.5
			st.Transparency = 0
		end

		local ann = card(page, "Annonce", "📢")
		label(ann, "Un message en haut de l'écran de tous les joueurs (filtré par Roblox).", 13, MUTED)
		local ar = row(ann)
		local text = input(ar, "Ton message…", 440)
		button(ar, "Envoyer", BLUE, 100, function()
			local res = call("announce", { text = text.Text })
			if res and res.ok then
				text.Text = ""
			end
		end)

		local day = card(page, "Jour suivant", "🌅")
		label(day, "Passe tout le serveur au lendemain : cadeau du jour et quêtes se renouvellent.", 13, MUTED)
		button(row(day), "🌅  Passer au jour suivant", GREY, 220, function()
			call("newDay")
		end)
	end

	------------------------------------------------------------------ MOI
	do
		local page = scrollPage(pages.me)
		cardColor = GREEN
		local body = card(page, "Mon personnage", "🧍")
		local r1 = row(body)
		label(r1, "Vitesse", 14, TEXT, BOLD, UDim.new(0, 80), 30)
		choices(r1, AdminConfig.SPEED_CHOICES, tostring, 56, 1, function(v)
			call("self", { walkSpeed = v })
		end)
		local r2 = row(body)
		label(r2, "Saut", 14, TEXT, BOLD, UDim.new(0, 80), 30)
		choices(r2, AdminConfig.JUMP_CHOICES, tostring, 56, 1, function(v)
			call("self", { jump = v })
		end)

		local tp = card(page, "Se téléporter", "🌀")
		local r3 = row(tp)
		button(r3, "🏠  Ma base", GREY, 120, function()
			call("tpBase", {})
		end)
		button(r3, "🚩  Départ", GREY, 120, function()
			call("tpSpawn", {})
		end)
		label(tp, "Zones de lancer", 13, MUTED)
		local r4 = row(tp)
		for _, z in ZoneConfig.list do
			local b = button(r4, z.index .. ". " .. z.name, z.color:Lerp(C(0, 0, 0), 0.5), 170, function()
				call("tpZone", { zone = z.index })
			end)
			local st = b:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Color = z.color
			st.Thickness = 1.5
			st.Transparency = 0
			b.TextSize = 13
		end
	end

	------------------------------------------------------------------ SERVEUR
	local logList: Frame
	local serverStats: { [string]: TextLabel } = {}
	do
		local page = scrollPage(pages.server)
		cardColor = C(120, 140, 175)
		local stats = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 66), LayoutOrder = nextOrder(), Parent = page }) :: Frame
		new("UIGridLayout", { CellSize = UDim2.new(1 / 6, -8, 1, 0), CellPadding = UDim2.fromOffset(8, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = stats })
		for i, s in { { "players", "👥 Joueurs", BLUE }, { "fps", "⚡ FPS serveur", GREEN }, { "memory", "🧠 Mémoire", PURPLE }, { "uptime", "⏱ En ligne", YELLOW }, { "version", "🏷 Version", ORANGE }, { "job", "🖥 Serveur", PINK } } do
			local cell = new("Frame", { BackgroundColor3 = s[3]:Lerp(CARD, 0.85), LayoutOrder = i, Parent = stats }, { corner(12), new("UIStroke", { Color = s[3], Transparency = 0.6, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
			new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -16, 0, 14), Text = s[2], TextSize = 12, FontFace = MEDIUM, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Parent = cell })
			serverStats[s[1]] = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -20, 0, 28), Text = "-", TextSize = 20, FontFace = HEAVY, TextColor3 = s[3]:Lerp(TEXT, 0.4), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, Parent = cell })
		end

		local act = card(page, "Actions", "🛠")
		local r = row(act)
		button(r, "💾  Sauvegarder tout le monde", GREEN, 230, function()
			call("saveAll")
		end)
		danger(r, "🛑  Fermer le serveur", 190, function()
			call("shutdown", { confirm = "FERMER" })
		end)

		local ban = card(page, "Bannir par identifiant", "⛔")
		label(ban, "Pour un joueur absent du serveur : son UserId (nombre sur sa page Roblox).", 13, MUTED)
		local br = row(ban)
		local idBox = input(br, "UserId", 140)
		local reasonBox = input(br, "Raison", 220)
		local br2 = row(ban)
		local hours = choices(br2, AdminConfig.BAN_HOURS, function(h)
			return if h == 0 then "∞" elseif h >= 24 then (h // 24) .. " j" else h .. " h"
		end, 46, 2)
		danger(br2, "⛔  Bannir", 110, function()
			local id = tonumber(idBox.Text)
			if id then
				call("ban", { userId = id, hours = hours(), reason = reasonBox.Text })
			end
		end)
		button(br2, "Débannir", GREY, 100, function()
			local id = tonumber(idBox.Text)
			if id then
				call("unban", { userId = id })
			end
		end)

		local log = card(page, "Journal des actions", "📜")
		logList = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = log }) :: Frame
		vlist(4).Parent = logList
	end

	------------------------------------------------------------------ rafraîchissement
	refreshServer = function()
		local res = call("snapshot")
		if not res or not res.ok then
			return
		end
		snapshot = res.data
		local s = snapshot.server
		serverPill.Text = string.format("👥 %d/%d   ·   %d FPS\n%s", s.players, s.maxPlayers, s.fps, if s.raceRunning then "🏁 Grand Prix en cours" else "Serveur " .. s.jobId)
		serverStats.players.Text = s.players .. " / " .. s.maxPlayers
		serverStats.fps.Text = tostring(s.fps)
		serverStats.memory.Text = s.memory .. " Mo"
		serverStats.uptime.Text = duration(s.uptime)
		serverStats.version.Text = if s.studio then "Studio" else "v" .. s.placeVersion
		serverStats.job.Text = if s.jobId ~= "" then s.jobId:sub(1, 8) else "local"
		raceState.Text = if s.raceRunning then "● Un Grand Prix est en cours" else "○ Aucun Grand Prix en cours : lance-le pour tout le serveur"
		raceState.TextColor3 = if s.raceRunning then GREEN else MUTED
		if selected and not everyone then
			local still = false
			for _, p in snapshot.players do
				if p.userId == selected then
					still = true
				end
			end
			if not still then
				selected = nil
			end
		end
		if currentPage == "players" then
			refreshPlayers()
		end
		if currentPage == "server" then
			clear(logList)
			if #snapshot.log == 0 then
				label(logList, "Aucune action pour l'instant", 13, MUTED)
			end
			for _, e in snapshot.log do
				local line = label(logList, string.format("%s   %s   %s", os.date("%H:%M:%S", e.t), e.who, e.text), 13, TEXT)
				line.TextWrapped = true
				line.AutomaticSize = Enum.AutomaticSize.Y
			end
		end
	end
	onShow.players = function()
		refreshServer()
	end
	onShow.server = refreshServer
	onShow.events = refreshServer
	onOpen = function()
		refreshServer()
		if currentPage == "players" then
			refreshDetail()
		end
		if onShow[currentPage] then
			onShow[currentPage]()
		end
	end
	show("players")

	task.spawn(function()
		local n = 0
		while true do
			task.wait(1)
			if isOpen and player:GetAttribute("IsAdmin") then
				n += 1
				if currentPage == "boosts" then
					refreshBoosts()
				end
				if n % 3 == 0 and currentPage ~= "cars" then
					refreshServer()
					if currentPage == "players" then
						refreshDetail()
					end
				end
			end
		end
	end)
end

if player:GetAttribute("IsAdmin") then
	task.spawn(start)
end
player:GetAttributeChangedSignal("IsAdmin"):Connect(function()
	if player:GetAttribute("IsAdmin") then
		start()
	end
end)

return AdminController
