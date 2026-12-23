--!strict
-- Lieux tenus par un personnage, en pièces Blender (blender/shopkit.py → ServerStorage.ShopKit) :
--   hookGarage  : petit garage à crochets devant chaque base (le mécano) ;
--   chiefCorner : table à plans du chef de chantier, devant la base ;
--   atelier     : l'atelier de la colline, où l'on personnalise ses voitures (la peintre). Le modèle porte le tag
--                 « Atelier » et l'attribut Turntable (dessus du plateau tournant) : la voiture qui s'y trouve est
--                 posée par le client de chaque joueur (AtelierController).
-- Les collisions sont des blocs simples et invisibles.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopKitMeta = require(ReplicatedStorage:WaitForChild("Shared").Config.ShopKitMeta)
local Env = require(script.Parent.Env)
local Kit = require(script.Parent.Kit)
local NpcService = require(script.Parent.NpcService)

local ShopStation = {}

local C, V = Color3.fromRGB, Vector3.new
local M = Enum.Material
local piece = Kit.loader("ShopKit", ShopKitMeta :: Kit.Meta)
local block = Kit.block

local CREAM, CONCRETE, DARK, STEEL, CHROME = C(238, 230, 214), C(176, 180, 192), C(38, 41, 54), C(104, 111, 136), C(206, 214, 230)
local YELLOW, RED, WOOD, RUBBER = C(255, 190, 40), C(222, 48, 44), C(168, 112, 66), C(28, 29, 35)

local function signText(f: Instance, cf: CFrame, size: Vector3, str: string, color: Color3)
	local p = Env.deco(f, size, cf, DARK)
	p.Transparency = 1
	p.CastShadow = false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	local k = math.min(50, 112 / size.Y) -- TextScaled s'arrête à 100 px : au-delà, le texte ne remplirait plus la plaque
	g.CanvasSize = Vector2.new(size.X * k, size.Y * k)
	g.LightInfluence = 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.94, 0.84)
	t.Position = UDim2.fromScale(0.03, 0.08)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = str
	t.TextColor3 = color
	t.Parent = g
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = C(20, 20, 28)
	stroke.Parent = t
end

