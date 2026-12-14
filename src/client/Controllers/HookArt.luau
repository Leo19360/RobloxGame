--!strict
-- Modèle 3D d'un crochet pour l'aperçu de la boutique (et plus tard le crochet lancé).
-- Si le kit Blender est importé (ReplicatedStorage.ArtKit.Hooks.<Hook_X>, étape 2.8), on le clone.
-- Sinon on construit une forme de secours en Parts aux couleurs du crochet : oeil, collier, tige et
-- crochet en J (3 griffes pour le grappin, 2 bras pour l'ancre). Origine = point d'attache du câble,
-- le crochet pend vers -Y.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HookConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.HookConfig)

local HookArt = {}

local function seg(model: Model, a: Vector3, b: Vector3, thick: number, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = Vector3.new((b - a).Magnitude + thick * 0.6, thick, thick)
	p.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	p.Parent = model
	return p
end

local function ball(model: Model, at: Vector3, size: number, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = Vector3.one * size
	p.CFrame = CFrame.new(at)
	p.Parent = model
	return p
end

-- Arc dans le plan XY, tourné de yaw autour de Y
local function arcPoints(center: Vector2, radius: number, a0: number, a1: number, steps: number, yaw: number): { Vector3 }
	local out = {}
	local rot = CFrame.Angles(0, yaw, 0)
	for i = 0, steps do
		local a = math.rad(a0 + (a1 - a0) * i / steps)
		local p = Vector3.new(center.X + radius * math.cos(a), center.Y + radius * math.sin(a), 0)
		table.insert(out, rot * p)
	end
	return out
end

local function fallback(hook: HookConfig.Hook): Model
	local model = Instance.new("Model")
	model.Name = hook.model
	local glow = hook.index >= 4
	local main, accent = hook.color, hook.accent
	-- Oeil
	local eye = arcPoints(Vector2.new(0, -0.55), 0.45, 90, 450, 12, 0)
	for i = 1, #eye - 1 do
		seg(model, eye[i], eye[i + 1], 0.24, accent)
	end
	-- Collier et tige
	seg(model, Vector3.new(0, -1.0, 0), Vector3.new(0, -1.35, 0), 0.62, accent)
	if glow then
		seg(model, Vector3.new(0, -1.15, 0), Vector3.new(0, -1.2, 0), 0.7, accent, Enum.Material.Neon)
	end
	seg(model, Vector3.new(0, -1.35, 0), Vector3.new(0, -2.5, 0), 0.44, main)
	-- Griffes
	local arms = if hook.id == "tow" then 3 elseif hook.id == "astral" then 2 else 1
	for k = 0, arms - 1 do
		local yaw = if arms == 2 then k * math.pi else k * 2 * math.pi / arms
		local pts = arcPoints(Vector2.new(0.75, -2.5), 0.75, 180, 390, 10, yaw)
		for i = 1, #pts - 1 do
			local t = i / #pts
			seg(model, pts[i], pts[i + 1], 0.44 - 0.2 * t, if i % 4 == 0 then accent else main)
		end
		ball(model, pts[#pts], 0.3, accent, if glow then Enum.Material.Neon else nil)
	end
	return model
end

-- Renvoie un Model neuf (non parenté) dont le pivot est le point d'attache du câble.
function HookArt.build(hookId: string): Model
	local hook = HookConfig.byId[hookId] or HookConfig.byId[HookConfig.DEFAULT]
	local kit = ReplicatedStorage:FindFirstChild("ArtKit")
	local hooks = kit and kit:FindFirstChild("Hooks")
	local source = hooks and hooks:FindFirstChild(hook.model)
	local model: Model
	if source and source:IsA("Model") then
		model = source:Clone()
	else
		model = fallback(hook)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	model.WorldPivot = CFrame.new()
	return model
end

return HookArt
