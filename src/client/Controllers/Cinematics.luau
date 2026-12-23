--!strict
-- Mise en scène « cinéma » du lancer et de la capture (phase 2, d'après les 2 vidéos de référence de
-- léo, adaptées au thème des voitures). Purement visuel ; tout est calé sur l'heure du serveur.
--
--   throwCard   pendant l'élan : le multiplicateur de chance défile comme une machine à sous puis
--               s'arrête sur le palier du joueur. La carte plein écran « LANCER NITRO » des paliers
--               hauts est désactivée (THROW_CARD).
--   impactFrame au départ du crochet : 2 images de contraste extrême avec des traits noirs, flash,
--               coup de champ de vision.
--   setSpeed    pendant le vol : lignes de vitesse sur les bords de l'écran (intensité 0..1).
--   zoneBanner  entrée dans une nouvelle zone : bannière qui traverse l'écran.
--   radarRing   à l'atterrissage (vu par tous) : anneau de néon qui s'élargit au sol.
--   reveal      pendant le suspense de la capture : compteur « 1 en N » qui grimpe à chaque onde radar,
--               nom de la voiture dévoilé lettre par lettre, bandes noires et viseur sur la silhouette
--               (Rare+), bords de l'écran à la couleur de la rareté (Épique+), confettis à damier
--               (Légendaire+), étiquette NOUVEAU !. L'intensité grandit avec la rareté.
-- Utilisé par HookController.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local GameConfig = require(Shared.Config.GameConfig)
local RarityConfig = require(Shared.Config.RarityConfig)

local Ui = require(script.Parent.Ui)
local CameraController = require(script.Parent.CameraController)

local Cinematics = {}

local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local RAINBOW = { C(255, 70, 70), C(255, 170, 40), C(255, 240, 60), C(70, 230, 110), C(60, 170, 255), C(170, 90, 255) }

-- Carte plein écran « LANCER NITRO / SUPERSONIQUE / HYPERDRIVE » pendant l'élan : retirée à la demande
-- de léo (16/12/2026), elle cachait le lancer. Le multiplicateur de chance en haut de l'écran reste.
local THROW_CARD = false

-- Noms des lancers selon le palier de la jauge (0..20)
local RANKS = {
	{ min = 0, name = "LANCER", color = C(225, 230, 240), card = false },
	{ min = 5, name = "LANCER TURBO", color = C(70, 205, 255), card = false },
	{ min = 10, name = "LANCER NITRO", color = C(175, 95, 255), card = true },
	{ min = 15, name = "LANCER SUPERSONIQUE", color = C(255, 165, 40), card = true },
	{ min = 20, name = "LANCER HYPERDRIVE", color = C(255, 60, 95), card = true },
}

-- Cri de la rareté au moment de la révélation
local SHOUT = { "PAS MAL", "SYMPA !", "BELLE PRISE !", "ÉPIQUE !", "LÉGENDAIRE !!", "MYTHIQUE !!!", "INCROYABLE !!!", "IMPOSSIBLE !!!" }

-- Sons sous licence Roblox (Pro Sound Effects, APM Music) ou intégrés au moteur, voir assets/LICENSES.md
local SND = {
	tick = { id = "rbxasset://sounds/clickfast.wav", volume = 0.35 },
	ping = { id = "rbxassetid://9117060347", volume = 0.3, len = 0.5 }, -- bip radar
	slam = { id = "rbxassetid://9116329674", volume = 0.55, len = 1.2 }, -- impact grave
	zip = { id = "rbxassetid://9125648149", volume = 0.5, len = 1.2 }, -- sifflement qui accélère
	hit = { id = "rbxassetid://9043338036", volume = 0.45, len = 1.5 }, -- gros impact (APM)
	whoosh = { id = "rbxasset://sounds/swoosh.wav", volume = 0.45 },
	letter = { id = "rbxassetid://9126073001", volume = 0.1, len = 0.6 }, -- tintement
}

