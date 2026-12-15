--!strict
-- Sons du jeu. Ce sont des sons intégrés à Roblox (placeholders) : remplace les ids
-- par tes propres sons quand tu en as. Un son manquant ne bloque jamais le jeu.

local SoundService = game:GetService("SoundService")

type Cue = { id: string, volume: number, pitch: number }

local CUES: { [string]: Cue } = {
	throw = { id = "rbxasset://sounds/swoosh.wav", volume = 0.6, pitch = 1 },
	hook = { id = "rbxasset://sounds/metal.ogg", volume = 0.6, pitch = 1.2 },
	click = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.4, pitch = 1 },
	buy = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.5, pitch = 1.4 },
	reveal_build = { id = "rbxassetid://9126073001", volume = 0.12, pitch = 1 }, -- tintement (Pro Sound Effects)
	reveal_Common = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.5, pitch = 1 },
	reveal_Uncommon = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.55, pitch = 1.15 },
	reveal_Rare = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.6, pitch = 1.3 },
	reveal_Epic = { id = "rbxassetid://1839901345", volume = 0.6, pitch = 1 }, -- carillon (APM)
	reveal_Legendary = { id = "rbxassetid://1845411858", volume = 0.7, pitch = 1 }, -- jingle gros lot (APM)
	reveal_Mythic = { id = "rbxasset://sounds/victory.wav", volume = 1, pitch = 0.75 },
	reveal_Secret = { id = "rbxasset://sounds/victory.wav", volume = 1, pitch = 0.6 },
	reveal_Divine = { id = "rbxasset://sounds/victory.wav", volume = 1, pitch = 0.5 },
	pull = { id = "rbxasset://sounds/clickfast.wav", volume = 0.5, pitch = 1 },
	impact = { id = "rbxasset://sounds/collide.wav", volume = 0.9, pitch = 0.7 },
	fail = { id = "rbxasset://sounds/uuhhh.mp3", volume = 0.3, pitch = 1 },
	-- Décrochage & Boost (placeholders, remplacés à l'étape 4)
	release = { id = "rbxasset://sounds/metal.ogg", volume = 0.5, pitch = 1.6 },
	boost_good = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.55, pitch = 1.3 },
	boost_excellent = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.7, pitch = 1.7 },
	boost_perfect = { id = "rbxasset://sounds/victory.wav", volume = 0.7, pitch = 1.5 },
	boost_perfect_ping = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.8, pitch = 2.1 },
	boost_whoosh = { id = "rbxasset://sounds/swoosh.wav", volume = 0.7, pitch = 0.8 },
	boost_miss = { id = "rbxasset://sounds/clickfast.wav", volume = 0.4, pitch = 0.6 },
}

local Sfx = {}
local cache: { [string]: Sound } = {}

function Sfx.play(name: string, pitch: number?)
	local cue = CUES[name]
	if not cue then
		return
	end
	local sound = cache[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = cue.id
		sound.Volume = cue.volume
		sound.Parent = SoundService
		cache[name] = sound
	end
	sound.PlaybackSpeed = pitch or cue.pitch
	pcall(function()
		SoundService:PlayLocalSound(sound)
	end)
end

return Sfx
