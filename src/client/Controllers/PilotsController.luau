--!strict
-- Menu « Pilotes » :
--  * en haut, l'équipe : une case par marche du podium (croix = retirer), bonus total, « Équiper les
--    meilleurs » et « Tout déséquiper » ;
--  * à gauche, un onglet « Mes pilotes » (du plus fort au plus faible), un onglet par œuf (les 13 pilotes
--    à découvrir, silhouettes) et « Spéciaux » (œufs de la boutique Robux et pass de combat) ;
--  * à droite, la fiche du pilote choisi : équiper ou retirer, verrouiller, vendre un exemplaire ;
--  * en bas, « Vendre les doubles » et « Aller aux œufs ».
-- Lit State.data (pilots : id -> exemplaires, 0 = découvert puis vendu ; pilotLocks ; crew). Tout part au serveur
-- par Remotes.Pilots (GachaService), qui vérifie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)
local PilotConfig = require(Shared.Config.PilotConfig)
local RarityConfig = require(Shared.Config.RarityConfig)

local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Panel = require(script.Parent.Panel)
local PilotView = require(script.Parent.PilotView)
local Sfx = require(script.Parent.Sfx)

local PilotsController = {
	openShop = nil :: ((string) -> ())?, -- provenance (« neon », « galaxie », « pass ») : ouvre la boutique (RobuxController)
}

local C = Color3.fromRGB
local WHITE = Ui.WHITE
local ORANGE = C(255, 140, 40)
local TEAL = C(40, 185, 175)
local GREEN = Ui.GREEN
local RED = Ui.RED
local GOLD = C(255, 205, 60)
local DARKGREY = C(70, 75, 92)
local GREY = C(170, 175, 190)
local MAX = PilotConfig.MAX_EQUIPPED
local LEFT = 624 -- largeur de la colonne de gauche

local handle = Panel.create("Pilots", "PILOTES", "Pilotes", ORANGE, Vector2.new(940, 580), 6, "🥚")
local body = handle.body

local tab = "mine" -- "mine", "special" ou l'id d'un œuf
local selected: string? = nil
local render: () -> ()

local function send(action: string, id: string?)
	Sfx.play("click")
	Remotes.Pilots:FireServer(action, id)
end

type Portrait = PilotView.Portrait
local newPortrait, setPortrait = PilotView.portrait, PilotView.setPortrait

-- Pilotes spéciaux, par provenance puis du plus courant au plus rare
local SPECIAL: { string } = {}
for _, egg in { PilotConfig.PAID_EGGS[1], PilotConfig.PAID_EGGS[2], PilotConfig.PASS } do
	for _, p in PilotConfig.byEgg[egg.id] do
		table.insert(SPECIAL, p.id)
	end
end

------------------------------------------------------------------ équipe
local team = Ui.panel({ Name = "Team", Size = UDim2.new(1, 0, 0, 118), BackgroundColor3 = C(38, 42, 58), ZIndex = 42, Parent = body })
Ui.label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(300, 20), Text = "TON ÉQUIPE", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, ZIndex = 43, Parent = team })

type Slot = { frame: TextButton, portrait: Portrait, name: TextLabel, bonus: TextLabel, force: TextLabel, plus: TextLabel, remove: TextButton, stroke: UIStroke }
local slots: { Slot } = {}
for i = 1, MAX do
	local f: TextButton = Ui.new("TextButton", { Name = "Slot" .. i, Text = "", AutoButtonColor = true, Position = UDim2.fromOffset(10 + (i - 1) * 198, 30), Size = UDim2.fromOffset(190, 80), BackgroundColor3 = Ui.PANEL, ZIndex = 43, Parent = team }, { Ui.corner(10) })
	local stroke = Ui.stroke(DARKGREY, 2.5)
	stroke.Parent = f
	local portrait = newPortrait(f, UDim2.fromOffset(4, 4), UDim2.fromOffset(72, 72), 44)
	local name = Ui.label({ Position = UDim2.fromOffset(82, 14), Size = UDim2.new(1, -106, 0, 20), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 45, Parent = f })
	local bonus = Ui.label({ Position = UDim2.fromOffset(82, 37), Size = UDim2.new(1, -88, 0, 16), Text = "", Font = Ui.BODY, TextColor3 = PilotView.MONEY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 45, Parent = f })
	local force = Ui.label({ Position = UDim2.fromOffset(82, 55), Size = UDim2.new(1, -88, 0, 16), Text = "", Font = Ui.BODY, TextColor3 = PilotView.FORCE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 45, Parent = f })
	local plus = Ui.label({ Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(72, 72), Text = "+", TextColor3 = GREY, ZIndex = 46, Parent = f }) :: TextLabel
	local slot: Slot
	local remove = Ui.button({ Name = "Remove", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -6), Size = UDim2.fromOffset(30, 30), Text = "X", BackgroundColor3 = RED, ZIndex = 48, Parent = f }, function()
		if slot.portrait.id then
			send("unequip", slot.portrait.id)
		end
	end)
	slot = { frame = f, portrait = portrait, name = name, bonus = bonus, force = force, plus = plus, remove = remove, stroke = stroke }
	f.Activated:Connect(function()
		Sfx.play("click")
		if slot.remove.Visible then
			selected = slot.portrait.id
		else
			tab = "mine"
		end
		render()
	end)
	slots[i] = slot
