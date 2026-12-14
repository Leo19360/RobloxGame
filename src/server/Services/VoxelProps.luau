--!strict
-- Végétation et petits décors en blocs à studs (style Roblox classique), à la place des modèles
-- lisses du kit Blender pour ce qui est naturel : arbres, sapins, palmiers, cactus, champignons,
-- arbres morts, clôtures et nuages. Chaque fonction pose un Model dont le pivot est au sol (cf).

local Terra = require(script.Parent.Terra)

local VoxelProps = {}

local V = Vector3.new
local C = Color3.fromRGB
local block = Terra.block
local tone = Terra.tone

local rng = Random.new(777)

local TRUNK = C(118, 78, 44)

local function model(parent: Instance, name: string, cf: CFrame): Model
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = cf
	m.Parent = parent
	return m
end

-- Cube posé par son centre, en coordonnées locales du modèle
local function cube(m: Model, cf: CFrame, size: Vector3, pos: Vector3, color: Color3, collide: boolean?)
	block(m, size, cf * CFrame.new(pos), color, { sides = true, collide = collide == true, shadow = size.Magnitude > 3 })
end

-- Arbre feuillu : tronc, gros cube de feuillage et cubes autour, deux tons de vert
function VoxelProps.tree(parent: Instance, cf: CFrame, s: number, leaf: Color3?): Model
	local m = model(parent, "Tree", cf)
	local g = leaf or C(76, 170, 56)
	local g2 = tone(g, 0.12)
	local th = 6 * s
	cube(m, cf, V(2, th, 2) * s ^ 0.5, V(0, th / 2, 0), TRUNK, true)
	local w = 8 * s
	cube(m, cf, V(w, w * 0.75, w), V(0, th + w * 0.3, 0), g)
	for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do
		local q = w * 0.5
		cube(m, cf, V(q, q, q), d * (w * 0.5) + V(0, th + w * 0.2, 0) + V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)), if rng:NextNumber() < 0.5 then g else g2)
	end
	cube(m, cf, V(w * 0.6, w * 0.4, w * 0.6), V(0, th + w * 0.8, 0), g2)
	return m
end

-- Sapin : couches carrées de plus en plus petites, neige possible sur chaque couche
function VoxelProps.pine(parent: Instance, cf: CFrame, s: number, snow: boolean?): Model
	local m = model(parent, "Pine", cf)
	local g, g2 = C(46, 132, 70), C(38, 114, 60)
	cube(m, cf, V(2, 4, 2) * s, V(0, 2 * s, 0), TRUNK, true)
	local y = 3 * s
	local w = 10 * s
	local k = 0
	while w > 2 * s do
		local h = 2.5 * s
		cube(m, cf, V(w, h, w), V(0, y + h / 2, 0), if k % 2 == 0 then g else g2)
		if snow then
			cube(m, cf, V(w * 0.8, 0.6 * s, w * 0.8), V(0, y + h + 0.3 * s, 0), C(244, 248, 255))
		end
		y += h
		w -= 2.4 * s
		k += 1
	end
	cube(m, cf, V(1.4, 2, 1.4) * s, V(0, y + s, 0), g)
	return m
end

-- Palmier : tronc en segments décalés, palmes en planches dans quatre directions
function VoxelProps.palm(parent: Instance, cf: CFrame, s: number): Model
	local m = model(parent, "Palm", cf)
	local x = 0
	for i = 0, 5 do
		x += 0.35 * s
		cube(m, cf, V(1.8, 2.2, 1.8) * s, V(x, (i + 0.5) * 2.2 * s, 0), if i % 2 == 0 then C(150, 110, 62) else C(132, 96, 54), true)
	end
	local top = V(x, 6 * 2.2 * s + 0.6 * s, 0)
	for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do
		cube(m, cf, V(6 * s, 0.8 * s, 2.4 * s), top + d * 3.4 * s + V(0, 0.2 * s, 0), C(66, 170, 70))
		cube(m, cf, V(2.4 * s, 0.8 * s, 2.4 * s), top + d * 6.8 * s - V(0, 0.8 * s, 0), C(56, 150, 60))
	end
	cube(m, cf, V(2.4, 1.6, 2.4) * s, top, C(66, 170, 70))
	return m
end

-- Cactus : colonne et deux bras
function VoxelProps.cactus(parent: Instance, cf: CFrame, s: number): Model
	local m = model(parent, "Cactus", cf)
	local g, g2 = C(70, 160, 76), C(58, 140, 66)
	cube(m, cf, V(2, 9, 2) * s, V(0, 4.5 * s, 0), g, true)
	cube(m, cf, V(3, 1.6, 1.6) * s, V(1.8 * s, 4 * s, 0), g2)
	cube(m, cf, V(1.6, 3.4, 1.6) * s, V(2.8 * s, 6.3 * s, 0), g)
	cube(m, cf, V(3, 1.6, 1.6) * s, V(-1.8 * s, 5.4 * s, 0), g2)
	cube(m, cf, V(1.6, 2.6, 1.6) * s, V(-2.8 * s, 7.3 * s, 0), g)
	cube(m, cf, V(1, 1, 1) * s, V(0, 9.4 * s, 0), C(255, 120, 170))
	return m
end

