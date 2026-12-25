--!strict
-- Panneau « QUÊTES » (étapes 6.3 et 6.4) : la récompense de connexion (cycle de 7 jours, série) en haut,
-- les 3 quêtes du jour et le bonus « tout fini » en dessous. Tout vient de State.data.daily (DailyService) ;
-- les boutons envoient seulement « login », « quest » ou « bonus » au serveur, qui vérifie tout.
-- S'ouvre tout seul à l'arrivée quand la récompense du jour n'est pas prise.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Panel = require(script.Parent.Panel)
local Sfx = require(script.Parent.Sfx)

local DailyController = {}

local GOLD = Color3.fromRGB(255, 205, 60)
local GREEN = Ui.GREEN
local GREY = Color3.fromRGB(150, 155, 170)
local handle = Panel.create("Daily", "QUÊTES DU JOUR", "Quêtes", GOLD, Vector2.new(760, 520), 7, "🎁")
local body = handle.body
local badge = Panel.badge(handle.button)

------------------------------------------------------------------ connexion
Ui.label({ Size = UDim2.new(0.6, 0, 0, 24), Text = "RÉCOMPENSE DE CONNEXION", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = body })
local streakLabel = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.4, 0, 0, 22), Text = "", Font = Ui.BODY, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 42, Parent = body })
local dayRow = Ui.new("Frame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 96), BackgroundTransparency = 1, ZIndex = 42, Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = dayRow })
type DayCard = { frame: Frame, title: TextLabel, gain: TextLabel, stroke: UIStroke }
local dayCards: { DayCard } = {}
for i = 1, 7 do
	local f = Ui.panel({ LayoutOrder = i, Size = UDim2.new(1 / 7, -7, 1, 0), BackgroundColor3 = Ui.PANEL, ZIndex = 43, Parent = dayRow })
	local title = Ui.label({ Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 20), Text = "Jour " .. i, ZIndex = 44, Parent = f })
	local gain = Ui.label({ Position = UDim2.fromOffset(4, 30), Size = UDim2.new(1, -8, 1, -36), Text = "", Font = Ui.BODY, TextWrapped = true, TextColor3 = GREY, ZIndex = 44, Parent = f })
	table.insert(dayCards, { frame = f, title = title, gain = gain, stroke = f:FindFirstChildOfClass("UIStroke") :: UIStroke })
end
local claimButton = Ui.button({ Name = "ClaimLogin", Position = UDim2.fromOffset(0, 134), Size = UDim2.new(1, 0, 0, 44), Text = "", BackgroundColor3 = GOLD, TextColor3 = Ui.DARK, ZIndex = 43, Parent = body }, function() end)

------------------------------------------------------------------ quêtes
Ui.label({ Position = UDim2.fromOffset(0, 194), Size = UDim2.new(0.6, 0, 0, 24), Text = "QUÊTES DU JOUR", TextColor3 = GREEN, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = body })
local resetLabel = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 196), Size = UDim2.new(0.4, 0, 0, 22), Text = "", Font = Ui.BODY, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 42, Parent = body })
type QuestRow = { frame: Frame, text: TextLabel, reward: TextLabel, fill: Frame, count: TextLabel, button: TextButton, id: string? }
local questRows: { QuestRow } = {}
for i = 1, 3 do
	local f = Ui.panel({ Position = UDim2.fromOffset(0, 224 + 62 * (i - 1)), Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = Ui.PANEL, ZIndex = 43, Parent = body })
	local text = Ui.label({ Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -190, 0, 22), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44, Parent = f })
	local reward = Ui.label({ Position = UDim2.fromOffset(12, 29), Size = UDim2.new(0.4, 0, 0, 18), Text = "", Font = Ui.BODY, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44, Parent = f })
	local bar = Ui.new("Frame", { Position = UDim2.new(0.42, 0, 0, 33), Size = UDim2.new(0.58, -212, 0, 12), BackgroundColor3 = Color3.fromRGB(45, 48, 62), ZIndex = 44, Parent = f }, { Ui.corner(6) })
	local fill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, ZIndex = 45, Parent = bar }, { Ui.corner(6) })
	local count = Ui.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -150, 0.5, 0), Size = UDim2.fromOffset(110, 20), Text = "", Font = Ui.BODY, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 44, Parent = f })
	local row: QuestRow
	local button = Ui.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(130, 40), Text = "", BackgroundColor3 = GREEN, ZIndex = 44, Parent = f }, function()
		if row.id then
			Sfx.play("buy")
			Remotes.Daily:FireServer("quest", row.id)
		end
	end)
	row = { frame = f, text = text, reward = reward, fill = fill, count = count, button = button }
	table.insert(questRows, row)
end
local bonusButton = Ui.button({ Name = "Bonus", Position = UDim2.fromOffset(0, 414), Size = UDim2.new(1, 0, 0, 30), Text = "", BackgroundColor3 = GREY, ZIndex = 43, Parent = body }, function() end)

