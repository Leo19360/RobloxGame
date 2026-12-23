--!strict
-- Feux de départ du Grand Prix, façon Formule 1 (utilisé par RaceController).
-- Tout est calculé depuis l'heure du serveur (race.lightsAt, race.greenAt) : chaque client voit la même
-- chose au même moment, même un joueur arrivé en cours de route, et les voitures ne partent qu'au vert.
--   1) apparition : le panneau descend du portique (rebond), les 10 lampes clignotent une fois ;
--   2) rouges : une colonne de 2 lampes s'allume toutes les LIGHT_STEP s (5 colonnes), halo qui grossit,
--      bip à chaque colonne ; à l'écran une barre de 5 feux et un décompte 5, 4, 3, 2, 1 ;
--   3) attente aléatoire tirée par le serveur (« PRÊTS… » qui pulse, aucun bip) ;
--   4) vert : toutes les lampes passent au vert ensemble, flash vert, « GO ! », son du départ,
--      puis les feux s'éteignent doucement.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)

local StartLights = {}

local C = Color3.fromRGB
local RED = C(255, 30, 30)
local GREEN = C(40, 255, 90)
local OFF = C(48, 14, 14)
local DARK = C(22, 22, 26)

-- Sons sous licence Roblox (Pro Sound Effects), voir assets/LICENSES.md
local SOUNDS = {
	beep = { id = "rbxassetid://9117060347", volume = 0.55, region = NumberRange.new(0, 0.28) }, -- bip court
	go = { id = "rbxassetid://9117060347", volume = 0.8, region = NumberRange.new(0, 0.6) }, -- bip long, plus aigu
	roar = { id = "rbxassetid://9113003030", volume = 0.7 }, -- voiture de course qui passe
	whoosh = { id = "rbxasset://sounds/swoosh.wav", volume = 0.45 },
}

local function play(name: string, pitch: number?)
	local cue = (SOUNDS :: any)[name]
	local s = Instance.new("Sound")
	s.SoundId = cue.id
	s.Volume = cue.volume
	s.PlaybackSpeed = pitch or 1
	if cue.region then
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = cue.region
	end
	s.Parent = SoundService
	s:Play()
	task.delay(3, function()
		s:Destroy()
	end)
end

export type Lamp = { disc: BasePart, halo: BasePart, light: PointLight? }
export type Lights = {
	model: Model,
	home: CFrame,
	columns: { { Lamp } },
	shown: number, -- colonnes rouges affichées
	green: boolean,
	appeared: boolean,
	hud: Frame,
	dots: { Frame },
	count: TextLabel,
	flash: Frame,
	done: boolean,
}

