class_name Quests
extends RefCounted
## Misiones (docs/diseno/mundo.md, sección 10; data/misiones.json). Estado en Progress.quests:
## id -> {"paso": índice, "n": contador del paso, "desde": día en que empezó el paso, "juntadas": [índices], "hecha"}.
## - Las de los NPCs: un "!" sobre quien tiene algo para vos (una misión nueva o un paso que se hace hablándole).
## - El tablero de la plaza: encargos cortos que rotan cada día.
## - Los encargos de Don Elías (los de antes) se entregan en su panel (Progress.pending_milestones).
## Un paso se cumple solo (contadores, piso, secreto, días) o al hablar, al llegar a un lugar o al juntar cosas.
## Como máximo `max_activas` a la vez (el diario las muestra con su próximo paso y su marca en el mapa).

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/misiones.json"))
	return _data


static func errands() -> Array:
	return data()["encargos"]


static func def(id: String) -> Dictionary:
	for m: Dictionary in data()["misiones"]:
		if m["id"] == id:
			return m
	for m: Dictionary in data()["tablero"]["lista"]:
		if m["id"] == id:
			return m
	return {}


static func state(id: String) -> Dictionary:
	return Progress.quests.get(id, {})


static func is_active(id: String) -> bool:
	return Progress.quests.has(id) and not bool(state(id).get("hecha", false))


static func is_done(id: String) -> bool:
	return bool(state(id).get("hecha", false))


static func active() -> Array:
	var out: Array = []
	for id: String in Progress.quests:
		if is_active(id):
			out.append(id)
	return out


static func can_take_more() -> bool:
	return active().size() < int(data()["max_activas"])


static func step(id: String) -> Dictionary:
	var m: Dictionary = def(id)
	var i: int = int(state(id).get("paso", 0))
	return (m["pasos"] as Array)[i] if i < (m["pasos"] as Array).size() else {}


## Si se cumplen los requisitos para ofrecerla (piso más hondo, peces pescados, jefe vencido).
static func unlocked(id: String) -> bool:
	# Presentación gradual: nada de misiones secundarias antes de la primera vuelta de la mazmorra (Story).
	if not Story.side_open():
		return false
	var r: Dictionary = def(id).get("requiere", {})
	if r.has("piso_max") and Progress.deepest < int(r["piso_max"]):
		return false
	if r.has("peces") and int(Progress.secrets.get("peces_pescados", 0)) < int(r["peces"]):
		return false
	if bool(r.get("jefe", false)) and int(Progress.kills.get("boss", 0)) <= 0:
		return false
	# R3.1: la cadena larga se abre después de la charla con Elías tras vencer al Rey.
	if bool(r.get("rey", false)) and int(Progress.story.get("rey", 0)) < 3:
		return false
	return true


## Misiones nuevas que ofrece ese NPC.
static func offers(npc: String) -> Array:
	var out: Array = []
	for m: Dictionary in data()["misiones"]:
		if m["de"] == npc and not Progress.quests.has(m["id"]) and unlocked(m["id"]):
			out.append(m["id"])
	return out


## Pasos activos que se hacen hablando con ese NPC (hablar o entregar).
static func talk_steps(npc: String) -> Array:
	var out: Array = []
	for id: String in active():
		var s: Dictionary = step(id)
		var t: String = str(s.get("tipo", ""))
		if (t == "hablar" and s.get("npc", "") == npc and _in_hours(s)) or (t == "traer" and s.get("a", "") == npc and has_items(s)):
			out.append(id)
	return out


## El "!" sobre la cabeza: tiene una misión nueva o un paso para hacer con vos. Antes de la primera vuelta de la
## mazmorra no hay "!" secundarios (R2.1 y R2.5): solo la historia marca, aunque una partida vieja traiga algo activo.
static func has_something(npc: String) -> bool:
	if not Story.side_open():
		return false
	return (not offers(npc).is_empty() and can_take_more()) or not talk_steps(npc).is_empty()


