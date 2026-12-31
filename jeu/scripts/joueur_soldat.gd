class_name JoueurSoldat
extends CharacterBody2D
## Le soldat : course, double saut, échelles, trois armes, baïonnette, esquive, grenades et fureur.

signal vie_changee(vie: int)
signal grenades_changees(nb: int)
signal mort
signal arme_changee
signal fureur_changee

var BALLE: PackedScene = load("res://jeu/scenes/balle.tscn")
var GRENADE: PackedScene = load("res://jeu/scenes/grenade.tscn")
const FOULEE := 82.0  ## pixels entre deux pas
const BALAYAGE := preload("res://jeu/scripts/balayage.gd")
const DUREE_SALTO := 0.4
const COUCHE_TRAVERSABLE := 5

@export_group("Déplacement")
@export var vitesse := 270.0
@export var vitesse_recul := 175.0  ## à reculons, en tirant
@export var acceleration := 2200.0
@export var gravite := 1800.0
@export var force_saut := 740.0
@export var force_double_saut := 640.0
@export var vitesse_echelle := 190.0
@export_group("Combat")
@export var vie_max := 100
@export var grenades_max := 6
@export var vitesse_esquive := 560.0
@export var duree_esquive := 0.27
@export var repos_esquive := 0.65
@export var duree_fureur := 6.0

var vie := 100
var grenades := 3
var regard := 1.0
var actif := true
var invulnerable := 0.0
var sur_echelle := false
var derniere_position_sure := Vector2.ZERO

# Réglés par l'atelier
var chargeur_max := Armes.CHARGEUR
var duree_recharge := Armes.RECHARGE
var munitions_max := [0, Armes.LISTE[1].max, Armes.LISTE[2].max]
var plombs := 0
var degats_plasma := 0
var degats_lame := 0
var rayon_grenade := 1.0

var arme := 0
var chargeur := Armes.CHARGEUR
var munitions := [0, 0, 0]
var disponibles := [true, true, false]
var fureur := 0.0  ## 0 à 100
var en_fureur := 0.0

var _recharge := 0.0
var _esquive := 0.0
var _attente_esquive := 0.0
var _esquive_air := true
var _parfaite := false
var _fantome := 0.0
var _sens_esquive := 1.0
var _coup := 0
var _suite_coup := 0.0
var _attente_frappe := 0.0
var _pose_frappe := 0.0
var _aura: Sprite2D
var _etire := Vector2.ONE  ## écrasement / étirement du dessin
var _salto := 0.0
var _pose_sol := 0.0
var _au_sol := true
var _foulee := 0.0  ## distance parcourue depuis le dernier bruit de pas
var _coyote := 0.0
var _tampon_saut := 0.0
var _double_saut := true
var _attente_tir := 0.0
var _pose_tir := 0.0
var _pose_grenade := 0.0
var _recul := 0.0
var _traverse := 0.0
var _souris_tir := false
var _feu_tenu := false   ## tir maintenu : le regard est verrouillé
var _pas := -1
var _recule := false     ## marche à reculons en tirant
var _regard_roulade := 0.0  ## regard à reprendre après une roulade en arrière

var tech: Techniques     ## coup montant, plongeon, fente, exécution, contre, harpon, Déluge

@onready var visuel: Node2D = $Visuel
@onready var anim: AnimatedSprite2D = $Visuel/Anim
@onready var eclat: AnimatedSprite2D = $Visuel/Eclat
@onready var bouche: Marker2D = $Visuel/Bouche


func _ready() -> void:
	vie = vie_max
	derniere_position_sure = global_position
	eclat.visible = false
	eclat.animation_finished.connect(func(): eclat.visible = false)
	_aura = Sprite2D.new()
	_aura.texture = Niveau.LUEUR
	_aura.material = Niveau.ADDITIF
	_aura.modulate = Color(1.0, 0.35, 0.12, 0.0)
	_aura.position = Vector2(0, -32)
	_aura.scale = Vector2.ONE * 1.5
	_aura.show_behind_parent = true
	add_child(_aura)
	tech = Techniques.new()
	tech.name = "Techniques"
	tech.j = self
	add_child(tech)


