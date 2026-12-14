--!strict
-- Kit de la ville « moins cubique » (blender/townkit.py → assets/kits/townkit.fbx), rangé dans
-- ServerStorage.TownKit : une MeshPart par pièce, d'une seule couleur, que l'on clone, étire et
-- recolore. TownData.kits donne la boîte finale de chaque pièce posée par blender/town.py ; les
-- accessoires (arbres, lampadaires, bancs, poubelles, fleurs) passent par les fonctions ci-dessous.
-- Sans le kit, TownKit.available() est faux et WorldBuilder garde les blocs d'avant.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
type MetaT = { [string]: { size: Vector3, center: Vector3, tris: number } }
local Config = ReplicatedStorage:WaitForChild("Shared").Config
-- deux kits : la ville (TownKit) et ses bâtiments de jeu (HubKit, blender/hubkit.py)
local Meta: MetaT = table.clone(require(Config.TownKitMeta) :: MetaT)
for k, v in require(Config.HubKitMeta) :: MetaT do
	Meta[k] = v
end

local TownKit = {}

local C = Color3.fromRGB
local V = Vector3.new

-- Drapeaux (comme les blocs de TownData) : 1 néon, 2 verre, 4 sans collision, 8 sans ombre
local NEON, GLASSY, NOCOLLIDE, NOSHADOW = 1, 2, 4, 8

-- Pièces qui se traversent quoi qu'il arrive (décor fin) et pièces sur lesquelles on marche
local SOLID: { [string]: Enum.CollisionFidelity } = {
	Stoop = Enum.CollisionFidelity.Box,
	Curb = Enum.CollisionFidelity.Box,
	MoundA = Enum.CollisionFidelity.Hull,
	MoundB = Enum.CollisionFidelity.Hull,
	RoofHip = Enum.CollisionFidelity.Hull,
	RoofMansard = Enum.CollisionFidelity.Hull,
	RoofGable = Enum.CollisionFidelity.Hull,
	BalconySlab = Enum.CollisionFidelity.Box,
	Bench = Enum.CollisionFidelity.Box,
	Bin = Enum.CollisionFidelity.Box,
	Hydrant = Enum.CollisionFidelity.Box,
	WaterTower = Enum.CollisionFidelity.Hull,
	Chimney = Enum.CollisionFidelity.Box,
	TreeTrunkA = Enum.CollisionFidelity.Box,
	TreeTrunkB = Enum.CollisionFidelity.Box,
	TreeTrunkC = Enum.CollisionFidelity.Box,
	LampPost = Enum.CollisionFidelity.Box,
	-- bâtiments de jeu (HubKit) : murs, marches et arches suivent le maillage
	Garage_Body = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Garage_Roof = Enum.CollisionFidelity.Hull,
	Garage_Door = Enum.CollisionFidelity.Box,
	Garage_Glass = Enum.CollisionFidelity.Box,
	Garage_Drum = Enum.CollisionFidelity.Box,
	Machine_Base = Enum.CollisionFidelity.Box,
	Machine_Body = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Machine_Roof = Enum.CollisionFidelity.Hull,
	Machine_Pad = Enum.CollisionFidelity.Box,
	Machine_Console = Enum.CollisionFidelity.Box,
	Portal_Dais = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Portal_Arch = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Market_Deck = Enum.CollisionFidelity.Box,
	Stall_Wood = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Cart_Body = Enum.CollisionFidelity.Box,
}

local templates: { [string]: MeshPart } = {}
for _, name in { "TownKit", "HubKit" } do
	local folder = ServerStorage:FindFirstChild(name)
	if folder then
		for _, d in folder:GetDescendants() do
			if d:IsA("MeshPart") then
				templates[d.Name] = d
			end
		end
	end
end

