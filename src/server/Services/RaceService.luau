--!strict
-- Grand Prix de la ville (étape 5), côté serveur : course automatique.
-- Toutes les RaceConfig.INTERVAL secondes (heure du serveur) :
--   1) annonce ANNOUNCE secondes avant ;
--   2) au départ, la meilleure voiture de chaque joueur présent est choisie (la plus rapide qu'il possède),
--      des pilotes de la ville complètent la grille jusqu'à MIN_CARS, la position sur la grille est tirée
--      au sort ; le serveur tire la vitesse de chaque voiture à chaque tour (Shared/Race), ce qui fixe
--      le classement ; tous les clients reçoivent la course et la rejouent ;
--   3) à l'arrivée du dernier, les récompenses sont versées (Race.reward : place et revenu du joueur) et le podium est
--      envoyé à tous.
-- Le client n'envoie rien : il n'y a rien à tricher.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Race = require(Shared.Race)
local RaceConfig = require(Shared.Config.RaceConfig)
local CarConfig = require(Shared.Config.CarConfig)
local CarSpeed = require(Shared.CarSpeed)
local CarStats = require(Shared.CarStats)
local RarityConfig = require(Shared.Config.RarityConfig)
local RetentionConfig = require(Shared.Config.RetentionConfig)

local TownData = require(script.Parent.TownData)
local PlayerDataService = require(script.Parent.PlayerDataService)

local RaceService = {}

local circuit = TownData.circuit
local path = Race.path(circuit.points)
local random = Random.new()
local incomeOf: (PlayerDataService.Profile) -> number = function()
	return 0
end

-- Cases de la grille : distance derrière la ligne et décalage latéral (voie) de chacune.
local GRID: { { s0: number, lane: number } } = {}
do
	local start = circuit.start
	local dir = (circuit.points[2] - circuit.points[1]).Unit
	local right = Vector3.new(-dir.Z, 0, dir.X)
	for i, p in circuit.grid do
		local d = p - start
		GRID[i] = { s0 = d:Dot(dir), lane = d:Dot(right) }
	end
end
RaceService.GRID = GRID
RaceService.path = path

local running = false
RaceService.last = nil :: any

-- Meilleure voiture d'un joueur : la plus rapide (à égalité, celle qui rapporte le plus), et son multiplicateur de
-- vitesse. nil s'il n'a pas de voiture.
function RaceService.bestCar(profile: PlayerDataService.Profile): (PlayerDataService.OwnedCar?, number)
	local best: PlayerDataService.OwnedCar?, speed, rank = nil, 0, 0
	for _, owned in profile.cars do
		local s, r = CarStats.speed(owned, profile.cars), CarStats.rank(owned, profile.cars)
		if s > speed or (s == speed and r > rank) then
			best, speed, rank = owned, s, r
		end
	end
	return best, speed
end

