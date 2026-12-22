extends SceneTree
## Test automatique (headless) : vérifie les entrées, le spawn, le ramassage
## d'étoiles et la fin de partie. Lance-le avec :
##   godot --headless --script tests/smoke.gd

var frames := 0
var main: Node


func _initialize() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "restart"]:
		print("action %-10s -> %s (%d touche(s))" % [action, InputMap.has_action(action), InputMap.action_get_events(action).size()])
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	frames += 1

	if frames == 10:
		var orb_count := main.get_node("Orbs").get_child_count()
		var enemy_count := main.get_node("Enemies").get_child_count()
		print("spawn: %d orbes, %d ennemis, playing=%s" % [orb_count, enemy_count, main.playing])
		# On téléporte une étoile sur le joueur pour simuler un ramassage.
		main.get_node("Orbs").get_child(0).global_position = main.player.global_position

	if frames == 40:
		print("score après ramassage = %d, orbes = %d" % [main.score, main.get_node("Orbs").get_child_count()])
		main.time_left = 0.001  # force le temps écoulé

	if frames == 70:
		print("fin de partie: playing=%s, overlay visible=%s" % [main.playing, main.overlay.visible])
		print("texte overlay: %s" % main.overlay_label.text.replace("\n", " | ").strip_edges())

	if frames == 71:
		quit()
		return true

	return false
