--!strict
-- Pass de combat côté client (saisons et récompenses : BattlePassConfig ; règles : server/Services/BattlePassService).
--   En haut    : palier, points, TOUT RÉCUPÉRER, ligne premium (achat : RobuxController).
--   Au milieu  : les 30 paliers à faire défiler, ligne gratuite au-dessus, ligne premium en dessous ; la voiture du
--                dernier palier tourne à droite. Toucher une récompense gagnée la prend ; toucher une autre l'explique.
--   En bas     : l'explication, ou comment gagner des points.
-- La fenêtre se construit à sa première ouverture. Rien ne s'ouvre tout seul : une pastille « ! » prévient.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BattlePassConfig = require(Shared.Config.BattlePassConfig)
local CarConfig = require(Shared.Config.CarConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local HudIcons = require(Shared.Config.HudIcons)
local PilotConfig = require(Shared.Config.PilotConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local RobuxConfig = require(Shared.Config.RobuxConfig)
local TuningConfig = require(Shared.Config.TuningConfig)
local CarFactory = require(Shared.CarFactory)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

local AtelierController = require(script.Parent.AtelierController)
local CarShowcase = require(script.Parent.CarShowcase)
local GachaController = require(script.Parent.GachaController)
local Panel = require(script.Parent.Panel)
local PilotView = require(script.Parent.PilotView)
local RobuxController = require(script.Parent.RobuxController)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local TuneView = require(script.Parent.TuneView)
local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)

type Reward = BattlePassConfig.Reward
type Shown = { kind: string, id: string?, what: string?, minutes: number?, amount: number? }

local player = Players.LocalPlayer
local C = Color3.fromRGB
local BLUE, GOLD, GREEN, GREY = C(70, 165, 255), C(255, 186, 40), C(50, 200, 80), C(112, 118, 140)
local DARK, WHITE = C(24, 26, 38), C(255, 255, 255)
local LEFT = Enum.TextXAlignment.Left
local TIERS = BattlePassConfig.TIERS
local SILVER = C(206, 212, 226) -- carrosserie des vignettes d'aileron
local WHAT = { paint = "Peinture", wheels = "Roues", spoiler = "Aileron" }
local HOW = "Attrape des voitures, tire à la corde, cours, finis tes quêtes, reviens chaque jour."

local BattlePassController = {}

local handle = Panel.create("BattlePass", "PASS DE COMBAT", "Pass", BLUE, Vector2.new(1180, 540), 1, "🎁")
local body = handle.body
local badge = Panel.badge(handle.button)

------------------------------------------------------------------ état
local function pass(): any
	return State.data and State.data.pass
end
local function season(): BattlePassConfig.Season
	local p = pass()
	return BattlePassConfig.season(if p then p.id else 1)
end
local function reached(): number
	local p = pass()
	return if p then BattlePassConfig.tierOf(p.xp) else 1
end

-- taken : déjà prise | ready : à prendre | premium : ligne premium pas achetée | locked : palier pas atteint
local function status(tier: number, line: string): string
	local p = pass()
	if not p then
		return "locked"
	elseif p[line][tostring(tier)] then
		return "taken"
	elseif line == "paid" and not p.premium then
		return "premium"
	end
	return if tier <= reached() then "ready" else "locked"
end

local function readyCount(): number
	local n = 0
	for tier = 1, reached() do
		for _, line in { "free", "paid" } do
			if status(tier, line) == "ready" then
				n += 1
			end
		end
	end
	return n
end

local function amountOf(reward: Shown): number
	local data = State.data or {}
	local forceMult = (player:GetAttribute("ForceMult") :: number?) or 1
	return reward.amount or BattlePassConfig.amount(reward :: any, data.income or 0, data.trainLevel or 1, forceMult)
end

------------------------------------------------------------------ dessin d'une récompense
local TILE_W, TILE_H = 120, 118

local function carView(parent: GuiObject, carId: string)
	local view: ViewportFrame = Ui.new("ViewportFrame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 70), BackgroundTransparency = 1, Ambient = C(190, 194, 206), LightColor = C(255, 250, 240), LightDirection = Vector3.new(-0.5, -1, -0.6), ZIndex = parent.ZIndex + 1, Parent = parent })
	local model = CarFactory.build(carId, false, false)
	local cf, size = model:GetBoundingBox()
	model:PivotTo(CFrame.Angles(0, math.rad(35), 0) * CFrame.new(-cf.Position) * model:GetPivot())
	model.Parent = view
	local camera: Camera = Ui.new("Camera", { FieldOfView = 24, Parent = view })
	local dist = size.Magnitude * 0.36 / math.tan(math.rad(12)) / 1.35
	camera.CFrame = CFrame.lookAt(Vector3.new(0, dist * 0.24, -dist), Vector3.zero)
	view.CurrentCamera = camera
end

local function icon(parent: GuiObject, image: string)
	Ui.icon(image, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(74, 74), ZIndex = parent.ZIndex + 1, Parent = parent })
end

-- Dessin de la récompense en haut de la case ; rend le texte du bas
local function picture(parent: GuiObject, reward: Shown): TextLabel
	local kind, id = reward.kind, reward.id or ""
	if kind == "money" then
		local minutes = reward.minutes or 15
		icon(parent, HudIcons.shop.cash[if minutes <= 5 then 1 elseif minutes <= 8 then 2 elseif minutes <= 10 then 3 else 4])
	elseif kind == "force" then
		icon(parent, HudIcons.strength)
	elseif kind == "tokens" then
		icon(parent, HudIcons.tokens)
	elseif kind == "super" then
		icon(parent, HudIcons.shop.lucky)
	elseif kind == "look" then
		local item = TuningConfig.byId[reward.what or "paint"][id]
		if item.kind == "paint" then
			TuneView.swatch(parent, item, 8, 62)
		else
			TuneView.thumb(parent, item, SILVER, UDim2.fromOffset(4, 2), UDim2.new(1, -8, 0, 74))
		end
	elseif kind == "pilot" then
		PilotView.setPortrait(PilotView.portrait(parent, UDim2.fromOffset(18, 6), UDim2.new(1, -36, 0, 68), parent.ZIndex + 1), id, true)
	elseif kind == "car" then
		carView(parent, id)
	end
	return Ui.heavy({ Name = "Label", Position = UDim2.fromOffset(3, 72), Size = UDim2.new(1, -6, 0, 45), Text = "", TextWrapped = true, ZIndex = parent.ZIndex + 2, Parent = parent }, 2)
end

local function shortText(reward: Shown): string
	local kind, id = reward.kind, reward.id or ""
	if kind == "money" then
		return Format.money(amountOf(reward))
	elseif kind == "force" then
		return "+" .. Format.number(amountOf(reward))
	elseif kind == "tokens" or kind == "super" then
		return "×" .. amountOf(reward)
	elseif kind == "look" then
		return TuningConfig.byId[reward.what or "paint"][id].name
	elseif kind == "pilot" then
		return PilotConfig.byId[id].name
	end
	return CarConfig.byId[id].name
end

local function minutesText(n: number, what: string): string
	return string.format("%d minutes %s", n, what)
end

-- Nom et explication, pour le bandeau du bas ; taken : déjà prise, la quantité d'aujourd'hui n'est pas celle reçue
local function describe(reward: Reward, taken: boolean): (string, string)
	local kind, id = reward.kind, reward.id or ""
	if kind == "money" then
		return if taken then "Argent" else Format.money(amountOf(reward)), minutesText(reward.minutes or 0, "de ton revenu")
	elseif kind == "force" then
		return if taken then "Force" else "+" .. Format.number(amountOf(reward)) .. " Force", minutesText(reward.minutes or 0, "de tir à la corde")
	elseif kind == "tokens" then
		return (if reward.n == 1 then "1 jeton" else tostring(reward.n) .. " jetons") .. " de relance", "Pour relancer la roulette quand la voiture ne te plaît pas"
	elseif kind == "super" then
		return (if reward.n == 1 then "1 lancer super chanceux" else tostring(reward.n) .. " lancers super chanceux"), string.format("Chance ×%d pour un lancer", EconomyConfig.PERKS.SUPER_LUCK)
	elseif kind == "look" then
		local item = TuningConfig.byId[reward.what or "paint"][id]
		return WHAT[item.kind] .. " « " .. item.name .. " »", "Se pose gratuitement à l'atelier, sur toutes tes voitures"
	elseif kind == "pilot" then
		local p = PilotConfig.byId[id]
		return "Pilote " .. p.name .. " (" .. RarityConfig.byId[p.rarity].name .. ")", PilotView.bonusText(p)
	end
	local rule = EconomyConfig.SPECIAL_CARS.pass
	return "Voiture " .. CarConfig.byId[id].name, string.format("Rapporte %s fois ta meilleure voiture et roule %d %% plus vite que ta meilleure zone", (tostring(rule.share):gsub("%.", ",")), math.floor(rule.speed * 100 + 0.5))
end

------------------------------------------------------------------ fenêtre
type Tile = { frame: TextButton, stroke: UIStroke, label: TextLabel, reward: Reward, tier: number, line: string, check: GuiObject, lock: GuiObject?, veil: Frame }
type View = {
	tier: TextLabel,
	points: TextLabel,
	fill: Frame,
	all: (string, Color3?) -> (),
	tiles: { Tile },
	badges: { { frame: Frame, stroke: UIStroke } },
	track: Frame,
	scroll: ScrollingFrame,
	title: TextLabel,
	detail: TextLabel,
	showcase: CarShowcase.Showcase,
}
local PITCH = 128
local FREE_Y, LINE_Y, PAID_Y = 0, 124, 160
local FREE_BACK, PAID_BACK = C(44, 58, 90), C(92, 68, 24)
local view: View? = nil
local builtSeason: { any } = {}
local picked: Tile? = nil
local refresh: () -> ()

local function info(tile: Tile?)
	local v = view
	if not v then
		return
	end
	picked = tile
	if not tile then
		v.title.Text = "Comment gagner des points ?"
		v.detail.Text = HOW
		return
	end
	local s = status(tile.tier, tile.line)
	local name, detail = describe(tile.reward, s == "taken")
	local p = pass()
	local where = if s == "taken"
		then "déjà récupéré"
		elseif s == "premium" then "ligne premium"
		elseif s == "ready" then "à prendre"
		else "encore " .. Ui.formatNumber(BattlePassConfig.NEED[tile.tier] - (if p then p.xp else 0)) .. " points"
	v.title.Text = string.format("Palier %d : %s  ·  %s", tile.tier, name, where)
	v.detail.Text = detail
end

local function touch(tile: Tile)
	if status(tile.tier, tile.line) == "ready" then
		Sfx.play("buy")
		Remotes.BattlePass:FireServer("claim", tile.tier, tile.line)
	else
		Sfx.play("click")
	end
	info(tile)
	refresh()
end

local function makeTile(parent: Instance, reward: Reward, tier: number, line: string): Tile
	local frame: TextButton = Ui.new("TextButton", {
		Name = line .. tier, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset((tier - 1) * PITCH + 4, if line == "free" then FREE_Y + 4 else PAID_Y),
		Size = UDim2.fromOffset(TILE_W, TILE_H), BackgroundColor3 = if line == "free" then FREE_BACK else PAID_BACK, BorderSizePixel = 0, ZIndex = 43, Parent = parent,
	}, { Ui.corner(10) })
	local stroke = Ui.stroke(C(12, 12, 18), 3)
	stroke.Parent = frame
	local label = picture(frame, reward)
	local veil: Frame = Ui.new("Frame", { Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(12, 14, 22), BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 46, Parent = frame }, { Ui.corner(10) })
	local check = Ui.icon(HudIcons.check, { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(66, 66), Visible = false, ZIndex = 47, Parent = frame })
	local lock = if line == "paid" then Ui.icon(HudIcons.lock, { Name = "Lock", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -4), Size = UDim2.fromOffset(36, 36), Visible = false, ZIndex = 47, Parent = frame }) else nil
	local tile: Tile = { frame = frame, stroke = stroke, label = label, reward = reward, tier = tier, line = line, check = check, lock = lock, veil = veil }
	frame.Activated:Connect(function()
		touch(tile)
	end)
	return tile
