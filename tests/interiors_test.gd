extends "res://tests/test_base.gd"
## @lento
## Los nueve interiores (hito 2.5): cada uno se arma, está lleno (muebles, luces cálidas, ventana), tiene a su gente
## donde corresponde, se entra desde su edificio y se puede caminar desde la puerta hasta cada NPC sin trabarse.

## A qué hora está adentro cada uno (data/rutinas.json).
const HOURS: Dictionary = {"casa": 10.0, "tienda": 10.0, "herreria": 14.0, "posada": 20.0, "casa_elias": 7.0, "carpinteria": 7.0, "casa_simon": 21.0, "casa_ines": 20.0, "cabana": 3.0}
const PLACES: Dictionary = {
	"casa": "", "tienda": "tendera", "herreria": "herrero", "posada": "marga", "casa_elias": "",
	"carpinteria": "fermin", "casa_simon": "simon", "casa_ines": "vecina", "cabana": "ramiro",
}


func _initialize() -> void:
	_section("nada se atraviesa ni tapa al que está adelante")
	_check_furniture()
	var rooms: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/salas.json"))["salas"]
	for place: String in PLACES:
		_section(place)
		_check(rooms.any(func(r: Dictionary) -> bool: return r["id"] == place and r["tipo"] == "interior"), "es un lugar de salas.json")
		Progress.hour = HOURS[place]
		var inside := Interior.new()
		inside.place = place
		root.add_child(inside)
		await physics_frame
		await physics_frame
		var furniture: int = inside.get_children().filter(func(n: Node) -> bool: return n is Node2D and not n is Interactable and not n is TileMapLayer).size()
		_check(furniture >= 18, "lleno: %d cosas" % furniture)
		var lights: int = inside.find_children("*", "PointLight2D", true, false).size()
		_check(lights >= 2, "luz cálida: %d luces" % lights)
		_check(inside.find_child("Dust", true, false) is CPUParticles2D, "polvo en el aire")
		var amb: Color = (inside.find_children("*", "CanvasModulate", true, false)[0] as CanvasModulate).color
		_check(amb.r >= amb.b, "ambiente cálido (%s)" % amb.to_html(false))
		if PLACES[place] != "":
			var talk: Interactable = inside.find_child("Talk_" + str(PLACES[place]), true, false)
			_check(talk != null, "está %s" % PLACES[place])
			if talk:
				_check(_reachable(inside, inside.player_spawn(), talk.global_position + Vector2(0, 30)), "se llega caminando hasta %s" % PLACES[place])
		# R3.12b: a todo lo que se usa se llega caminando con el cuerpo de verdad (24 px contra paredes y muebles).
		for n: Node in inside.find_children("*", "", true, false):
			if n is Interactable:
				var it := n as Interactable
				_check(_reachable(inside, inside.player_spawn(), it.global_position, it.reach - 4.0), "se llega hasta %s" % it.name)
		if place == "casa":
			_check(_reachable(inside, inside.player_spawn(), inside.wake_spot(), 3.0), "de donde se despierta se puede salir")
			_check(inside.cfg["muebles"].any(func(m: Dictionary) -> bool: return m.get("pieza", "") == "cofre" and m.has("hit")), "el cofre es sólido")
			var chest: Sprite2D = inside._chest[0]
			var shut: Rect2 = chest.region_rect
			inside.set_chest_open(true)
			_check(chest.region_rect != shut, "el cofre se abre de verdad")
			inside.set_chest_open(false)
			_check_eq(chest.region_rect, shut, "y se cierra")
			var day: Color = (inside.find_children("*", "CanvasModulate", true, false)[0] as CanvasModulate).color
			var window: Array = inside._by_hour[0]
			var by_day: Rect2 = (window[0] as Sprite2D).region_rect
			Progress.hour = 23.0
			inside._sync_hour()
			_check((inside.find_children("*", "CanvasModulate", true, false)[0] as CanvasModulate).color.v < day.v, "de noche la casa está más oscura")
			_check((window[0] as Sprite2D).region_rect != by_day, "y por la ventana se ve la noche")
		inside.queue_free()
		await process_frame

	_section("se entra desde cada edificio")
	var v := Village.new()
	root.add_child(v)
	await process_frame
	for place: String in ["posada", "casa_elias", "carpinteria", "casa_simon", "casa_ines", "cabana"]:
		_check(v.find_child("Door_" + place, true, false) is Interactable, "puerta de %s" % place)
	_check(v.find_child("Awning", true, false) != null, "la tienda tiene su toldo")
	_check(v.find_child("Stilts", true, false) == null and v.find_child("FishRack", true, false) != null, "la cabaña de Ramiro tiene su secadero, con pescados y la red")
	v.queue_free()
	await process_frame
	_finish()


