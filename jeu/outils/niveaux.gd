extends Node
## Plans des niveaux, écrits de façon compacte puis transformés en vraies scènes.
## Une ligne = un morceau de terrain : "largeur hauteur | objets".
## Objet = code + colonne (+altitude) (xlongueur). Altitude 0 = posé sur le sol.
##   c pièce   e étoile   v cœur   g grenades   k clé   K coffre   t feu (point de contrôle)
##   z zombie  f zombie rapide   r zombie rampant   i robot tireur   w robot à lames   X boss
##   b caisse  V caisse-cœur   G caisse-grenades   d baril explosif   ^ piques
##   = plateforme traversable   B briques   H échelle   s panneau (numéro après x)
##   m plateforme mobile horizontale   n plateforme mobile verticale (x = trajet en tuiles)
##   p passager infecté   T tourelle de plafond   P porte   L laser (x = hauteur)   a anneau de harpon   M MÈRE
##   (les journaux et les embuscades ne sont pas ici : histoire.gd PLACES_JOURNAUX et embuscade.gd PLACES)
##   A réveil du boss   D drone   Z zombie instable (explose)   Y le Faucheur

const RANGEES := 16
const T := 64
const Outil := preload("res://jeu/outils/construire.gd")
const CODES := {"c": "piece", "e": "etoile", "v": "coeur", "g": "grenades", "k": "cle", "K": "coffre", "t": "point_controle", "z": "zombie_homme", "f": "zombie_femme", "r": "zombie_sauvage", "i": "robot_fantassin", "w": "robot_lame", "X": "boss_destructeur", "b": "caisse", "V": "caisse_coeur", "G": "caisse_grenades", "d": "baril_explosif", "s": "panneau", "m": "plateforme_mobile", "n": "plateforme_mobile", "A": "declencheur_boss", "D": "drone", "Z": "zombie_instable", "Y": "boss_faucheur", "p": "passager", "T": "tourelle", "P": "porte", "L": "laser", "a": "ancre", "M": "boss_mere"}
const TEXTES := {
	1: ["A / D ou flèches pour courir, Espace pour sauter", "Boutons à gauche pour courir, bouton vert pour sauter"],
	2: ["Appuie encore sur saut en l'air : double saut !", ""],
	3: ["J ou clic gauche : tirer     F : baïonnette     Q ou molette : changer d'arme", "Bouton rouge : tirer     Lame : baïonnette     Flèches tournantes : changer d'arme"],
	4: ["Haut / bas pour grimper. Éclair rouge = attaque : Maj pour esquiver !", "Flèches haut / bas pour grimper. Éclair rouge = attaque : bouton bleu pour esquiver !"],
	5: ["K ou clic droit : lance une grenade. Les barils rouges explosent !", "Bouton grenade. Les barils rouges explosent !"],
	6: ["Prends la carte d'accès pour ouvrir le coffre blindé", ""],
	7: ["Attends la plateforme... et ne regarde pas en bas", ""],
	9: ["Les zombies verts explosent : tire de loin, ou attire-les vers les autres !", ""],
	10: ["Les drones visent avant de tirer. Quand le rayon devient vif, bouge !", ""],
	11: ["Le Faucheur pare les balles de face. Renvoie-lui ses lames à la baïonnette (F) pour briser sa garde !", "Le Faucheur pare les balles de face. Renvoie-lui ses lames à la baïonnette pour briser sa garde !"],
	12: ["Harpon : G. Il attire les ennemis et te tire vers les anneaux", "Bouton crochet : le harpon attire les ennemis, et te tire vers les anneaux et les gros !"],
	13: ["Lasers : passe pendant la coupure, ou traverse-les en esquive", ""],
	14: ["Les passagers se relèvent ! Achève-les au sol avec la lame (F), ou plonge dessus", "Les passagers se relèvent ! Achève-les au sol avec la lame, ou plonge dessus"],
	15: ["Tourelle au plafond : quand son rayon devient vif, bouge ! Le harpon (G) monte jusqu'à elle", "Tourelle au plafond : quand son rayon devient vif, bouge ! Le harpon monte jusqu'à elle"],
	16: ["MÈRE surchauffe après ses attaques et descend au sol : c'est là qu'il faut tout donner !", ""],
	8: ["Danger : le Destructeur garde la carte d'accès. Esquive sa charge, puis frappe quand il est sonné !", ""],
}
const NIVEAUX := [
	["monde1_1", "Route 7, dernière sortie", "ruines", 11, [
		"14 4 | s5x1 c9x4", "7 5 | c2x3", "9 4 | c2x4 b7",
		"3 0 | c0+4 c1+5 c2+4", "11 4 | s2x3 z8 c4x3",
		"12 4 | s1x2 =4+2x3 =8+4x3 e9+6 c4+4x3 z9", "4 0 | c0+3 c1+4 c2+4 c3+3",
		"13 5 | t1 b5 V6 b6+1 f10", "5 5 | ^1x2 c1+3x2", "10 4 | d6 z7 z8 s2x5",
		"16 4 | s1x4 H4x5 =4+4x6 =11+4x3 e13+6 k8+5 c5+5x3 r11", "3 0 | c1+4",
		"9 6 | c2x4 r6", "3 0 |", "8 5 | t2 G5", "14 4 | s2x6 z6 f10 e13+0", "10 4 | K6"]],
	["monde1_2", "Le quartier des rôdeurs", "ruines", 23, [
		"10 4 | c5x3", "4 0 | c1+4x2", "8 5 | r5 c2x3", "4 0 | c1+4x2", "9 6 | b3 b4 b4+1 f7",
		"6 4 | ^1x3 c1+3x3", "10 5 | =3+2x4 e5+5 z5 z7", "8 0 | m0+4x5 c2+7x4", "12 5 | t1 r6 r9 v11",
		"16 4 | H3x5 =3+4x4 =8+3x3 =12+4x4 k14+5 z6 f10 c9+4x2 ^8x3", "9 6 | d5 z6 f7", "5 0 | c1+5x3",
		"7 5 | G2 i5", "7 0 | =1+4x2 =4+5x2 e5+7 c1+5x2", "10 5 | t2 z6 z8", "10 3 | r4 r7 e8+0 =5+2x3 c5+3x3",
		"8 4 | f5", "4 0 |", "10 5 | K7 c2x4"]],
	["monde1_3", "Patrouille mécanique", "ruines", 37, [
		"11 4 | c5x4", "8 5 | i5", "4 0 | c1+4x2", "12 4 | B4+0x1 B8+0x1 ^5x3 c5+3x3 i10", "9 6 | b2 G3 i7",
		"9 0 | m0+5x6 c3+8x3", "10 5 | t1 w7", "15 4 | H2x5 =2+4x5 =8+4x3 =12+6x2 e12+8 i5+5 c3+5x3 z8 z10",
		"4 0 | c1+4x2", "8 5 | d3 i5 d6", "6 3 | ^1x4 =2+2x2 c2+3x2", "9 5 | r4 w7 v8",
		"8 0 | n1+3x4 n5+3x4 e3+8 c3+7", "11 6 | t2 i7 i9", "4 0 |", "13 4 | =2+2x3 =6+4x3 k7+5 w8 G11 c2+3x3",
		"4 0 | c1+4x2", "10 5 | f4 f6 z8", "7 4 | =2+2x3 e3+4 ^2x3", "10 5 | w3 K8"]],
	["monde2_1", "La nuit toxique", "nuit", 41, [
		"12 4 | c5x4 z9", "4 0 | c1+4x2", "9 5 | f4 f7 b3 b3+1", "14 4 | ^2x3 ^7x3 B5+0x1 c2+3x3 c7+3x3 r12",
		"8 6 | t2 i6", "10 0 | m0+5x3 m6+6x3 e5+9 c2+8x2 c7+9x2", "12 5 | w5 z8 d10",
		"16 4 | H12x5 =4+2x3 =8+4x7 k9+5 c4+3x3 e4+7 =4+5x2 z6 z8 f10", "4 0 |", "9 5 | V3 G4 i7",
		"8 3 | ^1x6 =1+2x2 =5+3x2 c1+3x2 c5+4x2", "10 5 | t1 w5 w8", "6 0 | =2+3x2 c2+4x2", "12 5 | r4 r6 r8 z10",
		"9 4 | =1+2x3 =5+4x3 e6+6 i6", "4 0 |", "11 5 | f3 i6 K9"]],
	["monde2_2", "Le pont effondré", "nuit", 59, [
		"9 5 | c4x4", "9 0 | m0+4x6 c3+7x3", "5 5 | i3", "8 0 | n0+3x4 n4+4x4 c1+8 c5+9 e3+10", "8 7 | t1 w5 G6",
		"6 0 | =1+4x1 =4+5x1 c1+5 c4+6", "7 6 | f3 f5", "10 4 | ^0x9 =1+2x2 =4+4x2 =7+3x2 c1+3x2 c4+5x2 c7+4x2", "8 5 | V2 i5 i7",
		"9 0 | m0+5x6 =3+8x3 e4+10 c3+7x3", "10 5 | t2 z5 w7 d9", "14 4 | H1x5 =1+4x3 =6+5x2 =9+7x3 k10+8 H12x5 =12+4x2 i8 z6 c6+6x2",
		"4 0 |", "7 6 | w4 v6", "9 0 | n0+3x5 m3+6x4 c4+9x3", "10 6 | t1 i5 i8", "6 5 | ^1x4 =1+2x4 e3+5 c1+3x4", "11 5 | w4 f6 K9"]],
	["monde2_3", "Le Destructeur", "nuit", 73, [
		"10 4 | s4x8 c6x3", "4 0 | c1+4x2", "10 5 | w5 f8 e2+4 =1+2x2", "9 0 | m0+4x6 c3+7x3", "10 5 | i4 i7 G9",
		"7 4 | ^1x5 =1+2x2 =4+4x2 e4+7 c4+5x2", "12 5 | w4 r7 r9", "4 0 |", "9 5 | t2 V4 G5 G6 v7",
		"24 4 | A3 X15 =4+2x3 =10+2x3 =17+2x3 e11+6 =10+4x3", "8 5 | K5"]],
	["monde3_1", "L'hiver nucléaire", "hiver", 97, [
		"12 4 | c5x4 s4x9 Z10", "4 0 | c1+4x2", "11 5 | z4 Z8 z9 b2 c5+3x3", "8 6 | r4 r6 =2+2x3 c2+3x3", "5 0 | c1+4x3",
		"13 4 | t1 s3x10 D7+4 D11+4 G5", "10 5 | H2x5 =2+4x5 e5+5 i7 Z8", "9 0 | m0+4x6 c3+7x3", "12 5 | t1 f5 f8 Z10 c3x4",
		"6 4 | ^1x4 =1+2x4 c1+3x4", "15 5 | H3x5 =3+4x5 =9+4x4 k11+5 D7+7 w8 z12 c5+5x3", "4 0 | c1+4x2",
		"9 6 | d4 z5 Z6 z7 V2", "8 0 | n1+3x4 n5+3x4 e3+8", "11 6 | t2 i6 D8+4", "4 0 |", "12 5 | Z4 r6 e8+0 K10"]],
	["monde3_2", "La forge gelée", "hiver", 113, [
		"10 5 | c4x4 i8", "9 0 | m0+5x6 c3+8x3", "11 6 | w5 D7+4 G2 b9 b9+1", "4 0 | c1+4x2",
		"16 4 | H1x5 =1+4x6 =7+4x3 =11+4x4 e13+5 ^6x3 z4 Z11 z13 c3+5x4", "7 6 | t2 i5", "10 0 | m0+5x3 m6+6x3 D5+9 c2+8x2 c7+9x2",
		"9 5 | V2 f5 f6 Z7", "12 4 | ^1x4 ^7x4 B5+0x1 =2+2x2 =8+2x2 c2+3x2 c8+3x2", "10 5 | t1 w5 i8", "6 0 | =1+4x1 =4+5x1 c1+5 e4+7",
		"14 5 | D4+4 D9+4 d6 r7 r10 G12", "4 0 |", "13 4 | H2x5 =2+4x4 =6+6x3 =10+4x3 k7+7 i10+5 w6 z8 Z10", "9 0 | n0+3x5 m3+6x4 c4+9x3",
		"10 6 | t1 V3 w6 D7+4", "7 4 | =1+2x2 =4+4x2 ^1x5 e4+5", "12 5 | Z4 z5 Z7 i9 K10"]],
	["monde3_3", "Le Faucheur", "hiver", 131, [
		"11 4 | s4x11 c6x4", "4 0 | c1+4x2", "12 5 | Z5 z6 D8+4 e2+4 =1+2x2", "9 0 | m0+4x6 c3+7x3", "11 5 | t1 w5 i8 G10",
		"8 4 | ^1x6 =1+2x2 =5+4x2 e5+6 c1+3x2", "13 5 | D4+4 D8+4 r7 r9 Z11", "5 0 | c1+4x3", "10 5 | t2 V4 V5 G6 G7 v8",
		"26 4 | A3 Y17 =5+2x3 =18+2x3 e12+6 =11+4x3", "8 5 | K5"]],
	["monde4_1", "La mer de cendres", "cendres", 157, [
		"14 4 | s4x12 c7x4 z11", "4 0 | a2+6 c1+4x2", "10 5 | H2x5 =2+4x5 e5+5 p7 b9", "9 4 | c2x3 p4 D6+4", "9 0 | m0+4x6 a5+8 c3+7x3",
		"17 5 | t1 G2 p10 f12", "6 4 | ^1x4 =1+2x4 c1+3x4", "15 5 | H3x5 =3+4x5 =9+4x4 k11+5 i7 p9 p12 c5+5x3", "4 0 | c1+4x2 a2+6",
		"10 6 | t2 r5 r7 Z8", "8 0 | n1+3x4 n5+3x4 e3+8", "12 6 | V2 D4+4 w6 p9", "5 0 | c1+4x3 a2+6", "14 5 | d5 p4 p7 i10", "12 5 | f3 p5 e7+0 K10"]],
	["monde4_2", "Le ventre de l'Aurore", "vaisseau", 173, [
		"13 4 | c4x4 s3x13 L10x4", "9 4 | P1 p4 p6", "4 0 | c1+4x2 a2+6", "12 5 | s2x15 b4 b4+1 T7+5 i10", "11 5 | L1x4 c2x3 L5x4 c6x3 e9+0",
		"9 0 | m0+5x6 c3+8x3", "18 6 | t1 P3 p11 w14", "7 4 | =1+2x2 =4+4x2 ^1x5 e4+5", "14 5 | t1 G3 T5+5 L7x4 T10+5 p12", "4 0 | c1+4x2 a2+6",
		"16 4 | H1x5 =1+4x6 =7+4x3 =11+4x4 e13+5 ^6x3 p4 i11 p13 c3+5x4", "7 6 | P2 V3 i5", "10 0 | m0+5x3 m6+6x3 a5+9 c2+8x2 c7+9x2", "9 5 | v2 f5 p7",
		"13 4 | H2x5 =2+4x4 =6+6x3 =10+4x3 k7+7 i10+5 w6 p8 p10", "4 0 | c1+4x2", "11 5 | t1 L4x4 T7+5 p9", "12 5 | P2 w5 p7 i9 K10"]],
	["monde4_3", "Le cœur", "coeur", 191, [
		"12 4 | s4x14 c6x4 p10", "4 0 | c1+4x2", "12 5 | p5 p7 D9+4 e2+4 =1+2x2", "9 0 | m0+4x6 c3+7x3 a5+8", "13 5 | t1 L4x4 T7+5 L9x4 w11",
		"8 4 | ^1x6 =1+2x2 =5+4x2 e5+6 c1+3x2", "18 5 | t1 p12 i14", "5 0 | c1+4x3 a2+6", "11 5 | t2 V4 V5 G6 G7 v8 s9x16",
		"28 4 | A3 M14 =6+2x3 =18+2x3 e13+6 =12+4x3", "8 5 | K5"]],
	["survie", "Survie", "nuit", 149, [
		"3 15 |", "5 5 | c2x2", "30 4 | =3+2x4 =11+2x7 =22+2x4 =7+4x4 =18+4x4 =12+6x5 c13+7x3 d9 d20", "5 5 | c1x2", "3 15 |"]],
]

