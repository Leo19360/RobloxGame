--!strict
-- Interface : argent et Force en bas à gauche, voitures et jetons à gauche, indicateur de lieu, jauge de chance en arc avec
-- « CLIQUE POUR LANCER ! », compteur de distance pendant le vol, suspense de la révélation,
-- carte de la voiture (GARDER / VENDRE / RELANCER), lancer automatique, déplacements et messages.
-- Maquette pensée pour 1280 x 720, mise à l'échelle pour les téléphones et les grands écrans.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local GameConfig = require(Shared.Config.GameConfig)
local RaceConfig = require(Shared.Config.RaceConfig)
local Odds = require(Shared.Odds)
local CarSpeed = require(Shared.CarSpeed)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local MenuDock = require(script.Parent.MenuDock)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)

local player = Players.LocalPlayer

local UI = {}

local gui: ScreenGui = Ui.new("ScreenGui", {
	Name = "MainHUD", ResetOnSpawn = false, IgnoreGuiInset = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
UI.gui = gui
local scale: UIScale = Ui.new("UIScale", { Parent = gui })
local function rescale()
	local size = Workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.5, 1.3)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local function pop(target: GuiObject, from: number?)
	local s = Instance.new("UIScale")
	s.Scale = from or 0.6
	s.Parent = target
	TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.4, function()
		s:Destroy()
	end)
end

------------------------------------------------------------------ tableau de bord (bas gauche) : argent et Force
local HudIcons = require(Shared.Config.HudIcons)
local NIGHT = Color3.fromRGB(56, 62, 92)
local CASH = Color3.fromRGB(70, 215, 90)
local POWER = Color3.fromRGB(255, 125, 45)

local stats = Ui.new("Frame", { Name = "Stats", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10), Size = UDim2.fromOffset(298, 150), BackgroundTransparency = 1, Parent = gui }) :: Frame

-- Plaque sombre avec un médaillon coloré à gauche ; rend la plaque et l'échelle du médaillon (rebond)
local function dash(name: string, x: number, width: number, color: Color3, icon: string): (ImageLabel, UIScale)
	local plate = Ui.plate(NIGHT, 70, { Name = name, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(width, 70), Parent = stats })
	local badge = Ui.art("slash", color, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(42, 32), Size = UDim2.fromOffset(74, 80), ZIndex = 2, Parent = plate })
	Ui.icon(icon, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(60, 60), ZIndex = 3, Parent = badge })
	return plate, Ui.new("UIScale", { Parent = badge })
end
local moneyPlate, moneyPop = dash("MoneyPlate", 0, 284, CASH, HudIcons.cash)
local forcePlate, forcePop = dash("ForcePlate", 282, 298, POWER, HudIcons.strength)

local LEFT = Enum.TextXAlignment.Left
-- Bas droite : temps avant le prochain Grand Prix (départ à chaque multiple de INTERVAL, heure du serveur : RaceService)
local racePlate = Ui.plate(NIGHT, 70, { Name = "RaceTimer", AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(250, 70), Parent = gui })
do
	local badge = Ui.art("slash", Color3.fromRGB(255, 200, 40), { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(42, 32), Size = UDim2.fromOffset(74, 80), ZIndex = 2, Parent = racePlate })
	Ui.icon(HudIcons.tiles.LeaderboardsButton, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(54, 54), ZIndex = 3, Parent = badge })
	Ui.heavy({ Name = "Title", Position = UDim2.fromOffset(84, 6), Size = UDim2.fromOffset(148, 22), Text = "GRAND PRIX", TextColor3 = Color3.fromRGB(255, 226, 130), TextXAlignment = LEFT, ZIndex = 4, Parent = racePlate }, 2.5)
	local clock = Ui.heavy({ Name = "Clock", Position = UDim2.fromOffset(84, 28), Size = UDim2.fromOffset(148, 32), Text = "", TextXAlignment = LEFT, ZIndex = 4, Parent = racePlate }, 3)
	task.spawn(function()
		while true do
			local left = math.ceil(RaceConfig.INTERVAL - Workspace:GetServerTimeNow() % RaceConfig.INTERVAL)
			clock.Text = string.format("%d:%02d", left // 60, left % 60)
			task.wait(0.2)
		end
	end)
end
local moneyLabel = Ui.heavy({ Name = "Money", Position = UDim2.fromOffset(84, 5), Size = UDim2.fromOffset(176, 34), Text = "0 $", TextXAlignment = LEFT, ZIndex = 4, Parent = moneyPlate }, 3)
Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(200, 255, 140), Color3.fromRGB(70, 225, 80)), Parent = moneyLabel })
local incomeLabel = Ui.heavy({ Name = "Income", Position = UDim2.fromOffset(82, 39), Size = UDim2.fromOffset(170, 19), Text = "", TextColor3 = Color3.fromRGB(255, 226, 130), TextXAlignment = LEFT, ZIndex = 4, Parent = moneyPlate }, 2)
local forceLabel = Ui.heavy({ Name = "Force", Position = UDim2.fromOffset(84, 5), Size = UDim2.fromOffset(98, 32), Text = "0", TextXAlignment = LEFT, ZIndex = 4, Parent = forcePlate }, 3)
Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 236, 150), Color3.fromRGB(255, 150, 50)), Parent = forceLabel })
local goalLabel = Ui.heavy({ Name = "Goal", Position = UDim2.fromOffset(184, 13), Size = UDim2.fromOffset(98, 19), Text = "", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4, Parent = forcePlate }, 2)
-- progression vers la prochaine zone, en 10 segments
local SEGMENTS = 10
local forceSegs: { ImageLabel } = {}
for i = 1, SEGMENTS do
	forceSegs[i] = Ui.art("slash", NIGHT, { Name = "Seg" .. i, Position = UDim2.fromOffset(76 + (i - 1) * 18.6, 39), Size = UDim2.fromOffset(24, 20), ZIndex = 4, Parent = forcePlate })
