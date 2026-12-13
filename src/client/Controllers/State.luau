--!strict
-- Dernier profil reçu du serveur, partagé par tous les contrôleurs du client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local State = {
	profile = nil :: any,
	serverOffset = 0, -- os.time() serveur - os.time() client
	saving = true,
}

local changed = Instance.new("BindableEvent")
State.Changed = changed.Event

Remotes.State.OnClientEvent:Connect(function(payload)
	State.profile = payload.profile
	State.serverOffset = payload.now - os.time()
	State.saving = payload.saving
	changed:Fire(State.profile)
end)

function State.now(): number
	return os.time() + State.serverOffset
end

function State.boostLeft(id: string): number
	local p = State.profile
	if not p or not p.boosts or not p.boosts[id] then
		return 0
	end
	return math.max(0, p.boosts[id] - State.now())
end

-- Appelle fn tout de suite si le profil est déjà là, puis à chaque changement.
function State.observe(fn: (any) -> ())
	if State.profile then
		task.spawn(fn, State.profile)
	end
	return State.Changed:Connect(fn)
end

Remotes.State:FireServer()

return State
