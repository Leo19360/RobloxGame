--!strict
-- Pose un personnage de NpcConfig dans la map : figurine (animée par NpcController, tag « Npc »), corps solide,
-- nom au-dessus de la tête et invite pour lui parler. Ce que l'invite ouvre est décidé par le client ; les
-- achats passent par les RemoteEvents habituels, vérifiés par leurs services.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcConfig = require(Shared.Config.NpcConfig)
local PilotFactory = require(Shared.PilotFactory)
local Kit = require(script.Parent.Kit)

local NpcService = {}

local function text(parent: Instance, str: string, y: number, h: number, color: Color3, font: Enum.Font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(0, y)
	l.Size = UDim2.fromScale(1, h)
	l.Font = font
	l.TextScaled = true
	l.Text = str
	l.TextColor3 = color
	l.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Parent = l
end

-- cf : aux pieds du personnage, il regarde vers -Z ; distance : portée de l'invite ; tagAt : place du nom depuis
-- les pieds (repère du personnage), au-dessus de la tête sans valeur
function NpcService.place(parent: Instance, id: string, cf: CFrame, distance: number?, tagAt: Vector3?): Model
	local npc = NpcConfig.byId[id]
	assert(npc, "NpcService : personnage inconnu " .. tostring(id))
	local model = PilotFactory.figure(npc.figure)
	model.Name = "Npc_" .. npc.id
	model:SetAttribute("Npc", npc.id)
	model:SetAttribute("Home", cf)
	model:PivotTo(cf)
	model.Parent = parent
	CollectionService:AddTag(model, "Npc")

	-- hors du modèle : la figurine ne contient que ses pièces animées
	local body = Kit.block(parent, Vector3.new(2.4, 5.6, 2), cf * CFrame.new(0, 2.8, 0))
	body.Name = "NpcBody"
	body:SetAttribute("Npc", npc.id)
	local tag = Instance.new("BillboardGui")
	tag.Name = "NpcTag"
	tag.Size = UDim2.fromScale(7.6, 1.9)
	tag.StudsOffsetWorldSpace = cf:VectorToWorldSpace((tagAt or Vector3.new(0, 7.5, 0)) - Vector3.new(0, 2.8, 0))
	tag.MaxDistance = 75
	tag.LightInfluence = 0
	tag.Adornee = body
	text(tag, npc.name, 0, 0.6, npc.color, Enum.Font.FredokaOne)
	text(tag, npc.role, 0.6, 0.4, Color3.new(1, 1, 1), Enum.Font.GothamBold)
	tag.Parent = body

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = npc.prompt
	prompt.ActionText = npc.action
	prompt.ObjectText = npc.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = distance or 11
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt:SetAttribute("Npc", npc.id)
	prompt.Parent = body
	return model
end

return NpcService
