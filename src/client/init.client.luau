--!strict
-- Point d'entrée client (phase 1) : charge chaque contrôleur une fois.
-- Les contrôleurs de la version précédente restent dans client/Legacy (débranchés).

local Controllers = script:WaitForChild("Controllers")

for _, name in { "State", "UIController", "ShopController", "RebirthController", "CameraController", "HookController", "RacetrackController", "RaceController", "IndexController", "DailyController", "GarageController", "TrainingController", "AmbienceController", "PropAnimator", "CarAnimator", "GachaController", "PilotsController", "OddsView", "EggHud", "NpcController", "TutorialController", "AtelierController", "RobuxController", "BattlePassController", "ServerBoostHud", "AdminController", "SprintController" } do
	local ok, err = pcall(require, Controllers:WaitForChild(name))
	if not ok then
		warn("[Client] Erreur dans", name, err)
	end
end
