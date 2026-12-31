# APOCALIPS

(Ancien nom : Ruée Stellaire. Le dossier et l'identifiant Android `com.rueestellaire.jeu` le gardent, pour que les mises à jour marchent.)

Jeu de plateforme 2D fait avec **Godot 4.7**, pour PC et téléphone. An 2087 : le dernier soldat sur Terre
traverse une ville en ruine pour retrouver son unité. Une radio, un signal, et trente-six plaques d'identité
laissées sur la route...

## Jouer

```bash
~/Jeux/ruee-stellaire/jouer.sh            # jouer
~/Jeux/ruee-stellaire/jouer.sh --editor   # ouvrir dans l'éditeur Godot
```

| Action | Clavier / souris | Manette | Téléphone |
| --- | --- | --- | --- |
| Se déplacer | A / D ou flèches | stick ou croix | flèches à l'écran |
| Sauter (2 fois = double saut) | Espace, W ou haut | A | bouton vert |
| Tirer (maintenir) | J, X ou clic gauche | X | bouton rouge |
| Reculer en tirant | tir maintenu + direction opposée | X + stick arrière | bouton rouge + flèche opposée |
| Grenade | K, C ou clic droit | B | bouton grenade |
| Baïonnette (3 coups, renvoie les tirs) | F, V ou molette appuyée | Y | lame |
| Esquive (intouchable) | Maj ou L | LB | bouton bleu |
| Changer d'arme | Q, Tab ou molette | LT | flèches tournantes |
| Recharger | R | stick droit | automatique |
| Fureur (jauge pleine) | E | RT | flamme |
| Échelle | haut / bas | croix | haut / bas (apparaissent près de l'échelle) |
| Descendre d'une plateforme | bas + saut | bas + A | — |
| Pause | Échap ou P | Start | bouton pause ou retour |

## Histoire, vie et game over

- **Séquence d'ouverture** de 40 s au lancement (`ouverture.gd`, calée sur `musique_ouverture.ogg`) ; une touche la passe, à revoir dans Histoire.
- 15 cinématiques (début, entre les niveaux, un choix et deux fins) et une scène avant le boss ; tout se passe avec « Passer » ou Échap,
  et se revoit dans le menu **Histoire**. Textes et mise en scène : `jeu/scripts/histoire.gd`.
- Vie sur 100 ; chaque ennemi fait des dégâts différents. Trousse de soin : +40.
- Plus de vies = game over : on peut repartir du dernier feu (2 fois en Normal), contre la moitié de sa ferraille.
- 4 difficultés : Facile, Normal, Difficile, Cauchemar. Choix au début ou dans Réglages, appliqué au niveau suivant ;
  tous les réglages sont dans `jeu/scripts/difficulte.gd`.
- 3 plaques d'identité par niveau ; une scène de plus à la fin si on retrouve les 36.
- Écran « Chargement » entre les scènes : `aller()` dans `jeu/scripts/partie.gd` charge tout en arrière-plan.

## Nouveautés de la version 2.0

- **Monde 3, l'hiver nucléaire** : 3 niveaux, neige et aurore, drones, zombies instables (ils explosent) et un 2e boss, Le Faucheur.
- **Monde 4, le Cratère** : 3 niveaux (port sous les cendres, vaisseau l'Aurore, salle des dormeurs), tempêtes, portes, lasers,
  tourelles, passagers qui se relèvent, et MÈRE, un boss en 3 phases. À la fin, un choix et deux fins.
- **Techniques** (`techniques.gd`) : coup montant, plongeon, fente, contre, exécution, harpon, déluge ; rang de style de D à Ω.
- **Embuscades** (`embuscade.gd`, table `PLACES`) et **journaux** (`histoire.gd`, `JOURNAUX` et `PLACES_JOURNAUX`) : un de chaque par niveau.
- **Atelier** (menu et fin de niveau) : la ferraille achète 8 améliorations à 3 niveaux. Prix et effets : `jeu/scripts/atelier.gd`.
  Après un game over, la moitié de la ferraille est gardée.
- **Survie** : arène, une seule vie, vagues sans fin, un boss toutes les 5 vagues, record. Réglages en haut de `jeu/scripts/survie.gd`.
- **Ambiance** : pluie et orage la nuit, neige, lampe torche, douilles, débris, ombres, caméra qui regarde devant.
  Réglages > « Effets visuels : réduits » pour un téléphone modeste ou des yeux sensibles aux éclairs.

## Combat

- **Armes** : fusil d'assaut (infini, à recharger), fusil à pompe (mortel de près), canon à plasma (niveau 3, traverse les ennemis).
- **Fureur** : chaque coup remplit la jauge ; 6 secondes de dégâts doublés, sans dépenser de munitions, et 20 points de vie rendus.
- **Ennemis** : éclair rouge = attaque imminente. Le robot-lame pare les balles de face, le zombie sauvage bondit,
  le robot fantassin tire en rafale ; des élites rouges apparaissent dès le niveau 3. Le boss est sonné quand il rate sa charge.
- Équilibrage des armes : `jeu/scripts/armes.gd` ; vie et comportement des ennemis : `_ennemis()` dans `jeu/outils/construire.gd`.

## Où se trouve quoi

```
jeu/niveaux/     les 12 niveaux et l'arène de survie (de vraies scènes : ouvre-les et modifie-les dans l'éditeur)
jeu/scenes/      soldat, ennemis, boss, caisses, pièces, plateformes...
jeu/scripts/     le code, un petit fichier par rôle
jeu/interface/   menu, affichage en jeu, thème, police
jeu/images/      animations, boutons tactiles, icône
jeu/images/apo/  décor post-apocalyptique (dessiné par jeu/outils/fabriquer_apocalypse.py : couleurs en haut du fichier)
jeu/images/poses_soldat.png  sauts et échelle (dessinés par jeu/outils/fabriquer_poses.py)
jeu/sons/        bruitages (jeu/outils/fabriquer_images_sons.py) et musiques (jeu/outils/fabriquer_musique.py [menu|desert|nuit|hiver|boss|faucheur|histoire])
jeu/outils/      constructeur des scènes et plans des niveaux (niveaux.gd)
jeu/tests/       tests automatiques
scenes/          tes scènes de départ (niveau1, joueur) et les effets, réutilisés par le jeu
```

## Modifier le jeu

- **Régler le soldat** : ouvre `jeu/scenes/soldat.tscn`, clique sur « Joueur ». Vitesse, force du saut,
  vie, cadence sont dans l'inspecteur. Pareil pour chaque ennemi.
- **Modifier un niveau** : ouvre-le, peins des tuiles avec le nœud `Terrain` (échelles et piques ont
  leur propre couche) et glisse des scènes depuis `jeu/scenes/` dans `Objets` ou `Ennemis`.
- **Ajouter un niveau** : duplique une scène de `jeu/niveaux/`, puis ajoute une ligne dans la liste
  `NIVEAUX` au début de `jeu/scripts/partie.gd`.
- Refaire seulement le monde 3 et l'arène d'après leurs plans : `construire.tscn -- --monde3` (efface leurs retouches).
- Refaire seulement le monde 4 : `construire.tscn -- --monde4` (efface ses retouches).
- Attention : `construire.tscn -- --ecraser` refait tous les niveaux d'après `jeu/outils/niveaux.gd`
  et efface donc tes modifications faites à la main dans l'éditeur.

## Tests

```bash
godot --headless --fixed-fps 60 res://jeu/tests/verifications.tscn        # combats, vies, boss, tactile
godot --headless --fixed-fps 60 res://jeu/tests/version2.tscn             # atelier, survie, monde 3, Faucheur
godot --headless --fixed-fps 60 res://jeu/tests/version3.tscn             # techniques, style, monde 4, MÈRE, embuscades, journaux
godot --headless --fixed-fps 60 res://jeu/tests/robot_testeur.tscn -- 3   # un robot finit le niveau 3
```

## Exporter

```bash
./exporter.sh            # Linux, Windows et Android, dans export/
./exporter.sh Android    # seulement l'APK
./exporter.sh Web Mac    # version navigateur et Mac
```

Site de téléchargement : https://apocalips.vercel.app

Paquet pour Ubuntu, Debian, Mint : `paquet/deb.sh`. Paquet installable pour Arch / CachyOS (mettre d'abord le bon numéro `pkgver` dans `paquet/PKGBUILD`) :

```bash
cd paquet && makepkg -f && sudo pacman -U apocalips-*.pkg.tar.zst    # enlever : sudo pacman -R apocalips
```

La clé de signature Android est dans `~/.ruee-secrets`. **Garde-la** : sans elle, impossible de mettre à
jour l'application déjà installée sur un téléphone.

## Crédits

Images : CraftPix.net (voir `ressources_2d/_credits`, licence : https://craftpix.net/file-licenses/).
Décors post-apocalyptiques : dessinés pour ce jeu.
Polices : Rubik, Rubik Distressed, Black Ops One (Open Font License). Musiques : composées pour ce jeu (`jeu/outils/fabriquer_musique.py`) autour du Dies irae (domaine public), jouées par les
instruments enregistrés de VSCO 2 Community Edition (Versilian Studios, CC0, github.com/sgossner/VSCO-2-CE).
Bruitages : tous montés depuis de vrais enregistrements CC0 (domaine public) d'OpenGameArt, par
`fabriquer_armes_sons.py` (The Free Firearm Sound Library, Shotgun Reload Sound effects, Gun reload sounds, Dynamite
sound effect) et `fabriquer_bruitages.py` (les pages d'origine y sont citées sous leur nom).
