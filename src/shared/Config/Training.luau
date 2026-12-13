--!strict
-- Réglages du tir à la corde (Force). Partagé : le serveur valide, le client affiche.
-- Niveau d'entraînement n atteint à 10 * (n - 1)^2 Force : 1 -> 0, 2 -> 10, 4 -> 90, 6 -> 250, 9 -> 640, 13 -> 1440.

local Training = {}

Training.SESSION_TIME = 20 -- secondes max par séance
Training.COOLDOWN = 5 -- secondes entre deux séances
Training.MIN_PRESS_INTERVAL = 0.18 -- tirages plus rapprochés ignorés (anti auto-clic)
Training.SPAM_FRACTION = 0.35 -- deux tractions espacées de moins de 35 % d'un aller-retour = erreur
Training.STATION_RANGE = 14 -- distance max à la station

function Training.level(force: number): number
	return math.floor(math.sqrt(math.max(force, 0) / 10)) + 1
end

function Training.forceForLevel(level: number): number
	return 10 * (level - 1) ^ 2
end

export type Difficulty = {
	period: number, -- durée d'un aller-retour du curseur (s)
	zoneWidth: number, -- largeur de la zone verte (0..1)
	pull: number, -- progression par bonne traction
	penalty: number, -- recul sur une erreur
	drift: number, -- l'adversaire tire en continu (par seconde)
}

function Training.difficulty(level: number): Difficulty
	local l = math.max(level - 1, 0)
	return {
		period = math.max(0.75, 1.6 - l * 0.06),
		zoneWidth = math.max(0.12, 0.3 - l * 0.012),
		pull = math.max(0.11, 0.2 - l * 0.006),
		penalty = 0.12 + l * 0.004,
		drift = math.min(0.09, 0.025 + l * 0.005),
	}
end

-- Position du curseur (0..1) à un instant donné depuis le début de la séance.
function Training.cursor(elapsed: number, period: number): number
	local phase = (elapsed / period) % 1
	return if phase < 0.5 then phase * 2 else 2 - phase * 2
end

-- Force gagnée en fin de séance. progress : -1..1 (1 = victoire). accuracy : 0..1.
function Training.reward(level: number, won: boolean, progress: number, accuracy: number): number
	local base = 10 + 4 * level
	if won then
		return math.floor(base * (0.85 + 0.35 * accuracy) + 0.5)
	end
	local reached = math.clamp((progress + 1) / 2, 0, 1)
	return math.floor(base * 0.35 * reached + 0.5)
end

return Training
