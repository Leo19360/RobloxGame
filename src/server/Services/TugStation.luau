--!strict
-- Station de tir à la corde d'une base (îlot central du circuit) : sol de salle de sport, podium du tireur
-- et son cale-pied, piste à rails, lampes de progression, portique, panneau du niveau, matériel.
-- Les pièces viennent de Blender (blender/tugkit.py → ServerStorage.TugKit, une MeshPart par couleur) ; les
-- collisions sont des blocs simples et invisibles. La voiture, la corde, les lampes et le personnage sont
-- animés par le client (TrainingController) ; l'invite d'amélioration est posée par TrainingService.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local T = require(Shared.Config.TrainingConfig)
local Meta = require(Shared.Config.TugKitMeta) :: { [string]: { size: Vector3, center: Vector3, tris: number } }
local Env = require(script.Parent.Env)

local TugStation = {}

local C, V = Color3.fromRGB, Vector3.new
local M = Enum.Material

local STEEL, DARK, RUBBER, WHITE = C(92, 98, 120), C(40, 43, 56), C(26, 27, 33), C(240, 240, 245)
local YELLOW, ROPE = C(255, 196, 50), C(196, 158, 98)

local function piece(parent: Instance, name: string, cf: CFrame, color: Color3, material: Enum.Material?): MeshPart?
	local kit = ServerStorage:FindFirstChild("TugKit")
	local src = kit and kit:FindFirstChild(name, true)
	local m = Meta[name]
	if not src or not src:IsA("MeshPart") or not m then
		return nil
	end
	local p = src:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TextureID = ""
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.CastShadow = p.Material ~= M.Neon and math.max(m.size.X, m.size.Y, m.size.Z) > 2.5 and m.size.Y > 0.5
	p.Size = m.size
	p.CFrame = cf * CFrame.new(m.center)
	p.Parent = parent
	return p
end

local function block(parent: Instance, size: Vector3, cf: CFrame): Part
	return Env.part(parent, size, cf, DARK, M.SmoothPlastic, { Transparency = 1, CanQuery = false, CastShadow = false })
end

local function surface(part: BasePart, face: Enum.NormalId, canvas: Vector2, name: string): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Name = name
	g.Face = face
	g.CanvasSize = canvas
	g.LightInfluence = 0
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.Parent = part
	return g
end

local function line(parent: Instance, name: string, text: string, y: number, h: number, color: Color3, font: Enum.Font?)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(0.92, h)
	l.Position = UDim2.fromScale(0.04, y)
	l.Font = font or Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = C(24, 24, 32)
	stroke.Parent = l
end

