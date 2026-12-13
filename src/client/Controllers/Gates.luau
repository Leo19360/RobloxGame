--!strict
-- Portes des casses : ouvertes localement quand la Force du joueur suffit.
-- (Le serveur vérifie aussi la Force à chaque lancer : ouvrir la porte en trichant ne sert à rien.)

local Workspace = game:GetService("Workspace")

local State = require(script.Parent.State)

local Gates = {}

local function apply(gate: BasePart)
	local profile = State.profile
	local required = gate:GetAttribute("ForceRequired") or 0
	local open = required <= 0 or (profile ~= nil and profile.force >= required)
	gate.CanCollide = not open
	gate.Transparency = if open then 1 else 0.3
end

local function scan()
	local map = Workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, d in map:GetDescendants() do
		if d.Name == "Gate" and d:IsA("BasePart") then
			apply(d)
		end
	end
end

State.observe(scan)
-- Avec le streaming, une porte peut arriver plus tard
Workspace.DescendantAdded:Connect(function(d)
	if d.Name == "Gate" and d:IsA("BasePart") then
		task.defer(apply, d)
	end
end)

return Gates
