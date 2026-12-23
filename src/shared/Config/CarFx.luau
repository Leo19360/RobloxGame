--!strict
-- Effets spectaculaires des voitures (joués par le client, Controllers/CarVfx).
-- Thème par zone de la collection (couleurs et particules), puissance par rareté (paliers ci-dessous),
-- et quelques signatures propres aux voitures les plus rares (overrides).
local C = Color3.fromRGB

export type Theme = { main: Color3, alt: Color3, dust: Color3, ambient: string }

return {
	-- ambient : particules d'ambiance du thème (voir CarVfx.AMBIENT)
	themes = {
		[1] = { main = C(255, 196, 90), alt = C(255, 120, 40), dust = C(214, 170, 110), ambient = "sand" }, -- désert
		[2] = { main = C(140, 220, 255), alt = C(220, 245, 255), dust = C(225, 240, 255), ambient = "snow" }, -- glace
		[3] = { main = C(255, 110, 30), alt = C(255, 210, 60), dust = C(90, 80, 78), ambient = "embers" }, -- volcan
		[4] = { main = C(120, 255, 80), alt = C(200, 90, 255), dust = C(120, 110, 80), ambient = "spores" }, -- champignons
		[5] = { main = C(255, 120, 200), alt = C(120, 230, 255), dust = C(255, 220, 240), ambient = "candy" }, -- bonbons
		[6] = { main = C(255, 205, 90), alt = C(80, 230, 200), dust = C(180, 160, 120), ambient = "relic" }, -- ruines
		[7] = { main = C(150, 110, 255), alt = C(90, 200, 255), dust = C(120, 120, 170), ambient = "stars" }, -- astral
		[8] = { main = C(255, 236, 160), alt = C(255, 255, 255), dust = C(240, 240, 255), ambient = "feathers" }, -- ciel
	} :: { [number]: Theme },

	-- Paliers par rareté (index 1 Commun .. 8 Divin) : ce qui s'allume à partir de ce palier
	TIER = {
		dust = 1, -- poussière sous les roues quand la voiture roule
		ambient = 2, -- particules du thème autour de la voiture
		trails = 3, -- traînées lumineuses derrière les roues
		underglow = 3, -- lumière colorée sous la caisse
		aura = 4, -- aura de particules qui monte de la carrosserie
		ring = 5, -- cercle magique tournant au sol
		bursts = 5, -- gerbes d'étincelles régulières
		orbit = 6, -- comètes qui tournent autour de la voiture
		hover = 6, -- la voiture lévite et tangue
		lightning = 7, -- arcs électriques sur la carrosserie
		shockwave = 7, -- onde de choc au sol
		pillar = 8, -- colonne de lumière vers le ciel
	},
	HOVER = { [6] = 0.45, [7] = 0.8, [8] = 1.6 }, -- hauteur de lévitation (studs) par palier
	-- Amplification des mouvements de CarMeshKit.anim (battements, rotations, fumée)
	MOTION = { flap = 2.2, spin = 1.8, halo = 2.5, wobble = 1.8, puff = 1.6, bob = 2 },

	-- Signatures (couleurs et extras propres à une voiture)
	overrides = {
		colossus_of_ash = { main = C(255, 90, 20), alt = C(255, 180, 40), lightning = C(255, 120, 30), lava = true },
		heavenly_throne = { main = C(255, 220, 120), alt = C(255, 255, 240), pillar = C(255, 230, 150) },
		molten_monarch = { lava = true },
		inferno_gt = { lava = true },
		dark_matter = { main = C(120, 40, 255), alt = C(20, 10, 40), lightning = C(170, 90, 255) },
		rainbow_gobstopper = { rainbow = true },
		prism_phantom = { rainbow = true },
		omnipotence_prime = { rainbow = true },
		-- voitures à part (zone 0) : leur thème est ici ; hover = 0, elles gardent les roues au sol
		olympe_v16 = { main = C(60, 170, 255), alt = C(255, 200, 70), dust = C(190, 215, 255), ambient = "stars", lightning = C(120, 210, 255), pillar = C(120, 200, 255), hover = 0 },
		traineau_turbo = { main = C(130, 220, 255), alt = C(255, 90, 90), dust = C(235, 245, 255), ambient = "snow", lightning = C(170, 235, 255), pillar = C(190, 235, 255), hover = 0 },
	} :: { [string]: any },

	FX_RADIUS = 150, -- effets allumés en deçà
	FX_MAX_CARS = 14, -- au plus ce nombre de voitures avec tous leurs effets (les plus proches)
}
