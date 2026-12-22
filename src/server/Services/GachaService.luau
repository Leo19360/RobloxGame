--!strict
-- Gacha des pilotes côté serveur. Le client demande, le serveur décide :
--   socle d'œuf du podium (ProximityPrompt « Ouvrir ») ou Remotes.Gacha:FireServer("open", eggId)
--   Remotes.Pilots:FireServer("equip" | "unequip", pilotId)
-- Ouvrir : œuf connu, argent suffisant, 1 ouverture par OPEN_INTERVAL s ; tirage PilotConfig.roll avec un
-- Random du serveur, pilote ajouté au profil (doubles comptés), équipé tout seul s'il reste une place.
-- Le client reçoit Remotes.Gacha:FireClient(player, { egg, pilot, count, equipped }) et joue l'ouverture.
-- Les pilotes équipés montent sur les marches du podium de la base du joueur (dossier Pilots) et
-- augmentent son revenu (BaseService.incomeOf × PilotConfig.multiplier).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local PilotConfig = require(Shared.Config.PilotConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local PilotFactory = require(Shared.PilotFactory)
local WorldLayout = require(Shared.WorldLayout)

local PlayerDataService = require(script.Parent.PlayerDataService)
local BaseService = require(script.Parent.BaseService)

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
	return "+" .. (tostring(pilot.bonus):gsub("%.", ",")) .. " % de revenu"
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
	table.sort(sorted, function(a, b)
		local pa, pb = PilotConfig.byId[a], PilotConfig.byId[b]
		if pa.bonus ~= pb.bonus then
			return pa.bonus > pb.bonus
		end
		return a < b
	end)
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

-- Renvoie (ok, raison, pilote?, exemplaires?)
function GachaService.open(player: Player, eggId: string): (boolean, string, PilotConfig.Pilot?, number?)
	local profile = PlayerDataService.get(player)
	local egg = PilotConfig.eggById[eggId]
	if not profile or not egg then
		return false, "invalid"
	end
	if profile.money < egg.price then
		return false, "money"
	end
	profile.money -= egg.price
	local pilot = PilotConfig.roll(egg.id, rng:NextNumber())
	profile.pilots[pilot.id] = (profile.pilots[pilot.id] or 0) + 1
	profile.eggs += 1
	if #profile.crew < PilotConfig.MAX_EQUIPPED and not table.find(profile.crew, pilot.id) then
		table.insert(profile.crew, pilot.id)
	end
	PlayerDataService.changed(player)
	return true, "ok", pilot, profile.pilots[pilot.id]
end

function GachaService.equip(player: Player, pilotId: string): (boolean, string)
	local profile = PlayerDataService.get(player)
	if not profile or not PilotConfig.byId[pilotId] then
		return false, "invalid"
	end
	if not profile.pilots[pilotId] then
		return false, "notOwned"
	end
	if table.find(profile.crew, pilotId) then
		return false, "equipped"
	end
	if #profile.crew >= PilotConfig.MAX_EQUIPPED then
		return false, "full"
	end
	table.insert(profile.crew, pilotId)
	PlayerDataService.changed(player)
	return true, "ok"
end

function GachaService.unequip(player: Player, pilotId: string): (boolean, string)
	local profile = PlayerDataService.get(player)
	if not profile then
		return false, "invalid"
	end
	local i = table.find(profile.crew, pilotId)
	if not i then
		return false, "notEquipped"
	end
	table.remove(profile.crew, i)
	PlayerDataService.changed(player)
	return true, "ok"
end

local MESSAGES = {
	money = "Pas assez d'argent pour cet œuf.",
	notOwned = "Tu n'as pas encore ce pilote.",
	full = "Ton équipe est complète (3 pilotes) : retire un pilote d'abord.",
}

local function requestOpen(player: Player, eggId: string)
	local now = os.clock()
	if now - (lastOpen[player] or 0) < OPEN_INTERVAL then
		return
	end
	lastOpen[player] = now
	local ok, reason, pilot, count = GachaService.open(player, eggId)
	if not ok or not pilot then
		if MESSAGES[reason] then
			notify(player, MESSAGES[reason], RED)
		end
		return
	end
	local profile = PlayerDataService.get(player)
	Remotes.Gacha:FireClient(player, {
		egg = eggId,
		pilot = pilot.id,
		count = count,
		equipped = profile ~= nil and table.find(profile.crew, pilot.id) ~= nil,
	})
	GachaService.showCrew(player)
	local rarity = RarityConfig.byId[pilot.rarity]
	if rarity.index >= 5 then
		-- annonce à tout le serveur pour les pilotes Légendaires et plus
		for _, other in game:GetService("Players"):GetPlayers() do
			if other ~= player then
				notify(other, string.format("%s a obtenu %s (%s) !", player.DisplayName, pilot.name, rarity.name), rarity.color)
			end
		end
	end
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
	Remotes.Gacha.OnServerEvent:Connect(function(player: Player, action: any, eggId: any)
		if action == "open" and type(eggId) == "string" and PilotConfig.eggById[eggId] then
			requestOpen(player, eggId)
		end
	end)
	Remotes.Pilots.OnServerEvent:Connect(function(player: Player, action: any, pilotId: any)
		if type(pilotId) ~= "string" or #pilotId > 32 or not PilotConfig.byId[pilotId] then
			return
		end
		local now = os.clock()
		if now - (lastEquip[player] or 0) < EQUIP_INTERVAL then
			return
		end
		lastEquip[player] = now
		local ok, reason
		if action == "equip" then
			ok, reason = GachaService.equip(player, pilotId)
		elseif action == "unequip" then
			ok, reason = GachaService.unequip(player, pilotId)
		else
			return
		end
		if ok then
			GachaService.showCrew(player)
			local pilot = PilotConfig.byId[pilotId]
			if action == "equip" then
				notify(player, pilot.name .. " rejoint ton équipe : " .. bonusText(pilot), RarityConfig.byId[pilot.rarity].color)
			end
		elseif MESSAGES[reason] then
			notify(player, MESSAGES[reason], RED)
		end
	end)
end

function GachaService.onLeave(player: Player)
	lastOpen[player] = nil
	lastEquip[player] = nil
end

return GachaService
