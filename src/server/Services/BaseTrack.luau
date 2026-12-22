--!strict
-- Construit le circuit et le décor d'une base pour un niveau donné (BaseConfig) : route le long du tracé
-- (TrackPath), bordures ou barrières, remblais, piliers, portique de départ, lanternes, sol, plans d'eau
-- et décor du thème. Tout va dans le dossier « Circuit » de la base : changer de niveau le remplace.
-- Le reste de la base (portail, podium des pilotes, tir à la corde) ne bouge pas : voir WorldBuilder.buildBase.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local BaseConfig = require(Shared.Config.BaseConfig)
local TrackPath = require(Shared.TrackPath)
local WorldLayout = require(Shared.WorldLayout)

local Env = require(script.Parent.Env)
local VoxelProps = require(script.Parent.VoxelProps)
local VoxelKit = require(script.Parent.VoxelKit)

local BaseTrack = {}

local V = Vector3.new
local C = Color3.fromRGB
local PLASTIC = Enum.Material.Plastic

local HALF_W = TrackPath.WIDTH / 2
local EDGE = HALF_W + 0.6 -- bord extérieur des bordures
local TOP = TrackPath.ROAD_TOP
local HIGH = 1.2 -- au-dessus : la route a des barrières
local LOW = 3.5 -- en dessous : remblai plein ; au-dessus : piliers

type Rect = { x: number, z: number, w: number, d: number }

local function prop(parent: Instance, name: string, cf: CFrame, s: number, tint: Color3?)
	if name == "Tires" then
		Env.tires(parent, cf)
	elseif name == "Cone" then
		Env.cone(parent, cf)
	elseif name == "Lamp" then
		Env.lamp(parent, cf, tint)
	elseif name == "Flowers" then
		Env.flowers(parent, cf)
	elseif name == "Rock" then
		Env.rock(parent, cf, s)
	else
		local make: any = VoxelProps.builder(name) or VoxelKit.builder(name)
		if make then
			make(parent, cf, s, tint)
		end
	end
end

local function solid(parent: Instance, size: Vector3, cf: CFrame, color: Color3): Part
	return Env.part(parent, size, cf, color, PLASTIC)
end

