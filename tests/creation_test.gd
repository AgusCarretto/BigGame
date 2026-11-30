extends "res://tests/test_base.gd"
## Hito 6, creación de personaje: datos válidos y guardado (Progress), colores sobre el paper doll
## (CharacterVisual.apply_look), la pantalla al empezar sin personaje, la vista previa animada y el jugador
## armado con lo elegido.

const ALL_ANIMS: Array[String] = ["idle", "combat_idle", "walk", "slash", "backslash", "halfslash", "jump", "hurt"]


func _initialize() -> void:
	_section("datos")
	Progress.new_game()
	_check(not Progress.has_hero(), "una partida nueva no tiene personaje")
	_check_eq(Progress.hero_body(), "chico", "sin personaje se usa el chico")
	_check_eq(Progress.clean_hero({"cuerpo": "dragón"}), {}, "un cuerpo desconocido no vale")
	_check_eq(Progress.clean_name("  Agus\n\tel   Grande  "), "Agus el Gran", "el nombre se limpia y se corta en 12")
	Progress.set_hero("chica", "Lu", {"piel": "olive", "pelo": "verde-loro", "ropa": "red"})
	_check_eq(Progress.hero["pelo"], CharacterVisual.appearance()["por_defecto"]["chica"]["pelo"], "un color que no existe vuelve al de por defecto")
	_check_eq(Progress.hero_look(), {"piel": "olive", "pelo": "dark_brown", "ropa": "red"}, "hero_look junta lo elegido")
	var saved: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(saved)
	_check_eq(Progress.hero, {"cuerpo": "chica", "nombre": "Lu", "piel": "olive", "pelo": "dark_brown", "ropa": "red"}, "se guarda y se carga")
	var old: Dictionary = saved.duplicate()
	old.erase("personaje")
	Progress.new_game()
	Progress.from_dict(old)
	_check(not Progress.has_hero(), "una partida de antes del hito 6 no tiene personaje (se pide crearlo)")

	_section("paper doll")
	var cv := CharacterVisual.new()
	root.add_child(cv)
	cv.build("chica")
	var missing: Array[String] = []
	for a: String in ALL_ANIMS:
		if not cv.has_anim(a):
			missing.append(a)
	_check_eq(missing, [] as Array[String], "la chica tiene todas las animaciones de combate")
	cv.apply_look({"piel": "brown", "pelo": "blonde", "ropa": "blue"})
	_check_eq(_ramp_of(cv, "hair_"), _vec(CharacterVisual.look_ramp("pelo", "blonde")), "el pelo toma la rampa elegida")
	for prefix: String in ["body", "heads_", "face_"]:
		_check_eq(_ramp_of(cv, prefix), _vec(CharacterVisual.look_ramp("piel", "brown")), "la piel cambia en %s" % prefix)
	_check_eq(_ramp_of(cv, "torso_"), _vec(CharacterVisual.look_ramp("ropa", "blue")), "la ropa cambia la remera")
	_check(_ramp_of(cv, "legs_") != _vec(CharacterVisual.look_ramp("ropa", "blue")), "el pantalón no cambia con la ropa")
	cv.queue_free()

	_section("pantalla al empezar")
	Main.ask_for_hero = true
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	var panel: CreationPanel = main.creation
	_check(panel.is_open(), "sin personaje se abre la creación")
	_check(paused, "el juego queda en pausa")
	var pv: CharacterVisual = panel.preview()
	_check_eq(pv.anim, "walk", "la vista previa camina")
	var f0: int = pv.frame
	var facing0: int = pv.facing
	await _real(1.2)
	_check(pv.frame != f0, "la vista previa se anima con el juego en pausa")
	_check(pv.facing != facing0, "la vista previa gira")
	panel.try_sword()
	_check_eq(pv.anim, "slash", "tocarla prueba la espada")

	panel.pick_body("chica")
	_check(_has_layer(pv, "heads_human_female"), "elegir chica cambia la vista previa")
	panel.pick_color("pelo", "blonde")
	_check_eq(_ramp_of(pv, "hair_"), _vec(CharacterVisual.look_ramp("pelo", "blonde")), "elegir un color se ve en la vista previa")
	panel.pick_color("ropa", "navy")
	panel.set_hero_name("  Agus\n")
	panel.confirm()
	await _frames(2)
	_check(not panel.is_open(), "confirmar cierra la pantalla")
	_check(not paused, "y el juego sigue")
	_check_eq(Progress.hero["cuerpo"], "chica", "se guarda el cuerpo")
	_check_eq(Progress.hero_name(), "Agus", "se guarda el nombre limpio")
	_check_eq(Progress.hero["pelo"], "blonde", "se guarda el pelo")
	_check_eq(Progress.hero["ropa"], "navy", "se guarda la ropa")
	_check_eq(Progress.to_dict()["personaje"]["nombre"], "Agus", "va a la partida guardada")
	var pvis: CharacterVisual = main.player.get_visual()
	_check(_has_layer(pvis, "heads_human_female"), "el jugador queda armado como chica")
	_check_eq(_ramp_of(pvis, "hair_"), _vec(CharacterVisual.look_ramp("pelo", "blonde")), "con el pelo elegido")
	_check(pvis.layers().all(func(s: Sprite2D) -> bool: return s.texture != null or not s.visible), "y con sus capas visibles")
	_check_eq(main.hud.shown_hero_name(), "Agus", "el nombre aparece en el HUD")

	_section("nombre vacío")
	panel.open()
	panel.set_hero_name("   ")
	panel.pick_body("chico")
	panel.confirm()
	_check_eq(Progress.hero_name(), tr("NAME_DEFAULT_BOY"), "sin nombre usa uno por defecto")

	_section("con personaje no se pide")
	main.queue_free()
	await _frames(2)
	var main2: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main2)
	# Main._ready empieza una partida nueva y la carga del guardado (que en headless no existe):
	# se simula una partida guardada con personaje antes de que pregunte.
	Progress.set_hero("chico", "Tito", {})
	await _frames(4)
	_check(not main2.creation.is_open(), "con un personaje guardado no se abre")
	main2.queue_free()
	Main.ask_for_hero = false
	await _frames(2)
	_finish()


func _ramp_of(cv: CharacterVisual, prefix: String) -> PackedVector3Array:
	for s: Sprite2D in cv.layers():
		if String(s.name).begins_with(prefix):
			return (s.material as ShaderMaterial).get_shader_parameter("ramp_to")
	return PackedVector3Array()


func _vec(ramp: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Array in ramp:
		out.append(Vector3(c[0] / 255.0, c[1] / 255.0, c[2] / 255.0))
	while out.size() < 6:
		out.append(Vector3(-1, -1, -1))
	return out


func _has_layer(cv: CharacterVisual, prefix: String) -> bool:
	return cv.layers().any(func(s: Sprite2D) -> bool: return String(s.name).begins_with(prefix))


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
