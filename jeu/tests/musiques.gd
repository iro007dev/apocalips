extends Node
## Vérifie les morceaux, leur boucle et les fondus : code 0 si tout va bien.


func _ready() -> void:
	var rates := 0
	for nom in ["menu", "desert", "nuit", "hiver", "boss", "faucheur", "histoire", "cratere", "mere"]:
		Sons.musique(nom)
		await get_tree().create_timer(1.2).timeout
		var l: AudioStreamPlayer = Sons._musique
		l.seek(l.stream.get_length() - 0.4)
		await get_tree().create_timer(1.0).timeout
		var lecteurs := Sons.get_children().filter(func(n): return n is AudioStreamPlayer and n.bus == &"Musique").size()
		var ok := l.playing and l.get_playback_position() < 5.0 and lecteurs == 1 and l.volume_db > -0.1
		print("%s : %.1f s, reprise à %.2f s, %d lecteur, %s" % [nom, l.stream.get_length(), l.get_playback_position(), lecteurs, "ok" if ok else "ECHEC"])
		rates += 0 if ok else 1
	Sons.musique("")
	await get_tree().create_timer(1.2).timeout
	rates += 1 if Sons._musique.playing else 0
	print("RESULTAT : %d échec(s)" % rates)
	get_tree().quit(rates)
