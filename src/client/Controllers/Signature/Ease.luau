--!strict
-- Courbes d'animation des scènes signature : anticipation, dépassement, rebond, élastique.
-- Toutes prennent k de 0 à 1 et rendent 0 → 1 (les courbes « back » et « elastic » dépassent).
local Ease = {}

function Ease.linear(k: number): number
	return k
end
function Ease.inQuad(k: number): number
	return k * k
end
function Ease.outQuad(k: number): number
	return 1 - (1 - k) * (1 - k)
end
function Ease.inCubic(k: number): number
	return k * k * k
end
function Ease.outCubic(k: number): number
	return 1 - (1 - k) ^ 3
end
function Ease.inOutCubic(k: number): number
	return if k < 0.5 then 4 * k * k * k else 1 - (-2 * k + 2) ^ 3 / 2
end
function Ease.outQuint(k: number): number
	return 1 - (1 - k) ^ 5
end
function Ease.inQuint(k: number): number
	return k ^ 5
end
function Ease.inOutSine(k: number): number
	return -(math.cos(math.pi * k) - 1) / 2
end
function Ease.outExpo(k: number): number
	return if k >= 1 then 1 else 1 - 2 ^ (-10 * k)
end
function Ease.inExpo(k: number): number
	return if k <= 0 then 0 else 2 ^ (10 * k - 10)
end
-- part en arrière avant de s'élancer (anticipation)
function Ease.inBack(k: number): number
	local c = 1.70158
	return (c + 1) * k * k * k - c * k * k
end
-- dépasse la cible puis revient (suivi du mouvement)
function Ease.outBack(k: number): number
	local c = 1.70158
	return 1 + (c + 1) * (k - 1) ^ 3 + c * (k - 1) ^ 2
end
function Ease.inOutBack(k: number): number
	local c = 1.70158 * 1.525
	return if k < 0.5 then ((2 * k) ^ 2 * ((c + 1) * 2 * k - c)) / 2 else ((2 * k - 2) ^ 2 * ((c + 1) * (k * 2 - 2) + c) + 2) / 2
end
function Ease.outElastic(k: number): number
	if k <= 0 then
		return 0
	elseif k >= 1 then
		return 1
	end
	return 2 ^ (-10 * k) * math.sin((k * 10 - 0.75) * (2 * math.pi) / 3) + 1
end
function Ease.outBounce(k: number): number
	local n, d = 7.5625, 2.75
	if k < 1 / d then
		return n * k * k
	elseif k < 2 / d then
		k -= 1.5 / d
		return n * k * k + 0.75
	elseif k < 2.5 / d then
		k -= 2.25 / d
		return n * k * k + 0.9375
	end
	k -= 2.625 / d
	return n * k * k + 0.984375
end

-- Piste de valeurs : { { t, valeur, courbe d'arrivée? }, … } ; rend la valeur à l'instant t.
function Ease.track(keys: { { any } }): (number) -> number
	return function(t: number): number
		if t <= keys[1][1] then
			return keys[1][2]
		end
		for i = 2, #keys do
			local b = keys[i]
			if t <= b[1] then
				local a = keys[i - 1]
				local k = (t - a[1]) / math.max(1e-5, b[1] - a[1])
				local f = b[3] or Ease.inOutCubic
				return a[2] + (b[2] - a[2]) * f(k)
			end
		end
		return keys[#keys][2]
	end
end

-- La même chose pour des Vector3.
function Ease.vtrack(keys: { { any } }): (number) -> Vector3
	return function(t: number): Vector3
		if t <= keys[1][1] then
			return keys[1][2]
		end
		for i = 2, #keys do
			local b = keys[i]
			if t <= b[1] then
				local a = keys[i - 1]
				local k = (t - a[1]) / math.max(1e-5, b[1] - a[1])
				local f = b[3] or Ease.inOutCubic
				return (a[2] :: Vector3):Lerp(b[2], f(k))
			end
		end
		return keys[#keys][2]
	end
end

return Ease
