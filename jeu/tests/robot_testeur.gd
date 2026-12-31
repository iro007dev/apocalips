extends Node
## Joue les niveaux tout seul (vraies touches, vraie physique) : étoiles, clé puis coffre.
##   godot --headless --fixed-fps 60 --path . res://jeu/tests/robot_testeur.tscn
## Les ennemis sont retirés ici : on vérifie que chaque passage est faisable.
var n: Niveau
var j: JoueurSoldat
var debout := {}
var rates := 0
const T := 64.0


func _ready() -> void:
	Partie.chemin_sauvegarde = "user://essai_robot_%d.cfg" % OS.get_process_id()
	Partie.cinematiques = false
	# « -- 3 » ne joue que le niveau 3 (pratique pour tout lancer en parallèle)
	var choix := OS.get_cmdline_user_args()
	for i in Partie.NIVEAUX.size():
		if choix.is_empty() or str(i + 1) in choix:
			await _niveau(i)
	DirAccess.remove_absolute(Partie.chemin_sauvegarde)
	print("RESULTAT : %d passage(s) raté(s)" % rates)
	get_tree().quit(1 if rates else 0)


func _attendre(images := 1) -> void:
	for k in images:
		await get_tree().physics_frame


func _solide(c: Vector2i) -> bool:
	var a := n.terrain.get_cell_atlas_coords(c)
	return a != Vector2i(-1, -1) and not (a.y == 1 and a.x <= 2)


func _niveau(i: int) -> void:
	n = load(Partie.NIVEAUX[i].scene).instantiate()
	add_child(n)
	j = n.joueur
	var a_un_boss := n.boss != null
	for e in n.get_node("Ennemis").get_children():
		e.free()
	n.boss = null
	if n.has_node("Embuscade"):  # les ennemis ne comptent pas ici, ses barrières non plus
		n.get_node("Embuscade").free()
	await _attendre(30)
	Input.action_press("tirer")  # casse les caisses sur le passage
	debout.clear()
	for c in n.terrain.get_used_cells():
		var h := c + Vector2i.UP
		if not _solide(h) and n.pieges.get_cell_source_id(h) == -1:
			debout[h] = "sol"
	for c in n.echelles.get_used_cells():
		debout[c] = "echelle" if not debout.has(c) else debout[c]
	for o in n.objets.get_children():
		if "deplacement" in o:
			for k in 41:
				var p: Vector2 = o.position + o.deplacement * (k / 40.0)
				for dx in [-1, 0, 1]:
					var c := Vector2i(((p + Vector2(dx * T, -10)) / T).floor())
					if not debout.has(c):
						debout[c] = "mobile"
	var buts := []
	for o in n.objets.get_children():
		if o is Ramassable and o.genre == Ramassable.Genre.ETOILE:
			buts.append(o)
		elif o is Ramassable and o.genre == Ramassable.Genre.CLE:
			buts.append(o)
	buts.sort_custom(func(a, b): return a.position.x < b.position.x)
	if a_un_boss:
		n.a_la_cle = true
	for o in n.objets.get_children():
		if o.name.begins_with("Coffre"):
			buts.append(o)
	var ok := 0
	for b in buts:
		if not is_instance_valid(b):  # déjà ramassé en passant
			ok += 1
			continue
		var nom: String = b.name
		if (await _aller_a(b)):
			ok += 1
		else:
			rates += 1
			print("  RATÉ niveau %d : %s" % [i + 1, nom])
	await _attendre(80)
	print("niveau %d : %d/%d objectifs, étoiles %d, clé %s, gagné %s, vie %d, %.0f s de jeu" % [i + 1, ok, buts.size(), n.etoiles, n.a_la_cle, n.fini, j.vie, n.duree])
	if not n.fini or n.etoiles != 3:
		rates += 1
	n.free()
	get_tree().paused = false


func _pris(b) -> bool:
	return not is_instance_valid(b) or b.is_queued_for_deletion() or (b is Ramassable and not b.monitoring) or ("ouvert" in b and b.ouvert)


func _aller_a(b) -> bool:
	var cible := Vector2i(((b.position + Vector2(0, -10)) / T).floor())
	for essai in 5:
		for k in 120:
			if j.is_on_floor() or j.sur_echelle:
				break
			await _attendre()
		var ch := _chemin(_case(), cible)
		if ch.is_empty():
			print("  pas de chemin depuis ", _case(), " vers ", cible)
			return false
		var avant := _case()
		for c in ch:
			if _pris(b):
				return true
			var par_plateforme: bool = debout.get(c) == "mobile"
			var ok := await _pas(avant, c, b)
			avant = c
			if not ok or par_plateforme:
				break  # on recalcule le chemin depuis la nouvelle position
		if not _pris(b) and absf(b.global_position.x - j.global_position.x) < 130:  # en l'air au-dessus : double saut
			await _saut_vers(b)
		if _pris(b):
			return true
	return _pris(b)


