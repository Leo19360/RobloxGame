--!strict
-- Bâtiments et grands décors en blocs à studs (style Roblox classique), à la place des modèles
-- lisses du kit Blender : garage, tribunes, dépanneuse, panneau d'affichage, arche dorée, temple,
-- colonnes, ruines, cristaux, anneaux dorés, bonbons, maison en pain d'épice, bonhomme de neige.
-- Même encombrement que les modèles du kit (KitMeta) pour garder les placements de WorldBuilder.
-- Repère : pivot au sol (cf), avant du modèle vers -Z local, s = échelle.

local Terra = require(script.Parent.Terra)

local VoxelKit = {}

local V = Vector3.new
local C = Color3.fromRGB
-- Nuance d'une couleur : k > 0 éclaircit, k < 0 assombrit
local function tone(c: Color3, k: number): Color3
	return if k >= 0 then c:Lerp(Color3.new(1, 1, 1), k) else c:Lerp(Color3.new(0, 0, 0), -k)
end

local rng = Random.new(4242)

type Ctx = { m: Model, cf: CFrame, s: number, collide: boolean }

local DARK = C(58, 62, 74)
local STEEL = C(150, 156, 168)
local WHITE = C(246, 246, 248)
local GOLD = C(255, 198, 64)
local GOLD2 = C(222, 160, 42)
local GLOW = C(255, 236, 170)

local function ctx(parent: Instance, name: string, cf: CFrame, s: number, collide: boolean?): Ctx
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = cf
	m.Parent = parent
	return { m = m, cf = cf, s = s, collide = collide == true }
end

-- Bloc à studs (dessus et côtés), position et taille en coordonnées locales avant échelle
local function bx(k: Ctx, size: Vector3, pos: Vector3, color: Color3, neon: boolean?, rot: CFrame?): Part
	local p = Terra.block(k.m, size * k.s, k.cf * CFrame.new(pos * k.s) * (rot or CFrame.identity), color, {
		sides = true,
		neon = neon,
		collide = k.collide and not neon,
		shadow = not neon,
	})
	return p
end

-- Vitre (verre légèrement transparent, sans collision propre)
local function glass(k: Ctx, size: Vector3, pos: Vector3, color: Color3?)
	local p = bx(k, size, pos, color or C(150, 200, 235))
	p.Material = Enum.Material.Glass
	p.Transparency = 0.35
	p.Reflectance = 0.15
end

-- Cylindre (roues, fûts) : axe le long du X local de `rot`
local function cyl(k: Ctx, size: Vector3, pos: Vector3, color: Color3, rot: CFrame?)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.Size = size * k.s
	p.CFrame = k.cf * CFrame.new(pos * k.s) * (rot or CFrame.identity)
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.CanCollide = k.collide
	p.CanTouch = false
	p.Parent = k.m
end

-- Coin (toit) : pente montante vers +Z local de `rot`
local function wedge(k: Ctx, size: Vector3, pos: Vector3, color: Color3, rot: CFrame?)
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = size * k.s
	w.CFrame = k.cf * CFrame.new(pos * k.s) * (rot or CFrame.identity)
	w.Color = color
	w.Material = Enum.Material.Plastic
	w.CanCollide = k.collide
	w.CanTouch = false
	w.Parent = k.m
end

-- Poutre entre deux points (locaux), section carrée
local function beam(k: Ctx, a: Vector3, b: Vector3, thick: number, color: Color3)
	local mid = (a + b) / 2
	bx(k, V(thick, thick, (b - a).Magnitude), mid, color, false, CFrame.lookAt(Vector3.zero, b - a).Rotation)
end

-- Texte sur la face avant d'une pièce
local function text(part: BasePart, str: string, color: Color3?)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(part.Size.X * 30, part.Size.Y * 30)
	g.LightInfluence = 0.2
	g.Parent = part
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.92, 0.84)
	t.Position = UDim2.fromScale(0.04, 0.08)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = str
	t.TextColor3 = color or WHITE
	t.Parent = g
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = C(30, 30, 40)
	stroke.Parent = t
end

