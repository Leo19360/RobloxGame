--!strict
-- GÉNÉRÉ par blender/pilotkit.py : ne pas modifier à la main.
-- Figurines des pilotes et des œufs : pièces (nom, groupe animé, genre, boîte et centre en studs, repère
-- Roblox, pieds à l'origine) et articulations des groupes.
local V = Vector3.new
local C = Color3.fromRGB
export type Part = { name: string, group: string, kind: string, size: Vector3, center: Vector3, color: Color3, alpha: number }
local M: { [string]: { parts: { Part }, joints: { [string]: Vector3 } } } = {}
M.tom = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.86, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "tom__Body", group = "Body", kind = "tex", size = V(1.7762, 3.6, 1.2493), center = V(-0, 1.8, -0.1299), color = C(255, 255, 255), alpha = 1 },
		{ name = "tom__ArmL", group = "ArmL", kind = "tex", size = V(1.4266, 1.5994, 1.1197), center = V(-1.2383, 3.5187, -0.2409), color = C(255, 255, 255), alpha = 1 },
		{ name = "tom__ArmR", group = "ArmR", kind = "tex", size = V(1.1846, 1.8745, 0.947), center = V(1.0052, 2.4638, -0.0478), color = C(255, 255, 255), alpha = 1 },
		{ name = "tom__Head", group = "Head", kind = "tex", size = V(2.1217, 2.0626, 2.2588), center = V(0.0244, 4.4418, -0.0974), color = C(255, 255, 255), alpha = 1 },
	},
}
M.lili = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.86, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "lili__Body", group = "Body", kind = "tex", size = V(1.7762, 3.7645, 1.2966), center = V(-0, 1.8823, -0.1062), color = C(255, 255, 255), alpha = 1 },
		{ name = "lili__ArmL", group = "ArmL", kind = "tex", size = V(1.1846, 1.8745, 0.947), center = V(-1.0052, 2.4638, -0.0478), color = C(255, 255, 255), alpha = 1 },
		{ name = "lili__ArmR", group = "ArmR", kind = "tex", size = V(1.4419, 2.4377, 1.4903), center = V(1.2459, 2.5994, -0.4262), color = C(255, 255, 255), alpha = 1 },
		{ name = "lili__Head", group = "Head", kind = "tex", size = V(3.465, 1.8402, 2.1772), center = V(0.0504, 4.4629, -0.0524), color = C(255, 255, 255), alpha = 1 },
	},
}
M.gus = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.9632, 3.06, 0), ArmR = V(0.9632, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "gus__Body", group = "Body", kind = "tex", size = V(2.0322, 3.6447, 1.4328), center = V(-0, 1.8223, -0.0286), color = C(255, 255, 255), alpha = 1 },
		{ name = "gus__ArmL", group = "ArmL", kind = "tex", size = V(1.2486, 1.8593, 0.9442), center = V(-1.0239, 2.4714, -0.0476), color = C(255, 255, 255), alpha = 1 },
		{ name = "gus__ArmR", group = "ArmR", kind = "tex", size = V(0.7217, 2.3853, 1.4762), center = V(0.9374, 3.9116, -0.4191), color = C(255, 255, 255), alpha = 1 },
		{ name = "gus__Head", group = "Head", kind = "tex", size = V(1.947, 1.8536, 2.0889), center = V(0.0081, 4.4683, -0.0533), color = C(255, 255, 255), alpha = 1 },
	},
}
M.nina = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.7912, 3.06, 0), ArmR = V(0.7912, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "nina__Body", group = "Body", kind = "tex", size = V(1.8171, 3.6, 1.4309), center = V(-0.0224, 1.8, -0.1504), color = C(255, 255, 255), alpha = 1 },
		{ name = "nina__ArmL", group = "ArmL", kind = "tex", size = V(1.0661, 2.1015, 1.5766), center = V(-0.9892, 2.4333, -0.3283), color = C(255, 255, 255), alpha = 1 },
		{ name = "nina__ArmR", group = "ArmR", kind = "tex", size = V(1.1358, 1.973, 0.9817), center = V(0.9888, 2.4976, -0.0308), color = C(255, 255, 255), alpha = 1 },
		{ name = "nina__Head", group = "Head", kind = "tex", size = V(2.11, 2.5004, 2.4907), center = V(-0.0418, 4.6665, 0.0204), color = C(255, 255, 255), alpha = 1 },
	},
}
M.max = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.903, 3.06, 0), ArmL = V(-0.903, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "max__Body", group = "Body", kind = "tex", size = V(1.9301, 3.7645, 1.2411), center = V(-0.0341, 1.8823, -0.1258), color = C(255, 255, 255), alpha = 1 },
		{ name = "max__ArmR", group = "ArmR", kind = "tex", size = V(1.2114, 1.8679, 0.946), center = V(1.0145, 2.467, -0.0477), color = C(255, 255, 255), alpha = 1 },
		{ name = "max__ArmL", group = "ArmL", kind = "tex", size = V(1.1496, 1.4624, 1.6309), center = V(-1.1312, 2.9366, -0.4965), color = C(255, 255, 255), alpha = 1 },
		{ name = "max__Head", group = "Head", kind = "tex", size = V(1.9685, 2.6908, 2.6076), center = V(0.0014, 4.8872, 0.1861), color = C(255, 255, 255), alpha = 1 },
	},
}
M.zoe = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.7912, 3.06, 0), ArmR = V(0.7912, 3.06, 0), Cape = V(-0.3, 3.42, 0.4), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "zoe__Body", group = "Body", kind = "tex", size = V(1.7501, 3.6427, 1.5886), center = V(-0.0269, 1.8214, -0.1802), color = C(255, 255, 255), alpha = 1 },
		{ name = "zoe__ArmL", group = "ArmL", kind = "tex", size = V(1.1358, 1.8899, 0.9476), center = V(-0.9888, 2.456, -0.0479), color = C(255, 255, 255), alpha = 1 },
		{ name = "zoe__ArmR", group = "ArmR", kind = "tex", size = V(1.2669, 2.2814, 0.8053), center = V(1.0896, 3.8597, -0.0837), color = C(255, 255, 255), alpha = 1 },
		{ name = "zoe__Cape", group = "Cape", kind = "tex", size = V(1.2638, 0.3873, 2.347), center = V(-0.6622, 3.3358, 1.4654), color = C(255, 255, 255), alpha = 1 },
		{ name = "zoe__Head", group = "Head", kind = "tex", size = V(2.7593, 2.2681, 2.2701), center = V(-0.0917, 4.5291, -0.1033), color = C(255, 255, 255), alpha = 1 },
	},
}
M.boulon = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.9288, 3.06, 0), ArmL = V(-0.9288, 3.06, 0), Head = V(-0, 3.5, 0), Orbit = V(-0, 2.6, 0) },
	parts = {
		{ name = "boulon__Body", group = "Body", kind = "tex", size = V(2.0582, 3.56, 1.9116), center = V(-0, 1.78, 0.2095), color = C(255, 255, 255), alpha = 1 },
		{ name = "boulon__ArmR", group = "ArmR", kind = "tex", size = V(1.2281, 1.9863, 1.0809), center = V(1.0186, 2.5299, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "boulon__ArmL", group = "ArmL", kind = "tex", size = V(1.244, 2.1114, 1.0809), center = V(-1.1086, 3.7747, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "boulon__Head", group = "Head", kind = "tex", size = V(2.1354, 2.7713, 2.284), center = V(-0.0001, 4.8064, -0.112), color = C(255, 255, 255), alpha = 1 },
		{ name = "boulon__Orbit", group = "Orbit", kind = "tex", size = V(2.9011, 1.893, 2.8528), center = V(0.3536, 2.7477, -0.0156), color = C(255, 255, 255), alpha = 1 },
		{ name = "boulon__Body_n1", group = "Body", kind = "glow", size = V(1.4014, 0.68, 0.38), center = V(-0, 1.46, 0.86), color = C(255, 154, 46), alpha = 0.6 },
		{ name = "boulon__Body_n2", group = "Body", kind = "glow", size = V(1.24, 0.38, 0.2), center = V(-0, 1.59, 0.86), color = C(255, 243, 192), alpha = 0.6 },
	},
}
M.rita = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.8084, 3.06, 0), ArmL = V(-0.8084, 3.06, 0), Head = V(-0, 3.5, 0), Tail = V(-0.3, 3.9, 0.75) },
	parts = {
		{ name = "rita__Body", group = "Body", kind = "tex", size = V(1.8171, 3.7645, 1.3158), center = V(0.0224, 1.8823, -0.1879), color = C(255, 255, 255), alpha = 1 },
		{ name = "rita__ArmR", group = "ArmR", kind = "tex", size = V(2.2944, 4.4509, 1.0798), center = V(1.6206, 4.9445, -0.2209), color = C(255, 255, 255), alpha = 1 },
		{ name = "rita__ArmL", group = "ArmL", kind = "tex", size = V(1.1488, 1.8862, 0.9475), center = V(-0.993, 2.4579, -0.0479), color = C(255, 255, 255), alpha = 1 },
		{ name = "rita__Head", group = "Head", kind = "tex", size = V(1.948, 1.8561, 2.1506), center = V(0.0134, 4.4692, -0.0593), color = C(255, 255, 255), alpha = 1 },
		{ name = "rita__Tail", group = "Tail", kind = "tex", size = V(0.8504, 2.4563, 0.66), center = V(-0.516, 2.9218, 0.85), color = C(255, 255, 255), alpha = 1 },
	},
}
M.baron = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.903, 3.06, 0), ArmR = V(0.903, 3.06, 0), Tail = V(-0, 2, 0.5), Head = V(-0, 3.5, 0), Flame = V(-0, 5.3, 0) },
	parts = {
		{ name = "baron__Body", group = "Body", kind = "tex", size = V(1.9447, 3.56, 1.4702), center = V(-0.0096, 1.78, -0.0211), color = C(255, 255, 255), alpha = 1 },
		{ name = "baron__ArmL", group = "ArmL", kind = "tex", size = V(2.0515, 1.0351, 1.3799), center = V(-0.2123, 2.8835, -0.371), color = C(255, 255, 255), alpha = 1 },
		{ name = "baron__ArmR", group = "ArmR", kind = "tex", size = V(1.9683, 1.2932, 1.4458), center = V(0.2539, 2.7544, -0.4039), color = C(255, 255, 255), alpha = 1 },
		{ name = "baron__Tail", group = "Tail", kind = "tex", size = V(1.5556, 1.3534, 0.4557), center = V(-0, 1.4034, 0.6713), color = C(255, 255, 255), alpha = 1 },
		{ name = "baron__Head", group = "Head", kind = "tex", size = V(1.9512, 1.8575, 2.1295), center = V(-0.01, 4.4699, -0.0563), color = C(255, 255, 255), alpha = 1 },
		{ name = "baron__Flame_n1", group = "Flame", kind = "glow", size = V(0.6779, 1.3002, 0.7303), center = V(0.0007, 5.9051, 0.2034), color = C(255, 122, 30), alpha = 0.6 },
		{ name = "baron__Flame_n2", group = "Flame", kind = "glow", size = V(1.2728, 1.0401, 1.0203), center = V(0.0116, 5.7361, 0.477), color = C(255, 90, 30), alpha = 0.6 },
		{ name = "baron__Flame_n3", group = "Flame", kind = "glow", size = V(0.4126, 0.8233, 0.4244), center = V(0.0037, 5.5718, -0.147), color = C(255, 224, 122), alpha = 0.6 },
	},
}
M.drift = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.86, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "drift__Body", group = "Body", kind = "tex", size = V(2.1931, 4.0271, 1.8322), center = V(-0.0703, 2.0136, 0.145), color = C(255, 255, 255), alpha = 1 },
		{ name = "drift__ArmL", group = "ArmL", kind = "tex", size = V(1.3506, 2.1211, 1.3438), center = V(-1.2002, 2.4236, -0.2025), color = C(255, 255, 255), alpha = 1 },
		{ name = "drift__ArmR", group = "ArmR", kind = "tex", size = V(1.6536, 1.1376, 1.634), center = V(0.5486, 2.9153, -0.357), color = C(255, 255, 255), alpha = 1 },
		{ name = "drift__Head", group = "Head", kind = "tex", size = V(2.4892, 2.408, 2.2171), center = V(-0.1481, 4.5975, -0.0782), color = C(255, 255, 255), alpha = 1 },
		{ name = "drift__Body_n1", group = "Body", kind = "glow", size = V(2.1813, 3.8152, 1.7815), center = V(-0.0869, 2.0373, 0.0926), color = C(60, 255, 200), alpha = 0.6 },
		{ name = "drift__ArmL_n1", group = "ArmL", kind = "glow", size = V(0.9312, 0.4334, 1.01), center = V(-0.99, 3.09, 0), color = C(60, 255, 200), alpha = 0.6 },
		{ name = "drift__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.9312, 0.4334, 1.01), center = V(0.99, 3.09, 0), color = C(60, 255, 200), alpha = 0.6 },
		{ name = "drift__Head_n1", group = "Head", kind = "glow", size = V(2.446, 1.6746, 1.8089), center = V(-0.2218, 5.058, -0.2161), color = C(60, 255, 200), alpha = 0.6 },
	},
}
M.cuivre = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.86, 3.06, 0), Cape = V(-0, 3.27, 0.42), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "cuivre__Body", group = "Body", kind = "tex", size = V(2.246, 3.54, 1.883), center = V(-0.05, 1.77, -0.0048), color = C(255, 255, 255), alpha = 1 },
		{ name = "cuivre__ArmL", group = "ArmL", kind = "tex", size = V(1.5483, 1.7952, 1.2107), center = V(-1.1774, 3.417, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "cuivre__ArmR", group = "ArmR", kind = "tex", size = V(1.2225, 1.2206, 2.1909), center = V(0.899, 2.9225, -0.4901), color = C(255, 255, 255), alpha = 1 },
		{ name = "cuivre__Cape", group = "Cape", kind = "tex", size = V(2.7, 3.1782, 1.5895), center = V(-0, 2.0891, 0.7725), color = C(255, 255, 255), alpha = 1 },
		{ name = "cuivre__Head", group = "Head", kind = "tex", size = V(2.8703, 2.1695, 2.2657), center = V(-0.0816, 4.5055, -0.0817), color = C(255, 255, 255), alpha = 1 },
		{ name = "cuivre__Body_n1", group = "Body", kind = "glow", size = V(0.3696, 0.861, 0.149), center = V(-0.0084, 2.7515, -0.6028), color = C(255, 233, 138), alpha = 0.6 },
		{ name = "cuivre__Head_n1", group = "Head", kind = "glow", size = V(1.7442, 0.4133, 0.7187), center = V(0.0495, 4.5208, -0.7646), color = C(255, 233, 138), alpha = 0.6 },
	},
}
M.fantome = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.86, 3.06, 0), ArmL = V(-0.86, 3.06, 0), Head = V(-0, 3.5, 0), Float = V(-0, 5.85, 0.05), Orbit = V(-0, 0, 0) },
	parts = {
		{ name = "fantome__Body", group = "Body", kind = "tex", size = V(1.932, 3.2872, 1.4815), center = V(-0, 1.9264, 0.0708), color = C(255, 255, 255), alpha = 1 },
		{ name = "fantome__ArmR", group = "ArmR", kind = "tex", size = V(1.3187, 1.6309, 1.5148), center = V(1.1843, 3.3137, -0.4384), color = C(255, 255, 255), alpha = 1 },
		{ name = "fantome__ArmL", group = "ArmL", kind = "tex", size = V(1.3187, 1.6309, 1.5148), center = V(-1.1843, 3.3137, -0.4384), color = C(255, 255, 255), alpha = 1 },
		{ name = "fantome__Head", group = "Head", kind = "tex", size = V(1.5949, 1.9538, 1.6), center = V(0.0591, 4.5037, -0.02), color = C(255, 255, 255), alpha = 1 },
		{ name = "fantome__Head_v1", group = "Head", kind = "glass", size = V(1.9733, 2.0335, 2), center = V(-0.0016, 4.4399, -0.02), color = C(207, 226, 255), alpha = 0.72 },
		{ name = "fantome__Float_n1", group = "Float", kind = "glow", size = V(1.6, 0.4657, 1.5626), center = V(-0, 5.85, 0.1), color = C(255, 243, 176), alpha = 0.6 },
		{ name = "fantome__Orbit_n1", group = "Orbit", kind = "glow", size = V(3.7865, 2.04, 2.1831), center = V(-0.025, 3.05, 0.5716), color = C(159, 180, 255), alpha = 0.6 },
	},
}
M.sansvisage = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.8772, 3.06, 0), ArmL = V(-0.8772, 3.06, 0), Cape = V(-0, 3.27, 0.42), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "sansvisage__Body", group = "Body", kind = "tex", size = V(2.0322, 3.42, 1.3084), center = V(-0, 1.71, -0.0908), color = C(255, 255, 255), alpha = 1 },
		{ name = "sansvisage__ArmR", group = "ArmR", kind = "tex", size = V(1.4615, 2.6771, 1.6114), center = V(1.1512, 2.459, -0.2508), color = C(255, 255, 255), alpha = 1 },
		{ name = "sansvisage__ArmL", group = "ArmL", kind = "tex", size = V(1.4615, 2.6771, 1.6114), center = V(-1.1512, 2.459, -0.2508), color = C(255, 255, 255), alpha = 1 },
		{ name = "sansvisage__Cape", group = "Cape", kind = "tex", size = V(3, 2.942, 1.2869), center = V(-0, 1.849, 0.7435), color = C(255, 255, 255), alpha = 1 },
		{ name = "sansvisage__Head", group = "Head", kind = "tex", size = V(2.1132, 3.0853, 2.5704), center = V(-0, 4.9217, 0.3247), color = C(255, 255, 255), alpha = 1 },
		{ name = "sansvisage__Body_n1", group = "Body", kind = "glow", size = V(1.0638, 0.7296, 0.1868), center = V(-0, 2.7754, -0.5377), color = C(255, 42, 68), alpha = 0.6 },
		{ name = "sansvisage__Head_n1", group = "Head", kind = "glow", size = V(1.7672, 1.934, 0.4211), center = V(-0, 4.3465, -0.8016), color = C(255, 42, 68), alpha = 0.6 },
	},
}
M.paul = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.9632, 3.06, 0), ArmR = V(0.9632, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "paul__Body", group = "Body", kind = "tex", size = V(2.3761, 3.7645, 2.6253), center = V(-0, 1.8823, 0.0274), color = C(255, 255, 255), alpha = 1 },
		{ name = "paul__ArmL", group = "ArmL", kind = "tex", size = V(1.4453, 1.6443, 0.8846), center = V(-1.3076, 3.4972, -0.0822), color = C(255, 255, 255), alpha = 1 },
		{ name = "paul__ArmR", group = "ArmR", kind = "tex", size = V(1.4453, 1.6468, 0.8659), center = V(1.3076, 3.4984, -0.0728), color = C(255, 255, 255), alpha = 1 },
		{ name = "paul__Head", group = "Head", kind = "tex", size = V(1.9055, 1.8542, 1.9928), center = V(-0.0008, 4.4694, -0.0129), color = C(255, 255, 255), alpha = 1 },
	},
}
M.mia = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.7912, 3.06, 0), ArmR = V(0.7912, 3.06, 0), Tail = V(-0, 1.9, 0.45), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "mia__Body", group = "Body", kind = "tex", size = V(1.7128, 3.54, 1.2262), center = V(0.0304, 1.77, -0.1431), color = C(255, 255, 255), alpha = 1 },
		{ name = "mia__ArmL", group = "ArmL", kind = "tex", size = V(1.278, 1.5138, 1.2516), center = V(-1.0952, 3.4759, -0.3068), color = C(255, 255, 255), alpha = 1 },
		{ name = "mia__ArmR", group = "ArmR", kind = "tex", size = V(1.1358, 1.8899, 0.9476), center = V(0.9888, 2.456, -0.0479), color = C(255, 255, 255), alpha = 1 },
		{ name = "mia__Tail", group = "Tail", kind = "tex", size = V(1.4732, 1.718, 1.119), center = V(-0.612, 2.2165, 0.8386), color = C(255, 255, 255), alpha = 1 },
		{ name = "mia__Head", group = "Head", kind = "tex", size = V(2.1668, 2.551, 2.2943), center = V(-0.0531, 4.6627, -0.1175), color = C(255, 255, 255), alpha = 1 },
	},
}
M.hugo = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.8772, 3.06, 0), ArmR = V(0.8772, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "hugo__Body", group = "Body", kind = "tex", size = V(1.7762, 3.7645, 1.3316), center = V(-0, 1.8823, -0.0888), color = C(255, 255, 255), alpha = 1 },
		{ name = "hugo__ArmL", group = "ArmL", kind = "tex", size = V(1.1421, 1.7794, 1.6792), center = V(-1.1132, 3.0971, -0.5206), color = C(255, 255, 255), alpha = 1 },
		{ name = "hugo__ArmR", group = "ArmR", kind = "tex", size = V(1.454, 1.6734, 1.1566), center = V(0.9967, 3.5557, -0.2593), color = C(255, 255, 255), alpha = 1 },
		{ name = "hugo__Head", group = "Head", kind = "tex", size = V(1.9311, 2.0579, 2.0002), center = V(0.0277, 4.4657, -0.0572), color = C(255, 255, 255), alpha = 1 },
	},
}
M.sacha = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.86, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "sacha__Body", group = "Body", kind = "tex", size = V(1.9689, 3.54, 1.7993), center = V(0.0624, 1.77, -0.2066), color = C(255, 255, 255), alpha = 1 },
		{ name = "sacha__ArmL", group = "ArmL", kind = "tex", size = V(1.3506, 2.0448, 1.3457), center = V(-1.2002, 2.3786, -0.2035), color = C(255, 255, 255), alpha = 1 },
		{ name = "sacha__ArmR", group = "ArmR", kind = "tex", size = V(1.3096, 1.5606, 1.0197), center = V(1.1798, 3.4181, -0.1909), color = C(255, 255, 255), alpha = 1 },
		{ name = "sacha__Head", group = "Head", kind = "tex", size = V(2.1189, 3.2261, 2.2643), center = V(0.0282, 5.0004, -0.1028), color = C(255, 255, 255), alpha = 1 },
	},
}
M.jade = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.7912, 3.06, 0), ArmR = V(0.7912, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "jade__Body", group = "Body", kind = "tex", size = V(1.7501, 3.7645, 1.6403), center = V(-0.0059, 1.8823, -0.0257), color = C(255, 255, 255), alpha = 1 },
		{ name = "jade__ArmL", group = "ArmL", kind = "tex", size = V(1.1358, 1.8899, 0.9476), center = V(-0.9888, 2.456, -0.0479), color = C(255, 255, 255), alpha = 1 },
		{ name = "jade__ArmR", group = "ArmR", kind = "tex", size = V(1.2277, 2.7486, 1.8211), center = V(0.9117, 2.0267, -0.5916), color = C(255, 255, 255), alpha = 1 },
		{ name = "jade__Head", group = "Head", kind = "tex", size = V(2.2662, 3.1443, 2.1449), center = V(-0.1758, 5.1126, -0.056), color = C(255, 255, 255), alpha = 1 },
	},
}
M.nico = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.86, 3.06, 0), Orbit = V(0.8321, 4.3001, -0.8301), Cape = V(-0, 3.27, 0.42), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "nico__Body", group = "Body", kind = "tex", size = V(1.7762, 3.52, 1.2493), center = V(-0, 1.76, -0.1299), color = C(255, 255, 255), alpha = 1 },
		{ name = "nico__ArmL", group = "ArmL", kind = "tex", size = V(1.1846, 1.8745, 0.947), center = V(-1.0052, 2.4638, -0.0478), color = C(255, 255, 255), alpha = 1 },
		{ name = "nico__ArmR", group = "ArmR", kind = "tex", size = V(1.2965, 1.4998, 1.4962), center = V(1.0296, 3.3364, -0.4291), color = C(255, 255, 255), alpha = 1 },
		{ name = "nico__Cape", group = "Cape", kind = "tex", size = V(2.3, 2.62, 0.9279), center = V(-0, 2.01, 0.564), color = C(255, 255, 255), alpha = 1 },
		{ name = "nico__Head", group = "Head", kind = "tex", size = V(2.1147, 2.7256, 2.5602), center = V(-0.0371, 4.7676, 0.0475), color = C(255, 255, 255), alpha = 1 },
		{ name = "nico__Orbit_n1", group = "Orbit", kind = "glow", size = V(0.8276, 0.8345, 0.4303), center = V(0.8119, 4.2974, -0.9057), color = C(255, 233, 122), alpha = 0.6 },
		{ name = "nico__Orbit_n2", group = "Orbit", kind = "glow", size = V(1.39, 0.94, 0.05), center = V(0.7771, 4.3401, -0.8501), color = C(255, 246, 207), alpha = 0.6 },
	},
}
M.chrono = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.86, 3.06, 0), ArmL = V(-0.86, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "chrono__Body", group = "Body", kind = "tex", size = V(1.8738, 3.48, 1.3965), center = V(0.0292, 1.74, -0.1532), color = C(255, 255, 255), alpha = 1 },
		{ name = "chrono__ArmR", group = "ArmR", kind = "tex", size = V(1.3841, 2.019, 1.6781), center = V(0.7436, 3.3953, -0.52), color = C(255, 255, 255), alpha = 1 },
		{ name = "chrono__ArmL", group = "ArmL", kind = "tex", size = V(1.1846, 1.8745, 0.947), center = V(-1.0052, 2.4638, -0.0478), color = C(255, 255, 255), alpha = 1 },
		{ name = "chrono__Head", group = "Head", kind = "tex", size = V(2.1731, 2.2866, 2.3495), center = V(0, 4.5833, -0.0452), color = C(255, 255, 255), alpha = 1 },
	},
}
M.vipere = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.8256, 3.06, 0), ArmR = V(0.8256, 3.06, 0), Tail = V(-0, 1.75, 0.5), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "vipere__Body", group = "Body", kind = "tex", size = V(2.1665, 3.42, 1.2315), center = V(-0, 1.71, -0.121), color = C(255, 255, 255), alpha = 1 },
		{ name = "vipere__ArmL", group = "ArmL", kind = "tex", size = V(1.2303, 1.75, 1.9605), center = V(-1.1057, 3.3797, -0.6613), color = C(255, 255, 255), alpha = 1 },
		{ name = "vipere__ArmR", group = "ArmR", kind = "tex", size = V(1.4083, 2.2723, 1.4888), center = V(1.1947, 2.2648, -0.2883), color = C(255, 255, 255), alpha = 1 },
		{ name = "vipere__Tail", group = "Tail", kind = "tex", size = V(2.2515, 1.8727, 1.6566), center = V(0.7675, 1.0399, 0.8008), color = C(255, 255, 255), alpha = 1 },
		{ name = "vipere__Head", group = "Head", kind = "tex", size = V(2.84, 2.7459, 2.5606), center = V(-0, 4.5037, -0.2568), color = C(255, 255, 255), alpha = 1 },
	},
}
M.comete = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.8256, 3.06, 0), ArmR = V(0.8256, 3.06, 0), Tail = V(-0, 2.8, 0.5), Orbit = V(-0, 3.2, 1.6), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "comete__Body", group = "Body", kind = "tex", size = V(1.6819, 3.6445, 1.9472), center = V(-0.0079, 1.9423, -0.1826), color = C(255, 255, 255), alpha = 1 },
		{ name = "comete__ArmL", group = "ArmL", kind = "tex", size = V(1.2474, 2.1117, 0.9772), center = V(-1.0652, 3.7748, -0.006), color = C(255, 255, 255), alpha = 1 },
		{ name = "comete__ArmR", group = "ArmR", kind = "tex", size = V(1.1598, 2.0709, 1.1032), center = V(1.0214, 2.4487, -0.0319), color = C(255, 255, 255), alpha = 1 },
		{ name = "comete__Head", group = "Head", kind = "tex", size = V(1.6872, 1.9948, 1.6945), center = V(0.0313, 4.5472, -0.0477), color = C(255, 255, 255), alpha = 1 },
		{ name = "comete__Body_n1", group = "Body", kind = "glow", size = V(0.5706, 0.5427, 0.08), center = V(-0.02, 2.8086, -0.5754), color = C(255, 243, 168), alpha = 0.6 },
		{ name = "comete__Tail_n1", group = "Tail", kind = "glow", size = V(1, 1.057, 2.9723), center = V(-0, 3.0289, 1.8169), color = C(79, 200, 255), alpha = 0.6 },
		{ name = "comete__Tail_n2", group = "Tail", kind = "glow", size = V(1.5483, 1.1088, 2.3776), center = V(-0.0004, 2.7028, 1.5151), color = C(143, 235, 255), alpha = 0.6 },
		{ name = "comete__Tail_n3", group = "Tail", kind = "glow", size = V(0.6, 1.1991, 1.8426), center = V(-0, 2.3575, 1.2825), color = C(79, 140, 255), alpha = 0.6 },
		{ name = "comete__Orbit_n1", group = "Orbit", kind = "glow", size = V(1.99, 1.63, 0.86), center = V(-0.065, 3.385, 2.3), color = C(255, 243, 168), alpha = 0.6 },
		{ name = "comete__Head_v1", group = "Head", kind = "glass", size = V(2.0174, 2.0748, 2.0375), center = V(-0.002, 4.4599, -0.018), color = C(191, 239, 255), alpha = 0.76 },
	},
}
M.ninja = {
	joints = { Body = V(-0, 1.6, 0), Tail = V(0.4, 2, 0.35), ArmR = V(0.817, 3.06, 0), ArmL = V(-0.817, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "ninja__Body", group = "Body", kind = "tex", size = V(2.3828, 3.42, 1.7557), center = V(-0.1253, 1.71, -0.1327), color = C(255, 255, 255), alpha = 1 },
		{ name = "ninja__Tail", group = "Tail", kind = "tex", size = V(0.8108, 1.3214, 0.5744), center = V(0.6355, 1.382, 0.6658), color = C(255, 255, 255), alpha = 1 },
		{ name = "ninja__ArmR", group = "ArmR", kind = "tex", size = V(1.1776, 1.1583, 1.7663), center = V(1.0502, 3.0023, -0.3519), color = C(255, 255, 255), alpha = 1 },
		{ name = "ninja__ArmL", group = "ArmL", kind = "tex", size = V(1.0729, 1.868, 1.6175), center = V(-0.9978, 2.5663, -0.2774), color = C(255, 255, 255), alpha = 1 },
		{ name = "ninja__Head", group = "Head", kind = "tex", size = V(1.9477, 1.9919, 3.4141), center = V(-0.0042, 4.4001, 0.6141), color = C(255, 255, 255), alpha = 1 },
		{ name = "ninja__Body_n1", group = "Body", kind = "glow", size = V(1.2092, 0.9224, 0.3243), center = V(0.0253, 2.7238, -0.4737), color = C(255, 60, 200), alpha = 0.6 },
		{ name = "ninja__ArmR_n1", group = "ArmR", kind = "glow", size = V(1.4031, 1.8378, 0.6642), center = V(0.0512, 4.3038, -0.5746), color = C(255, 60, 200), alpha = 0.6 },
		{ name = "ninja__ArmL_n1", group = "ArmL", kind = "glow", size = V(1.5179, 1.4216, 0.3018), center = V(-1.8379, 1.1948, -0.8885), color = C(255, 60, 200), alpha = 0.6 },
		{ name = "ninja__Head_n1", group = "Head", kind = "glow", size = V(1.2645, 0.3076, 0.3861), center = V(-0.1544, 4.4992, -0.8721), color = C(255, 60, 200), alpha = 0.6 },
	},
}
M.chevalier = {
	joints = { Body = V(-0, 1.6, 0), Cape = V(-0, 3.27, 0.42), ArmL = V(-0.8944, 3.06, 0), ArmR = V(0.8944, 3.06, 0), Head = V(-0, 3.5, 0), Tail = V(-0, 5.4, 0.2) },
	parts = {
		{ name = "chevalier__Body", group = "Body", kind = "tex", size = V(2.0922, 3.54, 1.3585), center = V(-0, 1.77, -0.0657), color = C(255, 255, 255), alpha = 1 },
		{ name = "chevalier__Cape", group = "Cape", kind = "tex", size = V(2.3, 2.77, 1.0279), center = V(-0, 1.935, 0.614), color = C(255, 255, 255), alpha = 1 },
		{ name = "chevalier__ArmL", group = "ArmL", kind = "tex", size = V(1.5633, 1.969, 1.9877), center = V(-0.8787, 2.5696, -0.3727), color = C(255, 255, 255), alpha = 1 },
		{ name = "chevalier__ArmR", group = "ArmR", kind = "tex", size = V(1.318, 3.0632, 1.9448), center = V(1.0822, 3.2792, -0.3513), color = C(255, 255, 255), alpha = 1 },
		{ name = "chevalier__Head", group = "Head", kind = "tex", size = V(2.1354, 2.0891, 2.378), center = V(-0.0001, 4.4846, -0.163), color = C(255, 255, 255), alpha = 1 },
		{ name = "chevalier__Tail", group = "Tail", kind = "tex", size = V(0.9419, 1.3516, 1.8703), center = V(-0, 6.083, 0.937), color = C(255, 255, 255), alpha = 1 },
	},
}
M.glaces = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.7224, 3.06, 0), Orbit = V(-1.3446, 3.7515, -0.6997), ArmR = V(0.7224, 3.06, 0), Cape = V(-0, 3.27, 0.42), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "glaces__Body", group = "Body", kind = "tex", size = V(2.9567, 3.7745, 2.8753), center = V(-0, 1.8773, 0.05), color = C(255, 255, 255), alpha = 1 },
		{ name = "glaces__ArmL", group = "ArmL", kind = "tex", size = V(1.1717, 1.285, 1.5292), center = V(-1.0488, 3.0307, -0.4351), color = C(255, 255, 255), alpha = 1 },
		{ name = "glaces__ArmR", group = "ArmR", kind = "tex", size = V(1.2242, 4.8984, 1.4523), center = V(1.0751, 2.7017, -0.2896), color = C(255, 255, 255), alpha = 1 },
		{ name = "glaces__Cape", group = "Cape", kind = "tex", size = V(3.4, 3.6082, 2.1143), center = V(-0, 1.8741, 1.0349), color = C(255, 255, 255), alpha = 1 },
		{ name = "glaces__Head", group = "Head", kind = "tex", size = V(1.9238, 3.5028, 2.328), center = V(-0.0267, 4.3104, 0.2123), color = C(255, 255, 255), alpha = 1 },
		{ name = "glaces__Orbit_n1", group = "Orbit", kind = "glow", size = V(0.7626, 0.82, 0.05), center = V(-1.3946, 3.7715, -0.7997), color = C(216, 246, 255), alpha = 0.6 },
	},
}
M.x13 = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.86, 3.06, 0), ArmL = V(-0.86, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "x13__Body", group = "Body", kind = "tex", size = V(1.943, 4.1942, 1.7489), center = V(-0, 2.1071, 0.1988), color = C(255, 255, 255), alpha = 1 },
		{ name = "x13__ArmR", group = "ArmR", kind = "tex", size = V(1.2319, 1.5621, 1.5013), center = V(1.2166, 2.7221, -0.3507), color = C(255, 255, 255), alpha = 1 },
		{ name = "x13__ArmL", group = "ArmL", kind = "tex", size = V(1.2319, 1.7448, 1.7304), center = V(-1.2166, 2.6308, -0.4652), color = C(255, 255, 255), alpha = 1 },
		{ name = "x13__Head", group = "Head", kind = "tex", size = V(2.0974, 1.7723, 1.7936), center = V(-0.0112, 4.7425, -0.1229), color = C(255, 255, 255), alpha = 1 },
		{ name = "x13__Body_n1", group = "Body", kind = "glow", size = V(0.94, 0.48, 0.1), center = V(-0.01, 2.84, -0.65), color = C(255, 60, 40), alpha = 0.6 },
		{ name = "x13__Body_n2", group = "Body", kind = "glow", size = V(0.36, 0.07, 0.05), center = V(-0.3, 2.77, -0.63), color = C(255, 198, 46), alpha = 0.6 },
		{ name = "x13__Body_n3", group = "Body", kind = "glow", size = V(0.36, 0.2, 0.05), center = V(-0.3, 2.965, -0.63), color = C(79, 224, 138), alpha = 0.6 },
		{ name = "x13__Body_n4", group = "Body", kind = "glow", size = V(1.4539, 0.1964, 0.2456), center = V(-0, 4.0153, 0.8627), color = C(255, 122, 40), alpha = 0.6 },
		{ name = "x13__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.1159, 0.3398, 0.3331), center = V(1.5245, 3.055, -0.0034), color = C(255, 60, 40), alpha = 0.6 },
		{ name = "x13__ArmL_n1", group = "ArmL", kind = "glow", size = V(0.1159, 0.3398, 0.3331), center = V(-1.5245, 3.055, -0.0034), color = C(255, 60, 40), alpha = 0.6 },
		{ name = "x13__Head_n1", group = "Head", kind = "glow", size = V(2.2239, 1.5493, 1.3129), center = V(-0.0122, 5.0089, -0.3537), color = C(255, 60, 40), alpha = 0.6 },
	},
}
M.boris = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.9288, 3.06, 0), ArmR = V(0.9288, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "boris__Body", group = "Body", kind = "tex", size = V(2.0522, 3.6, 1.9768), center = V(-0, 1.8, -0.4689), color = C(255, 255, 255), alpha = 1 },
		{ name = "boris__ArmL", group = "ArmL", kind = "tex", size = V(1.2556, 1.2351, 1.7809), center = V(-0.719, 2.7835, -0.5715), color = C(255, 255, 255), alpha = 1 },
		{ name = "boris__ArmR", group = "ArmR", kind = "tex", size = V(1.2556, 1.2278, 1.7809), center = V(0.719, 2.7871, -0.5715), color = C(255, 255, 255), alpha = 1 },
		{ name = "boris__Head", group = "Head", kind = "tex", size = V(2.1354, 2.5892, 2.2694), center = V(-0.0001, 4.7346, -0.1086), color = C(255, 255, 255), alpha = 1 },
	},
}
M.clara = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.7912, 3.06, 0), ArmR = V(0.7912, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "clara__Body", group = "Body", kind = "tex", size = V(2.51, 3.785, 2.0948), center = V(-0, 1.8925, 0.1712), color = C(255, 255, 255), alpha = 1 },
		{ name = "clara__ArmL", group = "ArmL", kind = "tex", size = V(2.1868, 1.1481, 1.6015), center = V(-0.2132, 2.9101, -0.3182), color = C(255, 255, 255), alpha = 1 },
		{ name = "clara__ArmR", group = "ArmR", kind = "tex", size = V(2.096, 1.4211, 1.6584), center = V(0.2586, 2.7736, -0.3467), color = C(255, 255, 255), alpha = 1 },
		{ name = "clara__Head", group = "Head", kind = "tex", size = V(1.925, 2.0067, 2.9207), center = V(0.0019, 4.3898, 0.4153), color = C(255, 255, 255), alpha = 1 },
	},
}
M.felix = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.86, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "felix__Body", group = "Body", kind = "tex", size = V(1.7762, 3.54, 1.2493), center = V(-0, 1.77, -0.1299), color = C(255, 255, 255), alpha = 1 },
		{ name = "felix__ArmL", group = "ArmL", kind = "tex", size = V(1.1938, 1.4713, 1.6055), center = V(-1.1219, 3.1883, -0.4838), color = C(255, 255, 255), alpha = 1 },
		{ name = "felix__ArmR", group = "ArmR", kind = "tex", size = V(1.1846, 1.8745, 0.947), center = V(1.0052, 2.4638, -0.0478), color = C(255, 255, 255), alpha = 1 },
		{ name = "felix__Head", group = "Head", kind = "tex", size = V(2.9169, 2.5184, 2.1259), center = V(-0.036, 4.8009, -0.0799), color = C(255, 255, 255), alpha = 1 },
		{ name = "felix__Body_n1", group = "Body", kind = "glow", size = V(1.1066, 0.3942, 0.1725), center = V(-0, 2.8171, -0.5981), color = C(255, 246, 200), alpha = 0.6 },
		{ name = "felix__Head_n1", group = "Head", kind = "glow", size = V(1.0502, 1.0058, 0.4366), center = V(0.0161, 5.443, -0.8784), color = C(255, 243, 176), alpha = 0.6 },
		{ name = "felix__Head_n2", group = "Head", kind = "glow", size = V(2.7676, 0.4493, 0.3859), center = V(-0.0376, 5.2713, -0.1574), color = C(255, 181, 46), alpha = 0.6 },
	},
}
M.dragonjr = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.9116, 3.06, 0), ArmL = V(-0.9116, 3.06, 0), WingR = V(0.28, 2.9, 0.5), WingL = V(-0.28, 2.9, 0.5), Tail = V(-0, 1.7, 0.5), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "dragonjr__Body", group = "Body", kind = "tex", size = V(1.9644, 3.42, 1.8277), center = V(-0.0021, 1.71, -0.0595), color = C(255, 255, 255), alpha = 1 },
		{ name = "dragonjr__ArmR", group = "ArmR", kind = "tex", size = V(1.3335, 1.5879, 1.5068), center = V(1.2109, 3.48, -0.4036), color = C(255, 255, 255), alpha = 1 },
		{ name = "dragonjr__ArmL", group = "ArmL", kind = "tex", size = V(1.3335, 1.5879, 1.5068), center = V(-1.2109, 3.48, -0.4036), color = C(255, 255, 255), alpha = 1 },
		{ name = "dragonjr__WingR", group = "WingR", kind = "tex", size = V(2.1907, 1.9386, 0.634), center = V(1.289, 3.1193, 0.708), color = C(255, 255, 255), alpha = 1 },
		{ name = "dragonjr__WingL", group = "WingL", kind = "tex", size = V(2.1908, 1.9386, 0.634), center = V(-1.2891, 3.1193, 0.708), color = C(255, 255, 255), alpha = 1 },
		{ name = "dragonjr__Tail", group = "Tail", kind = "tex", size = V(2.1715, 1.6411, 1.8462), center = V(-0.6679, 1.1736, 1.0264), color = C(255, 255, 255), alpha = 1 },
		{ name = "dragonjr__Head", group = "Head", kind = "tex", size = V(2.7957, 2.4378, 2.6368), center = V(-0.0117, 4.7546, 0.0484), color = C(255, 255, 255), alpha = 1 },
	},
}
M.astro = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.9976, 3.06, 0), ArmR = V(0.9976, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "astro__Body", group = "Body", kind = "tex", size = V(2.188, 3.7645, 2.0862), center = V(-0, 1.8823, 0.1222), color = C(255, 255, 255), alpha = 1 },
		{ name = "astro__ArmL", group = "ArmL", kind = "tex", size = V(1.2599, 2.3738, 0.9637), center = V(-1.2169, 3.8289, -0.0908), color = C(255, 255, 255), alpha = 1 },
		{ name = "astro__ArmR", group = "ArmR", kind = "tex", size = V(1.1555, 2.0418, 1.2036), center = V(1.1647, 2.4571, 0.0077), color = C(255, 255, 255), alpha = 1 },
		{ name = "astro__Head", group = "Head", kind = "tex", size = V(2.6043, 2.085, 2.0785), center = V(-0.0339, 4.5178, 0.0863), color = C(255, 255, 255), alpha = 1 },
		{ name = "astro__Body_n1", group = "Body", kind = "glow", size = V(0.1236, 0.13, 0.1236), center = V(0.24, 2.6, -0.8147), color = C(255, 74, 60), alpha = 0.6 },
		{ name = "astro__Body_n2", group = "Body", kind = "glow", size = V(0.1236, 0.13, 0.1236), center = V(-0, 2.6, -0.8147), color = C(255, 198, 46), alpha = 0.6 },
		{ name = "astro__Body_n3", group = "Body", kind = "glow", size = V(0.1236, 0.13, 0.1236), center = V(-0.24, 2.6, -0.8147), color = C(79, 224, 138), alpha = 0.6 },
		{ name = "astro__Body_n4", group = "Body", kind = "glow", size = V(0.5, 0.14, 0.04), center = V(-0, 2.84, -0.7854), color = C(127, 224, 255), alpha = 0.6 },
		{ name = "astro__Body_n5", group = "Body", kind = "glow", size = V(1.4014, 0.68, 0.38), center = V(-0, 1.46, 0.86), color = C(111, 200, 255), alpha = 0.6 },
		{ name = "astro__Body_n6", group = "Body", kind = "glow", size = V(1.24, 0.38, 0.2), center = V(-0, 1.59, 0.86), color = C(255, 243, 192), alpha = 0.6 },
		{ name = "astro__Head_n1", group = "Head", kind = "glow", size = V(0.1549, 0.1595, 0.1518), center = V(-1.3152, 5.5163, 0.313), color = C(255, 74, 60), alpha = 0.6 },
		{ name = "astro__Head_v1", group = "Head", kind = "glass", size = V(2.1911, 2.193, 2.189), center = V(-0.0048, 4.4798, -0.0195), color = C(255, 224, 176), alpha = 0.78 },
	},
}
M.pirate = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.8772, 3.06, 0), ArmR = V(0.8772, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "pirate__Body", group = "Body", kind = "tex", size = V(1.9323, 3.7645, 1.4942), center = V(-0.0158, 1.8823, 0.0013), color = C(255, 255, 255), alpha = 1 },
		{ name = "pirate__ArmL", group = "ArmL", kind = "tex", size = V(1.3134, 1.918, 1.2304), center = V(-1.1989, 3.5578, -0.2962), color = C(255, 255, 255), alpha = 1 },
		{ name = "pirate__ArmR", group = "ArmR", kind = "tex", size = V(1.5632, 2.0169, 1.4004), center = V(1.3238, 2.4833, -0.3812), color = C(255, 255, 255), alpha = 1 },
		{ name = "pirate__Head", group = "Head", kind = "tex", size = V(2.5796, 2.4707, 2.5035), center = V(0.0005, 4.5667, -0.103), color = C(255, 255, 255), alpha = 1 },
	},
}
M.samourai = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.8772, 3.06, 0), ArmL = V(-0.8772, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "samourai__Body", group = "Body", kind = "tex", size = V(2.2493, 3.42, 1.4889), center = V(-0.0386, 1.71, -0.1524), color = C(255, 255, 255), alpha = 1 },
		{ name = "samourai__ArmR", group = "ArmR", kind = "tex", size = V(1.7116, 2.9168, 2.04), center = V(0.6921, 3.7545, -0.485), color = C(255, 255, 255), alpha = 1 },
		{ name = "samourai__ArmL", group = "ArmL", kind = "tex", size = V(1.7498, 1.5399, 1.9378), center = V(-0.5325, 2.7155, -0.4339), color = C(255, 255, 255), alpha = 1 },
		{ name = "samourai__Head", group = "Head", kind = "tex", size = V(3.02, 2.7349, 2.7672), center = V(-0, 4.8772, 0.1294), color = C(255, 255, 255), alpha = 1 },
		{ name = "samourai__Head_n1", group = "Head", kind = "glow", size = V(0.5382, 0.5382, 0.0981), center = V(-0, 5.1853, -1.1345), color = C(255, 90, 46), alpha = 0.6 },
	},
}
M.pharaon = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.8944, 3.06, 0), ArmR = V(0.8944, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "pharaon__Body", group = "Body", kind = "tex", size = V(2.0694, 3.42, 1.6063), center = V(-0, 1.71, -0.0483), color = C(255, 255, 255), alpha = 1 },
		{ name = "pharaon__ArmL", group = "ArmL", kind = "tex", size = V(1.4776, 1.7386, 1.7231), center = V(-0.5272, 3.2767, -0.5631), color = C(255, 255, 255), alpha = 1 },
		{ name = "pharaon__ArmR", group = "ArmR", kind = "tex", size = V(1.5255, 2.1785, 1.5652), center = V(0.5339, 3.1109, -0.4842), color = C(255, 255, 255), alpha = 1 },
		{ name = "pharaon__Head", group = "Head", kind = "tex", size = V(2.9, 3.0834, 2.7343), center = V(-0, 4.241, 0.0772), color = C(255, 255, 255), alpha = 1 },
		{ name = "pharaon__Head_n1", group = "Head", kind = "glow", size = V(0.1694, 0.06, 0.0571), center = V(-0, 5.72, -1.22), color = C(226, 40, 60), alpha = 0.6 },
	},
}
M.phenix = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.86, 3.06, 0), ArmL = V(-0.86, 3.06, 0), WingR = V(0.28, 2.95, 0.5), WingL = V(-0.28, 2.95, 0.5), Tail = V(-0, 1.9, 0.5), Head = V(-0, 3.5, 0), Flame = V(-0, 5.3, 0.1) },
	parts = {
		{ name = "phenix__Body", group = "Body", kind = "tex", size = V(1.8797, 3.54, 1.7443), center = V(-0, 1.77, -0.1793), color = C(255, 255, 255), alpha = 1 },
		{ name = "phenix__ArmR", group = "ArmR", kind = "tex", size = V(1.448, 2.1535, 1.4535), center = V(1.1515, 2.4398, -0.1477), color = C(255, 255, 255), alpha = 1 },
		{ name = "phenix__ArmL", group = "ArmL", kind = "tex", size = V(1.4641, 1.569, 1.6176), center = V(-1.1596, 3.3234, -0.2298), color = C(255, 255, 255), alpha = 1 },
		{ name = "phenix__WingR", group = "WingR", kind = "tex", size = V(2.7278, 3.2833, 1.0379), center = V(1.5185, 3.7613, 0.892), color = C(255, 255, 255), alpha = 1 },
		{ name = "phenix__WingL", group = "WingL", kind = "tex", size = V(2.7278, 3.2833, 1.0379), center = V(-1.5185, 3.7613, 0.892), color = C(255, 255, 255), alpha = 1 },
		{ name = "phenix__Tail", group = "Tail", kind = "tex", size = V(1.8459, 1.0121, 2.5334), center = V(-0, 1.4236, 1.6361), color = C(255, 255, 255), alpha = 1 },
		{ name = "phenix__Head", group = "Head", kind = "tex", size = V(2.1283, 1.9912, 2.6107), center = V(-0.0222, 4.421, -0.2753), color = C(255, 255, 255), alpha = 1 },
		{ name = "phenix__Body_n1", group = "Body", kind = "glow", size = V(1.1699, 0.5359, 0.1518), center = V(-0, 2.8439, -0.592), color = C(255, 224, 122), alpha = 0.6 },
		{ name = "phenix__Head_n1", group = "Head", kind = "glow", size = V(1.7267, 0.4521, 0.6883), center = V(-0.0514, 4.5298, -0.7677), color = C(255, 224, 122), alpha = 0.6 },
		{ name = "phenix__Flame_n1", group = "Flame", kind = "glow", size = V(0.8162, 1.3288, 1.5557), center = V(0.1481, 5.8915, 0.4059), color = C(255, 184, 58), alpha = 0.6 },
		{ name = "phenix__Flame_n2", group = "Flame", kind = "glow", size = V(0.8162, 1.4688, 1.5952), center = V(-0.1481, 5.9214, 0.7355), color = C(255, 122, 30), alpha = 0.6 },
	},
}
M.titan = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(1.16, 3.05, 0), ArmL = V(-1.16, 3.05, 0), Head = V(-0, 3.5, 0), Orbit = V(-0, 3, 0) },
	parts = {
		{ name = "titan__Body", group = "Body", kind = "tex", size = V(2.2145, 3.5274, 1.5429), center = V(0.0074, 1.7491, 0.0067), color = C(255, 255, 255), alpha = 1 },
		{ name = "titan__ArmR", group = "ArmR", kind = "tex", size = V(1.6961, 1.6819, 1.7913), center = V(1.5823, 3.3505, -0.3299), color = C(255, 255, 255), alpha = 1 },
		{ name = "titan__ArmL", group = "ArmL", kind = "tex", size = V(1.3027, 2.9225, 1.8763), center = V(-1.3736, 2.6886, -0.3981), color = C(255, 255, 255), alpha = 1 },
		{ name = "titan__Head", group = "Head", kind = "tex", size = V(2.3961, 1.9693, 1.4114), center = V(-0, 4.474, -0.2293), color = C(255, 255, 255), alpha = 1 },
		{ name = "titan__Orbit", group = "Orbit", kind = "tex", size = V(3.9069, 3.2998, 2.9851), center = V(0.2894, 3.1129, 0.1614), color = C(255, 255, 255), alpha = 1 },
		{ name = "titan__Body_n1", group = "Body", kind = "glow", size = V(1.678, 2.621, 1.1431), center = V(-0, 1.6395, 0.0116), color = C(255, 122, 30), alpha = 0.6 },
		{ name = "titan__Body_n2", group = "Body", kind = "glow", size = V(0.3614, 0.48, 0.2663), center = V(-0, 2.72, -0.6), color = C(255, 208, 106), alpha = 0.6 },
		{ name = "titan__ArmR_n1", group = "ArmR", kind = "glow", size = V(1.0615, 1.0338, 0.8573), center = V(1.611, 3.0949, -0.2286), color = C(255, 122, 30), alpha = 0.6 },
		{ name = "titan__ArmL_n1", group = "ArmL", kind = "glow", size = V(0.8855, 1.4746, 0.9212), center = V(-1.4563, 2.4484, -0.2324), color = C(255, 122, 30), alpha = 0.6 },
		{ name = "titan__Head_n1", group = "Head", kind = "glow", size = V(1, 0.565, 0.11), center = V(-0, 4.1375, -0.885), color = C(255, 122, 30), alpha = 0.6 },
	},
}
M.roidore = {
	joints = { Body = V(-0, 1.6, 0), Cape = V(-0, 3.27, 0.42), ArmL = V(-0.946, 3.06, 0), ArmR = V(0.946, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "roidore__Body", group = "Body", kind = "tex", size = V(2.1111, 3.54, 1.5879), center = V(-0, 1.77, 0.0195), color = C(255, 255, 255), alpha = 1 },
		{ name = "roidore__Cape", group = "Cape", kind = "tex", size = V(3.3, 3.25, 1.5755), center = V(-0, 1.695, 0.8878), color = C(255, 255, 255), alpha = 1 },
		{ name = "roidore__ArmL", group = "ArmL", kind = "tex", size = V(1.2386, 1.9449, 0.98), center = V(-1.0213, 2.5117, -0.03), color = C(255, 255, 255), alpha = 1 },
		{ name = "roidore__ArmR", group = "ArmR", kind = "tex", size = V(1.2144, 3.5447, 1.5905), center = V(1.2181, 3.1502, -0.3352), color = C(255, 255, 255), alpha = 1 },
		{ name = "roidore__Head", group = "Head", kind = "tex", size = V(1.95, 2.6752, 2.0684), center = V(-0.0219, 4.5421, -0.0489), color = C(255, 255, 255), alpha = 1 },
	},
}
M.vitesse = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.8772, 3.06, 0), ArmL = V(-0.8772, 3.06, 0), WingR = V(0.28, 2.95, 0.5), WingL = V(-0.28, 2.95, 0.5), Head = V(-0, 3.5, 0), Halo = V(-0, 4.75, 0.75) },
	parts = {
		{ name = "vitesse__Body", group = "Body", kind = "tex", size = V(2.123, 3.27, 2.3819), center = V(-0.0034, 1.785, -0.0152), color = C(255, 255, 255), alpha = 1 },
		{ name = "vitesse__ArmR", group = "ArmR", kind = "tex", size = V(1.2181, 2.091, 1.0423), center = V(1.0634, 3.7865, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "vitesse__ArmL", group = "ArmL", kind = "tex", size = V(1.1761, 1.9805, 1.0423), center = V(-0.9994, 2.5198, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "vitesse__WingR", group = "WingR", kind = "tex", size = V(2.909, 4.1177, 1.0529), center = V(1.6084, 3.971, 0.8987), color = C(255, 255, 255), alpha = 1 },
		{ name = "vitesse__WingL", group = "WingL", kind = "tex", size = V(2.909, 4.1177, 1.0529), center = V(-1.6084, 3.971, 0.8987), color = C(255, 255, 255), alpha = 1 },
		{ name = "vitesse__Head", group = "Head", kind = "tex", size = V(2.9097, 2.16, 2.064), center = V(0.0617, 4.6211, -0.0302), color = C(255, 255, 255), alpha = 1 },
		{ name = "vitesse__Body_n1", group = "Body", kind = "glow", size = V(0.352, 0.82, 0.1717), center = V(-0.008, 2.81, -0.6013), color = C(255, 239, 168), alpha = 0.6 },
		{ name = "vitesse__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.8735, 2.8414, 0.4492), center = V(1.3711, 4.8059, -0.1401), color = C(255, 239, 168), alpha = 0.6 },
		{ name = "vitesse__Halo_n1", group = "Halo", kind = "glow", size = V(3.64, 4, 0.18), center = V(-0, 4.7, 0.75), color = C(255, 239, 168), alpha = 0.6 },
	},
}
M.eclipse = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.86, 3.06, 0), ArmL = V(-0.86, 3.06, 0), Cape = V(-0, 3.27, 0.42), Head = V(-0, 3.5, 0), Halo = V(-0, 4.6, 0.8), Orbit = V(-0, 3, 0) },
	parts = {
		{ name = "eclipse__Body", group = "Body", kind = "tex", size = V(2.6832, 3.4009, 2.4024), center = V(-0, 1.7195, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "eclipse__ArmR", group = "ArmR", kind = "tex", size = V(1.3386, 1.6491, 2.1228), center = V(1.1086, 3.1889, -0.4542), color = C(255, 255, 255), alpha = 1 },
		{ name = "eclipse__ArmL", group = "ArmL", kind = "tex", size = V(1.3386, 1.6491, 2.1228), center = V(-1.1086, 3.1889, -0.4542), color = C(255, 255, 255), alpha = 1 },
		{ name = "eclipse__Cape", group = "Cape", kind = "tex", size = V(3.5, 3.1136, 1.5751), center = V(-0, 1.7632, 0.8875), color = C(255, 255, 255), alpha = 1 },
		{ name = "eclipse__Head", group = "Head", kind = "tex", size = V(1.9587, 2.7445, 2.2644), center = V(-0, 4.793, -0.1047), color = C(255, 255, 255), alpha = 1 },
		{ name = "eclipse__Orbit", group = "Orbit", kind = "tex", size = V(3.9386, 2.04, 3.0128), center = V(0.1644, 2.82, 0.2718), color = C(255, 255, 255), alpha = 1 },
		{ name = "eclipse__Body_n1", group = "Body", kind = "glow", size = V(0.64, 0.6353, 0.1), center = V(-0, 2.78, -0.6454), color = C(240, 220, 255), alpha = 0.6 },
		{ name = "eclipse__ArmR_n1", group = "ArmR", kind = "glow", size = V(1.3853, 0.6767, 1.3361), center = V(1.1387, 2.9943, -0.0841), color = C(160, 80, 255), alpha = 0.6 },
		{ name = "eclipse__ArmL_n1", group = "ArmL", kind = "glow", size = V(1.3853, 0.6818, 1.3393), center = V(-1.1387, 2.9918, -0.0857), color = C(160, 80, 255), alpha = 0.6 },
		{ name = "eclipse__Head_n1", group = "Head", kind = "glow", size = V(1.4749, 0.286, 0.3059), center = V(-0, 4.4209, -0.9992), color = C(240, 220, 255), alpha = 0.6 },
		{ name = "eclipse__Halo_n1", group = "Halo", kind = "glow", size = V(3.42, 3.42, 0.18), center = V(-0, 4.6, 0.8), color = C(240, 220, 255), alpha = 0.6 },
		{ name = "eclipse__Halo_n2", group = "Halo", kind = "glow", size = V(4.7, 4.7, 0.24), center = V(-0, 4.6, 0.82), color = C(160, 80, 255), alpha = 0.6 },
		{ name = "eclipse__Orbit_n1", group = "Orbit", kind = "glow", size = V(0.8039, 0.3282, 0.8217), center = V(-1.5667, 3.6, -0.9946), color = C(240, 220, 255), alpha = 0.6 },
	},
}
M.egg_bronze = {
	joints = { Bottom = V(-0, 2.25, 0), Top = V(-0, 2.25, 0), SpinA = V(0.809, 3.4658, -0.616), SpinB = V(0.3672, 3.782, -0.6414), Base = V(-0, 0, 0), Crack1 = V(-0, 2.25, 0), Crack2 = V(-0, 2.25, 0), Crack3 = V(-0, 2.25, 0) },
	parts = {
		{ name = "egg_bronze__Bottom", group = "Bottom", kind = "tex", size = V(3.3144, 2.2647, 3.1657), center = V(-0, 1.5824, -0.0893), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_bronze__Top", group = "Top", kind = "tex", size = V(2.7899, 2.2834, 2.7941), center = V(0.0042, 3.3083, -0.0007), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_bronze__SpinA", group = "SpinA", kind = "tex", size = V(0.6927, 0.7128, 0.7697), center = V(0.7997, 3.4992, -0.6089), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_bronze__SpinB", group = "SpinB", kind = "tex", size = V(0.4987, 0.3882, 0.447), center = V(0.3066, 3.8099, -0.6529), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_bronze__Base", group = "Base", kind = "tex", size = V(2.9916, 0.8648, 2.9832), center = V(-0, 0.4424, -0.0084), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_bronze__Crack1_n1", group = "Crack1", kind = "glow", size = V(1.5459, 1.6028, 0.3483), center = V(-0.0213, 2.4744, -1.2623), color = C(255, 233, 160), alpha = 0.6 },
		{ name = "egg_bronze__Crack2_n1", group = "Crack2", kind = "glow", size = V(2.8482, 1.3295, 1.2316), center = V(-0.015, 2.5527, -0.5899), color = C(255, 233, 160), alpha = 0.6 },
		{ name = "egg_bronze__Crack3_n1", group = "Crack3", kind = "glow", size = V(2.8553, 1.5232, 1.4686), center = V(0.0189, 2.582, 0.7095), color = C(255, 233, 160), alpha = 0.6 },
	},
}
M.egg_silver = {
	joints = { Bottom = V(-0, 2.25, 0), Top = V(-0, 2.25, 0), Base = V(-0, 0, 0), SpinA = V(-0, 2.25, 0), Crack1 = V(-0, 2.25, 0), Crack2 = V(-0, 2.25, 0), Crack3 = V(-0, 2.25, 0) },
	parts = {
		{ name = "egg_silver__Bottom", group = "Bottom", kind = "tex", size = V(3.7555, 2.2647, 2.858), center = V(-0, 1.5824, -0.0007), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_silver__Top", group = "Top", kind = "tex", size = V(2.7899, 2.0871, 3.4277), center = V(0.0042, 3.2102, 0.3161), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_silver__Base", group = "Base", kind = "tex", size = V(2.9384, 1.0181, 2.96), center = V(-0, 0.5091, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_silver__Bottom_n1", group = "Bottom", kind = "glow", size = V(2.9287, 0.966, 2.9577), center = V(-0, 1.51, -0.0145), color = C(56, 200, 255), alpha = 0.6 },
		{ name = "egg_silver__Top_n1", group = "Top", kind = "glow", size = V(2.657, 0.5957, 1.2697), center = V(-0, 3.1056, -0.7023), color = C(56, 200, 255), alpha = 0.6 },
		{ name = "egg_silver__Base_n1", group = "Base", kind = "glow", size = V(2.94, 0.0866, 2.94), center = V(-0, 0.27, 0), color = C(56, 200, 255), alpha = 0.6 },
		{ name = "egg_silver__SpinA_n1", group = "SpinA", kind = "glow", size = V(4.0227, 0.6358, 4.0596), center = V(0.0187, 2.1565, 0.0198), color = C(56, 200, 255), alpha = 0.6 },
		{ name = "egg_silver__Crack1_n1", group = "Crack1", kind = "glow", size = V(1.5459, 1.6028, 0.3483), center = V(-0.0213, 2.4744, -1.2623), color = C(200, 244, 255), alpha = 0.6 },
		{ name = "egg_silver__Crack2_n1", group = "Crack2", kind = "glow", size = V(2.8482, 1.3295, 1.2316), center = V(-0.015, 2.5527, -0.5899), color = C(200, 244, 255), alpha = 0.6 },
		{ name = "egg_silver__Crack3_n1", group = "Crack3", kind = "glow", size = V(2.8553, 1.5232, 1.4686), center = V(0.0189, 2.582, 0.7095), color = C(200, 244, 255), alpha = 0.6 },
	},
}
M.egg_gold = {
	joints = { Bottom = V(-0, 2.25, 0), Top = V(-0, 2.25, 0), WingR = V(1.3, 2.1, 0.35), WingL = V(-1.3, 2.1, 0.35), Base = V(-0, 0, 0), Halo = V(-0, 2.25, 0), Crack1 = V(-0, 2.25, 0), Crack2 = V(-0, 2.25, 0), Crack3 = V(-0, 2.25, 0) },
	parts = {
		{ name = "egg_gold__Bottom", group = "Bottom", kind = "tex", size = V(2.9583, 2.2647, 3.1146), center = V(-0, 1.5824, -0.0782), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_gold__Top", group = "Top", kind = "tex", size = V(2.7899, 2.3984, 2.7941), center = V(0.0042, 3.3658, -0.0007), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_gold__WingR", group = "WingR", kind = "tex", size = V(2.0979, 1.8565, 0.6264), center = V(2.2248, 2.6012, 0.5372), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_gold__WingL", group = "WingL", kind = "tex", size = V(2.0979, 1.8565, 0.6264), center = V(-2.2248, 2.6012, 0.5372), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_gold__Base", group = "Base", kind = "tex", size = V(2.8789, 0.84, 2.9), center = V(-0, 0.42, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_gold__Halo_n1", group = "Halo", kind = "glow", size = V(3.9676, 2.0862, 3.9044), center = V(0.0015, 2.2415, -0.0028), color = C(255, 243, 176), alpha = 0.6 },
		{ name = "egg_gold__Crack1_n1", group = "Crack1", kind = "glow", size = V(1.5459, 1.6028, 0.3483), center = V(-0.0213, 2.4744, -1.2623), color = C(255, 248, 216), alpha = 0.6 },
		{ name = "egg_gold__Crack2_n1", group = "Crack2", kind = "glow", size = V(2.8482, 1.3295, 1.2316), center = V(-0.015, 2.5527, -0.5899), color = C(255, 248, 216), alpha = 0.6 },
		{ name = "egg_gold__Crack3_n1", group = "Crack3", kind = "glow", size = V(2.8553, 1.5232, 1.4686), center = V(0.0189, 2.582, 0.7095), color = C(255, 248, 216), alpha = 0.6 },
	},
}
M.egg_neon = {
	joints = { Bottom = V(-0, 2.25, 0), Top = V(-0, 2.25, 0), Base = V(-0, 0, 0), SpinA = V(-0, 2.25, 0), Crack1 = V(-0, 2.25, 0), Crack2 = V(-0, 2.25, 0), Crack3 = V(-0, 2.25, 0) },
	parts = {
		{ name = "egg_neon__Bottom", group = "Bottom", kind = "tex", size = V(2.8579, 2.2647, 2.858), center = V(0.0007, 1.5824, -0.0007), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_neon__Top", group = "Top", kind = "tex", size = V(3.6076, 2.1624, 2.7941), center = V(-0, 3.2478, -0.0007), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_neon__Base", group = "Base", kind = "tex", size = V(3.1781, 0.74, 3.1781), center = V(-0, 0.37, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_neon__Bottom_n1", group = "Bottom", kind = "glow", size = V(2.8346, 0.3619, 2.8292), center = V(-0, 1.3264, 0), color = C(47, 230, 255), alpha = 0.6 },
		{ name = "egg_neon__Bottom_n2", group = "Bottom", kind = "glow", size = V(2.9046, 0.2327, 2.8485), center = V(-0, 1.6754, -0.0376), color = C(255, 225, 77), alpha = 0.6 },
		{ name = "egg_neon__Bottom_n3", group = "Bottom", kind = "glow", size = V(2.4062, 1.6294, 2.736), center = V(-0, 1.797, -0.1649), color = C(255, 60, 166), alpha = 0.6 },
		{ name = "egg_neon__Top_n1", group = "Top", kind = "glow", size = V(2.7281, 1.5096, 0.75), center = V(0.4545, 3.6152, 0), color = C(47, 230, 255), alpha = 0.6 },
		{ name = "egg_neon__Top_n2", group = "Top", kind = "glow", size = V(3.3907, 0.3425, 0.38), center = V(-0, 3.1911, 0), color = C(255, 225, 77), alpha = 0.6 },
		{ name = "egg_neon__Top_n3", group = "Top", kind = "glow", size = V(0.3689, 0.6856, 0.75), center = V(-1.6341, 3.2032, 0), color = C(255, 60, 166), alpha = 0.6 },
		{ name = "egg_neon__Base_n1", group = "Base", kind = "glow", size = V(3.132, 0.0666, 3.132), center = V(-0, 0.25, 0), color = C(47, 230, 255), alpha = 0.6 },
		{ name = "egg_neon__Base_n2", group = "Base", kind = "glow", size = V(2.707, 0.0666, 2.707), center = V(-0, 0.47, 0), color = C(255, 60, 166), alpha = 0.6 },
		{ name = "egg_neon__SpinA_n1", group = "SpinA", kind = "glow", size = V(4.34, 0.6286, 4.34), center = V(-0, 2.5143, 0), color = C(47, 230, 255), alpha = 0.6 },
		{ name = "egg_neon__SpinA_n2", group = "SpinA", kind = "glow", size = V(3.8769, 1.0256, 3.8769), center = V(-0, 2.2224, 0), color = C(255, 60, 166), alpha = 0.6 },
		{ name = "egg_neon__SpinA_n3", group = "SpinA", kind = "glow", size = V(3.9452, 0.8381, 3.9452), center = V(-0, 2.0225, 0), color = C(255, 225, 77), alpha = 0.6 },
		{ name = "egg_neon__Crack1_n1", group = "Crack1", kind = "glow", size = V(1.5459, 1.6028, 0.3483), center = V(-0.0213, 2.4744, -1.2623), color = C(244, 255, 255), alpha = 0.6 },
		{ name = "egg_neon__Crack2_n1", group = "Crack2", kind = "glow", size = V(2.8482, 1.3295, 1.2316), center = V(-0.015, 2.5527, -0.5899), color = C(244, 255, 255), alpha = 0.6 },
		{ name = "egg_neon__Crack3_n1", group = "Crack3", kind = "glow", size = V(2.8553, 1.5232, 1.4686), center = V(0.0189, 2.582, 0.7095), color = C(244, 255, 255), alpha = 0.6 },
	},
}
M.egg_galaxie = {
	joints = { Bottom = V(-0, 2.25, 0), Top = V(-0, 2.25, 0), Base = V(-0, 0, 0), SpinA = V(-0, 2.25, 0), Crack1 = V(-0, 2.25, 0), Crack2 = V(-0, 2.25, 0), Crack3 = V(-0, 2.25, 0) },
	parts = {
		{ name = "egg_galaxie__Bottom", group = "Bottom", kind = "tex", size = V(2.8579, 2.2647, 2.858), center = V(0.0007, 1.5824, -0.0007), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_galaxie__Top", group = "Top", kind = "tex", size = V(2.7899, 2.8162, 2.7941), center = V(0.0042, 3.5747, -0.0007), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_galaxie__Base", group = "Base", kind = "tex", size = V(3.6205, 1.2659, 3.6311), center = V(0.0369, 0.5337, 0.0805), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_galaxie__SpinA", group = "SpinA", kind = "tex", size = V(4.2728, 1.1894, 4.2688), center = V(-0, 2.1053, -0.0125), color = C(255, 255, 255), alpha = 1 },
		{ name = "egg_galaxie__Top_n1", group = "Top", kind = "glow", size = V(2.0677, 1.729, 2.0519), center = V(0.0027, 4.1255, 0.0103), color = C(255, 243, 200), alpha = 0.6 },
		{ name = "egg_galaxie__SpinA_n1", group = "SpinA", kind = "glow", size = V(4.3747, 1.1846, 4.3456), center = V(-0, 2.13, 0), color = C(255, 243, 200), alpha = 0.6 },
		{ name = "egg_galaxie__Crack1_n1", group = "Crack1", kind = "glow", size = V(1.5459, 1.6028, 0.3483), center = V(-0.0213, 2.4744, -1.2623), color = C(255, 243, 216), alpha = 0.6 },
		{ name = "egg_galaxie__Crack2_n1", group = "Crack2", kind = "glow", size = V(2.8482, 1.3295, 1.2316), center = V(-0.015, 2.5527, -0.5899), color = C(255, 243, 216), alpha = 0.6 },
		{ name = "egg_galaxie__Crack3_n1", group = "Crack3", kind = "glow", size = V(2.8553, 1.5232, 1.4686), center = V(0.0189, 2.582, 0.7095), color = C(255, 243, 216), alpha = 0.6 },
	},
}
M.pnj_meca = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.9976, 3.06, 0), ArmR = V(0.9976, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "pnj_meca__Body", group = "Body", kind = "tex", size = V(2.03, 3.7645, 1.4388), center = V(-0, 1.8823, -0.0698), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_meca__ArmL", group = "ArmL", kind = "tex", size = V(1.7568, 2.861, 1.5733), center = V(-1.541, 4.1495, -0.3554), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_meca__ArmR", group = "ArmR", kind = "tex", size = V(1.267, 1.8541, 0.943), center = V(1.0287, 2.4739, -0.0475), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_meca__Head", group = "Head", kind = "tex", size = V(1.9683, 2.1626, 2.7155), center = V(-0.0162, 4.4705, 0.3114), color = C(255, 255, 255), alpha = 1 },
	},
}
M.pnj_chef = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.9632, 3.06, 0), ArmL = V(-0.9632, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "pnj_chef__Body", group = "Body", kind = "tex", size = V(2.0447, 3.7645, 1.4534), center = V(-0, 1.8823, -0.0791), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_chef__ArmR", group = "ArmR", kind = "tex", size = V(1.5738, 1.5762, 1.3825), center = V(1.415, 3.2787, -0.3723), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_chef__ArmL", group = "ArmL", kind = "tex", size = V(1.3244, 1.9044, 1.5687), center = V(-1.0917, 2.6714, -0.4653), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_chef__Head", group = "Head", kind = "tex", size = V(2.3394, 2.1335, 2.6575), center = V(0.0249, 4.608, -0.0948), color = C(255, 255, 255), alpha = 1 },
	},
}
M.pnj_coach = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-1.0664, 3.06, 0), ArmR = V(1.0664, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "pnj_coach__Body", group = "Body", kind = "tex", size = V(2.1519, 3.7645, 1.4788), center = V(-0, 1.8823, -0.0995), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_coach__ArmL", group = "ArmL", kind = "tex", size = V(1.3758, 1.9628, 1.0192), center = V(-1.0762, 2.5386, -0.0078), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_coach__ArmR", group = "ArmR", kind = "tex", size = V(1.5082, 1.6847, 0.8983), center = V(1.399, 3.4734, -0.0478), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_coach__Head", group = "Head", kind = "tex", size = V(1.8543, 1.8983, 1.9467), center = V(-0.0051, 4.4701, -0.0155), color = C(255, 255, 255), alpha = 1 },
	},
}
M.pnj_peintre = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.817, 3.06, 0), ArmR = V(0.817, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "pnj_peintre__Body", group = "Body", kind = "tex", size = V(1.7758, 3.7645, 1.4584), center = V(-0.0212, 1.8823, -0.1223), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_peintre__ArmL", group = "ArmL", kind = "tex", size = V(1.1551, 1.8842, 0.9475), center = V(-0.9951, 2.4589, -0.0478), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_peintre__ArmR", group = "ArmR", kind = "tex", size = V(1.2872, 2.0964, 1.7069), center = V(1.1255, 3.571, -0.5345), color = C(255, 255, 255), alpha = 1 },
		{ name = "pnj_peintre__Head", group = "Head", kind = "tex", size = V(1.9098, 2.4797, 2.0874), center = V(0.0172, 4.7827, -0.0482), color = C(255, 255, 255), alpha = 1 },
	},
}
M.pixel = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.903, 3.06, 0), ArmR = V(0.903, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "pixel__Body", group = "Body", kind = "tex", size = V(2.2023, 3.7645, 2.0998), center = V(-0, 1.8823, -0.5264), color = C(255, 255, 255), alpha = 1 },
		{ name = "pixel__ArmL", group = "ArmL", kind = "tex", size = V(1.0719, 1.3776, 1.7748), center = V(-1.0232, 2.7122, -0.5684), color = C(255, 255, 255), alpha = 1 },
		{ name = "pixel__ArmR", group = "ArmR", kind = "tex", size = V(1.0719, 1.3776, 1.7748), center = V(1.0232, 2.7122, -0.5684), color = C(255, 255, 255), alpha = 1 },
		{ name = "pixel__Head", group = "Head", kind = "tex", size = V(2.3053, 2.5633, 2.0671), center = V(-0.0078, 4.9189, 0.2122), color = C(255, 255, 255), alpha = 1 },
		{ name = "pixel__Body_n1", group = "Body", kind = "glow", size = V(0.9908, 0.8618, 0.9305), center = V(-0.2454, 2.8391, -0.9765), color = C(255, 79, 160), alpha = 0.6 },
		{ name = "pixel__Body_n2", group = "Body", kind = "glow", size = V(0.1617, 0.1552, 0.1256), center = V(-0.5, 2.6319, -1.3137), color = C(255, 225, 77), alpha = 0.6 },
		{ name = "pixel__Body_n3", group = "Body", kind = "glow", size = V(0.1617, 0.1552, 0.1256), center = V(-0.5, 2.3397, -1.4442), color = C(107, 255, 122), alpha = 0.6 },
		{ name = "pixel__Body_n4", group = "Body", kind = "glow", size = V(0.1617, 0.1552, 0.1256), center = V(-0.34, 2.4858, -1.3789), color = C(57, 230, 255), alpha = 0.6 },
		{ name = "pixel__Head_n1", group = "Head", kind = "glow", size = V(1.4605, 2.1557, 1.0101), center = V(0.1713, 5.1827, -0.357), color = C(57, 230, 255), alpha = 0.6 },
		{ name = "pixel__Head_n2", group = "Head", kind = "glow", size = V(1.3791, 2.0632, 1.1753), center = V(-0.1012, 5.3185, -0.2614), color = C(255, 79, 160), alpha = 0.6 },
	},
}
M.djderapage = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.8944, 3.06, 0), ArmR = V(0.8944, 3.06, 0), Orbit = V(-1.5823, 4.8716, -0.5752), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "djderapage__Body", group = "Body", kind = "tex", size = V(2.1082, 3.6445, 1.5292), center = V(-0.0335, 1.9423, -0.1552), color = C(255, 255, 255), alpha = 1 },
		{ name = "djderapage__ArmL", group = "ArmL", kind = "tex", size = V(1.3982, 2.176, 1.1648), center = V(-1.2585, 3.807, -0.0424), color = C(255, 255, 255), alpha = 1 },
		{ name = "djderapage__ArmR", group = "ArmR", kind = "tex", size = V(1.2441, 1.2979, 1.6094), center = V(1.1814, 3.0245, -0.2647), color = C(255, 255, 255), alpha = 1 },
		{ name = "djderapage__Orbit", group = "Orbit", kind = "tex", size = V(1.533, 0.4037, 1.5289), center = V(-1.5823, 4.8716, -0.5752), color = C(255, 255, 255), alpha = 1 },
		{ name = "djderapage__Head", group = "Head", kind = "tex", size = V(2.7085, 2.275, 2.1955), center = V(0.0056, 4.6805, 0.0492), color = C(255, 255, 255), alpha = 1 },
		{ name = "djderapage__Body_n1", group = "Body", kind = "glow", size = V(2.1849, 3.1877, 1.5317), center = V(-0.0384, 1.5938, -0.2005), color = C(255, 60, 200), alpha = 0.6 },
		{ name = "djderapage__Body_n2", group = "Body", kind = "glow", size = V(0.46, 0.405, 0.1073), center = V(-0, 2.145, -0.5375), color = C(140, 255, 60), alpha = 0.6 },
		{ name = "djderapage__ArmL_n1", group = "ArmL", kind = "glow", size = V(0.3385, 0.3125, 0.3808), center = V(-1.08, 3.3, -0.02), color = C(255, 60, 200), alpha = 0.6 },
		{ name = "djderapage__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.3385, 0.3125, 0.3808), center = V(1.08, 3.3, -0.02), color = C(140, 255, 60), alpha = 0.6 },
		{ name = "djderapage__Orbit_n1", group = "Orbit", kind = "glow", size = V(0.5242, 0.2095, 0.5376), center = V(-1.5823, 4.8716, -0.5752), color = C(255, 60, 200), alpha = 0.6 },
		{ name = "djderapage__Head_n1", group = "Head", kind = "glow", size = V(2.038, 1.9173, 1.5637), center = V(-0.3454, 4.9351, -0.315), color = C(140, 255, 60), alpha = 0.6 },
		{ name = "djderapage__Head_n2", group = "Head", kind = "glow", size = V(1.7454, 0.6378, 1.2867), center = V(0.5028, 4.5032, -0.4352), color = C(255, 60, 200), alpha = 0.6 },
	},
}
M.laserlola = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.774, 3.06, 0), ArmR = V(0.774, 3.06, 0), WingR = V(0.3, 2.95, 0.5), WingL = V(-0.3, 2.95, 0.5), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "laserlola__Body", group = "Body", kind = "tex", size = V(2.3024, 3.6045, 2.3226), center = V(-0, 1.9623, -0.0549), color = C(255, 255, 255), alpha = 1 },
		{ name = "laserlola__ArmL", group = "ArmL", kind = "tex", size = V(1.0618, 2.0971, 1.0198), center = V(-1.0347, 3.8336, -0.2527), color = C(255, 255, 255), alpha = 1 },
		{ name = "laserlola__ArmR", group = "ArmR", kind = "tex", size = V(1.4554, 0.983, 1.5538), center = V(1.2315, 2.8435, -0.2437), color = C(255, 255, 255), alpha = 1 },
		{ name = "laserlola__WingR", group = "WingR", kind = "tex", size = V(0.3709, 0.6, 0.312), center = V(0.3, 2.95, 0.52), color = C(255, 255, 255), alpha = 1 },
		{ name = "laserlola__WingL", group = "WingL", kind = "tex", size = V(0.3709, 0.6, 0.312), center = V(-0.3, 2.95, 0.52), color = C(255, 255, 255), alpha = 1 },
		{ name = "laserlola__Head", group = "Head", kind = "tex", size = V(1.985, 1.8433, 2.0739), center = V(-0.0611, 4.4642, -0.0775), color = C(255, 255, 255), alpha = 1 },
		{ name = "laserlola__Body_n1", group = "Body", kind = "glow", size = V(0.4565, 0.4342, 0.08), center = V(-0, 2.0629, -0.4779), color = C(255, 225, 77), alpha = 0.6 },
		{ name = "laserlola__Body_n2", group = "Body", kind = "glow", size = V(1.4083, 0.6668, 1.8076), center = V(0.1416, 0.34, -0.2716), color = C(255, 79, 160), alpha = 0.6 },
		{ name = "laserlola__Body_n3", group = "Body", kind = "glow", size = V(1.2687, 0.6668, 1.7851), center = V(0.0993, 0.34, -0.0093), color = C(69, 232, 255), alpha = 0.6 },
		{ name = "laserlola__ArmL_n1", group = "ArmL", kind = "glow", size = V(0.3053, 1.6659, 0.6805), center = V(-0.8939, 5.6511, -0.9962), color = C(69, 232, 255), alpha = 0.6 },
		{ name = "laserlola__ArmL_n2", group = "ArmL", kind = "glow", size = V(0.26, 0.26, 0.26), center = V(-0.987, 4.8386, -0.7124), color = C(239, 255, 255), alpha = 0.6 },
		{ name = "laserlola__WingR_n1", group = "WingR", kind = "glow", size = V(2.2789, 2.5954, 0.7414), center = V(1.5225, 3.6672, 0.9623), color = C(255, 79, 160), alpha = 0.6 },
		{ name = "laserlola__WingR_n2", group = "WingR", kind = "glow", size = V(1.9875, 1.8509, 0.7558), center = V(1.4362, 3.8488, 0.9695), color = C(69, 232, 255), alpha = 0.6 },
		{ name = "laserlola__WingL_n1", group = "WingL", kind = "glow", size = V(2.2789, 2.5954, 0.7414), center = V(-1.5225, 3.6672, 0.9623), color = C(255, 79, 160), alpha = 0.6 },
		{ name = "laserlola__WingL_n2", group = "WingL", kind = "glow", size = V(1.9875, 1.8509, 0.7558), center = V(-1.4362, 3.8488, 0.9695), color = C(69, 232, 255), alpha = 0.6 },
		{ name = "laserlola__Head_n1", group = "Head", kind = "glow", size = V(1.9362, 0.508, 0.4854), center = V(0.0379, 5.1519, 0.2048), color = C(255, 225, 77), alpha = 0.6 },
		{ name = "laserlola__Head_n2", group = "Head", kind = "glow", size = V(3.8934, 2.3302, 0.7504), center = V(-0.0044, 4.704, 0.3722), color = C(255, 79, 160), alpha = 0.6 },
		{ name = "laserlola__Head_n3", group = "Head", kind = "glow", size = V(3.0582, 1.6587, 0.6499), center = V(-0.0305, 4.6352, 0.5366), color = C(69, 232, 255), alpha = 0.6 },
	},
}
M.hologramme = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.86, 3.06, 0), Orbit = V(-1.3262, 3.7464, -0.8772), Head = V(-0, 3.5, 0), WingR = V(0.3, 2.95, 0.5), WingL = V(-0.3, 2.95, 0.5), Halo = V(-0, 4.5, 0.7) },
	parts = {
		{ name = "hologramme__Body", group = "Body", kind = "tex", size = V(2.92, 0.5797, 2.68), center = V(-0, 0.2899, 0), color = C(255, 255, 255), alpha = 1 },
		{ name = "hologramme__Body_n1", group = "Body", kind = "glow", size = V(2.06, 3.0333, 2.06), center = V(-0, 1.7833, 0), color = C(37, 191, 255), alpha = 0.6 },
		{ name = "hologramme__Body_n2", group = "Body", kind = "glow", size = V(1.3554, 3.2846, 1.3507), center = V(-0, 1.8423, -0.0046), color = C(221, 251, 255), alpha = 0.6 },
		{ name = "hologramme__Body_v1", group = "Body", kind = "glass", size = V(1.2363, 3.4623, 1.1918), center = V(-0, 2.0312, -0.0041), color = C(143, 235, 255), alpha = 0.62 },
		{ name = "hologramme__Body_v2", group = "Body", kind = "glass", size = V(1.7354, 2, 1.0181), center = V(-0, 2.42, -0.0143), color = C(60, 200, 255), alpha = 0.38 },
		{ name = "hologramme__ArmL_n1", group = "ArmL", kind = "glow", size = V(0.6785, 0.6828, 0.596), center = V(-1.4696, 2.952, -0.4695), color = C(37, 191, 255), alpha = 0.6 },
		{ name = "hologramme__ArmL_n2", group = "ArmL", kind = "glow", size = V(0.7066, 0.3804, 0.79), center = V(-0.94, 3.11, 0), color = C(221, 251, 255), alpha = 0.6 },
		{ name = "hologramme__ArmL_v1", group = "ArmL", kind = "glass", size = V(1.2826, 0.9817, 1.0205), center = V(-1.1662, 2.9102, -0.1913), color = C(60, 200, 255), alpha = 0.38 },
		{ name = "hologramme__ArmL_v2", group = "ArmL", kind = "glass", size = V(0.3503, 0.8146, 0.8766), center = V(-1.4513, 3.2862, -0.9262), color = C(143, 235, 255), alpha = 0.62 },
		{ name = "hologramme__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.6699, 0.5273, 0.6703), center = V(1.3623, 3.9649, -0.1895), color = C(37, 191, 255), alpha = 0.6 },
		{ name = "hologramme__ArmR_n2", group = "ArmR", kind = "glow", size = V(0.7066, 0.3804, 0.79), center = V(0.94, 3.11, 0), color = C(221, 251, 255), alpha = 0.6 },
		{ name = "hologramme__ArmR_v1", group = "ArmR", kind = "glass", size = V(1.2257, 1.4423, 0.7854), center = V(1.1378, 3.4402, -0.0737), color = C(60, 200, 255), alpha = 0.38 },
		{ name = "hologramme__ArmR_v2", group = "ArmR", kind = "glass", size = V(0.6651, 0.7957, 0.5785), center = V(1.1817, 4.4186, -0.2516), color = C(143, 235, 255), alpha = 0.62 },
		{ name = "hologramme__Orbit_n1", group = "Orbit", kind = "glow", size = V(0.4573, 0.2257, 0.5495), center = V(-1.3262, 3.9418, -0.8401), color = C(37, 191, 255), alpha = 0.6 },
		{ name = "hologramme__Orbit_n2", group = "Orbit", kind = "glow", size = V(0.7, 0.3101, 0.834), center = V(-1.3262, 3.6964, -0.8772), color = C(221, 251, 255), alpha = 0.6 },
		{ name = "hologramme__Orbit_v1", group = "Orbit", kind = "glass", size = V(0.5978, 0.3151, 1.0644), center = V(-1.3262, 3.7719, -0.8979), color = C(143, 235, 255), alpha = 0.62 },
		{ name = "hologramme__Head_n1", group = "Head", kind = "glow", size = V(2.0504, 1.4307, 2.1612), center = V(-0.0041, 4.8141, -0.1221), color = C(221, 251, 255), alpha = 0.6 },
		{ name = "hologramme__Head_n2", group = "Head", kind = "glow", size = V(1.8855, 1.6268, 2.1464), center = V(0.012, 4.5562, -0.1078), color = C(37, 191, 255), alpha = 0.6 },
		{ name = "hologramme__Head_v1", group = "Head", kind = "glass", size = V(1.9628, 1.8542, 2.1685), center = V(0.0003, 4.4923, -0.0662), color = C(60, 200, 255), alpha = 0.38 },
		{ name = "hologramme__Head_v2", group = "Head", kind = "glass", size = V(1.7542, 0.686, 0.6984), center = V(-0.0259, 4.5084, -0.7793), color = C(27, 95, 224), alpha = 0.25 },
		{ name = "hologramme__WingR_n1", group = "WingR", kind = "glow", size = V(1.8135, 2.64, 0.3813), center = V(1.704, 3.49, 0.8018), color = C(37, 191, 255), alpha = 0.6 },
		{ name = "hologramme__WingR_n2", group = "WingR", kind = "glow", size = V(1.8621, 1.8367, 0.4241), center = V(1.2293, 3.4482, 0.6904), color = C(221, 251, 255), alpha = 0.6 },
		{ name = "hologramme__WingR_v1", group = "WingR", kind = "glass", size = V(1.6851, 2.4992, 0.3351), center = V(1.7071, 3.4868, 0.7974), color = C(60, 200, 255), alpha = 0.5 },
		{ name = "hologramme__WingL_n1", group = "WingL", kind = "glow", size = V(1.8135, 2.64, 0.3813), center = V(-1.704, 3.49, 0.8018), color = C(37, 191, 255), alpha = 0.6 },
		{ name = "hologramme__WingL_n2", group = "WingL", kind = "glow", size = V(1.8604, 1.8372, 0.4256), center = V(-1.2326, 3.4476, 0.689), color = C(221, 251, 255), alpha = 0.6 },
		{ name = "hologramme__WingL_v1", group = "WingL", kind = "glass", size = V(1.6851, 2.4992, 0.3351), center = V(-1.7071, 3.4868, 0.7974), color = C(60, 200, 255), alpha = 0.5 },
		{ name = "hologramme__Halo_n1", group = "Halo", kind = "glow", size = V(1.4732, 1.6479, 0.05), center = V(-0.9234, 5.324, 0.95), color = C(221, 251, 255), alpha = 0.6 },
		{ name = "hologramme__Halo_n2", group = "Halo", kind = "glow", size = V(2.9862, 3.095, 0.05), center = V(0.166, 4.3901, 0.95), color = C(37, 191, 255), alpha = 0.6 },
	},
}
M.leglitch = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.86, 3.06, 0), ArmR = V(0.9, 3.06, 0), Orbit = V(-0, 3, 0), Cape = V(-0, 3.25, 0.42), Head = V(-0, 3.5, 0), Flame = V(-0, 4.5, 0), Halo = V(-0, 4.6, 0.85) },
	parts = {
		{ name = "leglitch__Body", group = "Body", kind = "tex", size = V(2.1734, 3.6445, 1.236), center = V(-0.0807, 1.9423, -0.0835), color = C(255, 255, 255), alpha = 1 },
		{ name = "leglitch__ArmL", group = "ArmL", kind = "tex", size = V(1.3361, 1.4542, 2.0517), center = V(-1.1507, 2.7894, -0.5199), color = C(255, 255, 255), alpha = 1 },
		{ name = "leglitch__ArmR", group = "ArmR", kind = "tex", size = V(1.9638, 1.6341, 1.3456), center = V(1.5045, 3.5271, -0.1668), color = C(255, 255, 255), alpha = 1 },
		{ name = "leglitch__Cape", group = "Cape", kind = "tex", size = V(2.0716, 2.8818, 0.7079), center = V(-0, 1.7738, 0.8084), color = C(255, 255, 255), alpha = 1 },
		{ name = "leglitch__Head", group = "Head", kind = "tex", size = V(2.1597, 2.2612, 2.0954), center = V(-0, 4.528, 0.085), color = C(255, 255, 255), alpha = 1 },
		{ name = "leglitch__Body_n1", group = "Body", kind = "glow", size = V(2.1925, 1.895, 0.9912), center = V(-0.0238, 1.7775, -0.0135), color = C(25, 240, 255), alpha = 0.6 },
		{ name = "leglitch__Body_n2", group = "Body", kind = "glow", size = V(2.4221, 2.725, 1.2271), center = V(-0.0811, 1.3625, -0.1314), color = C(255, 42, 140), alpha = 0.6 },
		{ name = "leglitch__ArmL_n1", group = "ArmL", kind = "glow", size = V(1.4484, 1.0086, 1.1266), center = V(-1.1517, 2.8141, -0.0325), color = C(25, 240, 255), alpha = 0.6 },
		{ name = "leglitch__ArmR_n1", group = "ArmR", kind = "glow", size = V(2.2047, 1.3624, 1.4393), center = V(1.5698, 3.4713, -0.1888), color = C(255, 42, 140), alpha = 0.6 },
		{ name = "leglitch__ArmR_n2", group = "ArmR", kind = "glow", size = V(0.8584, 0.7208, 0.6114), center = V(2.0226, 3.2012, -0.4922), color = C(25, 240, 255), alpha = 0.6 },
		{ name = "leglitch__Orbit_n1", group = "Orbit", kind = "glow", size = V(3.283, 2.695, 2.8368), center = V(0.2669, 2.5975, -0.1339), color = C(25, 240, 255), alpha = 0.6 },
		{ name = "leglitch__Orbit_n2", group = "Orbit", kind = "glow", size = V(3.8223, 2.695, 2.8729), center = V(0.0691, 3.4375, 0.397), color = C(255, 42, 140), alpha = 0.6 },
		{ name = "leglitch__Orbit_n3", group = "Orbit", kind = "glow", size = V(3.9433, 2.695, 3.5576), center = V(-0.4588, 2.9675, -0.1238), color = C(246, 250, 255), alpha = 0.6 },
		{ name = "leglitch__Cape_n1", group = "Cape", kind = "glow", size = V(2.0716, 1.3107, 0.344), center = V(-0, 0.9, 1.0018), color = C(255, 42, 140), alpha = 0.6 },
		{ name = "leglitch__Cape_n2", group = "Cape", kind = "glow", size = V(1.6012, 0.9107, 0.2517), center = V(-0, 0.9, 1.0298), color = C(25, 240, 255), alpha = 0.6 },
		{ name = "leglitch__Head_n1", group = "Head", kind = "glow", size = V(1.1622, 0.8333, 0.2066), center = V(-0, 4.2864, -0.9537), color = C(246, 250, 255), alpha = 0.6 },
		{ name = "leglitch__Head_n2", group = "Head", kind = "glow", size = V(1.9566, 1.8852, 0.4079), center = V(-0, 4.3601, -0.7981), color = C(25, 240, 255), alpha = 0.6 },
		{ name = "leglitch__Head_n3", group = "Head", kind = "glow", size = V(0.4017, 0.4129, 0.1875), center = V(-0.4162, 4.4584, -0.9083), color = C(255, 42, 140), alpha = 0.6 },
		{ name = "leglitch__Flame_n1", group = "Flame", kind = "glow", size = V(2.905, 1.455, 0.5), center = V(-0.0275, 4.81, 0.05), color = C(25, 240, 255), alpha = 0.6 },
		{ name = "leglitch__Flame_n2", group = "Flame", kind = "glow", size = V(2.78, 0.625, 0.5), center = V(-0.04, 4.575, 0.05), color = C(255, 42, 140), alpha = 0.6 },
		{ name = "leglitch__Flame_n3", group = "Flame", kind = "glow", size = V(2.45, 1.775, 0.5), center = V(-0.125, 4.6, 0.05), color = C(246, 250, 255), alpha = 0.6 },
		{ name = "leglitch__Halo_n1", group = "Halo", kind = "glow", size = V(3.435, 3.555, 0.06), center = V(0.06, 4.6, 0.9), color = C(25, 240, 255), alpha = 0.6 },
		{ name = "leglitch__Halo_n2", group = "Halo", kind = "glow", size = V(0.6283, 0.8077, 0.12), center = V(-2.0167, 5.7351, 0.93), color = C(246, 250, 255), alpha = 0.6 },
		{ name = "leglitch__Halo_n3", group = "Halo", kind = "glow", size = V(4.4267, 4.6616, 0.06), center = V(0.1175, 4.6, 0.96), color = C(255, 42, 140), alpha = 0.6 },
	},
}
M.martien = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.86, 3.06, 0), ArmL = V(-0.86, 3.06, 0), Orbit = V(-1.7352, 3.7042, -0.813), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "martien__Body", group = "Body", kind = "tex", size = V(2.0839, 3.7645, 1.5536), center = V(-0, 1.8823, -0.1031), color = C(255, 255, 255), alpha = 1 },
		{ name = "martien__ArmR", group = "ArmR", kind = "tex", size = V(1.1363, 1.8305, 0.8977), center = V(0.981, 2.4418, -0.0724), color = C(255, 255, 255), alpha = 1 },
		{ name = "martien__ArmL", group = "ArmL", kind = "tex", size = V(1.5677, 1.2805, 1.4218), center = V(-1.352, 2.9686, -0.4331), color = C(255, 255, 255), alpha = 1 },
		{ name = "martien__Orbit", group = "Orbit", kind = "tex", size = V(1.51, 1.0031, 1.499), center = V(-1.7352, 4.0657, -0.813), color = C(255, 255, 255), alpha = 1 },
		{ name = "martien__Head", group = "Head", kind = "tex", size = V(2.7394, 2.61, 2.0024), center = V(0.0114, 4.825, -0.0717), color = C(255, 255, 255), alpha = 1 },
		{ name = "martien__Orbit_n1", group = "Orbit", kind = "glow", size = V(1.1636, 0.13, 1.1636), center = V(-1.7352, 3.6342, -0.813), color = C(125, 255, 176), alpha = 0.6 },
		{ name = "martien__Orbit_v1", group = "Orbit", kind = "glass", size = V(0.5939, 0.28, 0.5878), center = V(-1.7352, 3.4242, -0.8191), color = C(125, 255, 176), alpha = 0.62 },
	},
}
M.nebula = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.7224, 3.06, 0), Orbit = V(-1.4222, 3.7009, -0.8126), ArmR = V(0.7224, 3.06, 0), Head = V(-0, 3.5, 0) },
	parts = {
		{ name = "nebula__Body", group = "Body", kind = "tex", size = V(3.278, 4.7501, 3.2993), center = V(0.0093, 2.365, 0.193), color = C(255, 255, 255), alpha = 1 },
		{ name = "nebula__ArmL", group = "ArmL", kind = "tex", size = V(1.2223, 1.2002, 1.6008), center = V(-1.0548, 2.9881, -0.455), color = C(255, 255, 255), alpha = 1 },
		{ name = "nebula__ArmR", group = "ArmR", kind = "tex", size = V(1.5444, 2.1524, 1.509), center = V(1.2159, 3.5685, -0.4091), color = C(255, 255, 255), alpha = 1 },
		{ name = "nebula__Head", group = "Head", kind = "tex", size = V(1.9085, 2.8961, 1.8523), center = V(-0.0345, 5.0335, -0.0157), color = C(255, 255, 255), alpha = 1 },
		{ name = "nebula__Body_n1", group = "Body", kind = "glow", size = V(2.632, 0.3332, 1.9206), center = V(-0, 0.4121, -0.3803), color = C(255, 241, 200), alpha = 0.6 },
		{ name = "nebula__Orbit_n1", group = "Orbit", kind = "glow", size = V(0.2782, 0.2189, 0.2827), center = V(-1.4222, 3.7009, -0.8126), color = C(255, 241, 200), alpha = 0.6 },
		{ name = "nebula__Orbit_n2", group = "Orbit", kind = "glow", size = V(0.7737, 0.278, 0.4917), center = V(-1.2036, 3.7642, -0.7129), color = C(111, 160, 255), alpha = 0.6 },
		{ name = "nebula__Orbit_n3", group = "Orbit", kind = "glow", size = V(0.7648, 0.5238, 1.0307), center = V(-1.4986, 3.7064, -0.7843), color = C(255, 134, 214), alpha = 0.6 },
		{ name = "nebula__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.2385, 0.2394, 0.0621), center = V(1.3456, 4.3467, -1.017), color = C(255, 241, 200), alpha = 0.6 },
		{ name = "nebula__Head_n1", group = "Head", kind = "glow", size = V(1.8404, 3.1845, 0.9505), center = V(0.0246, 5.25, -0.2241), color = C(255, 241, 200), alpha = 0.6 },
	},
}
M.supernova = {
	joints = { Body = V(-0, 1.6, 0), Flame = V(-0, 0.5, 0), ArmR = V(0.9116, 3.06, 0), ArmL = V(-0.9116, 3.06, 0), Head = V(-0, 3.5, 0), Halo = V(-0, 3.1, 0.75), Orbit = V(-0, 2.5, 0) },
	parts = {
		{ name = "supernova__Body", group = "Body", kind = "tex", size = V(1.989, 3.1175, 1.5781), center = V(-0, 1.9587, -0.0825), color = C(255, 255, 255), alpha = 1 },
		{ name = "supernova__ArmR", group = "ArmR", kind = "tex", size = V(1.5315, 1.227, 1.805), center = V(1.1964, 3.26, -0.3234), color = C(255, 255, 255), alpha = 1 },
		{ name = "supernova__ArmL", group = "ArmL", kind = "tex", size = V(1.509, 1.3303, 1.7964), center = V(-1.1852, 3.1434, -0.3191), color = C(255, 255, 255), alpha = 1 },
		{ name = "supernova__Head", group = "Head", kind = "tex", size = V(2.1336, 2.005, 2.3229), center = V(-0.0082, 4.4187, -0.1315), color = C(255, 255, 255), alpha = 1 },
		{ name = "supernova__Orbit", group = "Orbit", kind = "tex", size = V(4.6477, 3.3008, 4.378), center = V(-0.2302, 2.8737, -0.0352), color = C(255, 255, 255), alpha = 1 },
		{ name = "supernova__Body_n1", group = "Body", kind = "glow", size = V(2.0522, 3.4845, 1.4051), center = V(-0, 2.0223, -0.1824), color = C(255, 162, 31), alpha = 0.6 },
		{ name = "supernova__Body_n2", group = "Body", kind = "glow", size = V(0.84, 0.84, 0.16), center = V(-0, 2.76, -0.5939), color = C(255, 243, 196), alpha = 0.6 },
		{ name = "supernova__Flame_n1", group = "Flame", kind = "glow", size = V(1.52, 6.8883, 1.6832), center = V(-0, 3.2441, 0.3616), color = C(255, 162, 31), alpha = 0.6 },
		{ name = "supernova__Flame_n2", group = "Flame", kind = "glow", size = V(1.34, 6.2269, 1.263), center = V(-0, 3.0934, 0.1215), color = C(255, 243, 196), alpha = 0.6 },
		{ name = "supernova__Flame_n3", group = "Flame", kind = "glow", size = V(1.5756, 1.4445, 1.1202), center = V(-0, 5.7622, 0.9937), color = C(255, 62, 138), alpha = 0.6 },
		{ name = "supernova__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.3709, 0.4, 0.39), center = V(1.8181, 3.7008, -0.8168), color = C(255, 243, 196), alpha = 0.6 },
		{ name = "supernova__ArmR_n2", group = "ArmR", kind = "glow", size = V(0.9019, 0.7243, 0.2), center = V(1.769, 3.7024, -0.8168), color = C(255, 162, 31), alpha = 0.6 },
		{ name = "supernova__ArmL_n1", group = "ArmL", kind = "glow", size = V(0.3709, 0.4, 0.39), center = V(-1.8456, 3.3408, -0.849), color = C(255, 243, 196), alpha = 0.6 },
		{ name = "supernova__ArmL_n2", group = "ArmL", kind = "glow", size = V(0.9019, 0.7243, 0.2), center = V(-1.8946, 3.3424, -0.849), color = C(255, 162, 31), alpha = 0.6 },
		{ name = "supernova__Head_n1", group = "Head", kind = "glow", size = V(1.7674, 0.6706, 0.7704), center = V(-0.0191, 4.5116, -0.8245), color = C(255, 233, 160), alpha = 0.6 },
		{ name = "supernova__Halo_n1", group = "Halo", kind = "glow", size = V(4.8838, 5.0667, 0.16), center = V(-0.1566, 3.3003, 0.8), color = C(255, 162, 31), alpha = 0.6 },
		{ name = "supernova__Halo_n2", group = "Halo", kind = "glow", size = V(3.3928, 3.5326, 0.16), center = V(-0.0425, 3.1266, 0.8), color = C(255, 62, 138), alpha = 0.6 },
		{ name = "supernova__Orbit_n1", group = "Orbit", kind = "glow", size = V(2.79, 0.4206, 3.7013), center = V(-0.465, 1.9498, -0.0021), color = C(255, 162, 31), alpha = 0.6 },
		{ name = "supernova__Orbit_n2", group = "Orbit", kind = "glow", size = V(0.9982, 0.2918, 2.4174), center = V(1.3591, 1.9898, 0.3965), color = C(255, 62, 138), alpha = 0.6 },
	},
}
M.saturne = {
	joints = { Body = V(-0, 1.6, 0), Cape = V(-0, 3.27, 0.42), ArmR = V(1.032, 3.06, 0), ArmL = V(-1.032, 3.06, 0), Orbit = V(-1.5303, 3.7948, -0.8418), Head = V(-0, 3.5, 0), Halo = V(-0, 4.9, 0.9) },
	parts = {
		{ name = "saturne__Body", group = "Body", kind = "tex", size = V(2.4041, 3.7645, 1.947), center = V(-0, 1.8823, -0.1681), color = C(255, 255, 255), alpha = 1 },
		{ name = "saturne__Cape", group = "Cape", kind = "tex", size = V(3.3, 3.21, 1.4421), center = V(-0, 1.715, 0.821), color = C(255, 255, 255), alpha = 1 },
		{ name = "saturne__ArmR", group = "ArmR", kind = "tex", size = V(1.5327, 5.0609, 1.9691), center = V(1.2651, 2.8232, -0.2509), color = C(255, 255, 255), alpha = 1 },
		{ name = "saturne__ArmL", group = "ArmL", kind = "tex", size = V(1.4931, 1.2815, 2.0561), center = V(-1.2453, 2.9792, -0.2944), color = C(255, 255, 255), alpha = 1 },
		{ name = "saturne__Orbit", group = "Orbit", kind = "tex", size = V(0.5361, 0.54, 0.5322), center = V(-1.5303, 3.7948, -0.8458), color = C(255, 255, 255), alpha = 1 },
		{ name = "saturne__Head", group = "Head", kind = "tex", size = V(4.0791, 3.5354, 3.7192), center = V(-0, 4.3875, -0.02), color = C(255, 255, 255), alpha = 1 },
		{ name = "saturne__Halo", group = "Halo", kind = "tex", size = V(4.7999, 3.2015, 0.429), center = V(0.0464, 4.9593, 0.95), color = C(255, 255, 255), alpha = 1 },
		{ name = "saturne__Orbit_n1", group = "Orbit", kind = "glow", size = V(0.92, 0.3513, 0.8733), center = V(-1.5303, 3.7948, -0.8418), color = C(255, 229, 138), alpha = 0.6 },
		{ name = "saturne__Head_n1", group = "Head", kind = "glow", size = V(4.1843, 2.0128, 3.8194), center = V(-0, 4.42, -0.02), color = C(255, 229, 138), alpha = 0.6 },
	},
}
M.trounoir = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(0.9632, 3.06, 0), ArmL = V(-0.9632, 3.06, 0), Cape = V(-0, 3.27, 0.42), Head = V(-0, 3.7, 0), Orbit = V(-0, 4.72, -0.04), Halo = V(-0, 4.72, 0.9) },
	parts = {
		{ name = "trounoir__Body", group = "Body", kind = "tex", size = V(2.1225, 3.38, 1.2879), center = V(-0, 1.73, -0.0404), color = C(255, 255, 255), alpha = 1 },
		{ name = "trounoir__ArmR", group = "ArmR", kind = "tex", size = V(1.3578, 2.1245, 1.3457), center = V(1.2854, 3.7034, -0.2507), color = C(255, 255, 255), alpha = 1 },
		{ name = "trounoir__ArmL", group = "ArmL", kind = "tex", size = V(1.2888, 2.3964, 2.0325), center = V(-1.251, 3.5674, -0.5741), color = C(255, 255, 255), alpha = 1 },
		{ name = "trounoir__Cape", group = "Cape", kind = "tex", size = V(2.6, 2.7972, 1.2251), center = V(-0, 1.9214, 0.7125), color = C(255, 255, 255), alpha = 1 },
		{ name = "trounoir__Head", group = "Head", kind = "tex", size = V(1.6629, 1.68, 1.68), center = V(-0, 4.72, -0.04), color = C(255, 255, 255), alpha = 1 },
		{ name = "trounoir__Orbit", group = "Orbit", kind = "tex", size = V(4.7009, 1.2127, 4.5698), center = V(0.0836, 4.7092, -0.1062), color = C(255, 255, 255), alpha = 1 },
		{ name = "trounoir__Body_n1", group = "Body", kind = "glow", size = V(1.64, 3.4489, 1.487), center = V(0.0511, 1.837, 0.0324), color = C(255, 163, 46), alpha = 0.6 },
		{ name = "trounoir__Body_n2", group = "Body", kind = "glow", size = V(1.6052, 1.8672, 1.0939), center = V(-0.1324, 1.0467, -0.1533), color = C(240, 72, 30), alpha = 0.6 },
		{ name = "trounoir__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.6894, 0.5087, 0.6829), center = V(1.5921, 3.4649, -0.2876), color = C(255, 163, 46), alpha = 0.6 },
		{ name = "trounoir__ArmL_n1", group = "ArmL", kind = "glow", size = V(0.6957, 0.69, 0.3664), center = V(-1.5797, 2.6854, -0.4183), color = C(255, 163, 46), alpha = 0.6 },
		{ name = "trounoir__Head_n1", group = "Head", kind = "glow", size = V(2.01, 2.01, 0.9139), center = V(-0, 4.72, -0.4419), color = C(255, 246, 220), alpha = 0.6 },
		{ name = "trounoir__Head_n2", group = "Head", kind = "glow", size = V(2.19, 2.19, 0.1072), center = V(-0, 4.72, -0.02), color = C(255, 163, 46), alpha = 0.6 },
		{ name = "trounoir__Orbit_n1", group = "Orbit", kind = "glow", size = V(2.3996, 0.5251, 2.3588), center = V(-0.0001, 4.7198, -0.0409), color = C(255, 246, 220), alpha = 0.6 },
		{ name = "trounoir__Orbit_n2", group = "Orbit", kind = "glow", size = V(3.1125, 0.6675, 3.0612), center = V(0.0001, 4.7199, -0.0403), color = C(255, 163, 46), alpha = 0.6 },
		{ name = "trounoir__Orbit_n3", group = "Orbit", kind = "glow", size = V(3.7597, 0.7952, 3.691), center = V(-0.0001, 4.7199, -0.0405), color = C(240, 72, 30), alpha = 0.6 },
		{ name = "trounoir__Halo_n1", group = "Halo", kind = "glow", size = V(2.957, 2.9222, 0.05), center = V(0.0002, 4.7374, 0.95), color = C(255, 163, 46), alpha = 0.6 },
		{ name = "trounoir__Halo_n2", group = "Halo", kind = "glow", size = V(4.0843, 4.1272, 0.05), center = V(0.0376, 4.7344, 0.95), color = C(138, 92, 255), alpha = 0.6 },
	},
}
M.flocon = {
	joints = { Body = V(-0, 1.6, 0), ArmL = V(-0.9288, 3.06, 0), ArmR = V(0.9288, 3.06, 0), Cape = V(-0.3, 3.44, 0.4), Head = V(-0, 3.5, 0), Orbit = V(-0, 3.2, 0) },
	parts = {
		{ name = "flocon__Body", group = "Body", kind = "tex", size = V(2.1041, 3.7645, 1.5116), center = V(-0.0113, 1.8823, -0.0688), color = C(255, 255, 255), alpha = 1 },
		{ name = "flocon__ArmL", group = "ArmL", kind = "tex", size = V(1.2673, 2.3589, 0.9534), center = V(-1.1626, 3.8324, -0.096), color = C(255, 255, 255), alpha = 1 },
		{ name = "flocon__ArmR", group = "ArmR", kind = "tex", size = V(1.3137, 3.8937, 1.4942), center = V(1.1858, 2.5028, -0.2944), color = C(255, 255, 255), alpha = 1 },
		{ name = "flocon__Cape", group = "Cape", kind = "tex", size = V(1.2638, 0.3873, 2.347), center = V(-0.6622, 3.3558, 1.4654), color = C(255, 255, 255), alpha = 1 },
		{ name = "flocon__Head", group = "Head", kind = "tex", size = V(2.336, 3.2445, 2.2355), center = V(0.026, 4.4711, 0.0144), color = C(255, 255, 255), alpha = 1 },
		{ name = "flocon__ArmR_n1", group = "ArmR", kind = "glow", size = V(0.6244, 1.7796, 0.1046), center = V(1.3774, 2.6728, -0.7869), color = C(223, 247, 255), alpha = 0.6 },
		{ name = "flocon__Orbit_n1", group = "Orbit", kind = "glow", size = V(3.9218, 2.55, 3.867), center = V(-0.005, 3.075, 0.0067), color = C(223, 247, 255), alpha = 0.6 },
	},
}
M.yetiturbo = {
	joints = { Body = V(-0, 1.6, 0), ArmR = V(1.1352, 3.06, 0), ArmL = V(-1.1352, 3.06, 0), Cape = V(0.5, 3.5, -0.7), Head = V(-0, 3.6, 0) },
	parts = {
		{ name = "yetiturbo__Body", group = "Body", kind = "tex", size = V(3.8696, 4.1399, 3.0748), center = V(-0, 2.0699, 0.3259), color = C(255, 255, 255), alpha = 1 },
		{ name = "yetiturbo__ArmR", group = "ArmR", kind = "tex", size = V(1.6115, 2.0712, 1.7549), center = V(1.4005, 2.5744, -0.2424), color = C(255, 255, 255), alpha = 1 },
		{ name = "yetiturbo__ArmL", group = "ArmL", kind = "tex", size = V(1.756, 2.0184, 1.4811), center = V(-1.4728, 3.4694, -0.1056), color = C(255, 255, 255), alpha = 1 },
		{ name = "yetiturbo__Cape", group = "Cape", kind = "tex", size = V(0.7439, 1.0465, 0.4096), center = V(0.4862, 3.0068, -0.9748), color = C(255, 255, 255), alpha = 1 },
		{ name = "yetiturbo__Head", group = "Head", kind = "tex", size = V(3.2783, 3.009, 2.3468), center = V(-0.0066, 4.5963, -0.2243), color = C(255, 255, 255), alpha = 1 },
		{ name = "yetiturbo__Body_n1", group = "Body", kind = "glow", size = V(2.0726, 0.9409, 0.4975), center = V(-0, 2.0929, 1.2109), color = C(56, 200, 255), alpha = 0.6 },
		{ name = "yetiturbo__Body_n2", group = "Body", kind = "glow", size = V(1.8778, 0.5482, 0.2786), center = V(-0, 2.2237, 1.2091), color = C(239, 252, 255), alpha = 0.6 },
	},
}
return M
