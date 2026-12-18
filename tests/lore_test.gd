extends "res://tests/touch_base.gd"
## @lento
## R3.8c, la historia en la mazmorra (los toques, de verdad: touch_base.gd):
## - Cada lectura de data/lecturas.json está en la fila de abajo de la pared norte de su sala, sobre piso libre, sin
##   decoración ni puerta al lado; cada piso tiene una en el camino principal y otra escondida.
## - Las que dan una pista apuntan a una pared secreta de verdad, en esa sala y de ese lado.
## - Ningún texto pasa de 3 renglones en el cuadro de diálogo (en castellano y en inglés).
## - Con la sala en pelea no se lee; sin enemigos, el botón de acción abre el texto y lo marca leído.
## - Diario > Notas: por piso, con "?" lo que falta; tocar una leída la vuelve a abrir.
## - Elías tiene su línea solo con todo leído y la zona 1 terminada, una vez.

var main: Main


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	Main.points_hint = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.6)
	Progress.hero = {"cuerpo": "chica", "nombre": "Agus"}
	Progress.story = {"etapa": "libre"}
	_data()
	await _places()
	await _lines()
	await _reading()
	await _journal()
	await _elias()
	_save_roundtrip()
	main.queue_free()
	await _frames(2)
	_finish()


func _data() -> void:
	_section("datos: cada piso con lo suyo")
	_check_eq(Lore.floors(), [1, 2, 3, 4, 5] as Array[int], "lecturas en los cinco pisos")
	var ids: Dictionary = {}
	for n: int in Lore.floors():
		var list: Array = Lore.of_floor(n)
		_check(list.size() >= 2 and list.size() <= 3, "piso %d: 2 o 3 lecturas (%d)" % [n, list.size()])
		var paths: Array = list.map(func(e: Dictionary) -> String: return str(e["camino"]))
		_check(paths.has("principal") and paths.has("escondida"), "piso %d: una en el camino y una escondida" % n)
		for e: Dictionary in list:
			_check(not ids.has(e["id"]), "%s: id único" % e["id"])
			ids[e["id"]] = true
			for k: String in ["texto", "titulo"]:
				_check(tr(str(e[k])) != str(e[k]), "%s: %s traducido" % [e["id"], k])
	var hints: int = Lore.all().filter(func(e: Dictionary) -> bool: return e.has("pista")).size()
	_check(hints >= 1, "al menos una da una pista de una pared secreta (%d)" % hints)


