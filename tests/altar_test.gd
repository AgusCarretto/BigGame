extends "res://tests/touch_base.gd"
## @lento
## R3.12c: el altar de los Diez, en el bosque. La estatua ya no está en la plaza (ahí queda el encuentro del primer día,
## junto a la fuente); el altar está en su claro, con diez sellos, diez velas y las cinco marcas en el orden de las
## piedras rúnicas; se llega por el sendero, se mira con el botón de acción y figura en el mapa. Nada muestra ni cuenta
## un undécimo (docs/diseno/historia.md §2).

var main: Main


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	Main.points_hint = false
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.story = {"etapa": "libre"}
	Progress.hour = 10.0
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.6)
	main.go_to("aldea")
	await _real(0.8)
	var v := main.room as Village
	var altar: AltarOfTen = v.find_child("AltarOfTen", true, false)

	_section("En el bosque, no en la plaza")
	_check(v.find_child("StatueOfTen", true, false) == null and v.find_child("LookStatue", true, false) == null, "la estatua ya no está en la plaza")
	_check(altar != null, "el altar está")
	if altar == null:
		_finish()
		return
	_check(altar.global_position.distance_to(v.plaza_spawn()) > 600.0, "lejos de la plaza (%d px)" % altar.global_position.distance_to(v.plaza_spawn()))

	_section("Diez")
	var wicks: int = 0
	for f: CandleFlames in altar.flames:
		wicks += f.points.size()
	_check_eq(wicks, 10, "diez velas encendidas")
	var sheet: Image = (load(str(AltarOfTen.data()["png"])) as Texture2D).get_image()
	_check_eq(_seals(sheet.get_region(Rect2i(AltarOfTen.rect("retablo")))), 10, "diez sellos tallados en el arco")
	var marks: AltarOfTen.Marks = v.find_child("AltarMarks", true, false)
	_check_eq(marks.order, Progress.secrets_cfg()["runas_orden"], "la losa muestra el orden de las piedras rúnicas")
	for key: String in ["ALTAR_LOOK", "ALTAR_SIGN", "MAP_ALTAR", "STORY_Z1_03", "SAY_TRAVELER_2", "MOUTH_STONE_LOOK"]:
		for l: String in ["es", "en"]:
			TranslationServer.set_locale(l)
			var t: String = TranslationServer.translate(key).to_lower()
			_check(t != key.to_lower() and not t.contains("once") and not t.contains("eleven") and not t.contains("undécimo") and not t.contains("eleventh"), "%s (%s) no cuenta otro" % [key, l])
	TranslationServer.set_locale("es")

	_section("Se llega por el sendero")
	var sign_: Node2D = v.find_child("AltarSign", true, false)
	_check(sign_ != null and v.find_children("StoneLantern*", "", true, false).size() >= 4, "un letrero y faroles de piedra lo marcan")
	for _i: int in 40:
		if v.people_ready():
			break
		await _real(0.1)
	var front: Vector2 = altar.look.global_position + Vector2(0, 40)
	var way: PackedVector2Array = v.path(v.plaza_spawn(), front)
	_check(way.size() > 10 and way[way.size() - 1].distance_to(front) < 4.0, "desde la plaza se llega caminando (%d pasos)" % way.size())
	# A pie de verdad, del letrero al altar, por el medio del sendero.
	main.player.global_position = sign_.global_position + Vector2(30, 30)
	main.player.reset_physics_interpolation()
	for p: Vector2 in v.path(main.player.global_position, front):
		var t0: int = Time.get_ticks_msec()
		while main.player.global_position.distance_to(p) > 8.0 and Time.get_ticks_msec() - t0 < 2500:
			main.player.move_input = (p - main.player.global_position).normalized()
			await physics_frame
		if main.player.global_position.distance_to(p) > 8.0:
			_check(false, "se traba en %s" % main.player.global_position)
			break
	main.player.move_input = Vector2.ZERO
	await _real(0.2)
	_check(main.player.global_position.distance_to(front) < 14.0, "caminando por el sendero se llega al altar")
	_check(main.player.global_position.y > altar.global_position.y, "y el jugador queda adelante (se dibuja encima de las ofrendas)")

	_section("Se mira")
	var inter: Interaction = get_first_node_in_group(&"interaction")
	_check(inter.focused == altar.look, "es lo que ofrece el botón de acción")
	var at: Vector2 = (main.controls._buttons[&"action"] as TouchScreenButton).position
	await _hold_at(at, 0.05)
	await _real(0.2)
	_check(main.dialog.is_open() and main.dialog.text() == tr("ALTAR_LOOK"), "y cuenta lo que se ve")
	main.dialog.close()
	await _real(0.2)

	_section("Se lo ve entero")
	main.player.global_position = front
	main.player.reset_physics_interpolation()
	await _real(1.0)
	var view: Rect2 = Rect2(main.camera.get_screen_center_position() - root.get_visible_rect().size / 2.0, root.get_visible_rect().size)
	var top: float = altar.global_position.y - AltarOfTen.rect("retablo").size.y
	_check(view.position.y <= top and view.end.y > main.player.global_position.y + 20.0, "parado en la losa entran el arco con los diez sellos y el jugador (%.0f px de aire arriba)" % (top - view.position.y))
	main.player.global_position = sign_.global_position + Vector2(260, 30)
	main.player.reset_physics_interpolation()
	await _real(1.0)
	_check(absf(main.camera.get_screen_center_position().y - main.player.global_position.y) < 40.0, "y lejos la cámara vuelve al jugador")

	_section("De frente no se lo atraviesa")
	main.player.global_position = altar.global_position + Vector2(0, 90)
	main.player.reset_physics_interpolation()
	main.player.move_input = Vector2.UP
	await _real(1.6)
	main.player.move_input = Vector2.ZERO
	_check(main.player.global_position.y > altar.global_position.y + 34.0, "las ofrendas y la mesa chocan (%.0f px)" % (main.player.global_position.y - altar.global_position.y))

	_section("El encuentro del primer día")
	_check(main.story.meeting_point().distance_to(v.plaza_spawn()) < 70.0, "Don Elías espera junto a la fuente")
	_check(v.walkable(main.story.meeting_point()), "en un lugar libre")

	_section("En el mapa")
	_check_eq(RegionMap.altar_cell(), v.cell_of(altar.global_position - Vector2(0, 4)), "el mapa marca su lugar")

	main.queue_free()
	await _frames(2)
	_finish()


## Cuenta los sellos: discos con el borde claro de bronce viejo, de unos 20 px, sobre la piedra gris.
func _seals(img: Image) -> int:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var count: int = 0
	for y: int in h:
		for x: int in w:
			if seen[y * w + x] == 1 or not _warm(img.get_pixel(x, y)):
				continue
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			var n: int = 0
			var r := Rect2i(x, y, 1, 1)
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				n += 1
				r = r.expand(p)
				for dy: int in range(-1, 2):
					for dx: int in range(-1, 2):
						var q: Vector2i = p + Vector2i(dx, dy)
						if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] == 1 or not _warm(img.get_pixel(q.x, q.y)):
							continue
						seen[q.y * w + q.x] = 1
						stack.append(q)
			# Del tamaño de un sello y redondo: la llama, el brasero, el pan y los rayos no lo son.
			if r.size.x >= 17 and r.size.x <= 25 and r.size.y >= 17 and r.size.y <= 25 and n > 200:
				count += 1
	return count


func _warm(c: Color) -> bool:
	return c.a > 0.5 and c.r - c.b > 0.08 and c.v > 0.2