## Appelé par le niveau : donne les armes prévues à ce stade du jeu.
func equiper(numero: int) -> void:
	for i in Armes.LISTE.size():
		disponibles[i] = numero >= Armes.LISTE[i].niveau
		munitions[i] = Armes.LISTE[i].depart if disponibles[i] else 0
	arme_changee.emit()


func _unhandled_input(event: InputEvent) -> void:
	# Souris (PC) : clic gauche = tirer, clic droit = grenade. Le tactile a ses propres boutons.
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_souris_tir = event.pressed
		elif event.pressed and actif:
			match event.button_index:
				MOUSE_BUTTON_RIGHT:
					_lancer_grenade()
				MOUSE_BUTTON_MIDDLE:
					_frapper()
				MOUSE_BUTTON_WHEEL_UP:
					changer_arme(-1)
				MOUSE_BUTTON_WHEEL_DOWN:
					changer_arme(1)


func _physics_process(delta: float) -> void:
	_minuteries(delta)
	if not actif:
		_salto = 0.0
		_tourner(0.0)
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.y = minf(velocity.y + gravite * delta, 900.0)
		move_and_slide()
		return

	if tech.avancer(delta):  # une technique dirige le soldat
		tech.maintenir(delta)
		return

	# Ces trois-là marchent même en pleine esquive.
	if Input.is_action_just_pressed("arme"):
		changer_arme(1)
	if Input.is_action_just_pressed("recharger"):
		_recharger()
	if Input.is_action_just_pressed("fureur"):
		if en_fureur > 0.0:
			tech.deluge()
		else:
			declencher_fureur()
	if _esquive > 0.0:
		_rouler(delta)
		return

	var direction := Input.get_axis("move_left", "move_right")
	var vertical := Input.get_axis("move_up", "move_down")
	var niveau := Partie.niveau
	var echelle_ici := niveau.echelle_en(global_position + Vector2(0, -6))
	var echelle_dessous := niveau.echelle_en(global_position + Vector2(0, 10))
	var saut_demande := Input.is_action_just_pressed("sauter")

	# Tir maintenu : on garde le regard, donc aller à l'opposé fait reculer sans tourner le dos.
	var feu := _feu()
	if _regard_roulade != 0.0:
		if feu:
			regard = _regard_roulade
			_feu_tenu = true
		_regard_roulade = 0.0
	if absf(direction) > 0.1 and (sur_echelle or not (feu and _feu_tenu)):
		regard = signf(direction)
	_feu_tenu = feu
	_recule = feu and not sur_echelle and direction * regard < -0.1

	# --- Échelles ---
	if not sur_echelle:
		if (vertical < -0.4 and echelle_ici) or (vertical > 0.4 and echelle_dessous and is_on_floor() and _sur_traversable()):
			sur_echelle = true
	if sur_echelle and not (echelle_ici or echelle_dessous):
		sur_echelle = false
	if not sur_echelle and Input.is_action_just_pressed("move_up") and not echelle_ici:
		saut_demande = true

	if saut_demande:
		_tampon_saut = 0.12

	if sur_echelle:
		_double_saut = true
		velocity = Vector2(direction * vitesse * 0.45, vertical * vitesse_echelle)
		if absf(vertical) > 0.2 and absf(direction) < 0.2:
			global_position.x = move_toward(global_position.x, niveau.centre_colonne(global_position.x), 160.0 * delta)
		if vertical < 0.0 and not echelle_ici:
			sur_echelle = false
			velocity.y = -260.0
		if _tampon_saut > 0.0:
			sur_echelle = false
			_sauter(force_saut * 0.8, "saut")
		if vertical > 0.2 and is_on_floor() and not echelle_dessous:
			sur_echelle = false
	else:
		if _recul > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		else:
			var allure := vitesse_recul if _recule and is_on_floor() else vitesse
			velocity.x = move_toward(velocity.x, direction * allure, acceleration * delta)
		velocity.y = minf(velocity.y + gravite * delta, 900.0)
		if is_on_floor():
			_coyote = 0.1
			_double_saut = true
			_esquive_air = true
		if _tampon_saut > 0.0:
			if vertical > 0.5 and is_on_floor() and _sur_traversable():
				_tampon_saut = 0.0
				_traverse = 0.25
			elif _coyote > 0.0:
				_sauter(force_saut, "saut")
			elif _double_saut:
				_double_saut = false
				_sauter(force_double_saut, "double_saut")
				_salto = DUREE_SALTO
				_fantome = 0.0
				niveau.effet_impact(global_position, &"poussiere")
		# Saut plus court si on relâche tôt.
		if velocity.y < -260.0 and not _saut_maintenu():
			velocity.y += gravite * 1.4 * delta

	set_collision_mask_value(COUCHE_TRAVERSABLE, _traverse <= 0.0 and not (sur_echelle and vertical > 0.0))

	visuel.scale = Vector2(regard, 1.0) * _etire

	if feu and _attente_tir <= 0.0 and _pose_grenade <= 0.0 and _pose_frappe <= 0.0:
		_tirer()
	if Input.is_action_just_pressed("grenade"):
		_lancer_grenade()
	if Input.is_action_just_pressed("frappe"):
		_frapper(vertical)
	elif _pose_frappe > 0.0:
		_renvoyer_tirs()
	tech.maintenir(delta)
	if Input.is_action_just_pressed("harpon"):
		tech.harponner(vertical)
	if tech.etat != &"":
		return
	if Input.is_action_just_pressed("esquive") and _attente_esquive <= 0.0 and (is_on_floor() or _esquive_air):
		_commencer_esquive(direction)

	var chute := velocity.y
	move_and_slide()
	if is_on_floor() and not _au_sol and not sur_echelle:
		_atterrir(chute)
	_au_sol = is_on_floor()
	_bruit_de_pas(delta)
	_pietiner(chute)
	_verifier_dangers()
	_faire_salto(delta)
	_animer(direction, vertical)