local function part(model: Model, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Parent = model
	return p
end

-- startCf : repère de la ligne de départ (regarde dans le sens de la course). Le panneau est accroché sous
-- la poutre du portique, côté grille, et regarde les voitures.
function StartLights.build(parent: Instance, startCf: CFrame, gui: GuiObject): Lights
	local model = Instance.new("Model")
	model.Name = "StartLights"
	local flat = CFrame.lookAt(startCf.Position, startCf.Position + Vector3.new(startCf.LookVector.X, 0, startCf.LookVector.Z))
	-- le panneau regarde vers l'arrière de la ligne (les voitures arrivent de là)
	local home = CFrame.new(flat.Position.X, 12.4, flat.Position.Z) * (flat - flat.Position) * CFrame.new(0, 0, 1.75) * CFrame.Angles(0, math.pi, 0)
	local ROT = CFrame.Angles(0, math.pi / 2, 0) -- cylindre dont l'axe regarde vers l'avant (-Z)
	part(model, Vector3.new(16.6, 3.8, 0.5), home, DARK)
	part(model, Vector3.new(16.9, 0.3, 0.6), home * CFrame.new(0, 2.0, 0), C(255, 200, 40), Enum.Material.Metal)
	part(model, Vector3.new(16.9, 0.3, 0.6), home * CFrame.new(0, -2.0, 0), C(255, 200, 40), Enum.Material.Metal)
	for _, x in { -8.6, 8.6 } do
		part(model, Vector3.new(0.4, 4.2, 0.6), home * CFrame.new(x, 0, 0), C(255, 200, 40), Enum.Material.Metal)
	end
	for _, x in { -5, 5 } do -- attaches vers la poutre
		part(model, Vector3.new(0.25, 2.4, 0.25), home * CFrame.new(x, 3.1, 0), C(60, 64, 76), Enum.Material.Metal)
	end
	local columns = {}
	for k = 1, 5 do
		local x = -6 + (k - 1) * 3
		part(model, Vector3.new(2.4, 3.3, 0.8), home * CFrame.new(x, 0, -0.5), C(30, 30, 36))
		local lamps = {}
		for _, y in { 0.75, -0.75 } do
			part(model, Vector3.new(1.6, 0.12, 0.6), home * CFrame.new(x, y + 0.72, -1.15), C(16, 16, 20)) -- visière
			local disc = part(model, Vector3.new(0.2, 1.25, 1.25), home * CFrame.new(x, y, -0.95) * ROT, OFF, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			local halo = part(model, Vector3.new(0.1, 1.3, 1.3), home * CFrame.new(x, y, -1.0) * ROT, RED, Enum.Material.Neon, Enum.PartType.Cylinder)
			halo.Transparency = 1
			local lamp: Lamp = { disc = disc, halo = halo, light = nil }
			if y > 0 then
				local light = Instance.new("PointLight")
				light.Range = 14
				light.Brightness = 0
				light.Color = RED
				light.Parent = disc
				lamp.light = light
			end
			table.insert(lamps, lamp)
		end
		columns[k] = lamps
	end
	model:PivotTo(home * CFrame.new(0, 4, 0))
	model.Parent = parent

	-- Barre de feux à l'écran (haut, centre) et décompte
	local hud = Ui.new("Frame", { Name = "StartLightsHud", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 164), Size = UDim2.fromOffset(330, 74), BackgroundColor3 = DARK, BackgroundTransparency = 0.1, Visible = false, ZIndex = 50, Parent = gui }, { Ui.corner(18), Ui.stroke(C(255, 200, 40), 3) }) :: Frame
	local dots = {}
	for k = 1, 5 do
		local dot = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 37 + (k - 1) * 64, 0.5, 0), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = OFF, ZIndex = 51, Parent = hud }, { Ui.corner(999) }) :: Frame
		local stroke = Ui.stroke(C(0, 0, 0), 3)
		stroke.Parent = dot
		dots[k] = dot
	end
	local count = Ui.heavy({ Name = "StartCount", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 246), Size = UDim2.fromOffset(500, 90), Text = "", Visible = false, ZIndex = 52, Parent = gui }, 4)
	local flash = Ui.new("Frame", { Name = "StartFlash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = GREEN, BackgroundTransparency = 1, ZIndex = 49, Parent = gui }) :: Frame
	Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.18, 0.85), NumberSequenceKeypoint.new(0.82, 0.85), NumberSequenceKeypoint.new(1, 0) }), Parent = flash })

	return { model = model, home = home, columns = columns, shown = 0, green = false, appeared = false, hud = hud, dots = dots, count = count, flash = flash, done = false }
end

local function setLamp(lamp: Lamp, color: Color3, on: boolean)
	lamp.disc.Color = if on then color else OFF
	lamp.disc.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
	lamp.halo.Color = color
	if on then
		lamp.halo.Size = Vector3.new(0.1, 1.3, 1.3)
		lamp.halo.Transparency = 0.15
		TweenService:Create(lamp.halo, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, 2.3, 2.3), Transparency = 0.6 }):Play()
	else
		lamp.halo.Transparency = 1
	end
	if lamp.light then
		lamp.light.Color = color
		TweenService:Create(lamp.light, TweenInfo.new(0.12), { Brightness = if on then 3 else 0 }):Play()
	end
end

local function pop(label: TextLabel, text: string, color: Color3, size: number)
	label.Text = text
	label.TextColor3 = color
	label.Visible = true
	label.Size = UDim2.fromOffset(500, size * 1.6)
	label.TextTransparency = 0
	TweenService:Create(label, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(500, size) }):Play()
