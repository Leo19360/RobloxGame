--!strict
-- Générateur de la map « Throw the Car » : une grande île qui flotte dans le ciel, d'après l'image
-- de référence (docs/DIRECTION_ARTISTIQUE.md), en style Roblox à studs : sol en damier, falaises
-- en cubes de terre, reliefs en colonnes de blocs (server/Services/Terra.luau), végétation en
-- blocs (server/Services/VoxelProps.luau). Le kit Blender sert aux bâtiments et aux objets. Tout est construit par script
-- à partir de WorldLayout, ZoneConfig et du kit 3D Blender (ServerStorage.ThrowCarKit, voir
-- blender/throwcar_kit.py) : changer une zone ou une taille se fait dans les configs, jamais à la
-- main dans Studio. Sans le kit (place vide), chaque modèle est remplacé par un bloc de même
-- encombrement pour que la map reste jouable.
--
-- Workspace.Map
--   Island         sol en damier, falaises, dessous, reliefs, rochers, murs invisibles
--   Spawn          la longue place : garage d'exposition, machine, portail, marché, cercle
--                  d'apparition, ligne à damier, route vers la zone de lancer
--   MainAlley      LaunchZone (dépanneuse, vitre) + Zones/Zone1..8 (arche dorée, route, biome)
--   PlayerBases    Base1..6 en rangée derrière la place (circuit, tribunes, arrivée, parking)
--   TrainingArea   la colline d'entraînement (coin avant gauche de l'île)
--   SecretIslet    l'îlot oublié, accessible par des pierres flottantes depuis la colline
--   Sky            nuages et îlots aux anneaux dorés

local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local KitMeta = require(Shared.Config.KitMeta)
local Ambience = require(Shared.Config.Ambience)
local WorldLayout = require(Shared.WorldLayout)
local TrainingConfig = require(Shared.Config.TrainingConfig)
local CarFactory = require(Shared.CarFactory)
local PilotConfig = require(Shared.Config.PilotConfig)
local PilotFactory = require(Shared.PilotFactory)

local Env = require(script.Parent.Env)
local Art = require(Shared.Config.Art)
local Terra = require(script.Parent.Terra)
local VoxelProps = require(script.Parent.VoxelProps)
local VoxelKit = require(script.Parent.VoxelKit)
local TownData = require(script.Parent.TownData) -- généré par blender/town.py
local TownKit = require(script.Parent.TownKit)
local TowTruck = require(script.Parent.TowTruck) -- pièces Blender de la ville (ServerStorage.TownKit)

local WorldBuilder = {}

local C = Color3.fromRGB
local V = Vector3.new
local rng = Random.new(20261214) -- graine fixe : la map est identique à chaque démarrage

local HALF = WorldLayout.ISLAND_HALF
local AHALF = WorldLayout.ALLEY_HALF
local FRONT_Z = WorldLayout.ALLEY_START_Z
local BACK_Z = WorldLayout.ISLAND_BACK_Z
local SKY_HALF = 84

local BASE_COLORS = {
	C(255, 90, 90), C(255, 170, 50), C(90, 210, 110),
	C(70, 190, 255), C(160, 110, 255), C(255, 110, 190),
}
WorldBuilder.BASE_COLORS = BASE_COLORS

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

type KitProps = { collide: boolean?, tint: Color3?, shadow: boolean? }

-- Pose un modèle du kit ; sans kit, un bloc de même encombrement le remplace.
local function kit(parent: Instance, name: string, cf: CFrame, scale: number?, props: KitProps?, fallback: Color3?): Model?
	-- Posé au sol : suit le relief (dune, éboulis)
	if math.abs(cf.Y) < 1 then
		local h = Terra.heightAt(cf.X, cf.Z)
		if h > 0.2 then
			cf += V(0, h, 0)
		end
	end
	-- Tout le décor est en blocs à studs : végétation et clôtures (VoxelProps), bâtiments et
	-- grands décors (VoxelKit). Le kit Blender ne sert plus que de secours.
	local tint = (props and props.tint) or fallback
	local voxel = VoxelProps.builder(name)
	if voxel then
		return voxel(parent, cf, scale or 1, tint)
	end
	local building = VoxelKit.builder(name)
	if building then
		return building(parent, cf, scale or 1, tint, props ~= nil and props.collide == true)
	end
	local m = Env.kit(parent, name, cf, scale, props)
	if m then
		return m
	end
	local meta = (KitMeta :: any)["Env_" .. name]
	if meta then
		local size = meta.size * (scale or 1)
		Env.deco(parent, size, cf * CFrame.new(0, size.Y / 2, 0), fallback or C(200, 200, 205))
	end
	return nil
end

local function faceTo(p: Vector3, target: Vector3): CFrame
	return CFrame.lookAt(p, V(target.X, p.Y, target.Z))
end

local function yaw(p: Vector3, angle: number): CFrame
	return CFrame.new(p) * CFrame.Angles(0, angle, 0)
end

local function side(): number
	return if rng:NextNumber() < 0.5 then -1 else 1
end

local function gui(part: BasePart, face: Enum.NormalId, canvas: Vector2): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.CanvasSize = canvas
	g.LightInfluence = 0.2
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.Parent = part
	return g
end

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3?, font: Enum.Font?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.Font = font or Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = C(30, 30, 40)
	stroke.Parent = t
	return t
end

------------------------------------------------------------------ bords de l'île
-- Mur invisible (sécurité au bord de l'île)
local function wall(parent: Instance, a: Vector3, b: Vector3, height: number)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local p = Env.part(parent, V(1, height, len), CFrame.lookAt(mid, b) * CFrame.new(0, height / 2, 0), C(255, 255, 255), Enum.Material.SmoothPlastic, { Transparency = 1, CanQuery = false })
	p.Name = "EdgeWall"
	p.CastShadow = false
end

-- Clôtures blanches du kit le long d'un segment ; `skip(p)` saute des morceaux (passages…)
local function fenceLine(parent: Instance, a: Vector3, b: Vector3, scale: number, skip: ((p: Vector3) -> boolean)?)
	local len = (b - a).Magnitude
	local piece = 6.6 * scale
	local n = math.max(1, math.floor(len / piece))
	local dir = (b - a).Unit
	for i = 0, n - 1 do
		local p = a + dir * (piece * (i + 0.5))
		if not (skip and skip(p)) then
			kit(parent, "Fence", CFrame.lookAt(p, p + dir) * CFrame.Angles(0, math.pi / 2, 0), scale, nil, C(245, 245, 245))
		end
	end
end

------------------------------------------------------------------ placement des décors
-- Disperse des modèles sans chevauchement, des deux côtés de la route.
-- xMin..xMax : distance à l'axe de la route ; r : rayon occupé à l'échelle maximale.
type Item = { name: string, s0: number, s1: number, count: number, r: number, xMin: number, xMax: number, face: boolean?, collide: boolean? }
type Placer = { taken: { { p: Vector3, r: number } }, zNear: number, zFar: number, f: Instance }

local function newPlacer(f: Instance, zNear: number, zFar: number): Placer
	return { taken = {}, zNear = zNear, zFar = zFar, f = f }
end

local function isFree(pl: Placer, p: Vector3, r: number): boolean
	for _, t in pl.taken do
		if V(t.p.X - p.X, 0, t.p.Z - p.Z).Magnitude < t.r + r then
			return false
		end
	end
	return true
end

local function reserve(pl: Placer, p: Vector3, r: number)
	table.insert(pl.taken, { p = p, r = r })
end

local function spot(pl: Placer, r: number, xMin: number, xMax: number, s: number?): Vector3?
	for _ = 1, 30 do
		local sd = s or side()
		local p = V(sd * rng:NextNumber(xMin, xMax), 0, rng:NextNumber(pl.zFar + r * 0.6, pl.zNear - r * 0.6))
		if isFree(pl, p, r) then
			reserve(pl, p, r)
			return p
		end
	end
	return nil
end

local function scatter(pl: Placer, items: { Item })
	for _, it in items do
		for i = 1, it.count do
			local s = rng:NextNumber(it.s0, it.s1)
			local p = spot(pl, it.r * s / it.s1, it.xMin, it.xMax, if i % 2 == 0 then 1 else -1)
			if p then
				local cf = if it.face then faceTo(p, V(0, 0, p.Z + rng:NextNumber(-20, 20))) else yaw(p, rng:NextNumber(0, math.pi * 2))
				kit(pl.f, it.name, cf, s, { collide = it.collide })
			end
		end
	end
end

-- Tache de sol : repeint la surface du Terrain (sable, lave figée, mousse…)
local function patch(_parent: Instance, p: Vector3, size: Vector2, _color: Color3, _material: Enum.Material, _angle: number?)
	Terra.paint(p, (size.X + size.Y) / 4, _color)
end

-- Nuage en blocs blancs (taille ≈ largeur)
local function cloudBank(parent: Instance, p: Vector3, size: number, _rate: number?)
	VoxelProps.cloud(parent, p, size * 0.6)
end

local function randomPatchPos(pl: Placer, xMin: number, xMax: number): Vector3
	return V(side() * rng:NextNumber(xMin, xMax), 0, rng:NextNumber(pl.zFar, pl.zNear))
end

local function smoke(parent: Instance, cf: CFrame, color: Color3, size: number)
	local host = Env.deco(parent, V(1, 1, 1), cf, C(0, 0, 0))
	host.Name = "SmokeSource"
	host.Transparency = 1
	host.CanCollide = false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color, C(40, 36, 36))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, size * 2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(5, 8)
	e.Rate = 3
	e.Speed = NumberRange.new(4, 7)
	e.SpreadAngle = Vector2.new(14, 14)
	e.Acceleration = V(2, 1, 0)
	e.LightEmission = 0.1
	e.Parent = host
end

-- Lumière ponctuelle : toujours allumée (lave, cristaux) ou seulement la nuit
local function glowLight(parent: BasePart, color: Color3, range: number, brightness: number, always: boolean?)
	if always then
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range
		l.Brightness = brightness
		l.Shadows = false
		l.Parent = parent
	else
		Env.nightLight(parent, "PointLight", color, range, brightness)
	end
end

------------------------------------------------------------------ les 8 biomes
-- Les formations naturelles (mesas, volcans, glaciers, aiguilles, dunes, rochers) sont en Terrain ;
-- la végétation et les objets viennent du kit.
type Biome = { style: string, curb: Color3, lamp: Color3, decorate: (pl: Placer, zone: ZoneConfig.Zone) -> () }

local M = Enum.Material
local BIOMES: { [string]: Biome } = {}

-- Rochers en Terrain répartis sur les bas-côtés
local function rockField(pl: Placer, count: number, s0: number, s1: number, mat: Enum.Material, mat2: Enum.Material?, xMin: number?)
	for _ = 1, count do
		local s = rng:NextNumber(s0, s1)
		local p = spot(pl, s, xMin or 34, 106)
		if p then
			Terra.rocks(p, s, mat, mat2)
		end
	end
end

local function mounds(pl: Placer, count: number, s0: number, s1: number, mat: Enum.Material, stretch: number?)
	for _ = 1, count do
		local p = spot(pl, s0, 38, 104)
		if p then
			Terra.mound(p, rng:NextNumber(s0, s1), mat, stretch)
		end
	end
end

BIOMES.desert = {
	style = "desert", curb = C(196, 170, 136), lamp = C(255, 214, 160),
	decorate = function(pl: Placer, _zone: ZoneConfig.Zone)
		local st = Terra.STYLES.desert
		-- Grandes mesas de grès contre les falaises, plus petites buttes, cheminées de fée
		for _, sd in { -1, 1 } do
			local p = V(sd * rng:NextNumber(86, 94), 0, rng:NextNumber(pl.zFar + 34, pl.zNear - 34))
			reserve(pl, p, 30)
			Terra.mesa(p, rng:NextNumber(18, 24), rng:NextNumber(30, 42), st)
		end
		for _ = 1, 2 do
			local p = spot(pl, 16, 62, 96)
			if p then
				Terra.mesa(p, rng:NextNumber(9, 13), rng:NextNumber(14, 22), st)
			end
		end
		for _ = 1, 6 do
			local p = spot(pl, 6, 44, 100)
			if p then
				Terra.hoodoo(p, rng:NextNumber(10, 20), M.Sandstone, M.Rock)
			end
		end
		rockField(pl, 9, 2.5, 6, M.Sandstone, M.Rock)
		mounds(pl, 8, 8, 16, M.Sand, 2)
		scatter(pl, {
			{ name = "Cactus", s0 = 1, s1 = 1.6, count = 16, r = 4, xMin = 34, xMax = 104 },
		})
	end,
}

BIOMES.ice = {
	style = "ice", curb = C(200, 208, 216), lamp = C(200, 228, 255),
	decorate = function(pl: Placer, zone: ZoneConfig.Zone)
		-- Parois de glacier tournées vers la route
		for _, sd in { -1, 1 } do
			for _ = 1, 2 do
				local p = spot(pl, 22, 86, 98, sd)
				if p then
					Terra.glacier(p, rng:NextNumber(20, 28), V(-sd, 0, 0))
				end
			end
		end
		-- Lac gelé et son bonhomme de neige
		local sd = if zone.index % 2 == 0 then 1 else -1
		local lake = V(sd * 60, 0, (pl.zNear + pl.zFar) / 2)
		reserve(pl, lake, 24)
		Terra.frozenLake(lake, 20)
		kit(pl.f, "Snowman", faceTo(lake + V(-sd * 26, 0, 10), V(0, 0, lake.Z)), 1.3)
		for _ = 1, 5 do
			local p = spot(pl, 8, 38, 100)
			if p then
				Terra.iceChunks(p, rng:NextNumber(4, 8))
			end
		end
		mounds(pl, 10, 6, 13, M.Snow, 1.8)
		rockField(pl, 5, 2.5, 5, M.Rock, M.Snow)
		scatter(pl, {
			{ name = "SnowPine", s0 = 1, s1 = 1.7, count = 24, r = 5, xMin = 36, xMax = 104 },
		})
	end,
}

