extends SceneTree
## Capturas de R3.12 en docs/capturas-r3/r3-12/<parte>/, a tamaño de celular. Uso (abre ventana; no toca la partida):
##   godot --path . --windowed --resolution 1560x720 --script res://tools/capturas_r3_12.gd -- <a|b|c> [antes|despues] [filtro]
## a: errores de la mazmorra (el personaje contra cada borde, la reja abierta, las columnas, los cofres, el rincón del
##    cofre y la sala de las dos palancas).
## b: la casa (a cuatro momentos, la cama, el cofre abierto), los botones (en reposo, apretados, en recarga, vacíos y el
##    de acción con cada verbo) y lo que tapaban en la aldea.
## c: la aldea: las cercas, la cabaña de Ramiro y su muelle, la plaza, el claro del altar y su sendero, la huerta y el mapa.
## Al personaje se lo empuja de verdad contra cada cosa (move_input), así se ve dónde frena.

var main: Main
var out: String = ""
var when: String = "despues"
var only: String = ""
var _n: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else "a"
	when = args[1] if args.size() > 1 else "despues"
	only = args[2] if args.size() > 2 else ""
	out = "docs/capturas-r3/r3-12/" + part
	Main.ask_for_hero = false
	Main.awakening = false
	Main.points_hint = false
	Main.fresh_start = true
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.story = {"etapa": "libre"}
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(1.0)
	Progress.story = {"etapa": "libre"}
	if has_method("_part_" + part):
		await call("_part_" + part)
	main.queue_free()
	await _wait(0.2)
	quit()


# --- a: mazmorra ---

func _part_a() -> void:
	var df: DungeonFloor = await _floor(1)
	# La sala de las dos palancas (3,3): rincón del cofre, reja abierta y bordes.
	await _room(df, "palancas", Vector2(10, 8.5))
	await _shot("palancas_sala")
	await _push(df, "palancas", Vector2(17.5, 8), Vector2.RIGHT)
	await _shot("borde_este")
	await _push(df, "palancas", Vector2(2.5, 8), Vector2.LEFT)
	await _shot("borde_oeste")
	await _push(df, "palancas", Vector2(6, 9.5), Vector2.DOWN)
	await _shot("borde_sur")
	_pull(df, "palancas", "azul")
	await _wait(0.9)
	await _push(df, "palancas", Vector2(15.5, 5.5), Vector2.UP, 0.25)
	await _shot("reja_abierta_cruzando")
	await _push(df, "palancas", Vector2(15.6, 4.6), Vector2(0.75, -0.65), 0.9)
	await _shot("rincon_del_cofre_por_el_costado")
	_pull(df, "palancas", "azul")
	_pull(df, "palancas", "rojo")
	await _wait(0.9)
	await _push(df, "palancas", Vector2(17.5, 4.6), Vector2.UP, 0.8)
	await _shot("cofre_de_frente")
	await _push(df, "palancas", Vector2(17.2, 4.4), Vector2.RIGHT, 0.5)
	await _shot("reja_abierta_contra_la_pared")
	# Columnas de la encrucijada.
	await _room(df, "encrucijada", Vector2(6.5, 10.4))
	await _push(df, "encrucijada", Vector2(5.0, 9.85), Vector2.RIGHT)
	await _shot("columna_de_costado")
	await _push(df, "encrucijada", Vector2(6.5, 8.6), Vector2.DOWN)
	await _shot("columna_de_atras")


# --- b: la casa y los botones ---

func _part_b() -> void:
	for h: Array in [["dia", 11.0], ["atardecer", 18.6], ["noche", 22.5]]:
		Progress.hour = h[1]
		main.go_to("casa")
		await _wait(1.6)
		main.toast.clear()
		await _wait(0.3)
		await _shot("casa_" + str(h[0]))
	Progress.hour = 11.0
	main.go_to("casa")
	await _wait(1.6)
	main.toast.clear()
	var bed: Node2D = main.room.get_node("Bed")
	_place(bed.global_position + Vector2(0, 10))
	await _wait(0.5)
	await _shot("casa_cama")
	var chest: Node2D = main.room.get_node("StorageChest")
	_place(chest.global_position + Vector2(0, 8))
	main.player.get_visual().facing = CharacterVisual.UP
	await _wait(0.5)
	await _shot("casa_cofre")
	main.open_storage()
	await _wait(0.5)
	await _shot("casa_cofre_abierto")
	main.storage.close()
	await _wait(0.3)
	# Con el gato mudado (secreto de la plaza).
	Progress.secrets["gato"] = "casa"
	Progress.hour = 22.5
	main.go_to("casa")
	await _wait(1.6)
	main.toast.clear()
	await _shot("casa_gato")
	Progress.secrets.erase("gato")
	# Los botones, en la mazmorra (todos a la vista).
	Progress.learn_skill("dash")
	Progress.bomb_bag = 1
	var df: DungeonFloor = await _floor(1)
	main.player.bombs_enabled = true
	main.player.potions = 3
	main.player.bombs = 5
	await _room(df, "palancas", Vector2(10, 8.5))
	await _shot("botones")
	# El dash a media recarga, la poción recién tomada y el de atacar apretado con un dedo de verdad.
	main.player.dodge_cooldown().start(1.0)
	main.player.potion_cooldown().start(2.0)
	var touch := InputEventScreenTouch.new()
	touch.index = 3
	touch.position = main.controls.attack_button_center() * root.get_final_transform().get_scale() + root.get_final_transform().origin
	touch.pressed = true
	Input.parse_input_event(touch)
	await _wait(0.4)
	await _shot("botones_recarga")
	touch = touch.duplicate()
	touch.pressed = false
	Input.parse_input_event(touch)
	main.player.potions = 0
	main.player.bombs = 0
	await _wait(1.5)
	await _shot("botones_vacios")
	main.player.potions = 3
	main.player.bombs = 5
	# Lo que tapaban en la aldea.
	Progress.hour = 11.0
	main.go_to("aldea")
	await _wait(1.6)
	for w: String in ["DungeonEntrance", "StorageChest", "LookAltar", "LookWell", "ShopDoor", "Door_cabana"]:
		var n: Node2D = main.room.find_child(w, true, false)
		if n == null:
			print("falta ", w)
			continue
		_place(n.global_position + Vector2(0, 26))
		main.player.get_visual().facing = CharacterVisual.UP
		await _wait(0.7)
		main.toast.clear()
		await _wait(0.2)
		await _shot("aldea_" + w.to_lower())


