extends "res://tests/test_base.gd"
## R3.6b, el menú del jugador: un solo menú con seis pestañas (Equipo, Bolsa, Diario, Mapa, Colección, Opciones), que
## abre y cierra con su desliz, se maneja con el dedo, el mando y el teclado, y muestra lo puesto con su tier, las
## herramientas, el "estás acá", los peces y los trofeos.


func _initialize() -> void:
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.5)
	var inv: InventoryPanel = main.inventory
	var gm: GameMenu = main.game_menu
	Progress.items = [{"id": "hoja_juramento", "nivel": 2}, {"id": "cota_hueso", "nivel": 0}, {"id": "espada_osea", "nivel": 0}]
	Progress.equipped = {"arma": 0, "armadura": 1}
	Progress.points = 3
	Progress.rods = []
	Progress.trophies = []
	main.player.refresh_stats()
	inv.update_badge()

	_section("Abrir y cerrar")
	var menu_b: Button = gm.get_node("MenuButton")
	_check(menu_b.text.contains("+3"), "el botón Menú avisa los puntos (%s)" % menu_b.text)
	menu_b.pressed.emit()
	_check(inv.is_open() and paused, "Menú abre el menú del jugador y pausa")
	_check_eq(inv.current_tab(), "equipo", "abre en Equipo")
	_check(not menu_b.visible, "los botones de arriba se esconden")
	var frame: Control = inv.find_child("Frame", true, false)
	_check(frame.modulate.a < 0.5, "entra desde transparente")
	await _real(0.35)
	_check(is_equal_approx(frame.modulate.a, 1.0), "y en un momento está entero")
	var ids: Array = MenuArt.data()["pestanas"]
	_check_eq(ids, ["equipo", "bolsa", "diario", "mapa", "coleccion", "opciones"], "las seis pestañas en orden")
	for id: String in ids:
		var tab: Button = inv.find_child("Tab_" + id, true, false)
		var l: Label = tab.get_node("Label") if tab else null
		_check(tab != null and tab.size.y >= 44, "pestaña %s grande para el dedo" % id)
		if l:
			var w: float = UiText.font().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
			_check(l.position.x + w <= tab.size.x - 4, "el nombre de %s entra (%d px)" % [id, w])
	var en: Translation = TranslationServer.get_translation_object("en")
	for id: String in ids:
		var txt: String = en.get_message(InventoryPanel.TAB_KEYS[id]) if en else ""
		var w: float = UiText.font().get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
		_check(txt != "" and 46.0 + w <= InventoryPanel.RAIL_W - 4.0, "en inglés, %s entra (%d px)" % [txt, w])
	_check((inv.find_child("Tab_equipo", true, false).get_node("Badge") as Label).text == "+3", "Equipo también avisa los puntos")
	inv.close()
	_check(not inv.is_open() and not paused, "cerrar despausa enseguida")
	_check(menu_b.visible, "y vuelven los botones de arriba")
	await _real(0.3)
	_check(not inv.find_child("Root", true, false).visible, "y el menú se termina de ir")

	_section("Equipo: lo puesto con su tier, las herramientas y los puntos")
	inv.open()
	var weapon: Button = inv.find_child("Slot_arma", true, false)
	_check(weapon != null and _has_text(weapon, tr("IT_OATH_BLADE") + " +2"), "el arma con su nombre y su mejora")
	_check(_has_text(weapon, tr("EQUIP_TIER") % 2), "y su tier")
	_check(_has_text(inv.find_child("Slot_armadura", true, false), tr("IT_BONE_MAIL")), "la coraza")
	var acc: Button = inv.find_child("Slot_accesorio", true, false)
	_check(acc.disabled and _has_text(acc, tr("EQUIP_EMPTY")), "la ranura de accesorio vacía")
	var rod: Button = inv.find_child("Tool_cana", true, false)
	_check(rod != null and (rod.get_child(0) as Control).modulate.is_equal_approx(MenuArt.MISSING), "sin caña, la caña en silueta")
	Progress.rods = ["bambu"]
	Progress.unlock_bombs()
	inv.refresh()
	rod = inv.find_child("Tool_cana", true, false)
	_check((rod.get_child(0) as Control).modulate.r > 0.9, "con la caña, a color")
	rod.pressed.emit()
	_check(_has_text(inv, tr("TOOL_ROD_BAMBU")), "tocarla dice cuál es")
	_check(_has_text(inv.find_child("Tool_bombas", true, false), str(Progress.bombs)), "las bombas con su cantidad")
	(inv.find_child("SpendPoints", true, false) as Button).pressed.emit()
	(inv.find_child("Plus_fuerza", true, false) as Button).pressed.emit()
	_check_eq(int(Progress.spent["fuerza"]), 1, "Repartir lleva a los + y reparte")
	_check(menu_b.text.contains("+2"), "y el botón Menú se actualiza")
	(inv.find_child("PointsDone", true, false) as Button).pressed.emit()
	_check(inv.find_child("Slot_arma", true, false).is_visible_in_tree(), "Listo vuelve al equipo")
	inv.find_child("Slot_arma", true, false).pressed.emit()
	_check(inv.current_tab() == "bolsa" and inv.detail_visible(), "tocar el arma lleva a la Bolsa con ella elegida")

	_section("Bolsa")
	var at: int = inv.cells().find({"tipo": "objeto", "indice": 2})
	inv.tap(at)
	var eq: Button = inv.find_child("EquipButton", true, false)
	_check(eq != null and eq.is_visible_in_tree(), "el detalle tiene Equipar")
	eq.pressed.emit()
	_check(Progress.is_equipped(2), "y equipa")
	_check(_has_text(inv, "✓ " + tr("BAG_WORN")), "lo puesto dice Puesto")

	_section("Diario y Mapa en la superficie")
	inv.show_tab("diario")
	_check(inv.find_child("Now", true, false).is_visible_in_tree(), "el diario arranca con el Ahora:")
	var jm: RegionMap = inv.find_child("JournalMap", true, false)
	_check(jm.you.x >= 0, "y su plano dice dónde estás (%s)" % jm.you)
	inv.show_tab("mapa")
	var rm: RegionMap = inv.find_child("RegionMap", true, false)
	_check(rm.is_visible_in_tree() and rm.you == jm.you, "en la superficie, la pestaña Mapa es la región con estás acá")
	_check(not inv.find_child("MapCanvas", true, false).is_visible_in_tree(), "sin el mapa de la mazmorra")

	_section("Colección")
	inv.show_tab("pesca")
	_check(inv.current_tab() == "coleccion" and inv.find_child("FishLog", true, false).is_visible_in_tree(), "pesca lleva a Colección, en los peces")
	inv.show_sub("trofeos")
	var crown: Control = inv.find_child("Trophy_corona_rey", true, false)
	_check(crown != null and crown.modulate.r < 0.1, "la Corona del Rey en silueta antes de tenerla")
	Progress.add_trophy("corona_rey")
	DungeonState.set_cleared("zona1_piso1", "elite")
	inv.show_sub("trofeos")
	crown = inv.find_child("Trophy_corona_rey", true, false)
	_check(crown.modulate.r > 0.9, "y a color después")
	_check(_has_text(inv.find_child("Bosses", true, false), tr("CAPTAIN_NAME")), "el Capitán vencido aparece en la vitrina")
	_check(not _has_text(inv.find_child("Bosses", true, false), tr("KING_NAME")), "el Rey todavía no")

	_section("Mando y teclado")
	inv.show_tab("equipo")
	_press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_check_eq(inv.current_tab(), "bolsa", "RB pasa a la pestaña siguiente")
	_check(root.gui_get_focus_owner() == inv.find_child("Tab_bolsa", true, false), "con el foco en su pestaña")
	_press_pad(JOY_BUTTON_LEFT_SHOULDER)
	_press_pad(JOY_BUTTON_LEFT_SHOULDER)
	_check_eq(inv.current_tab(), "opciones", "LB vuelve y da la vuelta")
	_press_key(KEY_E)
	_check_eq(inv.current_tab(), "equipo", "E también avanza")
	_press_pad(JOY_BUTTON_B)
	_check(not inv.is_open() and not paused, "B cierra")
	_press_pad(JOY_BUTTON_START)
	_check(inv.is_open(), "Start abre")
	_press_pad(JOY_BUTTON_START)
	_check(not inv.is_open(), "y cierra")
	await _real(0.3)

	_section("Mapa de la mazmorra")
	main.call("_new_incursion", 1)
	await _until(func() -> bool: return main.room is DungeonFloor, 8.0)
	await _real(0.5)
	_check(main.map.button().visible, "en la mazmorra está el botón Mapa")
	main.map.button().pressed.emit()
	_check(inv.is_open() and inv.current_tab() == "mapa" and main.map.is_open(), "abre el menú en la pestaña Mapa")
	_check(inv.find_child("MapCanvas", true, false).is_visible_in_tree(), "con el mapa del piso")
	var legend: Array[String] = main.map.legend_texts()
	for key: String in ["MAP_YOU", "MAP_DOOR_LOCKED", "MAP_DOOR_PUZZLE", "MAP_DOOR_BIG"]:
		_check(legend.has(tr(key)), "la leyenda explica %s" % tr(key))
	main.map.close()
	_check(not inv.is_open(), "y se cierra")

	_section("Sonidos")
	var audio: Node = root.get_node("Audio")
	for id: String in ["menu_open", "menu_close", "menu_tab"]:
		_check((audio.call("sfx_ids") as Array).has(id), "suena %s" % id)

	main.queue_free()
	await _real(0.1)
	_finish()


func _press_pad(button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	root.push_input(ev)
	var up := InputEventJoypadButton.new()
	up.button_index = button
	up.pressed = false
	root.push_input(up)


func _press_key(key: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.pressed = true
	root.push_input(ev)


func _has_text(node: Node, s: String) -> bool:
	if node == null:
		return false
	for l: Node in node.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text.contains(s):
			return true
	return false


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _until(cond: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await process_frame
