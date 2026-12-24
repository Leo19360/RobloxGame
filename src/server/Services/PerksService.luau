--!strict
-- Multiplicateurs permanents d'un joueur, réunis à un seul endroit : renaissances, pilotes équipés, passes achetés
-- en Robux (Argent x2, Force x2, Chance x2, VIP…). Tout le serveur demande ici : BaseService (revenu), HookService
-- (vente et chance), GarageService (vente), TrainingService (Force).
-- Les passes viennent de Roblox (RobuxService les vérifie à l'arrivée du joueur et après un achat) : ils ne sont
-- jamais écrits dans la sauvegarde, seulement gardés ici tant que le joueur est présent.
-- Attribut du joueur ForceMult : multiplicateur de Force, lu par les clients (TrainingController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.EconomyConfig)
local RebirthConfig = require(Shared.Config.RebirthConfig)
local PilotConfig = require(Shared.Config.PilotConfig)

local PlayerDataService = require(script.Parent.PlayerDataService)

local PerksService = {}

type Profile = PlayerDataService.Profile
type Passes = { [string]: boolean }

local PERKS = EconomyConfig.PERKS
local NONE: Passes = {}
local passes: { [any]: Passes } = setmetatable({}, { __mode = "k" }) :: any -- profil -> passes (oublié avec le profil)

local changedSignal = Instance.new("BindableEvent")
PerksService.Changed = changedSignal.Event -- (player) : un passe vient d'être gagné ou retiré

-- Passes du joueur (clés de RobuxConfig.PASSES)
function PerksService.owned(profile: Profile?): Passes
	return profile and passes[profile] or NONE
end

function PerksService.has(player: Player, pass: string): boolean
	return PerksService.owned(PlayerDataService.get(player))[pass] == true
end

function PerksService.set(player: Player, pass: string, on: boolean)
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	local mine = passes[profile]
	if not mine then
		mine = {}
		passes[profile] = mine
	end
	if (mine[pass] == true) == on then
		return
	end
	mine[pass] = if on then true else nil
	PlayerDataService.changed(player)
	changedSignal:Fire(player)
end

local function product(profile: Profile, pass: string, mult: number, vip: number): number
	local mine = PerksService.owned(profile)
	return (if mine[pass] then mult else 1) * (if mine.vip then vip else 1)
end

-- Vente d'une voiture : renaissances × passes
function PerksService.saleMult(profile: Profile): number
	return RebirthConfig.multiplier(profile.rebirths) * product(profile, "money2", PERKS.MONEY, PERKS.VIP.money)
end

-- Revenu de la base : comme la vente, × pilotes équipés
function PerksService.moneyMult(profile: Profile): number
	return PerksService.saleMult(profile) * PilotConfig.multiplier(profile.crew)
end

-- Force gagnée à chaque traction : renaissances × pilotes équipés × passes
function PerksService.forceMult(profile: Profile): number
	return RebirthConfig.multiplier(profile.rebirths) * PilotConfig.forceMultiplier(profile.crew) * product(profile, "force2", PERKS.FORCE, PERKS.VIP.force)
end

-- Chance au tirage : passes (le crochet, la jauge et les évènements s'ajoutent dans HookService)
function PerksService.luckMult(profile: Profile): number
	return product(profile, "luck2", PERKS.LUCK, PERKS.VIP.luck)
end

-- Remet à jour ce que les clients lisent (à chaque changement du profil)
function PerksService.refresh(player: Player, profile: Profile)
	player:SetAttribute("ForceMult", PerksService.forceMult(profile))
	player:SetAttribute("VIP", if PerksService.owned(profile).vip then true else nil)
	player:SetAttribute("Hook", profile.hook) -- les autres clients dessinent ce crochet
end

return PerksService
