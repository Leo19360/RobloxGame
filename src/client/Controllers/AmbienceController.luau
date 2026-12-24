--!strict
-- Ambiance côté client :
--   * cycle jour / nuit synchronisé (Ambience.clockAt + heure du serveur) et mélange continu des
--     réglages Lighting / Atmosphere / ColorCorrection / Bloom / SunRays ;
--   * retouche propre à l'aire où se trouve le joueur (teinte, saturation, brume) ;
--   * allumage des lumières de nuit (tags "NightLight" et "NightGlow" posés par le serveur) ;
--   * bannière cinématique à l'entrée de chaque aire.
-- Tout est local : chaque joueur calcule la même heure, le serveur n'envoie rien.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ambience = require(Shared.Config.Ambience)
local WorldLayout = require(Shared.WorldLayout)
local Format = require(Shared.Format)

local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer

local AmbienceController = {}

------------------------------------------------------------------ effets de post-traitement
local function ensure<T>(className: string, name: string): T
	local existing = Lighting:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return (existing :: any) :: T
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return (inst :: any) :: T
end

-- Le serveur crée ces objets ; on les reprend (ou on les crée si le serveur ne l'a pas fait).
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or ensure("Atmosphere", "Atmosphere") :: Atmosphere
local cc: ColorCorrectionEffect = ensure("ColorCorrectionEffect", "AmbienceGrade")
local bloom: BloomEffect = ensure("BloomEffect", "AmbienceBloom")
local rays: SunRaysEffect = ensure("SunRaysEffect", "AmbienceRays")
-- Les anciens effets génériques laissés par le serveur sont remplacés par les nôtres
for _, c in Lighting:GetChildren() do
	if (c:IsA("ColorCorrectionEffect") and c ~= cc) or (c:IsA("BloomEffect") and c ~= bloom) then
		c:Destroy()
	end
end

------------------------------------------------------------------ retouche de l'aire
type Grade = { tint: Color3, saturation: number, haze: number }
local gradeNow: Grade = { tint = Color3.new(1, 1, 1), saturation = 0, haze = 0 }
local currentArea: Ambience.Area = Ambience.AREAS.hub

local function gradeTarget(area: Ambience.Area): Grade
	return {
		tint = area.tint or Color3.new(1, 1, 1),
		saturation = area.saturation or 0,
		haze = area.haze or 0,
	}
end

------------------------------------------------------------------ lumières de nuit
local nightOn: boolean? = nil

local function applyNightLight(light: Instance)
	if light:IsA("Light") then
		light.Enabled = nightOn == true
	end
end

local function applyNightGlow(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	if part:GetAttribute("DayMaterial") == nil then
		part:SetAttribute("DayMaterial", part.Material.Name)
		part:SetAttribute("DayColor", part.Color)
	end
	if nightOn then
		part.Material = Enum.Material.Neon
		part.Color = (part:GetAttribute("NightColor") :: Color3?) or (part:GetAttribute("DayColor") :: Color3)
	else
		local name = part:GetAttribute("DayMaterial") :: string
		local ok, material = pcall(function()
			return (Enum.Material :: any)[name]
		end)
		part.Material = if ok and material then material else Enum.Material.Glass
		part.Color = part:GetAttribute("DayColor") :: Color3
	end
end

local function setNight(on: boolean)
	if nightOn == on then
		return
	end
	nightOn = on
	for _, light in CollectionService:GetTagged("NightLight") do
		applyNightLight(light)
	end
	for _, part in CollectionService:GetTagged("NightGlow") do
		applyNightGlow(part)
	end
end

CollectionService:GetInstanceAddedSignal("NightLight"):Connect(applyNightLight)
CollectionService:GetInstanceAddedSignal("NightGlow"):Connect(applyNightGlow)

------------------------------------------------------------------ bannière d'entrée d'aire
local gui = Ui.new("ScreenGui", {
	Name = "AreaBanner", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -2, -- sous les menus ouverts
	Parent = player:WaitForChild("PlayerGui"),
})
local scale: UIScale = Ui.new("UIScale", { Parent = gui })
local function rescale()
	local size = Workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.55, 1.3)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local holder = Ui.new("CanvasGroup", {
	Name = "Banner", AnchorPoint = Vector2.new(0.5, 0),
	Size = UDim2.fromOffset(760, 120), BackgroundTransparency = 1, GroupTransparency = 1, Visible = false, Parent = gui,
})
local title = Ui.new("TextLabel", {
	Name = "Title", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), Font = Ui.FONT,
	TextScaled = true, Text = "", TextColor3 = Color3.new(1, 1, 1), Parent = holder,
}, { Ui.new("UIStroke", { Color = Color3.fromRGB(20, 18, 28), Thickness = 3 }) }) -- contour du texte, pas du cadre
local rule = Ui.new("Frame", {
	Name = "Rule", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.fromOffset(0, 4), BorderSizePixel = 0, Parent = holder,
}, { Ui.corner(2) })
local subtitle = Ui.new("TextLabel", {
	Name = "Subtitle", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 0, 30),
	Font = Ui.BODY, TextScaled = true, Text = "", TextColor3 = Color3.fromRGB(235, 235, 245), Parent = holder,
}, { Ui.new("UIStroke", { Color = Color3.fromRGB(20, 18, 28), Thickness = 2 }) })

