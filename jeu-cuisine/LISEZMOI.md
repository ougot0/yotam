# Petit Restaurant – la cuisine (Godot 4.7)

## Lancer
1. Ouvre Godot 4.7.2 → **Importer** → `jeu-cuisine/project.godot`.
   (Première ouverture : Godot importe les modèles, patiente 1-2 minutes.)
2. **F5** pour jouer.

## Touches
ZQSD (ou WASD / flèches) : bouger · Souris : regarder · **E** ou clic : utiliser · Maj : courir · Échap : libérer la souris.

## Jouer
Les commandes arrivent sur l'**écran au-dessus du passe** et en haut à droite.
1. **Frigo** (fond à droite) → steak cru → pose-le sur une **poêle** du piano. Il cuit en 8 s (fumée), il brûle si tu oublies !
2. **Oignon** (bacs à gauche) → pose-le sur une **planche** de l'îlot → appuie sur E : le couteau tranche une rondelle à chaque coup (5 coups).
3. Prends une **assiette** (îlot), puis clique sur chaque ingrédient (bacs, planche, poêle) pour l'ajouter : le burger se monte dans l'assiette.
4. Pose l'assiette sur le **passe** (devant la porte) pour l'envoyer en salle. Erreur ? **Poubelle** = vider l'assiette.

| Plat | Ingrédients | Prix |
|---|---|---|
| Burger | pain + steak cuit | 10 € |
| Cheeseburger | + cheddar | 12 € |
| Burger oignons | pain + steak cuit + oignon émincé | 13 € |
| Burger du Chef | pain, steak, cheddar, salade, tomate, oignon | 19 € |

## Modifier
- Tout se modifie dans l'éditeur : scène `scenes/cuisine.tscn`.
- Pour changer un modèle : sélectionne le nœud → champ **Fichier** (et Hauteur/Largeur) dans l'inspecteur.
- Durée du service, nombre de commandes : nœud racine **Cuisine**.
- Recettes : `scripts/cuisine.gd` (en haut). Temps de cuisson : `scripts/station.gd`.
- Régénérer toute la cuisine : `outils/construire_cuisine.gd` (écrase la scène).

Crédits des modèles : voir `CREDITS.md`.