## Cada mueble de pie: sin `z` (rompe el orden por profundidad; solo lo que cuelga arriba, y <= 3), y si es grande
## (24 px de alto y 20 de base dibujada) tiene choque o va apoyado sobre otro (`alzado`). El choque no es más angosto
## que la base dibujada (10 px de margen).
func _check_furniture() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/interiores.json"))
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/tiles.json"))
	var bad: Array[String] = []
	for place: String in data:
		if place.begins_with("_"):
			continue
		for extra: String in data[place].get("atlas_extra", []):
			atlas.merge(JSON.parse_string(FileAccess.get_file_as_string(extra)), true)
		for m: Dictionary in data[place].get("muebles", []):
			if bool(m.get("piso", false)) or bool(m.get("pared", false)):
				continue
			var what: String = "%s/%s" % [place, m.get("pieza", m.get("dibujo", "?"))]
			if m.has("z") and float(m["en"][1]) > 3.0:
				bad.append(what + " usa z")
			if not m.has("recorte") or float(m["en"][1]) <= 3.0:
				continue
			var rec: Dictionary = atlas[m["recorte"]]
			var p: Array = rec["piezas"][m["pieza"]]
			var tall: int = int(p[3]) - int((rec.get("pie", {}) as Dictionary).get(m["pieza"], 0))
			var img: Image = (load(rec["png"]) as Texture2D).get_image()
			var lo := 9999
			var hi := -1
			for y: int in range(maxi(0, tall - 8), tall):
				for x: int in int(p[2]):
					if img.get_pixel(int(p[0]) + x, int(p[1]) + y).a > 0.5:
						lo = mini(lo, x)
						hi = maxi(hi, x + 1)
			var base: int = hi - lo
			if m.has("hit") and float(m["hit"][0]) < base - 10:
				bad.append("%s choque angosto (%d < %d)" % [what, int(m["hit"][0]), base])
			elif not m.has("hit") and not m.has("alzado") and tall >= 24 and base >= 20:
				bad.append(what + " sin choque")
	_check(bad.is_empty(), "muebles bien plantados %s" % [bad])


## Si el cuerpo del jugador contra paredes (Player/Sides: cápsula acostada de 24 px) llega de `from` a `near` px de `to`
## por el piso libre (búsqueda en grilla de 4 px).
func _reachable(n: Node2D, from: Vector2, to: Vector2, near: float = 24.0) -> bool:
	var space: PhysicsDirectSpaceState2D = n.get_world_2d().direct_space_state
	var body := CapsuleShape2D.new()
	body.radius = 6.5
	body.height = 23.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = body
	q.collision_mask = 1
	var step: float = 4.0
	var start := Vector2i((from / step).round())
	var goal := Vector2i((to / step).round())
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if (c - goal).length() * step <= near:
			return true
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var nx: Vector2i = c + d
			if seen.has(nx) or seen.size() > 60000:
				continue
			seen[nx] = true
			q.transform = Transform2D(PI / 2.0, Vector2(nx) * step + Vector2(0, -3))
			if space.intersect_shape(q, 1).is_empty():
				queue.append(nx)
	return false
