--!strict
-- Boutique Robux côté serveur (articles : RobuxConfig, fenêtre : RobuxController). Le client demande seulement
-- « buy », clé ; le serveur vérifie, puis ouvre la fenêtre d'achat de Roblox.
--   Produits (argent, Force, œufs, pass de combat) : livrés par onReceipt et par lui seul. Le gain et le numéro du reçu
--     entrent dans le profil au même instant ; Roblox n'a « livré » comme réponse qu'une fois la sauvegarde écrite. Un reçu
--     représenté (déconnexion, panne) est reconnu : rien n'est donné deux fois, rien n'est perdu.
--   Passes : vérifiés auprès de Roblox à l'arrivée du joueur et après un achat, jamais écrits dans la sauvegarde
--     (PerksService les garde tant que le joueur est là). La voiture de l'hypercar, elle, est une vraie voiture du profil.
--   Hasard : œufs, chance et argent sont refusés aux joueurs à qui Roblox interdit les objets aléatoires payants
--     (PolicyService ; en cas de doute, refusé). Attribut du joueur PaidRandom = vrai quand c'est permis.
-- Remotes.Robux vers le client : "open", clé (montrer un article) | "granted", { key, amount? } (achat livré).
-- Studio : un article sans numéro (id = 0) est donné tout de suite, sans Roblox, pour tester.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.EconomyConfig)
local RobuxConfig = require(Shared.Config.RobuxConfig)
local Remotes = require(Shared.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local PerksService = require(script.Parent.PerksService)
local BaseService = require(script.Parent.BaseService)
local GarageService = require(script.Parent.GarageService)
local GachaService = require(script.Parent.GachaService)
local TrainingService = require(script.Parent.TrainingService)
local DailyService = require(script.Parent.DailyService)

local RobuxService = {}

type Profile = PlayerDataService.Profile
type Item = RobuxConfig.Item

local STUDIO = RunService:IsStudio()
local PROCESSED, NOT_YET = Enum.ReceiptDecision.Processed, Enum.ReceiptDecision.NotProcessedYet
local BUY_INTERVAL = 1
local GOLD, ORANGE = Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 170, 80)

local lastBuy: { [Player]: number } = {}
local quotes: { [Player]: { [string]: number } } = {} -- quantité annoncée quand la fenêtre d'achat s'est ouverte

local function notify(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

------------------------------------------------------------------ produits
local function amountOf(profile: Profile, item: Item): number
	return RobuxConfig.amount(item, BaseService.incomeOf(profile), profile.trainLevel, PerksService.forceMult(profile))
end

-- Donne le produit d'un coup, sans aucune attente. Jamais moins que la quantité annoncée avant l'achat.
local function deliver(player: Player, profile: Profile, item: Item)
	local quote = quotes[player] and quotes[player][item.key] or 0
	local amount: number? = nil
	if item.kind == "money" then
		amount = math.max(quote, amountOf(profile, item))
		profile.money += amount
	elseif item.kind == "force" then
		amount = math.max(quote, amountOf(profile, item))
		TrainingService.give(player, profile, amount)
	elseif item.kind == "egg" then
		GachaService.openPaid(player, profile, item.egg :: string, item.count or 1)
	else
		error("[Robux] article sans livraison : " .. item.key)
	end
	if quotes[player] then
		quotes[player][item.key] = nil
	end
	Remotes.Robux:FireClient(player, "granted", { key = item.key, amount = amount })
end

-- Le profil d'un joueur présent, une fois chargé (nil s'il part ou si c'est trop long)
local function loadedProfile(player: Player): Profile?
	local t0 = os.clock()
	while player.Parent and os.clock() - t0 < 30 do
		if player:GetAttribute("Loaded") == true then
			return PlayerDataService.get(player)
		end
		task.wait(0.25)
	end
	return nil
end

local function onReceipt(receipt: any): Enum.ReceiptDecision
	local item = RobuxConfig.productById[receipt.ProductId] or (STUDIO and RobuxConfig.byKey[receipt.TestKey] or nil)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not item then
		warn("[Robux] reçu d'un produit inconnu :", receipt.ProductId)
		return NOT_YET
	end
	local profile = player and loadedProfile(player)
	if not player or not profile or not PlayerDataService.isSaving(player) then
		return NOT_YET -- absent, ou profil qui ne sera pas sauvegardé : Roblox représentera ce reçu
	end
	if not PlayerDataService.hasReceipt(profile, receipt.PurchaseId) then
		local ok, err = pcall(deliver, player, profile, item)
		if not ok then
			warn("[Robux] livraison ratée :", item.key, err)
			return NOT_YET
		end
		PlayerDataService.markReceipt(profile, receipt.PurchaseId)
		PlayerDataService.changed(player)
	end
	return if PlayerDataService.save(player) then PROCESSED else NOT_YET
end

------------------------------------------------------------------ passes
-- Lancers super chanceux du VIP : une fois par jour (même jour que les quêtes), gardés s'ils ne servent pas
local function vipDaily(player: Player)
	local profile = PlayerDataService.get(player)
	local today = DailyService.today()
	if not profile or not PerksService.owned(profile).vip or profile.vipDay >= today then
		return
	end
	local n = EconomyConfig.PERKS.VIP.lucky
	profile.vipDay = today
	profile.superLuck += n
	PlayerDataService.changed(player)
	notify(player, string.format("VIP : tes %d lancers super chanceux du jour sont là !", n), GOLD)
end

local function giveHypercar(player: Player, profile: Profile, arrival: boolean)
	for _, owned in profile.cars do
		if owned.carId == RobuxConfig.HYPERCAR then
			return
		end
	end
	profile.serial += 1
	local _, where = GarageService.add(profile, profile.serial, RobuxConfig.HYPERCAR)
	PlayerDataService.changed(player)
	if arrival and where ~= "garage" then
		BaseService.playArrival(player, RobuxConfig.HYPERCAR)
	else
		BaseService.refresh(player)
	end
end

local function setPass(player: Player, item: Item, bought: boolean)
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	PerksService.set(player, item.key, true)
	if item.key == "hyper" then
		giveHypercar(player, profile, bought)
	elseif item.key == "vip" then
		vipDaily(player)
	end
	if bought then
		Remotes.Robux:FireClient(player, "granted", { key = item.key })
	end
end

-- Demande à Roblox si le joueur a le passe. untilOwned : juste après un achat, un « non » peut être une vieille réponse
-- gardée en mémoire : on redemande.
local function checkPass(player: Player, item: Item, delays: { number }, untilOwned: boolean)
	for _, delay in delays do
		if delay > 0 then
			task.wait(delay)
		end
		if not player.Parent then
			return
		end
		local ok, owned = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.id)
		end)
		if ok and owned then
			setPass(player, item, untilOwned)
			return
		elseif ok and not untilOwned then
			return
		end
	end
	if untilOwned then
		notify(player, item.name .. " arrive : Roblox n'a pas encore confirmé l'achat. Reviens dans une minute.", ORANGE)
	end
