# Petit Restaurant – jeu de cuisine en 3D (Godot 4.7)

## Lancer le jeu
1. Ouvre `Godot_v4.7.2-stable_win64.exe`.
2. Dans le gestionnaire de projets : **Importer** → choisis le fichier `jeu-cuisine/project.godot`.
3. Appuie sur **F5** (ou le bouton ▶ en haut à droite).

## Commandes
| Touche | Action |
|---|---|
| Z Q S D (ou W A S D, ou flèches) | se déplacer |
| Souris | regarder autour |
| Maj | courir |
| Espace | sauter |
| Échap | libérer la souris |
| Clic | reprendre la souris |

## Organisation des fichiers
- `scenes/main.tscn` : la cuisine (sol, murs, frigo, plans de travail, cuisinière, comptoir de service) et le joueur.
- `scripts/player.gd` : le code du personnage (déplacement, souris, saut).
