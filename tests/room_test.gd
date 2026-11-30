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
	_check(room.enemy_spawns().size() >= int(CombatData.enemy("skeleton")["count_in_room"]), "lugares para los esqueletos")

	_section("luz")
	var lights: Array[Node] = room.find_children("*", "PointLight2D", true, false)
	_check_eq(lights.size(), 3, "3 luces de antorcha")
	_check(lights.all(func(l: PointLight2D) -> bool: return l.shadow_enabled), "las antorchas proyectan sombras")
	_check(room.find_children("*", "LightOccluder2D", true, false).size() >= 4, "hay cosas que tapan la luz (columnas, barriles, paredes)")
	_check(room.find_children("*", "CanvasModulate", true, false).size() == 1, "luz ambiente")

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


func _decor_positions(room: Room) -> Array:
	var out: Array = []
	for n: Node in room.solid_decor():
		out.append((n as Node2D).position)
	for n: Node in room.get_node("Decals").get_children():
		out.append((n as Node2D).position)
	return out
