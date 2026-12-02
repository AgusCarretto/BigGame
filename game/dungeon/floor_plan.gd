class_name FloorPlan
extends RefCounted
## Un piso de la mazmorra leído de su JSON (data/rooms/zona1/*.json) y de las plantillas de sus salas
## (data/rooms/zona1/plantillas/<id>.txt y .json). Datos puros: no arma nodos (eso es DungeonFloor).
##
## - La grilla es de celdas de 20 × 12 tiles. Una sala ocupa 1 × 1 (S), 2 × 1 o 1 × 2 (M), 2 × 2 (L) o 3 × 2 (XL).
## - Cada sala tiene sus propias paredes: arriba, tres filas de cara de pared; abajo y a los costados, una fila.
## - Las puertas van siempre en el centro del borde de cada celda: las de arriba y abajo, en las columnas 9 y 10; las de
##   los costados, en las filas 6 y 7 (el medio del piso, debajo de la pared de arriba). Así cualquier plantilla encaja
##   con cualquier otra. El hueco de la puerta se talla en el plano de las dos salas; lo que se ve en el hueco (arco,
##   reja, cerrojo, pared...) lo pone la puerta.
## - El id de una puerta es la celda de abajo o de la derecha y el eje: "3,2,N" (borde de arriba de la celda 3,2) o
##   "3,2,W" (borde izquierdo).

const CELL: Vector2i = Vector2i(20, 12)
const TILE: int = 32
const TEMPLATES_DIR: String = "res://data/rooms/zona1/plantillas/"
## Los tipos de puerta (docs/diseno/mazmorra-zona1.md, §3).
const DOOR_TYPES: Array[String] = ["abierta", "reja_combate", "reja_puzzle", "cerrojo", "grande", "un_lado", "agrietada", "muro_falso", "bloqueada"]
## Columnas de las puertas de arriba y abajo, y filas de las de los costados, dentro de la celda.
const DOOR_COLS: Array[int] = [9, 10]
const DOOR_ROWS: Array[int] = [6, 7]
## Letras de las plantillas además de las de Room: C cofre, L palanca.
const SIDES: Dictionary = {"N": Vector2i(0, -1), "S": Vector2i(0, 1), "W": Vector2i(-1, 0), "E": Vector2i(1, 0)}

var path: String
var id: String
var data: Dictionary = {}
## {id, plantilla, celda: Vector2i, tam: Vector2i, rect: Rect2i (tiles), etiquetas: Array, texto: PackedStringArray,
##  variante: Dictionary, cfg: Dictionary (lo del piso: cofres, palanca...)}
var rooms: Array[Dictionary] = []
## {id, tipo, eje: "N" | "W", celda: Vector2i, a: sala de arriba o izquierda, b: sala de abajo o derecha,
##  gap: Rect2i (tiles del hueco), cfg: Dictionary}
var doors: Array[Dictionary] = []
var errors: PackedStringArray = []
var _by_cell: Dictionary = {}


static func load_floor(json_path: String) -> FloorPlan:
	var p := FloorPlan.new()
	p.path = json_path
	p.id = json_path.get_file().get_basename()
	if not FileAccess.file_exists(json_path):
		p.errors.append("no existe " + json_path)
		return p
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not parsed is Dictionary:
		p.errors.append("no se pudo leer " + json_path)
		return p
	p.data = parsed
	p.id = str(p.data.get("id", p.id))
	p._read_rooms()
	p._read_doors()
	p._carve()
	return p


func room(room_id: String) -> Dictionary:
	for r: Dictionary in rooms:
		if r["id"] == room_id:
			return r
	return {}


func room_at_cell(c: Vector2i) -> Dictionary:
	return _by_cell.get(c, {})


## La sala que contiene esa posición del mundo (px); vacío si es roca.
func room_at(pos: Vector2) -> Dictionary:
	var t := Vector2i((pos / TILE).floor())
	return room_at_cell(Vector2i(floori(float(t.x) / CELL.x), floori(float(t.y) / CELL.y)))