var ecraser := false
var refaire: Array = []  ## noms des niveaux à refaire, sans toucher aux autres
var _sol: Array[int] = []
var _hasard := RandomNumberGenerator.new()


func construire() -> void:
	for n in NIVEAUX:
		var chemin := "res://jeu/niveaux/%s.tscn" % n[0]
		if FileAccess.file_exists(chemin) and not ecraser and not n[0] in refaire:
			print("gardé : ", chemin)
			continue
		_un_niveau(n, chemin)
		print("créé  : ", chemin)


func _couche(nom: String, tuiles: TileSet, parent: Node) -> TileMapLayer:
	var c := TileMapLayer.new()
	c.name = nom
	c.tile_set = tuiles
	parent.add_child(c)
	return c


func _un_niveau(n: Array, chemin: String) -> void:
	_hasard.seed = n[3]
	var r := Node2D.new()
	r.name = "Niveau"
	r.set_script(load("res://jeu/scripts/%s.gd" % ("survie" if n[0] == "survie" else "niveau")))
	r.set("titre", n[1])
	r.add_child(Outil.fond(n[2]))
	var decor := Node2D.new()
	decor.name = "Decor"
	r.add_child(decor)
	var tuiles: TileSet = load("res://jeu/images/tuiles_%s.tres" % n[2])
	var terrain := _couche("Terrain", tuiles, r)
	var echelles := _couche("Echelles", tuiles, r)
	var pieges := _couche("Pieges", tuiles, r)
	var objets := Node2D.new()
	objets.name = "Objets"
	r.add_child(objets)
	var ennemis := Node2D.new()
	ennemis.name = "Ennemis"
	r.add_child(ennemis)
	_sol = []
	var occupe := {}
	var regle := RegEx.create_from_string("([A-Za-z=^])(\\d+)(?:\\+(\\d+))?(?:x(\\d+))?")
	for ligne: String in n[4]:
		var parts := ligne.split("|")
		var tete := parts[0].strip_edges().split(" ")
		var x0 := _sol.size()
		var h := int(tete[1])
		for i in int(tete[0]):
			_sol.append(h)
		var base := h if h > 0 else 0
		for m in regle.search_all(parts[1]):
			var code := m.get_string(1)
			var x := x0 + int(m.get_string(2))
			var alt := int(m.get_string(3))
			var l := maxi(1, int(m.get_string(4)))
			var y := RANGEES - 1 - base - alt
			match code:
				"=":
					for i in l:
						terrain.set_cell(Vector2i(x + i, y), 0, Vector2i(3, 1) if l == 1 else Vector2i(0 if i == 0 else (2 if i == l - 1 else 1), 1))
				"B":
					for i in l:
						terrain.set_cell(Vector2i(x + i, y), 0, Vector2i(5, 1))
						occupe[x + i] = true
				"H":
					for i in l:
						echelles.set_cell(Vector2i(x, y - i), 0, Vector2i(6, 1))
					occupe[x] = true
				"^":
					for i in l:
						pieges.set_cell(Vector2i(x + i, y), 0, Vector2i(7, 1))
						occupe[x + i] = true
				_:
					for i in (l if code == "c" else 1):
						_poser(code, x + i, y, l, objets, ennemis)
						if alt == 0:
							occupe[x + i] = true
	_terrain(terrain)
	_decorer(decor, n[2], occupe)
	var j: Node2D = load("res://jeu/scenes/soldat.tscn").instantiate()
	j.position = Vector2(2.5 * T, (RANGEES - _sol[2]) * T)
	r.add_child(j)
	r.add_child(Outil.ambiance(n[2]))
	Outil.sauver(r, chemin)


