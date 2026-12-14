--!strict
-- Style « blocs » : damier à picots, falaises de terre, crêtes d'herbe, arbres en cubes (Blender),
-- barrières en bois et guirlandes. Les modèles viennent du kit Blender (Art.DECOR_KIT) ;
-- sans kit, des blocs simples les remplacent.

local InsertService = game:GetService("InsertService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared.Config.Art)

local Scenery = {}

local random = Random.new(2024)
local templates: { [string]: BasePart } = {}

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end
Scenery.part = part

-- Voitures en cubes : copiées dans ReplicatedStorage.ArtKit.Cars pour que le client puisse aussi les construire.
local function loadCars()
	if Art.CAR_KIT == 0 or ReplicatedStorage:FindFirstChild("ArtKit") then
		return
	end
	local ok, model = pcall(function()
		return InsertService:LoadAsset(Art.CAR_KIT)
	end)
	if not ok or not model then
		warn("[Scenery] kit voitures non chargé :", model)
		return
	end
	local kit = Instance.new("Folder")
	kit.Name = "ArtKit"
	local cars = Instance.new("Folder")
	cars.Name = "Cars"
	cars.Parent = kit
	for _, d in (model :: Instance):GetDescendants() do
		if d:IsA("MeshPart") then
			local name = string.match(d.Name, "Car_%a+_%a+")
			if name then
				d.Name = name
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				d.CFrame = CFrame.new()
				d.Parent = cars
			end
		end
	end
	(model :: Instance):Destroy()
	kit.Parent = ReplicatedStorage
end

-- Charge les kits Blender une seule fois (les modèles doivent appartenir au créateur du jeu).
function Scenery.loadKit()
	loadCars()
	if Art.DECOR_KIT == 0 or next(templates) then
		return
	end
	local ok, model = pcall(function()
		return InsertService:LoadAsset(Art.DECOR_KIT)
	end)
	if not ok or not model then
		warn("[Scenery] kit Blender non chargé :", model)
		return
	end
	for _, d in (model :: Instance):GetDescendants() do
		if d:IsA("MeshPart") then
			for _, name in { "Tree_Round", "Tree_Tall", "Tree_Flat", "Tree_Pine", "Tree_Pink", "Tree_Orange", "Bush", "Rock", "Flowers", "Mushroom", "Fence", "Stall", "Cliff_A", "Cliff_B", "Cliff_C" } do
				if string.find(d.Name, name, 1, true) then
					d.Anchored = true
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
					d.CastShadow = true
					d.Material = Enum.Material.SmoothPlastic
					d.CollisionFidelity = Enum.CollisionFidelity.Box
					d.Name = name
					d.Parent = nil
					templates[name] = d
				end
			end
		end
	end
	(model :: Instance):Destroy()
end

-- Damier à picots sur les faces données (Top par défaut), teinté par `color`.
function Scenery.texture(p: BasePart, color: Color3, big: boolean?, faces: { Enum.NormalId }?)
	p.Color = color
	local id = if big then Art.TEX_STUDS_BIG else Art.TEX_STUDS
	if id == 0 then
		return
	end
	for _, face in faces or { Enum.NormalId.Top } do
		local t = Instance.new("Texture")
		t.Texture = "rbxassetid://" .. id
		t.Face = face
		t.Color3 = color
		t.StudsPerTileU = if big then 12 else 16
		t.StudsPerTileV = if big then 12 else 16
		t.Parent = p
	end
end

local SIDES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }

local CLIFFS = { "Cliff_A", "Cliff_B", "Cliff_C" }

