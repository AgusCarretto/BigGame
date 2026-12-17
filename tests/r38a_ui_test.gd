extends "res://tests/touch_base.gd"
## @lento
## R3.8a, errores e interfaz, con toques de verdad (InputEventScreenTouch; touch_base.gd):
## - Equipo: el Daño es el total real (con un punto de Fuerza, 10,3 por tajo) y tocarlo muestra de dónde sale; el
##   punto se aplica de verdad en la pelea (con la fracción acarreada, diez tajos hacen 103).
## - Lo no descubierto es un "?" y al tocarlo dice "Todavía no lo descubriste".
## - HUD: corazones, nivel, oro y hora dentro del mismo marco, con 5 y con 20 corazones, en la aldea y en la mazmorra.
## - FPS: apagados al empezar; se prenden en Opciones y su capa queda debajo del menú.
## - Globos: enteros en pantalla y fuera del HUD.
## - Herrería: cada opción dice qué cambia; la fila de costos va centrada; la coraza se forja (sin niveles).
##
## Para verlo en tamaño de celular: godot --path . --windowed --resolution 2340x1080 --script res://tests/r38a_ui_test.gd

var main: Main
var inv: InventoryPanel


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	Main.points_hint = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.6)
	inv = main.inventory

	_section("FPS: apagados, se prenden en Opciones y quedan debajo del menú")
	var fresh: Node = load("res://core/settings.gd").new()
	_check(not bool(fresh.get("show_fps")), "una configuración nueva arranca sin FPS")
	fresh.free()
	var s: Node = OptionsPanel.settings()
	s.set("show_fps", false)
	_check(not main.game_menu.fps.is_visible_in_tree(), "al empezar, sin contador de FPS")
	await _tap(main.game_menu.get_node("MenuButton"), "el botón Menú")
	await _real(0.4)
	await _tap(inv.find_child("Tab_opciones", true, false), "la pestaña Opciones")
	await _tap(inv.find_child("show_fps", true, false), "Mostrar FPS")
	_check(main.game_menu.fps.is_visible_in_tree(), "el toque en Opciones los prende")
	var fps_layer: CanvasLayer = main.game_menu.fps.get_parent() as CanvasLayer
	_check(fps_layer.layer < inv.layer and fps_layer.layer < main.game_menu.layer, "y su capa (%d) queda debajo del menú (%d)" % [fps_layer.layer, inv.layer])
	await _tap(inv.find_child("show_fps", true, false), "Mostrar FPS")
	_check(not main.game_menu.fps.is_visible_in_tree(), "otro toque los apaga")

	_section("Personaje: el daño de verdad y de dónde sale (R3.9a: los totales, en Atributos)")
	await _tap(inv.find_child("Close", true, false), "Cerrar")
	await _real(0.3)
	Progress.points = 1
	Progress.spend("fuerza")
	main.player.refresh_stats()
	var ch: CharacterScreen = main.character
	main.open_character("atributos")
	await _real(0.3)
	var dmg: Button = ch.find_child("Total_dano", true, false)
	_check(dmg != null and _has_text(dmg, Attributes.num(10.3)), "con un punto de Fuerza, el Daño dice 10,3 (antes \"+0\")")
	await _tap(dmg, "el Daño")
	_check(ch.detail.body_text().contains(tr("ATTR_FUERZA")) and ch.detail.body_text().contains("10"), "tocarlo muestra el desglose: %s" % ch.detail.body_text())
	await _frames(2)
	var body: Label = ch.detail.find_child("Body", true, false)
	var card: Control = ch.detail.find_child("Card", true, false)
	_check(body.get_global_rect().end.x <= card.get_global_rect().end.x + 0.5 and body.get_global_rect().end.y <= card.get_global_rect().end.y + 0.5, "el desglose entra en la tarjeta (%s en %s)" % [body.get_global_rect(), card.get_global_rect()])
	_check(body.get_line_count() <= body.get_visible_line_count(), "y se lee entero (%d renglones, %d a la vista)" % [body.get_line_count(), body.get_visible_line_count()])
	for id: String in ["corazones", "defensa", "velocidad", "suerte"]:
		ch.close_detail()
		await _tap(ch.find_child("Total_" + id, true, false), "el dato " + id)
		_check(ch.detail.is_open() and ch.detail.body_text() != "", "%s tiene su desglose" % id)
	ch.close_detail()
	ch.show_view("equipo", false)
	await _real(0.2)
	_check(ch.find_child("Hearts", true, false).find_child("Pieces", true, false) != null, "los pedazos de corazón, al lado de los corazones")
	var sum: int = 0
	for _i: int in 10:
		sum += main.player.deal_damage(false)
	_check_eq(sum, 103, "y en la pelea el punto se aplica: diez tajos hacen 103 (10,3 cada uno)")

	_section("Lo no descubierto: \"?\" y \"Todavía no lo descubriste\"")
	var rod: Button = ch.find_child("Tool_cana", true, false)
	_check(rod.find_child("Unknown", true, false) != null, "la caña sin descubrir es un \"?\"")
	await _tap(rod, "la caña")
	_check_eq(ch.detail.body_text(), tr("NOT_DISCOVERED"), "tocarla lo dice")
	ch.close_detail()
	var acc: Button = ch.find_child("Slot_accesorio", true, false)
	await _tap(acc, "el accesorio")
	_check(acc.find_child("Unknown", true, false) != null and ch.detail.body_text() == tr("NOT_DISCOVERED"), "el accesorio, igual")
	ch.close()
	await _real(0.3)
	main.inventory.open_tab("coleccion")
	await _real(0.3)
	await _tap(inv.find_child("Tab_coleccion", true, false), "Colección")
	var fish: Button = inv.find_child("Fish_lucio", true, false)
	await _tap(fish, "un pez sin pescar")
	_check(fish.find_child("Unknown", true, false) != null and _has_text(inv, tr("NOT_DISCOVERED")), "los peces sin pescar, igual")
	await _tap(inv.find_child("Close", true, false), "Cerrar")
	await _real(0.3)

	_section("HUD: todo adentro del mismo marco")
	main.go_to("aldea")
	await _real(0.6)
	for hearts: int in [5, 20]:
		main.player.get_health().setup(hearts * Hearts.PER_HEART * Hearts.QUARTER)
		main.hud.set_gold(9999, 0)
		await _frames(3)
		_check_hud("aldea, %d corazones" % hearts)
	_check(main.hud.clock_text() != "", "en la aldea, con la hora")
	main.go_to("zona1_piso1")
	await _real(0.6)
	for hearts: int in [5, 20]:
		main.player.get_health().setup(hearts * Hearts.PER_HEART * Hearts.QUARTER)
		main.hud.set_gold(9999, 9999)
		main.hud.set_keys(3, true, true)
		main.hud.set_clock("23:59", true)
		await _frames(3)
		_check_hud("mazmorra, %d corazones, oro de la bajada, llaves y hora" % hearts)
	main.hud.set_clock("", false)

	_section("Globos: enteros y fuera del HUD")
	var b := SpeechBubble.new()
	main.add_child(b)
	var cam: Camera2D = main.get_viewport().get_camera_2d()
	var top_left: Vector2 = cam.get_screen_center_position() - Vector2(320, 180)
	for at: Vector2 in [Vector2(60, 40), Vector2(320, 4), Vector2(630, 30)]:
		b.global_position = top_left + at
		b.say("Dicen que en la cueva hay murciélagos que roban monedas de oro.")
		await _frames(4)
		var r: Rect2 = (b.get_child(0) as Control).get_global_rect()
		var screen := Rect2(Vector2.ZERO, Vector2(640, 360))
		var rr := Rect2(b.get_global_transform_with_canvas() * ((b.get_child(0) as Control).position), r.size)
		_check(screen.encloses(rr) and not rr.intersects(main.hud.screen_rect()), "con la cabeza en %s de la pantalla, el globo entero y sin tapar el HUD (%s)" % [at, rr])
	b.queue_free()

	_section("Herrería: qué cambia y la fila de costos")
	Progress.banked = 0
	Progress.mats = {}
	main.smith.open()
	main.smith.select("arma")
	await _frames(2)
	_check(main.smith.change_text().contains("→"), "la espada dice qué cambia antes de pagar: %s" % main.smith.change_text())
	var cost: Control = main.smith.find_child("Cost", true, false)
	var center_x: float = cost.get_global_rect().get_center().x
	_check(absf(center_x - 320.0) < 2.0, "la fila de costos va centrada (%.0f)" % center_x)
	var cells: Array = cost.get_children()
	_check(cells.all(func(c: Control) -> bool: return is_equal_approx(c.size.y, (cells[0] as Control).size.y)), "y alineada (celdas de la misma altura)")
	await _tap(main.smith.find_child("Slot_armadura", true, false), "la coraza")
	_check_eq(main.smith.selected(), "armadura", "el toque elige la coraza")
	_check(main.smith.change_text().contains(Hearts.text(Hearts.QUARTER)) and _has_text(main.smith, tr("IT_BONE_MAIL")), "del Jubón, directo a la Cota de Hueso, con lo que resta: %s" % main.smith.change_text())
	_check(Progress.upgrade_cost("armadura").is_empty(), "y la coraza no tiene niveles que cobrar")
	await _frames(2)
	_check_cost_fits("la Cota")
	Progress.set_tier("cota_hueso")
	main.smith.select("armadura")
	await _frames(2)
	_check(_has_text(main.smith, tr("MAT_OATH_PLATE")), "con la Cota, la próxima forja pide la Placa del Juramento")
	_check_cost_fits("la Coraza Honda")
	await _tap(main.smith.find_child("Close", true, false), "Cerrar")
	_check(not main.smith.is_open(), "Cerrar con el dedo cierra la herrería")
	main.queue_free()
	await _frames(2)
	_finish()


