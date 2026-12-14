--!strict
-- Panneau admin (affichage seulement : chaque commande est vérifiée et exécutée par AdminService).
-- N'apparaît que pour les joueurs que le serveur a marqués IsAdmin. Quatre onglets :
--  * JOUEURS : liste du serveur, fiche du joueur choisi (argent, Force, jetons, palier, renaissances,
--    voitures), déplacements, index, crochets, quêtes, expulsion, bannissement, remise à zéro.
--  * VOITURES : les 116 voitures (recherche, filtre de rareté) à donner au joueur choisi ou à poser devant soi.
--  * SERVEUR : état du serveur, annonce, bonus de chance, Grand Prix, jour suivant, sauvegarde, vitesse,
--    bannissement par UserId, fermeture.
--  * JOURNAL : les dernières actions admin du serveur.
-- Les actions qui détruisent quelque chose demandent un deuxième clic (« Confirmer ? »).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdminConfig = require(Shared.Config.AdminConfig)
local CarConfig = require(Shared.Config.CarConfig)
local RarityConfig = require(Shared.Config.RarityConfig)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local Panel = require(script.Parent.Panel)

local AdminController = {}

local player = Players.LocalPlayer
local RED = Color3.fromRGB(235, 70, 70)
local GREY = Color3.fromRGB(70, 76, 98)
local BLUE = Color3.fromRGB(70, 140, 255)
local GREEN = Ui.GREEN
local ORANGE = Color3.fromRGB(255, 140, 40)
local Z = 42

local started = false

