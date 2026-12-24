--!strict
-- Garage du joueur (menu « Voitures ») : chaque voiture possédée est soit posée sur la base (b = true,
-- elle roule et rapporte ; places selon le niveau de la base, BaseConfig), soit rangée au garage, où elle
-- ne rapporte rien. Le joueur choisit, verrouille ses favorites (l = true : invendables) et vend depuis le menu.
-- Client -> serveur : Remotes.Garage (action, arg)
--   "place" uid | "unplace" uid | "lock" uid | "sell" uid | "best" | "sellGarage" | "auto" boolean

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local BaseConfig = require(Shared.Config.BaseConfig)
local CarStats = require(Shared.CarStats)
local Format = require(Shared.Format)
local RarityConfig = require(Shared.Config.RarityConfig)
local Remotes = require(Shared.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local PerksService = require(script.Parent.PerksService)
local BaseService = require(script.Parent.BaseService)

local GarageService = {}

-- Places de voitures sur la base du joueur (niveau de la base)
function GarageService.slots(profile: PlayerDataService.Profile): number
	return BaseConfig.slots(profile.baseLevel)
end

local CALLS_PER_SECOND = 8
local calls: { [Player]: { t: number, n: number } } = {}

local function notify(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

-- Classement (meilleure voiture d'abord) : ce qu'elle rapporte
local function rankOf(profile: PlayerDataService.Profile, owned: PlayerDataService.OwnedCar): number
	return CarStats.rank(owned, profile.cars)
end

function GarageService.placedCount(profile: PlayerDataService.Profile): number
	local n = 0
	for _, owned in profile.cars do
		if owned.b then
			n += 1
		end
	end
	return n
end

-- Où irait cette voiture : sur la base s'il reste une place ; sinon, en placement auto, à la place de la moins chère de
-- la base si elle rapporte plus (renvoyée en second) ; sinon au garage.
local function placeFor(profile: PlayerDataService.Profile, entry: PlayerDataService.OwnedCar): (string, PlayerDataService.OwnedCar?)
	if GarageService.placedCount(profile) < GarageService.slots(profile) then
		return "base", nil
	end
	if profile.autoPlace then
		local weakest: PlayerDataService.OwnedCar? = nil
		for _, owned in profile.cars do
			if owned.b and (not weakest or rankOf(profile, owned) < rankOf(profile, weakest)) then
				weakest = owned
			end
		end
		if weakest and rankOf(profile, weakest) < rankOf(profile, entry) then
			return "swap", weakest
		end
	end
	return "garage", nil
end

-- Vrai si cette voiture irait tout de suite sur la base (le lancer auto la garde alors)
function GarageService.improves(profile: PlayerDataService.Profile, carId: string): boolean
	local where = placeFor(profile, { uid = 0, carId = carId, t = 0 })
	return where ~= "garage"
end

-- Ajoute une voiture au profil (capture, cadeau, admin). Renvoie l'entrée et sa destination : base, swap ou garage.
function GarageService.add(profile: PlayerDataService.Profile, uid: number, carId: string): (PlayerDataService.OwnedCar, string)
	local entry: PlayerDataService.OwnedCar = { uid = uid, carId = carId, t = os.time() }
	local where, replaced = placeFor(profile, entry)
	table.insert(profile.cars, entry)
	if replaced then
		replaced.b = nil
	end
	if where ~= "garage" then
		entry.b = true
	end
	return entry, where
end

-- Donne une voiture à part (hypercar, pass de combat), une seule fois : faux si le joueur l'a déjà.
-- arrival : avec l'effet d'arrivée sur la base
function GarageService.giveSpecial(player: Player, profile: PlayerDataService.Profile, carId: string, arrival: boolean): boolean
	for _, owned in profile.cars do
		if owned.carId == carId then
			return false
		end
	end
	profile.serial += 1
	local _, where = GarageService.add(profile, profile.serial, carId)
	PlayerDataService.changed(player)
	if arrival and where ~= "garage" then
		BaseService.playArrival(player, carId)
	else
		BaseService.refresh(player)
	end
	return true
end

local function find(profile: PlayerDataService.Profile, uid: any): (PlayerDataService.OwnedCar?, number?)
	if type(uid) ~= "number" then
		return nil, nil
	end
	for i, owned in profile.cars do
		if owned.uid == uid then
			return owned, i
		end
	end
	return nil, nil
end

local function sellAt(player: Player, profile: PlayerDataService.Profile, i: number): number
	local owned = table.remove(profile.cars, i) :: PlayerDataService.OwnedCar
	local value = math.floor(CarStats.value(owned) * PerksService.saleMult(profile))
	profile.money += value
	profile.stats.earned += value
	profile.stats.sold += 1
	PlayerDataService.track(player, "sell", 1)
	PlayerDataService.track(player, "earn", value)
	return value
end

local function byRank(profile: PlayerDataService.Profile): { PlayerDataService.OwnedCar }
	local sorted = table.clone(profile.cars)
	local ranks: { [any]: number } = {}
	for _, owned in sorted do
		ranks[owned] = rankOf(profile, owned)
	end
	table.sort(sorted, function(a, b)
		if ranks[a] ~= ranks[b] then
			return ranks[a] > ranks[b]
		end
		return a.uid < b.uid
	end)
	return sorted
end

-- Une voiture à part (hypercar, pass de combat) ne se vend jamais
local function sellable(owned: PlayerDataService.OwnedCar): boolean
	local car = CarConfig.byId[owned.carId]
	return not owned.l and car ~= nil and car.special == nil
end

-- Garage plein : vend la moins bonne voiture rangée si la nouvelle rapporte plus. Renvoie le message pour le joueur,
-- ou nil s'il n'y a rien de moins bon à vendre
function GarageService.makeRoom(player: Player, profile: PlayerDataService.Profile, carId: string): string?
	local lowest, at = rankOf(profile, { uid = 0, carId = carId, t = 0 }), nil
	for i, owned in profile.cars do
		if not owned.b and sellable(owned) and rankOf(profile, owned) < lowest then
			lowest, at = rankOf(profile, owned), i
		end
	end
	if not at then
		return nil
	end
	local name = CarConfig.byId[profile.cars[at].carId].name
	return string.format("Garage plein : %s vendue %s pour faire de la place", name, Format.money(sellAt(player, profile, at)))
end

local function placeBest(profile: PlayerDataService.Profile)
	local slots = GarageService.slots(profile)
	for i, owned in byRank(profile) do
		owned.b = if i <= slots then true else nil
	end
end

-- Places libres : les meilleures voitures du garage montent sur la base (base améliorée)
function GarageService.fill(profile: PlayerDataService.Profile)
	local left = GarageService.slots(profile) - GarageService.placedCount(profile)
	for _, owned in byRank(profile) do
		if left <= 0 then
			break
		end
		if not owned.b then
			owned.b = true
			left -= 1
		end
	end
end

-- Trop de voitures pour la base : les moins chères retournent au garage (niveau baissé par l'admin)
function GarageService.fit(profile: PlayerDataService.Profile)
	local left = GarageService.slots(profile)
	for _, owned in byRank(profile) do
		if owned.b then
			if left <= 0 then
				owned.b = nil
			end
			left -= 1
		end
	end
end

local actions: { [string]: (Player, PlayerDataService.Profile, any) -> boolean } = {
	place = function(player, profile, uid)
		local owned = find(profile, uid)
		if not owned or owned.b then
			return false
		end
		local slots = GarageService.slots(profile)
		if GarageService.placedCount(profile) >= slots then
			notify(player, string.format("Ta base est pleine (%d/%d) : range une voiture ou améliore ta base", slots, slots), Color3.fromRGB(255, 200, 80))
			return false
		end
		owned.b = true
		return true
	end,
	unplace = function(_, profile, uid)
		local owned = find(profile, uid)
		if not owned or not owned.b then
			return false
		end
		owned.b = nil
		return true
	end,
	lock = function(_, profile, uid)
		local owned = find(profile, uid)
		if not owned then
			return false
		end
		owned.l = if owned.l then nil else true
		return true
	end,
	sell = function(player, profile, uid)
		local owned, i = find(profile, uid)
		if not owned or not i then
			return false
		end
		if owned.l then
			notify(player, "Cette voiture est verrouillée : déverrouille-la pour la vendre", Color3.fromRGB(255, 200, 80))
			return false
		end
		local car = CarConfig.byId[owned.carId]
		if not sellable(owned) then
			notify(player, car.name .. " est unique : elle ne se vend pas", Color3.fromRGB(255, 200, 80))
			return false
		end
		local value = sellAt(player, profile, i)
		notify(player, string.format("%s vendue %s", car.name, Format.money(value)), RarityConfig.byId[car.rarity].color)
		return true
	end,
	best = function(player, profile)
		placeBest(profile)
		notify(player, "Tes meilleures voitures sont sur ta base", Color3.fromRGB(120, 230, 140))
		return true
	end,
	sellGarage = function(player, profile)
		local total, n = 0, 0
		for i = #profile.cars, 1, -1 do
			local owned = profile.cars[i]
			if not owned.b and sellable(owned) then
				total += sellAt(player, profile, i)
				n += 1
			end
		end
		if n == 0 then
			notify(player, "Rien à vendre au garage (les voitures verrouillées sont gardées)", Color3.fromRGB(255, 200, 80))
			return false
		end
		notify(player, string.format("%d voiture%s du garage vendue%s : +%s", n, if n > 1 then "s" else "", if n > 1 then "s" else "", Format.money(total)), Color3.fromRGB(120, 230, 140))
		return true
	end,
	auto = function(_, profile, on)
		if type(on) ~= "boolean" then
			return false
		end
		profile.autoPlace = on
		return true
	end,
}

function GarageService.init()
	Remotes.Garage.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		local now = os.clock()
		local c = calls[player]
		if not c or now - c.t >= 1 then
			c = { t = now, n = 0 }
			calls[player] = c
		end
		c.n += 1
		if c.n > CALLS_PER_SECOND then
			return
		end
		local fn = type(action) == "string" and actions[action]
		local profile = PlayerDataService.get(player)
		if not fn or not profile then
			return
		end
		if fn(player, profile, arg) then
			PlayerDataService.changed(player)
			BaseService.refresh(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		calls[player] = nil
	end)
end

return GarageService
