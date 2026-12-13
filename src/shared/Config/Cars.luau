--!strict
-- Catalogue des voitures. Noms et formes inventés (pas de vraies marques).
-- shape : forme utilisée par CarBuilder. zone : première casse où la voiture apparaît.
-- range : part de la fourchette de valeur de la rareté (0 = min, 1 = max).
-- secret : caché dans l'index tant qu'il n'est pas trouvé, uniquement en casse futuriste.

export type Car = {
	id: string,
	name: string,
	rarity: string,
	shape: string,
	color: Color3,
	zone: number,
	range: { number },
	secret: boolean?,
	event: string?,
}

local C = Color3.fromRGB

local list: { Car } = {
	-- Commun
	{ id = "rusty_hatch", name = "Citadine Rouillée", rarity = "Common", shape = "compact", color = C(170, 95, 60), zone = 1, range = { 0, 0.5 } },
	{ id = "old_sedan", name = "Berline Fatiguée", rarity = "Common", shape = "sedan", color = C(150, 150, 135), zone = 1, range = { 0.2, 0.7 } },
	{ id = "farm_pickup", name = "Pick-up de Ferme", rarity = "Common", shape = "pickup", color = C(90, 120, 80), zone = 1, range = { 0.4, 1 } },
	{ id = "dusty_van", name = "Fourgon Poussiéreux", rarity = "Common", shape = "van", color = C(200, 190, 160), zone = 1, range = { 0.3, 0.8 } },
	{ id = "tiny_buggy", name = "Mini Buggy", rarity = "Common", shape = "compact", color = C(230, 200, 70), zone = 1, range = { 0.5, 1 } },
	-- Peu commun
	{ id = "city_taxi", name = "Taxi de Ville", rarity = "Uncommon", shape = "sedan", color = C(250, 210, 40), zone = 1, range = { 0, 0.6 } },
	{ id = "work_van", name = "Utilitaire de Chantier", rarity = "Uncommon", shape = "van", color = C(240, 240, 240), zone = 2, range = { 0.2, 0.8 } },
	{ id = "tow_truck", name = "Dépanneuse", rarity = "Uncommon", shape = "truck", color = C(230, 120, 30), zone = 2, range = { 0.5, 1 } },
	{ id = "family_wagon", name = "Break Familial", rarity = "Uncommon", shape = "sedan", color = C(90, 140, 200), zone = 1, range = { 0.2, 0.7 } },
	{ id = "rally_hatch", name = "Citadine Rallye", rarity = "Uncommon", shape = "compact", color = C(40, 160, 220), zone = 2, range = { 0.4, 1 } },
	-- Rare
	{ id = "police_cruiser", name = "Patrouilleuse", rarity = "Rare", shape = "sedan", color = C(30, 40, 80), zone = 2, range = { 0, 0.6 } },
	{ id = "monster_pickup", name = "Pick-up Géant", rarity = "Rare", shape = "pickup", color = C(200, 40, 40), zone = 2, range = { 0.3, 1 } },
	{ id = "vintage_coupe", name = "Coupé d'Époque", rarity = "Rare", shape = "muscle", color = C(130, 30, 40), zone = 3, range = { 0.4, 1 } },
	{ id = "fire_truck", name = "Camion de Pompiers", rarity = "Rare", shape = "truck", color = C(210, 30, 30), zone = 2, range = { 0.5, 1 } },
	{ id = "street_racer", name = "Bolide de Rue", rarity = "Rare", shape = "sport", color = C(60, 220, 120), zone = 3, range = { 0.2, 0.8 } },
	-- Épique
	{ id = "classic_muscle", name = "Muscle Car Classique", rarity = "Epic", shape = "muscle", color = C(250, 140, 0), zone = 3, range = { 0, 0.6 } },
	{ id = "luxury_limo", name = "Limousine de Prestige", rarity = "Epic", shape = "sedan", color = C(20, 20, 25), zone = 4, range = { 0.3, 1 } },
	{ id = "gt_coupe", name = "Coupé GT", rarity = "Epic", shape = "sport", color = C(200, 200, 210), zone = 3, range = { 0.2, 0.8 } },
	{ id = "rally_legend", name = "Bête de Rallye", rarity = "Epic", shape = "compact", color = C(20, 80, 200), zone = 4, range = { 0.4, 1 } },
	{ id = "golden_bus", name = "Bus Doré", rarity = "Epic", shape = "bus", color = C(230, 180, 60), zone = 3, range = { 0.6, 1 } },
	-- Légendaire
	{ id = "hyper_v12", name = "Hypercar V12", rarity = "Legendary", shape = "super", color = C(220, 20, 20), zone = 4, range = { 0, 0.6 } },
	{ id = "carbon_arrow", name = "Flèche Carbone", rarity = "Legendary", shape = "super", color = C(35, 35, 40), zone = 4, range = { 0.3, 1 } },
	{ id = "royal_classic", name = "Classique Royale", rarity = "Legendary", shape = "muscle", color = C(240, 220, 150), zone = 4, range = { 0.4, 1 } },
	{ id = "neon_racer", name = "Coureuse Néon", rarity = "Legendary", shape = "future", color = C(0, 230, 255), zone = 5, range = { 0.2, 0.9 } },
	-- Mythique
	{ id = "chrome_phantom", name = "Fantôme Chromé", rarity = "Mythic", shape = "super", color = C(230, 235, 245), zone = 4, range = { 0, 0.6 } },
	{ id = "plasma_glider", name = "Planeur Plasma", rarity = "Mythic", shape = "future", color = C(255, 40, 200), zone = 5, range = { 0.3, 1 } },
	{ id = "diamond_gt", name = "GT de Diamant", rarity = "Mythic", shape = "sport", color = C(150, 240, 255), zone = 5, range = { 0.5, 1 } },
	-- Événement « Pluie d'étoiles » uniquement
	{ id = "festive_comet", name = "Comète Festive", rarity = "Legendary", shape = "future", color = C(255, 230, 120), zone = 1, range = { 0.5, 1 }, event = "stars" },
	-- Secrets
	{ id = "quantum_core", name = "Noyau Quantique", rarity = "Mythic", shape = "future", color = C(120, 255, 60), zone = 5, range = { 0.8, 1 }, secret = true },
}

local byId: { [string]: Car } = {}
for i, car in list do
	byId[car.id] = car
end

return {
	list = list,
	byId = byId,
}