end

local function bump(target: UIScale)
	target.Scale = 1.22
	TweenService:Create(target, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Compteur qui défile jusqu'à la nouvelle valeur
local function counter(write: (n: number) -> ()): (n: number) -> ()
	local value = Instance.new("NumberValue")
	value.Changed:Connect(write)
	local first = true
	return function(n: number)
		if first then
			first = false
			value.Value = n
			write(n)
			return
		end
		TweenService:Create(value, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = n }):Play()
	end
end

------------------------------------------------------------------ voitures et jetons (au-dessus des menus, à gauche)
local chips = Ui.new("Frame", { Name = "Chips", Position = UDim2.fromOffset(10, MenuDock.TOP - 112), Size = UDim2.fromOffset(184, 80), BackgroundTransparency = 1, Parent = gui }) :: Frame
local function chip(name: string, order: number, icon: string): TextLabel
	local plate = Ui.plate(NIGHT, 38, { Name = name .. "Plate", Position = UDim2.fromOffset(0, order * 41), Size = UDim2.fromOffset(182, 38), Parent = chips })
	Ui.icon(icon, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 26, 0.5, -2), Size = UDim2.fromOffset(34, 34), ZIndex = 3, Parent = plate })
	return Ui.heavy({ Name = name, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 48, 0.5, -2), Size = UDim2.new(1, -66, 0, 20), Text = "", TextXAlignment = LEFT, ZIndex = 3, Parent = plate }, 2)
end
local carsLabel = chip("Cars", 0, HudIcons.cars)
local tokensLabel = chip("Tokens", 1, HudIcons.tokens)
local lastLabel = Ui.label({ Name = "LastCar", Size = UDim2.fromOffset(320, 20), Position = UDim2.fromOffset(14, MenuDock.TOP - 26), Text = "", Font = Ui.BODY, TextXAlignment = LEFT, Parent = gui })

local tokens = 0
local function setTokens(n: number)
	tokens = n
	tokensLabel.Text = string.format("%d relance%s", n, if n > 1 then "s" else "")
end

local income = 0
local lastMoney: number? = nil
local countMoney = counter(function(n)
	moneyLabel.Text = Ui.formatMoney(n)
end)
local function refreshMoney()
	local money = (player:GetAttribute("Money") :: number?) or 0
	-- rebond pour une vraie rentrée (vente, récompense), pas pour le revenu de chaque seconde
	if lastMoney and money - lastMoney > income * 5 + 1 then
		bump(moneyPop)
	end
	lastMoney = money
	countMoney(money)
end
local function refreshCars()
	local n = (player:GetAttribute("CarCount") :: number?) or 0
	carsLabel.Text = string.format("%d voiture%s", n, if n > 1 then "s" else "")
end
player:GetAttributeChangedSignal("Money"):Connect(refreshMoney)
player:GetAttributeChangedSignal("CarCount"):Connect(refreshCars)
refreshMoney()
refreshCars()
State.observe(function(data)
	income = data.income
	incomeLabel.Text = if income > 0 then string.format("+%s $/s", Ui.formatRate(income)) else "Garde des voitures !"
	setTokens(data.tokens or 0)
end)

local lastForce: number? = nil
local countForce = counter(function(n)
	forceLabel.Text = Ui.formatNumber(n)
end)
local function refreshForce()
	local force = (player:GetAttribute("Force") :: number?) or 0
	if lastForce and force > lastForce then
		bump(forcePop)
	end
	lastForce = force
	countForce(force)
	local unlocked = ZoneConfig.unlockedFor(force)
	local nextZone = ZoneConfig.list[unlocked + 1]
	local a, color = 1, Color3.fromRGB(255, 214, 90)
	if nextZone then
		local from = ZoneConfig.list[unlocked].force
		a, color = math.clamp((force - from) / math.max(1, nextZone.force - from), 0, 1), nextZone.color
		goalLabel.Text = string.format("Zone %d : %s", nextZone.index, Ui.formatNumber(nextZone.force))
	else
		goalLabel.Text = "Zones ouvertes"
	end
	for i, seg in forceSegs do
		seg.ImageColor3 = NIGHT:Lerp(color, math.clamp(a * SEGMENTS - (i - 1), 0, 1))
	end
