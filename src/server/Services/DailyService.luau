--!strict
-- Connexion et quêtes du jour (étapes 6.3 et 6.4). Tout est décidé ici, sur l'horloge du serveur (UTC) :
-- le client ne fait que demander « claim ». Jour = os.time() // 86400.
--   Connexion : une récompense par jour, cycle de 7 jours (jour 7 = coffre), série remise à 1 si un jour
--               est raté, bonus aux séries de 14 et 30 jours.
--   Quêtes    : 3 par jour, tirées avec une graine (UserId, jour) : le même tirage toute la journée, même
--               après une reconnexion. Progrès venant de PlayerDataService.track.
-- Remote Daily (client -> serveur) : "login" | "quest", id | "bonus".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local RetentionConfig = require(Shared.Config.RetentionConfig)
local Format = require(Shared.Format)

local PlayerDataService = require(script.Parent.PlayerDataService)

local DailyService = {}

local incomeOf: (any) -> number = function()
	return 0
end
local offset = 0 -- décalage de l'horloge pour les tests en Studio (secondes)

local function now(): number
	return os.time() + offset
end

function DailyService.today(): number
	return now() // RetentionConfig.DAY_SECONDS
end

-- Heure (os.time) où commence un jour ; tient compte du décalage de test
function DailyService.startOf(day: number): number
	return day * RetentionConfig.DAY_SECONDS - offset
end

local function moneyFor(rule: { seconds: number, min: number }, profile: any): number
	return math.floor(math.max(rule.min, rule.seconds * incomeOf(profile)))
end

local defs: { [string]: any } = {}
for _, def in RetentionConfig.QUESTS do
	defs[def.id] = def
end

