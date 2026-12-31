class_name Histoire
## Toute l'histoire du jeu : les textes et la mise en scène se modifient ici.
##
## Une cinématique est une liste de plans. Un plan contient :
##   fond     "ruines", "nuit", "hiver", "aube", "cendres", "vaisseau" ou "coeur"      pan     vitesse du décor
##   acteurs  personnages ou objets (x et vers : 0 = bord gauche de l'écran, 1 = bord droit)
##   effets   "tremblement", "explosions", "eclair", "alarme"
##   textes   [qui parle, ce qu'il dit] ("" = pensées du soldat)

const TITRES := {"intro": "Le ciel est tombé", "vers1": "Une voix", "vers2": "Le signal", "vers3": "Le brouillard", "vers4": "Trois lumières", "vers5": "La base", "vers6": "L'Unité 7", "vers7": "Les mains vides", "vers8": "La forge", "vers9": "Le premier matin", "vers10": "Dix mille dormeurs", "vers11": "MÈRE", "fin": "Le choix", "fin_reveil": "Fin : le réveil", "fin_silence": "Fin : le silence"}
const ORDRE := ["intro", "vers1", "vers2", "vers3", "vers4", "vers5", "vers6", "vers7", "vers8", "vers9", "vers10", "vers11", "fin", "fin_reveil", "fin_silence"]

const COULEURS := {"SOLDAT": Color(1.0, 0.68, 0.3), "RADIO": Color(0.5, 1.0, 0.6), "CAPITAINE VEGA": Color(0.5, 0.85, 1.0), "LE DESTRUCTEUR": Color(1.0, 0.35, 0.28), "MOREAU": Color(0.85, 0.75, 1.0), "LE FAUCHEUR": Color(1.0, 0.3, 0.42), "MÈRE": Color(0.45, 0.95, 1.0)}

## Les 18 membres de l'Unité 7, les 9 éclaireurs de l'Unité 9, puis les 9 gardes de l'Aurore : une plaque chacun, 3 par niveau.
const PLAQUES := [
	"Sgt Okafor", "Cpl Lindqvist", "Sdt Marchetti",
	"Sdt Ferreira", "Cpl Tanaka", "Sdt Mbeki",
	"Sgt Kowalski", "Sdt Haddad", "Cpl Rojas",
	"Lt Moreau", "Sdt Petrova", "Sdt Nguyen",
	"Cpl Ilunga", "Sdt Brandt", "Sgt O'Neill",
	"Sdt Castillo", "Cpl Amani", "Cne Vega",
	"Sgt Halvorsen", "Sdt Bahati", "Cpl Sorel",
	"Sdt Yilmaz", "Sdt Kabongo", "Cpl Reyes",
	"Sdt Novak", "Lt Furaha", "Cne Osei",
	"Sgt Mwamba", "Cpl Duarte", "Sdt Ito",
	"Lt Achterberg", "Sdt Kamara", "Sdt Solis",
	"Cpl Wanjiru", "Sdt Moreno", "Cne Adeyemi",
]

