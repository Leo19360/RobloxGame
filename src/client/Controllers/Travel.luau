--!strict
-- Voyages (hub, mon terrain, casses, visiter le circuit d'un autre joueur), récompense du jour
-- et bandeau de l'événement en cours.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared.Config.Zones)
local Events = require(Shared.Config.Events)
local Daily = require(Shared.Config.Daily)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)

local player = Players.LocalPlayer
local Travel = {}

local _, body = Hud.makeWindow("Travel", "Voyager", Color3.fromRGB(60, 180, 220), Vector2.new(620, 440))
local scroll: ScrollingFrame = Ui.new("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = body,
})
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(280, 54), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

local function go(kind: string, arg: any)
	Remotes.Travel:FireServer(kind, arg)
	Hud.openPanel(nil)
end

local function refresh()
	for _, c in scroll:GetChildren() do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	local profile = State.profile
	local order = 0
	local function add(text: string, color: Color3, fn: () -> ())
		order += 1
		Ui.button({ Text = text, BackgroundColor3 = color, LayoutOrder = order, Parent = scroll }, fn)
	end
	add("Hub central", Color3.fromRGB(255, 150, 30), function()
		go("hub")
	end)
	add("Mon circuit", Color3.fromRGB(70, 200, 100), function()
		go("plot")
	end)
	for i, zone in Zones.list do
		local unlocked = profile ~= nil and profile.force >= zone.force
		add(if unlocked then zone.name else string.format("%s (%d Force)", zone.name, zone.force),
			if unlocked then zone.accent:Lerp(Color3.new(0, 0, 0), 0.25) else Color3.fromRGB(80, 80, 90), function()
				go("zone", i)
			end)
	end
	for _, other in Players:GetPlayers() do
		if other ~= player and other:GetAttribute("Plot") then
			add("Visiter " .. other.DisplayName, Color3.fromRGB(90, 140, 255), function()
				go("plot", other.UserId)
			end)
		end
	end
end

Hud.addMenuButton("Voyager", Color3.fromRGB(60, 180, 220), 0, function()
	refresh()
	Hud.openPanel("Travel")
end)

-- Récompense du jour
local dailyButton = Hud.addMenuButton("Bonus", Color3.fromRGB(230, 80, 160), 5, function()
	Remotes.Daily:FireServer()
end)

-- Bandeau d'événement, sous la barre de progression
local banner = Ui.label({
	Name = "EventBanner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60),
	Size = UDim2.fromOffset(480, 24), Font = Ui.BODY, Text = "", TextColor3 = Color3.fromRGB(255, 220, 90), Parent = Hud.gui,
})

task.spawn(function()
	while true do
		local event = Events.current()
		if event then
			local left = (Workspace:GetAttribute("EventEnds") :: number) - Workspace:GetServerTimeNow()
			banner.Text = string.format("%s : %s (%d:%02d)", event.name, event.description, left // 60, math.floor(left % 60))
		else
			banner.Text = ""
		end
		local profile = State.profile
		if profile then
			local wait = Daily.COOLDOWN - (State.now() - profile.lastDaily)
			dailyButton.Text = if wait <= 0 then "Bonus !" else string.format("%dh%02d", wait // 3600, (wait % 3600) // 60)
		end
		task.wait(1)
	end
end)

return Travel
