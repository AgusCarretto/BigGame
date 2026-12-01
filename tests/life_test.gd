extends "res://tests/test_base.gd"
## @lento
## La vida de la región (hito 4, data/vida.json): el viento mece árboles, arbustos, pasto alto, juncos y cultivos,
## pasa por el pasto y hace caer hojas cerca de los árboles (no en la plaza).


func _initialize() -> void:
	var cfg: Dictionary = {}
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/salas.json"))["salas"]:
		if r["id"] == "aldea":
			cfg = r
	Progress.hour = 11.0
	var v := Village.new()
	v.layout_path = cfg["plano"]
	v.recipe_path = cfg["receta"]
	root.add_child(v)
	await process_frame
	await process_frame

	_section("viento")
	_check(v.wind != null and v.wind.get_parent() == v, "la región tiene viento")
	# Los nodos con nombre repetido se renombran: se cuentan por el shader del viento.
	var plan: String = FileAccess.get_file_as_string(cfg["plano"])
	var trees: int = 0
	var bushes: int = 0
	for n: Node in v.get_children():
		if n is StaticBody2D and n.get_child_count() > 0 and n.get_child(0) is Sprite2D:
			var m: ShaderMaterial = (n.get_child(0) as Sprite2D).material as ShaderMaterial
			if m and m.shader == Wind.SWAY:
				var h: float = float(m.get_shader_parameter("height"))
				trees += 1 if h >= 90.0 else 0
				bushes += 1 if h < 90.0 else 0
	_check(trees >= plan.count("A"), "todos los árboles se mecen (%d)" % trees)
	_check_eq(v.wind.trees.size(), plan.count("A"), "el viento sabe dónde está cada árbol")
	_check(bushes >= plan.count("a"), "y los arbustos (%d)" % bushes)

	_section("variedad (nunca dos iguales juntos)")
	var same: int = 0
	var kinds: Dictionary = {}
	for cell: Vector2i in v._used:
		kinds[v._used[cell]] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
			if v._used.get(cell + d, "") == v._used[cell]:
				same += 1
	_check(same == 0, "nunca dos iguales pegados (%d de %d)" % [same, v._used.size()])
	_check(kinds.size() >= 30, "muchas piezas distintas de árboles, arbustos y rocas (%d)" % kinds.size())
	var birches: int = 0
	for n: Node in v.get_children():
		if n is StaticBody2D and n.get_child_count() > 0 and n.get_child(0) is Sprite2D:
			var m2: ShaderMaterial = (n.get_child(0) as Sprite2D).material as ShaderMaterial
			if m2 and m2.shader == Wind.SWAY and bool(m2.get_shader_parameter("birch")):
				birches += 1
	_check(birches >= 20, "abedules (%d)" % birches)

	_check(v.ground != null and (v.ground.material as ShaderMaterial).shader == Ground.SHADER, "el piso es una sola pieza que dibuja pasto, tierra y agua (y el viento pasa por el pasto)")
	_check(Wind.sway_material(128, 1.0) == Wind.sway_material(128, 1.0), "los árboles comparten material (se dibujan juntos)")
	_check(v.wind.trees_near(v.plaza_spawn(), 360.0) < int(Wind.cfg()["arboles_para_hojas"]), "en la plaza no caen hojas")
	_check(v.wind.trees_near(Vector2(60, 20) * 32.0, 360.0) >= int(Wind.cfg()["arboles_para_hojas"]), "en el bosque sí")

	_section("agua")
	var wl: WaterLife = v.water_life
	_check(wl != null and wl.deep.size() > 300, "agua honda para onditas y peces (%d celdas)" % (wl.deep.size() if wl else 0))
	_check(v.get_node_or_null("Grass") == null and v.get_node_or_null("Water") == null, "ya no hay capas de tiles de pasto ni de agua (cuadrados de 32)")
	_check(wl.find_child("FallSplash", true, false) is CPUParticles2D and wl.find_child("FallMist", true, false) is CPUParticles2D, "la cascada salpica y echa bruma")
	# Cámara sobre el lago: nacen onditas y salta algún pez.
	var cam := Camera2D.new()
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	v.add_child(cam)
	cam.global_position = Vector2(17, 63) * 32.0
	cam.make_current()
	var rippled: bool = false
	var fish: bool = false
	var end: int = Time.get_ticks_msec() + 13000
	while Time.get_ticks_msec() < end and not (rippled and fish):
		await process_frame
		rippled = rippled or wl.ripples() > 0
		fish = fish or wl.fish_jumping()
	_check(rippled, "nacen onditas en el lago")
	_check(fish, "salta algún pez")

	_section("animales")
	var cr: Critters = v.critters
	var an: Dictionary = cr.cfg
	_check(cr.spawned(), "los animales nacen cuando la región tiene su grilla")
	# Trabajos con herramienta en la mano (a las 11: Ramiro pesca en el muelle, el aldeano corta leña en el aserradero).
	var ramiro: Villager = v.townsfolk.person("ramiro")
	var woodcutter: Villager = v.townsfolk.person("aldeano")
	_check(ramiro != null and ramiro.tool_kind() == "pescar", "Ramiro pesca con su caña")
	_check(woodcutter != null and woodcutter.tool_kind() == "cortar", "el aldeano corta leña con el hacha")
	# Sentado no titila: la pose queda fija (sit son poses, no una animación).
	var sit_frames: Dictionary = {}
	for i: int in 20:
		sit_frames[ramiro.get_visual().frame] = true
		await process_frame
		await process_frame
	_check_eq(sit_frames.size(), 1, "sentado se queda quieto (no alterna poses)")
	var want_hens: int = 0
	for pen: Dictionary in an["gallinas"]:
		want_hens += int(pen["cuantas"])
	_check_eq(cr.hens.size(), want_hens, "gallinas en sus corrales")
	_check(cr.hens.all(func(h: Critters.Hen) -> bool: return v.walkable(h.global_position)), "cada gallina en pasto libre")
	_check_eq(cr.ducks.size(), int(an["patos"]), "patos en el lago")
	await _real(2.0)
	_check(cr.ducks.all(func(d: Critters.Duck) -> bool: return v.is_deep(d.global_position)), "los patos no salen del agua")
	# Un "jugador" pegado a una gallina: sale corriendo.
	var hen: Critters.Hen = cr.hens[0]
	var fake := Node2D.new()
	fake.add_to_group(&"player")
	v.add_child(fake)
	fake.global_position = hen.global_position + Vector2(12, 0)
	var ran: bool = false
	var end_run: int = Time.get_ticks_msec() + 800
	while Time.get_ticks_msec() < end_run and not ran:
		await process_frame
		ran = hen.state == "corre"
	_check(ran, "la gallina se escapa del jugador")
	await _real(0.5)
	_check(hen.global_position.distance_to(fake.global_position) > 30.0, "y se aleja de verdad (%.0f px), a cualquier cantidad de cuadros por segundo" % hen.global_position.distance_to(fake.global_position))
	fake.queue_free()
	# Mariposas: de día sobre las flores que se ven; de noche no hay.
	cam.global_position = Vector2(110, 76) * 32.0
	await _real(0.5)
	_check(cr.butterflies.any(func(b: Node2D) -> bool: return b.visible), "de día hay mariposas sobre las flores")
	Progress.hour = 23.0
	await _real(0.3)
	_check(cr.butterflies.all(func(b: Node2D) -> bool: return not b.visible), "de noche no hay mariposas")
	_check(cr.hens.all(func(h: Node2D) -> bool: return not h.visible), "y las gallinas están adentro")
	Progress.hour = 11.0

	v.queue_free()
	await process_frame
	_finish()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame