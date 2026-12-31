extends Node
## Construit les SpriteFrames, le TileSet, les scènes d'objets et les niveaux.
##   godot --headless --path . res://jeu/outils/construire.tscn -- --ecraser
## Sans « --ecraser », les niveaux déjà présents (que tu as peut-être modifiés) sont gardés.

const R := "res://ressources_2d/"
const S := "res://jeu/scripts/"
const D := "res://jeu/scenes/"
const APO := "res://jeu/images/apo/"
const TITAN := R + "decors/terrains_titans/%s/Ancient_Titan_Remains_2D_Platformer_Tileset_%s.png"
const EXEC := R + "decors/terrains_execution/%s/Execution_Grounds_2D_Platformer_Tileset_%s.png"
const JOUEUR := 1
const OBJETS := 2
const ENNEMIS := 4
const MONDE := 8
const TRAVERSABLE := 16


func _ready() -> void:
	if "--monde3" in OS.get_cmdline_user_args():  # seulement les ajouts de la version 2.0, sans retoucher au reste
		_monde3()
		var m: Node = load("res://jeu/outils/niveaux.gd").new()
		m.refaire = ["monde3_1", "monde3_2", "monde3_3", "survie"]
		m.construire()
		m.free()
		get_tree().quit()
		return
	if "--monde4" in OS.get_cmdline_user_args():  # seulement le Cratère (version 3.0)
		_monde4()
		var m: Node = load("res://jeu/outils/niveaux.gd").new()
		m.refaire = ["monde4_1", "monde4_2", "monde4_3"]
		m.construire()
		m.free()
		get_tree().quit()
		return
	for d in ["images", "scenes", "niveaux", "interface"]:
		DirAccess.make_dir_recursive_absolute("res://jeu/" + d)
	var additif := CanvasItemMaterial.new()
	additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ResourceSaver.save(additif, "res://jeu/images/additif.tres")
	_theme()
	_projectiles()
	_objets()
	_joueur()
	_ennemis()
	_monde3()
	_monde4()
	_interfaces()
	_tuiles("ruines")
	_tuiles("nuit")
	var n: Node = load("res://jeu/outils/niveaux.gd").new()
	n.ecraser = "--ecraser" in OS.get_cmdline_user_args()
	n.construire()
	n.free()
	print("Construction terminée")
	get_tree().quit()


# --- Outils ------------------------------------------------------------------------
static func sauver(racine: Node, chemin: String) -> void:
	_posseder(racine, racine)
	var p := PackedScene.new()
	assert(p.pack(racine) == OK)
	assert(ResourceSaver.save(p, chemin) == OK)
	racine.free()


static func _posseder(n: Node, racine: Node) -> void:
	for e in n.get_children():
		e.owner = racine
		if e.scene_file_path == "":
			_posseder(e, racine)


func planches(dossier: String, cote: int, liste: Array, chemin: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for a in liste:  # [nom, fichier, images par seconde, boucle, (images choisies)]
		var tex: Texture2D = load(a[1] if a[1].begins_with("res://") else dossier + a[1] + ".png")
		sf.add_animation(a[0])
		sf.set_animation_speed(a[0], a[2])
		sf.set_animation_loop(a[0], a[3])
		var images: Array = a[4] if a.size() > 4 else range(tex.get_width() / cote)
		for i in images:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * cote, 0, cote, cote)
			sf.add_frame(a[0], at)
	ResourceSaver.save(sf, chemin)
	return load(chemin)


func forme(parent: Node, f: Shape2D, pos: Vector2, sens_unique := false) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	c.name = "Forme"
	c.shape = f
	c.position = pos
	c.one_way_collision = sens_unique
	parent.add_child(c)
	return c


func rect(l: float, h: float) -> RectangleShape2D:
	var r := RectangleShape2D.new()
	r.size = Vector2(l, h)
	return r


func image(parent: Node, tex: Texture2D, pos: Vector2, echelle := 0.5) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = "Image"
	s.texture = tex
	s.position = pos
	s.scale = Vector2.ONE * echelle
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(s)
	return s