end

local function build()
	local s = season()
	for _, c in builtSeason do
		c:Destroy()
	end
	table.clear(builtSeason)
	picked = nil
	local function keep(o: any): any
		table.insert(builtSeason, o)
		return o
	end

	-- en haut : palier, points, boutons
	local top: Frame = keep(Ui.new("Frame", { Name = "Top", Size = UDim2.new(1, 0, 0, 80), BackgroundTransparency = 1, ZIndex = 42, Parent = body }))
	local plate: Frame = Ui.new("Frame", { Size = UDim2.fromOffset(108, 78), ZIndex = 42, Parent = top })
	Ui.brick(plate, s.color, 5, 10)
	Ui.heavy({ Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 24), Text = "PALIER", ZIndex = 44, Parent = plate }, 2)
	local tierLabel = Ui.heavy({ Position = UDim2.fromOffset(4, 25), Size = UDim2.new(1, -8, 0, 46), Text = "1", ZIndex = 44, Parent = plate }, 3)
	local points = Ui.heavy({ Position = UDim2.fromOffset(124, 4), Size = UDim2.fromOffset(440, 28), Text = "", TextXAlignment = LEFT, ZIndex = 43, Parent = top }, 2.5)
	local bar: Frame = Ui.new("Frame", { Position = UDim2.fromOffset(124, 40), Size = UDim2.fromOffset(440, 30), BackgroundColor3 = DARK, BorderSizePixel = 0, ZIndex = 42, Parent = top }, { Ui.corner(10), Ui.stroke(C(12, 12, 18), 3) })
	local fill: Frame = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = s.color, BorderSizePixel = 0, ZIndex = 43, Parent = bar }, { Ui.corner(10) })
	Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, C(190, 200, 225)), Parent = fill })
	local _, all = Ui.brickButton({ Name = "ClaimAll", Position = UDim2.fromOffset(582, 2), Size = UDim2.fromOffset(276, 74), ZIndex = 43, Parent = top }, GREEN, function()
		if readyCount() > 0 then
			Sfx.play("buy")
			Remotes.BattlePass:FireServer("claim", 0, "all")
		else
			Sfx.play("fail")
		end
	end)
	RobuxController.buyButton(top, RobuxConfig.byKey.season, 872, 2, 276, 74, "PREMIUM  ")

	-- à gauche : le nom des deux lignes
	for _, row in { { y = FREE_Y + 4, text = "GRATUIT", color = s.color, icon = HudIcons.tiles.BattlePassButton }, { y = PAID_Y, text = "PREMIUM", color = GOLD, icon = HudIcons.shop.vip } } do
		local f: Frame = keep(Ui.new("Frame", { Position = UDim2.fromOffset(0, 88 + row.y), Size = UDim2.fromOffset(108, TILE_H), ZIndex = 42, Parent = body }))
		Ui.brick(f, row.color, 5, 10)
		Ui.icon(row.icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(74, 74), ZIndex = 44, Parent = f })
		Ui.heavy({ Position = UDim2.fromOffset(4, 80), Size = UDim2.new(1, -8, 0, 26), Text = row.text, ZIndex = 44, Parent = f }, 2.5)
	end

	-- au milieu : les paliers
	local scroll: ScrollingFrame = keep(Ui.new("ScrollingFrame", { Name = "Track", Position = UDim2.fromOffset(116, 88), Size = UDim2.fromOffset(792, 296), CanvasSize = UDim2.fromOffset(TIERS * PITCH, 0), ScrollingDirection = Enum.ScrollingDirection.X, ElasticBehavior = Enum.ElasticBehavior.Never, ScrollBarThickness = 10, ScrollBarImageColor3 = s.color, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 42, Parent = body }))
	Ui.new("Frame", { Position = UDim2.fromOffset(PITCH / 2, LINE_Y + 14), Size = UDim2.fromOffset((TIERS - 1) * PITCH, 8), BackgroundColor3 = DARK, BorderSizePixel = 0, ZIndex = 42, Parent = scroll }, { Ui.corner(4) })
	local track: Frame = Ui.new("Frame", { Position = UDim2.fromOffset(PITCH / 2, LINE_Y + 14), Size = UDim2.fromOffset(0, 8), BackgroundColor3 = s.color, BorderSizePixel = 0, ZIndex = 43, Parent = scroll }, { Ui.corner(4) })
	local tiles: { Tile } = {}
	local badges = {}
	for tier = 1, TIERS do
		table.insert(tiles, makeTile(scroll, s.free[tier], tier, "free"))
		table.insert(tiles, makeTile(scroll, s.paid[tier], tier, "paid"))
		local f: Frame = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset((tier - 0.5) * PITCH, LINE_Y + 2), Size = UDim2.fromOffset(46, 32), BackgroundColor3 = GREY, BorderSizePixel = 0, ZIndex = 44, Parent = scroll }, { Ui.corner(9) })
		local stroke = Ui.stroke(C(12, 12, 18), 3)
		stroke.Parent = f
		Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 0, 26), Text = tostring(tier), ZIndex = 45, Parent = f }, 2.5)
		badges[tier] = { frame = f, stroke = stroke }
	end

	-- à droite : la dernière récompense premium
	local last = tiles[#tiles]
	local prize: TextButton = keep(Ui.new("TextButton", { Name = "Prize", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(916, 92), Size = UDim2.fromOffset(232, 278), ZIndex = 42, Parent = body }))
	Ui.brick(prize, GOLD, 6, 12)
	local prizeView: ViewportFrame = Ui.new("ViewportFrame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(212, 168), LightColor = C(255, 250, 240), ZIndex = 45, Parent = prize }, { Ui.corner(10) })
	local showcase = CarShowcase.new(prizeView)
	if last.reward.kind == "car" then
		showcase:show(last.reward.id)
		showcase.gradient.Color = ColorSequence.new(C(214, 238, 255), s.color)
		prizeView.Ambient = C(206, 210, 224)
	end
	Ui.heavy({ Position = UDim2.fromOffset(8, 184), Size = UDim2.new(1, -16, 0, 36), Text = Format.upper(shortText(last.reward)), ZIndex = 45, Parent = prize }, 3)
	Ui.heavy({ Position = UDim2.fromOffset(8, 226), Size = UDim2.new(1, -16, 0, 28), Text = "PALIER " .. TIERS, ZIndex = 45, Parent = prize }, 2.5)

	-- en bas : l'explication
	local strip: Frame = keep(Ui.new("Frame", { Name = "Info", Position = UDim2.fromOffset(0, 390), Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = DARK, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 42, Parent = body }, { Ui.corner(10) }))
	local title = Ui.heavy({ Position = UDim2.fromOffset(16, 5), Size = UDim2.new(1, -32, 0, 32), Text = "", TextXAlignment = LEFT, TextColor3 = C(255, 232, 120), ZIndex = 43, Parent = strip }, 2.5)
	local detail = Ui.heavy({ Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -32, 0, 26), Text = "", TextXAlignment = LEFT, ZIndex = 43, Parent = strip }, 2)

	view = { tier = tierLabel, points = points, fill = fill, all = all, tiles = tiles, badges = badges, track = track, scroll = scroll, title = title, detail = detail, showcase = showcase }
	prize.Activated:Connect(function()
		scroll.CanvasPosition = Vector2.new(scroll.AbsoluteCanvasSize.X, 0) -- tout au bout
		touch(last)
	end)
	info(nil)
end

local ready: { Tile } = {}
refresh = function()
	local n = readyCount()
	badge.Visible = n > 0
	local v, p = view, pass()
	if not v or not p or not handle.isOpen() then
		return
	end
	local now = reached()
	local need, from = BattlePassConfig.NEED[now + 1], BattlePassConfig.NEED[now]
	local part = if need then (p.xp - from) / (need - from) else 1
	v.tier.Text = tostring(now)
	v.points.Text = if need then string.format("%s / %s points pour le palier %d", Ui.formatNumber(p.xp - from), Ui.formatNumber(need - from), now + 1) else "Pass terminé, bravo !"
	v.fill.Size = UDim2.fromScale(math.max(part, 0.04), 1)
	v.track.Size = UDim2.fromOffset(math.min((now - 1 + part) * PITCH, (TIERS - 1) * PITCH), 8)
	v.all(if n > 0 then string.format("RÉCUPÉRER (%d)", n) else "RIEN À RÉCUPÉRER", if n > 0 then GREEN else GREY)
	for tier, b in v.badges do
		b.frame.BackgroundColor3 = if tier <= now then season().color else GREY
		b.stroke.Color = if tier == now then WHITE else C(12, 12, 18)
	end
	table.clear(ready)
	for _, tile in v.tiles do
		local s = status(tile.tier, tile.line)
		tile.label.Text = if s == "taken" and tile.reward.minutes then "" else shortText(tile.reward)
		tile.check.Visible = s == "taken"
		tile.veil.Visible = s == "taken"
		if tile.lock then
			tile.lock.Visible = s == "premium"
		end
		local base = if tile.line == "free" then FREE_BACK else PAID_BACK
		tile.frame.BackgroundColor3 = if s == "ready" then base:Lerp(if tile.line == "free" then season().color else GOLD, 0.65) else base
		if s == "ready" then
			table.insert(ready, tile)
		else
			tile.stroke.Color = if tile == picked then WHITE else C(12, 12, 18)
			tile.stroke.Thickness = 3
		end
	end
	if picked then
		info(picked)
	end
	RobuxController.sync()
end

local function timeLeft(): string
	local p = pass()
	local left = if p then math.max(0, p.endsAt - Workspace:GetServerTimeNow()) else 0
	return if left >= 2 * 86400 then string.format("encore %d jours", left // 86400) else string.format("encore %d h %02d", left // 3600, left % 3600 // 60)
end

------------------------------------------------------------------ récompenses reçues
local over: TextButton = Ui.new("TextButton", { Name = "Claimed", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = DARK, BackgroundTransparency = 0.04, BorderSizePixel = 0, Visible = false, ZIndex = 60, Parent = body }, { Ui.corner(12) })
Ui.heavy({ Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 46), Text = "RÉCUPÉRÉ !", TextColor3 = C(255, 226, 90), ZIndex = 61, Parent = over }, 3.5)
local overGrid: Frame = Ui.new("Frame", { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 366), BackgroundTransparency = 1, ZIndex = 61, Parent = over })
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(118, TILE_H), CellPadding = UDim2.fromOffset(8, 6), FillDirectionMaxCells = 9, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = overGrid })
local overNote = Ui.heavy({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -6), Size = UDim2.new(1, -20, 0, 26), Text = "", ZIndex = 61, Parent = over }, 2)
local overToken = 0
local function closeOver()
	overToken += 1
	over.Visible = false
