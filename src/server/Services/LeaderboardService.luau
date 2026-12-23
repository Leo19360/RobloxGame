--!strict
-- Classements (étape 6.5) : Force, valeur de la collection, points de Grand Prix.
-- Un OrderedDataStore par classement, clé = UserId, score entier (RetentionConfig.BOARDS).
-- Peu de requêtes : chaque score n'est écrit que s'il a changé, toutes les BOARD_WRITE s et au départ ;
-- les tops sont lus toutes les BOARD_REFRESH s (un GetSortedAsync par classement), mis en cache ici et
-- envoyés aux clients. Les noms viennent d'un seul appel groupé (UserService).
-- Sans DataStore (Studio non publié), les classements montrent les joueurs du serveur (local = true).
-- Les joueurs ont aussi des leaderstats (Force, Collection) pour la liste des joueurs de Roblox.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local RetentionConfig = require(Shared.Config.RetentionConfig)
local CarConfig = require(Shared.Config.CarConfig)

local PlayerDataService = require(script.Parent.PlayerDataService)

local LeaderboardService = {}

type Row = { userId: number, name: string, score: number }

local stores: { [string]: OrderedDataStore } = {}
local online = true
for _, board in RetentionConfig.BOARDS do
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(board.store)
	end)
	if ok then
		stores[board.id] = result
	else
		online = false
	end
end

local cache: { [string]: { Row } } = {}
local written: { [Player]: { [string]: number } } = {}
local names: { [number]: string } = {}
local lastRead = 0

function LeaderboardService.scoreOf(profile: PlayerDataService.Profile, id: string): number
	if id == "force" then
		return math.floor(profile.force)
	elseif id == "collection" then
		local total = 0
		for _, car in profile.cars do
			local def = CarConfig.byId[car.carId]
			total += if def then def.value else 0
		end
		return total
	elseif id == "grandprix" then
		return profile.gp.points
	end
	return 0
end

local function updateStats(player: Player, profile: PlayerDataService.Profile)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local force = stats:FindFirstChild("Force") :: IntValue?
	local coll = stats:FindFirstChild("Collection") :: IntValue?
	if force then
		force.Value = LeaderboardService.scoreOf(profile, "force")
	end
	if coll then
		coll.Value = LeaderboardService.scoreOf(profile, "collection")
	end
end

-- Écrit les scores qui ont changé (un SetAsync par score changé).
local function writePlayer(player: Player)
	local profile = PlayerDataService.get(player)
	if not online or not profile or not PlayerDataService.isSaving(player) then
		return
	end
	local done = written[player] or {}
	written[player] = done
	for _, board in RetentionConfig.BOARDS do
		local score = LeaderboardService.scoreOf(profile, board.id)
		local store = stores[board.id]
		if store and done[board.id] ~= score then
			local ok, err = pcall(function()
				store:SetAsync(tostring(player.UserId), score, { player.UserId })
			end)
			if ok then
				done[board.id] = score
			else
				warn("[Classement] écriture ratée", board.id, err)
			end
		end
	end
end

local function fillNames(ids: { number })
	local missing = {}
	for _, id in ids do
		if not names[id] then
			local p = Players:GetPlayerByUserId(id)
			if p then
				names[id] = p.DisplayName
			else
				table.insert(missing, id)
			end
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(missing)
		end)
		if ok then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
end

-- Classements construits avec les joueurs du serveur (Studio, ou DataStore en panne).
local function localBoards(): { [string]: { Row } }
	local out = {}
	for _, board in RetentionConfig.BOARDS do
		local rows: { Row } = {}
		for _, player in Players:GetPlayers() do
			local profile = PlayerDataService.get(player)
			if profile then
				table.insert(rows, { userId = player.UserId, name = player.DisplayName, score = LeaderboardService.scoreOf(profile, board.id) })
			end
		end
		table.sort(rows, function(a, b)
			return a.score > b.score
		end)
		while #rows > RetentionConfig.BOARD_SIZE do
			table.remove(rows)
		end
		out[board.id] = rows
	end
	return out
end

local function readBoards()
	if not online then
		return
	end
	for _, board in RetentionConfig.BOARDS do
		local store = stores[board.id]
		local ok, page = pcall(function()
			return store:GetSortedAsync(false, RetentionConfig.BOARD_SIZE):GetCurrentPage()
		end)
		if ok then
			local rows: { Row } = {}
			local ids = {}
			for _, entry in page do
				local id = tonumber(entry.key)
				if id then
					table.insert(ids, id)
					table.insert(rows, { userId = id, name = "", score = entry.value })
				end
			end
			fillNames(ids)
			for _, row in rows do
				row.name = names[row.userId] or ("Joueur " .. row.userId)
			end
			cache[board.id] = rows
		else
			warn("[Classement] lecture ratée", board.id, page)
		end
	end
	lastRead = os.time()
end

function LeaderboardService.payload(player: Player?): any
	local boards = if online and next(cache) then cache else localBoards()
	local mine = {}
	local profile = player and PlayerDataService.get(player)
	if profile then
		for _, board in RetentionConfig.BOARDS do
			mine[board.id] = LeaderboardService.scoreOf(profile, board.id)
		end
	end
	return { boards = boards, mine = mine, local_ = not (online and next(cache) ~= nil), at = lastRead }
end

function LeaderboardService.onLoaded(player: Player, profile: PlayerDataService.Profile)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local force = Instance.new("IntValue")
	force.Name = "Force"
	force.Parent = stats
	local coll = Instance.new("IntValue")
	coll.Name = "Collection"
	coll.Parent = stats
	stats.Parent = player
	updateStats(player, profile)
end

function LeaderboardService.onLeave(player: Player)
	writePlayer(player)
	written[player] = nil
end

function LeaderboardService.init()
	PlayerDataService.Changed:Connect(function(player: Player)
		local profile = PlayerDataService.get(player)
		if profile then
			updateStats(player, profile)
		end
	end)
	local last: { [Player]: number } = {}
	Remotes.Leaderboard.OnServerEvent:Connect(function(player: Player)
		local t = os.clock()
		if t - (last[player] or 0) < 2 then
			return
		end
		last[player] = t
		Remotes.Leaderboard:FireClient(player, LeaderboardService.payload(player))
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
	task.spawn(function()
		task.wait(10)
		readBoards()
		local sinceWrite = 0
		while true do
			task.wait(30)
			sinceWrite += 30
			if sinceWrite >= RetentionConfig.BOARD_WRITE then
				sinceWrite = 0
				for _, player in Players:GetPlayers() do
					task.spawn(writePlayer, player)
				end
			end
			if os.time() - lastRead >= RetentionConfig.BOARD_REFRESH then
				readBoards()
			end
		end
	end)
end

return LeaderboardService
