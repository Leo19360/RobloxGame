--!strict
-- Panneau admin, côté serveur : qui est admin, et toutes les commandes (joueurs, voitures, serveur).
-- Le client ne fait qu'afficher ; chaque appel est vérifié ici (admin, débit, types, bornes) puis noté
-- dans le journal du serveur. Remote : ReplicatedStorage.Remotes.AdminCall (RemoteFunction),
-- AdminCall:InvokeServer(action, args) -> { ok, msg, data }.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local AdminConfig = require(Shared.Config.AdminConfig)
local CarConfig = require(Shared.Config.CarConfig)
local HookConfig = require(Shared.Config.HookConfig)
local RebirthConfig = require(Shared.Config.RebirthConfig)
local RaceConfig = require(Shared.Config.RaceConfig)
local CarFactory = require(Shared.CarFactory)
local ZoneConfig = require(Shared.Config.ZoneConfig)
local WorldLayout = require(Shared.WorldLayout)

local PlayerDataService = require(script.Parent.PlayerDataService)
local BaseService = require(script.Parent.BaseService)
local GarageService = require(script.Parent.GarageService)
local BaseUpgradeService = require(script.Parent.BaseUpgradeService)
local GachaService = require(script.Parent.GachaService)
local TrainingService = require(script.Parent.TrainingService)
local RebirthService = require(script.Parent.RebirthService)
local RaceService = require(script.Parent.RaceService)
local DailyService = require(script.Parent.DailyService)

local AdminService = {}

local GOLD = Color3.fromRGB(255, 200, 60)
local admins: { [Player]: boolean } = {}
local calls: { [Player]: { at: number, n: number } } = {}
local lastAnnounce: { [Player]: number } = {}
local log: { { t: number, who: string, text: string } } = {}
local startedAt = os.time()

------------------------------------------------------------------ droits
local function computeAdmin(player: Player): boolean
	if RunService:IsStudio() and AdminConfig.STUDIO_ALL_ADMINS then
		return true
	end
	if table.find(AdminConfig.USER_IDS, player.UserId) then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(function()
		return player:GetRankInGroup(game.CreatorId)
	end)
	return ok and (rank :: number) >= AdminConfig.GROUP_MIN_RANK
end

function AdminService.isAdmin(player: Player): boolean
	return admins[player] == true
end

local function record(admin: Player, text: string)
	table.insert(log, { t = os.time(), who = admin.Name, text = text })
	while #log > AdminConfig.LOG_SIZE do
		table.remove(log, 1)
	end
	print(string.format("[Admin] %s : %s", admin.Name, text))
end

------------------------------------------------------------------ aides
local function num(v: any, lo: number, hi: number): number?
	if type(v) ~= "number" or v ~= v then
		return nil
	end
	return math.clamp(v, lo, hi)
end

local SUFFIX = { "", "K", "M", "B", "T", "Qa" }
local function shortNum(n: number): string
	local a, i = math.abs(n), 1
	while a >= 1000 and i < #SUFFIX do
		a /= 1000
		i += 1
	end
	local txt = if i == 1 then tostring(math.floor(a)) else (string.gsub(string.format("%.1f", a), "%.0$", "")) .. SUFFIX[i]
	return (if n < 0 then "-" else "") .. txt
end

local function targetOf(args: any): Player?
	local id = type(args) == "table" and args.target
	if type(id) ~= "number" then
		return nil
	end
	return Players:GetPlayerByUserId(id)
end

local function refresh(player: Player, profile: any)
	player:SetAttribute("Money", profile.money)
	player:SetAttribute("CarCount", #profile.cars)
	TrainingService.onLoaded(player, profile)
	RebirthService.onLoaded(player, profile)
	PlayerDataService.changed(player)
	BaseUpgradeService.apply(player) -- circuit du bon niveau (remise à zéro), puis les voitures
	GachaService.showCrew(player)
end

local function rarityRank(id: string): number
	local car = CarConfig.byId[id]
	local order = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7, Divine = 8 }
	return car and order[car.rarity] or 0
end