------------------------------------------------------------------ hub et circuits
-- Garage d'exposition (25 x 12.8 x 17.3) : porte à lattes, vitrine, bandeau, enseigne, clim
function VoxelKit.garage(parent: Instance, cf: CFrame, s: number, tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "Garage", cf, s, collide)
	local t = tint or C(240, 140, 50)
	local wallC = C(238, 234, 226)
	bx(k, V(25, 0.6, 17.3), V(0, 0.3, 0), C(196, 198, 206))
	bx(k, V(25, 10, 1), V(0, 5.6, 8.15), wallC)
	for _, sd in { -1, 1 } do
		bx(k, V(1, 10, 17.3), V(sd * 12, 5.6, 0), wallC)
		bx(k, V(1.1, 0.8, 16), V(sd * 12, 3, 0.2), t)
		bx(k, V(1.5, 9, 1.2), V(sd * 11.75, 4.8, -8.05), t)
	end
	-- Porte de garage à lattes
	for i = 0, 7 do
		bx(k, V(12, 1.05, 0.4), V(-5, 1.12 + i * 1.05, -8.15), if i % 2 == 0 then C(156, 160, 172) else C(136, 140, 152))
	end
	bx(k, V(1.6, 0.4, 0.6), V(-5, 1.6, -8.5), DARK)
	bx(k, V(1.6, 9, 1.2), V(1.8, 4.8, -8.05), t)
	bx(k, V(25, 1.6, 1.2), V(0, 9.8, -8.05), wallC)
	-- Vitrine
	glass(k, V(8.8, 6.4, 0.3), V(6.8, 4.8, -8.1))
	bx(k, V(9.6, 1.4, 1.2), V(6.8, 1.3, -8.05), wallC)
	bx(k, V(0.4, 6.4, 0.5), V(6.8, 4.8, -8.2), DARK)
	-- Toit, bandeau, enseigne
	bx(k, V(26, 0.8, 18.3), V(0, 11, 0), C(70, 74, 88))
	bx(k, V(26.4, 1.6, 0.6), V(0, 10.9, -9.2), t)
	for _, sd in { -1, 1 } do
		bx(k, V(0.6, 1.6, 18.3), V(sd * 13.2, 10.9, 0), t)
	end
	local sign = bx(k, V(12, 3, 1), V(-4, 13.3, -8.2), t)
	text(sign, "GARAGE")
	bx(k, V(12.6, 0.5, 1.2), V(-4, 11.75, -8.2), DARK)
	-- Lampes au-dessus de la porte, clim et ventilation sur le toit
	for _, x in { -9, -1 } do
		bx(k, V(1.2, 0.4, 0.8), V(x, 9.2, -8.9), C(255, 240, 200), true)
	end
	bx(k, V(3.2, 1.6, 2.6), V(7, 12.2, 3), C(196, 200, 206))
	bx(k, V(2.2, 0.2, 1.8), V(7, 13.1, 3), DARK)
	bx(k, V(1.4, 1.2, 1.4), V(9, 12, -4), STEEL)
	-- Fûts d'huile et armoire à outils sur le côté
	for i, z in { 2, 4.2 } do
		cyl(k, V(3, 2, 2), V(13.8, 1.5, z), if i == 1 then C(220, 60, 50) else C(60, 120, 220), CFrame.Angles(0, 0, math.rad(90)))
	end
	bx(k, V(1.2, 3.4, 4), V(-13.1, 1.7, 1), C(220, 60, 50))
	bx(k, V(1.3, 0.3, 3.6), V(-13.1, 2.4, 1), DARK)
	return k.m
end