static func has_items(s: Dictionary) -> bool:
	for k: String in s.get("cosas", {}):
		var need: int = int(s["cosas"][k])
		if _owned(k) < need:
			return false
	return true


static func _owned(k: String) -> int:
	if k == "tabla_roble":
		return 1 if bool(Progress.secrets.get("tabla_roble", false)) else 0
	return Progress.mat_count(k)


static func _in_hours(s: Dictionary) -> bool:
	if not s.has("hora"):
		return true
	var h0: float = float(s["hora"][0])
	var h1: float = float(s["hora"][1])
	var h: float = Progress.hour
	return (h >= h0 and h < h1) if h0 < h1 else (h >= h0 or h < h1)


# --- Empezar, avanzar, terminar ---

static func start(id: String) -> bool:
	if Progress.quests.has(id) or not can_take_more():
		return false
	Progress.quests[id] = {"paso": 0, "n": 0, "desde": Progress.day, "juntadas": []}
	check(id)
	return true


## Pasa al paso siguiente. Devuelve true si la misión se terminó (el que llama cuenta la escena y da el premio).
static func advance(id: String) -> bool:
	var st: Dictionary = Progress.quests[id]
	var s: Dictionary = step(id)
	if s.get("da", "") == "tabla_roble":
		Progress.secrets["tabla_roble"] = true
	st["paso"] = int(st["paso"]) + 1
	st["n"] = 0
	st["desde"] = Progress.day
	st["juntadas"] = []
	if int(st["paso"]) >= (def(id)["pasos"] as Array).size():
		st["hecha"] = true
		return true
	check(id)
	return bool(st.get("hecha", false))


## Hablar con un NPC para ese paso: entrega lo que pide (traer) o cuenta el paso (hablar). Devuelve si terminó.
static func do_talk(id: String) -> bool:
	var s: Dictionary = step(id)
	if str(s.get("tipo", "")) == "traer":
		for k: String in s.get("cosas", {}):
			if k == "tabla_roble":
				Progress.secrets.erase("tabla_roble")
			else:
				Progress.mats[k] = Progress.mat_count(k) - int(s["cosas"][k])
	return advance(id)


## El premio de una misión terminada: oro, caña, cosmético, la mejora +6. Devuelve el oro.
static func reward(id: String) -> int:
	var pr: Dictionary = def(id).get("premio", {})
	var gold: int = int(pr.get("oro", 0))
	Progress.banked += gold
	if pr.has("cana") and not Progress.rods.has(pr["cana"]):
		Progress.rods.append(pr["cana"])
	if pr.has("cosmetico") and not Progress.cosmetics.has(pr["cosmetico"]):
		Progress.cosmetics.append(pr["cosmetico"])
	# R3.1: un accesorio (o un objeto) y fragmentos de corazón.
	if pr.has("objeto"):
		Progress.add_item(str(pr["objeto"]))
	for i: int in int(pr.get("corazon", 0)):
		Progress.add_heart_fragment()
	if pr.has("herreria_max"):
		Progress.secrets["herreria_max"] = int(pr["herreria_max"])
	return gold


# --- Lo que se cumple solo ---

## Revisa los pasos que se cumplen solos (piso, secreto, días, contadores). Devuelve las misiones que avanzaron.
static func check_all() -> Array:
	var moved: Array = []
	for id: String in active():
		if check(id):
			moved.append(id)
	return moved


static func check(id: String) -> bool:
	var s: Dictionary = step(id)
	var st: Dictionary = Progress.quests[id]
	var ok: bool = false
	match str(s.get("tipo", "")):
		"piso":
			ok = Progress.deepest >= int(s["piso"])
		"secreto":
			ok = bool(Progress.secrets.get(s["clave"], false))
		"esperar":
			ok = Progress.day >= int(st.get("desde", 0)) + int(s["dias"])
		"matar", "pescar":
			ok = int(st.get("n", 0)) >= int(s.get("cantidad", 1))
	if ok:
		advance(id)
	return ok


