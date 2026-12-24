--!strict
-- Boutons d'ouverture près d'un œuf du podium (remplacent l'invite « Ouvrir ») : ×1, ×3 (passe Robux « egg3 ») et auto.
-- L'auto rouvre le même œuf dès que l'écran précédent est fermé (×3 avec le passe) ; il s'arrête au bouton, si l'on
-- s'éloigne ou si l'argent manque. Le serveur vérifie chaque ouverture (GachaService).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local PilotConfig = require(Shared.Config.PilotConfig)
local RobuxConfig = require(Shared.Config.RobuxConfig)

local GachaController = require(script.Parent.GachaController)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)

local player = Players.LocalPlayer
local PASS = RobuxConfig.byKey.egg3
local ROBUX = utf8.char(0xE002)
local C = Color3.fromRGB
local GREEN, PINK, BLUE, RED, GREY = C(60, 195, 90), C(225, 70, 190), C(60, 130, 240), C(225, 60, 70), C(100, 106, 125)

local egg: PilotConfig.Egg? = nil -- œuf devant le joueur
local shown: ProximityPrompt? = nil
local passPrice: number? = if PASS.id == 0 then PASS.price else nil

local H = if UserInputService.TouchEnabled then 92 else 72 -- au moins 44 px réels sur téléphone
local bar: Frame = Ui.new("Frame", { Name = "EggHud", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96), Size = UDim2.fromOffset(600, H), BackgroundTransparency = 1, Visible = false, Parent = UI.gui })

local function owned(): boolean
	return State.data ~= nil and State.data.passes ~= nil and State.data.passes.egg3 == true
end

local function money(): number
	return (player:GetAttribute("Money") :: number?) or 0
end

local function button(name: string, i: number, onClick: () -> ()): (TextButton, (string, string, Color3) -> ())
	local b, set = Ui.brickButton({ Name = name, Position = UDim2.fromOffset((i - 1) * 204, 0), Size = UDim2.fromOffset(192, H), Parent = bar }, GREY, function()
		Sfx.play("click")
		onClick()
	end)
	local label = b:FindFirstChild("Label") :: TextLabel
	label.Position, label.Size = UDim2.new(0.5, 0, 0.32, 0), UDim2.new(1, -18, 0.4, 0)
	local sub = Ui.heavy({ Name = "Sub", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.68, 0), Size = UDim2.new(1, -18, 0.3, 0), Text = "", ZIndex = label.ZIndex, Parent = b }, 2)
	return b, function(text: string, under: string, color: Color3)
		set(text, color)
		sub.Text = under
	end
end

local refresh: () -> ()

local function stopAuto()
	GachaController.auto = false
	refresh()
end

local function startAuto()
	local target = egg
	if GachaController.auto or not target then
		return
	end
	GachaController.auto = true
	refresh()
	task.spawn(function()
		while GachaController.auto and egg == target do
			if not GachaController.isOpen() then
				local n = if owned() and money() >= target.price * 3 then 3 else 1
				if money() < target.price then
					UI.notify("Ouverture auto arrêtée : pas assez d'argent.", C(255, 200, 80))
					break
				end
				Remotes.Gacha:FireServer("open", target.id, n)
				task.wait(1.3) -- le serveur accepte une ouverture toutes les 1,2 s
			end
			task.wait(0.1)
		end
		stopAuto()
	end)
end

local _, setOne = button("One", 1, function()
	if egg then
		Remotes.Gacha:FireServer("open", egg.id, 1)
	end
end)
local three, setThree = button("Three", 2, function()
	if not owned() then
		Remotes.Robux:FireServer("buy", PASS.key)
	elseif egg then
		Remotes.Gacha:FireServer("open", egg.id, 3)
	end
end)
local auto, setAuto = button("Auto", 3, function()
	if GachaController.auto then
		stopAuto()
	else
		startAuto()
	end
end)

-- L'écran d'ouverture couvre tout : un bouton d'arrêt reste au-dessus
local stopGui = Ui.new("ScreenGui", { Name = "EggAutoStop", DisplayOrder = 61, ResetOnSpawn = false, Enabled = false, Parent = player:WaitForChild("PlayerGui") }) :: ScreenGui
local _, setStop = Ui.brickButton({ Name = "Stop", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(220, 48), Parent = stopGui }, RED, function()
	Sfx.play("click")
	stopAuto()
end)
setStop("ARRÊTER L'AUTO")

refresh = function()
	stopGui.Enabled = GachaController.auto
	local e = egg
	if not e then
		return
	end
	local cash = money()
	setOne("OUVRIR ×1", Ui.formatMoney(e.price), if cash >= e.price then GREEN else GREY)
	-- hasard payant interdit dans la région du joueur : le passe n'est pas proposé
	three.Visible = owned() or player:GetAttribute("PaidRandom") == true
	auto.Position = UDim2.fromOffset(if three.Visible then 408 else 204, 0)
	bar.Size = UDim2.fromOffset(if three.Visible then 600 else 396, H)
	if owned() then
		setThree("OUVRIR ×3", Ui.formatMoney(e.price * 3), if cash >= e.price * 3 then PINK else GREY)
	elseif RobuxConfig.sellable(PASS) then
		setThree("OUVRIR ×3", if passPrice then ROBUX .. " " .. passPrice else "…", PINK)
	else
		setThree("OUVRIR ×3", "BIENTÔT", GREY)
	end
	setAuto("AUTO" .. (if owned() then " ×3" else ""), if GachaController.auto then "ARRÊTER" else "LANCER", if GachaController.auto then RED else BLUE)
end

-- Vrai prix du passe, demandé à Roblox (redemandé au prochain œuf en cas d'échec)
local asking = false
local function loadPrice()
	if passPrice or asking then
		return
	end
	asking = true
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(PASS.id, Enum.InfoType.GamePass)
	end)
	asking = false
	if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
		passPrice = info.PriceInRobux
		refresh()
	end
end

ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
	local id = prompt.Name == "OpenEgg" and prompt.Parent and prompt.Parent:GetAttribute("EggId")
	local e = if type(id) == "string" then PilotConfig.eggById[id] else nil
	if not e then
		return
	end
	shown, egg = prompt, e
	refresh()
	Ui.show(bar)
	task.spawn(loadPrice)
end)
ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
	if prompt == shown then
		shown, egg = nil, nil
		stopAuto()
		Ui.hide(bar)
	end
end)

State.observe(refresh)
player:GetAttributeChangedSignal("Money"):Connect(refresh)
player:GetAttributeChangedSignal("PaidRandom"):Connect(refresh)

return {}