-- Tribune (31 x 12 x 11.3), spectateurs tournés vers -Z : gradins, sièges colorés, toit
function VoxelKit.grandstand(parent: Instance, cf: CFrame, s: number, tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "Grandstand", cf, s, collide)
	local t = tint or C(230, 230, 240)
	local seatColors = { C(230, 70, 70), C(70, 140, 230), C(255, 200, 60), C(90, 200, 110), C(240, 240, 245) }
	local concrete = C(196, 198, 208)
	for tier = 0, 3 do
		local top = 1.6 + tier * 2.2
		local zc = -4.4 + tier * 2.4
		bx(k, V(30, top, 2.4), V(0, top / 2, zc), concrete)
		for i = 0, 9 do
			bx(k, V(2.8, 0.8, 1.2), V(-13.5 + i * 3, top + 0.4, zc + 0.2), seatColors[(i + tier * 2) % #seatColors + 1])
		end
		bx(k, V(30, 1, 0.4), V(0, top + 0.9, zc + 1), tone(concrete, -0.1))
		for _, sd in { -1, 1 } do
			bx(k, V(0.8, top + 1.2, 2.4), V(sd * 15.4, (top + 1.2) / 2, zc), t)
		end
	end
	bx(k, V(31.6, 11, 0.8), V(0, 5.5, 5.2), t)
	bx(k, V(31.6, 1, 1), V(0, 3, 5.4), tone(t, -0.15))
	-- Toit en avancée et ses poteaux
	bx(k, V(32, 0.8, 8.4), V(0, 11.6, 1.6), tone(t, -0.08))
	bx(k, V(32.4, 0.6, 0.6), V(0, 11.2, -2.5), C(230, 70, 70))
	for _, sd in { -1, 1 } do
		bx(k, V(0.6, 6.4, 0.6), V(sd * 15.4, 8.4, -2.2), DARK)
	end
	-- Garde-corps devant
	bx(k, V(30, 0.4, 0.3), V(0, 2.8, -5.6), WHITE)
	for i = 0, 6 do
		bx(k, V(0.3, 1.2, 0.3), V(-14.4 + i * 4.8, 2.2, -5.6), WHITE)
	end
	return k.m
end

-- Dépanneuse (9.65 x 14.5 x 27.4), cabine à l'avant (-Z), grue et crochet à l'arrière
function VoxelKit.towTruck(parent: Instance, cf: CFrame, s: number, tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "TowTruck", cf, s, collide)
	local y = tint or C(255, 200, 40)
	local y2 = tone(y, -0.12)
	bx(k, V(7, 1.2, 26), V(0, 2.4, 0), DARK)
	-- Roues et ailes
	for _, z in { -9, 5, 9.4 } do
		for _, sd in { -1, 1 } do
			cyl(k, V(1.6, 3.4, 3.4), V(sd * 3.9, 1.7, z), C(34, 34, 40))
			cyl(k, V(1.7, 1.8, 1.8), V(sd * 3.95, 1.7, z), C(200, 204, 212))
		end
	end
	bx(k, V(9.4, 0.6, 4.6), V(0, 3.7, -9), y2)
	bx(k, V(9.4, 0.6, 9.2), V(0, 3.7, 7.2), y2)
	-- Capot, calandre, phares, pare-chocs
	bx(k, V(8.6, 2.6, 4.6), V(0, 4.3, -11.3), y)
	bx(k, V(5, 1.8, 0.4), V(0, 4.1, -13.6), C(50, 50, 56))
	for _, sd in { -1, 1 } do
		bx(k, V(1.4, 0.9, 0.3), V(sd * 3.3, 4.7, -13.65), C(255, 250, 220), true)
	end
	bx(k, V(9.2, 1, 0.8), V(0, 2.6, -13.5), C(186, 190, 198))
	-- Cabine vitrée, gyrophare, rétros, échappement
	bx(k, V(8.6, 5, 5.2), V(0, 8.1, -6.4), y)
	glass(k, V(7.6, 2.6, 0.3), V(0, 9.1, -9.05), C(120, 170, 210))
	for _, sd in { -1, 1 } do
		glass(k, V(0.3, 2.4, 3.6), V(sd * 4.32, 9.1, -6.4), C(120, 170, 210))
		bx(k, V(0.4, 1.2, 1.2), V(sd * 4.9, 8.6, -8.4), DARK)
		bx(k, V(0.2, 3.4, 0.2), V(sd * 4.32, 7.4, -5.2), y2)
	end
	bx(k, V(8.8, 0.6, 5.4), V(0, 10.9, -6.4), y2)
	bx(k, V(6, 0.6, 1), V(0, 11.5, -7), C(255, 140, 30), true)
	for _, sd in { -1, 1 } do
		bx(k, V(1, 0.7, 1.1), V(sd * 3.5, 11.5, -7), C(255, 60, 40), true)
	end
	cyl(k, V(6, 0.7, 0.7), V(4.5, 9, -3.6), STEEL, CFrame.Angles(0, 0, math.rad(90)))
	-- Plateau, ridelles, bandes de sécurité
	bx(k, V(9, 0.8, 17), V(0, 3.4, 5), C(70, 74, 86))
	for _, sd in { -1, 1 } do
		bx(k, V(0.6, 1.4, 17), V(sd * 4.4, 4.5, 5), y)
	end
	for i = 0, 3 do
		bx(k, V(2.2, 2.4, 0.4), V(-3.3 + i * 2.2, 4.2, 13.5), if i % 2 == 0 then C(30, 30, 36) else y)
	end
	for _, sd in { -1, 1 } do
		bx(k, V(1, 0.8, 0.3), V(sd * 3.9, 5.8, 13.6), C(255, 50, 40), true)
	end
	-- Grue : tourelle, flèche à bandes, vérin, câble et crochet
	bx(k, V(4, 2.2, 4), V(0, 5, 4), C(70, 74, 88))
	bx(k, V(2.6, 1.4, 2.6), V(0, 6.8, 4), DARK)
	local a = math.rad(28)
	local dir = V(0, math.sin(a), math.cos(a))
	local start = V(0, 7.2, 4)
	local len = 13
	for i = 0, 3 do
		beam(k, start + dir * (len * i / 4), start + dir * (len * (i + 1) / 4), 1.8, if i % 2 == 0 then y else C(30, 30, 36))
	end
	beam(k, V(0, 4.4, 8.5), start + dir * 7, 0.8, STEEL)
	local tip = start + dir * len
	bx(k, V(0.25, 4.6, 0.25), tip - V(0, 2.6, 0), DARK)
	bx(k, V(1.4, 1.4, 0.8), tip - V(0, 5.4, 0), STEEL)
	bx(k, V(0.6, 1.6, 0.6), tip - V(0, 6.6, 0.4), STEEL)
	bx(k, V(0.6, 0.6, 1.4), tip - V(0, 7.2, 0), STEEL)
	return k.m
end

-- Panneau d'affichage (14 x 16.5 x 1.9) : pieds, passerelle, cadre, projecteurs
function VoxelKit.billboard(parent: Instance, cf: CFrame, s: number, tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "Billboard", cf, s, collide)
	local frame = tint or C(60, 64, 78)
	for _, sd in { -1, 1 } do
		bx(k, V(1.2, 10, 1.2), V(sd * 4.5, 5, 0.3), DARK)
		bx(k, V(2.2, 0.8, 2.2), V(sd * 4.5, 0.4, 0.3), C(170, 170, 178))
	end
	beam(k, V(-4.5, 2, 0.3), V(4.5, 8, 0.3), 0.5, DARK)
	bx(k, V(14, 6.6, 1), V(0, 13, 0), frame)
	bx(k, V(14.4, 0.5, 1.2), V(0, 16.5, 0), tone(frame, 0.15))
	bx(k, V(14, 0.3, 1.8), V(0, 9.5, -0.7), STEEL)
	bx(k, V(14, 0.2, 0.2), V(0, 10.5, -1.5), STEEL)
	for _, x in { -4.5, 0, 4.5 } do
		bx(k, V(0.3, 0.3, 1.6), V(x, 16.9, -0.9), DARK)
		bx(k, V(1.2, 0.5, 0.7), V(x, 16.8, -1.8), C(255, 244, 200), true)
	end
	return k.m
end

------------------------------------------------------------------ route des zones
-- Arche dorée d'entrée de zone (65.4 x 40 x 5.4) : piliers à bagues, poutre, fleurons
function VoxelKit.goldArch(parent: Instance, cf: CFrame, s: number, _tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "GoldArch", cf, s, collide)
	for _, sd in { -1, 1 } do
		local x = sd * 29.5
		bx(k, V(7, 2, 7), V(x, 1, 0), GOLD2)
		bx(k, V(6, 1.5, 6), V(x, 2.75, 0), GOLD)
		bx(k, V(4.6, 31, 4.6), V(x, 19, 0), GOLD)
		for i = 0, 3 do
			bx(k, V(5.2, 0.8, 5.2), V(x, 8 + i * 7, 0), GOLD2)
		end
		bx(k, V(0.6, 26, 0.3), V(x, 19, -2.45), GLOW, true)
		bx(k, V(0.6, 26, 0.3), V(x, 19, 2.45), GLOW, true)
		bx(k, V(6, 1.6, 6), V(x, 35.3, 0), GOLD2)
		bx(k, V(3, 3, 3), V(x + sd * 1.8, 41.5, 0), GOLD)
		bx(k, V(1.4, 1.4, 1.4), V(x + sd * 1.8, 43.7, 0), GLOW, true)
	end
	bx(k, V(66, 3.6, 5), V(0, 38, 0), GOLD)
	bx(k, V(64, 0.6, 5.4), V(0, 36, 0), GOLD2)
	bx(k, V(60, 0.4, 0.3), V(0, 38, -2.6), GLOW, true)
	for i = 0, 8 do
		bx(k, V(2.4, 1.2, 2.4), V(-24 + i * 6, 40.4, 0), GOLD2)
	end
	bx(k, V(8, 2.4, 4), V(0, 41, 0), GOLD)
	bx(k, V(3, 3, 3), V(0, 43.6, 0), GLOW, true)
	return k.m
end

-- Cristaux : socle de roche et trois pointes lumineuses
local function crystal(parent: Instance, cf: CFrame, s: number, color: Color3, base: Color3, name: string): Model
	local k = ctx(parent, name, cf, s, false)
	bx(k, V(3.4, 1, 3), V(0, 0.5, 0), base)
	bx(k, V(2, 0.8, 1.6), V(0.6, 1.2, 0.4), tone(base, 0.1))
	bx(k, V(1.3, 5, 1.3), V(0, 3.2, 0), color, true, CFrame.Angles(0, 0.4, math.rad(8)))
	bx(k, V(0.8, 0.8, 0.8), V(-0.35, 5.9, 0), tone(color, 0.3), true, CFrame.Angles(0, 0.4, math.rad(8)))
	bx(k, V(1, 3.2, 1), V(1.1, 2.3, 0.6), color, true, CFrame.Angles(math.rad(-12), 0.2, math.rad(-22)))
	bx(k, V(0.9, 2.4, 0.9), V(-1.1, 1.9, -0.5), tone(color, -0.1), true, CFrame.Angles(math.rad(14), 0.8, math.rad(20)))
	return k.m
end

function VoxelKit.goldCrystal(parent: Instance, cf: CFrame, s: number): Model
	return crystal(parent, cf, s, C(255, 210, 80), C(110, 96, 80), "GoldCrystal")
end

function VoxelKit.crystal(parent: Instance, cf: CFrame, s: number, tint: Color3?): Model
	local palette = { C(120, 230, 255), C(200, 120, 255), C(120, 255, 200) }
	return crystal(parent, cf, s, tint or palette[rng:NextInteger(1, #palette)], C(90, 96, 110), "Crystal")
end

-- Anneau doré (16 x 11 x 3.6) : 16 blocs en cercle dans le plan XY
function VoxelKit.goldRing(parent: Instance, cf: CFrame, s: number): Model
	local k = ctx(parent, "GoldRing", cf, s, false)
	local n = 16
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		bx(k, V(2.6, 1.6, 3), V(math.cos(a) * 6.2, 5.6 + math.sin(a) * 4.8, 0), if i % 2 == 0 then GOLD else GOLD2, false, CFrame.Angles(0, 0, a + math.pi / 2))
	end
	bx(k, V(1.2, 1.2, 3.4), V(0, 10.6, 0), GLOW, true)
	return k.m
end

-- Temple céleste (30 x 21.6 x 22) : soubassement, colonnade, cella lumineuse, fronton doré
function VoxelKit.temple(parent: Instance, cf: CFrame, s: number, _tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "Temple", cf, s, collide)
	local marble, marble2 = C(242, 238, 228), C(222, 216, 202)
	bx(k, V(30, 1.2, 22), V(0, 0.6, 0), marble2)
	bx(k, V(28, 1.2, 20), V(0, 1.8, 0.5), marble)
	bx(k, V(26, 1.2, 18.5), V(0, 3, 1), marble2)
	bx(k, V(18, 11, 11), V(0, 9.1, 3), marble2)
	bx(k, V(5, 7.6, 0.3), V(0, 7.4, -2.6), C(255, 230, 150), true)
	bx(k, V(6.4, 0.8, 0.8), V(0, 11.6, -2.8), GOLD)
	local function column(x: number, z: number)
		bx(k, V(2.2, 0.6, 2.2), V(x, 3.9, z), marble2)
		bx(k, V(1.6, 10, 1.6), V(x, 9.2, z), marble)
		bx(k, V(2.4, 0.8, 2.4), V(x, 14.6, z), GOLD2)
	end
	for _, x in { -11, -6.6, -2.2, 2.2, 6.6, 11 } do
		column(x, -7)
		column(x, 9)
	end
	for _, sd in { -1, 1 } do
		column(sd * 11, 1)
	end
	bx(k, V(26.2, 0.6, 18.7), V(0, 15.3, 1), GOLD)
	bx(k, V(26, 1.6, 18.5), V(0, 16.4, 1), marble)
	-- Toit à deux pentes (faîte le long de Z), fronton
	wedge(k, V(18.5, 5, 13), V(-6.5, 19.7, 1), marble2, CFrame.Angles(0, math.pi / 2, 0))
	wedge(k, V(18.5, 5, 13), V(6.5, 19.7, 1), marble2, CFrame.Angles(0, -math.pi / 2, 0))
	bx(k, V(1, 0.8, 19), V(0, 22.4, 1), GOLD)
	bx(k, V(3, 3, 0.4), V(0, 18.6, -8.1), GLOW, true)
	for _, x in { -13, 0, 13 } do
		bx(k, V(1.4, 1.4, 1.4), V(x, if x == 0 then 23.4 else 17.8, -8.2), GOLD)
	end
	-- Braseros aux coins avant
	for _, sd in { -1, 1 } do
		bx(k, V(1.6, 2, 1.6), V(sd * 13.6, 4.6, -9.6), GOLD2)
		bx(k, V(1, 1.2, 1), V(sd * 13.6, 6.2, -9.6), C(255, 150, 50), true)
	end
	return k.m
end

-- Colonne antique (4.4 x 12.75 x 4.4) : base, fût en tambours, chapiteau, parfois de la mousse
function VoxelKit.column(parent: Instance, cf: CFrame, s: number, tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "Column", cf, s, collide)
	local st = tint or C(222, 214, 194)
	bx(k, V(4.4, 1, 4.4), V(0, 0.5, 0), tone(st, -0.1))
	bx(k, V(3.8, 0.6, 3.8), V(0, 1.3, 0), st)
	for i = 0, 3 do
		bx(k, V(3, 2.4, 3), V(0, 2.8 + i * 2.4, 0), if i % 2 == 0 then st else tone(st, -0.05))
	end
	for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do
		bx(k, V(0.5, 9.6, 0.5) + V(math.abs(d.Z), 0, math.abs(d.X)) * 0.6, d * 1.55 + V(0, 6.4, 0), tone(st, 0.06))
	end
	bx(k, V(4, 0.8, 4), V(0, 11.6, 0), tone(st, -0.04))
	bx(k, V(4.4, 0.6, 4.4), V(0, 12.3, 0), st)
	if rng:NextNumber() < 0.35 then
		bx(k, V(3, 0.5, 2.4), V(0.4, 12.85, -0.3), C(96, 160, 70))
	end
	return k.m
end

-- Arche en ruine (15.8 x 20 x 6.1) : piliers de pierres, linteau ébréché, mousse, lianes
function VoxelKit.ruinArch(parent: Instance, cf: CFrame, s: number, _tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "RuinArch", cf, s, collide)
	local st = C(170, 164, 146)
	local moss = C(92, 150, 64)
	for _, sd in { -1, 1 } do
		local rows = if sd > 0 then 7 else 8
		for j = 0, rows - 1 do
			local o = if j % 2 == 0 then 0.2 else -0.2
			bx(k, V(4, 2, 5), V(sd * 5.9 + o, 1 + j * 2, 0), tone(st, rng:NextNumber(-0.08, 0.06)))
		end
		bx(k, V(5, 1, 6), V(sd * 5.9, 0.5, 0), tone(st, -0.12))
	end
	bx(k, V(4.6, 0.5, 5.4), V(5.9, 14.25, 0), moss)
	for i, x in { -6, -2, 2 } do
		bx(k, V(4, 2, 5), V(x, 17, 0), tone(st, i * 0.03))
	end
	bx(k, V(3, 2, 5), V(-2, 19, 0), tone(st, 0.05))
	bx(k, V(3.6, 0.5, 5.2), V(-4, 18.25, 0), moss)
	bx(k, V(2.6, 0.5, 4.6), V(-2, 20.25, 0), moss)
	for _, x in { -7.6, -3.2, 1.4 } do
		bx(k, V(0.4, rng:NextNumber(3, 6), 0.4), V(x, 14.5, -2.7), moss)
	end
	-- Bloc tombé au pied de l'arche
	bx(k, V(4, 2, 5), V(6.5, 1, -6), tone(st, -0.04), false, CFrame.Angles(0, 0.5, math.rad(12)))
	return k.m
end

-- Pan de mur en ruine (18 x 8.5 x 2.5) : briques décalées, crête irrégulière, mousse
function VoxelKit.ruinWall(parent: Instance, cf: CFrame, s: number, _tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "RuinWall", cf, s, collide)
	local st = C(176, 170, 150)
	local seed = rng:NextNumber(0, 100)
	for j = 0, 3 do
		local y = 1 + j * 2
		local off = if j % 2 == 0 then 0 else 1.5
		local x = -9 + off
		while x < 9 do
			local w = math.min(3, 9 - x)
			local cx = x + w / 2
			local profile = 8.5 - (math.noise(cx / 6, seed) + 0.5) * 7
			local window = j == 2 and math.abs(cx - 2) < 2
			if y < profile and not window then
				bx(k, V(w - 0.1, 2, 2.5), V(cx, y, 0), tone(st, rng:NextNumber(-0.1, 0.06)))
				if y + 2 >= profile - 0.5 and rng:NextNumber() < 0.6 then
					bx(k, V(w - 0.4, 0.4, 2.2), V(cx, y + 1.2, 0), C(96, 156, 68))
				end
			end
			x += w
		end
	end
	bx(k, V(18, 0.6, 3), V(0, 0.3, 0), tone(st, -0.15))
	return k.m
end

-- Bonhomme de neige (3.6 x 9.1 x 3.9)
function VoxelKit.snowman(parent: Instance, cf: CFrame, s: number): Model
	local k = ctx(parent, "Snowman", cf, s, false)
	local snow = C(248, 250, 255)
	local coal = C(30, 30, 36)
	bx(k, V(3.6, 3.4, 3.6), V(0, 1.7, 0), snow)
	bx(k, V(2.8, 2.6, 2.8), V(0, 4.7, 0), snow)
	bx(k, V(2.1, 2, 2.1), V(0, 7, 0), snow)
	for _, x in { -0.45, 0.45 } do
		bx(k, V(0.3, 0.3, 0.1), V(x, 7.35, -1.08), coal)
	end
	bx(k, V(0.3, 0.3, 1), V(0, 7, -1.5), C(255, 140, 40))
	for i = 0, 2 do
		bx(k, V(0.3, 0.3, 0.1), V(0, 4 + i * 0.6, -1.44), coal)
	end
	bx(k, V(2.6, 0.3, 2.6), V(0, 8.15, 0), coal)
	bx(k, V(1.6, 1.2, 1.6), V(0, 8.9, 0), coal)
	bx(k, V(1.65, 0.3, 1.65), V(0, 8.5, 0), C(220, 50, 60))
	bx(k, V(2.4, 0.5, 2.4), V(0, 6.05, 0), C(220, 50, 60))
	bx(k, V(0.6, 1.6, 0.3), V(0.6, 5.2, -1.3), C(220, 50, 60))
	for _, sd in { -1, 1 } do
		bx(k, V(2.6, 0.3, 0.3), V(sd * 2.4, 5.4, 0), C(110, 72, 40), false, CFrame.Angles(0, 0, sd * math.rad(25)))
	end
	return k.m
end

------------------------------------------------------------------ bonbons
local PASTEL = { C(255, 150, 190), C(250, 250, 250), C(150, 230, 200), C(190, 160, 255), C(255, 220, 130) }

-- Cupcake géant (10 x 12.1 x 10) : caissette rayée, glaçage en étages, vermicelles, cerise
function VoxelKit.cupcake(parent: Instance, cf: CFrame, s: number, tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "Cupcake", cf, s, collide)
	local frost = tint or PASTEL[rng:NextInteger(1, #PASTEL)]
	local wrap = C(240, 120, 150)
	bx(k, V(8, 4.6, 8), V(0, 2.3, 0), wrap)
	for _, d in { V(0, 0, -1), V(0, 0, 1), V(1, 0, 0), V(-1, 0, 0) } do
		for i = -1, 1 do
			local side = V(d.Z, 0, d.X) * (i * 2.4)
			bx(k, V(0.6, 4.6, 0.6), d * 4.05 + side + V(0, 2.3, 0), C(255, 200, 215))
		end
	end
	local y = 4.6
	for i, w in { 9.6, 8, 6, 3.6 } do
		local h = if i == 4 then 1.4 else 1.8
		bx(k, V(w, h, w), V(0, y + h / 2, 0), if i % 2 == 0 then tone(frost, 0.08) else frost)
		y += h
	end
	bx(k, V(1.6, 1.6, 1.6), V(0, y + 0.8, 0), C(220, 30, 50))
	bx(k, V(0.3, 1.2, 0.3), V(0.3, y + 2.2, 0), C(90, 150, 60))
	local colors = { C(255, 80, 80), C(80, 180, 255), C(255, 220, 60), C(120, 220, 120), C(200, 120, 255) }
	for i = 1, 14 do
		local layer = rng:NextInteger(1, 3)
		local w = ({ 9.6, 8, 6 })[layer]
		local top = 4.6 + layer * 1.8
		local r = rng:NextNumber(w / 2 - 0.6, w / 2 - 0.1)
		local a = rng:NextNumber(0, math.pi * 2)
		local p = V(math.clamp(math.cos(a) * r, -w / 2 + 0.4, w / 2 - 0.4), top + 0.15, math.clamp(math.sin(a) * r, -w / 2 + 0.4, w / 2 - 0.4))
		bx(k, V(0.4, 0.3, 1), p, colors[i % #colors + 1], false, CFrame.Angles(0, rng:NextNumber(0, 3), 0))
	end
	return k.m
end

-- Maison en pain d'épice (13.4 x 15 x 11.5) : murs biscuit, glaçage, toit, bonbons, cheminée
function VoxelKit.gingerHouse(parent: Instance, cf: CFrame, s: number, _tint: Color3?, collide: boolean?): Model
	local k = ctx(parent, "GingerHouse", cf, s, collide)
	local cookie = C(186, 116, 60)
	local roof = C(150, 88, 44)
	local icing = C(250, 250, 252)
	bx(k, V(12, 8, 9), V(0, 4, 0.5), cookie)
	bx(k, V(12.3, 0.5, 9.3), V(0, 8, 0.5), icing)
	for _, x in { -6, 6 } do
		for _, z in { -4, 5 } do
			bx(k, V(0.5, 8, 0.5), V(x, 4, z), icing)
		end
	end
	-- Porte, fenêtres éclairées, sucres d'orge
	bx(k, V(3, 5, 0.3), V(0, 2.5, -4.1), C(120, 70, 30))
	bx(k, V(3.6, 0.4, 0.4), V(0, 5.2, -4.2), icing)
	bx(k, V(0.5, 0.5, 0.3), V(0.9, 2.6, -4.3), C(255, 210, 60))
	for _, sd in { -1, 1 } do
		bx(k, V(2.4, 2.4, 0.3), V(sd * 3.7, 5, -4.1), C(255, 220, 130), true)
		bx(k, V(2.6, 0.3, 0.4), V(sd * 3.7, 5, -4.2), icing)
		bx(k, V(0.3, 2.6, 0.4), V(sd * 3.7, 5, -4.2), icing)
		for j = 0, 5 do
			bx(k, V(0.8, 1, 0.8), V(sd * 6.5, 0.5 + j, -4.5), if j % 2 == 0 then C(230, 40, 50) else icing)
		end
	end
	-- Toit à deux pentes (faîte le long de X), bord glacé, bonbons sur le faîte
	wedge(k, V(13.4, 6, 5.75), V(0, 11, -2.375), roof)
	wedge(k, V(13.4, 6, 5.75), V(0, 11, 3.375), roof, CFrame.Angles(0, math.pi, 0))
	bx(k, V(13.6, 0.5, 0.6), V(0, 8.2, -5.3), icing)
	bx(k, V(13.6, 0.5, 0.6), V(0, 8.2, 6.3), icing)
	for i = 0, 6 do
		bx(k, V(0.5, 0.8, 0.4), V(-6 + i * 2, 7.6, -5.3), icing)
	end
	local gum = { C(255, 80, 120), C(80, 200, 255), C(255, 220, 60), C(120, 220, 120), C(200, 120, 255) }
	for i = 0, 4 do
		bx(k, V(1, 1, 1), V(-4.8 + i * 2.4, 14.5, 0.5), gum[i + 1])
	end
	bx(k, V(1.8, 4, 1.8), V(3.6, 13, 3.4), C(220, 80, 90))
	bx(k, V(2.1, 0.5, 2.1), V(3.6, 15, 3.4), icing)
	return k.m
end

-- Sucette (6 x 14.5 x 1.5) : bâton blanc, disque en blocs à spirale bicolore
function VoxelKit.lollipop(parent: Instance, cf: CFrame, s: number, tint: Color3?): Model
	local k = ctx(parent, "Lollipop", cf, s, false)
	local a = tint or PASTEL[rng:NextInteger(1, #PASTEL)]
	local b = if a == PASTEL[2] then C(255, 90, 140) else WHITE
	bx(k, V(0.6, 8.6, 0.6), V(0, 4.3, 0), WHITE)
	local cy = 11.4
	for i = -2, 2 do
		for j = -2, 2 do
			local x, y = i * 1.2, j * 1.2
			local r = math.sqrt(x * x + y * y)
			if r <= 3.1 then
				local ang = math.atan2(y, x)
				local band = math.floor((ang / (math.pi * 2) + r / 2.4) * 4) % 2
				bx(k, V(1.2, 1.2, 1.4), V(x, cy + y, 0), if band == 0 then a else b)
			end
		end
	end
	return k.m
end

-- Sucre d'orge (4.7 x 12.3 x 1.2) : cubes rouges et blancs, crosse en haut
function VoxelKit.candyCane(parent: Instance, cf: CFrame, s: number): Model
	local k = ctx(parent, "CandyCane", cf, s, false)
	local path = {}
	for i = 0, 6 do
		table.insert(path, V(0, 0.6 + i * 1.2, 0))
	end
	for _, p in { V(0.3, 9, 0), V(1.1, 9.9, 0), V(2.3, 10.2, 0), V(3.4, 9.6, 0), V(3.8, 8.5, 0) } do
		table.insert(path, p)
	end
	for i, p in path do
		bx(k, V(1.2, 1.2, 1.2), p, if i % 2 == 0 then WHITE else C(226, 40, 50))
	end
	return k.m
end

------------------------------------------------------------------ table des remplacements
type Builder = (parent: Instance, cf: CFrame, s: number, tint: Color3?, collide: boolean?) -> Model
local BUILDERS: { [string]: Builder } = {
	Garage = VoxelKit.garage,
	Grandstand = VoxelKit.grandstand,
	TowTruck = VoxelKit.towTruck,
	Billboard = VoxelKit.billboard,
	GoldArch = VoxelKit.goldArch,
	Temple = VoxelKit.temple,
	Column = VoxelKit.column,
	RuinArch = VoxelKit.ruinArch,
	RuinWall = VoxelKit.ruinWall,
	Cupcake = VoxelKit.cupcake,
	GingerHouse = VoxelKit.gingerHouse,
	GoldCrystal = function(p, cf, s)
		return VoxelKit.goldCrystal(p, cf, s)
	end,
	Crystal = function(p, cf, s, tint)
		return VoxelKit.crystal(p, cf, s, tint)
	end,
	GoldRing = function(p, cf, s)
		return VoxelKit.goldRing(p, cf, s)
	end,
	Snowman = function(p, cf, s)
		return VoxelKit.snowman(p, cf, s)
	end,
	Lollipop = function(p, cf, s, tint)
		return VoxelKit.lollipop(p, cf, s, tint)
	end,
	CandyCane = function(p, cf, s)
		return VoxelKit.candyCane(p, cf, s)
	end,
}

-- Version en blocs d'un modèle du kit, ou nil si ce nom n'en a pas
function VoxelKit.builder(name: string): Builder?
	return BUILDERS[name]
end

return VoxelKit
