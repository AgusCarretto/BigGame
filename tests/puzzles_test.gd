extends "res://tests/touch_base.gd"
## @lento
## Mazmorra, hito M2 (docs/diseno/mazmorra-zona1.md, §6): las salas de prueba de cada puzzle del piso de prueba.
## Oleadas con humo, palancas a golpe de espada (fija, de tiempo y que alternan), placas (jugador, bloque, barril y
## enemigo), bloques (liviano, pesado, reinicio), brasero y antorchas (orden y apagado), rayo con cristales, ojo y
## puentes de luz, barril explosivo y muro falso.

const PLAN: String = "res://data/rooms/zona1/prueba.json"

var main: Main
var df: DungeonFloor


func _initialize() -> void:
	_section("el plano")
	var plan := FloorPlan.load_floor(PLAN)
	_check(plan.errors.is_empty(), "sin errores: %s" % ", ".join(plan.errors))
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("mazmorra_prueba")
	await _real(0.6)
	df = main.room as DungeonFloor
	for id: String in ["oleadas", "palancas", "placas", "bloques", "barril", "antorchas", "antorchas2", "luz"]:
		_check(df.puzzles.has(id), "la sala de prueba " + id)
	await _waves()
	await _levers()
	await _plates_and_blocks()
	await _fire()
	await _light()
	await _barrel()
	await _false_wall()
	Engine.time_scale = 1.0
	main.queue_free()
	await _frames(2)
	_finish()


func _waves() -> void:
	_section("matar a todos: tres oleadas")
	var gate: Door = df.doors["0,4,N"]
	await _goto("oleadas", Vector2(0, 20))
	await _frames(3)
	_check(not gate.is_open, "al entrar baja la reja")
	_check_eq(df.alive_in("oleadas"), 2, "primera oleada: las babas del plano")
	_kill("oleadas")
	await _real(0.3)
	_check_eq(df.alive_in("oleadas"), 0, "durante el aviso todavía no hay nadie")
	_check(not gate.is_open, "y la reja sigue bajada")
	await _real(0.5)
	_check(df.get_children().any(func(n: Node) -> bool: return n is CPUParticles2D), "el humo avisa dónde van a salir")
	await _real(1.3)
	_check_eq(df.alive_in("oleadas"), 3, "segunda oleada: dos murciélagos y una baba")
	_kill("oleadas")
	await _real(2.2)
	_check_eq(df.alive_in("oleadas"), 2, "tercera oleada: dos esqueletos")
	_check(not DungeonState.is_cleared(df.floor_id, "oleadas"), "la sala no se limpia entre oleadas")
	_kill("oleadas")
	await _real(0.8)
	_check(gate.is_open, "al terminar la última, sube la reja")
	_check(df.chests.has("oleadas:0"), "y aparece el cofre")


func _levers() -> void:
	_section("palancas")
	var p: RoomPuzzle = df.puzzles["palancas"]
	await _goto("palancas", Vector2(-150, -40))
	var timed: DungeonBits.Lever = p.levers[0]
	var door: Door = df.doors["1,5,N"]
	_check(not door.is_open, "la reja azul arranca cerrada")
	# Un golpe de espada de verdad: el jugador al lado de la palanca, mirándola.
	main.player.global_position = timed.global_position + Vector2(0, 20)
	main.player.reset_physics_interpolation()
	main.player.get_visual().facing = CharacterVisual.UP
	await _frames(2)
	main.player.try_attack()
	await _real(0.5)
	_check(timed.is_pulled and door.is_open, "un golpe de espada la tira y abre la reja de su color")
	_check(timed.time_left > 0.0 and timed.time_left <= 8.0, "por 8 segundos")
	Engine.time_scale = 6.0
	await _real(1.7)
	Engine.time_scale = 1.0
	await _frames(3)
	_check(not timed.is_pulled, "vuelve sola")
	await _real(0.6)
	_check(not door.is_open, "y la reja se cierra")
	_check(not DungeonState.is_open(df.floor_id, "1,5,N"), "no queda guardada")
	var vgate: InnerGate = p.gates[0]
	var hgate: InnerGate = p.gates[1]
	_check(vgate.vertical and not hgate.vertical, "una reja de costado y una de frente")
	_check(not vgate.is_open and hgate.is_open, "alternan: arranca abierta la roja")
	p.levers[2].pull()
	await _frames(2)
	_check(vgate.is_open and not hgate.is_open, "un golpe las cambia")
	_check(p.levers[1].is_pulled, "y la otra palanca de los mismos colores queda igual")
	p.levers[1].pull()
	await _frames(2)
	_check(not vgate.is_open and hgate.is_open, "la de adentro las vuelve a cambiar")


