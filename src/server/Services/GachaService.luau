--!strict
-- Gacha des pilotes côté serveur. Le client demande, le serveur décide :
--   socle d'œuf du podium (ProximityPrompt « Ouvrir ») ou Remotes.Gacha:FireServer("open", eggId, 1 | 3) ;
--   3 œufs d'un coup : réservé au passe « egg3 », chaque œuf est payé au prix normal
--   Remotes.Pilots:FireServer(action, pilotId?) :
--     "equip" (équipe complète : prend la place du plus faible) | "unequip" | "lock" | "sell" (un exemplaire)
--     "best" (les 3 plus forts) | "clear" (équipe vide) | "sellDoubles" (garde un exemplaire de chacun)
-- Ouvrir : œuf connu, argent suffisant, 1 ouverture par OPEN_INTERVAL s ; tirage PilotConfig.roll avec un
-- Random du serveur, pilote ajouté au profil (doubles comptés), équipé tout seul s'il reste une place.
-- Vente : argent du profil + pilote.value. Un pilote verrouillé, ou le dernier exemplaire d'un pilote équipé,
-- ne se vend pas. Un pilote vendu reste découvert (0 exemplaire dans le profil).
-- Le client reçoit Remotes.Gacha:FireClient(player, { egg, pilot, count, isNew, equipped }) et joue l'ouverture.
-- Pilotes spéciaux (œufs de la boutique Robux, pass de combat) : donnés par GachaService.give et openPaid, jamais contre
-- l'argent du jeu, jamais vendus ; un double devient aussitôt de la Force. Le client reçoit { egg, many = { ... } }.
-- Les pilotes équipés montent sur les marches du podium de la base du joueur (dossier Pilots) et augmentent son
-- argent (PilotConfig.multiplier) et sa Force (PilotConfig.forceMultiplier) : voir PerksService.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local PilotConfig = require(Shared.Config.PilotConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local PilotFactory = require(Shared.PilotFactory)
local WorldLayout = require(Shared.WorldLayout)

local PlayerDataService = require(script.Parent.PlayerDataService)
local BaseService = require(script.Parent.BaseService)
local PerksService = require(script.Parent.PerksService)
local TrainingService = require(script.Parent.TrainingService)

local GachaService = {}

local OPEN_INTERVAL = 1.2
local EQUIP_INTERVAL = 0.2
local rng = Random.new()
local lastOpen: { [Player]: number } = {}
local lastEquip: { [Player]: number } = {}

local RED = Color3.fromRGB(255, 120, 100)

local function notify(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

local function bonusText(pilot: PilotConfig.Pilot): string
	return string.format("+%s %% d'argent et +%s %% de Force", (tostring(pilot.bonus):gsub("%.", ",")), (tostring(pilot.force):gsub("%.", ",")))
end

-- Pilotes équipés sur les marches du podium : le plus fort sur la 1re marche.
function GachaService.showCrew(player: Player)
	local base = BaseService.baseOf(player)
	local profile = PlayerDataService.get(player)
	if not base or not profile then
		return
	end
	local folder = base:FindFirstChild("Pilots")
	if not folder then
		return
	end
	folder:ClearAllChildren()
	local sorted = table.clone(profile.crew)
	table.sort(sorted, PilotConfig.stronger)
	local pivot = base:GetAttribute("Pivot") :: CFrame
	for i, id in sorted do
		local at = WorldLayout.GACHA_STEPS[i]
		if at then
			local model = PilotFactory.build(id)
			-- face à l'entrée de la base (-Z) : le modèle regarde déjà vers -Z
			model:PivotTo(pivot * CFrame.new(at))
			model:SetAttribute("Home", model:GetPivot())
			CollectionService:AddTag(model, "GachaPilot") -- animé par GachaController
			model.Parent = folder
		end
	end
end

-- Renvoie (ok, raison, pilote?, exemplaires?, découvert à l'instant ?)
function GachaService.open(player: Player, eggId: string): (boolean, string, PilotConfig.Pilot?, number?, boolean?)
	local profile = PlayerDataService.get(player)
	local egg = PilotConfig.eggById[eggId]
	if not profile or not egg or egg.paid then
		return false, "invalid"
	end
	if profile.money < egg.price then
		return false, "money"
	end
	profile.money -= egg.price
	local pilot = PilotConfig.roll(egg.id, rng:NextNumber())
	local isNew = profile.pilots[pilot.id] == nil
	profile.pilots[pilot.id] = (profile.pilots[pilot.id] or 0) + 1
	profile.eggs += 1
	if #profile.crew < PilotConfig.MAX_EQUIPPED and not table.find(profile.crew, pilot.id) then
		table.insert(profile.crew, pilot.id)
	end
	PlayerDataService.changed(player)
	return true, "ok", pilot, profile.pilots[pilot.id], isNew
end

-- Annonce à tout le serveur pour les pilotes Légendaires et plus
local function announce(player: Player, pilot: PilotConfig.Pilot)
	local rarity = RarityConfig.byId[pilot.rarity]
	if rarity.index >= 5 then
		for _, other in game:GetService("Players"):GetPlayers() do
			if other ~= player then
				notify(other, string.format("%s a obtenu %s (%s) !", player.DisplayName, pilot.name, rarity.name), rarity.color)
			end
		end
	end
end

-- Donne un pilote spécial, sans attente (RobuxService l'écrit dans la même sauvegarde que le reçu). Déjà possédé : il
-- devient de la Force. Il rejoint l'équipe s'il reste une place, ou s'il est plus fort que le plus faible de l'équipe.
type Profile = PlayerDataService.Profile
export type Given = { pilot: string, isNew: boolean, force: number?, equipped: boolean? }
function GachaService.give(player: Player, profile: Profile, pilot: PilotConfig.Pilot): Given
	if (profile.pilots[pilot.id] or 0) > 0 then
		local force = TrainingService.minutes(profile, EconomyConfig.ROBUX.DOUBLE[pilot.rarity])
		TrainingService.give(player, profile, force)
		return { pilot = pilot.id, isNew = false, force = force }
	end
	profile.pilots[pilot.id] = 1
	local crew = profile.crew
	local out = if #crew >= PilotConfig.MAX_EQUIPPED then PilotConfig.weakest(crew) else nil
	if #crew < PilotConfig.MAX_EQUIPPED then
		table.insert(crew, pilot.id)
	elseif out and PilotConfig.stronger(pilot.id, out) then
		crew[table.find(crew, out) :: number] = pilot.id
	end
	return { pilot = pilot.id, isNew = true, equipped = table.find(crew, pilot.id) ~= nil }
end

-- Ouvre des œufs spéciaux déjà payés. Le client montre l'œuf puis tous les pilotes obtenus.
function GachaService.openPaid(player: Player, profile: Profile, eggId: string, count: number)
	local many: { Given } = {}
	for i = 1, count do
		local pilot = PilotConfig.roll(eggId, rng:NextNumber())
		many[i] = GachaService.give(player, profile, pilot)
		announce(player, pilot)
	end
	profile.eggs += count
	Remotes.Gacha:FireClient(player, { egg = eggId, many = many })
	GachaService.showCrew(player)
end

-- Actions du menu Pilotes : renvoient (fait, message?, couleur?). Le serveur vérifie tout.
local ORANGE = Color3.fromRGB(255, 200, 80)
local GREEN = Color3.fromRGB(120, 230, 140)

local function owns(profile: Profile, id: string): boolean
	return (profile.pilots[id] or 0) > 0
end

local function sell(profile: Profile, id: string, n: number): number
	local gain = PilotConfig.byId[id].value * n
	profile.pilots[id] -= n
	profile.money += gain
	return gain
end

-- actions sur un pilote précis
local onPilot: { [string]: (Profile, PilotConfig.Pilot) -> (boolean, string?, Color3?) } = {
	equip = function(profile, pilot)
		if not owns(profile, pilot.id) then
			return false, "Tu n'as pas ce pilote.", RED
		end
		if table.find(profile.crew, pilot.id) then
			return false
		end
		local text = pilot.name .. " rejoint ton équipe : " .. bonusText(pilot)
		if #profile.crew >= PilotConfig.MAX_EQUIPPED then
			local out = PilotConfig.weakest(profile.crew) :: string
			table.remove(profile.crew, table.find(profile.crew, out) :: number)
			text = pilot.name .. " prend la place de " .. PilotConfig.byId[out].name .. " : " .. bonusText(pilot)
		end
		table.insert(profile.crew, pilot.id)
		return true, text, RarityConfig.byId[pilot.rarity].color
	end,
	unequip = function(profile, pilot)
		local i = table.find(profile.crew, pilot.id)
		if not i then
			return false
		end
		table.remove(profile.crew, i)
		return true
	end,
	lock = function(profile, pilot)
		if not owns(profile, pilot.id) then
			return false
		end
		profile.pilotLocks[pilot.id] = if profile.pilotLocks[pilot.id] then nil else true
		return true
	end,
	sell = function(profile, pilot)
		if not owns(profile, pilot.id) then
			return false, "Tu n'as pas ce pilote.", RED
		end
		if pilot.value <= 0 then
			return false, "Un pilote spécial ne se vend pas.", ORANGE
		end
		if profile.pilotLocks[pilot.id] then
			return false, "Ce pilote est verrouillé : déverrouille-le pour le vendre", ORANGE
		end
		if profile.pilots[pilot.id] == 1 and table.find(profile.crew, pilot.id) then
			return false, "Ce pilote est dans ton équipe : retire-le pour le vendre", ORANGE
		end
		local gain = sell(profile, pilot.id, 1)
		return true, string.format("%s vendu : +%s", pilot.name, Format.money(gain)), RarityConfig.byId[pilot.rarity].color
	end,
}

-- actions sur toute l'équipe ou toute la collection
local onAll: { [string]: (Profile) -> (boolean, string?, Color3?) } = {
	best = function(profile)
		local ids = {}
		for id, n in profile.pilots do
			if n > 0 then
				table.insert(ids, id)
			end
		end
		if #ids == 0 then
			return false, "Ouvre d'abord un œuf pour avoir un pilote", ORANGE
		end
		table.sort(ids, PilotConfig.stronger)
		local crew = {}
		for i = 1, math.min(#ids, PilotConfig.MAX_EQUIPPED) do
			crew[i] = ids[i]
		end
		profile.crew = crew
		return true, "Tes meilleurs pilotes sont équipés", GREEN
	end,
	clear = function(profile)
		if #profile.crew == 0 then
			return false
		end
		profile.crew = {}
		return true, "Ton équipe est vide : plus de bonus d'argent ni de Force", ORANGE
	end,
	sellDoubles = function(profile)
		local total, count = 0, 0
		for id, n in profile.pilots do
			if n > 1 and not profile.pilotLocks[id] and PilotConfig.byId[id].value > 0 then
				total += sell(profile, id, n - 1)
				count += n - 1
			end
		end
		if count == 0 then
			return false, "Aucun double à vendre (les pilotes verrouillés sont gardés)", ORANGE
		end
		return true, string.format("%d double%s vendu%s : +%s", count, if count > 1 then "s" else "", if count > 1 then "s" else "", Format.money(total)), GREEN
	end,
}

local MESSAGES = {
	money = "Pas assez d'argent pour cet œuf.",
}

local function requestOpen(player: Player, eggId: string, three: boolean?)
	local now = os.clock()
	if now - (lastOpen[player] or 0) < OPEN_INTERVAL then
		return
	end
	lastOpen[player] = now
	local profile = PlayerDataService.get(player)
	if three then
		if not profile or not PerksService.has(player, "egg3") then
			return
		end
		if profile.money < PilotConfig.eggById[eggId].price * 3 then
			notify(player, "Pas assez d'argent pour 3 œufs.", RED)
			return
		end
		local many = {}
		for _ = 1, 3 do
			local ok, _, pilot, count, isNew = GachaService.open(player, eggId)
			if ok and pilot then
				table.insert(many, { pilot = pilot.id, count = count, isNew = isNew })
				announce(player, pilot)
			end
		end
		if #many > 0 then
			for _, given in many do
				given.equipped = table.find(profile.crew, given.pilot) ~= nil
			end
			Remotes.Gacha:FireClient(player, { egg = eggId, many = many })
			GachaService.showCrew(player)
		end
		return
	end
	local ok, reason, pilot, count, isNew = GachaService.open(player, eggId)
	if not ok or not pilot then
		if MESSAGES[reason] then
			notify(player, MESSAGES[reason], RED)
		end
		return
	end
	Remotes.Gacha:FireClient(player, {
		egg = eggId,
		pilot = pilot.id,
		count = count,
		isNew = isNew,
		equipped = profile ~= nil and table.find(profile.crew, pilot.id) ~= nil,
	})
	GachaService.showCrew(player)
	announce(player, pilot)
end

function GachaService.init(bases: { Model })
	for _, base in bases do
		for _, d in base:GetDescendants() do
			if d:IsA("ProximityPrompt") and d.Name == "OpenEgg" and d.Parent then
				local eggId = (d.Parent :: Instance):GetAttribute("EggId")
				if type(eggId) == "string" then
					d.Triggered:Connect(function(player)
						requestOpen(player, eggId)
					end)
				end
			end
		end
	end
	Remotes.Gacha.OnServerEvent:Connect(function(player: Player, action: any, eggId: any, count: any)
		if action == "open" and type(eggId) == "string" and PilotConfig.eggById[eggId] then
			requestOpen(player, eggId, count == 3)
		end
	end)
	Remotes.Pilots.OnServerEvent:Connect(function(player: Player, action: any, pilotId: any)
		local one = type(action) == "string" and onPilot[action]
		local all = type(action) == "string" and onAll[action]
		local pilot = if type(pilotId) == "string" then PilotConfig.byId[pilotId] else nil
		local profile = PlayerDataService.get(player)
		if not profile or not (all or (one and pilot)) then
			return
		end
		local now = os.clock()
		if now - (lastEquip[player] or 0) < EQUIP_INTERVAL then
			return
		end
		lastEquip[player] = now
		local before = table.concat(profile.crew, ",")
		local ok, text, color
		if all then
			ok, text, color = all(profile)
		elseif one and pilot then
			ok, text, color = one(profile, pilot)
		end
		if ok then
			PlayerDataService.changed(player)
			if table.concat(profile.crew, ",") ~= before then
				GachaService.showCrew(player)
			end
		end
		if text then
			notify(player, text, color)
		end
	end)
end

function GachaService.onLeave(player: Player)
	lastOpen[player] = nil
	lastEquip[player] = nil
end

return GachaService
