--!strict
-- Sons du jeu. Tous viennent du catalogue sous licence de Roblox (Roblox, Pro Sound Effects, APM) :
-- liste et noms dans assets/LICENSES.md. Volumes réglés d'après le niveau mesuré de chaque fichier
-- (clic discret < récompense < rareté qui monte < impact). Un son manquant ne bloque jamais le jeu.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

-- from / to : partie du fichier à jouer (secondes) ; also : second son joué en même temps
type Cue = { id: number, volume: number, pitch: number?, from: number?, to: number?, also: string? }

local CUES: { [string]: Cue } = {
	-- Menus
	click = { id = 15675059323, volume = 0.3 },
	buy = { id = 10066947742, volume = 2.5 },
	fail = { id = 15675062723, volume = 0.27 },
	pop = { id = 15675055424, volume = 0.35, to = 0.5 },
	-- Atelier
	wrench = { id = 9118046636, volume = 1.4 },
	spray = { id = 9119523840, volume = 1.3 },
	-- Lancer
	truck = { id = 9112736109, volume = 0.3, from = 12 },
	brake = { id = 9125348863, volume = 0.12, from = 0.5, to = 2.3 },
	grab = { id = 9113763639, volume = 0.15 },
	spin = { id = 15675012262, volume = 0.45 },
	throw = { id = 9120728815, volume = 0.75 },
	wind = { id = 9116385460, volume = 0.35 },
	impact = { id = 9120368953, volume = 0.75 },
	-- Décrochage & Boost : la même cloche, plus aiguë selon la qualité
	release = { id = 9117952181, volume = 0.4, from = 0.4 },
	boost_miss = { id = 15675075163, volume = 1.4 },
	boost_good = { id = 16480570609, volume = 0.4 },
	boost_excellent = { id = 16480570609, volume = 0.45, pitch = 1.26 },
	boost_perfect = { id = 16480570609, volume = 0.5, pitch = 1.5 },
	boost_perfect_ping = { id = 9116422213, volume = 0.8 },
	boost_whoosh = { id = 9120010568, volume = 0.9 },
	-- Entraînement, œufs, course
	pull = { id = 9118720383, volume = 0.2, from = 0.5, to = 1.3 },
	egg_shake = { id = 9113959071, volume = 1.6, from = 0.15 },
	egg_open = { id = 9113959343, volume = 1, from = 0.15 },
	crowd = { id = 9120974911, volume = 0.75 },
	-- Roulette de capture : le bruit de chaque voiture qui passe dit sa rareté
	pass_Common = { id = 15675059323, volume = 0.3 },
	pass_Uncommon = { id = 15675055424, volume = 0.4, to = 0.5 },
	pass_Rare = { id = 16480570609, volume = 0.35 },
	pass_Epic = { id = 16480580213, volume = 0.4 },
	pass_Legendary = { id = 9116223893, volume = 0.6 },
	pass_Mythic = { id = 9116421639, volume = 0.8 },
	pass_Secret = { id = 9119879867, volume = 2.2 },
	pass_Divine = { id = 9114058995, volume = 2.5 },
	-- Raretés : plus c'est rare, plus c'est long et fort (mêmes sons que la capture, CaptureReel)
	reveal_build = { id = 9126073001, volume = 0.4 },
	reveal_Common = { id = 16480570609, volume = 0.35 },
	reveal_Uncommon = { id = 15675043410, volume = 0.45 },
	reveal_Rare = { id = 9114302300, volume = 1 },
	reveal_Epic = { id = 1839901345, volume = 1 },
	reveal_Legendary = { id = 1845411858, volume = 0.85 },
	reveal_Mythic = { id = 85130118995016, volume = 0.85 },
	reveal_Secret = { id = 9043338036, volume = 0.6, also = "thunder" },
	reveal_Divine = { id = 85130118995016, volume = 0.95, also = "angels" },
	thunder = { id = 9120016037, volume = 0.9 },
	angels = { id = 1846115906, volume = 8 }, -- fichier très faible : crête à -27 dB
}

local FADE = TweenInfo.new(0.25)

local Sfx = {}

-- Créés dès le chargement : le premier clic ne doit pas attendre le téléchargement de son fichier
local sounds: { [string]: Sound } = {}
for name, cue in CUES do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. string.format("%d", cue.id)
	sound.Volume = cue.volume
	if cue.from or cue.to then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(cue.from or 0, cue.to or 60000)
	end
	sound.Parent = SoundService
	sounds[name] = sound
end

function Sfx.play(name: string, pitch: number?)
	local cue = CUES[name]
	if not cue then
		return
	end
	local sound = sounds[name]
	sound.PlaybackSpeed = pitch or cue.pitch or 1
	sound:Play()
	if cue.also then
		Sfx.play(cue.also)
	end
end

-- Son qui dure (vent, moteur) : peut être appelé à chaque image, seul un changement agit.
local running: { [string]: boolean } = {}
function Sfx.sustain(name: string, on: boolean)
	if (running[name] == true) == on then
		return
	end
	running[name] = on
	local sound = sounds[name]
	if on then
		sound.Volume = 0
		sound:Play()
	end
	local tween = TweenService:Create(sound, FADE, { Volume = if on then CUES[name].volume else 0 })
	tween.Completed:Once(function()
		if not running[name] then
			sound:Stop()
		end
	end)
	tween:Play()
end

return Sfx