local function play(name: string, pitch: number?, volume: number?)
	local cue = (SND :: any)[name]
	if not cue then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = cue.id
	s.Volume = volume or cue.volume
	s.PlaybackSpeed = pitch or 1
	s.Parent = SoundService
	s:Play()
	local len = cue.len or 2
	task.delay(len, function()
		if s.Parent then
			TweenService:Create(s, TweenInfo.new(0.2), { Volume = 0 }):Play()
		end
	end)
	task.delay(len + 0.3, function()
		s:Destroy()
	end)
end

local function tween(i: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function fmtLuck(x: number): string
	return (string.format("×%.1f", x):gsub("%.", ","))
end

local function fmtInt(n: number): string
	local s = tostring(math.max(1, math.floor(n + 0.5))):reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (s:gsub("^ ", ""))
end

local function rankOf(tier: number)
	local r = RANKS[1]
	for _, rank in RANKS do
		if tier >= rank.min then
			r = rank
		end
	end
	return r
end
Cinematics.rankOf = rankOf

------------------------------------------------------------------ calques à l'écran
local gui = Instance.new("ScreenGui")
gui.Name = "CinematicGui"
gui.ScreenInsets = Enum.ScreenInsets.None -- encoches comprises : les bandes noires vont jusqu'au bord sur téléphone
gui.ResetOnSpawn = false
gui.DisplayOrder = 55
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Taille de l'écran entier (sur téléphone, l'image de la caméra s'arrête aux encoches)
local function viewport(): Vector2
	return gui.AbsoluteSize
end

local function layer(name: string, z: number): Frame
	return Ui.new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z, Parent = gui })
end

local speedLayer = layer("SpeedLines", 1)
local vignetteLayer = layer("Vignette", 2)
local revealLayer = layer("Reveal", 3)
local bannerLayer = layer("Banner", 4)
local barsLayer = layer("Bars", 5)
local throwLayer = layer("Throw", 6)
local impactLayer = layer("Impact", 7)

-- Bandes noires du mode cinéma
local barTop = Ui.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = BLACK, BorderSizePixel = 0, Parent = barsLayer })
local barBottom = Ui.new("Frame", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = BLACK, BorderSizePixel = 0, Parent = barsLayer })
function Cinematics.bars(on: boolean)
	tween(barTop, 0.35, { AnchorPoint = Vector2.new(0, if on then 0 else 1) })
	tween(barBottom, 0.35, { AnchorPoint = Vector2.new(0, if on then 1 else 0) })
end

