--!strict
-- GÉNÉRÉ par blender/carmesh.py : ne pas modifier à la main (relancer le script).
-- Voitures en maillages lisses : un MeshPart par rôle (<id>_<rôle>) dans le kit importé
-- (ReplicatedStorage.ArtKit.CarMesh.<id>, voir Art.CAR_MESH_KIT). Chaque rôle : couleur,
-- matériau Roblox, transparence, reflet. size : boîte de la voiture (sans décor) en studs.
-- bounds : boîte complète (décor compris) attendue dans ce repère ; CarService s'en sert pour
-- recaler et remettre à l'échelle les maillages importés, quelle que soit l'unité choisie à l'import.
-- Repère : avant vers -Z, origine au sol au centre (comme CarFactory).
local C = Color3.fromRGB
local M = Enum.Material
return {
	olympe_v16 = {
		size = Vector3.new(7.06, 3.687, 13.795),
		bounds = { Vector3.new(-3.53, 0, -6.8), Vector3.new(3.53, 3.687, 6.995) },
		tris = 45788,
		roles = {
			accent = { color = C(12, 18, 50), material = M.SmoothPlastic },
			caliper = { color = C(255, 186, 50), material = M.SmoothPlastic },
			dark = { color = C(13, 14, 21), material = M.SmoothPlastic },
			glass = { color = C(20, 26, 44), material = M.Glass, transparency = 0.15, reflectance = 0.25 },
			glow = { color = C(70, 205, 255), material = M.Neon },
			gold = { color = C(244, 188, 62), material = M.Metal },
			light = { color = C(222, 246, 255), material = M.Neon },
			metal = { color = C(204, 211, 226), material = M.Metal },
			paint = { color = C(18, 86, 236), material = M.SmoothPlastic },
			rim = { color = C(36, 40, 56), material = M.Metal },
			tail = { color = C(255, 36, 44), material = M.Neon },
			tyre = { color = C(34, 34, 38), material = M.Plastic },
		},
		anim = {
			spoiler1 = { kind = "spoiler", pivot = Vector3.new(0, 3.32, 5.373), axis = Vector3.new(-1, 0, 0), amp = 18 },
			w1 = { kind = "wheel", pivot = Vector3.new(2.705, 1.3, -4.25), axis = Vector3.new(-1, 0, 0), r = 1.3 },
			w2 = { kind = "wheel", pivot = Vector3.new(-2.705, 1.3, -4.25), axis = Vector3.new(-1, 0, 0), r = 1.3 },
			w3 = { kind = "wheel", pivot = Vector3.new(2.705, 1.44, 3.828), axis = Vector3.new(-1, 0, 0), r = 1.44 },
			w4 = { kind = "wheel", pivot = Vector3.new(-2.705, 1.44, 3.828), axis = Vector3.new(-1, 0, 0), r = 1.44 },
		},
		emit = {
			{ kind = "exhaust", pos = Vector3.new(0.29, 1.34, 7.1), dir = Vector3.new(0, 0.1, 0.995), size = 0.55 },
			{ kind = "exhaust", pos = Vector3.new(-0.29, 1.34, 7.1), dir = Vector3.new(0, 0.1, 0.995), size = 0.55 },
		},
	},
	traineau_turbo = {
		size = Vector3.new(6.98, 5.824, 13.545),
		bounds = { Vector3.new(-3.49, 0, -6.285), Vector3.new(3.49, 5.824, 7.26) },
		tris = 24900,
		roles = {
			antler = { color = C(156, 104, 60), material = M.Plastic },
			bulbA = { color = C(90, 255, 130), material = M.Neon },
			bulbB = { color = C(255, 220, 80), material = M.Neon },
			caliper = { color = C(244, 188, 62), material = M.SmoothPlastic },
			dark = { color = C(34, 24, 30), material = M.SmoothPlastic },
			fur = { color = C(250, 251, 255), material = M.Plastic },
			giftA = { color = C(60, 140, 255), material = M.SmoothPlastic },
			giftB = { color = C(255, 214, 60), material = M.SmoothPlastic },
			glass = { color = C(30, 42, 60), material = M.Glass, transparency = 0.15, reflectance = 0.25 },
			glow = { color = C(110, 225, 255), material = M.Neon },
			gold = { color = C(244, 188, 62), material = M.Metal },
			light = { color = C(255, 246, 206), material = M.Neon },
			metal = { color = C(214, 220, 230), material = M.Metal },
			nose = { color = C(255, 40, 40), material = M.Neon },
			paint = { color = C(206, 26, 44), material = M.SmoothPlastic },
			rim = { color = C(246, 248, 255), material = M.SmoothPlastic },
			sack = { color = C(34, 116, 66), material = M.Plastic },
			tyre = { color = C(34, 34, 38), material = M.Plastic },
			velvet = { color = C(150, 14, 36), material = M.Plastic },
		},
		anim = {
			sack1 = { kind = "wobble", pivot = Vector3.new(0, 2.4, 3.6), axis = Vector3.new(-0.97, 0, 0.243), amp = 4, speed = 2.6 },
			w1 = { kind = "wheel", pivot = Vector3.new(2.72, 1.12, -3.75), axis = Vector3.new(-1, 0, 0), r = 1.12 },
			w2 = { kind = "wheel", pivot = Vector3.new(-2.72, 1.12, -3.75), axis = Vector3.new(-1, 0, 0), r = 1.12 },
			w3 = { kind = "wheel", pivot = Vector3.new(2.72, 1.3, 3.75), axis = Vector3.new(-1, 0, 0), r = 1.3 },
			w4 = { kind = "wheel", pivot = Vector3.new(-2.72, 1.3, 3.75), axis = Vector3.new(-1, 0, 0), r = 1.3 },
		},
		emit = {
			{ kind = "exhaust", pos = Vector3.new(-1, 1.95, 7.35), dir = Vector3.new(0, 0.05, 0.999), size = 0.9 },
			{ kind = "exhaust", pos = Vector3.new(1, 1.95, 7.35), dir = Vector3.new(0, 0.05, 0.999), size = 0.9 },
			{ kind = "embers", pos = Vector3.new(0, 1.9, 7.3), dir = Vector3.new(0, 0.196, 0.981), size = 0.22, color = Color3.fromRGB(150, 230, 255) },
		},
	},
}
