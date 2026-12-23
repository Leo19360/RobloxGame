--!strict
-- Direction lumière du jeu (voir docs/DIRECTION_ARTISTIQUE.md).
--
-- Un cycle jour / nuit synchronisé entre tous les joueurs (heure du serveur) traverse 7 ambiances :
-- nuit, aube, matin, après-midi, heure dorée, crépuscule, nuit. Chaque ambiance règle le Lighting,
-- l'Atmosphere, le ColorCorrection, le Bloom et les SunRays. Le client mélange les deux ambiances
-- voisines en continu (client/Controllers/AmbienceController.luau). La nuit allume les lampadaires,
-- les fenêtres et les néons : c'est là que les zones Boulevard néon et Faille secrète brillent.
--
-- Les zones de la carte (aire de jeu où se trouve le joueur) sont aussi définies ici, pour la
-- bannière d'entrée de zone et la légère teinte propre à chaque aire.

local Config = script.Parent
local ZoneConfig = require(Config.ZoneConfig)
local WorldLayout = require(Config.Parent:WaitForChild("WorldLayout"))

local C = Color3.fromRGB

export type Preset = {
	brightness: number,
	exposure: number,
	ambient: Color3,
	outdoor: Color3,
	shadowSoftness: number,
	atmoDensity: number,
	atmoOffset: number,
	atmoColor: Color3,
	atmoDecay: Color3,
	atmoGlare: number,
	atmoHaze: number,
	ccBrightness: number,
	ccContrast: number,
	ccSaturation: number,
	ccTint: Color3,
	bloomIntensity: number,
	bloomSize: number,
	bloomThreshold: number,
	raysIntensity: number,
	raysSpread: number,
}

local Ambience = {}

-- true : cycle jour / nuit. false : heure figée sur FIXED_CLOCK (pratique pour les captures).
Ambience.DAY_CYCLE = true
Ambience.FIXED_CLOCK = 14.5
Ambience.CYCLE_SECONDS = 16 * 60 -- un jour complet en 16 minutes

-- Progression de l'heure dans le cycle : la journée dure ~75 % du cycle, la nuit ~20 %.
-- { part du cycle, heure }. L'heure dépasse 24 pour rester croissante (28.5 = 4 h 30).
local CLOCK_KEYS = {
	{ 0.00, 6.2 },
	{ 0.08, 9.0 },
	{ 0.50, 16.0 },
	{ 0.64, 18.3 },
	{ 0.72, 20.4 },
	{ 0.92, 28.6 },
	{ 1.00, 30.2 },
}

local function preset(p: Preset): Preset
	return p
end

-- Ambiances clés, indexées par heure (0-24). Mélangées linéairement entre deux clés.
local NIGHT = preset({
	brightness = 1.1, exposure = 0.15,
	ambient = C(44, 48, 78), outdoor = C(72, 82, 128), shadowSoftness = 0.35,
	atmoDensity = 0.34, atmoOffset = 0.12, atmoColor = C(96, 108, 160), atmoDecay = C(34, 36, 78), atmoGlare = 0, atmoHaze = 1.6,
	ccBrightness = 0.02, ccContrast = 0.12, ccSaturation = 0.08, ccTint = C(210, 220, 255),
	bloomIntensity = 0.55, bloomSize = 22, bloomThreshold = 1.5,
	raysIntensity = 0, raysSpread = 0.4,
})