func _plates_and_blocks() -> void:
	_section("bloques")
	var b: RoomPuzzle = df.puzzles["bloques"]
	await _goto("bloques", Vector2(-200, 60))
	var light: PushBlock = _block(b, Vector2i(12, 5))
	var heavy: PushBlock = _block(b, Vector2i(9, 6))
	var origin: Vector2i = (b.room["rect"] as Rect2i).position
	_check(light != null and heavy != null, "un bloque liviano y uno pesado")
	# R3.8b: empujar hacia abajo: parado arriba del bloque, manteniendo "Empujar" con el dedo.
	await _push(light, Vector2i.DOWN)
	_check_eq(light.tile, origin + Vector2i(12, 6), "mantener Empujar lo corre un tile")
	_check(main.player.state == Player.State.FREE and not light.busy, "al soltar, termina el tile y para")
	var heavy_said: Array[bool] = [false]
	heavy.heavy_pushed.connect(func(_b: PushBlock) -> void: heavy_said[0] = true)
	await _push(heavy, Vector2i.RIGHT)
	_check_eq(heavy.tile, origin + Vector2i(9, 6), "el pesado no se mueve")
	_check(heavy_said[0] and main.player.state == Player.State.FREE, "tiembla, avisa y suelta al jugador")
	await _push(light, Vector2i.DOWN)
	_check(not b.is_solved(), "todavía no está en la placa")
	await _goto("galeria", Vector2(400, 0))
	await _goto("bloques", Vector2(-200, 60))
	_check_eq(light.tile, origin + Vector2i(12, 5), "salir y volver a entrar reinicia la sala")
	await _push(light, Vector2i.DOWN, 3)
	_check_eq(light.tile, origin + Vector2i(12, 8), "manteniendo, empuja tres tiles seguidos")
	_check(b.plates[0].down, "con el bloque encima, la placa se hunde")
	_check(b.is_solved() and df.doors["4,3,W"].is_open, "resuelta: se abre la reja verde")
	await _goto("galeria", Vector2(400, 0))
	await _goto("bloques", Vector2(-200, 60))
	_check_eq(light.tile, origin + Vector2i(12, 8), "resuelta, ya no se reinicia")

	_section("placas: todas a la vez")
	var p: RoomPuzzle = df.puzzles["placas"]
	await _goto("placas", Vector2(0, 60))
	var o: Vector2i = (p.room["rect"] as Rect2i).position
	# La baba de la sala queda quieta en un rincón para no cruzarse con los empujes.
	for e: Variant in df.enemies_in("placas"):
		(e as Node).set_physics_process(false)
		(e as Node2D).global_position = Vector2((o + Vector2i(17, 10)) * 32) + Vector2(16, 16)
	await _frames(2)
	var barrel: PushBlock = _block(p, Vector2i(4, 5))
	var block: PushBlock = _block(p, Vector2i(15, 5))
	_check(barrel.kind == "barril", "el barril también se empuja")
	for i: int in 3:
		await _push(barrel, Vector2i.DOWN)
		await _push(block, Vector2i.DOWN)
	_check(barrel.tile == o + Vector2i(4, 8) and block.tile == o + Vector2i(15, 8), "barril y bloque en sus placas")
	_check(not p.is_solved(), "falta la tercera")
	# La tercera la aprieta un enemigo (la baba de la sala).
	for e: Variant in df.enemies_in("placas"):
		(e as Node2D).global_position = Vector2((o + Vector2i(10, 5)) * 32) + Vector2(16, 18)
		(e as Node).set_physics_process(false)
	main.player.global_position = Vector2((o + Vector2i(10, 9)) * 32) + Vector2(16, 16)
	await _frames(4)
	_check(p.plates.all(func(q: PressurePlate) -> bool: return q.down), "una baba encima también la aprieta")
	_check(p.is_solved() and df.doors["2,5,N"].is_open, "con las tres apretadas se abre la reja")
	await _real(0.5)
	_check(df.chests.has("placas:0"), "y aparece el cofre")
	_kill("placas")