end
player:GetAttributeChangedSignal("Force"):Connect(refreshForce)
refreshForce()

------------------------------------------------------------------ indicateur de lieu (haut centre)
local zonePill = Ui.plate(NIGHT, 42, { Name = "ZoneIndicator", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(300, 42), Parent = gui })
local zoneMarks = {
	Ui.art("slash", NIGHT, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(36, 50), ZIndex = 2, Parent = zonePill }),
	Ui.art("slash", NIGHT, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(36, 50), ZIndex = 2, Parent = zonePill }),
}
local zoneText = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.new(1, -72, 0, 23), Text = "", ZIndex = 3, Parent = zonePill }, 2.5)

local cinematic = false -- une scène a pris la caméra : UI.setCinematic
function UI.setZone(text: string, color: Color3?)
	zoneText.Text = text
	for _, mark in zoneMarks do
		mark.ImageColor3 = color or Color3.fromRGB(110, 118, 150)
	end
	zonePill.Visible = text ~= "" and not cinematic
end

------------------------------------------------------------------ messages
local toasts = Ui.new("Frame", { Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 128), Size = UDim2.fromOffset(600, 200), BackgroundTransparency = 1, Parent = gui })
Ui.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = toasts })
local toastOrder = 0
function UI.notify(text: string, color: Color3?)
	toastOrder += 1
	local t = Ui.label({ Size = UDim2.fromOffset(600, 30), Text = text, Font = Ui.BODY, TextColor3 = color or Ui.WHITE, LayoutOrder = toastOrder, Parent = toasts })
	local items = {}
	for _, c in toasts:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(items, c)
		end
	end
	if #items > 4 then
		items[1]:Destroy()
	end
	-- entrée : le message arrive en ressort
	local ts: UIScale = Ui.new("UIScale", { Scale = 0.6, Parent = t })
	TweenService:Create(ts, Ui.SPRING, { Scale = 1 }):Play()
	task.delay(3.5, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
			task.wait(0.3)
			t:Destroy()
		end
	end)
end
Remotes.Notify.OnClientEvent:Connect(function(text: string, color: Color3?)
	UI.notify(text, color)
end)

------------------------------------------------------------------ jauge de chance en arc (à droite du joueur)
-- 20 segments en arc, de plus en plus larges vers le haut (rouge en bas -> vert, puis or au sommet), qui s'allument
-- jusqu'à la flèche. Palier 0 en bas, 20 en haut : plus la flèche est haute au clic, plus la chance du tirage est grande.
local TIERS = GameConfig.LUCK_GAUGE.TIERS
local GAUGE_X, GAUGE_Y = 210, 0.47 -- centre de l'arc : pixels à droite du centre de l'écran, part de la hauteur
local ARC_R, ARC_HALF = 300, math.rad(32) -- rayon et demi-ouverture
local GOLD = Color3.fromRGB(255, 208, 40)
local HEAT = {
	{ 0, Color3.fromRGB(255, 45, 95) },
	{ 0.25, Color3.fromRGB(255, 130, 35) },
	{ 0.5, Color3.fromRGB(255, 226, 40) },
	{ 0.75, Color3.fromRGB(160, 250, 50) },
	{ 1, Color3.fromRGB(40, 235, 110) },
}
local function heat(t: number): Color3
	for i = 2, #HEAT do
		if t <= HEAT[i][1] then
			local a, b = HEAT[i - 1], HEAT[i]
			return (a[2] :: Color3):Lerp(b[2] :: Color3, (t - (a[1] :: number)) / ((b[1] :: number) - (a[1] :: number)))
		end
	end
	return HEAT[#HEAT][2] :: Color3
end

local gaugeFrame = Ui.new("Frame", { Name = "LuckGauge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, GAUGE_X, GAUGE_Y, 0), Size = UDim2.fromOffset(100, 340), BackgroundTransparency = 1, Visible = false, Parent = gui }) :: Frame
-- position sur l'arc : t = 0 (bas) à 1 (haut), out = écart vers l'extérieur
local function onArc(t: number, out: number): (UDim2, number)
	local angle = (t * 2 - 1) * ARC_HALF
	return UDim2.new(0.5, math.cos(angle) * (ARC_R + out) - ARC_R, 0.5, -math.sin(angle) * (ARC_R + out)), -math.deg(angle)
end
local segments: { Frame } = {}
local segColors: { Color3 } = {}
for i = 1, TIERS do
	local t = (i - 0.5) / TIERS
	local w = 32 + 34 * t
	local at, turn = onArc(t, 0)
	-- fond noir puis gris nuit, d'un seul tenant derrière les segments
	for layer, grow in { 16, 7 } do
		Ui.new("Frame", { Name = "Back", AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Rotation = turn, Size = UDim2.fromOffset(w + grow, 18 + grow), BackgroundColor3 = if layer == 1 then Color3.new(0, 0, 0) else Color3.fromRGB(40, 44, 66), BorderSizePixel = 0, ZIndex = layer, Parent = gaugeFrame }, { Ui.corner(6) })
	end
	segColors[i] = if i == TIERS then GOLD else heat(t)
	segments[i] = Ui.new("Frame", { Name = "Seg" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Rotation = turn, Size = UDim2.fromOffset(w, 12.5), BorderSizePixel = 0, ZIndex = 3, Parent = gaugeFrame }, {
		Ui.corner(4),
		Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)) }),
	})