func _feu() -> bool:
	return Input.is_action_pressed("tirer") or _souris_tir


func _saut_maintenu() -> bool:
	return Input.is_action_pressed("sauter") or Input.is_action_pressed("move_up")


func _minuteries(delta: float) -> void:
	_coyote -= delta
	_tampon_saut -= delta
	_attente_tir -= delta
	_pose_tir -= delta
	_pose_grenade -= delta
	_recul -= delta
	_traverse -= delta
	invulnerable -= delta
	_attente_esquive -= delta
	_attente_frappe -= delta
	_pose_frappe -= delta
	_suite_coup -= delta
	_pose_sol -= delta
	_etire = _etire.lerp(Vector2.ONE, 1.0 - exp(-13.0 * delta))
	if _recharge > 0.0:
		_recharge -= delta
		if _recharge <= 0.0:
			chargeur = chargeur_max
			arme_changee.emit()
	if en_fureur > 0.0:
		en_fureur -= delta
		fureur = maxf(100.0 * en_fureur / duree_fureur, 0.0)
		fureur_changee.emit()
	_aura.modulate.a = move_toward(_aura.modulate.a, (0.55 + 0.15 * sin(en_fureur * 20.0)) if en_fureur > 0.0 else 0.0, 3.0 * delta)
	visuel.modulate.a = 0.35 if invulnerable > 0.0 and actif and int(invulnerable * 14) % 2 == 0 else 1.0


func _sauter(force: float, son: String) -> void:
	velocity.y = -force
	_etire = Vector2(0.8, 1.22)
	_pose_sol = 0.0
	_tampon_saut = 0.0
	_coyote = 0.0
	Sons.jouer(son)