-- Voiture d'un pilote de la ville : même rareté que la meilleure voiture en course, ou une en dessous,
-- et de la même zone ou juste en dessous, jamais au-dessus (la zone compte dans la vitesse : Shared.CarSpeed).
local function botCar(topRank: number, topZone: number): string
	local options = {}
	for _, car in CarConfig.list do
		local rank = RarityConfig.byId[car.rarity].index
		if car.zone > 0 and rank <= topRank and rank >= topRank - 1 and car.zone <= topZone and car.zone >= topZone - RaceConfig.BOT_ZONE_SPREAD then
			table.insert(options, car.id)
		end
	end
	if #options == 0 then
		return CarConfig.list[1].id
	end
	return options[random:NextInteger(1, #options)]
end

-- Lance un Grand Prix dont les feux s'allument à `lightsAt` (heure du serveur) : apparition du panneau,
-- 5 rouges, attente aléatoire, vert (greenAt). Les voitures ne bougent qu'à partir de greenAt, pour tous
-- les clients (ils rejouent la course sur l'heure du serveur). Renvoie false s'il n'y a aucun joueur
-- avec une voiture.
function RaceService.start(lightsAt: number): boolean
	if running then
		return false
	end
	local hold = random:NextNumber(RaceConfig.HOLD_MIN, RaceConfig.HOLD_MAX)
	local greenAt = lightsAt + RaceConfig.LIGHTS_APPEAR + (RaceConfig.LIGHTS - 1) * RaceConfig.LIGHT_STEP + hold
	local entries: { Race.Entry } = {}
	local mults: { [string]: number } = {} -- multiplicateur de vitesse de chaque voiture (id d'entrée)
	local topRank, topZone = 1, 1
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.get(player)
		if not profile or #entries >= RaceConfig.MAX_CARS then
			continue
		end
		local owned, speed = RaceService.bestCar(profile)
		if owned then
			local id = "u" .. player.UserId
			mults[id] = speed
			table.insert(entries, { id = id, userId = player.UserId, name = player.DisplayName, carId = owned.carId, look = CarStats.look(owned), slot = 0, s0 = 0, delay = 0, speeds = {} })
			topRank = math.max(topRank, RarityConfig.byId[CarConfig.byId[owned.carId].rarity].index)
			topZone = math.max(topZone, CarStats.zone(owned, profile.cars))
		end
	end
	if #entries == 0 then
		return false
	end
	local names = table.clone(RaceConfig.BOT_NAMES)
	while #entries < RaceConfig.MIN_CARS and #names > 0 do
		local name = table.remove(names, random:NextInteger(1, #names)) :: string
		local id, carId = "bot" .. #entries, botCar(topRank, topZone)
		mults[id] = CarSpeed.mult(carId)
		table.insert(entries, { id = id, name = name, carId = carId, slot = 0, s0 = 0, delay = 0, speeds = {} })
	end
	-- grille tirée au sort
	local slots = {}
	for i = 1, #entries do
		slots[i] = i
	end
	for i = #slots, 2, -1 do
		local j = random:NextInteger(1, i)
		slots[i], slots[j] = slots[j], slots[i]
	end
	local finishes: { [string]: number } = {}
	for i, e in entries do
		e.slot = slots[i]
		e.s0 = GRID[e.slot].s0
		e.delay = (e.slot - 1) * RaceConfig.START_STAGGER
		e.speeds = Race.draw(random, mults[e.id])
		finishes[e.id] = Race.finishTime(Race.timeline(e, path.length))
	end
	local ranking = table.clone(entries)
	table.sort(ranking, function(a, b)
		return finishes[a.id] < finishes[b.id]
	end)
	local lastFinish = 0
	for _, t in finishes do
		lastFinish = math.max(lastFinish, t)
	end

	running = true
	local race = {
		lightsAt = lightsAt,
		appear = RaceConfig.LIGHTS_APPEAR,
		lightStep = RaceConfig.LIGHT_STEP,
		lightCount = RaceConfig.LIGHTS,
		greenAt = greenAt,
		laps = RaceConfig.LAPS,
		entries = entries,
		lanes = {} :: { number },
		finishes = finishes,
		duration = lastFinish,
	}
	for i, g in GRID do
		race.lanes[i] = g.lane
	end
	RaceService.last = { race = race, ranking = ranking }
	Remotes.Race:FireAllClients({ phase = "start", race = race, points = circuit.points })

	task.delay(math.max(0, greenAt - Workspace:GetServerTimeNow()) + lastFinish + 1, function()
		local results = {}
		for place, e in ranking do
			local row = { place = place, name = e.name, carId = e.carId, id = e.id, time = finishes[e.id], money = 0, tokens = 0 }
			local player = e.userId and Players:GetPlayerByUserId(e.userId)
			local profile = player and PlayerDataService.get(player)
			if player and profile then
				local money, tokens = Race.reward(place, incomeOf(profile))
				profile.money += money
				profile.tokens += tokens
				profile.stats.earned += money
				profile.gp.races += 1
				if place <= 3 then
					profile.gp.podiums += 1
					profile.gp.points += RetentionConfig.PODIUM_POINTS[place]
					PlayerDataService.track(player, "podium", 1)
				end
				if place == 1 then
					profile.gp.wins += 1
				end
				PlayerDataService.track(player, "race", 1)
				PlayerDataService.track(player, "earn", money)
				player:SetAttribute("Money", profile.money)
				PlayerDataService.changed(player)
				row.money, row.tokens = money, tokens
			end
			table.insert(results, row)
		end
		RaceService.last.results = results
		Remotes.Race:FireAllClients({ phase = "results", results = results })
		task.wait(RaceConfig.RESULTS_TIME)
		Remotes.Race:FireAllClients({ phase = "clear" })
		running = false
	end)
	return true
end

function RaceService.isRunning(): boolean
	return running
end

function RaceService.init(income: (PlayerDataService.Profile) -> number)
	incomeOf = income
	-- Planning : un Grand Prix à chaque multiple de INTERVAL (heure du serveur).
	task.spawn(function()
		while true do
			local now = Workspace:GetServerTimeNow()
			local startAt = (math.floor(now / RaceConfig.INTERVAL) + 1) * RaceConfig.INTERVAL
			local announceAt = startAt - RaceConfig.ANNOUNCE
			if now < announceAt then
				task.wait(announceAt - now)
				Remotes.Race:FireAllClients({ phase = "announce", startAt = startAt })
			end
			task.wait(math.max(0, startAt - Workspace:GetServerTimeNow()))
			RaceService.start(startAt)
			task.wait(1)
		end
	end)
	-- un joueur qui arrive pendant une course la voit aussi
	Players.PlayerAdded:Connect(function(player)
		local last = RaceService.last
		if running and last then
			task.delay(3, function()
				if player.Parent then
					Remotes.Race:FireClient(player, { phase = "start", race = last.race, points = circuit.points })
				end
			end)
		end
	end)
end

return RaceService