func _case() -> Vector2i:
	var c := Vector2i(((j.global_position + Vector2(0, -8)) / T).floor())
	for d in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(-1, 1), Vector2i(1, 1)]:
		if debout.has(c + d):
			return c + d
	return c


func _voisins(c: Vector2i) -> Array:
	var v := []
	for dx in range(-6, 7):
		for dy in range(-3, 8):
			var d := c + Vector2i(dx, dy)
			if (dx == 0 and dy == 0) or not debout.has(d):
				continue
			var a := absi(dx)
			if debout[d] == "mobile" and debout[c] != "mobile" and not (_solide(c + Vector2i.DOWN) and _colonne_vide(c.x + 1)):
				continue  # on monte sur une plateforme mobile seulement depuis le bord du trou
			if debout[c] == "echelle" or debout[d] == "echelle":
				if (dx == 0 and absi(dy) == 1) or (dy == 0 and a == 1):
					v.append(d)
				continue
			if dx == 0:
				if dy < 0:
					v.append(d)
				continue
			if (dy == 0 and a <= 6) or (dy == -1 and a <= 5) or (dy == -2 and a <= 4) or (dy == -3 and a <= 3) or (dy > 0 and a <= 6):
				if a == 1 or not _mur_entre(c, d):
					v.append(d)
	return v


func _mur_entre(a: Vector2i, b: Vector2i) -> bool:
	var haut := mini(a.y, b.y) - 1
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		if _solide(Vector2i(x, haut)) or _solide(Vector2i(x, haut - 1)):
			return true
	return false


func _chemin(a: Vector2i, but: Vector2i) -> Array:
	# Dijkstra : marcher coûte peu, sauter coûte plus.
	var cout := {a: 0.0}
	var prec := {}
	var file := [a]
	var fin = null
	while file:
		var k := 0
		for q in file.size():
			if cout[file[q]] < cout[file[k]]:
				k = q
		var c: Vector2i = file.pop_at(k)
		if absi(c.x - but.x) <= 1 and c.y - but.y >= 0 and c.y - but.y <= (4 if debout[c] == "mobile" else 3) and debout[c] != "echelle":
			fin = c
			break
		if not debout.has(c):
			continue
		for d in _voisins(c):
			var m: float = cout[c] + (1.0 if absi(d.x - c.x) + absi(d.y - c.y) == 1 else 6.0 + 2.0 * absi(d.x - c.x) + absi(d.y - c.y) * 1.5)
			if m < cout.get(d, INF):
				cout[d] = m
				prec[d] = c
				if not file.has(d):
					file.append(d)
	var r := []
	while fin != null and prec.has(fin):
		r.push_front(fin)
		fin = prec[fin]
	if r.is_empty() and fin != null:
		r = [fin]
	return r


func _lacher() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "sauter"]:
		Input.action_release(a)


func _vers(x: float, marge := 8.0) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	if absf(x - j.global_position.x) > marge:
		Input.action_press("move_right" if x > j.global_position.x else "move_left")


func _pas(a: Vector2i, c: Vector2i, b) -> bool:
	var x := (c.x + 0.5) * T
	var y := (c.y + 1) * T
	if debout.get(c) == "mobile" or debout.get(a) == "mobile":
		return await _mobile(b)
	var grimpe: bool = (debout.get(a) == "echelle" or debout.get(c) == "echelle") and a.x == c.x
	var saute: bool = not grimpe and (c.y < a.y or absi(c.x - a.x) > 1)
	if saute:
		# élan depuis le bord pour les longs sauts
		var depart := (a.x + 0.5) * T + (24.0 * signf(c.x - a.x) if absi(c.x - a.x) >= 4 else 0.0)
		for k in 60:
			_vers(depart, 5)
			await _attendre()
			if absf(j.global_position.x - depart) < 9 and j.is_on_floor():
				break
		_appui_saut()
	var second := false
	var trace := []
	for k in 200:
		await _attendre()
		if k % 8 == 0 and k < 90:
			trace.append([(j.global_position / T).snapped(Vector2(.1, .1)), int(j.velocity.y)])
		_vers(x)
		if grimpe:
			if debout[c] != "sol" or c.y > a.y:
				Input.action_release("move_up")
			Input.action_release("move_down")
			if j.global_position.y > y + 3:
				if not Input.is_action_pressed("move_up"):
					Input.action_press("move_up")
			elif j.global_position.y < y - 3:
				Input.action_press("move_down")
			if debout[c] == "sol" and c.y < a.y:  # sortie par le haut : garder « haut » jusqu'à se poser
				if j.is_on_floor() and not j.sur_echelle and absf(j.global_position.y - y) < 14:
					_lacher()
					return true
				_vers(x)
				if j.sur_echelle and not Input.is_action_pressed("move_up"):
					Input.action_press("move_up")
			elif absf(j.global_position.y - y) < 14:
				_lacher()
				return true
			continue
		if saute and not second and k > 5 and j.velocity.y > -40 and not j.is_on_floor() and (a.y - c.y >= 2 or absi(c.x - a.x) >= 3):
			second = true
			_appui_saut()
		if j.is_on_floor() and k > 4 and absf(j.global_position.x - x) < 26 and absf(j.global_position.y - y) < 12:
			_lacher()
			return true
	if trace:
		print("      ", trace)
	print("    étape ratée ", a, " -> ", c, " position ", (j.global_position / T).snapped(Vector2(.1, .1)))
	_lacher()
	return false