------------------------------------------------------------------ 1. carte de lancer (pendant l'élan)
local throwToken = 0

local function checkerStrip(parent: Instance, position: UDim2, rotation: number)
	local strip = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromScale(1.4, 0.075), Rotation = rotation, BackgroundColor3 = BLACK, BorderSizePixel = 0, ClipsDescendants = true, Parent = parent })
	local cols = 44
	Ui.new("UIGridLayout", { CellSize = UDim2.fromScale(1 / cols, 0.5), CellPadding = UDim2.fromOffset(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = strip })
	for i = 0, cols * 2 - 1 do
		local row, col = i // cols, i % cols
		Ui.new("Frame", { LayoutOrder = i, BackgroundColor3 = if (row + col) % 2 == 0 then WHITE else BLACK, BorderSizePixel = 0, Parent = strip })
	end
	return strip
end

-- tier : palier de la jauge (0..20), luck : multiplicateur, startedAt/duration : l'élan (heure serveur)
function Cinematics.throwCard(tier: number, luck: number, startedAt: number, duration: number)
	throwToken += 1
	local token = throwToken
	throwLayer:ClearAllChildren()
	local rank = rankOf(tier)
	local group = Ui.new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = throwLayer }) :: CanvasGroup
	local scale = Ui.new("UIScale", { Parent = group }) :: UIScale

	-- Carte plein écran (paliers NITRO et plus)
	local card: Frame? = nil
	local title: TextLabel? = nil
	local luckLabel: TextLabel? = nil
	local rays: Frame? = nil
	if THROW_CARD and rank.card then
		local c = Ui.new("Frame", { Name = "Card", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.tint(rank.color, 0.22), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = group }) :: Frame
		card = c
		local r = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = c }) :: Frame
		rays = r
		for i = 1, 12 do
			local bar = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(2.4, 0, 0.1, 0), Rotation = i * 15, BackgroundColor3 = if i % 2 == 0 then rank.color else Ui.tint(rank.color, 1.45), BorderSizePixel = 0, Parent = r })
			Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.42, 0.85), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(0.58, 0.85), NumberSequenceKeypoint.new(1, 0.2) }), Parent = bar })
		end
		-- halo au centre
		local halo = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, Parent = c }, { Ui.corner(9999) })
		Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }), Parent = halo })
		checkerStrip(c, UDim2.fromScale(0.5, 0.1), -6)
		checkerStrip(c, UDim2.fromScale(0.5, 0.9), -6)
		title = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.13), Text = "", TextColor3 = WHITE, Parent = c }, 4)
		Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Ui.tint(rank.color, 1.35)), Parent = title })
		luckLabel = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.65), Size = UDim2.fromScale(0.5, 0.07), Text = "", TextColor3 = C(120, 255, 150), Parent = c }, 3)
		c.Visible = false
	end

	-- Machine à sous du multiplicateur
	local slot = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.42, 0.14), Text = "", Parent = group }, 4)
	local slotScale = Ui.new("UIScale", { Parent = slot }) :: UIScale
	local sub = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.39), Size = UDim2.fromScale(0.3, 0.045), Text = "", Parent = group }, 2)

	local SLOT_END = 0.5
	local CARD_AT = 0.56
	local OUT_AT = math.max(CARD_AT + 0.5, duration - 0.2)
	local nextRoll, rolls, landed, cardShown, typed, out = 0, 0, false, false, 0, false
	local random = Random.new()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if token ~= throwToken then
			conn:Disconnect()
			return
		end
		local t = serverNow() - startedAt
		if t < SLOT_END then
			if t >= nextRoll then
				rolls += 1
				local fake = random:NextInteger(0, GameConfig.LUCK_GAUGE.TIERS)
				slot.Text = fmtLuck(GameConfig.gaugeLuck(fake))
				slot.TextColor3 = rankOf(fake).color
				slot.Rotation = random:NextNumber(-8, 8)
				slotScale.Scale = 1.25
				tween(slotScale, 0.08, { Scale = 1 })
				play("tick", 0.9 + rolls * 0.06)
				nextRoll = t + 0.045 + rolls * 0.012
			end
		elseif not landed then
			landed = true
			slot.Text = fmtLuck(luck)
			slot.TextColor3 = rank.color
			slot.Rotation = 0
			sub.Text = string.format("%s · palier %d/%d", rank.name, tier, GameConfig.LUCK_GAUGE.TIERS)
			sub.TextColor3 = rank.color
			slotScale.Scale = 1.7
			tween(slotScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			play("ping", 1.4, 0.4)
		end
		if card and t >= CARD_AT and not cardShown then
			cardShown = true
			card.Visible = true
			card.BackgroundTransparency = 0.05
			scale.Scale = 1.18
			tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			slot.Position = UDim2.fromScale(0.5, 0.28)
			sub.Visible = false
			play("slam", 1, 0.6)
		end
		if cardShown and title and luckLabel and rays then
			-- titre tapé lettre par lettre, chance qui compte, rayons qui tournent
			local n = math.clamp(math.floor((t - CARD_AT - 0.05) / 0.035), 0, #rank.name)
			if n ~= typed then
				typed = n
				title.Text = string.sub(rank.name, 1, n)
			end
			local k = math.clamp((t - CARD_AT - 0.1) / 0.45, 0, 1)
			luckLabel.Text = "🏁 CHANCE " .. fmtLuck(1 + (luck - 1) * (1 - (1 - k) ^ 3))
			rays.Rotation = t * 18
			if rank.min >= 20 then
				title.TextColor3 = RAINBOW[(math.floor(t * 12) % #RAINBOW) + 1]
			end
		end
		if t >= OUT_AT and not out then
			out = true
			-- sortie : la carte « traverse » l'écran (zoom avant + fondu)
			tween(scale, 0.2, { Scale = 1.7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tween(group, 0.2, { GroupTransparency = 1 })
		end
		if t >= OUT_AT + 0.25 then
			conn:Disconnect()
			if token == throwToken then
				throwLayer:ClearAllChildren()
			end
		end
	end)
end

function Cinematics.cancelThrow()
	throwToken += 1
	throwLayer:ClearAllChildren()
end

------------------------------------------------------------------ 2. image d'impact au départ
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "CinematicImpact"
grade.Enabled = false
grade.Parent = Lighting
local impactToken = 0

-- strength 0..1 (palier du lancer), color : couleur du lancer
function Cinematics.impactFrame(color: Color3, strength: number)
	impactToken += 1
	local token = impactToken
	impactLayer:ClearAllChildren()
	local size = viewport()
	local center = size / 2
	local random = Random.new()
	-- traits déchirés depuis les bords (noirs, quelques blancs)
	local count = 10 + math.floor(strength * 10)
	for i = 1, count do
		local a = random:NextNumber(0, math.pi * 2)
		local dir = Vector2.new(math.cos(a), math.sin(a))
		local far = size.Magnitude * 0.55
		local len = far * random:NextNumber(0.35, 0.7)
		local mid = center + dir * (far - len / 2)
		Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(mid.X, mid.Y), Size = UDim2.fromOffset(len, random:NextNumber(4, 16) * size.Y / 1080), Rotation = math.deg(a), BackgroundColor3 = if i % 4 == 0 then WHITE else BLACK, BorderSizePixel = 0, Parent = impactLayer }, {
			Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(1, 0) }) }),
		})
	end
	local flash = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 0, Parent = impactLayer })
	-- image 1 : noir et blanc très contrasté ; image 2 : teinte du lancer
	grade.Enabled = true
	grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = 1.4, -1, 0.08, WHITE
	task.delay(0.07, function()
		if token ~= impactToken then
			return
		end
		grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = 0.8, 0.6, -0.05, color:Lerp(WHITE, 0.35)
	end)
	task.delay(0.14, function()
		if token ~= impactToken then
			return
		end
		impactLayer:ClearAllChildren()
		local f = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = impactLayer })
		tween(f, 0.35, { BackgroundTransparency = 1 })
		tween(grade, 0.35, { Contrast = 0, Saturation = 0, Brightness = 0, TintColor = WHITE })
	end)
	task.delay(0.6, function()
		if token == impactToken then
			grade.Enabled = false
			impactLayer:ClearAllChildren()
		end
	end)
	local _ = flash
	play("zip", 1, 0.5)
	if strength >= 0.5 then
		play("hit", 1, 0.25 + strength * 0.25)
	end
	CameraController.kickBy(10 + 16 * strength, 0.8)
	CameraController.shake(0.4 + strength * 0.6)