static func on_kill(enemy: String) -> void:
	for id: String in active():
		var s: Dictionary = step(id)
		if s.get("tipo", "") == "matar" and s.get("enemigo", "") == enemy:
			Progress.quests[id]["n"] = int(Progress.quests[id]["n"]) + 1
			check(id)


static func on_fish(fish: String) -> void:
	for id: String in active():
		var s: Dictionary = step(id)
		if s.get("tipo", "") == "pescar" and (s.get("pez", "") == fish or s.get("pez", "") == "cualquiera"):
			Progress.quests[id]["n"] = int(Progress.quests[id]["n"]) + 1
			check(id)


## Pasos "ir": si el jugador (en la región) está cerca de la celda, a la hora pedida. Devuelve las que avanzaron.
static func on_position(cell: Vector2i) -> Array:
	var moved: Array = []
	for id: String in active():
		var s: Dictionary = step(id)
		if s.get("tipo", "") == "ir" and _in_hours(s):
			var target := Vector2i(int(s["celda"][0]), int(s["celda"][1]))
			if Vector2(cell).distance_to(Vector2(target)) <= float(s.get("radio", 2)):
				moved.append(id)
				advance(id)
	return moved


## Juntar: se agarró la cosa `index` del paso. Devuelve si el paso se completó.
static func on_collect(id: String, index: int) -> bool:
	var st: Dictionary = Progress.quests[id]
	var got: Array = st.get("juntadas", [])
	if not got.has(index):
		got.append(index)
	st["juntadas"] = got
	if got.size() >= (step(id)["cosas"] as Array).size():
		advance(id)
		return true
	return false


## El Viejo Bigotes cortó la línea (como hace treinta años).
static func on_whiskers() -> void:
	for id: String in active():
		if step(id).get("tipo", "") == "bigotes":
			advance(id)


static func wants_whiskers() -> bool:
	for id: String in active():
		if step(id).get("tipo", "") == "bigotes":
			return true
	return false


# --- Tablero de la plaza ---

## Los encargos del día (rotan con el día; los que ya tomaste hoy no vuelven).
static func board_offers() -> Array:
	if not Story.side_open():
		return []
	var list: Array = data()["tablero"]["lista"]
	var r := RandomNumberGenerator.new()
	r.seed = Progress.day * 7919
	var ids: Array = list.map(func(m: Dictionary) -> String: return m["id"])
	for i: int in range(ids.size() - 1, 0, -1):
		var j: int = r.randi_range(0, i)
		var t: Variant = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	var out: Array = []
	for id: String in ids:
		if out.size() >= int(data()["tablero"]["por_dia"]):
			break
		if not Progress.quests.has(id):
			out.append(id)
	return out


# --- Diario ---

## El texto del próximo paso (con el contador si tiene).
static func step_text(id: String) -> String:
	var s: Dictionary = step(id)
	if s.is_empty():
		return ""
	var t: String = TranslationServer.translate(str(s["texto"]))
	var st: Dictionary = state(id)
	match str(s.get("tipo", "")):
		"matar", "pescar":
			t += " (%d/%d)" % [int(st.get("n", 0)), int(s.get("cantidad", 1))]
		"juntar":
			t += " (%d/%d)" % [(st.get("juntadas", []) as Array).size(), (s["cosas"] as Array).size()]
	return t


## Dónde va la marca del mapa (celda de la región) o (-1, -1) si el paso no tiene lugar.
static func marker(id: String) -> Vector2i:
	var s: Dictionary = step(id)
	if s.has("celda"):
		return Vector2i(int(s["celda"][0]), int(s["celda"][1]))
	if s.get("tipo", "") == "juntar":
		var got: Array = state(id).get("juntadas", [])
		for i: int in (s["cosas"] as Array).size():
			if not got.has(i):
				var c: Array = s["cosas"][i]["en"]
				return Vector2i(int(c[0]), int(c[1]))
	return Vector2i(-1, -1)
