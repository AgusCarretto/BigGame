extends "res://tests/test_base.gd"
## La sala: paredes con colisión en los cuatro lados, 3 antorchas con luz y lugares para los enemigos.


func _initialize() -> void:
	var room: Room = load("res://game/room/room.tscn").instantiate()
	root.add_child(room)
	await physics_frame
	await physics_frame
	var center: Vector2 = room.bounds().get_center()
	var space: PhysicsDirectSpaceState2D = room.get_world_2d().direct_space_state
	for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var q := PhysicsRayQueryParameters2D.create(center, center + dir * 2000.0, Room.WALL_LAYER)
		var hit: Dictionary = space.intersect_ray(q)
		_check(not hit.is_empty() and room.bounds().has_point(hit["position"] - dir), "pared hacia %s" % dir)
	_check_eq(room.find_children("*", "PointLight2D", true, false).size(), 3, "3 luces de antorcha")
	_check(room.find_children("*", "CanvasModulate", true, false).size() == 1, "luz ambiente")
	_check(room.enemy_spawns().size() >= int(CombatData.enemy("skeleton")["count_in_room"]), "lugares para los esqueletos")
	_check(room.bounds().has_point(room.player_spawn()), "el jugador aparece dentro")
	_check(room.bounds().size.x > 640 and room.bounds().size.y > 360, "la sala es más grande que la pantalla")
	room.queue_free()
	await process_frame
	_finish()