BIOMES.volcano = {
	style = "volcano", curb = C(110, 104, 100), lamp = C(255, 160, 90),
	decorate = function(pl: Placer, _zone: ZoneConfig.Zone)
		local mid = (pl.zNear + pl.zFar) / 2
		for _, sd in { -1, 1 } do
			local s = if sd < 0 then 1.6 else 1.35
			local p = V(sd * (if sd < 0 then 78 else 84), 0, mid + sd * 18)
			reserve(pl, p, 38 * s / 1.6)
			local crater = Terra.volcano(p, 24 * s, 26 * s)
			smoke(pl.f, CFrame.new(crater + V(0, 3, 0)), C(130, 120, 116), 12)
			-- Bain de lave incandescent au fond du cratère
			local pool = Env.deco(pl.f, V(1, 6 * s, 6 * s), CFrame.new(crater + V(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), C(255, 110, 30), Enum.Material.Neon, Enum.PartType.Cylinder)
			pool.Name = "LavaPool"
			-- Lueur limitée au cratère (une grande portée teinterait tout le volcan en orange)
			glowLight(pool, C(255, 120, 40), 16, 2, true)
			-- Coulée de lave figée jusqu'au bord de la route
			for k = 0, 6 do
				local q = p - V(sd * (22 * s + k * 6), 0, math.sin(k * 1.3) * 6)
				Terra.paint(q, 5 - k * 0.3, C(255, 120, 40))
			end
		end
		rockField(pl, 12, 2.5, 6, M.Slate, M.Rock)
		for _ = 1, 8 do
			patch(pl.f, randomPatchPos(pl, 34, 104), Vector2.new(rng:NextNumber(10, 20), rng:NextNumber(8, 16)), C(48, 38, 38), M.CrackedLava)
		end
		-- Fumerolles
		for _ = 1, 4 do
			local p = spot(pl, 4, 40, 100)
			if p then
				Terra.rocks(p, 2.5, M.Slate)
				smoke(pl.f, CFrame.new(p + V(0, 1.5, 0)), C(170, 164, 160), 3)
			end
		end
	end,
}

BIOMES.mushroom = {
	style = "mushroom", curb = C(150, 142, 130), lamp = C(170, 255, 230),
	decorate = function(pl: Placer, _zone: ZoneConfig.Zone)
		mounds(pl, 8, 8, 15, M.LeafyGrass, 1.6)
		rockField(pl, 8, 2.5, 5.5, M.Rock, M.Slate)
		scatter(pl, {
			{ name = "Mushroom", s0 = 1.8, s1 = 2.7, count = 8, r = 15, xMin = 44, xMax = 98, collide = true },
			{ name = "Palm", s0 = 1.1, s1 = 1.5, count = 6, r = 8, xMin = 40, xMax = 102 },
			{ name = "MushroomSmall", s0 = 1, s1 = 1.6, count = 14, r = 6, xMin = 34, xMax = 104 },
			{ name = "Crystal", s0 = 1.6, s1 = 2.6, count = 10, r = 4, xMin = 34, xMax = 104 },
		})
		-- Spores lumineuses
		for _, sd in { -1, 1 } do
			Env.mist(pl.f, CFrame.new(sd * 70, 6, (pl.zNear + pl.zFar) / 2), V(60, 8, 100), C(170, 255, 230), 4)
		end
	end,
}

BIOMES.candy = {
	style = "candy", curb = C(236, 230, 232), lamp = C(255, 200, 230),
	decorate = function(pl: Placer, _zone: ZoneConfig.Zone)
		-- Collines de sucre (sel rosé et calcaire) contre les bords
		for _, sd in { -1, 1 } do
			for _ = 1, 2 do
				local p = spot(pl, 16, 88, 98, sd)
				if p then
					Terra.mesa(p, rng:NextNumber(10, 14), rng:NextNumber(12, 20), Terra.STYLES.candy)
				end
			end
		end
		mounds(pl, 8, 8, 14, M.Salt, 1.5)
		scatter(pl, {
			{ name = "Cupcake", s0 = 1.8, s1 = 2.4, count = 6, r = 13, xMin = 46, xMax = 96, collide = true },
			{ name = "GingerHouse", s0 = 1.2, s1 = 1.5, count = 4, r = 12, xMin = 40, xMax = 84, face = true, collide = true },
			{ name = "Lollipop", s0 = 1.2, s1 = 1.8, count = 12, r = 4, xMin = 34, xMax = 104 },
			{ name = "CandyCane", s0 = 1.2, s1 = 1.7, count = 12, r = 3, xMin = 34, xMax = 104 },
		})
		local pastel = { C(236, 120, 160), C(120, 190, 236), C(240, 210, 110), C(170, 140, 230), C(130, 210, 160) }
		for _ = 1, 10 do
			local p = spot(pl, 3, 34, 104)
			if p then
				local s = rng:NextNumber(2.4, 4)
				local ball = Env.deco(pl.f, V(s, s, s), CFrame.new(p + V(0, s / 2, 0)), pastel[rng:NextInteger(1, #pastel)], M.Plastic, Enum.PartType.Ball)
				ball.Name = "Gumball"
			end
		end
	end,
}

BIOMES.ruins = {
	style = "ruins", curb = C(170, 164, 146), lamp = C(255, 220, 160),
	decorate = function(pl: Placer, _zone: ZoneConfig.Zone)
		-- Colonnade le long de la route (certaines colonnes sont tombées)
		for _, sd in { -1, 1 } do
			local z = pl.zNear - 12
			while z > pl.zFar + 10 do
				local p = V(sd * 40, 0, z)
				reserve(pl, p, 4)
				if rng:NextNumber() < 0.25 then
					Env.deco(pl.f, V(5.2, 2.2, 5.2), yaw(p + V(0, 1.1, 0), 0), C(170, 164, 146), M.Cobblestone)
					Env.deco(pl.f, V(9, 2.4, 2.4), CFrame.new(p + V(sd * 6, 1.2, rng:NextNumber(-2, 2))) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0), C(196, 190, 172), M.Limestone, Enum.PartType.Cylinder)
				else
					kit(pl.f, "Column", yaw(p, rng:NextNumber(0, 6)), if rng:NextNumber() < 0.3 then 0.8 else 1.2)
				end
				z -= 14
			end
		end
		mounds(pl, 6, 8, 14, M.Grass, 1.8)
		scatter(pl, {
			{ name = "RuinArch", s0 = 1.4, s1 = 1.8, count = 4, r = 14, xMin = 56, xMax = 96, face = true },
			{ name = "RuinWall", s0 = 1, s1 = 1.4, count = 6, r = 12, xMin = 52, xMax = 100 },
			{ name = "DeadTree", s0 = 1.2, s1 = 1.7, count = 10, r = 6, xMin = 48, xMax = 104 },
		})
		rockField(pl, 8, 2.5, 5, M.Rock, M.Limestone, 48)
		for _ = 1, 8 do
			patch(pl.f, randomPatchPos(pl, 48, 104), Vector2.new(rng:NextNumber(10, 20), rng:NextNumber(10, 20)), C(150, 146, 130), M.Cobblestone)
		end
	end,
}

BIOMES.night = {
	style = "night", curb = C(96, 100, 120), lamp = C(190, 200, 255),
	decorate = function(pl: Placer, _zone: ZoneConfig.Zone)
		-- Aiguilles rocheuses, cristaux dorés à leur sommet
		for _, sd in { -1, 1 } do
			for _ = 1, 3 do
				local p = spot(pl, 16, 76, 98, sd)
				if p then
					local tip = Terra.spire(p, rng:NextNumber(32, 50), rng:NextNumber(7, 11), M.Slate, M.Asphalt)
					kit(pl.f, "GoldCrystal", yaw(tip - V(0, 2, 0), rng:NextNumber(0, 6)), rng:NextNumber(1.6, 2.4))
				end
			end
		end
		scatter(pl, {
			{ name = "GoldCrystal", s0 = 1.6, s1 = 2.6, count = 14, r = 4, xMin = 34, xMax = 104 },
			{ name = "Crystal", s0 = 1.2, s1 = 1.8, count = 6, r = 4, xMin = 34, xMax = 104 },
			{ name = "DeadTree", s0 = 1, s1 = 1.4, count = 4, r = 5, xMin = 40, xMax = 100 },
		})
		rockField(pl, 8, 2.5, 5.5, M.Slate, M.Asphalt)
		-- Lucioles qui flottent
		for _ = 1, 50 do
			local p = V(rng:NextNumber(-AHALF, AHALF), rng:NextNumber(2, 14), rng:NextNumber(pl.zFar, pl.zNear))
			if math.abs(p.X) > 30 then
				local fly = Env.deco(pl.f, V(0.35, 0.35, 0.35), CFrame.new(p), C(255, 236, 150), M.Neon, Enum.PartType.Ball)
				Env.tag(fly, "Bob")
				fly:SetAttribute("BobHeight", rng:NextNumber(0.6, 1.6))
				fly:SetAttribute("BobSpeed", rng:NextNumber(0.4, 0.9))
			end
		end
		for _ = 1, 4 do
			local p = spot(pl, 3, 40, 90)
			if p then
				local g = Env.deco(pl.f, V(1.2, 1.2, 1.2), CFrame.new(p + V(0, 1, 0)), C(255, 220, 120), M.Neon, Enum.PartType.Ball)
				glowLight(g, C(255, 210, 120), 22, 1.5, true)
			end
		end
	end,
}

BIOMES.sky = {
	style = "sky", curb = C(230, 222, 200), lamp = C(255, 236, 170),
	decorate = function(pl: Placer, _zone: ZoneConfig.Zone)
		-- Colonnes le long de la route
		for _, sd in { -1, 1 } do
			local z = pl.zNear - 20
			while z > pl.zFar + 30 do
				local p = V(sd * 38, 0, z)
				reserve(pl, p, 4)
				kit(pl.f, "Column", yaw(p, 0), 1.1)
				z -= 22
			end
		end
		-- Temple au bout de la route, rayon de lumière au-dessus
		local templeP = V(0, 0, WorldLayout.ALLEY_END_Z + 8)
		reserve(pl, templeP, 30)
		kit(pl.f, "Temple", faceTo(templeP, V(0, 0, 0)), 1.5, { collide = true })
		local beam = Env.deco(pl.f, V(400, 18, 18), CFrame.new(templeP + V(0, 230, 0)) * CFrame.Angles(0, 0, math.rad(90)), C(255, 236, 170), M.Neon, Enum.PartType.Cylinder)
		beam.Transparency = 0.86
		beam.CastShadow = false
		rockField(pl, 6, 2, 4, M.Limestone, M.Rock)
		for _, sd in { -1, 1 } do
			cloudBank(pl.f, V(sd * 60, -6, (pl.zNear + pl.zFar) / 2), 50, 0.3)
		end
		scatter(pl, {
			{ name = "GoldCrystal", s0 = 1.4, s1 = 2, count = 6, r = 4, xMin = 34, xMax = 70 },
		})
	end,
}

------------------------------------------------------------------ zones de la route
local function rarityLine(zone: ZoneConfig.Zone): string
	local parts = {}
	for _, r in RarityConfig.list do
		local odds = zone.odds[r.id]
		if odds and odds >= 5 then
			table.insert(parts, string.format("%s %g%%", r.name, odds))
		end
	end
	return table.concat(parts, "  ·  ")
end

local function upper(s: string): string
	local u = string.upper(s)
	for _, pair in { { "é", "É" }, { "è", "È" }, { "ê", "Ê" }, { "à", "À" }, { "î", "Î" }, { "ô", "Ô" } } do
		u = string.gsub(u, pair[1], pair[2])
	end
	return u
end

-- Arche dorée d'entrée de zone, avec panneau suspendu (nom + chances) et ligne au sol.
local function gate(f: Instance, zone: ZoneConfig.Zone, z: number)
	local cf = CFrame.new(0, 0, z)
	local title = string.format("%d · %s", zone.index, upper(zone.name))
	local arch = kit(f, "GoldArch", cf, 1, { collide = false })
	if not arch then
		Env.arch(f, cf, zone.color, title, rarityLine(zone))
		return
	end
	arch:SetAttribute("Zone", zone.index)
	local sign = Env.part(f, V(34, 7, 0.8), cf * CFrame.new(0, 27, 0), zone.color:Lerp(C(30, 30, 40), 0.35), Enum.Material.SmoothPlastic, { CanCollide = false })
	sign.Name = "ZoneSign"
	Env.deco(f, V(35, 0.6, 1), cf * CFrame.new(0, 30.7, 0), C(255, 214, 90), Enum.Material.Metal)
	Env.deco(f, V(35, 0.6, 1), cf * CFrame.new(0, 23.3, 0), C(255, 214, 90), Enum.Material.Metal)
	for _, x in { -12, 12 } do
		Env.deco(f, V(0.3, 6, 0.3), cf * CFrame.new(x, 33.6, 0), C(60, 60, 70), Enum.Material.Metal)
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = gui(sign, face, Vector2.new(1020, 210))
		label(g, title, UDim2.fromScale(0.96, 0.6), UDim2.fromScale(0.02, 0.04))
		label(g, rarityLine(zone), UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.05, 0.66), zone.color:Lerp(Color3.new(1, 1, 1), 0.6), Enum.Font.GothamBold)
	end
	local mark = Env.part(f, V(WorldLayout.ROAD_HALF * 2, 0.26, 2.4), CFrame.new(0, 0.33, z), zone.color, Enum.Material.Neon, { CanCollide = false, CanQuery = false })
	mark.Name = "ZoneLine"
	mark.CastShadow = false
end

-- Route : asphalte, lignes, bordures aux couleurs de la zone, chevrons et lampadaires.
local function road(f: Instance, zNear: number, zFar: number, biome: Biome, zone: ZoneConfig.Zone)
	local len = zNear - zFar
	local zMid = (zNear + zFar) / 2
	local rh, wh = WorldLayout.ROAD_HALF, WorldLayout.WALK_HALF
	local r = Env.part(f, V(rh * 2, 0.4, len), CFrame.new(0, 0.2, zMid), C(62, 64, 74), Enum.Material.Asphalt)
	r.Name = "Road"
	for i = 0, math.floor(len / 12) - 1 do
		Env.deco(f, V(0.7, 0.42, 6), CFrame.new(0, 0.22, zNear - 6 - i * 12), C(255, 226, 110)).CastShadow = false
	end
	for _, x in { -rh + 1.2, rh - 1.2 } do
		Env.deco(f, V(0.6, 0.42, len), CFrame.new(x, 0.22, zMid), C(245, 245, 245)).CastShadow = false
	end
	for _, sd in { -1, 1 } do
		Env.part(f, V(wh - rh, 0.8, len), CFrame.new(sd * (rh + wh) / 2, 0.4, zMid), biome.curb, Enum.Material.Concrete)
		for i = 0, math.floor(len / 8) - 1, 2 do
			Env.deco(f, V(1, 0.84, 4), CFrame.new(sd * (rh + 0.5), 0.42, zNear - 4 - i * 8), zone.color).CastShadow = false
		end
	end
	-- Chevrons qui pointent vers le bout de la route
	for i = 1, 2 do
		local z = zNear - len * i / 3
		for _, sd in { -1, 1 } do
			local arm = Env.deco(f, V(1.2, 0.43, 7), CFrame.new(sd * 2.4, 0.22, z) * CFrame.Angles(0, sd * math.rad(-40), 0), C(255, 255, 255))
			arm.CastShadow = false
		end
	end
	-- Lampadaires en quinconce
	local i = 0
	local z = zNear - 30
	while z > zFar + 10 do
		local sd = if i % 2 == 0 then -1 else 1
		Env.lamp(f, CFrame.new(sd * (wh + 2), 0, z) * CFrame.Angles(0, if sd > 0 then 0 else math.pi, 0), biome.lamp, 1.2)
		z -= 30
		i += 1
	end
end

-- Bornes de chaque zone sur l'île : la 1re commence à la vitre, la 7e va jusqu'au bout de la
-- grande île, la 8e occupe l'île céleste.
local function zoneBounds(index: number): (number, number)
	local zNear, zFar = WorldLayout.zoneSpan(index)
	if index == 1 then
		zNear = FRONT_Z
	end
	if index == ZoneConfig.count - 1 then
		zFar = WorldLayout.MAIN_END_Z
	end
	if index == ZoneConfig.count then
		zNear, zFar = WorldLayout.SKY_START_Z, WorldLayout.ALLEY_END_Z - 16
	end
	return zNear, zFar
end

local function buildZone(zonesFolder: Instance, island: Instance, zone: ZoneConfig.Zone): Folder
	local f = folder(zonesFolder, "Zone" .. zone.index)
	f:SetAttribute("ZoneId", zone.id)
	local biome = BIOMES[zone.theme] or BIOMES.desert
	local zNear, zFar = zoneBounds(zone.index)
	local isSky = zone.index == ZoneConfig.count

	road(f, zNear, if isSky then WorldLayout.ALLEY_END_Z + 30 else zFar, biome, zone)
	local zGate = WorldLayout.zoneSpan(zone.index)
	gate(f, zone, zGate)

	local pl = newPlacer(f, zNear - 6, zFar + 6)
	for _, sd in { -1, 1 } do
		reserve(pl, V(sd * 30, 0, zGate), 9)
	end
	biome.decorate(pl, zone)
	return f
end

-- Pont doré entre la grande île et l'île céleste
local function skyBridge(f: Instance)
	local z0, z1 = WorldLayout.MAIN_END_Z, WorldLayout.SKY_START_Z
	local len = z0 - z1
	local mid = (z0 + z1) / 2
	local wh = WorldLayout.WALK_HALF
	Env.part(f, V(wh * 2, 3, len + 2), CFrame.new(0, -1.5, mid), C(244, 244, 252), Enum.Material.Marble)
	Env.part(f, V(WorldLayout.ROAD_HALF * 2, 0.4, len + 2), CFrame.new(0, 0.2, mid), C(62, 64, 74), Enum.Material.Asphalt).Name = "Road"
	for _, sd in { -1, 1 } do
		Env.deco(f, V(1.2, 3, len + 2), CFrame.new(sd * wh, 1.5, mid), C(255, 214, 110), Enum.Material.Metal)
	end
	cloudBank(f, V(0, -14, mid), 60, 0.3)
end

------------------------------------------------------------------ zone de lancer
local function infoBoard(parent: Instance, cf: CFrame, title: string, lines: { string }, color: Color3): Part
	local w, h = 22, 13
	local board = Env.part(parent, V(w, h, 0.8), cf * CFrame.new(0, 3 + h / 2, 0), C(36, 40, 54), Enum.Material.SmoothPlastic, { CanCollide = false })
	board.Name = "InfoBoard"
	Env.deco(parent, V(w + 1, 1, 1.2), cf * CFrame.new(0, 3 + h + 0.4, 0), color, Enum.Material.Metal)
	for _, x in { -w / 2 + 1.5, w / 2 - 1.5 } do
		Env.deco(parent, V(0.8, 3.4, 0.8), cf * CFrame.new(x, 1.7, 0), C(60, 64, 78), Enum.Material.Metal)
	end
	local g = gui(board, Enum.NormalId.Front, Vector2.new(880, 520))
	label(g, title, UDim2.fromScale(0.94, 0.24), UDim2.fromScale(0.03, 0.03), color)
	for i, line in lines do
		local t = label(g, line, UDim2.fromScale(0.9, 0.18), UDim2.fromScale(0.05, 0.08 + i * 0.22), nil, Enum.Font.GothamBold)
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	-- Dos du panneau : le nom du jeu plutôt qu'une grande face vide
	local back = gui(board, Enum.NormalId.Back, Vector2.new(880, 520))
	label(back, "THROW THE CAR", UDim2.fromScale(0.94, 0.34), UDim2.fromScale(0.03, 0.2), color)
	label(back, "Lance ton crochet, attrape une voiture !", UDim2.fromScale(0.9, 0.16), UDim2.fromScale(0.05, 0.62), nil, Enum.Font.GothamBold)
	return board
end

local function buildLaunchZone(alley: Instance)
	local launch = folder(alley, "LaunchZone")
	local r = WorldLayout.LAUNCH_ZONE
	local cz = (r.minZ + r.maxZ) / 2
	local width = r.maxX - r.minX
	local pad = Env.part(launch, V(width, 0.5, r.maxZ - r.minZ), CFrame.new(0, 0.25, cz), C(255, 196, 60), Enum.Material.DiamondPlate)
	pad.Name = "LaunchPad"
	local n = 15
	for i = 0, n - 1 do
		local x = r.minX + (i + 0.5) * width / n
		Env.deco(launch, V(width / n, 0.54, 2), CFrame.new(x, 0.28, r.maxZ - 1), if i % 2 == 0 then C(30, 30, 36) else C(255, 210, 50)).CastShadow = false
	end
	local line = Env.deco(launch, V(width, 0.6, 0.8), CFrame.new(0, 0.32, WorldLayout.LAUNCH_Z), C(255, 255, 255), Enum.Material.Neon)
	line.Name = "LaunchLine"
	line.CastShadow = false
	-- Vitre de sécurité sur toute la largeur des zones (on ne peut pas y entrer à pied)
	local glassZ = WorldLayout.LAUNCH_Z - 3.5
	local glass = Env.part(launch, V(AHALF * 2, 10, 0.6), CFrame.new(0, 5, glassZ), C(200, 235, 255), Enum.Material.Glass, { Transparency = 0.8, CanQuery = false })
	glass.Name = "SafetyGlass"
	glass.CastShadow = false
	Env.deco(launch, V(width + 4, 0.6, 1), CFrame.new(0, 10.2, glassZ), C(255, 196, 60), Enum.Material.Metal)
	for _, x in { -width / 2 - 2, width / 2 + 2 } do
		Env.deco(launch, V(1, 10.4, 1), CFrame.new(x, 5.2, glassZ), C(255, 196, 60), Enum.Material.Metal)
	end
	-- La dépanneuse (le héros de la map) et le panneau d'affichage, comme sur la référence
	-- Cabine tournée vers la place, la grue et le crochet au-dessus de la route
	local towCf = CFrame.lookAt(V(46, 0, -96), V(46, 0, 0))
	-- Dépanneuse Blender (TowTruck, ServerStorage.TowTruckKit) ; sinon l'ancienne en blocs
	local tow = if TowTruck.available() then TowTruck.build(launch, towCf) else kit(launch, "TowTruck", towCf, 1.4, { collide = true }, C(255, 200, 40))
	if tow then
		-- Envoyée entière et jamais retirée par le streaming : chaque client la cache et l'anime
		-- lui-même (Controllers/ThrowScene, sa dépanneuse n'apparaît que sur la plateforme)
		tow.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
	local s = 1.5
	local bb = CFrame.lookAt(V(-50, 0, -100), V(-50, 0, 0))
	kit(launch, "Billboard", bb, s, { collide = true })
	local face = Env.part(launch, V(12.6 * s, 5.6 * s, 0.1), bb * CFrame.new(0, 13 * s, -0.62 * s), C(255, 210, 60), Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false })
	face.Name = "BillboardFace"
	face.Transparency = 0
	local g = gui(face, Enum.NormalId.Front, Vector2.new(700, 310))
	label(g, "THROW THE CAR", UDim2.fromScale(0.94, 0.5), UDim2.fromScale(0.03, 0.06), C(255, 90, 60))
	label(g, "Lance ton crochet, attrape une voiture !", UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.05, 0.62), nil, Enum.Font.GothamBold)
	-- Panneau du mécanisme (les 3 étapes de la référence)
	infoBoard(launch, CFrame.lookAt(V(-46, 0, -80), V(-46, 0, 40)), "COMMENT JOUER", {
		"1. Lance le crochet !",
		"2. Traction & jauge",
		"3. Garde ou relâche la voiture",
	}, C(255, 196, 60))
	-- Treuils de part et d'autre de la ligne
	for _, x in { -26, 26 } do
		local w = Env.model(launch, "Winch")
		Env.part(w, V(6, 2, 6), CFrame.new(x, 1, -104), C(60, 64, 78), Enum.Material.Metal)
		Env.part(w, V(5, 4.4, 4.4), CFrame.new(x, 4.2, -104) * CFrame.Angles(0, 0, math.rad(90)), C(255, 196, 60), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
		Env.deco(w, V(5.2, 3.4, 3.4), CFrame.new(x, 4.2, -104) * CFrame.Angles(0, 0, math.rad(90)), C(45, 45, 50), Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	Env.lamp(launch, CFrame.new(-33, 0, -90) * CFrame.Angles(0, math.pi, 0), C(255, 220, 150))
	Env.lamp(launch, CFrame.new(33, 0, -90), C(255, 220, 150))
end

local function buildAlley(map: Instance, island: Instance): Folder
	local alley = folder(map, "MainAlley")
	buildLaunchZone(alley)
	local zones = folder(alley, "Zones")
	for _, zone in ZoneConfig.list do
		buildZone(zones, island, zone)
	end
	skyBridge(alley)
	return alley
end

------------------------------------------------------------------ la ville du spawn (hub)
-- Plan du spawn (vue de dessus, la route des zones partant vers -Z) : les 6 circuits en rangée à
-- l'arrière, la ville devant eux (blocs générés par blender/town.py). De -X à +X, au centre de
-- pâtés de maisons : le garage d'exposition, la machine, le portail, le marché. On apparaît dans
-- le parc à fontaine ; la rue centrale (x = 0) descend vers la zone de lancer.
local HILL = { x0 = -HALF, x1 = -HALF + 90, z0 = FRONT_Z + 10, z1 = -46 }
-- Bâtiments de jeu : au centre des pâtés réservés de la ville (rangée entre la rue du milieu et
-- le boulevard), façade vers -Z. Les trottoirs de la ville sont à y = 1 (TOWN_Y).
local ROW_Z = 46
local TOWN_Y = 1
local SPOTS = { garage = -289.5, machine = -174, portal = -58, market = 174 }

-- Tribune du circuit (devant la corniche, à droite de la zone de lancer) : pas d'arbres dessus
local function nearStand(p: Vector3): boolean
	return p.X > 86 and p.X < 146 and p.Z > -102
end

local function onHill(p: Vector3, margin: number): boolean
	return p.X < HILL.x1 + margin and p.Z > HILL.z0 - margin and p.Z < HILL.z1 + margin
end

local B = Terra.block
local STONE = C(196, 190, 176)
local DARK = C(64, 68, 80)

-- Panneau tourné vers l'avant de la place (lisible en arrivant de la route)
local function frontSign(parent: Instance, p: Vector3, text: string, color: Color3, width: number?)
	Env.sign(parent, CFrame.lookAt(p, p + V(0, 0, -1)) * CFrame.Angles(0, math.pi, 0), text, color, width)
end

------------------------------------------------------------------ bâtiments de jeu en pièces Blender
-- blender/hubkit.py → ServerStorage.HubKit. Chaque pièce se pose par son origine Blender (base,
-- centre), façade vers -Z. Sans le kit, chaque bâtiment garde sa version en blocs.
local HUBKIT = TownKit.hubAvailable()
local GLASS_FLAG, NEON_FLAG = 2, 1

local function hp(f: Instance, piece: string, cf: CFrame, color: Color3, flags: number?, scale: number?): MeshPart?
	return TownKit.at(f, piece, cf, Vector3.one * (scale or 1), color, flags)
end

-- Texte sur une plaque invisible (enseigne d'un bâtiment du kit)
local function signText(f: Instance, cf: CFrame, size: Vector3, str: string, color: Color3)
	local p = Env.deco(f, size, cf, color, Enum.Material.SmoothPlastic)
	p.Transparency = 1
	p.CastShadow = false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(size.X * 30, size.Y * 30)
	g.LightInfluence = 0.2
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.92, 0.84)
	t.Position = UDim2.fromScale(0.04, 0.08)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = str
	t.TextColor3 = color
	t.Parent = g
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = C(30, 30, 40)
	stroke.Parent = t
end

local function garageBuilding(f: Instance, cf: CFrame)
	local orange = C(240, 140, 50)
	hp(f, "Garage_Body", cf, C(238, 234, 226))
	hp(f, "Garage_Roof", cf, C(70, 74, 88))
	hp(f, "Garage_Trim", cf, orange)
	hp(f, "Garage_Door", cf, C(156, 160, 172))
	hp(f, "Garage_Frame", cf, DARK)
	hp(f, "Garage_Glass", cf, C(170, 210, 240), GLASS_FLAG)
	signText(f, cf * CFrame.new(-6, 17, -14.35), V(17, 2.8, 0.2), "GARAGE", C(255, 255, 255))
	-- lampes au-dessus de la porte, fûts d'huile sur le côté
	for _, lx in { -12, -1 } do
		local l = Env.deco(f, V(1.6, 0.5, 1), cf * CFrame.new(lx, 12.2, -13.8), C(255, 240, 200), Enum.Material.Neon)
		l.CastShadow = false
	end
	for i, dz in { 2, 5 } do
		hp(f, "Garage_Drum", cf * CFrame.new(20.6, 0, dz), if i == 1 then C(220, 60, 50) else C(60, 120, 220))
	end
end

-- Garage d'exposition : bâtiment du kit, Inferno GT (collection, zone 3) sur une plaque tournante, pneus
local function showGarage(hub: Instance, x: number): Model
	local f = Env.model(hub, "ShowGarage")
	local cf = CFrame.lookAt(V(x, 0, ROW_Z + 14), V(x, 0, ROW_Z - 100))
	if HUBKIT then
		garageBuilding(f, cf)
	else
		kit(f, "Garage", cf, 1.5, { collide = true }, C(240, 140, 50))
	end
	local disc = cf * CFrame.new(0, 0, -26)
	Env.part(f, V(1, 22, 22), disc * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), C(70, 74, 88), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	Env.deco(f, V(1.1, 23, 23), disc * CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.rad(90)), C(255, 190, 40), Enum.Material.Neon, Enum.PartType.Cylinder).CastShadow = false
	local ok, car = pcall(CarFactory.build, "inferno_gt", false, false)
	if ok and car then
		car.Name = "ShowCar"
		car:ScaleTo(1.3)
		car:PivotTo(disc * CFrame.new(0, 1.1, 0) * CFrame.Angles(0, math.rad(35), 0))
		car.Parent = f
	end
	for _, dx in { -22, 22 } do
		Env.tires(f, cf * CFrame.new(dx, 0.3, -14))
		Env.tires(f, cf * CFrame.new(dx + 3, 0.3, -17))
	end
	return f
end

-- Machine : corps en blocs, tuyaux rouge et bleu vers deux plateaux lumineux, console
local function machineKit(f: Instance, x: number, z: number)
	local o = CFrame.new(x, 0, z)
	hp(f, "Machine_Base", o, C(150, 154, 166))
	hp(f, "Machine_Body", o, C(120, 124, 136))
	hp(f, "Machine_Roof", o, DARK)
	hp(f, "Machine_Metal", o, C(84, 88, 100))
	hp(f, "Machine_PipeRed", o, C(235, 70, 70))
	hp(f, "Machine_PipeBlue", o, C(70, 150, 255))
	local scr = Env.deco(f, V(8.4, 3.2, 0.2), o * CFrame.new(0, 10, -0.45), C(80, 255, 200), Enum.Material.Neon)
	scr.CastShadow = false
	for _, sd in { -1, 1 } do
		local pc = o * CFrame.new(sd * 9, 1, -9)
		hp(f, "Machine_Pad", pc, C(56, 60, 72))
		local pad = Env.deco(f, V(0.25, 8.2, 8.2), pc * CFrame.new(0, 1.0, 0) * CFrame.Angles(0, 0, math.rad(90)), C(100, 210, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
		pad.CastShadow = false
		if sd > 0 then
			glowLight(pad, C(100, 210, 255), 14, 1.2)
		end
	end
	local cc = o * CFrame.new(-16, 1, -4)
	hp(f, "Machine_Console", cc, C(90, 94, 112))
	Env.deco(f, V(3.4, 0.12, 1.7), cc * CFrame.new(0, 4.62, 0.55) * CFrame.Angles(math.rad(-17.4), 0, 0), C(80, 255, 170), Enum.Material.Neon).CastShadow = false
	for i, bx in { -1.2, 0, 1.2 } do
		Env.deco(f, V(0.4, 0.2, 0.4), cc * CFrame.new(bx, 4.05, -1.0), ({ C(255, 80, 80), C(255, 210, 60), C(90, 230, 120) })[i], Enum.Material.Neon).CastShadow = false
	end
	frontSign(f, V(x + 20, 0.3, ROW_Z - 23), "ATELIER", C(90, 200, 255), 14)
end

local function machine(hub: Instance, x: number): Model
	local f = Env.model(hub, "Machine")
	local z = ROW_Z
	if HUBKIT then
		machineKit(f, x, z)
		return f
	end
	B(f, V(36, 1, 30), CFrame.new(x, 0.5, z), C(150, 154, 166))
	B(f, V(16, 14, 12), CFrame.new(x, 8, z + 6), C(120, 124, 136), { sides = true })
	B(f, V(12, 4, 9), CFrame.new(x, 17, z + 6), DARK)
	B(f, V(2, 6, 2), CFrame.new(x - 3, 22, z + 6), C(90, 94, 106))
	B(f, V(2, 4, 2), CFrame.new(x + 3, 21, z + 6), C(90, 94, 106))
	Env.deco(f, V(8, 3, 0.4), CFrame.new(x, 10, z - 0.2), C(80, 255, 200), Enum.Material.Neon)
	for _, sd in { -1, 1 } do
		local col = if sd < 0 then C(235, 70, 70) else C(70, 150, 255)
		-- Tuyau : sort du flanc, descend, puis rejoint le plateau
		Env.deco(f, V(6, 2, 2), CFrame.new(x + sd * 11, 11, z + 6), col, Enum.Material.SmoothPlastic)
		Env.deco(f, V(2, 10, 2), CFrame.new(x + sd * 13, 6, z + 6), col, Enum.Material.SmoothPlastic)
		Env.deco(f, V(2, 2, 14), CFrame.new(x + sd * 13, 2, z - 1), col, Enum.Material.SmoothPlastic)
		-- Plateau lumineux
		B(f, V(10, 1, 10), CFrame.new(x + sd * 9, 1.5, z - 9), DARK)
		local pad = Env.deco(f, V(8, 0.3, 8), CFrame.new(x + sd * 9, 2.1, z - 9), C(100, 210, 255), Enum.Material.Neon)
		pad.CastShadow = false
		if sd > 0 then
			glowLight(pad, C(100, 210, 255), 14, 1.2)
		end
	end
	-- Console avec écran
	B(f, V(4, 5, 3), CFrame.new(x - 16, 3.5, z - 4), DARK)
	Env.deco(f, V(3.2, 2.2, 0.3), CFrame.new(x - 16, 5, z - 5.6) * CFrame.Angles(math.rad(-15), 0, 0), C(80, 255, 170), Enum.Material.Neon)
	frontSign(f, V(x + 20, 0.3, ROW_Z - 23), "ATELIER", C(90, 200, 255), 14)
	return f
end

-- Portail : estrade à marches, arche en pierre, vortex lumineux tourné vers la route
local function portal(hub: Instance, x: number): Model
	local f = Env.model(hub, "Portal")
	local z = ROW_Z
	local cf = CFrame.new(x, 3, z + 3)
	if HUBKIT then
		local o = CFrame.new(x, 0, z)
		hp(f, "Portal_Dais", o, STONE)
		hp(f, "Portal_Arch", o, C(214, 206, 190))
		hp(f, "Portal_Trim", o, C(176, 168, 152))
		local ring = hp(f, "Portal_Ring", o, C(180, 120, 255), NEON_FLAG)
		if ring then
			ring.CastShadow = false
		end
		for _, sd in { -1, 1 } do
			hp(f, "Portal_Gem", CFrame.new(x + sd * 11, 13.1, z + 1.2), C(190, 120, 255), NEON_FLAG)
		end
		hp(f, "Portal_Gem", CFrame.new(x, 22.9, z + 0.8), C(170, 110, 255), NEON_FLAG, 1.4)
	else
		for i = 0, 2 do
			B(f, V(32 - i * 6, 1, 24 - i * 4), CFrame.new(x, 0.5 + i, z + i), STONE)
		end
		for _, sd in { -1, 1 } do
			B(f, V(4, 18, 4), cf * CFrame.new(sd * 10, 9, 0), C(170, 164, 150), { sides = true })
			B(f, V(6, 2, 6), cf * CFrame.new(sd * 10, 1, 0), C(150, 144, 132))
			Env.deco(f, V(1, 1, 1), cf * CFrame.new(sd * 10, 14, -2.1), C(190, 120, 255), Enum.Material.Neon)
		end
		B(f, V(26, 4, 5), cf * CFrame.new(0, 20, 0), C(170, 164, 150), { sides = true })
		Env.deco(f, V(4, 4, 5.4), cf * CFrame.new(0, 20, 0), C(170, 110, 255), Enum.Material.Neon)
	end
	local vortex = Env.deco(f, V(1, 16, 16), cf * CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0), C(130, 80, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
	vortex.Name = "Vortex"
	vortex.CastShadow = false
	Env.deco(f, V(1.2, 10, 10), cf * CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0), C(90, 200, 255), Enum.Material.Neon, Enum.PartType.Cylinder).CastShadow = false
	Env.deco(f, V(1.4, 4, 4), cf * CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0), C(255, 255, 255), Enum.Material.Neon, Enum.PartType.Cylinder).CastShadow = false
	glowLight(vortex, C(150, 110, 255), 22, 2, true)
	-- Trois pastilles lumineuses à gauche du portail
	for i, col in { C(90, 255, 140), C(90, 200, 255), C(255, 190, 60) } do
		local p = V(x - 24, 0.4, z - 10 + i * 6)
		Env.deco(f, V(0.4, 4.4, 4.4), CFrame.new(p) * CFrame.Angles(0, 0, math.rad(90)), C(60, 64, 76), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		Env.deco(f, V(0.5, 3.2, 3.2), CFrame.new(p + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), col, Enum.Material.Neon, Enum.PartType.Cylinder).CastShadow = false
	end
	return f
end

-- Marché : plancher en bois, trois étals à toile rayée avec leur marchandise
local function market(hub: Instance, x: number): Model
	local f = Env.model(hub, "Market")
	local z = ROW_Z
	local goods = { C(255, 120, 90), C(255, 210, 80), C(120, 220, 120), C(120, 170, 255) }
	if HUBKIT then
		hp(f, "Market_Deck", CFrame.new(x, 0, z), C(176, 126, 84))
		for i, dx in { -14, 0, 14 } do
			local o = CFrame.new(x + dx, 1, z + (if i == 2 then 4 else -2))
			hp(f, "Stall_Wood", o, C(150, 100, 60))
			hp(f, "Stall_CanvasA", o, if i == 2 then C(90, 170, 225) else C(230, 80, 70))
			hp(f, "Stall_CanvasB", o, C(250, 250, 250))
			hp(f, "Stall_Crates", o, C(120, 80, 50))
			hp(f, "Stall_Goods", o, goods[i % #goods + 1])
		end
		frontSign(f, V(x + 20, 0.3, ROW_Z - 23), "MARCHÉ", C(90, 170, 225), 14)
		return f
	end
	B(f, V(44, 1, 28), CFrame.new(x, 0.5, z), C(176, 126, 84))
	local roofs = { C(245, 225, 170), C(90, 170, 225), C(245, 225, 170) }
	for i, dx in { -14, 0, 14 } do
		local cx, cz = x + dx, z + (if i == 2 then 4 else -2)
		B(f, V(10, 3, 3), CFrame.new(cx, 2.5, cz - 3.5), C(150, 100, 60))
		for _, px in { -4.5, 4.5 } do
			for _, pz in { -4.5, 4.5 } do
				B(f, V(1, 9, 1), CFrame.new(cx + px, 5.5, cz + pz), C(120, 80, 50))
			end
		end
		B(f, V(11, 1, 11), CFrame.new(cx, 10.5, cz), roofs[i])
		for k = 0, 2 do
			B(f, V(11.2, 1.2, 1.6), CFrame.new(cx, 10.4, cz - 4 + k * 4), if i == 2 then C(250, 250, 250) else C(230, 80, 70))
		end
		for k = 0, 2 do
			B(f, V(2, 1.4, 2), CFrame.new(cx - 3 + k * 3, 4.7, cz - 3.5), goods[(i + k) % #goods + 1])
		end
		B(f, V(8, 4, 1), CFrame.new(cx, 6, cz + 4.5), C(150, 100, 60))
	end
	frontSign(f, V(x + 20, 0.3, ROW_Z - 23), "MARCHÉ", C(90, 170, 225), 14)
	return f
end

-- Chariot de glaces (près de la fontaine du parc)
local function iceCreamCart(f: Instance, cf: CFrame)
	if HUBKIT then
		hp(f, "Cart_Body", cf, C(250, 250, 250))
		hp(f, "Cart_Metal", cf, C(150, 154, 166))
		hp(f, "Cart_ParasolA", cf, C(255, 140, 180))
		hp(f, "Cart_ParasolB", cf, C(250, 250, 250))
		hp(f, "Cart_Cones", cf, C(222, 160, 90))
		hp(f, "Cart_Scoops", cf, C(255, 190, 210))
		return
	end
	B(f, V(6, 3, 3), cf * CFrame.new(0, 2.4, 0), C(250, 250, 250))
	B(f, V(6.2, 0.6, 3.2), cf * CFrame.new(0, 1.1, 0), C(255, 140, 180))
	for _, x in { -2, 2 } do
		Env.deco(f, V(0.6, 1.8, 1.8), cf * CFrame.new(x, 0.9, -1.7) * CFrame.Angles(0, math.rad(90), 0), C(40, 40, 46), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	end
	B(f, V(0.4, 5, 0.4), cf * CFrame.new(0, 6.4, 0), C(200, 200, 210))
	for i, col in { C(255, 120, 160), C(250, 250, 250), C(255, 120, 160), C(250, 250, 250) } do
		B(f, V(7 - i * 1.4, 0.6, 7 - i * 1.4), cf * CFrame.new(0, 8.6 + i * 0.6, 0), col)
	end
	for i, col in { C(255, 200, 220), C(170, 240, 200), C(255, 230, 150) } do
		B(f, V(1, 1, 1), cf * CFrame.new(-2.6 + i * 1.3, 4.4, 0), col)
	end
end

------------------------------------------------------------------ ville (générée dans Blender)
-- blender/town.py construit la ville en blocs, en fait les rendus Cycles et écrit TownData.luau.
-- Ici chaque bloc devient une Part à studs ; arbres, lampadaires, bancs, voitures et fleurs sont
-- posés avec les mêmes constructeurs que le reste de la map.
local TREE_TINT = { [""] = C(90, 180, 70), orange = C(240, 150, 80), pink = C(255, 160, 190) }
local PARKED = { "canyon_runner", "frost_rally", "mint_cruiser", "red_rock_v8", "glacier_drift", "dune_hopper" }

local function townPaved(x: number, z: number): boolean
	for _, r in TownData.paved do
		if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then
			return true
		end
	end
	return false
end

local function buildTown(hub: Instance)
	local town = folder(hub, "Town")
	local pal = TownData.palette
	local blocksF = folder(town, "Blocks")
	-- Avec le kit : les blocs marqués 16 (remplacés par une pièce du kit) ne sont pas posés ; sans
	-- lui, ce sont les blocs marqués 32 (compléments des pièces du kit) qui ne le sont pas.
	local withKit = TownKit.available()
	local skip = if withKit then 16 else 32
	for i, b in TownData.blocks do
		local flags = b[8]
		if bit32.band(flags, skip) ~= 0 then
			continue
		end
		local glassy = bit32.band(flags, 2) ~= 0
		local p = B(blocksF, V(b[4], b[5], b[6]), CFrame.new(b[1], b[2], b[3]), pal[b[7]], {
			neon = bit32.band(flags, 1) ~= 0,
			collide = bit32.band(flags, 4) == 0,
			shadow = bit32.band(flags, 8) == 0,
		})
		if glassy then
			p.Material = Enum.Material.Glass
			p.Transparency = 0.35
			p.Reflectance = 0.1
		end
		if not p.CanCollide then
			p.CanQuery = false
		end
		if i % 500 == 0 then
			task.wait()
		end
	end

	if withKit then
		local kitF = folder(town, "Kit")
		local batch = Instance.new("Folder")
		batch.Name = "Batch"
		for i, k in TownData.kits do
			TownKit.place(batch, k[1], CFrame.new(k[2], k[3], k[4]) * CFrame.Angles(0, k[5], 0), V(k[6], k[7], k[8]), pal[k[9]], k[10])
			if i % 400 == 0 then
				batch.Parent = kitF
				batch = Instance.new("Folder")
				batch.Name = "Batch"
				task.wait()
			end
		end
		batch.Parent = kitF
	end

	local propsF = folder(town, "Props")
	local cars = 0
	for i, pr in TownData.props do
		local kind, x, y, z, rot, s, tint = pr[1], pr[2], pr[3], pr[4], pr[5], pr[6], pr[7]
		local cf = CFrame.new(x, y, z) * CFrame.Angles(0, rot, 0)
		if withKit and kind == "tree" then
			TownKit.tree(propsF, cf, s, tint)
		elseif withKit and kind == "lamp" then
			TownKit.lamp(propsF, cf)
		elseif withKit and kind == "bench" then
			TownKit.bench(propsF, cf)
		elseif withKit and kind == "bin" then
			TownKit.bin(propsF, cf)
		elseif withKit and kind == "flowers" then
			TownKit.flowers(propsF, cf)
		elseif kind == "tree" then
			kit(propsF, "TreeRound", cf, s, nil, TREE_TINT[tint] or TREE_TINT[""])
		elseif kind == "lamp" then
			Env.lamp(propsF, cf)
		elseif kind == "bench" then
			Env.bench(propsF, cf)
		elseif kind == "bin" then
			B(propsF, V(1.6, 2.4, 1.6), cf * CFrame.new(0, 1.2, 0), C(60, 120, 80), { sides = true })
			B(propsF, V(1.9, 0.4, 1.9), cf * CFrame.new(0, 2.6, 0), C(45, 48, 58))
		elseif kind == "flowers" then
			Env.flowers(propsF, cf)
		elseif kind == "car" then
			cars += 1
			local ok, car = pcall(CarFactory.build, PARKED[(cars - 1) % #PARKED + 1], false, false)
			if ok and car then
				car.Name = "ParkedCar"
				car:PivotTo(cf * CFrame.new(0, 0.1, 0))
				for _, d in car:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
					end
				end
				car.Parent = propsF
			end
		end
		if i % 40 == 0 then
			task.wait()
		end
	end

	-- Enseignes des boutiques : texte posé devant le panneau du bâtiment
	for _, sg in TownData.signs do
		local pos = V(sg[2], sg[3], sg[4])
		local board = Instance.new("Part")
		board.Name = "ShopSign"
		board.Anchored = true
		board.CanCollide = false
		board.CanQuery = false
		board.CanTouch = false
		board.Transparency = 1
		board.Size = V(sg[5], sg[6], 0.1)
		board.CFrame = CFrame.lookAt(pos, pos + V(sg[7], 0, sg[8]))
		board.Parent = town
		local g = gui(board, Enum.NormalId.Front, Vector2.new(sg[5] * 40, sg[6] * 40))
		g.LightInfluence = 0.2
		local t = label(g, sg[1], UDim2.fromScale(1, 0.9), UDim2.fromScale(0, 0.05), pal[sg[9]], Enum.Font.FredokaOne)
		t.TextScaled = true
	end
end

local function buildHub(map: Instance, island: Instance)
	local hub = folder(map, "Spawn")
	local pz0 = WorldLayout.PLAZA_FRONT_Z

	-- Murs invisibles et clôtures au bord (la colline a ses propres murs, avec un passage secret)
	wall(island, V(-HALF + 1.5, 0, FRONT_Z), V(-HALF + 1.5, 0, HILL.z0), 14)
	wall(island, V(-HALF + 1.5, 0, HILL.z1), V(-HALF + 1.5, 0, BACK_Z), 14)
	wall(island, V(HALF - 1.5, 0, FRONT_Z), V(HALF - 1.5, 0, BACK_Z), 14)
	wall(island, V(-HALF, 0, BACK_Z - 1.5), V(HALF, 0, BACK_Z - 1.5), 14)
	for _, sd in { -1, 1 } do
		wall(island, V(sd * AHALF, 0, FRONT_Z + 1.5), V(sd * HALF, 0, FRONT_Z + 1.5), 14)
		fenceLine(hub, V(sd * (HALF - 3), 0, FRONT_Z + 4), V(sd * (HALF - 3), 0, BACK_Z - 4), 1.3, function(p)
			return sd < 0 and onHill(p, 4)
		end)
		fenceLine(hub, V(sd * (AHALF + 2), 0, FRONT_Z + 3), V(sd * (HALF - 4), 0, FRONT_Z + 3), 1.3, function(p)
			return onHill(p, 8)
		end)
	end
	fenceLine(hub, V(-HALF + 4, 0, BACK_Z - 3), V(HALF - 4, 0, BACK_Z - 3), 1.3)

	-- La ville (blocs à studs générés dans Blender) remplace la place grise
	buildTown(hub)

	-- Les quatre bâtiments de jeu, au centre des pâtés réservés, posés sur le trottoir (y = 1)
	for _, m in { showGarage(hub, SPOTS.garage), machine(hub, SPOTS.machine), portal(hub, SPOTS.portal), market(hub, SPOTS.market) } do
		m:PivotTo(m:GetPivot() + V(0, TOWN_Y, 0))
	end

	-- Point d'apparition : dans le parc, sur l'allée, face à la fontaine
	local spawnP = WorldLayout.SPAWN
	local f = Env.model(hub, "SpawnDetails")
	for i, ring in { { 11, C(40, 140, 70), false }, { 8, C(120, 255, 150), true } } do
		local d = ring[1] :: number
		local part = Env.deco(f, V(0.12 + i * 0.04, d, d), CFrame.new(spawnP + V(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), ring[2] :: Color3, if ring[3] then Enum.Material.Neon else Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		part.CastShadow = false
		part.CanCollide = false
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = V(8, 1, 8)
	spawn.CFrame = CFrame.lookAt(spawnP + V(0, 0.4, 0), spawnP + V(0, 0.4, 100))
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = hub
	infoBoard(f, CFrame.lookAt(V(35, spawnP.Y - 0.1, -42), V(58, spawnP.Y - 0.1, -42)), "BIENVENUE !", {
		"MA BASE : ton circuit",
		"LANCER : la dépanneuse",
		"COLLINE : l'entraînement",
	}, C(90, 230, 120))
	-- Chariot de glaces près de la fontaine
	local fc = WorldLayout.SPAWN + V(0, 0.05, 23)
	iceCreamCart(f, CFrame.lookAt(fc + V(-13, 0, -13), fc))

	frontSign(hub, V(-40, 0.3, -68), "ZONE DE LANCER", C(255, 140, 40), 18)

	-- Circuit urbain (futur événement) : la ligne de départ et les données du tracé
	local circuit = TownData.circuit
	if circuit then
		local cf = folder(hub, "CityCircuit")
		cf:SetAttribute("Length", circuit.length)
		cf:SetAttribute("Width", circuit.width)
		local line = Instance.new("Part")
		line.Name = "StartLine"
		line.Anchored = true
		line.CanCollide = false
		line.CanQuery = false
		line.Transparency = 1
		line.Size = V(2, 8, 16)
		line.CFrame = CFrame.new(circuit.start + V(0, 4, 0))
		line.Parent = cf
		WorldBuilder.circuit = circuit
	end
	Env.sign(hub, CFrame.lookAt(V(-232, 0.3, -70), V(-332, 0.3, -70)), "LA COLLINE", C(90, 160, 255), 14)

	-- Arbres et fleurs sur l'herbe devant la place (hors colline, route et zone de lancer)
	for _ = 1, 40 do
		local p = V(rng:NextNumber(-HALF + 12, HALF - 12), 0, rng:NextNumber(FRONT_Z + 10, pz0 - 20))
		local onStairs = p.X < HILL.x1 + 46 and math.abs(p.Z - (HILL.z0 + HILL.z1) / 2) < 16
		if math.abs(p.X) > 64 and not onHill(p, 10) and not onStairs and not nearStand(p) then
			kit(hub, if rng:NextNumber() < 0.55 then "TreeRound" else "Pine", yaw(p, rng:NextNumber(0, 6)), rng:NextNumber(1.2, 1.7), nil, C(90, 180, 70))
		end
	end
	for _ = 1, 18 do
		local p = V(rng:NextNumber(-HALF + 10, HALF - 10), 0, rng:NextNumber(FRONT_Z + 8, pz0 - 16))
		if math.abs(p.X) > 60 and not onHill(p, 4) and not nearStand(p) then
			Env.flowers(hub, CFrame.new(p))
		end
	end
end

------------------------------------------------------------------ bases (circuits)
local function trackSegments(parent: Instance, cf: CFrame)
	local tcf = cf * WorldLayout.TRACK_FRAME
	local straight = WorldLayout.TRACK_STRAIGHT
	local radius = WorldLayout.TRACK_RADIUS
	local width = WorldLayout.TRACK_WIDTH
	local asphalt = C(64, 66, 78)
	for _, z in { -radius, radius } do
		Env.part(parent, V(straight, 0.4, width), tcf * CFrame.new(0, 0.2, z), asphalt, Enum.Material.Asphalt).Name = "Track"
		for _, e in { width / 2 - 0.4, -width / 2 + 0.4 } do
			Env.deco(parent, V(straight, 0.42, 0.4), tcf * CFrame.new(0, 0.21, z + e), C(255, 255, 255)).CastShadow = false
		end
	end
	local segs = 14
	for _, sd in { -1, 1 } do
		local cx = sd * straight / 2
		for i = 0, segs - 1 do
			local am = -math.pi / 2 + (i + 0.5) / segs * math.pi
			local p = V(cx + sd * math.cos(am) * radius, 0.2, math.sin(am) * radius)
			local arcLen = (radius + width / 2) * math.pi / segs + 0.6
			local dir = V(-sd * math.sin(am), 0, math.cos(am))
			local segCf = tcf * CFrame.lookAt(p, p + dir)
			Env.part(parent, V(width, 0.4, arcLen), segCf, asphalt, Enum.Material.Asphalt).Name = "Track"
			Env.deco(parent, V(1.2, 0.44, arcLen), segCf * CFrame.new(-sd * (width / 2 + 0.6), 0.02, 0), if i % 2 == 0 then C(230, 50, 50) else C(255, 255, 255)).CastShadow = false
		end
	end
	for i = 0, 6 do
		for j = 0, 1 do
			Env.deco(parent, V(1, 0.44, 2), tcf * CFrame.new(j - 0.5, 0.22, -radius - width / 2 + 1 + i * 2), if (i + j) % 2 == 0 then C(255, 255, 255) else C(30, 30, 36)).CastShadow = false
		end
	end
end

-- Station de tir à la corde (îlot central du circuit) : piste avec bordures et graduations, tapis
-- où le joueur se place, panneau du niveau (texte et invite d'amélioration gérés par
-- TrainingService / TrainingController). La voiture, la corde et l'animation sont côté client.
local function tugStation(static: Instance, cf: CFrame, color: Color3)
	local T = TrainingConfig
	local f = folder(static, "TugStation")
	local z0, z1, w = T.LANE_Z0, T.LANE_Z1, T.LANE_W
	local zc, len = (z0 + z1) / 2, z1 - z0
	local top = T.LANE_TOP
	-- Piste : dalle sombre, bandes de roulement claires, bordures en damier aux couleurs de la base
	Env.part(f, V(w, top, len), cf * CFrame.new(0, top / 2, zc), C(56, 58, 70), Enum.Material.Concrete).Name = "Lane"
	for _, x in { -2.6, 2.6 } do
		Env.deco(f, V(2.2, 0.04, len - 2), cf * CFrame.new(x, top + 0.02, zc), C(74, 76, 90), Enum.Material.SmoothPlastic).CastShadow = false
	end
	local n = math.floor(len / 3)
	for i = 0, n - 1 do
		local z = z0 + (i + 0.5) * len / n
		for _, sd in { -1, 1 } do
			Env.part(f, V(1, top + 0.35, len / n), cf * CFrame.new(sd * (w / 2 + 0.5), (top + 0.35) / 2, z), if i % 2 == 0 then color else C(245, 245, 250), Enum.Material.SmoothPlastic)
		end
	end
	-- Graduations tous les 3 studs sur la zone parcourue, chiffres tous les 6
	local zEnd = T.PAD.Z - T.GAP
	for i = 0, 8 do
		local z = zEnd - i * 3
		Env.deco(f, V(if i % 2 == 0 then w - 1 else 3, 0.05, 0.3), cf * CFrame.new(0, top + 0.03, z), C(235, 235, 240)).CastShadow = false
	end
	-- Ligne d'arrivée de la voiture (damier) devant le tapis
	for i = 0, 9 do
		for j = 0, 1 do
			Env.deco(f, V(w / 10, 0.06, 0.6), cf * CFrame.new(-w / 2 + (i + 0.5) * w / 10, top + 0.03, zEnd + 0.3 + j * 0.6), if (i + j) % 2 == 0 then C(255, 255, 255) else C(28, 28, 34)).CastShadow = false
		end
	end
	-- Tapis du joueur : disque blanc, anneau lumineux, marquage « TIRE ! »
	local pad = cf * CFrame.new(T.PAD)
	local disc = Env.part(f, V(0.7, T.PAD_RADIUS * 2, T.PAD_RADIUS * 2), pad * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)), C(238, 238, 244), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	disc.Name = "TugPad"
	Env.deco(f, V(0.74, T.PAD_RADIUS * 2 + 0.8, T.PAD_RADIUS * 2 + 0.8), pad * CFrame.new(0, 0.33, 0) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, Enum.PartType.Cylinder).CastShadow = false
	local mark = Env.deco(f, V(T.PAD_RADIUS * 1.5, 0.05, T.PAD_RADIUS * 1.5), pad * CFrame.new(0, 0.72, 0), C(255, 255, 255))
	mark.Transparency = 1
	local mg = gui(mark, Enum.NormalId.Top, Vector2.new(400, 400))
	label(mg, "TIRE !", UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.05, 0.6), color:Lerp(C(30, 30, 40), 0.2))
	label(mg, "Reste ici pour t'entraîner", UDim2.fromScale(0.9, 0.12), UDim2.fromScale(0.05, 0.46), C(60, 62, 76), Enum.Font.GothamBold)
	-- Poteaux-guides de la corde, de part et d'autre de l'arrivée
	for _, sd in { -1, 1 } do
		local post = cf * CFrame.new(sd * (w / 2 + 1.6), 0, zEnd + 1)
		Env.part(f, V(0.9, 4.2, 0.9), post * CFrame.new(0, 2.1, 0), C(70, 72, 86), Enum.Material.Metal)
		Env.deco(f, V(1.3, 0.6, 1.3), post * CFrame.new(0, 4.4, 0), color, Enum.Material.Neon)
	end
	-- Panneau du niveau, tourné vers l'entrée de la base
	local boardCf = cf * CFrame.new(T.LANE_W / 2 + 9, 0, T.PAD.Z - 6) * CFrame.Angles(0, math.rad(-20), 0)
	for _, x in { -5.4, 5.4 } do
		Env.part(f, V(0.8, 9, 0.8), boardCf * CFrame.new(x, 4.5, 0), C(70, 72, 86), Enum.Material.Metal)
	end
	local board = Env.part(f, V(12, 6.6, 0.6), boardCf * CFrame.new(0, 6.2, 0), C(26, 28, 38), Enum.Material.SmoothPlastic)
	board.Name = "TrainBoard"
	Env.deco(f, V(12.6, 0.5, 0.8), boardCf * CFrame.new(0, 9.7, 0), color, Enum.Material.Neon)
	local bg = gui(board, Enum.NormalId.Front, Vector2.new(720, 400))
	bg.Name = "TrainGui"
	local function line(name: string, text: string, y: number, h: number, c: Color3, font: Enum.Font?)
		local l = label(bg, text, UDim2.fromScale(0.92, h), UDim2.fromScale(0.04, y), c, font)
		l.Name = name
	end
	line("Title", "TIR À LA CORDE", 0.04, 0.2, color:Lerp(C(255, 255, 255), 0.45))
	line("Level", "Niveau 1 · Dune Hopper", 0.28, 0.16, C(255, 255, 255))
	line("Gain", "+1 Force par traction", 0.47, 0.14, C(140, 240, 150), Enum.Font.GothamBold)
	line("Next", "Niveau suivant : Frost Rally (300 $)", 0.66, 0.12, C(255, 214, 110), Enum.Font.GothamBold)
	line("Owner", "", 0.82, 0.11, C(190, 194, 210), Enum.Font.GothamBold)
	-- Décor : pneus, banc, seau de magnésie
	Env.tires(f, cf * CFrame.new(-(T.LANE_W / 2 + 7), 0.3, T.PAD.Z - 2))
	Env.tires(f, cf * CFrame.new(-(T.LANE_W / 2 + 9), 0.3, T.PAD.Z - 6))
	Env.bench(f, cf * CFrame.new(-(T.LANE_W / 2 + 7), 0.3, 22) * CFrame.Angles(0, math.pi / 2, 0))
	local bucket = cf * CFrame.new(T.PAD_RADIUS + 2, 0.4, T.PAD.Z + 2)
	Env.part(f, V(1.6, 1.4, 1.6), bucket * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), C(90, 140, 220), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	Env.deco(f, V(0.1, 1.3, 1.3), bucket * CFrame.new(0, 1.42, 0) * CFrame.Angles(0, 0, math.rad(90)), C(250, 250, 250), Enum.Material.Sand, Enum.PartType.Cylinder)
end

-- Une case de base : entrée côté place (-Z), circuit dans la longueur, tribunes à gauche (-X),
-- parking à droite (+X), zone d'arrivée dans l'îlot central.
-- Podium du gacha (dans la base, sur la zone d'arrivée) : estrade ronde aux couleurs de la base, podium à
-- 3 marches or / argent / bronze où montent les pilotes équipés, 3 socles avec leur œuf, prix et invite
-- « Ouvrir » (ProximityPrompt, traitée par GachaService), banderole « PILOTES ».
local function money(n: number): string
	local digits = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (digits:gsub("^ ", "")) .. " $"
end

local function gachaPodium(static: Instance, cf: CFrame, color: Color3)
	local f = folder(static, "Gacha")
	local arrival = cf * CFrame.new(WorldLayout.ARRIVAL)
	local ROT = CFrame.Angles(0, 0, math.rad(90))
	local top = WorldLayout.GACHA_DAIS_TOP
	local dais = Env.part(f, V(0.6, 22, 22), arrival * CFrame.new(0, 0.3, 0) * ROT, C(236, 236, 244), Enum.Material.Concrete, { Shape = Enum.PartType.Cylinder })
	dais.Name = "ArrivalPad"
	Env.deco(f, V(0.64, 22.8, 22.8), arrival * CFrame.new(0, 0.28, 0) * ROT, color, Enum.Material.Neon, Enum.PartType.Cylinder).CastShadow = false
	Env.part(f, V(top - 0.6, 18.5, 18.5), arrival * CFrame.new(0, 0.6 + (top - 0.6) / 2, 0) * ROT, C(70, 58, 110), Enum.Material.Fabric, { Shape = Enum.PartType.Cylinder })
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		Env.deco(f, V(0.5, 0.12, 0.5), arrival * CFrame.new(math.cos(a) * 9.6, top + 0.02, math.sin(a) * 9.6), C(255, 214, 90), Enum.Material.Neon).CastShadow = false
	end

	-- Podium à 3 marches
	local stepColors = { C(255, 200, 50), C(210, 216, 228), C(205, 127, 60) }
	for i, at in WorldLayout.GACHA_STEPS do
		local h = at.Y - top
		local step = Env.part(f, V(4.2, h - 0.25, 4), cf * CFrame.new(at.X, top + (h - 0.25) / 2, at.Z), C(245, 245, 250), Enum.Material.SmoothPlastic)
		step.Name = "Step" .. i
		Env.part(f, V(4.3, 0.25, 4.1), cf * CFrame.new(at.X, at.Y - 0.125, at.Z), stepColors[i], Enum.Material.Metal)
		local front = Env.deco(f, V(2.2, math.min(1.6, h - 0.6), 0.05), cf * CFrame.new(at.X, top + (h - 0.25) / 2, at.Z - 2.02), stepColors[i])
		front.Transparency = 1
		local g = gui(front, Enum.NormalId.Front, Vector2.new(200, 160))
		label(g, tostring(i), UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), stepColors[i])
	end

	-- Banderole derrière le podium
	local bannerCf = cf * CFrame.new(0, 0, -6.6)
	for _, x in { -6.8, 6.8 } do
		Env.part(f, V(0.5, 9.4, 0.5), bannerCf * CFrame.new(x, top + 4.7, 0), C(52, 56, 70), Enum.Material.Metal)
		Env.nightGlass(f, V(0.9, 0.9, 0.9), bannerCf * CFrame.new(x, top + 9.6, 0), C(255, 230, 150), color)
	end
	local banner = Env.part(f, V(13, 2.2, 0.3), bannerCf * CFrame.new(0, top + 8.2, 0), C(70, 58, 110), Enum.Material.SmoothPlastic, { CanCollide = false })
	banner.Name = "GachaBanner"
	Env.deco(f, V(13.2, 0.25, 0.4), bannerCf * CFrame.new(0, top + 9.35, 0), C(255, 214, 90), Enum.Material.Metal)
	Env.deco(f, V(13.2, 0.25, 0.4), bannerCf * CFrame.new(0, top + 7.05, 0), C(255, 214, 90), Enum.Material.Metal)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = gui(banner, face, Vector2.new(780, 132))
		label(g, "PILOTES", UDim2.fromScale(0.96, 0.62), UDim2.fromScale(0.02, 0.04), C(255, 225, 110))
		label(g, "Ouvre un œuf, équipe 3 pilotes : + de revenu !", UDim2.fromScale(0.96, 0.3), UDim2.fromScale(0.02, 0.66), C(235, 235, 245), Enum.Font.GothamBold)
	end

	-- Socles des œufs
	for _, egg in PilotConfig.EGGS do
		local at = WorldLayout.GACHA_EGGS[egg.id]
		local h = at.Y - top
		local socle = Env.part(f, V(h, 4.2, 4.2), cf * CFrame.new(at.X, top + h / 2, at.Z) * ROT, C(58, 62, 78), Enum.Material.Slate, { Shape = Enum.PartType.Cylinder })
		socle.Name = "EggStand"
		socle:SetAttribute("EggId", egg.id)
		Env.part(f, V(0.3, 4.6, 4.6), cf * CFrame.new(at.X, top + 0.15, at.Z) * ROT, egg.accent, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
		Env.deco(f, V(0.22, 4.4, 4.4), cf * CFrame.new(at.X, at.Y - 0.05, at.Z) * ROT, egg.color, Enum.Material.Neon, Enum.PartType.Cylinder).CastShadow = false
		local model = PilotFactory.egg(egg.id)
		model:PivotTo(cf * CFrame.new(at.X, at.Y + 0.3, at.Z) * CFrame.Angles(0, math.pi, 0))
		model.Parent = f
		model:SetAttribute("Home", model:GetPivot())
		CollectionService:AddTag(model, "GachaEgg")
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "OpenEgg"
		prompt.ActionText = "Ouvrir"
		prompt.ObjectText = egg.name .. " · " .. money(egg.price)
		prompt.HoldDuration = 0.25
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.UIOffset = Vector2.new(0, -40)
		prompt.Parent = socle
		local anchor = Instance.new("Attachment")
		anchor.Name = "PriceAnchor"
		anchor.Parent = socle
		anchor.WorldCFrame = cf * CFrame.new(at.X, at.Y + 6.2, at.Z)
		local bb = Instance.new("BillboardGui")
		bb.Name = "EggPrice"
		bb.Size = UDim2.fromOffset(170, 58)
		bb.MaxDistance = 70
		bb.LightInfluence = 0
		bb.Adornee = anchor
		bb.Parent = anchor
		label(bb, egg.name, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0), egg.color)
		label(bb, money(egg.price), UDim2.fromScale(1, 0.48), UDim2.fromScale(0, 0.52), C(120, 255, 140)).Name = "Price"
	end
end

local function buildBase(parent: Instance, index: number): Model
	local cf = WorldLayout.baseCFrame(index)
	local color = BASE_COLORS[index] or C(255, 255, 255)
	local base = Instance.new("Model")
	base.Name = "Base" .. index
	base:SetAttribute("Index", index)
	base:SetAttribute("Owner", 0)
	base:SetAttribute("Pivot", cf)
	base.WorldPivot = cf
	base.Parent = parent
	local static = folder(base, "Static")
	folder(base, "Cars")
	folder(base, "Pilots") -- pilotes équipés sur le podium (GachaService)
	local hw, hd = WorldLayout.BASE_W / 2, WorldLayout.BASE_D / 2

	-- Clôture blanche côté place (portail au centre), haies entre les bases
	local front = -hd + 4
	fenceLine(static, (cf * CFrame.new(-hw + 4, 0, front)).Position, (cf * CFrame.new(-14, 0, front)).Position, 1.2)
	fenceLine(static, (cf * CFrame.new(14, 0, front)).Position, (cf * CFrame.new(hw - 4, 0, front)).Position, 1.2)
	for _, sd in { -1, 1 } do
		Env.hedge(static, cf * CFrame.new(sd * (hw - 2), 0, 0) * CFrame.Angles(0, math.pi / 2, 0), WorldLayout.BASE_D - 8)
		local gateCf = cf * CFrame.new(sd * 14, 0, front)
		Env.part(static, V(3, 10, 3), gateCf * CFrame.new(0, 5, 0), color, Enum.Material.SmoothPlastic)
		Env.nightGlass(static, V(3.4, 1.2, 3.4), gateCf * CFrame.new(0, 10.6, 0), C(240, 240, 240), color)
	end

	-- Panneau du propriétaire au-dessus du portail (texte mis à jour par BaseService)
	local sign = Env.part(static, V(28, 5, 0.6), cf * CFrame.new(0, 13, front), color:Lerp(C(30, 30, 40), 0.3), Enum.Material.SmoothPlastic, { CanCollide = false })
	sign.Name = "OwnerSign"
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = gui(sign, face, Vector2.new(840, 150))
		sg.Name = "OwnerGui"
		label(sg, "Base libre", UDim2.fromScale(0.96, 0.9), UDim2.fromScale(0.02, 0.05))
	end
	Env.deco(static, V(30, 0.6, 1), cf * CFrame.new(0, 15.8, front), C(255, 214, 90), Enum.Material.Metal)

	-- Zone d'arrivée (dans l'îlot central, côté entrée) : le podium du gacha des pilotes
	local arrival = cf * CFrame.new(WorldLayout.ARRIVAL)
	gachaPodium(static, cf, color)
	local arrivalSign = Env.sign(static, arrival * CFrame.new(-15, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), "ARRIVÉE", C(52, 56, 70), 10)
	arrivalSign.Name = "ArrivalSign"

	-- Circuit ovale, station de tir à la corde dans l'îlot central, drapeau, tribunes et bancs
	trackSegments(static, cf)
	tugStation(static, cf, color)
	Env.flag(static, cf * CFrame.new(0, 0.4, -34))
	for _, z in { -28, 28 } do
		kit(static, "Grandstand", cf * CFrame.new(-47, 0.3, z) * CFrame.Angles(0, -math.pi / 2, 0), 1.1, { collide = true }, C(230, 230, 240))
	end
	for _, z in { -58, 56 } do
		Env.bench(static, cf * CFrame.new(-46, 0.3, z) * CFrame.Angles(0, -math.pi / 2, 0))
	end

	-- Parking en colonne le long du côté droit
	for slot = 1, 10 do
		local p = cf * WorldLayout.parkingLocal(slot)
		Env.deco(static, V(0.4, 0.32, 14), p * CFrame.new(-6.4, -0.4, 0), C(255, 255, 255)).CastShadow = false
		if slot == 10 then
			Env.deco(static, V(0.4, 0.32, 14), p * CFrame.new(6.4, -0.4, 0), C(255, 255, 255)).CastShadow = false
		end
	end
	Env.part(static, V(16, 0.3, 134), cf * CFrame.new(46, 0.2, 6), C(80, 82, 94), Enum.Material.Asphalt)

	-- Pins aux coins, lampadaires au portail
	for _, p in { V(-50, 0, -66), V(50, 0, -68), V(-49, 0, 68) } do
		kit(static, "Pine", cf * CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber(1.1, 1.4), nil, C(60, 150, 70))
	end
	for _, x in { -22, 22 } do
		Env.lamp(static, cf * CFrame.new(x, 0.3, -66) * CFrame.Angles(0, if x > 0 then 0 else math.pi, 0), color:Lerp(Color3.new(1, 1, 1), 0.5))
	end
	return base
end

------------------------------------------------------------------ colline d'entraînement
local function buildTraining(map: Instance, island: Instance)
	local area = folder(map, "TrainingArea")
	local h = WorldLayout.TRAINING_HEIGHT
	local x0, x1, z0, z1 = HILL.x0, HILL.x1, HILL.z0, HILL.z1
	local cz = (z0 + z1) / 2 -- axe de l'escalier et de l'atelier
	local pz = cz - 12 -- passage vers l'îlot secret, sur la crête côté vide
	-- La colline elle-même est en blocs (topAt dans buildTerrain) ; escalier vers la place
	local steps = 10
	for i = 1, steps do
		local y = i * (h + 0.6) / steps
		Env.part(area, V(3, y, 16), CFrame.new(x1 + 6 + (steps - i) * 3 + 1.5, y / 2, cz), C(196, 190, 176), Enum.Material.Cobblestone)
	end
	-- Murs invisibles sur la crête, avec un passage vers l'îlot secret (clôture cassée)
	local ty = h + 0.6
	wall(island, V(x0 + 1.5, ty, z0), V(x0 + 1.5, ty, pz - 10), 12)
	wall(island, V(x0 + 1.5, ty, pz + 10), V(x0 + 1.5, ty, z1), 12)
	wall(island, V(x0, ty, z0 + 1.5), V(x1, ty, z0 + 1.5), 4)
	wall(island, V(x0, ty, z1 - 1.5), V(x1, ty, z1 - 1.5), 4)
	fenceLine(area, V(x0 + 3, ty, z0 + 2), V(x0 + 3, ty, pz - 12), 1.2)
	fenceLine(area, V(x0 + 3, ty, pz + 12), V(x0 + 3, ty, z1 - 2), 1.2)
	Env.deco(area, V(0.5, 0.5, 6), CFrame.new(x0 + 3, ty + 0.4, pz - 2) * CFrame.Angles(math.rad(10), 0, math.rad(80)), C(240, 240, 240))

	-- Pins au sommet (coin haut-gauche de la référence)
	for _ = 1, 16 do
		local p = V(rng:NextNumber(x0 + 8, x1 - 8), ty, rng:NextNumber(z0 + 6, z1 - 6))
		local inPassage = math.abs(p.Z - pz) < 14 and p.X < x0 + 22
		local inWorkshop = p.X > x1 - 40 and math.abs(p.Z - cz) < 16
		if not inPassage and not inWorkshop then
			kit(area, "Pine", yaw(p, rng:NextNumber(0, 6)), rng:NextNumber(1.2, 1.9), nil, C(60, 150, 70))
		end
	end
	-- Atelier d'entraînement (mini-jeux à venir)
	local cf = CFrame.lookAt(V(x1 - 26, ty, cz), V(x1 + 100, ty, cz))
	for i = 0, 3 do
		local p = cf * CFrame.new(-8 + i * 5, 0, -6)
		Env.deco(area, V(4, 0.4, 0.4), p * CFrame.new(0, 2, 0), C(70, 70, 80), Enum.Material.Metal)
		for _, x in { -1.8, 1.8 } do
			Env.deco(area, V(0.6, 2.4 + i * 0.4, 2.4 + i * 0.4), p * CFrame.new(x, 2, 0), C(40, 40, 48), Enum.Material.Metal, Enum.PartType.Cylinder)
		end
	end
	for i = 0, 5 do
		Env.deco(area, V(3, 1.4, 2), cf * CFrame.new(10 + (i % 3) * 3.2, 0.7 + math.floor(i / 3) * 1.4, 8), C(210, 180, 120), Enum.Material.Fabric)
	end
	Env.sign(area, cf * CFrame.new(0, 0, 14), "ENTRAÎNEMENT (bientôt)", C(90, 160, 255), 18)
	Env.bench(area, CFrame.lookAt(V(x0 + 20, ty, cz + 18), V(x1, ty, cz + 18)))
end

------------------------------------------------------------------ îlot secret et ciel
local function buildSecret(map: Instance)
	local f = folder(map, "SecretIslet")
	local c = Ambience.SECRET_ISLET
	local r = 18
	local top = c.Y
	Terra.islet(c, r, Terra.STYLES.grass, 30)
	-- Coffre (logique dans SecretService) au pied d'un palmier, cristaux autour
	local chestCf = CFrame.lookAt(V(c.X + 2, top, c.Z), V(-HALF, top, c.Z))
	local chest = Env.model(f, "SecretChest")
	Env.part(chest, V(5, 3, 3.4), chestCf * CFrame.new(0, 1.5, 0), C(150, 96, 52), Enum.Material.Wood)
	Env.part(chest, V(5.2, 1.4, 3.6), chestCf * CFrame.new(0, 3.5, 0), C(170, 110, 60), Enum.Material.Wood).Name = "Lid"
	Env.deco(chest, V(5.4, 0.5, 3.8), chestCf * CFrame.new(0, 2.6, 0), C(255, 214, 90), Enum.Material.Metal)
	local lock = Env.deco(chest, V(1, 1.2, 0.4), chestCf * CFrame.new(0, 2.6, -1.9), C(255, 230, 120), Enum.Material.Neon)
	lock.Name = "Lock"
	chest.PrimaryPart = lock
	glowLight(lock, C(255, 220, 120), 14, 1.6, true)
	kit(f, "Palm", yaw(V(c.X - 8, top, c.Z + 6), 0.6), 1.4)
	for _, p in { V(c.X - 9, top, c.Z - 9), V(c.X + 9, top, c.Z + 8), V(c.X + 8, top, c.Z - 8) } do
		kit(f, "GoldCrystal", yaw(p, rng:NextNumber(0, 6)), 2)
	end
	-- Pierres flottantes depuis la colline (sauts faciles : ~3 studs d'écart, 2 de montée)
	local a = V(-HALF - 7, WorldLayout.TRAINING_HEIGHT + 1.4, (HILL.z0 + HILL.z1) / 2 - 12)
	local b = V(c.X + r + 5, top + 0.4, c.Z + 4)
	local n = 7
	for i = 0, n - 1 do
		local t = i / (n - 1)
		local p = a:Lerp(b, t) + V(0, 0, -math.sin(t * math.pi) * 6)
		local rot = CFrame.Angles(0, rng:NextNumber(0, 1), 0)
		-- Rocher moussu en Terrain ; une dalle invisible garantit un saut fiable
		local stone = Env.part(f, V(6, 1, 6), CFrame.new(p - V(0, 0.5, 0)) * rot, C(150, 104, 62), Enum.Material.Rock, { Transparency = 1 })
		stone.Name = "SteppingStone"
		Terra.stone(p)
	end
end

local function buildSky(map: Instance)
	Lighting.ClockTime = Ambience.FIXED_CLOCK
	Lighting.GlobalShadows = true
	-- Reflets d'environnement complets : les matériaux PBR (métal, verre, peinture) en ont besoin
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Color = C(250, 250, 255)
	clouds.Parent = workspace.Terrain

	local sky = folder(map, "Sky")
	-- Mer de nuages sous l'île (particules douces, fondues dans la brume de l'Atmosphere)
	for _ = 1, 34 do
		local p = V(rng:NextNumber(-650, 650), rng:NextNumber(-190, -140), rng:NextNumber(-1500, 900))
		cloudBank(sky, p, rng:NextNumber(110, 170), 0.18)
	end
	-- Nuages qui passent à hauteur des falaises (pas sur le chemin de l'îlot secret)
	for _ = 1, 14 do
		local p = V(side() * rng:NextNumber(HALF + 110, HALF + 260), rng:NextNumber(-40, 30), rng:NextNumber(-1300, BACK_Z + 100))
		local secret = Ambience.SECRET_ISLET
		if V(p.X - secret.X, 0, p.Z - secret.Z).Magnitude < 120 then
			continue
		end
		cloudBank(sky, p, rng:NextNumber(60, 100), 0.2)
	end
	-- Îlots aux anneaux dorés autour de l'île céleste, avec rayons de lumière
	local z8 = (WorldLayout.SKY_START_Z + WorldLayout.ALLEY_END_Z) / 2
	for i, p in { V(-175, 34, z8 + 30), V(185, 40, z8 - 10), V(-170, 52, z8 - 90), V(178, 30, z8 + 80) } do
		local islet = folder(sky, "RingIslet" .. i)
		Terra.islet(p, 14, Terra.STYLES.sky, 26)
		kit(islet, "GoldRing", faceTo(p, V(0, p.Y, z8)), 1.4)
		local beam = Env.deco(islet, V(300, 6, 6), CFrame.new(p + V(0, 150, 0)) * CFrame.Angles(0, 0, math.rad(90)), C(255, 236, 170), Enum.Material.Neon, Enum.PartType.Cylinder)
		beam.Transparency = 0.85
		beam.CastShadow = false
	end
end

------------------------------------------------------------------ terrain de la grande île
-- Hauteur du sol : 0 partout sauf la colline d'entraînement (plateau, falaise de roche côté place).
local function topAt(x: number, z: number): number
	local h = WorldLayout.TRAINING_HEIGHT
	local rx = math.clamp((HILL.x1 + 12 - x) / 7, 0, 1)
	local rz = math.min(math.clamp((z - (HILL.z0 - 7)) / 7, 0, 1), math.clamp((HILL.z1 + 7 - z) / 7, 0, 1))
	local t = math.min(rx, rz)
	if t <= 0 then
		return 0
	end
	return h * t * t * (3 - 2 * t)
end

-- Biome du Terrain selon la position (transition ondulée entre deux zones)
local zoneSpans: { { near: number, far: number, style: Terra.Style } } = {}
local function styleAt(x: number, z: number): Terra.Style
	local zz = z + math.noise(x / 40, z / 40, 0.7) * 14
	if zz > FRONT_Z then
		return Terra.STYLES.grass
	end
	for _, span in zoneSpans do
		if zz <= span.near and zz > span.far then
			return span.style
		end
	end
	return if z < WorldLayout.MAIN_END_Z then Terra.STYLES.sky else zoneSpans[#zoneSpans - 1].style
end

------------------------------------------------------------------ montagnes autour de la map
-- Une chaîne de montagnes en colonnes de blocs entoure toute la zone de jeu : le spawn, la route
-- des zones et l'île céleste. Elle remplit l'horizon et ferme les bords (les murs invisibles
-- restent en place). Une brèche à gauche de la colline laisse voir l'îlot secret et ses pierres.
local MW = 56 -- largeur de la chaîne autour de la grande île
local SKY_W = 36 -- autour de l'île céleste (collines de nuages, plus basses)
local SKY_Z0 = WorldLayout.ALLEY_END_Z - 16

-- Zone de jeu (union de rectangles) : la grande île, la route des zones, l'île céleste
local PLAY: { Terra.Rect } = {
	{ x0 = -HALF, x1 = HALF, z0 = FRONT_Z, z1 = BACK_Z },
	{ x0 = -AHALF, x1 = AHALF, z0 = WorldLayout.MAIN_END_Z, z1 = FRONT_Z },
	{ x0 = -SKY_HALF, x1 = SKY_HALF, z0 = SKY_Z0, z1 = WorldLayout.SKY_START_Z },
}

-- Bandes de montagnes (la brèche de l'îlot secret : x < -HALF, z entre FRONT_Z et -56)
local BANDS: { Terra.Rect } = {
	{ x0 = -HALF - MW, x1 = -HALF, z0 = -56, z1 = BACK_Z + MW },
	{ x0 = HALF, x1 = HALF + MW, z0 = FRONT_Z - MW, z1 = BACK_Z + MW },
	{ x0 = -HALF - MW, x1 = HALF + MW, z0 = BACK_Z, z1 = BACK_Z + MW },
	{ x0 = -HALF - MW, x1 = -AHALF, z0 = FRONT_Z - MW, z1 = FRONT_Z },
	{ x0 = AHALF, x1 = HALF, z0 = FRONT_Z - MW, z1 = FRONT_Z },
	{ x0 = -AHALF - MW, x1 = -AHALF, z0 = WorldLayout.MAIN_END_Z, z1 = FRONT_Z },
	{ x0 = AHALF, x1 = AHALF + MW, z0 = WorldLayout.MAIN_END_Z, z1 = FRONT_Z },
	{ x0 = -SKY_HALF - SKY_W, x1 = -SKY_HALF, z0 = SKY_Z0, z1 = WorldLayout.SKY_START_Z },
	{ x0 = SKY_HALF, x1 = SKY_HALF + SKY_W, z0 = SKY_Z0, z1 = WorldLayout.SKY_START_Z },
	{ x0 = -SKY_HALF - SKY_W, x1 = SKY_HALF + SKY_W, z0 = SKY_Z0 - SKY_W, z1 = SKY_Z0 },
}

local function inRects(rects: { Terra.Rect }, x: number, z: number): boolean
	for _, r in rects do
		if x > r.x0 and x < r.x1 and z > r.z0 and z < r.z1 then
			return true
		end
	end
	return false
end

-- Distance au bord de la zone de jeu (0 dedans)
local function distToPlay(x: number, z: number): number
	local best = math.huge
	for _, r in PLAY do
		local dx = math.max(r.x0 - x, 0, x - r.x1)
		local dz = math.max(r.z0 - z, 0, z - r.z1)
		best = math.min(best, math.sqrt(dx * dx + dz * dz))
	end
	return best
end

local function smooth(e0: number, e1: number, x: number): number
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Profil : pied bas contre la zone de jeu, sommets au milieu de la bande, retombée vers le vide
local function mountainHeight(x: number, z: number, d: number): number
	local sky = z < WorldLayout.MAIN_END_Z
	local w = if sky then SKY_W else MW
	local n = math.clamp(math.noise(x / 110, z / 110, 3.3) * 0.6 + 0.55, 0, 1)
	local peak = 26 + 52 * n ^ 1.3 + math.noise(x / 22, z / 22, 7.1) * 18 + math.noise(x / 9, z / 9, 1.7) * 5
	if sky then
		peak *= 0.4
	end
	return math.max(0, peak * smooth(-6, w * 0.45, d) * (1 - smooth(w - 18, w + 4, d)))
end

local SNOW = C(244, 248, 255)
local ROCK, ROCK2 = C(136, 138, 146), C(118, 120, 130)

-- Couleurs d'une colonne (calotte, corps) selon le biome, l'altitude et le damier
local function mountainColors(x: number, z: number, h: number, parity: number): (Color3, Color3)
	local S = Terra.STYLES
	-- Devant la grande île (hors de la route des zones) : montagnes du spawn
	local st = if z < FRONT_Z and math.abs(x) > AHALF + MW then S.grass else styleAt(x, z)
	local function pick(a: Color3, b: Color3): Color3
		return if parity == 0 then a else b
	end
	local band = math.floor(h / 8)
	local strata = st.strata[band % #st.strata + 1]
	if st == S.grass or st == S.ruins then
		-- Collines vertes en bas, roche et herbe au milieu, neige sur les sommets
		local rocky = math.noise(x / 26, z / 26, 2.2) > 0
		local cap = if h >= 64 then SNOW
			elseif h >= 40 and rocky then pick(ROCK, ROCK2)
			else pick(st.groundA, st.groundB)
		local body = if h < 32 then pick(C(86, 164, 58), C(76, 150, 52))
			elseif h < 48 and not rocky then pick(C(96, 128, 70), C(86, 116, 64))
			else pick(ROCK, ROCK2)
		return cap, body
	elseif st == S.desert or st == S.candy then
		return pick(st.groundA, st.groundB), strata
	elseif st == S.ice then
		return pick(SNOW, C(226, 238, 252)), pick(st.wallA, st.wallB)
	elseif st == S.volcano then
		return pick(C(70, 62, 62), C(58, 52, 52)), pick(st.deepA, st.deepB)
	elseif st == S.night then
		return if h >= 56 then pick(C(200, 210, 255), C(180, 190, 240)) else pick(st.groundA, st.groundB), pick(st.wallA, st.wallB)
	elseif st == S.sky then
		return pick(C(255, 255, 255), C(240, 242, 252)), pick(st.wallA, C(226, 226, 240))
	end
	return pick(st.groundA, st.groundB), pick(st.wallA, st.wallB)
end

-- Sous les routes, places et circuits : terre nue (pas de brins d'herbe qui traversent l'asphalte)
local baseFrames: { CFrame } = {}
local function paved(x: number, z: number): boolean
	if not inRects(PLAY, x, z) then
		return true -- sous les montagnes : pas de damier (caché)
	end
	local ax = math.abs(x)
	if z < FRONT_Z then
		return ax <= WorldLayout.WALK_HALF + 2
	end
	if townPaved(x, z) then
		return true
	end
	if ax <= 36 and z < WorldLayout.PLAZA_FRONT_Z then
		return true
	end
	local straight, radius = WorldLayout.TRACK_STRAIGHT, WorldLayout.TRACK_RADIUS
	for _, cf in baseFrames do
		local l = cf:PointToObjectSpace(V(x, 0, z))
		if math.abs(l.X) < WorldLayout.BASE_W / 2 + 2 and math.abs(l.Z) < WorldLayout.BASE_D / 2 + 2 then
			local q = WorldLayout.TRACK_FRAME:PointToObjectSpace(l)
			local dx = math.max(math.abs(q.X) - straight / 2, 0)
			local r = math.sqrt(dx * dx + q.Z * q.Z)
			if math.abs(r - radius) < WorldLayout.TRACK_WIDTH / 2 + 3 then
				return true
			end
			if l.X > 36 and l.X < 56 and l.Z > -64 and l.Z < 76 then
				return true -- parking
			end
			if V(l.X, 0, l.Z - WorldLayout.ARRIVAL.Z).Magnitude < 14 then
				return true -- zone d'arrivée
			end
			if l.X > -56 and l.X < -38 and math.abs(math.abs(l.Z) - 28) < 19 then
				return true -- tribunes
			end
		end
	end
	return false
end

local function buildTerrain(island: Instance)
	Terra.setup(island)
	for i = 1, ZoneConfig.count do
		local zone = ZoneConfig.list[i]
		local near, far = zoneBounds(i)
		local biome = BIOMES[zone.theme] or BIOMES.desert
		zoneSpans[i] = { near = near, far = far, style = Terra.STYLES[biome.style] or Terra.STYLES.desert }
	end
	for i = 1, WorldLayout.BASE_COUNT do
		baseFrames[i] = WorldLayout.baseCFrame(i)
	end
	-- La colline d'entraînement : plateau en blocs, marches de 2 studs côté place
	local grass = Terra.STYLES.grass
	Terra.addFeature({
		x = (HILL.x0 + HILL.x1) / 2,
		z = (HILL.z0 + HILL.z1) / 2,
		reach = 80,
		height = function(dx: number, dz: number): number
			return topAt(dx + (HILL.x0 + HILL.x1) / 2, dz + (HILL.z0 + HILL.z1) / 2)
		end,
		mat = function(_top, _slope, _dx, _dz, parity)
			return if parity == 0 then grass.groundA else grass.groundB, grass.wallA, nil
		end,
	})
end

-- Une fois toute la carte posée (reliefs enregistrés) : sol en damier, falaises, dessous, reliefs
local function finishTerrain()
	local slabs: { Terra.Slab } = {
		{ x0 = -HALF, x1 = HALF, z0 = FRONT_Z, z1 = BACK_Z, style = Terra.STYLES.grass },
	}
	for i = 1, ZoneConfig.count do
		local near, far = zoneBounds(i)
		local half = if i == ZoneConfig.count then SKY_HALF else AHALF
		table.insert(slabs, { x0 = -half, x1 = half, z0 = far, z1 = near, style = zoneSpans[i].style })
	end
	-- Sol sous les montagnes (couleur sans importance : caché par les colonnes)
	local rects = table.clone(PLAY)
	for _, b in BANDS do
		table.insert(slabs, { x0 = b.x0, x1 = b.x1, z0 = b.z0, z1 = b.z1, style = Terra.STYLES.grass })
		table.insert(rects, b)
	end
	Terra.landmass({
		rects = rects,
		slabs = slabs,
		styleAt = styleAt,
		paved = paved,
	})
	Terra.range({ band = BANDS, near = distToPlay, height = mountainHeight, colors = mountainColors })
	-- Rochers en cubes sur l'herbe devant la place, près du bord de l'île
	for _ = 1, 16 do
		local p = V(rng:NextNumber(-HALF + 10, HALF - 10), 0, rng:NextNumber(FRONT_Z + 6, FRONT_Z + 22))
		if math.abs(p.X) > AHALF + 6 and not onHill(p, 10) and not nearStand(p) then
			Terra.rocks(p, rng:NextNumber(3, 6.5), Enum.Material.Rock, Enum.Material.Slate)
		end
	end
end

-- Style Roblox : toutes les pièces simples passent en Plastic à studs (sauf néon, verre, glace)
local KEEP = { [Enum.Material.Neon] = true, [Enum.Material.Glass] = true, [Enum.Material.ForceField] = true, [Enum.Material.Ice] = true }
local function studify(root: Instance)
	for _, d in root:GetDescendants() do
		if not Art.STUD_SURFACES and d:IsA("BasePart") then
			-- carte lisse : aucune face à plots, même sur les pièces des kits et des voitures garées
			d.TopSurface = Enum.SurfaceType.Smooth
			d.BottomSurface = Enum.SurfaceType.Smooth
			d.FrontSurface = Enum.SurfaceType.Smooth
			d.BackSurface = Enum.SurfaceType.Smooth
			d.LeftSurface = Enum.SurfaceType.Smooth
			d.RightSurface = Enum.SurfaceType.Smooth
		end
		if d:IsA("Part") and d.Transparency < 0.5 and not KEEP[d.Material] and not d:FindFirstAncestor("ShowCar") and not d:FindFirstAncestor("ParkedCar") then
			d.Material = Enum.Material.Plastic
			d.TopSurface = if Art.STUD_SURFACES then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
		end
	end
end

-- Carte lisse (Art.STUD_SURFACES = false) : une Part créée par script a des plots sur le dessus par
-- défaut ; les pièces ajoutées plus tard (portes de Force, voitures des bases...) sont lissées aussi.
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local function smooth(d: Instance)
	if d:IsA("BasePart") then
		for _, face in FACES do
			(d :: any)[face] = Enum.SurfaceType.Smooth
		end
	end
end
function WorldBuilder.keepSmooth(root: Instance)
	if Art.STUD_SURFACES then
		return
	end
	for _, d in root:GetDescendants() do
		smooth(d)
	end
	root.DescendantAdded:Connect(smooth)
end

------------------------------------------------------------------ construction
-- Néons moins éblouissants : un néon brille d'autant plus que sa couleur est claire, on assombrit
-- donc les couleurs (les néons posés et ceux qui ne s'allument que la nuit, attribut NightColor).
local NEON_DIM = 0.35
local function softenNeon(map: Instance)
	local black = Color3.new(0, 0, 0)
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Material == Enum.Material.Neon then
				d.Color = d.Color:Lerp(black, NEON_DIM)
			end
			local nc = d:GetAttribute("NightColor")
			if typeof(nc) == "Color3" then
				d:SetAttribute("NightColor", nc:Lerp(black, NEON_DIM))
			end
		end
	end
end

-- Cohérence de la map : un décor (arbre, lampadaire, cactus...) dont la cime ou le corps rentre dans
-- un bâtiment, un mur ou un autre gros décor est décalé de quelques studs sur le même sol, sinon
-- réduit sur place ; s'il gêne encore, il est retiré. Tourne une fois, après la construction, map dans le Workspace.
local MOVABLE = { Tree = true, Pine = true, Palm = true, DeadTree = true, Cactus = true, Lamp = true, Mushroom = true, Lollipop = true, CandyCane = true }
local FIXED_DECOR = { Cupcake = true, Crystal = true, GoldCrystal = true, GingerHouse = true, Snowman = true, Column = true, RuinArch = true, RuinWall = true, Temple = true }
local NUDGES = { Vector3.new(4, 0, 0), Vector3.new(-4, 0, 0), Vector3.new(0, 0, 4), Vector3.new(0, 0, -4), Vector3.new(8, 0, 0), Vector3.new(-8, 0, 0), Vector3.new(0, 0, 8), Vector3.new(0, 0, -8) }

local function declutter(map: Folder): (number, number)
	local movable: { Model } = {}
	local skip: { [Instance]: boolean } = {}
	for _, d in map:GetDescendants() do
		if d:IsA("Model") and MOVABLE[d.Name] and not (d.Parent and MOVABLE[d.Parent.Name]) then
			table.insert(movable, d)
			for _, p in d:GetDescendants() do
				skip[p] = true
			end
		end
	end
	local solids: { Instance } = {}
	local island = map:FindFirstChild("Island")
	local sky = map:FindFirstChild("Sky")
	for _, p in map:GetDescendants() do
		if p:IsA("BasePart") and not skip[p] and p.Transparency < 0.9 and p.Name ~= "Road" then
			local inIsland = (island and p:IsDescendantOf(island)) or (sky and p:IsDescendantOf(sky))
			local fixedDecor = false
			local a = p.Parent
			while a and a ~= map do
				if FIXED_DECOR[a.Name] then
					fixedDecor = true
				end
				a = a.Parent
			end
			if not inIsland and (p.Size.Y > 2.5 or fixedDecor) and not p:FindFirstAncestor("Fence") then
				table.insert(solids, p)
			end
		end
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = solids
	local ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Exclude
	ground.FilterDescendantsInstances = movable
	-- Murs de force entre les zones (TrainingService les pose après la construction, même z)
	local gates: { number } = {}
	for index = 2, ZoneConfig.count do
		table.insert(gates, WorldLayout.zoneSpan(index) + 1)
	end
	local function blocked(cf: CFrame, size: Vector3): boolean
		for _, gz in gates do
			if math.abs(cf.Z - gz) < math.max(size.X, size.Z) * 0.6 + 0.8 then
				return true
			end
		end
		-- corps et cime : du quart de la hauteur jusqu'en haut, 85 % de la largeur
		local box = Vector3.new(size.X * 0.85, size.Y * 0.7, size.Z * 0.85)
		return #workspace:GetPartBoundsInBox(cf * CFrame.new(0, size.Y * 0.12, 0), box, op) > 0
	end
	local moved, removed = 0, 0
	for _, d in movable do
		local cf, size = d:GetBoundingBox()
		if blocked(cf, size) then
			local baseY = cf.Y - size.Y / 2
			local done = false
			for _, off in NUDGES do
				local c2 = cf + off
				local hit = workspace:Raycast(c2.Position + Vector3.new(0, size.Y, 0), Vector3.new(0, -size.Y * 2, 0), ground)
				local hitRoad = hit and hit.Instance.Name == "Road"
				if hit and not hitRoad and math.abs(hit.Position.Y - baseY) < 0.35 and not blocked(c2, size) then
					d:PivotTo(d:GetPivot() + off)
					moved += 1
					done = true
					break
				end
			end
			-- Pas de place à côté (trottoir étroit contre une façade) : plus petit, au même endroit
			local scale = d:GetScale()
			for _, k in { 0.8, 0.65 } do
				if done then
					break
				end
				d:ScaleTo(scale * k)
				local c3, s3 = d:GetBoundingBox()
				if not blocked(c3, s3) then
					moved += 1
					done = true
				end
			end
			if not done then
				d:Destroy()
				removed += 1
			end
		end
	end
	return moved, removed
end

function WorldBuilder.build(): Folder
	local existing = workspace:FindFirstChild("Map")
	if existing then
		existing:Destroy()
	end
	-- Restes du modèle de place par défaut
	for _, name in { "Baseplate", "Cube", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old and old:IsA("BasePart") then
			old:Destroy()
		end
	end
	-- Pas de Env.loadKit() : le mobilier (lampadaires, bancs, drapeaux, pneus) est construit en
	-- pièces simples, que studify() passe en blocs à studs comme le reste de la map.
	local map = Instance.new("Folder")
	map.Name = "Map"
	local island = folder(map, "Island")
	buildTerrain(island)
	buildSky(map)
	buildHub(map, island)
	WorldBuilder.alley = buildAlley(map, island)
	local bases = folder(map, "PlayerBases")
	WorldBuilder.bases = {}
	for i = 1, WorldLayout.BASE_COUNT do
		WorldBuilder.bases[i] = buildBase(bases, i)
	end
	buildTraining(map, island)
	buildSecret(map)
	finishTerrain()
	studify(map)
	softenNeon(map)
	map.Parent = workspace
	local moved, removed = declutter(map)
	print(string.format("[WorldBuilder] décors corrigés : %d déplacés ou réduits, %d retirés", moved, removed))
	WorldBuilder.map = map
	return map
end

return WorldBuilder