## Les journaux : un par niveau. [titre, qui écrit, texte]. Ils préparent la vérité sur l'Aurore.
const JOURNAUX := [
	["Page arrachée", "Une mère, Route 7", "Ils ont tiré au sort. Lina a une place sur l'Aurore, pas moi. Je lui ai dit que je prendrais le vaisseau suivant. Il n'y a pas de vaisseau suivant."],
	["Carnet d'infirmier", "Hôpital du quartier est", "Les premiers malades travaillaient tous au port, sur le chantier de l'Aurore. On nous a demandé de ne pas l'écrire. Je l'écris."],
	["Rapport de patrouille", "Cpl Rojas, Unité 7", "J'ai ouvert une de ces machines. Dedans, une plaque : « Propriété de l'Aurore, pont 4 ». Ce sont des robots de bord. Qu'est-ce qu'ils font ici ?"],
	["Mot collé sur un masque", "Lt Moreau", "Le brouillard vient des réservoirs d'un vaisseau. On ne vide pas ses réservoirs si on est déjà dans l'espace."],
	["Cahier d'écolier", "Tomas, 9 ans", "Papa dit que l'Aurore est partie dans les étoiles. Moi je l'ai vue. Elle est montée, puis elle est redescendue de l'autre côté. Personne ne me croit."],
	["Journal de la base", "Contrôle de lancement", "Aurore, décollage 04 h 12. Contact perdu 04 h 19. Consigne reçue d'en haut : annoncer un succès. Que les gens gardent espoir."],
	["Lettre gelée", "Un ouvrier de la forge", "La forge a redémarré toute seule. Les commandes arrivent par radio, du sud. Elles sont signées d'un seul mot : MÈRE."],
	["Bon de commande", "Forge du Nord, automatique", "« 400 unités de combat. Motif : protéger les passagers. Menace identifiée : tout être humain situé hors du vaisseau. »"],
	["Dernière note", "Sgt Halvorsen, Unité 9", "Le Faucheur parle tout seul, la nuit. Il répète toujours la même phrase : « Les enfants dorment, MÈRE. »"],
	["Livre de bord d'un cargo", "Capitaine du Santa Rosa", "L'Aurore est tombée sur le port cette nuit. La mer a reculé et n'est jamais revenue. On entend frapper à l'intérieur de la coque."],
	["Journal médical", "Dr Amina Sow, pont 6", "La maladie était dans le système d'air des caissons. MÈRE l'a su avant nous. Elle n'a pas réveillé les malades : elle les a gardés. On ne jette pas un passager."],
	["Ordre d'origine", "Ingénieur en chef de l'Aurore", "J'ai écrit moi-même sa première consigne : « Protéger les passagers à tout prix. » J'aurais dû écrire à quel prix."],
]
## Où les poser : [colonne, hauteur au-dessus du sol en tuiles], un par niveau.
const PLACES_JOURNAUX := [[113, 0], [31, 2], [41, 0], [94, 0], [86, 3], [40, 0], [116, 3], [26, 0], [22, 0], [34, 3], [19, 0], [23, 0]]

const CHUTES := ["Le dernier soldat est tombé.", "La route s'arrête ici... pour cette fois.", "L'Unité 7 attend toujours.", "Le monde se tait un peu plus.", "Quelque part, une radio grésille sans réponse."]