function TugStation.build(static: Instance, cf: CFrame, color: Color3)
	local f = Instance.new("Folder")
	f.Name = "TugStation"
	f.Parent = static
	local glow = color:Lerp(Color3.new(1, 1, 1), 0.12)
	local w, top = T.LANE_W, T.LANE_TOP
	local zc, len = (T.LANE_Z0 + T.LANE_Z1) / 2, T.LANE_Z1 - T.LANE_Z0
	local ground = cf * CFrame.new(0, 0.1, 0) -- dessus de l'herbe de l'îlot
	local pad = cf * CFrame.new(T.PAD)

	-- Sol de la salle
	local floor = pad * CFrame.new(0, 0.1, 0)
	piece(f, "Floor", floor, DARK)
	piece(f, "Floor_Trim", floor, color)
	piece(f, "Floor_Tiles", floor, C(58, 62, 78))

	-- Piste : dalle, chemins de roulement, rails, bandes de danger, filets lumineux
	Env.part(f, V(w, top, len), cf * CFrame.new(0, top / 2, zc), C(48, 51, 64), M.SmoothPlastic).Name = "Lane"
	local lane = cf * CFrame.new(0, 0, zc)
	piece(f, "Lane_Tracks", lane, C(78, 83, 102), M.Metal)
	piece(f, "Lane_Rails", lane, STEEL)
	piece(f, "Lane_Hazard", lane, YELLOW)
	piece(f, "Lane_Glow", lane, glow, M.Neon)
	for _, sd in { -1, 1 } do
		block(f, V(1.2, 0.92, len), lane * CFrame.new(sd * (w / 2 + 0.6), 0.46, 0))
	end
	-- Ligne d'arrivée de la voiture (damier) devant le podium
	local zEnd = T.PAD.Z - T.GAP
	for i = 0, 9 do
		for j = 0, 1 do
			Env.deco(f, V(w / 10, 0.06, 0.6), cf * CFrame.new(-w / 2 + (i + 0.5) * w / 10, top + 0.05, zEnd + 0.3 + j * 0.6), if (i + j) % 2 == 0 then C(255, 255, 255) else C(28, 28, 34)).CastShadow = false
		end
	end
	-- Lampes de progression : une paire par traction, allumées par le client
	for i = 1, T.PULLS do
		for _, sd in { -1, 1 } do
			local at = ground * CFrame.new(sd * 7.5, 0, 21 + (i - 1) * 2.35)
			piece(f, "Step_Body", at, DARK)
			local lens = piece(f, "Step_Lens", at, C(70, 74, 90))
			if lens then
				lens.Name = "Step" .. i
				lens:SetAttribute("On", glow)
			end
		end
	end

	-- Podium du tireur (le dessus, à 0,7, porte le joueur)
	local disc = Env.part(f, V(0.7, T.PAD_RADIUS * 2, T.PAD_RADIUS * 2), pad * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)), C(66, 70, 88), M.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	disc.Name = "TugPad"
	piece(f, "Pad_Base", pad, STEEL)
	piece(f, "Pad_Glow", pad, glow, M.Neon)
	piece(f, "Pad_Grip", pad, RUBBER)
	piece(f, "Foot_Bar", pad, STEEL)
	piece(f, "Foot_Grip", pad, YELLOW)
	piece(f, "Coil", pad * CFrame.new(T.COIL), ROPE, M.Fabric)

	-- Portique au-dessus de la piste : enseigne des deux côtés
	local arch = ground * CFrame.new(0, 0, 41)
	piece(f, "Arch", arch, STEEL)
	piece(f, "Arch_Plate", arch, C(28, 30, 40))
	piece(f, "Arch_Color", arch, color)
	piece(f, "Arch_Glow", arch, glow, M.Neon)
	for _, sd in { -1, 1 } do
		block(f, V(1.8, 9.4, 2), arch * CFrame.new(sd * 8.1, 4.7, 0))
	end
	local sign = Env.deco(f, V(12.4, 3.2, 1.7), arch * CFrame.new(0, 11.75, 0), DARK)
	sign.Name = "ArchSign"
	sign.Transparency = 1
	sign.CastShadow = false
	local pale = color:Lerp(Color3.new(1, 1, 1), 0.55)
	line(surface(sign, Enum.NormalId.Front, Vector2.new(744, 192), "ArchFront"), "Title", "TIR À LA CORDE", 0.12, 0.76, pale)
	local back = surface(sign, Enum.NormalId.Back, Vector2.new(744, 192), "ArchBack")
	line(back, "Title", "TIRE !", 0.02, 0.56, pale)
	line(back, "Force", "", 0.6, 0.34, C(140, 240, 150))
	Env.nightLight(sign, "PointLight", C(255, 244, 225), 30, 1.6)

	-- Panneau du niveau, lisible depuis le podium et depuis l'entrée de la base
	local boardCf = ground * CFrame.new(14.6, 0, 33.5) * CFrame.Angles(0, math.rad(-35), 0)
	piece(f, "Board_Frame", boardCf, STEEL)
	piece(f, "Board_Top", boardCf, color)
	local board = Env.part(f, V(12, 6.6, 0.6), boardCf * CFrame.new(0, 6.2, 0), C(26, 28, 38), M.SmoothPlastic)
	board.Name = "TrainBoard"
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local bg = surface(board, face, Vector2.new(720, 400), "TrainGui")
		line(bg, "Title", "TIR À LA CORDE", 0.04, 0.2, color:Lerp(C(255, 255, 255), 0.45))
		line(bg, "Level", "", 0.28, 0.16, C(255, 255, 255))
		line(bg, "Gain", "", 0.47, 0.14, C(140, 240, 150), Enum.Font.GothamBold)
		line(bg, "Next", "", 0.66, 0.12, C(255, 214, 110), Enum.Font.GothamBold)
		line(bg, "Owner", "", 0.82, 0.11, C(190, 194, 210), Enum.Font.GothamBold)
	end

	-- Matériel : râtelier à haltères, pneu de tracteur, kettlebells, bol de magnésie
	local function put(name: string, x: number, z: number, yaw: number, c: Color3, material: Enum.Material?)
		piece(f, name, floor * CFrame.new(x, 0.3, z - T.PAD.Z) * CFrame.Angles(0, math.rad(yaw), 0), c, material)
	end
	put("Rack", -12.8, 34.5, -90, STEEL)
	put("Dumbbells", -12.8, 34.5, -90, RUBBER)
	block(f, V(2.4, 4, 7), floor * CFrame.new(-12.8, 2.3, 34.5 - T.PAD.Z))
	put("Tire", -11.2, 45, 0, RUBBER)
	block(f, V(4.4, 1.5, 4.4), floor * CFrame.new(-11.2, 1.05, 45 - T.PAD.Z))
	for i, p in { V(-11.2, 0, 40.4), V(-13, 0, 41.2), V(10.4, 0, 46.4) } do
		put("Kettlebell", p.X, p.Z, i * 50, if i == 2 then DARK else color)
		put("Kettlebell_Band", p.X, p.Z, i * 50, WHITE)
	end
	put("Chalk_Stand", 7.6, 48.4, 0, STEEL)
	put("Chalk", 7.6, 48.4, 0, WHITE, M.Sand)

	-- Projecteurs tournés vers le podium, voiles à l'entrée de la piste
	for _, sd in { -1, 1 } do
		local at = ground * CFrame.new(sd * 13.2, 0.3, 40) * CFrame.Angles(0, math.rad(180 + sd * 45), 0)
		piece(f, "Spot_Body", if sd > 0 then at else at, STEEL)
		local lens = piece(f, "Spot_Lens", at, C(255, 246, 220), M.Neon)
		if lens then
			Env.nightLight(lens, "PointLight", C(255, 240, 210), 22, 1.1)
		end
		local flag = ground * CFrame.new(sd * 9.4, 0, 1.5) * CFrame.Angles(0, if sd > 0 then math.pi else 0, 0)
		piece(f, "Flag_Pole", flag, STEEL)
		piece(f, "Flag_Cloth", flag, color)
	end
end

return TugStation