func _sur_traversable() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var rid := c.get_collider_rid()
		if c.get_normal().y < -0.5 and PhysicsServer2D.body_get_collision_layer(rid) & (1 << (COUCHE_TRAVERSABLE - 1)):
			return true
	return false


func _tirer() -> void:
	var a: Dictionary = Armes.LISTE[arme]
	var furieux := en_fureur > 0.0
	if arme == 0:
		if _recharge > 0.0:
			return
		if chargeur <= 0:
			_recharger()
			return
		if not furieux:
			chargeur -= 1
	else:
		if munitions[arme] <= 0:
			Sons.jouer("vide")
			_choisir(0)
			_attente_tir = 0.25
			return
		if not furieux:
			munitions[arme] -= 1
	_attente_tir = a.cadence * (0.6 if furieux else 1.0)
	_pose_tir = 0.3
	var vise := _viser()
	var balles: int = a.balles + (plombs if arme == 1 else 0)
	for i in balles:
		var b := BALLE.instantiate()
		var ecart: float = randf_range(-1, 1) * a.dispersion
		if balles > 1:
			ecart = lerpf(-1.0, 1.0, i / (balles - 1.0)) * a.dispersion + randf_range(-0.03, 0.03)
		b.direction = vise.rotated(ecart)
		b.position = bouche.global_position
		b.vitesse = a.vitesse * randf_range(0.93, 1.05)
		b.duree = a.duree
		b.degats = (a.degats + (degats_plasma if arme == 2 else 0)) * (2 if furieux else 1)
		b.genre = a.genre
		b.recul = a.recul / (3.0 if balles > 1 else 1.0)
		b.perce = a.perce
		b.scale = Vector2.ONE * a.taille
		if arme == 2 or furieux:
			b.modulate = a.couleur if arme == 2 else Color(1.0, 0.45, 0.3)
		get_parent().add_child(b)
	Partie.niveau.particules.jeter(global_position + Vector2(regard * 12.0, -40), &"douille", 1, -regard)
	eclat.visible = true
	eclat.frame = 0
	eclat.play([&"jaune", &"lourd", &"bleu"][arme])
	Sons.jouer(a.son, 0.04)
	Partie.niveau.flash(bouche.global_position, a.couleur, 0.9 if arme == 0 else 1.8, 0.07 if arme == 0 else 0.12)
	if a.secousse > 0.0:
		Partie.niveau.secouer(a.secousse)
		velocity.x -= regard * 110.0
	arme_changee.emit()
	if arme == 0 and chargeur <= 0:
		_recharger()


## Aide à la visée : si un ennemi est devant mais plus haut ou plus bas, le tir s'incline vers lui.
func _viser() -> Vector2:
	var depart := bouche.global_position
	var droit := Vector2(regard, 0)
	var mieux := droit
	var pres := 540.0
	for e in get_tree().get_nodes_in_group("ennemis"):
		if not e.vivant:
			continue
		var d: Vector2 = e.global_position + Vector2(0, -e.hauteur * 0.55) - depart
		if d.x * regard < 20.0 or d.length() > pres:
			continue
		if absf(d.y) < e.hauteur * 0.45:
			pres = d.length()
			mieux = droit  # déjà dans l'axe : on garde le tir droit (tir à la tête possible en sautant)
		elif absf(droit.angle_to(d)) < 0.62:
			var q := PhysicsRayQueryParameters2D.create(depart, depart + d, 8)
			if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
				pres = d.length()
				mieux = d.normalized()
	return mieux


func _recharger() -> void:
	if arme != 0 or _recharge > 0.0 or chargeur >= chargeur_max:
		return
	_recharge = duree_recharge
	Sons.jouer("recharge", 0.03)
	arme_changee.emit()


func recharge_en_cours() -> float:
	return clampf(1.0 - _recharge / duree_recharge, 0.0, 1.0) if _recharge > 0.0 else -1.0