func _places() -> void:
	_section("lugares: en la pared norte, sobre piso libre, sin nada al lado")
	for n: int in Lore.floors():
		main.go_to("zona1_piso%d" % n)
		await _real(0.8)
		var df: DungeonFloor = main.room as DungeonFloor
		_check(df != null, "piso %d armado" % n)
		if df == null:
			continue
		var hidden: Dictionary = df.hidden_rooms()
		for e: Dictionary in Lore.of_floor(n):
			var rid: String = str(e["sala"])
			var tag: String = "piso %d, %s" % [n, e["id"]]
			var room: Room = df.rooms.get(rid)
			_check(room != null, "%s: la sala %s existe" % [tag, rid])
			if room == null:
				continue
			var x: int = int(e["x"])
			var spot: LoreSpot = df.find_child("Lore_" + str(e["id"]), false, false) as LoreSpot
			_check(spot != null, "%s: está en el piso" % tag)
			_check(room.lore_columns.has(x), "%s: la sala sabe que esa columna es de una lectura" % tag)
			for dx: int in [-1, 0, 1]:
				var wall := Vector2i(x + dx, 2)
				_check(not room.call("_is_floor", wall) and not room.sealed.has(wall), "%s: pared maciza en la columna %d" % [tag, x + dx])
			_check(room.call("_is_floor", Vector2i(x, 3)), "%s: se lee desde el piso" % tag)
			var front: Dictionary = DungeonFloor.door_front_cells(df.plan, df.plan.room(rid))
			_check(not front.has(Vector2i(x, 3)), "%s: no tapa la entrada de una puerta" % tag)
			var cols := Rect2((x - 1) * FloorPlan.TILE + 1, 0, FloorPlan.TILE * 3 - 2, FloorPlan.TILE * 3)
			var near: Array[String] = []
			var deco: Node = room.find_child("WallDecor", false, false)
			for d: Node in (deco.get_children() if deco else []):
				var sp: Sprite2D = d as Sprite2D
				if sp and Rect2(sp.position, sp.region_rect.size).intersects(cols):
					near.append(sp.name)
			for d: Node in room.get_children():
				if d is WallDetail and (d as WallDetail).position.x > cols.position.x - FloorPlan.TILE and (d as WallDetail).position.x < cols.end.x:
					near.append("detalle")
			for dx: int in [-1, 0, 1]:
				for y: int in 3:
					if room.call("_char", Vector2i(x + dx, y)) == "T":
						near.append("antorcha")
			_check(near.is_empty(), "%s: sin decoración al lado %s" % [tag, str(near)])
			if str(e["camino"]) == "escondida":
				_check(hidden.has(rid) or _off_route(df, rid), "%s: está fuera del camino" % tag)
			else:
				_check(not hidden.has(rid), "%s: está a la vista, en el camino" % tag)
			if e.has("pista"):
				var parts: PackedStringArray = str(e["pista"]).split(" ")
				var side: String = {"norte": "N", "sur": "S", "oeste": "W", "este": "E"}[parts[1]]
				var found: bool = false
				for d: Dictionary in df.plan.doors:
					if d["tipo"] == parts[0] and (d["a"] == rid or d["b"] == rid) and FloorPlan.side_from(d, rid) == side:
						found = true
				_check(found, "%s: la pista apunta a un %s al %s de verdad" % [tag, parts[0], parts[1]])


## Fuera del camino: ni la entrada, ni la del jefe, ni de paso entre ellas (una sala con una sola puerta).
func _off_route(df: DungeonFloor, rid: String) -> bool:
	var r: Dictionary = df.plan.room(rid)
	if str(r["cfg"].get("tipo", "")) in ["inicio", "jefe"]:
		return false
	var doors: int = df.plan.doors.filter(func(d: Dictionary) -> bool: return d["a"] == rid or d["b"] == rid).size()
	return doors == 1


func _lines() -> void:
	_section("textos: hasta 3 renglones en el cuadro, en los dos idiomas")
	var was: String = TranslationServer.get_locale()
	for loc: String in ["es", "en"]:
		TranslationServer.set_locale(loc)
		for e: Dictionary in Lore.all():
			main.dialog.open(tr(Lore.kind_key(e)), "", tr(str(e["texto"])), [{"text": tr("SECRET_OK")}])
			main.dialog.skip_reveal()
			await _frames(2)
			var label: Label = main.dialog.get("_text")
			_check(label.get_line_count() <= 3, "%s (%s): %d renglones" % [e["id"], loc, label.get_line_count()])
			_check(main.dialog.text_bottom() <= main.dialog.options_top(), "%s (%s): el texto no queda debajo de Seguir" % [e["id"], loc])
			main.dialog.close()
		for k: String in ["ELIAS_ELEVEN_INTRO", "ELIAS_ELEVEN", "ELIAS_ELEVEN_HAND"]:
			main.dialog.open("", "", tr(k), [{"text": tr("SECRET_OK")}])
			main.dialog.skip_reveal()
			await _frames(2)
			_check((main.dialog.get("_text") as Label).get_line_count() <= 3, "%s (%s): hasta 3 renglones" % [k, loc])
			main.dialog.close()
	# Tocar Seguir antes de que el texto termine de aparecer no deja al próximo cuadro midiendo lo que se veía: uno de
	# 3 renglones igual crece (antes el tercero quedaba a la altura del botón).
	main.dialog.open("", "", tr("ELIAS_ELEVEN_HAND"), [{"text": tr("SECRET_OK")}])
	await _frames(1)
	main.dialog.press(0)
	await _frames(2)
	main.dialog.open(tr(Lore.kind_key(Lore.find("p2_platos"))), "", tr("LORE_P2_PLATES"), [{"text": tr("SECRET_OK")}])
	main.dialog.skip_reveal()
	await _frames(2)
	_check((main.dialog.get("_text") as Label).get_line_count() == 3 and main.dialog.text_bottom() <= main.dialog.options_top(), "tras cerrar uno a medio aparecer, el de 3 renglones crece igual")
	main.dialog.close()
	TranslationServer.set_locale(was)
	await _frames(2)