## La fila de costos entra en el panel y ningún nombre de material queda cortado.
func _check_cost_fits(what: String) -> void:
	var cost: Control = main.smith.find_child("Cost", true, false)
	var r: Rect2 = cost.get_global_rect()
	_check(r.position.x >= 24.0 and r.end.x <= 616.0 and r.end.y <= 336.0, "%s: los costos entran en el panel (%s)" % [what, r])
	var cut: Array = []
	for l: Label in cost.find_children("*", "Label", true, false):
		if l.size.x + 0.5 < l.get_minimum_size().x or l.clip_text:
			cut.append(l.text)
	_check(cut.is_empty(), "%s: ningún nombre cortado %s" % [what, cut])


## Todo lo que dibuja el HUD fijo (corazones, nivel, oro y hora) entra en su marco.
func _check_hud(what: String) -> void:
	var hud: Hud = main.hud
	var frame: Rect2 = hud.screen_rect()
	var ok: bool = true
	for i: int in hud.shown_hearts():
		ok = ok and frame.encloses(hud.heart_rect(i))
	_check(ok, "%s: los corazones adentro del marco" % what)
	if hud.clock_text() != "":
		_check(frame.encloses(hud.clock_rect()), "%s: la hora adentro del marco (%s en %s)" % [what, hud.clock_rect(), frame])
	var widths: Dictionary = hud.row_widths()
	for k: String in widths:
		_check(float(widths[k]) + Hud.PAD.x * 2 <= frame.size.x + 0.5, "%s: la fila %s entra en el marco" % [what, k])
	_check(Rect2(0, 0, 640, 360).encloses(frame), "%s: el marco entra en la pantalla" % what)


func _has_text(node: Node, s: String) -> bool:
	if node == null:
		return false
	for l: Node in node.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text.contains(s):
			return true
	return false
