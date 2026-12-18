extends "res://tests/test_base.gd"
## @lento
## @tiempo 240
## R3.12a: los bordes de todas las salas de la mazmorra (pisos de prueba y 1 a 5). Con el cuerpo de verdad del jugador
## (la forma "Sides" de player.tscn, la que choca con las paredes) recorre cada sala de a 4 px y comprueba:
## - que el personaje no se mete en ninguna pared, reja cerrada, columna, cofre ni mueble (lo que choca mide lo que se
##   dibuja) y que los topes de pared se dibujan arriba de él;
## - que todo lo que tiene altura se ordena bien: parado adelante, el personaje tapa la pieza; parado atrás, la pieza lo
##   tapa a él;
## - que con las rejas cerradas no se llega a ningún rincón por el costado (el cofre de las dos palancas del piso 1), y
##   que a todo lo demás se llega (nada quedó angosto);
## - que los cofres son sólidos, cerrados y abiertos;
## - que una reja no se cierra con alguien encima, y que abierta no deja nada en pie.

const FLOORS: Array[String] = ["mazmorra_prueba", "zona1_piso1", "zona1_piso2", "zona1_piso3", "zona1_piso4", "zona1_piso5"]
const STEP: float = 4.0
## Lo que no se cruza en la grilla (con las rejas cerradas).
const BLOCKS: String = "#TPRUr"
## Medio ancho del cuerpo dibujado (sin la espada): hojas de caminar del generador.
const BODY_HALF: float = 15.0
## Lo que un brazo puede pasar del borde (los topes de pared lo tapan igual).
const SLACK: float = 3.0

var main: Main
var _feet: Shape2D
var _feet_t: Transform2D


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	var f: CollisionShape2D = main.player.get_node("Sides/Shape")
	_feet = f.shape
	_feet_t = f.transform
	var half: float = _half_width(_feet, _feet_t)
	_section("El cuerpo que choca y el que se dibuja")
	_check(BODY_HALF - half <= SLACK, "el cuerpo que choca mide %d px a cada lado (el dibujo, %d)" % [int(half), int(BODY_HALF)])
	_check(half * 2.0 <= 28.0, "y pasa por un hueco de un tile con aire")
	for fid: String in FLOORS:
		main.go_to(fid)
		await _real(0.5)
		_section(fid)
		_check_floor(main.room as DungeonFloor)
	await _check_gate_waits()
	await _check_walks()
	main.queue_free()
	await _frames(2)
	_finish()


func _check_floor(df: DungeonFloor) -> void:
	_check_layers(df)
	_check_order(df)
	_check_solid_art(df)
	_check_chests(df)
	var leaks: Array[String] = []
	var lost: Array[String] = []
	var inside: Array[String] = []
	var spots: int = 0
	for r: Dictionary in df.plan.rooms:
		var reached: Dictionary = _walk(df, r)
		spots += reached.size()
		_check_room(df, r, reached, leaks, lost, inside)
	_check(spots > 1000, "recorridas %d salas, %d lugares" % [df.plan.rooms.size(), spots])
	_check_eq(inside, [] as Array[String], "en ningún lugar el personaje queda metido en una pared o una reja")
	_check_eq(leaks, [] as Array[String], "con las rejas cerradas no se llega a ningún rincón por el costado")
	_check_eq(lost, [] as Array[String], "a todo lo demás se llega: nada quedó angosto")


# --- Capas y orden ---

func _check_layers(df: DungeonFloor) -> void:
	var low: Array[String] = []
	for rid: String in df.rooms:
		var tops: Node2D = (df.rooms[rid] as Node).get_node("WallTops")
		if _abs_z(tops) <= _abs_z(main.player) + 1:
			low.append(rid)
		for n: Node in (df.rooms[rid] as Node).find_children("SideTorch*", "Sprite2D", false, false):
			if _abs_z(n as Node2D) <= _abs_z(tops):
				low.append("%s: antorcha de costado" % rid)
	for id: String in df.doors:
		if _abs_z((df.doors[id] as Node).get_node("Front") as Node2D) <= Room.TOPS_Z:
			low.append("marco de %s" % id)
	_check_eq(low, [] as Array[String], "los topes de pared van arriba de los personajes, y los marcos y antorchas, arriba de los topes")


