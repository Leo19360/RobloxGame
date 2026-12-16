--!strict
-- Boosts du serveur lancés depuis le panneau admin (AdminService) : une pastille par boost actif en haut à droite, à gauche de l'engrenage des réglages
-- de l'écran, avec le multiplicateur et le temps restant. Lit les attributs du Workspace (répliqués).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local ServerBoostHud = {}

local BOOSTS = {
	{ attr = "ServerLuck", icon = "🍀", name = "Chance", color = Color3.fromRGB(70, 200, 120) },
	{ attr = "ServerMoneyBoost", icon = "💰", name = "Argent", color = Color3.fromRGB(255, 200, 60) },
	{ attr = "ServerForceBoost", icon = "💪", name = "Force", color = Color3.fromRGB(255, 120, 60) },
}

local gui: ScreenGui = Ui.new("ScreenGui", { Name = "ServerBoostHud", ResetOnSpawn = false, DisplayOrder = 6, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
local bar = Ui.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -74, 0, 18), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = gui }) :: Frame
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = bar })

local pills: { [string]: TextLabel } = {}
for i, b in BOOSTS do
	local pill = Ui.new("TextLabel", {
		Name = b.attr,
		BackgroundColor3 = Color3.fromRGB(18, 20, 28),
		BackgroundTransparency = 0.15,
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "",
		TextSize = 15,
		FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold),
		TextColor3 = b.color,
		LayoutOrder = i,
		Visible = false,
		Parent = bar,
	}, {
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Ui.new("UIStroke", { Color = b.color, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }),
	}) :: TextLabel
	pills[b.attr] = pill
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.5 then
		return
	end
	acc = 0
	local now = Workspace:GetServerTimeNow()
	for _, b in BOOSTS do
		local mult = Workspace:GetAttribute(b.attr)
		local ends = Workspace:GetAttribute(b.attr .. "Ends")
		local pill = pills[b.attr]
		if type(mult) == "number" and mult > 1 and type(ends) == "number" and ends > now then
			local left = math.floor(ends - now)
			pill.Text = string.format("%s BOOST %s ×%s   %d:%02d", b.icon, string.upper(b.name), tostring(mult), left // 60, left % 60)
			pill.Visible = true
		else
			pill.Visible = false
		end
	end
end)

return ServerBoostHud
