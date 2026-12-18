extends "res://tests/test_base.gd"
## @lento
## La región (hito 1, docs/diseno/mundo.md): 128×96, con la aldea en el centro, el bosque al norte con el acantilado,
## la boca de la mazmorra y la cascada, el arroyo que baja hasta el Lago Espejo, la colina y los campos del sur.
## Desde la salida del jugador se llega caminando a cada zona; el agua corre de la cascada al lago; y lo quieto no
## procesa nada (en el celu son más de mil árboles).

## Se camina por encima (la flora del hito 4 sin choque incluida: flores, pasto alto, hongos y piedritas).
const WALK: String = ".,-=bQjhgSviyp"


func _initialize() -> void:
	var rows: PackedStringArray = FileAccess.get_file_as_string("res://data/rooms/region.txt").strip_edges().split("\n")
	_section("flora (hito 4)")
	var text: String = "\n".join(rows)
	for want: Array in [["v", 150, "manchones de flores"], ["i", 80, "pasto alto"], ["y", 60, "hongos"], ["r", 5, "rocas"], ["l", 3, "troncos caídos"], ["u", 3, "tocones"], ["e", 1, "árbol seco"]]:
		_check(text.count(want[0]) >= int(want[1]), "%s: %d" % [want[2], text.count(want[0])])
	var se: int = 0
	for y: int in range(59, 94):
		for x: int in range(92, 126):
			if "viyrlueAa".contains(rows[y][x]):
				se += 1
	_check(se >= 200, "el prado del sureste ya no está vacío (%d cosas)" % se)
	_section("campos y prado")
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/recetas/region.json"))
	var sizes: Dictionary = {}
	var crops: Dictionary = {}
	for f: Dictionary in recipe["campos"]:
		sizes[Vector2i(int(f["en"][2]), int(f["en"][3]))] = true
		crops[f["cultivo"]] = true
	_check(sizes.size() >= 8 and crops.size() >= 6, "parcelas de %d tamaños y %d cultivos (no una grilla de copias)" % [sizes.size(), crops.size()])
	_check(text.count("c") > 100, "pasillos de tierra arada entre las hileras (%d)" % text.count("c"))
	var colors: Dictionary = {}
	for m: Dictionary in recipe["flora_manchones"]:
		colors[m["color"]] = true
	_check(recipe["flora_manchones"].size() >= 20 and colors.size() >= 4, "manchones de flores de un color (%d, %d colores)" % [recipe["flora_manchones"].size(), colors.size()])
	_section("plano")
	_check_eq(Vector2i(rows[0].length(), rows.size()), Vector2i(128, 96), "128×96 celdas")
	var spawn := _find(rows, "S")
	var mouth := _find(rows, "M")
	_check(mouth.y <= 2, "la boca de la mazmorra está en el acantilado del norte (fila %d)" % mouth.y)
	_check(_find(rows, "D") == Vector2i(-1, -1), "ya no hay entrada vieja en la aldea")
	# La aldea creció (casas de los vecinos, callejones, jardines), pero lo de antes queda donde estaba: las casas, la
	# fuente, la plaza, el puente y la calle principal.
	var village: PackedStringArray = FileAccess.get_file_as_string("res://data/rooms/aldea.txt").strip_edges().split("\n")
	var at := Vector2i(40, 34)
	var changed: Array[String] = []
	for y: int in range(1, village.size() - 1):
		for x: int in range(1, village[0].length() - 1):
			var want: String = village[y][x]
			var got: String = rows[at.y + y][at.x + x]
			if "HTRCEGFb=".contains(want) and got != want:
				changed.append("%s→%s en %s" % [want, got, Vector2i(x, y)])
			elif want == "-" and got != "-" and not "123456789IJ0f=".contains(got) and not (got == "c" and Vector2i(x, y) in [Vector2i(8, 12), Vector2i(8, 13)]): # R3.12c: la entrada de la huerta
				changed.append("camino %s→%s en %s" % [want, got, Vector2i(x, y)])
	_check_eq(changed, [] as Array[String], "lo de la aldea de antes sigue en su lugar (casas, fuente, plaza, puente y caminos)")
	var houses: int = 0
	for ch: String in "HTRCEGPUZO1234567890IJ":
		if _find(rows, ch) != Vector2i(-1, -1):
			houses += 1
	_check(houses >= 22, "un pueblo de verdad: %d casas" % houses)

	_section("R3.5: la plaza respira y abajo del arroyo hay pueblo")
	var clutter: int = 0
	for y: int in range(46, 54):
		for x: int in range(55, 73):
			clutter += 1 if "oxwh".contains(rows[y][x]) else 0
	_check_eq(clutter, 0, "en la plaza no quedan cajas, barriles ni bebedero")
	var board: Array = recipe.get("tablero", [])
	_check(board.size() == 2 and rows[int(board[1])][int(board[0])] == "=" and int(board[1]) > 58, "el tablero está en la plazoleta del sur, cruzando el puente (%s)" % [board])
	var south: Array[String] = []
	for ch: String in "HTRCEGPUZO1234567890IJ":
		var at_h := _find(rows, ch)
		if at_h.y > 58 and at_h.x > 40 and at_h.x < 100:
			south.append(ch)
	_check(south.size() >= 6 and south.has("C"), "casas al sur del arroyo: %s (la del granjero, junto a sus campos)" % "".join(south))

	_section("se llega a cada zona caminando")
	var reach: Dictionary = _flood(rows, spawn, WALK)
	var targets: Dictionary = {
		"la boca de la mazmorra": Vector2i(mouth.x + 1, 3),
		"la orilla del lago": Vector2i(31, 45),
		"la colina (cementerio)": Vector2i(116, 41),
		"el prado": Vector2i(115, 66),
		"los campos": Vector2i(64, 80),
		"la salida X (suroeste)": Vector2i(12, 95),
		"la salida Z (sur)": Vector2i(64, 95),
		"la salida Y (sureste)": Vector2i(118, 95),
		"el claro de entrenamiento": Vector2i(36, 18),
	}
	for name: String in targets:
		var t: Vector2i = targets[name]
		_check(reach.has(t) or _near(reach, t), "%s (%s)" % [name, t])

	_section("agua")
	var pool := Vector2i(105, 4)
	var water: Dictionary = _flood(rows, pool, "~nbQ")
	_check(water.size() > 900, "el agua es mucha (%d celdas)" % water.size())
	_check(water.has(Vector2i(17, 50)), "el arroyo baja de la cascada hasta el lago")
	_check(rows[63][17] != "~", "con la isla en el medio del lago")

	_section("armada")
	var v := Village.new()
	root.add_child(v)
	await process_frame
	await process_frame
	_check_eq(v.bounds().size, Vector2(128 * 32, 96 * 32), "4096×3072 px")
	_check(v.find_child("DungeonEntrance", true, false) is Interactable, "la entrada se usa con el botón")
	_check(v.find_child("DungeonMouth", true, false) is Sprite2D, "con su arco de roca")
	var fall: Sprite2D = v.find_child("Waterfall", true, false)
	_check(fall != null, "cascada")
	_check(v.waterfall_frame(0.0) != v.waterfall_frame(0.13), "que se mueve")
	_check(v.find_child("LogBridge", true, false) != null, "puente de troncos hacia la colina")
	var pieces: Dictionary = {}
	for y: int in 96:
		for x: int in 128:
			if v.ground_at(Vector2i(x, y)) == "agua":
				pieces[v.water_piece(Vector2i(x, y))] = true
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/tiles.json"))
	_check(pieces.keys().all(func(p: String) -> bool: return atlas["terreno"]["piezas"].has(p)), "cada orilla usa una pieza que existe %s" % [pieces.keys()])
	_check(pieces.has("w_w") and pieces.has("w_e") and pieces.has("w_nw"), "orillas a los costados y esquinas (no solo arriba y abajo)")

	_section("rinde en el celu")
	# Las de los animales (hito 4) sí se mueven con ellos.
	var shadows: Array[Node] = v.find_children("*", "GroundShadow", true, false).filter(func(s: Node) -> bool: return not v.critters.is_ancestor_of(s))
	var idle: int = shadows.filter(func(s: Node) -> bool: return not s.is_processing()).size()
	_check(idle == shadows.size(), "las %d sombras de cosas quietas no procesan nada (%d)" % [shadows.size(), idle])
	var nodes: int = _count(v)
	_check(nodes < 12000, "nodos de la región: %d (tope 12.000)" % nodes)
	var water_shapes: int = (v.get_node("WaterEdge") as Node).get_child_count()
	_check(water_shapes < 400, "las colisiones del agua van por tramos (%d formas para %d celdas)" % [water_shapes, water.size()])
	v.queue_free()
	await process_frame
	_finish()


func _find(rows: PackedStringArray, ch: String) -> Vector2i:
	for y: int in rows.size():
		var x: int = rows[y].find(ch)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


func _flood(rows: PackedStringArray, from: Vector2i, ok: String) -> Dictionary:
	var seen: Dictionary = {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if n.y < 0 or n.y >= rows.size() or n.x < 0 or n.x >= rows[0].length() or seen.has(n):
				continue
			if ok.contains(rows[n.y][n.x]):
				seen[n] = true
				queue.append(n)
	return seen


func _near(reach: Dictionary, t: Vector2i) -> bool:
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			if reach.has(t + Vector2i(dx, dy)):
				return true
	return false


func _count(n: Node) -> int:
	var total: int = 1
	for c: Node in n.get_children():
		total += _count(c)
	return total
