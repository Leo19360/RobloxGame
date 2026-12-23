--!strict
-- Tous les RemoteEvents du jeu, créés par le serveur dans ReplicatedStorage.Remotes.
-- Client -> serveur : Launch ("start" / "release"), Decide ("keep" / "sell"), Travel, State (demande),
--                    Train ("upgrade" : palier suivant du tir à la corde ; "tap", instant : clic pendant une traction), Hooks ("buy" / "equip", id),
--                    Rebirth ("rebirth"),
--                    Daily ("login" | "quest", id | "bonus"), Leaderboard (demande),
--                    Garage ("place" | "unplace" | "lock" | "sell", uid | "best" | "sellGarage" | "auto", bool),
--                    Base ("upgrade" : niveau suivant de la base ; réponse serveur "upgraded", niveau),
--                    Gacha ("open", eggId), Pilots ("equip" | "unequip", pilotId),
--                    Tuning ("paint" | "wheels" | "spoiler" | "engine", uid, id : réglage d'une voiture à l'atelier ; même réponse quand c'est posé),
--                    Robux ("buy", clé de RobuxConfig ; réponses serveur "open", clé | "granted", { key, amount? }),
--                    BattlePass ("claim", palier, "free" | "paid" | "all" ; le serveur envoie "claimed", { ... }, "tier", palier
--                    ou "season", numéro)
-- Serveur -> client : State (profil), Race (Grand Prix : announce / start / results / clear), Hook (étapes du crochet du joueur), Rebirth (renaissance faite), Leaderboard (classements), Gacha (œuf ouvert : { egg, pilot, count }), HookFx (effets du crochet
--                     de tous les joueurs), Notify (messages)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = { "Launch", "Decide", "Travel", "State", "Hook", "HookFx", "Notify", "Train", "Hooks", "Rebirth", "Race", "Daily", "Leaderboard", "Garage", "Gacha", "Pilots", "Base", "Tuning", "Robux", "BattlePass" }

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