local BANNER_Y = 0.33 -- sous les boutons de déplacement et le nom de la zone
local bannerToken = 0
function AmbienceController.showBanner(text: string, sub: string, color: Color3)
	bannerToken += 1
	local token = bannerToken
	title.Text = text
	title.TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35)
	subtitle.Text = sub
	rule.BackgroundColor3 = color
	rule.Size = UDim2.fromOffset(0, 4)
	holder.Position = UDim2.new(0.5, 0, BANNER_Y, 12)
	holder.Visible = true
	local info = TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	TweenService:Create(holder, info, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, BANNER_Y, 0) }):Play()
	TweenService:Create(rule, TweenInfo.new(0.9, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(420, 4) }):Play()
	task.delay(3.2, function()
		if token == bannerToken then
			AmbienceController.hideBanner()
		end
	end)
end

-- Cache la bannière. Visible = false en fin de fondu : sur certains GPU (ou quand le budget
-- mémoire des CanvasGroup est dépassé) GroupTransparency seul ne suffit pas à la masquer.
function AmbienceController.hideBanner(instant: boolean?)
	bannerToken += 1
	local token = bannerToken
	if instant then
		holder.GroupTransparency = 1
		holder.Visible = false
		return
	end
	local tween = TweenService:Create(holder, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 })
	tween.Completed:Connect(function()
		if token == bannerToken then
			holder.Visible = false
		end
	end)
	tween:Play()
end

-- Titre d'une base : la tienne, celle d'un autre joueur ou une base libre.
local function baseBanner(p: Vector3): (string, string, number)
	local best, bestDist = 1, math.huge
	for i = 1, #WorldLayout.BASE_ANGLES do
		local d = (WorldLayout.baseCFrame(i).Position - Vector3.new(p.X, 0, p.Z)).Magnitude
		if d < bestDist then
			best, bestDist = i, d
		end
	end
	if bestDist > WorldLayout.BASE_SIZE * 0.6 then
		return "LES CIRCUITS", "Les bases des pilotes", 0
	end
	if player:GetAttribute("BaseIndex") == best then
		return "TA BASE", "Tes voitures roulent et te rapportent de l'argent", best
	end
	for _, other in Players:GetPlayers() do
		if other:GetAttribute("BaseIndex") == best then
			return string.upper(other.DisplayName), "Base n°" .. best, best
		end
	end
	return "BASE " .. best, "Libre", best
end

------------------------------------------------------------------ boucle
local function apply(p: Ambience.Preset, clock: number)
	Lighting.ClockTime = clock
	Lighting.Brightness = p.brightness
	Lighting.ExposureCompensation = p.exposure
	Lighting.Ambient = p.ambient
	Lighting.OutdoorAmbient = p.outdoor
	Lighting.ShadowSoftness = p.shadowSoftness
	atmosphere.Density = p.atmoDensity
	atmosphere.Offset = p.atmoOffset
	atmosphere.Color = p.atmoColor
	atmosphere.Decay = p.atmoDecay
	atmosphere.Glare = p.atmoGlare
	atmosphere.Haze = p.atmoHaze + gradeNow.haze
	cc.Brightness = p.ccBrightness
	cc.Contrast = p.ccContrast
	cc.Saturation = p.ccSaturation + gradeNow.saturation
	local t = p.ccTint
	local g = gradeNow.tint
	cc.TintColor = Color3.new(t.R * g.R, t.G * g.G, t.B * g.B)
	bloom.Intensity = p.bloomIntensity
	bloom.Size = p.bloomSize
	bloom.Threshold = p.bloomThreshold
	rays.Intensity = p.raysIntensity
	rays.Spread = p.raysSpread
end