func lueur(parent: Node, couleur: Color, pos: Vector2, taille: float, vacille: bool, force := 0.55) -> void:
	var l := Sprite2D.new()
	l.name = "Lueur"
	l.texture = load(APO + "lueur.png")
	l.material = load("res://jeu/images/additif.tres")
	l.modulate = Color(couleur, force)
	l.position = pos
	l.scale = Vector2.ONE * taille
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.set_script(load(S + "lueur.gd"))
	l.set("vacille", vacille)
	l.set("force", force)
	parent.add_child(l)


## Image en pixel art, affichée à sa taille réelle.
func pixel(parent: Node, nom: String, pos: Vector2, echelle := 1.0) -> Sprite2D:
	var i := image(parent, load(APO + nom + ".png"), pos, echelle)
	i.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return i


func perso(racine: Node2D, sf: SpriteFrames, centre_x: float, cote: int, echelle: float, bouche: Vector2, depart: StringName) -> Node2D:
	var v := Node2D.new()
	v.name = "Visuel"
	v.scale = Vector2.ONE * echelle
	racine.add_child(v)
	var a := AnimatedSprite2D.new()
	a.name = "Anim"
	a.sprite_frames = sf
	a.animation = depart
	a.centered = false
	a.position = Vector2(-centre_x, -cote)
	v.add_child(a)
	var b := Marker2D.new()
	b.name = "Bouche"
	b.position = bouche
	v.add_child(b)
	return v


# --- Personnages -------------------------------------------------------------------
func _joueur() -> void:
	var d := R + "joueur/soldat/Soldier_1/"
	const P := "res://jeu/images/poses_soldat.png"  # voir fabriquer_poses.py
	var sf := planches(d, 128, [
		["repos", "Idle", 7, true], ["course", "Run", 13, true], ["marche", "Walk", 9, true],
		["tir", "Shot_1", 14, true], ["montee", P, 8, false, [1, 2]], ["sommet", P, 8, false, [3]], ["chute", P, 7, true, [4, 5]], ["atterrissage", P, 12, false, [6, 7]], ["boule", P, 8, true, [8]], ["tir_montee", P, 8, true, [9]], ["tir_chute", P, 8, true, [10]], ["echelle", P, 8, true, range(12, 20)], ["recul_tir", "res://jeu/images/recul_soldat.png", 11, true], ["grenade", "Grenade", 14, false, [5, 6, 7, 8]],
		["frappe", "Attack", 13, false], ["recharge", "Recharge", 13, false], ["touche", "Hurt", 12, false], ["mort", "Dead", 6, false]], "res://jeu/images/soldat.tres")
	# Les autres soldats de l'unité (cinématiques)
	for k in [2, 3]:
		planches(R + "joueur/soldat/Soldier_%d/" % k, 128, [["repos", "Idle", 7, true], ["marche", "Walk", 9, true], ["course", "Run", 12, true]], "res://jeu/images/soldat%d.tres" % k)
	var j := CharacterBody2D.new()
	j.name = "Joueur"
	j.set_script(load(S + "joueur_soldat.gd"))
	j.collision_layer = JOUEUR
	j.collision_mask = MONDE | TRAVERSABLE
	j.floor_snap_length = 6.0
	j.z_index = 2
	var c := CapsuleShape2D.new()
	c.radius = 13
	c.height = 58
	forme(j, c, Vector2(0, -29))
	var v := perso(j, sf, 57, 128, 1.0, Vector2(34, -39), &"repos")
	var mat := ShaderMaterial.new()
	mat.shader = load(S + "contour.gdshader")
	v.get_node("Anim").material = mat
	var e := AnimatedSprite2D.new()
	e.name = "Eclat"
	e.sprite_frames = load(R + "effets/tirs/muzzle_flash_spriteframes.tres")
	e.animation = &"jaune"
	e.position = Vector2(42, -39)
	v.add_child(e)
	var p := Area2D.new()
	p.name = "Pieds"
	p.collision_layer = 0
	p.collision_mask = ENNEMIS
	j.add_child(p)
	forme(p, rect(30, 16), Vector2(0, 4))
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.position = Vector2(0, -60)
	cam.zoom = Vector2.ONE * 1.3
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.drag_horizontal_enabled = false
	j.add_child(cam)
	sauver(j, D + "soldat.tscn")


func _un_ennemi(nom: String, script: String, sf: SpriteFrames, cx: float, cote: int, echelle: float, boite: Vector2, bouche: Vector2, props: Dictionary) -> void:
	var e := CharacterBody2D.new()
	e.name = nom.capitalize().replace(" ", "")
	e.set_script(load(S + script + ".gd"))
	e.collision_layer = ENNEMIS
	e.collision_mask = MONDE | TRAVERSABLE
	forme(e, rect(boite.x, boite.y), Vector2(0, -boite.y / 2))
	perso(e, sf, cx, cote, echelle, bouche, &"repos")
	e.set("hauteur", boite.y)
	e.add_to_group("ennemis", true)
	for k in props:
		e.set(k, props[k])
	sauver(e, D + nom + ".tscn")


func _ennemis() -> void:
	var z := R + "ennemis/zombies/"
	var r := R + "ennemis/robots/"
	var homme := planches(z + "Zombie Man/", 96, [["repos", "Idle", 7, true], ["marche", "Walk", 8, true], ["course", "Run", 11, true], ["attaque", "Attack_1", 9, false], ["touche", "Hurt", 12, false], ["mort", "Dead", 8, false]], "res://jeu/images/zombie_homme.tres")
	_un_ennemi("zombie_homme", "ennemi", homme, 50, 96, 1.0, Vector2(26, 58), Vector2(20, -40), {"vie": 4, "degats": 15, "vitesse_poursuite": 115.0})
	var femme := planches(z + "Zombie Woman/", 96, [["repos", "Idle", 6, true], ["marche", "Walk", 8, true], ["course", "Run", 12, true], ["attaque", "Attack_1", 9, false], ["touche", "Hurt", 12, false], ["mort", "Dead", 8, false]], "res://jeu/images/zombie_femme.tres")
	_un_ennemi("zombie_femme", "ennemi", femme, 48, 96, 1.0, Vector2(26, 58), Vector2(20, -40), {"vie": 3, "degats": 12, "vitesse": 65.0, "vitesse_poursuite": 165.0, "delai_attaque": 1.1})
	var sauvage := planches(z + "Wild Zombie/", 96, [["repos", "Idle", 8, true], ["marche", "Walk", 10, true], ["course", "Run", 13, true], ["attaque", "Attack_1", 10, false], ["touche", "Hurt", 14, false], ["saut", "Jump", 11, false], ["mort", "Dead", 9, false]], "res://jeu/images/zombie_sauvage.tres")
	_un_ennemi("zombie_sauvage", "ennemi", sauvage, 48, 96, 1.0, Vector2(40, 48), Vector2(20, -20), {"vie": 3, "degats": 14, "bondit": true, "vitesse": 80.0, "vitesse_poursuite": 205.0, "portee_vue": 380.0, "delai_attaque": 1.0})
	var fant := planches(r + "Infantryman/", 128, [["repos", "Idle", 7, true], ["marche", "Walk", 8, true], ["course", "Walk", 11, true], ["attaque", "Shot_1", 13, false], ["touche", "Hurt", 14, false], ["mort", "Dead", 8, false]], "res://jeu/images/robot_fantassin.tres")
	_un_ennemi("robot_fantassin", "ennemi", fant, 60, 128, 1.0, Vector2(26, 66), Vector2(34, -51), {"vie": 5, "degats": 10, "rafale": 2, "tireur": true, "portee_vue": 430.0, "portee_attaque": 370.0, "vitesse_poursuite": 80.0, "delai_attaque": 1.4, "image_du_coup": 9, "robot": true, "pieces": 2})
	var lame := planches(r + "Swordsman/", 128, [["repos", "Idle", 9, true], ["marche", "Idle", 9, true], ["course", "Idle", 14, true], ["attaque", "Attack_1", 10, false], ["touche", "Hurt", 14, false], ["mort", "Dead", 8, false]], "res://jeu/images/robot_lame.tres")
	_un_ennemi("robot_lame", "ennemi", lame, 60, 128, 1.0, Vector2(30, 62), Vector2(30, -40), {"vie": 6, "degats": 22, "garde_max": 4, "vitesse": 75.0, "vitesse_poursuite": 150.0, "portee_attaque": 62.0, "robot": true, "pieces": 3, "delai_attaque": 1.2})
	var des := planches(r + "Destroyer/", 128, [["repos", "Idle", 6, true], ["marche", "Walk", 9, true], ["course", "Walk", 12, true], ["attaque", "Shot_1", 14, false], ["charge", "Attack_1", 5, true], ["frappe", "Attack_2", 6, false], ["touche", "Hurt", 12, false], ["mort", "Dead", 6, false]], "res://jeu/images/robot_destructeur.tres")
	_un_ennemi("boss_destructeur", "boss_destructeur", des, 62, 128, 1.9, Vector2(56, 140), Vector2(44, -65), {"vie": 110, "degats": 14, "peut_elite": false, "vitesse": 90.0, "robot": true, "pieces": 15, "image_du_coup": 5, "tireur": true, "scene_renfort": load(D + "zombie_femme.tscn")})


