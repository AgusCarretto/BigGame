extends "res://tests/test_base.gd"
## @lento
## @tiempo 120
## R3.12c: las cercas, las maderas y los cultivos de la aldea, como los bordes de la mazmorra (edges_test):
## - las cercas no tienen huecos ni postes sueltos: cada celda sigue a su vecina y los rieles se tocan en el borde; un
##   hueco es siempre una entrada, con sus dos postes altos y la tranquera abierta;
## - no se las cruza ni se queda nadie parado encima, y se ordenan por su base;
## - todo lo duro (maderas, piedras, macetas) choca con el ancho que se dibuja;
## - los cultivos chocan, apoyan en su camellón y ninguno queda fuera de la tierra arada; a los pasillos se entra;
## - el granjero carpe con la azada en las dos manos y va cambiando de lugar.

const SLACK: float = 4.0

var main: Main
var v: Village


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	Progress.story = {"etapa": "libre"}
	Progress.hour = 8.0
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.5)
	main.go_to("aldea")
	await _real(0.8)
	v = main.room as Village
	_fence_shape()
	_fence_art()
	await _fence_walk()
	_wood()
	_crops()
	await _farmer()
	main.queue_free()
	await process_frame
	await process_frame
	_finish()


func _cells(ch: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in v._size.y:
		for x: int in v._size.x:
			if v._char(Vector2i(x, y)) == ch:
				out.append(Vector2i(x, y))
	return out


func _fence_shape() -> void:
	_section("Las cercas: sin huecos ni postes sueltos")
	var cells: Array[Vector2i] = _cells("f")
	_check(cells.size() > 100, "%d celdas de cerca" % cells.size())
	var loose: Array[Vector2i] = []
	var holes: Array[Vector2i] = []
	var gates: int = 0
	for c: Vector2i in cells:
		var n: int = 0
		var by_gate: bool = v._is_gate(c + Vector2i.LEFT) or v._is_gate(c + Vector2i.RIGHT)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if v._is_fence(c + d):
				n += 1
		if n == 0:
			loose.append(c)
		elif n == 1 and not by_gate:
			holes.append(c)
		if v._is_gate(c + Vector2i.RIGHT):
			gates += 1
	_check_eq(loose, [] as Array[Vector2i], "ningún poste suelto")
	_check_eq(holes, [] as Array[Vector2i], "ningún tramo termina en el aire: donde falta cerca hay una entrada")
	_check(gates > 10, "%d entradas" % gates)
	_check_eq(get_nodes_in_group(&"gate_leaves").size(), gates, "cada una con su tranquera abierta")


func _fence_art() -> void:
	_section("Los rieles siguen de una celda a otra")
	var cfg: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/art/cercas.json")) as Dictionary)["cercas"]
	var img: Image = (load(str(cfg["png"])) as Texture2D).get_image()
	var bad: Array[String] = []
	for name_: String in cfg["piezas"]:
		if not name_.begins_with("cerca_"):
			continue
		var sides: String = name_.trim_prefix("cerca_").trim_suffix("_b")
		var r: Array = cfg["piezas"][name_]
		var rows: Array[int] = []
		for s: String in ["l", "r"]:
			var x: int = int(r[0]) + (0 if s == "l" else int(r[2]) - 1)
			var solid: int = 0
			for y: int in range(int(r[1]), int(r[1]) + int(r[3])):
				if img.get_pixel(x, y).a > 0.9:
					solid += 1
			if (sides.contains(s) and sides != "sola") != (solid >= 8):
				bad.append("%s lado %s: %d px" % [name_, s, solid])
			rows.append(solid)
		if sides.contains("u") and img.get_pixel(int(r[0]) + 19, int(r[1])).a < 0.9:
			bad.append("%s arriba" % name_)
		if sides.contains("d") and img.get_pixel(int(r[0]) + 19, int(r[1]) + int(r[3]) - 1).a < 0.9:
			bad.append("%s abajo" % name_)
	_check_eq(bad, [] as Array[String], "cada pieza llega al borde por donde sigue, y solo por ahí")
	var deep: Array[String] = []
	for f: Node in get_nodes_in_group(&"fences"):
		var n: Node2D = f as Node2D
		if n.z_index != 0 or n.get_children().any(func(c: Node) -> bool: return c is Sprite2D and (c as Sprite2D).z_index != 0):
			deep.append(str(n.position))
	_check_eq(deep, [] as Array[String], "se ordenan por su base (nada con z)")


func _walk_into(from: Vector2, dir: Vector2) -> Vector2:
	main.player.global_position = from
	main.player.reset_physics_interpolation()
	main.player.move_input = dir
	await _real(0.7)
	main.player.move_input = Vector2.ZERO
	await _real(0.1)
	return main.player.global_position


func _fence_walk() -> void:
	_section("No se cruzan ni se pisan")
	# La huerta de Tomás: la cerca de arriba, la del costado izquierdo y la del cementerio.
	var top: Vector2 = v._cell_center(Vector2i(45, 46)) + Vector2(0, 12)
	var p: Vector2 = await _walk_into(top + Vector2(6, -44), Vector2.DOWN)
	_check(p.y < top.y - 8.0 and p.y > top.y - 30.0, "de arriba frena detrás de la cerca (%.0f px)" % (top.y - p.y))
	var side: Vector2 = v._cell_center(Vector2i(44, 50)) + Vector2(0, 12)
	p = await _walk_into(side + Vector2(-48, -6), Vector2.RIGHT)
	_check(p.x < side.x - 13.0 and p.x > side.x - 24.0, "de la izquierda frena al costado (%.0f px)" % (side.x - p.x))
	p = await _walk_into(side + Vector2(44, -6), Vector2.LEFT)
	_check(p.x > side.x + 13.0 and p.x < side.x + 26.0, "de la derecha también (%.0f px)" % (p.x - side.x))
	var low: Vector2 = v._cell_center(Vector2i(114, 40)) + Vector2(0, 12)
	p = await _walk_into(low + Vector2(4, 44), Vector2.UP)
	_check(p.y > low.y and p.y < low.y + 22.0, "de abajo frena delante y queda dibujado adelante (%.0f px)" % (p.y - low.y))
	# Por la entrada sí.
	var gate: Vector2 = v._cell_center(Vector2i(48, 46)) + Vector2(0, -24)
	p = await _walk_into(gate, Vector2.DOWN)
	_check(p.y > gate.y + 60.0, "por la tranquera abierta se entra (%.0f px)" % (p.y - gate.y))


## Lo que tiene altura choca con el ancho que se dibuja en el pie (cajas, troncos, barriles, bancos, letreros...).
func _wood() -> void:
	_section("Las maderas y todo lo parado: choca lo que se dibuja")
	var bad: Dictionary = {}
	var n: int = 0
	for b: Node in v.get_children():
		if not b is StaticBody2D or (b as StaticBody2D).collision_layer & Village.WALL_LAYER == 0:
			continue
		var s: Sprite2D = null
		var hit := Rect2()
		for c: Node in b.get_children():
			if c is Sprite2D and s == null:
				s = c
			elif c is CollisionShape2D:
				var r: Rect2 = (c as CollisionShape2D).transform * (c as CollisionShape2D).shape.get_rect()
				hit = r if not hit.has_area() else hit.merge(r)
		# Las casas tienen su test (footprint_test); árboles y arbustos ceden (los mueve el viento): choca el tronco. El
		# letrero del altar tiene flores al pie: choca el poste.
		if s == null or not hit.has_area() or String(b.name).begins_with("House") or s.material is ShaderMaterial or b.name == &"AltarSign":
			continue
		n += 1
		var art: float = _foot_width(s)
		if art - hit.size.x > 2.0 * SLACK:
			bad["%s %s: dibujo %d, choca %d" % [str(b.name).rstrip("0123456789@").trim_prefix("@"), s.region_rect, int(art), int(hit.size.x)]] = true
	_check(n > 100, "revisadas %d piezas" % n)
	_check_eq(bad.keys(), [], "lo que choca mide lo que se dibuja")


static var _images: Dictionary = {}

## Ancho opaco de las últimas 10 filas del dibujo (la sombra no cuenta).
func _foot_width(s: Sprite2D) -> float:
	var tex: Texture2D = s.texture
	var region: Rect2i = Rect2i(s.region_rect) if s.region_enabled else Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
	if not _images.has(tex):
		_images[tex] = tex.get_image()
	var img: Image = _images[tex]
	var bottom: int = -1
	var x0: int = 9999
	var x1: int = -1
	for y: int in range(region.end.y - 1, region.position.y - 1, -1):
		if bottom >= 0 and bottom - y > 9:
			break
		for x: int in range(region.position.x, region.end.x):
			if img.get_pixel(x, y).a > 0.6:
				if bottom < 0:
					bottom = y
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
	return float(x1 - x0 + 1) if x1 >= 0 else 0.0


func _crops() -> void:
	_section("Cultivos plantados")
	var cells: Array[Vector2i] = _cells("g")
	var bodies: Array = get_nodes_in_group(&"crops")
	_check_eq(bodies.size(), cells.size(), "cada celda sembrada tiene su planta (%d)" % cells.size())
	var thin: Array[String] = []
	for b: StaticBody2D in bodies:
		var sh: CollisionShape2D = b.find_children("*", "CollisionShape2D", false, false)[0]
		if sh.shape.get_rect().size.x < 24.0 or b.collision_layer & Village.WALL_LAYER == 0:
			thin.append(str(b.position))
	_check_eq(thin, [] as Array[String], "todas chocan")
	_check_eq(get_nodes_in_group(&"crop_mounds").size(), cells.size(), "y apoyan en su camellón")
	var out: Array[Vector2i] = []
	for c: Vector2i in cells:
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var q: Vector2i = c + Vector2i(dx, dy)
				if not v.ground.tilled_cells.has(q) and v._char(q) != "-":
					out.append(c)
	_check(out.is_empty(), "ninguna queda fuera de la tierra arada (%s)" % [out.slice(0, 5)])
	var kinds: Dictionary = {}
	for f: Dictionary in v.recipe["campos"]:
		if Rect2i(44, 46, 9, 8).has_point(Vector2i(int(f["en"][0]), int(f["en"][1]))):
			kinds[f["cultivo"]] = true
	_check(kinds.size() >= 5 and kinds.has("tomate") and kinds.has("zapallo"), "la huerta tiene variedad: %s" % ", ".join(kinds.keys()))


func _farmer() -> void:
	_section("El granjero carpe")
	for _i: int in 60:
		if v.people_ready():
			break
		await _real(0.1)
	var tomas: Villager = v.townsfolk.person("granjero")
	_check(tomas != null, "Tomás está afuera a las 8")
	if tomas == null:
		return
	_check_eq(tomas.tool_kind(), "carpir", "con la azada")
	var vis: CharacterVisual = tomas.get_visual()
	_check(vis.has_anim("hoe"), "y su animación")
	var frames: Dictionary = {}
	var spots: Dictionary = {}
	var bits: bool = false
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 16000 and spots.size() < 2:
		await process_frame
		if vis.anim == "hoe":
			frames[vis.frame] = true
			spots[tomas.global_position.round()] = true
			bits = bits or not tomas._tool._bits.is_empty()
	_check(frames.size() >= 4, "levanta, clava y arrastra (%d cuadros)" % frames.size())
	_check(bits, "al clavarla saltan terrones")
	_check(spots.size() >= 2, "y va cambiando de lugar")
	# El mango pasa por las dos manos en todos los cuadros.
	for f: int in WorkTool.HOE_HANDS:
		var g: Array = WorkTool.HOE_HANDS[f]
		var tip: Vector2 = tomas._tool._hoe_tip(f)
		_check(absf((g[1] - g[0]).normalized().angle_to((tip - g[0]).normalized())) < 0.01, "cuadro %d: el mango pasa por las dos manos" % f)


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
