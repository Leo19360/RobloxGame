--!strict
-- Boutique Robux : passes (achetés une fois, gardés pour toujours) et produits (achetables plusieurs fois).
-- id     : numéro du passe ou du produit sur Roblox ; 0 = pas encore créé (« BIENTÔT » dans le jeu publié, achat simulé dans Studio).
-- price  : prix prévu en Robux. Il sert à créer l'article et à l'afficher dans Studio ; en jeu, le vrai prix est toujours
--          demandé à Roblox (il peut changer selon le pays).
-- random : l'article touche au hasard (œuf, chance, argent qui peut payer un œuf). Il est caché aux joueurs à qui Roblox
--          l'interdit (PolicyService, attribut PaidRandom posé par RobuxService) et ses chances sont affichées avant l'achat.
-- Quantités : EconomyConfig (PERKS, ROBUX). Achats : server/Services/RobuxService. Fenêtre : RobuxController.

local RunService = game:GetService("RunService")

local EconomyConfig = require(script.Parent.EconomyConfig)
local HudIcons = require(script.Parent.HudIcons)
local PilotConfig = require(script.Parent.PilotConfig)
local TrainingConfig = require(script.Parent.TrainingConfig)

local C = Color3.fromRGB
local PERKS, R = EconomyConfig.PERKS, EconomyConfig.ROBUX

export type Item = {
	key: string, -- identifiant stable (jamais renommé : il sert de clé partout)
	kind: string, -- pass | money | force | egg | season
	id: number,
	price: number,
	name: string,
	lines: { string }, -- ce que ça donne (affiché tel quel)
	icon: string,
	color: Color3,
	random: boolean?,
	seconds: number?, -- argent : secondes de revenu
	min: number?, -- argent : jamais moins
	minutes: number?, -- Force : minutes de tir à la corde
	egg: string?, -- œuf spécial (PilotConfig.PAID_EGGS)
	count: number?, -- nombre d'œufs
}

local RobuxConfig = {}

-- Voiture donnée avec le passe « hyper » (CarConfig, voitures à part)
RobuxConfig.HYPERCAR = "olympe_v16"

local function percent(mult: number): string
	return string.format("+%d %%", math.floor((mult - 1) * 100 + 0.5))
end

------------------------------------------------------------------ passes
RobuxConfig.PASSES = {
	{
		key = "vip", kind = "pass", id = 0, price = 349, name = "VIP", icon = HudIcons.shop.vip, color = C(255, 190, 40), random = true,
		lines = {
			percent(PERKS.VIP.money) .. " d'argent, de Force et de chance",
			string.format("%d lancers super chanceux par jour (chance ×%d)", PERKS.VIP.lucky, PERKS.SUPER_LUCK),
			"Étiquette VIP dans le tchat",
		},
	},
	{
		key = "hyper", kind = "pass", id = 0, price = 499, name = "Olympe V16", icon = HudIcons.tiles.GarageButton, color = C(60, 130, 255),
		lines = {
			string.format("Rapporte %s fois ta meilleure voiture", (tostring(EconomyConfig.SPECIAL_CARS.hyper.share):gsub("%.", ","))),
			string.format("Roule %d %% plus vite que ta meilleure zone", math.floor(EconomyConfig.SPECIAL_CARS.hyper.speed * 100 + 0.5)),
			"Se peint et se règle à l'atelier",
		},
	},
	{ key = "money2", kind = "pass", id = 0, price = 199, name = "Argent ×2", icon = HudIcons.shop.money2, color = C(60, 200, 90), lines = { "Revenu de ta base et vente des voitures doublés" } },
	{ key = "force2", kind = "pass", id = 0, price = 149, name = "Force ×2", icon = HudIcons.shop.force2, color = C(255, 125, 45), lines = { "Chaque traction du tir à la corde compte double" } },
	{ key = "luck2", kind = "pass", id = 0, price = 249, name = "Chance ×2", icon = HudIcons.shop.luck2, color = C(60, 210, 150), random = true, lines = { "Chance doublée à tous tes lancers" } },
	{ key = "auto", kind = "pass", id = 0, price = 149, name = "Lancer auto", icon = HudIcons.shop.auto, color = C(150, 90, 255), lines = { "Lance tout seul, garde les meilleures voitures" } },
	-- vendu à côté des œufs de la base (EggHud) ; il touche au hasard : les chances de l'œuf sont affichées à côté
	{ key = "egg3", kind = "pass", id = 0, price = 199, name = "Ouverture ×3", icon = HudIcons.shop.egg, color = C(225, 70, 190), random = true, lines = { "Ouvre 3 œufs de ta base d'un coup" } },
} :: { Item }

------------------------------------------------------------------ produits
RobuxConfig.PRODUCTS = {} :: { Item }
local function product(item: Item)
	table.insert(RobuxConfig.PRODUCTS, item)
end

local MONEY = { { 49, "Liasse de billets" }, { 99, "Pile de billets" }, { 249, "Sac d'argent" }, { 699, "Coffre d'argent" } }
for i, pack in R.MONEY do
	product({ key = "money_" .. i, kind = "money", id = 0, price = MONEY[i][1] :: number, name = MONEY[i][2] :: string, lines = {}, icon = HudIcons.shop.cash[i], color = C(60, 200, 90), random = true, seconds = pack.seconds, min = pack.min })