end
-- flèche qui porte le palier « +N »
local needle = Ui.art("pointer", Ui.WHITE, { Name = "Needle", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(88, 66), ZIndex = 7, Parent = gaugeFrame })
local needlePop: UIScale = Ui.new("UIScale", { Parent = needle })
local needleText = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.6, 0.46), Size = UDim2.fromOffset(52, 30), Text = "+0", ZIndex = 8, Parent = needle }, 3)
local lastTier = -1

-- g = position de la flèche (0..1)
UI.gauge = gaugeFrame
function UI.setGauge(visible: boolean, g: number?)
	gaugeFrame.Visible = visible
	if g then
		local t = math.clamp(g, 0, 1)
		local tier = GameConfig.gaugeTier(g)
		needle.Position = onArc(t, 24 + 17 * t)
		if tier ~= lastTier then
			if tier >= TIERS then
				bump(needlePop)
			end
			lastTier = tier
			needleText.Text = "+" .. tier
			needle.ImageColor3 = segColors[math.max(tier, 1)]
			for i, seg in segments do
				seg.BackgroundColor3 = if i <= tier then segColors[i] else segColors[i]:Lerp(Color3.fromRGB(24, 26, 40), 0.78)
			end
		end
	end
end

------------------------------------------------------------------ appel à l'action, bouton tactile, lancer auto
local callout = Ui.label({ Name = "Callout", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -118), Size = UDim2.fromOffset(330, 40), Text = "", Parent = gui })
function UI.setCallout(text: string, color: Color3?)
	callout.Text = text
	callout.TextColor3 = color or Ui.WHITE
end

local hint = Ui.label({ Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -92), Size = UDim2.fromOffset(560, 24), Font = Ui.BODY, Text = "", Parent = gui })
function UI.setHint(text: string)
	hint.Text = text
end

local launchButton = Ui.button({ Name = "Launch", Text = "LANCER", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -130, 1, -20), Size = UDim2.fromOffset(190, 70), BackgroundColor3 = Color3.fromRGB(255, 120, 30), Parent = gui }, function() end)
Ui.skinPlate(launchButton)
launchButton.Visible = false
UI.launchButton = launchButton

local autoButton = Ui.button({ Name = "Auto", Text = "AUTO : NON", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, GAUGE_X + 170, GAUGE_Y, 150), Size = UDim2.fromOffset(160, 44), BackgroundColor3 = Color3.fromRGB(90, 96, 120), Visible = false, Parent = gui }, function()
	Sfx.play("click")
	Remotes.Launch:FireServer("auto", not (player:GetAttribute("AutoLaunch") == true))
end)
Ui.skinPlate(autoButton)
UI.autoButton = autoButton
local function refreshAuto()
	local on = player:GetAttribute("AutoLaunch") == true
	autoButton.Text = if on then "AUTO : OUI" else "AUTO : NON"
	autoButton.BackgroundColor3 = if on then Ui.GREEN else Color3.fromRGB(90, 96, 120)
end
player:GetAttributeChangedSignal("AutoLaunch"):Connect(refreshAuto)
refreshAuto()

-- Lancers super chanceux (offerts chaque jour par le VIP) : un clic arme le prochain tirage, un autre l'annule
local superButton = Ui.button({ Name = "SuperLuck", Text = "", BackgroundColor3 = Color3.fromRGB(160, 80, 255), Visible = false, Parent = gui }, function()
	Sfx.play("click")
	Remotes.Launch:FireServer("superluck", not (player:GetAttribute("SuperArmed") == true))
end)
Ui.skinPlate(superButton)
UI.superButton = superButton
UI.superLeft = 0 -- lancers super chanceux restants
local function refreshSuper()
	local armed = player:GetAttribute("SuperArmed") == true
	superButton.Text = if armed then "SUPER LANCER ARMÉ !" else string.format("SUPER LANCER (%d)", UI.superLeft)
	superButton.BackgroundColor3 = if armed then Color3.fromRGB(255, 180, 30) else Color3.fromRGB(160, 80, 255)
end
player:GetAttributeChangedSignal("SuperArmed"):Connect(refreshSuper)
State.observe(function(data)
	UI.superLeft = data.superLuck or 0
	refreshSuper()
end)