func _poser(code: String, x: int, y: int, l: int, objets: Node, ennemis: Node) -> void:
	var o: Node2D = load("res://jeu/scenes/%s.tscn" % CODES[code]).instantiate()
	var pied := Vector2((x + 0.5) * T, (y + 1) * T)
	if code in "cevgk":
		pied.y -= 30
	elif code == "s":
		o.set("texte", TEXTES[l][0])
		o.set("texte_tactile", TEXTES[l][1])
	elif code == "m":
		pied += Vector2(T, -T)
		o.set("deplacement", Vector2(l * T, 0))
		o.set("duree", maxf(1.8, l * 0.55))
	elif code == "n":
		pied += Vector2(T, -T)
		o.set("deplacement", Vector2(0, -l * T))
		o.set("duree", maxf(1.8, l * 0.6))
	elif code == "L":
		o.set("hauteur", l * T)
		o.set("decalage", fmod(x * 0.37, 3.0))
	o.position = pied
	var parent := ennemis if code in "zfriwXYDZpTM" else objets
	o.name = "Boss" if code in "XYM" else str(o.name) + str(parent.get_child_count() + 1)
	parent.add_child(o)


func _h(x: int) -> int:
	return _sol[x] if x >= 0 and x < _sol.size() else _sol[clampi(x, 0, _sol.size() - 1)]