## Version 2.0 : drone, zombie instable, Faucheur et tuiles d'hiver.
func _monde3() -> void:
	_tuiles("hiver")
	const DR := "res://jeu/images/drone.png"  # voir fabriquer_monde3.py
	var dr := planches("", 64, [["repos", DR, 14, true, [0, 1, 2, 3]], ["marche", DR, 16, true, [0, 1, 2, 3]], ["course", DR, 20, true, [0, 1, 2, 3]], ["attaque", DR, 10, false, [4, 5, 6]], ["touche", DR, 12, false, [7, 8]], ["mort", DR, 10, false, [9, 10, 11, 9, 10, 11]]], "res://jeu/images/drone.tres")
	_un_ennemi("drone", "drone", dr, 32, 50, 1.15, Vector2(40, 32), Vector2(16, -14), {"vie": 4, "degats": 12, "vitesse": 60.0, "vitesse_poursuite": 170.0, "portee_vue": 560.0, "portee_attaque": 440.0, "delai_attaque": 1.7, "robot": true, "pieces": 3, "peut_elite": false})
	var homme: SpriteFrames = load("res://jeu/images/zombie_homme.tres")
	_un_ennemi("zombie_instable", "zombie_instable", homme, 50, 96, 1.0, Vector2(28, 58), Vector2(20, -40), {"vie": 3, "degats": 10, "vitesse": 70.0, "vitesse_poursuite": 190.0, "portee_vue": 400.0, "pieces": 2, "peut_elite": false})
	const F := "res://jeu/images/faucheur.png"
	var fa := planches("", 128, [["repos", F, 8, true, range(0, 5)], ["marche", F, 13, true, range(0, 5)], ["course", F, 14, true, range(0, 5)], ["arme", F, 10, false, [5, 6]], ["ruee", F, 12, true, [9, 15]], ["attaque", F, 14, false, [6, 7, 8, 9]], ["lancer", F, 12, false, [11, 12, 12, 14, 15]], ["touche", F, 9, true, [17, 18, 19]], ["mort", F, 5, false, [20, 21, 22, 23]]], "res://jeu/images/robot_faucheur.tres")
	_un_ennemi("boss_faucheur", "boss_faucheur", fa, 62, 128, 1.75, Vector2(44, 112), Vector2(40, -36), {"vie": 130, "degats": 12, "peut_elite": false, "vitesse": 150.0, "robot": true, "pieces": 20, "tireur": true, "garde_max": 8, "nom_boss": "LE FAUCHEUR", "scene_renfort": load(D + "drone.tscn")})