local function playerRow(p: Player): any
	local profile = PlayerDataService.get(p) :: any
	return {
		userId = p.UserId,
		name = p.Name,
		display = p.DisplayName,
		admin = admins[p] == true,
		loaded = profile ~= nil,
		money = profile and profile.money or 0,
		force = profile and profile.force or 0,
		tokens = profile and profile.tokens or 0,
		trainLevel = profile and profile.trainLevel or 0,
		baseLevel = profile and profile.baseLevel or 0,
		rebirths = profile and profile.rebirths or 0,
		cars = profile and #profile.cars or 0,
		hook = profile and profile.hook or "",
		saving = PlayerDataService.isSaving(p),
		income = profile and BaseService.incomeOf(profile) or 0,
	}
end

-- Boosts du serveur : attribut du Workspace (multiplicateur) + attribut « …Ends » (heure de fin, os.time).
-- luck : chance du crochet (HookService), money : revenus des bases (BaseService), force : gains de Force
-- (TrainingService). Les clients affichent les boosts actifs (ServerBoostHud).
local BOOSTS: { [string]: { attr: string, label: string } } = {
	luck = { attr = "ServerLuck", label = "Chance" },
	money = { attr = "ServerMoneyBoost", label = "Argent" },
	force = { attr = "ServerForceBoost", label = "Force" },
}
local boostTicket: { [string]: number } = { luck = 0, money = 0, force = 0 }

local function setBoost(kind: string, mult: number, minutes: number)
	local b = BOOSTS[kind]
	boostTicket[kind] += 1
	local ticket = boostTicket[kind]
	if mult <= 1 then
		workspace:SetAttribute(b.attr, nil)
		workspace:SetAttribute(b.attr .. "Ends", nil)
		return
	end
	workspace:SetAttribute(b.attr, mult)
	workspace:SetAttribute(b.attr .. "Ends", os.time() + math.floor(minutes * 60))
	task.delay(minutes * 60, function()
		if ticket == boostTicket[kind] then
			workspace:SetAttribute(b.attr, nil)
			workspace:SetAttribute(b.attr .. "Ends", nil)
			for _, p in Players:GetPlayers() do
				Remotes.Notify:FireClient(p, "Le boost " .. b.label .. " est terminé", GOLD)
			end
		end
	end)
end

local function boostsState(): any
	local out = {}
	for kind, b in BOOSTS do
		out[kind] = { mult = workspace:GetAttribute(b.attr) or 1, ends = workspace:GetAttribute(b.attr .. "Ends") }
	end
	return out
end

-- Cibles d'une commande : un joueur (args.target = UserId) ou tout le serveur (args.all = true)
local function targetsOf(args: any): { Player }
	if type(args) == "table" and args.all == true then
		return Players:GetPlayers()
	end
	local t = targetOf(args)
	return if t then { t } else {}
end

local function whoText(args: any, list: { Player }): string
	if type(args) == "table" and args.all == true then
		return "tout le serveur"
	end
	return if list[1] then list[1].Name else "?"
end

------------------------------------------------------------------ commandes
local actions: { [string]: (admin: Player, args: any) -> (boolean, string, any?) } = {}

-- Vue d'ensemble (rafraîchie par le panneau ouvert)
actions.snapshot = function(_admin, _args)
	local rows = {}
	for _, p in Players:GetPlayers() do
		table.insert(rows, playerRow(p))
	end
	table.sort(rows, function(a, b)
		return a.name:lower() < b.name:lower()
	end)
	local recent = {}
	for i = #log, math.max(1, #log - 59), -1 do
		table.insert(recent, log[i])
	end
	return true, "", {
		players = rows,
		log = recent,
		server = {
			players = #Players:GetPlayers(),
			maxPlayers = Players.MaxPlayers,
			uptime = os.time() - startedAt,
			fps = math.floor(workspace:GetRealPhysicsFPS()),
			memory = math.floor(Stats:GetTotalMemoryUsageMb()),
			boosts = boostsState(),
			now = os.time(),
			raceRunning = RaceService.isRunning(),
			placeVersion = game.PlaceVersion,
			jobId = string.sub(game.JobId, 1, 8),
			studio = RunService:IsStudio(),
			cars = CarConfig.count,
		},
	}
end

