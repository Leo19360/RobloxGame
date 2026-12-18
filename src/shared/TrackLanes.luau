--!strict
-- Circulation sur le circuit de la base (calcul pur, sans effet : testable hors jeu).
-- Chaque voiture veut rouler à sa propre vitesse (Shared.CarSpeed : zone et rareté). Le circuit a 2 voies
-- (−1 droite, +1 gauche : les voitures font 6 à 7,6 studs de large pour une piste de 14). On roule à droite et
-- on ralentit derrière une plus lente ; une voiture nettement plus rapide double par la gauche quand la voie est
-- libre, puis se rabat dès qu'il y a la place.
-- Le décalage latéral suit la voie en douceur et la voiture braque un peu pendant le changement.
-- Chaque client simule pour lui (décor : le serveur n'a pas besoin de ces positions).

local TrackLanes = {}

export type Car = {
	s: number, -- distance parcourue le long de la boucle (studs)
	v: number, -- vitesse actuelle (studs/s)
	vd: number, -- vitesse voulue (studs/s)
	len: number, -- longueur (studs)
	w: number, -- largeur (studs)
	lane: number, -- voie visée : −1 (droite) ou 1 (gauche)
	off: number, -- décalage latéral actuel (studs, + = gauche)
	yaw: number, -- braquage (radians)
	cool: number, -- délai avant le prochain changement de voie (s)
}

local ACCEL = 16 -- studs/s²
local BRAKE = 70
local SAFE = 2.5 -- écart gardé derrière la voiture de devant (studs)
local SIDE = 0.1 -- marge latérale
local LATERAL = 5 -- vitesse latérale maximale (studs/s)
local COOL = 1.2
local PASS = 8 -- écart de vitesse voulue (studs/s) pour doubler : pas de « bouchon roulant »

function TrackLanes.new(s: number, vd: number, len: number, w: number, lane: number, laneW: number): Car
	-- les plus larges (ailes, effets : jusqu'à 10,7 studs) comptent pour la largeur d'une voie, sinon personne
	-- ne pourrait les doubler ; leurs ailes frôlent alors la voiture d'à côté
	w = math.min(w, 2 * laneW - 0.6)
	return { s = s, v = vd, vd = vd, len = len, w = w, lane = lane, off = lane * laneW, yaw = 0, cool = 0 }
end

local function wrap(d: number, loop: number): number
	return (d + loop / 2) % loop - loop / 2
end

-- La voiture b occupe-t-elle la bande latérale [lo, hi] ? (sa position actuelle et sa voie visée comptent)
local function inBand(b: Car, lo: number, hi: number, laneW: number): boolean
	local c1, c2 = b.off, b.lane * laneW
	local blo, bhi = math.min(c1, c2) - b.w / 2 - SIDE, math.max(c1, c2) + b.w / 2 + SIDE
	return bhi > lo and blo < hi
end

-- Bande que parcourt a si elle vise la voie `lane` (de sa position actuelle jusqu'à la voie)
local function band(a: Car, lane: number, laneW: number): (number, number)
	local c1, c2 = a.off, lane * laneW
	return math.min(c1, c2) - a.w / 2, math.max(c1, c2) + a.w / 2
end

-- Écart (studs, pare-chocs à pare-chocs) avec la première voiture devant dans la bande, et sa vitesse.
local function ahead(list: { Car }, a: Car, lo: number, hi: number, loop: number, laneW: number): (number, number)
	local best, speed = math.huge, a.vd
	for _, b in list do
		if b ~= a and inBand(b, lo, hi, laneW) then
			local d = wrap(b.s - a.s, loop)
			if d >= 0 then
				local g = d - (a.len + b.len) / 2
				if g < best then
					best, speed = g, b.v
				end
			end
		end
	end
	return best, speed
end

-- La voie `lane` est-elle libre pour a (devant et derrière, selon les vitesses) ?
local function free(list: { Car }, a: Car, lane: number, loop: number, laneW: number): boolean
	local lo, hi = lane * laneW - a.w / 2, lane * laneW + a.w / 2
	for _, b in list do
		if b ~= a and inBand(b, lo, hi, laneW) then
			local d = wrap(b.s - a.s, loop)
			local need = (a.len + b.len) / 2
			if d >= 0 then
				if d < need + SAFE + math.max(0, a.v - b.v) * 0.8 then
					return false
				end
			elseif -d < need + SAFE + math.max(0, b.v - a.v) * 1.2 then
				return false
			end
		end
	end
	return true
end

function TrackLanes.step(list: { Car }, loop: number, laneW: number, dt: number)
	dt = math.min(dt, 0.1)
	-- 1) voies : on roule à droite ; une voiture nettement plus rapide que celle de devant double par la
	--    gauche quand la voie est libre loin devant, puis se rabat dès qu'il y a la place
	for _, a in list do
		a.cool -= dt
		if a.cool <= 0 and math.abs(a.off - a.lane * laneW) < 0.4 then
			if a.lane < 0 then
				local lo, hi = band(a, -1, laneW)
				local gap, lead = ahead(list, a, lo, hi, loop, laneW)
				if gap < 6 + a.v * 0.8 and lead < a.vd - PASS and free(list, a, 1, loop, laneW) then
					local l2, h2 = laneW - a.w / 2, laneW + a.w / 2 -- la voie de gauche seule
					local g2, v2 = ahead(list, a, l2, h2, loop, laneW)
					if g2 > 12 + a.v * 0.3 and v2 > lead + PASS * 0.75 then
						a.lane = 1
						a.cool = COOL
					end
				end
			elseif free(list, a, -1, loop, laneW) then
				local l2, h2 = -laneW - a.w / 2, -laneW + a.w / 2 -- la voie de droite seule
				local g2, v2 = ahead(list, a, l2, h2, loop, laneW)
				if g2 > 8 + a.v * 0.5 or v2 >= a.vd - 2 then
					a.lane = -1
					a.cool = COOL
				end
			end
		end
	end
	-- 2) vitesse : vers la vitesse voulue, sans rentrer dans la voiture de devant
	for _, a in list do
		local lo, hi = band(a, a.lane, laneW)
		local gap, lead = ahead(list, a, lo, hi, loop, laneW)
		local target = math.min(a.vd, math.max(0, lead + (gap - SAFE) * 2.2))
		a.v = math.clamp(target, a.v - BRAKE * dt, a.v + ACCEL * dt)
		if gap - (a.v - lead) * dt < 0.3 then
			a.v = math.min(a.v, lead)
		end
		a.v = math.max(0, a.v)
	end
	-- 3) avance, glissement latéral vers la voie et braquage
	for _, a in list do
		a.s += a.v * dt
		local goal = a.lane * laneW
		local step = math.clamp((goal - a.off) * 3, -LATERAL, LATERAL) * dt
		if math.abs(goal - a.off) < math.abs(step) then
			step = goal - a.off
		end
		a.off += step
		local yaw = if dt > 0 and a.v > 0.5 then math.atan2(step / dt, a.v) else 0
		a.yaw += (yaw - a.yaw) * math.min(1, dt * 12)
	end
end

return TrackLanes
