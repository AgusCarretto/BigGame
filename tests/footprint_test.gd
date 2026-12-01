extends "res://tests/test_base.gd"
## Colisiones desde la base (hito 0 de la región):
## - cada casa choca hasta la misma línea que la ordena por profundidad: si la huella termina más arriba, el jugador
##   y los aldeanos quedan dibujados detrás de la casa con los pies a la vista;
## - los barriles y las cajas frenan los pies antes de que se metan en su dibujo (desde atrás no se ve al jugador
##   saliendo del barril);
## - el agua a los costados del tablero del puente no se puede pisar.

const PLAYER_RADIUS: float = 7.0
## Desde atrás, los pies pueden quedar hasta esto por debajo del borde de arriba del dibujo (la mitad de atrás de la tapa).
const TOP_FACE: float = 8.0


func _initialize() -> void:
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/recetas/aldea.json"))

	_section("casas: chocan hasta su línea de orden y hasta el borde de sus muros")
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/tiles.json"))
	for model: String in recipe["modelos"]:
		var m: Dictionary = recipe["modelos"][model]
		for h: Array in m["huellas"]:
			var cx: float = (float(h[0]) + float(h[2])) / 2.0
			for part: Array in m["partes"]:
				if cx >= float(part[0]) and cx < float(part[1]):
					_check_eq(int(h[3]), int(part[2]), "%s: la huella %s choca hasta la línea de su parte" % [model, h])
		# Los muros (las 24 filas de arriba de la línea de orden) quedan adentro de las huellas: si no, el jugador
		# se mete en la esquina y queda tapado por el borde de la casa.
		var a: Dictionary = atlas[m["recorte"]]
		var img: Image = (load(a["png"]) as Texture2D).get_image()
		var p: Array = a["piezas"]["casa"]
		for part: Array in m["partes"]:
			var walls: Vector2i = _walls_x(img, p, part)
			var lo: float = 9999.0
			var hi: float = -9999.0
			for h: Array in m["huellas"]:
				var cx: float = (float(h[0]) + float(h[2])) / 2.0
				if cx >= float(part[0]) and cx < float(part[1]) or float(h[0]) < float(part[1]) and float(h[2]) > float(part[0]):
					lo = minf(lo, float(h[0]))
					hi = maxf(hi, float(h[2]))
			_check(lo <= walls.x and hi >= walls.y, "%s %s: las huellas (%.0f..%.0f) cubren los muros (%d..%d)" % [model, part, lo, hi, walls.x, walls.y])

	var v := Village.new()
	root.add_child(v)
	await physics_frame
	await physics_frame

	_section("barriles y cajas: los pies no se meten en el dibujo")
	var seen: Dictionary = {}
	for n: Node in v.get_children():
		if not n is StaticBody2D or n.get_child_count() < 2 or not n.get_child(0) is Sprite2D:
			continue
		var s: Sprite2D = n.get_child(0)
		var tex_path: String = s.texture.resource_path
		if not (tex_path.contains("barril") or tex_path.contains("caja")):
			continue
		var key: String = "%s %s" % [tex_path.get_file(), s.region_rect]
		if seen.has(key):
			continue
		seen[key] = true
		var shapes: Array = n.get_children().filter(func(c: Node) -> bool: return c is CollisionShape2D)
		var sh: CollisionShape2D = shapes[0]
		var hit_top: float = sh.position.y - (sh.shape as RectangleShape2D).size.y / 2.0
		var feet: float = hit_top - PLAYER_RADIUS
		var top: float = s.position.y + _opaque_top(s)
		# Solo las cosas bajas (hasta 40 px): detrás de algo alto (una pila de barriles) quedar tapado es lo correcto.
		if top >= -40.0:
			_check(feet <= top + TOP_FACE, "%s: frenado desde atrás, los pies quedan en %.0f (el dibujo empieza en %.0f)" % [key, feet, top])

	_section("la gente llega a cada punto de su rutina")
	while not v.people_ready():
		await process_frame
	var plaza: Vector2 = v.plaza_spawn()
	for id: String in Townsfolk.data():
		for e: Dictionary in Townsfolk.data()[id]:
			var target: Vector2
			if e.has("punto"):
				target = v.townsfolk.spot(e)
				_check(v.walkable(target), "%s a las %s: su punto %s está libre" % [id, e["desde"], e["punto"]])
			else:
				target = v.place_door(str(e["lugar"]))
				_check(target != v.player_spawn() or str(e["lugar"]) == "casa", "%s: %s tiene puerta en la región" % [id, e["lugar"]])
			var route: PackedVector2Array = v.path(plaza, target)
			_check(not route.is_empty() and route[route.size() - 1].distance_to(target) < 1.0, "%s a las %s: se llega caminando desde la plaza" % [id, e["desde"]])

	_section("agua al costado del puente")
	var bridge: Node2D = v.get_node("Bridge")
	var deck: Sprite2D = bridge.get_child(0)
	var cells: Array[Vector2i] = []
	for y: int in int(v.bounds().size.y / 32):
		for x: int in int(v.bounds().size.x / 32):
			if v._char(Vector2i(x, y)) == "b":
				cells.append(Vector2i(x, y))
	var r := Rect2(Vector2(cells[0] * 32), Vector2(32, 32))
	for c: Vector2i in cells:
		r = r.merge(Rect2(Vector2(c * 32), Vector2(32, 32)))
	var mid_y: float = r.get_center().y
	_check(_solid_at(v, Vector2(r.position.x + 4, mid_y)), "a la izquierda del tablero hay agua que frena")
	_check(_solid_at(v, Vector2(r.end.x - 4, mid_y)), "a la derecha del tablero hay agua que frena")
	_check(not _solid_at(v, Vector2(deck.position.x + deck.region_rect.size.x / 2.0, mid_y)), "por el medio del tablero se pasa")

	v.queue_free()
	await process_frame
	_finish()


## Columnas con algo dibujado en las 24 filas de arriba de la línea de orden de la parte (los muros, sin el techo).
func _walls_x(img: Image, piece: Array, part: Array) -> Vector2i:
	var lo: int = 9999
	var hi: int = -1
	var base: int = int(part[2])
	for y: int in range(maxi(0, base - 24), mini(int(piece[3]), base)):
		for x: int in range(int(part[0]), int(part[1])):
			if img.get_pixel(int(piece[0]) + x, int(piece[1]) + y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x + 1)
	return Vector2i(lo, hi)


## Primera fila con algo dibujado en la región del sprite.
func _opaque_top(s: Sprite2D) -> float:
	var img: Image = s.texture.get_image()
	var r: Rect2i = Rect2i(s.region_rect)
	for y: int in r.size.y:
		for x: int in r.size.x:
			if img.get_pixel(r.position.x + x, r.position.y + y).a > 0.5:
				return float(y)
	return 0.0


func _solid_at(v: Node2D, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1
	return not v.get_world_2d().direct_space_state.intersect_point(q).is_empty()
