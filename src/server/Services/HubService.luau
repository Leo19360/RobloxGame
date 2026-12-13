--!strict
-- Hub central : panneaux (classements, récompense du jour, événements, probabilités),
-- récompenses quotidiennes, cycle d'événements, classement mondial (OrderedDataStore) et voyages.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Daily = require(Shared.Config.Daily)
local Events = require(Shared.Config.Events)
local Layout = require(Shared.Config.Layout)
local Rarities = require(Shared.Config.Rarities)
local Zones = require(Shared.Config.Zones)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local PlotService = require(script.Parent.PlotService)

local HubService = {}

-- Classement mondial : meilleure prise (valeur) par joueur. À enregistrer dans le Creator Hub
-- pour l'afficher aussi dans les onglets Amis / Monde de la liste des joueurs.
local LEADERBOARD_STORE = "BestCatch_v1"
local bestStore: OrderedDataStore? = nil
pcall(function()
	bestStore = DataStoreService:GetOrderedDataStore(LEADERBOARD_STORE)
end)

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- Un panneau du hub orienté vers le centre, avec un titre et un texte modifiable.
local function board(parent: Instance, position: Vector3, size: Vector2, title: string, color: Color3): TextLabel
	local cf = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	local b = part(parent, { Name = "Board", Size = Vector3.new(size.X, size.Y, 1), CFrame = cf, Color = Color3.fromRGB(28, 30, 40), Material = Enum.Material.SmoothPlastic })
	part(parent, { Name = "Frame", Size = Vector3.new(size.X + 1, size.Y + 1, 0.8), CFrame = cf * CFrame.new(0, 0, 0.2), Color = color, Material = Enum.Material.Neon })
	for _, x in { -size.X / 2 + 1, size.X / 2 - 1 } do
		part(parent, { Name = "Leg", Size = Vector3.new(1, position.Y - size.Y / 2, 1), CFrame = cf * CFrame.new(x, -size.Y / 2 - (position.Y - size.Y / 2) / 2, 0.6), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Metal })
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = b
	local header = Instance.new("TextLabel")
	header.BackgroundColor3 = color
	header.Size = UDim2.fromScale(1, 0.16)
	header.Font = Enum.Font.FredokaOne
	header.TextScaled = true
	header.TextColor3 = Color3.new(1, 1, 1)
	header.Text = title
	header.Parent = gui
	local body = Instance.new("TextLabel")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromScale(0.04, 0.19)
	body.Size = UDim2.fromScale(0.92, 0.78)
	body.Font = Enum.Font.GothamBold
	body.TextScaled = true
	body.TextColor3 = Color3.new(1, 1, 1)
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.RichText = true
	body.Text = "..."
	body.Parent = gui
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 40
	constraint.Parent = body
	return body
end

local function hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

local function money(n: number): string
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (s:gsub("^ ", "")) .. " $"
end

