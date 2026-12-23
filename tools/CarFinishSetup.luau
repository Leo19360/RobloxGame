-- Finitions des voitures : crée les MaterialVariant dans MaterialService (trois finitions unies et dix motifs).
-- À lancer dans Studio en mode Édition (barre de commande), puis enregistrer la place.
-- Cartes : assets/paint/*.png, motifs dessinés par tools/paint_maps.py (ids dans assets/paint/ids.json).
local MS = game:GetService("MaterialService")
local function mv(name, base, rough, metal, color, studs)
	local v = MS:FindFirstChild(name) or Instance.new("MaterialVariant")
	v.Name = name
	v.BaseMaterial = base
	v.RoughnessMap = "rbxassetid://" .. rough
	v.MetalnessMap = "rbxassetid://" .. metal
	v.ColorMap = if color then "rbxassetid://" .. color else ""
	v.StudsPerTile = studs or 8
	v.Parent = MS
end
mv("CarPaint", Enum.Material.SmoothPlastic, 93257324683594, 80692521070510) -- vernis, léger métallisé
mv("CarChrome", Enum.Material.Metal, 73638104228576, 82164078585697) -- chrome
mv("CarSatin", Enum.Material.Plastic, 133604041150123, 99724305120210) -- plastique satiné
-- Motifs des peintures de l'atelier (Config/TuningConfig) : la couleur de la pièce teinte le motif
local GLOSS, PAINT, SATIN, NONE = 93257324683594, 80692521070510, 133604041150123, 99724305120210
mv("CarCarbone", Enum.Material.SmoothPlastic, GLOSS, PAINT, 114830043396811, 1.8)
mv("CarCamo", Enum.Material.SmoothPlastic, SATIN, NONE, 131115825011375, 8)
mv("CarDamier", Enum.Material.SmoothPlastic, GLOSS, NONE, 117671372737720, 3.6)
mv("CarLave", Enum.Material.SmoothPlastic, SATIN, NONE, 94220316537961, 7)
mv("CarGalaxie", Enum.Material.SmoothPlastic, GLOSS, PAINT, 138779372827678, 9)
mv("CarGivre", Enum.Material.SmoothPlastic, GLOSS, NONE, 98556527982964, 6)
-- Pass de combat, saison 1
mv("CarPull", Enum.Material.SmoothPlastic, SATIN, NONE, 97963222734008, 6)
mv("CarSucre", Enum.Material.SmoothPlastic, GLOSS, NONE, 104004695301946, 6)
mv("CarFeuFroid", Enum.Material.SmoothPlastic, SATIN, NONE, 123339653169917, 7)
mv("CarNuit", Enum.Material.SmoothPlastic, GLOSS, NONE, 94793542493039, 9)
return "ok"
