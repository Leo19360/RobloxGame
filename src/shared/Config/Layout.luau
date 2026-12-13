--!strict
-- Géométrie de la carte, partagée : le serveur construit avec, le client vise avec
-- (utile car avec le streaming, les pièces lointaines ne sont pas toujours chargées côté client).

local Layout = {
	ZONE_SPACING = 240,
	ZONE_WIDTH = 200,
	DECK_FRONT_Z = -150, -- bord du quai côté terrain
	DECK_BACK_Z = -118,
	DECK_HEIGHT = 3,
	FIELD_END_Z = -490,
	PAD_RADIUS = 7,
	PAD_OFFSETS = { -66, -22, 22, 66 },
	PAD_TOLERANCE = 2.5,
}

-- Terrains personnels, au sud du hub. L'avant du terrain (station de Force) fait face au hub.
Layout.PLOT_COUNT = 8
Layout.PLOT_SIZE = 140
Layout.PLOT_SPACING = 160
Layout.PLOT_Z = 210

function Layout.plotCenter(index: number): Vector3
	return Vector3.new((index - (Layout.PLOT_COUNT + 1) / 2) * Layout.PLOT_SPACING, 0, Layout.PLOT_Z)
end

-- Station de tir à la corde, juste devant le terrain.
function Layout.stationPosition(index: number): Vector3
	return Layout.plotCenter(index) + Vector3.new(0, 0, -Layout.PLOT_SIZE / 2 - 16)
end

function Layout.zoneCenterX(zoneIndex: number): number
	return (zoneIndex - 3) * Layout.ZONE_SPACING
end

function Layout.padPosition(zoneIndex: number, padIndex: number): Vector3
	return Vector3.new(Layout.zoneCenterX(zoneIndex) + Layout.PAD_OFFSETS[padIndex], Layout.DECK_HEIGHT, Layout.DECK_FRONT_Z + 12)
end

-- Zone et position du pad sous une position donnée, ou nil.
function Layout.findPad(position: Vector3, zoneCount: number): (number?, Vector3?)
	for z = 1, zoneCount do
		for p = 1, #Layout.PAD_OFFSETS do
			local pad = Layout.padPosition(z, p)
			local flat = Vector3.new(position.X - pad.X, 0, position.Z - pad.Z)
			if flat.Magnitude <= Layout.PAD_RADIUS + Layout.PAD_TOLERANCE and math.abs(position.Y - pad.Y) < 8 then
				return z, pad
			end
		end
	end
	return nil, nil
end

-- Point d'impact réel du crochet (mêmes règles côté client pour l'affichage et côté serveur).
function Layout.landing(zoneIndex: number, padPos: Vector3, target: Vector3, range: number, minDistance: number): Vector3
	local flat = Vector3.new(target.X - padPos.X, 0, target.Z - padPos.Z)
	if flat.Magnitude < 1 or flat.Unit.Z > -0.2 then
		flat = Vector3.new(0, 0, -1) * math.max(flat.Magnitude, minDistance)
	end
	local distance = math.clamp(flat.Magnitude, minDistance, range)
	local landing = padPos + flat.Unit * distance
	local cx = Layout.zoneCenterX(zoneIndex)
	local halfW = Layout.ZONE_WIDTH / 2 - 2
	return Vector3.new(math.clamp(landing.X, cx - halfW, cx + halfW), 0.5, math.min(landing.Z, Layout.DECK_FRONT_Z - 2))
end

-- Zone dans laquelle se trouve une position (porte et quai compris), ou nil.
function Layout.zoneAt(position: Vector3, zoneCount: number): number?
	if position.Z > Layout.DECK_BACK_Z + 20 or position.Z < Layout.FIELD_END_Z then
		return nil
	end
	for z = 1, zoneCount do
		if math.abs(position.X - Layout.zoneCenterX(z)) <= Layout.ZONE_WIDTH / 2 then
			return z
		end
	end
	return nil
end

return Layout
