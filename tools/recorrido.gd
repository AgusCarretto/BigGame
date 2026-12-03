extends SceneTree
## Recorrido de jugador nuevo, para las revisiones (R1, R2…): partida nueva desde la carga hasta vencer al Capitán
## Esqueleto y volver a la aldea, con una captura numerada por momento y un `datos.txt` con lo medido.
##
## Uso (abre una ventana; no toca la partida guardada, ver core/save.gd):
##   godot --path . --windowed --script res://tools/recorrido.gd -- [carpeta]
##   carpeta: dónde dejar las capturas (por defecto docs/revision/recorrido-<versión>).
##
## Qué hace, en orden:
##  1. Carga, título y prólogo reales (los cuadros 1, 3 y 5, con el subtítulo entero).
##  2. Creación: elige "chica", el nombre "Agus" y colores; la captura se saca ya elegido el cuerpo.
##  3. Despertar real (Simón), la casa y el diario.
##  4. La aldea a pie: el jugador camina con el joystick (move_input) por el camino de la grilla (Village.path).
##     Si el juego tiene guía (Story: el objetivo "Ahora:" y su lugar), la sigue paso a paso, habla con quien
##     tenga que hablar, pelea lo que aparezca y avanza los diálogos con la primera opción. Si no, hace el camino
##     de R1: casa → plaza → casa de Elías → boca de la mazmorra.
##  5. Piso 1: salta de sala en sala sin resolver los puzzles (el orden del camino principal), pelea con el
##     Capitán hasta vencerlo, el descanso, el altar y el mapa.
##  6. Vuelta a pie a la boca, la plaza y el Menú.
## Los tiempos de caminata se miden con el reloj real y se anotan en datos.txt.

const WALK_TIMEOUT: float = 40.0
## Salas del piso 1 en el orden del camino principal (y las opcionales donde las vería un jugador curioso).
const FLOOR1: Array = [
	["entrada", Vector2(0, 40), "piso1_01_entrada"],
	["babas", Vector2(-120, 40), "piso1_02_babas_pelea"],
	["placas", Vector2(0, 40), "piso1_04_placas"],
	["palancas", Vector2(0, 90), "piso1_03_palancas_opcional"],
	["antorchas", Vector2(0, 60), "piso1_05_antorchas"],
	["barriles", Vector2(150, 40), "piso1_06_barriles_opcional"],
	["encrucijada", Vector2(-150, 60), "piso1_08_encrucijada"],
	["murcielagos", Vector2(0, 60), "piso1_07_murcielagos"],
	["eco", Vector2(0, 40), "piso1_12_eco_secreto"],
	["llave_grande", Vector2(60, 0), "piso1_09_llave_grande"],
]

var out: String = ""
var boot: Boot
var main: Main
var notes: PackedStringArray = []
var _n: int = 0
var _start_ms: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	out = "docs/revision/recorrido-v" + version
	for a: String in args:
		if not a.begins_with("--"):
			out = a
	_start_ms = Time.get_ticks_msec()
	_note("Recorrido v%s, %s" % [version, Time.get_datetime_string_from_system()])
	await _start()
	await _village()
	await _floor1()
	await _back_home()
	_write_notes()
	quit()


# --- 1 a 3: inicio, creación y despertar ---

