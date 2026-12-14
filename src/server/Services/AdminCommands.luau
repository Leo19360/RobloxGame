--!strict
-- Commandes propres au jeu dans le panneau admin Vantage (ServerScriptService.Vantage, modèle de la
-- boutique 137336461246137). Vantage gère les droits (Settings.Roles : créateur et Studio = Owner),
-- la modération, la barre de commande (;) et le panneau (F2) ; ici on n'ajoute que ce qui touche aux
-- données du jeu, en passant par AdminService (mêmes bornes, même journal serveur).

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarConfig = require(Shared.Config.CarConfig)
local HookConfig = require(Shared.Config.HookConfig)
local AdminConfig = require(Shared.Config.AdminConfig)
local RebirthConfig = require(Shared.Config.RebirthConfig)

local AdminService = require(script.Parent.AdminService)

local AdminCommands = {}

local P = { name = "player", type = "player" }

local function run(ctx: any, action: string, args: any): string
	local ok, msg = AdminService.call(ctx.actor, action, args)
	if not ok then
		error(msg, 0)
	end
	return msg
end

-- une commande sur un ou plusieurs joueurs (Vantage passe la liste des cibles)
local function each(action: string, build: (target: Player, ...any) -> any)
	return function(ctx: any, targets: any, ...: any): string
		local list = if type(targets) == "table" then targets else { targets }
		local out = {}
		for _, t in list do
			local args = build(t, ...)
			args.target = t.UserId
			table.insert(out, run(ctx, action, args))
		end
		return table.concat(out, " ; ")
	end
end

local function stat(name: string, action: string, label: string, max: number)
	return {
		name = name, category = "player", icon = "coins", harmful = false,
		desc = label .. " : ajoute (ou fixe avec set) la valeur d'un joueur",
		args = { P, { name = "value", type = "integer", min = -max, max = max, default = 1000 }, { name = "mode", type = "enum", options = { "add", "set" }, optional = true, default = "add" } },
		run = each(action, function(_t, value, mode)
			return { value = value, mode = if mode == "set" then "set" else "add" }
		end),
	}
end

local function carIds(): { string }
	local ids = {}
	for _, c in CarConfig.list do
		table.insert(ids, c.id)
	end
	table.sort(ids)
	return ids
end

local function hookIds(): { string }
	local ids = { "all" }
	for _, h in HookConfig.list do
		table.insert(ids, h.id)
	end
	return ids
end

local function commands(): { any }
	return {
		stat("cash", "money", "Argent", AdminConfig.MAX_MONEY),
		stat("force", "force", "Force", AdminConfig.MAX_FORCE),
		stat("tokens", "tokens", "Jetons de relance", AdminConfig.MAX_TOKENS),
		{ name = "trainlevel", category = "player", icon = "dumbbell", harmful = false, desc = "Fixe le palier d'entraînement de la colline",
			args = { P, { name = "level", type = "integer", min = 1, max = AdminConfig.MAX_TRAIN_LEVEL, default = 10 } },
			run = each("trainLevel", function(_t, v) return { value = v } end) },
		{ name = "rebirths", category = "player", icon = "refresh-cw", harmful = false, desc = "Fixe le nombre de renaissances",
			args = { P, { name = "count", type = "integer", min = 0, max = RebirthConfig.MAX, default = 1 } },
			run = each("rebirths", function(_t, v) return { value = v } end) },
		{ name = "givecar", category = "player", icon = "gift", harmful = false, desc = "Donne une voiture (id de CarConfig) au garage du joueur",
			args = { P, { name = "car", type = "enum", options = carIds() }, { name = "count", type = "integer", min = 1, max = AdminConfig.MAX_CARS_GRANT, optional = true, default = 1 } },
			run = each("giveCar", function(_t, car, count) return { carId = car, count = count or 1 } end) },
		{ name = "clearcars", category = "player", icon = "trash-2", desc = "Vide le garage du joueur",
			args = { P }, run = each("clearCars", function() return {} end) },
		{ name = "completeindex", category = "player", icon = "book", harmful = false, desc = "Débloque tout l'index des voitures",
			args = { P }, run = each("completeIndex", function() return {} end) },
		{ name = "givehook", category = "player", icon = "anchor", harmful = false, desc = "Donne un crochet (ou all pour tous)",
			args = { P, { name = "hook", type = "enum", options = hookIds() } },
			run = each("giveHook", function(_t, hook) return { hookId = hook, equip = true } end) },
		{ name = "resetdaily", category = "player", icon = "calendar", harmful = false, desc = "Remet à zéro la récompense du jour et les quêtes",
			args = { P }, run = each("resetDaily", function() return {} end) },
		{ name = "luck", category = "server", icon = "sparkles", desc = "Bonus de chance pour tout le serveur (x1 pour arrêter)",
			args = { { name = "mult", type = "enum", options = { "1", "2", "3", "5", "10" } }, { name = "minutes", type = "integer", min = 1, max = 240, optional = true, default = 15 } },
			run = function(ctx, mult, minutes) return run(ctx, "luck", { mult = tonumber(mult), minutes = minutes or 15 }) end },
		{ name = "grandprix", category = "server", icon = "flag", desc = "Lance un Grand Prix tout de suite",
			args = {}, run = function(ctx) return run(ctx, "race", {}) end },
		{ name = "newday", category = "server", icon = "sun", desc = "Passe au jour suivant (récompenses et quêtes)",
			args = {}, run = function(ctx) return run(ctx, "newDay", {}) end },
		{ name = "saveall", category = "server", icon = "save", desc = "Force la sauvegarde de tous les joueurs",
			args = {}, run = function(ctx) return run(ctx, "saveAll", {}) end },
		{ name = "showcase", category = "world", icon = "car", desc = "Pose une voiture devant toi pendant un moment",
			args = { { name = "car", type = "enum", options = carIds() } },
			run = function(ctx, car) return run(ctx, "showcase", { carId = car }) end },
	}
end

function AdminCommands.init()
	local folder = ServerScriptService:FindFirstChild("Vantage")
	if not folder then
		warn("[Admin] Vantage absent de ServerScriptService : pas de commandes du jeu dans le panneau")
		return
	end
	task.spawn(function()
		local Api = require(folder:WaitForChild("Api") :: ModuleScript) :: any
		Api.ready()
		for _, def in commands() do
			local ok, err = Api.registerCommand(def)
			if not ok then
				warn("[Admin] commande", def.name, "refusée :", err)
			end
		end
	end)
end

return AdminCommands