func _fire() -> void:
	_section("brasero y antorchas")
	var p: RoomPuzzle = df.puzzles["antorchas"]
	await _goto("antorchas", Vector2(0, 80))
	_check_eq(p.torches.size(), 3, "tres antorchas apagadas")
	_check(not main.player.sword_on_fire(), "la espada arranca apagada")
	main.player.global_position = p.braziers[0].global_position + Vector2(0, 16)
	await _frames(3)
	_check(main.player.sword_on_fire(), "tocar el brasero prende la espada")
	_check(main.player.fire_left <= 4.0, "por 4 segundos")
	p.torches[0].sword_hit(main.player, Vector2.UP, false)
	_check(not p.torches[0].lit, "sin fuego, el golpe no la prende")
	await _real(0.35)
	p.torches[0].sword_hit(main.player, Vector2.UP, true)
	p.torches[1].sword_hit(main.player, Vector2.UP, true)
	_check(p.torches[0].lit and p.torches[1].lit and not p.is_solved(), "con la espada en llamas, sí")
	await _real(0.35)
	p.torches[2].sword_hit(main.player, Vector2.UP, true)
	await _frames(2)
	_check(p.is_solved() and df.doors["1,5,W"].is_open, "las tres prendidas abren la reja roja")

	_section("antorchas en orden, que se apagan")
	var q: RoomPuzzle = df.puzzles["antorchas2"]
	await _goto("antorchas2", Vector2(0, 80))
	_check(q.torches[0].symbol == 0 and q.torches[2].symbol == 2, "cada antorcha tiene su símbolo")
	q.torches[0].set_lit(true)
	await _frames(2)
	_check(not q.torches[0].lit, "fuera de orden, se apagan todas")
	for i: int in [2, 0]:
		q.torches[i].set_lit(true)
	_check(q.torches[2].lit and q.torches[0].lit, "en el orden de la pared, quedan prendidas")
	Engine.time_scale = 6.0
	await _real(1.9)
	Engine.time_scale = 1.0
	await _frames(2)
	_check(not q.torches[2].lit, "a los 10 s se apagan solas")
	for i: int in [2, 0, 1]:
		q.torches[i].set_lit(true)
	await _frames(2)
	_check(q.is_solved(), "las tres en orden y a tiempo la resuelven")
	Engine.time_scale = 6.0
	await _real(2.0)
	Engine.time_scale = 1.0
	_check(q.torches[0].lit, "resuelta, quedan prendidas")


func _light() -> void:
	_section("caminos con luz")
	var p: RoomPuzzle = df.puzzles["luz"]
	await _goto("luz", Vector2(-200, 0))
	var light: LightPuzzle = p.light
	var o: Vector2i = (p.room["rect"] as Rect2i).position
	_check(light != null and light.crystals.size() == 2 and light.eye != null, "rayo, dos cristales y el ojo")
	_check(not light.eye.is_lit, "el rayo arranca sin llegar al ojo")
	var bridge: Vector2i = o + Vector2i(11, 9)
	_check(light.pits.has(bridge) and not light.pits.bridged(bridge), "el pozo no tiene puente")
	(light.crystals[o + Vector2i(8, 5)] as LightPuzzle.Crystal).sword_hit(main.player, Vector2.UP, false)
	_check(light.lit_tiles.has(o + Vector2i(8, 7)), "un golpe gira el cristal y el rayo baja")
	(light.crystals[o + Vector2i(8, 9)] as LightPuzzle.Crystal).turn()
	await _frames(2)
	_check(light.eye.is_lit, "el rayo llega al ojo de piedra")
	_check(light.pits.bridged(bridge), "y donde pasa sobre el pozo aparece un puente de luz")
	_check(p.is_solved(), "la sala queda resuelta")
	await _real(0.5)
	_check(df.chests.has("luz:0"), "y aparece el cofre del otro lado")


