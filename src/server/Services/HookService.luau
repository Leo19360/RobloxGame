--!strict
-- Lancer du crochet de la dépanneuse, contrôlé par le serveur.
--   1. Dans la zone de lancer, la jauge de puissance tourne en continu (heure du serveur).
--      Le joueur clique : le client envoie l'instant du clic, le serveur le vérifie et en déduit
--      la jauge, donc la distance (limitée par la portée du joueur) et la zone.
--   2. Le crochet vole jusqu'au point d'impact (tous les clients le voient, le lanceur le suit
--      avec la caméra), puis s'écrase : explosion de poussière.
--   3. Le serveur tire la voiture selon les chances de la zone (Shared.Odds) : suspense, puis la
--      carte de la voiture. Choix : GARDER (elle part sur la base), VENDRE, ou RELANCER avec un
--      jeton (nouveau tirage dans la même zone, chance x GameConfig.REROLL_LUCK).
--   4. Lancer automatique : le serveur relance seul tant que le joueur reste dans la zone.
--      Il fait partie de la boutique Robux (passe « auto ») dès que ce passe existe.
--      Lancer super chanceux (offerts par le VIP) : le joueur l'arme, il sert au prochain tirage, chance x PERKS.SUPER_LUCK.
--   5. Décrochage & Boost : pendant le vol, un clic décroche le crochet ; près du sommet de
--      l'arc, il file plus loin (GameConfig.BOOST). Le serveur juge le timing et le bonus.
-- Le client n'envoie jamais de résultat : seulement « j'ai cliqué à tel instant » et ses choix.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZoneConfig = require(Shared.Config.ZoneConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local GameConfig = require(Shared.Config.GameConfig)
local HookConfig = require(Shared.Config.HookConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local RobuxConfig = require(Shared.Config.RobuxConfig)
local WorldLayout = require(Shared.WorldLayout)
local Odds = require(Shared.Odds)
local CarConfig = require(Shared.Config.CarConfig)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local PerksService = require(script.Parent.PerksService)
local BaseService = require(script.Parent.BaseService)
local GarageService = require(script.Parent.GarageService)

local HookService = {}

export type Result = {
	uid: number,
	carId: string,
	name: string,
	rarity: string,
	value: number,
	income: number,
	zone: number,
	chance: number, -- probabilité de cette voiture dans la zone (chance normale)
	rerolled: boolean,
	isNew: boolean, -- première fois que le joueur attrape ce modèle (étiquette NOUVEAU !)
}

-- Vol en cours. Après un Décrochage réussi, from/to/startedAt/duration décrivent la fin du vol.
type Flight = {
	from: Vector3,
	to: Vector3,
	startedAt: number,
	duration: number,
	distance: number,
	range: number,
	released: boolean,
	boost: string?, -- qualité du décrochage (GameConfig.BOOST)
}

type State = {
	phase: string, -- idle | busy | pending
	lastLaunch: number,
	pending: Result?,
	impact: Vector3?,
	autoDecide: thread?,
	auto: boolean,
	autoSince: number, -- début du lancer auto en cours (os.clock)
	autoTicket: number, -- change à chaque bascule : annule les lancers auto programmés avant
	autoToggle: number, -- dernière bascule demandée (anti-rafale)
	token: number,
	flight: Flight?,
	gaugeLuck: number, -- multiplicateur de la jauge de chance du dernier lancer
	super: boolean, -- lancer super chanceux armé (attribut SuperArmed)
}

local states: { [Player]: State } = {}
local random = Random.new()

local function getState(player: Player): State
	local existing = states[player]
	if existing then
		return existing
	end
	local s: State = { phase = "idle", lastLaunch = 0, pending = nil, impact = nil, autoDecide = nil, auto = false, autoSince = 0, autoTicket = 0, autoToggle = 0, token = 0, flight = nil, gaugeLuck = 1, super = false }
	states[player] = s
	return s
end

local function notify(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Durée de la roulette de capture (le client s'arrête pile à la fin) : plus longue pour les grandes
-- raretés, raccourcie en relance et en lancer automatique. N'influe pas sur le tirage.
local function suspenseFor(rarityId: string, rerolled: boolean, auto: boolean?): number
	local rarity = RarityConfig.byId[rarityId]
	local t = GameConfig.SUSPENSE_TIME + (if rarity then rarity.revealTime * GameConfig.SUSPENSE_PER_RARITY else 0)
	if rerolled then
		t *= 0.8
	end
	if auto then
		t *= GameConfig.SUSPENSE_AUTO
	end
	return t
end

local launch: (player: Player, state: State, gauge: number) -> ()

-- Chance de base d'un joueur : celle du crochet équipé (HookConfig). Les autres multiplicateurs
-- (renaissance) s'ajouteront ici.
-- Vrai quand le crochet est au repos (ni vol, ni carte de voiture ouverte)
function HookService.isIdle(player: Player): boolean
	local s = states[player]
	return s == nil or s.phase == "idle"
end

-- Vrai pendant le vol du crochet (le tirage n'a pas encore eu lieu)
function HookService.isBusy(player: Player): boolean
	local s = states[player]
	return s ~= nil and s.phase == "busy"
end

-- Arrête le lancer auto (renaissance ou changement de crochet demandés pendant un lancer auto).
-- Renvoie vrai s'il était actif.
function HookService.stopAuto(player: Player): boolean
	local s = states[player]
	if not s or not s.auto then
		return false
	end
	s.auto = false
	s.autoTicket += 1
	player:SetAttribute("AutoLaunch", false)
	return true
end

function HookService.luckFor(player: Player): number
	local profile = PlayerDataService.get(player)
	-- bonus de chance du serveur lancé depuis le panneau admin (AdminService, attribut ServerLuck)
	local boost = workspace:GetAttribute("ServerLuck")
	local mult = if type(boost) == "number" and boost > 1 then boost else 1
	return HookConfig.luckOf(profile and profile.hook) * mult * (if profile then PerksService.luckMult(profile) else 1)
end

------------------------------------------------------------------ fin d'un lancer
local function setAuto(player: Player, state: State, on: boolean)
	if on and not state.auto then
		state.autoSince = os.clock()
	end
	state.auto = on
	state.autoTicket += 1
	player:SetAttribute("AutoLaunch", on)
end

-- Le lancer auto est vendu en Robux ; tant que le passe n'est pas créé sur Roblox, il reste gratuit dans le jeu publié
local function canAuto(player: Player): boolean
	return not RobuxConfig.sellable(RobuxConfig.byKey.auto) or PerksService.has(player, "auto")
end

local function scheduleAuto(player: Player, state: State)
	if not state.auto then
		return
	end
	local ticket = state.autoTicket
	task.delay(1.2, function()
		-- Annulé si le joueur a rebasculé le mode, est parti, ou si un lancer est déjà en cours
		if state.autoTicket ~= ticket or not state.auto or not player.Parent or state.phase ~= "idle" then
			return
		end
		if os.clock() - state.autoSince > GameConfig.AUTO_MAX_TIME then
			setAuto(player, state, false)
			notify(player, string.format("Lancer automatique arrêté après %d min : appuie sur AUTO pour continuer", GameConfig.AUTO_MAX_TIME // 60), Color3.fromRGB(255, 200, 80))
			return
		end
		local root = rootOf(player)
		if root and WorldLayout.inLaunchZone(root.Position) then
			launch(player, state, random:NextNumber(GameConfig.AUTO_GAUGE_MIN, GameConfig.AUTO_GAUGE_MAX))
		else
			setAuto(player, state, false)
			notify(player, "Lancer automatique arrêté : reviens sur la plateforme de lancer", Color3.fromRGB(255, 200, 80))
		end
	end)
end

local function finish(player: Player, state: State, choice: string)
	local result = state.pending
	if not result then
		return
	end
	state.pending = nil
	if state.autoDecide then
		pcall(task.cancel, state.autoDecide)
		state.autoDecide = nil
	end
	local profile = PlayerDataService.get(player)
	local rarity = RarityConfig.byId[result.rarity]
	if profile then
		if choice == "keep" and #profile.cars >= GameConfig.CAR_LIMIT then
			notify(player, string.format("Ton garage est plein (%d voitures) : voiture vendue", GameConfig.CAR_LIMIT), Color3.fromRGB(255, 200, 80))
			choice = "sell"
		end
		if choice == "keep" then
			local _, where = GarageService.add(profile, result.uid, result.carId)
			PlayerDataService.changed(player)
			PlayerDataService.track(player, "capture", 1)
			if where == "garage" then
				BaseService.refresh(player)
				notify(player, string.format("%s rangée au garage : base pleine, améliore-la pour plus de places", result.name), rarity.color)
			else
				BaseService.playArrival(player, result.carId)
				notify(player, string.format("%s envoyée sur ta base !", result.name), rarity.color)
			end
		else
			profile.money += result.value
			profile.stats.earned += result.value
			profile.stats.sold += 1
			PlayerDataService.track(player, "sell", 1)
			PlayerDataService.track(player, "earn", result.value)
			PlayerDataService.changed(player)
			notify(player, string.format("%s vendue %s", result.name, Format.money(result.value)), rarity.color)
		end
	end
	Remotes.Hook:FireClient(player, { phase = "closed", choice = choice })
	Remotes.HookFx:FireAllClients({ phase = "cancel", owner = player.UserId })
	state.phase = "idle"
	state.impact = nil
	scheduleAuto(player, state)
end

------------------------------------------------------------------ tirage et révélation
-- Choix automatique dans `delay` secondes (remplace celui qui était programmé)
local function decideLater(player: Player, state: State, result: Result, delay: number)
	if state.autoDecide then
		pcall(task.cancel, state.autoDecide)
	end
	state.autoDecide = task.delay(delay, function()
		state.autoDecide = nil
		if state.pending == result then
			local profile = PlayerDataService.get(player)
			local keep = not state.auto
				or RarityConfig.byId[result.rarity].index >= GameConfig.AUTO_KEEP_FROM
				or (profile ~= nil and GarageService.improves(profile, result.carId))
			finish(player, state, if keep then "keep" else "sell")
		end
	end)
end

local function armSuper(player: Player, state: State, on: boolean)
	state.super = on
	player:SetAttribute("SuperArmed", if on then true else nil)
end

local function reveal(player: Player, state: State, zoneIndex: number, luck: number, rerolled: boolean)
	local profile = PlayerDataService.get(player)
	local at = state.impact
	if not profile or not at then
		state.phase = "idle"
		return
	end
	local super = state.super and not rerolled and profile.superLuck > 0
	if super then
		profile.superLuck -= 1
		luck *= EconomyConfig.PERKS.SUPER_LUCK
		armSuper(player, state, false)
	end
	local car = Odds.roll(random, zoneIndex, luck)
	-- Studio seulement : Workspace.ThrowTestCar (id de voiture) force le tirage pour tester les effets
	local forced = workspace:GetAttribute("ThrowTestCar")
	if game:GetService("RunService"):IsStudio() and type(forced) == "string" and CarConfig.byId[forced] then
		car = CarConfig.byId[forced]
	end
	local chance = Odds.chanceOf(car.id, zoneIndex, 1)
	profile.serial += 1
	local result: Result = {
		uid = profile.serial,
		carId = car.id,
		name = car.name,
		rarity = car.rarity,
		value = math.floor(car.value * PerksService.saleMult(profile)),
		income = car.income * PerksService.moneyMult(profile), -- ce qu'elle rapportera vraiment sur la base
		zone = zoneIndex,
		chance = chance,
		rerolled = rerolled,
		isNew = (profile.index[car.id] or 0) == 0,
	}
	state.pending = result
	state.phase = "pending"
	profile.index[car.id] = (profile.index[car.id] or 0) + 1
	profile.stats.captures += 1
	local rarity = RarityConfig.byId[car.rarity]
	if rarity.index >= 3 then
		PlayerDataService.track(player, "rare", 1)
	end
	if rarity.index > profile.stats.best then
		profile.stats.best = rarity.index
	end
	if profile.stats.captures % GameConfig.TOKEN_EVERY == 0 then
		profile.tokens += 1
		notify(player, "+1 jeton de relance !", Color3.fromRGB(120, 255, 160))
	end
	PlayerDataService.changed(player)

	local suspense = suspenseFor(car.rarity, rerolled, state.auto)
	local startedAt = workspace:GetServerTimeNow()
	-- scène signature de la voiture : le serveur en donne la durée, le client la joue avant la carte
	local scene = GameConfig.SCENE_TIME[rarity.index] or 0
	if state.auto and rarity.index < GameConfig.SCENE_AUTO_FROM and not result.isNew then
		scene = 0
	end
	Remotes.Hook:FireClient(player, { phase = "reveal", result = result, at = at, suspense = suspense, scene = scene, startedAt = startedAt, tokens = profile.tokens, super = super })
	Remotes.HookFx:FireAllClients({ phase = "reveal", owner = player.UserId, carId = car.id, at = at, suspense = suspense, startedAt = startedAt })
	if rarity.index >= 5 then
		task.delay(suspense, function()
			Remotes.Notify:FireAllClients(string.format("%s a trouvé %s (%s, %s) !", player.DisplayName, car.name, rarity.name, Odds.oneIn(chance)), rarity.color)
		end)
	end

	-- Choix automatique : rapide en lancer auto, sinon la voiture est gardée au bout d'un moment
	decideLater(player, state, result, suspense + scene + (if state.auto then GameConfig.AUTO_DECIDE_AFTER else GameConfig.AUTO_KEEP_AFTER))
end

------------------------------------------------------------------ lancer
launch = function(player: Player, state: State, gauge: number)
	local profile = PlayerDataService.get(player)
	local root = rootOf(player)
	if not profile or not root then
		return
	end
	local range = GameConfig.rangeFor(profile.force)
	-- La jauge règle la chance du tirage ; la distance vient de la Force (dernière zone ouverte)
	local tier = GameConfig.gaugeTier(gauge)
	state.gaugeLuck = GameConfig.gaugeLuck(tier)
	local distance = GameConfig.throwDistance(profile.force, random:NextNumber())
	state.phase = "busy"
	state.lastLaunch = os.clock()
	state.token += 1
	local token = state.token

	local at = Vector3.new(math.clamp(root.Position.X, -16, 16) + random:NextNumber(-6, 6), 0.4, WorldLayout.zOfDistance(distance))
	-- Le crochet part de la main levée du joueur (fin de la prise d'élan)
	local from = (root.CFrame * CFrame.new(1, 2.8, -1.2)).Position
	local duration = math.clamp(distance / GameConfig.HOOK_SPEED, 0.8, 4.5)
	local now = workspace:GetServerTimeNow()
	local flight: Flight = { from = from, to = at, startedAt = now, duration = duration, distance = distance, range = range, released = state.auto or not GameConfig.BOOST.ENABLED, boost = nil }
	state.flight = flight
	local startZone = ZoneConfig.atDistance(distance) or ZoneConfig.list[1]
	Remotes.Hook:FireClient(player, { phase = "flying", zone = startZone.index, distance = math.floor(distance), from = from, to = at, duration = duration, startedAt = now, gauge = gauge, tier = tier, luck = state.gaugeLuck, super = state.super, canRelease = not state.auto and GameConfig.BOOST.ENABLED })
	Remotes.HookFx:FireAllClients({ phase = "throw", owner = player.UserId, from = from, to = at, duration = duration, startedAt = now })
	-- Attend la fin du vol ; un Décrochage peut la repousser (flight est alors modifié)
	while true do
		local left = flight.startedAt + flight.duration - workspace:GetServerTimeNow()
		if left <= 0 then
			break
		end
		task.wait(math.min(left, 0.1))
		if token ~= state.token or not player.Parent then
			return
		end
	end
	state.flight = nil
	at = flight.to
	local zone = ZoneConfig.atDistance(flight.distance) or ZoneConfig.list[1]
	state.impact = at
	local liftTime = GameConfig.LIFT_TIME
	local test = workspace:GetAttribute("ThrowTestLift") -- Studio seulement : levage ralenti pour les captures
	if game:GetService("RunService"):IsStudio() and type(test) == "number" then
		liftTime = test
	end
	Remotes.HookFx:FireAllClients({ phase = "impact", owner = player.UserId, at = at, zone = zone.index, lift = liftTime })
	-- Le crochet a accroché une voiture : il la soulève (scène côté client), puis la révélation
	task.wait(liftTime)
	if token ~= state.token or not player.Parent then
		return
	end
	reveal(player, state, zone.index, HookService.luckFor(player) * state.gaugeLuck, false)
end

-- Prise d'élan : le joueur fait tourner le crochet au-dessus de sa tête (vu par tous), puis le
-- lance. La puissance est celle de l'instant du clic ; le vol part à la fin de l'élan.
local function windup(player: Player, state: State, gauge: number)
	state.phase = "busy"
	state.lastLaunch = os.clock()
	state.token += 1
	local token = state.token
	local profile = PlayerDataService.get(player)
	player:SetAttribute("Hook", profile and profile.hook or nil) -- les autres clients dessinent ce crochet
	local duration = GameConfig.WINDUP
	-- Studio seulement : Workspace.ThrowTestWindup allonge l'élan pour les captures
	local test = workspace:GetAttribute("ThrowTestWindup")
	if game:GetService("RunService"):IsStudio() and type(test) == "number" then
		duration = test
	end
	local now = workspace:GetServerTimeNow()
	local tier = GameConfig.gaugeTier(gauge)
	Remotes.Hook:FireClient(player, { phase = "windup", startedAt = now, duration = duration, tier = tier, luck = GameConfig.gaugeLuck(tier), super = state.super })
	Remotes.HookFx:FireAllClients({ phase = "windup", owner = player.UserId, startedAt = now, duration = duration })
	task.wait(duration)
	if token ~= state.token or not player.Parent then
		return
	end
	if not rootOf(player) then
		-- Mort pendant l'élan : rien n'est lancé
		state.phase = "idle"
		Remotes.Hook:FireClient(player, { phase = "cancel" })
		Remotes.HookFx:FireAllClients({ phase = "cancel", owner = player.UserId })
		return
	end
	launch(player, state, gauge)
end

------------------------------------------------------------------ Décrochage & Boost
-- Un seul décrochage par vol, jamais en lancer automatique. Le client n'envoie que l'instant
-- de son clic ; la tolérance de retard suit le ping du joueur (au plus CLICK_TOLERANCE).
local function release(player: Player, state: State, clickTime: number)
	local f = state.flight
	if state.phase ~= "busy" or not f or f.released then
		return
	end
	f.released = true
	local now = workspace:GetServerTimeNow()
	local tolerance = math.clamp(player:GetNetworkPing() * 2 + 0.05, 0.05, GameConfig.CLICK_TOLERANCE)
	local t = clickTime
	if t > now + 0.05 or now - t > tolerance then
		t = now
	end
	local tier = GameConfig.boostTier(t - f.startedAt, f.duration)
	f.boost = tier.id
	local newDistance = math.min(f.range, f.distance + tier.bonus * f.range)
	if tier.bonus <= 0 or newDistance <= f.distance + 1 then
		-- Raté, ou déjà au bout de la portée : le vol continue sans changement
		Remotes.Hook:FireClient(player, { phase = "boost", quality = tier.id, capped = tier.bonus > 0 })
		return
	end
	local a = math.clamp((now - f.startedAt) / f.duration, 0, 1)
	local here = WorldLayout.hookArc(f.from, f.to, a)
	local to = Vector3.new(f.to.X, f.to.Y, WorldLayout.zOfDistance(newDistance))
	local extra = math.clamp((to - here).Magnitude / GameConfig.HOOK_SPEED, GameConfig.BOOST.MIN_EXTRA_TIME, GameConfig.BOOST.MAX_EXTRA_TIME)
	f.from, f.to, f.startedAt, f.duration, f.distance = here, to, now, extra, newDistance
	local event = { phase = "boost", quality = tier.id, from = here, to = to, duration = extra, startedAt = now, distance = math.floor(newDistance) }
	Remotes.Hook:FireClient(player, event)
	Remotes.HookFx:FireAllClients({ phase = "boost", owner = player.UserId, quality = tier.id, from = here, to = to, duration = extra, startedAt = now })
end

------------------------------------------------------------------ chargement de la zone visée
-- Avec le streaming, un client ne reçoit que ce qui entoure son personnage. Or le crochet part jusqu'à
-- 1 380 studs du lanceur : les zones 7 et 8 (et bien plus sur un téléphone) étaient vides à l'arrivée. Dès que le
-- joueur est sur la plateforme, et jusqu'à la fin du lancer, la zone qu'il vise est chargée en plus du reste.
local FOCUS_KEEP = 6 -- secondes gardées après avoir quitté la plateforme
type Focus = { part: Part, zone: number, untilAt: number }
local focuses: { [Player]: Focus } = {}

local function dropFocus(player: Player)
	local f = focuses[player]
	if f then
		focuses[player] = nil
		if player.Parent then
			player:RemoveReplicationFocus(f.part)
		end
		f.part:Destroy()
	end
end

local function updateFocus(player: Player, now: number)
	local profile = PlayerDataService.get(player)
	local root = rootOf(player)
	local f = focuses[player]
	if profile and ((root and WorldLayout.inLaunchZone(root.Position)) or not HookService.isIdle(player)) then
		local index = ZoneConfig.unlockedFor(profile.force)
		if not f then
			local part = Instance.new("Part")
			part.Name = "ThrowFocus"
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Transparency = 1
			part.Size = Vector3.one
			f = { part = part, zone = 0, untilAt = 0 }
		end
		local focus = f :: Focus
		if focus.zone ~= index then
			focus.zone = index
			local near, far = WorldLayout.zoneSpan(index)
			focus.part.CFrame = CFrame.new(0, 5, (near + far) / 2)
		end
		focus.untilAt = now + FOCUS_KEEP
		if not focuses[player] then
			focus.part.Parent = workspace
			focuses[player] = focus
			player:AddReplicationFocus(focus.part)
		end
	elseif f and now > f.untilAt then
		dropFocus(player)
	end
end

------------------------------------------------------------------ remotes
function HookService.init()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				updateFocus(player, now)
			end
		end
	end)
	Remotes.Launch.OnServerEvent:Connect(function(player, action, value)
		local state = getState(player)
		if action == "release" then
			if typeof(value) == "number" and value == value then
				release(player, state, value :: number)
			end
			return
		end
		if action == "auto" then
			if type(value) ~= "boolean" or value == state.auto or os.clock() - state.autoToggle < GameConfig.AUTO_TOGGLE_COOLDOWN then
				return
			end
			state.autoToggle = os.clock()
			if value and not canAuto(player) then
				Remotes.Robux:FireClient(player, "open", "auto")
				return
			end
			setAuto(player, state, value)
			if state.auto and state.phase == "idle" then
				scheduleAuto(player, state)
			end
			return
		end
		if action == "superluck" then
			local profile = PlayerDataService.get(player)
			if type(value) == "boolean" and profile and (not value or profile.superLuck > 0) then
				armSuper(player, state, value)
			end
			return
		end
		if action ~= "click" or typeof(value) ~= "number" then
			return
		end
		if state.phase ~= "idle" or state.auto or os.clock() - state.lastLaunch < GameConfig.COOLDOWN then
			return
		end
		local root = rootOf(player)
		if not root or not PlayerDataService.get(player) then
			return
		end
		if not WorldLayout.inLaunchZone(root.Position) then
			notify(player, "Va sur la plateforme jaune devant la dépanneuse", Color3.fromRGB(255, 200, 80))
			return
		end
		-- L'instant du clic doit être récent : sinon on prend l'heure du serveur
		local now = workspace:GetServerTimeNow()
		local t = value :: number
		if t > now + 0.05 or now - t > GameConfig.CLICK_TOLERANCE then
			t = now
		end
		task.spawn(windup, player, state, WorldLayout.gauge(t))
	end)

	Remotes.Decide.OnServerEvent:Connect(function(player, choice)
		local state = getState(player)
		if state.phase ~= "pending" then
			return
		end
		if choice == "keep" or choice == "sell" then
			finish(player, state, choice :: string)
		elseif choice == "skip" then
			-- cinématique passée : seulement pour une voiture déjà obtenue, et seulement utile en lancer auto
			local result = state.pending
			if result and state.auto and not result.isNew and state.autoDecide then
				decideLater(player, state, result, GameConfig.AUTO_DECIDE_AFTER)
			end
		elseif choice == "reroll" then
			local profile = PlayerDataService.get(player)
			local result = state.pending
			if not profile or not result then
				return
			end
			if profile.tokens <= 0 then
				notify(player, "Plus de jeton de relance", Color3.fromRGB(255, 120, 100))
				return
			end
			profile.tokens -= 1
			PlayerDataService.track(player, "reroll", 1)
			if state.autoDecide then
				pcall(task.cancel, state.autoDecide)
				state.autoDecide = nil
			end
			-- La voiture précédente est relâchée (ni gardée ni vendue), nouveau tirage plus chanceux
			state.pending = nil
			reveal(player, state, result.zone, HookService.luckFor(player) * (state.gaugeLuck or 1) * GameConfig.REROLL_LUCK, true)
		end
	end)
end

-- Départ : une voiture en attente de choix est gardée automatiquement.
function HookService.onLeave(player: Player)
	dropFocus(player)
	local state = states[player]
	if not state then
		return
	end
	state.auto = false
	if state.pending then
		finish(player, state, "keep")
	end
	state.token += 1
	Remotes.HookFx:FireAllClients({ phase = "cancel", owner = player.UserId })
	states[player] = nil
end

function HookService.onDied(player: Player)
	local state = states[player]
	if state then
		setAuto(player, state, false)
	end
end

return HookService
