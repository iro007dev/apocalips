class_name Histoire
## Toute l'histoire du jeu : les textes et la mise en scène se modifient ici.
##
## Une cinématique est une liste de plans. Un plan contient :
##   fond     "ruines", "nuit", "aube" ou "noir"      pan     vitesse du décor
##   acteurs  personnages ou objets (x et vers : 0 = bord gauche de l'écran, 1 = bord droit)
##   effets   "tremblement", "explosions", "eclair", "alarme"
##   textes   [qui parle, ce qu'il dit] ("" = pensées du soldat)

const TITRES := {"intro": "Le ciel est tombé", "vers1": "Une voix", "vers2": "Le signal", "vers3": "Le brouillard", "vers4": "Trois lumières", "vers5": "La base", "fin": "L'Unité 7"}
const ORDRE := ["intro", "vers1", "vers2", "vers3", "vers4", "vers5", "fin"]

const COULEURS := {"SOLDAT": Color(1.0, 0.68, 0.3), "RADIO": Color(0.5, 1.0, 0.6), "CAPITAINE VEGA": Color(0.5, 0.85, 1.0), "LE DESTRUCTEUR": Color(1.0, 0.35, 0.28), "MOREAU": Color(0.85, 0.75, 1.0)}

## Les 18 membres de l'unité : une plaque chacun, 3 par niveau.
const PLAQUES := [
	"Sgt Okafor", "Cpl Lindqvist", "Sdt Marchetti",
	"Sdt Ferreira", "Cpl Tanaka", "Sdt Mbeki",
	"Sgt Kowalski", "Sdt Haddad", "Cpl Rojas",
	"Lt Moreau", "Sdt Petrova", "Sdt Nguyen",
	"Cpl Ilunga", "Sdt Brandt", "Sgt O'Neill",
	"Sdt Castillo", "Cpl Amani", "Cne Vega",
]

const CHUTES := ["Le dernier soldat est tombé.", "La route s'arrête ici... pour cette fois.", "L'Unité 7 attend toujours.", "Le monde se tait un peu plus."]

const BOSS := [
	["LE DESTRUCTEUR", "SIGNAL DE L'UNITÉ 7 : ACTIF. APPÂT : EFFICACE."],
	["SOLDAT", "Le signal... c'était toi depuis le début."],
	["LE DESTRUCTEUR", "DERNIER SOLDAT IDENTIFIÉ. ÉLIMINATION."],
	["SOLDAT", "Dix-huit noms. Tu vas me rendre chacun d'eux."],
]

