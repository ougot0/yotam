# Petit Restaurant – jeu de cuisine en 3D (Godot 4.7)

## Lancer le jeu
1. Ouvre `Godot_v4.7.2-stable_win64.exe`.
2. Clique **Importer** → choisis le fichier `jeu-cuisine/project.godot` → **Importer et éditer**.
   (La première fois, Godot importe les modèles 3D : patiente une minute.)
3. Appuie sur **F5** (ou le bouton ▶ en haut à droite).

## Comment jouer
Des clients entrent, s'assoient et commandent (leur commande flotte au-dessus de leur tête).
Prépare le plat dans une **assiette** et apporte-la-leur avant la fin du chrono.

| Plat | Dans l'assiette | Prix |
|---|---|---|
| Burger | pain + steak cuit | 8 € |
| Burger aux oignons | pain + steak cuit + oignon coupé | 12 € |
| Croissant | croissant | 4 € |
| Gâteau | gâteau | 7 € |

- **Steak** : prends-le au frigo (VIANDE), pose-le sur une cuisinière. Après 6 s il est cuit… mais il brûle après 14 s !
- **Oignon** : pose-le sur la planche (DÉCOUPE) et appuie 4 fois sur E pour le couper.
- **Assiette** : pose-la sur un plan de travail, puis ajoute les ingrédients dessus (ou vise un ingrédient en tenant l'assiette).
- Plus tu sers vite, plus le pourboire est gros. Une erreur ? La **poubelle** vide l'assiette.

| Touche | Action |
|---|---|
| Z Q S D (ou flèches) | se déplacer |
| Souris | regarder |
| E ou clic gauche | prendre / poser / couper / servir |
| Maj | courir |
| Espace | sauter |
| Échap / clic | libérer / reprendre la souris |

## Le modifier toi-même
**Déplacer ou changer le décor**
- Ouvre `scenes/main.tscn` (double-clic dans le panneau *Système de fichiers* en bas à gauche).
- Clique sur un objet dans la vue 3D (ou dans la liste *Scène* à gauche), puis :
  **W** = déplacer, **E** = tourner, **R** = agrandir. Ctrl+Z pour annuler, Ctrl+S pour enregistrer.
- Pour ajouter un modèle : glisse un fichier `.gltf` du dossier `assets/models/` dans la vue 3D.

**Régler le jeu** (sélectionne le nœud, puis regarde l'*Inspecteur* à droite)
- Nœud `Main` : `Duree Service` (durée en secondes), `Clients Max`.
- Nœud `Joueur` : vitesse de marche, de course, sensibilité de la souris.
- Un poste (ex. `Cuisine/Pain`) : `Produit` (ce qu'il donne) et `Nom`.

**Changer les recettes et les prix** : ouvre `scripts/jeu.gd`, tout en haut il y a `RECETTES`.
**Changer le temps de cuisson** : `scripts/station.gd`, lignes `TEMPS_CUISSON` et `TEMPS_BRULE`.

Astuce : tu peux me demander « ajoute une frite », « change la couleur des murs »… et je le fais.

## Organisation des fichiers
- `scenes/main.tscn` : le restaurant complet (cuisine, salle, joueur).
- `scripts/jeu.gd` : clients, commandes, argent, chrono, interface.
- `scripts/player.gd` : le joueur (déplacement, prendre/poser).
- `scripts/station.gd` : les postes (frigo, planche, cuisinière, assiettes, poubelle…).
- `scripts/client.gd` : les clients.
- `scripts/item.gd` : les ingrédients et l'assiette.
- `outils/construire_restaurant.gd` : l'outil qui a généré `main.tscn` (inutile de le lancer).
- `assets/` : modèles 3D et textures de [Poly Haven](https://polyhaven.com) (licence CC0, libres et gratuits).
