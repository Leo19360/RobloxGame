--!strict
-- Nombres lisibles pour l'argent et la Force : chiffres groupés sous le million, puis abrégés comme
-- dans les jeux du genre (1,5 M, 230 B, 4,2 T…).

local Format = {}

local SUFFIX = { { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" } }

local function group(n: number): string
	local s = string.format("%.0f", math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (s:gsub("^ ", ""))
end

function Format.number(n: number): string
	local a = math.abs(n)
	for _, s in SUFFIX do
		if a >= s[1] then
			local v = n / s[1]
			local txt = if math.abs(v) >= 100 then string.format("%.0f", v) else string.format("%.1f", v)
			txt = txt:gsub("%.0$", ""):gsub("%.", ",")
			return txt .. " " .. s[2]
		end
	end
	return (if n < 0 then "-" else "") .. group(a)
end

function Format.money(n: number): string
	return Format.number(n) .. " $"
end

-- string.upper ne touche pas aux lettres accentuées (UTF-8) : « Légendaire » doit donner « LÉGENDAIRE »
local ACCENTS = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë", ["à"] = "À", ["â"] = "Â", ["ç"] = "Ç", ["î"] = "Î", ["ï"] = "Ï", ["ô"] = "Ô", ["û"] = "Û", ["ù"] = "Ù" }
function Format.upper(text: string): string
	local out = string.upper(text)
	for lo, up in ACCENTS do
		out = string.gsub(out, lo, up)
	end
	return out
end

return Format
