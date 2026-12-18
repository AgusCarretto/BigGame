extends "res://tests/test_base.gd"
## @lento
## La aldea grande: tamaño, casas en 3/4 con colisión y orden por profundidad, cosas apoyadas en su base con su
## sombra y una colisión del tamaño de la base, arroyo que no se cruza salvo por el puente, fuente sin el anillo
## celeste, y aldeanos con rutinas (caminar, sentarse, charlar) y frases.


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.4)
	var v: Village = main.room
	var p: Player = main.player
	p.get_health().setup(100000)

	_section("tamaño y lugares")
	var b: Rect2 = v.bounds()
	_check(b.size.x >= 1500 and b.size.y >= 1000, "la aldea es bastante más grande (%s)" % b.size)
	for n: String in ["HomeDoor", "DungeonEntrance"]:
		_check(v.find_child(n, true, false) is Interactable, "%s se usa con el botón" % n)
	var houses: int = v.get_children().filter(func(n: Node) -> bool: return n is StaticBody2D and String(n.name).begins_with("House")).size()
	_check(houses >= 6, "hay %d casas con colisión" % houses)
	_check(v.find_children("Smoke", "CPUParticles2D", true, false).size() == 1, "la herrería echa humo por la chimenea")
	var ground: Dictionary = {}
	for x: int in int(b.size.x / 32):
		for y: int in int(b.size.y / 32):
			ground[v.ground_at(Vector2i(x, y))] = true
	_check(ground.has("pasto") and ground.has("tierra") and ground.has("plaza") and ground.has("agua"), "pasto, caminos, plaza y arroyo")

	_section("cosas apoyadas")
	var bad_base: Array[String] = []
	var no_shadow: Array[String] = []
	var solids: int = 0
	for n: Node in v.get_children():
		if not n is StaticBody2D or String(n.name).begins_with("House") or n.name in ["WaterEdge", "Bounds", "CliffWall"] or n.is_in_group(&"fences"):
			continue
		var shapes: Array = n.get_children().filter(func(c: Node) -> bool: return c is CollisionShape2D)
		if shapes.is_empty():
			continue
		var sh: CollisionShape2D = shapes[0]
		if not sh.shape is RectangleShape2D:
			continue
		solids += 1
		var bottom: float = sh.position.y + (sh.shape as RectangleShape2D).size.y / 2.0
		if absf(bottom) > 2.0:
			bad_base.append("%s (%.0f)" % [n.name, bottom])
		# Los cultivos traen su sombra dibujada sobre la tierra (tools/arte/cultivos.js).
		if not n.is_in_group(&"crops") and n.get_children().filter(func(c: Node) -> bool: return c is GroundShadow or c is CharacterVisual).is_empty():
			no_shadow.append(String(n.name))
	_check(solids > 40, "hay muchas cosas sólidas (%d)" % solids)
	_check_eq(bad_base, [] as Array[String], "cada una choca desde su base (la misma línea que la ordena por profundidad)")
	_check_eq(no_shadow, [] as Array[String], "y tiene su sombra debajo")

	_section("no quedar a medias detrás de una caja")
	var crate: StaticBody2D = null
	for n: Node in v.get_children():
		if n is StaticBody2D and n.get_child_count() > 0 and n.get_child(0) is Sprite2D and (n.get_child(0) as Sprite2D).region_rect.size == Vector2(32, 32):
			crate = n
			break
	_check(crate != null, "hay cajas")
	if crate:
		_put(p, crate.global_position + Vector2(0, 30))
		await _real(0.1)
		Input.action_press(&"move_up")
		await _real(0.8)
		Input.action_release(&"move_up")
		_check(p.global_position.y > crate.global_position.y + 3.0, "caminando hacia la caja se frena en su base (%.0f > %.0f)" % [p.global_position.y, crate.global_position.y])

	_section("arroyo y puente")
	var water_y: float = -1.0
	for y: int in int(b.size.y / 32):
		if v.ground_at(Vector2i(2, y)) == "agua":
			water_y = y * 32.0
			break
	_check(water_y > 0.0, "el arroyo cruza la aldea")
	_put(p, Vector2(100, water_y - 40))
	await _real(0.1)
	Input.action_press(&"move_down")
	await _real(1.2)
	Input.action_release(&"move_down")
	_check(p.global_position.y < water_y + 20.0, "no se puede meter al agua")
	var bridge: Node2D = v.get_node("Bridge")
	var bx: float = (bridge.get_child(0) as Sprite2D).position.x + 48.0
	_put(p, Vector2(bx, water_y - 30))
	await _real(0.1)
	Input.action_press(&"move_down")
	await _real(1.8)
	Input.action_release(&"move_down")
	_check(p.global_position.y > water_y + 96.0, "por el puente sí se cruza (%.0f)" % p.global_position.y)

	_section("fuente sin brillo celeste")
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/tiles.json"))
	var img: Image = (load(atlas["fuente"]["png"]) as Texture2D).get_image()
	var r: Array = atlas["fuente"]["piezas"]["fuente"]
	var below: int = 0
	for y: int in range(int(r[1]) + int(r[3]) - 22, int(r[1]) + int(r[3])):
		for x: int in range(int(r[0]), int(r[0]) + int(r[2])):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0 and c.b > c.r + 0.12 and c.g > c.r + 0.04:
				below += 1
	_check_eq(below, 0, "no quedan salpicaduras celestes alrededor de la pileta")

	_section("gente con horario (a las 13)")
	Progress.hour = 13.0
	main.go_to("aldea")
	await _real(0.3)
	while not (main.room as Village).people_ready():
		await process_frame
	v = main.room
	_check_eq(v.townsfolk.people.size(), 9, "nueve afuera (Simón, Rosa y Bruno están adentro)")
	var walkers: Array = v.villagers.filter(func(x: Villager) -> bool: return x.activity == "pasear")
	var start: Array = walkers.map(func(x: Villager) -> Vector2: return x.global_position)
	_put(main.player, Vector2(32, 32))
	await _real(4.0)
	var moved: int = 0
	for i: int in walkers.size():
		if (walkers[i] as Villager).global_position.distance_to(start[i]) > 8.0:
			moved += 1
	_check(walkers.size() >= 2 and moved == walkers.size(), "los que pasean se mueven (%d de %d)" % [moved, walkers.size()])
	var ines: Villager = v.townsfolk.person("vecina")
	_check(ines != null and ines.is_sitting(), "Doña Inés teje sentada en su porche")
	ines.say_something()
	await _real(0.3)
	_check(ines.bubble().is_showing() and ines.bubble().text() != "", "dice frases en un globo")
	var talk: Interactable = ines.find_child("Talk_vecina", true, false)
	_put(main.player, ines.global_position + Vector2(0, 26))
	await _real(0.3)
	talk.interact()
	_check(main.dialog.is_open(), "hablar con un aldeano abre el diálogo")
	_check_eq(main.dialog.speaker(), tr("NPC_NEIGHBOR"), "con su nombre")
	var opts: Array[String] = main.dialog.option_texts()
	_check(opts.back() == tr("BYE") and not opts.has(tr("OPT_SHOP")), "no vende nada; Chau al final (y su misión, si tiene) %s" % [opts])
	main.dialog.close()

	main.queue_free()
	await _real(0.1)
	_finish()


func _put(p: Player, at: Vector2) -> void:
	p.global_position = at
	p.reset_physics_interpolation()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
