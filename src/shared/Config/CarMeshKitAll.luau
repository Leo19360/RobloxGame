--!strict
-- Toutes les voitures maillées : la collection d'origine (CarMeshKit, 36 voitures) et les 80 voitures
-- ajoutées (CarMeshKitExt, 10 par zone). Les deux fichiers sont générés par blender/carmesh.py.
local all = table.clone(require(script.Parent.CarMeshKit) :: any)
for id, info in require(script.Parent.CarMeshKitExt) :: any do
	assert(all[id] == nil, "Voiture maillée en double : " .. id)
	all[id] = info
end
return all
