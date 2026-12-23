# Direction artistique : Throw the Car

## Intention

Une grande île en blocs qui flotte au-dessus d'une mer de nuages, lisible d'un coup d'œil comme sur l'image de référence : la place et les circuits à l'arrière, la dépanneuse au début de la route, puis 8 biomes de plus en plus rares jusqu'au temple céleste.

## Style

- **Voxel / low poly** : falaises en colonnes de 10 studs, strates de couleur par biome, pointes de roche sous l'île. Pas de Terrain : tout est en blocs pour garder le look « jouet ».
- **Palette** : couleurs saturées et chaudes, une couleur signature par zone (bordures de route, ligne au sol, panneau).
- **Modèles** : un seul kit Blender (43 modèles, une texture palette) pour l'unité visuelle et la performance.
- **Repères** : une arche dorée par zone avec nom et chances, toujours visible depuis la zone de lancer.

## Plan de la map (studs, -Z = vers les zones)

| Lieu | Position | Contenu |
|---|---|---|
| Zone de lancer | z -112 à -74 | Plateforme jaune, dépanneuse héros, panneau d'affichage, panneau « Comment jouer », vitre de sécurité |
| La place | z -74 à 110 | Station-service, garage (l'hypercar tourne en devanture), immeubles et boutiques, dépôt de dépanneuses, rond à damier (spawn) |
| La colline | x -190 à -110 | Plateau à pins, escalier, atelier de Nadia (plateau tournant, peintures, roues, ailerons, moteurs), passage secret |
| Les circuits | z 110 à 600 | Avenue centrale, 6 bases dont le circuit et le décor changent avec le niveau (8 niveaux) |
| Zones 1 à 7 | z -112 à -978 | Route centrale, biomes des deux côtés |
| Zone 8 | île céleste z -994 à -1126 | Temple, colonnes, îlots aux anneaux dorés |
| Îlot oublié | (-262, 22, -34) | Coffre secret, palmier, cristaux |

## Les 8 biomes

1. **Canyon du désert** : mesas rouges en couches, cheminées de fée, cactus, dunes.
2. **Vallée de glace** : falaises de glace, lac gelé, sapins enneigés, bonhommes de neige.
3. **Terres du volcan** : deux volcans fumants, rivières de lave néon, lave figée.
4. **Forêt des champignons** : champignons géants violets, cristaux lumineux, palmiers, spores.
5. **Pays des bonbons** : cupcakes, maisons en pain d'épice, sucettes, falaises pastel.
6. **Ruines oubliées** : colonnade (colonnes tombées), arches, murs, arbres morts.
7. **Nuit étoilée** : pics bleu nuit aux constellations, cristaux dorés, étoiles flottantes.
8. **Temple céleste** : île de marbre et d'or, temple, rayons de lumière.

## Lumière

- Cycle jour/nuit de 16 min, synchronisé par l'heure du serveur (`Config/Ambience.luau`).
- La nuit, les lampadaires, vitrines et néons s'allument (tags `NightLight` / `NightGlow`).
- Étalonnage doux selon le lieu du joueur (place, colline, circuits, îlot) et bannière d'arrivée.
- Lave, cristaux et coffre ont une lumière permanente.

## Performance

- StreamingEnabled (rayon 1200), petits décors sans ombre, lumières de nuit éteintes le jour.
- Animations (nuages, étoiles) côté client et seulement à moins de 700 studs de la caméra.
