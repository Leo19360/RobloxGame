--!strict
-- Tous les RemoteEvents du jeu, créés par le serveur dans ReplicatedStorage.Remotes.
-- Client -> serveur : Launch, Decide, BuyUpgrade, Garage, Train, Daily, Travel
-- Serveur -> client : State (profil), Hook (étapes du crochet), Notify (messages), Train (mini-jeu)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = { "Launch", "Decide", "BuyUpgrade", "Garage", "Train", "Daily", "Travel", "State", "Hook", "Notify" }

local folder: Folder
if RunService:IsServer() then
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	folder = if existing and existing:IsA("Folder") then existing else Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		if not folder:FindFirstChild(name) then
			local re = Instance.new("RemoteEvent")
			re.Name = name
			re.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

local remotes: { [string]: RemoteEvent } = {}
for _, name in NAMES do
	remotes[name] = folder:WaitForChild(name) :: RemoteEvent
end

return remotes
