--!strict
-- Boutique Robux (articles : RobuxConfig ; achats : server/Services/RobuxService). Une fenêtre à rayons :
--   EN VEDETTE       l'hypercar et le VIP ;
--   BONUS            les passes ×2 et le lancer auto ;
--   ŒUFS             les œufs spéciaux, avec la chance de chaque pilote ;
--   ARGENT ET FORCE  les lots, avec la quantité exacte pour ce joueur ;
--   PASS DE COMBAT   ouvre sa fenêtre (BattlePassController).
-- Rien ne s'ouvre tout seul : on vient par la tuile, la devanture du Garage ou un bouton verrouillé que l'on touche.
-- Les prix viennent de Roblox. Les articles liés au hasard (RobuxConfig.random) sont cachés aux joueurs à qui Roblox les
-- interdit (attribut PaidRandom) et leurs chances sont montrées avant l'achat (bouton CHANCES, lignes des œufs).
-- S'occupe aussi de l'hypercar qui tourne en devanture (tag HyperShow), du message d'achat reçu et du [VIP] du tchat.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.EconomyConfig)
local GameConfig = require(Shared.Config.GameConfig)
local HudIcons = require(Shared.Config.HudIcons)
local PilotConfig = require(Shared.Config.PilotConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local RobuxConfig = require(Shared.Config.RobuxConfig)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local Format = require(Shared.Format)
local PilotAnim = require(Shared.PilotAnim)
local PilotFactory = require(Shared.PilotFactory)
local Remotes = require(Shared.Remotes)

local CarShowcase = require(script.Parent.CarShowcase)
local OddsView = require(script.Parent.OddsView)
local Panel = require(script.Parent.Panel)
local PilotView = require(script.Parent.PilotView)
local PilotsController = require(script.Parent.PilotsController)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)

type Item = RobuxConfig.Item

local player = Players.LocalPlayer
local C = Color3.fromRGB
local ROBUX = utf8.char(0xE002) -- logo Robux dans toutes les polices
local VIOLET, GREEN, BLUE = C(155, 95, 255), C(50, 200, 80), C(60, 150, 255)
local GREY, DARK = C(112, 118, 140), C(24, 26, 38)
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center

local RobuxController = {
	openPass = nil :: (() -> ())?, -- ouvre le pass de combat (posé par BattlePassController)
}

local W, H = 1180, 540
local SIDE = 200 -- largeur des rayons
local handle = Panel.create("Robux", "BOUTIQUE", "Boutique", VIOLET, Vector2.new(W, H), 0, "🛒")
local body = handle.body
handle.subtitle.Text = "Merci de soutenir le jeu !"

------------------------------------------------------------------ rayons
local side = Ui.new("Frame", { Name = "Side", Size = UDim2.new(0, SIDE, 1, 0), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
Ui.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = side })
local pages: { [string]: Frame } = {}
local tabs: { [string]: { button: TextButton, color: Color3 } } = {}
local current = "star"

local function show(id: string)
	current = id
	for key, page in pages do
		page.Visible = key == id
	end
	for key, tab in tabs do
		Ui.repaint(tab.button, if key == id then tab.color else tab.color:Lerp(C(34, 36, 50), 0.62))
	end
end

