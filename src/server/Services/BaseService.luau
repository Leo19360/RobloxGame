--!strict
-- Bases des joueurs : attribution d'une base libre, panneau du propriétaire, voitures sur le circuit,
-- arrivée d'une voiture gardée, revenu passif. Niveaux de la base : BaseUpgradeService.
-- Les voitures du circuit sont des modèles créés ici avec leur place sur la boucle (attribut S0) ;
-- chaque client les fait rouler (RacetrackController) : mouvement contrôlé, sans physique.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WorldLayout = require(Shared.WorldLayout)
local TrackPath = require(Shared.TrackPath)
local CarFactory = require(Shared.CarFactory)
local CarStats = require(Shared.CarStats)

local PlayerDataService = require(script.Parent.PlayerDataService)
local PerksService = require(script.Parent.PerksService)

local BaseService = {}

local bases: { Model } = {}
local owners: { [Player]: number } = {}
local pendingRefresh: { [Player]: boolean } = {}

function BaseService.init(baseModels: { Model })
	bases = baseModels
	task.spawn(function()
		while true do
			task.wait(GameConfig.INCOME_INTERVAL)
			for player in owners do
				BaseService.payIncome(player)
			end
		end
	end)
end

local function setOwnerText(base: Model, text: string)
	local sign = base:FindFirstChild("OwnerSign", true)
	if not sign then
		return
	end
	for _, gui in sign:GetChildren() do
		if gui:IsA("SurfaceGui") then
			local label = gui:FindFirstChildOfClass("TextLabel")
			if label then
				label.Text = text
			end
		end
	end
end

function BaseService.assign(player: Player): number?
	for i, base in bases do
		if (base:GetAttribute("Owner") :: number) == 0 then
			base:SetAttribute("Owner", player.UserId)
			owners[player] = i
			player:SetAttribute("BaseIndex", i)
			setOwnerText(base, "Base de " .. player.DisplayName)
			return i
		end
	end
	warn("[BaseService] Aucune base libre pour", player.Name)
	return nil
end

function BaseService.release(player: Player)
	local i = owners[player]
	if not i then
		return
	end
	owners[player] = nil
	local base = bases[i]
	base:SetAttribute("Owner", 0)
	setOwnerText(base, "Base libre")
	for _, name in { "Cars", "Pilots" } do
		local f = base:FindFirstChild(name)
		if f then
			f:ClearAllChildren()
		end
	end
end

function BaseService.baseOf(player: Player): Model?
	local i = owners[player]
	return if i then bases[i] else nil
end

-- Revenu passif total d'un joueur (voitures posées sur la base) × renaissances × pilotes équipés × passes.
function BaseService.incomeOf(profile: PlayerDataService.Profile): number
	local total = 0
	for _, owned in profile.cars do
		if owned.b or not GameConfig.INCOME_ONLY_IN_BASE then
			total += CarStats.income(owned, profile.cars)
		end
	end
	return total * PerksService.moneyMult(profile)
end

function BaseService.payIncome(player: Player)
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	-- boost d'argent du serveur lancé depuis le panneau admin (AdminService, attribut ServerMoneyBoost)
	local boost = workspace:GetAttribute("ServerMoneyBoost")
	local income = BaseService.incomeOf(profile) * GameConfig.INCOME_INTERVAL * (if type(boost) == "number" and boost > 1 then boost else 1)
	if income > 0 then
		profile.money += income
		profile.stats.earned += income
		PlayerDataService.track(player, "earn", income)
		player:SetAttribute("Money", profile.money)
	end
end

-- Reconstruit les voitures visibles de la base : seulement celles que le joueur a posées sur sa base
-- (GarageService, places selon le niveau de la base). Elles roulent toutes sur le circuit.
local function rebuild(player: Player)
	local base = BaseService.baseOf(player)
	local profile = PlayerDataService.get(player)
	if not base or not profile then
		return
	end
	local folder = base:FindFirstChild("Cars") :: Folder
	folder:ClearAllChildren()
	local sorted = {}
	for _, owned in profile.cars do
		if owned.b then
			table.insert(sorted, owned)
		end
	end
	table.sort(sorted, function(a, b)
		local ra, rb = CarStats.rank(a, profile.cars), CarStats.rank(b, profile.cars)
		if ra ~= rb then
			return ra > rb
		end
		return a.uid < b.uid
	end)
	local baseCf = (base:GetAttribute("Pivot") :: CFrame)
	local onTrack = #sorted
	local path = TrackPath.get(profile.baseLevel)
	local loop = path.length
	local now = workspace:GetServerTimeNow()
	for i = 1, onTrack do
		local model = CarFactory.build(sorted[i].carId, false, true, CarStats.look(sorted[i]))
		model.Name = "TrackCar"
		local s0 = (i - 1) * loop / onTrack
		local speed = CarStats.track(sorted[i], profile.cars) -- selon la zone, la rareté et le moteur ; les plus rapides doublent
		model:SetAttribute("S0", s0)
		model:SetAttribute("Speed", speed)
		model:SetAttribute("Base", base:GetAttribute("Index"))
		model:PivotTo(baseCf * TrackPath.carLocal(path, s0 + speed * now))
		model.Parent = folder
	end
	base:SetAttribute("CarCount", #profile.cars)
end

-- Demande de mise à jour (regroupée : une reconstruction par frame au plus).
function BaseService.refresh(player: Player)
	if pendingRefresh[player] then
		return
	end
	pendingRefresh[player] = true
	task.defer(function()
		pendingRefresh[player] = nil
		if player.Parent then
			rebuild(player)
		end
	end)
end

-- Effet d'arrivée d'une voiture gardée sur la zone d'arrivée de la base.
function BaseService.playArrival(player: Player, carId: string)
	local base = BaseService.baseOf(player)
	if not base then
		return
	end
	local cf = (base:GetAttribute("Pivot") :: CFrame) * CFrame.new(WorldLayout.ARRIVAL)
	local car = CarFactory.build(carId, false, true)
	local hover = 9 -- la voiture se pose au-dessus du podium du gacha
	car:PivotTo(cf * CFrame.new(0, hover + 8, 0))
	car.Parent = base
	local column = Instance.new("Part")
	column.Anchored = true
	column.CanCollide = false
	column.CanQuery = false
	column.CanTouch = false
	column.Material = Enum.Material.Neon
	column.Color = Color3.fromRGB(255, 230, 120)
	column.Shape = Enum.PartType.Cylinder
	column.Size = Vector3.new(40, 16, 16)
	column.CFrame = cf * CFrame.new(0, 20, 0) * CFrame.Angles(0, 0, math.rad(90))
	column.Transparency = 0.3
	column.Parent = base
	TweenService:Create(column, TweenInfo.new(1.6), { Transparency = 1, Size = Vector3.new(40, 2, 2) }):Play()
	local t0 = os.clock()
	task.spawn(function()
		while car.Parent and os.clock() - t0 < 1.2 do
			local a = (os.clock() - t0) / 1.2
			car:PivotTo(cf * CFrame.new(0, hover + 8 * (1 - a) ^ 2, 0) * CFrame.Angles(0, a * math.pi * 2, 0))
			task.wait()
		end
		task.wait(0.8)
		car:Destroy()
		column:Destroy()
		BaseService.refresh(player)
	end)
end

Players.PlayerRemoving:Connect(function(player)
	pendingRefresh[player] = nil
end)

return BaseService