end

------------------------------------------------------------------ 3. lignes de vitesse pendant le vol
type Line = { frame: Frame, next: number }
local lines: { Line } = {}
for i = 1, 40 do
	local f = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = speedLayer }, {
		Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }),
	})
	lines[i] = { frame = f, next = 0 }
end
local speed = 0
local speedColor = WHITE
local lineRandom = Random.new()

function Cinematics.setSpeed(k: number, color: Color3?)
	speed = math.clamp(k, 0, 1)
	speedColor = color or WHITE
	speedLayer.Visible = speed > 0.01
end

RunService.RenderStepped:Connect(function()
	if speed <= 0.01 then
		return
	end
	local now = os.clock()
	local size = viewport()
	local center = size / 2
	local half = size.Magnitude / 2
	for _, line in lines do
		if now >= line.next then
			local a = lineRandom:NextNumber(0, math.pi * 2)
			local dir = Vector2.new(math.cos(a), math.sin(a))
			local r0 = half * lineRandom:NextNumber(0.4, 0.62) * (1.15 - speed * 0.25)
			local len = half * lineRandom:NextNumber(0.25, 0.55) * (0.6 + speed * 0.6)
			local mid = center + dir * (r0 + len / 2)
			local f = line.frame
			f.Position = UDim2.fromOffset(mid.X, mid.Y)
			f.Size = UDim2.fromOffset(len, lineRandom:NextNumber(1.5, 4.5) * size.Y / 1080)
			f.Rotation = math.deg(a)
			f.BackgroundColor3 = if lineRandom:NextNumber() < 0.25 then speedColor else WHITE
			f.BackgroundTransparency = 1 - speed * lineRandom:NextNumber(0.35, 0.85)
			line.next = now + lineRandom:NextNumber(0.05, 0.12)
		end
	end
end)

