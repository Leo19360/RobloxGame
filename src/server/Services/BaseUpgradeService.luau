--!strict
-- Amélioration de la base : payer le niveau suivant (EconomyConfig.BASE) donne des places de voitures et un
-- nouveau circuit (BaseConfig, BaseTrack). Achat au panneau devant la base (invite « Améliorer ») ou dans le
-- menu Voitures : Remotes.Base:FireServer("upgrade"). Le serveur décide de tout ; le niveau est gardé
-- dans le profil (baseLevel) et après une renaissance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BaseConfig = require(Shared.Config.BaseConfig)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)
local WorldLayout = require(Shared.WorldLayout)

local PlayerDataService = require(script.Parent.PlayerDataService)
local BaseService = require(script.Parent.BaseService)
local GarageService = require(script.Parent.GarageService)
local WorldBuilder = require(script.Parent.WorldBuilder)

local BaseUpgradeService = {}

local GREEN = Color3.fromRGB(120, 230, 140)
local ORANGE = Color3.fromRGB(255, 170, 90)
local lastRequest: { [Player]: number } = {}

local function setBoard(base: Model, level: number, owned: boolean)
	local board = base:FindFirstChild("BaseBoard", true)
	local gui = board and board:FindFirstChild("BaseGui")
	if not board or not gui then
		return
	end
	local def, nextDef = BaseConfig.get(level), BaseConfig.levels[level + 1]
	local texts = {
		Level = string.format("Niveau %d · %s", level, def.name),
		Slots = string.format("%d voitures sur le circuit", def.slots),
		Next = if nextDef then string.format("Suivant : %s, %d voitures", nextDef.name, nextDef.slots) else "Niveau maximum atteint",
		Price = if nextDef then Format.money(nextDef.cost) else "",
	}
	for name, text in texts do
		local l = gui:FindFirstChild(name)
		if l and l:IsA("TextLabel") then
			l.Text = text
		end
	end
	local prompt = board:FindFirstChild("BasePrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = owned and nextDef ~= nil
		prompt.ActionText = if nextDef then string.format("Améliorer (%s)", Format.money(nextDef.cost)) else ""
	end
end

-- Un personnage pris dans la nouvelle route est ramené devant la base ; ceux du podium et du tir à la
-- corde, où la route ne passe jamais, ne bougent pas.
local function clearPeople(base: Model)
	local pivot = base:GetAttribute("Pivot") :: CFrame
	for _, player in game:GetService("Players"):GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character and root and root:IsA("BasePart") then
			local p = pivot:PointToObjectSpace(root.Position)
			local inside = math.abs(p.X) < WorldLayout.BASE_W / 2 and p.Z > -70 and p.Z < WorldLayout.BASE_D / 2 and p.Y < 40
			local center = math.abs(p.X) < 14 and p.Z > -26 and p.Z < 54
			if inside and not center then
				character:PivotTo(pivot * CFrame.new(0, 4, -84) * CFrame.Angles(0, math.pi, 0))
			end
		end
	end
end

-- Met la base du joueur au niveau de son profil (chargement, achat, panneau admin).
function BaseUpgradeService.apply(player: Player)
	local base = BaseService.baseOf(player)
	local profile = PlayerDataService.get(player)
	if not base or not profile then
		return
	end
	if base:GetAttribute("Level") ~= profile.baseLevel then
		clearPeople(base)
		WorldBuilder.setBaseLevel(base, profile.baseLevel)
	end
	setBoard(base, profile.baseLevel, true)
	player:SetAttribute("BaseLevel", profile.baseLevel)
	BaseService.refresh(player)
end

-- Change le niveau sans payer (panneau admin, tests). Renvoie le niveau obtenu.
function BaseUpgradeService.setLevel(player: Player, level: number): number?
	local profile = PlayerDataService.get(player)
	if not profile then
		return nil
	end
	profile.baseLevel = BaseConfig.get(level).level
	GarageService.fit(profile)
	GarageService.fill(profile)
	BaseUpgradeService.apply(player)
	PlayerDataService.changed(player)
	return profile.baseLevel
end

-- Renvoie (ok, raison)
function BaseUpgradeService.upgrade(player: Player): (boolean, string)
	local profile = PlayerDataService.get(player)
	if not profile then
		return false, "invalid"
	end
	local nextDef = BaseConfig.levels[profile.baseLevel + 1]
	if not nextDef then
		Remotes.Notify:FireClient(player, "Ta base est déjà au niveau maximum !", Color3.fromRGB(255, 214, 90))
		return false, "max"
	end
	if profile.money < nextDef.cost then
		Remotes.Notify:FireClient(player, string.format("Il te manque %s pour la base niveau %d (%s, %d voitures).", Format.money(nextDef.cost - profile.money), nextDef.level, nextDef.name, nextDef.slots), ORANGE)
		return false, "money"
	end
	profile.money -= nextDef.cost
	profile.baseLevel = nextDef.level
	GarageService.fill(profile) -- les places gagnées prennent tout de suite les meilleures voitures du garage
	player:SetAttribute("Money", profile.money)
	BaseUpgradeService.apply(player)
	PlayerDataService.changed(player)
	Remotes.Base:FireClient(player, "upgraded", nextDef.level)
	Remotes.Notify:FireClient(player, string.format("Base niveau %d : %s ! %d voitures peuvent rouler.", nextDef.level, nextDef.name, nextDef.slots), GREEN)
	return true, "ok"
end

-- Une demande à la fois : les bases se reconstruisent, pas de double achat sur un double clic
local function request(player: Player)
	local now = os.clock()
	if now - (lastRequest[player] or 0) < 1 then
		return
	end
	lastRequest[player] = now
	BaseUpgradeService.upgrade(player)
end

function BaseUpgradeService.init(bases: { Model })
	for _, base in bases do
		setBoard(base, 1, false)
		local board = base:FindFirstChild("BaseBoard", true)
		local prompt = board and board:FindFirstChild("BasePrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function(player)
				if BaseService.baseOf(player) == base then
					request(player)
				else
					Remotes.Notify:FireClient(player, "Ce n'est pas ta base : ton panneau est devant ta propre base.", ORANGE)
				end
			end)
		end
	end
	Remotes.Base.OnServerEvent:Connect(function(player: Player, action: any)
		if action == "upgrade" then
			request(player)
		end
	end)
end

-- À appeler avant BaseService.release (la base doit encore être celle du joueur)
function BaseUpgradeService.onLeave(player: Player)
	lastRequest[player] = nil
	local base = BaseService.baseOf(player)
	if not base then
		return
	end
	if base:GetAttribute("Level") ~= 1 then
		WorldBuilder.setBaseLevel(base, 1)
	end
	setBoard(base, 1, false)
end

return BaseUpgradeService