local order = 0
local function addTab(id: string, text: string, icon: string, color: Color3, onClick: (() -> ())?)
	order += 1
	local button: TextButton = Ui.new("TextButton", { Name = "Tab_" .. id, Text = "", AutoButtonColor = false, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 84), ZIndex = 42, Parent = side })
	Ui.brick(button, color, 5, 10)
	Ui.icon(icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 40, 0.5, -3), Size = UDim2.fromOffset(62, 62), ZIndex = 44, Parent = button })
	Ui.heavy({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 76, 0.5, -3), Size = UDim2.new(1, -84, 0, 52), Text = text, TextXAlignment = LEFT, ZIndex = 44, Parent = button }, 2.5)
	button.Activated:Connect(function()
		Sfx.play("click")
		if onClick then
			onClick()
		else
			show(id)
		end
	end)
	if not onClick then
		tabs[id] = { button = button, color = color }
		pages[id] = Ui.new("Frame", { Name = "Page_" .. id, Position = UDim2.fromOffset(SIDE + 12, 0), Size = UDim2.new(1, -SIDE - 12, 1, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 42, Parent = body })
	end
	return button
end
addTab("star", "EN\nVEDETTE", HudIcons.shop.vip, C(255, 180, 40))
addTab("bonus", "BONUS", HudIcons.shop.luck2, C(40, 190, 170))
local eggTab = addTab("eggs", "ŒUFS", HudIcons.shop.egg, C(225, 70, 190))
local cashTab = addTab("cash", "ARGENT\nET FORCE", HudIcons.shop.cash[3], C(60, 195, 90))
addTab("pass", "PASS DE\nCOMBAT", HudIcons.tiles.BattlePassButton, C(70, 160, 255), function()
	if RobuxController.openPass then
		RobuxController.openPass()
	end
end)

------------------------------------------------------------------ cartes et boutons d'achat
type Entry = { item: Item, set: (string, Color3?) -> (), prefix: string }
local entries: { [string]: Entry } = {}
local cards: { [string]: GuiObject } = {} -- clé d'article -> sa carte
local randomCards: { GuiObject } = {} -- cachées quand le hasard payant est interdit

local function card(parent: Instance, name: string, color: Color3, props: { [string]: any }): Frame
	props.Name, props.ZIndex, props.Parent = name, 42, parent
	local f: Frame = Ui.new("Frame", props)
	Ui.brick(f, color, 6, 12)
	return f
end

local function text(parent: Instance, x: number, y: number, w: number, h: number, value: string, props: { [string]: any }?): TextLabel
	local all: { [string]: any } = { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Text = value, TextXAlignment = LEFT, ZIndex = 44, Parent = parent }
	for k, v in props or {} do
		all[k] = v
	end
	return Ui.heavy(all, if h >= 30 then 3 else 2)
end

local function buyButton(parent: Instance, item: Item, x: number, y: number, w: number, h: number, prefix: string?): TextButton
	local button, set = Ui.brickButton({ Name = "Buy_" .. item.key, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 44, Parent = parent }, GREEN, function()
		Sfx.play("click")
		Remotes.Robux:FireServer("buy", item.key)
	end)
	entries[item.key] = { item = item, set = set, prefix = prefix or "" }
	return button
end

local prices: { [string]: number } = {}
local asked: { [string]: boolean } = {}
local openChances: (Item) -> ()

local function chancesButton(parent: Instance, item: Item, x: number, y: number, w: number, h: number)
	local _, set = Ui.brickButton({ Name = "Chances_" .. item.key, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 44, Parent = parent }, BLUE, function()
		Sfx.play("click")
		openChances(item)
	end)
	set("CHANCES")
end

-- Fond sombre arrondi sous les textes d'une carte colorée
local function shade(parent: Instance, x: number, y: number, w: number, h: number): Frame
	return Ui.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = DARK, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 43, Parent = parent }, { Ui.corner(10) })
end

------------------------------------------------------------------ rayon « en vedette » : hypercar et VIP
local star = pages.star
local hyper, vip = RobuxConfig.byKey.hyper, RobuxConfig.byKey.vip
local hyperCard = card(star, "Hyper", hyper.color, { Size = UDim2.fromOffset(500, 460) })
cards.hyper = hyperCard
local hyperView: ViewportFrame = Ui.new("ViewportFrame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(476, 222), LightColor = C(255, 250, 240), ZIndex = 43, Parent = hyperCard }, { Ui.corner(10) })
local showcase = CarShowcase.new(hyperView)
text(hyperCard, 18, 240, 464, 40, Format.upper(hyper.name))
shade(hyperCard, 12, 284, 476, 92)
for i, line in hyper.lines do
	text(hyperCard, 24, 260 + i * 28, 452, 26, "• " .. line)
end
buyButton(hyperCard, hyper, 12, 384, 476, 62)

local vipCard = card(star, "Vip", vip.color, { Position = UDim2.fromOffset(512, 0), Size = UDim2.fromOffset(424, 460) })
cards.vip = vipCard
table.insert(randomCards, vipCard)
Ui.icon(vip.icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(170, 170), ZIndex = 44, Parent = vipCard })
text(vipCard, 18, 172, 388, 44, vip.name, { TextXAlignment = CENTER })
shade(vipCard, 12, 220, 400, 156)
for i, line in vip.lines do
	text(vipCard, 24, 178 + i * 48, 376, 44, line, { TextWrapped = true, TextScaled = false, TextSize = 21 })
