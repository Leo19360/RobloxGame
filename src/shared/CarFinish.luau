--!strict
-- Finitions des voitures : vernis brillant sur la peinture, chrome sur le métal, garnitures satinées.
-- Trois MaterialVariant (MaterialService) faits de cartes uniformes de rugosité et de métal
-- (assets/paint, ids dans assets/paint/ids.json). La couleur reste celle de la pièce (Color),
-- donc chaque rôle garde sa teinte ; seul le reflet change.

local MaterialService = game:GetService("MaterialService")

local CarFinish = {}

-- Les variantes (CarPaint, CarChrome, CarSatin) vivent dans MaterialService, enregistrées dans la place :
-- un script de jeu n'a pas le droit de régler MaterialVariant.BaseMaterial. Pour les recréer, lancer
-- tools/CarFinishSetup.luau dans la barre de commande de Studio (mode Édition) puis enregistrer.
-- Si elles manquent, les pièces gardent simplement leur matériau de base.
function CarFinish.ready(): boolean
	return MaterialService:FindFirstChild("CarPaint") ~= nil
end

-- Rôles de garniture noire : plastique satiné plutôt que vernis
local SATIN = { dark = true, tyre = true, moss = true, cloud = true }

-- Pose la finition d'une pièce de voiture selon son rôle et son matériau (après la couleur)
function CarFinish.apply(p: BasePart, role: string)
	local mat = p.Material
	if mat == Enum.Material.SmoothPlastic then
		if SATIN[role] then
			p.Material = Enum.Material.Plastic
			p.MaterialVariant = "CarSatin"
		else
			p.MaterialVariant = "CarPaint"
		end
	elseif mat == Enum.Material.Metal then
		p.MaterialVariant = "CarChrome"
		-- le chrome reflète le décor : une teinte un peu plus sombre lui donne du contraste
		local c = p.Color
		if c.R + c.G + c.B > 2.4 then
			p.Color = Color3.new(c.R * 0.8, c.G * 0.8, c.B * 0.82)
		end
	elseif mat == Enum.Material.Plastic and role == "tyre" then
		p.MaterialVariant = "CarSatin"
	elseif mat == Enum.Material.Glass then
		p.Reflectance = math.max(p.Reflectance, 0.3)
	end
end

return CarFinish