## Cada cuerpo sólido se ordena por la base de su dibujo: el jugador apoyado del lado de adelante queda delante (y mayor
## que la del nodo que se ordena) y el apoyado atrás, detrás.
func _check_order(df: DungeonFloor) -> void:
	var bad: Array[String] = []
	var n: int = 0
	var up: float = _feet_t.origin.y - 7.0 # borde de arriba del cuerpo, desde los pies
	var down: float = _feet_t.origin.y + 7.0
	for b: Node in df.find_children("*", "StaticBody2D", true, false):
		var body := b as StaticBody2D
		if body.collision_layer & Room.WALL_LAYER == 0 or body.name == "WallBody":
			continue
		var sorted: Node2D = _sorted_ancestor(body, df)
		if sorted == null or sorted is Door or sorted is LightPuzzle.PitField or _abs_z(sorted) < 0:
			continue
		for c: Node in body.find_children("*", "CollisionShape2D", true, false):
			var cs := c as CollisionShape2D
			var rect: Rect2 = cs.global_transform * cs.shape.get_rect()
			n += 1
			if rect.end.y - up <= sorted.global_position.y:
				bad.append("%s: parado adelante queda detrás" % sorted.name)
			if rect.position.y - down >= sorted.global_position.y:
				bad.append("%s: parado atrás queda delante" % sorted.name)
	_check(n > 0, "revisadas %d piezas con altura" % n)
	_check_eq(bad, [] as Array[String], "el orden de dibujo es el de la base de cada pieza")


## El nodo que se ordena por Y: el hijo directo del padre con y_sort (el piso o su sala).
func _sorted_ancestor(n: Node, top: Node) -> Node2D:
	var c: Node = n
	while c != null and c != top:
		var p: Node2D = c.get_parent() as Node2D
		if p != null and p.y_sort_enabled:
			return c as Node2D
		c = p
	return null


## Columnas y muebles: lo que choca cubre el ancho del dibujo en el pie.
func _check_solid_art(df: DungeonFloor) -> void:
	var bad: Dictionary = {}
	for rid: String in df.rooms:
		for b: Node in (df.rooms[rid] as Node).get_children():
			if not b is StaticBody2D or b.name == "WallBody":
				continue
			var s: Sprite2D = null
			var hit: float = 0.0
			for c: Node in b.get_children():
				if c is Sprite2D and s == null:
					s = c
				elif c is CollisionShape2D:
					hit = (c as CollisionShape2D).shape.get_rect().size.x
			if s == null:
				continue
			var art: float = _foot_width(s)
			if art - hit > 2.0 * (SLACK - 1.0):
				bad["%s %s: dibujo %d, choca %d" % [str(b.name).rstrip("0123456789"), s.region_rect, int(art), int(hit)]] = true
	_check_eq(bad.keys(), [], "lo que choca mide lo que se dibuja")


static var _images: Dictionary = {}

## Ancho opaco de las últimas 10 filas del dibujo.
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
			if img.get_pixel(x, y).a > 0.25:
				if bottom < 0:
					bottom = y
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
	return float(x1 - x0 + 1) if x1 >= 0 else 0.0


# --- Cofres ---

func _check_chests(df: DungeonFloor) -> void:
	var bad: Array[String] = []
	var n: int = 0
	for b: Node in df.find_children("*", "Area2D", true, false):
		if not b is Chest:
			continue
		n += 1
		var chest := b as Chest
		for state: String in ["cerrado", "abierto"]:
			if state == "abierto" and not chest.is_open:
				# Abierto de mentira: sin premio ni aviso (solo se mira si choca).
				chest.is_open = true
			if not chest.is_solid() or _free(df.get_world_2d(), chest.global_position) or _free(df.get_world_2d(), chest.global_position + Vector2(0, -6)):
				bad.append("%s %s" % [chest.name, state])
	if n > 0:
		_check_eq(bad, [] as Array[String], "los %d cofres son sólidos, cerrados y abiertos" % n)


# --- Recorrido ---

func _free(world: World2D, at: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _feet
	q.transform = Transform2D(0.0, at) * _feet_t
	q.collision_mask = Room.WALL_LAYER
	return world.direct_space_state.intersect_shape(q, 1).is_empty()


## Los lugares (de a 4 px, en la sala) a los que llega el jugador caminando desde cualquiera de sus puertas, con las
## rejas como están. Clave: Vector2i del paso.
func _walk(df: DungeonFloor, r: Dictionary) -> Dictionary:
	var world: World2D = df.get_world_2d()
	var origin: Vector2 = df.room_rect(r["id"]).position
	var size: Vector2 = df.room_rect(r["id"]).size
	var todo: Array[Vector2i] = []
	var out: Dictionary = {}
	for c: Vector2i in DungeonFloor.door_front_cells(df.plan, r):
		var at: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * 32.0 + Vector2(0, 3) - origin
		var k := Vector2i((at / STEP).round())
		if _free(world, origin + Vector2(k) * STEP):
			out[k] = true
			todo.append(k)
	var seen: Dictionary = out.duplicate()
	while not todo.is_empty():
		var k: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = k + d
			if seen.has(n):
				continue
			seen[n] = true
			var p: Vector2 = Vector2(n) * STEP
			if p.x < 32.0 or p.y < 96.0 or p.x > size.x - 32.0 or p.y > size.y - 32.0:
				continue # los huecos de las puertas son de otra sala
			if _free(world, origin + p):
				out[n] = true
				todo.append(n)
	return out


func _check_room(df: DungeonFloor, r: Dictionary, reached: Dictionary, leaks: Array[String], lost: Array[String], inside: Array[String]) -> void:
	var text: PackedStringArray = r["texto"]
	var rect: Rect2i = r["rect"]
	var open_gates: Dictionary = {}
	for g: InnerGate in ((df.puzzles[r["id"]] as RoomPuzzle).gates if df.puzzles.has(r["id"]) else []):
		if g.is_open:
			for c: Vector2i in g.get_meta("cells"):
				open_gates[c - rect.position] = true
	var solid := func(c: Vector2i) -> bool:
		if c.x < 1 or c.y < 3 or c.x >= rect.size.x - 1 or c.y >= rect.size.y - 1:
			return true
		return BLOCKS.contains(text[c.y][c.x]) and not open_gates.has(c)
	# La misma sala en la grilla: hasta dónde se llega sin cruzar paredes, columnas, rejas, rocas ni pozos.
	var grid: Dictionary = {}
	var todo: Array[Vector2i] = []
	for c: Vector2i in DungeonFloor.door_front_cells(df.plan, r):
		var l: Vector2i = c - rect.position
		if not solid.call(l) and not grid.has(l):
			grid[l] = true
			todo.append(l)
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			if not grid.has(c + d) and not solid.call(c + d):
				grid[c + d] = true
				todo.append(c + d)
	var by_cell: Dictionary = {}
	for k: Vector2i in reached:
		var p: Vector2 = Vector2(k) * STEP + Vector2(0, -3)
		var c := Vector2i((p / 32.0).floor())
		by_cell[c] = true
		if grid.has(c) or c.x < 1 or c.y < 3 or c.x >= rect.size.x - 1 or c.y >= rect.size.y - 1:
			continue # en la sala, o en el hueco de una puerta
		var ch: String = text[c.y][c.x]
		if ch in ["#", "T", "R"] and not open_gates.has(c):
			inside.append("%s %s" % [r["id"], c])
		elif not (ch == "P" and [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP].any(func(d: Vector2i) -> bool: return grid.has(c + d))):
			var msg: String = "%s %s" % [r["id"], c]
			if not leaks.has(msg):
				leaks.append(msg)
	# Al revés: un lugar de piso sin nada encima al que la grilla llega, y el cuerpo no. Un solo tile vacío que los
	# muebles taparon contra un rincón no cuenta.
	var world: World2D = df.get_world_2d()
	var origin: Vector2 = df.room_rect(r["id"]).position
	var missing: Array[Vector2i] = []
	for c: Vector2i in grid:
		if not by_cell.has(c) and text[c.y][c.x] == "." and _free(world, origin + (Vector2(c) + Vector2(0.5, 0.5)) * 32.0 + Vector2(0, 3)):
			missing.append(c)
	for c: Vector2i in missing:
		if [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP].any(func(d: Vector2i) -> bool: return missing.has(c + d)):
			lost.append("%s %s" % [r["id"], c])


# --- Reja que espera ---

## Caminando de verdad: contra la pared frena el ancho del dibujo; contra los enemigos, el pie de siempre.
func _check_walks() -> void:
	_section("Contra las paredes y contra los enemigos")
	main.go_to("zona1_piso1")
	await _real(0.5)
	var df := main.room as DungeonFloor
	var rect: Rect2 = df.room_rect("palancas")
	for side: int in [-1, 1]:
		var wall: float = rect.position.x + 32.0 if side < 0 else rect.end.x - 32.0
		main.player.global_position = Vector2(wall - side * 40.0, rect.position.y + 9.6 * 32.0)
		main.player.reset_physics_interpolation()
		main.player.move_input = Vector2(side, 0)
		await _real(0.9)
		main.player.move_input = Vector2.ZERO
		await _real(0.2)
		var gap: float = absf(wall - main.player.global_position.x)
		_check(gap >= 11.5 and gap < 14.0, "empujando contra la pared %s queda a %.1f px" % ["izquierda" if side < 0 else "derecha", gap])
	var feet := (main.player.get_node("Feet") as CollisionShape2D).shape as CircleShape2D
	_check(feet != null and is_equal_approx(feet.radius, 7.0), "los enemigos chocan con el pie de siempre (14 px): el combate no cambia")
	_check_eq((main.player.get_node("Sides") as CharacterBody2D).collision_layer, 0, "el cuerpo ancho no lo ve nadie")


func _check_gate_waits() -> void:
	_section("La reja no se cierra con alguien encima")
	main.go_to("zona1_piso1")
	await _real(0.5)
	var df := main.room as DungeonFloor
	var p: RoomPuzzle = df.puzzles["palancas"]
	var gate: InnerGate = null
	for g: InnerGate in p.gates:
		if g.color_id == "azul":
			gate = g
	var origin: Vector2 = df.room_rect("palancas").position
	main.player.global_position = origin + Vector2(6.5, 7.5) * 32.0
	await _real(0.4)
	df.set_color("azul", true, false, "palancas")
	await _real(0.7)
	_check(gate.is_open, "la azul se abre")
	main.player.global_position = origin + Vector2(6.5, 5.6) * 32.0
	await _real(0.2)
	df.set_color("azul", false, false, "palancas")
	await _real(0.3)
	_check(gate.is_open, "con el personaje encima, espera")
	main.player.global_position = origin + Vector2(6.5, 4.4) * 32.0
	await _real(0.8)
	_check(not gate.is_open, "y se cierra cuando sale")
	# Encerrado entre la reja y la puerta, la palanca de adentro abre las dos.
	var inner: DungeonBits.Lever = null
	for l: DungeonBits.Lever in p.levers:
		if l.color_id == "azul" and l.global_position.y < gate.global_position.y:
			inner = l
	_check(inner != null, "hay una palanca azul del lado de adentro")
	if inner:
		main.player.global_position = inner.global_position + Vector2(0, 18)
		main.player.reset_physics_interpolation()
		main.player.get_visual().facing = CharacterVisual.UP
		await _real(0.2)
		main.player.try_attack()
		await _real(1.2)
		_check(gate.is_open, "un golpe de espada a esa palanca abre la reja")
		_check((_door_of(df, "palancas", "azul") as Door).is_open, "y la puerta")


func _door_of(df: DungeonFloor, rid: String, color: String) -> Door:
	for d: Dictionary in df.plan.doors_of(rid):
		if d["tipo"] == "reja_puzzle" and str(d["cfg"].get("gema", "azul")) == color:
			return df.doors[d["id"]]
	return null


# --- Ayudas ---

static func _half_width(shape: Shape2D, t: Transform2D) -> float:
	return (t * shape.get_rect()).size.x / 2.0


static func _abs_z(n: Node2D) -> int:
	var z: int = 0
	var c: Node = n
	while c is CanvasItem:
		z += (c as CanvasItem).z_index
		if not (c as CanvasItem).z_as_relative:
			break
		c = c.get_parent()
	return z


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