func _terrain(t: TileMapLayer) -> void:
	for x in _sol.size():
		for k in _sol[x]:  # k = 0 tout en bas
			var haut := k == _sol[x] - 1
			var g := _h(x - 1) > k
			var d := _h(x + 1) > k
			var c := Vector2i(3, 0)
			if haut:
				c = [Vector2i(0, 0), Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)][_hasard.randi() % 6] if g and d else (Vector2i(1, 0) if not g else Vector2i(2, 0))
			elif not g:
				c = Vector2i(4, 0)
			elif not d:
				c = Vector2i(5, 0)
			elif _h(x - 1) == k + 1:
				c = Vector2i(6, 0)
			elif _h(x + 1) == k + 1:
				c = Vector2i(7, 0)
			if c == Vector2i(3, 0) and _hasard.randf() < 0.55:
				c = Vector2i(4 + _hasard.randi() % 4, 2)
			t.set_cell(Vector2i(x, RANGEES - 1 - k), 0, c)
	# Les cases du haut existent toujours, pour que la zone utile couvre tout le plan.


## Épaves, ruines et panneaux posés derrière l'action. [image, largeur en tuiles, rareté]
func _decorer(parent: Node, theme_decor: String, occupe: Dictionary) -> void:
	var choix: Array = [["epave_voiture", 3, 3], ["epave_bus", 4, 2], ["bloc_beton", 1, 3], ["gravats", 2, 4], ["lampadaire", 1, 3], ["panneau_radiation", 1, 3], ["panneau_pub", 3, 2], ["pneus", 1, 3], ["futs_toxiques", 1, 3], ["arbre_mort", 2, 2], ["mur_ecroule", 3, 3], ["barbeles", 2, 3]]
	match theme_decor:
		"cendres":
			choix = [["conteneur", 3, 4], ["conteneur2", 3, 4], ["ancre_navire", 2, 2], ["canot", 2, 3], ["gravats", 2, 2], ["futs_toxiques", 1, 3], ["pneus", 1, 2], ["barbeles", 2, 2], ["bloc_beton", 1, 2]]
		"vaisseau":
			choix = [["caisson", 1, 3], ["caisson_casse", 1, 4], ["console", 2, 4], ["tuyaux", 2, 4], ["gravats", 2, 1], ["futs_toxiques", 1, 2]]
		"coeur":
			choix = [["caisson_coeur", 1, 5], ["caisson_casse_coeur", 1, 3], ["console", 2, 3], ["tuyaux", 2, 2]]
	var x := 4
	var dernier := ""
	while x < _sol.size() - 4:
		var tirage := []
		for c in choix:
			if c[0] == dernier:
				continue
			var libre := true
			for i in range(-1 if c[1] > 1 else 0, c[1] + (1 if c[1] > 1 else 0)):
				var k := mini(x + i, _sol.size() - 1)
				if _sol[k] <= 0 or _sol[k] != _sol[x] or (occupe.has(k) and i >= 0 and i < c[1]):
					libre = false
					break
			if libre:
				for r in c[2]:
					tirage.append(c)
		if tirage.is_empty() or _hasard.randf() < 0.22:
			x += 1
			continue
		var p: Array = tirage[_hasard.randi() % tirage.size()]
		dernier = p[0]
		var tex: Texture2D = load("res://jeu/images/apo/%s.png" % p[0])
		var s := Sprite2D.new()
		s.name = "Decor%d" % (parent.get_child_count() + 1)
		s.texture = tex
		s.offset = Vector2(0, -tex.get_height() * 0.5)
		s.flip_h = _hasard.randf() < 0.5 and p[0] != "panneau_pub"
		s.position = Vector2((x + p[1] * 0.5) * T, (RANGEES - _sol[x]) * T + 2)
		s.modulate = {"ruines": Color(0.86, 0.8, 0.78), "nuit": Color(0.55, 0.72, 0.72), "hiver": Color(0.62, 0.74, 0.98), "cendres": Color(0.78, 0.73, 0.7), "vaisseau": Color(0.8, 0.86, 0.95), "coeur": Color(0.85, 0.85, 1.0)}[theme_decor]
		parent.add_child(s)
		x += p[1] + _hasard.randi() % 3
