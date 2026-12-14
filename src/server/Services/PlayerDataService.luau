--!strict
-- Données des joueurs (DataStore "HookRNG_Phase1", clé "User_<UserId>") : argent, voitures possédées,
-- index des voitures obtenues, statistiques, la Force, le palier du tir à la corde (TrainingService)
-- et les crochets possédés / équipé (HookShopService).
-- Verrou de session simple. Sans accès aux DataStores (Studio), le jeu reste jouable sans sauvegarde.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.CarConfig)
local HookConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.HookConfig)

local STORE_NAME = "HookRNG_Phase1"
local AUTOSAVE_INTERVAL = 120

export type OwnedCar = { uid: number, carId: string, t: number }

export type Profile = {
	version: number,
	money: number,
	force: number,
	cars: { OwnedCar },
	serial: number,
	index: { [string]: number },
	stats: { captures: number, sold: number, earned: number, best: number },
	secrets: { [string]: boolean }, -- secrets de la map déjà trouvés (SecretService)
	tokens: number, -- jetons de relance
	trainLevel: number, -- palier du tir à la corde (TrainingConfig)
	hook: string, -- crochet équipé (HookConfig), sa chance s'applique au tirage
	hooks: { [string]: boolean }, -- crochets possédés
	rebirths: number, -- renaissances faites (RebirthConfig)
}

local PlayerDataService = {}

local profiles: { [Player]: Profile } = {}
local canSave: { [Player]: boolean } = {}
local changedSignal = Instance.new("BindableEvent")
PlayerDataService.Changed = changedSignal.Event -- (player, profile)

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[Data] DataStore indisponible :", result)
	end
end

local function defaultProfile(): Profile
	return {
		version = 1,
		money = 0,
		force = 0,
		cars = {},
		serial = 0,
		index = {},
		stats = { captures = 0, sold = 0, earned = 0, best = 0 },
		secrets = {},
		tokens = 3,
		trainLevel = 1,
		hook = HookConfig.DEFAULT,
		hooks = { [HookConfig.DEFAULT] = true },
		rebirths = 0,
	}
end

-- Complète un profil chargé et retire les voitures qui n'existent plus dans CarConfig.
local function reconcile(data: any): Profile
	local def = defaultProfile()
	if type(data) ~= "table" then
		return def
	end
	for k, v in def :: any do
		if data[k] == nil then
			data[k] = v
		elseif type(v) == "table" and type(data[k]) == "table" and k == "stats" then
			for k2, v2 in v do
				if data[k][k2] == nil then
					data[k][k2] = v2
				end
			end
		end
	end
	local kept = {}
	for _, car in data.cars do
		if type(car) == "table" and CarConfig.byId[car.carId] then
			table.insert(kept, car)
		end
	end
	data.cars = kept
	-- Crochets : seulement des ids connus, le premier toujours possédé, l'équipé doit être possédé
	local hooks = {}
	if type(data.hooks) == "table" then
		for id, has in data.hooks do
			if has == true and HookConfig.byId[id] then
				hooks[id] = true
			end
		end
	end
	hooks[HookConfig.DEFAULT] = true
	data.hooks = hooks
	if type(data.hook) ~= "string" or not hooks[data.hook] then
		data.hook = HookConfig.DEFAULT
	end
	if type(data.rebirths) ~= "number" or data.rebirths ~= data.rebirths or data.rebirths < 0 then
		data.rebirths = 0
	end
	data.rebirths = math.clamp(math.floor(data.rebirths), 0, 1000)
	return data
end

local function key(player: Player): string
	return "User_" .. player.UserId
end

local function withRetries<T>(fn: () -> T, tries: number): (boolean, T | string)
	local lastErr
	for i = 1, tries do
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		lastErr = res
		if tostring(res):find("StudioAccessToApisNotAllowed") then
			break
		end
		task.wait(1.5 * i)
	end
	return false, tostring(lastErr)
end

function PlayerDataService.load(player: Player): Profile
	local profile = defaultProfile()
	local saveOk = false
	local currentStore = store
	if currentStore then
		local ok, result = withRetries(function()
			local loaded
			currentStore:UpdateAsync(key(player), function(old)
				old = reconcile(old)
				;(old :: any).lock = { job = game.JobId, t = os.time() }
				loaded = old
				return old, { player.UserId }
			end)
			return loaded
		end, 3)
		if ok and type(result) == "table" then
			profile = reconcile(result)
			;(profile :: any).lock = nil
			saveOk = true
		else
			warn("[Data] Chargement impossible pour", player.Name, result, "- partie sans sauvegarde")
		end
	end
	profiles[player] = profile
	canSave[player] = saveOk
	return profile
end

function PlayerDataService.save(player: Player, release: boolean?)
	local profile = profiles[player]
	local currentStore = store
	if not profile or not canSave[player] or not currentStore then
		return
	end
	local snapshot = table.clone(profile)
	local ok, err = withRetries(function()
		currentStore:UpdateAsync(key(player), function()
			local data = table.clone(snapshot) :: any
			data.lock = if release then nil else { job = game.JobId, t = os.time() }
			return data, { player.UserId }
		end)
		return true
	end, 3)
	if not ok then
		warn("[Data] Sauvegarde ratée pour", player.Name, err)
	end
end

-- Exposé pour les tests (Studio)
PlayerDataService.reconcile = reconcile

function PlayerDataService.get(player: Player): Profile?
	return profiles[player]
end

function PlayerDataService.isSaving(player: Player): boolean
	return canSave[player] == true
end

function PlayerDataService.changed(player: Player)
	local profile = profiles[player]
	if profile then
		changedSignal:Fire(player, profile)
	end
end

function PlayerDataService.addMoney(player: Player, amount: number)
	local profile = profiles[player]
	if not profile or amount <= 0 then
		return
	end
	profile.money += amount
	profile.stats.earned += amount
	PlayerDataService.changed(player)
end

function PlayerDataService.release(player: Player)
	PlayerDataService.save(player, true)
	profiles[player] = nil
	canSave[player] = nil
end

game:BindToClose(function()
	if RunService:IsStudio() and not store then
		return
	end
	for _, player in Players:GetPlayers() do
		task.spawn(PlayerDataService.save, player, true)
	end
	task.wait(3)
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, player in Players:GetPlayers() do
			task.spawn(PlayerDataService.save, player)
		end
	end
end)

return PlayerDataService
