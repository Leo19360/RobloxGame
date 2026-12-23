--!strict
-- Atelier de la colline : réglages d'une voiture possédée (catalogue et prix : Config/TuningConfig).
-- Client -> serveur : Remotes.Tuning (kind, uid, id)
--   "paint" | "wheels" | "spoiler", uid, id du catalogue ("" = pièce d'origine, gratuit)  |  "engine", uid : niveau suivant
-- Serveur -> client : Remotes.Tuning (kind, uid, id) : c'est posé (AtelierController joue l'effet).
-- Le serveur vérifie la voiture, le prix et l'argent ; les pièces du pass de combat sont gratuites une fois gagnées.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local TuningConfig = require(Shared.Config.TuningConfig)
local CarStats = require(Shared.CarStats)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local BaseService = require(script.Parent.BaseService)

local TuningService = {}

local ORANGE = Color3.fromRGB(255, 200, 80)
local CALLS_PER_SECOND = 6
local calls: { [Player]: { t: number, n: number } } = {}

local function find(profile: PlayerDataService.Profile, uid: any): PlayerDataService.OwnedCar?
	for _, owned in profile.cars do
		if owned.uid == uid then
			return owned
		end
	end
	return nil
end

-- Paie, ou explique ce qu'il manque
local function pay(player: Player, profile: PlayerDataService.Profile, cost: number): boolean
	if profile.money < cost then
		Remotes.Notify:FireClient(player, "Il te manque " .. Format.money(cost - profile.money), ORANGE)
		return false
	end
	profile.money -= cost
	return true
end

-- Applique un réglage. Renvoie vrai s'il est posé.
function TuningService.apply(player: Player, kind: any, uid: any, id: any): boolean
	local profile = PlayerDataService.get(player)
	local owned = profile and find(profile, uid)
	if not profile or not owned or not CarConfig.byId[owned.carId] then
		return false
	end
	local income = CarStats.income(owned, profile.cars)
	if kind == "engine" then
		local level = owned.e or 0
		local cost = TuningConfig.engineCost(level, income)
		if not cost or not pay(player, profile, cost) then
			return false
		end
		owned.e = level + 1
	else
		local field = if type(kind) == "string" then TuningConfig.FIELD[kind] else nil
		if not field or type(id) ~= "string" then
			return false
		end
		local current = (owned :: any)[field] :: string?
		if id == "" then
			if not current then
				return false
			end
			(owned :: any)[field] = nil
		else
			local item = TuningConfig.byId[kind][id]
			if not item or current == id then
				return false
			end
			if item.range == "pass" and not profile.looks[id] then
				Remotes.Notify:FireClient(player, item.name .. " se gagne dans le pass de combat", ORANGE)
				return false
			end
			if not pay(player, profile, TuningConfig.price(item, income)) then
				return false
			end
			(owned :: any)[field] = id
		end
	end
	PlayerDataService.track(player, "tune", 1)
	PlayerDataService.changed(player)
	if owned.b then
		BaseService.refresh(player)
	end
	return true
end

function TuningService.init()
	Remotes.Tuning.OnServerEvent:Connect(function(player: Player, kind: any, uid: any, id: any)
		local now = os.clock()
		local c = calls[player]
		if not c or now - c.t >= 1 then
			c = { t = now, n = 0 }
			calls[player] = c
		end
		c.n += 1
		if c.n <= CALLS_PER_SECOND and TuningService.apply(player, kind, uid, id) then
			Remotes.Tuning:FireClient(player, kind, uid, id)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		calls[player] = nil
	end)
end

return TuningService
