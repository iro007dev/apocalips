extends Node
## Autoload « Sons » : Sons.jouer("tir") et Sons.musique("desert").

const DOSSIER := "res://jeu/sons/"
## Bruits enregistrés en plusieurs versions (nom_1.wav, nom_2.wav...) : jamais deux fois la même de suite.
const VARIANTES := {"tir": 4, "pompe": 3, "tir_robot": 3, "explosion": 3, "impact": 3, "impact_metal": 3,
	"pas": 5, "saut": 3, "double_saut": 2, "atterrir": 3, "esquive": 2, "blesse": 4, "mort": 2, "coup": 3,
	"parade": 3, "casse": 3, "impact_bois": 3, "piece": 3,
	"zombie_homme_cri": 3, "zombie_homme_mal": 2, "zombie_homme_mort": 2, "zombie_femme_cri": 3, "zombie_femme_mal": 2, "zombie_femme_mort": 2,
	"zombie_sauvage_cri": 3, "zombie_sauvage_mal": 3, "zombie_sauvage_mort": 2, "zombie_instable_cri": 3, "zombie_instable_mal": 2, "zombie_instable_mort": 2,
	"robot_fantassin_cri": 2, "robot_lame_cri": 2, "robot_fantassin_mort": 2, "robot_lame_mort": 2, "drone_mort": 2,
	"fente": 2, "execution": 2, "passager_cri": 3, "passager_mal": 2, "passager_mort": 2, "tourelle_cri": 2, "tourelle_mort": 2}
var _derniere := {}
var _lecteurs: Array[AudioStreamPlayer] = []
var _suivant := 0
var _musique: AudioStreamPlayer
var _titre := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nom in ["Musique", "Effets"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, nom)
	# Beaucoup de tirs et d'explosions en même temps : le limiteur évite la saturation.
	var limite := AudioEffectHardLimiter.new()
	limite.ceiling_db = -1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Effets"), limite)
	for i in 24:
		var l := AudioStreamPlayer.new()
		l.bus = "Effets"
		add_child(l)
		_lecteurs.append(l)
	_musique = AudioStreamPlayer.new()
	_musique.bus = "Musique"
	add_child(_musique)
	appliquer_volumes()


func appliquer_volumes() -> void:
	for duo in [["Musique", Partie.volume_musique * 0.6], ["Effets", Partie.volume_effets]]:
		var bus := AudioServer.get_bus_index(duo[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(duo[1], 0.0001)))
		AudioServer.set_bus_mute(bus, duo[1] <= 0.001)


func jouer(nom: String, variation := 0.06, volume_db := 0.0, timbre := 1.0) -> void:
	var l := _lecteurs[_suivant]
	_suivant = (_suivant + 1) % _lecteurs.size()
	if VARIANTES.has(nom):
		var n: int = VARIANTES[nom]
		var v: int = (_derniere.get(nom, 0) + randi_range(1, n - 1)) % n
		_derniere[nom] = v
		nom += "_%d" % (v + 1)
	l.stream = load(DOSSIER + nom + ".wav")
	l.pitch_scale = randf_range(1.0 - variation, 1.0 + variation) * timbre
	l.volume_db = volume_db
	l.play()


func musique(titre: String) -> void:
	if titre == _titre and _musique.playing:
		return
	_titre = titre
	# L'ancien morceau s'éteint pendant que le nouveau monte.
	var ancien := _musique
	if ancien.playing:
		var fin := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fin.tween_property(ancien, "volume_db", -50.0, 0.9)
		fin.tween_callback(ancien.queue_free)
	else:
		ancien.queue_free()
	_musique = AudioStreamPlayer.new()
	_musique.bus = "Musique"
	add_child(_musique)
	if titre == "":
		return
	var flux: AudioStreamOggVorbis = load(DOSSIER + "musique_" + titre + ".ogg")
	flux.loop = true
	_musique.stream = flux
	_musique.volume_db = -14.0
	_musique.play()
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(_musique, "volume_db", 0.0, 0.7)
