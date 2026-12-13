--!strict
-- Événements du serveur, lancés à tour de rôle. L'état est publié en attributs de Workspace :
-- EventId, EventEnds (os.time), NextEventAt (os.time).

export type Event = { id: string, name: string, description: string, luck: number, money: number }

local list: { Event } = {
	{ id = "lucky_hour", name = "Heure de chance", description = "Chance x1,3 pour tout le monde", luck = 1.3, money = 1 },
	{ id = "gold_rush", name = "Ruée vers l'or", description = "Argent gagné x1,5", luck = 1, money = 1.5 },
	{ id = "stars", name = "Pluie d'étoiles", description = "La Comète Festive (Légendaire) peut apparaître !", luck = 1.1, money = 1 },
}

local byId: { [string]: Event } = {}
for _, e in list do
	byId[e.id] = e
end

local Events = {
	list = list,
	byId = byId,
	DURATION = 5 * 60,
	INTERVAL = 15 * 60, -- temps entre deux événements
}

-- Événement en cours (lu depuis Workspace), ou nil.
function Events.current(): Event?
	local id = workspace:GetAttribute("EventId")
	local ends = workspace:GetAttribute("EventEnds")
	if type(id) == "string" and type(ends) == "number" and ends > workspace:GetServerTimeNow() then
		return byId[id]
	end
	return nil
end

return Events
