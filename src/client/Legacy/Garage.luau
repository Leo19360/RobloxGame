--!strict
-- Garage (voitures possédées : tri, vente, choix des voitures du circuit) et Index (collection).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cars = require(Shared.Config.Cars)
local Rarities = require(Shared.Config.Rarities)
local Circuit = require(Shared.Config.Circuit)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)

local Garage = {}

local function rarityOf(carId: string): Rarities.Rarity
	local def = Cars.byId[carId]
	return Rarities.byId[def and def.rarity or "Common"]
end

------------------------------------------------------------------ Garage
local _, body = Hud.makeWindow("Garage", "Mon garage", Color3.fromRGB(70, 200, 100), Vector2.new(700, 470))
local sortMode = "rarity"

local toolbar = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = toolbar })
local sortButtons = {}
local info = Ui.label({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 42), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, Parent = body })
local best = Ui.label({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 66), Text = "", Font = Ui.BODY, RichText = true, TextColor3 = Color3.fromRGB(255, 220, 90), TextXAlignment = Enum.TextXAlignment.Left, Parent = body })
local scroll: ScrollingFrame = Ui.new("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 94), Size = UDim2.new(1, 0, 1, -94), BackgroundTransparency = 1,
	ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = body,
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

local function hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

local function refreshGarage(profile: any)
	if not profile then
		return
	end
	for _, c in scroll:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local list = table.clone(profile.garage)
	table.sort(list, function(a, b)
		if sortMode == "value" then
			return a.value > b.value
		elseif sortMode == "order" then
			return a.uid > b.uid
		end
		local ra, rb = rarityOf(a.carId).index, rarityOf(b.carId).index
		if ra ~= rb then
			return ra > rb
		end
		return a.value > b.value
	end)

	local tier = Circuit.tierFor(profile.stats.captures)
	local shown, total = 0, 0
	for _, car in profile.garage do
		total += car.value
		if car.shown then
			shown += 1
		end
	end
	info.Text = string.format("%d voitures · valeur %s · circuit %d/%d (%s)", #profile.garage, Ui.formatMoney(total), shown, tier.maxCars, tier.name)

	-- Meilleures trouvailles
	local top = table.clone(profile.garage)
	table.sort(top, function(a, b)
		return a.value > b.value
	end)
	local bests = {}
	for i = 1, math.min(3, #top) do
		local r = rarityOf(top[i].carId)
		table.insert(bests, string.format("<font color=\"%s\">%s</font> %s", hex(r.color), Cars.byId[top[i].carId].name, Ui.formatMoney(top[i].value)))
	end
	best.Text = if #bests > 0 then "Meilleures trouvailles : " .. table.concat(bests, "  ·  ") else "Lance ton crochet pour remplir ton garage !"

	for i, car in list do
		local def = Cars.byId[car.carId]
		local r = rarityOf(car.carId)
		local row = Ui.new("Frame", { Size = UDim2.new(1, -10, 0, 46), BackgroundColor3 = Ui.PANEL, LayoutOrder = i, Parent = scroll }, { Ui.corner(8) })
		Ui.new("Frame", { Size = UDim2.new(0, 8, 1, 0), BackgroundColor3 = r.color, Parent = row }, { Ui.corner(4) })
		Ui.label({ Size = UDim2.new(0.34, 0, 0, 24), Position = UDim2.fromOffset(16, 3), Text = def and def.name or car.carId, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		Ui.label({ Size = UDim2.new(0.34, 0, 0, 16), Position = UDim2.fromOffset(16, 27), Text = string.format("%s · #%d · %s", r.name, car.uid, os.date("%d/%m %H:%M", car.t)), Font = Ui.BODY, TextColor3 = r.color, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		Ui.label({ Size = UDim2.new(0.2, 0, 0, 26), Position = UDim2.new(0.38, 0, 0, 10), Text = Ui.formatMoney(car.value), TextColor3 = Color3.fromRGB(140, 240, 140), Parent = row })
		Ui.button({ Size = UDim2.new(0.18, 0, 0, 36), Position = UDim2.new(0.6, 0, 0, 5), Text = if car.shown then "Sur le circuit" else "Faire rouler",
			BackgroundColor3 = if car.shown then Color3.fromRGB(60, 140, 230) else Color3.fromRGB(80, 85, 105), Parent = row }, function()
			Remotes.Garage:FireServer("toggle", car.uid)
		end)
		Ui.button({ Size = UDim2.new(0.19, 0, 0, 36), Position = UDim2.new(0.8, 0, 0, 5), Text = "Vendre", BackgroundColor3 = Color3.fromRGB(255, 140, 30), Parent = row }, function()
			Remotes.Garage:FireServer("sell", car.uid)
		end)
	end
end

for _, mode in { { "rarity", "Rareté" }, { "value", "Valeur" }, { "order", "Ordre" } } do
	sortButtons[mode[1]] = Ui.button({ Text = mode[2], Size = UDim2.fromOffset(110, 36), BackgroundColor3 = Color3.fromRGB(80, 85, 105), Parent = toolbar }, function()
		sortMode = mode[1]
		for id, b in sortButtons do
			b.BackgroundColor3 = if id == sortMode then Color3.fromRGB(70, 200, 100) else Color3.fromRGB(80, 85, 105)
		end
		refreshGarage(State.profile)
	end)
end
sortButtons.rarity.BackgroundColor3 = Color3.fromRGB(70, 200, 100)
for _, rid in { "Common", "Uncommon" } do
	Ui.button({ Text = "Vendre les " .. string.lower(Rarities.byId[rid].name) .. "s", Size = UDim2.fromOffset(170, 36), BackgroundColor3 = Color3.fromRGB(200, 90, 40), Parent = toolbar }, function()
		Remotes.Garage:FireServer("sellRarity", rid)
	end)
end

State.observe(function(profile)
	if Hud.isOpen("Garage") then
		refreshGarage(profile)
	end
end)

------------------------------------------------------------------ Index
local _, indexBody = Hud.makeWindow("Index", "Index des voitures", Color3.fromRGB(255, 190, 30), Vector2.new(700, 470))
local counter = Ui.label({ Size = UDim2.new(1, 0, 0, 26), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Parent = indexBody })
local grid: ScrollingFrame = Ui.new("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 1, -32), BackgroundTransparency = 1,
	ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = indexBody,
})
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(152, 74), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })

local function refreshIndex(profile: any)
	if not profile then
		return
	end
	for _, c in grid:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local found = 0
	for i, def in Cars.list do
		local r = Rarities.byId[def.rarity]
		local count = profile.index[def.id] or 0
		local known = count > 0
		if known then
			found += 1
		end
		local card = Ui.new("Frame", { BackgroundColor3 = if known then Ui.PANEL else Color3.fromRGB(30, 31, 40), LayoutOrder = r.index * 100 + i, Parent = grid }, { Ui.corner(10), Ui.stroke(if known then r.color else Color3.fromRGB(60, 60, 70), 2) })
		local name = if known then def.name elseif def.secret then "??? (secret)" elseif def.event then "??? (événement)" else "???"
		Ui.label({ Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 6), Text = name, TextColor3 = if known then Ui.WHITE else Color3.fromRGB(130, 130, 145), Parent = card })
		Ui.label({ Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, 40), Text = r.name .. (if known then (" · x" .. count) else ""), Font = Ui.BODY, TextColor3 = r.color, Parent = card })
	end
	counter.Text = string.format("Découvertes : %d / %d", found, #Cars.list)
end

State.observe(function(profile)
	if Hud.isOpen("Index") then
		refreshIndex(profile)
	end
end)

Hud.addMenuButton("Garage", Color3.fromRGB(70, 200, 100), 2, function()
	refreshGarage(State.profile)
	Hud.openPanel("Garage")
end)
Hud.registerOpener("Garage", function()
	refreshGarage(State.profile)
	Hud.openPanel("Garage")
end)
Hud.addMenuButton("Index", Color3.fromRGB(255, 190, 30), 3, function()
	refreshIndex(State.profile)
	Hud.openPanel("Index")
end)

Garage.refreshGarage = refreshGarage
return Garage
