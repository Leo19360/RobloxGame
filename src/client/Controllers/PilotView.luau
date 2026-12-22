--!strict
-- Outils communs aux écrans de pilotes (ouverture d'œuf : GachaController ; menu : PilotsController) :
-- cadrage d'une figurine dans un ViewportFrame et textes de chance et de bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PilotConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.PilotConfig)

local PilotView = {}

local function comma(s: string): string
	return (s:gsub("%.", ","))
end

function PilotView.percent(c: number): string
	return comma(if c >= 10 then string.format("%.3g", c) elseif c >= 1 then string.format("%.1f", c) elseif c >= 0.1 then string.format("%.2f", c) else string.format("%.3f", c)) .. " %"
end

function PilotView.chanceText(p: PilotConfig.Pilot): string
	return PilotView.percent(PilotConfig.chanceOf(p))
end

function PilotView.bonusText(p: PilotConfig.Pilot): string
	return "+" .. comma(tostring(p.bonus)) .. " % revenu"
end

function PilotView.multiplierText(crew: { string }): string
	return "×" .. comma((string.format("%.2f", PilotConfig.multiplier(crew)):gsub("%.?0+$", "")))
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

return PilotView