local KEYS: { { clock: number, p: Preset } } = {
	{ clock = 4.6, p = NIGHT },
	{ clock = 6.4, p = preset({ -- aube rose
		brightness = 2.0, exposure = 0.1,
		ambient = C(112, 96, 116), outdoor = C(172, 140, 152), shadowSoftness = 0.3,
		atmoDensity = 0.36, atmoOffset = 0.18, atmoColor = C(255, 202, 184), atmoDecay = C(150, 118, 172), atmoGlare = 0.6, atmoHaze = 2.1,
		ccBrightness = 0.03, ccContrast = 0.1, ccSaturation = 0.14, ccTint = C(255, 236, 230),
		bloomIntensity = 0.4, bloomSize = 20, bloomThreshold = 1.75,
		raysIntensity = 0.14, raysSpread = 0.6,
	}) },
	{ clock = 10.0, p = preset({ -- matin clair
		brightness = 3.0, exposure = 0,
		ambient = C(118, 120, 136), outdoor = C(148, 152, 168), shadowSoftness = 0.18,
		atmoDensity = 0.27, atmoOffset = 0.1, atmoColor = C(199, 222, 255), atmoDecay = C(104, 140, 198), atmoGlare = 0.2, atmoHaze = 1.0,
		ccBrightness = 0.02, ccContrast = 0.1, ccSaturation = 0.18, ccTint = C(255, 255, 255),
		bloomIntensity = 0.28, bloomSize = 17, bloomThreshold = 2.05,
		raysIntensity = 0.06, raysSpread = 0.5,
	}) },
	{ clock = 15.6, p = preset({ -- après-midi chaud
		brightness = 3.0, exposure = 0,
		ambient = C(126, 120, 126), outdoor = C(158, 150, 156), shadowSoftness = 0.18,
		atmoDensity = 0.28, atmoOffset = 0.1, atmoColor = C(214, 224, 250), atmoDecay = C(128, 140, 190), atmoGlare = 0.3, atmoHaze = 1.2,
		ccBrightness = 0.02, ccContrast = 0.09, ccSaturation = 0.2, ccTint = C(255, 250, 244),
		bloomIntensity = 0.28, bloomSize = 17, bloomThreshold = 2.05,
		raysIntensity = 0.08, raysSpread = 0.5,
	}) },
	{ clock = 17.8, p = preset({ -- heure dorée (ambiance de référence du jeu)
		brightness = 2.7, exposure = 0.05,
		ambient = C(132, 110, 102), outdoor = C(184, 150, 128), shadowSoftness = 0.22,
		atmoDensity = 0.33, atmoOffset = 0.16, atmoColor = C(255, 206, 160), atmoDecay = C(196, 120, 112), atmoGlare = 0.9, atmoHaze = 1.8,
		ccBrightness = 0.02, ccContrast = 0.11, ccSaturation = 0.24, ccTint = C(255, 240, 224),
		bloomIntensity = 0.38, bloomSize = 20, bloomThreshold = 1.8,
		raysIntensity = 0.2, raysSpread = 0.7,
	}) },
	{ clock = 19.3, p = preset({ -- crépuscule violet
		brightness = 1.6, exposure = 0.1,
		ambient = C(92, 80, 116), outdoor = C(122, 102, 152), shadowSoftness = 0.3,
		atmoDensity = 0.36, atmoOffset = 0.16, atmoColor = C(204, 140, 192), atmoDecay = C(88, 60, 132), atmoGlare = 0.4, atmoHaze = 2.2,
		ccBrightness = 0.02, ccContrast = 0.12, ccSaturation = 0.16, ccTint = C(240, 226, 255),
		bloomIntensity = 0.47, bloomSize = 21, bloomThreshold = 1.6,
		raysIntensity = 0.08, raysSpread = 0.6,
	}) },
	{ clock = 21.0, p = NIGHT },
	{ clock = 28.6, p = NIGHT },
}

------------------------------------------------------------------ heure
local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Heure (0-24) au temps serveur `serverTime`.
function Ambience.clockAt(serverTime: number): number
	if not Ambience.DAY_CYCLE then
		return Ambience.FIXED_CLOCK
	end
	local phase = (serverTime % Ambience.CYCLE_SECONDS) / Ambience.CYCLE_SECONDS
	for i = 1, #CLOCK_KEYS - 1 do
		local a, b = CLOCK_KEYS[i], CLOCK_KEYS[i + 1]
		if phase >= a[1] and phase <= b[1] then
			local t = (phase - a[1]) / (b[1] - a[1])
			return lerp(a[2], b[2], t) % 24
		end
	end
	return CLOCK_KEYS[1][2]
end

