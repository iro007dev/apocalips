class_name Difficulte
## Réglages de la difficulté : tout l'équilibrage se fait ici. « Normal » laisse les valeurs d'origine.
##   degats   dégâts reçus par le soldat         vie       vie des ennemis      vie_boss  vie du boss
##   vitesse  vitesse des ennemis                rythme    fréquence de leurs attaques
##   vies     vies au départ (et après un game over)       continues  reprises après un game over
##   elites   [à partir du niveau n° (0 = le 1er), un ennemi sur...] ; 0 = jamais

const NORMAL := 1
const LISTE := [
	{"nom": "Facile", "texte": "Pour suivre l'histoire : 5 vies, ennemis plus faibles et plus lents.", "couleur": Color(0.55, 0.9, 0.5),
		"degats": 0.6, "vie": 0.75, "vie_boss": 0.7, "vitesse": 0.9, "rythme": 0.75, "vies": 5, "continues": 4, "elites": [0, 0]},
	{"nom": "Normal", "texte": "L'aventure telle qu'elle a été pensée : 3 vies.", "couleur": Color(0.96, 0.75, 0.3),
		"degats": 1.0, "vie": 1.0, "vie_boss": 1.0, "vitesse": 1.0, "rythme": 1.0, "vies": 3, "continues": 2, "elites": [2, 4]},
	{"nom": "Difficile", "texte": "Ennemis plus solides et plus rapides, élites dès le niveau 1.", "couleur": Color(1.0, 0.5, 0.2),
		"degats": 1.4, "vie": 1.25, "vie_boss": 1.25, "vitesse": 1.1, "rythme": 1.25, "vies": 3, "continues": 1, "elites": [0, 3]},
	{"nom": "Cauchemar", "texte": "2 vies, aucune reprise, un ennemi sur deux est une élite.", "couleur": Color(1.0, 0.25, 0.18),
		"degats": 1.9, "vie": 1.5, "vie_boss": 1.5, "vitesse": 1.18, "rythme": 1.5, "vies": 2, "continues": 0, "elites": [0, 2]},
]
