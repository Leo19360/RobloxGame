--!strict
-- Panneau « CLASSEMENTS » (étape 6.5) : trois onglets (Force, Collection, Grand Prix), top 10 et ton score.
-- Données envoyées par LeaderboardService à la demande (au plus une demande toutes les 2 s côté serveur) ;
-- les tops sont relus par le serveur toutes les 5 minutes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local RetentionConfig = require(Shared.Config.RetentionConfig)

local Ui = require(script.Parent.Ui)
local Panel = require(script.Parent.Panel)
local Sfx = require(script.Parent.Sfx)

local player = Players.LocalPlayer
local LeaderboardController = {}

local PURPLE = Color3.fromRGB(150, 120, 255)
local GREY = Color3.fromRGB(150, 155, 170)
local MEDALS = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(205, 215, 230), Color3.fromRGB(225, 140, 80) }
local handle = Panel.create("Leaderboards", "CLASSEMENTS", "Classements", PURPLE, Vector2.new(560, 520), 9, "🏆")
local body = handle.body

local current = RetentionConfig.BOARDS[1].id
local data: any = nil

local tabs: { [string]: TextButton } = {}
local tabRow = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = tabRow })

local rows: { { frame: Frame, rank: TextLabel, name: TextLabel, score: TextLabel } } = {}
for i = 1, RetentionConfig.BOARD_SIZE do
	local f = Ui.new("Frame", { Position = UDim2.fromOffset(0, 48 + 30 * (i - 1)), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = if i % 2 == 0 then 0.4 else 0, ZIndex = 42, Parent = body }, { Ui.corner(6) })
	local rank = Ui.label({ Position = UDim2.fromOffset(8, 2), Size = UDim2.fromOffset(40, 22), Text = tostring(i), TextColor3 = MEDALS[i] or GREY, ZIndex = 43, Parent = f })
	local name = Ui.label({ Position = UDim2.fromOffset(56, 3), Size = UDim2.new(0.55, -56, 0, 20), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = f })
	local score = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 3), Size = UDim2.new(0.45, -10, 0, 20), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43, Parent = f })
	table.insert(rows, { frame = f, rank = rank, name = name, score = score })
end
local mineLabel = Ui.label({ Position = UDim2.fromOffset(0, 352), Size = UDim2.new(1, 0, 0, 26), Text = "", TextColor3 = PURPLE, ZIndex = 42, Parent = body })
local noteLabel = Ui.label({ Position = UDim2.fromOffset(0, 384), Size = UDim2.new(1, 0, 0, 18), Text = "", Font = Ui.BODY, TextColor3 = GREY, ZIndex = 42, Parent = body })

local function boardDef(id: string): any
	for _, b in RetentionConfig.BOARDS do
		if b.id == id then
			return b
		end
	end
	return RetentionConfig.BOARDS[1]
end

local function render()
	local def = boardDef(current)
	for id, tab in tabs do
		tab.BackgroundColor3 = if id == current then PURPLE else Color3.fromRGB(70, 75, 95)
	end
	local list = data and data.boards and data.boards[current] or {}
	for i, row in rows do
		local r = list[i]
		row.frame.Visible = r ~= nil
		if r then
			row.name.Text = r.name
			row.name.TextColor3 = if r.userId == player.UserId then PURPLE else Ui.WHITE
			row.score.Text = Ui.formatNumber(r.score) .. def.unit
		end
	end
	local mine = data and data.mine and data.mine[current]
	mineLabel.Text = if mine then "Ton score : " .. Ui.formatNumber(mine) .. def.unit else ""
	noteLabel.Text = if not data then "Chargement…"
		elseif data.local_ then "Joueurs de ce serveur (classement mondial disponible une fois le jeu publié)"
		elseif #list == 0 then "Personne pour l'instant"
		else "Classement mondial, mis à jour toutes les 5 minutes"
end

for i, b in RetentionConfig.BOARDS do
	tabs[b.id] = Ui.button({ LayoutOrder = i, Size = UDim2.new(1 / #RetentionConfig.BOARDS, -6, 1, 0), Text = b.title, ZIndex = 43, Parent = tabRow }, function()
		Sfx.play("click")
		current = b.id
		render()
	end)
end

Remotes.Leaderboard.OnClientEvent:Connect(function(payload)
	data = payload
	render()
end)

handle.onOpen = function()
	render()
	Remotes.Leaderboard:FireServer()
end

LeaderboardController.handle = handle
return LeaderboardController