## Version 3.0 : le Cratère (passager, tourelle, MÈRE, porte, laser, anneau). Images : fabriquer_monde4.py.
func _monde4() -> void:
	for t in ["cendres", "vaisseau", "coeur"]:
		_tuiles(t)
	const P := "res://jeu/images/passager.png"
	var pa := planches("", 96, [["repos", P, 7, true, range(0, 8)], ["marche", P, 8, true, range(8, 16)], ["course", P, 12, true, range(16, 23)], ["attaque", P, 10, false, range(23, 28)], ["touche", P, 12, false, range(28, 31)], ["mort", P, 8, false, range(31, 36)]], "res://jeu/images/passager.tres")
	_un_ennemi("passager", "passager", pa, 50, 96, 1.0, Vector2(26, 58), Vector2(20, -40), {"vie": 5, "degats": 16, "vitesse": 60.0, "vitesse_poursuite": 135.0, "portee_vue": 400.0, "delai_attaque": 1.1, "pieces": 2})
	const TO := "res://jeu/images/tourelle.png"
	var to := planches("", 64, [["repos", TO, 4, true, [0, 1, 2, 3]], ["marche", TO, 4, true, [0, 1, 2, 3]], ["course", TO, 4, true, [0, 1, 2, 3]], ["attaque", TO, 10, false, [4, 5, 6]], ["touche", TO, 12, false, [7, 8]], ["mort", TO, 10, false, [9, 10, 11, 9, 10, 11]]], "res://jeu/images/tourelle.tres")
	_un_ennemi("tourelle", "tourelle", to, 32, 64, 1.15, Vector2(42, 56), Vector2(0, -26), {"vie": 6, "degats": 11, "rafale": 3, "portee_vue": 520.0, "delai_attaque": 1.9, "robot": true, "pieces": 3, "peut_elite": false})
	const M := "res://jeu/images/mere.png"
	var me := planches("", 192, [["repos", M, 8, true, range(0, 6)], ["marche", M, 8, true, range(0, 6)], ["course", M, 8, true, range(0, 6)], ["attaque", M, 12, false, [6, 7, 8]], ["charge", M, 14, true, [6, 7, 8]], ["touche", M, 8, true, [9, 0, 10, 3]], ["mort", M, 5, false, [11, 12, 13, 11, 12, 13, 11, 12]]], "res://jeu/images/mere.tres")
	_un_ennemi("boss_mere", "boss_mere", me, 96, 192, 1.1, Vector2(118, 160), Vector2(0, -98), {"vie": 210, "degats": 13, "peut_elite": false, "robot": true, "pieces": 30, "nom_boss": "MÈRE", "musique": "mere"})
	for nom in ["porte", "laser", "ancre"]:
		var n: Node2D = {"porte": StaticBody2D, "laser": Area2D, "ancre": Node2D}[nom].new()
		n.name = nom.capitalize()
		n.set_script(load(S + nom + ".gd"))
		sauver(n, D + nom + ".tscn")


# --- Projectiles ---------------------------------------------------------------------
func _projectiles() -> void:
	for t in [["balle", "effets/projectiles/sprites/balle_fusil_sprite.png", ENNEMIS | MONDE, 820.0, 0.75, Vector2(18, 6)], ["tir_robot", "ennemis/robots/Infantryman/Charge_1.png", JOUEUR | MONDE, 330.0, 2.4, Vector2(16, 8)]]:
		var b := Area2D.new()
		b.name = t[0].capitalize().replace(" ", "")
		b.set_script(load(S + "projectile.gd"))
		b.collision_layer = 0
		b.collision_mask = t[2]
		b.set("vitesse", t[3])
		b.set("duree", t[4])
		if t[0] == "tir_robot":
			b.set("impact", &"electrique")
		forme(b, rect(t[5].x, t[5].y), Vector2.ZERO)
		var s := image(b, load(R + t[1]), Vector2.ZERO, 1.0)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if t[0] == "tir_robot":
			s.region_enabled = true
			s.region_rect = Rect2(7, 11, 16, 11)
			s.scale = Vector2.ONE * 1.7
		lueur(b, Color(1.0, 0.7, 0.3) if t[0] == "balle" else Color(0.3, 0.9, 1.0), Vector2.ZERO, 0.45 if t[0] == "balle" else 0.75, false, 0.8)
		b.z_index = 3
		sauver(b, D + t[0] + ".tscn")
	var g := CharacterBody2D.new()
	g.name = "Grenade"
	g.set_script(load(S + "grenade.gd"))
	g.collision_layer = 0
	g.collision_mask = ENNEMIS | MONDE | TRAVERSABLE
	var c := CircleShape2D.new()
	c.radius = 7
	forme(g, c, Vector2.ZERO)
	image(g, load(R + "effets/projectiles/sprites/grenade_sprite.png"), Vector2.ZERO, 1.4).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sauver(g, D + "grenade.tscn")


