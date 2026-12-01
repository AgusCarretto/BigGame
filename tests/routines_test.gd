extends "res://tests/test_base.gd"
## @lento
## Rutinas por horario y día y noche (hito 3): los 12 tienen rutina para las 24 horas; cuando cambia el tramo salen de
## su casa y caminan (o caminan hasta una puerta y entran); cada interior muestra a quien le toca; de noche se
## prenden los faroles y las ventanas, hay luciérnagas y suena la música de noche; el reloj corre solo afuera.


func _initialize() -> void:
	_section("datos")
	var ids: Array = Townsfolk.data().keys()
	_check_eq(ids.size(), 12, "doce con rutina")
	var npcs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/npcs.json"))
	var rooms: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/salas.json"))["salas"]
	for id: String in ids:
		_check(npcs.has(id), "%s está en npcs.json" % id)
		for e: Dictionary in Townsfolk.data()[id]:
			var place: String = e["lugar"]
			var ok: bool = place == "aldea" or place.begins_with("puerta:") or rooms.any(func(r: Dictionary) -> bool: return r["id"] == place)
			_check(ok, "%s a las %s: '%s' existe" % [id, e["desde"], place])
	_check_eq(Townsfolk.where("anciano", 13.0), "aldea", "Elías a la tarde está afuera")
	_check_eq(Townsfolk.where("anciano", 2.0), "casa_elias", "y de madrugada, en su casa")
	_check_eq(Townsfolk.where("ramiro", 3.0), "cabana", "un tramo que empieza a la 1 cubre la madrugada")

	_section("cambios de tramo")
	Progress.hour = 11.9
	var v := Village.new()
	root.add_child(v)
	while not v.people_ready():
		await process_frame
	_check(v.townsfolk.person("anciano") == null, "a las 11:54 Elías está en su casa")
	Progress.hour = 12.0
	await _real(0.7)
	var elias: Villager = v.townsfolk.person("anciano")
	_check(elias != null and elias.is_traveling(), "a las 12 sale y camina hacia la plaza")
	var start: Vector2 = elias.global_position
	await _real(1.5)
	_check(elias.global_position.distance_to(start) > 20.0, "camina (%.0f px)" % elias.global_position.distance_to(start))
	Progress.hour = 19.0
	await _real(0.7)
	var bruno: Villager = v.townsfolk.person("herrero")
	_check(bruno != null and bruno.is_traveling(), "a las 19 Bruno deja el yunque y va a la posada")
	bruno.arrived.emit()
	await process_frame
	_check(v.townsfolk.person("herrero") == null, "al llegar a la puerta, entra")

	_section("día y noche")
	Progress.hour = 12.0
	await _real(0.2)
	var dn: DayNight = v.day_night
	_check_eq(dn.night, 0.0, "al mediodía es de día")
	_check(dn.lamps.size() > 10 and dn.lamps.all(func(l: Array) -> bool: return not (l[0] as PointLight2D).visible), "los faroles están apagados (%d)" % dn.lamps.size())
	_check(dn.windows.size() >= 8 and dn.windows.all(func(w: Node2D) -> bool: return w.modulate.a == 0.0), "las ventanas, sin luz (%d)" % dn.windows.size())
	Progress.hour = 22.0
	await _real(0.2)
	_check_eq(dn.night, 1.0, "a las 22 es de noche")
	_check(dn.lamps.all(func(l: Array) -> bool: return (l[0] as PointLight2D).visible), "se prenden los faroles")
	_check(dn.windows.all(func(w: Node2D) -> bool: return w.modulate.a == 1.0), "y las ventanas")
	_check(dn.fireflies.emitting, "hay luciérnagas")
	_check(dn.night_music(), "suena la música de noche")
	_check(dn.ambient.color.b > dn.ambient.color.r, "el ambiente es azul violáceo")
	v.queue_free()
	await process_frame

	_section("los interiores muestran a quien le toca")
	for c: Array in [["posada", 20.0, "Talk_herrero", true], ["posada", 10.0, "Talk_herrero", false], ["tienda", 10.0, "Talk_tendera", true], ["tienda", 7.0, "Talk_tendera", false]]:
		Progress.hour = c[1]
		var inside := Interior.new()
		inside.place = c[0]
		root.add_child(inside)
		await process_frame
		_check_eq(inside.find_child(c[2], true, false) != null, c[3], "%s a las %s: %s %s" % [c[0], c[1], c[2], "está" if c[3] else "no está"])
		inside.queue_free()
		await process_frame

	_section("el reloj corre solo afuera")
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	Progress.hour = 10.0
	await _real(0.5)
	_check(main.hud.clock_text() != "", "en la aldea el HUD muestra la hora (%s)" % main.hud.clock_text())
	var before: float = Progress.hour
	await _real(1.0)
	_check(Progress.hour > before, "y avanza")
	main.go_to("tienda")
	await _real(0.5)
	before = Progress.hour
	await _real(1.0)
	_check_eq(Progress.hour, before, "adentro de la tienda no corre")
	_check_eq(main.hud.clock_text(), "", "ni se muestra")
	main.queue_free()
	await _real(0.2)
	_finish()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
