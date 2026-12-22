--!strict
-- Circuit d'une base selon son niveau (BaseConfig.levels[n].path) : longueur de la boucle, position et
-- orientation à la distance s. Partagé : le serveur construit la route avec, chaque client y fait rouler
-- les voitures (RacetrackController). Calcul pur, fait une fois par niveau puis gardé.

local BaseConfig = require(script.Parent.Config.BaseConfig)

local TrackPath = {}

TrackPath.WIDTH = 14 -- largeur de la route
TrackPath.ROAD_TOP = 0.4 -- dessus de la route quand la hauteur du tracé est 0
local CAR_Y = 0.6 -- pivot des voitures au-dessus du tracé
local STEP = 1 -- un échantillon par stud

export type Sample = { s: number, pos: Vector3, dir: Vector3, curve: number } -- curve : 1 / rayon, 0 en ligne droite
export type Path = { level: number, length: number, samples: { Sample }, step: number }

local cache: { [number]: Path } = {}

type Corner = { t: number, r: number, turn: number, sign: number, a: Vector2, b: Vector2, u: Vector2, v: Vector2, gap: number, y: number }

local function build(level: number): Path
	local points = BaseConfig.get(level).path
	local n = #points
	local function at(i: number): Vector2
		local p = points[(i - 1) % n + 1]
		return Vector2.new(p[1], p[2])
	end
	-- 1) virages : tangentes de l'arc de rayon r posé dans chaque coin
	local corners: { Corner } = {}
	for i = 1, n do
		local b = at(i)
		local u, v = at(i - 1) - b, at(i + 1) - b
		local lv = v.Magnitude
		u, v = u.Unit, v.Unit
		local angle = math.acos(math.clamp(u:Dot(v), -1, 1))
		local turn = math.pi - angle
		local r = points[i][4]
		local t = if turn > 1e-3 then r / math.tan(angle / 2) else 0
		corners[i] = {
			t = t, r = r, turn = if turn > 1e-3 then turn else 0,
			sign = if (-u.X) * v.Y - (-u.Y) * v.X > 0 then 1 else -1,
			a = b + u * t, b = b + v * t, u = u, v = v, gap = lv - t, y = points[i][3],
		}
	end
	-- 2) longueur : arc puis ligne droite jusqu'au virage suivant ; les hauteurs sont données au milieu des arcs
	local starts, mids = {}, {}
	local total = 0
	for i, c in corners do
		c.gap = math.max(0, c.gap - corners[i % n + 1].t)
		starts[i] = total
		mids[i] = total + c.r * c.turn / 2
		total += c.r * c.turn + c.gap
	end
	-- 3) hauteur : courbe lisse et monotone entre deux points (Fritsch-Carlson), sans bosse en trop
	local h, d, m = {}, {}, {}
	for i = 1, n do
		h[i] = (if i < n then mids[i + 1] else mids[1] + total) - mids[i]
		d[i] = (corners[i % n + 1].y - corners[i].y) / h[i]
	end
	for i = 1, n do
		local p = (i - 2) % n + 1
		if d[p] * d[i] > 0 then
			local w1, w2 = 2 * h[i] + h[p], h[i] + 2 * h[p]
			m[i] = (w1 + w2) / (w1 / d[p] + w2 / d[i])
		else
			m[i] = 0
		end
	end
	local function heightAt(s: number): number
		local k = n
		for i = 1, n do
			if mids[i] <= s then
				k = i
			end
		end
		local from = if s < mids[1] then mids[n] - total else mids[k]
		local j = k % n + 1
		local t = (s - from) / h[k]
		local t2, t3 = t * t, t * t * t
		return (2 * t3 - 3 * t2 + 1) * corners[k].y + (t3 - 2 * t2 + t) * h[k] * m[k]
			+ (-2 * t3 + 3 * t2) * corners[j].y + (t3 - t2) * h[k] * m[j]
	end
	local function planAt(s: number): (Vector2, Vector2, number)
		local i = n
		for k = 1, n do
			if starts[k] <= s then
				i = k
			end
		end
		local c = corners[i]
		local q = s - starts[i]
		local arc = c.r * c.turn
		if q < arc then
			local dir = -c.u
			local normal = Vector2.new(-dir.Y, dir.X) * c.sign
			local center = c.a + normal * c.r
			local a = q / c.r * c.sign
			local ca, sa = math.cos(a), math.sin(a)
			local w = c.a - center
			return center + Vector2.new(w.X * ca - w.Y * sa, w.X * sa + w.Y * ca),
				Vector2.new(dir.X * ca - dir.Y * sa, dir.X * sa + dir.Y * ca), c.sign / c.r
		end
		return c.b + c.v * (q - arc), c.v, 0
	end
	-- 4) échantillons réguliers
	local count = math.floor(total / STEP)
	local step = total / count
	local samples: { Sample } = {}
	for i = 0, count - 1 do
		local s = i * step
		local p, dir, curve = planAt(s)
		local slope = (heightAt((s + 0.5) % total) - heightAt((s - 0.5) % total)) -- sur 1 stud
		samples[i + 1] = {
			s = s,
			pos = Vector3.new(p.X, heightAt(s), p.Y),
			dir = Vector3.new(dir.X, slope, dir.Y).Unit,
			curve = curve,
		}
	end
	return { level = level, length = total, samples = samples, step = step }
end

function TrackPath.get(level: number?): Path
	local l = BaseConfig.get(level).level
	local path = cache[l]
	if not path then
		path = build(l)
		cache[l] = path
	end
	return path
end

-- Position (axe de la route) et direction à la distance s
function TrackPath.at(path: Path, s: number): (Vector3, Vector3)
	local n = #path.samples
	local x = (s % path.length) / path.step
	local i = math.floor(x)
	local f = x - i
	local a, b = path.samples[i % n + 1], path.samples[(i + 1) % n + 1]
	return a.pos:Lerp(b.pos, f), a.dir:Lerp(b.dir, f)
end

-- Repère local (dans la base) d'une voiture à la distance s
function TrackPath.carLocal(path: Path, s: number): CFrame
	local p, dir = TrackPath.at(path, s)
	local pos = p + Vector3.new(0, CAR_Y, 0)
	return CFrame.lookAt(pos, pos + dir)
end

return TrackPath
