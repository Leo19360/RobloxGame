--!strict
-- Animations du décor, calculées uniquement sur le client (le serveur ne bouge rien) :
--   tag "Spin" : rotation continue (attributs SpinSpeed en degrés/s, SpinAxis "X" | "Y" | "Z")
--   tag "Bob"  : flottement vertical (attributs BobHeight en studs, BobSpeed en cycles/s)
-- Fonctionne avec des Models (pivot) et des BaseParts. Seuls les objets proches de la caméra
-- (ANIM_RADIUS) sont animés : un décor lointain immobile ne se remarque pas.
-- Compatible StreamingEnabled : les objets sont suivis quand ils arrivent et oubliés quand ils partent.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PropAnimator = {}

local ANIM_RADIUS = 700

type Entry = { inst: PVInstance, origin: CFrame, kind: string, phase: number }
local entries: { [Instance]: Entry } = {}

local function pivotOf(inst: PVInstance): CFrame
	return inst:GetPivot()
end

local function add(kind: string)
	return function(inst: Instance)
		if not inst:IsA("PVInstance") then
			return
		end
		entries[inst] = {
			inst = inst,
			origin = pivotOf(inst),
			kind = kind,
			phase = (inst:GetAttribute("Phase") :: number?) or math.random() * math.pi * 2,
		}
	end
end

local function remove(inst: Instance)
	entries[inst] = nil
end

for _, kind in { "Spin", "Bob" } do
	for _, inst in CollectionService:GetTagged(kind) do
		add(kind)(inst)
	end
	CollectionService:GetInstanceAddedSignal(kind):Connect(add(kind))
	CollectionService:GetInstanceRemovedSignal(kind):Connect(remove)
end

local AXES = {
	X = function(a: number) return CFrame.Angles(a, 0, 0) end,
	Y = function(a: number) return CFrame.Angles(0, a, 0) end,
	Z = function(a: number) return CFrame.Angles(0, 0, a) end,
}

RunService.RenderStepped:Connect(function()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local t = os.clock()
	for inst, e in entries do
		if not inst.Parent then
			entries[inst] = nil
			continue
		end
		if (e.origin.Position - eye).Magnitude > ANIM_RADIUS then
			continue
		end
		if e.kind == "Spin" then
			local speed = math.rad((inst:GetAttribute("SpinSpeed") :: number?) or 30)
			local axis = AXES[(inst:GetAttribute("SpinAxis") :: string?) or "Y"] or AXES.Y
			e.inst:PivotTo(e.origin * axis(t * speed + e.phase))
		else
			local height = (inst:GetAttribute("BobHeight") :: number?) or 1.5
			local speed = (inst:GetAttribute("BobSpeed") :: number?) or 0.25
			local y = math.sin(t * speed * math.pi * 2 + e.phase) * height
			e.inst:PivotTo(e.origin * CFrame.new(0, y, 0) * CFrame.Angles(0, math.sin(t * speed + e.phase) * 0.15, 0))
		end
	end
end)

return PropAnimator
