class_name Skills
extends RefCounted
## R3.7c: las habilidades que se aprenden en el juego (data/habilidades.json). Lo aprendido vive en `Progress.skills`.
## Hoy, el dash: lo enseña el enemigo de `aprende_al_vencer` al caer (`Main._teach_skill`).

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/habilidades.json"))
	return _cfg


static func ids() -> Array[String]:
	var out: Array[String] = []
	for k: String in cfg():
		if not k.begins_with("_"):
			out.append(k)
	return out


static func def(id: String) -> Dictionary:
	return cfg().get(id, {})


## La habilidad que enseña este enemigo al caer ("" si ninguna).
static func taught_by(enemy_id: String) -> String:
	for id: String in ids():
		if str(def(id).get("aprende_al_vencer", "")) == enemy_id:
			return id
	return ""
