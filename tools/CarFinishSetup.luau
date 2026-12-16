-- Finitions des voitures : crée les trois MaterialVariant dans MaterialService.
-- À lancer dans Studio en mode Édition (barre de commande), puis enregistrer la place.
-- Cartes uniformes : assets/paint/*.png (ids dans assets/paint/ids.json).
local MS = game:GetService("MaterialService")
local function mv(name, base, rough, metal)
	local v = MS:FindFirstChild(name) or Instance.new("MaterialVariant")
	v.Name = name
	v.BaseMaterial = base
	v.RoughnessMap = "rbxassetid://" .. rough
	v.MetalnessMap = "rbxassetid://" .. metal
	v.StudsPerTile = 8
	v.Parent = MS
end
mv("CarPaint", Enum.Material.SmoothPlastic, 93257324683594, 80692521070510) -- vernis, léger métallisé
mv("CarChrome", Enum.Material.Metal, 73638104228576, 82164078585697) -- chrome
mv("CarSatin", Enum.Material.Plastic, 133604041150123, 99724305120210) -- plastique satiné
return "ok"
