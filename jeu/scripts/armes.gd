class_name Armes
## Réglages des armes : tout l'équilibrage se fait ici.

const CHARGEUR := 24  ## balles du fusil avant de recharger (munitions infinies)
const RECHARGE := 1.05
const LISTE := [
	{"nom": "Fusil d'assaut", "icone": "arme_fusil", "cadence": 0.17, "degats": 1, "balles": 1, "dispersion": 0.02, "vitesse": 860.0, "duree": 0.75, "recul": 60.0, "perce": 0, "max": 0, "depart": 0, "son": "tir", "genre": &"balle", "couleur": Color(1.0, 0.75, 0.35), "taille": 1.0, "secousse": 0.0, "niveau": 0},
	{"nom": "Fusil à pompe", "icone": "arme_pompe", "cadence": 0.62, "degats": 1, "balles": 7, "dispersion": 0.2, "vitesse": 900.0, "duree": 0.26, "recul": 240.0, "perce": 0, "max": 24, "depart": 10, "son": "pompe", "genre": &"pompe", "couleur": Color(1.0, 0.55, 0.2), "taille": 0.8, "secousse": 4.0, "niveau": 0},
	{"nom": "Canon à plasma", "icone": "arme_plasma", "cadence": 0.5, "degats": 4, "balles": 1, "dispersion": 0.0, "vitesse": 640.0, "duree": 1.1, "recul": 180.0, "perce": 4, "max": 12, "depart": 6, "son": "plasma", "genre": &"plasma", "couleur": Color(0.35, 1.0, 0.75), "taille": 2.2, "secousse": 3.0, "niveau": 2},
]
