--!strict
-- Toutes les voitures maillées : la collection d'origine (CarMeshKit, 36 voitures), les 80 voitures ajoutées
-- (CarMeshKitExt, 10 par zone) et les voitures à part (CarMeshKitSpecial : hypercar, pass de combat).
-- Les trois fichiers sont générés par blender/carmesh.py.
local all = table.clone(require(script.Parent.CarMeshKit) :: any)
for _, kit in { require(script.Parent.CarMeshKitExt) :: any, require(script.Parent.CarMeshKitSpecial) :: any } do
	for id, info in kit do
		assert(all[id] == nil, "Voiture maillée en double : " .. id)
		all[id] = info
	end
end
return all