-- Écran tactile : LANCER, AUTO et SUPER LANCER à gauche du bouton Courir, à droite de la jauge (en bas à droite, le
-- bouton de saut de Roblox les recouvrait). Ordinateur : AUTO en bas à droite de la jauge.
-- Argent et Force : l'un sur l'autre dans le coin ; écran tactile : côte à côte, à droite du joystick.
local function placeLaunchButtons()
	local touch = UserInputService.TouchEnabled
	-- tablette : le bouton de saut de Roblox est plus grand et plus haut
	local up = if math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) > 500 then 44 else 0
	local stick = (if up > 0 then 222 else 118) / scale.Scale -- place du joystick de Roblox (pixels d'écran)
	stats.Size = if touch then UDim2.fromOffset(580, 70) else UDim2.fromOffset(298, 150)
	stats.Position = if touch then UDim2.new(0, stick, 1, -8) else UDim2.new(0, 12, 1, -10)
	moneyPlate.Size = UDim2.fromOffset(if touch then 284 else 298, 70)
	forcePlate.Position = if touch then UDim2.fromOffset(282, 0) else UDim2.fromOffset(0, 80)
	-- téléphone : à gauche du bouton de saut ; tablette : dessous ; ordinateur : dans le coin
	racePlate.Position = if touch and up == 0 then UDim2.new(1, -100 / scale.Scale, 1, -8) else UDim2.new(1, -12, 1, -10)
	callout.Position = UDim2.new(0.5, 0, 1, if touch then -118 else -44)
	hint.Position = UDim2.new(0.5, 0, 1, if touch then -92 else -16)
	launchButton.Position = if touch then UDim2.new(1, -194, 1, -206 - up) else UDim2.new(1, -130, 1, -20)
	launchButton.Size = if touch then UDim2.fromOffset(176, 84) else UDim2.fromOffset(190, 70)
	autoButton.AnchorPoint = if touch then Vector2.new(1, 1) else Vector2.new(0.5, 0.5)
	autoButton.Position = if touch then UDim2.new(1, -194, 1, -300 - up) else UDim2.new(0.5, GAUGE_X + 170, GAUGE_Y, 150)
	autoButton.Size = if touch then UDim2.fromOffset(170, 58) else UDim2.fromOffset(160, 44)
	superButton.AnchorPoint = autoButton.AnchorPoint
	superButton.Position = if touch then UDim2.new(1, -194, 1, -368 - up) else UDim2.new(0.5, GAUGE_X + 190, GAUGE_Y, 204)
	superButton.Size = if touch then UDim2.fromOffset(216, 58) else UDim2.fromOffset(200, 44)
end
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(placeLaunchButtons)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeLaunchButtons)
scale:GetPropertyChangedSignal("Scale"):Connect(placeLaunchButtons)
placeLaunchButtons()

------------------------------------------------------------------ passer la cinématique (voiture déjà obtenue)
-- Écran à part : la roulette de capture (CaptureReel, DisplayOrder 56) couvre le HUD
do
	local skipGui = Ui.new("ScreenGui", { Name = "SkipHud", DisplayOrder = 57, ResetOnSpawn = false, ScreenInsets = gui.ScreenInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = gui.Parent }) :: ScreenGui
	local skipScale = Ui.new("UIScale", { Scale = scale.Scale, Parent = skipGui }) :: UIScale
	local skipButton = Ui.button({ Name = "Skip", Text = "PASSER", AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(190, 58), BackgroundColor3 = Color3.fromRGB(70, 82, 130), Visible = false, Parent = skipGui }, function() end)
	Ui.skinPlate(skipButton)
	UI.skipButton = skipButton
	local function place()
		skipScale.Scale = scale.Scale
		local touch = UserInputService.TouchEnabled
		-- écran tactile : au-dessus du bouton de saut de Roblox
		skipButton.Position = if touch then UDim2.new(1, -16, 1, -206) else UDim2.new(1, -24, 1, -24)
		skipButton.Text = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then "PASSER (E)" elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "PASSER (B)" else "PASSER"
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(place)
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(place)
	scale:GetPropertyChangedSignal("Scale"):Connect(place)
	place()
end

------------------------------------------------------------------ vol du crochet : distance et zone traversée
local flight = Ui.new("Frame", { Name = "Flight", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(520, 110), BackgroundTransparency = 1, Visible = false, Parent = gui })
local flightDistance = Ui.label({ Size = UDim2.new(1, 0, 0, 64), Text = "0 m", Parent = flight })
local flightZone = Ui.label({ Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 66), Text = "", Parent = flight })

function UI.showFlight(visible: boolean)
	flight.Visible = visible
end

local lastZone = 0
function UI.setFlight(distance: number, zoneIndex: number?)
	flightDistance.Text = string.format("%d m", math.floor(distance))
	if zoneIndex and zoneIndex ~= lastZone then
		lastZone = zoneIndex
		local zone = ZoneConfig.list[zoneIndex]
		flightZone.Text = string.format("%d · %s", zone.index, zone.name)
		flightZone.TextColor3 = zone.color
		pop(flightZone, 0.5)
	elseif not zoneIndex then
		lastZone = 0
		flightZone.Text = ""
	end
end

