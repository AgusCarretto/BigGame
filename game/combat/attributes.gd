class_name Attributes
extends RefCounted
## R3.7b: los tres atributos del nivel de cuenta (Fuerza, Agilidad y Suerte), desde `data/atributos.json`.
## Cada efecto vale `base` + puntos × `por_punto` + lo que sumen las bendiciones, sin pasar su `tope`. Un efecto con
## `requiere` existe recién cuando el jugador sabe esa habilidad (`Progress.has_skill`).

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/atributos.json"))
	return _cfg


static func order() -> Array:
	return cfg()["orden"]


static func max_points() -> int:
	return int(cfg()["maximo_por_atributo"])


static func stat_name(stat: String) -> String:
	return str(cfg()["atributos"][stat]["nombre"])


## Los efectos de un atributo que el jugador ya tiene (los de una habilidad, solo si la sabe).
static func effects(stat: String) -> Array:
	return (cfg()["atributos"][stat]["efectos"] as Array).filter(func(e: Dictionary) -> bool:
		return not e.has("requiere") or Progress.has_skill(str(e["requiere"])))


static func effect(key: String) -> Dictionary:
	for stat: String in order():
		for e: Dictionary in cfg()["atributos"][stat]["efectos"]:
			if str(e["clave"]) == key:
				return e
	return {}


static func stat_of(key: String) -> String:
	for stat: String in order():
		for e: Dictionary in cfg()["atributos"][stat]["efectos"]:
			if str(e["clave"]) == key:
				return stat
	return ""


## Lo que da un efecto con tantos puntos (y lo que sumen otras cosas, como una bendición), con el tope.
static func value(key: String, points: int, plus: float = 0.0) -> float:
	var e: Dictionary = effect(key)
	if e.is_empty():
		return 0.0
	if e.has("requiere") and not Progress.has_skill(str(e["requiere"])):
		return 0.0
	return minf(float(e.get("base", 0.0)) + points * float(e["por_punto"]) + plus, float(e["tope"]))


## Lo que da hoy un efecto con los puntos repartidos y las bendiciones de la bajada.
static func bonus(key: String, extra_v: float = -1.0) -> float:
	return value(key, int(Progress.spent.get(stat_of(key), 0)), extra_v if extra_v >= 0.0 else extra(key))


static func crit() -> Dictionary:
	return cfg()["critico"]


## "+12%", "+4,5%" o "7%": con un decimal solo si hace falta, y coma en castellano.
static func percent(v: float, with_sign: bool = true) -> String:
	var tenths: int = roundi(v * 1000.0)
	var s: String = str(tenths / 10) if tenths % 10 == 0 else "%d.%d" % [tenths / 10, absi(tenths % 10)]
	if TranslationServer.get_locale().begins_with("es"):
		s = s.replace(".", ",")
	return ("+" if with_sign and v > 0.0 else "") + s + "%"


## R3.8a: "10" o "10,3": un decimal solo si hace falta, y coma en castellano.
static func num(v: float) -> String:
	var tenths: int = roundi(v * 10.0)
	var s: String = str(tenths / 10) if tenths % 10 == 0 else "%d.%d" % [tenths / 10, absi(tenths % 10)]
	if TranslationServer.get_locale().begins_with("es"):
		s = s.replace(".", ",")
	return s


## Lo que ya suma una bendición al mismo efecto (cuenta para el tope).
static func extra(key: String) -> float:
	match key:
		"dano":
			return Blessings.total("dano")
		"movimiento":
			return Blessings.total("velocidad")
	return 0.0


## Un efecto como se muestra: "+12%", "7%" (los que tienen base, como el crítico) o "-9%" (la recarga del dash).
static func show(e: Dictionary, v: float) -> String:
	if str(e.get("signo", "+")) == "-":
		return ("-" if v > 0.0 else "") + percent(v, false)
	return percent(v, not e.has("base"))
