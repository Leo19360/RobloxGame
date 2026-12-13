# Hook RNG

Lance ton crochet. Attrape une voiture. Découvre ta chance.

Jeu Roblox (Simulator / RNG) synchronisé avec [Rojo](https://rojo.space) 7.7.1 : lance `rojo serve` dans ce dossier puis **Connect** dans le plugin Rojo de Studio.

## Où va chaque script

| Dossier | Dans Studio | Rôle |
|---|---|---|
| `src/shared/` | `ReplicatedStorage.Shared` | Code partagé client et serveur |
| `src/shared/Config/` | `ReplicatedStorage.Shared.Config` | Réglages : raretés, voitures, casses, améliorations, Force, circuit, événements, récompenses du jour, géométrie de la carte |
| `src/shared/Rng.luau` | ModuleScript | Probabilités, Chance normalisée à 100 %, tirage voiture et valeur |
| `src/shared/CarBuilder.luau` | ModuleScript | Voitures en formes simples (placeholders à remplacer) |
| `src/shared/Remotes.luau` | ModuleScript | Crée / récupère les RemoteEvents dans `ReplicatedStorage.Remotes` |
| `src/server/init.server.luau` | Script `ServerScriptService.Server` | Démarrage serveur, joueurs, envoi du profil |
| `src/server/Services/` | ModuleScripts sous le Script | `PlayerData` (DataStore), `MapBuilder` (carte), `HookService` (crochet + RNG serveur), `Economy`, `PlotService` (terrains), `TrainingService` (tir à la corde), `CircuitService` (circuit + garage), `HubService` (panneaux, récompense du jour, événements, classement, voyages) |
| `src/client/init.client.luau` | LocalScript `StarterPlayerScripts.Client` | Charge les contrôleurs |
| `src/client/Controllers/` | ModuleScripts sous le LocalScript | Interface, visée, révélation, boutique, garage, index, tir à la corde, circuits, voyages |

La carte (hub, 5 casses, 8 terrains) est générée au lancement par `MapBuilder` et `PlotService` : rien à placer à la main.

## Réglages à faire dans Studio / Creator Hub

1. **Paramètres d'expérience > Sécurité > Enable Studio Access to API Services** : sinon pas de sauvegarde dans Studio.
2. **Nombre max de joueurs : 8** (il y a 8 terrains).
3. Classement Amis / Monde de la liste des joueurs : enregistrer l'OrderedDataStore `BestCatch_v1` dans le Creator Hub.

## Tests rapides

1. **Crochet** : Voyager > Vieille casse, monte sur un cercle lumineux, vise un tas « Poids 1 » et clique (tactile : touche le tas puis LANCER). La voiture revient masquée, puis la révélation propose GARDER / VENDRE.
2. **Améliorations** : bouton Treuil, achète Puissance et Câble, la portée affichée augmente.
3. **Force** : devant ton terrain, « S'entraîner ». Clique / Espace quand le curseur est dans la zone verte. Cliquer en rafale fait perdre.
4. **Casses** : à 100 Force la porte de la Casse industrielle s'ouvre ; avant, le serveur refuse le lancer.
5. **Garage / circuit** : garde quelques voitures, elles roulent sur ton circuit ; « Faire rouler » choisit lesquelles. Les 3 meilleures vont sur les podiums.
6. **Hub** : panneaux classement, événements, probabilités, coffre de récompense du jour.

Dans Studio seulement, `ServerScriptService.Server.DebugGrant` (BindableFunction) donne argent, Force et voitures pour tester.