const SCENES := {
	"intro": [
		{"fond": "nuit", "pan": 14.0, "effets": ["explosions"], "acteurs": [],
			"textes": [["", "An 2087. En une seule nuit, le ciel est tombé sur la Terre."], ["", "Les machines d'abord. Puis la maladie, qui relève les morts."]]},
		{"fond": "nuit", "pan": 70.0, "acteurs": [
			{"qui": "soldat2", "anim": "marche", "x": 0.68}, {"qui": "soldat", "anim": "marche", "x": 0.52}, {"qui": "soldat3", "anim": "marche", "x": 0.37}, {"qui": "soldat2", "anim": "marche", "x": 0.22}],
			"textes": [["", "Nous étions l'Unité 7. Dix-neuf soldats."], ["", "Notre mission : protéger la Ruée Stellaire, le départ des derniers vaisseaux."], ["CAPITAINE VEGA", "Restez groupés ! On ne laisse personne derrière !"]]},
		{"fond": "nuit", "effets": ["tremblement", "explosions", "eclair"], "acteurs": [
			{"qui": "soldat", "anim": "mort", "x": 0.45}, {"qui": "destructeur", "anim": "repos", "x": 0.82, "face": -1, "echelle": 4.4}],
			"textes": [["", "Et puis cette chose est arrivée."]]},
		{"fond": "ruines", "acteurs": [{"image": "gravats", "x": 0.3}, {"image": "casque", "x": 0.64, "echelle": 0.95}, {"qui": "soldat", "anim": "mort", "x": 0.46, "envers": true, "delai": 1.6, "puis": "repos"}],
			"textes": [["", "Quand j'ai ouvert les yeux, il n'y avait plus personne."], ["", "Plus un vaisseau. Plus une voix. J'ai cru être le dernier soldat sur Terre."]]},
		{"fond": "ruines", "acteurs": [{"image": "radio", "x": 0.6, "echelle": 1.1}, {"qui": "soldat", "anim": "repos", "x": 0.42}],
			"son": "radio", "textes": [["RADIO", "...ici... Unité 7... survivants... Route 7... répondez..."], ["SOLDAT", "Capitaine ? ... Capitaine !"], ["", "Ils sont vivants. Et ils laissent leurs plaques pour marquer la route."], ["SOLDAT", "Tenez bon. J'arrive."]]},
	],
	"vers1": [
		{"fond": "ruines", "acteurs": [{"image": "coffre_ouvert", "x": 0.6}, {"image": "plaque_identite", "x": 0.5, "echelle": 1.0}, {"qui": "soldat", "anim": "repos", "x": 0.38}],
			"textes": [["", "Une cache de l'unité. Des rations, des cartouches... et un message."], ["CAPITAINE VEGA", "« Si tu lis ça, c'est que tu es plus têtu que la mort. On traverse le quartier est. »"]]},
		{"fond": "ruines", "pan": 60.0, "acteurs": [{"qui": "zombie_sauvage", "anim": "course", "x": -0.1, "vers": 0.2, "duree": 5.0}, {"qui": "zombie_homme", "anim": "marche", "x": -0.2, "vers": 0.08, "duree": 5.0}, {"qui": "soldat", "anim": "course", "x": 0.6}],
			"textes": [["", "Le quartier est. Trois cent mille habitants, avant."], ["", "Ils sont toujours là."]]},
	],
	"vers2": [
		{"fond": "ruines", "acteurs": [{"image": "radio", "x": 0.55, "echelle": 1.1}, {"image": "epave_voiture", "x": 0.8}, {"qui": "soldat", "anim": "repos", "x": 0.4}],
			"son": "radio", "textes": [["RADIO", "...machines... elles suivent... le signal... coupez les..."], ["SOLDAT", "Répétez ! Qui suit le signal ?"], ["RADIO", "........."]]},
		{"fond": "ruines", "effets": ["alarme"], "acteurs": [{"qui": "robot_fantassin", "anim": "marche", "x": 1.1, "vers": 0.72, "duree": 5.0, "face": -1}, {"qui": "robot_lame", "anim": "repos", "x": 1.25, "vers": 0.88, "duree": 5.0, "face": -1}, {"qui": "soldat", "anim": "tir", "x": 0.25}],
			"textes": [["", "Une patrouille mécanique. Elles ne cherchent plus de survivants."], ["", "Elles me cherchent, moi."]]},
	],
	"vers3": [
		{"fond": "nuit", "acteurs": [{"image": "casque", "x": 0.56, "echelle": 0.95}, {"image": "bidon", "x": 0.72, "feu": true}, {"qui": "soldat", "anim": "repos", "x": 0.42}],
			"textes": [["", "Le casque de Moreau. Il chantait faux, tous les soirs, pour nous faire rire."], ["", "Pas de corps. Donc il marche encore. C'est ce que je me dis."]]},
		{"fond": "nuit", "pan": 40.0, "acteurs": [{"image": "futs_toxiques", "x": 0.85}, {"qui": "soldat", "anim": "marche", "x": 0.45}],
			"son": "radio", "textes": [["MOREAU", "« Si quelqu'un entend ça : le brouillard brûle les poumons. Ne vous arrêtez jamais. »"], ["SOLDAT", "Je ne m'arrête pas, lieutenant."]]},
	],
	"vers4": [
		{"fond": "nuit", "effets": ["morse"], "acteurs": [{"image": "gravats", "x": 0.12}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["", "De l'autre côté du pont : une lumière. Courte, courte, longue..."], ["", "Du morse. Notre morse."], ["RADIO", "...U... N... I... T... É... 7..."]]},
		{"fond": "nuit", "pan": 85.0, "acteurs": [{"qui": "soldat", "anim": "course", "x": 0.45}],
			"textes": [["SOLDAT", "Je vous vois. Je vous vois !"], ["", "Le pont est en morceaux. Tant pis pour le pont."]]},
	],
	"vers5": [
		{"fond": "nuit", "acteurs": [{"image": "fusee", "x": 0.74, "echelle": 1.35}, {"qui": "soldat", "anim": "repos", "x": 0.35}],
			"textes": [["", "La base de lancement. Un dernier vaisseau, jamais parti."], ["", "Le signal vient d'ici. Il est si fort que ma radio hurle."]]},
		{"fond": "nuit", "effets": ["tremblement", "alarme"], "acteurs": [{"image": "bunker_ferme", "x": 0.5, "echelle": 1.5}, {"qui": "destructeur", "anim": "marche", "x": 1.15, "vers": 0.78, "duree": 6.0, "face": -1, "echelle": 4.4}, {"qui": "soldat", "anim": "repos", "x": 0.2}],
			"textes": [["", "Et devant la porte du bunker... cette chose."], ["SOLDAT", "Toi."]]},
	],
	"fin": [
		{"fond": "nuit", "effets": ["explosions", "tremblement"], "acteurs": [{"qui": "destructeur", "anim": "mort", "x": 0.68, "face": -1, "echelle": 4.4}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["", "La machine tombe. Et avec elle, le faux signal."], ["", "Le silence. Le vrai. J'ai marché tout ce chemin pour un piège."]]},
		{"fond": "aube", "acteurs": [{"image": "bunker_ferme", "x": 0.66, "echelle": 1.5}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"son": "impact", "textes": [["", "Puis, derrière la porte : trois coups. Courts, courts, long."], ["SOLDAT", "..."], ["SOLDAT", "Unité 7 ?"]]},
		{"fond": "aube", "effets": ["eclair"], "acteurs": [{"image": "bunker_ouvert", "x": 0.66, "echelle": 1.5, "lueur": true}, {"qui": "soldat2", "anim": "marche", "x": 0.66, "vers": 0.5, "duree": 2.6, "face": -1, "puis": "repos"}, {"qui": "soldat3", "anim": "marche", "x": 0.68, "vers": 0.62, "duree": 2.2, "face": -1, "delai": 1.0, "puis": "repos"}, {"qui": "soldat2", "anim": "marche", "x": 0.66, "vers": 0.76, "duree": 2.6, "face": 1, "delai": 1.8, "puis": "repos"}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["CAPITAINE VEGA", "Elle nous tenait enfermés là-dedans. Tu en as mis, du temps, soldat."], ["SOLDAT", "J'ai ramassé vos affaires en route, capitaine."]]},
		{"fond": "aube", "acteurs": [{"image": "fusee", "x": 0.86, "echelle": 1.35}, {"image": "bidon", "x": 0.5, "feu": true}, {"qui": "soldat2", "anim": "repos", "x": 0.62, "face": -1}, {"qui": "soldat3", "anim": "repos", "x": 0.72, "face": -1}, {"qui": "soldat", "anim": "repos", "x": 0.39}, {"qui": "soldat2", "anim": "repos", "x": 0.27}, {"qui": "soldat3", "anim": "repos", "x": 0.16}],
			"textes": [["", "Il reste un vaisseau. Et une Terre entière à reprendre."], ["CAPITAINE VEGA", "Alors, on part... ou on reste ?"], ["SOLDAT", "On ne laisse personne derrière."], ["", "Je ne suis plus le dernier soldat sur Terre."]]},
	],
}

## Ajouté à la fin si les 18 plaques ont été retrouvées.
const FIN_SECRETE := {"fond": "aube", "acteurs": [{"image": "plaque_identite", "x": 0.6, "echelle": 3.4}, {"qui": "soldat", "anim": "repos", "x": 0.4}],
	"textes": [["", "Dix-huit plaques. Dix-huit noms. Je les ai tous rendus, un par un."], ["CAPITAINE VEGA", "Il en manque une. ... Tiens. La tienne, sergent."]]}


static func plans(nom: String) -> Array:
	var p: Array = SCENES[nom].duplicate()
	if nom == "fin" and Partie.total_etoiles() >= PLAQUES.size():
		p.append(FIN_SECRETE)
	return p
