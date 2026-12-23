--!strict
-- Personnages à qui l'on parle (tag « Npc », NpcService) :
--   * figurines animées (PilotAnim) qui suivent le joueur du regard et lèvent le bras quand il arrive ;
--   * un « ! » au-dessus du chef et du coach de MA base quand j'ai l'argent de l'amélioration suivante ;
--   * la fenêtre de dialogue (invite « NpcPrompt ») : ce que j'ai, ce que j'aurais, le prix. L'achat est
--     demandé au serveur (Remotes.Base, Remotes.Train), qui vérifie tout.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BaseConfig = require(Shared.Config.BaseConfig)
local NpcConfig = require(Shared.Config.NpcConfig)
local TrainingConfig = require(Shared.Config.TrainingConfig)
local HudIcons = require(Shared.Config.HudIcons)
local PilotAnim = require(Shared.PilotAnim)
local PilotFactory = require(Shared.PilotFactory)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local UI = require(script.Parent.UIController)
local Panel = require(script.Parent.Panel)
local PilotView = require(script.Parent.PilotView)
local Sfx = require(script.Parent.Sfx)
local TrainingController = require(script.Parent.TrainingController)

local player = Players.LocalPlayer
local C = Color3.fromRGB

local NpcController = {}

local function attr(name: string, default: number): number
	return (player:GetAttribute(name) :: number?) or default
end

-- Base où se trouve un personnage (nil hors des bases)
local function baseOf(inst: Instance): Instance?
	local a: Instance? = inst
	while a do
		if a:GetAttribute("Pivot") and a:GetAttribute("Owner") then
			return a
		end
		a = a.Parent
	end
	return nil
end

------------------------------------------------------------------ ce que chacun propose
type Side = { title: string, lines: { string } }
type Offer = { now: Side, next: Side?, cost: number, buy: () -> () }

local OFFERS: { [string]: () -> Offer } = {
	chef = function()
		local def = BaseConfig.get(attr("BaseLevel", 1))
		local after = BaseConfig.levels[def.level + 1]
		return {
			now = { title = "NIVEAU " .. def.level, lines = { def.name, def.slots .. " voitures" } },
			next = if after then { title = "NIVEAU " .. after.level, lines = { after.name, after.slots .. " voitures" } } else nil,
			cost = if after then after.cost else 0,
			buy = function()
				Remotes.Base:FireServer("upgrade")
			end,
		}
	end,
	coach = function()
		local tier = TrainingConfig.tier(attr("TrainLevel", 1))
		local after = TrainingConfig.tiers[tier.level + 1]
		local function gain(g: number): string
			return "+" .. Ui.formatRate(TrainingController.gainOf(player, g)) .. " Force / traction"
		end
		return {
			now = { title = "NIVEAU " .. tier.level, lines = { tier.name, gain(tier.gain) } },
			next = if after then { title = "NIVEAU " .. after.level, lines = { after.name, gain(after.gain) } } else nil,
			cost = if after then after.cost else 0,
			buy = function()
				Remotes.Train:FireServer("upgrade")
			end,
		}
	end,
}

------------------------------------------------------------------ fenêtre de dialogue
local W, H = 680, 300
local gui = UI.gui :: ScreenGui
local panel: Frame = Ui.new("Frame", { Name = "NpcDialog", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(W, H), BackgroundColor3 = C(50, 50, 65), BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 40, Parent = gui }, {
	Ui.corner(12),
	Ui.new("UIStroke", { Color = C(12, 12, 18), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
})
Ui.new("ImageLabel", { Name = "BodyStuds", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = HudIcons.bodyStuds, ImageTransparency = 0.75, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(75, 75), ZIndex = 40, Parent = panel }, { Ui.corner(12) })

local portrait: Frame = Ui.new("Frame", { Name = "Portrait", Position = UDim2.fromOffset(12, 12), Size = UDim2.new(0, 178, 1, -24), BackgroundColor3 = Ui.WHITE, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 41, Parent = panel }, { Ui.corner(10), Ui.stroke(C(12, 12, 18), 3) })
local portraitTint: UIGradient = Ui.new("UIGradient", { Rotation = 90, Parent = portrait })
local view: ViewportFrame = Ui.new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = C(165, 165, 180), LightColor = C(255, 246, 230), LightDirection = Vector3.new(-0.6, -1, 0.9), ZIndex = 42, Parent = portrait })