end

------------------------------------------------------------------ hasard payant
local function checkPolicy(player: Player)
	local allowed = false
	for try = 1, 3 do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and type(info) == "table" then
			allowed = info.ArePaidRandomItemsRestricted == false
			break
		end
		task.wait(2 ^ try)
	end
	if STUDIO and workspace:GetAttribute("RobuxTestRestricted") == true then -- Studio : essayer la boutique sans hasard payant
		allowed = false
	end
	if player.Parent then
		player:SetAttribute("PaidRandom", if allowed then true else nil)
	end
end

------------------------------------------------------------------ demandes du client
local function buy(player: Player, item: Item)
	local profile = PlayerDataService.get(player)
	if not profile or player:GetAttribute("Loaded") ~= true then
		return
	end
	if not RobuxConfig.sellable(item) then
		notify(player, item.name .. " : bientôt disponible !", GOLD)
		return
	end
	if item.random and player:GetAttribute("PaidRandom") ~= true then
		notify(player, "Cet article n'est pas disponible dans ta région.", ORANGE)
		return
	end
	if item.kind == "pass" and PerksService.has(player, item.key) then
		notify(player, "Tu as déjà " .. item.name .. ", pour toujours.", GOLD)
		return
	end
	if item.id == 0 then
		-- Studio, article pas encore créé sur Roblox
		notify(player, "[Studio] achat simulé : " .. item.name, GOLD)
		if item.kind == "pass" then
			setPass(player, item, true)
		else
			deliver(player, profile, item)
			PlayerDataService.changed(player)
		end
		return
	end
	if item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.id)
		return
	end
	if not PlayerDataService.isSaving(player) then
		notify(player, "Achat bloqué : ta partie n'est pas sauvegardée en ce moment. Reviens dans le jeu et réessaie.", ORANGE)
		return
	end
	local mine = quotes[player] or {}
	quotes[player] = mine
	mine[item.key] = amountOf(profile, item)
	MarketplaceService:PromptProductPurchase(player, item.id)
end

function RobuxService.init()
	local ok, err = pcall(function()
		MarketplaceService:BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, onReceipt)
	end)
	if not ok then
		warn("[Robux] réception des achats impossible :", err)
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		local item = RobuxConfig.passById[passId]
		-- ce signal peut être imité par un tricheur : on ne le croit pas, on redemande à Roblox
		if item and bought and not PerksService.has(player, item.key) then
			checkPass(player, item, { 0, 2, 5, 10, 20 }, true)
		end
	end)
	Remotes.Robux.OnServerEvent:Connect(function(player: Player, action: any, key: any)
		local item = if type(key) == "string" then RobuxConfig.byKey[key] else nil
		local now = os.clock()
		if action ~= "buy" or not item or now - (lastBuy[player] or 0) < BUY_INTERVAL then
			return
		end
		lastBuy[player] = now
		buy(player, item)
	end)
	task.spawn(function()
		while true do
			task.wait(20)
			for _, player in Players:GetPlayers() do
				vipDaily(player) -- un nouveau jour commence pendant la partie
			end
		end
	end)
end

-- Profil chargé : droits du joueur et passes déjà achetés (sans bloquer son arrivée)
function RobuxService.onLoaded(player: Player)
	task.spawn(checkPolicy, player)
	for _, item in RobuxConfig.PASSES do
		if item.id ~= 0 then
			task.spawn(checkPass, player, item, { 0, 3, 10, 30 }, false)
		end
	end
end

function RobuxService.onLeave(player: Player)
	lastBuy[player] = nil
	quotes[player] = nil
end

-- Studio : tests des reçus (rejoués, sauvegarde en panne…) et de la règle du hasard payant
RobuxService._onReceipt = onReceipt
RobuxService._checkPolicy = checkPolicy
RobuxService._vipDaily = vipDaily

return RobuxService