func _start() -> void:
	boot = load("res://game/start/boot.tscn").instantiate()
	root.add_child(boot)
	current_scene = boot
	await _wait(0.35)
	await _shot("carga")
	await _until(func() -> bool: return boot.title != null, 12.0)
	await _wait(1.6)
	await _shot("titulo")
	boot.start_new()
	await process_frame
	var pr: Prologue = boot.prologue
	for i: int in pr.frame_count():
		await _until(func() -> bool: return pr.index >= i, 30.0)
		# Casi al final del cuadro, con el subtítulo entero.
		await _wait(maxf(0.5, pr.frame_length(i) - 0.5))
		if i in [0, 2, 4]:
			await _shot("prologo_cuadro%d" % (i + 1))
	pr.skip()
	await _until(func() -> bool: return _find_main() != null, 15.0)
	main = _find_main()
	await _until(func() -> bool: return main.creation != null and main.creation.is_open(), 10.0)
	var cp: CreationPanel = main.creation
	cp.pick_body("chica")
	for pick: Array in [["piel", "amber"], ["pelo", "ginger"], ["ropa", "navy"]]:
		cp.pick_color(pick[0], pick[1])
	cp.set_hero_name("Agus")
	await _wait(1.0)
	await _shot("creacion")
	cp.confirm()
	_note("Control del personaje desde Nueva partida: se mide al cerrar el despertar.")
	# El despertar: las piedritas y las frases de Simón.
	await _until(func() -> bool: return main.dialog.is_open(), 10.0)
	var line: int = 1
	while main.dialog.is_open():
		main.dialog.skip_reveal()
		await _wait(0.4)
		if line in [1, 3]:
			await _shot("despertar_simon_%d" % line)
		main.dialog.press(0)
		line += 1
		await _wait(0.3)
	_note("Despertar terminado a los %.0f s de Nueva partida (reloj real, con esperas de captura)." % _elapsed())
	await _wait(1.0)
	await _shot("casa_despues_del_despertar")
	main.inventory.open()
	main.inventory.show_tab("diario")
	await _wait(0.6)
	await _shot("diario_dia1")
	main.inventory.close()
	await _wait(0.3)


# --- 4: la aldea ---

func _village() -> void:
	# Salir de casa por la puerta.
	await _use_nearest_from(main.room.player_spawn() if main.room.has_method("player_spawn") else main.player.global_position)
	await _until(func() -> bool: return main.room is Village, 6.0)
	await _wait(1.2)
	await _shot("aldea_al_salir_de_casa")
	var v: Village = main.room as Village
	var guide: Object = _story()
	if guide != null:
		await _follow_story(guide)
	else:
		await _route_r1(v)
	_note("Primera sala de la mazmorra a los %.0f s de Nueva partida." % _elapsed())


## El camino de R1: sin guía, el jugador prueba la plaza, va a lo de Elías (lo que pidió Simón) y sigue el camino
## del norte hasta la boca.
func _route_r1(v: Village) -> void:
	var t: float = await _walk(v.plaza_spawn(), "casa → plaza")
	await _shot("plaza")
	t = await _walk(v.place_door("casa_elias"), "plaza → casa de Elías")
	await _shot("puerta_de_elias")
	await _use_focused()
	await _until(func() -> bool: return main.room_id == "casa_elias", 6.0)
	await _wait(1.0)
	await _shot("casa_de_elias_adentro")
	var elder: Node2D = _talker()
	if elder:
		await _walk_direct(elder.global_position + Vector2(0, 20))
		await _use_focused()
		await _wait(0.6)
		if main.dialog.is_open():
			main.dialog.skip_reveal()
			_note("Elías dice: '%s' Opciones: %s" % [main.dialog.text(), str(main.dialog.option_texts())])
			await _shot("elias_saludo")
			main.dialog.close()
	await _leave_interior()
	v = main.room as Village
	t = await _walk(_mouth(v) + Vector2(0, 26), "casa de Elías → boca")
	await _shot("boca_de_la_mazmorra")
	await _enter_dungeon()


## Con guía (R2): sigue el objetivo "Ahora:" (Story.target) hasta llegar a la mazmorra. En cada parada: diálogos
## con la primera opción, peleas con lo que haya cerca y una captura.
func _follow_story(guide: Object) -> void:
	var guard: int = 0
	while not (main.room is DungeonFloor) and guard < 30:
		guard += 1
		if main.dialog.is_open():
			await _read_dialog("escena")
			continue
		await _fight_nearby(220.0)
		var goal: String = str(guide.call("now_text"))
		var target: Vector2 = guide.call("target_position", main)
		_note("Ahora: %s" % goal)
		if target == Vector2.INF:
			await _wait(0.5)
			continue
		var from_room: String = main.room_id
		await _walk(target, "→ %s" % goal)
		await _shot("objetivo_%s" % str(guide.call("stage")))
		await _use_focused()
		await _wait(0.5)
		if main.room_id != from_room and not (main.room is DungeonFloor):
			await _wait(1.0)


func _story() -> Object:
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if c["class"] == "Story":
			return load(c["path"]).new()
	return null


func _mouth(v: Village) -> Vector2:
	var e: Node2D = v.find_child("DungeonEntrance", true, false)
	return e.global_position if e else v.player_spawn()


func _enter_dungeon() -> void:
	await _use_focused()
	await _wait(0.6)
	if main.choice.is_open():
		main.choice.press(0)
	await _until(func() -> bool: return main.room is DungeonFloor, 8.0)
	await _wait(1.0)