-- À lancer en mode Édition (plugin ou barre de commande) après avoir inséré le kit : règle la
-- collision de chaque modèle (boîte ou enveloppe sur ce qu'on touche, boîte sinon).
function TownKit.prepare(kit: Instance)
	for _, d in kit:GetDescendants() do
		if d:IsA("MeshPart") then
			d.CollisionFidelity = SOLID[d.Name] or Enum.CollisionFidelity.Box
			d.Anchored = true
		end
	end
end

function TownKit.available(): boolean
	return templates.WinFrame ~= nil and templates.TreeCrownA ~= nil
end

-- Bâtiments de jeu en pièces Blender (ServerStorage.HubKit) : sinon WorldBuilder garde les blocs.
function TownKit.hubAvailable(): boolean
	return templates.Garage_Body ~= nil and templates.Stall_Wood ~= nil and templates.Portal_Arch ~= nil
end

-- Pose une pièce : cf = centre de sa boîte (orienté), size = taille finale.
function TownKit.place(parent: Instance, piece: string, cf: CFrame, size: Vector3, color: Color3, flags: number?): MeshPart?
	local t = templates[piece]
	if not t then
		return nil
	end
	local f = flags or 0
	local p = t:Clone()
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.TextureID = ""
	p.Material = Enum.Material.SmoothPlastic
	if bit32.band(f, NEON) ~= 0 then
		p.Material = Enum.Material.Neon
	elseif bit32.band(f, GLASSY) ~= 0 then
		p.Material = Enum.Material.Glass
		p.Transparency = 0.35
		p.Reflectance = 0.1
	end
	local fidelity = SOLID[piece]
	local collide = fidelity ~= nil and bit32.band(f, NOCOLLIDE) == 0
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	-- CollisionFidelity ne s'écrit pas en jeu : elle est réglée sur les modèles du kit dans Studio
	-- (TownKit.prepare, lancé une fois en mode Édition après l'insertion du kit).
	-- petites pièces : pas d'ombre (moins de travail pour le moteur, rien ne se voit en moins)
	p.CastShadow = bit32.band(f, NOSHADOW) == 0 and size.Magnitude > 3
	p.Parent = parent
	return p
end

-- Pose une pièce par son origine Blender (base, centre) avec une échelle par axe.
function TownKit.at(parent: Instance, piece: string, origin: CFrame, scale: Vector3, color: Color3, flags: number?): MeshPart?
	local m = Meta[piece]
	if not m then
		return nil
	end
	return TownKit.place(parent, piece, origin * CFrame.new(m.center * scale), m.size * scale, color, flags)
end

------------------------------------------------------------------ accessoires
local TREES = { "A", "B", "C" }
local CROWNS = {
	[""] = { C(92, 178, 70), C(76, 160, 64), C(110, 190, 76), C(70, 150, 80) },
	orange = { C(240, 150, 80), C(232, 120, 60), C(250, 176, 90) },
	pink = { C(255, 160, 190), C(250, 140, 176), C(255, 186, 206) },
}
local TRUNK = C(122, 84, 56)

local function pick<T>(list: { T }, seed: number): T
	return list[(seed % #list) + 1]
end

-- Graine stable par position : le même arbre a toujours la même forme
local function seedOf(cf: CFrame): number
	return math.abs(math.floor(cf.X * 7.3 + cf.Z * 13.1))
end

function TownKit.tree(parent: Instance, cf: CFrame, scale: number, tint: string)
	local seed = seedOf(cf)
	local kind = pick(TREES, seed)
	local s = scale * 0.95
	local m = Instance.new("Model")
	m.Name = "Tree"
	TownKit.at(m, "TreeTrunk" .. kind, cf, V(s, s, s), TRUNK)
	TownKit.at(m, "TreeCrown" .. kind, cf, V(s, s * (0.92 + (seed % 5) * 0.04), s), pick(CROWNS[tint] or CROWNS[""], seed // 3), NOCOLLIDE)
	m.Parent = parent
end

function TownKit.lamp(parent: Instance, cf: CFrame)
	-- Le lampadaire du kit avance sa lanterne vers -Z ; l'ancien vers -X : on tourne de 90°.
	local base = cf * CFrame.Angles(0, math.pi / 2, 0)
	local m = Instance.new("Model")
	m.Name = "Lamp"
	TownKit.at(m, "LampPost", base, V(1.15, 1.15, 1.15), C(44, 48, 60))
	local glass = TownKit.at(m, "LampGlass", base, V(1.15, 1.15, 1.15), C(236, 232, 220), NOCOLLIDE)
	if glass then
		glass.Material = Enum.Material.Glass
		glass.Transparency = 0.1
		glass:SetAttribute("NightColor", C(255, 225, 160))
		glass:AddTag("NightGlow")
		local pl = Instance.new("PointLight")
		pl.Color = C(255, 225, 160)
		pl.Brightness = 1.6
		pl.Range = 22
		pl.Shadows = false
		pl.Enabled = false
		pl:AddTag("NightLight")
		pl.Parent = glass
	end
	m.Parent = parent
end

function TownKit.bench(parent: Instance, cf: CFrame)
	TownKit.at(parent, "Bench", cf, V(1, 1, 1), C(168, 108, 60))
	TownKit.at(parent, "BenchIron", cf, V(1, 1, 1), C(44, 48, 60), NOCOLLIDE)
end

function TownKit.bin(parent: Instance, cf: CFrame)
	TownKit.at(parent, "Bin", cf, V(1, 1, 1), C(60, 120, 80))
end

local FLOWERS = { C(255, 120, 160), C(255, 214, 90), C(250, 250, 250), C(190, 140, 255), C(255, 140, 70), C(240, 70, 80) }
function TownKit.flowers(parent: Instance, cf: CFrame)
	local seed = seedOf(cf)
	local r = cf * CFrame.Angles(0, seed % 6, 0)
	TownKit.at(parent, "FlowerLeaves", r, V(0.55, 0.7, 0.55), C(80, 160, 70), NOCOLLIDE + NOSHADOW)
	TownKit.at(parent, "FlowerHeads", r, V(0.55, 0.7, 0.55), pick(FLOWERS, seed), NOCOLLIDE + NOSHADOW)
end

return TownKit
