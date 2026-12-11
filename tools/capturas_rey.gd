extends SceneTree
## Capturas del Rey Esqueleto (M5.4b): la Sala del Rey, cada fase con sus avisos (tajo, bomba, tumbas, huesos, combo,
## salto y piedras), las dos transiciones, el remate (la última frase, el sello que se rompe, los carteles y el portal)
## y la vuelta a la aldea (la fiesta y Elías). No toca la partida guardada.
## Uso: godot --path . --windowed --script res://tools/capturas_rey.gd -- <carpeta> [prefijo]

var main: Main
var out: String
var prefix: String = ""
var df: DungeonFloor
var king: SkeletonKing


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "docs/capturas-mazmorra/m5-4b"
	prefix = args[1] if args.size() > 1 else ""
	Main.ask_for_hero = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _wait(0.5)
	main.dialog.close()
	main.call("_new_incursion", 5)
	await _wait(1.0)
	df = main.room as DungeonFloor
	Progress.unlock_bombs()
	main.call("_sync_bombs")
	_tough()
	king = df.enemies_in("jefe").filter(func(e: Variant) -> bool: return e is SkeletonKing)[0]
	DungeonState.give_big_key(df.floor_id)
	for d: Dictionary in df.plan.doors:
		if d["tipo"] == "grande":
			df.call("_on_door_use", df.doors[d["id"]])
	# Antes de entrar: la sala quieta, desde la antesala.
	await _goto(Vector2(0, 330))
	await _shot("01_sala_desde_la_puerta")
	await _goto(Vector2(0, 150))
	await _wait(0.5)
	await _shot("02_nadie_pasa")
	await _wait(2.0)
	await _near(Vector2(-70, 60))
	await _shot("03_rey_cerca")
	# Fase 1: el tajo avisado, el escudo y la bomba.
	await _near(Vector2(0, 50))
	king.call("_start", SkeletonBoss.Attack.SWEEP, main.player.global_position - king.global_position)
	await _wait(0.45)
	await _shot("04_fase1_aviso_tajo")
	await _wait(1.2)
	king.bombed(king.global_position)
	df.explode(king.global_position + Vector2(14, 8), "bomba")
	await _wait(0.5)
	await _shot("05_fase1_bomba")
	king.set("stunned", 0.0)
	# Transición a la fase 2.
	_behind(99999)
	await _wait(1.3)
	await _shot("06_transicion_tumbas")
	await _wait(2.6)
	await _shot("07_fase2_esqueletos")
	_clear_minions()
	await _near(Vector2(0, 170))
	king.call("_start_special", SkeletonKing.Special.BONES)
	await _wait(0.55)
	await _shot("08_fase2_aviso_huesos")
	await _wait(0.45)
	await _shot("09_fase2_huesos")
	await _wait(1.5)
	# Transición a la fase 3.
	_clear_minions()
	_behind(99999)
	await _wait(1.35)
	await _shot("10_transicion_escudo")
	await _wait(1.8)
	await _near(Vector2(0, 40))
	king.call("_start_special", SkeletonKing.Special.COMBO)
	await _wait(0.4)
	await _shot("11_fase3_aviso_combo")
	await _wait(2.5)
	await _near(Vector2(130, 80))
	king.call("_start_special", SkeletonKing.Special.LEAP)
	await _wait(0.7)
	await _shot("12_fase3_aviso_salto")
	await _wait(0.75)
	await _shot("13_fase3_piedras")
	await _wait(1.6)
	# El remate.
	await _near(Vector2(-60, 70))
	_clear_minions()
	for i: int in 20:
		if king.is_dead():
			break
		if king.vulnerable():
			_behind(99999)
		await _wait(0.2)
	await _wait(1.0)
	await _shot("14_remate_ultima_frase")
	await _wait(2.4)
	await _shot("15_remate_sello")
	await _wait(1.6)
	await _shot("16_remate_cartel")
	await _wait(2.6)
	await _shot("17_zona_completada")
	await _wait(3.5)
	await _goto(Vector2(0, 150))
	await _shot("18_sala_con_portal")
	# La vuelta a la aldea.
	main.go_to("aldea")
	await _wait(2.4)
	await _shot("19_la_fiesta")
	for i: int in 3:
		main.dialog.press(0)
		await _wait(0.3)
	await _shot("20_simon_brinda")
	for i: int in 6:
		if main.dialog.is_open():
			main.dialog.press(0)
			await _wait(0.2)
	main.talk("anciano")
	main.dialog.press(0)
	await _wait(0.4)
	await _shot("21_elias")
	quit()


func _tough() -> void:
	main.player.get_health().set("max_hp", 99999)
	main.player.get_health().set_hp(99999)


func _behind(dmg: int) -> void:
	var aim: Vector2 = king.get("_aim")
	king.apply_hit(dmg, king.global_position - aim * 20.0, 0)


func _clear_minions() -> void:
	for e: Node in main.get_tree().get_nodes_in_group("rey_esbirros"):
		if is_instance_valid(e) and not (e as Enemy).is_dead():
			(e as Enemy).apply_hit(99999, (e as Node2D).global_position + Vector2(0, -1), 0)


## El jugador en la Sala del Rey: `offset` desde el centro de abajo.
func _goto(offset: Vector2) -> void:
	var r: Rect2 = df.room_rect("jefe")
	main.player.global_position = Vector2(r.get_center().x, r.end.y - 200.0) + offset
	main.player.reset_physics_interpolation()
	await _wait(0.2)
	main.camera.snap()
	await _wait(0.4)


## El jugador a `offset` del Rey.
func _near(offset: Vector2) -> void:
	main.player.global_position = king.global_position + offset
	main.player.reset_physics_interpolation()
	await _wait(0.1)
	main.camera.snap()
	await _wait(0.2)


func _shot(name_: String) -> void:
	await process_frame
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	img.save_png("res://%s/%s%s.png" % [out, prefix, name_])
	print("captura: ", name_)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