# --- 5: el piso 1 ---

func _floor1() -> void:
	if not (main.room is DungeonFloor):
		main.call("_new_incursion", 1)
		await _wait(1.0)
	var df: DungeonFloor = main.room as DungeonFloor
	for s: Array in FLOOR1:
		_place(df.room_rect(s[0]).get_center() + (s[1] as Vector2))
		await _wait(1.0)
		await _shot(s[2])
	# El élite: entrar, ver la embestida y pelear hasta vencerlo.
	_place(df.room_rect("elite").get_center() + Vector2(-200, 60))
	await _wait(1.6)
	await _shot("piso1_10_elite_entrada")
	var cap: Node = null
	for e: Variant in df.enemies_in("elite"):
		if e is CaptainSkeleton:
			cap = e
	if cap:
		await _until(func() -> bool: return cap.get("state") == SkeletonBoss.State.WINDUP, 8.0)
		await _shot("piso1_10_capitan_embestida")
		main.player.get_health().make_invulnerable(60.0)
		while is_instance_valid(cap) and not (cap as Enemy).get_health().is_dead():
			(cap as Enemy).apply_hit(40, (cap as Node2D).global_position + Vector2(-20, 0), 0)
			await _wait(0.35)
		await _wait(0.25)
		await _shot("piso1_10_capitan_remate")
		await _wait(1.4)
		await _shot("piso1_10_capitan_vencido")
	_place(df.room_rect("descanso").get_center() + Vector2(-60, 60))
	await _wait(1.0)
	await _shot("piso1_11_descanso")
	var altars: Array[Node] = df.find_children("*", "Altar", true, false)
	if not altars.is_empty():
		df.altar_touched.emit(altars[0])
		await _wait(0.6)
		await _shot("piso1_11_altar_bendiciones")
		main.blessing.pick(0)
		await _wait(0.4)
	main.map.open()
	await _wait(0.6)
	await _shot("piso1_mapa")
	main.map.close()


# --- 6: la vuelta ---

func _back_home() -> void:
	main.player.get_health().make_invulnerable(0.0)
	main.call("_walk_home")
	await _until(func() -> bool: return main.room is Village, 8.0)
	await _wait(1.2)
	await _shot("vuelta_boca_de_la_mazmorra")
	if main.dialog.is_open():
		await _read_dialog("vuelta")
	var v: Village = main.room as Village
	await _walk(v.plaza_spawn(), "boca → plaza")
	await _shot("vuelta_plaza")
	main.game_menu.open()
	await _wait(0.4)
	await _shot("extra_menu_abierto")
	main.game_menu.close()


# --- Ayudas ---

## Camina con el joystick por el camino de la grilla. Devuelve los segundos que tardó.
func _walk(to: Vector2, label: String) -> float:
	var v: Village = main.room as Village
	if v == null:
		return await _walk_direct(to)
	var t0: int = Time.get_ticks_msec()
	var pts: PackedVector2Array = v.path(main.player.global_position, to)
	var end: int = t0 + int(WALK_TIMEOUT * 1000.0)
	var stuck: int = 0
	for p: Vector2 in pts:
		var check_at: int = Time.get_ticks_msec() + 500
		var last: Vector2 = main.player.global_position
		var tries: int = 0
		while main.player.global_position.distance_to(p) > 6.0 and Time.get_ticks_msec() < end:
			if main.dialog.is_open():
				main.player.move_input = Vector2.ZERO
				await _read_dialog("en el camino")
			var dir: Vector2 = (p - main.player.global_position).normalized()
			main.player.move_input = dir
			await physics_frame
			if Time.get_ticks_msec() >= check_at:
				check_at = Time.get_ticks_msec() + 500
				if main.player.global_position.distance_to(last) < 4.0:
					# Trabado contra algo que la grilla no marca: de costado un rato y, si sigue, al punto siguiente.
					tries += 1
					stuck += 1
					var side: Vector2 = dir.orthogonal() * (1.0 if tries % 2 == 1 else -1.0)
					for k: int in 18:
						main.player.move_input = side
						await physics_frame
					if tries >= 4:
						_place(p)
				last = main.player.global_position
	main.player.move_input = Vector2.ZERO
	var secs: float = (Time.get_ticks_msec() - t0) / 1000.0
	_note("Caminata %s: %.1f s (%d px)%s" % [label, secs, roundi(_length(pts)), (" — se trabó %d veces" % stuck) if stuck > 0 else ""])
	await _wait(0.5)
	return secs


