--!strict
-- Données des joueurs (DataStore "HookRNG_Phase1", clé "User_<UserId>", UserId passé à chaque écriture
-- pour la suppression RGPD automatique) : argent, voitures, index, statistiques, Force, palier du tir à la
-- corde, crochets, renaissances, jetons, connexion / quêtes du jour (DailyService), Grand Prix.
--
-- Sauvegarde robuste (étape 6.6) :
--  * UpdateAsync partout, 5 essais avec attente croissante (1, 2, 4, 8 s).
--  * Verrou de session : un serveur prend le profil en y écrivant son JobId. Si un autre serveur le tient
--    encore (verrou rafraîchi il y a moins de LOCK_TIMEOUT s), on attend qu'il le relâche (il sauvegarde au
--    départ du joueur) ; passé LOCK_WAIT s on le prend. Une sauvegarde ne s'écrit que si le verrou est
--    toujours à nous : un ancien serveur ne peut pas écraser les progrès du nouveau.
--  * Données corrompues ou chargement impossible : jamais de remise à zéro silencieuse. Le joueur joue
--    sans sauvegarde (canSave = false), un message le prévient, rien n'est écrit sur ses données.
--  * Version et migration (MIGRATIONS), validation de chaque champ (reconcile).
--  * Sauvegarde automatique toutes les 2 min, au départ, et à la fermeture du serveur (BindToClose attend
--    la fin des sauvegardes, 25 s au plus).
-- Sans accès aux DataStores (Studio non publié), le jeu reste jouable sans sauvegarde.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local CarStats = require(Shared.CarStats)
local HookConfig = require(Shared.Config.HookConfig)
local GameConfig = require(Shared.Config.GameConfig)
local BaseConfig = require(Shared.Config.BaseConfig)
local PilotConfig = require(Shared.Config.PilotConfig)
local TuningConfig = require(Shared.Config.TuningConfig)

local STORE_NAME = "HookRNG_Phase1"
local AUTOSAVE_INTERVAL = 120
local VERSION = 3
local TRIES = 5
local LOCK_TIMEOUT = 330 -- un verrou plus vieux appartient à un serveur mort (rafraîchi toutes les 120 s)
local LOCK_WAIT = 20 -- attente max qu'un autre serveur relâche le profil
local MAX_RECEIPTS = 100 -- derniers achats en Robux gardés (un reçu rejoué par Roblox ne donne rien deux fois)

-- b : posée sur la base, l : verrouillée (invendable) ; réglages de l'atelier (TuningConfig) : e moteur, c peinture, w roues, s aileron
export type OwnedCar = { uid: number, carId: string, t: number, b: boolean?, l: boolean?, e: number?, c: string?, w: string?, s: string? }
-- Pass de combat : saison en cours, points, ligne premium active, saisons premium payées d'avance, récompenses prises
-- (numéro du palier en texte)
export type Season = { id: number, xp: number, premium: boolean, credit: number, free: { [string]: boolean }, paid: { [string]: boolean } }
export type Quest = { id: string, stat: string, goal: number, progress: number, claimed: boolean }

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
	baseLevel: number, -- niveau de la base (BaseConfig) : places de voitures et circuit
	hook: string, -- crochet équipé (HookConfig), sa chance s'applique au tirage
	hooks: { [string]: boolean }, -- crochets possédés
	rebirths: number, -- renaissances faites (RebirthConfig)
	daily: { day: number, streak: number, best: number }, -- dernière récompense de connexion prise (DailyService)
	quests: { day: number, list: { Quest }, bonus: boolean }, -- quêtes du jour (DailyService)
	gp: { races: number, wins: number, podiums: number, points: number }, -- Grand Prix (RaceService)
	autoPlace: boolean, -- une nouvelle voiture prend la place de la moins chère de la base si elle vaut plus (GarageService)
	garageReady: boolean, -- faux tant que les voitures n'ont pas été réparties entre base et garage (anciens profils)
	pilots: { [string]: number }, -- pilotes découverts (id -> exemplaires possédés, 0 = tous vendus) (GachaService)
	pilotLocks: { [string]: boolean }, -- pilotes verrouillés : invendables
	crew: { string }, -- pilotes équipés (3 au plus), sur le podium de la base, bonus de revenu
	eggs: number, -- œufs ouverts
	looks: { [string]: boolean }, -- peintures, roues et ailerons gagnés dans le pass de combat (TuningConfig, gamme « pass »)
	superLuck: number, -- lancers super chanceux en réserve
	vipDay: number, -- dernier jour où les lancers super chanceux du VIP ont été donnés
	season: Season, -- pass de combat (BattlePassService)
	receipts: { string }, -- derniers achats en Robux déjà livrés (RobuxService)
}

