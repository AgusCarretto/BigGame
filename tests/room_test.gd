extends "res://tests/test_base.gd"
## La sala armada por receta: paredes que chocan, 3 antorchas con luz y sombras, decoración repetible que no
## tapa los lugares de aparición, sombras de pared, polvo y piezas que existen.


func _initialize() -> void:
	var room: Room = _make()
	root.add_child(room)
	await physics_frame
	await physics_frame
	var center: Vector2 = room.floor_bounds().get_center()
	var space: PhysicsDirectSpaceState2D = room.get_world_2d().direct_space_state

	_section("paredes y tamaño")
	for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var q := PhysicsRayQueryParameters2D.create(center, center + dir * 2000.0, Room.WALL_LAYER)
		var hit: Dictionary = space.intersect_ray(q)
		_check(not hit.is_empty() and room.bounds().has_point(hit["position"] - dir), "pared hacia %s" % dir)
	_check(room.bounds().size.x > 640 and room.bounds().size.y > 360, "la sala es más grande que la pantalla")
	_check(room.bounds().has_point(room.player_spawn()), "el jugador aparece dentro")
	_check(room.enemy_spawns().size() >= 3, "lugares para los enemigos")

	_section("luz cálida, sin franjas de sombra")
	var lights: Array[Node] = room.find_children("*", "PointLight2D", true, false)
	_check_eq(lights.size(), 3, "3 luces de antorcha")
	# Las sombras de Light2D se estiran hasta el borde de la luz: con dos antorchas eran franjas negras en X.
	_check(lights.all(func(l: PointLight2D) -> bool: return not l.shadow_enabled), "las antorchas no proyectan sombras de luz")
	_check_eq(room.find_children("*", "LightOccluder2D", true, false).size(), 0, "sin oclusores (no hacen falta sin sombras de luz)")
	var props: Array = room.get_children().filter(func(n: Node) -> bool: return n is StaticBody2D and n.get_children().any(func(c: Node) -> bool: return c is Sprite2D))
	_check(props.size() >= 2, "hay columnas y objetos (%d)" % props.size())
	_check(props.all(func(n: Node) -> bool: return n.get_children().any(func(c: Node) -> bool: return c is GroundShadow)), "cada uno tiene su sombra en el piso")
	var mods: Array[Node] = room.find_children("*", "CanvasModulate", true, false)
	_check_eq(mods.size(), 1, "luz ambiente")
	var amb: Color = (mods[0] as CanvasModulate).color
	_check(amb.v >= 0.6, "el ambiente nunca baja del 60%% de brillo (%.2f)" % amb.v)
	_check(amb.r > amb.b, "y es cálido, no violeta (%s)" % amb.to_html(false))

	_section("escenario")
	_check(room.find_child("WallShadows", true, false) != null, "sombras al pie de las paredes")
	_check(room.find_child("Dust", true, false) is CPUParticles2D, "polvo en el aire")
	_check(room.get_node("Decals").get_child_count() > 5, "manchas en el piso (%d)" % room.get_node("Decals").get_child_count())
	var solids: Array[StaticBody2D] = room.solid_decor()
	_check(solids.size() >= 3, "barriles y cajas que chocan (%d)" % solids.size())
	var spots: Array[Vector2] = room.enemy_spawns().duplicate()
	spots.append(room.player_spawn())
	var clear := true
	for s: Node2D in solids:
		for p: Vector2 in spots:
			if s.global_position.distance_to(p) < 48.0:
				clear = false
	_check(clear, "nada que choque cerca de donde aparecen jugador y enemigos")
	# Igual que en la aldea (footprint_test): desde atrás, los pies del jugador (radio 7) frenan antes de meterse en
	# el dibujo de las cosas bajas (hasta 40 px): a lo sumo 8 px debajo de su borde de arriba (la mitad de atrás de
	# la tapa). Detrás de algo alto (una pila de barriles) quedar tapado es lo correcto.
	for s: StaticBody2D in solids:
		var spr: Sprite2D = s.get_children().filter(func(c: Node) -> bool: return c is Sprite2D)[0]
		var sh: CollisionShape2D = s.get_children().filter(func(c: Node) -> bool: return c is CollisionShape2D)[0]
		var feet: float = sh.position.y - (sh.shape as RectangleShape2D).size.y / 2.0 - 7.0
		var top: float = spr.position.y - spr.region_rect.size.y / 2.0 + _opaque_top(spr)
		if top >= -40.0:
			_check(feet <= top + 8.0, "%s: los pies frenan en %.0f (el dibujo empieza en %.0f)" % [spr.region_rect, feet, top])
		var bottom: float = spr.position.y + spr.region_rect.size.y / 2.0 - _opaque_bottom_gap(spr)
		_check(absf(bottom) <= 3.0, "%s: el dibujo se apoya en su base (%.0f)" % [spr.region_rect, bottom])
	var tiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Room.TILES_PATH))
	var missing: Array[String] = []
	for rule: Dictionary in room.recipe["manchas"] + room.recipe["decoracion"]:
		if not tiles.get(rule["recorte"], {}).get("piezas", {}).has(rule["pieza"]):
			missing.append("%s.%s" % [rule["recorte"], rule["pieza"]])
	_check(missing.is_empty(), "todas las piezas de la receta existen %s" % [missing])

	_section("receta repetible")
	var first: Array = _decor_positions(room)
	var again: Room = _make()
	root.add_child(again)
	await process_frame
	_check_eq(_decor_positions(again), first, "misma semilla, misma decoración")
	room.queue_free()
	again.queue_free()
	await process_frame
	_finish()


func _make() -> Room:
	return load("res://game/room/room.tscn").instantiate()


func _opaque_top(s: Sprite2D) -> float:
	var img: Image = s.texture.get_image()
	var r := Rect2i(s.region_rect)
	for y: int in r.size.y:
		for x: int in r.size.x:
			if img.get_pixel(r.position.x + x, r.position.y + y).a > 0.5:
				return float(y)
	return 0.0


## Filas vacías debajo del dibujo.
func _opaque_bottom_gap(s: Sprite2D) -> float:
	var img: Image = s.texture.get_image()
	var r := Rect2i(s.region_rect)
	for y: int in range(r.size.y - 1, -1, -1):
		for x: int in r.size.x:
			if img.get_pixel(r.position.x + x, r.position.y + y).a > 0.5:
				return float(r.size.y - 1 - y)
	return 0.0


func _decor_positions(room: Room) -> Array:
	var out: Array = []
	for n: Node in room.solid_decor():
		out.append((n as Node2D).position)
	for n: Node in room.get_node("Decals").get_children():
		out.append((n as Node2D).position)
	return out