end
local FORCE = { { 49, "Coup de pouce de Force" }, { 99, "Boost de Force" }, { 249, "Méga boost de Force" } }
for i, minutes in R.FORCE do
	product({ key = "force_" .. i, kind = "force", id = 0, price = FORCE[i][1] :: number, name = FORCE[i][2] :: string, lines = {}, icon = HudIcons.shop.force2, color = C(255, 125, 45), minutes = minutes })
end
local EGG_PRICES = { neon = { { 1, 79 }, { 3, 199 }, { 10, 599 } }, galaxie = { { 1, 149 }, { 3, 399 }, { 10, 1199 } } }
for _, egg in PilotConfig.PAID_EGGS do
	for _, pack in EGG_PRICES[egg.id] do
		product({ key = egg.id .. "_" .. pack[1], kind = "egg", id = 0, price = pack[2], name = egg.name .. " ×" .. pack[1], lines = {}, icon = "", color = egg.color, random = true, egg = egg.id, count = pack[1] })
	end
end
product({ key = "season", kind = "season", id = 0, price = 199, name = "Pass de combat premium", lines = { "Débloque la ligne premium de la saison en cours" }, icon = HudIcons.tiles.BattlePassButton, color = C(90, 190, 255) })

------------------------------------------------------------------ numéros Roblox
-- Passes et produits créés le 23/12/2026 (univers 10787541108). Un article créé ne se supprime pas : pour le retirer,
-- on le met hors vente sur Roblox. Clé absente ou 0 = pas encore créé.
local IDS: { [string]: number } = {
	vip = 2129380010, -- VIP, 349 R$
	hyper = 2130085561, -- Olympe V16, 499 R$
	money2 = 2132725188, -- Argent ×2, 199 R$
	force2 = 2132503710, -- Force ×2, 149 R$
	luck2 = 2130829219, -- Chance ×2, 249 R$
	auto = 2130649767, -- Lancer auto, 149 R$
	egg3 = 2132912568, -- Ouverture ×3, 199 R$ (créé le 24/12/2026)
	money_1 = 3750598703, -- Liasse de billets, 49 R$
	money_2 = 3750598714, -- Pile de billets, 99 R$
	money_3 = 3750598725, -- Sac d'argent, 249 R$
	money_4 = 3750598735, -- Coffre d'argent, 699 R$
	force_1 = 3750598744, -- Coup de pouce de Force, 49 R$
	force_2 = 3750598754, -- Boost de Force, 99 R$
	force_3 = 3750598763, -- Méga boost de Force, 249 R$
	neon_1 = 3750598774, -- Œuf Néon ×1, 79 R$
	neon_3 = 3750598791, -- Œuf Néon ×3, 199 R$
	neon_10 = 3750598804, -- Œuf Néon ×10, 599 R$
	galaxie_1 = 3750598812, -- Œuf Galaxie ×1, 149 R$
	galaxie_3 = 3750598827, -- Œuf Galaxie ×3, 399 R$
	galaxie_10 = 3750598842, -- Œuf Galaxie ×10, 1199 R$
	season = 3750598858, -- Pass de combat premium, 199 R$
}
------------------------------------------------------------------ accès
RobuxConfig.byKey = {} :: { [string]: Item }
RobuxConfig.passById = {} :: { [number]: Item }
RobuxConfig.productById = {} :: { [number]: Item }
for _, list in { RobuxConfig.PASSES, RobuxConfig.PRODUCTS } do
	for _, item in list do
		item.id = IDS[item.key] or item.id
		assert(not RobuxConfig.byKey[item.key], "RobuxConfig : clé en double " .. item.key)
		RobuxConfig.byKey[item.key] = item
		if item.id ~= 0 then
			(if item.kind == "pass" then RobuxConfig.passById else RobuxConfig.productById)[item.id] = item
		end
	end
end

-- Peut-on l'acheter ici ? (dans Studio, un article pas encore créé est simulé pour les tests)
function RobuxConfig.sellable(item: Item): boolean
	return item.id ~= 0 or RunService:IsStudio()
end

-- Argent ou Force que donne l'article à ce joueur, tout de suite. income : revenu de sa base ($/s) ; forceMult : son
-- multiplicateur de Force (attribut ForceMult). Même calcul pour l'affichage et pour le serveur.
function RobuxConfig.amount(item: Item, income: number, trainLevel: number, forceMult: number): number
	if item.kind == "money" then
		return math.floor(math.max(item.min or 0, (item.seconds or 0) * income))
	elseif item.kind == "force" then
		return math.floor(TrainingConfig.perMinute(trainLevel, forceMult) * (item.minutes or 0))
	end
	return 0
end

-- Un lot plus gros doit donner plus par Robux que le précédent (sinon c'est un piège)
local function ladder(items: { Item }, value: (Item) -> number)
	for i = 2, #items do
		assert(value(items[i]) / items[i].price > value(items[i - 1]) / items[i - 1].price, "RobuxConfig : le lot " .. items[i].key .. " donne moins par Robux que le précédent")
	end
end
local byKind: { [string]: { Item } } = {}
for _, item in RobuxConfig.PRODUCTS do
	local group = item.kind .. (item.egg or "")
	byKind[group] = byKind[group] or {}
	table.insert(byKind[group], item)
end
for group, items in byKind do
	ladder(items, function(item)
		return item.seconds or item.minutes or item.count or 0
	end)
	if group == "money" then
		ladder(items, function(item)
			return item.min or 0
		end)
	end
end

return RobuxConfig