local function start()
	if started then
		return
	end
	started = true
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminCall") :: RemoteFunction

	local handle = Panel.create("AdminPanel", "ADMIN", "ADMIN", RED, Vector2.new(960, 580), 3)
	local button = handle.button
	button.AnchorPoint = Vector2.new(0, 0)
	button.Position = UDim2.fromOffset(262, 62)
	button.Size = UDim2.fromOffset(112, 40)
	local body = handle.body
	local panel = handle.panel

	-- le panneau rétrécit pour tenir dans l'écran
	local fit = Ui.new("UIScale", { Parent = panel }) :: UIScale
	local function refit()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		fit.Scale = math.min(1, (vp.X - 20) / 960, (vp.Y - 20) / 580)
	end
	refit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	end

	------------------------------------------------------------------ aides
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

	local function btn(parent: Instance, text: string, color: Color3, pos: UDim2, size: UDim2, onClick: () -> ()): TextButton
		return Ui.button({ Text = text, BackgroundColor3 = color, Position = pos, Size = size, ZIndex = Z + 1, Parent = parent }, onClick)
	end

	-- bouton à double clic : le 1er clic arme (« Confirmer ? »), le 2e dans les 3 s exécute
	local function dangerBtn(parent: Instance, text: string, pos: UDim2, size: UDim2, onConfirm: () -> ()): TextButton
		local armed = 0
		local b: TextButton
		b = btn(parent, text, RED, pos, size, function()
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

	local function box(parent: Instance, placeholder: string, pos: UDim2, size: UDim2): TextBox
		return Ui.new("TextBox", {
			PlaceholderText = placeholder,
			Text = "",
			ClearTextOnFocus = false,
			Font = Ui.BODY,
			TextScaled = true,
			TextColor3 = Ui.WHITE,
			PlaceholderColor3 = Color3.fromRGB(150, 155, 175),
			BackgroundColor3 = Color3.fromRGB(45, 48, 64),
			Position = pos,
			Size = size,
			ZIndex = Z + 1,
			Parent = parent,
		}, { Ui.corner(8), Ui.stroke(Color3.fromRGB(90, 96, 120), 1.5), Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }) })
	end

	local function text(parent: Instance, s: string, pos: UDim2, size: UDim2, color: Color3?, align: Enum.TextXAlignment?): TextLabel
		return Ui.label({ Text = s, Font = Ui.BODY, Position = pos, Size = size, TextColor3 = color or Ui.WHITE, TextXAlignment = align or Enum.TextXAlignment.Left, ZIndex = Z + 1, Parent = parent })
	end

	local function scroller(parent: Instance, pos: UDim2, size: UDim2, padding: number?): ScrollingFrame
		local s = Ui.new("ScrollingFrame", { Position = pos, Size = size, BackgroundColor3 = Color3.fromRGB(26, 28, 38), BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = Z, Parent = parent }, { Ui.corner(10) }) :: ScrollingFrame
		Ui.new("UIListLayout", { Padding = UDim.new(0, padding or 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
		Ui.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 6), Parent = s })
		return s
	end

	local function clear(frame: Instance)
		for _, c in frame:GetChildren() do
			if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UIGridLayout") then
				c:Destroy()
			end
		end
	end

	local function cycle(parent: Instance, values: { any }, fmt: (any) -> string, pos: UDim2, size: UDim2): () -> any
		local i = 1
		local b: TextButton
		b = btn(parent, fmt(values[1]), GREY, pos, size, function()
			i = i % #values + 1
			b.Text = fmt(values[i])
		end)
		return function()
			return values[i]
		end
	end

	local function duration(s: number): string
		local h, m = math.floor(s / 3600), math.floor(s / 60) % 60
		return if h > 0 then string.format("%d h %02d", h, m) else string.format("%d min", m)
	end

	------------------------------------------------------------------ onglets
	local tabs: { [string]: Frame } = {}
	local tabButtons: { [string]: TextButton } = {}
	local current = "players"
	local onTab: { [string]: () -> () } = {}
	local order = { { "players", "JOUEURS" }, { "cars", "VOITURES" }, { "server", "SERVEUR" }, { "log", "JOURNAL" } }
	for i, t in order do
		local id = t[1]
		tabs[id] = Ui.new("Frame", { Name = id, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), Visible = id == current, ZIndex = Z, Parent = body })
		tabButtons[id] = btn(body, t[2], if id == current then RED else GREY, UDim2.new((i - 1) * 0.25, 2, 0, 0), UDim2.new(0.25, -4, 0, 38), function()
			current = id
			for k, f in tabs do
				f.Visible = k == id
				tabButtons[k].BackgroundColor3 = if k == id then RED else GREY
			end
			if onTab[id] then
				onTab[id]()
			end
		end)
		tabButtons[id].Name = "Tab_" .. id
	end

	------------------------------------------------------------------ état partagé
	local snapshot: any = nil
	local selected: number? = nil -- UserId du joueur choisi
	local selectedName = ""
	local detail: any = nil

	------------------------------------------------------------------ JOUEURS
	local P = tabs.players
	local list = scroller(P, UDim2.fromOffset(0, 0), UDim2.new(0, 250, 1, 0))
	local right = Ui.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(262, 0), Size = UDim2.new(1, -262, 1, 0), ZIndex = Z, Parent = P }) :: Frame
	local header = text(right, "Choisis un joueur à gauche", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 26), Ui.ACCENT)
	local statsLine = text(right, "", UDim2.fromOffset(0, 28), UDim2.new(1, 0, 0, 20), Color3.fromRGB(210, 215, 230))
	local statsLine2 = text(right, "", UDim2.fromOffset(0, 50), UDim2.new(1, 0, 0, 20), Color3.fromRGB(210, 215, 230))

	local function target(): any
		return selected
	end

	-- valeurs
	local valueBox = box(right, "Valeur (ex. 100000, -500)", UDim2.fromOffset(0, 78), UDim2.new(0.3, -6, 0, 36))
	local statButtons = {
		{ "+ ARGENT", "money", "add" }, { "= ARGENT", "money", "set" },
		{ "+ FORCE", "force", "add" }, { "= FORCE", "force", "set" },
		{ "+ JETONS", "tokens", "add" }, { "= JETONS", "tokens", "set" },
		{ "= PALIER TIR", "trainLevel", "set" }, { "= RENAISS.", "rebirths", "set" },
	}
	local refreshDetail: () -> ()
	for i, s in statButtons do
		local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
		btn(right, s[1], if s[3] == "add" then GREEN else BLUE, UDim2.new(0.3 + col * 0.175, 0, 0, 78 + row * 42), UDim2.new(0.175, -6, 0, 36), function()
			local v = tonumber((valueBox.Text:gsub("[%s_]", "")))
			if not selected or not v then
				UI.notify("Choisis un joueur et une valeur", RED)
				return
			end
			call(s[2], { target = target(), value = v, mode = s[3] })
			refreshDetail()
		end)
	end

	-- actions rapides
	local quick = {
		{ "ALLER VERS", BLUE, "goto" }, { "AMENER", BLUE, "bring" }, { "RÉAPPARAÎTRE", BLUE, "respawn" },
		{ "INDEX COMPLET", ORANGE, "completeIndex" }, { "TOUS CROCHETS", ORANGE, "giveHook" }, { "RESET QUÊTES", ORANGE, "resetDaily" },
	}
	for i, q in quick do
		btn(right, q[1], q[2], UDim2.new((i - 1) / 6, 0, 0, 164), UDim2.new(1 / 6, -6, 0, 36), function()
			if not selected then
				UI.notify("Choisis un joueur", RED)
				return
			end
			call(q[3], { target = target(), hookId = "all" })
			refreshDetail()
		end)
	end

	-- modération
	local reasonBox = box(right, "Raison (expulsion / bannissement)", UDim2.fromOffset(0, 208), UDim2.new(0.34, -6, 0, 36))
	local banHours = cycle(right, AdminConfig.BAN_HOURS, function(h)
		return if h == 0 then "BAN : DÉFINITIF" elseif h >= 24 then "BAN : " .. (h / 24) .. " J" else "BAN : " .. h .. " H"
	end, UDim2.new(0.34, 0, 0, 208), UDim2.new(0.18, -6, 0, 36))
	dangerBtn(right, "EXPULSER", UDim2.new(0.52, 0, 0, 208), UDim2.new(0.16, -6, 0, 36), function()
		if selected then
			call("kick", { target = selected, reason = reasonBox.Text })
		end
	end)
	dangerBtn(right, "BANNIR", UDim2.new(0.68, 0, 0, 208), UDim2.new(0.14, -6, 0, 36), function()
		if selected then
			call("ban", { userId = selected, hours = banHours(), reason = reasonBox.Text })
		end
	end)
	dangerBtn(right, "REMISE À 0", UDim2.new(0.82, 0, 0, 208), UDim2.new(0.18, -6, 0, 36), function()
		if selected then
			call("resetData", { target = selected, confirm = selectedName })
			refreshDetail()
		end
	end)

	-- voitures du joueur
	local carsTitle = text(right, "Voitures", UDim2.fromOffset(0, 254), UDim2.new(0.6, 0, 0, 22), Ui.ACCENT)
	dangerBtn(right, "VIDER LE GARAGE", UDim2.new(0.7, 0, 0, 250), UDim2.new(0.3, 0, 0, 30), function()
		if selected then
			call("clearCars", { target = selected })
			refreshDetail()
		end
	end)
	local carList = scroller(right, UDim2.fromOffset(0, 286), UDim2.new(1, 0, 1, -286), 3)

	local lastSig = ""
	local function renderDetail()
		if not detail then
			clear(carList)
			lastSig = ""
			header.Text = if selected then selectedName .. " (chargement...)" else "Choisis un joueur à gauche"
			statsLine.Text = ""
			statsLine2.Text = ""
			carsTitle.Text = "Voitures"
			return
		end
		local r = detail.row
		header.Text = string.format("%s (@%s)  ·  %d%s", r.display, r.name, r.userId, if r.admin then "  ·  ADMIN" else "")
		statsLine.Text = string.format("Argent %s  ·  Force %s  ·  Jetons %d  ·  Palier tir %d  ·  Renaissances %d", Ui.formatMoney(r.money), Ui.formatNumber(r.force), r.tokens, r.trainLevel, r.rebirths)
		local hook = ""
		for _, h in detail.hooks do
			if h.equipped then
				hook = h.name
			end
		end
		statsLine2.Text = string.format("Revenu %s/s  ·  Index %d/%d  ·  Crochet : %s  ·  Captures %d  ·  Sauvegarde %s", Ui.formatRate(r.income), detail.indexFound, detail.indexTotal, hook, detail.stats.captures, if r.saving then "oui" else "NON")
		carsTitle.Text = string.format("Voitures (%d)", #detail.cars)
		-- la liste n'est refaite que si les voitures ont changé (garde la position de défilement)
		local uids = {}
		for _, c in detail.cars do
			table.insert(uids, c.uid)
		end
		local sig = tostring(selected) .. ":" .. table.concat(uids, ",")
		if sig == lastSig then
			return
		end
		lastSig = sig
		clear(carList)
		for i, c in detail.cars do
			local rar = RarityConfig.byId[c.rarity]
			local row = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(40, 43, 58), LayoutOrder = i, ZIndex = Z + 1, Parent = carList }, { Ui.corner(6) })
			Ui.new("Frame", { Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = rar and rar.color or GREY, BorderSizePixel = 0, ZIndex = Z + 2, Parent = row })
			text(row, string.format("%s  ·  %s  ·  #%d", c.name, rar and rar.name or c.rarity, c.uid), UDim2.fromOffset(14, 4), UDim2.new(1, -130, 1, -8))
			btn(row, "RETIRER", RED, UDim2.new(1, -110, 0, 2), UDim2.new(0, 106, 1, -4), function()
				call("removeCar", { target = selected, uid = c.uid })
				refreshDetail()
			end)
		end
	end

	function refreshDetail()
		if not selected then
			detail = nil
			renderDetail()
			return
		end
		local res = call("player", { target = selected })
		detail = res and res.ok and res.data or nil
		renderDetail()
	end

	local listSig = ""
	local function renderList()
		if not snapshot then
			return
		end
		local parts = { tostring(selected) }
		for _, r in snapshot.players do
			table.insert(parts, r.userId .. ":" .. r.money .. ":" .. r.cars)
		end
		local sig = table.concat(parts, "|")
		if sig == listSig then
			return
		end
		listSig = sig
		clear(list)
		for i, r in snapshot.players do
			local b = btn(list, "", if r.userId == selected then RED else Color3.fromRGB(44, 47, 64), UDim2.new(), UDim2.new(1, 0, 0, 46), function()
				selected = r.userId
				selectedName = r.name
				detail = nil
				renderList()
				refreshDetail()
			end)
			b.LayoutOrder = i
			b.Name = "Player_" .. r.userId
			b.TextTransparency = 1
			text(b, (if r.admin then "★ " else "") .. r.display, UDim2.fromScale(0, 0), UDim2.new(1, 0, 0.55, 0))
			text(b, Ui.formatMoney(r.money) .. "  ·  " .. r.cars .. " voit.", UDim2.fromScale(0, 0.55), UDim2.new(1, 0, 0.45, 0), Color3.fromRGB(200, 205, 220))
		end
	end

	------------------------------------------------------------------ VOITURES
	local C = tabs.cars
	local search = box(C, "Rechercher une voiture...", UDim2.fromOffset(0, 0), UDim2.new(0.34, -6, 0, 36))
	local rarities: { string } = { "Toutes" }
	for _, r in RarityConfig.list do
		table.insert(rarities, r.id)
	end
	local rarityFilter = "Toutes"
	local rarityBtn: TextButton
	local renderCars: () -> ()
	rarityBtn = btn(C, "RARETÉ : TOUTES", GREY, UDim2.new(0.34, 0, 0, 0), UDim2.new(0.24, -6, 0, 36), function()
		local i = table.find(rarities, rarityFilter) or 1
		rarityFilter = rarities[i % #rarities + 1]
		local r = RarityConfig.byId[rarityFilter]
		rarityBtn.Text = "RARETÉ : " .. (if r then string.upper(r.name) else "TOUTES")
		renderCars()
	end)
	local countBox = box(C, "Nombre (1)", UDim2.new(0.58, 0, 0, 0), UDim2.new(0.12, -6, 0, 36))
	local targetLabel = text(C, "", UDim2.new(0.7, 0, 0, 6), UDim2.new(0.3, 0, 0, 24), Ui.ACCENT, Enum.TextXAlignment.Right)
	local grid = Ui.new("ScrollingFrame", { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44), BackgroundColor3 = Color3.fromRGB(26, 28, 38), BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = Z, Parent = C }, { Ui.corner(10) }) :: ScrollingFrame
	Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(212, 86), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12), Parent = grid })

	local allCars = table.clone(CarConfig.list)
	table.sort(allCars, function(a, b)
		local ra, rb = RarityConfig.byId[a.rarity].index, RarityConfig.byId[b.rarity].index
		if ra ~= rb then
			return ra > rb
		end
		return a.name < b.name
	end)

	function renderCars()
		clear(grid)
		targetLabel.Text = if selected then "Cible : " .. selectedName else "Cible : choisis un joueur"
		local q = string.lower(search.Text)
		local n = 0
		for _, car in allCars do
			if (rarityFilter == "Toutes" or car.rarity == rarityFilter) and (q == "" or string.find(string.lower(car.name), q, 1, true) or string.find(car.id, q, 1, true)) then
				n += 1
				local rar = RarityConfig.byId[car.rarity]
				local cell = Ui.new("Frame", { BackgroundColor3 = Color3.fromRGB(40, 43, 58), LayoutOrder = n, ZIndex = Z + 1, Parent = grid }, { Ui.corner(8), Ui.stroke(rar.color, 2) })
				text(cell, car.name, UDim2.fromOffset(8, 4), UDim2.new(1, -16, 0, 22))
				text(cell, rar.name .. "  ·  " .. (if car.zone > 0 then "zone " .. car.zone else "hors collection"), UDim2.fromOffset(8, 26), UDim2.new(1, -16, 0, 18), rar.color)
				btn(cell, "DONNER", GREEN, UDim2.new(0, 6, 1, -36), UDim2.new(0.5, -9, 0, 30), function()
					if not selected then
						UI.notify("Choisis d'abord un joueur (onglet JOUEURS)", RED)
						return
					end
					call("giveCar", { target = selected, carId = car.id, count = tonumber(countBox.Text) or 1 })
				end)
				btn(cell, "VOIR", BLUE, UDim2.new(0.5, 3, 1, -36), UDim2.new(0.5, -9, 0, 30), function()
					call("showcase", { carId = car.id })
				end)
			end
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(function()
		renderCars()
	end)
	onTab.cars = renderCars

	------------------------------------------------------------------ SERVEUR
	local S = tabs.server
	local info = text(S, "", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 22), Color3.fromRGB(210, 215, 230))
	local info2 = text(S, "", UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 22), Color3.fromRGB(210, 215, 230))

	text(S, "Annonce à tout le serveur", UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 22), Ui.ACCENT)
	local announceBox = box(S, "Message (filtré par Roblox)", UDim2.fromOffset(0, 80), UDim2.new(0.8, -6, 0, 36))
	btn(S, "ENVOYER", GREEN, UDim2.new(0.8, 0, 0, 80), UDim2.new(0.2, 0, 0, 36), function()
		local res = call("announce", { text = announceBox.Text })
		if res and res.ok then
			announceBox.Text = ""
		end
	end)

	text(S, "Bonus de chance (tous les joueurs)", UDim2.fromOffset(0, 126), UDim2.new(1, 0, 0, 22), Ui.ACCENT)
	local luckMult = cycle(S, { 2, 3, 5, 10 }, function(v)
		return "CHANCE ×" .. v
	end, UDim2.fromOffset(0, 150), UDim2.new(0.22, -6, 0, 36))
	local luckMin = cycle(S, AdminConfig.LUCK_MINUTES, function(v)
		return v .. " MIN"
	end, UDim2.new(0.22, 0, 0, 150), UDim2.new(0.18, -6, 0, 36))
	btn(S, "LANCER", GREEN, UDim2.new(0.4, 0, 0, 150), UDim2.new(0.18, -6, 0, 36), function()
		call("luck", { mult = luckMult(), minutes = luckMin() })
	end)
	btn(S, "ARRÊTER", RED, UDim2.new(0.58, 0, 0, 150), UDim2.new(0.18, -6, 0, 36), function()
		call("luck", { mult = 1, minutes = 1 })
	end)

	text(S, "Événements et données", UDim2.fromOffset(0, 196), UDim2.new(1, 0, 0, 22), Ui.ACCENT)
	btn(S, "LANCER UN GRAND PRIX", ORANGE, UDim2.fromOffset(0, 220), UDim2.new(0.25, -6, 0, 36), function()
		call("race")
	end)
	dangerBtn(S, "JOUR SUIVANT (TEST)", UDim2.new(0.25, 0, 0, 220), UDim2.new(0.25, -6, 0, 36), function()
		call("newDay")
	end)
	btn(S, "TOUT SAUVEGARDER", BLUE, UDim2.new(0.5, 0, 0, 220), UDim2.new(0.25, -6, 0, 36), function()
		call("saveAll")
	end)
	dangerBtn(S, "FERMER LE SERVEUR", UDim2.new(0.75, 0, 0, 220), UDim2.new(0.25, 0, 0, 36), function()
		call("shutdown", { confirm = "FERMER" })
	end)

	text(S, "Mon personnage", UDim2.fromOffset(0, 266), UDim2.new(1, 0, 0, 22), Ui.ACCENT)
	local speedBox = box(S, "Vitesse (16)", UDim2.fromOffset(0, 290), UDim2.new(0.2, -6, 0, 36))
	local jumpBox = box(S, "Saut (50)", UDim2.new(0.2, 0, 0, 290), UDim2.new(0.2, -6, 0, 36))
	btn(S, "APPLIQUER", GREEN, UDim2.new(0.4, 0, 0, 290), UDim2.new(0.18, -6, 0, 36), function()
		call("self", { walkSpeed = tonumber(speedBox.Text), jump = tonumber(jumpBox.Text) })
	end)
	btn(S, "NORMAL", GREY, UDim2.new(0.58, 0, 0, 290), UDim2.new(0.18, -6, 0, 36), function()
		call("self", { walkSpeed = 16, jump = 50 })
	end)

	text(S, "Bannissement par UserId (joueur absent)", UDim2.fromOffset(0, 336), UDim2.new(1, 0, 0, 22), Ui.ACCENT)
	local idBox = box(S, "UserId", UDim2.fromOffset(0, 360), UDim2.new(0.2, -6, 0, 36))
	local banReason = box(S, "Raison", UDim2.new(0.2, 0, 0, 360), UDim2.new(0.3, -6, 0, 36))
	local banHours2 = cycle(S, AdminConfig.BAN_HOURS, function(h)
		return if h == 0 then "DÉFINITIF" elseif h >= 24 then (h / 24) .. " JOUR(S)" else h .. " HEURE(S)"
	end, UDim2.new(0.5, 0, 0, 360), UDim2.new(0.18, -6, 0, 36))
	dangerBtn(S, "BANNIR", UDim2.new(0.68, 0, 0, 360), UDim2.new(0.16, -6, 0, 36), function()
		local id = tonumber(idBox.Text)
		if id then
			call("ban", { userId = id, hours = banHours2(), reason = banReason.Text })
		end
	end)
	btn(S, "DÉBANNIR", GREEN, UDim2.new(0.84, 0, 0, 360), UDim2.new(0.16, 0, 0, 36), function()
		local id = tonumber(idBox.Text)
		if id then
			call("unban", { userId = id })
		end
	end)

	local function renderServer()
		if not snapshot then
			return
		end
		local s = snapshot.server
		info.Text = string.format("Joueurs %d/%d  ·  En ligne depuis %s  ·  Physique %d FPS  ·  Mémoire %d Mo  ·  %d voitures", s.players, s.maxPlayers, duration(s.uptime), s.fps, s.memory, s.cars)
		local luck = if s.luck and s.luck > 1 and s.luckEnds then string.format("Chance ×%s encore %s", tostring(s.luck), duration(math.max(0, s.luckEnds - os.time()))) else "Pas de bonus de chance"
		info2.Text = string.format("%s  ·  Grand Prix %s  ·  Version %d  ·  Serveur %s%s", luck, if s.raceRunning then "en cours" else "à l'arrêt", s.placeVersion, s.jobId, if s.studio then "  ·  STUDIO" else "")
	end

	------------------------------------------------------------------ JOURNAL
	local L = tabs.log
	local logList = scroller(L, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, 0), 2)
	local function renderLog()
		clear(logList)
		if not snapshot then
			return
		end
		if #snapshot.log == 0 then
			text(logList, "Aucune action admin sur ce serveur pour l'instant.", UDim2.new(), UDim2.new(1, 0, 0, 22), Color3.fromRGB(180, 185, 200))
		end
		for i, e in snapshot.log do
			local t = os.date("*t", e.t)
			local l = text(logList, string.format("[%02d:%02d:%02d] %s : %s", t.hour, t.min, t.sec, e.who, e.text), UDim2.new(), UDim2.new(1, 0, 0, 22))
			l.LayoutOrder = i
			l.TextScaled = false
			l.TextSize = 16
			l.TextWrapped = true
			l.AutomaticSize = Enum.AutomaticSize.Y
		end
	end

	------------------------------------------------------------------ rafraîchissement
	local function refreshSnapshot()
		local res = call("snapshot")
		if not res or not res.ok then
			return
		end
		snapshot = res.data
		-- joueur choisi parti
		if selected then
			local still = false
			for _, r in snapshot.players do
				still = still or r.userId == selected
			end
			if not still then
				selected = nil
				detail = nil
				renderDetail()
			end
		end
		renderList()
		renderServer()
		if current == "log" then
			renderLog()
		end
	end
	onTab.players = refreshSnapshot
	onTab.server = refreshSnapshot
	onTab.log = function()
		refreshSnapshot()
		renderLog()
	end

	handle.onOpen = function()
		refreshSnapshot()
		if selected then
			refreshDetail()
		end
		if current == "cars" then
			renderCars()
		end
	end

	task.spawn(function()
		local n = 0
		while true do
			task.wait(2)
			if handle.isOpen() and player:GetAttribute("IsAdmin") then
				n += 1
				if current ~= "cars" then
					refreshSnapshot()
				end
				if current == "players" and selected and n % 2 == 0 then
					refreshDetail()
				end
			end
		end
	end)
	renderCars()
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
