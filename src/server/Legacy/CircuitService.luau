--!strict
-- Circuit et garage : choisit les voitures qui roulent et celles exposées sur les podiums,
-- publie la liste sur le terrain (attributs) pour que chaque client anime les voitures localement,
-- ajoute les décors selon le niveau du circuit, et gère les actions du garage (vendre, exposer).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Circuit = require(Shared.Config.Circuit)
local Rarities = require(Shared.Config.Rarities)
local Cars = require(Shared.Config.Cars)
local Layout = require(Shared.Config.Layout)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local PlotService = require(script.Parent.PlotService)
local Economy = require(script.Parent.Economy)

local CircuitService = {}

local function rarityIndex(carId: string): number
	local car = Cars.byId[carId]
	return if car then Rarities.byId[car.rarity].index else 0
end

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

-- Décors du circuit selon le niveau : bordures (2), tribunes, éclairage, stand et drapeaux (3).
local function buildDecor(plot: PlotService.Plot, tier: number)
	local old = plot.folder:FindFirstChild("Decor")
	if old then
		old:Destroy()
	end
	if tier < 2 then
		return
	end
	local decor = Instance.new("Model")
	decor.Name = "Decor"
	local tc = Layout.trackCenter(plot.index)
	local outer = Layout.TRACK_OUTER
	-- Vibreurs rouges et blancs le long des lignes droites
	for _, side in { -1, 1 } do
		for i = 0, 9 do
			part(decor, { Name = "Curb", Size = Vector3.new(Layout.TRACK_STRAIGHT / 10, 0.4, 1.2),
				CFrame = CFrame.new(tc + Vector3.new(-Layout.TRACK_STRAIGHT / 2 + (i + 0.5) * Layout.TRACK_STRAIGHT / 10, 0.9, side * (outer + 0.6))),
				Color = if i % 2 == 0 then Color3.fromRGB(220, 40, 40) else Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic })
		end
	end
	if tier >= 3 then
		-- Tribune derrière la ligne droite avant
		for step = 0, 3 do
			part(decor, { Name = "Stand", Size = Vector3.new(44, 1.6, 3), CFrame = CFrame.new(tc + Vector3.new(0, 1.4 + step * 1.6, -outer - 4 - step * 3)),
				Color = Color3.fromRGB(60, 110, 200), Material = Enum.Material.SmoothPlastic })
		end
		part(decor, { Name = "StandRoof", Size = Vector3.new(46, 0.6, 14), CFrame = CFrame.new(tc + Vector3.new(0, 11, -outer - 8.5)),
			Color = Color3.fromRGB(240, 240, 245), Material = Enum.Material.Metal, Transparency = 0.2 })
		-- Pylônes d'éclairage aux quatre coins
		for _, c in { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1) } do
			local base = tc + Vector3.new(c.X * (Layout.TRACK_STRAIGHT / 2 + 16), 0, c.Z * (outer - 4))
			part(decor, { Name = "LightPole", Size = Vector3.new(1, 22, 1), CFrame = CFrame.new(base + Vector3.new(0, 11.6, 0)), Color = Color3.fromRGB(50, 50, 55), Material = Enum.Material.Metal })
			local lamp = part(decor, { Name = "Lamp", Size = Vector3.new(4, 1.5, 2), CFrame = CFrame.new(base + Vector3.new(0, 23, 0)), Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.Neon })
			local light = Instance.new("SpotLight")
			light.Face = Enum.NormalId.Bottom
			light.Range = 45
			light.Angle = 80
			light.Brightness = 2
			light.Parent = lamp
		end
		-- Drapeaux à damier
		for _, x in { -30, 30 } do
			part(decor, { Name = "FlagPole", Size = Vector3.new(0.4, 10, 0.4), CFrame = CFrame.new(tc + Vector3.new(x, 5.6, -outer - 1.5)), Color = Color3.fromRGB(200, 200, 200) })
			part(decor, { Name = "Flag", Size = Vector3.new(4, 2.5, 0.1), CFrame = CFrame.new(tc + Vector3.new(x + 2, 9.4, -outer - 1.5)), Color = Color3.fromRGB(20, 20, 20) })
		end
	end
	decor.Parent = plot.folder
end