func _reading() -> void:
	_section("leer: nunca en pelea; con el botón de acción, de verdad")
	Progress.lore = []
	main.go_to("zona1_piso1")
	await _real(0.8)
	var df: DungeonFloor = main.room as DungeonFloor
	var e: Dictionary = Lore.find("p1_lista")
	var spot: LoreSpot = df.find_child("Lore_p1_lista", false, false) as LoreSpot
	_check(df.alive_in(str(e["sala"])) > 0, "la sala de la lista tiene enemigos al llegar")
	await _stand(spot.global_position + Vector2(16, 50))
	await _real(0.2)
	_check(not spot.use_point().enabled, "en pelea no se puede leer")
	await _action_tap()
	_check(not main.dialog.is_open() and not Lore.is_read("p1_lista"), "el toque no abre nada en pelea")
	for en: Node in root.get_tree().get_nodes_in_group(&"enemies"):
		if en is Enemy:
			(en as Enemy).apply_hit(9999, main.player.global_position, 0)
	await _real(1.0)
	_check(spot.use_point().enabled, "sin enemigos, se puede leer")
	await _stand(spot.global_position + Vector2(16, 50))
	await _real(0.2)
	_check(main.controls.interact_text == tr("VERB_READ"), "el botón dice Leer (%s)" % main.controls.interact_text)
	await _action_tap()
	_check(main.dialog.is_open(), "el toque abre la lectura")
	main.dialog.skip_reveal()
	_check_eq(main.dialog.text(), tr("LORE_P1_LIST"), "el texto de la lista")
	_check_eq(main.dialog.speaker(), tr("LORE_KIND_INSCRIPTION"), "quién habla: una inscripción")
	_check(Lore.is_read("p1_lista"), "queda leída")
	var ok: Button = _dialog_button()
	await _tap(ok, "Seguir")
	await _real(0.2)
	_check(not main.dialog.is_open(), "Seguir cierra")
	_check(Progress.to_dict()["lecturas"].has("p1_lista"), "se guarda")
	# Releer no la suma dos veces.
	await _action_tap()
	main.dialog.skip_reveal()
	await _tap(_dialog_button(), "Seguir")
	await _real(0.2)
	_check_eq(Lore.read_count(), 1, "releer no la cuenta otra vez")


func _journal() -> void:
	_section("Diario > Notas: por piso, con ? lo que falta")
	Progress.lore = ["p1_lista", "p3_turnos"]
	var inv: InventoryPanel = main.inventory
	inv.open()
	await _real(0.3)
	inv.show_tab("diario")
	await _real(0.3)
	var count: Label = inv.find_child("NotesCount", true, false) as Label
	_check(count != null and count.text == tr("JOURNAL_NOTES_COUNT") % [2, Lore.all().size()], "cuenta 2 de %d" % Lore.all().size())
	for e: Dictionary in Lore.all():
		var slot: Control = inv.find_child("Note_" + str(e["id"]), true, false) as Control
		_check(slot != null and slot.is_visible_in_tree(), "%s: tiene su lugar" % e["id"])
		if slot == null:
			continue
		var read: bool = Progress.lore.has(e["id"])
		_check_eq(slot.find_child("Read", false, false) != null, read, "%s: se puede tocar solo si está leída" % e["id"])
		if not read:
			var mark: Label = slot.get_child(0) as Label
			_check(mark != null and mark.text == "?", "%s: con ?" % e["id"])
	var tap: Button = inv.find_child("Note_p3_turnos", true, false).find_child("Read", false, false) as Button
	await _tap(tap, "nota de los turnos")
	await _real(0.2)
	var view: Control = inv.find_child("NoteView", true, false) as Control
	_check(view != null and view.is_visible_in_tree(), "tocarla la abre")
	if view:
		_check_eq((view.find_child("Text", true, false) as Label).text, tr("LORE_P3_SHIFTS"), "con su texto")
		_check_eq((view.find_child("Title", true, false) as Label).text, tr("LORE_P3_SHIFTS_T"), "y su título")
		await _tap(view.find_child("Close", true, false) as Button, "Cerrar")
		await _real(0.2)
		_check(inv.find_child("NoteView", true, false) == null, "Cerrar la cierra")
	_check(inv.visible, "el menú sigue abierto")
	inv.close()
	await _real(0.3)


