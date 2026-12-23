--!strict
-- Vie des figurines du gacha (client) : respiration, regard, ailes qui battent, cape, queue, orbites, halos.
-- Chaque groupe de pièces tourne autour de son articulation (Config/PilotKitMeta, joints).
--   local rig = PilotAnim.rig(model, "tom")        -- ou "egg_bronze"
--   PilotAnim.apply(rig, pivot, t, extra?, base?)  -- à chaque image ; t en secondes
-- extra[groupe] : décalage en plus, dans le repère du modèle (ouverture d'un œuf). base : pivot du groupe Base
-- (le nid d'un œuf reste posé pendant que la coquille flotte).

local Meta = require(script.Parent.Config.PilotKitMeta)

local PilotAnim = {}

export type Rig = {
	model: Model,
	parts: { { part: BasePart, group: string, offset: CFrame } },
	joints: { [string]: Vector3 },
	groups: { [string]: CFrame },
	hover: boolean,
	phase: number,
	count: number, -- pièces présentes : avec le streaming, le modèle peut arriver en plusieurs fois
}

local CF = CFrame.new
local A = CFrame.Angles
local sin = math.sin

-- Pilotes qui flottent au-dessus du sol
local HOVER = { fantome = true, comete = true, phenix = true, vitesse = true, eclipse = true, supernova = true, trounoir = true }
local EGG_CENTER = Vector3.new(0, 2.25, 0)

function PilotAnim.rig(model: Model, id: string): Rig
	local meta = Meta[id]
	local scale = model:GetScale()
	local pivot = model:GetPivot()
	local rig: Rig = { model = model, parts = {}, joints = {}, groups = {}, hover = HOVER[id] == true, phase = #id * 1.7 + string.byte(id) * 0.6, count = 0 }
	for _, d in model:GetChildren() do
		local group = d:GetAttribute("Group")
		if d:IsA("BasePart") and type(group) == "string" then
			table.insert(rig.parts, { part = d, group = group, offset = pivot:ToObjectSpace(d.CFrame) })
			local j = meta and meta.joints[group]
			rig.joints[group] = if j then j * scale else Vector3.zero
		end
	end
	rig.count = #model:GetChildren()
	return rig
end

-- Mouvement d'un groupe à l'instant t (rotation autour de l'articulation, puis décalage)
local function motion(group: string, t: number, joint: Vector3): (CFrame, number)
	if group == "Head" then
		return A(sin(t * 0.9) * 0.04, sin(t * 0.53) * 0.2, sin(t * 0.7) * 0.04), sin(t * 2.1) * 0.03
	elseif group == "ArmL" then
		return A(sin(t * 1.1) * 0.045, 0, sin(t * 0.9) * 0.03), sin(t * 2.1) * 0.02
	elseif group == "ArmR" then
		return A(sin(t * 1.1 + 1.4) * 0.045, 0, sin(t * 0.9 + 1) * 0.03), sin(t * 2.1) * 0.02
	elseif group == "WingL" then -- +X dans Blender, donc -X ici
		local s = sin(t * 2.6)
		return A(0, s * 0.2, s * -0.14), 0
	elseif group == "WingR" then
		local s = sin(t * 2.6)
		return A(0, s * -0.2, s * 0.14), 0
	elseif group == "Cape" then
		return A(-0.05 - sin(t * 1.3) * 0.05, sin(t * 0.8) * 0.05, sin(t * 1.1) * 0.02), 0
	elseif group == "Tail" then
		return A(sin(t * 1.2) * 0.05, sin(t * 1.5) * 0.12, 0), 0
	elseif group == "Orbit" then
		return A(0, t * 0.7, 0), sin(t * 1.4) * 0.08
	elseif group == "Halo" then
		return A(0, 0, t * 0.25), 0
	elseif group == "Float" then
		return CFrame.identity, sin(t * 1.7) * 0.08
	elseif group == "Flame" then
		return A(sin(t * 7) * 0.05, 0, sin(t * 9.3) * 0.05), sin(t * 11) * 0.02
	elseif group == "SpinA" or group == "SpinB" then
		local n = (joint - EGG_CENTER) / Vector3.new(1, 1.6, 1) -- normale de la coquille ; au centre : axe vertical
		local axis = if n.Magnitude < 0.2 then Vector3.yAxis else n.Unit
		return CFrame.fromAxisAngle(axis, if group == "SpinA" then t * 0.9 else t * -1.5), 0
	end
	return CFrame.identity, 0
end

function PilotAnim.apply(rig: Rig, pivot: CFrame, t: number, extra: { [string]: CFrame }?, base: CFrame?)
	t += rig.phase
	if rig.hover then
		pivot *= CF(0, 0.12 + sin(t * 1.5) * 0.12, 0)
	end
	for group, joint in rig.joints do
		local rot, up = motion(group, t, joint)
		local cf = CF(joint + Vector3.new(0, up, 0)) * rot * CF(-joint)
		if extra and extra[group] then
			cf = extra[group] * cf
		end
		rig.groups[group] = (if group == "Base" and base then base else pivot) * cf
	end
	for _, p in rig.parts do
		p.part.CFrame = rig.groups[p.group] * p.offset
	end
end

return PilotAnim
