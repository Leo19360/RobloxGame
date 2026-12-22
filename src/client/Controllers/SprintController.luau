--!strict
-- Course : maintenir Maj (clavier), appuyer sur le stick gauche (manette) ou toucher le bouton
-- « Courir » (téléphone) pour courir. Vitesses dans GameConfig (WALK_SPEED, RUN_SPEED).
-- Ne touche jamais la vitesse quand elle est à 0 (joueur figé pendant un lancer).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("GameConfig"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local player = Players.LocalPlayer
local WALK: number = GameConfig.WALK_SPEED
local RUN: number = GameConfig.RUN_SPEED

-- Entrées (Input Action System)
local context = Instance.new("InputContext")
context.Name = "SprintContext"
local hold = Instance.new("InputAction")
hold.Name = "Sprint"
hold.Type = Enum.InputActionType.Bool
hold.Parent = context
local shift = Instance.new("InputBinding")
shift.KeyCode = Enum.KeyCode.LeftShift
shift.Parent = hold
local toggle = Instance.new("InputAction")
toggle.Name = "SprintToggle"
toggle.Type = Enum.InputActionType.Bool
toggle.Parent = context
local l3 = Instance.new("InputBinding")
l3.KeyCode = Enum.KeyCode.ButtonL3
l3.Parent = toggle
context.Parent = player:WaitForChild("PlayerScripts")

local toggled = false
toggle.Pressed:Connect(function()
	toggled = not toggled
end)

-- Bouton tactile, au-dessus du bouton de saut, seulement sur écran tactile. DisplayOrder -1 : sous les
-- fenêtres des menus (MainHUD), dont il cachait les boutons.
local gui: ScreenGui = Ui.new("ScreenGui", { Name = "SprintHud", ResetOnSpawn = false, DisplayOrder = -1, Parent = player:WaitForChild("PlayerGui") })
local OFF = Color3.fromRGB(80, 90, 135)
local button: TextButton = Ui.button({
	Name = "Courir",
	Text = "Courir",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -60, 1, -132),
	Size = UDim2.fromOffset(70, 66),
	BackgroundColor3 = OFF,
	Parent = gui,
}, function()
	toggled = not toggled
end)
Ui.skinPlate(button, true)

-- Sur tablette, le bouton de saut de Roblox est plus grand et plus haut : « Courir » monte avec lui
local function place()
	local size = gui.AbsoluteSize
	button.Position = if math.min(size.X, size.Y) > 500 then UDim2.new(1, -110, 1, -254) else UDim2.new(1, -60, 1, -132)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()

local function showButton()
	button.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showButton)
showButton()

-- Application de la vitesse
local lastSet: number? = nil
RunService.Heartbeat:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local speed = hum.WalkSpeed
	if speed == 0 then
		return -- figé par le lancer ou une scène
	end
	if lastSet ~= nil and speed ~= lastSet and speed ~= RUN then
		WALK = speed -- vitesse changée ailleurs (outil admin) : devient la marche
	end
	local running = (hold:GetState() == true or toggled) and hum.MoveDirection.Magnitude > 0.1
	local want = running and math.max(RUN, WALK) or WALK
	button.BackgroundColor3 = toggled and Ui.ACCENT or OFF
	if speed ~= want then
		hum.WalkSpeed = want
	end
	lastSet = want
end)

player.CharacterAdded:Connect(function()
	lastSet = nil
	WALK = GameConfig.WALK_SPEED
end)

return {}
