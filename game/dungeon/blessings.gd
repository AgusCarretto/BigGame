class_name Blessings
## Bendiciones del altar del descanso (data/bendiciones.json, docs/decisiones-m4-5.md). Son de la incursión: se
## guardan en Progress.incursion ("bendiciones" y, por piso, "altar"), siguen al cruzar el portal del pergamino y al
## revivir, y se pierden al morir y volver o al terminar la bajada (Incursion.end).

const DATA_PATH: String = "res://data/bendiciones.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return _data


static func all() -> Array:
	return data()["bendiciones"]


static func def(id: String) -> Dictionary:
	for b: Dictionary in all():
		if b["id"] == id:
			return b
	return {}


## Las que tenés ahora (ids, en el orden en que se eligieron).
static func active() -> Array:
	if not Incursion.active():
		return []
	var a: Variant = Progress.incursion.get("bendiciones", [])
	return a if a is Array else []


static func has(id: String) -> bool:
	return active().has(id)


static func add(id: String) -> void:
	if not Incursion.active() or def(id).is_empty() or has(id):
		return
	var a: Array = active().duplicate()
	a.append(id)
	Progress.incursion["bendiciones"] = a


## Si el altar de ese piso ya se usó en esta incursión.
static func altar_used(floor_id: String) -> bool:
	return Incursion.active() and bool(Incursion.floor_data(floor_id).get("altar", false))


static func use_altar(floor_id: String) -> void:
	if Incursion.active():
		Incursion.floor_data(floor_id)["altar"] = true


## Las que ofrece el altar de un piso: sorteadas con la semilla de la incursión (siempre las mismas en esa bajada),
## sin las que ya tenés.
static func offer(floor_id: String) -> Array:
	var pool: Array = all().map(func(b: Dictionary) -> String: return b["id"]).filter(func(id: String) -> bool: return not has(id))
	var r: RandomNumberGenerator = Incursion.rng(floor_id, "altar")
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = r.randi_range(0, i)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, int(data()["ofrece"]))


## Suma de un efecto ("dano", "corazones", "defensa", "velocidad", "oro", "robo_cada") de las que tenés.
static func total(effect: String) -> float:
	var n: float = 0.0
	for id: String in active():
		n += float(def(id).get(effect, 0.0))
	return n


static func color(id: String) -> Color:
	return Color(str(def(id).get("color", "#ffffff")))


## Ícono de una bendición dibujado por código (rombo de su color con un símbolo): filo (espada), vigor (corazón),
## piedra (escudo), brisa (dos flechas), fortuna (moneda), sangre (gota). `s` = lado en píxeles (9 en el HUD, 30 en
## el altar).
static func draw_icon(ci: CanvasItem, center: Vector2, id: String, s: float) -> void:
	var c: Color = color(id)
	var h: float = s / 2.0
	var dark := Color(0.08, 0.05, 0.08)
	ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -h - 1), center + Vector2(h + 1, 0), center + Vector2(0, h + 1), center + Vector2(-h - 1, 0)]), dark)
	ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -h), center + Vector2(h, 0), center + Vector2(0, h), center + Vector2(-h, 0)]), c.darkened(0.45))
	ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -h), center + Vector2(h * 0.5, -h * 0.5), center + Vector2(0, 0), center + Vector2(-h * 0.5, -h * 0.5)]), Color(c, 0.35))
	var k: float = s / 9.0
	var w := Color(1, 0.97, 0.9)
	var pts: Array = []
	match id:
		"filo":
			for i: int in 5:
				pts.append(Vector2(-2 + i, 2 - i))
			pts.append(Vector2(-2, 0))
			pts.append(Vector2(0, 2))
		"vigor":
			pts = [Vector2(-2, -1), Vector2(-1, -2), Vector2(1, -2), Vector2(2, -1), Vector2(-2, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(2, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1), Vector2(0, 2)]
		"piedra":
			pts = [Vector2(-2, -2), Vector2(-1, -2), Vector2(0, -2), Vector2(1, -2), Vector2(2, -2), Vector2(-2, -1), Vector2(2, -1), Vector2(-2, 0), Vector2(2, 0), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 2), Vector2(0, -1), Vector2(0, 0)]
		"brisa":
			pts = [Vector2(-3, -2), Vector2(-2, -1), Vector2(-1, 0), Vector2(-2, 1), Vector2(-3, 2), Vector2(0, -2), Vector2(1, -1), Vector2(2, 0), Vector2(1, 1), Vector2(0, 2)]
		"fortuna":
			pts = [Vector2(-1, -2), Vector2(0, -2), Vector2(1, -2), Vector2(-2, -1), Vector2(2, -1), Vector2(-2, 0), Vector2(2, 0), Vector2(-2, 1), Vector2(2, 1), Vector2(-1, 2), Vector2(0, 2), Vector2(1, 2), Vector2(0, 0)]
		"sangre":
			pts = [Vector2(0, -2), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1), Vector2(0, 2)]
	for p: Vector2 in pts:
		ci.draw_rect(Rect2((center + p * k - Vector2(k, k) * 0.5).round(), Vector2(maxf(1.0, round(k)), maxf(1.0, round(k)))), w)