end
chancesButton(vipCard, vip, 12, 384, 150, 62)
buyButton(vipCard, vip, 172, 384, 240, 62)

------------------------------------------------------------------ rayon « bonus » : passes
for i, key in { "money2", "force2", "luck2", "auto" } do
	local item = RobuxConfig.byKey[key]
	local f = card(pages.bonus, "Pass_" .. key, item.color, { Position = UDim2.fromOffset((i - 1) % 2 * 474, (i - 1) // 2 * 234), Size = UDim2.fromOffset(462, 224) })
	cards[key] = f
	Ui.icon(item.icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(78, 76), Size = UDim2.fromOffset(136, 136), ZIndex = 44, Parent = f })
	text(f, 152, 14, 296, 40, Format.upper(item.name))
	shade(f, 146, 58, 304, 80)
	text(f, 156, 64, 284, 68, item.lines[1], { TextWrapped = true, TextScaled = false, TextSize = 24 })
	if item.random then
		chancesButton(f, item, 12, 150, 150, 60)
		buyButton(f, item, 172, 150, 278, 60)
		table.insert(randomCards, f)
	else
		buyButton(f, item, 12, 150, 438, 60)
	end
end

------------------------------------------------------------------ rayon « œufs » : chaque pilote et sa chance
type Egg = { rig: PilotAnim.Rig, phase: number }
local eggs: { Egg } = {}
local eggDrawn = false
local portraits: { { p: PilotView.Portrait, id: string } } = {}
for i, egg in PilotConfig.PAID_EGGS do
	local f = card(pages.eggs, "Egg_" .. egg.id, egg.color:Lerp(DARK, 0.18), { Position = UDim2.fromOffset((i - 1) * 474, 0), Size = UDim2.fromOffset(462, 460) })
	text(f, 16, 8, 430, 40, Format.upper(egg.name), { TextXAlignment = CENTER })
	local view: ViewportFrame = Ui.new("ViewportFrame", { Name = "View", Position = UDim2.fromOffset(6, 52), Size = UDim2.fromOffset(136, 196), BackgroundTransparency = 1, Ambient = C(170, 170, 185), LightColor = C(255, 248, 235), LightDirection = Vector3.new(-0.6, -1, 0.8), ZIndex = 44, Parent = f })
	view:SetAttribute("EggId", egg.id)
	text(f, 8, 252, 130, 84, "Un double devient de la Force", { TextWrapped = true, TextXAlignment = CENTER, TextScaled = false, TextSize = 22 })
	local list = table.clone(PilotConfig.byEgg[egg.id])
	table.sort(list, function(a, b)
		return RarityConfig.byId[a.rarity].index < RarityConfig.byId[b.rarity].index
	end)
	for j, pilot in list do
		local rarity = RarityConfig.byId[pilot.rarity]
		local row = shade(f, 142, -4 + j * 58, 308, 54)
		table.insert(portraits, { p = PilotView.portrait(row, UDim2.fromOffset(3, 3), UDim2.fromOffset(48, 48), 44), id = pilot.id })
		text(row, 56, 3, 178, 26, pilot.name)
		text(row, 56, 29, 178, 21, rarity.name, { TextColor3 = rarity.color })
		text(row, 236, 12, 64, 30, PilotView.chanceText(pilot), { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C(255, 232, 120) })
	end
	for j, count in { 1, 3, 10 } do
		local item = RobuxConfig.byKey[egg.id .. "_" .. count]
		local button = buyButton(f, item, 12 + (j - 1) * 148, 350, 142, 96, "×" .. count .. "\n");
		(button:FindFirstChild("Label") :: TextLabel).Size = UDim2.new(1, -14, 0.84, 0)
		cards[item.key] = f
	end
end

-- Œufs et portraits : posés à la première ouverture de la boutique (le kit de pilotes est chargé)
local function drawEggs()
	if eggDrawn then
		return
	end
	eggDrawn = true
	for i, egg in PilotConfig.PAID_EGGS do
		local view = pages.eggs:FindFirstChild("Egg_" .. egg.id):FindFirstChild("View") :: ViewportFrame
		local model = PilotFactory.egg(egg.id)
		PilotView.frame(view, model, 2.5, 6.4)
		eggs[i] = { rig = PilotAnim.rig(model, "egg_" .. egg.id), phase = i * 1.7 }
	end
	local load: { Instance } = {}
	for _, egg in PilotConfig.PAID_EGGS do
		table.insert(load, pages.eggs:FindFirstChild("Egg_" .. egg.id))
	end
	for _, entry in portraits do
		PilotView.setPortrait(entry.p, entry.id, true)
	end
	ContentProvider:PreloadAsync(load) -- sinon les pilotes restent gris les premières secondes
end

------------------------------------------------------------------ rayon « argent et Force »
type Pack = { item: Item, amount: TextLabel, note: TextLabel }
local packs: { Pack } = {}
local moneyRow: Frame, forceRow: Frame
do
	Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = pages.cash })
	local function row(kind: string, title: string, color: Color3, layout: number, small: number): Frame
		local items: { Item } = {}
		for _, item in RobuxConfig.PRODUCTS do
			if item.kind == kind then
				table.insert(items, item)
			end
		end
		local f: Frame = Ui.new("Frame", { Name = "Row_" .. kind, LayoutOrder = layout, Size = UDim2.new(1, 0, 0, 226), BackgroundTransparency = 1, ZIndex = 42, Parent = pages.cash })
		text(f, 4, 0, 928, 24, title, { TextColor3 = color })
		local w = (936 - (#items - 1) * 10) / #items
		for i, item in items do
			local c = card(f, "Pack_" .. item.key, item.color, { Position = UDim2.fromOffset((i - 1) * (w + 10), 28), Size = UDim2.fromOffset(w, 198) })
			cards[item.key] = c
			-- l'image grandit avec le lot
			local px = small + (86 - small) * (i - 1) / (#items - 1)
			Ui.icon(item.icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(px, px), ZIndex = 44, Parent = c })
			local amount = text(c, 8, 84, w - 16, 34, "", { TextXAlignment = CENTER })
			local note = text(c, 8, 117, w - 16, 21, "", { TextXAlignment = CENTER, TextColor3 = C(240, 244, 255) })
			buyButton(c, item, 10, 141, w - 20, 46)
			table.insert(packs, { item = item, amount = amount, note = note })
		end
		return f
	end
	moneyRow = row("money", "ARGENT : il se gagne aussi avec tes voitures, les quêtes et le Grand Prix", C(140, 255, 160), 1, 80)
	forceRow = row("force", "FORCE : elle se gagne aussi au tir à la corde", C(255, 190, 110), 2, 56)
	table.insert(randomCards, moneyRow)
end

local function duration(minutes: number): string
	if minutes < 60 then
		return string.format("%d min", minutes)
	end
	local rest = minutes % 60
	return if rest == 0 then string.format("%d h", minutes // 60) else string.format("%d h %02d", minutes // 60, rest)
end

------------------------------------------------------------------ chances avant et après un article de chance
local over: TextButton = Ui.new("TextButton", { Name = "Chances", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(28, 30, 44), Visible = false, ZIndex = 50, Parent = body }, { Ui.corner(12), Ui.stroke(BLUE, 4) })
local overTitle = text(over, 20, 12, 640, 36, "", { ZIndex = 52 })
local zoneLabel = text(over, 306, 56, 536, 32, "", { TextXAlignment = CENTER, ZIndex = 52 })
local COLS = { 470, 700, 930 }
local heads: { TextLabel } = {}
local rowsOf: { { name: TextLabel, cells: { TextLabel } } } = {}
for c, x in COLS do
	heads[c] = text(over, x - 105, 100, 210, 28, "", { TextXAlignment = CENTER, ZIndex = 52 })
end
for i = 1, 8 do
	local y = 98 + i * 35
	Ui.new("Frame", { Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 32), BackgroundColor3 = C(44, 48, 68), BackgroundTransparency = if i % 2 == 0 then 0.6 else 0.1, BorderSizePixel = 0, ZIndex = 51, Parent = over }, { Ui.corner(8) })
	local cells = {}
	for c, x in COLS do
		cells[c] = text(over, x - 105, y + 2, 210, 28, "", { TextXAlignment = CENTER, ZIndex = 52 })
	end
	rowsOf[i] = { name = text(over, 34, y + 2, 300, 28, "", { ZIndex = 52 }), cells = cells }
end
text(over, 20, 418, 1108, 30, "Jauge au plus bas (elle multiplie encore jusqu'à ×" .. GameConfig.LUCK_GAUGE.MAX .. "). Chances arrondies. Voiture par voiture : menu Index.", { TextColor3 = C(200, 206, 226), ZIndex = 52 })

local overItem: Item? = nil
local overZone = 1
local function renderChances()
	local item = overItem
	if not item then
		return
	end
	local luck = (State.data and State.data.luck) or 1
	local passes = (State.data and State.data.passes) or {}
	local PERKS = EconomyConfig.PERKS
	local columns: { { title: string, luck: number } } = { { title = "MAINTENANT", luck = luck } }
	if item.key == "vip" then
		local with = luck * (if passes.vip then 1 else PERKS.VIP.luck)
		if not passes.vip then
			table.insert(columns, { title = "AVEC LE VIP", luck = with })
		end
		table.insert(columns, { title = "SUPER LANCER", luck = with * PERKS.SUPER_LUCK })
	elseif not passes.luck2 then
		table.insert(columns, { title = "AVEC CHANCE ×" .. PERKS.LUCK, luck = luck * PERKS.LUCK })
	end
	local zone = ZoneConfig.list[overZone]
	overTitle.Text = "TES CHANCES PAR LANCER"
	zoneLabel.Text = string.format("ZONE %d · %s", overZone, Format.upper(zone.name))
	zoneLabel.TextColor3 = zone.color:Lerp(Ui.WHITE, 0.25)
	for _, row in rowsOf do
		row.name.Text = ""
		for _, cell in row.cells do
			cell.Text = ""
		end
	end
	for c, head in heads do
		local column = columns[c]
		head.Text = if column then column.title else ""
		for i, r in if column then OddsView.cars(overZone, column.luck) else {} do
			local row = rowsOf[i]
			row.name.Text = r.rarity.name
			row.name.TextColor3 = r.rarity.color
			row.cells[c].Text = PilotView.percent(r.percent)
			row.cells[c].TextColor3 = if c == 1 then Ui.WHITE else C(140, 255, 160)
		end
	end
end
for _, step in { -1, 1 } do
	local arrow = Ui.brickButton({ Name = if step < 0 then "Prev" else "Next", Position = UDim2.fromOffset(if step < 0 then 236 else 852, 50), Size = UDim2.fromOffset(60, 44), ZIndex = 52, Parent = over }, BLUE, function()
		Sfx.play("click")
		overZone = (overZone - 1 + step) % #ZoneConfig.list + 1
		renderChances()
	end);
	(arrow:FindFirstChild("Label") :: TextLabel).Text = if step < 0 then "<" else ">"
end
local _, setBack = Ui.brickButton({ Name = "Back", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 8), Size = UDim2.fromOffset(170, 48), ZIndex = 52, Parent = over }, C(230, 40, 60), function()
	Sfx.play("click")
	over.Visible = false
end)
setBack("RETOUR")
openChances = function(item: Item)
	overItem = item
	overZone = ZoneConfig.unlockedFor((State.data and State.data.force) or 0)
	over.Visible = true
	renderChances()
end

------------------------------------------------------------------ rendu
local function allowed(): boolean
	return player:GetAttribute("PaidRandom") == true
end

local function refresh()
	local data = State.data or {}
	local passes = data.passes or {}
	for key, entry in entries do
		local item = entry.item
		if (item.kind == "pass" and passes[key]) or (item.kind == "season" and data.pass and data.pass.premium) then
			entry.set(entry.prefix .. "ACTIVÉ", GREY)
		elseif not RobuxConfig.sellable(item) then
			entry.set(entry.prefix .. "BIENTÔT", GREY)
		else
			local price = prices[key]
			entry.set(entry.prefix .. (if price then ROBUX .. " " .. Ui.formatNumber(price) else "…"), GREEN)
		end
	end
	local forceMult = (player:GetAttribute("ForceMult") :: number?) or 1
	for _, pack in packs do
		local item = pack.item
		local amount = RobuxConfig.amount(item, data.income or 0, data.trainLevel or 1, forceMult)
		if item.kind == "money" then
			pack.amount.Text = "+" .. Ui.formatMoney(amount)
			local more = amount > (item.seconds or 0) * (data.income or 0) + 1
			pack.note.Text = (if more then "plus de " else "") .. duration((item.seconds or 0) // 60) .. " de ton revenu"
		else
			pack.amount.Text = "+" .. Ui.formatNumber(amount) .. " Force"
			pack.note.Text = duration(item.minutes or 0) .. " de tir à la corde"
		end
	end
	local ok = allowed()
	for _, c in randomCards do
		c.Visible = ok
	end
	eggTab.Visible = ok
	if not ok and current == "eggs" then
		show("star")
	end
	if over.Visible then
		renderChances()
	end
end

-- Vrais prix, demandés à Roblox à l'ouverture (réessayés à la prochaine en cas d'échec)
local function loadPrices()
	for key, entry in entries do
		local item = entry.item
		if asked[key] or not RobuxConfig.sellable(item) then
			continue
		end
		asked[key] = true
		if item.id == 0 then -- Studio, article pas encore créé
			prices[key] = item.price
			continue
		end
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(item.id, if item.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
			end)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				prices[key] = info.PriceInRobux
				refresh()
			else
				asked[key] = nil
			end
		end)
	end