end

-- Fait défiler les paliers jusqu'à celui du joueur. CanvasPosition se compte en pixels de l'écran : elle dépend de la
-- taille de la fenêtre (petite sur téléphone), qui grandit encore pendant l'ouverture.
local function goToTier(smooth: boolean)
	local v = view
	if not v then
		return
	end
	local function at(): Vector2
		return Vector2.new(math.max(0, (reached() - 2) / TIERS * v.scroll.AbsoluteCanvasSize.X), 0)
	end
	if smooth then
		TweenService:Create(v.scroll, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CanvasPosition = at() }):Play()
		return
	end
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < 0.3 do
			v.scroll.CanvasPosition = at()
			RunService.PreRender:Wait()
		end
	end)
end
over.Activated:Connect(function()
	closeOver()
	if readyCount() == 0 then
		goToTier(true)
	end
end)

-- Additionne l'argent, la Force, les jetons et les lancers ; une pièce déjà possédée est devenue de la Force
local function merge(list: { any }): { Shown }
	local sums: { [string]: Shown } = {}
	local out: { Shown } = {}
	for _, given in list do
		local kind = if given.double then "force" else given.kind
		if kind == "look" or kind == "pilot" or kind == "car" then
			table.insert(out, { kind = kind, id = given.id, what = given.what })
			continue
		end
		local sum = sums[kind]
		if not sum then
			sum = { kind = kind, amount = 0 }
			sums[kind] = sum
			table.insert(out, sum)
		end
		sum.amount = (sum.amount :: number) + (given.amount or 0)
	end
	return out
