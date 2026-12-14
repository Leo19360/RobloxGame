--!strict
-- Identifiants des modèles et textures faits dans Blender (voir blender/props.py),
-- envoyés sur le compte Roblox du créateur. 0 = pas encore envoyé : le jeu utilise alors
-- des blocs simples à la place.

return {
	DECOR_KIT = 106998146591729, -- modèle FBX : Tree_Round, Tree_Tall, Tree_Flat, Tree_Pine, Bush, Rock, Fence, Stall
	CAR_KIT = 90190908101439, -- modèle FBX : Car_<forme>_Body (peinture) et Car_<forme>_Trim (roues, vitres, phares)
	TEX_STUDS = 136113670748229, -- damier gris à picots (4 picots par case), teinté en jeu
	TEX_STUDS_BIG = 118279453700461, -- damier gris à gros picots (2 par case), pour la terre et les falaises

	-- Couleurs du style « blocs »
	GRASS = Color3.fromRGB(104, 214, 52),
	GRASS_TOP = Color3.fromRGB(120, 226, 60),
	DIRT = Color3.fromRGB(150, 96, 52),
	PATH = Color3.fromRGB(242, 176, 86),
	WOOD = Color3.fromRGB(192, 138, 78),
}
