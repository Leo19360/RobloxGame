--!strict
-- Grand Prix : comment les voitures se déplacent à l'écran (calcul pur, sans effet : testable hors course).
-- La course vient du serveur (Shared/Race : position de chaque voiture à chaque instant, temps d'arrivée) ; ce
-- module ajoute ce qui la rend crédible, sans changer ni les temps ni le classement :
--   * l'allure (Race.pace) : freinage avant les virages, accélération ensuite ;
--   * deux files : une voiture qui rattrape change de file si l'autre est libre, sinon elle attend derrière ;
--   * deux voitures côte à côte bouchent la piste : la seconde se rabat pour laisser passer la plus rapide ;
--   * après la ligne, chacune roule sur son élan et se gare derrière celle qui est arrivée avant elle.

local Shared = script.Parent
local Race = require(Shared.Race)

local RaceTraffic = {}

local LANE = 3.3 -- les deux files, de part et d'autre du milieu (studs)
local LANE_SPEED = 11 -- vitesse latérale d'un changement de file (studs/s)
local GAP = 6 -- écart gardé entre deux pare-chocs (studs)
local COAST_MIN, COAST_GAP = 90, 18 -- distance d'arrêt après la ligne : dernier arrivé, écart entre deux places
local BACK_MAX = 120 -- retard affiché au plus derrière une voiture (studs)
local LOOK, SAFE = 2, 0.5 -- secondes d'anticipation : voiture rattrapée, voiture qui arrive dans l'autre file
local CATCH = 30 -- vitesse en plus pour rattraper ce retard (studs/s)

export type Car = {
	entry: Race.Entry,
	knots: { Race.Knot },
	finish: number,
	len: number,
	coast: number, -- distance parcourue après la ligne (studs)
	coastV: number, -- vitesse au passage de la ligne
	side: number, -- file visée : -1 (gauche) ou 1 (droite)
	off: number, -- décalage latéral actuel (studs, + = droite)
	offV: number, -- vitesse latérale (studs/s)
	yield: number, -- temps restant à laisser passer une voiture plus rapide (s)
	cool: number, -- délai avant le prochain changement de file (s)
	back: number, -- retard affiché derrière une voiture que l'on ne peut pas encore doubler (studs)
	s: number, -- position affichée le long du tracé
	v: number, -- vitesse affichée (studs/s)
	acc: number, -- accélération (studs/s²)
}

function RaceTraffic.new(path: Race.Path, laps: number, entry: Race.Entry, lane: number, len: number): Car
	local knots = Race.timeline(entry, path.length)
	local finish = Race.finishTime(knots)
	local atLine = Race.pace(path, Race.distanceAt(entry, knots, finish - 0.05))
	return {
		entry = entry,
		knots = knots,
		finish = finish,
		len = len,
		coast = COAST_MIN,
		coastV = math.max(1, (laps * path.length - atLine) / 0.05),
		side = if lane < 0 then -1 else 1,
		off = lane,
		offV = 0,
		yield = 0,
		cool = 0,
		back = 0,
		s = entry.s0,
		v = 0,
		acc = 0,
	}
end

-- Places de parking après la ligne, dans l'ordre d'arrivée (à appeler une fois toutes les voitures créées).
function RaceTraffic.park(cars: { Car })
	local arrival = table.clone(cars)
	table.sort(arrival, function(a, b)
		return a.finish < b.finish
	end)
	for place, c in arrival do
		c.coast = COAST_MIN + COAST_GAP * (#arrival - place)
	end
end

-- Durée de l'élan après la ligne (s)
function RaceTraffic.coastTime(c: Car): number
	return 2 * c.coast / c.coastV
end

-- Position t secondes après le feu vert, si la voiture était seule en piste
local function alone(path: Race.Path, laps: number, c: Car, t: number): number
	if t < c.finish then
		return Race.pace(path, Race.distanceAt(c.entry, c.knots, math.max(t, 0)))
	end
	local x = math.min((t - c.finish) / RaceTraffic.coastTime(c), 1)
	return laps * path.length + c.coast * (1 - (1 - x) ^ 2)
end

function RaceTraffic.step(path: Race.Path, laps: number, cars: { Car }, t: number, dt: number)
	dt = math.clamp(dt, 0, 0.1)
	local L = path.length
	-- Avance d'une voiture sur la piste par rapport au point s, sans compter les tours : un retardataire ou une
	-- voiture garée après la ligne gênent autant qu'un concurrent du même tour.
	local function ahead(b: Car, s: number): number
		return (b.s - s + L / 2) % L - L / 2
	end
	local list = table.clone(cars)
	table.sort(list, function(a, b)
		return a.s > b.s
	end)
	for _, c in list do
		c.cool -= dt
		local s = alone(path, laps, c, t)
		if t <= 0 then
			c.v, c.acc, c.s = 0, 0, s
			continue
		end
		local h = 0.1
		local before, after = alone(path, laps, c, t - h), alone(path, laps, c, t + h)
		c.v = (after - before) / (2 * h)
		c.acc = (after - 2 * s + before) / (h * h)
		local done = t >= c.finish
		local function reach(b: Car): number
			return (c.len + b.len) / 2 + GAP
		end
		local function holds(b: Car, side: number): boolean
			return b.side == side or math.abs(b.off - side * LANE) < 5
		end
		-- Une voiture plus rapide attend derrière deux voitures côte à côte : celle qui est un peu en retrait se rabat
		-- derrière sa voisine.
		c.yield -= dt
		if not done and c.yield <= 0 then
			local beside, waiting = false, false
			for _, b in cars do
				if b ~= c then
					local d = ahead(b, c.s)
					beside = beside or (b.side ~= c.side and d > 0 and d < reach(b))
					waiting = waiting or (b.back > 10 and b.back > c.back and d < 0 and -d < reach(b) + 6)
				end
			end
			if beside and waiting then
				c.yield = 3
			end
		end
		-- Changer de file : pour doubler, ou pour se ranger à droite après l'arrivée (la file gauche reste libre
		-- pour ceux qui courent encore).
		if c.cool <= 0 then
			local wants = done and c.side < 0
			if c.yield > 0 then
				for _, b in cars do
					local d = ahead(b, c.s)
					wants = wants or (b ~= c and b.side ~= c.side and d > 0 and d < reach(b) + 8)
				end
			elseif not done then
				for _, b in cars do
					local d = ahead(b, c.s)
					if b ~= c and d > 0 and holds(b, c.side) and d < reach(b) + 4 + math.max(0, c.v - b.v) * LOOK then
						wants = true
					end
				end
			end
			if wants then
				local free = true
				for _, b in cars do
					if b ~= c and holds(b, -c.side) then
						local d = ahead(b, c.s)
						local closing = if d > 0 then c.v - b.v else b.v - c.v
						if math.abs(d) < reach(b) + math.max(0, closing) * SAFE then
							free = false
						end
					end
				end
				if free then
					c.side = -c.side
					c.cool = 0.7
				end
			end
		end
		-- Glissement vers sa file
		c.offV = if c.v > 2 then math.clamp((c.side * LANE - c.off) * 5, -LANE_SPEED, LANE_SPEED) else 0
		c.off += c.offV * dt
		-- Encore derrière quelqu'un : elle garde l'écart, et rattrape son retard dès que la voie se libère
		local need = 0
		for _, b in cars do
			if b ~= c and ahead(b, c.s) > 0 and (c.yield > 0 or math.abs(b.off - c.off) < 5.6 or (b.side == c.side and math.abs(b.off - c.off) < 6.4)) then
				need = math.max(need, reach(b) - ahead(b, s))
			end
		end
		local most = if done then BACK_MAX else math.clamp((laps * L - s) * 0.25, 0, BACK_MAX) -- à l'heure sur la ligne
		need = math.clamp(need, 0, most)
		-- jamais de marche arrière : au pire, elle attend sur place
		c.back = math.min(c.back + math.clamp(need - c.back, -CATCH * dt, c.v * dt), if done then BACK_MAX else most)
		c.s = math.max(c.s, s - c.back)
	end
end

return RaceTraffic