-- Prépare les quêtes du jour si elles datent d'un autre jour, ou si une mise à jour du jeu en a retiré une.
local function ensureQuests(player: Player, profile: PlayerDataService.Profile)
	local today = DailyService.today()
	local known = true
	for _, q in profile.quests.list do
		known = known and defs[q.id] ~= nil
	end
	if profile.quests.day == today and known then
		return
	end
	local rng = Random.new(player.UserId * 7919 + today)
	local pool = table.clone(RetentionConfig.QUESTS)
	local list = {}
	for _ = 1, math.min(RetentionConfig.QUESTS_PER_DAY, #pool) do
		local def = table.remove(pool, rng:NextInteger(1, #pool)) :: any
		local goal = def.goals[rng:NextInteger(1, #def.goals)]
		if def.earnGoal then
			goal = math.max(def.min, math.floor(goal * incomeOf(profile)))
		end
		table.insert(list, { id = def.id, stat = def.stat, goal = goal, progress = 0, claimed = false })
	end
	profile.quests = { day = today, list = list, bonus = false }
end

-- Ce que le client affiche (envoyé avec l'état du joueur).
function DailyService.snapshot(player: Player, profile: PlayerDataService.Profile): any
	ensureQuests(player, profile)
	local today = DailyService.today()
	local d = profile.daily
	local streak = if d.day == today then d.streak elseif d.day == today - 1 then d.streak + 1 else 1
	local days = {}
	local cycleStart = ((streak - 1) // 7) * 7
	for i, rule in RetentionConfig.LOGIN do
		table.insert(days, { day = cycleStart + i, money = moneyFor(rule, profile), tokens = rule.tokens, special = rule.special == true })
	end
	local quests = {}
	local allClaimed = #profile.quests.list > 0
	for _, q in profile.quests.list do
		local def = defs[q.id]
		table.insert(quests, {
			id = q.id,
			text = string.format(def.text, if def.earnGoal then Format.money(q.goal) else q.goal),
			goal = q.goal,
			progress = q.progress,
			claimed = q.claimed,
			money = moneyFor(def, profile),
			tokens = def.tokens,
		})
		allClaimed = allClaimed and q.claimed
	end
	local bonus = RetentionConfig.ALL_QUESTS_BONUS
	return {
		canClaim = d.day < today,
		streak = streak, -- série si la récompense du jour est prise (ou qu'elle est prise)
		best = d.best,
		days = days,
		quests = quests,
		bonus = { ready = allClaimed and not profile.quests.bonus, claimed = profile.quests.bonus, money = moneyFor(bonus, profile), tokens = bonus.tokens },
		resetAt = DailyService.startOf(today + 1), -- heure (os.time) de la prochaine remise à zéro
	}
end

local function pay(player: Player, profile: PlayerDataService.Profile, money: number, tokens: number)
	profile.tokens += tokens
	PlayerDataService.addMoney(player, money) -- appelle changed
end

local function fmt(money: number, tokens: number): string
	local s = "+" .. Format.money(money)
	if tokens > 0 then
		s ..= string.format(" et %d jeton%s", tokens, if tokens > 1 then "s" else "")
	end
	return s
end

function DailyService.claimLogin(player: Player): boolean
	local profile = PlayerDataService.get(player)
	if not profile then
		return false
	end
	local today = DailyService.today()
	local d = profile.daily
	if d.day >= today then
		return false
	end
	local streak = if d.day == today - 1 then d.streak + 1 else 1
	local rule = RetentionConfig.LOGIN[(streak - 1) % #RetentionConfig.LOGIN + 1]
	local money, tokens = moneyFor(rule, profile), rule.tokens
	local extra = RetentionConfig.STREAK_BONUS[streak]
	if extra then
		tokens += extra.tokens
	end
	profile.daily = { day = today, streak = streak, best = math.max(d.best, streak) }
	pay(player, profile, money, tokens)
	PlayerDataService.track(player, "login", 1)
	Remotes.Notify:FireClient(player, string.format("Jour %d de connexion : %s", streak, fmt(money, tokens)), Color3.fromRGB(255, 205, 60))
	return true
end

function DailyService.claimQuest(player: Player, id: any): boolean
	local profile = PlayerDataService.get(player)
	if not profile or type(id) ~= "string" then
		return false
	end
	ensureQuests(player, profile)
	for _, q in profile.quests.list do
		if q.id == id and not q.claimed and q.progress >= q.goal then
			q.claimed = true
			local def = defs[q.id]
			local money = moneyFor(def, profile)
			pay(player, profile, money, def.tokens)
			PlayerDataService.track(player, "quest", 1)
			Remotes.Notify:FireClient(player, "Quête réussie : " .. fmt(money, def.tokens), Color3.fromRGB(120, 255, 160))
			return true
		end
	end
	return false
end

function DailyService.claimBonus(player: Player): boolean
	local profile = PlayerDataService.get(player)
	if not profile then
		return false
	end
	ensureQuests(player, profile)
	if profile.quests.bonus or #profile.quests.list == 0 then
		return false
	end
	for _, q in profile.quests.list do
		if not q.claimed then
			return false
		end
	end
	profile.quests.bonus = true
	local rule = RetentionConfig.ALL_QUESTS_BONUS
	local money = moneyFor(rule, profile)
	pay(player, profile, money, rule.tokens)
	Remotes.Notify:FireClient(player, "Toutes les quêtes du jour : " .. fmt(money, rule.tokens), Color3.fromRGB(255, 205, 60))
	return true
end

function DailyService.init(income: (any) -> number)
	incomeOf = income
	PlayerDataService.Tracked:Connect(function(player: Player, stat: string, amount: number)
		local profile = PlayerDataService.get(player)
		if not profile or type(amount) ~= "number" or amount <= 0 then
			return
		end
		ensureQuests(player, profile)
		local moved = false
		for _, q in profile.quests.list do
			if q.stat == stat and not q.claimed and q.progress < q.goal then
				q.progress = math.min(q.goal, q.progress + amount)
				-- le revenu passif tombe chaque seconde : on ne renvoie l'état qu'à la fin de la quête
				moved = moved or stat ~= "earn" or q.progress >= q.goal
			end
		end
		if moved then
			PlayerDataService.changed(player)
		end
	end)
	local last: { [Player]: number } = {}
	Remotes.Daily.OnServerEvent:Connect(function(player: Player, action: any, id: any)
		local t = os.clock()
		if t - (last[player] or 0) < 0.4 then
			return
		end
		last[player] = t
		if action == "login" then
			DailyService.claimLogin(player)
		elseif action == "quest" then
			DailyService.claimQuest(player, id)
		elseif action == "bonus" then
			DailyService.claimBonus(player)
		end
	end)
end

-- Studio : avancer l'horloge des récompenses (tests de série et de remise à zéro)
function DailyService._shift(seconds: number)
	offset += seconds
end

return DailyService