end

local function showClaimed(list: { any })
	local shown = merge(list)
	local looks, doubles = false, false
	for _, given in list do
		looks = looks or (given.kind == "look" and not given.double)
		doubles = doubles or given.double == true
		if given.kind == "car" and not given.double then
			UI.notify(CarConfig.byId[given.id].name .. " rejoint ta collection !", GOLD)
		end
	end
	if not handle.isOpen() then -- récompenses oubliées d'une saison finie
		local names = {}
		for _, reward in shown do
			table.insert(names, shortText(reward) .. (if reward.kind == "force" then " Force" elseif reward.kind == "tokens" then " jetons" elseif reward.kind == "super" then " lancers super chanceux" else ""))
		end
		UI.notify("Pass de combat : " .. table.concat(names, ", "), GOLD)
		return
	end
	overToken += 1
	local token = overToken
	for _, given in list do
		if given.kind == "pilot" then -- le pilote se montre d'abord (GachaController), puis tout le reste
			task.wait(0.4)
			while GachaController.isOpen() do
				task.wait(0.1)
			end
			break
		end
	end
	if overToken ~= token then
		return
	end
	for _, c in overGrid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	overNote.Text = if looks then "Peintures, roues et ailerons se posent à l'atelier, sur la colline." elseif doubles then "Ce que tu avais déjà est devenu de la Force." else "Touche l'écran pour continuer"
	over.Visible = true
	for i, reward in shown do
		local cell: Frame = Ui.new("Frame", { LayoutOrder = i, BackgroundTransparency = 1, ZIndex = 61, Parent = overGrid })
		local f: Frame = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(52, 62, 92), BorderSizePixel = 0, ZIndex = 62, Parent = cell }, { Ui.corner(10), Ui.stroke(GOLD, 3) })
		picture(f, reward).Text = shortText(reward)
		local scale: UIScale = Ui.new("UIScale", { Scale = 0.2, Parent = f })
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if i <= 6 then
			Sfx.play("pull", 1 + i * 0.08)
		end
		task.wait(0.05)
		if overToken ~= token then
			return
		end
	end
	task.wait(if #shown == 1 then 1.6 else 4)
	if overToken == token then
		closeOver()
		if readyCount() == 0 then
			goToTier(true)
		end
	end
end

------------------------------------------------------------------ ouverture
handle.onOpen = function()
	closeOver()
	if not view then
		build()
	end
	info(nil)
	refresh()
	goToTier(false)
	handle.subtitle.Text = "Saison " .. season().name .. " · " .. timeLeft()
end

function BattlePassController.open()
	handle.setOpen(true)
end
RobuxController.openPass = BattlePassController.open
AtelierController.openPass = BattlePassController.open

local seen = 0
State.observe(function(data)
	local p = data.pass
	if p and p.id ~= seen then
		seen = p.id
		view = nil -- autre saison : on redessine à la prochaine ouverture
		if handle.isOpen() then
			handle.onOpen()
		end
	end
	refresh()
end)

Remotes.BattlePass.OnClientEvent:Connect(function(action: string, value: any)
	if action == "tier" then
		UI.notify(string.format("Palier %d du pass de combat atteint !", value), season().color)
	elseif action == "claimed" and type(value) == "table" then
		showClaimed(value)
	elseif action == "season" then
		UI.notify("Nouvelle saison du pass de combat : " .. BattlePassConfig.season(value).name .. " !", GOLD)
	end
end)

local clock = 0
RunService.RenderStepped:Connect(function(dt)
	local v = view
	if not v or not handle.isOpen() then
		return
	end
	v.showcase:step(dt)
	local glow = 0.5 + 0.5 * math.sin(os.clock() * 6)
	for _, tile in ready do -- à prendre : le contour brille
		tile.stroke.Color = C(255, 206, 60):Lerp(WHITE, glow)
		tile.stroke.Thickness = 4
	end
	clock += dt
	if clock > 1 then
		clock = 0
		handle.subtitle.Text = "Saison " .. season().name .. " · " .. timeLeft()
	end
end)

return BattlePassController