end

local function easeOutBack(x: number): number
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

-- À appeler à chaque image. race : lightsAt, appear, lightStep, lightCount, greenAt (heure du serveur).
-- Renvoie true au moment exact du passage au vert (une seule fois).
function StartLights.update(l: Lights, race: any, now: number): boolean
	if l.done then
		return false
	end
	if not l.appeared and now > race.greenAt + 0.5 then
		-- arrivé après le départ : pas de feux ni de sons en retard
		l.model:PivotTo(l.home)
		l.done = true
		return false
	end
	local t = now - race.lightsAt
	local appear = race.appear
	-- 1) apparition
	if t < appear + 0.05 then
		local k = math.clamp(t / appear, 0, 1)
		l.model:PivotTo(l.home * CFrame.new(0, (1 - easeOutBack(k)) * 4, 0))
		if not l.appeared and t >= 0 then
			l.appeared = true
			play("whoosh", 0.8)
			l.hud.Visible = true
			l.hud.Position = UDim2.new(0.5, 0, 0, 40)
			TweenService:Create(l.hud, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 164) }):Play()
			-- test des lampes : un clignotement
			task.delay(appear * 0.55, function()
				for _, col in l.columns do
					for _, lamp in col do
						setLamp(lamp, C(255, 120, 120), true)
					end
				end
				task.wait(0.12)
				for _, col in l.columns do
					for _, lamp in col do
						setLamp(lamp, OFF, false)
					end
				end
			end)
		end
	elseif l.model:GetPivot() ~= l.home and not l.green then
		l.model:PivotTo(l.home)
	end
	-- 2) rouges
	local n = if t >= appear then math.clamp(math.floor((t - appear) / race.lightStep) + 1, 0, race.lightCount) else 0
	if now < race.greenAt and n > l.shown then
		for k = l.shown + 1, n do
			for _, lamp in l.columns[k] do
				setLamp(lamp, RED, true)
			end
			local dot = l.dots[k]
			dot.BackgroundColor3 = RED
			dot.Size = UDim2.fromOffset(60, 60)
			TweenService:Create(dot, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(46, 46) }):Play()
		end
		l.shown = n
		play("beep", 0.95)
		pop(l.count, tostring(race.lightCount - n + 1), RED, 90)
	end
	-- 3) attente : « PRÊTS… » qui pulse
	if now < race.greenAt and l.shown >= race.lightCount and t - appear > (race.lightCount - 1) * race.lightStep + 0.45 then
		if l.count.Text ~= "PRÊTS…" then
			pop(l.count, "PRÊTS…", C(255, 220, 120), 64)
		end
		l.count.TextTransparency = 0.25 + math.sin(now * 9) * 0.25
	end
	-- 4) vert
	if now >= race.greenAt and not l.green then
		l.green = true
		l.model:PivotTo(l.home)
		for _, col in l.columns do
			for _, lamp in col do
				setLamp(lamp, GREEN, true)
			end
		end
		for _, dot in l.dots do
			dot.BackgroundColor3 = GREEN
			dot.Size = UDim2.fromOffset(62, 62)
			TweenService:Create(dot, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(46, 46) }):Play()
		end
		local stroke = l.hud:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = GREEN
		end
		l.count.TextTransparency = 0
		pop(l.count, "GO !", GREEN, 110)
		l.flash.BackgroundTransparency = 0.2
		TweenService:Create(l.flash, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		play("go", 1.5)
		play("roar", 1)
		-- tout s'éteint doucement après le départ
		task.delay(2.2, function()
			TweenService:Create(l.count, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
			TweenService:Create(l.hud, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, -90) }):Play()
		end)
		task.delay(4, function()
			for _, col in l.columns do
				for _, lamp in col do
					setLamp(lamp, OFF, false)
				end
			end
			l.hud.Visible = false
			l.count.Visible = false
			l.done = true
		end)
		return true
	end
	return false
end

function StartLights.destroy(l: Lights)
	l.done = true
	l.model:Destroy()
	l.hud:Destroy()
	l.count:Destroy()
	l.flash:Destroy()
end

return StartLights
