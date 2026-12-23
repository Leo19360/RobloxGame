--!strict
-- Vignettes des pièces de l'atelier (TuningConfig), communes à AtelierController et BattlePassController : une petite
-- scène pour des roues ou un aileron, une pastille ronde pour une peinture.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TuningConfig = require(Shared.Config.TuningConfig)
local CarTuning = require(Shared.CarTuning)

local Ui = require(script.Parent.Ui)

local C = Color3.fromRGB
local LINE = C(12, 12, 18)

local TuneView = {}

-- Roues ou aileron ; paint : couleur de la voiture, pour les pièces qui la prennent
function TuneView.thumb(parent: GuiObject, item: TuningConfig.Item, paint: Color3, position: UDim2, size: UDim2): ViewportFrame
	local view: ViewportFrame = Ui.new("ViewportFrame", { Position = position, Size = size, BackgroundTransparency = 1, Ambient = C(170, 170, 185), LightColor = C(255, 248, 235), LightDirection = Vector3.new(0.7, -1, -0.5), ZIndex = parent.ZIndex + 1, Parent = parent })
	local model = Instance.new("Model")
	local prefix = (if item.kind == "wheels" then "W_" else "S_") .. (item.mesh or item.id) .. "_"
	for name, finish in item.parts :: any do
		local p = CarTuning.piece(model, prefix .. name, CFrame.identity, Vector3.one)
		if p then
			p.Color = if finish == true then paint else finish.color
			p.Material = if finish == true then Enum.Material.SmoothPlastic else (finish.material or Enum.Material.SmoothPlastic)
		end
	end
	model.Parent = view
	local camera: Camera = Ui.new("Camera", { FieldOfView = 30, Parent = view })
	camera.CFrame = if item.kind == "wheels" then CFrame.lookAt(Vector3.new(-4, 0.9, -1.9), Vector3.new(-0.1, 0, 0)) else CFrame.lookAt(Vector3.new(-5.2, 5.2, 11.5), Vector3.new(0, 0.75, 0))
	view.CurrentCamera = camera
	return view
end

-- Peinture : motif, couleurs qui s'enchaînent, ou couleur unie avec ses reflets ; centrée en haut, à y du bord
function TuneView.swatch(parent: GuiObject, item: TuningConfig.Item, y: number, size: number)
	local finish = item.finish :: TuningConfig.Finish
	local s: ImageLabel = Ui.new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = if item.image or item.cycle then C(255, 255, 255) else finish.color, Image = item.image or "", ImageColor3 = finish.color, BorderSizePixel = 0, ZIndex = parent.ZIndex + 1, Parent = parent }, { Ui.corner(size // 2), Ui.stroke(LINE, 3) })
	if item.cycle then
		local keys = {}
		for i, c in item.cycle do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#item.cycle - 1), c))
		end
		Ui.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(keys), Parent = s })
	elseif not item.image then -- vernis : reflet clair en haut ; métal : bandes de reflets
		local metal = finish.material == Enum.Material.Metal
		local lit = C(255, 255, 255)
		s.BackgroundColor3 = lit
		Ui.new("UIGradient", {
			Rotation = 65,
			Color = if metal
				then ColorSequence.new({ ColorSequenceKeypoint.new(0, finish.color:Lerp(lit, 0.75)), ColorSequenceKeypoint.new(0.35, finish.color), ColorSequenceKeypoint.new(0.55, finish.color:Lerp(lit, 0.6)), ColorSequenceKeypoint.new(1, finish.color:Lerp(C(0, 0, 0), 0.45)) })
				else ColorSequence.new(finish.color:Lerp(lit, if finish.material == Enum.Material.Plastic then 0.08 else 0.35), finish.color:Lerp(C(0, 0, 0), 0.12)),
			Parent = s,
		})
	end
end

return TuneView
