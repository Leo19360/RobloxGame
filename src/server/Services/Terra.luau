--!strict
-- Sol, falaises et reliefs de l'île en blocs à studs (style Roblox classique) :
--   * dessus en damier deux tons, studs sur le dessus ;
--   * falaises en cubes de terre en damier, herbe (ou sable, neige…) qui déborde en coulures ;
--   * dessous en escalier inversé, cubes qui pendent ;
--   * reliefs (mesas, volcans, glaciers, aiguilles, buttes) en colonnes de blocs.
--
-- Ordre de construction (WorldBuilder) :
--   1. Terra.setup(dossier) ;
--   2. la carte est construite : les reliefs et les taches de couleur sont enregistrés ;
--   3. Terra.landmass(spec) pose le sol, les falaises, le dessous et les reliefs.
-- Les autres fonctions (rochers, îlots, pierres de gué…) posent leurs blocs tout de suite.
--
-- Pour garder un nombre de pièces raisonnable : une grande dalle par zone porte la couleur claire,
-- seules les cases foncées du damier sont des pièces ; le corps d'une colonne de relief n'est posé
-- que là où il dépasse d'un voisin.

local Terra = {}

local V = Vector3.new
local C = Color3.fromRGB
local noise = math.noise
local floor = math.floor
local M = Enum.Material
local Art = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Art)
local STUDS = if Art.STUD_SURFACES then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
local INLET = if Art.STUD_SURFACES then Enum.SurfaceType.Inlet else Enum.SurfaceType.Smooth

local rng = Random.new(4242)
local root: Instance = workspace

local CELL = 8 -- case du damier au sol
local FCELL = 4 -- case des reliefs

------------------------------------------------------------------ styles
-- Deux tons par surface (damier). drip : couleur qui déborde sur la falaise.
export type Style = {
	groundA: Color3,
	groundB: Color3,
	wallA: Color3,
	wallB: Color3,
	deepA: Color3,
	deepB: Color3,
	drip: Color3,
	strata: { Color3 }, -- bandes des reliefs (mesas…), de bas en haut
	edgeRows: number, -- rangées de cubes de la falaise
	glow: Color3?, -- cubes lumineux dans la falaise (lave, cristaux)
}