------------------------------------------------------------------ Décrochage : barre de timing pendant le vol
-- Le curseur avance avec le crochet ; les bandes colorées sont centrées sur le sommet de l'arc.
local releaseBar = Ui.panel({ Name = "ReleaseBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(480, 78), BackgroundColor3 = Ui.DARK, Visible = false, Parent = gui })
local releaseTitle = Ui.label({ Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 4), Text = "", Parent = releaseBar })
local releaseTrack = Ui.new("Frame", { Name = "Track", Size = UDim2.new(1, -28, 0, 26), Position = UDim2.fromOffset(14, 40), BackgroundColor3 = Color3.fromRGB(60, 64, 82), Parent = releaseBar }, { Ui.corner(8) })
local releaseBands: { [string]: Frame } = {}
for i = #GameConfig.BOOST.TIERS, 1, -1 do
	local tier = GameConfig.BOOST.TIERS[i]
	releaseBands[tier.id] = Ui.new("Frame", { Name = tier.id, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(GameConfig.BOOST.APEX, 0), Size = UDim2.fromScale(0.1, 1), BackgroundColor3 = tier.color, ZIndex = 2 + #GameConfig.BOOST.TIERS - i, Parent = releaseTrack }, { Ui.corner(6) })
end
local releaseCursor = Ui.new("Frame", { Name = "Cursor", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 8, 1, 14), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 6, Parent = releaseTrack }, { Ui.corner(4), Ui.stroke(Color3.new(0, 0, 0), 2) })
local releaseToken = 0

-- Affiche la barre pour un vol de « duration » secondes (largeur des bandes selon la durée).
function UI.showRelease(duration: number, touch: boolean)
	releaseToken += 1
	for _, tier in GameConfig.BOOST.TIERS do
		releaseBands[tier.id].Size = UDim2.fromScale(math.clamp(tier.window * 2 / duration, 0.02, 1), 1)
	end
	releaseTitle.Text = if touch then "TOUCHE AU SOMMET POUR DÉCROCHER !" else "CLIQUE AU SOMMET POUR DÉCROCHER !"
	releaseTitle.TextColor3 = Ui.WHITE
	releaseBar.Size = UDim2.fromOffset(480, 78)
	releaseTrack.Visible = true
	releaseBar.Visible = true
end

function UI.setRelease(a: number)
	releaseCursor.Position = UDim2.fromScale(math.clamp(a, 0, 1), 0.5)
end

-- Résultat du décrochage : la barre affiche la qualité puis disparaît.
function UI.releaseResult(quality: string, capped: boolean?)
	releaseToken += 1
	local token = releaseToken
	local tier = GameConfig.boostTierById(quality)
	releaseTitle.Text = if capped then tier.name .. "  (portée max)" else tier.name
	releaseTitle.TextColor3 = tier.color
	releaseBar.Size = UDim2.fromOffset(480, 40)
	releaseTrack.Visible = false
	releaseBar.Visible = true
	pop(releaseBar, 0.5)
	task.delay(1.1, function()
		if releaseToken == token then
			releaseBar.Visible = false
		end
	end)
end

function UI.hideRelease()
	releaseToken += 1
	releaseBar.Visible = false
end

------------------------------------------------------------------ flash plein écran
local overlay = Ui.new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 20, Parent = gui })
function UI.flash(color: Color3, strength: number, duration: number)
	overlay.BackgroundColor3 = color
	overlay.BackgroundTransparency = 1 - strength
	TweenService:Create(overlay, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

------------------------------------------------------------------ suspense : la rareté défile
local suspense = Ui.label({ Name = "Suspense", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromOffset(620, 70), Text = "", Visible = false, ZIndex = 25, Parent = gui })
local suspenseToken = 0

-- Fait défiler les raretés de plus en plus lentement, puis s'arrête sur la vraie.
function UI.showSuspense(duration: number, finalRarity: string)
	suspenseToken += 1
	local token = suspenseToken
	suspense.Visible = true
	task.spawn(function()
		local t0 = os.clock()
		local step = 0.06
		local i = 0
		while suspenseToken == token and os.clock() - t0 < duration - 0.25 do
			i += 1
			local r = RarityConfig.list[(i % RarityConfig.count) + 1]
			suspense.Text = Format.upper(r.name) .. " ?"
			suspense.TextColor3 = r.color
			Sfx.play("reveal_build", 1 + (i % 7) * 0.09)
			task.wait(step)
			step = math.min(step * 1.12, 0.35)
		end
		if suspenseToken == token then
			local r = RarityConfig.byId[finalRarity]
			suspense.Text = Format.upper(r.name) .. " !"
			suspense.TextColor3 = r.color
			pop(suspense, 0.4)
		end
	end)
end

function UI.hideSuspense()
	suspenseToken += 1
	suspense.Visible = false
end

------------------------------------------------------------------ carte de la voiture
local card = Ui.panel({ Name = "CarCard", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(640, 250), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 30, Parent = gui })
local cardStroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke
cardStroke.Thickness = 4
local glow = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, ZIndex = 30, Parent = card }, { Ui.corner(14) })
local gradient: UIGradient = Ui.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.1, 1), Parent = glow })
local rarityTag = Ui.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(220, 40), ZIndex = 33, Parent = card })
local rarityLabel = Ui.label({ Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), Text = "", ZIndex = 34, Parent = rarityTag })
local nameLabel = Ui.label({ Size = UDim2.new(1, -24, 0, 50), Position = UDim2.fromOffset(12, 26), Text = "", ZIndex = 32, Parent = card })
local oddsLabel = Ui.label({ Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 78), Text = "", ZIndex = 32, Parent = card })
local valueLabel = Ui.label({ Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 114), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(150, 240, 150), ZIndex = 32, Parent = card })
local buttons = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 70), Position = UDim2.new(0, 12, 1, -84), ZIndex = 32, Parent = card })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = buttons })

