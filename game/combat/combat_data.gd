class_name CombatData
## Valores de combate de data/combat.json y data/enemies.json, validados al cargar.
## Un archivo inválido da {} y un push_error con cada problema: el juego no arranca con números rotos.

const COMBAT_PATH: String = "res://data/combat.json"
const ENEMIES_PATH: String = "res://data/enemies.json"

## Sección → clave → "num" (número ≥ 0) o "nums" (lista no vacía de números ≥ 0).
const COMBAT_SCHEMA: Dictionary = {
	"player": {"max_hp": "num", "speed": "num", "hurt_invuln": "num", "hurt_knockback": "num"},
	"attack": {"damage": "nums", "range": "num", "arc_deg": "num", "aim_radius": "num", "chain_window": "num", "knockback": "num", "anim_speed": "num"},
	"dodge": {"distance": "num", "duration": "num", "invuln": "num", "cooldown": "num"},
	"potion": {"count": "num", "heal": "num", "cooldown": "num"},
	"feel": {"hitstop": "num", "shake": "num", "shake_time": "num", "flash_time": "num"},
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


## Devuelve la lista de problemas (vacía si está bien). La sección "*" se aplica a cada entrada.
static func validate(data: Dictionary, schema: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var sections: Dictionary = {}
	if schema.has("*"):
		for id: String in data:
			sections[id] = schema["*"]
		if data.is_empty():
			errors.append("no hay ninguna entrada")
	else:
		sections = schema
	for section: String in sections:
		var values: Variant = data.get(section)
		if not values is Dictionary:
			errors.append("falta la sección %s" % section)
			continue
		for key: String in sections[section]:
			var v: Variant = values.get(key)
			var where: String = "%s.%s" % [section, key]
			if sections[section][key] == "nums":
				if not v is Array or v.is_empty() or not v.all(_is_valid_number):
					errors.append("%s tiene que ser una lista de números ≥ 0" % where)
			elif not _is_valid_number(v):
				errors.append("%s tiene que ser un número ≥ 0" % where)
	return errors


static func _is_valid_number(v: Variant) -> bool:
	return (v is float or v is int) and v >= 0