## Passe à l'arme suivante (ou précédente) qui a encore des munitions.
func changer_arme(pas: int) -> void:
	var n := Armes.LISTE.size()
	for k in range(1, n):
		var i := posmod(arme + pas * k, n)
		if disponibles[i] and (i == 0 or munitions[i] > 0):
			_choisir(i)
			return
	Sons.jouer("refus")


func _choisir(i: int) -> void:
	arme = i
	_recharge = 0.0
	_attente_tir = maxf(_attente_tir, 0.12)
	Sons.jouer("clic")
	arme_changee.emit()


func ajouter_munitions() -> bool:
	var pris := false
	for i in range(1, Armes.LISTE.size()):
		if disponibles[i] and munitions[i] < munitions_max[i]:
			munitions[i] = mini(munitions[i] + (6 if i == 1 else 3), munitions_max[i])
			pris = true
	if pris:
		arme_changee.emit()
	return pris


# --- Baïonnette ---------------------------------------------------------------------
func _frapper(vertical := 0.0) -> void:
	if sur_echelle or _pose_grenade > 0.0 or _esquive > 0.0:
		return
	if tech.frapper(vertical) or _attente_frappe > 0.0:
		return
	_coup = (_coup + 1) % 3 if _suite_coup > 0.0 else 0
	var final := _coup == 2
	_suite_coup = 0.6
	_attente_frappe = 0.42 if final else 0.22
	_pose_frappe = 0.24
	anim.stop()
	anim.play(&"frappe")
	Sons.jouer("coup", 0.1)
	if is_on_floor() and Partie.niveau.marchable(global_position + Vector2(regard * 40.0, 8)):
		velocity.x = regard * (330.0 if final else 240.0)
	var trace := BALAYAGE.new()
	trace.sens = regard
	trace.gros = final
	trace.position = Vector2(regard * 14.0, -34)
	add_child(trace)
	var centre := global_position + Vector2(regard * 40.0, -32)
	var boite := RectangleShape2D.new()
	boite.size = Vector2(88, 70)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = boite
	q.transform = Transform2D(0.0, centre)
	q.collision_mask = 4 | 8
	var touche := false
	var vus := []
	for r in get_world_2d().direct_space_state.intersect_shape(q, 24):
		var c: Object = r.collider
		if c in vus:
			continue
		vus.append(c)
		if c is Ennemi and c.vivant:
			touche = true
			c.prendre_degats(((4 if final else 2) + degats_lame) * (2 if en_fureur > 0.0 else 1), global_position, &"lame", 430.0 if final else 190.0)
		elif c.has_method("prendre_degats") and not c.get("explosif"):
			touche = true
			c.prendre_degats(2 + degats_lame, global_position)
	touche = _renvoyer_tirs() or touche
	if touche:
		if not is_on_floor():  # frapper en l'air y maintient le soldat
			velocity.y = minf(velocity.y, -150.0)
		Partie.ralentir(0.05, 0.09 if final else 0.045)
		Partie.niveau.secouer(5.0 if final else 2.5)


## Tant que la lame est sortie, elle renvoie les tirs qui arrivent (toute une rafale si besoin).
func _renvoyer_tirs() -> bool:
	var renvoi := false
	var centre := global_position + Vector2(regard * 40.0, -32)
	for t in get_tree().get_nodes_in_group("tirs_ennemis"):
		if absf(t.global_position.x - centre.x) < 58.0 and absf(t.global_position.y - centre.y) < 48.0:
			t.renvoyer(regard)
			renvoi = true
			gagner_fureur(12.0)
			Sons.jouer("parade", 0.05)
			Partie.niveau.flash(t.global_position, Color(1.0, 0.85, 0.4), 1.6, 0.15)
			Partie.niveau.texte(t.global_position + Vector2(0, -24), "RENVOYÉ !", Color(1.0, 0.8, 0.3), 16)
	if renvoi:
		_pose_frappe = 0.26
	return renvoi