end

local total = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(286, 22), Text = "", TextColor3 = C(130, 255, 150), ZIndex = 43, Parent = team })
local bestButton = Ui.button({ Name = "Best", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 31), Size = UDim2.fromOffset(286, 40), Text = "", BackgroundColor3 = GREEN, ZIndex = 43, Parent = team }, function()
	send("best")
end)
local clearButton = Ui.button({ Name = "Clear", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 76), Size = UDim2.fromOffset(286, 34), Text = "TOUT DÉSÉQUIPER", BackgroundColor3 = DARKGREY, ZIndex = 43, Parent = team }, function()
	send("clear")
end)

------------------------------------------------------------------ onglets
local tabBar = Ui.new("Frame", { Position = UDim2.fromOffset(0, 128), Size = UDim2.fromOffset(LEFT, 38), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabBar })
type Tab = { button: TextButton, color: Color3 }
local tabs: { [string]: Tab } = {}
local function addTab(id: string, order: number, color: Color3, width: number)
	local button = Ui.button({ Name = "Tab_" .. id, LayoutOrder = order, Size = UDim2.fromOffset(width, 38), Text = "", TextScaled = false, TextSize = 15, ZIndex = 43, Parent = tabBar }, function()
		Sfx.play("click")
		tab = id
		render()
	end)
	tabs[id] = { button = button, color = color }
end
addTab("mine", 1, TEAL, 134)
for i, egg in PilotConfig.EGGS do
	addTab(egg.id, i + 1, egg.color, 112)
end
addTab("special", 5, C(170, 90, 255), 122)
local TAB_NAMES = { bronze = "BRONZE", silver = "ARGENT", gold = "OR" }

------------------------------------------------------------------ cartes
local scroll = Ui.new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(0, 174), Size = UDim2.new(0, LEFT, 1, -174 - 50), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 42, Parent = body }) :: ScrollingFrame
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(115, 146), CellPadding = UDim2.fromOffset(7, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
Ui.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), Parent = scroll })

local empty = Ui.label({ Name = "Empty", Position = UDim2.fromOffset(40, 230), Size = UDim2.fromOffset(LEFT - 80, 54), Text = "Tu n'as pas encore de pilote : ouvre un œuf sur le podium de ta base !", Font = Ui.BODY, TextColor3 = GREY, TextWrapped = true, Visible = false, ZIndex = 43, Parent = body })

type Card = { frame: TextButton, portrait: Portrait, name: TextLabel, info: TextLabel, force: TextLabel, count: TextLabel, badge: TextLabel, stroke: UIStroke }
local cards: { [string]: Card } = {}

