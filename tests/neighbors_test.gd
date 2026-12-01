extends "res://tests/test_base.gd"
## @lento
## Las casas de los vecinos (HouseGen): ninguna es un clon (ancho, pisos, pared, techo y detalles distintos), cada una
## se compone en su propia imagen, y como no tienen interior la puerta está cerrada: al golpear contesta el dueño.


func _initialize() -> void:
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/recetas/region.json"))
	var gen: Dictionary = {}
	for k: String in recipe["casas"]:
		if (recipe["casas"][k] as Dictionary).has("gen"):
			gen[k] = recipe["casas"][k]["gen"]

	_section("ninguna es un clon")
	_check(gen.size() >= 18, "%d casas armadas por partes" % gen.size())
	var looks: Dictionary = {}
	var widths: Dictionary = {}
	var floors: Dictionary = {}
	var walls: Dictionary = {}
	var roofs: Dictionary = {}
	for k: String in gen:
		var g: Dictionary = gen[k]
		looks["%s|%s|%s|%s|%s" % [g["ancho"], g["pisos"], g["pared"], g["techo"], g.get("ventanas", "")]] = true
		widths[g["ancho"]] = true
		floors[g["pisos"]] = true
		walls[str(g["pared"][0])] = true
		roofs[g["techo"]] = true
	_check_eq(looks.size(), gen.size(), "no hay dos iguales")
	_check(widths.size() >= 3 and floors.size() == 2, "de distintos anchos (%d) y de uno y dos pisos" % widths.size())
	_check(walls.size() == 3 and roofs.size() >= 5, "madera, ladrillo y piedra; %d colores de techo" % roofs.size())

	_section("cada una con su imagen")
	var hg := HouseGen.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/art/tiles.json")))
	var sizes: Dictionary = {}
	for k: String in gen:
		var out: Dictionary = hg.build(gen[k])
		var img: Image = out["image"]
		sizes[img.get_size()] = true
		var m: Dictionary = out["model"]
		var door: Array = m["puerta"]
		_check(img.get_pixel(int(door[0]), int(door[1]) - 30).a > 0.9, "casa %s: la puerta está dibujada donde dice el modelo" % k)
	_check(sizes.size() >= 4, "de %d tamaños distintos" % sizes.size())

	_section("golpear la puerta")
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.hour = 11.0
	main.go_to("aldea")
	await _frames(4)
	var v: Village = main.room
	var knocks: Array = v.find_children("Knock_*", "Interactable", false, false)
	var owners: int = 0
	for k: String in recipe["casas"]:
		owners += 1 if (recipe["casas"][k] as Dictionary).has("dueno") else 0
	_check(owners >= 12 and knocks.size() == owners, "cada vecino tiene su puerta para golpear (%d)" % knocks.size())
	var k1: Interactable = v.find_child("Knock_1", false, false)
	if k1:
		_check_eq(k1.verb_text(), tr("VERB_KNOCK"), "el botón dice Golpear")
		k1.used.emit()
		await _frames(2)
		_check(main.dialog.is_open() and main.dialog.speaker() == tr("OWNER_1"), "contesta el dueño")
		_check_eq(main.dialog.text(), tr("KNOCK_1"), "con su frase")
		main.dialog.close()
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