# --- Esquive ------------------------------------------------------------------------
func _commencer_esquive(direction: float) -> void:
	_esquive = duree_esquive
	_attente_esquive = duree_esquive + repos_esquive
	_esquive_air = false
	_parfaite = false
	_fantome = 0.0
	sur_echelle = false
	_sens_esquive = signf(direction) if absf(direction) > 0.1 else regard
	_regard_roulade = regard if _sens_esquive != regard and _feu_tenu else 0.0
	regard = _sens_esquive
	visuel.scale = Vector2(regard, 1.0)
	_salto = 0.0
	_etire = Vector2.ONE
	_jouer_anim(&"boule")
	Sons.jouer("esquive")
	if is_on_floor():
		Partie.niveau.effet_impact(global_position + Vector2(0, -6), &"poussiere")


func _rouler(delta: float) -> void:
	if Input.is_action_just_pressed("frappe"):
		tech.fendre()
		return
	_esquive -= delta
	velocity = Vector2(_sens_esquive * vitesse_esquive, velocity.y + gravite * delta if is_on_floor() else 0.0)
	set_collision_mask_value(COUCHE_TRAVERSABLE, true)
	move_and_slide()
	_verifier_dangers()
	_jouer_anim(&"boule")
	if _esquive <= 0.0:
		velocity.x = _sens_esquive * vitesse
		_tourner(0.0)
	else:
		_tourner((1.0 - _esquive / duree_esquive) * TAU)
		_laisser_fantome(delta, Color(1.0, 0.6, 0.3, 0.45))


## Fait pivoter le dessin autour du milieu du corps.
func _tourner(angle: float) -> void:
	var pivot := Vector2(0, -26)
	visuel.rotation = angle * regard
	visuel.position = pivot - pivot.rotated(visuel.rotation)


func _laisser_fantome(delta: float, couleur: Color) -> void:
	_fantome -= delta
	if _fantome > 0.0:
		return
	_fantome = 0.045
	var f := Sprite2D.new()
	f.texture = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	f.offset = anim.offset
	f.centered = anim.centered
	f.modulate = couleur
	get_parent().add_child(f)
	f.global_transform = anim.global_transform
	var a := f.create_tween()
	a.tween_property(f, "modulate:a", 0.0, 0.22)
	a.tween_callback(f.queue_free)


## Salto du double saut (tirer, frapper ou se poser l'interrompt).
func _faire_salto(delta: float) -> void:
	if _salto <= 0.0:
		return
	_salto -= delta
	if _salto <= 0.0 or is_on_floor() or sur_echelle or _pose_tir > 0.0 or _pose_frappe > 0.0 or _pose_grenade > 0.0 or _recul > 0.0:
		_salto = 0.0
		_tourner(0.0)
		return
	_tourner(ease(1.0 - _salto / DUREE_SALTO, 0.75) * TAU)
	_laisser_fantome(delta, Color(0.75, 0.85, 1.0, 0.3))


## Plus la chute est haute, plus le soldat s'écrase en se posant.
func _bruit_de_pas(delta: float) -> void:
	var allure := absf(velocity.x)
	if not _au_sol or sur_echelle or allure < 40.0 or allure > vitesse * 1.3:
		return
	_foulee += allure * delta
	if _foulee >= FOULEE:
		_foulee = 0.0
		Sons.jouer("pas", 0.06)


func _atterrir(chute: float) -> void:
	var choc := clampf(chute / 900.0, 0.0, 1.0)
	if choc < 0.2:
		return
	Sons.jouer("atterrir", 0.05, lerpf(-9.0, 1.0, choc))
	_foulee = 0.0
	_etire = Vector2(1.0 + 0.32 * choc, 1.0 - 0.3 * choc)
	_pose_sol = 0.1 + 0.12 * choc
	Partie.niveau.particules.jeter(global_position + Vector2(0, -3), &"neige" if Partie.niveau.enneige else &"poussiere", int(10 * choc), 0.0, 1.6)
	if choc > 0.5:
		for cote in [-1.0, 1.0]:
			Partie.niveau.effet_impact(global_position + Vector2(cote * 16.0, -6), &"poussiere")
	if choc > 0.85:
		Partie.niveau.secouer(3.0)


