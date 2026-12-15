--!strict
-- Niveau des effets visuels côté client.
--   full : tout (lumières dynamiques, ombres des projecteurs, profondeur de champ, particules denses)
--   low  : configurations modestes, choisi automatiquement quand le joueur règle la qualité graphique
--          de Roblox sous 4/10, ou à la main (FxSettings.setReduced, bouton du menu) : moins de
--          particules, pas d'ombres portées ni de profondeur de champ, pas de lumières secondaires.
-- Le choix manuel est gardé dans l'attribut « FxReduced » du joueur (session) et dans le profil
-- quand le serveur le renvoie (State.data.fxReduced).

local Players = game:GetService("Players")

local FxSettings = {}

local player = Players.LocalPlayer
local manual: boolean? = nil
local changed = Instance.new("BindableEvent")
FxSettings.changed = changed.Event

local function autoLow(): boolean
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or level == Enum.SavedQualitySetting.Automatic then
		return false
	end
	return (level :: Enum.SavedQualitySetting).Value < 4
end

-- Vrai si les effets doivent être allégés
function FxSettings.reduced(): boolean
	if manual ~= nil then
		return manual
	end
	if player:GetAttribute("FxReduced") ~= nil then
		return player:GetAttribute("FxReduced") == true
	end
	return autoLow()
end

-- Multiplicateur de quantité (particules, nombre d'objets) : 1 en complet, 0,4 en allégé
function FxSettings.density(): number
	return if FxSettings.reduced() then 0.4 else 1
end

function FxSettings.setReduced(on: boolean)
	manual = on
	player:SetAttribute("FxReduced", on)
	changed:Fire(on)
end

return FxSettings
