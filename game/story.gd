class_name Story
extends RefCounted
## Etapas de la historia (data/historia.json): en qué punto del hilo principal está la partida, qué dice la línea
## "Ahora:" (diario, HUD y Elías), adónde apunta la brújula y qué se habilita (presentación gradual: misiones,
## tablero y pesca recién en "libre"). El estado va en la partida (Progress.story, clave "historia").
##
## Solo avanza: set_stage() a una etapa anterior no hace nada. Las escenas y Simón acompañando los maneja
## StoryDirector; acá solo están las reglas, para que los tests y las herramientas (recorrido.gd) las usen.

const DATA_PATH: String = "res://data/historia.json"
const FREE: String = "libre"

static var _data: Dictionary = {}
static var _ids: Array[String] = []


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_ids.clear()
		for e: Dictionary in _data["etapas"]:
			_ids.append(str(e["id"]))
	return _data


static func ids() -> Array[String]:
	data()
	return _ids


static func stage() -> String:
	var s: String = str(Progress.story.get("etapa", FREE))
	return s if ids().has(s) else FREE


static func index(id: String) -> int:
	return ids().find(id)


static func at_least(id: String) -> bool:
	return index(stage()) >= index(id)


static func before(id: String) -> bool:
	return not at_least(id)


## Pasa a `id` si está más adelante que la etapa actual. Devuelve true si cambió.
static func set_stage(id: String) -> bool:
	if index(id) < 0 or index(id) <= index(stage()):
		return false
	Progress.story["etapa"] = id
	return true


## Empieza el primer día (partida nueva con despertar).
static func begin() -> void:
	Progress.story = {"etapa": "despertar"}


static func entry(id: String = "") -> Dictionary:
	var want: String = stage() if id == "" else id
	for e: Dictionary in data()["etapas"]:
		if str(e["id"]) == want:
			return e
	return {}


## El juego abierto: misiones secundarias, tablero, pesca y los "!" de los vecinos.
static func side_open() -> bool:
	return stage() == FREE


## La Brújula de Alma se recibe en la boca, en la escena de Simón (historia.md §11.4).
static func has_compass() -> bool:
	return at_least("bajar")


## El texto de "Ahora:" (largo para el diario y Elías; corto para el HUD).
static func now_text(short: bool = false) -> String:
	var tail: String = "_SHORT" if short else ""
	var key: String = str(entry().get("ahora", ""))
	if key != "":
		return tr_key(key + tail)
	# M5.4b: después del Rey, el cierre de la zona 1 (volver, Elías, la flor de luna y la Hondonada).
	var rey: int = int(Progress.story.get("rey", 0))
	if rey > 0:
		return tr_key(king_now(rey) + tail)
	var boss: int = int(data().get("piso_jefe", 5))
	# Mientras el piso más hondo es uno de los nuevos, una pista propia del piso (ahora_piso).
	var by_floor: Dictionary = data().get("ahora_piso", {})
	var own: String = str(by_floor.get(str(Progress.deepest), ""))
	if own != "" and int(Progress.kills.get("boss", 0)) <= 0:
		return tr_key(own + tail)
	var next_floor: int = mini(Progress.deepest + 1, boss)
	if Progress.deepest >= boss and int(Progress.kills.get("boss", 0)) <= 0:
		return tr_key("NOW_BOSS" + tail) % boss
	if Progress.deepest >= boss:
		return tr_key("NOW_DEEPER" + tail) % (boss + 1)
	return tr_key("NOW_DEEPER" + tail) % maxi(1, next_floor)


## M5.4b: el "Ahora:" después de vencer al Rey (Progress.story["rey"]): 1 volver a la aldea (la fiesta), 2 contarle
## a Elías, 3 la flor de luna (su misión) y, hecha, la Hondonada.
static func king_now(rey: int) -> String:
	match rey:
		1:
			return "NOW_KING_PARTY"
		2:
			return "NOW_KING_ELIAS"
	return "NOW_ZONE1_DONE" if Quests.is_done("flor") else "NOW_MOONFLOWER"


## Adónde apunta la brújula: "plaza", "boca", "murcielago", "npc:<id>" o "".
static func target() -> String:
	if stage() == FREE:
		match int(Progress.story.get("rey", 0)):
			0:
				pass
			2:
				return "npc:anciano"
			_:
				return ""
	return str(entry().get("objetivo", ""))


## Quién tiene el "!" de historia ahora ("" = nadie).
static func marked_npc() -> String:
	if stage() == FREE and int(Progress.story.get("rey", 0)) == 2:
		return "anciano"
	return str(entry().get("marca", ""))


## Texto según el cuerpo elegido: si existe `<clave>_GIRL` y el personaje es chica, ese; si no, la clave.
static func tr_key(key: String) -> String:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if Progress.hero_body() == "chica":
		var girl: String = tree.root.tr(key + "_GIRL")
		if girl != key + "_GIRL":
			return girl
	return tree.root.tr(key)


## Lo de la partida, para Progress (clave "historia").
static func clean(d: Variant, deepest: int, has_hero: bool) -> Dictionary:
	if d is Dictionary and ids().has(str((d as Dictionary).get("etapa", ""))):
		return (d as Dictionary).duplicate(true)
	# Partidas de antes de R2: con bajadas, el juego abierto; sin bajadas, la leyenda en la plaza.
	if deepest > 0 or not has_hero:
		return {"etapa": FREE}
	return {"etapa": "leyenda"}


## Si StoryDirector maneja a este NPC ahora (Simón acompañando o esperando, Elías en la estatua): su rutina de
## data/rutinas.json queda en pausa y no aparece adentro de ningún lugar.
static func directed(id: String) -> bool:
	var s: String = stage()
	match id:
		"simon":
			return s in ["despertar", "plaza", "murcielago", "leyenda", "a_la_boca", "brujula", "volviste"]
		"anciano":
			return s == "leyenda"
	return false