# --- Fureur -------------------------------------------------------------------------
func gagner_fureur(n: float) -> void:
	if en_fureur > 0.0 or not actif:
		return
	var avant := fureur
	fureur = minf(fureur + n, 100.0)
	fureur_changee.emit()
	if avant < 100.0 and fureur >= 100.0:
		Sons.jouer("fureur_prete", 0.0)


func declencher_fureur() -> void:
	if fureur < 100.0 or en_fureur > 0.0 or not actif:
		return
	en_fureur = duree_fureur
	_recharge = 0.0
	chargeur = chargeur_max
	soigner(20)
	Sons.jouer("fureur", 0.0)
	var niveau := Partie.niveau
	niveau.message("FUREUR !", 0.8)
	niveau.secouer(8.0)
	niveau.flash(global_position + Vector2(0, -32), Color(1.0, 0.4, 0.15), 5.0, 0.4)
	for e in get_tree().get_nodes_in_group("ennemis"):
		if e.vivant and e.global_position.distance_to(global_position) < 170.0:
			e.prendre_degats(1, global_position, &"explosion", 380.0)
	arme_changee.emit()


func _lancer_grenade() -> void:
	if grenades <= 0:
		Sons.jouer("refus")
		return
	if _pose_grenade > 0.0:
		return
	grenades -= 1
	grenades_changees.emit(grenades)
	_pose_grenade = 0.35
	var g := GRENADE.instantiate()
	g.position = global_position + Vector2(18 * regard, -52)
	g.rayon *= rayon_grenade
	g.velocity = Vector2(360 * regard + velocity.x * 0.4, -400)
	get_parent().add_child(g)
	Sons.jouer("grenade")


func _pietiner(chute: float) -> void:
	if chute < 120.0:
		return
	for corps in $Pieds.get_overlapping_bodies():
		if corps is Ennemi and corps.vivant and global_position.y < corps.global_position.y - corps.hauteur * 0.45:
			corps.prendre_degats(2, Vector2.INF, &"pied", 0.0)
			velocity.y = -560.0 if _saut_maintenu() else -420.0
			_double_saut = true
			invulnerable = maxf(invulnerable, 0.25)
			return


func _verifier_dangers() -> void:
	var niveau := Partie.niveau
	if niveau.piques_en(global_position + Vector2(-8, -6)) or niveau.piques_en(global_position + Vector2(8, -6)):
		if invulnerable <= 0.0 and _esquive <= 0.0:
			prendre_degats(15)
			velocity.y = -520.0
	if global_position.y > niveau.limite_basse + 90.0:
		invulnerable = 0.0
		prendre_degats(15)
		if vie > 0:
			global_position = derniere_position_sure
			velocity = Vector2.ZERO
			_recul = 0.0
	elif is_on_floor() and niveau.sol_sur(global_position):
		derniere_position_sure = global_position


func prendre_degats(degats: int, origine := Vector2.INF) -> void:
	if not actif:
		return
	if tech.intouchable() and origine != Vector2.INF:
		return
	if invulnerable <= 0.0 and _esquive <= 0.0 and tech.contrer(origine):
		return
	if _esquive > 0.0 and origine != Vector2.INF:
		if not _parfaite:  # esquivé au dernier moment : court ralenti et bonus de fureur
			_parfaite = true
			gagner_fureur(15.0)
			_attente_esquive = 0.0
			Partie.niveau.noter_style(&"esquive", 26.0)
			Partie.ralentir(0.3, 0.3)
			Partie.niveau.texte(global_position + Vector2(0, -78), "ESQUIVE PARFAITE", Color(0.6, 0.95, 1.0), 16)
		return
	if invulnerable > 0.0:
		return
	vie = maxi(vie - maxi(roundi(degats * Partie.niveau.difficulte.degats), 1), 0)
	invulnerable = 1.0
	tech.annuler()
	vie_changee.emit(vie)
	_esquive = 0.0
	_salto = 0.0
	_tourner(0.0)
	Partie.niveau.casser_combo()
	Partie.niveau.style *= 0.45
	Partie.niveau.secouer(6.0)
	if origine != Vector2.INF:
		_recul = 0.18
		velocity = Vector2(signf(global_position.x - origine.x) * 260.0, -260.0)
	sur_echelle = false
	if vie == 0:
		mourir()
	else:
		Sons.jouer("blesse")


