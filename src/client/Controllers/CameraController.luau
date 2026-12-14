--!strict
-- Petits effets de caméra : élan au lancer (champ de vision) et tremblement quand le crochet accroche.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CameraController = {}

local BASE_FOV = 70
local shakeUntil = 0
local shakeStrength = 0

function CameraController.kick()
	local camera = Workspace.CurrentCamera
	camera.FieldOfView = BASE_FOV + 8
	TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = BASE_FOV }):Play()
end

-- Élan plus fort et réglable (Décrochage & Boost)
function CameraController.kickBy(extra: number, duration: number)
	local camera = Workspace.CurrentCamera
	camera.FieldOfView = BASE_FOV + extra
	TweenService:Create(camera, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = BASE_FOV }):Play()
end

function CameraController.shake(strength: number)
	shakeStrength = strength
	shakeUntil = os.clock() + 0.35
end

RunService:BindToRenderStep("HookShake", Enum.RenderPriority.Camera.Value + 1, function()
	local left = shakeUntil - os.clock()
	if left <= 0 then
		return
	end
	local s = shakeStrength * left / 0.35
	local camera = Workspace.CurrentCamera
	camera.CFrame *= CFrame.Angles(math.rad(math.random(-10, 10) / 10 * s), math.rad(math.random(-10, 10) / 10 * s), 0)
end)

return CameraController
