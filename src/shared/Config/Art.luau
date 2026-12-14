--!strict
-- Identifiants des modèles et textures faits dans Blender, envoyés sur le compte Roblox du créateur.
-- 0 = pas encore envoyé : le jeu utilise alors des formes simples à la place.

return {
	-- Phase 1
	-- blender/carmesh.py : voitures low-poly, MeshParts <id>_<rôle> (voir Config/CarMeshKit).
	-- Inutile si le FBX importé est rangé dans ServerStorage.CarMeshKit de la place.
	CAR_MESH_KIT = 0,
	CAR2_KIT = 0, -- blender/cars2.py : <voiture>_Body (peinture) et <voiture>_Trim (vitres, roues, phares)
	ENV2_KIT = 0, -- blender/props2.py : Env_Arch_Paint/Trim, Env_Lamp, Env_TreeRound, Env_Island...

	-- Ancienne map « blocs » (non utilisée en phase 1)
	DECOR_KIT = 106998146591729,
	CAR_KIT = 90190908101439,
	TEX_STUDS = 136113670748229,
	TEX_STUDS_BIG = 118279453700461,

	-- Plots « Lego » sur le dessus des blocs : coupés à la demande de léo (14/12), blocs lisses comme les bâtiments
	STUD_SURFACES = false,

	GRASS = Color3.fromRGB(104, 214, 52),
	GRASS_TOP = Color3.fromRGB(120, 226, 60),
	DIRT = Color3.fromRGB(150, 96, 52),
	PATH = Color3.fromRGB(242, 176, 86),
	WOOD = Color3.fromRGB(192, 138, 78),
}