local plate = Ui.plate(Ui.ACCENT, 46, { Position = UDim2.fromOffset(200, 8), Size = UDim2.fromOffset(270, 46), ZIndex = 41, Parent = panel })
local nameLabel = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.new(1, -50, 0, 26), ZIndex = 42, Parent = plate }, 2.5)
local close: TextButton = Ui.new("TextButton", { Name = "Close", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(46, 46), ZIndex = 44, Parent = panel })
Ui.brick(close, C(230, 40, 60), 4, 6)
Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromScale(0.6, 0.6), Text = "X", ZIndex = 46, Parent = close }, 2.5)

-- Bulle : pointe vers le portrait
local bubble: Frame = Ui.new("Frame", { Name = "Bubble", Position = UDim2.fromOffset(208, 62), Size = UDim2.new(1, -220, 0, 78), BackgroundColor3 = C(250, 247, 238), BorderSizePixel = 0, ZIndex = 41, Parent = panel }, { Ui.corner(12), Ui.stroke(C(12, 12, 18), 3) })
Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(18, 18), Rotation = 45, BackgroundColor3 = C(250, 247, 238), BorderSizePixel = 0, ZIndex = 41, Parent = bubble })
local speech: TextLabel = Ui.new("TextLabel", { Name = "Speech", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -28, 1, -12), Font = Enum.Font.GothamBold, TextSize = 20, TextWrapped = true, TextColor3 = C(34, 34, 46), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = bubble })

type Card = { frame: Frame, title: TextLabel, lines: { TextLabel }, stroke: UIStroke }
local function card(x: UDim, width: UDim, color: Color3): Card
	local frame: Frame = Ui.new("Frame", { Position = UDim2.new(x.Scale, x.Offset, 0, 150), Size = UDim2.new(width.Scale, width.Offset, 0, 78), BackgroundColor3 = C(30, 32, 44), BorderSizePixel = 0, ZIndex = 41, Parent = panel }, { Ui.corner(10) })
	local stroke = Ui.stroke(color, 2.5)
	stroke.Parent = frame
	local title = Ui.heavy({ Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 20), TextColor3 = color, ZIndex = 42, Parent = frame }, 2)
	local lines = {}
	for i = 1, 2 do
		lines[i] = Ui.label({ Position = UDim2.fromOffset(8, 5 + i * 22), Size = UDim2.new(1, -16, 0, 20), Font = Ui.BODY, TextColor3 = if i == 2 then C(150, 255, 170) else Ui.WHITE, ZIndex = 42, Parent = frame })
	end
	return { frame = frame, title = title, lines = lines, stroke = stroke }
end
local nowCard = card(UDim.new(0, 208), UDim.new(0.5, -132), C(170, 176, 200))
local nextCard = card(UDim.new(0.5, 118), UDim.new(0.5, -130), Ui.ACCENT)
local arrow = Ui.heavy({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 97, 0, 189), Size = UDim2.fromOffset(36, 40), Text = "»", ZIndex = 43, Parent = panel }, 2.5)

local buy = Ui.button({ Name = "Buy", Text = "AMÉLIORER", Position = UDim2.new(0, 208, 0, 238), Size = UDim2.new(1, -220, 0, 52), BackgroundColor3 = Ui.GREEN, ZIndex = 42, Parent = panel }, function() end)
Ui.skinPlate(buy)

local window = Panel.window(panel, Vector2.new(W, H), 0.9, 1.35)
NpcController.panel = panel

local talking: { npc: NpcConfig.Npc, body: BasePart, mine: boolean, rig: PilotAnim.Rig?, level: string }? = nil
local talkUntil = 0 -- la figurine « parle » (gestes) tant que le texte défile

local function pick(list: { string }?): string
	return if list and #list > 0 then list[math.random(#list)] else ""
end

local typing: Tween? = nil
local function say(text: string)
	if typing then
		typing:Cancel()
	end
	speech.Text = text
	speech.MaxVisibleGraphemes = 0
	local n = utf8.len(text) or #text
	local time = n / 55
	talkUntil = os.clock() + time
	local tween = TweenService:Create(speech, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { MaxVisibleGraphemes = n })
	typing = tween
	tween:Play()
end