# --- Objets ---------------------------------------------------------------------------
func _zone(nom: String, script: String, f: Shape2D, pos: Vector2) -> Area2D:
	var a := Area2D.new()
	a.name = nom
	a.set_script(load(S + script + ".gd"))
	a.collision_layer = OBJETS
	a.collision_mask = JOUEUR
	forme(a, f, pos)
	return a


func _objets() -> void:
	var rond := CircleShape2D.new()
	rond.radius = 24
	# Pièce animée
	var sf := SpriteFrames.new()
	sf.set_animation_speed(&"default", 10)
	for i in 6:
		var im := AtlasTexture.new()
		im.atlas = load(APO + "ferraille.png")
		im.region = Rect2(i * 32, 0, 32, 32)
		sf.add_frame(&"default", im)
	ResourceSaver.save(sf, "res://jeu/images/piece.tres")
	var p := _zone("Piece", "ramassable", rond, Vector2.ZERO)
	var a := AnimatedSprite2D.new()
	a.name = "Image"
	a.sprite_frames = load("res://jeu/images/piece.tres")
	p.add_child(a)
	sauver(p, D + "piece.tscn")
	for o in [["etoile", 1, APO + "plaque_identite.png", 1.0], ["coeur", 2, APO + "trousse.png", 1.0], ["grenades", 3, APO + "boite_grenades.png", 1.0], ["cle", 4, APO + "carte.png", 1.0], ["munitions", 5, APO + "munitions.png", 1.0]]:
		var n := _zone(o[0].capitalize(), "ramassable", rond, Vector2.ZERO)
		n.set("genre", o[1])
		if o[0] in ["etoile", "cle"]:
			lueur(n, Color(1.0, 0.8, 0.35), Vector2.ZERO, 1.5, false, 0.6)
		var dessin := image(n, load(o[2]), Vector2.ZERO, o[3])
		dessin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sauver(n, D + o[0] + ".tscn")
	# Caisses et baril
	for o in [["caisse", APO + "caisse.png", 1.0, ""], ["caisse_coeur", APO + "caisse_soin.png", 1.0, "coeur"], ["caisse_grenades", APO + "caisse_grenades.png", 1.0, "grenades"], ["baril_explosif", APO + "baril.png", 1.0, ""]]:
		var b := StaticBody2D.new()
		b.name = o[0].capitalize().replace(" ", "")
		b.set_script(load(S + "destructible.gd"))
		b.collision_layer = MONDE
		b.collision_mask = 0
		if o[3]:
			b.set("contenu", load(D + o[3] + ".tscn"))
		if o[0] == "baril_explosif":
			b.set("explosif", true)
			b.set("vie", 1)
			forme(b, rect(40, 56), Vector2(0, -28))
			var s := image(b, load(o[1]), Vector2(0, -30), o[2])
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		else:
			forme(b, rect(58, 60), Vector2(0, -30))
			image(b, load(o[1]), Vector2(0, -30), o[2]).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sauver(b, D + o[0] + ".tscn")
	# Point de contrôle, coffre, panneau
	var f := _zone("PointControle", "point_controle", rect(70, 200), Vector2(0, -100))
	lueur(f, Color(1.0, 0.55, 0.2), Vector2(0, -58), 3.4, true, 0.6)
	var fl := AnimatedSprite2D.new()
	fl.name = "Flamme"
	fl.sprite_frames = load(R + "effets/explosions/explosions_spriteframes.tres")
	fl.animation = &"feu"
	fl.position = Vector2(0, -66)
	fl.scale = Vector2.ONE * 0.62
	f.add_child(fl)
	pixel(f, "bidon", Vector2(0, -23))
	sauver(f, D + "point_controle.tscn")
	var k := _zone("Coffre", "coffre", rect(70, 60), Vector2(0, -30))
	k.set("image_ouvert", load(APO + "coffre_ouvert.png"))
	lueur(k, Color(1.0, 0.75, 0.3), Vector2(0, -36), 2.2, false, 0.4)
	pixel(k, "coffre_ferme", Vector2(0, -41))
	sauver(k, D + "coffre.tscn")
	var pn := _zone("Panneau", "panneau", rect(130, 130), Vector2(0, -65))
	pixel(pn, "panneau_aide", Vector2(0, -35))
	sauver(pn, D + "panneau.tscn")
	sauver(_zone("DeclencheurBoss", "declencheur_boss", rect(40, 900), Vector2(0, -400)), D + "declencheur_boss.tscn")
	# Plateforme mobile (3 tuiles)
	var m := AnimatableBody2D.new()
	m.name = "PlateformeMobile"
	m.set_script(load(S + "plateforme_mobile.gd"))
	m.collision_layer = TRAVERSABLE
	m.collision_mask = 0
	forme(m, rect(180, 20), Vector2(0, 14), true)
	for i in 3:
		var s := image(m, load(APO + "atlas_ruines.png"), Vector2((i - 1) * 60, 32), 1.0)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.region_enabled = true
		s.region_rect = Rect2(i * 64 + (0 if i == 0 else 4 if i == 2 else 2), 64, 60, 64)
		s.name = "Image%d" % i
	sauver(m, D + "plateforme_mobile.tscn")