local function tone(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

local function style(top: Color3, wall: Color3, deep: Color3, strata: { Color3 }, rows: number, glow: Color3?): Style
	return {
		groundA = top,
		groundB = tone(top, 0.08),
		wallA = wall,
		wallB = tone(wall, 0.12),
		deepA = deep,
		deepB = tone(deep, 0.12),
		drip = top,
		strata = strata,
		edgeRows = rows,
		glow = glow,
	}
end

Terra.STYLES = {
	grass = style(C(108, 196, 62), C(128, 86, 52), C(96, 88, 84), { C(128, 86, 52) }, 4),
	desert = style(C(238, 204, 136), C(214, 132, 72), C(170, 98, 58), { C(214, 132, 72), C(232, 166, 98), C(196, 110, 62), C(240, 190, 120) }, 4),
	ice = style(C(242, 248, 255), C(140, 200, 240), C(98, 150, 200), { C(150, 206, 244), C(226, 242, 255) }, 4),
	volcano = style(C(74, 66, 66), C(82, 54, 48), C(52, 44, 44), { C(70, 62, 62), C(56, 50, 50) }, 5, C(255, 110, 30)),
	mushroom = style(C(112, 196, 120), C(124, 92, 172), C(94, 70, 134), { C(124, 92, 172) }, 4, C(120, 255, 230)),
	candy = style(C(255, 196, 224), C(255, 160, 200), C(200, 170, 255), { C(255, 160, 200), C(168, 226, 255), C(255, 236, 160), C(200, 170, 255) }, 4),
	ruins = style(C(140, 176, 96), C(156, 150, 134), C(120, 116, 106), { C(156, 150, 134) }, 4),
	night = style(C(54, 62, 124), C(42, 48, 100), C(30, 34, 74), { C(48, 56, 120), C(36, 42, 92) }, 5, C(255, 226, 130)),
	sky = style(C(248, 248, 255), C(236, 236, 248), C(255, 214, 110), { C(236, 236, 248), C(255, 214, 110) }, 3),
} :: { [string]: Style }

-- Couleur associée aux matériaux que le générateur passe encore (Sand, Snow, Rock…)
local MAT: { [Enum.Material]: Color3 } = {
	[M.Grass] = C(108, 196, 62),
	[M.LeafyGrass] = C(96, 180, 70),
	[M.Ground] = C(128, 86, 52),
	[M.Mud] = C(104, 74, 50),
	[M.Rock] = C(150, 150, 156),
	[M.Slate] = C(96, 98, 112),
	[M.Basalt] = C(64, 58, 58),
	[M.Asphalt] = C(70, 68, 70),
	[M.CrackedLava] = C(255, 110, 30),
	[M.Sand] = C(238, 204, 136),
	[M.Sandstone] = C(214, 132, 72),
	[M.Snow] = C(242, 248, 255),
	[M.Glacier] = C(150, 206, 244),
	[M.Ice] = C(186, 228, 252),
	[M.Salt] = C(255, 214, 232),
	[M.Limestone] = C(226, 220, 204),
	[M.Pavement] = C(214, 214, 222),
	[M.Cobblestone] = C(150, 146, 132),
}

local function colorOf(m: Enum.Material): Color3
	return MAT[m] or C(150, 150, 156)
end
Terra.colorOf = colorOf
Terra.tone = tone

------------------------------------------------------------------ blocs
export type BlockOpts = { collide: boolean?, shadow: boolean?, neon: boolean?, sides: boolean? }

-- Bloc : Plastic, studs dessus si Art.STUD_SURFACES (et sur les côtés si sides), inlet dessous
local function block(parent: Instance, size: Vector3, cf: CFrame, color: Color3, opts: BlockOpts?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = if opts and opts.neon then M.Neon else M.Plastic
	p.TopSurface = STUDS
	p.BottomSurface = INLET
	local sideSurface = if opts and opts.sides then STUDS else Enum.SurfaceType.Smooth
	p.FrontSurface = sideSurface
	p.BackSurface = sideSurface
	p.LeftSurface = sideSurface
	p.RightSurface = sideSurface
	p.CanCollide = not (opts and opts.collide == false)
	p.CanTouch = false
	if opts and opts.shadow == false then
		p.CastShadow = false
	end
	p.Parent = parent
	return p
end
Terra.block = block

local function folder(parent: Instance, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

------------------------------------------------------------------ reliefs et taches
export type Feature = {
	x: number,
	z: number,
	reach: number,
	height: (dx: number, dz: number) -> number,
	-- couleur du dessus, couleur du corps, matériau du dessus (Neon pour la lave)
	mat: (top: number, slope: number, dx: number, dz: number, parity: number) -> (Color3, Color3, Enum.Material?),
}

local features: { Feature } = {}
local patches: { { p: Vector3, r: number, color: Color3 } } = {}

function Terra.setup(parent: Instance)
	root = parent
	table.clear(features)
	table.clear(patches)
	workspace.Terrain:Clear()
end

local function quant(h: number, step: number): number
	return floor(h / step + 0.5) * step
end

local function featureAt(x: number, z: number): (number, Feature?)
	local best, bestF = 0, nil
	for _, f in features do
		local dx, dz = x - f.x, z - f.z
		if dx * dx + dz * dz < f.reach * f.reach then
			local h = f.height(dx, dz)
			if h > best then
				best, bestF = h, f
			end
		end
	end
	return best, bestF
end

-- Hauteur du relief à cet endroit (marches de 2 studs) : pour poser un objet dessus
function Terra.heightAt(x: number, z: number): number
	local cx = (floor(x / FCELL) + 0.5) * FCELL
	local cz = (floor(z / FCELL) + 0.5) * FCELL
	local h = quant((featureAt(cx, cz)), 2)
	return if h >= 2 then h else 0
end

-- Tache de couleur au sol (sable, lave figée, mousse…), appliquée au damier par landmass
function Terra.paint(p: Vector3, radius: number, what: any, _top: number?)
	local color: Color3 = if typeof(what) == "Color3" then what else colorOf(what)
	table.insert(patches, { p = p, r = radius, color = color })
end

-- Relief quelconque (la colline d'entraînement, par exemple)
function Terra.addFeature(f: Feature)
	table.insert(features, f)
end

-- (compatibilité : plus rien n'est mis en attente)
function Terra.flush() end

------------------------------------------------------------------ colonnes de relief
local function buildFeatures(parent: Instance, paved: (x: number, z: number) -> boolean)
	if #features == 0 then
		return
	end
	local heights: { [number]: { [number]: number } } = {}
	local owner: { [number]: { [number]: Feature } } = {}
	for _, f in features do
		local i0, i1 = floor((f.x - f.reach) / FCELL), floor((f.x + f.reach) / FCELL)
		local k0, k1 = floor((f.z - f.reach) / FCELL), floor((f.z + f.reach) / FCELL)
		for i = i0, i1 do
			local col = heights[i] or {}
			heights[i] = col
			local own = owner[i] or {}
			owner[i] = own
			for k = k0, k1 do
				local cx, cz = (i + 0.5) * FCELL, (k + 0.5) * FCELL
				local dx, dz = cx - f.x, cz - f.z
				if dx * dx + dz * dz < f.reach * f.reach and not paved(cx, cz) then
					local h = quant(f.height(dx, dz), 2)
					if h >= 2 and h > (col[k] or 0) then
						col[k] = h
						own[k] = f
					end
				end
			end
		end
	end
	local function hAt(i: number, k: number): number
		local col = heights[i]
		return if col then col[k] or 0 else 0
	end
	local count = 0
	for i, col in heights do
		for k, h in col do
			local f = owner[i][k]
			local cx, cz = (i + 0.5) * FCELL, (k + 0.5) * FCELL
			local lowest = math.min(hAt(i + 1, k), hAt(i - 1, k), hAt(i, k + 1), hAt(i, k - 1))
			local parity = (i + k) % 2
			local capColor, bodyColor, capMat = f.mat(h, h - lowest, cx - f.x, cz - f.z, parity)
			local capH = math.min(2, h)
			block(parent, V(FCELL, capH, FCELL), CFrame.new(cx, h - capH / 2, cz), capColor, { neon = capMat == M.Neon, sides = true, shadow = h > 6 })
			-- Corps : seulement la partie qui dépasse des voisins (le reste est caché)
			local bodyTop = h - capH
			local bodyBottom = math.max(0, lowest - 2)
			if bodyTop - bodyBottom > 0.1 then
				block(parent, V(FCELL, bodyTop - bodyBottom, FCELL), CFrame.new(cx, (bodyTop + bodyBottom) / 2, cz), bodyColor, { sides = true })
			end
			count += 1
			if count % 300 == 0 then
				task.wait()
			end
		end
	end
end

------------------------------------------------------------------ grande île
export type Rect = { x0: number, x1: number, z0: number, z1: number }
export type Slab = { x0: number, x1: number, z0: number, z1: number, style: Style }
export type LandSpec = {
	rects: { Rect }, -- forme de l'île (union) : falaises sur le contour extérieur
	slabs: { Slab }, -- dalles du dessus (une couleur de fond par dalle)
	styleAt: (x: number, z: number) -> Style,
	paved: (x: number, z: number) -> boolean, -- sous une route / une place : pas de damier
}

local function inside(rects: { Rect }, x: number, z: number): boolean
	for _, r in rects do
		if x > r.x0 and x < r.x1 and z > r.z0 and z < r.z1 then
			return true
		end
	end
	return false
end

-- Dalle (coupée à 2000 studs)
local function slab(parent: Instance, x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, color: Color3, studs: boolean?)
	local z = z0
	while z < z1 - 0.01 do
		local zE = math.min(z1, z + 2000)
		local p = block(parent, V(x1 - x0, y1 - y0, zE - z), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z + zE) / 2), color, { shadow = false })
		if not studs then
			p.TopSurface = Enum.SurfaceType.Smooth
		end
		z = zE
	end
end

local function patchColor(x: number, z: number): Color3?
	for _, pt in patches do
		local dx, dz = x - pt.p.X, z - pt.p.Z
		local r = pt.r * (0.85 + 0.3 * noise(x / 9, z / 9, 1.3))
		if dx * dx + dz * dz <= r * r then
			return pt.color
		end
	end
	return nil
end

function Terra.landmass(spec: LandSpec)
	local top = folder(root, "Ground")
	local tiles = folder(root, "Tiles")
	local cliffs = folder(root, "Cliffs")
	local under = folder(root, "Underside")
	local relief = folder(root, "Relief")

	-- 1. Dessus : dalle claire + cases foncées du damier (ou d'une autre couleur)
	for _, s in spec.slabs do
		slab(top, s.x0, s.x1, s.z0, s.z1, -2, 0, s.style.groundA, true)
		local nx = math.ceil((s.x1 - s.x0) / CELL)
		local nz = math.ceil((s.z1 - s.z0) / CELL)
		for i = 0, nx - 1 do
			local cx0 = s.x0 + i * CELL
			local cx1 = math.min(s.x1, cx0 + CELL)
			local cx = (cx0 + cx1) / 2
			local gi = floor(cx / CELL)
			for k = 0, nz - 1 do
				local cz0 = s.z0 + k * CELL
				local cz1 = math.min(s.z1, cz0 + CELL)
				local cz = (cz0 + cz1) / 2
				if not spec.paved(cx, cz) then
					local st = spec.styleAt(cx, cz)
					local parity = (gi + floor(cz / CELL)) % 2
					local color: Color3
					local pc = patchColor(cx, cz)
					if pc then
						color = if parity == 0 then pc else tone(pc, 0.08)
					else
						color = if parity == 0 then st.groundA else st.groundB
					end
					if color ~= s.style.groundA then
						local t = block(tiles, V(cx1 - cx0, 2, cz1 - cz0), CFrame.new(cx, -0.98, cz), color, { shadow = false })
						t.CanCollide = false
						t.CanQuery = false
					end
				end
			end
			if i % 12 == 0 then
				task.wait()
			end
		end
	end

	-- 2. Falaises : sur chaque bord extérieur, cubes en damier, coulures en haut
	for _, r in spec.rects do
		local edges: { { a: Vector3, b: Vector3, out: Vector3 } } = {
			{ a = V(r.x0, 0, r.z0), b = V(r.x1, 0, r.z0), out = V(0, 0, -1) },
			{ a = V(r.x0, 0, r.z1), b = V(r.x1, 0, r.z1), out = V(0, 0, 1) },
			{ a = V(r.x0, 0, r.z0), b = V(r.x0, 0, r.z1), out = V(-1, 0, 0) },
			{ a = V(r.x1, 0, r.z0), b = V(r.x1, 0, r.z1), out = V(1, 0, 0) },
		}
		for _, e in edges do
			local len = (e.b - e.a).Magnitude
			local dir = (e.b - e.a).Unit
			local n = math.ceil(len / CELL)
			for i = 0, n - 1 do
				local s0 = i * CELL
				local s1 = math.min(len, s0 + CELL)
				local mid = e.a + dir * ((s0 + s1) / 2)
				local probe = mid + e.out * 2
				if not inside(spec.rects, probe.X, probe.Z) then
					local st = spec.styleAt(mid.X - e.out.X * 4, mid.Z - e.out.Z * 4)
					local w = s1 - s0
					-- LookVector = vers l'extérieur ; la face avant du bloc est la paroi
					local cf = CFrame.lookAt(mid - e.out * (CELL / 2), mid + e.out * 10)
					local rows = math.max(2, st.edgeRows + rng:NextInteger(-1, 1))
					local gi = floor((mid.X + mid.Z) / CELL)
					for row = 0, rows - 1 do
						local y = -CELL / 2 - row * CELL
						local color = if (gi + row) % 2 == 0 then st.wallA else st.wallB
						local glow = st.glow
						local isGlow = glow ~= nil and row > 0 and rng:NextNumber() < 0.08
						block(cliffs, V(w, CELL, CELL), cf + V(0, y, 0), if isGlow and glow then glow else color, { sides = true, neon = isGlow, shadow = row == 0 })
					end
					-- Coulures de la couche du dessus (herbe, sable, neige…)
					local k = 0
					while k < w - 0.5 do
						local dw = math.min(w - k, if rng:NextNumber() < 0.5 then 2 else 4)
						local dh = rng:NextInteger(1, 4) * (if rng:NextNumber() < 0.25 then 2 else 1)
						local off = -w / 2 + k + dw / 2
						block(cliffs, V(dw, dh, 1), cf * CFrame.new(off, -dh / 2, -CELL / 2 - 0.5), if rng:NextNumber() < 0.5 then st.drip else tone(st.drip, 0.08), { collide = false, shadow = false })
						k += dw
					end
					-- Cube qui pend sous la falaise
					if rng:NextNumber() < 0.3 then
						local hs = quant(CELL * rng:NextNumber(0.5, 1), 2)
						block(cliffs, V(hs, hs, hs), cf + V(0, -rows * CELL - hs / 2, 0), st.wallB, { sides = true, shadow = false })
					end
				end
			end
			task.wait()
		end
	end

	-- 3. Dessous : couches qui rétrécissent (escalier inversé) et cubes qui pendent
	for _, r in spec.rects do
		local st = spec.styleAt((r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2)
		local y = -2
		local inset = CELL
		for layer = 0, 5 do
			local h = CELL * (if layer == 0 then 3 else 1.5)
			local x0, x1, z0, z1 = r.x0 + inset, r.x1 - inset, r.z0 + inset, r.z1 - inset
			if x1 - x0 < 10 or z1 - z0 < 10 then
				break
			end
			slab(under, x0, x1, z0, z1, y - h, y, if layer % 2 == 0 then st.deepA else st.deepB)
			local per = 2 * ((x1 - x0) + (z1 - z0))
			for _ = 1, math.clamp(floor(per / 40), 4, 60) do
				local u = rng:NextNumber(0, per)
				local px, pz
				if u < x1 - x0 then
					px, pz = x0 + u, z0 + CELL / 2
				elseif u < 2 * (x1 - x0) then
					px, pz = x0 + u - (x1 - x0), z1 - CELL / 2
				elseif u < 2 * (x1 - x0) + (z1 - z0) then
					px, pz = x0 + CELL / 2, z0 + u - 2 * (x1 - x0)
				else
					px, pz = x1 - CELL / 2, z0 + u - 2 * (x1 - x0) - (z1 - z0)
				end
				local s = CELL * rng:NextInteger(1, 2)
				local hh = CELL * rng:NextInteger(1, 3)
				block(under, V(s, hh, s), CFrame.new(px, y - h - hh / 2, pz), if rng:NextNumber() < 0.5 then st.deepA else st.wallB, { sides = true, shadow = false })
			end
			y -= h
			inset += CELL * (if layer == 0 then 2.5 else 2)
		end
		task.wait()
	end

	-- 4. Reliefs
	buildFeatures(relief, spec.paved)
end

------------------------------------------------------------------ chaîne de montagnes
-- Colonnes de 8 studs (deux blocs : corps + calotte) sur des bandes autour de la zone de jeu.
-- La hauteur et les couleurs viennent de l'appelant ; les cases communes à deux bandes ne sont
-- posées qu'une fois.
export type RangeSpec = {
	band: { Rect },
	near: (x: number, z: number) -> number, -- distance au bord de la zone de jeu
	height: (x: number, z: number, d: number) -> number,
	colors: (x: number, z: number, h: number, parity: number) -> (Color3, Color3),
}

local MCELL = 8

function Terra.range(spec: RangeSpec)
	local f = folder(root, "Mountains")
	local done: { [number]: boolean } = {}
	local count = 0
	for _, r in spec.band do
		for i = floor(r.x0 / MCELL), math.ceil(r.x1 / MCELL) - 1 do
			for k = floor(r.z0 / MCELL), math.ceil(r.z1 / MCELL) - 1 do
				local key = i * 65536 + k
				local cx, cz = (i + 0.5) * MCELL, (k + 0.5) * MCELL
				if not done[key] and cx > r.x0 and cx < r.x1 and cz > r.z0 and cz < r.z1 then
					done[key] = true
					local h = quant(spec.height(cx, cz, spec.near(cx, cz)), 4)
					if h >= 4 then
						local cap, body = spec.colors(cx, cz, h, (i + k) % 2)
						block(f, V(MCELL, 2, MCELL), CFrame.new(cx, h - 1, cz), cap, { sides = true })
						block(f, V(MCELL, h - 2, MCELL), CFrame.new(cx, (h - 2) / 2, cz), body, { sides = true })
						count += 1
						if count % 300 == 0 then
							task.wait()
						end
					end
				end
			end
		end
	end
end

------------------------------------------------------------------ reliefs (enregistrés)
local seedCounter = 0
local function nextSeed(): number
	seedCounter += 1
	return seedCounter * 7.31
end

local function smoothstep(e0: number, e1: number, x: number): number
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Butte / dune / congère allongée
function Terra.mound(p: Vector3, size: number, mat: Enum.Material, stretch: number?)
	local st = stretch or 1.6
	local ang = rng:NextNumber(0, math.pi)
	local ca, sa = math.cos(ang), math.sin(ang)
	local amp = size * 0.36
	local sigma = size * 0.55
	local color = colorOf(mat)
	table.insert(features, {
		x = p.X,
		z = p.Z,
		reach = sigma * st * 2,
		height = function(dx: number, dz: number): number
			local u = (dx * ca + dz * sa) / (sigma * st)
			local v = (-dx * sa + dz * ca) / sigma
			return amp * math.exp(-(u * u + v * v))
		end,
		mat = function(_top, _slope, _dx, _dz, parity)
			return if parity == 0 then color else tone(color, 0.08), tone(color, 0.15), nil
		end,
	})
end

-- Mesa : plateau à strates de couleur, falaises à pic, éboulis
function Terra.mesa(p: Vector3, radius: number, height: number, st: Style)
	local seed = nextSeed()
	table.insert(features, {
		x = p.X,
		z = p.Z,
		reach = radius + 14,
		height = function(dx: number, dz: number): number
			local r = math.sqrt(dx * dx + dz * dz)
			local a = math.atan2(dz, dx)
			local rn = r * (1 + 0.14 * noise(math.cos(a) * 1.6, math.sin(a) * 1.6, seed))
			local cliff = 1 - smoothstep(radius - 1, radius + 2, rn)
			local talus = 0.28 * (1 - smoothstep(radius, radius + 12, rn))
			return height * math.max(cliff, talus)
		end,
		mat = function(top, _slope, _dx, _dz, parity)
			local band = st.strata[(floor(top / 6) % #st.strata) + 1]
			local cap = if top >= height - 2 then st.groundA else band
			return if parity == 0 then cap else tone(cap, 0.08), band, nil
		end,
	})
end

-- Volcan : cône en escalier, cratère de lave (Neon), coulées. Renvoie le fond du cratère.
function Terra.volcano(p: Vector3, radius: number, height: number): Vector3
	local seed = nextSeed()
	local rc = radius * 0.2
	local function cone(r: number): number
		return height * math.max(0, 1 - r / radius) ^ 1.15
	end
	local rim = cone(rc)
	local floorY = quant(rim - rc * 0.8, 2)
	local rock, rock2, lava = C(74, 64, 62), C(58, 50, 50), C(255, 110, 30)
	table.insert(features, {
		x = p.X,
		z = p.Z,
		reach = radius,
		height = function(dx: number, dz: number): number
			local r = math.sqrt(dx * dx + dz * dz)
			if r < rc then
				return math.max(floorY, rim - (rc - r) * 1.6)
			end
			return cone(r)
		end,
		mat = function(top, _slope, dx, dz, parity)
			local r = math.sqrt(dx * dx + dz * dz)
			if r < rc and top <= floorY + 2 then
				return lava, rock2, M.Neon
			end
			local a = math.atan2(dz, dx)
			if r > rc * 1.3 and r < radius * 0.75 and noise(math.cos(a) * 6, math.sin(a) * 6, seed) > 0.38 then
				return if parity == 0 then lava else C(255, 150, 40), rock2, M.Neon -- coulée
			end
			return if parity == 0 then rock else rock2, rock2, nil
		end,
	})
	return V(p.X, floorY, p.Z)
end

-- Aiguille rocheuse en escalier. Renvoie la pointe.
function Terra.spire(p: Vector3, height: number, radius: number, mat: Enum.Material, mat2: Enum.Material): Vector3
	local seed = nextSeed()
	local c1, c2 = colorOf(mat), colorOf(mat2)
	table.insert(features, {
		x = p.X,
		z = p.Z,
		reach = radius * 1.6,
		height = function(dx: number, dz: number): number
			local r = math.sqrt(dx * dx + dz * dz) * (1 + 0.15 * noise(dx / 4, dz / 4, seed))
			local t = math.max(0, 1 - r / radius)
			local skirt = 0.1 * math.max(0, 1 - r / (radius * 1.6))
			return height * math.max(t ^ 0.8, skirt)
		end,
		mat = function(top, _slope, _dx, _dz, parity)
			local c = if (floor(top / 6) % 2) == 0 then c1 else c2
			return if parity == 0 then c else tone(c, 0.1), c, nil
		end,
	})
	return p + V(0, quant(height, 2), 0)
end

-- Barre de glacier : paroi de glace, sommet enneigé
function Terra.glacier(p: Vector3, size: number, facing: Vector3)
	local seed = nextSeed()
	local f = V(facing.X, 0, facing.Z).Unit
	local side = V(-f.Z, 0, f.X)
	local half, depth, height = size * 1.1, size * 0.45, size * 0.8
	local snow, ice, ice2 = C(242, 248, 255), C(150, 206, 244), C(120, 182, 228)
	table.insert(features, {
		x = p.X,
		z = p.Z,
		reach = half + 8,
		height = function(dx: number, dz: number): number
			local u = (dx * side.X + dz * side.Z) / half
			local v = (dx * f.X + dz * f.Z) / depth
			local rn = math.sqrt(u * u + v * v) * (1 + 0.12 * noise(dx / 7, dz / 7, seed))
			local wall = 1 - smoothstep(0.85, 1.02, rn)
			local crest = 1 + 0.15 * noise(dx / 9, dz / 9, seed + 2)
			return height * wall * crest
		end,
		mat = function(top, slope, _dx, _dz, parity)
			local cap = if slope < 4 or top > height * 0.85 then snow else ice
			return if parity == 0 then cap else tone(cap, 0.06), if parity == 0 then ice else ice2, nil
		end,
	})
end

------------------------------------------------------------------ formations posées tout de suite
local function rockColors(mat: Enum.Material, mat2: Enum.Material?): (Color3, Color3)
	local a = colorOf(mat)
	local b = if mat2 then colorOf(mat2) else tone(a, 0.12)
	return a, b
end

-- Amas de rochers en cubes
function Terra.rocks(p: Vector3, size: number, mat: Enum.Material, mat2: Enum.Material?)
	local a, b = rockColors(mat, mat2)
	local f = folder(root, "Rocks")
	local s = math.max(2, quant(size, 2))
	block(f, V(s, s * 0.75, s), CFrame.new(p + V(0, s * 0.375, 0)), a, { sides = true })
	for _ = 1, rng:NextInteger(1, 3) do
		local q = math.max(2, quant(s * rng:NextNumber(0.4, 0.7), 2))
		local off = V(rng:NextInteger(-1, 1) * s * 0.6, 0, rng:NextInteger(-1, 1) * s * 0.6)
		block(f, V(q, q * 0.75, q), CFrame.new(p + off + V(0, q * 0.375, 0)), b, { sides = true })
	end
end

-- Cheminée de fée : cubes empilés qui s'affinent, chapeau plus large
function Terra.hoodoo(p: Vector3, height: number, mat: Enum.Material, capMat: Enum.Material)
	local a, b = rockColors(mat, nil)
	local f = folder(root, "Rocks")
	local y = 0
	local w = math.max(4, quant(height * 0.4, 2))
	local i = 0
	while y < height do
		block(f, V(w, 4, w), CFrame.new(p + V(0, y + 2, 0)), if i % 2 == 0 then a else b, { sides = true })
		y += 4
		i += 1
		w = math.max(2, w - (if i % 2 == 0 then 2 else 0))
	end
	block(f, V(w + 4, 2, w + 4), CFrame.new(p + V(0, y + 1, 0)), colorOf(capMat), { sides = true })
end

-- Blocs de glace épars (un peu translucides)
function Terra.iceChunks(p: Vector3, size: number)
	local f = folder(root, "Rocks")
	for _ = 1, rng:NextInteger(2, 4) do
		local s = math.max(2, quant(size * rng:NextNumber(0.4, 0.8), 2))
		local b = block(f, V(s, s, s), CFrame.new(p + V(rng:NextInteger(-2, 2) * 2, s / 2, rng:NextInteger(-2, 2) * 2)), C(186, 228, 252), { sides = true })
		b.Transparency = 0.15
		b.Reflectance = 0.1
	end
end

-- Pierre de gué flottante : dessus d'herbe en p.Y, terre dessous
function Terra.stone(p: Vector3)
	local f = folder(root, "Stones")
	block(f, V(6, 2, 6), CFrame.new(p - V(0, 1, 0)), C(108, 196, 62), { sides = true })
	block(f, V(6, 4, 6), CFrame.new(p - V(0, 4, 0)), C(128, 86, 52), { sides = true })
	block(f, V(4, 2, 4), CFrame.new(p - V(0, 7, 0)), C(110, 74, 46), { sides = true, shadow = false })
end

-- Lac gelé : plaque de glace brillante, berge de neige en cubes
function Terra.frozenLake(p: Vector3, radius: number)
	local f = folder(root, "Lake")
	local n = floor(radius / 4) + 1
	for i = -n, n do
		for k = -n, n do
			local d = math.sqrt(i * i + k * k) * 4
			if d <= radius then
				local ice = block(f, V(4, 0.4, 4), CFrame.new(p.X + i * 4, 0.2, p.Z + k * 4), if (i + k) % 2 == 0 then C(176, 222, 250) else C(160, 210, 244), { shadow = false })
				ice.Reflectance = 0.2
			elseif d <= radius + 4 and rng:NextNumber() < 0.6 then
				block(f, V(4, 2, 4), CFrame.new(p.X + i * 4, 1, p.Z + k * 4), C(242, 248, 255), { sides = true, shadow = false })
			end
		end
	end
end

-- Îlot flottant en blocs : dessus en damier, bord de falaise, dessous qui s'amincit
function Terra.islet(c: Vector3, r: number, st: Style, depth: number?)
	local f = folder(root, "Islet")
	local n = math.ceil(r / 4)
	local dp = depth or r * 1.5
	for i = -n, n do
		for k = -n, n do
			local d = math.sqrt(i * i + k * k) * 4
			if d <= r then
				local x, z = c.X + i * 4, c.Z + k * 4
				local even = (i + k) % 2 == 0
				block(f, V(4, 2, 4), CFrame.new(x, c.Y - 1, z), if even then st.groundA else st.groundB, { sides = true, shadow = false })
				local t = d / r
				local h = math.max(4, quant(dp * (1 - t ^ 1.6) * (0.8 + 0.3 * rng:NextNumber()), 2))
				local edge = d > r - 4
				local body = if edge then (if even then st.wallA else st.wallB) else st.deepA
				block(f, V(4, h, 4), CFrame.new(x, c.Y - 2 - h / 2, z), body, { sides = true, shadow = false })
				if edge and rng:NextNumber() < 0.5 then
					local out = V(i, 0, k).Unit * 2.4
					block(f, V(4, rng:NextInteger(1, 3), 1), CFrame.new(V(x, c.Y - 2.5, z) + out), st.drip, { collide = false, shadow = false })
				end
			end
		end
	end
end

return Terra
