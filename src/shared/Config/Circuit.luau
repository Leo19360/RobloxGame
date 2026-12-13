--!strict
-- Évolution du circuit personnel selon le nombre de captures.

export type Tier = { level: number, name: string, captures: number, maxCars: number }

local tiers: { Tier } = {
	{ level = 1, name = "Petit circuit", captures = 0, maxCars = 4 },
	{ level = 2, name = "Circuit à deux voies", captures = 25, maxCars = 8 },
	{ level = 3, name = "Circuit premium", captures = 100, maxCars = 12 },
}

local Circuit = {
	tiers = tiers,
	SHOWCASE = 3, -- véhicules exposés sur les podiums
	SPEED_SLOW = 16, -- voie intérieure (Commun à Peu commun)
	SPEED_FAST = 28, -- voie extérieure (Rare et plus)
}

function Circuit.tierFor(captures: number): Tier
	local best = tiers[1]
	for _, t in tiers do
		if captures >= t.captures then
			best = t
		end
	end
	return best
end

return Circuit
