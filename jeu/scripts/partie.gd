extends Node
## Autoload « Partie » : progression, sauvegarde, réglages et changement de scène.

const NIVEAUX := [
	{"titre": "Route 7, dernière sortie", "scene": "res://jeu/niveaux/monde1_1.tscn", "musique": "desert"},
	{"titre": "Le quartier des rôdeurs", "scene": "res://jeu/niveaux/monde1_2.tscn", "musique": "desert"},
	{"titre": "Patrouille mécanique", "scene": "res://jeu/niveaux/monde1_3.tscn", "musique": "desert"},
	{"titre": "La nuit toxique", "scene": "res://jeu/niveaux/monde2_1.tscn", "musique": "nuit"},
	{"titre": "Le pont effondré", "scene": "res://jeu/niveaux/monde2_2.tscn", "musique": "nuit"},
	{"titre": "Le Destructeur", "scene": "res://jeu/niveaux/monde2_3.tscn", "musique": "nuit"},
]
const MENU := "res://jeu/interface/menu.tscn"
const CINEMATIQUE := "res://jeu/interface/cinematique.tscn"

var chemin_sauvegarde := "user://sauvegarde.cfg"
var debloques := 1
var etoiles := {}        # index du niveau -> meilleur nombre d'étoiles (0 à 3)
var temps := {}          # index du niveau -> meilleur temps en secondes
var pieces := 0
var volume_musique := 0.6
var volume_effets := 0.8
var difficulte := Difficulte.NORMAL  # numéro dans Difficulte.LISTE
var niveau_actuel := 0
var cinematiques := true  # coupé pendant les tests
var histoire := "intro"  # cinématique demandée
var _suite_histoire := -1
var niveau: Niveau       # le niveau en cours (rempli par niveau.gd)
var tactile := false     # vrai dès qu'on touche l'écran

var _voile: ColorRect
var _chargement: Label
var _en_transition := false
var _annexes := []       # gardées en mémoire tant que la scène est là


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tactile = DisplayServer.is_touchscreen_available() and mobile()
	var calque := CanvasLayer.new()
	calque.layer = 100
	add_child(calque)
	_voile = ColorRect.new()
	_voile.color = Color(0.03, 0.02, 0.02, 0)
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(_voile)
	_chargement = Interface.texte("CHARGEMENT...", 28, Interface.OR)
	_chargement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chargement.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chargement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chargement.visible = false
	_voile.add_child(_chargement)
	charger()


## Téléphone ou tablette, y compris dans un navigateur.
func mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		tactile = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		tactile = false


## « annexes » : images et sons à charger en même temps que la scène.
func aller(chemin: String, annexes: Array = []) -> void:
	_ralenti += 1
	Engine.time_scale = 1.0
	if _en_transition:
		return
	_en_transition = true
	var anim := create_tween()
	anim.tween_property(_voile, "color:a", 1.0, 0.22)
	await anim.finished
	# La scène se charge à côté pendant que l'ancienne est en pause : l'écran n'est jamais figé.
	get_tree().paused = true
	_chargement.modulate.a = 0.0
	_chargement.visible = true
	var debut := Time.get_ticks_msec()
	var demandes: Array = [chemin] + annexes
	for c in demandes:
		ResourceLoader.load_threaded_request(c)
	while demandes.any(func(c): return ResourceLoader.load_threaded_get_status(c) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		var attente := Time.get_ticks_msec() - debut
		if attente > 200:  # rien à afficher si c'est presque instantané
			_chargement.modulate.a = 0.65 + 0.35 * sin(attente * 0.006)
		await get_tree().process_frame
	if mobile() or OS.has_feature("web"):  # le montage de la scène prend aussi du temps sur un téléphone
		_chargement.modulate.a = 1.0
		await get_tree().process_frame
		await get_tree().process_frame
	var milieu := Time.get_ticks_msec()
	_annexes = annexes.map(func(c): return ResourceLoader.load_threaded_get(c))
	get_tree().paused = false
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(chemin))
	await get_tree().process_frame
	await get_tree().process_frame
	_chargement.visible = false
	if OS.has_feature("mobile"):
		print("scène %s : chargée en %d ms, montée en %d ms" % [chemin.get_file(), milieu - debut, Time.get_ticks_msec() - milieu])
	anim = create_tween()
	anim.tween_property(_voile, "color:a", 0.0, 0.3)
	_en_transition = false