-- Recalcule les voitures du circuit et des podiums d'un joueur.
function CircuitService.refresh(player: Player)
	local plot = PlotService.get(player)
	local profile = PlayerData.get(player)
	if not plot or not profile then
		return
	end
	local tier = Circuit.tierFor(profile.stats.captures)

	local byValue = table.clone(profile.garage)
	table.sort(byValue, function(a, b)
		local ra, rb = rarityIndex(a.carId), rarityIndex(b.carId)
		if ra ~= rb then
			return ra > rb
		end
		return a.value > b.value
	end)

	local showcase = {}
	for i = 1, math.min(Circuit.SHOWCASE, #byValue) do
		table.insert(showcase, byValue[i].carId)
	end

	-- Voitures choisies par le joueur, sinon les meilleures
	local running = {}
	for _, car in profile.garage do
		if car.shown and #running < tier.maxCars then
			table.insert(running, car.carId)
		end
	end
	-- Places restantes : les meilleures voitures non choisies
	for _, car in byValue do
		if #running >= tier.maxCars then
			break
		end
		if not car.shown then
			table.insert(running, car.carId)
		end
	end

	plot.folder:SetAttribute("Circuit", HttpService:JSONEncode(running))
	plot.folder:SetAttribute("Showcase", HttpService:JSONEncode(showcase))
	if plot.folder:GetAttribute("Tier") ~= tier.level then
		plot.folder:SetAttribute("Tier", tier.level)
		buildDecor(plot, tier.level)
	end
end

function CircuitService.clear(plotIndex: number)
	local plot = PlotService.plots[plotIndex]
	if not plot then
		return
	end
	plot.folder:SetAttribute("Circuit", "[]")
	plot.folder:SetAttribute("Showcase", "[]")
	plot.folder:SetAttribute("Tier", 1)
	buildDecor(plot, 1)
end

local function findCar(profile: PlayerData.Profile, uid: number): (number?, PlayerData.OwnedCar?)
	for i, car in profile.garage do
		if car.uid == uid then
			return i, car
		end
	end
	return nil, nil
end

local function onGarage(player: Player, action: unknown, arg: unknown)
	local profile = PlayerData.get(player)
	if not profile or type(action) ~= "string" then
		return
	end
	if action == "sell" and type(arg) == "number" then
		local i, car = findCar(profile, arg)
		if i and car then
			table.remove(profile.garage, i)
			profile.stats.sold += 1
			local got = Economy.addMoney(player, car.value, true)
			local def = Cars.byId[car.carId]
			Remotes.Notify:FireClient(player, string.format("%s vendue %s $", def and def.name or "Voiture", tostring(got)), Color3.fromRGB(120, 230, 120))
		end
	elseif action == "sellRarity" and type(arg) == "string" and Rarities.byId[arg] then
		local total, count = 0, 0
		for i = #profile.garage, 1, -1 do
			local car = profile.garage[i]
			local def = Cars.byId[car.carId]
			if def and def.rarity == arg and not car.shown then
				table.remove(profile.garage, i)
				total += car.value
				count += 1
			end
		end
		if count > 0 then
			profile.stats.sold += count
			local got = Economy.addMoney(player, total, true)
			Remotes.Notify:FireClient(player, string.format("%d voitures vendues : %s $", count, tostring(got)), Color3.fromRGB(120, 230, 120))
		end
	elseif action == "toggle" and type(arg) == "number" then
		local _, car = findCar(profile, arg)
		if car then
			if car.shown then
				car.shown = nil
			else
				local tier = Circuit.tierFor(profile.stats.captures)
				local count = 0
				for _, c in profile.garage do
					if c.shown then
						count += 1
					end
				end
				if count >= tier.maxCars then
					Remotes.Notify:FireClient(player, string.format("Ton circuit accepte %d voitures pour l'instant", tier.maxCars), Color3.fromRGB(255, 200, 80))
					return
				end
				car.shown = true
			end
			PlayerData.changed(player)
		end
	end
end

function CircuitService.init()
	Remotes.Garage.OnServerEvent:Connect(onGarage)

	-- Rafraîchit le circuit quand le profil change (regroupé)
	local pending: { [Player]: boolean } = {}
	PlayerData.Changed:Connect(function(player: Player)
		if pending[player] then
			return
		end
		pending[player] = true
		task.delay(0.5, function()
			pending[player] = nil
			if player.Parent then
				CircuitService.refresh(player)
			end
		end)
	end)

	PlotService.Changed:Connect(function(player: Player, plot)
		if plot then
			CircuitService.refresh(player)
		else
			for _, p in PlotService.plots do
				if not p.owner and p.folder:GetAttribute("Circuit") ~= "[]" then
					CircuitService.clear(p.index)
				end
			end
		end
	end)

	-- Prompts du garage et de l'atelier : ouvrent l'interface du propriétaire
	for _, plot in PlotService.plots do
		for _, name in { "GaragePrompt", "WinchPrompt" } do
			local prompt = plot.folder:FindFirstChild(name, true) :: ProximityPrompt?
			if prompt then
				prompt.Triggered:Connect(function(player)
					if plot.owner == player then
						Remotes.Notify:FireClient(player, if name == "GaragePrompt" then "@open:Garage" else "@open:Shop")
					else
						Remotes.Notify:FireClient(player, "Ce terrain appartient à " .. (plot.owner and plot.owner.DisplayName or "personne"), Color3.fromRGB(255, 200, 80))
					end
				end)
			end
		end
	end

	for _, plot in PlotService.plots do
		CircuitService.clear(plot.index)
	end
end

return CircuitService