-- 0 en plein jour, 1 en pleine nuit (lampadaires, fenêtres, néons).
function Ambience.nightFactor(clock: number): number
	if clock >= 7.2 and clock <= 17.6 then
		return 0
	elseif clock > 17.6 and clock < 19.6 then
		return (clock - 17.6) / 2
	elseif clock > 5.6 and clock < 7.2 then
		return 1 - (clock - 5.6) / 1.6
	end
	return 1
end

------------------------------------------------------------------ mélange des ambiances
local function mix(a: Preset, b: Preset, t: number): Preset
	local out: { [string]: any } = {}
	for k, va in a :: any do
		local vb = (b :: any)[k]
		if typeof(va) == "Color3" then
			out[k] = (va :: Color3):Lerp(vb, t)
		else
			out[k] = lerp(va, vb, t)
		end
	end
	return (out :: any) :: Preset
end
Ambience.mix = mix

-- Ambience à une heure donnée (0-24).
function Ambience.sample(clock: number): Preset
	local c = clock
	if c < KEYS[1].clock then
		c += 24
	end
	for i = 1, #KEYS - 1 do
		local a, b = KEYS[i], KEYS[i + 1]
		if c >= a.clock and c <= b.clock then
			return mix(a.p, b.p, (c - a.clock) / (b.clock - a.clock))
		end
	end
	return NIGHT
end

------------------------------------------------------------------ aires de jeu
export type Area = {
	id: string,
	label: string,
	title: string,
	subtitle: string,
	color: Color3,
	-- Retouche locale ajoutée à l'ambiance du moment (identité de l'aire)
	tint: Color3?,
	saturation: number?,
	haze: number?,
}

Ambience.AREAS = {
	hub = { id = "hub", label = "La place", title = "LA PLACE", subtitle = "Garage, station et dépanneuses", color = C(255, 196, 92) },
	launch = { id = "launch", label = "La dépanneuse", title = "LA DÉPANNEUSE", subtitle = "Lance le crochet, attrape une voiture !", color = C(255, 160, 40), saturation = 0.04 },
	training = { id = "training", label = "L'atelier", title = "L'ATELIER", subtitle = "Couleur, moteur, aileron, roues", color = C(70, 215, 235), tint = C(246, 255, 246), saturation = 0.05 },
	bases = { id = "bases", label = "Les circuits", title = "LES CIRCUITS", subtitle = "Les bases des pilotes", color = C(120, 220, 130) },
	secret = { id = "secret", label = "Îlot oublié", title = "ÎLOT OUBLIÉ", subtitle = "Tu as trouvé un passage secret…", color = C(90, 255, 220), tint = C(226, 236, 255), saturation = -0.05, haze = 1.2 },
	sky = { id = "sky", label = "", title = "", subtitle = "", color = C(255, 255, 255) },
} :: { [string]: Area }

-- Îlot secret : petite île flottante à gauche de la colline d'entraînement, atteinte en sautant
-- de pierre en pierre depuis le sommet de la colline.
Ambience.SECRET_ISLET = Vector3.new(-432, 22, -96)
Ambience.SECRET_RADIUS = 20

-- Aire de jeu qui contient `p`.
function Ambience.areaAt(p: Vector3): Area
	local A = Ambience.AREAS
	if (p - Ambience.SECRET_ISLET).Magnitude < Ambience.SECRET_RADIUS + 12 then
		return A.secret
	end
	if math.abs(p.X) > WorldLayout.ISLAND_HALF + 8 then
		return A.sky
	end
	if WorldLayout.inLaunchZone(p) or p.Z < WorldLayout.ALLEY_START_Z then
		return A.launch
	end
	local t = WorldLayout.TRAINING_CENTER
	local half = WorldLayout.TRAINING_SIZE / 2 + 6
	if math.abs(p.X - t.X) <= half and math.abs(p.Z - t.Z) <= half then
		return A.training
	end
	if p.Z > WorldLayout.PLAZA_BACK_Z then
		return A.bases
	end
	return A.hub
end

-- Zone de l'allée la plus proche du point visé (pour les couleurs de l'interface)
function Ambience.alleyZoneAt(z: number): ZoneConfig.Zone?
	return ZoneConfig.atDistance(WorldLayout.distanceOf(z))
end

return Ambience
