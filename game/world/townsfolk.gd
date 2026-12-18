class_name Townsfolk
extends Node
## La gente de la aldea con sus rutinas (data/rutinas.json): según la hora, cada uno está afuera haciendo algo en un
## punto, o adentro de un lugar (un interior de salas.json, o "puerta:<letra>", una casa sin interior). Al armar la
## aldea cada uno aparece donde le toca; cuando cambia su tramo, camina por un camino (AStarGrid2D de la región) hasta
## su nuevo punto, o hasta la puerta del lugar y entra. Los interiores muestran a quien le toca estar adentro.

const DATA_PATH: String = "res://data/rutinas.json"
const CHECK_EVERY: float = 0.5

static var _data: Dictionary = {}

var village: Village
var people: Dictionary = {} # id -> Villager (los que están afuera)
var _current: Dictionary = {} # id -> tramo actual
var _t: float = 0.0
var _npcs: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		for id: String in raw:
			if id.begins_with("_"):
				continue
			var list: Array = (raw[id] as Array).duplicate()
			list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["desde"]) < float(b["desde"]))
			_data[id] = list
	return _data


## El tramo de `id` a la hora `h` (el último que empezó; antes del primero del día, el último del día anterior).
static func entry_at(id: String, h: float) -> Dictionary:
	var list: Array = data().get(id, [])
	if list.is_empty():
		return {}
	var found: Dictionary = list[list.size() - 1]
	for e: Dictionary in list:
		if float(e["desde"]) <= h:
			found = e
	return found


static func has_routine(id: String) -> bool:
	return data().has(id)


## Dónde está `id` a la hora `h`: "aldea", un interior o "puerta:<letra>".
static func where(id: String, h: float) -> String:
	# Mientras la historia lo maneja (StoryDirector), está afuera, con el jugador.
	if Story.directed(id):
		return "aldea"
	return str(entry_at(id, h).get("lugar", ""))


func setup(v: Village) -> void:
	village = v
	_npcs = JSON.parse_string(FileAccess.get_file_as_string("res://data/npcs.json"))
	for id: String in data():
		var e: Dictionary = entry_at(id, Progress.hour)
		_current[id] = e
		if Story.directed(id):
			_current[id] = {}
			continue
		if str(e["lugar"]) == "aldea":
			var who: Villager = _spawn(id, spot(e))
			who.set_activity(str(e.get("hace", "quieto")), _look(e), _wander(e))


## El yunque de la herrería: las chispas saltan solo con Bruno trabajando ahí, y cada chispazo es su martillazo.
func _sync_forge() -> void:
	var sparks: Props.Sparks = village.get_node_or_null("AnvilSparks")
	if sparks == null:
		return
	if not sparks.hit.is_connected(_on_hammer):
		sparks.hit.connect(_on_hammer)
	var b: Villager = people.get("herrero")
	var working: bool = b != null and not b.is_traveling() and b.activity in ["trabajar", "martillar"] and b.global_position.distance_to(sparks.global_position) < 64.0
	sparks.active = working
	if b:
		b.work_every = 0.0 if working else Villager.WORK_EVERY


func _on_hammer() -> void:
	var b: Villager = people.get("herrero")
	if b:
		b.swing()


func person(id: String) -> Villager:
	return people.get(id)


## El punto de un tramo de afuera, en píxeles (los pies).
func spot(e: Dictionary) -> Vector2:
	return Vector2((float(e["punto"][0]) + 0.5) * 32.0, (float(e["punto"][1]) + 0.5) * 32.0 + 10.0)


func _process(delta: float) -> void:
	_t += delta
	if _t < CHECK_EVERY:
		return
	_t = 0.0
	_sync_forge()
	for id: String in data():
		# Lo maneja la historia (StoryDirector): su rutina espera. Al soltarlo retoma desde donde quedó.
		if Story.directed(id):
			_current[id] = {}
			continue
		var e: Dictionary = entry_at(id, Progress.hour)
		if e != _current[id]:
			_move(id, _current[id], e)
			_current[id] = e


## Cambio de tramo: de afuera a afuera camina; de afuera a un lugar camina hasta su puerta y entra; de un lugar sale
## por su puerta.
func _move(id: String, from: Dictionary, to: Dictionary) -> void:
	var who: Villager = people.get(id)
	if who == null and from.is_empty():
		# Lo soltó la historia sin que estuviera afuera: aparece directo en su tramo.
		if str(to["lugar"]) == "aldea":
			_spawn(id, spot(to)).set_activity(str(to.get("hace", "quieto")), _look(to), _wander(to))
		return
	if who == null:
		var door: Vector2 = village.place_door(str(from.get("lugar", "aldea")))
		who = _spawn(id, door)
	var target: Vector2
	var inside: bool = str(to["lugar"]) != "aldea"
	target = village.place_door(str(to["lugar"])) if inside else spot(to)
	who.walk(village.path(who.global_position, target), str(to.get("hace", "quieto")), _look(to), _wander(to))
	if inside:
		who.arrived.connect(func() -> void:
			people.erase(id)
			village.villagers.erase(who)
			who.queue_free(), CONNECT_ONE_SHOT)


## Pone a alguien afuera (también lo usa StoryDirector para Simón y Elías).
func spawn(id: String, at: Vector2) -> Villager:
	var v: Villager = people.get(id)
	if v:
		v.global_position = at
		v.reset_physics_interpolation()
		return v
	return _spawn(id, at)


func _spawn(id: String, at: Vector2) -> Villager:
	var v := Villager.new()
	v.id = id
	v.name = "Villager_" + id
	v.character = (_npcs.get(id, {}) as Dictionary).get("personaje", id)
	v.phrases = (_npcs.get(id, {}) as Dictionary).get("frases", [])
	v.routine = "guiado"
	v.position = at
	v.talk_requested.connect(func(who_id: String) -> void: village.talk_requested.emit(who_id))
	village.add_child(v)
	people[id] = v
	village.villagers.append(v)
	return v


func _look(e: Dictionary) -> Vector2:
	return Vector2(e["mira"][0], e["mira"][1]) if e.has("mira") else Vector2.DOWN


## Para "pasear": tres o cuatro puntos libres alrededor de su punto. Con "puntos" en la rutina (en celdas), esos: los
## lugares por donde va carpiendo el granjero (R3.12c).
func _wander(e: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p: Array in e.get("puntos", []):
		out.append(Vector2(p[0], p[1]) * 32.0)
	if not out.is_empty():
		return out
	if str(e.get("hace", "")) != "pasear" or not e.has("punto"):
		return out
	var center: Vector2 = spot(e)
	for off: Vector2 in [Vector2(0, 0), Vector2(64, 0), Vector2(64, 48), Vector2(-32, 48), Vector2(-48, 0)]:
		var p: Vector2 = center + off
		if village.walkable(p):
			out.append(p)
	return out
