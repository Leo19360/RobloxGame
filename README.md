# Throw the Car (Hook RNG)

Lance ton crochet depuis la dépanneuse, attrape une voiture sur la route des 8 zones, garde-la ou relâche-la.

Jeu Roblox synchronisé avec [Rojo](https://rojo.space) 7.7.1 : lance `rojo serve` dans ce dossier puis **Connect** dans le plugin Rojo de Studio. Ouvre toujours la place `ThrowTheCar_voitures_lowpoly.rbxl` : elle contient les modèles 3D importés (`ServerStorage.CarMeshKit` pour les 36 voitures, `ServerStorage.ThrowCarKit` pour le décor).

Le `.rbxl` n'est pas versionné. Les deux kits le sont, en `assets/kits/CarMeshKit.rbxm` et `assets/kits/ThrowCarKit.rbxm` : pour reconstruire une place, clic droit sur `ServerStorage` > **Insérer depuis un fichier**.

## Où va chaque script

| Dossier | Dans Studio | Rôle |
|---|---|---|
| `src/shared/Config/` | `ReplicatedStorage.Shared.Config` | Réglages : tous les chiffres de l'économie (`EconomyConfig`), zones (`ZoneConfig`), voitures, raretés, pilotes, atelier (`TuningConfig`), boutique Robux (`RobuxConfig`), pass de combat (`BattlePassConfig`), personnages (`NpcConfig`), ambiance et cycle jour/nuit (`Ambience`), tailles du kit 3D (`KitMeta`, généré) |
| `src/shared/WorldLayout.luau` | ModuleScript | Géométrie de la map (île, zone de lancer, zones, bases, colline) partagée client/serveur |
| `src/server/Services/WorldBuilder.luau` | ModuleScript | Construit toute la map au démarrage (falaises en blocs, place, 8 biomes, 6 circuits, colline, îlot secret, ciel) |
| `src/server/Services/Env.luau` | ModuleScript | Briques de décor ; `Env.kit` pose un modèle du kit Blender |
| `src/server/Services/` (autres) | ModuleScripts | `HookService` (crochet, validé serveur), `ZoneService` (circulation), `BaseService` (bases), `CarService`, `PlayerDataService` (DataStore), `SecretService` (coffre secret), `NpcService` (personnages), `TuningService` (atelier), `RobuxService` (achats en Robux), `BattlePassService` (pass de combat), `PerksService` (tous les multiplicateurs d'un joueur) |
| `src/client/Controllers/` | ModuleScripts | Interface, caméra, crochet, circuits, `AmbienceController` (jour/nuit, étalonnage par lieu, bannières), `PropAnimator` (nuages, étoiles) |
| `blender/throwcar_kit.py` | — | Génère les 43 modèles 3D du décor (`assets/throwcar_kit.fbx`) |

## Modèles 3D (Blender → Studio)

1. Dans Blender (5.x), onglet Scripting : ouvrir `blender/throwcar_kit.py` et l'exécuter. Il écrit `assets/throwcar_kit.fbx`, la texture palette et `assets/throwcar_kit_meta.json`.
2. Dans Studio : **Fichier > Importer 3D** (Ctrl+M), choisir le FBX. Ranger toutes les MeshParts `Env_*` dans `ServerStorage.ThrowCarKit`, puis enregistrer la place.
3. Si des tailles ont changé, régénérer `src/shared/Config/KitMeta.luau` depuis le JSON (même format : centre et taille de chaque pièce).

Sans le kit, la map se construit quand même avec des blocs de même taille.

## Boutique Robux et pass de combat

- **Articles** : `src/shared/Config/RobuxConfig.luau`. Chaque passe ou produit a un `id`, le numéro donné par Roblox. Tant qu'il vaut 0, l'article affiche « BIENTÔT » dans le jeu publié ; dans Studio, l'achat est simulé et donné tout de suite.
- **Quantités** (argent, Force, bonus, chances des œufs) : `EconomyConfig` (`PERKS`, `ROBUX`, `GACHA`). Les prix affichés en jeu viennent toujours de Roblox.
- **Hasard payant** : les œufs, la chance ×2, le VIP et les lots d'argent sont cachés et refusés aux joueurs à qui Roblox l'interdit (`PolicyService`). Leurs chances sont affichées avant l'achat. Le questionnaire de contenu de l'expérience doit déclarer les objets aléatoires payants.
- **Pass de combat** : saisons de 30 jours comptées depuis le 23/12/2026. Pour une nouvelle saison, ajouter un bloc à `SEASONS` dans `BattlePassConfig` ; sinon la dernière recommence et ce que le joueur a déjà devient de la Force.
- **Lancer auto** : gratuit tant que son passe n'existe pas sur Roblox, réservé à ses acheteurs ensuite.

## Réglages Studio / Creator Hub

1. `default.project.json` règle déjà : éclairage **Future**, matériaux 2022, **StreamingEnabled** (rayon 1200).
2. **Nombre max de joueurs : 6** (il y a 6 circuits) dans les paramètres de l'expérience.
3. **Sécurité > Enable Studio Access to API Services** pour tester la sauvegarde dans Studio.

## Tests rapides

1. Apparition sur le rond à damier de la place ; la bannière « LA PLACE » s'affiche.
2. **ALLÉE** : zone de lancer jaune devant la dépanneuse, lance le crochet vers les arches dorées.
3. **MA BASE** : ton circuit (le panneau affiche ton nom).
4. **ATELIER** : sur la colline, parle à Nadia pour peindre une voiture, changer ses roues, son aileron ou son moteur.
5. Secret : monte sur la colline à gauche, passe par la clôture cassée et saute de pierre en pierre jusqu'à l'îlot. Le coffre donne 2 500 $ une seule fois.

Dans Studio seulement, `ServerScriptService.Server.DebugGrant` (BindableFunction) donne argent et voitures pour tester.