func _appui_saut() -> void:
	Input.action_release("sauter")
	await _attendre()
	Input.action_press("sauter")


## Plateformes mobiles : attendre qu'une plateforme soit à portée, sauter dessus, la suivre.
func _mobile(b) -> bool:
	var rive := j.global_position.x
	var but := INF
	for x in range(_case().x + 1, _case().x + 30):
		for y in range(4, 16):
			if debout.get(Vector2i(x, y)) == "sol" and _solide(Vector2i(x, y + 1)) and but == INF and _vide_avant(x):
				but = (x + 0.6) * T
	if but == INF:
		return false
	var saut_fait := 0
	for k in 1100:
		await _attendre()
		if j.is_on_floor() and j.global_position.x > but - T * 0.6 and n.marchable(j.global_position + Vector2(0, 8)):
			_lacher()
			return true
		if j.global_position.x < rive - 200:
			break
		if j.is_on_floor():
			saut_fait = 0
			Input.action_release("sauter")
			# Prochain appui : rive, ou plateforme plus loin, assez proche ?
			var ici := j.global_position
			var cible := Vector2.INF
			var objet_ici: bool = b.position.x < but - 60 and b.position.x > rive - 60
			if objet_ici and not n.marchable(ici + Vector2(0, 8)) and absf(b.position.x - ici.x) < 140 and ici.y - b.position.y < 285:
				await _saut_vers(b)
				if _pris(b):
					return true
				continue
			if objet_ici and not n.marchable(ici + Vector2(0, 8)) and absf(b.position.x - ici.x) < 260:
				pass  # on reste sur la plateforme en attendant d'être sous l'objet
			elif but - ici.x < 250 and _hauteur(but) - ici.y > -200:
				cible = Vector2(but + 20, _hauteur(but))
			else:
				for o in n.objets.get_children():
					if "deplacement" in o and o.position.x > ici.x + 100 and o.position.x - 90 - ici.x < 245 and o.position.y - ici.y > -190:
						cible = o.position
			if cible != Vector2.INF:
				_vers(cible.x, 4)
				_appui_saut()
				saut_fait = 1
			else:
				var porte := false
				for o in n.objets.get_children():
					if "deplacement" in o and absf(o.position.x - ici.x) < 110 and absf(o.position.y - ici.y) < 20:
						porte = true
						_vers(o.position.x + 60, 6)
				if not porte:
					# au bord de la rive
					var bord := floorf(ici.x / T) * T + 40
					var avance := n.marchable(ici + Vector2(40, 8))
					_vers(ici.x + 60 if avance else bord, 6)
		else:
			var plus_proche := but + 20 if but - j.global_position.x < 260 else INF
			for o in n.objets.get_children():
				if "deplacement" in o and o.position.x > j.global_position.x - 60 and o.position.x < plus_proche and saut_fait:
					plus_proche = o.position.x
			if plus_proche != INF:
				_vers(plus_proche, 10)
			if saut_fait == 1 and j.velocity.y > -40:
				saut_fait = 2
				_appui_saut()
	_lacher()
	print("    plateforme mobile ratée vers x=", but / T, " position ", j.global_position / T)
	return false


func _colonne_vide(x: int) -> bool:
	return _vide_avant(x + 1)


func _vide_avant(x: int) -> bool:
	for y in range(3, 16):
		if _solide(Vector2i(x - 1, y)):
			return false
	return true


func _hauteur(x: float) -> float:
	for y in range(3, 16):
		if _solide(Vector2i(int(x / T), y)):
			return y * T
	return INF


func _saut_vers(b) -> void:
	_appui_saut()
	var deux := false
	for k in 90:
		await _attendre()
		if _pris(b):
			break
		_vers(b.global_position.x)
		if not deux and j.velocity.y > -40 and k > 5:
			deux = true
			_appui_saut()
	_lacher()
	await _attendre(5)