-- Arbre mort : tronc gris et branches en cubes
function VoxelProps.deadTree(parent: Instance, cf: CFrame, s: number): Model
	local m = model(parent, "DeadTree", cf)
	local b, b2 = C(96, 82, 70), C(80, 68, 58)
	cube(m, cf, V(1.8, 9, 1.8) * s, V(0, 4.5 * s, 0), b, true)
	cube(m, cf, V(4, 1.2, 1.2) * s, V(2.2 * s, 6 * s, 0), b2)
	cube(m, cf, V(1.2, 3, 1.2) * s, V(3.6 * s, 8 * s, 0), b)
	cube(m, cf, V(1.2, 1.2, 3.6) * s, V(0, 7.6 * s, -1.8 * s), b2)
	cube(m, cf, V(1.2, 2.6, 1.2) * s, V(0, 9.4 * s, -3 * s), b)
	return m
end

-- Champignon géant : pied blanc, chapeau en marches avec des pois
function VoxelProps.mushroom(parent: Instance, cf: CFrame, s: number, cap: Color3?): Model
	local m = model(parent, "Mushroom", cf)
	local c = cap or C(170, 90, 230)
	cube(m, cf, V(3, 7, 3) * s, V(0, 3.5 * s, 0), C(244, 238, 226), true)
	cube(m, cf, V(12, 2, 12) * s, V(0, 8 * s, 0), c, true)
	cube(m, cf, V(9, 2, 9) * s, V(0, 10 * s, 0), tone(c, 0.08))
	cube(m, cf, V(5, 1.4, 5) * s, V(0, 11.7 * s, 0), c)
	for _ = 1, 5 do
		local p = V(rng:NextInteger(-2, 2) * 2 * s, 9.1 * s, rng:NextInteger(-2, 2) * 2 * s)
		cube(m, cf, V(1.6, 0.4, 1.6) * s, p + V(0, 2 * s, 0), C(255, 255, 255))
	end
	return m
end

-- Buisson : deux ou trois cubes verts
function VoxelProps.bush(parent: Instance, cf: CFrame, s: number, color: Color3?): Model
	local m = model(parent, "Bush", cf)
	local g = color or C(70, 160, 56)
	cube(m, cf, V(4, 3, 4) * s, V(0, 1.5 * s, 0), g)
	cube(m, cf, V(3, 2.4, 3) * s, V(2 * s, 1.2 * s, 1 * s), tone(g, 0.1))
	if rng:NextNumber() < 0.6 then
		cube(m, cf, V(1, 1, 1) * s, V(-1 * s, 3.4 * s, 0), C(255, 90, 110))
	end
	return m
end

-- Morceau de clôture blanche (6,6 studs de long à l'échelle 1) : deux poteaux, deux lisses
function VoxelProps.fence(parent: Instance, cf: CFrame, s: number, color: Color3?): Model
	local m = model(parent, "Fence", cf)
	local c = color or C(245, 245, 245)
	-- le kit était orienté le long de X local
	for _, x in { -3, 3 } do
		cube(m, cf, V(0.8, 4, 0.8) * s, V(x * s, 2 * s, 0), c)
	end
	cube(m, cf, V(6.6, 0.6, 0.4) * s, V(0, 2.8 * s, 0), c)
	cube(m, cf, V(6.6, 0.6, 0.4) * s, V(0, 1.4 * s, 0), c)
	return m
end

-- Nuage en blocs blancs
function VoxelProps.cloud(parent: Instance, p: Vector3, size: number): Model
	local cf = CFrame.new(p)
	local m = model(parent, "Cloud", cf)
	local n = rng:NextInteger(4, 7)
	for i = 1, n do
		local w = size * rng:NextNumber(0.3, 0.6)
		local off = V(rng:NextNumber(-0.5, 0.5) * size, rng:NextNumber(0, 0.15) * size, rng:NextNumber(-0.3, 0.3) * size)
		local part = block(m, V(w, w * 0.5, w * 0.8), cf * CFrame.new(off), if i % 2 == 0 then C(255, 255, 255) else C(240, 244, 250), { sides = true, collide = false, shadow = false })
		part.CanQuery = false
	end
	return m
end

-- Noms du kit remplacés par une version en blocs. nil : on garde le modèle du kit.
local BUILDERS: { [string]: (parent: Instance, cf: CFrame, s: number, tint: Color3?) -> Model } = {
	TreeRound = function(p, cf, s, tint)
		return VoxelProps.tree(p, cf, s, tint)
	end,
	Pine = function(p, cf, s)
		return VoxelProps.pine(p, cf, s)
	end,
	SnowPine = function(p, cf, s)
		return VoxelProps.pine(p, cf, s, true)
	end,
	Palm = function(p, cf, s)
		return VoxelProps.palm(p, cf, s)
	end,
	Cactus = function(p, cf, s)
		return VoxelProps.cactus(p, cf, s)
	end,
	DeadTree = function(p, cf, s)
		return VoxelProps.deadTree(p, cf, s)
	end,
	Mushroom = function(p, cf, s)
		return VoxelProps.mushroom(p, cf, s * 1.2)
	end,
	MushroomSmall = function(p, cf, s)
		return VoxelProps.mushroom(p, cf, s * 0.45, C(255, 110, 140))
	end,
	Fence = function(p, cf, s, tint)
		return VoxelProps.fence(p, cf, s, tint)
	end,
}

function VoxelProps.builder(name: string): ((parent: Instance, cf: CFrame, s: number, tint: Color3?) -> Model)?
	return BUILDERS[name]
end

return VoxelProps
