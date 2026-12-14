--!strict
-- Renaissance : le joueur repart de zéro en argent et en Force (palier du tir à la corde remis à 1)
-- et gagne un multiplicateur permanent. Il garde ses voitures, son index, ses crochets et ses jetons.
-- Le multiplicateur s'applique à l'argent (revenu de la base et prix de vente) et à la Force gagnée.
-- Chiffres dans EconomyConfig.REBIRTH.

local RebirthConfig = {}

local E = require(script.Parent.EconomyConfig).REBIRTH
RebirthConfig.BASE_MONEY = E.BASE_MONEY -- argent demandé pour la 1re renaissance
RebirthConfig.MONEY_GROWTH = E.MONEY_GROWTH -- chaque renaissance coûte GROWTH fois plus
RebirthConfig.BASE_FORCE = E.BASE_FORCE
RebirthConfig.FORCE_GROWTH = E.FORCE_GROWTH
RebirthConfig.BONUS = E.BONUS -- bonus par renaissance
RebirthConfig.MAX = E.MAX -- garde-fou

export type Requirement = { money: number, force: number }

-- Ce qu'il faut pour passer de `rebirths` à `rebirths + 1`
function RebirthConfig.requirement(rebirths: number): Requirement
	return {
		money = RebirthConfig.BASE_MONEY * RebirthConfig.MONEY_GROWTH ^ rebirths,
		force = RebirthConfig.BASE_FORCE * RebirthConfig.FORCE_GROWTH ^ rebirths,
	}
end

-- Multiplicateur d'argent et de Force après `rebirths` renaissances
function RebirthConfig.multiplier(rebirths: number?): number
	return 1 + RebirthConfig.BONUS * math.clamp(rebirths or 0, 0, RebirthConfig.MAX)
end

return RebirthConfig