local function short(n: number): string
	return Ui.formatMoney(n)
end
local function gainText(money: number, tokens: number): string
	return short(money) .. (if tokens > 0 then string.format(" + %d jeton%s", tokens, if tokens > 1 then "s" else "") else "")
end

local function refresh()
	local d = State.data and State.data.daily
	if not d then
		return
	end
	local todayIndex = (d.streak - 1) % 7 + 1
	for i, card in dayCards do
		local info = d.days[i]
		card.title.Text = (if info and info.special then "Coffre " else "Jour ") .. (if info then info.day else i)
		card.gain.Text = if info then gainText(info.money, info.tokens) else ""
		local done = i < todayIndex or (i == todayIndex and not d.canClaim)
		local current = i == todayIndex and d.canClaim
		card.frame.BackgroundColor3 = if done then Color3.fromRGB(40, 70, 50) elseif current then Color3.fromRGB(80, 66, 20) else Ui.PANEL
		card.stroke.Color = if current then GOLD elseif info and info.special then Color3.fromRGB(255, 120, 200) else Color3.fromRGB(70, 75, 95)
		card.gain.TextColor3 = if done then GREEN elseif current then Ui.WHITE else GREY
	end
	streakLabel.Text = string.format("Série : %d jour%s  ·  record %d", d.streak, if d.streak > 1 then "s" else "", math.max(d.best, if d.canClaim then 0 else d.streak))
	claimButton.Text = if d.canClaim then "RÉCUPÉRER LE JOUR " .. d.streak else "REVIENS DEMAIN POUR LE JOUR " .. (d.streak + 1)
	claimButton.BackgroundColor3 = if d.canClaim then GOLD else Color3.fromRGB(70, 75, 95)
	claimButton.TextColor3 = if d.canClaim then Ui.DARK else GREY

	local ready = d.canClaim
	for i, row in questRows do
		local q = d.quests[i]
		row.frame.Visible = q ~= nil
		if q then
			row.id = q.id
			row.text.Text = q.text
			row.reward.Text = gainText(q.money, q.tokens)
			row.fill.Size = UDim2.fromScale(math.clamp(q.progress / q.goal, 0, 1), 1)
			row.count.Text = string.format("%s / %s", Ui.formatNumber(math.floor(q.progress)), Ui.formatNumber(q.goal))
			local can = q.progress >= q.goal and not q.claimed
			ready = ready or can
			row.button.Text = if q.claimed then "FAIT ✓" elseif can then "RÉCUPÉRER" else "EN COURS"
			row.button.BackgroundColor3 = if can then GREEN else Color3.fromRGB(70, 75, 95)
			row.button.AutoButtonColor = can
		end
	end
	local b = d.bonus
	ready = ready or b.ready
	bonusButton.Text = if b.claimed then "BONUS DU JOUR RÉCUPÉRÉ ✓" else "Toutes les quêtes finies : " .. gainText(b.money, b.tokens)
	bonusButton.BackgroundColor3 = if b.ready then GOLD elseif b.claimed then Color3.fromRGB(40, 70, 50) else Color3.fromRGB(70, 75, 95)
	bonusButton.TextColor3 = if b.ready then Ui.DARK else Ui.WHITE
	badge.Visible = ready
end

claimButton.Activated:Connect(function()
	local d = State.data and State.data.daily
	if d and d.canClaim then
		Sfx.play("buy")
		Remotes.Daily:FireServer("login")
	else
		Sfx.play("fail")
	end
end)
bonusButton.Activated:Connect(function()
	local d = State.data and State.data.daily
	if d and d.bonus.ready then
		Sfx.play("buy")
		Remotes.Daily:FireServer("bonus")
	end
end)

-- Compte à rebours jusqu'à la remise à zéro (minuit UTC)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.5 or not handle.isOpen() then
		return
	end
	acc = 0
	local d = State.data and State.data.daily
	if d then
		local left = math.max(0, d.resetAt - Workspace:GetServerTimeNow())
		resetLabel.Text = string.format("Nouvelles quêtes dans %dh%02d", left // 3600, (left % 3600) // 60)
		if left <= 0 then
			Remotes.State:FireServer()
		end
	end
end)

local opened = false
State.observe(function(data)
	refresh()
	if not opened and data.daily and data.daily.canClaim then
		opened = true
		task.delay(3, function()
			-- jamais par-dessus une roulette de capture ni pendant le tuto
			local CaptureReel = require(script.Parent.CaptureReel)
			local TutorialController = require(script.Parent.TutorialController)
			while CaptureReel.active() or TutorialController.active() do
				task.wait(0.5)
			end
			handle.setOpen(true)
		end)
	end
end)
handle.onOpen = refresh

DailyController.handle = handle
return DailyController
