extends "res://tests/test_base.gd"
## Horario de atención (data/horarios.json): Rosa atiende la tienda de 8 a 19 y Bruno la herrería de 8 a 18. Fuera de
## horario la puerta está cerrada (con el horario en un cartel); cada uno vende solo en su local (Rosa, pociones en la
## posada); nadie está en dos lugares a la vez.


func _initialize() -> void:
	_section("horario")
	_check(Hours.is_open("tienda", 8.0) and Hours.is_open("tienda", 18.9), "la tienda abre de 8 a 19")
	_check(not Hours.is_open("tienda", 7.9) and not Hours.is_open("tienda", 19.0), "y cierra fuera de eso")
	_check(Hours.is_open("herreria", 17.9) and not Hours.is_open("herreria", 18.0), "la herrería cierra a las 18")
	_check(Hours.is_open("posada", 3.0), "lo que no tiene horario está siempre abierto")
	_check_eq(Hours.text("tienda"), tr("HOURS_RANGE") % [8, 19], "el cartel dice el horario")

	_section("quien atiende está en su local mientras está abierto")
	for place: String in Hours.data():
		var who: String = Hours.data()[place]["quien"]
		var ok: bool = true
		for i: int in 96:
			var h: float = i * 0.25
			if Hours.is_open(place, h) and Townsfolk.where(who, h) != place:
				ok = false
		_check(ok, "%s en %s todo el horario" % [who, place])

	_section("nadie está en dos lugares a la vez")
	var interiors: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/interiores.json"))
	var twice: Array[String] = []
	for i: int in 96:
		var h: float = i * 0.25
		var seen: Dictionary = {}
		for id: String in Townsfolk.data():
			if Townsfolk.where(id, h) == "aldea":
				seen[id] = 1
		for place: String in interiors:
			if place.begins_with("_"):
				continue
			for n: Dictionary in interiors[place].get("npcs", []):
				var id: String = n["id"]
				if not Townsfolk.has_routine(id) or Townsfolk.where(id, h) == place:
					seen[id] = int(seen.get(id, 0)) + 1
					if seen[id] > 1 and not twice.has(id):
						twice.append("%s a las %.2f" % [id, h])
	_check(twice.is_empty(), "cada uno en un solo lugar %s" % [twice])

	_section("qué ofrecen y dónde")
	_check_eq(Hours.offer("tendera", "tienda", 10.0), "todo", "Rosa vende todo en su tienda")
	_check_eq(Hours.offer("tendera", "posada", 20.0), "pociones", "en la posada, solo pociones")
	_check_eq(Hours.offer("tendera", "aldea", 10.0), "", "en la calle no vende")
	_check_eq(Hours.offer("herrero", "herreria", 14.0), "todo", "Bruno mejora en la herrería")
	_check_eq(Hours.offer("herrero", "aldea", 7.0), "", "en el alero no")

	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.hour = 10.0
	main.go_to("aldea")
	await _frames(3)
	main.talk("tendera")
	await _frames(1)
	_check(not main.dialog.option_texts().has(tr("OPT_SHOP")), "Rosa en la calle no abre la tienda")
	_check_eq(main.dialog.text(), tr("SHOP_HOURS_TALK") % [8, 19], "y dice su horario")
	main.dialog.close()
	main.talk("herrero")
	await _frames(1)
	_check(not main.dialog.option_texts().has(tr("OPT_SMITH")), "Bruno en la calle no mejora")
	main.dialog.close()

	_section("puerta cerrada fuera de horario")
	Progress.hour = 21.0
	(main.room as Village).enter_requested.emit("tienda", "T")
	await _real(0.5)
	_check_eq(main.room_id, "aldea", "de noche no se entra a la tienda")
	var board: Node = main.room.find_child("HoursSign_tienda", true, false)
	_check(board != null, "la puerta tiene el cartel del horario")
	if board:
		await _frames(1)
		var color: Color = (board.get_node("Text") as Label).get_theme_color("font_color")
		_check(color.r > color.g + 0.2, "cerrado, el horario se ve en rojo")
	Progress.hour = 10.0
	(main.room as Village).enter_requested.emit("tienda", "T")
	await _real(0.6)
	await _frames(3)
	_check_eq(main.room_id, "tienda", "de día se entra")
	main.talk("tendera")
	await _frames(1)
	_check(main.dialog.option_texts().has(tr("OPT_SHOP")), "adentro vende y compra")
	main.dialog.close()

	_section("Rosa en la posada: solo pociones")
	Progress.hour = 20.0
	main.go_to("posada")
	await _frames(3)
	main.talk("tendera")
	await _frames(1)
	_check(main.dialog.option_texts().has(tr("OPT_POTIONS")), "ofrece pociones")
	main.dialog.press(main.dialog.option_texts().find(tr("OPT_POTIONS")))
	await _frames(1)
	_check(main.shop.is_open() and main.shop.current_tab() == "comprar" and not main.shop.can_sell(), "la tienda abre sin Vender")
	main.shop.close()
	main.shop.open()
	_check(main.shop.can_sell(), "en la tienda vuelve la pestaña Vender")
	main.shop.close()
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame