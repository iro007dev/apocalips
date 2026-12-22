extends Node
## Autoload « Sons » : Sons.jouer("tir") et Sons.musique("desert").

const DOSSIER := "res://jeu/sons/"
var _lecteurs: Array[AudioStreamPlayer] = []
var _suivant := 0
var _musique: AudioStreamPlayer
var _titre := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nom in ["Musique", "Effets"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, nom)
	for i in 12:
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


func jouer(nom: String, variation := 0.06) -> void:
	var l := _lecteurs[_suivant]
	_suivant = (_suivant + 1) % _lecteurs.size()
	l.stream = load(DOSSIER + nom + ".wav")
	l.pitch_scale = randf_range(1.0 - variation, 1.0 + variation)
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