# --- Tuiles ----------------------------------------------------------------------------
func _tuiles(nom: String) -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(64, 64)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, MONDE)
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(1, TRAVERSABLE)
	ts.set_physics_layer_collision_mask(1, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load(APO + "atlas_%s.png" % nom)
	src.texture_region_size = Vector2i(64, 64)
	ts.add_source(src, 0)
	for i in 24:  # 16 à 23 : variantes du sol
		var c := Vector2i(i % 8, i / 8)
		src.create_tile(c)
		if i in [14, 15]:
			continue  # échelle et piques : pas de collision, gérées par niveau.gd
		var td := src.get_tile_data(c, 0)
		var couche := 1 if i in [8, 9, 10] else 0
		td.add_collision_polygon(couche)
		var bas := 14.0 if couche == 1 else 32.0
		td.set_collision_polygon_points(couche, 0, PackedVector2Array([Vector2(-32, -28), Vector2(32, -28), Vector2(32, bas), Vector2(-32, bas)] if couche == 1 else [Vector2(-32, -32), Vector2(32, -32), Vector2(32, 32), Vector2(-32, 32)]))
		if couche == 1:
			td.set_collision_polygon_one_way(couche, 0, true)
	ResourceSaver.save(ts, "res://jeu/images/tuiles_%s.tres" % nom)


# --- Interface ---------------------------------------------------------------------------
func _cadre(fond: Color, bord: Color, ep := 3, marge := 12.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(ep)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(marge)
	return s


func _plaque(nom: String, marge := 14.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(APO + "plaque_%s.png" % nom)
	s.set_texture_margin_all(18)
	s.set_content_margin_all(marge)
	return s


func _theme() -> void:
	var police := FontVariation.new()
	police.base_font = load("res://jeu/interface/Rubik.ttf")
	police.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	var t := Theme.new()
	t.default_font = police
	t.default_font_size = 26
	var o := Color(0.72, 0.52, 0.18)
	t.set_font("font", "Button", load("res://jeu/interface/BlackOpsOne-Regular.ttf"))
	t.set_stylebox("normal", "Button", _plaque("normal"))
	t.set_stylebox("hover", "Button", _plaque("survol"))
	t.set_stylebox("pressed", "Button", _plaque("appui"))
	t.set_stylebox("disabled", "Button", _plaque("bloque"))
	var foc := _cadre(Color.TRANSPARENT, Color(1, 0.88, 0.5), 4)
	foc.draw_center = false
	t.set_stylebox("focus", "Button", foc)
	t.set_color("font_color", "Button", Color(1, 0.92, 0.75))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.45, 0.4))
	t.set_stylebox("panel", "PanelContainer", _plaque("cadre", 26.0))
	t.set_color("font_outline_color", "Label", Color(0.07, 0.05, 0.03))
	t.set_constant("outline_size", "Label", 8)
	t.set_stylebox("background", "ProgressBar", _cadre(Color(0.1, 0.05, 0.05, 0.9), o, 2, 2.0))
	t.set_stylebox("fill", "ProgressBar", _cadre(Color(0.8, 0.2, 0.14), Color(0.95, 0.4, 0.25), 1, 0.0))
	var rail := _cadre(Color(0.22, 0.18, 0.13), o, 2, 6.0)
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", _cadre(Color(0.85, 0.62, 0.22), o, 2, 6.0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _cadre(Color(0.95, 0.74, 0.3), o, 2, 6.0))
	ResourceSaver.save(t, "res://jeu/interface/theme.tres")


func _interfaces() -> void:
	var h := CanvasLayer.new()
	h.name = "HUD"
	h.set_script(load(S + "hud.gd"))
	sauver(h, "res://jeu/interface/hud.tscn")
	var ci := Control.new()
	ci.name = "Cinematique"
	ci.set_anchors_preset(Control.PRESET_FULL_RECT)
	ci.set_script(load(S + "cinematique.gd"))
	sauver(ci, "res://jeu/interface/cinematique.tscn")
	var m := Control.new()
	m.name = "Menu"
	m.set_script(load(S + "menu.gd"))
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(fond("ruines"))
	var sol := TextureRect.new()
	sol.name = "Sol"
	var bande := AtlasTexture.new()  # sol du menu : 4 tuiles de route
	bande.atlas = load(APO + "atlas_ruines.png")
	bande.region = Rect2(0, 128, 256, 64)
	sol.texture = bande
	sol.scale = Vector2.ONE * 2.0
	sol.stretch_mode = TextureRect.STRETCH_TILE
	sol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(sol)
	var a := AnimatedSprite2D.new()
	a.name = "Soldat"
	a.sprite_frames = load("res://jeu/images/soldat.tres")
	a.animation = &"course"
	a.centered = false
	a.offset = Vector2(-57, -128)
	a.scale = Vector2.ONE * 3.0
	m.add_child(a)
	var am := ambiance("ruines")
	am.layer = -1
	m.add_child(am)
	sauver(m, "res://jeu/interface/menu.tscn")


static func fond(theme_decor: String) -> CanvasLayer:
	var f := CanvasLayer.new()
	f.name = "Fond"
	f.layer = -10
	f.set_script(load(S + "fond.gd"))
	var images: Array[Texture2D] = []
	for i in 4:
		images.append(load(APO + "fond_%s_%d.png" % [theme_decor, i]))
	f.set("images", images)
	var c := Control.new()
	c.name = "Dessin"
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(c)
	return f


static func ambiance(theme_decor: String) -> CanvasLayer:
	var a := CanvasLayer.new()
	a.name = "Ambiance"
	a.layer = 5
	a.set_script(load(S + "ambiance.gd"))
	if theme_decor == "nuit":
		a.set("couleur_brume", Color(0.45, 0.95, 0.6, 0.15))
		a.set("couleur_cendres", Color(0.7, 1.0, 0.55, 0.7))
		a.set("braises", false)
	elif theme_decor == "hiver":
		a.set("couleur_brume", Color(0.75, 0.86, 1.0, 0.2))
		a.set("braises", false)
		a.set("meteo", "neige")
	elif theme_decor == "cendres":
		a.set("couleur_brume", Color(0.85, 0.72, 0.58, 0.28))
		a.set("couleur_cendres", Color(0.85, 0.8, 0.74, 0.8))
		a.set("meteo", "cendres")
	elif theme_decor in ["vaisseau", "coeur"]:
		a.set("couleur_brume", Color(0.5, 0.75, 1.0, 0.1))
		a.set("couleur_cendres", Color(0.6, 0.85, 1.0, 0.4))
		a.set("braises", false)
		a.set("meteo", "aucune")
		a.set_meta("sombre", true)  # lampe torche
	return a
