--!strict
-- Sauvegarde DataStore : argent, améliorations, Force, garage, index et statistiques.
-- Clé "User_<UserId>". Verrou de session simple pour éviter qu'un 2e serveur écrase les données.
-- Si les DataStores ne sont pas accessibles (Studio sans accès API), le jeu reste jouable sans sauvegarde.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local STORE_NAME = "HookRNG_v1"
local AUTOSAVE_INTERVAL = 120
local LOCK_EXPIRY = 1800
local GARAGE_LIMIT = 300

export type OwnedCar = {
	uid: number, -- ordre d'obtention
	carId: string,
	value: number,
	t: number, -- date d'obtention (os.time)
	shown: boolean?, -- exposée / roule sur le circuit
}

export type Profile = {
	version: number,
	money: number,
	upgrades: { [string]: number },
	force: number,
	trainLevel: number,
	garage: { OwnedCar },
	index: { [string]: number }, -- carId -> nombre obtenu
	serial: number,
	stats: { captures: number, bestValue: number, bestRarity: number, sold: number, earned: number },
	lastDaily: number,
	dailyStreak: number,
	boosts: { [string]: number }, -- id -> fin (os.time)
}

local PlayerData = {}
PlayerData.GARAGE_LIMIT = GARAGE_LIMIT

local profiles: { [Player]: Profile } = {}
local canSave: { [Player]: boolean } = {}
local changedSignal = Instance.new("BindableEvent")
PlayerData.Changed = changedSignal.Event -- (player, profile)

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStore indisponible :", result)
	end
end

local function defaultProfile(): Profile
	return {
		version = 1,
		money = 0,
		upgrades = { power = 1, cable = 1, winch = 1, traction = 1, luck = 1 },
		force = 0,
		trainLevel = 1,
		garage = {},
		index = {},
		serial = 0,
		stats = { captures = 0, bestValue = 0, bestRarity = 0, sold = 0, earned = 0 },
		lastDaily = 0,
		dailyStreak = 0,
		boosts = {},
	}
end

-- Complète un profil chargé avec les champs ajoutés depuis.
local function reconcile(data: any): Profile
	local def = defaultProfile()
	if type(data) ~= "table" then
		return def
	end
	for k, v in def :: any do
		if data[k] == nil then
			data[k] = v
		elseif type(v) == "table" and type(data[k]) == "table" and k ~= "garage" and k ~= "index" and k ~= "boosts" then
			for k2, v2 in v do
				if data[k][k2] == nil then
					data[k][k2] = v2
				end
			end
		end
	end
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

function PlayerData.load(player: Player): Profile
	local profile = defaultProfile()
	local saveOk = false
	local currentStore = store
	if currentStore then
		local ok, result = withRetries(function()
			local loaded
			currentStore:UpdateAsync(key(player), function(old, _info)
				old = reconcile(old)
				local lock = old.lock
				if lock and lock.job ~= game.JobId and os.time() - (lock.t or 0) < LOCK_EXPIRY then
					-- Un autre serveur a encore la session : on reprend quand même après quelques essais.
					old.lockStolen = (old.lockStolen or 0) + 1
				end
				old.lock = { job = game.JobId, t = os.time() }
				loaded = old
				return old, { player.UserId }
			end)
			return loaded
		end, 3)
		if ok and type(result) == "table" then
			profile = reconcile(result)
			local raw = profile :: any
			raw.lock = nil
			raw.lockStolen = nil
			saveOk = true
		else
			warn("[PlayerData] Chargement impossible pour", player.Name, result, "- partie sans sauvegarde")
		end
	end
	profiles[player] = profile
	canSave[player] = saveOk
	return profile
end

function PlayerData.save(player: Player, release: boolean?)
	local profile = profiles[player]
	local currentStore = store
	if not profile or not canSave[player] or not currentStore then
		return
	end
	local snapshot = table.clone(profile)
	local ok, err = withRetries(function()
		currentStore:UpdateAsync(key(player), function(old, _info)
			local data = table.clone(snapshot) :: any
			data.lock = if release then nil else { job = game.JobId, t = os.time() }
			return data, { player.UserId }
		end)
		return true
	end, 3)
	if not ok then
		warn("[PlayerData] Sauvegarde ratée pour", player.Name, err)
	end
end

function PlayerData.get(player: Player): Profile?
	return profiles[player]
end

function PlayerData.isSaving(player: Player): boolean
	return canSave[player] == true
end

-- À appeler après chaque modification pour prévenir les autres services (HUD, leaderstats...).
function PlayerData.changed(player: Player)
	local profile = profiles[player]
	if profile then
		changedSignal:Fire(player, profile)
	end
end

function PlayerData.release(player: Player)
	PlayerData.save(player, true)
	profiles[player] = nil
	canSave[player] = nil
end

game:BindToClose(function()
	if RunService:IsStudio() and not store then
		return
	end
	local threads = {}
	for _, player in Players:GetPlayers() do
		table.insert(threads, task.spawn(PlayerData.save, player, true))
	end
	task.wait(3)
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, player in Players:GetPlayers() do
			task.spawn(PlayerData.save, player)
		end
	end
end)

return PlayerData