-- Cartes et bouton, à jour avec l'argent et le niveau
local function refresh()
	local t = talking
	if not t then
		return
	end
	local offer = if t.mine and OFFERS[t.npc.id] then OFFERS[t.npc.id]() else nil
	local after = offer and offer.next
	nowCard.frame.Visible = offer ~= nil
	nextCard.frame.Visible = after ~= nil
	arrow.Visible = after ~= nil
	buy.Visible = offer ~= nil
	panel.Size = UDim2.fromOffset(W, if offer then H else 156)
	if not offer then
		return
	end
	local function fill(c: Card, side: Side)
		c.title.Text = side.title
		for i, l in c.lines do
			l.Text = side.lines[i] or ""
		end
	end
	fill(nowCard, offer.now)
	if after then
		fill(nextCard, after)
		local missing = offer.cost - attr("Money", 0)
		buy.Text = if missing > 0 then "IL MANQUE " .. Ui.formatMoney(missing) else "AMÉLIORER · " .. Ui.formatMoney(offer.cost)
		buy.BackgroundColor3 = if missing > 0 then C(110, 114, 134) else Ui.GREEN
	else
		buy.Text = "NIVEAU MAXIMUM"
		buy.BackgroundColor3 = C(110, 114, 134)
	end
	if t.level ~= "" and t.level ~= offer.now.title then -- l'achat vient d'être accepté
		Sfx.play("buy")
		say(if after then pick(t.npc.done) else pick(t.npc.max))
	end
	t.level = offer.now.title
end

buy.Activated:Connect(function()
	local t = talking
	local offer = if t and t.mine and OFFERS[t.npc.id] then OFFERS[t.npc.id]() else nil
	if not t or not offer or not offer.next then
		Sfx.play("click")
		return
	end
	local missing = offer.cost - attr("Money", 0)
	if missing > 0 then
		Sfx.play("fail")
		say(string.format(pick(t.npc.poor), Ui.formatMoney(missing)))
		return
	end
	Sfx.play("click")
	offer.buy()
end)
Ui.onClose(close, function()
	Sfx.play("click")
	window.setOpen(false)
end)

local function open(npc: NpcConfig.Npc, body: BasePart)
	local base = baseOf(body)
	local owner = base and (base:GetAttribute("Owner") :: number?) or 0
	local mine = base == nil or owner == player.UserId
	local model = PilotFactory.figure(npc.figure)
	view:ClearAllChildren()
	PilotView.frame(view, model, 4.0, 4.4, 0.32)
	talking = { npc = npc, body = body, mine = mine, rig = PilotAnim.rig(model, npc.figure), level = "" }
	nameLabel.Text = string.upper(npc.name)
	plate.ImageColor3 = npc.color
	portraitTint.Color = ColorSequence.new(npc.color:Lerp(Color3.new(1, 1, 1), 0.25), npc.color:Lerp(Color3.new(0, 0, 0), 0.6))
	refresh()
	if not mine then
		local host = Players:GetPlayerByUserId(owner)
		say(if host then string.format(pick(npc.stranger), host.DisplayName) else "Cette base est libre. La tienne porte ton nom sur le portail.")
	else
		local offer = if OFFERS[npc.id] then OFFERS[npc.id]() else nil
		say(if offer and not offer.next then pick(npc.max) else pick(npc.hello))
	end
	window.setOpen(true)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	local id = prompt:GetAttribute("Npc")
	local npc = if type(id) == "string" then NpcConfig.byId[id] else nil
	if prompt.Name == "NpcPrompt" and npc and prompt.Parent and prompt.Parent:IsA("BasePart") then
		Sfx.play("click")
		open(npc, prompt.Parent)
	end