-- Plateau de cinéma (roulette de capture) : pendant qu'il est ouvert, ses réglages remplacent ceux de
-- l'heure du jour, appliqués à chaque image. Les champs absents gardent la valeur de l'ambiance.
export type Stage = { [string]: any }
local stage: Stage? = nil
local savedEnv: { number }? = nil
function AmbienceController.setStage(s: Stage?)
	-- Le ciel éclaire tout en Future (diffus et reflets d'environnement) même dans une boîte fermée :
	-- on le coupe pendant le plateau, puis on remet les valeurs du monde.
	if s and not savedEnv then
		savedEnv = { Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale }
	elseif not s and savedEnv then
		Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = savedEnv[1], savedEnv[2]
		savedEnv = nil
	end
	stage = s
end

local function applyStage(s: Stage)
	Lighting.Ambient = s.ambient or Lighting.Ambient
	Lighting.OutdoorAmbient = s.outdoor or Lighting.OutdoorAmbient
	Lighting.EnvironmentDiffuseScale = s.envDiffuse or Lighting.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = s.envSpecular or Lighting.EnvironmentSpecularScale
	Lighting.Brightness = s.brightness or Lighting.Brightness
	Lighting.ExposureCompensation = s.exposure or Lighting.ExposureCompensation
	atmosphere.Density = s.atmoDensity or atmosphere.Density
	atmosphere.Haze = s.atmoHaze or atmosphere.Haze
	atmosphere.Glare = s.atmoGlare or atmosphere.Glare
	cc.Brightness = s.ccBrightness or cc.Brightness
	cc.Contrast = s.ccContrast or cc.Contrast
	cc.Saturation = s.ccSaturation or cc.Saturation
	cc.TintColor = s.ccTint or cc.TintColor
	bloom.Intensity = s.bloomIntensity or bloom.Intensity
	bloom.Size = s.bloomSize or bloom.Size
	bloom.Threshold = s.bloomThreshold or bloom.Threshold
	rays.Intensity = s.raysIntensity or rays.Intensity
end

local UPDATE_EVERY = 1 / 15 -- l'heure avance lentement : 15 mises à jour par seconde suffisent
local AREA_EVERY = 0.25
local accum, areaAccum = UPDATE_EVERY, AREA_EVERY
local areaKey = ""

RunService.Heartbeat:Connect(function(dt)
	accum += dt
	areaAccum += dt

	if areaAccum >= AREA_EVERY then
		areaAccum = 0
		-- Pas de bannière pendant une cinématique (vol du crochet, révélation) : elle masquerait le HUD.
		local cinematic = Workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable
		if cinematic and holder.Visible then
			AmbienceController.hideBanner(true)
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local area = Ambience.areaAt(root.Position)
			currentArea = area
			local zone = if root.Position.Z < WorldLayout.ALLEY_START_Z then Ambience.alleyZoneAt(root.Position.Z) else nil
			if zone then
				local key = "zone" .. zone.index
				if key ~= areaKey then
					areaKey = key
					if not cinematic then
						AmbienceController.showBanner(Format.upper(zone.name), "Zone " .. zone.index, zone.color)
					end
				end
			elseif area.id == "bases" then
				local t, s, index = baseBanner(root.Position)
				local key = "bases" .. index
				if key ~= areaKey then
					areaKey = key
					if not cinematic then
						AmbienceController.showBanner(t, s, area.color)
					end
				end
			elseif area.id ~= areaKey and area.title ~= "" then
				areaKey = area.id
				if not cinematic then
					AmbienceController.showBanner(area.title, area.subtitle, area.color)
				end
			end
		end
	end

	if stage then
		local clock = Ambience.clockAt(Workspace:GetServerTimeNow())
		apply(Ambience.sample(clock), clock)
		applyStage(stage)
		return
	end
	if accum < UPDATE_EVERY then
		return
	end
	local step = accum
	accum = 0

	-- Glissement doux vers la retouche de l'aire (≈ 2 s)
	local target = gradeTarget(currentArea)
	local k = 1 - math.exp(-step * 1.5)
	gradeNow.tint = gradeNow.tint:Lerp(target.tint, k)
	gradeNow.saturation += (target.saturation - gradeNow.saturation) * k
	gradeNow.haze += (target.haze - gradeNow.haze) * k

	local clock = Ambience.clockAt(Workspace:GetServerTimeNow())
	apply(Ambience.sample(clock), clock)
	setNight(Ambience.nightFactor(clock) > 0.45)
end)

return AmbienceController