-- Détail d'un joueur : voitures et crochets
actions.player = function(_admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	if not target or not profile then
		return false, "Joueur introuvable ou pas encore chargé"
	end
	local cars = {}
	for _, c in profile.cars do
		local car = CarConfig.byId[c.carId]
		table.insert(cars, { uid = c.uid, carId = c.carId, name = car and car.name or c.carId, rarity = car and car.rarity or "?" })
	end
	table.sort(cars, function(a, b)
		local ra, rb = rarityRank(a.carId), rarityRank(b.carId)
		if ra ~= rb then
			return ra > rb
		end
		return a.uid < b.uid
	end)
	-- index : seulement les voitures de la collection (zone > 0), comme l'onglet INDEX du jeu
	local found, total = 0, 0
	for _, car in CarConfig.list do
		if car.zone > 0 then
			total += 1
			if profile.index[car.id] then
				found += 1
			end
		end
	end
	local hooks = {}
	for _, h in HookConfig.list do
		table.insert(hooks, { id = h.id, name = h.name, owned = profile.hooks[h.id] == true, equipped = profile.hook == h.id })
	end
	return true, "", { row = playerRow(target), cars = cars, hooks = hooks, indexFound = found, indexTotal = total, stats = profile.stats, gp = profile.gp, daily = profile.daily }
end

-- Argent / Force / jetons : ajouter (valeur négative pour retirer) ou fixer
local function statAction(field: string, maxValue: number, label: string)
	return function(admin: Player, args: any): (boolean, string, any?)
		local list = targetsOf(args)
		local value = num(args and args.value, -maxValue, maxValue)
		if #list == 0 or not value then
			return false, "Valeurs invalides"
		end
		value = math.floor(value)
		local n = 0
		local last = 0
		for _, target in list do
			local profile = PlayerDataService.get(target) :: any
			if profile then
				if args.mode == "set" then
					profile[field] = math.clamp(value, 0, maxValue)
				else
					profile[field] = math.clamp(profile[field] + value, 0, maxValue)
				end
				last = profile[field]
				refresh(target, profile)
				n += 1
				if target ~= admin and args.mode ~= "set" and value > 0 then
					Remotes.Notify:FireClient(target, string.format("Un admin t'a donné %s %s", shortNum(value), label), GOLD)
				end
			end
		end
		if n == 0 then
			return false, "Joueur pas encore chargé"
		end
		local who = whoText(args, list)
		record(admin, string.format("%s de %s : %s %d", label, who, if args.mode == "set" then "fixé à" else "ajout", value))
		return true, if n == 1 and not args.all then string.format("%s de %s : %s", label, who, shortNum(last)) else string.format("%s : %s pour %d joueurs", label, shortNum(value), n)
	end
end
actions.money = statAction("money", AdminConfig.MAX_MONEY, "Argent")
actions.force = statAction("force", AdminConfig.MAX_FORCE, "Force")
actions.tokens = statAction("tokens", AdminConfig.MAX_TOKENS, "Jetons")

actions.trainLevel = function(admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	local value = num(args and args.value, 1, AdminConfig.MAX_TRAIN_LEVEL)
	if not target or not profile or not value then
		return false, "Valeurs invalides"
	end
	profile.trainLevel = math.floor(value)
	refresh(target, profile)
	record(admin, string.format("palier de tir de %s : %d", target.Name, profile.trainLevel))
	return true, "Palier de tir : " .. profile.trainLevel
end

actions.baseLevel = function(admin, args)
	local target = targetOf(args)
	local value = num(args and args.value, 1, 100)
	local level = target and value and BaseUpgradeService.setLevel(target, value)
	if not target or not level then
		return false, "Valeurs invalides"
	end
	record(admin, string.format("base de %s : niveau %d", target.Name, level))
	return true, "Niveau de la base : " .. level
end

actions.rebirths = function(admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	local value = num(args and args.value, 0, RebirthConfig.MAX)
	if not target or not profile or not value then
		return false, "Valeurs invalides"
	end
	profile.rebirths = math.floor(value)
	refresh(target, profile)
	record(admin, string.format("renaissances de %s : %d", target.Name, profile.rebirths))
	return true, "Renaissances : " .. profile.rebirths
end

actions.giveCar = function(admin, args)
	local list = targetsOf(args)
	local carId = args and args.carId
	local count = num(args and args.count or 1, 1, AdminConfig.MAX_CARS_GRANT)
	if #list == 0 or type(carId) ~= "string" or not CarConfig.byId[carId] or not count then
		return false, "Voiture ou joueur invalide"
	end
	local name = CarConfig.byId[carId].name
	local n = 0
	for _, target in list do
		local profile = PlayerDataService.get(target) :: any
		if profile then
			for _ = 1, math.floor(count) do
				profile.serial += 1
				GarageService.add(profile, profile.serial, carId)
				profile.index[carId] = (profile.index[carId] or 0) + 1
			end
			refresh(target, profile)
			Remotes.Notify:FireClient(target, "Un admin t'a donné : " .. name, GOLD)
			n += 1
		end
	end
	if n == 0 then
		return false, "Joueur pas encore chargé"
	end
	record(admin, string.format("donne %d × %s à %s", math.floor(count), name, whoText(args, list)))
	return true, string.format("%s donnée à %s", name, if n == 1 then whoText(args, list) else n .. " joueurs")
end

-- Une voiture de chaque modèle de la collection (zones 1 à 8)
actions.giveCollection = function(admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	if not target or not profile then
		return false, "Joueur introuvable"
	end
	local n = 0
	for _, car in CarConfig.list do
		if car.zone > 0 then
			profile.serial += 1
			GarageService.add(profile, profile.serial, car.id)
			profile.index[car.id] = (profile.index[car.id] or 0) + 1
			n += 1
		end
	end
	refresh(target, profile)
	record(admin, string.format("donne toute la collection (%d voitures) à %s", n, target.Name))
	return true, n .. " voitures données"
end

actions.removeCar = function(admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	local uid = args and args.uid
	if not target or not profile or type(uid) ~= "number" then
		return false, "Valeurs invalides"
	end
	for i, c in profile.cars do
		if c.uid == uid then
			table.remove(profile.cars, i)
			refresh(target, profile)
			local car = CarConfig.byId[c.carId]
			record(admin, string.format("retire %s (#%d) à %s", car and car.name or c.carId, uid, target.Name))
			return true, "Voiture retirée"
		end
	end
	return false, "Cette voiture n'existe plus"
end

actions.clearCars = function(admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	if not target or not profile then
		return false, "Joueur introuvable"
	end
	local n = #profile.cars
	table.clear(profile.cars)
	refresh(target, profile)
	record(admin, string.format("vide le garage de %s (%d voitures)", target.Name, n))
	return true, n .. " voitures retirées"
end

actions.completeIndex = function(admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	if not target or not profile then
		return false, "Joueur introuvable"
	end
	for _, car in CarConfig.list do
		if car.zone > 0 then
			profile.index[car.id] = math.max(profile.index[car.id] or 0, 1)
		end
	end
	refresh(target, profile)
	record(admin, "complète l'index de " .. target.Name)
	return true, "Index complet"
end

actions.giveHook = function(admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	local hookId = args and args.hookId
	if not target or not profile or type(hookId) ~= "string" then
		return false, "Valeurs invalides"
	end
	if hookId == "all" then
		for _, h in HookConfig.list do
			profile.hooks[h.id] = true
		end
		profile.hook = HookConfig.list[#HookConfig.list].id
	elseif HookConfig.byId[hookId] then
		profile.hooks[hookId] = true
		if args.equip then
			profile.hook = hookId
		end
	else
		return false, "Crochet inconnu"
	end
	refresh(target, profile)
	record(admin, string.format("crochet %s pour %s", hookId, target.Name))
	return true, "Crochet donné"
end

actions.resetDaily = function(admin, args)
	local target = targetOf(args)
	local profile = target and PlayerDataService.get(target) :: any
	if not target or not profile then
		return false, "Joueur introuvable"
	end
	profile.daily.day = 0
	profile.quests = { day = 0, list = {}, bonus = false }
	refresh(target, profile)
	record(admin, "remet à zéro la récompense du jour et les quêtes de " .. target.Name)
	return true, "Récompense du jour et quêtes remises à zéro"
end

actions.resetData = function(admin, args)
	local target = targetOf(args)
	if not target or args.confirm ~= target.Name then
		return false, "Confirmation manquante"
	end
	local profile = PlayerDataService.reset(target)
	if not profile then
		return false, "Joueur pas encore chargé"
	end
	refresh(target, profile)
	record(admin, "REMET À ZÉRO toutes les données de " .. target.Name)
	Remotes.Notify:FireClient(target, "Un admin a remis ta partie à zéro", Color3.fromRGB(255, 90, 80))
	return true, "Données de " .. target.Name .. " remises à zéro"
end

------------------------------------------------------------------ modération et déplacements
local function rootOf(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

actions.goto = function(admin, args)
	local target = targetOf(args)
	local a, b = rootOf(admin), target and rootOf(target)
	if not a or not b then
		return false, "Personnage introuvable"
	end
	(admin.Character :: Model):PivotTo(b.CFrame * CFrame.new(0, 0, 5))
	record(admin, "se téléporte vers " .. (target :: Player).Name)
	return true, "Téléporté"
end

actions.bring = function(admin, args)
	local target = targetOf(args)
	local a, b = rootOf(admin), target and rootOf(target)
	if not a or not b then
		return false, "Personnage introuvable"
	end
	((target :: Player).Character :: Model):PivotTo(a.CFrame * CFrame.new(0, 0, -5))
	record(admin, "amène " .. (target :: Player).Name)
	return true, "Joueur amené"
end

actions.respawn = function(admin, args)
	local target = targetOf(args)
	if not target then
		return false, "Joueur introuvable"
	end
	target:LoadCharacter()
	record(admin, "fait réapparaître " .. target.Name)
	return true, "Réapparition"
end

local function reasonOf(args: any): string
	local r = type(args) == "table" and type(args.reason) == "string" and args.reason or ""
	r = string.sub(r, 1, 200)
	return if r == "" then "Expulsé par un admin" else r
end

actions.kick = function(admin, args)
	local target = targetOf(args)
	if not target then
		return false, "Joueur introuvable"
	end
	if target == admin then
		return false, "Tu ne peux pas t'expulser toi-même"
	end
	local reason = reasonOf(args)
	record(admin, string.format("expulse %s (%s)", target.Name, reason))
	target:Kick(reason)
	return true, "Joueur expulsé"
end

actions.ban = function(admin, args)
	local userId = type(args) == "table" and args.userId
	local hours = num(args and args.hours, 0, 24 * 365)
	if type(userId) ~= "number" or not hours then
		return false, "Valeurs invalides"
	end
	if userId == admin.UserId then
		return false, "Tu ne peux pas te bannir toi-même"
	end
	local reason = reasonOf(args)
	local ok, err = pcall(function()
		Players:BanAsync({
			UserIds = { userId },
			ApplyToUniverse = true,
			Duration = if hours == 0 then -1 else math.floor(hours * 3600),
			DisplayReason = reason,
			PrivateReason = "Panneau admin : " .. admin.Name,
			ExcludeAltAccounts = false,
		})
	end)
	if not ok then
		-- pas de Ban API (Studio non publié...) : on expulse au moins le joueur présent
		local p = Players:GetPlayerByUserId(userId)
		if p then
			p:Kick(reason)
		end
		record(admin, string.format("bannissement de %d impossible (%s), joueur expulsé", userId, tostring(err)))
		return false, "Bannissement refusé par Roblox : " .. tostring(err)
	end
	record(admin, string.format("bannit %d pour %s (%s)", userId, hours == 0 and "toujours" or (hours .. " h"), reason))
	return true, "Joueur banni"
end

actions.unban = function(admin, args)
	local userId = type(args) == "table" and args.userId
	if type(userId) ~= "number" then
		return false, "UserId invalide"
	end
	local ok, err = pcall(function()
		Players:UnbanAsync({ UserIds = { userId }, ApplyToUniverse = true })
	end)
	if not ok then
		return false, "Débannissement refusé par Roblox : " .. tostring(err)
	end
	record(admin, "débannit " .. userId)
	return true, "Joueur débanni"
end

-- Réglages de son propre personnage
actions.self = function(admin, args)
	local character = admin.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false, "Personnage introuvable"
	end
	local speed = num(args and args.walkSpeed, 0, AdminConfig.MAX_WALKSPEED)
	local jump = num(args and args.jump, 0, AdminConfig.MAX_JUMP)
	if speed then
		humanoid.WalkSpeed = speed
	end
	if jump then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = jump
	end
	return true, string.format("Vitesse %d, saut %d", humanoid.WalkSpeed, humanoid.JumpPower)
end

------------------------------------------------------------------ serveur
actions.announce = function(admin, args)
	local text = type(args) == "table" and args.text
	if type(text) ~= "string" then
		return false, "Message vide"
	end
	text = string.sub(text, 1, AdminConfig.ANNOUNCE_MAX_LEN)
	if string.match(text, "^%s*$") then
		return false, "Message vide"
	end
	local now = os.clock()
	if now - (lastAnnounce[admin] or -math.huge) < AdminConfig.ANNOUNCE_COOLDOWN then
		return false, "Attends quelques secondes entre deux annonces"
	end
	lastAnnounce[admin] = now
	local ok, filtered = pcall(function()
		local result = TextService:FilterStringAsync(text, admin.UserId)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return false, "Filtrage du texte impossible, rien n'a été envoyé"
	end
	for _, p in Players:GetPlayers() do
		Remotes.Notify:FireClient(p, "ANNONCE : " .. filtered, GOLD)
	end
	record(admin, "annonce : " .. filtered)
	return true, "Annonce envoyée"
end

actions.boost = function(admin, args)
	local kind = type(args) == "table" and args.kind
	local b = type(kind) == "string" and BOOSTS[kind]
	local mult = num(args and args.mult, 1, 10)
	local minutes = num(args and args.minutes, 1, 240)
	if not b or not mult or not minutes then
		return false, "Valeurs invalides"
	end
	setBoost(kind, mult, minutes)
	if mult > 1 then
		for _, p in Players:GetPlayers() do
			Remotes.Notify:FireClient(p, string.format("BOOST SERVEUR : %s ×%s pendant %d min !", b.label, tostring(mult), minutes), GOLD)
		end
		record(admin, string.format("boost %s ×%s pendant %d min", b.label, tostring(mult), minutes))
		return true, "Boost " .. b.label .. " lancé"
	end
	record(admin, "arrête le boost " .. b.label)
	return true, "Boost " .. b.label .. " arrêté"
end

actions.luck = function(admin, args)
	return actions.boost(admin, { kind = "luck", mult = args and args.mult, minutes = args and args.minutes })
end

-- Téléportations de l'admin : début d'une zone, ou base d'un joueur
actions.tpZone = function(admin, args)
	local index = num(args and args.zone, 1, ZoneConfig.count)
	if not index or not rootOf(admin) then
		return false, "Zone ou personnage introuvable"
	end
	local zone = ZoneConfig.list[math.floor(index)]
	admin:SetAttribute("AdminZonePass", true) -- les murs des zones verrouillées ne le renvoient pas en arrière
	local z = WorldLayout.zOfDistance(zone.from + 30);
	(admin.Character :: Model):PivotTo(CFrame.new(0, 12, z) * CFrame.Angles(0, math.pi, 0))
	return true, "Zone " .. zone.index .. " : " .. zone.name
end

actions.tpBase = function(admin, args)
	local target = targetOf(args) or admin
	local index = target:GetAttribute("BaseIndex")
	if type(index) ~= "number" or not rootOf(admin) then
		return false, "Base introuvable"
	end
	admin:SetAttribute("AdminZonePass", nil);
	(admin.Character :: Model):PivotTo(WorldLayout.baseCFrame(index) * CFrame.new(0, 6, 0))
	return true, "Base de " .. target.Name
end

actions.tpSpawn = function(admin, _args)
	admin:SetAttribute("AdminZonePass", nil);
	admin:LoadCharacter()
	return true, "Retour au départ"
end

actions.race = function(admin, _args)
	if RaceService.isRunning() then
		return false, "Un Grand Prix est déjà en cours"
	end
	local ok = RaceService.start(workspace:GetServerTimeNow())
	if not ok then
		return false, "Impossible de lancer le Grand Prix (pas assez de voitures ?)"
	end
	record(admin, "lance un Grand Prix")
	return true, "Grand Prix lancé"
end

actions.newDay = function(admin, _args)
	DailyService._shift(86400)
	for _, p in Players:GetPlayers() do
		PlayerDataService.changed(p)
	end
	record(admin, "passe au jour suivant (récompenses et quêtes)")
	return true, "Jour suivant"
end

actions.saveAll = function(admin, _args)
	local n, ok = 0, 0
	for _, p in Players:GetPlayers() do
		n += 1
		if PlayerDataService.save(p) then
			ok += 1
		end
	end
	record(admin, string.format("sauvegarde forcée : %d/%d", ok, n))
	return true, string.format("%d sauvegarde(s) réussie(s) sur %d", ok, n)
end

actions.showcase = function(admin, args)
	local carId = type(args) == "table" and args.carId
	local root = rootOf(admin)
	if type(carId) ~= "string" or not CarConfig.byId[carId] or not root then
		return false, "Voiture ou personnage introuvable"
	end
	local model = CarFactory.build(carId, false, true)
	model.Name = "AdminShowcase"
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	-- 14 studs devant l'admin, au sol (le pivot de la voiture est au sol), l'avant tourné vers lui
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local at = root.Position + (if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis) * 14 - Vector3.new(0, 3, 0)
	model:PivotTo(CFrame.lookAt(at, Vector3.new(root.Position.X, at.Y, root.Position.Z)))
	model.Parent = workspace
	task.delay(AdminConfig.SHOWCASE_SECONDS, function()
		model:Destroy()
	end)
	return true, CarConfig.byId[carId].name .. " posée devant toi"
end

actions.shutdown = function(admin, args)
	if type(args) ~= "table" or args.confirm ~= "FERMER" then
		return false, "Confirmation manquante"
	end
	record(admin, "ferme le serveur")
	actions.saveAll(admin, nil)
	for _, p in Players:GetPlayers() do
		p:Kick("Le serveur redémarre, reviens dans un instant !")
	end
	return true, "Serveur fermé"
end

------------------------------------------------------------------ remote
function AdminService.init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	local remote = folder:FindFirstChild("AdminCall") :: RemoteFunction?
	if not remote then
		local rf = Instance.new("RemoteFunction")
		rf.Name = "AdminCall"
		rf.Parent = folder
		remote = rf
	end
	(remote :: RemoteFunction).OnServerInvoke = function(player: Player, action: any, args: any)
		if not admins[player] then
			return { ok = false, msg = "Accès refusé" }
		end
		local now = os.clock()
		local c = calls[player]
		if not c or now - c.at >= 1 then
			c = { at = now, n = 0 }
			calls[player] = c
		end
		c.n += 1
		if c.n > AdminConfig.CALLS_PER_SECOND then
			return { ok = false, msg = "Trop de commandes, attends une seconde" }
		end
		local fn = type(action) == "string" and actions[action]
		if not fn then
			return { ok = false, msg = "Commande inconnue" }
		end
		local ok, success, msg, data = pcall(fn, player, args)
		if not ok then
			warn("[Admin] erreur dans", action, success)
			return { ok = false, msg = "Erreur serveur : " .. tostring(success) }
		end
		return { ok = success, msg = msg, data = data }
	end

	local function onAdded(player: Player)
		local is = computeAdmin(player)
		admins[player] = is
		player:SetAttribute("IsAdmin", is or nil)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, p in Players:GetPlayers() do
		task.spawn(onAdded, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		admins[player] = nil
		calls[player] = nil
		lastAnnounce[player] = nil
	end)
end

AdminService._actions = actions -- tests Studio

-- Appel direct côté serveur (tests Studio) : mêmes actions, même journal.
function AdminService.call(admin: Player, action: string, args: any): (boolean, string)
	local fn = actions[action]
	if not fn then
		return false, "Commande inconnue"
	end
	local ok, success, msg = pcall(fn, admin, args)
	if not ok then
		return false, "Erreur serveur : " .. tostring(success)
	end
	return success == true, tostring(msg or "")
end
return AdminService