-- Une carte par pilote, créée quand elle est montrée pour la première fois
local function cardOf(p: PilotConfig.Pilot): Card
	local existing = cards[p.id]
	if existing then
		return existing
	end
	local f = Ui.new("TextButton", { Name = "Pilot_" .. p.id, Text = "", AutoButtonColor = true, BackgroundColor3 = Ui.PANEL, ZIndex = 43, Parent = scroll }, { Ui.corner(10) }) :: TextButton
	local stroke = Ui.stroke(WHITE, 2.5)
	stroke.Parent = f
	local card: Card = {
		frame = f,
		stroke = stroke,
		portrait = newPortrait(f, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 84), 44),
		name = Ui.label({ Position = UDim2.fromOffset(5, 90), Size = UDim2.new(1, -10, 0, 18), Text = "", ZIndex = 46, Parent = f }),
		info = Ui.label({ Position = UDim2.fromOffset(5, 109), Size = UDim2.new(1, -10, 0, 15), Text = "", Font = Ui.BODY, ZIndex = 46, Parent = f }),
		force = Ui.label({ Position = UDim2.fromOffset(5, 125), Size = UDim2.new(1, -10, 0, 15), Text = "", Font = Ui.BODY, TextColor3 = PilotView.FORCE, ZIndex = 46, Parent = f }),
		count = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 6), Size = UDim2.fromOffset(50, 20), Text = "", TextColor3 = C(110, 230, 255), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 47, Parent = f }),
		badge = Ui.label({ Position = UDim2.fromOffset(4, 71), Size = UDim2.new(1, -8, 0, 17), Text = "ÉQUIPÉ", BackgroundTransparency = 0, BackgroundColor3 = C(40, 150, 75), ZIndex = 47, Parent = f }),
	}
	f.Activated:Connect(function()
		Sfx.play("click")
		selected = p.id
		render()
	end)
	cards[p.id] = card
	return card
end

------------------------------------------------------------------ fiche du pilote choisi
local detail = Ui.panel({ Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 128), Size = UDim2.new(0, 274, 1, -128), BackgroundColor3 = Ui.PANEL, ZIndex = 42, Parent = body })
local dPortrait = newPortrait(detail, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 126), 43)
local dName = Ui.label({ Position = UDim2.fromOffset(10, 138), Size = UDim2.new(1, -20, 0, 26), Text = "", ZIndex = 45, Parent = detail })
local dRarity = Ui.label({ Position = UDim2.fromOffset(10, 165), Size = UDim2.new(1, -20, 0, 17), Text = "", Font = Ui.BODY, ZIndex = 45, Parent = detail })
local dBonus = Ui.label({ Position = UDim2.fromOffset(10, 184), Size = UDim2.new(1, -20, 0, 22), Text = "", TextColor3 = C(130, 255, 150), ZIndex = 45, Parent = detail })
local dInfo = Ui.label({ Position = UDim2.fromOffset(10, 207), Size = UDim2.new(1, -20, 0, 34), Text = "", Font = Ui.BODY, TextColor3 = C(210, 214, 228), TextWrapped = true, TextScaled = false, TextSize = 14, ZIndex = 45, Parent = detail })
local equipButton = Ui.button({ Name = "Equip", Position = UDim2.new(0, 10, 1, -126), Size = UDim2.new(1, -20, 0, 38), Text = "", ZIndex = 45, Parent = detail }, function()
	local crew = State.data and State.data.crew or {}
	if selected then
		send(if table.find(crew, selected) then "unequip" else "equip", selected)
	end
end)
local lockButton = Ui.button({ Name = "Lock", Position = UDim2.new(0, 10, 1, -84), Size = UDim2.new(1, -20, 0, 34), Text = "", TextColor3 = C(48, 34, 8), BackgroundColor3 = GOLD, ZIndex = 45, Parent = detail }, function()
	if selected then
		send("lock", selected)
	end
end)
-- pilote spécial pas encore obtenu : où le trouver
local source = Ui.button({ Name = "Source", Position = UDim2.new(0, 10, 1, -60), Size = UDim2.new(1, -20, 0, 50), Text = "", BackgroundColor3 = C(150, 90, 255), Visible = false, ZIndex = 45, Parent = detail }, function()
	local p = selected and PilotConfig.byId[selected]
	if p and PilotsController.openShop then
		Sfx.play("click")
		PilotsController.openShop(p.egg)
	end
end)
local sell = Ui.confirmButton({ Name = "Sell", Position = UDim2.new(0, 10, 1, -46), Size = UDim2.new(1, -20, 0, 38), Text = "", ZIndex = 45, Parent = detail }, function()
	if selected then
		send("sell", selected)
	end
end)

------------------------------------------------------------------ barre du bas
local sellDoubles = Ui.confirmButton({ Name = "SellDoubles", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(308, 42), Text = "", ZIndex = 43, Parent = body }, function()
	send("sellDoubles")
end)
Ui.button({ Name = "GoPodium", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 316, 1, 0), Size = UDim2.fromOffset(308, 42), Text = "🥚 ALLER AUX ŒUFS", BackgroundColor3 = C(60, 140, 235), ZIndex = 43, Parent = body }, function()
	Sfx.play("click")
	Remotes.Travel:FireServer("base")
	handle.setOpen(false)