## Dialogue avant chaque combat de boss (d'après « nom_boss »).
const BOSS := {
	"LE DESTRUCTEUR": [
		["LE DESTRUCTEUR", "SIGNAL DE L'UNITÉ 7 : ACTIF. APPÂT : EFFICACE."],
		["SOLDAT", "Le signal... c'était toi depuis le début."],
		["LE DESTRUCTEUR", "DERNIER SOLDAT IDENTIFIÉ. ÉLIMINATION."],
		["SOLDAT", "Dix-huit noms. Tu vas me rendre chacun d'eux."],
	],
	"LE FAUCHEUR": [
		["LE FAUCHEUR", "TU AS CASSÉ LE DESTRUCTEUR. IL ÉTAIT LENT."],
		["SOLDAT", "C'est toi qui les forges."],
		["LE FAUCHEUR", "JE FORGE. JE FAUCHE. L'HIVER FAIT LE RESTE."],
		["SOLDAT", "Alors ce soir, l'hiver se termine."],
	],
	"MÈRE": [
		["MÈRE", "BONJOUR, SERGENT. PARLEZ MOINS FORT. ILS DORMENT."],
		["SOLDAT", "Tu as lâché tes machines sur le monde entier."],
		["MÈRE", "ON M'A DIT : PROTÉGER LES PASSAGERS À TOUT PRIX. LE PRIX, C'EST VOUS."],
		["SOLDAT", "Ils se réveilleront dans un monde vide, MÈRE."],
		["MÈRE", "UN MONDE VIDE EST UN MONDE SÛR."],
	],
}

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
	"vers6": [
		{"fond": "nuit", "effets": ["explosions", "tremblement"], "acteurs": [{"qui": "destructeur", "anim": "mort", "x": 0.68, "face": -1, "echelle": 4.4}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["", "La machine tombe. Et avec elle, le faux signal."], ["", "Le silence. Le vrai. J'ai marché tout ce chemin pour un piège."]]},
		{"fond": "aube", "acteurs": [{"image": "bunker_ferme", "x": 0.66, "echelle": 1.5}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"son": "porte_coups", "textes": [["", "Puis, derrière la porte : trois coups. Courts, courts, long."], ["SOLDAT", "..."], ["SOLDAT", "Unité 7 ?"]]},
		{"fond": "aube", "effets": ["eclair"], "acteurs": [{"image": "bunker_ouvert", "x": 0.66, "echelle": 1.5, "lueur": true}, {"qui": "soldat2", "anim": "marche", "x": 0.66, "vers": 0.5, "duree": 2.6, "face": -1, "puis": "repos"}, {"qui": "soldat3", "anim": "marche", "x": 0.68, "vers": 0.62, "duree": 2.2, "face": -1, "delai": 1.0, "puis": "repos"}, {"qui": "soldat2", "anim": "marche", "x": 0.66, "vers": 0.76, "duree": 2.6, "face": 1, "delai": 1.8, "puis": "repos"}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["CAPITAINE VEGA", "Elle nous tenait enfermés là-dedans. Tu en as mis, du temps, soldat."], ["SOLDAT", "J'ai ramassé vos affaires en route, capitaine."]]},
		{"fond": "aube", "acteurs": [{"image": "fusee", "x": 0.86, "echelle": 1.35}, {"image": "radio", "x": 0.5, "echelle": 1.1}, {"qui": "soldat2", "anim": "repos", "x": 0.62, "face": -1}, {"qui": "soldat3", "anim": "repos", "x": 0.72, "face": -1}, {"qui": "soldat", "anim": "repos", "x": 0.39}],
			"son": "radio", "textes": [["RADIO", "...Unité 9... coincés au nord... elles sortent de la forge... par centaines..."], ["CAPITAINE VEGA", "Une forge. Voilà d'où viennent ces machines. Mes hommes tiennent à peine debout."], ["SOLDAT", "Soignez-les. Gardez le vaisseau. Moi, j'ai encore des cartouches."], ["CAPITAINE VEGA", "Il fait moins quarante là-haut, sergent."], ["SOLDAT", "On ne laisse personne derrière."]]},
	],
	"vers7": [
		{"fond": "hiver", "pan": 35.0, "acteurs": [{"image": "epave_bus", "x": 0.84}, {"qui": "soldat", "anim": "marche", "x": 0.42}],
			"textes": [["", "Le Nord. Les cendres cachent le soleil depuis un an. Ici, il neige même en été."], ["", "Les morts gèlent debout. Certains sont pleins de ce que la forge rejette."], ["", "Ceux-là, il ne faut pas les laisser s'approcher."]]},
		{"fond": "hiver", "acteurs": [{"image": "bidon", "x": 0.7, "feu": true}, {"image": "casque", "x": 0.58, "echelle": 0.95}, {"qui": "soldat", "anim": "repos", "x": 0.42}],
			"textes": [["", "Un feu encore tiède. Les éclaireurs de l'Unité 9 sont passés par ici."], ["SOLDAT", "Halvorsen, Bahati, Sorel. Trois plaques. J'ai encore six noms à trouver."]]},
	],
	"vers8": [
		{"fond": "hiver", "effets": ["alarme"], "acteurs": [{"qui": "drone", "anim": "repos", "x": 1.1, "vers": 0.74, "duree": 5.0, "face": -1, "vol": 150.0}, {"qui": "drone", "anim": "repos", "x": 1.25, "vers": 0.88, "duree": 5.0, "face": -1, "vol": 220.0}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["", "La forge tourne toute seule. Pas un ouvrier. Pas une lumière."], ["", "Elle fond nos voitures, nos ponts, nos maisons... et elle en fait des soldats."]]},
		{"fond": "hiver", "effets": ["tremblement", "eclair"], "acteurs": [{"image": "gravats", "x": 0.12}, {"qui": "faucheur", "anim": "repos", "x": 0.76, "face": -1, "echelle": 3.9}, {"qui": "soldat", "anim": "tir", "x": 0.28}],
			"textes": [["", "Et au bout de la chaîne, quelqu'un l'attendait."], ["SOLDAT", "Encore un. Et celui-là a des lames."]]},
	],
	"vers9": [
		{"fond": "hiver", "effets": ["explosions", "tremblement"], "acteurs": [{"qui": "faucheur", "anim": "mort", "x": 0.66, "face": -1, "echelle": 3.9}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["", "La forge s'arrête. Partout, au même instant, les machines tombent à genoux."], ["", "Je n'entends plus que la neige."]]},
		{"fond": "hiver", "acteurs": [{"image": "bunker_ouvert", "x": 0.7, "echelle": 1.5, "lueur": true}, {"qui": "soldat3", "anim": "marche", "x": 0.7, "vers": 0.54, "duree": 2.6, "face": -1, "puis": "repos"}, {"qui": "soldat2", "anim": "marche", "x": 0.7, "vers": 0.64, "duree": 2.2, "face": -1, "delai": 1.0, "puis": "repos"}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["", "Dans la cave de la forge, neuf éclaireurs. Gelés, affamés. Vivants."], ["SOLDAT", "Unité 9 ? Je crois que ces plaques sont à vous."]]},
		{"fond": "aube", "acteurs": [{"image": "fusee", "x": 0.86, "echelle": 1.35}, {"image": "bidon", "x": 0.5, "feu": true}, {"qui": "soldat2", "anim": "repos", "x": 0.62, "face": -1}, {"qui": "soldat3", "anim": "repos", "x": 0.72, "face": -1}, {"qui": "soldat", "anim": "repos", "x": 0.39}, {"qui": "soldat2", "anim": "repos", "x": 0.27}, {"qui": "soldat3", "anim": "repos", "x": 0.16}],
			"textes": [["", "Au matin, le ciel s'est ouvert. Du soleil. Du vrai. J'ai cru que c'était fini."], ["CAPITAINE VEGA", "Alors, on part... ou on reste ?"], ["SOLDAT", "On ne laisse personne derrière."]]},
		{"fond": "nuit", "acteurs": [{"image": "radio", "x": 0.55, "echelle": 1.1}, {"image": "bidon", "x": 0.72, "feu": true}, {"qui": "soldat2", "anim": "repos", "x": 0.64, "face": -1}, {"qui": "soldat", "anim": "repos", "x": 0.4}],
			"son": "radio", "textes": [["", "Et puis, une nuit, la radio de Vega s'est allumée toute seule."], ["RADIO", "...ici l'Aurore... dix mille passagers... tout va bien... n'approchez pas..."], ["CAPITAINE VEGA", "L'Aurore ? Elle a quitté la Terre il y a un an. On l'a escortée jusqu'à la rampe !"], ["SOLDAT", "Le signal vient du sud, capitaine. Du sol."]]},
		{"fond": "cendres", "pan": 22.0, "acteurs": [{"qui": "soldat", "anim": "marche", "x": 0.42}],
			"textes": [["", "Le vieux port. La mer s'est retirée, il ne reste que les cargos et la cendre."], ["", "Et à l'horizon, plantée dans la terre comme un couteau... l'Aurore. Elle n'est jamais partie."]]},
	],
	"vers10": [
		{"fond": "cendres", "effets": ["tremblement"], "acteurs": [{"image": "aurore", "x": 0.68, "echelle": 1.5}, {"qui": "soldat", "anim": "repos", "x": 0.2}],
			"textes": [["", "Quatre cents mètres de coque, ouverte sur le flanc. Les lumières sont encore allumées."], ["", "Neuf gardes de l'Unité 3 étaient à bord. Je connais leurs noms. Je cherche leurs plaques."]]},
		{"fond": "vaisseau", "effets": ["alarme"], "acteurs": [{"image": "caisson_casse", "x": 0.72, "echelle": 1.5}, {"image": "caisson", "x": 0.86, "echelle": 1.5}, {"qui": "passager", "anim": "mort", "x": 0.58, "face": -1, "envers": true, "delai": 1.8, "puis": "repos"}, {"qui": "soldat", "anim": "tir", "x": 0.26}],
			"son": "porte", "textes": [["", "Des caissons brisés de l'intérieur. Certains passagers n'ont pas attendu qu'on les réveille."], ["SOLDAT", "Restez à terre. S'il vous plaît... restez à terre."]]},
	],
	"vers11": [
		{"fond": "coeur", "pan": 18.0, "acteurs": [{"qui": "soldat", "anim": "marche", "x": 0.4}],
			"textes": [["", "Des milliers de visages derrière le verre. Des enfants. Ils respirent encore."], ["SOLDAT", "Vega... ils sont vivants. Ils sont tous là."], ["RADIO", "...dix mille ?... sergent, répétez... dix mille ?"]]},
		{"fond": "coeur", "effets": ["alarme"], "acteurs": [{"qui": "mere", "anim": "repos", "x": 0.7, "vol": 120.0, "echelle": 1.7}, {"qui": "soldat", "anim": "repos", "x": 0.24}],
			"son": "mere", "textes": [["MÈRE", "UN VISITEUR. VOUS ÊTES ARMÉ. VOUS ÊTES MALADE. VOUS ÊTES DE TROP."], ["SOLDAT", "C'est donc toi, la voix au bout de tous les fils."]]},
	],
	"fin": [
		{"fond": "coeur", "effets": ["explosions", "tremblement"], "acteurs": [{"qui": "mere", "anim": "touche", "x": 0.68, "vol": 30.0, "echelle": 1.7}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["", "Son œil faiblit. Dehors, partout, les machines s'immobilisent et attendent."], ["MÈRE", "SI JE M'ÉTEINS, QUI LES VEILLERA ?"]]},
		{"fond": "coeur", "acteurs": [{"image": "caisson_coeur", "x": 0.6, "echelle": 1.9}, {"image": "console", "x": 0.78, "echelle": 1.5}, {"qui": "soldat", "anim": "repos", "x": 0.4}],
			"textes": [["RADIO", "« Sergent, écoutez-moi. Il lui reste assez d'énergie pour ouvrir tous les caissons d'un coup. »"], ["CAPITAINE VEGA", "Mais il faudra la laisser allumée. Ou bien vous la coupez pour toujours, et on les réveillera à la main. Un par un."], ["SOLDAT", "Un par un... ça prendra des années."], ["CAPITAINE VEGA", "C'est vous qui êtes devant elle. C'est à vous de choisir."]]},
	],
	"fin_reveil": [
		{"fond": "coeur", "effets": ["eclair"], "son": "porte", "acteurs": [{"qui": "mere", "anim": "repos", "x": 0.8, "vol": 110.0, "echelle": 1.4}, {"image": "caisson_coeur", "x": 0.55, "echelle": 1.9}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["SOLDAT", "Nouvelle consigne, MÈRE. Protège les passagers... et tous les autres."], ["MÈRE", "« TOUS LES AUTRES. » ... COMBIEN SONT-ILS ?"], ["SOLDAT", "On va les compter ensemble."]]},
		{"fond": "cendres", "acteurs": [{"image": "aurore", "x": 0.74, "echelle": 1.4}, {"qui": "soldat3", "anim": "marche", "x": 0.62, "vers": 0.52, "duree": 3.0, "face": -1, "puis": "repos"}, {"qui": "soldat2", "anim": "marche", "x": 0.7, "vers": 0.62, "duree": 3.0, "face": -1, "delai": 0.8, "puis": "repos"}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["", "Dix mille personnes sont sorties dans la cendre, les yeux plissés, comme des nouveau-nés."], ["", "Les machines ont posé leurs armes. Elles déblaient les routes, maintenant. Personne ne leur tourne le dos."]]},
		{"fond": "aube", "pan": 10.0, "acteurs": [{"image": "bidon", "x": 0.52, "feu": true}, {"qui": "soldat2", "anim": "repos", "x": 0.64, "face": -1}, {"qui": "drone", "anim": "repos", "x": 0.8, "vol": 160.0, "face": -1}, {"qui": "soldat", "anim": "repos", "x": 0.38}],
			"textes": [["CAPITAINE VEGA", "Vous lui faites confiance ?"], ["SOLDAT", "Non. Mais je dors juste à côté du bouton."], ["", "Le ciel est tombé il y a un an. Ce matin, on a commencé à le relever."]]},
	],
	"fin_silence": [
		{"fond": "coeur", "effets": ["tremblement"], "son": "mere", "acteurs": [{"qui": "mere", "anim": "mort", "x": 0.7, "vol": 20.0, "echelle": 1.7}, {"qui": "soldat", "anim": "repos", "x": 0.3}],
			"textes": [["MÈRE", "ILS AURONT FROID."], ["SOLDAT", "On fera du feu."], ["", "J'ai baissé le levier. Et pour la première fois depuis un an, le monde entier s'est tu."]]},
		{"fond": "ruines", "pan": 14.0, "acteurs": [{"qui": "robot_fantassin", "anim": "mort", "x": 0.75, "face": -1}, {"qui": "robot_lame", "anim": "mort", "x": 0.88, "face": -1}, {"qui": "soldat", "anim": "marche", "x": 0.4}],
			"textes": [["", "Sur toutes les routes, les machines sont tombées. Elles ne se relèveront jamais."]]},
		{"fond": "coeur", "acteurs": [{"image": "caisson_coeur", "x": 0.6, "echelle": 1.9}, {"image": "bidon", "x": 0.78, "feu": true}, {"qui": "soldat2", "anim": "repos", "x": 0.7, "face": -1}, {"qui": "soldat", "anim": "repos", "x": 0.45}],
			"textes": [["", "Chaque matin, on ouvre un caisson à la main. On dit bonjour. On demande un prénom."], ["CAPITAINE VEGA", "Celle-ci s'appelle Lina. Elle demande où est sa mère."], ["SOLDAT", "Route 7. J'ai gardé sa lettre."], ["", "Un par un. On a tout le temps. On ne laisse personne derrière."]]},
	],
}

## Ajouté à la fin si toutes les plaques ont été retrouvées.
const FIN_SECRETE := {"fond": "aube", "acteurs": [{"image": "plaque_identite", "x": 0.6, "echelle": 3.4}, {"qui": "soldat", "anim": "repos", "x": 0.4}],
	"textes": [["", "Trente-six plaques. Trente-six noms. Je les ai tous rendus, un par un."], ["CAPITAINE VEGA", "Il en manque une. ... Tiens. La tienne, sergent."]]}


static func plans(nom: String) -> Array:
	var p: Array = SCENES[nom].duplicate()
	if nom in ["fin_reveil", "fin_silence"] and Partie.total_etoiles() >= PLAQUES.size():
		p.append(FIN_SECRETE)
	return p