func jouer_niveau(index: int) -> void:
	niveau_actuel = clampi(index, 0, NIVEAUX.size() - 1)
	aller(NIVEAUX[niveau_actuel].scene, ["res://jeu/sons/musique_%s.ogg" % NIVEAUX[niveau_actuel].musique])


## « Jouer » : l'histoire commence par son introduction.
func commencer() -> void:
	if debloques == 1 and etoiles.is_empty():
		raconter("intro", 0)
	else:
		jouer_niveau(debloques - 1)


func niveau_suivant() -> void:
	raconter("vers%d" % (niveau_actuel + 1), niveau_actuel + 1)


## Joue une cinématique puis le niveau « suite » (-1 = retour au menu).
func raconter(nom: String, suite: int) -> void:
	histoire = nom
	_suite_histoire = suite
	if cinematiques:
		aller(CINEMATIQUE, load("res://jeu/scripts/cinematique.gd").ressources(nom))
	else:
		apres_histoire()


func apres_histoire() -> void:
	if _suite_histoire >= 0:
		jouer_niveau(_suite_histoire)
	else:
		aller(MENU)


## Cinématiques déjà vues, à revoir depuis le menu.
func histoires_vues() -> int:
	if etoiles.is_empty():
		return 0
	return Histoire.ORDRE.size() if etoiles.has(NIVEAUX.size() - 1) else debloques


func dernier_niveau() -> bool:
	return niveau_actuel >= NIVEAUX.size() - 1


func terminer_niveau(nb_etoiles: int, nb_pieces: int, duree: float) -> void:
	etoiles[niveau_actuel] = maxi(nb_etoiles, etoiles.get(niveau_actuel, 0))
	temps[niveau_actuel] = minf(duree, temps.get(niveau_actuel, INF))
	pieces += nb_pieces
	debloques = clampi(maxi(debloques, niveau_actuel + 2), 1, NIVEAUX.size())
	sauvegarder()


func total_etoiles() -> int:
	var total := 0
	for n in etoiles.values():
		total += n
	return total


func sauvegarder() -> void:
	var f := ConfigFile.new()
	f.set_value("jeu", "debloques", debloques)
	f.set_value("jeu", "etoiles", etoiles)
	f.set_value("jeu", "temps", temps)
	f.set_value("jeu", "pieces", pieces)
	f.set_value("reglages", "musique", volume_musique)
	f.set_value("reglages", "effets", volume_effets)
	f.set_value("reglages", "difficulte", difficulte)
	f.save(chemin_sauvegarde)


func charger() -> void:
	var f := ConfigFile.new()
	if f.load(chemin_sauvegarde) == OK:
		debloques = clampi(f.get_value("jeu", "debloques", 1), 1, NIVEAUX.size())
		etoiles = f.get_value("jeu", "etoiles", {})
		temps = f.get_value("jeu", "temps", {})
		pieces = f.get_value("jeu", "pieces", 0)
		volume_musique = f.get_value("reglages", "musique", volume_musique)
		volume_effets = f.get_value("reglages", "effets", volume_effets)
		difficulte = clampi(f.get_value("reglages", "difficulte", Difficulte.NORMAL), 0, Difficulte.LISTE.size() - 1)


func effacer_progression() -> void:
	debloques = 1
	etoiles = {}
	temps = {}
	pieces = 0
	sauvegarder()


static func format_temps(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]


var _ralenti := 0


## Ralentit brièvement le jeu (impact, esquive parfaite, mort du boss). Durée en secondes réelles.
func ralentir(vitesse: float, secondes: float) -> void:
	_ralenti += 1
	var ici := _ralenti
	Engine.time_scale = vitesse
	await get_tree().create_timer(secondes, true, false, true).timeout
	if ici == _ralenti:
		Engine.time_scale = 1.0