func _barrel() -> void:
	_section("barril explosivo")
	var p: RoomPuzzle = df.puzzles["barril"]
	await _goto("barril", Vector2(-200, -40))
	var o: Vector2i = (p.room["rect"] as Rect2i).position
	var bomb: ExplosiveBarrel = _block(p, Vector2i(8, 10)) as ExplosiveBarrel
	var wall: Door = df.doors["3,5,N"]
	_check(bomb != null and not wall.is_open, "barril explosivo junto a la pared agrietada")
	main.player.global_position = Vector2((o + Vector2i(2, 4)) * 32)
	bomb.sword_hit(main.player, Vector2.DOWN, false)
	_check(bomb.lit, "un golpe prende la mecha")
	await _real(1.0)
	_check(not bomb.gone, "titila 2 s antes de explotar")
	await _real(1.4)
	_check(bomb.gone, "explota")
	_check(wall.is_open and DungeonState.is_open(df.floor_id, "3,5,N"), "rompe la pared agrietada (para siempre)")
	_check(p.torches[0].lit, "y prende la antorcha de al lado")
	await _real(0.4)
	_check(df.chests.has("barril:0"), "con la antorcha prendida aparece el cofre")


func _false_wall() -> void:
	_section("muro falso")
	var wall: Door = df.doors["4,4,N"]
	await _goto("muro", Vector2(0, 60))
	_check(wall.is_in_group(&"golpeables") and not wall.is_open, "se le puede pegar")
	for i: int in 2:
		wall.sword_hit(main.player, Vector2.DOWN, false)
		await _real(0.35)
	_check(wall.hits == 2 and not wall.is_open, "suena hueco, pero aguanta dos golpes")
	wall.sword_hit(main.player, Vector2.DOWN, false)
	await _frames(2)
	_check(wall.is_open and DungeonState.is_open(df.floor_id, "4,4,N"), "al tercero se rompe (para siempre)")


# --- Ayudas ---

func _goto(id: String, offset: Vector2) -> void:
	main.player.global_position = df.room_rect(id).get_center() + offset
	main.player.reset_physics_interpolation()
	for i in 4:
		await physics_frame
	await _frames(2)


func _kill(room_id: String) -> void:
	for e: Variant in df.enemies_in(room_id):
		(e as Enemy).apply_hit(99999, main.player.global_position, 0)


func _block(p: RoomPuzzle, local: Vector2i) -> PushBlock:
	var t: Vector2i = (p.room["rect"] as Rect2i).position + local
	for b: PushBlock in p.blocks:
		if b.tile == t:
			return b
	return null


## R3.8b: para al jugador del lado contrario, mantiene "Empujar" con el dedo (un toque de verdad sobre el botón de
## acción) hasta que el bloque avanza `tiles` y suelta; espera a que termine el tile.
func _push(b: PushBlock, dir: Vector2i, tiles: int = 1) -> void:
	var from: Vector2i = b.tile
	main.player.global_position = b.stand_point(dir) - Vector2(dir) * 3.0
	main.player.reset_physics_interpolation()
	await _frames(4)
	var rects: Dictionary = main.controls.button_rects()
	if not rects.has(&"action") or main.controls.interact_text != tr("VERB_PUSH"):
		_check(false, "junto a la piedra, el botón dice Empujar")
		return
	var at: Vector2 = root.get_final_transform() * (rects[&"action"] as Rect2).get_center()
	_touch(at, true)
	var end: int = Time.get_ticks_msec() + 600
	while Time.get_ticks_msec() < end and not b.busy:
		await physics_frame
	end = Time.get_ticks_msec() + 900 * tiles
	while Time.get_ticks_msec() < end and b.busy and absi((b.tile - from).x) + absi((b.tile - from).y) < tiles:
		await physics_frame
	_touch(at, false)
	end = Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < end and b.busy:
		await physics_frame
	await _real(0.1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
