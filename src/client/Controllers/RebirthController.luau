--!strict
-- Renaissance (étape 2.14) : bouton "RENAISSANCE", panneau avec le multiplicateur actuel et le
-- suivant, les deux conditions (argent, Force) avec leur barre, ce qu'on garde et ce qu'on perd,
-- puis une confirmation avant d'envoyer la demande au serveur (RebirthService décide).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local RebirthConfig = require(Shared.Config.RebirthConfig)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local Shop = require(script.Parent.ShopController)
local CameraController = require(script.Parent.CameraController)

local player = Players.LocalPlayer
local gui = UI.gui :: ScreenGui

local Rebirth = {}

local PINK = Color3.fromRGB(255, 110, 220)
local GREY = Color3.fromRGB(80, 84, 100)

local rebirths = 0
local money = 0
local force = 0

local function mult(n: number): string
	return "x" .. (tostring(RebirthConfig.multiplier(n)):gsub("%.", ","))
end

------------------------------------------------------------------ bouton d'ouverture
local openButton = Ui.button({ Name = "RebirthButton", Text = "RENAISSANCE", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.58, 242), Size = UDim2.fromOffset(150, 48), BackgroundColor3 = PINK, Parent = gui }, function() end)

------------------------------------------------------------------ panneau principal
local panel = Ui.panel({ Name = "Rebirth", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(560, 470), BackgroundColor3 = Ui.DARK, Visible = false, ZIndex = 40, Parent = gui })
local panelStroke = panel:FindFirstChildOfClass("UIStroke") :: UIStroke
panelStroke.Color = PINK
panelStroke.Thickness = 3
Ui.label({ Size = UDim2.new(1, -90, 0, 44), Position = UDim2.fromOffset(20, 10), Text = "RENAISSANCE", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, Parent = panel })
local closeButton = Ui.button({ Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Ui.RED, ZIndex = 42, Parent = panel }, function() end)
local countLabel = Ui.label({ Size = UDim2.new(1, -40, 0, 22), Position = UDim2.fromOffset(20, 56), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(200, 205, 220), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, Parent = panel })

-- Multiplicateur actuel -> suivant
local multRow = Ui.panel({ Position = UDim2.fromOffset(20, 86), Size = UDim2.new(1, -40, 0, 70), ZIndex = 41, Parent = panel })
local nowLabel = Ui.label({ Size = UDim2.new(0.38, 0, 1, -16), Position = UDim2.fromOffset(0, 8), Text = "", TextColor3 = Color3.fromRGB(220, 220, 230), ZIndex = 42, Parent = multRow })
Ui.label({ Size = UDim2.new(0.24, 0, 1, -24), Position = UDim2.new(0.38, 0, 0, 12), Text = "→", TextColor3 = PINK, ZIndex = 42, Parent = multRow })
local nextLabel = Ui.label({ Size = UDim2.new(0.38, 0, 1, -16), Position = UDim2.new(0.62, 0, 0, 8), Text = "", TextColor3 = PINK, ZIndex = 42, Parent = multRow })
Ui.label({ Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 160), Text = "sur l'argent de ta base, tes ventes et la Force gagnée", Font = Ui.BODY, TextColor3 = Color3.fromRGB(200, 205, 220), ZIndex = 41, Parent = panel })

-- Conditions
local function requirementRow(y: number, title: string, color: Color3): (TextLabel, Frame)
	local row = Ui.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 52), ZIndex = 41, Parent = panel })
	Ui.label({ Size = UDim2.new(0.5, 0, 0, 22), Text = title, Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = row })
	local value = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, 0, 0, 22), Text = "", Font = Ui.BODY, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 42, Parent = row })
	local track = Ui.new("Frame", { Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Color3.fromRGB(46, 50, 66), ZIndex = 42, Parent = row }, { Ui.corner(9) })
	local fill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, ZIndex = 43, Parent = track }, { Ui.corner(9) })
	return value, fill
end
local moneyValue, moneyFill = requirementRow(192, "Argent", Color3.fromRGB(120, 240, 120))
local forceValue, forceFill = requirementRow(250, "Force", Color3.fromRGB(140, 200, 255))

Ui.label({ Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 314), Text = "Tu perds : ton argent, ta Force, ton palier de tir à la corde", Font = Ui.BODY, TextColor3 = Color3.fromRGB(255, 150, 130), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, Parent = panel })
Ui.label({ Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 338), Text = "Tu gardes : tes voitures, ton index, tes crochets, tes jetons", Font = Ui.BODY, TextColor3 = Color3.fromRGB(150, 255, 170), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, Parent = panel })

local actionButton = Ui.button({ Name = "Action", Text = "RENAÎTRE", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, -40, 0, 58), BackgroundColor3 = PINK, ZIndex = 42, Parent = panel }, function() end)

------------------------------------------------------------------ confirmation
-- Voile sombre sur le panneau : il bloque les clics derrière la question
local shade = Ui.new("TextButton", { Name = "Shade", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Visible = false, ZIndex = 49, Parent = panel }, { Ui.corner(14) })
local confirm = Ui.panel({ Name = "Confirm", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 230), BackgroundColor3 = Color3.fromRGB(30, 20, 34), ZIndex = 50, Parent = shade })
local confirmStroke = confirm:FindFirstChildOfClass("UIStroke") :: UIStroke
confirmStroke.Color = PINK
confirmStroke.Thickness = 4
Ui.label({ Size = UDim2.new(1, -30, 0, 40), Position = UDim2.fromOffset(15, 14), Text = "Tu es sûr ?", ZIndex = 51, Parent = confirm })
local confirmText = Ui.label({ Size = UDim2.new(1, -30, 0, 70), Position = UDim2.fromOffset(15, 58), Text = "", Font = Ui.BODY, TextScaled = false, TextSize = 17, TextWrapped = true, ZIndex = 51, Parent = confirm })
local confirmButtons = Ui.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 15, 1, -74), Size = UDim2.new(1, -30, 0, 58), ZIndex = 51, Parent = confirm })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = confirmButtons })
local cancelButton = Ui.button({ Name = "Cancel", Text = "ANNULER", Size = UDim2.new(0.5, -6, 1, 0), BackgroundColor3 = GREY, LayoutOrder = 1, ZIndex = 52, Parent = confirmButtons }, function() end)
local yesButton = Ui.button({ Name = "Yes", Text = "OUI, RENAÎTRE", Size = UDim2.new(0.5, -6, 1, 0), BackgroundColor3 = PINK, LayoutOrder = 2, ZIndex = 52, Parent = confirmButtons }, function() end)

------------------------------------------------------------------ mise à jour
local function canRebirth(): boolean
	if rebirths >= RebirthConfig.MAX then
		return false
	end
	local need = RebirthConfig.requirement(rebirths)
	return money >= need.money and force >= need.force
end

local function refresh()
	local need = RebirthConfig.requirement(rebirths)
	countLabel.Text = if rebirths == 0 then "Aucune renaissance pour l'instant" else string.format("Renaissances faites : %d", rebirths)
	nowLabel.Text = mult(rebirths)
	nextLabel.Text = mult(rebirths + 1)
	moneyValue.Text = string.format("%s / %s", Ui.formatMoney(money), Ui.formatMoney(need.money))
	moneyValue.TextColor3 = if money >= need.money then Color3.fromRGB(150, 255, 170) else Color3.fromRGB(255, 150, 130)
	forceValue.Text = string.format("%s / %s", Ui.formatNumber(force), Ui.formatNumber(need.force))
	forceValue.TextColor3 = if force >= need.force then Color3.fromRGB(150, 255, 170) else Color3.fromRGB(255, 150, 130)
	moneyFill.Size = UDim2.fromScale(math.clamp(money / need.money, 0, 1), 1)
	forceFill.Size = UDim2.fromScale(math.clamp(force / need.force, 0, 1), 1)
	if rebirths >= RebirthConfig.MAX then
		actionButton.Text = "MAXIMUM ATTEINT"
		actionButton.BackgroundColor3 = GREY
	elseif canRebirth() then
		actionButton.Text = "RENAÎTRE"
		actionButton.BackgroundColor3 = PINK
	else
		actionButton.Text = "PAS ENCORE PRÊT"
		actionButton.BackgroundColor3 = GREY
	end
	-- Petit signal sur le bouton quand la renaissance est possible
	openButton.Text = if canRebirth() then "RENAISSANCE !" else "RENAISSANCE"
	confirmText.Text = string.format("Tu perds %s et %s de Force. Ton argent et ta Force passeront à %s pour toujours.", Ui.formatMoney(money), Ui.formatNumber(force), mult(rebirths + 1))
end

------------------------------------------------------------------ ouverture / fermeture
local function popIn(target: GuiObject)
	local s = Instance.new("UIScale")
	s.Scale = 0.85
	s.Parent = target
	TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.3, function()
		s:Destroy()
	end)
end

function Rebirth.setOpen(open: boolean)
	shade.Visible = false
	if open == panel.Visible then
		return
	end
	panel.Visible = open
	if open then
		Shop.setOpen(false)
		refresh()
		popIn(panel)
	end
end

-- Une seule fenêtre à la fois
Shop.openButton.Activated:Connect(function()
	Rebirth.setOpen(false)
end)

openButton.Activated:Connect(function()
	Sfx.play("click")
	Rebirth.setOpen(not panel.Visible)
end)
closeButton.Activated:Connect(function()
	Sfx.play("click")
	Rebirth.setOpen(false)
end)
actionButton.Activated:Connect(function()
	if not canRebirth() then
		Sfx.play("fail")
		return
	end
	Sfx.play("click")
	refresh()
	shade.Visible = true
	popIn(confirm)
end)
cancelButton.Activated:Connect(function()
	Sfx.play("click")
	shade.Visible = false
end)
yesButton.Activated:Connect(function()
	shade.Visible = false
	if canRebirth() then
		Sfx.play("buy")
		Remotes.Rebirth:FireServer("rebirth")
	end
end)

-- Pendant le vol et la révélation : bouton caché, panneau fermé
local setCinematic = UI.setCinematic
UI.setCinematic = function(on: boolean)
	setCinematic(on)
	openButton.Visible = not on
	if on then
		Rebirth.setOpen(false)
	end