------------------------------------------------------------------ Récompense du jour
local function claimDaily(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local now = os.time()
	local wait = Daily.COOLDOWN - (now - profile.lastDaily)
	if wait > 0 then
		Remotes.Notify:FireClient(player, string.format("Prochaine récompense dans %dh%02d", wait // 3600, (wait % 3600) // 60), Color3.fromRGB(255, 200, 80))
		return
	end
	local day = Daily.nextDay(profile.lastDaily, profile.dailyStreak, now)
	local reward = Daily.rewards[day]
	profile.lastDaily = now
	profile.dailyStreak = day
	if reward.money > 0 then
		Economy.addMoney(player, reward.money, false)
	end
	if reward.lucky > 0 then
		Economy.addBoost(player, "lucky", reward.lucky)
	end
	if reward.double > 0 then
		Economy.addBoost(player, "money", reward.double)
	end
	PlayerData.changed(player)
	Remotes.Notify:FireClient(player, string.format("Récompense du jour %d : %s", day, reward.text), Color3.fromRGB(255, 220, 90))
end

------------------------------------------------------------------ Voyages
local function travel(player: Player, kind: unknown, arg: unknown)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root or player:GetAttribute("Training") then
		return
	end
	local target: CFrame? = nil
	if kind == "hub" then
		target = CFrame.new(0, 5, 25)
	elseif kind == "plot" then
		local plot: PlotService.Plot? = nil
		if arg == nil then
			plot = PlotService.get(player)
		elseif type(arg) == "number" then
			local other = Players:GetPlayerByUserId(arg)
			plot = other and PlotService.get(other)
		end
		if plot then
			-- Devant le terrain, face au circuit (on peut visiter, pas modifier)
			local p = plot.center + Vector3.new(0, 5, -Layout.PLOT_SIZE / 2 + 8)
			target = CFrame.lookAt(p, plot.center + Vector3.new(0, 5, 0))
		end
	elseif kind == "zone" and type(arg) == "number" and Zones.list[arg] then
		local zone = Zones.list[arg]
		local profile = PlayerData.get(player)
		if not profile then
			return
		end
		local cx = Layout.zoneCenterX(arg)
		if profile and profile.force >= zone.force then
			local p = Layout.padPosition(arg, 2) + Vector3.new(0, 4, 0)
			target = CFrame.lookAt(p, p + Vector3.new(0, 0, -1))
		else
			-- Casse verrouillée : on dépose le joueur devant la porte
			target = CFrame.new(cx, 5, Layout.DECK_BACK_Z + 30)
			Remotes.Notify:FireClient(player, string.format("%s : %d Force requise", zone.name, zone.force), Color3.fromRGB(255, 90, 70))
		end
	end
	if target then
		character:PivotTo(target)
	end
end

------------------------------------------------------------------ Classements
local globalTop: { { name: string, value: number } } = {}

local function updateGlobal()
	local store = bestStore
	if not store then
		return
	end
	-- Écrit les meilleures prises des joueurs présents, puis lit le top 10
	for _, player in Players:GetPlayers() do
		local profile = PlayerData.get(player)
		if profile and PlayerData.isSaving(player) and profile.stats.bestValue > 0 then
			pcall(function()
				store:SetAsync("User_" .. player.UserId, profile.stats.bestValue, { player.UserId })
			end)
		end
	end
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, 10)
	end)
	if not ok or not pages then
		return
	end
	local top = {}
	for _, entry in (pages :: DataStorePages):GetCurrentPage() do
		local id = tonumber(string.match(entry.key, "%d+"))
		local name = "?"
		if id then
			local okName, result = pcall(function()
				return Players:GetNameFromUserIdAsync(id)
			end)
			if okName then
				name = result
			end
		end
		table.insert(top, { name = name, value = entry.value })
	end
	globalTop = top
end

local function serverBoardText(): string
	local rows = {}
	for _, player in Players:GetPlayers() do
		local profile = PlayerData.get(player)
		if profile then
			table.insert(rows, { name = player.DisplayName, rarity = profile.stats.bestRarity, value = profile.stats.bestValue })
		end
	end
	table.sort(rows, function(a, b)
		if a.rarity ~= b.rarity then
			return a.rarity > b.rarity
		end
		return a.value > b.value
	end)
	local lines = { "<b>Ce serveur : plus rares prises</b>" }
	for i = 1, math.min(5, #rows) do
		local r = rows[i]
		local rarity = Rarities.list[r.rarity]
		table.insert(lines, string.format("%d. %s  <font color=\"%s\">%s</font>  %s", i, r.name,
			if rarity then hex(rarity.color) else "#FFFFFF", if rarity then rarity.name else "-", money(r.value)))
	end
	table.insert(lines, "")
	table.insert(lines, "<b>Monde : meilleure prise</b>")
	if #globalTop == 0 then
		table.insert(lines, "(sauvegarde inactive dans Studio)")
	end
	for i = 1, math.min(5, #globalTop) do
		table.insert(lines, string.format("%d. %s  %s", i, globalTop[i].name, money(globalTop[i].value)))
	end
	return table.concat(lines, "\n")
end

local function oddsText(): string
	local lines = {}
	for _, zone in Zones.list do
		local parts = {}
		for i, w in zone.weights do
			table.insert(parts, string.format("<font color=\"%s\">%s%%</font>", hex(Rarities.list[i].color), tostring(w)))
		end
		table.insert(lines, string.format("<b>%s</b> (%d Force) : %s", zone.name, zone.force, table.concat(parts, " · ")))
	end
	table.insert(lines, "Commun · Peu commun · Rare · Épique · Légendaire · Mythique")
	table.insert(lines, "La Chance augmente les raretés hautes, sans rien garantir.")
	return table.concat(lines, "\n")
end

------------------------------------------------------------------ Événements
local function eventLoop(eventBody: TextLabel)
	local index = 0
	workspace:SetAttribute("NextEventAt", workspace:GetServerTimeNow() + 60)
	task.spawn(function()
		while true do
			local now = workspace:GetServerTimeNow()
			local nextAt = workspace:GetAttribute("NextEventAt") :: number
			if now >= nextAt then
				index = index % #Events.list + 1
				local event = Events.list[index]
				workspace:SetAttribute("EventId", event.id)
				workspace:SetAttribute("EventEnds", now + Events.DURATION)
				workspace:SetAttribute("NextEventAt", now + Events.DURATION + Events.INTERVAL)
				Remotes.Notify:FireAllClients("Événement : " .. event.name .. " ! " .. event.description, Color3.fromRGB(255, 220, 90))
			end
			local current = Events.current()
			if current then
				local left = (workspace:GetAttribute("EventEnds") :: number) - now
				eventBody.Text = string.format("<b><font color=\"#FFD84A\">EN COURS : %s</font></b>\n%s\nFin dans %d:%02d", current.name, current.description, left // 60, math.floor(left % 60))
			else
				local left = nextAt - now
				local nextEvent = Events.list[index % #Events.list + 1]
				eventBody.Text = string.format("Prochain événement : <b>%s</b>\n%s\nDans %d:%02d\n\nRécompense du jour, boosts et voitures secrètes : bonne chasse !",
					nextEvent.name, nextEvent.description, left // 60, math.floor(left % 60))
			end
			task.wait(1)
		end
	end)
end

function HubService.build(map: Instance)
	local hub = map:FindFirstChild("Hub") or map
	local boards = Instance.new("Folder")
	boards.Name = "Boards"
	boards.Parent = hub

	local leaderBody = board(boards, Vector3.new(-42, 9, 34), Vector2.new(24, 14), "CLASSEMENTS", Color3.fromRGB(90, 140, 255))
	local eventBody = board(boards, Vector3.new(-46, 9, -24), Vector2.new(22, 12), "ÉVÉNEMENTS", Color3.fromRGB(255, 120, 30))
	local oddsBody = board(boards, Vector3.new(46, 9, -24), Vector2.new(26, 13), "PROBABILITÉS", Color3.fromRGB(160, 90, 255))
	local dailyBody = board(boards, Vector3.new(42, 9, 34), Vector2.new(20, 12), "RÉCOMPENSE DU JOUR", Color3.fromRGB(70, 200, 100))
	oddsBody.Text = oddsText()
	dailyBody.Text = "Reviens chaque jour : la récompense grandit avec ta série (7 jours).\n\nAppuie sur le coffre pour réclamer !"

	-- Coffre de la récompense quotidienne
	local chest = part(boards, { Name = "DailyChest", Size = Vector3.new(6, 4, 4), CFrame = CFrame.new(36, 3, 28), Color = Color3.fromRGB(255, 190, 30), Material = Enum.Material.SmoothPlastic })
	part(boards, { Name = "ChestLid", Size = Vector3.new(6.2, 1.2, 4.2), CFrame = CFrame.new(36, 5.6, 28), Color = Color3.fromRGB(200, 120, 30), Material = Enum.Material.Wood })
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Réclamer"
	prompt.ObjectText = "Récompense du jour"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = chest
	prompt.Triggered:Connect(claimDaily)

	eventLoop(eventBody)

	task.spawn(function()
		while true do
			task.spawn(updateGlobal)
			for _ = 1, 6 do
				leaderBody.Text = serverBoardText()
				task.wait(10)
			end
		end
	end)
end

function HubService.init()
	Remotes.Daily.OnServerEvent:Connect(claimDaily)
	local lastTravel: { [Player]: number } = {}
	Remotes.Travel.OnServerEvent:Connect(function(player, kind, arg)
		local now = os.clock()
		if now - (lastTravel[player] or 0) < 2 then
			return
		end
		lastTravel[player] = now
		travel(player, kind, arg)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastTravel[player] = nil
	end)
end

return HubService