# --- c: la aldea ---

func _part_c() -> void:
	Progress.hour = 8.0
	Progress.rods = ["bambu"]
	main.go_to("aldea")
	await _wait(1.6)
	main.toast.clear()
	# Las cercas: contra la de arriba, contra el costado y por la entrada.
	await _against(Vector2(46.2, 44.8), Vector2.DOWN)
	await _shot("cerca_de_atras")
	await _against(Vector2(43.0, 49.6), Vector2.RIGHT)
	await _shot("cerca_de_costado")
	await _against(Vector2(114.6, 41.8), Vector2.UP)
	await _shot("cerca_del_cementerio")
	await _view(Vector2(48.5, 45.4))
	await _shot("huerta_entrada")
	await _view(Vector2(48.5, 48.9))
	await _wait(3.0)
	await _shot("huerta_manana")
	Progress.hour = 15.0
	await _view(Vector2(48.5, 54.4))
	await _wait(2.0)
	await _shot("huerta_tarde")
	for p: Array in [["campos", Vector2(62, 74.5)], ["cabana", Vector2(23.5, 43.6)], ["muelle", Vector2(23, 47.5)], ["plaza", Vector2(57.5, 50.2)], ["plaza_fuente", Vector2(60.5, 49.0)]]:
		await _view(p[1])
		await _shot(p[0])
	Progress.hour = 11.0
	for p: Array in [["letrero", Vector2(61.5, 28.2)], ["sendero", Vector2(55.5, 30.6)], ["altar", Vector2(48.5, 28.4)]]:
		await _view(p[1])
		await _shot(p[0])
	Progress.hour = 22.0
	await _view(Vector2(48.5, 28.4))
	await _wait(1.0)
	await _shot("altar_noche")
	await _view(Vector2(55.5, 30.6))
	await _shot("sendero_noche")
	Progress.hour = 11.0
	main.inventory.open_tab("mapa")
	await _wait(0.5)
	await _shot("mapa")
	main.inventory.close()
	await _wait(0.2)


## Lo pone en ese lugar de la aldea (en tiles), mirando al norte, sin carteles.
func _view(tile: Vector2) -> void:
	_place(tile * 32.0)
	main.player.get_visual().facing = CharacterVisual.UP
	await _wait(0.8)
	main.toast.clear()
	await _wait(0.2)


func _against(tile: Vector2, dir: Vector2) -> void:
	await _view(tile)
	main.player.move_input = dir
	await _wait(0.9)
	main.player.move_input = Vector2.ZERO
	await _wait(0.35)


# --- Ayudas ---

## Tira la primera palanca de ese color de la sala.
func _pull(df: DungeonFloor, id: String, color: String) -> void:
	for l: DungeonBits.Lever in (df.puzzles[id] as RoomPuzzle).levers:
		if l.color_id == color:
			l.pull()
			return


func _floor(n: int) -> DungeonFloor:
	main.go_to("zona1_piso%d" % n)
	await _wait(1.2)
	return main.room as DungeonFloor


## Pone al jugador en esa sala (en tiles de la sala), sin enemigos, con la cámara quieta ahí.
func _room(df: DungeonFloor, id: String, tile: Vector2) -> void:
	main.player.get_health().make_invulnerable(60.0)
	_place(df.room_rect(id).position + tile * 32.0)
	await _wait(0.5)
	for e: Node in get_nodes_in_group(&"enemies"):
		e.queue_free()
	await _wait(0.4)


## Lo pone y lo hace caminar contra algo un rato; después lo suelta.
func _push(df: DungeonFloor, id: String, tile: Vector2, dir: Vector2, secs: float = 0.6) -> void:
	_place(df.room_rect(id).position + tile * 32.0)
	await _wait(0.15)
	main.player.move_input = dir
	await _wait(secs)
	main.player.move_input = Vector2.ZERO
	await _wait(0.35)


func _place(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	if main.camera:
		main.camera.snap()


func _shot(name_: String) -> void:
	_n += 1
	if only != "" and not Array(only.split(",")).any(func(o: String) -> bool: return name_.contains(o)):
		return
	await process_frame
	await process_frame
	var dir: String = "res://" + out
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path: String = "%s/%02d_%s_%s.png" % [dir, _n, name_, when]
	root.get_texture().get_image().save_png(path)
	print("captura: ", path)


func _wait(seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		await process_frame
		t += root.get_process_delta_time()