local function decide(choice: string)
	Remotes.Decide:FireServer(choice)
end
local keepButton = Ui.button({ Name = "Keep", Text = "GARDER", Size = UDim2.new(0.32, -7, 1, 0), BackgroundColor3 = Ui.GREEN, ZIndex = 33, LayoutOrder = 1, Parent = buttons }, function()
	Sfx.play("click")
	decide("keep")
end)
local sellButton = Ui.button({ Name = "Sell", Text = "VENDRE", Size = UDim2.new(0.32, -7, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 140, 30), ZIndex = 33, LayoutOrder = 2, Parent = buttons }, function()
	Sfx.play("buy")
	decide("sell")
end)
local rerollButton = Ui.button({ Name = "Reroll", Text = "RELANCER", Size = UDim2.new(0.36, -7, 1, 0), BackgroundColor3 = Color3.fromRGB(150, 90, 255), ZIndex = 33, LayoutOrder = 3, Parent = buttons }, function()
	if tokens > 0 then
		Sfx.play("click")
		decide("reroll")
	else
		Sfx.play("fail")
	end
end)
UI.keepButton, UI.sellButton, UI.rerollButton = keepButton, sellButton, rerollButton

function UI.showCard(result: any, tokenCount: number)
	local rarity = RarityConfig.byId[result.rarity]
	setTokens(tokenCount)
	cardStroke.Color = rarity.color
	glow.BackgroundColor3 = rarity.color
	gradient.Color = if rarity.effect == "rainbow" or rarity.effect == "void"
		then ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 140)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 230, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 220, 60)),
		})
		else ColorSequence.new(rarity.color)
	rarityTag.BackgroundColor3 = rarity.color
	rarityLabel.Text = Format.upper(rarity.name)
	nameLabel.Text = result.name
	oddsLabel.Text = Odds.oneIn(result.chance)
	oddsLabel.TextColor3 = rarity.color
	valueLabel.Text = string.format("+%s $/s sur ta base  ·  valeur %s  ·  %d km/h", Ui.formatRate(result.income), Ui.formatMoney(result.value), CarSpeed.kmh(result.carId))
	sellButton.Text = "VENDRE " .. (Ui.formatMoney(result.value):gsub(" ", "\u{00A0}")) -- espaces insécables : le « $ » ne passe pas seul à la ligne
	rerollButton.Text = string.format("RELANCER x%d (%d)", GameConfig.REROLL_LUCK, tokenCount)
	rerollButton.BackgroundColor3 = if tokenCount > 0 then Color3.fromRGB(150, 90, 255) else Color3.fromRGB(80, 80, 96)
	Ui.show(card, 0.6)
	UI.flash(rarity.color, 0.15 + rarity.index * 0.08, 0.4 + rarity.index * 0.2)
	lastLabel.Text = string.format("Dernière : %s (%s, %s)", result.name, rarity.name, Odds.oneIn(result.chance))
	lastLabel.TextColor3 = rarity.color
end

function UI.hideCard()
	Ui.hide(card)
end

------------------------------------------------------------------ déplacements rapides (haut centre)
-- Trois gros boutons en haut au centre : Ma base, Lancer, Atelier (icône du pack + nom)
MenuDock.attach(gui)
-- Une fois le personnage arrivé, la caméra se remet derrière lui : on voit l'endroit où l'on va
local function lookAhead()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local from = root.Position
	for _ = 1, 40 do
		task.wait(0.05)
		if (root.Position - from).Magnitude > 15 then
			local camera = Workspace.CurrentCamera
			if camera.CameraType == Enum.CameraType.Custom then
				local focus = root.Position + Vector3.new(0, 2, 0)
				-- passage par Scriptable : sur téléphone, le script de caméra ignore sinon la nouvelle direction
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = CFrame.lookAt(focus - root.CFrame.LookVector * 14 + Vector3.new(0, 4, 0), focus)
				task.wait()
				camera.CameraType = Enum.CameraType.Custom
			end
			return
		end
	end
end
local travelBar = Ui.new("Frame", { Name = "TravelBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(0, 58), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = gui }) :: Frame
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = travelBar })
for i, item in { { "Ma base", "base", "🏠", Color3.fromRGB(70, 190, 95) }, { "Lancer", "alley", "🎯", Color3.fromRGB(245, 130, 35) }, { "Atelier", "training", "🎨", Color3.fromRGB(70, 145, 245) } } do
	local b: TextButton = Ui.new("TextButton", { Name = item[2], Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(170, 56), LayoutOrder = i, Parent = travelBar })
	b.BackgroundTransparency = 1
	Ui.plate(item[4], 56, { Name = "Plate", Size = UDim2.fromScale(1, 1), Parent = b })
	local sc: UIScale = Ui.new("UIScale", { Parent = b })
	Ui.icon(HudIcons.tiles[item[2]] or item[3], { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 33, 0.5, -4), Size = UDim2.fromOffset(50, 50), ZIndex = 5, Parent = b })
	Ui.heavy({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 59, 0.5, -3), Size = UDim2.new(1, -78, 0, 24), Text = item[1], TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = b }, 2.5)
	b.MouseEnter:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.06 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		sc.Scale = 0.9
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		Sfx.play("click")
		task.spawn(lookAhead)
		Remotes.Travel:FireServer(item[2])
	end)