end

State.observe(function(data)
	rebirths = data.rebirths or 0
	money = data.money or 0
	force = data.force or 0
	refresh()
end)
local function fromAttributes()
	money = (player:GetAttribute("Money") :: number?) or money
	force = (player:GetAttribute("Force") :: number?) or force
	refresh()
end
player:GetAttributeChangedSignal("Money"):Connect(fromAttributes)
player:GetAttributeChangedSignal("Force"):Connect(fromAttributes)
refresh()

------------------------------------------------------------------ animation (étape 2.15)
-- Tout le monde : une colonne de lumière rose monte du joueur qui renaît, avec des étincelles.
-- Le joueur lui-même : flash, recul de la caméra, grand titre "RENAISSANCE !" et le nouveau
-- multiplicateur qui grossit, puis s'efface.
local fxFolder = Instance.new("Folder")
fxFolder.Name = "RebirthFx"
fxFolder.Parent = Workspace

local function pillarAt(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local base = root.Position - Vector3.new(0, 3, 0)
	local column = Instance.new("Part")
	column.Shape = Enum.PartType.Cylinder
	column.Anchored = true
	column.CanCollide = false
	column.CanQuery = false
	column.CanTouch = false
	column.Material = Enum.Material.Neon
	column.Color = PINK
	column.Transparency = 0.45
	column.Size = Vector3.new(2, 0.5, 0.5)
	column.CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90))
	column.Parent = fxFolder
	local height = 90
	TweenService:Create(column, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(height, 5, 5), CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
	task.delay(0.9, function()
		TweenService:Create(column, TweenInfo.new(1.2), { Transparency = 1, Size = Vector3.new(height, 10, 10) }):Play()
	end)
	local ring = column:Clone()
	ring.Size = Vector3.new(0.4, 2, 2)
	ring.CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.fromRGB(255, 220, 255)
	ring.Parent = fxFolder
	TweenService:Create(ring, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.4, 40, 40), Transparency = 1 }):Play()
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(PINK, Color3.fromRGB(255, 240, 160))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.6, 0)
	sparks.Lifetime = NumberRange.new(0.8, 1.4)
	sparks.Speed = NumberRange.new(18, 34)
	sparks.SpreadAngle = Vector2.new(30, 30)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Acceleration = Vector3.new(0, -12, 0)
	sparks.Rate = 0
	sparks.Parent = attachment
	sparks:Emit(80)
	task.delay(3, function()
		column:Destroy()
		ring:Destroy()
		attachment:Destroy()
	end)
end

local banner = Ui.new("Frame", { Name = "RebirthBanner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 170), BackgroundTransparency = 1, Visible = false, ZIndex = 60, Parent = gui })
local bannerScale: UIScale = Ui.new("UIScale", { Parent = banner })
local bannerTitle = Ui.label({ Size = UDim2.new(1, 0, 0, 90), Text = "RENAISSANCE !", TextColor3 = PINK, ZIndex = 61, Parent = banner })
local bannerMult = Ui.label({ Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 0, 60), Text = "", TextColor3 = Color3.fromRGB(255, 240, 160), ZIndex = 61, Parent = banner })
local bannerToken = 0

local function playLocal(n: number, multiplier: number)
	Rebirth.setOpen(false)
	UI.flash(PINK, 0.75, 1.1)
	CameraController.kickBy(14, 1.2)
	CameraController.shake(0.6)
	Sfx.play("reveal_Legendary")
	task.delay(0.25, function()
		Sfx.play("boost_perfect_ping")
	end)
	bannerToken += 1
	local token = bannerToken
	bannerTitle.Text = if n > 1 then string.format("RENAISSANCE %d !", n) else "RENAISSANCE !"
	bannerMult.Text = string.format("Argent et Force x%s", (tostring(multiplier):gsub("%.", ",")))
	for _, l in { bannerTitle, bannerMult } do
		l.TextTransparency = 0
		local stroke = l:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = 0.2
		end
	end
	banner.Visible = true
	bannerScale.Scale = 0.3
	TweenService:Create(bannerScale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.4, function()
		if bannerToken ~= token then
			return
		end
		for _, l in { bannerTitle, bannerMult } do
			TweenService:Create(l, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
			local stroke = l:FindFirstChildOfClass("UIStroke")
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			end
		end
		TweenService:Create(bannerScale, TweenInfo.new(0.6), { Scale = 1.15 }):Play()
		task.wait(0.65)
		if bannerToken == token then
			banner.Visible = false
		end
	end)
end

Remotes.Rebirth.OnClientEvent:Connect(function(event: any)
	if type(event) ~= "table" or type(event.owner) ~= "number" then
		return
	end
	local who = Players:GetPlayerByUserId(event.owner)
	if who and who.Character then
		pillarAt(who.Character)
	end
	if event.owner == player.UserId and type(event.rebirths) == "number" and type(event.multiplier) == "number" then
		playLocal(event.rebirths, event.multiplier)
	end
end)

Rebirth.panel = panel
Rebirth.openButton = openButton
Rebirth.confirm = confirm
return Rebirth
