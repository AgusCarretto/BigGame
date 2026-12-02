class_name DungeonState
extends RefCounted
## Lo que queda guardado de cada piso de la mazmorra (en Progress.dungeon, clave "mazmorra" de la partida):
## - "abiertas": puertas abiertas (cerrojos usados, rejas de puzzle, puertas de un lado, paredes rotas, muros falsos);
## - "limpias": salas cuya reja de combate ya se levantó (no se vuelve a cerrar);
## - "visitadas": salas que se ven en el mapa;
## - "cofres": cofres abiertos ("sala:n");
## - "llaves": llaves chicas en la mano (solo sirven en este piso) y "llave_grande".
## Lo resuelto queda resuelto para siempre, también al morir (docs/diseno/mazmorra-zona1.md, §9).


static func floor_state(floor_id: String) -> Dictionary:
	if not Progress.dungeon.has(floor_id) or not Progress.dungeon[floor_id] is Dictionary:
		Progress.dungeon[floor_id] = {}
	var d: Dictionary = Progress.dungeon[floor_id]
	for k: String in ["abiertas", "limpias", "visitadas", "cofres"]:
		if not d.get(k) is Array:
			d[k] = []
	if not d.has("llaves"):
		d["llaves"] = 0
	if not d.has("llave_grande"):
		d["llave_grande"] = false
	return d


static func _has(floor_id: String, list: String, id: String) -> bool:
	return (floor_state(floor_id)[list] as Array).has(id)


static func _add(floor_id: String, list: String, id: String) -> void:
	var a: Array = floor_state(floor_id)[list]
	if not a.has(id):
		a.append(id)


static func is_open(floor_id: String, door_id: String) -> bool:
	return _has(floor_id, "abiertas", door_id)


static func set_open(floor_id: String, door_id: String) -> void:
	_add(floor_id, "abiertas", door_id)


static func is_cleared(floor_id: String, room_id: String) -> bool:
	return _has(floor_id, "limpias", room_id)


static func set_cleared(floor_id: String, room_id: String) -> void:
	_add(floor_id, "limpias", room_id)


static func visited(floor_id: String, room_id: String) -> bool:
	return _has(floor_id, "visitadas", room_id)


static func visit(floor_id: String, room_id: String) -> void:
	_add(floor_id, "visitadas", room_id)


static func chest_opened(floor_id: String, chest_id: String) -> bool:
	return _has(floor_id, "cofres", chest_id)


static func open_chest(floor_id: String, chest_id: String) -> void:
	_add(floor_id, "cofres", chest_id)


## Llaves chicas de este piso (las de otro piso no cuentan).
static func keys(floor_id: String) -> int:
	return int(floor_state(floor_id)["llaves"])


static func add_key(floor_id: String, n: int = 1) -> void:
	floor_state(floor_id)["llaves"] = maxi(0, keys(floor_id) + n)


## Gasta una llave chica; false si no había.
static func use_key(floor_id: String) -> bool:
	if keys(floor_id) <= 0:
		return false
	add_key(floor_id, -1)
	return true


static func has_big_key(floor_id: String) -> bool:
	return bool(floor_state(floor_id)["llave_grande"])


static func give_big_key(floor_id: String) -> void:
	floor_state(floor_id)["llave_grande"] = true


## La brújula de Alma: Simón la regala antes de la primera bajada (historia.md, §11.4). Hasta que esté esa escena, se
## tiene siempre.
static func has_compass() -> bool:
	return true
