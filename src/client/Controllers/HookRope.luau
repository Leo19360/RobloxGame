--!strict
-- Cordes du crochet, à la place des traits (Beam) semi-transparents :
--   * chain() : une vraie chaîne de maillons en acier (un maillon jaune tous les 6), qui pend
--     un peu entre ses deux bouts. Pour les cordes courtes (grue -> main, main -> crochet).
--   * cable() : un câble opaque à bandes jaunes et noires (comme la flèche de la dépanneuse),
--     pour la longue corde du vol, trop longue pour des maillons.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HookRope = {}

local LINK_STEP = 0.55 -- écart entre deux maillons (studs)
local LINK = Vector3.new(0.16, 0.42, 0.72) -- épaisseur, largeur, longueur d'un maillon
local STEEL = Color3.fromRGB(62, 64, 72)
local GOLD = Color3.fromRGB(255, 196, 36)
local FAR = CFrame.new(0, -5000, 0)

local folder: Folder? = nil
local function root(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "HookRopes"
	f.Parent = Workspace
	folder = f
	return f
end

export type Chain = {
	links: { BasePart },
	set: (self: Chain, a: Vector3, b: Vector3, sag: number?) -> (),
	hide: (self: Chain) -> (),
	destroy: (self: Chain) -> (),
	shown: number,
}

local function bezier(a: Vector3, c: Vector3, b: Vector3, t: number): Vector3
	local u = 1 - t
	return a * (u * u) + c * (2 * u * t) + b * (t * t)
end

local function setChain(self: Chain, a: Vector3, b: Vector3, sag: number?)
	local len = (b - a).Magnitude
	local links = self.links
	local n = math.clamp(math.floor(len / LINK_STEP) + 1, 2, #links)
	local mid = (a + b) / 2 - Vector3.new(0, sag or math.min(1.5, len * 0.08), 0)
	local parts = table.create(#links)
	local cfs = table.create(#links)
	local prev = a
	for i = 1, #links do
		local cf = FAR
		if i <= n then
			local p = bezier(a, mid, b, (i - 0.5) / n)
			local nxt = bezier(a, mid, b, math.min(1, i / n))
			local dir = nxt - prev
			if dir.Magnitude < 1e-3 then
				dir = b - a
			end
			if dir.Magnitude < 1e-3 then
				dir = Vector3.new(0, -1, 0)
			end
			local up = if math.abs(dir.Unit.Y) > 0.95 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
			-- Les maillons alternent de 90° autour de l'axe : l'effet chaîne
			cf = CFrame.lookAt(p, p + dir, up) * CFrame.Angles(0, 0, if i % 2 == 0 then math.rad(90) else 0)
			prev = nxt
		end
		parts[i] = links[i]
		cfs[i] = cf
	end
	self.shown = n
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function hideChain(self: Chain)
	if self.shown == 0 then
		return
	end
	self.shown = 0
	local cfs = table.create(#self.links, FAR)
	Workspace:BulkMoveTo(self.links, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function destroyChain(self: Chain)
	for _, p in self.links do
		p:Destroy()
	end
	table.clear(self.links)
end

-- Chaîne d'au plus maxLength studs (au-delà, les maillons s'écartent).
function HookRope.chain(maxLength: number): Chain
	local links = {}
	local count = math.max(4, math.ceil(maxLength / LINK_STEP))
	for i = 1, count do
		local p = Instance.new("Part")
		p.Name = "Link"
		p.Size = LINK
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Metal
		p.Color = if i % 6 == 0 then GOLD else STEEL
		p.CFrame = FAR
		p.Parent = root()
		links[i] = p
	end
	local self: Chain = { links = links, set = setChain, hide = hideChain, destroy = destroyChain, shown = 1 }
	self:hide()
	return self
end

-- Une chaîne qui suit un Beam existant (mêmes attachements) ; le Beam devient invisible et ne sert
-- plus qu'à dire si la corde est affichée (Beam.Enabled).
function HookRope.follow(beam: Beam, maxLength: number): Chain
	beam.Transparency = NumberSequence.new(1)
	local c = HookRope.chain(maxLength)
	RunService.RenderStepped:Connect(function()
		local a0, a1 = beam.Attachment0, beam.Attachment1
		if beam.Enabled and a0 and a1 and beam.Parent then
			c:set(a0.WorldPosition, a1.WorldPosition)
		else
			c:hide()
		end
	end)
	return c
end

-- Câble opaque à bandes jaunes/noires (10 bandes nettes sur toute sa longueur).
function HookRope.cable(beam: Beam, width: number)
	local keys = {}
	local bands = 10
	for i = 0, bands - 1 do
		local c = if i % 2 == 0 then GOLD else Color3.fromRGB(34, 34, 40)
		table.insert(keys, ColorSequenceKeypoint.new(i / bands, c))
		table.insert(keys, ColorSequenceKeypoint.new(if i == bands - 1 then 1 else (i + 1) / bands - 0.001, c))
	end
	beam.Color = ColorSequence.new(keys)
	beam.Transparency = NumberSequence.new(0)
	beam.LightInfluence = 0.4
	beam.LightEmission = 0
	beam.Width0 = width
	beam.Width1 = width
	beam.FaceCamera = true
end

return HookRope