end)
for _, name in { "Money", "BaseLevel", "TrainLevel", "ForceMult" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
local setCinematic = UI.setCinematic
UI.setCinematic = function(on: boolean)
	setCinematic(on)
	if on then
		window.setOpen(false)
	end
end

------------------------------------------------------------------ figurines de la map
local NEAR, LOOK = 130, 26 -- studs : au-delà de NEAR elles restent immobiles ; elles regardent le joueur à moins de LOOK
type Live = { model: Model, id: string, figure: string, rig: PilotAnim.Rig?, look: CFrame, near: number, wave: number }
local live: { [Instance]: Live } = {}
local function add(m: Instance)
	local id, figure = m:GetAttribute("Npc"), m:GetAttribute("PilotId")
	if m:IsA("Model") and type(id) == "string" and type(figure) == "string" then
		live[m] = { model = m, id = id, figure = figure, rig = nil, look = CFrame.identity, near = math.huge, wave = 0 }
	end
end
for _, m in CollectionService:GetTagged("Npc") do
	add(m)
end
CollectionService:GetInstanceAddedSignal("Npc"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Npc"):Connect(function(m)
	live[m] = nil
end)

-- Rotation d'un groupe autour de son articulation
local function turn(joint: Vector3?, rot: CFrame): CFrame
	local j = joint or Vector3.zero
	return CFrame.new(j) * rot * CFrame.new(-j)
end

-- Gestes en plus de la respiration : regard, bras levé en saluant, mains qui parlent
local function gestures(rig: PilotAnim.Rig, look: CFrame, wave: number, talk: boolean, t: number): { [string]: CFrame }
	local extra = { Head = turn(rig.joints.Head, look) }
	if wave > 0 then
		local up = math.sin(math.min(wave, 1) * math.pi) -- monte, salue, redescend
		extra.ArmR = turn(rig.joints.ArmR, CFrame.Angles(up * 0.5, 0, up * (0.35 + 0.22 * math.sin(t * 13))))
	elseif talk then
		extra.ArmR = turn(rig.joints.ArmR, CFrame.Angles(0.16 + 0.14 * math.sin(t * 6.1), 0, 0.06 * math.sin(t * 4.3)))
		extra.ArmL = turn(rig.joints.ArmL, CFrame.Angles(0.1 * math.sin(t * 5.2 + 1), 0, -0.05 * math.sin(t * 4.7)))
		extra.Head = extra.Head * turn(rig.joints.Head, CFrame.Angles(0.05 * math.sin(t * 9), 0, 0.05 * math.sin(t * 3.4)))
	end
	return extra
end

RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local eye = if head and head:IsA("BasePart") then head.Position else nil
	local camera = workspace.CurrentCamera
	local talk = talking
	local isTalking = panel.Visible and now < talkUntil
	for m, l in live do
		local home = m:GetAttribute("Home")
		if typeof(home) ~= "CFrame" or not camera or (home.Position - camera.CFrame.Position).Magnitude > NEAR then
			continue
		end
		local rig = l.rig
		if not rig or rig.count ~= #m:GetChildren() then -- streaming : des pièces sont arrivées ou parties
			l.model:PivotTo(home)
			rig = PilotAnim.rig(l.model, l.figure)
			l.rig = rig
		end
		assert(rig)
		local goal, dist = CFrame.identity, math.huge
		if eye then
			local joint = rig.joints.Head or Vector3.new(0, 3.5, 0)
			local p = home:PointToObjectSpace(eye) - joint - Vector3.new(0, 1, 0)
			dist = Vector2.new(p.X, p.Z).Magnitude
			if dist < LOOK then
				local yaw = math.atan2(-p.X, -p.Z)
				if math.abs(yaw) < 1.9 then
					goal = CFrame.Angles(0, math.clamp(yaw, -1.05, 1.05), 0) * CFrame.Angles(math.clamp(math.atan2(p.Y, dist), -0.3, 0.35), 0, 0)
				end
			end
		end
		l.look = l.look:Lerp(goal, 1 - math.exp(-6 * dt))
		if dist < 15 and l.near >= 15 then
			l.wave = 1.25
		end
		l.near = dist
		l.wave = math.max(l.wave - dt * 0.8, 0)
		local mine = talk ~= nil and isTalking and talk.body.Parent == m.Parent
		PilotAnim.apply(rig, home, now, gestures(rig, l.look, l.wave, mine, now))
	end
	if talk and panel.Visible then
		if talk.rig then
			PilotAnim.apply(talk.rig, CFrame.Angles(0, 0.32, 0), now, gestures(talk.rig, CFrame.identity, 0, isTalking, now))
		end
		if not talk.body.Parent or (eye and (eye - talk.body.Position).Magnitude > 20) then
			window.setOpen(false)
		end
	end
end)

------------------------------------------------------------------ « ! » : une amélioration est à portée
local alerts: { [Instance]: BillboardGui } = {}
task.spawn(function()
	while true do
		task.wait(0.6)
		for m, l in live do
			local offer = OFFERS[l.id]
			local base = if offer then baseOf(m) else nil
			local on = false
			if offer and base and base:GetAttribute("Owner") == player.UserId then
				local o = offer()
				on = o.next ~= nil and attr("Money", 0) >= o.cost
			end
			local bb = alerts[m]
			local anchor = m:FindFirstChild("Head")
			if on and not bb and anchor and anchor:IsA("BasePart") then
				local new: BillboardGui = Ui.new("BillboardGui", { Name = "NpcAlert", Size = UDim2.fromScale(2, 2.6), StudsOffsetWorldSpace = Vector3.new(0, 4.1, 0), MaxDistance = 160, LightInfluence = 0, Adornee = anchor, Parent = gui.Parent })
				Ui.heavy({ Size = UDim2.fromScale(1, 1), Text = "!", TextColor3 = C(255, 214, 50), Parent = new }, 4)
				alerts[m] = new
			elseif bb and (not on or not anchor or not m.Parent) then
				bb:Destroy()
				alerts[m] = nil
			end
		end
	end
end)
RunService.Heartbeat:Connect(function()
	local y = 4.1 + math.abs(math.sin(os.clock() * 3.2)) * 0.55
	for _, bb in alerts do
		bb.StudsOffsetWorldSpace = Vector3.new(0, y, 0)
	end
end)

return NpcController
