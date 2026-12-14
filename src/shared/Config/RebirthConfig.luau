--!strict
-- Renaissance : le joueur repart de zéro en argent et en Force (palier du tir à la corde remis à 1)
-- et gagne un multiplicateur permanent. Il garde ses voitures, son index, ses crochets et ses jetons.
-- Le multiplicateur s'applique à l'argent (revenu de la base et prix de vente) et à la Force gagnée.
-- Valeurs provisoires, équilibrées à l'étape 3 (économie).

local RebirthConfig = {}

RebirthConfig.BASE_MONEY = 50000 -- argent demandé pour la 1re renaissance
RebirthConfig.MONEY_GROWTH = 4 -- chaque renaissance coûte 4 fois plus
RebirthConfig.BASE_FORCE = 2500 -- Force demandée pour la 1re (zone 4 débloquée)
RebirthConfig.FORCE_GROWTH = 3
RebirthConfig.BONUS = 0.5 -- +50 % par renaissance
RebirthConfig.MAX = 50 -- garde-fou (au-delà les nombres deviennent absurdes)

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