end

-- Bouton d'achat posé dans une autre fenêtre (pass de combat) : sync met à jour son prix et son état
RobuxController.buyButton = buyButton
function RobuxController.sync()
	loadPrices()
	refresh()
end

handle.onOpen = function()
	over.Visible = false
	show(current)
	RobuxController.sync()
	task.spawn(drawEggs)
end
local function live()
	if handle.isOpen() then
		refresh()
	end
end
State.observe(live)
player:GetAttributeChangedSignal("PaidRandom"):Connect(live)
player:GetAttributeChangedSignal("ForceMult"):Connect(live)

-- Contour blanc qui clignote autour de la carte demandée
local function highlight(target: GuiObject)
	local stroke = target:FindFirstChild("OuterStroke") :: UIStroke?
	if not stroke then
		return
	end
	task.spawn(function()
		for i = 1, 6 do
			stroke.Color = if i % 2 == 1 then Ui.WHITE else Color3.new()
			stroke.Thickness = if i % 2 == 1 then 6 else 3
			task.wait(0.22)
		end
	end)
end

-- Ouvre la boutique ; key : article à montrer (RobuxConfig), facultatif
function RobuxController.open(key: string?)
	local item = if key then RobuxConfig.byKey[key] else nil
	if item and item.kind == "season" and RobuxController.openPass then
		RobuxController.openPass()
		return
	end
	if item and (allowed() or not item.random) then
		current = if item.kind == "egg" then "eggs" elseif item.kind == "pass" then (if key == "vip" or key == "hyper" then "star" else "bonus") else "cash"
	end
	if handle.isOpen() then
		handle.onOpen()
	else
		handle.setOpen(true)
	end
	local target = if item then cards[item.key] else nil
	if target and target.Visible then
		highlight(target)
	end