local PlayerDataService = {}

local profiles: { [Player]: Profile } = {}
local canSave: { [Player]: boolean } = {}
local saving: { [Player]: number } = {}
local changedSignal = Instance.new("BindableEvent")
PlayerDataService.Changed = changedSignal.Event -- (player) ; profil à lire avec get : un événement n'enverrait qu'une copie
local trackSignal = Instance.new("BindableEvent")
PlayerDataService.Tracked = trackSignal.Event -- (player, stat, amount) : progrès des quêtes

local store: any = nil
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
		version = VERSION,
		money = 0,
		force = 0,
		cars = {},
		serial = 0,
		index = {},
		stats = { captures = 0, sold = 0, earned = 0, best = 0 },
		secrets = {},
		tokens = GameConfig.START_TOKENS,
		trainLevel = 1,
		baseLevel = 1,
		hook = HookConfig.DEFAULT,
		hooks = { [HookConfig.DEFAULT] = true },
		rebirths = 0,
		daily = { day = 0, streak = 0, best = 0 },
		quests = { day = 0, list = {}, bonus = false },
		gp = { races = 0, wins = 0, podiums = 0, points = 0 },
		autoPlace = true,
		garageReady = false,
		pilots = {},
		pilotLocks = {},
		crew = {},
		eggs = 0,
		looks = {},
		superLuck = 0,
		vipDay = 0,
		season = { id = 0, xp = 0, premium = false, credit = 0, free = {}, paid = {} },
		receipts = {},
	}
end

-- Migrations : MIGRATIONS[v] passe une sauvegarde de la version v à v + 1.
local MIGRATIONS: { [number]: (any) -> () } = {
	[1] = function(data)
		-- v2 : connexion, quêtes et Grand Prix (remplis par reconcile)
		data.daily = nil
		data.quests = nil
		data.gp = nil
	end,
	[2] = function(data)
		-- v3 (22/12/2026) : la valeur des voitures suit d'abord la zone ; reconcile repose les meilleures sur la base
		data.garageReady = nil
	end,
}

local function num(v: any, default: number, min: number, max: number): number
	if type(v) ~= "number" or v ~= v then
		return default
	end
	return math.clamp(v, min, max)
end

-- Réglages de l'atelier d'une voiture : seulement des ids du catalogue ; ceux du pass de combat doivent être gagnés
local function reconcileLook(car: any, looks: { [string]: boolean })
	local level = math.floor(num(car.e, 0, 0, TuningConfig.ENGINE_MAX))
	car.e = if level > 0 then level else nil
	for kind, field in TuningConfig.FIELD do
		local item = if type(car[field]) == "string" then TuningConfig.byId[kind][car[field]] else nil
		if not item or (item.range == "pass" and not looks[item.id]) then
			car[field] = nil
		end
	end
end