func doors_of(room_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in doors:
		if d["a"] == room_id or d["b"] == room_id:
			out.append(d)
	return out


func door(door_id: String) -> Dictionary:
	for d: Dictionary in doors:
		if d["id"] == door_id:
			return d
	return {}


## Rectángulo de la sala en el mundo (px).
static func px_rect(r: Dictionary) -> Rect2:
	var t: Rect2i = r["rect"]
	return Rect2(Vector2(t.position * TILE), Vector2(t.size * TILE))


## Rectángulo del hueco de una puerta en el mundo (px).
static func gap_px(d: Dictionary) -> Rect2:
	var g: Rect2i = d["gap"]
	return Rect2(Vector2(g.position * TILE), Vector2(g.size * TILE))


## Del otro lado de la puerta, visto desde esa sala.
static func other(d: Dictionary, room_id: String) -> String:
	return d["b"] if d["a"] == room_id else d["a"]


## Hacia dónde queda la puerta vista desde esa sala: "N", "S", "W" o "E".
static func side_from(d: Dictionary, room_id: String) -> String:
	if d["eje"] == "N":
		return "N" if d["b"] == room_id else "S"
	return "W" if d["b"] == room_id else "E"


func _read_rooms() -> void:
	for cfg: Dictionary in data.get("salas", []):
		var tpl_id: String = cfg["plantilla"]
		var tpl: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEMPLATES_DIR + tpl_id + ".json"))
		if not tpl is Dictionary:
			errors.append("falta la plantilla " + tpl_id)
			continue
		var text: PackedStringArray = FileAccess.get_file_as_string(TEMPLATES_DIR + tpl_id + ".txt").strip_edges().split("\n")
		for i: int in text.size():
			text[i] = text[i].strip_edges()
		var size := Vector2i(int(tpl["tamano"][0]), int(tpl["tamano"][1]))
		if text.size() != size.y * CELL.y or text[0].length() != size.x * CELL.x:
			errors.append("%s: el plano no mide %dx%d" % [tpl_id, size.x * CELL.x, size.y * CELL.y])
		var cell := Vector2i(int(cfg["celda"][0]), int(cfg["celda"][1]))
		var variants: Array = tpl.get("variantes", [{}])
		var r: Dictionary = {
			"id": str(cfg["id"]), "plantilla": tpl_id, "celda": cell, "tam": size,
			"rect": Rect2i(cell * CELL, size * CELL), "etiquetas": tpl.get("etiquetas", []),
			"texto": text, "variante": variants[int(cfg.get("variante", 0)) % variants.size()], "cfg": cfg, "def": tpl,
		}
		rooms.append(r)
		for y: int in size.y:
			for x: int in size.x:
				var c := cell + Vector2i(x, y)
				if _by_cell.has(c):
					errors.append("dos salas en la celda %s" % c)
				_by_cell[c] = r


func _read_doors() -> void:
	for cfg: Dictionary in data.get("puertas", []):
		var cell := Vector2i(int(cfg["celda"][0]), int(cfg["celda"][1]))
		var side: String = cfg["lado"]
		var tipo: String = cfg.get("tipo", "abierta")
		if not DOOR_TYPES.has(tipo):
			errors.append("tipo de puerta desconocido: " + tipo)
		# Se guarda del lado de la celda de abajo o de la derecha.
		var low: Vector2i = cell + SIDES[side] if side in ["S", "E"] else cell
		var eje: String = "N" if side in ["N", "S"] else "W"
		var up: Vector2i = low + (Vector2i.UP if eje == "N" else Vector2i.LEFT)
		var a: Dictionary = room_at_cell(up)
		var b: Dictionary = room_at_cell(low)
		var did: String = "%d,%d,%s" % [low.x, low.y, eje]
		if a.is_empty() or b.is_empty() or a == b:
			errors.append("la puerta %s no une dos salas" % did)
			continue
		var gap: Rect2i
		if eje == "N":
			gap = Rect2i(low.x * CELL.x + DOOR_COLS[0], low.y * CELL.y - 1, DOOR_COLS.size(), 4)
		else:
			gap = Rect2i(low.x * CELL.x - 1, low.y * CELL.y + DOOR_ROWS[0], 2, DOOR_ROWS.size())
		var d: Dictionary = {"id": did, "tipo": tipo, "eje": eje, "celda": low, "a": a["id"], "b": b["id"], "gap": gap, "cfg": cfg}
		for pair: Array in [[a, up, "S" if eje == "N" else "E"], [b, low, "N" if eje == "N" else "W"]]:
			var r: Dictionary = pair[0]
			var local: Vector2i = (pair[1] as Vector2i) - (r["celda"] as Vector2i)
			if not _allows(r["def"], local, pair[2]):
				errors.append("la plantilla %s no tiene puerta en %s %s" % [r["plantilla"], local, pair[2]])
		if cfg.has("abre_desde") and not str(cfg["abre_desde"]) in [a["id"], b["id"]]:
			errors.append("%s: abre_desde no es una de sus salas" % did)
		doors.append(d)


static func _allows(tpl: Dictionary, local: Vector2i, side: String) -> bool:
	for p: Array in tpl.get("puertas", []):
		if int(p[0]) == local.x and int(p[1]) == local.y and str(p[2]) == side:
			return true
	return false


## Talla el hueco de cada puerta en el plano de las dos salas.
func _carve() -> void:
	for d: Dictionary in doors:
		var g: Rect2i = d["gap"]
		for rid: String in [d["a"], d["b"]]:
			var r: Dictionary = room(rid)
			var rect: Rect2i = r["rect"]
			var text: PackedStringArray = r["texto"]
			for y: int in range(g.position.y, g.end.y):
				for x: int in range(g.position.x, g.end.x):
					if rect.has_point(Vector2i(x, y)):
						var lx: int = x - rect.position.x
						var ly: int = y - rect.position.y
						var row: String = text[ly]
						text[ly] = row.substr(0, lx) + "." + row.substr(lx + 1)
			r["texto"] = text


## Celdas (tiles, en el mundo) con esa letra en el plano de la sala.
static func letters(r: Dictionary, letter: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var text: PackedStringArray = r["texto"]
	var origin: Vector2i = (r["rect"] as Rect2i).position
	for y: int in text.size():
		for x: int in text[y].length():
			if text[y][x] == letter:
				out.append(origin + Vector2i(x, y))
	return out