------------------------------------------------------------------ 4. bannière de zone
local bannerToken = 0
local BANNER_Y = 0.3 -- (+ 62 px) : sous la distance et le nom de zone affichés pendant le vol
function Cinematics.zoneBanner(index: number, name: string, color: Color3)
	bannerToken += 1
	local token = bannerToken
	bannerLayer:ClearAllChildren()
	local b = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(-0.5, 0, BANNER_Y, 62), Size = UDim2.fromScale(0.56, 0.1), Rotation = -4, BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.1, BorderSizePixel = 0, Parent = bannerLayer }, { Ui.stroke(color, 3) })
	Ui.new("Frame", { Size = UDim2.fromScale(0.03, 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = b })
	Ui.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.03, 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = b })
	Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.5, 0.3), Text = "ZONE " .. index, TextColor3 = color, Parent = b }, 2)
	Ui.heavy({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.94), Size = UDim2.fromScale(0.9, 0.56), Text = Format.upper(name), Parent = b }, 3)
	tween(b, 0.35, { Position = UDim2.new(0.5, 0, BANNER_Y, 62) }, Enum.EasingStyle.Back)
	play("whoosh", 1.2)
	task.delay(1.25, function()
		if token == bannerToken then
			tween(b, 0.3, { Position = UDim2.new(1.5, 0, BANNER_Y, 62) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	task.delay(1.6, function()
		if token == bannerToken then
			bannerLayer:ClearAllChildren()
		end
	end)
end

------------------------------------------------------------------ 5. radar à l'atterrissage (monde, vu par tous)
-- Instants des ondes pendant le suspense : 3 + rang de rareté, de plus en plus serrées.
function Cinematics.pulseTimes(level: number, suspense: number): { number }
	local n = 3 + level
	local out = {}
	for k = 1, n do
		out[k] = suspense * 0.85 * (k / n) ^ 0.75 - 0.15
	end
	return out
end

-- Anneau de néon posé au sol, qui s'élargit et s'efface (SurfaceGui : un vrai cercle, épaisseur constante)
function Cinematics.radarRing(parent: Instance, at: Vector3, color: Color3, radius: number): BasePart
	local p = Instance.new("Part")
	p.Name = "RadarRing"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(4, 0.1, 4)
	p.CFrame = CFrame.new(at + Vector3.new(0, 0.35, 0))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 8
	sg.LightInfluence = 0
	sg.Brightness = 4
	sg.AlwaysOnTop = false
	sg.Parent = p
	local ring = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = sg }, { Ui.corner(9999) })
	local stroke = Ui.stroke(color, 6)
	stroke.Parent = ring
	local inner = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94), BackgroundColor3 = color, BackgroundTransparency = 0.88, Parent = ring }, { Ui.corner(9999) })
	p.Parent = parent
	tween(p, 1.1, { Size = Vector3.new(radius * 2, 0.1, radius * 2) }, Enum.EasingStyle.Quart)
	tween(stroke, 1.1, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(inner, 0.6, { BackgroundTransparency = 1 })
	task.delay(1.2, function()
		p:Destroy()
	end)
	return p
end

------------------------------------------------------------------ 6. révélation cinéma (lanceur)
local revealToken = 0

type Confetto = { f: GuiObject, x: number, y: number, vx: number, vy: number, spin: number }

-- opts : result (carte du serveur), startedAt, suspense, focus() -> position de la silhouette
function Cinematics.reveal(opts: { result: any, startedAt: number, suspense: number, focus: () -> Vector3 }): () -> ()
	revealToken += 1
	local token = revealToken
	revealLayer:ClearAllChildren()
	vignetteLayer:ClearAllChildren()
	local result = opts.result
	local rarity = RarityConfig.byId[result.rarity] or RarityConfig.list[1]
	local level = rarity.index
	local suspense = opts.suspense
	local startedAt = opts.startedAt
	local chanceN = if result.chance and result.chance > 0 then 1 / result.chance else 1

	local group = Ui.new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = revealLayer }) :: CanvasGroup
	if level >= 3 then
		Cinematics.bars(true)
	end

	-- Viseur sur la silhouette (Rare+)
	local reticle: Frame? = nil
	if level >= 3 then
		local r = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(400, 400), BackgroundTransparency = 1, Parent = group }, { Ui.corner(9999) }) :: Frame
		Ui.stroke(rarity.color, 3).Parent = r
		local inner = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), BackgroundTransparency = 1, Parent = r }, { Ui.corner(9999) })
		local s2 = Ui.stroke(WHITE, 2)
		s2.Transparency = 0.4
		s2.Parent = inner
		for i = 0, 3 do
			local a = i * math.pi / 2
			Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * 0.5, 0.5 + math.sin(a) * 0.5), Size = UDim2.fromScale(if i % 2 == 0 then 0.14 else 0.02, if i % 2 == 0 then 0.02 else 0.14), BackgroundColor3 = rarity.color, BorderSizePixel = 0, Parent = r })
		end
		reticle = r
	end

	-- Bords de l'écran à la couleur de la rareté (Épique+), arc-en-ciel (Mythique+)
	local edges: { UIGradient } = {}
	if level >= 4 then
		for i, spec in { { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.16), 90 }, { UDim2.fromScale(0, 0.84), UDim2.fromScale(1, 0.16), -90 }, { UDim2.fromScale(0, 0), UDim2.fromScale(0.12, 1), 0 }, { UDim2.fromScale(0.88, 0), UDim2.fromScale(0.12, 1), 180 } } do
			local f = Ui.new("Frame", { Position = spec[1], Size = spec[2], BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = vignetteLayer })
			edges[i] = Ui.new("UIGradient", { Rotation = spec[3], Color = ColorSequence.new(rarity.color), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }), Parent = f })
			tween(f, 0.6, { BackgroundTransparency = 0 })
		end
	end

	-- Textes : cri, compteur « 1 en N », nom à deviner, rareté
	local kicker = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.155), Size = UDim2.fromScale(0.4, 0.045), Text = "RADAR…", TextColor3 = C(200, 210, 230), Parent = group }, 2)
	local counter = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.225), Size = UDim2.fromScale(0.6, 0.09), Text = "1 en 1", Parent = group }, 4)
	local counterScale = Ui.new("UIScale", { Parent = counter }) :: UIScale
	local nameLabel = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.7, 0.075), Text = "", Parent = group }, 3)
	local nameScale = Ui.new("UIScale", { Parent = nameLabel }) :: UIScale
	local rarityLabel = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.77), Size = UDim2.fromScale(0.36, 0.05), Text = "", TextColor3 = rarity.color, Visible = false, Parent = group }, 3)
	if level >= 6 then
		Ui.new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, RAINBOW[1]), ColorSequenceKeypoint.new(0.33, RAINBOW[3]), ColorSequenceKeypoint.new(0.66, RAINBOW[5]), ColorSequenceKeypoint.new(1, RAINBOW[6]) }), Parent = rarityLabel })
	end

	-- Nom : lettres cachées, dévoilées dans un ordre tiré (le même à chaque fois pour cette voiture)
	local chars: { string } = {}
	for _, code in utf8.codes(result.name) do
		table.insert(chars, utf8.char(code))
	end
	local order: { number } = {}
	for i, ch in chars do
		if ch ~= " " and ch ~= "-" then
			table.insert(order, i)
		end
	end
	local shuffle = Random.new(#chars * 7919 + (result.uid or 0))
	for i = #order, 2, -1 do
		local j = shuffle:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local shown: { [number]: boolean } = {}
	local revealedCount = 0
	local function renderName()
		local parts = {}
		for i, ch in chars do
			if ch == " " then
				table.insert(parts, "  ")
			elseif ch == "-" or shown[i] then
				table.insert(parts, ch)
			else
				table.insert(parts, "_")
			end
		end
		nameLabel.Text = table.concat(parts, " ")
	end
	renderName()

	local pulses = Cinematics.pulseTimes(level, suspense)
	local pulseDone = 0
	local finished = false
	local confetti: { Confetto } = {}
	local random = Random.new()

	local function spawnConfetti(n: number)
		local size = viewport()
		for _ = 1, n do
			local star = random:NextNumber() < 0.4
			local f: GuiObject
			local px = random:NextNumber(10, 22) * size.Y / 1080
			if star then
				f = Ui.label({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(px * 1.6, px * 1.6), Text = "★", TextColor3 = if level >= 6 then RAINBOW[random:NextInteger(1, #RAINBOW)] else rarity.color, Parent = group })
			else
				-- petit drapeau à damier (2 × 2)
				local flag = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(px, px), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = group })
				Ui.new("Frame", { Size = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = BLACK, BorderSizePixel = 0, Parent = flag })
				Ui.new("Frame", { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = BLACK, BorderSizePixel = 0, Parent = flag })
				f = flag
			end
			table.insert(confetti, { f = f, x = random:NextNumber(0, size.X), y = random:NextNumber(-size.Y * 0.4, -10), vx = random:NextNumber(-60, 60), vy = random:NextNumber(80, 260), spin = random:NextNumber(-260, 260) })
		end
	end

	local function finish()
		if finished then
			return
		end
		finished = true
		for _, i in order do
			shown[i] = true
		end
		renderName()
		counter.Text = "1 en " .. fmtInt(chanceN)
		counter.TextColor3 = rarity.color
		counterScale.Scale = 1.6
		tween(counterScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		kicker.Text = SHOUT[level] or "!"
		kicker.TextColor3 = rarity.color
		nameScale.Scale = 1.35
		tween(nameScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		rarityLabel.Text = Format.upper(rarity.name)
		rarityLabel.Visible = true
		rarityLabel.Rotation = -6
		tween(rarityLabel, 0.25, { Rotation = 0 }, Enum.EasingStyle.Back)
		-- Le nom remonte sous le compteur : le bas de l'écran est pour la carte de la voiture
		tween(nameLabel, 0.45, { Position = UDim2.fromScale(0.5, 0.31) }, Enum.EasingStyle.Quint)
		tween(rarityLabel, 0.45, { Position = UDim2.fromScale(0.5, 0.375) }, Enum.EasingStyle.Quint)
		if result.isNew then
			local tag = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.73, 0.28), Size = UDim2.fromScale(0.16, 0.06), Rotation = -14, Text = "NOUVEAU !", TextColor3 = C(255, 230, 70), Parent = group }, 3)
			local tagScale = Ui.new("UIScale", { Scale = 2.2, Parent = tag }) :: UIScale
			tween(tagScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		if reticle then
			tween(reticle, 0.25, { Size = UDim2.fromOffset(40, 40) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			for _, d in reticle:GetDescendants() do
				if d:IsA("UIStroke") then
					tween(d, 0.25, { Transparency = 1 })
				end
			end
		end
		if level >= 5 then
			spawnConfetti(if level >= 7 then 70 elseif level >= 6 then 55 else 40)
		end
		if level >= 3 then
			Cinematics.bars(false)
		end
	end

	local conn: RBXScriptConnection
	local function stop()
		if token ~= revealToken then
			return
		end
		revealToken += 1
		conn:Disconnect()
		local g = group
		tween(g, 0.35, { GroupTransparency = 1 })
		for _, f in vignetteLayer:GetChildren() do
			if f:IsA("Frame") then
				tween(f, 0.35, { BackgroundTransparency = 1 })
			end
		end
		Cinematics.bars(false)
		task.delay(0.4, function()
			g:Destroy()
			if token + 1 == revealToken then
				vignetteLayer:ClearAllChildren()
			end
		end)
	end

	local last = os.clock()
	conn = RunService.RenderStepped:Connect(function()
		local clock = os.clock()
		local dt = math.min(0.1, clock - last)
		last = clock
		local t = serverNow() - startedAt
		local a = math.clamp(t / suspense, 0, 1)
		-- ondes radar : le compteur monte d'un cran et change de couleur
		while pulseDone < #pulses and t >= pulses[pulseDone + 1] and not finished do
			pulseDone += 1
			local k = pulseDone / (#pulses + 1)
			local value = chanceN ^ k
			local shade = RarityConfig.list[math.clamp(1 + math.floor((level - 1) * k + 0.5), 1, level)]
			counter.Text = "1 en " .. fmtInt(value)
			counter.TextColor3 = shade.color
			counterScale.Scale = 1.25
			tween(counterScale, 0.15, { Scale = 1 })
			play("ping", 0.85 + pulseDone * 0.07, 0.22)
		end
		-- lettres du nom (entre 35 % et 95 % du suspense)
		if not finished then
			local want = math.floor(#order * math.clamp((a - 0.35) / 0.6, 0, 1) * 0.85)
			while revealedCount < want do
				revealedCount += 1
				shown[order[revealedCount]] = true
				renderName()
				nameScale.Scale = 1.12
				tween(nameScale, 0.12, { Scale = 1 })
				play("letter", 1 + revealedCount * 0.05)
			end
			kicker.TextTransparency = 0.25 + math.sin(t * 8) * 0.25
		end
		if t >= suspense and not finished then
			kicker.TextTransparency = 0
			finish()
		end
		-- viseur : suit la silhouette et se resserre
		if reticle and not finished then
			local camera = Workspace.CurrentCamera
			local sp, onScreen = camera:WorldToViewportPoint(opts.focus())
			local h = viewport().Y
			local d = h * (0.95 - 0.7 * (1 - (1 - a) ^ 2))
			reticle.Visible = onScreen
			reticle.Position = UDim2.fromOffset(sp.X + (viewport().X - camera.ViewportSize.X) / 2, sp.Y)
			reticle.Size = UDim2.fromOffset(d, d)
			reticle.Rotation = t * 40
		end
		-- bords arc-en-ciel
		if level >= 6 then
			local shift = math.floor(t * 8)
			for i, g in edges do
				g.Color = ColorSequence.new(RAINBOW[((shift + i) % #RAINBOW) + 1])
			end
		end
		-- confettis
		if #confetti > 0 then
			local size = viewport()
			for i = #confetti, 1, -1 do
				local c = confetti[i]
				c.vy += 220 * dt
				c.x += c.vx * dt
				c.y += c.vy * dt
				c.f.Position = UDim2.fromOffset(c.x, c.y)
				c.f.Rotation += c.spin * dt
				if c.y > size.Y + 40 then
					c.f:Destroy()
					table.remove(confetti, i)
				end
			end
		end
		if t >= suspense + 2.4 then
			stop()
		end
	end)
	return stop
end

return Cinematics
