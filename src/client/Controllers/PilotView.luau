--!strict
-- Outils communs aux écrans de pilotes (ouverture d'œuf : GachaController ; menu : PilotsController ; boutiques :
-- RobuxController, BattlePassController) : cadrage d'une figurine dans un ViewportFrame, portraits, textes de chance
-- et de bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PilotConfig = require(Shared.Config.PilotConfig)
local RarityConfig = require(Shared.Config.RarityConfig)
local PilotFactory = require(Shared.PilotFactory)
local Odds = require(Shared.Odds)

local Ui = require(script.Parent.Ui)

local PilotView = {}

local function comma(s: string): string
	return (s:gsub("%.", ","))
end

function PilotView.percent(c: number): string
	if c < 0.01 then
		return Odds.oneIn(c / 100) -- trop rare pour un pourcentage lisible
	end
	return comma(if c >= 10 then string.format("%.3g", c) elseif c >= 1 then (string.format("%.1f", c):gsub("%.0$", "")) elseif c >= 0.1 then string.format("%.2f", c) else string.format("%.3f", c)) .. " %"
end

function PilotView.chanceText(p: PilotConfig.Pilot): string
	return PilotView.percent(PilotConfig.chanceOf(p))
end

-- Les deux bonus d'un pilote équipé : argent (revenu des voitures) et Force (tir à la corde)
PilotView.MONEY = Color3.fromRGB(130, 255, 150)
PilotView.FORCE = Color3.fromRGB(255, 176, 92)

function PilotView.moneyText(p: PilotConfig.Pilot): string
	return "+" .. comma(tostring(p.bonus)) .. " % argent"
end

function PilotView.forceText(p: PilotConfig.Pilot): string
	return "+" .. comma(tostring(p.force)) .. " % Force"
end

function PilotView.bonusText(p: PilotConfig.Pilot): string
	return PilotView.moneyText(p) .. " · " .. PilotView.forceText(p)
end

local function times(x: number): string
	return "×" .. comma((string.format("%.2f", x):gsub("%.?0+$", "")))
end

function PilotView.multiplierText(crew: { string }): string
	return times(PilotConfig.multiplier(crew))
end

function PilotView.teamText(crew: { string }): string
	return string.format("ARGENT %s  ·  FORCE %s", times(PilotConfig.multiplier(crew)), times(PilotConfig.forceMultiplier(crew)))
end

-- Met un modèle (face vers -Z) dans un ViewportFrame : centerY au milieu de l'image, spanY studs de haut visibles
local FOV = 30
function PilotView.frame(view: ViewportFrame, model: Model, centerY: number, spanY: number, yaw: number?): Camera
	local camera = view.CurrentCamera
	if not camera or camera.Parent ~= view then -- ClearAllChildren détruit aussi la caméra
		camera = Instance.new("Camera")
	end
	assert(camera)
	camera.FieldOfView = FOV
	camera.Parent = view
	view.CurrentCamera = camera
	model:PivotTo(CFrame.Angles(0, yaw or 0, 0))
	model.Parent = view
	local dist = spanY / 2 / math.tan(math.rad(FOV / 2))
	camera.CFrame = CFrame.lookAt(Vector3.new(0, centerY + dist * 0.1, -dist), Vector3.new(0, centerY, 0))
	return camera
end

-- Portrait (buste) d'un pilote sur un fond à la couleur de sa rareté ; inconnu : en silhouette
export type Portrait = { view: ViewportFrame, back: Frame, id: string? }
local EMPTY, SHADOW = Color3.fromRGB(70, 75, 92), Color3.fromRGB(8, 9, 14)

-- Le fond est à part du ViewportFrame : ImageColor3 (silhouette) assombrit aussi le sien
function PilotView.portrait(parent: Instance, position: UDim2, size: UDim2, z: number): Portrait
	local back = Ui.new("Frame", { Position = position, Size = size, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = z, Parent = parent }, { Ui.corner(9), Ui.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.55, 0) }) }) :: Frame
	local view = Ui.new("ViewportFrame", { Position = position, Size = size, BackgroundTransparency = 1, Ambient = Color3.fromRGB(160, 160, 175), LightColor = Color3.fromRGB(255, 245, 230), LightDirection = Vector3.new(-0.6, -1, 0.8), ZIndex = z + 1, Parent = parent }) :: ViewportFrame
	return { view = view, back = back }
end

function PilotView.setPortrait(p: Portrait, id: string?, known: boolean)
	p.view.Visible = id ~= nil
	p.back.BackgroundColor3 = if id then RarityConfig.byId[PilotConfig.byId[id].rarity].color else EMPTY
	if not id then
		return
	end
	p.view.ImageColor3 = if known then Ui.WHITE else SHADOW
	if p.id == id then
		return
	end
	p.id = id
	local old = p.view:FindFirstChildOfClass("Model")
	if old then
		old:Destroy()
	end
	local top = PilotFactory.height(id) -- du genou au sommet du casque
	PilotView.frame(p.view, PilotFactory.build(id, true), top * 0.64, top * 0.84, -0.45)
end

return PilotView
