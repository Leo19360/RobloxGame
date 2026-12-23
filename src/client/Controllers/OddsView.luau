--!strict
-- Chances de tirage par rareté, pour les afficher avant un achat : œufs de pilotes et voitures d'une zone. Mêmes
-- calculs que le serveur (PilotConfig, Odds). Montre aussi, à côté de l'invite « Ouvrir » d'un œuf du podium, les
-- chances de cet œuf : on les voit toujours avant de payer.

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Odds = require(Shared.Odds)
local PilotConfig = require(Shared.Config.PilotConfig)
local RarityConfig = require(Shared.Config.RarityConfig)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local PilotView = require(script.Parent.PilotView)

local OddsView = {}

export type Row = { rarity: any, percent: number }

-- Du plus courant au plus rare ; la somme fait 100 (à l'arrondi de l'affichage près)
function OddsView.egg(eggId: string): { Row }
	local rows: { Row } = {}
	for _, rarity in RarityConfig.list do
		local p = (PilotConfig.eggById[eggId].odds or {})[rarity.id]
		if p then
			table.insert(rows, { rarity = rarity, percent = p })
		end
	end
	return rows
end

function OddsView.cars(zone: number, luck: number): { Row }
	local sum: { [string]: number } = {}
	for _, e in Odds.carChances(zone, luck) do
		sum[e.car.rarity] = (sum[e.car.rarity] or 0) + e.p * 100
	end
	local rows: { Row } = {}
	for _, rarity in RarityConfig.list do
		if sum[rarity.id] then
			table.insert(rows, { rarity = rarity, percent = sum[rarity.id] })
		end
	end
	return rows
end

------------------------------------------------------------------ œufs du podium
local W = 290
local card = Ui.panel({ Name = "EggOdds", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.4, 0), Size = UDim2.fromOffset(W, 300), BackgroundColor3 = Color3.fromRGB(30, 33, 46), BackgroundTransparency = 0.08, Visible = false, ZIndex = 20, Parent = UI.gui })
local border = card:FindFirstChildOfClass("UIStroke") :: UIStroke
border.Thickness = 3
local title = Ui.heavy({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 30), Text = "", ZIndex = 21, Parent = card }, 2.5)
local lines: { { name: TextLabel, percent: TextLabel } } = {}
for i = 1, 7 do
	local y = 12 + i * 31
	lines[i] = {
		name = Ui.label({ Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -130, 0, 26), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21, Parent = card }),
		percent = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, y), Size = UDim2.fromOffset(96, 26), Text = "", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 21, Parent = card }),
	}
end
Ui.label({ Position = UDim2.fromOffset(12, 266), Size = UDim2.new(1, -24, 0, 22), Text = "Pilote par pilote : menu Pilotes", Font = Ui.BODY, TextColor3 = Color3.fromRGB(190, 195, 212), ZIndex = 21, Parent = card })

-- Pendant un Grand Prix, la carte se décale à gauche du classement et sous les feux de départ
task.spawn(function()
	local board = UI.gui:WaitForChild("GrandPrixBoard") :: GuiObject
	local function place()
		card.Position = if board.Visible then UDim2.new(1, -28 - board.Size.X.Offset, 0.5, 0) else UDim2.new(1, -16, 0.4, 0)
	end
	board:GetPropertyChangedSignal("Visible"):Connect(place)
	board:GetPropertyChangedSignal("Size"):Connect(place)
	place()
end)

local shown: ProximityPrompt? = nil
ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
	local id = prompt.Name == "OpenEgg" and prompt.Parent and prompt.Parent:GetAttribute("EggId")
	local egg = if type(id) == "string" then PilotConfig.eggById[id] else nil
	if not egg then
		return
	end
	shown = prompt
	title.Text = "CHANCES · " .. Format.upper(egg.name)
	title.TextColor3 = egg.color:Lerp(Ui.WHITE, 0.3)
	border.Color = egg.color
	local rows = OddsView.egg(egg.id)
	for i, line in lines do
		local row = rows[i]
		line.name.Text = if row then row.rarity.name else ""
		line.percent.Text = if row then PilotView.percent(row.percent) else ""
		line.name.TextColor3 = if row then row.rarity.color else Ui.WHITE
	end
	card.Visible = true
end)
ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
	if prompt == shown then
		shown = nil
		card.Visible = false
	end
end)

return OddsView
