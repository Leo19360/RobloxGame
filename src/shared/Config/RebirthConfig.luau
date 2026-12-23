--!strict
-- Renaissance : le joueur repart de zéro en argent et en Force (palier du tir à la corde remis à 1)
-- et gagne un multiplicateur permanent. Il garde ses voitures, son index, ses crochets et ses jetons.
-- Le multiplicateur s'applique à l'argent (revenu de la base et prix de vente) et à la Force gagnée.
-- Chiffres dans EconomyConfig.REBIRTH.

local RebirthConfig = {}

local E = require(script.Parent.EconomyConfig).REBIRTH
RebirthConfig.BONUS = E.BONUS -- bonus par renaissance
RebirthConfig.MAX = E.MAX -- garde-fou

export type Requirement = { money: number, force: number }

-- Trois chiffres significatifs, pour des objectifs faciles à lire
local function round(x: number): number
	local unit = 10 ^ (math.floor(math.log10(x)) - 2)
	return math.floor(x / unit + 0.5) * unit
end

for i = 2, #E.STEPS do
	assert(E.STEPS[i].force > E.STEPS[i - 1].force and E.STEPS[i].money > E.STEPS[i - 1].money, "EconomyConfig.REBIRTH : la renaissance " .. i .. " doit demander plus que la précédente")
end

-- Ce qu'il faut pour passer de `rebirths` à `rebirths + 1`
function RebirthConfig.requirement(rebirths: number): Requirement
	local n = math.max(0, math.floor(rebirths)) + 1
	local step = E.STEPS[math.min(n, #E.STEPS)]
	local k = E.LATE_GROWTH ^ math.max(0, n - #E.STEPS)
	return { money = round(step.money * k), force = round(step.force * k) }
end

-- Multiplicateur d'argent et de Force après `rebirths` renaissances
function RebirthConfig.multiplier(rebirths: number?): number
	return 1 + RebirthConfig.BONUS * math.clamp(rebirths or 0, 0, RebirthConfig.MAX)
end

return RebirthConfig