func _elias() -> void:
	_section("Elías: una línea nueva con todo leído y la zona 1 terminada")
	Progress.story = {"etapa": "libre", "rey": 3}
	Progress.lore = []
	for e: Dictionary in Lore.all().slice(0, Lore.all().size() - 1):
		Progress.lore.append(e["id"])
	main.talk("anciano")
	await _frames(2)
	_check(main.dialog.text() != tr("ELIAS_ELEVEN_INTRO"), "con una sin leer, nada nuevo")
	main.dialog.close()
	await _frames(2)
	Progress.lore.append(Lore.all().back()["id"])
	Progress.story = {"etapa": "libre", "rey": 2}
	main.talk("anciano")
	await _frames(2)
	_check(main.dialog.text() != tr("ELIAS_ELEVEN_INTRO"), "con el Rey en pie, nada nuevo")
	main.dialog.close()
	await _frames(2)
	Progress.story = {"etapa": "libre", "rey": 3}
	main.talk("anciano")
	await _frames(2)
	_check_eq(main.dialog.text(), tr("ELIAS_ELEVEN_INTRO"), "todo leído y el Rey vencido: se lo contás")
	await _tap(_dialog_button(), "▶")
	await _real(0.2)
	_check_eq(main.dialog.text(), tr("ELIAS_ELEVEN"), "y Elías contesta")
	_check_eq(main.dialog.speaker(), tr("NPC_ELDER"), "lo dice Elías")
	await _tap(_dialog_button(), "▶")
	await _real(0.2)
	_check_eq(main.dialog.text(), tr("ELIAS_ELEVEN_HAND"), "apoya la mano en el libro y no lo abre")
	_check_eq(main.dialog.speaker(), "", "lo dice la narración")
	await _tap(_dialog_button(), "Seguir")
	await _real(0.2)
	_check(not main.dialog.is_open(), "y termina")
	_check_eq(int(Progress.story.get("once", 0)), 1, "queda dicho")
	main.talk("anciano")
	await _frames(2)
	_check(main.dialog.text() != tr("ELIAS_ELEVEN_INTRO"), "no lo repite")
	main.dialog.close()
	await _frames(2)


func _save_roundtrip() -> void:
	_section("guardado")
	Progress.lore = ["p1_lista", "p5_manos"]
	var d: Dictionary = Progress.to_dict()
	d["lecturas"] = ["p1_lista", "p5_manos", "p1_lista", "inventada", 7]
	Progress.from_dict(d)
	_check_eq(Progress.lore, ["p1_lista", "p5_manos"], "vuelve sin repetidas ni desconocidas")


func _stand(at: Vector2) -> void:
	main.player.global_position = at
	main.player.reset_physics_interpolation()
	main.player.velocity = Vector2.ZERO
	await _real(0.15)


## Un toque de verdad sobre el botón de acción (el de ataque, que dice el verbo).
func _action_tap() -> void:
	var rects: Dictionary = main.controls.button_rects()
	var key: StringName = &"action" if rects.has(&"action") else &"attack"
	var at: Vector2 = root.get_final_transform() * (rects[key] as Rect2).get_center()
	_touch(at, true)
	await _real(0.08)
	_touch(at, false)
	await _real(0.25)


func _dialog_button() -> Button:
	var all: Array = main.dialog.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).is_visible_in_tree())
	return all[0] as Button if not all.is_empty() else null