end

------------------------------------------------------------------ réglages (engrenage, haut droite)
-- Effets visuels complets ou allégés (configurations modestes) : FxSettings
local settingsGear: TextButton
do
	local FxSettings = require(script.Parent.FxSettings)
	settingsGear = Ui.new("TextButton", { Name = "SettingsButton", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(62, 48), Parent = gui })
	settingsGear.BackgroundTransparency = 1
	Ui.plate(Color3.fromRGB(150, 164, 215), 48, { Name = "Plate", Size = UDim2.fromScale(1, 1), Parent = settingsGear })
	local gearIcon = Ui.art("gear", Ui.WHITE, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(34, 34), ZIndex = 5, Parent = settingsGear })
	local gearScale: UIScale = Ui.new("UIScale", { Parent = settingsGear })

	local menu = Ui.panel({ Name = "Settings", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 66), Size = UDim2.fromOffset(300, 132), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 20, Parent = gui })
	Ui.label({ Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 28), Text = "RÉGLAGES", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21, Parent = menu })
	Ui.label({ Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -28, 0, 20), Text = "Effets visuels", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21, Parent = menu })
	local seg = Ui.new("Frame", { Position = UDim2.fromOffset(14, 72), Size = UDim2.new(1, -28, 0, 44), BackgroundTransparency = 1, ZIndex = 21, Parent = menu })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = seg })
	local options: { [boolean]: TextButton } = {}
	local function refresh()
		for reduced, btn in options do
			local on = FxSettings.reduced() == reduced
			btn.BackgroundColor3 = if on then Color3.fromRGB(90, 140, 255) else Color3.fromRGB(55, 60, 78)
			btn.TextColor3 = if on then Color3.new(1, 1, 1) else Color3.fromRGB(170, 175, 195)
		end
	end
	for _, o in { { false, "✨ MAX" }, { true, "🍃 LÉGERS" } } do
		local btn: TextButton = Ui.new("TextButton", { Size = UDim2.new(0.5, -4, 1, 0), Text = o[2], Font = Ui.FONT, TextSize = 20, AutoButtonColor = true, ZIndex = 22, Parent = seg }, { Ui.corner(10), Ui.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
		options[o[1]] = btn
		btn.Activated:Connect(function()
			Sfx.play("click")
			if FxSettings.reduced() ~= o[1] then
				FxSettings.setReduced(o[1])
				UI.notify(if o[1] then "Effets allégés : moins de particules, pas d'ombres de projecteurs" else "Effets au maximum", Color3.fromRGB(150, 190, 255))
			end
			refresh()
		end)
	end
	refresh()

	settingsGear.MouseEnter:Connect(function()
		TweenService:Create(gearScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.08 }):Play()
	end)
	settingsGear.MouseLeave:Connect(function()
		TweenService:Create(gearScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	settingsGear.Activated:Connect(function()
		Sfx.play("click")
		Ui.setShown(menu, not Ui.shown(menu), 0.8)
		refresh()
		-- l'engrenage tourne d'un cran à chaque clic
		gearIcon.Rotation = 0
		TweenService:Create(gearIcon, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 90 }):Play()
	end)
end

UI.raceWatching = false -- caméra « voir la course » active : HUD de lancer masqué, clic sans effet

-- Le tableau de bord laisse la place à la carte de la voiture gagnée
local function showStats()
	stats.Visible = not cinematic and not card.Visible
	racePlate.Visible = stats.Visible
end
card:GetPropertyChangedSignal("Visible"):Connect(showStats)

-- Sur téléphone et tablette, le joystick et le bouton de saut de Roblox passent par-dessus les fenêtres et prennent le
-- toucher : ils sont cachés tant qu'une fenêtre est ouverte (Panel) et pendant une scène.
local windowOpen = false
local function refreshTouch()
	GuiService.TouchControlsEnabled = not (cinematic or windowOpen)
end
function UI.setWindowOpen(on: boolean)
	windowOpen = on
	refreshTouch()
end

function UI.setCinematic(on: boolean)
	local sprint = (player:FindFirstChild("PlayerGui") :: Instance):FindFirstChild("SprintHud") -- bouton « Courir » (SprintController)
	if sprint and sprint:IsA("ScreenGui") then
		sprint.Enabled = not on
	end
	MenuDock.setVisible(not on)
	travelBar.Visible = not on
	settingsGear.Visible = not on
	cinematic = on
	refreshTouch()
	showStats()
	chips.Visible = not on
	lastLabel.Visible = not on
	toasts.Visible = not on
	zonePill.Visible = not on and zoneText.Text ~= ""
end

return UI