-- cf : au sol, au centre du garage (15 × 10 studs), façade vers -Z
function ShopStation.hookGarage(parent: Instance, cf: CFrame, color: Color3)
	local f = Env.model(parent, "HookGarage")
	local pale = color:Lerp(Color3.new(1, 1, 1), 0.25)
	piece(f, "HG_Slab", cf, CONCRETE)
	piece(f, "HG_Walls", cf, CREAM)
	piece(f, "HG_Roof", cf, DARK)
	piece(f, "HG_Trim", cf, color)
	piece(f, "HG_Shutter", cf, STEEL, M.Metal)
	piece(f, "HG_Sign", cf, C(28, 30, 42))
	piece(f, "HG_SignFrame", cf, YELLOW)
	piece(f, "HG_Wood", cf, WOOD)
	piece(f, "HG_Metal", cf, STEEL)
	piece(f, "HG_HookSteel", cf, CHROME, M.Metal)
	piece(f, "HG_HookGold", cf, C(255, 196, 60), M.Metal)
	piece(f, "HG_HookIce", cf, C(110, 215, 255))
	piece(f, "HG_Red", cf, RED)
	piece(f, "HG_Chrome", cf, CHROME)
	piece(f, "HG_Rubber", cf, RUBBER)
	piece(f, "HG_Hazard", cf, YELLOW)
	piece(f, "HG_BigHook", cf, C(196, 204, 222), M.Metal)
	piece(f, "HG_BigBand", cf, pale)
	local glow = piece(f, "HG_Glow", cf, C(255, 226, 160), M.Neon)
	if glow then
		Env.nightLight(glow, "PointLight", C(255, 226, 170), 20, 1.2)
	end
	signText(f, cf * CFrame.new(0, 10.25, -6.02), V(10.8, 2.2, 0.1), "CROCHETS", C(255, 206, 70))

	-- fondation sous la dalle (le trottoir est plus haut que l'herbe), sol, murs, poteaux, établi, toit, pneus, bidon
	Env.part(f, V(14.8, 1.4, 9.8), cf * CFrame.new(0, -0.7, -0.2), CONCRETE)
	block(f, V(15, 0.3, 10), cf * CFrame.new(0, 0.15, -0.2))
	block(f, V(13.8, 9.2, 0.5), cf * CFrame.new(0, 4.6, 4.5))
	for _, sd in { -1, 1 } do
		block(f, V(0.5, 9.2, 9), cf * CFrame.new(sd * 7, 4.6, 0))
		block(f, V(1.2, 8, 1.2), cf * CFrame.new(sd * 6.75, 4, -4.45))
	end
	block(f, V(11.2, 3.1, 2.2), cf * CFrame.new(0, 1.55, 3.1))
	block(f, V(15.6, 1.2, 10.6), cf * CFrame.new(0, 9.4, -0.3) * CFrame.Angles(math.rad(-9), 0, 0))
	block(f, V(3, 2.6, 4.6), cf * CFrame.new(8.7, 1.3, -3.9))
	block(f, V(1.9, 2.9, 1.9), cf * CFrame.new(-8.6, 1.45, -3.2))
	NpcService.place(f, "meca", cf * CFrame.new(0, 0.3, -2.2), 12, V(0, 6.6, -3)) -- nom devant le linteau
end

-- cf : au sol, au centre de la table à plans ; le chef est derrière, tourné vers -Z
function ShopStation.chiefCorner(parent: Instance, cf: CFrame)
	local f = Env.model(parent, "ChiefCorner")
	piece(f, "CH_Wood", cf, C(198, 146, 92))
	piece(f, "CH_Metal", cf, STEEL)
	piece(f, "CH_Blue", cf, C(48, 112, 232))
	piece(f, "CH_White", cf, C(244, 244, 248))
	piece(f, "CH_Cone", cf, C(255, 120, 30))
	piece(f, "CH_Red", cf, RED)
	piece(f, "CH_Brick", cf, C(196, 84, 60))
	block(f, V(4.8, 2.9, 2.5), cf * CFrame.new(0, 1.45, 0))
	block(f, V(4.1, 3, 0.6), cf * CFrame.new(-5.5, 1.5, 0.6))
	block(f, V(4.6, 1.2, 4), cf * CFrame.new(5.9, 0.6, 0.1))
	for _, x in { -3, 3 } do
		block(f, V(1.2, 1.8, 1.2), cf * CFrame.new(x, 0.9, -1.4))
	end
	NpcService.place(f, "chef", cf * CFrame.new(0, 0, 2.5), 11)
end

-- cf : au sol, au centre du bâtiment (41 × 29 studs, rampe devant), façade vers -Z
function ShopStation.atelier(parent: Instance, cf: CFrame): Model
	local f = Env.model(parent, "Atelier")
	local TEAL, PINK, SUN, VIOLET = C(20, 178, 200), C(255, 70, 150), C(255, 196, 40), C(140, 84, 255)
	local ROOF = C(52, 56, 74)
	piece(f, "AT_Slab", cf, CONCRETE)
	piece(f, "AT_Tiles", cf, C(58, 62, 80))
	piece(f, "AT_Walls", cf, CREAM)
	piece(f, "AT_Brick", cf, C(196, 88, 62))
	piece(f, "AT_Beam", cf, TEAL)
	piece(f, "AT_Roof", cf, ROOF)
	piece(f, "AT_Gable", cf, CREAM)
	piece(f, "AT_SkyFrame", cf, STEEL)
	piece(f, "AT_SkyGlass", cf, C(255, 232, 180), M.Neon)
	piece(f, "AT_Sign", cf, C(28, 30, 42))
	piece(f, "AT_SignGlow", cf, C(70, 235, 255), M.Neon)
	piece(f, "AT_CanMetal", cf, CHROME, M.Metal)
	piece(f, "AT_CanColor", cf, PINK)
	piece(f, "AT_CanWhite", cf, C(248, 248, 252))
	piece(f, "AT_Drop", cf, PINK)
	piece(f, "AT_Turntable", cf, STEEL)
	piece(f, "AT_TurnGlow", cf, C(70, 235, 255), M.Neon)
	piece(f, "AT_TurnGrip", cf, DARK)
	piece(f, "AT_Arch", cf, C(126, 134, 160), M.Metal)
	piece(f, "AT_JetCyan", cf, TEAL)
	piece(f, "AT_JetPink", cf, PINK)
	piece(f, "AT_JetYellow", cf, SUN)
	piece(f, "AT_Tyres", cf, RUBBER)
	piece(f, "AT_Rims", cf, CHROME, M.Metal)
	piece(f, "AT_Metal", cf, STEEL)
	piece(f, "AT_WingA", cf, RED)
	piece(f, "AT_WingB", cf, SUN)
	piece(f, "AT_WingC", cf, VIOLET)
	piece(f, "AT_PaintCyan", cf, TEAL)
	piece(f, "AT_PaintPink", cf, PINK)
	piece(f, "AT_PaintYellow", cf, SUN)
	piece(f, "AT_PaintPurple", cf, VIOLET)
	piece(f, "AT_Red", cf, RED)
	piece(f, "AT_Chrome", cf, CHROME, M.Metal)
	piece(f, "AT_Wood", cf, WOOD)
	piece(f, "AT_Tools", cf, CHROME, M.Metal)
	piece(f, "AT_Dark", cf, DARK)
	piece(f, "AT_Hazard", cf, YELLOW)
	local lamps = piece(f, "AT_Lamps", cf, C(255, 240, 210), M.Neon)
	if lamps then
		-- l'intérieur est à l'ombre du toit : deux lumières douces, toujours allumées
		for _, z in { -7, 5 } do
			local at = Instance.new("Attachment")
			at.Position = V(0, -1.5, z)
			at.Parent = lamps
			local l = Instance.new("PointLight")
			l.Color = C(255, 240, 215)
			l.Range = 26
			l.Brightness = 0.8
			l.Parent = at
		end
	end
	signText(f, cf * CFrame.new(0, 15.6, -15.27), V(21, 3.9, 0.1), "ATELIER", C(255, 206, 70))

	-- dalle, rampe, plateau
	block(f, V(41.2, 0.5, 28.8), cf * CFrame.new(0, 0.25, -0.3))
	local ramp = Env.wedge(f, V(26, 0.5, 3.3), cf * CFrame.new(0, 0.25, -16.25), CONCRETE, nil, true)
	ramp.Transparency, ramp.CanQuery = 1, false
	local disc = block(f, V(0.55, 18.4, 18.4), cf * CFrame.new(0, 0.775, -1.5) * CFrame.Angles(0, 0, math.rad(90)))
	disc.Shape = Enum.PartType.Cylinder
	-- murs et toit : blocs opaques cachés dans l'épaisseur des pièces, pour que la caméra reste à l'intérieur
	local function hidden(size: Vector3, at: CFrame, color: Color3)
		Env.part(f, size, cf * at, color, nil, { CastShadow = false })
	end
	for _, sd in { -1, 1 } do
		hidden(V(0.2, 12, 25.8), CFrame.new(sd * 19.83, 6.5, 0.5), CREAM)
		block(f, V(2.6, 11.6, 2.2), cf * CFrame.new(sd * 19.6, 6.3, -13))
	end
	hidden(V(39.6, 12, 0.2), CFrame.new(0, 6.5, 13.33), CREAM)
	for i = 0, 2 do
		hidden(V(14.6, 0.16, 27.4), CFrame.new(13.33 - i * 13.333, 15.72, -0.2) * CFrame.Angles(0, 0, math.rad(-23.5)), ROOF)
	end
	-- mobilier : râtelier à roues, pile de pneus, ailerons, étagère et pots de peinture, servantes, moteur, arche
	block(f, V(2.6, 8.6, 18), cf * CFrame.new(-18.5, 4.8, -2))
	block(f, V(3.4, 4.4, 3.4), cf * CFrame.new(-16.4, 2.7, 10.6))
	block(f, V(2.4, 10, 7.4), cf * CFrame.new(18.4, 5.5, -5))
	block(f, V(2.4, 9.2, 7.6), cf * CFrame.new(18.4, 5.1, 8.2))
	block(f, V(3.4, 1.5, 3.2), cf * CFrame.new(14.8, 1.25, 11))
	block(f, V(13.4, 4.2, 3), cf * CFrame.new(3.2, 2.6, 11.7))
	block(f, V(4.8, 4.8, 3), cf * CFrame.new(-11.4, 2.9, 10.5))
	for _, sd in { -1, 1 } do
		block(f, V(1.8, 5.5, 2), cf * CFrame.new(sd * 9.9, 3.2, 5.5))
	end
	f:SetAttribute("Turntable", cf * CFrame.new(0, 1.05, -1.5))
	CollectionService:AddTag(f, "Atelier")
	NpcService.place(f, "peintre", cf * CFrame.new(12.4, 0.5, -10.4) * CFrame.Angles(0, math.rad(32), 0), 13)
	return f
end

return ShopStation