end)

------------------------------------------------------------------ rendu
local function renderTeam(owned: { [string]: number }, crew: { string })
	local sorted = table.clone(crew)
	table.sort(sorted, PilotConfig.stronger)
	for i, slot in slots do
		local id = sorted[i]
		local p = id and PilotConfig.byId[id]
		setPortrait(slot.portrait, id, true)
		slot.remove.Visible = p ~= nil
		slot.plus.Visible = p == nil
		slot.name.Text = if p then p.name else "Place libre"
		slot.name.TextColor3 = if p then WHITE else GREY
		slot.bonus.Text = if p then PilotView.moneyText(p) else "choisis un pilote"
		slot.bonus.TextColor3 = if p then PilotView.MONEY else GREY
		slot.force.Text = if p then PilotView.forceText(p) else ""
		slot.stroke.Color = if p then RarityConfig.byId[p.rarity].color else DARKGREY
	end
	total.Text = PilotView.teamText(crew)

	local ids = {}
	for id, n in owned do
		if n > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids, PilotConfig.stronger)
	local best = table.move(ids, 1, math.min(#ids, MAX), 1, {})
	local better = PilotConfig.multiplier(best) > PilotConfig.multiplier(crew)
	bestButton.Text = if better then "⭐ ÉQUIPER LES MEILLEURS  " .. PilotView.multiplierText(best) elseif #best == 0 then "⭐ ÉQUIPER LES MEILLEURS" else "✓ MEILLEURE ÉQUIPE"
	bestButton.BackgroundColor3 = if better then GREEN else DARKGREY
	clearButton.BackgroundColor3 = if #crew > 0 then ORANGE else DARKGREY
end

local function renderDetail(owned: { [string]: number }, locks: { [string]: boolean }, crew: { string })
	local p = selected and PilotConfig.byId[selected]
	setPortrait(dPortrait, if p then p.id else nil, p ~= nil and owned[p.id] ~= nil)
	local n = if p then owned[p.id] or 0 else 0
	equipButton.Visible, lockButton.Visible, sell.button.Visible = n > 0, n > 0, n > 0
	source.Visible = false
	if not p then
		dName.Text, dRarity.Text, dBonus.Text = "Choisis un pilote", "", ""
		dInfo.Text = "Un pilote équipé augmente l'argent de tes voitures et la Force du tir à la corde."
		return
	end
	local rarity = RarityConfig.byId[p.rarity]
	local egg = PilotConfig.eggById[p.egg]
	local known = owned[p.id] ~= nil
	dName.Text = if known then p.name else "???"
	dRarity.Text = rarity.name .. "  ·  " .. egg.name
	dRarity.TextColor3 = rarity.color
	dBonus.Text = PilotView.bonusText(p)
	local chance = if p.egg == "pass" then "Récompense d'un palier du pass" else "Chance dans l'œuf : " .. PilotView.chanceText(p)
	if n == 0 and egg.paid and (p.egg == "pass" or game:GetService("Players").LocalPlayer:GetAttribute("PaidRandom") == true) then
		source.Visible = PilotsController.openShop ~= nil
		source.Text = if p.egg == "pass" then "VOIR LE PASS DE COMBAT" else "VOIR LA BOUTIQUE"
	end
	dInfo.Text = chance .. "\n" .. (if n > 0 then string.format("Exemplaires : %d", n) elseif known then "Vendu : tu n'en as plus" else "Pas encore découvert")
	if n == 0 then
		sell.set("", p.id .. "-", false)
		return
	end
	local equipped = table.find(crew, p.id) ~= nil
	local out = if not equipped and #crew >= MAX then PilotConfig.weakest(crew) else nil
	equipButton.Text = if equipped then "RETIRER DE L'ÉQUIPE" elseif out then "REMPLACER " .. Format.upper(PilotConfig.byId[out].name) else "ÉQUIPER"
	equipButton.BackgroundColor3 = if equipped then DARKGREY else GREEN
	local locked = locks[p.id] == true
	lockButton.Text = if locked then "🔓 DÉVERROUILLER" else "🔒 VERROUILLER"
	local can = not locked and not (equipped and n == 1) and p.value > 0
	sell.set(if p.value <= 0 then "PILOTE SPÉCIAL : À TOI POUR TOUJOURS" elseif locked then "VERROUILLÉ" elseif can then "VENDRE  +" .. Ui.formatMoney(p.value) else "ÉQUIPÉ : RETIRE-LE POUR LE VENDRE", p.id .. n, can)
	sell.button.BackgroundColor3 = if can then RED else DARKGREY
end

render = function()
	local data = State.data or {}
	local owned: { [string]: number } = data.pilots or {}
	local locks: { [string]: boolean } = data.pilotLocks or {}
	local crew: { string } = data.crew or {}

	-- comptes
	local mine: { string } = {}
	local foundIn: { [string]: number } = {}
	local found, doubles, doublesValue = 0, 0, 0
	for id, n in owned do
		local p = PilotConfig.byId[id]
		found += 1
		foundIn[p.egg] = (foundIn[p.egg] or 0) + 1
		if n > 0 then
			table.insert(mine, id)
		end
		if n > 1 and not locks[id] and p.value > 0 then
			doubles += n - 1
			doublesValue += (n - 1) * p.value
		end
	end
	table.sort(mine, PilotConfig.stronger)
	handle.subtitle.Text = string.format("%d / %d pilotes découverts", found, #PilotConfig.list)

	-- onglets
	local special = (foundIn.neon or 0) + (foundIn.galaxie or 0) + (foundIn.pass or 0)
	for id, t in tabs do
		local on = id == tab
		t.button.Text = if id == "mine" then string.format("MES PILOTES %d", #mine) elseif id == "special" then string.format("SPÉCIAUX %d/%d", special, #SPECIAL) else string.format("%s %d/%d", TAB_NAMES[id], foundIn[id] or 0, #PilotConfig.byEgg[id])
		t.button.BackgroundColor3 = if on then t.color else t.color:Lerp(C(30, 32, 44), 0.6)
		local stroke = t.button:FindFirstChildOfClass("UIStroke") :: UIStroke
		stroke.Color = if on then WHITE else Color3.new()
	end

	-- liste
	local shown = mine
	if tab == "special" then
		shown = SPECIAL
	elseif tab ~= "mine" then
		shown = {}
		for _, p in PilotConfig.byEgg[tab] do
			table.insert(shown, p.id)
		end
	end
	if not selected then
		selected = shown[1]
	end
	empty.Visible = #shown == 0
	local order: { [string]: number } = {}
	for i, id in shown do
		order[id] = i
		local p = PilotConfig.byId[id]
		local card = cardOf(p)
		local rarity = RarityConfig.byId[p.rarity]
		local n = owned[id] or 0
		local known = owned[id] ~= nil
		local on = id == selected
		setPortrait(card.portrait, id, known)
		card.portrait.view.ImageTransparency = if known and n == 0 then 0.6 else 0
		card.frame.LayoutOrder = i
		card.frame.BackgroundColor3 = if on then C(74, 82, 110) else Ui.PANEL
		card.stroke.Color = if on then WHITE else rarity.color
		card.stroke.Thickness = if on then 3.5 else 2.5
		card.name.Text = if known then p.name else "???"
		card.info.Text = if n > 0 then PilotView.moneyText(p) elseif known then "vendu" else rarity.name
		card.info.TextColor3 = if n > 0 then PilotView.MONEY elseif known then GREY else rarity.color
		card.force.Text = if n > 0 then PilotView.forceText(p) else ""
		card.count.Text = (if locks[id] then "🔒" else "") .. (if n > 1 then "×" .. n else "")
		card.badge.Visible = table.find(crew, id) ~= nil
	end
	for id, card in cards do
		card.frame.Visible = order[id] ~= nil
	end

	renderTeam(owned, crew)
	renderDetail(owned, locks, crew)

	local text = if doubles > 0 then string.format("VENDRE LES DOUBLES (%d)  +%s", doubles, Ui.formatMoney(doublesValue)) else "AUCUN DOUBLE À VENDRE"
	sellDoubles.set(text, text, doubles > 0)
	sellDoubles.button.BackgroundColor3 = if doubles > 0 then RED else DARKGREY
end

handle.onOpen = function()
	render()
end
State.observe(function()
	if handle.isOpen() then
		render()
	end
end)

PilotsController.handle = handle
return PilotsController