end

RunService.RenderStepped:Connect(function(dt)
	if not handle.isOpen() then
		return
	end
	if current == "star" then
		if not showcase.key then
			showcase:show(RobuxConfig.HYPERCAR)
			-- carrosserie bleu nuit : fond clair et plus de lumière
			showcase.gradient.Color = ColorSequence.new(C(150, 200, 255), C(40, 84, 190))
			hyperView.Ambient = C(214, 218, 232)
		end
		showcase:step(dt)
	elseif current == "eggs" then
		local now = os.clock()
		for _, egg in eggs do
			local t = now + egg.phase
			PilotAnim.apply(egg.rig, CFrame.new(0, math.sin(t * 1.6) * 0.12, 0) * CFrame.Angles(0, math.sin(t * 0.6) * 0.7, math.sin(t * 1.1) * 0.04), now, nil, CFrame.identity)
		end
	end
end)

------------------------------------------------------------------ d'où l'on vient
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == "RobuxShopPrompt" then
		Sfx.play("click")
		RobuxController.open("hyper")
	end
end)
PilotsController.openShop = function(from: string)
	if from == "pass" then
		if RobuxController.openPass then
			RobuxController.openPass()
		end
	else
		RobuxController.open(from .. "_1")
	end
end

------------------------------------------------------------------ achat livré
local banner: Frame = Ui.new("Frame", { Name = "RobuxThanks", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 150), Size = UDim2.fromOffset(560, 112), Visible = false, ZIndex = 70, Parent = UI.gui })
Ui.brick(banner, GREEN, 6, 14)
local bannerIcon = Ui.new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 62, 0.5, -3), Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 72, Parent = banner }) :: ImageLabel
text(banner, 128, 12, 416, 28, "MERCI POUR TON ACHAT !", { ZIndex = 72 })
local bannerText = text(banner, 128, 44, 416, 46, "", { ZIndex = 72, TextColor3 = C(255, 240, 130) })
local bannerScale: UIScale = Ui.new("UIScale", { Parent = banner })
local bannerToken = 0