func _walk_direct(to: Vector2) -> float:
	var t0: int = Time.get_ticks_msec()
	var end: int = t0 + 8000
	while main.player.global_position.distance_to(to) > 6.0 and Time.get_ticks_msec() < end:
		main.player.move_input = (to - main.player.global_position).normalized()
		await physics_frame
	main.player.move_input = Vector2.ZERO
	await _wait(0.3)
	return (Time.get_ticks_msec() - t0) / 1000.0


func _length(pts: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	return total


## Usa lo que está a tiro (el botón de acción).
func _use_focused() -> void:
	main.interaction.refresh()
	if is_instance_valid(main.interaction.focused):
		main.interaction.focused.interact()
	await _wait(0.5)


func _use_nearest_from(at: Vector2) -> void:
	var best: Interactable = null
	var best_d: float = INF
	for n: Node in get_nodes_in_group(&"interactables"):
		var it := n as Interactable
		if it and it.enabled and it.verb == Interactable.Verb.ENTER or it and it.verb == Interactable.Verb.EXIT:
			var d: float = it.global_position.distance_to(at)
			if d < best_d:
				best = it
				best_d = d
	if best:
		await _walk_direct(best.global_position + Vector2(0, -4))
		await _use_focused()


func _leave_interior() -> void:
	for n: Node in get_nodes_in_group(&"interactables"):
		var it := n as Interactable
		if it and it.verb == Interactable.Verb.EXIT:
			await _walk_direct(it.global_position)
			await _use_focused()
			break
	await _until(func() -> bool: return main.room is Village, 6.0)
	await _wait(1.0)


## Lee un diálogo entero con la primera opción, con una captura de la primera línea.
func _read_dialog(tag: String) -> void:
	var first: bool = true
	var guard: int = 0
	while main.dialog.is_open() and guard < 20:
		guard += 1
		main.dialog.skip_reveal()
		await _wait(0.35)
		_note("  %s: %s" % [main.dialog.speaker(), main.dialog.text()])
		if first:
			await _shot("%s_%s" % [tag.replace(" ", "_"), main.dialog.speaker().to_lower().replace(" ", "_")])
			first = false
		main.dialog.press(0)
		await _wait(0.3)


## Pelea con los enemigos que haya cerca: se acerca y pega (el botón de ataque, como un jugador).
func _fight_nearby(radius: float) -> void:
	var guard: int = 0
	while guard < 400:
		guard += 1
		var target: Node2D = null
		for e: Node in get_nodes_in_group(&"enemies"):
			var en := e as Enemy
			if en and not en.get_health().is_dead() and en.global_position.distance_to(main.player.global_position) < radius:
				target = en
		if target == null:
			return
		if guard == 1:
			await _shot("pelea")
		var to: Vector2 = target.global_position - main.player.global_position
		main.player.move_input = to.normalized() if to.length() > 24.0 else Vector2.ZERO
		Input.action_press(&"attack")
		await physics_frame
		Input.action_release(&"attack")
		await physics_frame
	main.player.move_input = Vector2.ZERO


## Lo primero que se puede "Hablar" en el lugar (dentro de una casa, su dueño).
func _talker() -> Node2D:
	for n: Node in get_nodes_in_group(&"interactables"):
		var it := n as Interactable
		if it and it.enabled and it.verb == Interactable.Verb.TALK:
			return it
	return null


func _find_main() -> Main:
	for c: Node in root.get_children():
		if c is Main:
			return c
	return null


func _place(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	main.camera.snap()


func _elapsed() -> float:
	return (Time.get_ticks_msec() - _start_ms) / 1000.0


func _note(s: String) -> void:
	print(s)
	notes.append(s)


func _write_notes() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	var f := FileAccess.open("res://%s/datos.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(notes) + "\n")
	f.close()


func _shot(name_: String) -> void:
	await process_frame
	await process_frame
	_n += 1
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	var file: String = "%02d_%s.png" % [_n, name_]
	img.save_png("res://%s/%s" % [out, file])
	print("captura: ", file)


func _until(cond: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await process_frame


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
