--!strict
-- Point d'entrée client : charge chaque contrôleur une fois.

local Controllers = script:WaitForChild("Controllers")

for _, name in { "State", "Hud", "Sfx", "HookController", "Reveal", "Shop", "Odds", "Gates", "TrainingController", "CircuitController", "Garage", "Travel" } do
	local ok, err = pcall(require, Controllers:WaitForChild(name))
	if not ok then
		warn("[Client] Erreur dans", name, err)
	end
end