-- Message d'achat reçu (articles du pass de combat compris) : icon, texte et couleur
function RobuxController.thanks(icon: string, message: string, color: Color3)
	bannerToken += 1
	local token = bannerToken
	bannerIcon.Image = icon
	bannerText.Text = message
	Ui.repaint(banner, color)
	banner.Visible = true
	bannerScale.Scale = 0.4
	TweenService:Create(bannerScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	Sfx.play("reveal_Epic")
	task.delay(3.6, function()
		if token ~= bannerToken then
			return
		end
		TweenService:Create(bannerScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
		task.wait(0.2)
		if token == bannerToken then
			banner.Visible = false
		end
	end)
end

Remotes.Robux.OnClientEvent:Connect(function(action: string, value: any)
	if action == "open" then
		RobuxController.open(if type(value) == "string" then value else nil)
	elseif action == "granted" and type(value) == "table" then
		local item = RobuxConfig.byKey[value.key]
		if not item or item.kind == "egg" then
			return -- les œufs s'ouvrent à l'écran (GachaController)
		end
		local message = item.name .. " activé !"
		if item.kind == "money" then
			message = "+" .. Ui.formatMoney(value.amount or 0)
		elseif item.kind == "force" then
			message = "+" .. Ui.formatNumber(value.amount or 0) .. " Force"
		elseif item.key == "hyper" then
			message = item.name .. " est à toi !"
		end
		RobuxController.thanks(item.icon, message, item.color)
	end
end)

------------------------------------------------------------------ hypercar en devanture du Garage
-- Chaque pièce garde son écart à l'attribut Home (posé par WorldBuilder) : les pièces peuvent arriver petit à petit
-- (streaming), la voiture tourne quand même d'un bloc. Le serveur n'y touche pas.
local NEAR = 170
local home: CFrame? = nil
local offsets: { [BasePart]: CFrame } = {}
local function watch(model: Instance)
	local at = model:GetAttribute("Home")
	if typeof(at) ~= "CFrame" then
		return
	end
	home = at
	local function add(d: Instance)
		if d:IsA("BasePart") then
			offsets[d] = at:ToObjectSpace(d.CFrame)
		end
	end
	for _, d in model:GetDescendants() do
		add(d)
	end
	model.DescendantAdded:Connect(add)
	model.DescendantRemoving:Connect(function(d)
		offsets[d :: any] = nil
	end)
end
for _, model in CollectionService:GetTagged("HyperShow") do
	watch(model)
end
CollectionService:GetInstanceAddedSignal("HyperShow"):Connect(watch)
local spin = 0
RunService.RenderStepped:Connect(function(dt)
	local at, camera = home, Workspace.CurrentCamera
	if not at or not camera or (camera.CFrame.Position - at.Position).Magnitude > NEAR then
		return
	end
	spin += dt * 0.35
	local pivot = at * CFrame.Angles(0, spin, 0)
	local parts, frames = {}, {}
	for part, offset in offsets do
		table.insert(parts, part)
		table.insert(frames, pivot * offset)
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)

------------------------------------------------------------------ tchat : étiquette [VIP]
TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
	local source = message.TextSource
	local from = if source then Players:GetPlayerByUserId(source.UserId) else nil
	if not from or from:GetAttribute("VIP") ~= true then
		return nil
	end
	local props = Instance.new("TextChatMessageProperties")
	props.PrefixText = '<font color="#FFC83C"><b>[VIP]</b></font> ' .. message.PrefixText
	return props
end

RobuxController.handle = handle
return RobuxController