-- Mur de falaise Blender (damier de terre + bord d'herbe) le long de a→b, face vers `outward`.
local function cliffWall(parent: Instance, a: Vector3, b: Vector3, height: number, outward: Vector3)
	local t = templates.Cliff_A
	if not t then
		return
	end
	local s = height / t.Size.Y
	local seg = t.Size.X * s
	local len = (b - a).Magnitude
	local n = math.max(1, math.ceil(len / seg - 0.05))
	local stretch = len / (n * seg)
	local dir = (b - a).Unit
	for i = 0, n - 1 do
		local tpl = templates[CLIFFS[random:NextInteger(1, #CLIFFS)]] or t
		local w = tpl:Clone()
		w.Size = Vector3.new(tpl.Size.X * s * stretch, tpl.Size.Y * s, tpl.Size.Z * s)
		local p = a + dir * (len * (i + 0.5) / n) + Vector3.new(0, height / 2, 0) - outward * (w.Size.Z / 2 - 2 * s)
		w.CFrame = CFrame.lookAt(p, p + outward)
		w.CanCollide = false
		w.Parent = parent
	end
end

-- Bloc de terre surmonté d'herbe. Avec le kit Blender, les côtés sont habillés de murs de falaise ;
-- sinon des « gouttes » d'herbe pendent sur les bords.
function Scenery.grassBlock(parent: Instance, center: Vector3, size: Vector3, drips: boolean?)
	if templates.Cliff_A then
		local base = center - Vector3.new(0, size.Y / 2, 0)
		local hx, hz = size.X / 2, size.Z / 2
		local dirt = part(parent, { Name = "Cliff", Size = size - Vector3.new(1, 0.4, 1), CFrame = CFrame.new(center - Vector3.new(0, 0.2, 0)), Color = Art.DIRT })
		dirt.CastShadow = false
		local top = part(parent, { Name = "CliffTop", Size = Vector3.new(size.X - 1, 1, size.Z - 1), CFrame = CFrame.new(center + Vector3.new(0, size.Y / 2 - 0.6, 0)) })
		Scenery.texture(top, Art.GRASS_TOP)
		cliffWall(parent, base + Vector3.new(-hx, 0, -hz), base + Vector3.new(hx, 0, -hz), size.Y, Vector3.new(0, 0, -1))
		cliffWall(parent, base + Vector3.new(hx, 0, hz), base + Vector3.new(-hx, 0, hz), size.Y, Vector3.new(0, 0, 1))
		cliffWall(parent, base + Vector3.new(-hx, 0, hz), base + Vector3.new(-hx, 0, -hz), size.Y, Vector3.new(-1, 0, 0))
		cliffWall(parent, base + Vector3.new(hx, 0, -hz), base + Vector3.new(hx, 0, hz), size.Y, Vector3.new(1, 0, 0))
		return top
	end
	local dirt = part(parent, { Name = "Cliff", Size = size - Vector3.new(0, 2, 0), CFrame = CFrame.new(center - Vector3.new(0, 1, 0)) })
	Scenery.texture(dirt, Art.DIRT, true, SIDES)
	local top = part(parent, { Name = "CliffTop", Size = Vector3.new(size.X + 1, 2, size.Z + 1), CFrame = CFrame.new(center + Vector3.new(0, size.Y / 2 - 1, 0)) })
	Scenery.texture(top, Art.GRASS_TOP, false, { Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right })
	if drips then
		local y = center.Y + size.Y / 2 - 2
		local hx, hz = size.X / 2 + 0.5, size.Z / 2 + 0.5
		for _, edge in { { Vector3.new(1, 0, 0), size.X, Vector3.new(0, 0, -hz) }, { Vector3.new(1, 0, 0), size.X, Vector3.new(0, 0, hz) },
			{ Vector3.new(0, 0, 1), size.Z, Vector3.new(-hx, 0, 0) }, { Vector3.new(0, 0, 1), size.Z, Vector3.new(hx, 0, 0) } } do
			local dir: Vector3, len: number, off: Vector3 = edge[1], edge[2], edge[3]
			local s = -len / 2 + 2
			while s < len / 2 - 2 do
				local w = random:NextInteger(2, 5)
				local h = random:NextInteger(1, 4)
				if random:NextNumber() < 0.55 then
					local dsize = if dir.X ~= 0 then Vector3.new(w, h, 1.2) else Vector3.new(1.2, h, w)
					local d = part(parent, { Name = "Drip", Size = dsize, CFrame = CFrame.new(center.X + off.X + dir.X * (s + w / 2), y - h / 2, center.Z + off.Z + dir.Z * (s + w / 2)),
						Color = if random:NextNumber() < 0.5 then Art.GRASS_TOP else Art.GRASS, CastShadow = false })
					d.CanCollide = false
				end
				s += w + random:NextInteger(1, 4)
			end
		end
	end
	return top
end

-- Modèle du kit (ou bloc de secours), posé au sol à `cf`.
function Scenery.prop(parent: Instance, name: string, cf: CFrame, scale: number?): Instance
	scale = scale or 1
	local t = templates[name]
	if t then
		local c = t:Clone()
		c.Size = t.Size * (scale :: number)
		c.CFrame = cf * CFrame.new(0, c.Size.Y / 2, 0)
		c.Parent = parent
		return c
	end
	-- Secours : blocs simples dans le même esprit
	local m = Instance.new("Model")
	m.Name = name
	local s = scale :: number
	if string.sub(name, 1, 4) == "Tree" then
		local h = (if name == "Tree_Pine" then 8 else 10) * s
		part(m, { Name = "Trunk", Size = Vector3.new(3, h, 3) * Vector3.new(s, 1, s), CFrame = cf * CFrame.new(0, h / 2, 0), Color = Color3.fromRGB(122, 74, 38), CanCollide = false })
		if name == "Tree_Pine" then
			for i, w in { 12, 9, 6, 3 } do
				part(m, { Name = "Leaves", Size = Vector3.new(w, 4, w) * s, CFrame = cf * CFrame.new(0, h + (i - 0.5) * 4 * s, 0), Color = Color3.fromRGB(47, 125, 58), CanCollide = false })
			end
		else
			part(m, { Name = "Leaves", Size = Vector3.new(12, 5, 12) * s, CFrame = cf * CFrame.new(0, h + 2.5 * s, 0), Color = Art.GRASS, CanCollide = false })
			part(m, { Name = "Leaves", Size = Vector3.new(8, 3, 8) * s, CFrame = cf * CFrame.new(0, h + 6.5 * s, 0), Color = Art.GRASS_TOP, CanCollide = false })
		end
	elseif name == "Bush" then
		part(m, { Name = "Leaves", Size = Vector3.new(7, 4, 6) * s, CFrame = cf * CFrame.new(0, 2 * s, 0), Color = Art.GRASS, CanCollide = false })
	elseif name == "Rock" then
		part(m, { Name = "Stone", Size = Vector3.new(6, 3.5, 4.5) * s, CFrame = cf * CFrame.new(0, 1.75 * s, 0), Color = Color3.fromRGB(142, 142, 150), CanCollide = false })
	elseif name == "Fence" then
		for _, x in { -3.5, 3.5 } do
			part(m, { Name = "Post", Size = Vector3.new(1, 4, 1) * s, CFrame = cf * CFrame.new(x * s, 2 * s, 0), Color = Color3.fromRGB(142, 94, 48), CanCollide = false })
		end
		for _, y in { 1.25, 2.75 } do
			part(m, { Name = "Rail", Size = Vector3.new(7, 0.5, 0.5) * s, CFrame = cf * CFrame.new(0, y * s, 0), Color = Art.WOOD, CanCollide = false })
		end
	elseif name == "Stall" then
		part(m, { Name = "Counter", Size = Vector3.new(9, 2.5, 3) * s, CFrame = cf * CFrame.new(0, 1.25 * s, 0), Color = Art.WOOD })
		part(m, { Name = "Awning", Size = Vector3.new(10, 0.6, 6) * s, CFrame = cf * CFrame.new(0, 7.5 * s, 0) * CFrame.Angles(math.rad(-12), 0, 0), Color = Color3.fromRGB(226, 59, 59) })
	end
	m.Parent = parent
	return m
end

local TREES = { "Tree_Round", "Tree_Round", "Tree_Round", "Tree_Tall", "Tree_Tall", "Tree_Flat", "Tree_Pine", "Tree_Pine", "Tree_Pink", "Tree_Orange" }
function Scenery.randomTree(parent: Instance, pos: Vector3, scaleMin: number?, scaleMax: number?)
	local name = TREES[random:NextInteger(1, #TREES)]
	local s = random:NextNumber(scaleMin or 0.9, scaleMax or 1.3)
	return Scenery.prop(parent, name, CFrame.new(pos) * CFrame.Angles(0, math.rad(90 * random:NextInteger(0, 3)), 0), s)
end

-- Barrière en bois de a vers b (segments de 8 studs × scale), au sol.
function Scenery.fenceLine(parent: Instance, a: Vector3, b: Vector3, scale: number?)
	local s = scale or 1
	local seg = 8 * s
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / seg + 0.5))
	local dir = (b - a).Unit
	for i = 0, n - 1 do
		local p = a + dir * (len * (i + 0.5) / n)
		Scenery.prop(parent, "Fence", CFrame.lookAt(p, p + dir) * CFrame.Angles(0, math.rad(90), 0), s * (len / n) / seg)
	end
end

local BULBS = { Color3.fromRGB(255, 60, 60), Color3.fromRGB(255, 210, 40), Color3.fromRGB(70, 220, 90), Color3.fromRGB(60, 150, 255), Color3.fromRGB(255, 120, 220) }

-- Guirlande lumineuse qui pend entre a et b.
function Scenery.lights(parent: Instance, a: Vector3, b: Vector3, spacing: number?, sag: number?)
	local step = spacing or 4
	local len = (b - a).Magnitude
	local n = math.max(2, math.floor(len / step))
	local span = 24
	local dip = sag or 2
	local wire = Instance.new("Model")
	wire.Name = "Lights"
	for i = 0, n do
		local t = i / n
		local p = a:Lerp(b, t)
		local local_ = (t * len) % span / span
		p -= Vector3.new(0, math.sin(local_ * math.pi) * dip, 0)
		local bulb = part(wire, { Name = "Bulb", Size = Vector3.new(0.7, 0.9, 0.7), CFrame = CFrame.new(p), Color = BULBS[i % #BULBS + 1],
			Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		bulb.Shape = Enum.PartType.Block
	end
	wire.Parent = parent
	return wire
end

function Scenery.lighting()
	Lighting.ClockTime = 13.5
	Lighting.Brightness = 3
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(120, 120, 135)
	Lighting.OutdoorAmbient = Color3.fromRGB(165, 170, 180)
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.2
	local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atm.Density = 0.22
	atm.Offset = 0.1
	atm.Haze = 0
	atm.Glare = 0
	atm.Color = Color3.fromRGB(190, 225, 255)
	atm.Decay = Color3.fromRGB(120, 180, 240)
	atm.Parent = Lighting
	if not Lighting:FindFirstChildOfClass("Sky") then
		Instance.new("Sky").Parent = Lighting
	end
	local cc = Lighting:FindFirstChild("BlocksColor") or Instance.new("ColorCorrectionEffect")
	cc.Name = "BlocksColor";
	(cc :: ColorCorrectionEffect).Saturation = 0.25;
	(cc :: ColorCorrectionEffect).Contrast = 0.05;
	(cc :: ColorCorrectionEffect).Brightness = 0.02
	cc.Parent = Lighting
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.45
	clouds.Density = 0.6
	clouds.Color = Color3.new(1, 1, 1)
	clouds.Parent = workspace.Terrain
end

return Scenery
