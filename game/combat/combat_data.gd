class_name CombatData
## Valores de combate y sensación de juego de data/combat.json y data/enemies.json, validados al cargar.
## Un archivo inválido da {} y un push_error con cada problema: el juego no arranca con números rotos.

const COMBAT_PATH: String = "res://data/combat.json"
const ENEMIES_PATH: String = "res://data/enemies.json"

## Esquema: "num" (número ≥ 0), "nums" (lista no vacía de números ≥ 0), "color" (texto #rrggbb),
## "ranges" (lista de pares [desde, hasta]), "text"; un diccionario es una sección; [esquema] es una lista
## no vacía de entradas con ese esquema; la clave "*" se aplica a cada entrada de la sección.
const STEP_SCHEMA: Dictionary = {
	"anim": "text", "damage": "num", "active": "ranges", "lunge": "num", "hitstop": "num",
	"pitch": "num", "camera_kick": "num", "trail_dir": "any_num", "knockback": "num", "cancel": "num",
}
const COMBAT_SCHEMA: Dictionary = {
	"player": {"max_hp": "num", "speed": "num", "accel": "num", "decel": "num", "walk_anim_speed": "num", "hurt_invuln": "num", "hurt_knockback": "num"},
	"attack": {
		"aim_radius": "num", "cone_deg": "num", "keep_target_radius": "num", "range": "num", "arc_deg": "num",
		"chain_window": "num", "anim_speed": "num", "lunge_time": "num", "input_buffer": "num", "lock_reach": "num", "steps": [STEP_SCHEMA],
	},
	"dodge": {"distance": "num", "duration": "num", "invuln": "num", "cooldown": "num"},
	"potion": {"count": "num", "heal": "num", "cooldown": "num"},
	"feel": {
		"hurt_hitstop": "num", "shake": "num", "shake_time": "num", "flash_time": "num", "camera_smoothing": "num",
		"camera_lead": "num", "kick_return": "num", "sparks": "num", "spark_speed": "nums", "spark_color": "color",
		"trail": {"radius": "num", "width": "num", "alpha": "num", "time": "num", "color": "color"},
		"marker": {"color": "color", "alpha": "num", "size": "nums", "fade": "num"},
	},
}
## Lo que todo enemigo tiene; cada tipo puede sumar claves propias.
const ENEMY_SCHEMA: Dictionary = {
	"*": {"max_hp": "num", "speed": "num", "damage": "num", "sight": "num", "knockback_resist": "num", "count_in_room": "num"},
}

static var _player: Dictionary = {}
static var _enemies: Dictionary = {}


static func player() -> Dictionary:
	if _player.is_empty():
		_player = load_file(COMBAT_PATH, COMBAT_SCHEMA)
	return _player


static func enemy(id: String) -> Dictionary:
	if _enemies.is_empty():
		_enemies = load_file(ENEMIES_PATH, ENEMY_SCHEMA)
	return _enemies.get(id, {})


static func load_file(path: String, schema: Dictionary) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("%s no es un JSON válido" % path)
		return {}
	var errors: Array[String] = validate(parsed, schema)
	for e: String in errors:
		push_error("%s: %s" % [path, e])
	return {} if errors else parsed


## Devuelve la lista de problemas (vacía si está bien).
static func validate(data: Dictionary, schema: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	_check(data, schema, "", errors)
	return errors


static func _check(v: Variant, spec: Variant, where: String, errors: Array[String]) -> void:
	if spec is Dictionary:
		if not v is Dictionary:
			errors.append("falta la sección %s" % where)
			return
		if spec.has("*"):
			if v.is_empty():
				errors.append("no hay ninguna entrada en %s" % where)
			for id: String in v:
				_check(v[id], spec["*"], _join(where, id), errors)
			return
		for key: String in spec:
			_check(v.get(key), spec[key], _join(where, key), errors)
	elif spec is Array:
		if not v is Array or v.is_empty():
			errors.append("%s tiene que ser una lista no vacía" % where)
			return
		for i: int in v.size():
			_check(v[i], spec[0], "%s[%d]" % [where, i], errors)
	else:
		match spec:
			"num":
				if not _is_valid_number(v):
					errors.append("%s tiene que ser un número ≥ 0" % where)
			"any_num":
				if not (v is float or v is int):
					errors.append("%s tiene que ser un número" % where)
			"nums":
				if not v is Array or v.is_empty() or not v.all(_is_valid_number):
					errors.append("%s tiene que ser una lista de números ≥ 0" % where)
			"ranges":
				if not v is Array or v.is_empty() or not v.all(func(r: Variant) -> bool: return r is Array and r.size() == 2 and r.all(_is_valid_number) and r[0] <= r[1]):
					errors.append("%s tiene que ser una lista de pares [desde, hasta]" % where)
			"color":
				if not v is String or not Color.html_is_valid(v):
					errors.append("%s tiene que ser un color #rrggbb" % where)
			"text":
				if not v is String or v == "":
					errors.append("%s tiene que ser un texto" % where)


static func _join(a: String, b: String) -> String:
	return b if a == "" else "%s.%s" % [a, b]


static func _is_valid_number(v: Variant) -> bool:
	return (v is float or v is int) and v >= 0