func mourir() -> void:
	actif = false
	en_fureur = 0.0
	fureur = 0.0
	fureur_changee.emit()
	anim.play(&"mort")
	Sons.jouer("mort")
	mort.emit()


func reapparaitre(ou: Vector2) -> void:
	global_position = ou
	derniere_position_sure = ou
	velocity = Vector2.ZERO
	vie = vie_max
	grenades = maxi(grenades, 3)
	invulnerable = 2.0
	_recharge = 0.0
	chargeur = chargeur_max
	for i in range(1, Armes.LISTE.size()):  # un minimum pour repartir
		if disponibles[i]:
			munitions[i] = maxi(munitions[i], 3)
	arme_changee.emit()
	actif = true
	vie_changee.emit(vie)
	grenades_changees.emit(grenades)


func soigner(n: int) -> bool:
	if vie >= vie_max:
		return false
	vie = mini(vie + n, vie_max)
	vie_changee.emit(vie)
	return true


func ajouter_grenades(n: int) -> bool:
	if grenades >= grenades_max:
		return false
	grenades = mini(grenades + n, grenades_max)
	grenades_changees.emit(grenades)
	return true


func _animer(direction: float, vertical: float) -> void:
	if _recul > 0.0:
		_jouer_anim(&"touche")
	elif _pose_frappe > 0.0:
		pass  # l'animation est lancée par _frapper()
	elif _pose_grenade > 0.0:
		_jouer_anim(&"grenade")
	elif sur_echelle:
		if _pose_tir > 0.0:
			_jouer_anim(&"tir")
		else:
			# L'image dépend de la hauteur : il ne bouge que s’il grimpe vraiment.
			anim.animation = &"echelle"
			anim.pause()
			var pas := global_position.y / 64.0 + global_position.x / 96.0
			anim.frame = posmod(floori(-pas * 8.0), 8)
			visuel.scale = Vector2.ONE
	elif _salto > 0.0:
		_jouer_anim(&"boule")
	elif not is_on_floor():
		var monte := velocity.y < 60.0
		if _pose_tir > 0.0:
			_jouer_anim(&"tir_montee" if monte else &"tir_chute")
		elif velocity.y < -140.0:
			_jouer_anim(&"montee", false)
		elif velocity.y < 170.0:
			_jouer_anim(&"sommet", false)
		else:
			_jouer_anim(&"chute")
	elif _pose_sol > 0.0 and absf(velocity.x) < 60.0 and _pose_tir <= 0.0:
		_jouer_anim(&"atterrissage", false)
	elif _recule and absf(velocity.x) > 40.0:
		_jouer_anim(&"recul_tir")
	elif absf(velocity.x) > 40.0:
		_jouer_anim(&"course")
		if anim.frame != _pas and anim.frame % 4 == 1:  # poussière ou neige sous les pas
			Partie.niveau.particules.jeter(global_position + Vector2(-regard * 8.0, -2), &"neige" if Partie.niveau.enneige else &"poussiere", 3, -regard)
		_pas = anim.frame
	elif _recharge > 0.0:
		_jouer_anim(&"recharge")
	elif _pose_tir > 0.0:
		_jouer_anim(&"tir")
	else:
		_jouer_anim(&"repos")


func _jouer_anim(nom: StringName, relancer := true) -> void:
	if anim.animation != nom or (relancer and not anim.is_playing()):
		anim.play(nom)
