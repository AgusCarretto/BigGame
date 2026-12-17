extends "res://tests/test_base.gd"
## R3.6b, el menú del jugador: un solo menú que abre y cierra con su desliz, se maneja con el dedo, el mando y el
## teclado, y muestra el "estás acá", los peces y los trofeos. Desde R3.9a tiene cinco pestañas (Bolsa, Diario, Mapa,
## Colección, Opciones) y abre en la Bolsa: lo puesto con su tier y las herramientas están en la pantalla de personaje
## (también se prueban acá, en Equipo).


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
	main.call("_refresh_hud")

	_section("Abrir y cerrar")
	var menu_b: Button = gm.get_node("MenuButton")
	_check(not menu_b.text.contains("+"), "el botón Menú no avisa los puntos: los dice el retrato (R3.9a)")
	_check_eq(main.hud.shown_points(), 3, "el retrato dice +3")
	menu_b.pressed.emit()
	_check(inv.is_open() and paused, "Menú abre el menú del jugador y pausa")
	_check_eq(inv.current_tab(), "bolsa", "abre en la Bolsa")
	_check(not menu_b.visible, "los botones de arriba se esconden")
	var frame: Control = inv.find_child("Frame", true, false)
	_check(frame.modulate.a < 0.5, "entra desde transparente")
	await _real(0.35)
	_check(is_equal_approx(frame.modulate.a, 1.0), "y en un momento está entero")
	var ids: Array = MenuArt.data()["pestanas"]
	_check_eq(ids, ["bolsa", "diario", "mapa", "coleccion", "opciones"], "las cinco pestañas en orden")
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
	inv.close()
	_check(not inv.is_open() and not paused, "cerrar despausa enseguida")
	_check(menu_b.visible, "y vuelven los botones de arriba")
	await _real(0.3)
	_check(not inv.find_child("Root", true, false).visible, "y el menú se termina de ir")

	_section("Personaje > Equipo: lo puesto con su tier y las herramientas")
	var ch: CharacterScreen = main.character
	main.open_character("equipo")
	var weapon: Button = ch.find_child("Slot_arma", true, false)
	_check(weapon != null and _has_text(weapon, tr("IT_OATH_BLADE") + " +2"), "el arma con su nombre y su mejora")
	ch.show_detail("arma")
	_check(ch.detail.body_text().contains(tr("EQUIP_TIER") % 2), "y su tier, en el detalle")
	ch.close_detail()
	_check(_has_text(ch.find_child("Slot_armadura", true, false), tr("IT_BONE_MAIL")), "la coraza")
	var acc: Button = ch.find_child("Slot_accesorio", true, false)
	_check(acc.find_child("Unknown", true, false) != null and not _has_text(acc, tr("EQUIP_EMPTY")), "la ranura de accesorio sin descubrir: un \"?\" sin nombre (R3.8a)")
	acc.pressed.emit()
	_check(ch.detail.body_text() == tr("NOT_DISCOVERED"), "y tocarla dice que todavía no lo descubriste")
	ch.close_detail()
	var rod: Button = ch.find_child("Tool_cana", true, false)
	_check(rod != null and rod.find_child("Unknown", true, false) != null, "sin caña, un \"?\"")
	Progress.rods = ["bambu"]
	Progress.unlock_bombs()
	ch.refresh()
	rod = ch.find_child("Tool_cana", true, false)
	_check(rod.find_child("Unknown", true, false) == null, "con la caña, su dibujo")
	rod.pressed.emit()
	_check(ch.detail.title_text() == tr("TOOL_ROD_BAMBU") or ch.detail.body_text().contains(tr("TOOL_ROD_BAMBU")), "tocarla dice cuál es")
	ch.close_detail()
	_check(_has_text(ch.find_child("Tool_bombas", true, false), str(Progress.bombs)), "las bombas con su cantidad")
	var tools: Array = []
	for n: Node in ch.gear.find_children("Tool_*", "", true, false):
		tools.append(String(n.name))
	tools.sort()
	_check_eq(tools, ["Tool_bombas", "Tool_brujula", "Tool_cana"], "Herramientas solo tiene lo exclusivo: caña, bombas y brújula")
	_check(ch.find_child("Hearts", true, false).find_child("Pieces", true, false) != null, "los pedazos de corazón van junto a los corazones")
	(ch.find_child("Tool_bombas", true, false) as Button).pressed.emit()
	_check(ch.detail.body_text().contains(str(Progress.bombs)), "tocar las bombas dice para qué sirven")
	ch.close_detail()
	var hero: CharacterVisual = ch.gear.stage.find_children("*", "CharacterVisual", true, false)[0]
	var touch := InputEventMouseButton.new()
	touch.button_index = MOUSE_BUTTON_LEFT
	touch.pressed = true
	ch.gear.stage.gui_input.emit(touch)
	_check_eq(hero.anim, "slash", "tocar al personaje prueba la espada")
	var facing_before: int = hero.facing
	await _until(func() -> bool: return hero.anim == "idle", 2.0)
	_check(hero.anim == "idle" and hero.facing != facing_before, "y después gira")
	ch.show_view("atributos", false)
	ch.spend("fuerza")
	_check_eq(int(Progress.spent["fuerza"]), 1, "en Atributos se reparte")
	_check_eq(main.hud.shown_points(), 2, "y el retrato se actualiza")
	ch.show_view("equipo", false)
	ch.show_detail("arma")
	ch.detail.bag_requested.emit(int(Progress.equipped["arma"]))
	_check(not ch.is_open() and inv.current_tab() == "bolsa" and inv.detail_visible(), "Ver en la Bolsa lleva a la Bolsa con el arma elegida")

	_section("Bolsa")
	var at: int = inv.cells().find({"tipo": "objeto", "indice": 2})
	inv.tap(at)
	var eq: Button = inv.find_child("EquipButton", true, false)
	_check(eq != null and eq.is_visible_in_tree(), "el detalle tiene Equipar")
	eq.pressed.emit()
	_check(Progress.is_equipped(2), "y equipa")
	_check(_has_text(inv, "✓ " + tr("BAG_WORN")), "lo puesto dice Puesto")
	Progress.potions = 2
	main.player.potions = 2
	Progress.scrolls = 1
	inv.refresh()
	var pot: int = inv.cells().find({"tipo": "pocion"})
	_check(pot >= 0 and inv.cells().has({"tipo": "pergamino"}), "pociones y pergamino van en la Bolsa")
	inv.tap(pot)
	var drink: Button = inv.find_child("DrinkPotion", true, false)
	_check(drink != null and drink.disabled and _has_text(inv, tr("POTION_FULL")), "con la vida llena, Tomar no se puede y dice por qué")
	var hp: Health = main.player.get_health()
	hp.set_hp(hp.hp - 30)
	var before: int = hp.hp
	inv.tap(pot)
	drink = inv.find_child("DrinkPotion", true, false)
	_check(not drink.disabled, "herido, Tomar se puede")
	drink.pressed.emit()
	_check(not inv.is_open() and not paused, "tomarla cierra el menú")
	_check(hp.hp > before and Progress.potions == 1, "y cura gastando una poción (%d → %d)" % [before, hp.hp])
	inv.open_tab("bolsa")

	_section("Diario y Mapa en la superficie")
	inv.show_tab("diario")
	_check(inv.find_child("Now", true, false).is_visible_in_tree(), "el diario arranca con el Ahora:")
	_check(inv.find_child("JournalMap", true, false) == null, "sin el plano (R3.8a: ya tiene su pestaña Mapa)")
	_check(inv.find_child("Notes", true, false).is_visible_in_tree(), "y con el lugar de las notas")
	inv.show_tab("mapa")
	var rm: RegionMap = inv.find_child("RegionMap", true, false)
	_check(rm.is_visible_in_tree() and rm.you.x >= 0, "en la superficie, la pestaña Mapa es la región con estás acá (%s)" % rm.you)
	_check(not inv.find_child("MapCanvas", true, false).is_visible_in_tree(), "sin el mapa de la mazmorra")

	_section("Colección")
	inv.show_tab("pesca")
	_check(inv.current_tab() == "coleccion" and inv.find_child("FishLog", true, false).is_visible_in_tree(), "pesca lleva a Colección, en los peces")
	Progress.fish_records["trucha_arcoiris"] = 48
	Progress.fish["trucha_arcoiris"] = 3
	inv.show_sub("peces")
	(inv.find_child("Fish_trucha_arcoiris", true, false) as Button).pressed.emit()
	_check((inv.find_child("FishLine", true, false) as Label).text.contains(Progress.fish_name("trucha_arcoiris")), "tocar un pez muestra su nombre entero abajo")
	inv.show_sub("trofeos")
	var crown: Control = inv.find_child("Trophy_corona_rey", true, false)
	_check(crown != null and crown.find_child("Unknown", true, false) != null, "la Corona del Rey es un \"?\" antes de tenerla")
	Progress.add_trophy("corona_rey")
	DungeonState.set_cleared("zona1_piso1", "elite")
	inv.show_sub("trofeos")
	crown = inv.find_child("Trophy_corona_rey", true, false)
	_check(crown is TextureRect and crown.find_child("Unknown", true, false) == null, "y la corona de verdad después")
	_check(_has_text(inv.find_child("Bosses", true, false), tr("CAPTAIN_NAME")), "el Capitán vencido aparece en la vitrina")
	_check(not _has_text(inv.find_child("Bosses", true, false), tr("KING_NAME")), "el Rey todavía no")

	_section("Mando y teclado")
	inv.show_tab("opciones")
	_press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_check_eq(inv.current_tab(), "bolsa", "RB pasa a la pestaña siguiente")
	_check(root.gui_get_focus_owner() == inv.find_child("Tab_bolsa", true, false), "con el foco en su pestaña")
	_press_pad(JOY_BUTTON_LEFT_SHOULDER)
	_check_eq(inv.current_tab(), "opciones", "LB vuelve y da la vuelta")
	_press_key(KEY_E)
	_check_eq(inv.current_tab(), "bolsa", "E también avanza")
	_press_pad(JOY_BUTTON_B)
	_check(not inv.is_open() and not paused, "B cierra")
	_press_pad(JOY_BUTTON_START)
	_check(inv.is_open(), "Start abre")
	_press_pad(JOY_BUTTON_START)
	_check(not inv.is_open(), "y cierra")

	_section("Cerrar deja el juego como estaba")
	paused = true
	inv.open()
	inv.close()
	_check(paused, "si había otra pantalla en pausa, sigue en pausa")
	paused = false
	inv.open()
	Input.action_press(&"dodge")
	_press_pad(JOY_BUTTON_B)
	_check(not Input.is_action_pressed(&"dodge"), "el B que cierra el menú no esquiva")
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