-- Pièce sans collision ni ombre (marquages, petits détails)
local function mark(parent: Instance, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Env.deco(parent, size, cf, color, PLASTIC)
	p.CastShadow = false
	return p
end

function BaseTrack.build(base: Model, level: number): Folder
	local def = BaseConfig.get(level)
	local theme = def.theme
	local path = TrackPath.get(level)
	local samples, count = path.samples, #path.samples
	local cf = base:GetAttribute("Pivot") :: CFrame
	local rng = Random.new(level * 100 + ((base:GetAttribute("Index") :: number?) or 0))

	local old = base:FindFirstChild("Circuit")
	local f = Instance.new("Folder")
	f.Name = "Circuit"
	local road = Instance.new("Folder")
	road.Name = "Road"
	road.Parent = f
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = f

	local function sample(i: number): TrackPath.Sample
		return samples[(i - 1) % count + 1]
	end
	-- Distance (vue de dessus) entre un point et l'axe de la route, sous la hauteur maxY seulement
	local function trackDistance(x: number, z: number, maxY: number): number
		local best = math.huge
		for i = 1, count, 2 do
			local p = samples[i].pos
			if p.Y < maxY then
				local dx, dz = p.X - x, p.Z - z
				best = math.min(best, dx * dx + dz * dz)
			end
		end
		return math.sqrt(best)
	end

	------------------------------------------------------------------ sol
	solid(f, V(110, 0.2, 143), cf * CFrame.new(0, 0, 1.5), theme.ground).Name = "Ground"
	local gx, gz = 110 / 6, 143 / 8
	for i = 0, 5 do
		for j = 0, 7 do
			if (i + j) % 2 == 0 then
				mark(f, V(gx, 0.06, gz), cf * CFrame.new(-55 + (i + 0.5) * gx, 0.1, -70 + (j + 0.5) * gz), theme.ground2)
			end
		end
	end
	mark(f, V(9, 0.08, 46), cf * CFrame.new(0, 0.13, -47), theme.ground2:Lerp(C(255, 255, 255), 0.35)) -- allée du portail au podium
	local pools: { Rect } = theme.pools or {}
	for _, r in pools do
		mark(f, V(r.w + 2, 0.14, r.d + 2), cf * CFrame.new(r.x, 0.14, r.z), theme.support)
		local liquid = mark(f, V(r.w, 0.2, r.d), cf * CFrame.new(r.x, 0.17, r.z), theme.poolColor or C(60, 160, 230))
		liquid.Name = "Pool"
		if theme.poolGlow then
			liquid.Material = Enum.Material.Neon
		else
			liquid.Reflectance = 0.12
		end
	end

	------------------------------------------------------------------ route
	local pillars: { Vector2 } = {}
	-- Un pilier ne se pose ni sur une route plus basse, ni sur le podium, le tir à la corde ou l'allée
	local function pillarFits(x: number, z: number, half: number, y: number): boolean
		if math.abs(x) > 54 or z < -69 or z > 73 then
			return false
		end
		if math.abs(x) < 9 and (z < -24 or z > -3) and z < 55 then
			return false
		end
		if Vector2.new(x, z - WorldLayout.ARRIVAL.Z).Magnitude < 12.5 then
			return false
		end
		return trackDistance(x, z, y - 3) >= EDGE + half - 0.05
	end

	local MAX_LEN, MAX_TURN, MAX_PITCH = 12, math.rad(10), math.rad(2.5)
	local i, k = 1, 0
	local sincePillar, sinceLamp, lampSide = 99, 0, 1
	while i <= count do
		local a = sample(i)
		local flatA = Vector2.new(a.dir.X, a.dir.Z).Unit
		local j = i + 1
		while j <= count do
			local b = sample(j)
			local flatB = Vector2.new(b.dir.X, b.dir.Z).Unit
			local turn = math.acos(math.clamp(flatA:Dot(flatB), -1, 1))
			if turn > MAX_TURN or math.abs(math.asin(b.dir.Y) - math.asin(a.dir.Y)) > MAX_PITCH or (j - i) * path.step >= MAX_LEN then
				break
			end
			j += 1
		end
		j = math.min(j, count + 1)
		local b = sample(j)
		local midS = sample((i + j) // 2)
		local p0, p1 = a.pos + V(0, TOP, 0), b.pos + V(0, TOP, 0)
		local len = (p1 - p0).Magnitude
		local mid = (p0 + p1) / 2
		local segCf = cf * CFrame.lookAt(mid, p1)
		local curve = midS.curve
		local turn = len * math.abs(curve)
		local y = mid.Y - TOP
		local high = y >= HIGH
		local thick = if y < 0.35 then TOP else HIGH
		local deckLen = len + 2 * math.tan(turn / 2) * HALF_W + 0.06
		solid(road, V(TrackPath.WIDTH, thick, deckLen), segCf * CFrame.new(0, -thick / 2, 0), theme.road).Name = "Track"
		for _, sd in { -1, 1 } do
			-- à droite (+X) l'intérieur du virage quand curve > 0
			local edgeLen = len * (1 - sd * (HALF_W + 0.3) * curve) + 0.12
			local color = if k % 2 == 0 then theme.kerbA else theme.kerbB
			if high then
				solid(road, V(0.6, 2.8, edgeLen), segCf * CFrame.new(sd * (HALF_W + 0.3), 0.1, 0), color).Name = "Rail"
			else
				mark(road, V(0.6, 0.7, edgeLen), segCf * CFrame.new(sd * (HALF_W + 0.3), -0.2, 0), color).Name = "Kerb"
			end
		end
		if turn < 0.01 or k % 2 == 0 then
			mark(road, V(0.35, 0.06, math.min(4.5, len * 0.6)), segCf * CFrame.new(0, 0.02, 0), theme.line)
		end

		-- dessous : montagne pleine, remblai bas ou piliers
		local flatCf = cf * CFrame.lookAt(V(mid.X, 0, mid.Z), V(p1.X, 0, p1.Z))
		local low = math.min(p0.Y, p1.Y)
		if y >= 0.35 and (theme.hill or y < LOW) then
			local h = low - 0.5
			if h > 0.1 then
				solid(road, V(TrackPath.WIDTH + (if theme.hill then 2 else 0), h, deckLen), flatCf * CFrame.new(0, h / 2, 0), theme.support)
				if theme.hill and h > 2 then
					solid(road, V(TrackPath.WIDTH + 5, h * 0.55, deckLen + 0.6), flatCf * CFrame.new(0, h * 0.275, 0), theme.support:Lerp(C(0, 0, 0), 0.12))
				end
			end
		end
		sincePillar += len
		if not theme.hill and y >= LOW and sincePillar >= 20 then
			local under = low - HIGH
			local placed = 0
			for _, sd in { -1, 1 } do
				for _, size in { 1.7, 0.75 } do
					local p = flatCf * CFrame.new(sd * (EDGE + size / 2 + 0.02), 0, 0)
					local l = cf:PointToObjectSpace(p.Position)
					if pillarFits(l.X, l.Z, size / 2, y) then
						solid(road, V(size, under + 1, size), p * CFrame.new(0, (under + 1) / 2, 0), theme.support).Name = "Pillar"
						solid(road, V(size + 0.7, 0.8, size + 0.7), p * CFrame.new(0, under + 1.1, 0), theme.kerbA)
						table.insert(pillars, Vector2.new(l.X, l.Z))
						placed += 1
						break
					end
				end
			end
			if placed > 0 then
				solid(road, V(2 * EDGE + 0.6, 0.7, 1.4), flatCf * CFrame.new(0, under - 0.1, 0), theme.support)
				sincePillar = 0
			end
		end

		-- lanternes sur le bord, un côté puis l'autre
		sinceLamp += len
		if sinceLamp >= 30 then
			local p = segCf * CFrame.new(lampSide * (EDGE + 0.4), 0, 0)
			local l = cf:PointToObjectSpace(p.Position)
			if high or trackDistance(l.X, l.Z, 100) >= EDGE + 0.2 then
				local upright = CFrame.new(p.Position) * cf.Rotation
				mark(road, V(0.5, 4.4, 0.5), upright * CFrame.new(0, 1.8, 0), theme.support)
				Env.nightGlass(road, V(1, 1, 1), upright * CFrame.new(0, 4.4, 0), theme.glow, theme.glow)
				sinceLamp, lampSide = 0, -lampSide
			end
		end
		k += 1
		i = j
	end

	------------------------------------------------------------------ portique de départ
	-- Au milieu de la plus longue ligne droite plate sans route au-dessus
	local bestLen, bestAt = 0, 1
	local runStart: number? = nil
	for n = 1, count + 1 do
		local s = if n <= count then samples[n] else nil
		local ok = false
		if s and s.curve == 0 and math.abs(s.dir.Y) < 0.02 then
			ok = true
			for m = 1, count, 3 do
				local q = samples[m].pos
				if q.Y > s.pos.Y + 3 and math.abs(q.X - s.pos.X) < 16 and math.abs(q.Z - s.pos.Z) < 16 then
					ok = false
					break
				end
			end
		end
		if ok then
			runStart = runStart or n
		elseif runStart then
			if n - runStart > bestLen then
				bestLen, bestAt = n - runStart, (n + runStart) // 2
			end
			runStart = nil
		end
	end
	do
		local s = sample(bestAt)
		local at = s.pos + V(0, TOP, 0)
		local g = cf * CFrame.lookAt(at, at + V(s.dir.X, 0, s.dir.Z))
		mark(f, V(TrackPath.WIDTH, 0.06, 2), g * CFrame.new(0, 0.03, 0), C(250, 250, 250))
		for n = 0, 6 do
			mark(f, V(2, 0.06, 1), g * CFrame.new(-6 + n * 2, 0.05, if n % 2 == 0 then 0.5 else -0.5), C(28, 28, 34))
		end
		for _, sd in { -1, 1 } do
			solid(f, V(1, 14.4, 1.4), g * CFrame.new(sd * (EDGE + 0.55), 6, 0), theme.support)
			mark(f, V(1.4, 0.6, 1.8), g * CFrame.new(sd * (EDGE + 0.55), 13.4, 0), theme.kerbA)
		end
		local banner = solid(f, V(2 * EDGE + 0.4, 2.6, 0.8), g * CFrame.new(0, 11.6, 0), theme.kerbA:Lerp(C(20, 20, 30), 0.55))
		banner.Name = "StartBanner"
		banner.CanCollide = false
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			sg.CanvasSize = Vector2.new(780, 130)
			sg.LightInfluence = 0.2
			sg.Parent = banner
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(0.94, 0.8)
			t.Position = UDim2.fromScale(0.03, 0.1)
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = Color3.new(1, 1, 1)
			t.Text = Format.upper(def.name)
			t.Parent = sg
		end
	end

	------------------------------------------------------------------ décor du thème
	local blocks: { Rect } = table.clone(pools)
	for _, side in { -1, 1 } do
		for _, z in { -28, 28 } do
			local free = true
			for dz = -18, 18, 4 do
				if trackDistance(side * 41, z + dz, 100) < EDGE + 0.4 then
					free = false
				end
			end
			if free then
				local make: any = VoxelKit.builder("Grandstand")
				make(decor, cf * CFrame.new(side * 47, 0.1, z) * CFrame.Angles(0, side * math.pi / 2, 0), 1.1, theme.kerbB, true)
				table.insert(blocks, { x = side * 47, z = z, w = 15, d = 36 })
			end
		end
	end
	-- Zones gardées libres : { x, z, rayon }
	local taken: { Vector3 } = {
		V(0, WorldLayout.ARRIVAL.Z, 12.5), V(-15, WorldLayout.ARRIVAL.Z, 5.5), -- podium, panneau « Arrivée »
		V(14.5, 42, 7), V(-13, 44, 4.5), V(-12.5, 22, 3), -- panneau, pneus et banc du tir à la corde
		V(-22, -66, 3), V(22, -66, 3), V(-14, -71, 3), V(14, -71, 3), -- lampadaires et portail
	}
	for _, p in pillars do
		table.insert(taken, V(p.X, p.Y, 1.3))
	end
	local function free(x: number, z: number, r: number): boolean
		if math.abs(x) + r > 54.5 or z - r < -69.5 or z + r > 73.5 then
			return false
		end
		if math.abs(x) < 8 + r and (z < -24 or (z > -3 - r and z < 54 + r)) then
			return false
		end
		for _, t in taken do
			if Vector2.new(x - t.X, z - t.Y).Magnitude < r + t.Z then
				return false
			end
		end
		for _, b in blocks do
			if math.abs(x - b.x) < b.w / 2 + r and math.abs(z - b.z) < b.d / 2 + r then
				return false
			end
		end
		return trackDistance(x, z, 100) >= EDGE + 0.3 + r
	end
	local totem = theme.totem
	if totem then
		for _, sd in { -1, 1 } do
			for _, at in { V(17, 0, -37), V(16, 0, -34), V(20, 0, -40) } do
				if free(sd * at.X, at.Z, totem.r) then
					prop(decor, totem.name, cf * CFrame.new(sd * at.X, 0.1, at.Z), totem.s, totem.tint)
					table.insert(taken, V(sd * at.X, at.Z, totem.r))
					break
				end
			end
		end
	end
	if trackDistance(0, -34, 100) > EDGE + 1 then
		Env.flag(decor, cf * CFrame.new(0, 0.1, -34))
	end
	for _, it in theme.props do
		for _ = 1, it.n do
			for _ = 1, 25 do
				local s = rng:NextNumber(it.s0, it.s1)
				local r = it.r * s / it.s1
				local x, z = rng:NextNumber(-54, 54), rng:NextNumber(-69, 73)
				if free(x, z, r) then
					prop(decor, it.name, cf * CFrame.new(x, 0.1, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), s, it.tint)
					table.insert(taken, V(x, z, r))
					break
				end
			end
		end
	end

	if old then
		old:Destroy()
	end
	base:SetAttribute("Level", level)
	f.Parent = base
	return f
end

return BaseTrack
