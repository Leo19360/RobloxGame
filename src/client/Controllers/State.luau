--!strict
-- Dernier état reçu du serveur (argent, voitures possédées, index...), partagé par les contrôleurs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local State = {
	data = nil :: any,
}

local changed = Instance.new("BindableEvent")
State.Changed = changed.Event

Remotes.State.OnClientEvent:Connect(function(payload)
	State.data = payload
	changed:Fire(payload)
end)

-- Appelle fn tout de suite si l'état est déjà là, puis à chaque changement.
function State.observe(fn: (any) -> ())
	if State.data then
		task.spawn(fn, State.data)
	end
	return State.Changed:Connect(fn)
end

Remotes.State:FireServer()

return State