-- Remet un profil chargé en état valide (champs manquants, valeurs hors limites, ids inconnus).
-- Ne doit recevoir qu'une table (voir load).
local function reconcile(data: any): Profile
	local def = defaultProfile()
	local version = num(data.version, 1, 1, VERSION)
	while version < VERSION do
		local migrate = MIGRATIONS[version]
		if migrate then
			migrate(data)
		end
		version += 1
	end
	data.version = VERSION
	for k, v in def :: any do
		if type(data[k]) ~= type(v) then
			data[k] = v
		elseif type(v) == "table" and next(v) ~= nil and k ~= "hooks" then
			for k2, v2 in v do
				if type(data[k][k2]) ~= type(v2) then
					data[k][k2] = v2
				end
			end
		end
	end
	data.money = num(data.money, 0, 0, 1e18)
	data.force = num(data.force, 0, 0, 1e15)
	data.tokens = math.floor(num(data.tokens, 0, 0, 1e6))
	data.serial = math.floor(num(data.serial, 0, 0, 1e12))
	data.trainLevel = math.floor(num(data.trainLevel, 1, 1, 1000))
	data.baseLevel = math.floor(num(data.baseLevel, 1, 1, BaseConfig.count))
	data.rebirths = math.floor(num(data.rebirths, 0, 0, 1000))
	data.superLuck = math.floor(num(data.superLuck, 0, 0, 1e6))
	data.vipDay = math.floor(num(data.vipDay, 0, 0, 1e6))
	local looks = {}
	for _, list in TuningConfig.list do
		for _, item in list do
			if item.range == "pass" and data.looks[item.id] == true then
				looks[item.id] = true
			end
		end
	end
	data.looks = looks
	local kept = {}
	for _, car in data.cars do
		if type(car) == "table" and type(car.carId) == "string" and CarConfig.byId[car.carId] and type(car.uid) == "number" then
			car.b = if car.b == true then true else nil
			car.l = if car.l == true then true else nil
			reconcileLook(car, looks)
			table.insert(kept, car)
			data.serial = math.max(data.serial, car.uid)
		end
	end
	data.cars = kept
	-- base et garage : les anciens profils posent leurs meilleures voitures ; jamais plus que les
	-- places de la base (les moins bonnes vont au garage, aucune voiture n'est perdue)
	local slots = BaseConfig.slots(data.baseLevel)
	local byRank = table.clone(kept)
	table.sort(byRank, function(a, b)
		return CarStats.rank(a, kept) > CarStats.rank(b, kept)
	end)
	local placed = 0
	for _, car in byRank do
		if not data.garageReady and placed < slots then
			car.b = true
		end
		if car.b then
			placed += 1
			if placed > slots then
				car.b = nil
			end
		end
	end
	data.garageReady = true
	local index = {}
	for id, n in data.index do
		if type(id) == "string" and type(n) == "number" and n > 0 then
			index[id] = math.floor(n)
		end
	end
	data.index = index
	-- Crochets : seulement des ids connus, le premier toujours possédé, l'équipé doit être possédé
	local hooks = {}
	for id, has in data.hooks do
		if has == true and HookConfig.byId[id] then
			hooks[id] = true
		end
	end
	hooks[HookConfig.DEFAULT] = true
	data.hooks = hooks
	if not hooks[data.hook] then
		data.hook = HookConfig.DEFAULT
	end
	-- Pilotes : ids connus seulement ; l'équipe ne garde que des pilotes possédés, sans doublon
	local pilots = {}
	for id, n in data.pilots do
		if type(id) == "string" and PilotConfig.byId[id] and type(n) == "number" and n >= 0 then
			pilots[id] = math.floor(math.min(n, 1e6))
		end
	end
	data.pilots = pilots
	local locks = {}
	for id, on in data.pilotLocks do
		if on == true and pilots[id] then
			locks[id] = true
		end
	end
	data.pilotLocks = locks
	local crew, seen = {}, {}
	for _, id in data.crew do
		if type(id) == "string" and (pilots[id] or 0) > 0 and not seen[id] and #crew < PilotConfig.MAX_EQUIPPED then
			seen[id] = true
			table.insert(crew, id)
		end
	end
	data.crew = crew
	data.eggs = math.floor(num(data.eggs, 0, 0, 1e9))
	if type(data.quests.list) ~= "table" then
		data.quests.list = {}
	end
	-- Pass de combat et reçus d'achats
	local season = data.season
	season.id = math.floor(num(season.id, 0, 0, 1e5))
	season.xp = math.floor(num(season.xp, 0, 0, 1e9))
	season.credit = math.floor(num(season.credit, 0, 0, 100))
	for _, side in { "free", "paid" } do
		local taken = {}
		for level, on in season[side] do
			if on == true and tonumber(level) then
				taken[tostring(level)] = true
			end
		end
		season[side] = taken
	end
	local receipts = {}
	for _, id in data.receipts do
		if type(id) == "string" then
			table.insert(receipts, id)
		end
	end
	while #receipts > MAX_RECEIPTS do
		table.remove(receipts, 1)
	end
	data.receipts = receipts
	return data
end

local function key(player: Player): string
	return "User_" .. player.UserId
end

local function withRetries<T>(fn: () -> T): (boolean, T | string)
	local lastErr
	for i = 1, TRIES do
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		lastErr = res
		if tostring(res):find("StudioAccessToApisNotAllowed") or tostring(res):find("publish this place") then
			break
		end
		if i < TRIES then
			task.wait(2 ^ (i - 1))
		end
	end
	return false, tostring(lastErr)
end

local function notify(player: Player, text: string)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local re = remotes and remotes:FindFirstChild("Notify")
	if re and player.Parent then
		(re :: RemoteEvent):FireClient(player, text, Color3.fromRGB(255, 120, 90))
	end
end

-- Charge (et verrouille) le profil. Renvoie toujours un profil jouable.
function PlayerDataService.load(player: Player): Profile
	local profile = defaultProfile()
	local saveOk = false
	local currentStore = store
	if currentStore then
		local started = os.clock()
		local status: string, result: any = "retry", nil
		while status == "retry" do
			local ok, res = withRetries(function()
				local outcome, loaded = "ok", nil
				currentStore:UpdateAsync(key(player), function(old)
					if old ~= nil and type(old) ~= "table" then
						outcome = "corrupt"
						return nil -- n'écrit rien
					end
					local lock = old and old.lock
					if type(lock) == "table" and lock.job ~= game.JobId and type(lock.t) == "number" and os.time() - lock.t < LOCK_TIMEOUT and os.clock() - started < LOCK_WAIT then
						outcome = "locked"
						return nil
					end
					local data = reconcile(old or defaultProfile())
					;(data :: any).lock = { job = game.JobId, t = os.time() }
					loaded = data
					return data, { player.UserId }
				end)
				return { outcome, loaded }
			end)
			if not ok then
				status, result = "error", res
			elseif (res :: any)[1] == "locked" then
				task.wait(3)
				if not player.Parent then
					status = "left"
				end
			else
				status, result = (res :: any)[1], (res :: any)[2]
			end
		end
		if status == "ok" and type(result) == "table" then
			profile = result
			;(profile :: any).lock = nil
			saveOk = true
		elseif status ~= "left" then
			warn("[Data] Chargement impossible pour", player.Name, status, result, "- partie sans sauvegarde")
			task.delay(4, notify, player, "Tes données n'ont pas pu être chargées : cette partie ne sera pas sauvegardée. Reviens plus tard, ta progression est intacte.")
		end
	end
	profiles[player] = profile
	canSave[player] = saveOk
	return profile
end

-- Écrit le profil si ce serveur tient toujours le verrou. release = relâcher le verrou (départ).
function PlayerDataService.save(player: Player, release: boolean?): boolean
	local profile = profiles[player]
	local currentStore = store
	if not profile or not canSave[player] or not currentStore then
		return false
	end
	saving[player] = (saving[player] or 0) + 1
	local lost = false
	local ok, err = withRetries(function()
		currentStore:UpdateAsync(key(player), function(old)
			local lock = type(old) == "table" and old.lock
			if type(lock) == "table" and lock.job ~= game.JobId then
				lost = true
				return nil -- un autre serveur a repris le profil : on n'écrase rien
			end
			-- le profil tel qu'il est au moment d'écrire : un gain et son reçu d'achat partent toujours ensemble
			local data = table.clone(profile) :: any
			data.lock = if release then nil else { job = game.JobId, t = os.time() }
			return data, { player.UserId }
		end)
		return true
	end)
	saving[player] = (saving[player] or 1) - 1
	if lost then
		canSave[player] = false
		warn("[Data] Verrou perdu pour", player.Name, "- sauvegarde arrêtée sur ce serveur")
		return false
	end
	if not ok then
		warn("[Data] Sauvegarde ratée pour", player.Name, err)
	end
	return ok
end

-- Achat en Robux déjà livré ? markReceipt l'ajoute (au même moment que le gain, avant la sauvegarde)
function PlayerDataService.hasReceipt(profile: Profile, id: string): boolean
	return table.find(profile.receipts, id) ~= nil
end

function PlayerDataService.markReceipt(profile: Profile, id: string)
	table.insert(profile.receipts, id)
	while #profile.receipts > MAX_RECEIPTS do
		table.remove(profile.receipts, 1)
	end
end

-- Exposé pour les tests (Studio) : reconcile, et un faux DataStore pour tester verrou et migration.
PlayerDataService.reconcile = reconcile
PlayerDataService.VERSION = VERSION
function PlayerDataService._setStore(fake: any)
	assert(RunService:IsStudio(), "Studio uniquement")
	store = fake
end

function PlayerDataService.get(player: Player): Profile?
	return profiles[player]
end

function PlayerDataService.isSaving(player: Player): boolean
	return canSave[player] == true
end

function PlayerDataService.changed(player: Player)
	if profiles[player] then
		changedSignal:Fire(player)
	end
end

-- Progrès du joueur (quêtes et pass de combat) : capture, sell, rare, reroll, train, race, podium, tune, quest, login, earn
function PlayerDataService.track(player: Player, stat: string, amount: number?)
	if profiles[player] then
		trackSignal:Fire(player, stat, amount or 1)
	end
end

-- Remise à zéro (panneau admin) : profil neuf à la place de l'ancien, sauvegardé normalement ensuite. Ce qui a été
-- acheté en Robux reste : reçus, pilotes des œufs spéciaux, voitures à part, lancers super chanceux, pass premium et ce
-- qu'il a donné.
function PlayerDataService.reset(player: Player): Profile?
	local profile = profiles[player] :: any
	if not profile then
		return nil
	end
	local fresh = defaultProfile()
	fresh.serial = profile.serial
	fresh.receipts = profile.receipts
	fresh.superLuck, fresh.vipDay = profile.superLuck, profile.vipDay
	fresh.looks = profile.looks
	fresh.season.id, fresh.season.premium, fresh.season.credit = profile.season.id, profile.season.premium, profile.season.credit
	for id, n in profile.pilots do
		local pilot = PilotConfig.byId[id]
		if pilot and PilotConfig.eggById[pilot.egg].paid then
			fresh.pilots[id] = n
		end
	end
	for _, owned in profile.cars do
		if CarConfig.byId[owned.carId].special then
			table.insert(fresh.cars, owned)
		end
	end
	-- sur place : les services qui gardent une référence au profil voient le profil neuf
	for k in profile do
		profile[k] = nil
	end
	for k, v in fresh :: any do
		profile[k] = v
	end
	PlayerDataService.changed(player)
	return profile
end

function PlayerDataService.addMoney(player: Player, amount: number)
	local profile = profiles[player]
	if not profile or amount <= 0 then
		return
	end
	profile.money += amount
	profile.stats.earned += amount
	PlayerDataService.track(player, "earn", amount)
	PlayerDataService.changed(player)
end

function PlayerDataService.release(player: Player)
	PlayerDataService.save(player, true)
	profiles[player] = nil
	canSave[player] = nil
	saving[player] = nil
end

game:BindToClose(function()
	if not store then
		return
	end
	for _, player in Players:GetPlayers() do
		task.spawn(PlayerDataService.save, player, true)
	end
	local deadline = os.clock() + 25
	task.wait(0.5)
	while os.clock() < deadline do
		local busy = false
		for _, n in saving do
			busy = busy or n > 0
		end
		if not busy then
			break
		end
		task.wait(0.25)
	end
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
