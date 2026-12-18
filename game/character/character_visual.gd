class_name CharacterVisual
extends Node2D
## Paper doll: un Sprite2D por capa del generador LPC (data/art/parts.json), sincronizadas por este nodo.
## El origen del nodo son los pies del personaje (para el orden por Y). Las hojas de 128 px quedan centradas.

signal anim_finished(anim: String)

enum { UP, LEFT, DOWN, RIGHT }

const PARTS_PATH: String = "res://data/art/parts.json"
## Colores que se eligen al crear el personaje (lo genera tools/arte/importar.js).
const LOOK_PATH: String = "res://data/art/apariencia.json"
const SHADER: Shader = preload("res://game/character/palette_flash.gdshader")
## Distancia del centro del cuadro de 64 px a los pies.
const FEET_OFFSET: float = 28.0
## Cuadros por segundo de cada animación del generador (ritmo del arte, no del combate).
const FPS: Dictionary = {
	"idle": 3.0, "combat_idle": 3.0, "walk": 10.0, "slash": 14.0, "backslash": 20.0,
	"halfslash": 14.0, "jump": 14.0, "hurt": 9.0, "spellcast": 9.0, "shoot": 13.0,
	# "sit" no es una animación: sus cuadros son poses distintas (en el piso, de rodillas, en una silla). Se queda fija.
	"sit": 0.0,
	"thrust": 12.0, "push": 5.0, "hoe": 9.0,
}

## R3.8b: animaciones armadas con cuadros de otra hoja. "push" (empujar una piedra): la estocada del generador, con el
## cuerpo inclinado y los brazos adelante (cuadros 3 a 5), sin la espada (el jugador la esconde).
## R3.12c: "hoe" (carpir, de frente): levanta la azada, la clava adelante y la arrastra hacia los pies. WorkTool dibuja la
## azada en las dos manos de cada cuadro.
const BORROWED: Dictionary = {
	"push": {"hoja": "thrust", "cuadros": [3, 4, 5, 4]},
	"hoe": {"hoja": "thrust", "cuadros": [2, 2, 2, 5, 5, 4, 4, 3, 3, 3]},
}

## Animaciones de estar quieto: una capa que no las tiene (el delantal de la tendera) muestra el primer cuadro de
## caminar, que es la pose de pie, en vez de desaparecer.
const STILL: Array[String] = ["idle", "combat_idle"]

## Cuadro desde el que vuelve a empezar cada animación en loop.
## spellcast (leer el pergamino): sube los brazos y repite los últimos cuadros, con las manos en alto.
const LOOP_FROM: Dictionary = {"walk": 1, "spellcast": 4}

## Cuadro fijo de las "animaciones" que son poses (sit): cuál se muestra.
var hold_frame: int = 0

static var _parts_cache: Dictionary = {}
static var _look_cache: Dictionary = {}
## Lo apaga HitFx con "reducir efectos".
static var flash_enabled: bool = true

var anim: String = ""
var facing: int = DOWN
var frame: int = 0
var _time: float = 0.0
var _speed: float = 1.0
var _loop: bool = true
var _finished: bool = false
var _layers: Array[Sprite2D] = []
var _flash_tween: Tween


func build(character_id: String) -> void:
	for s: Sprite2D in _layers:
		remove_child(s) # ya, para que las capas nuevas puedan usar el mismo nombre
		s.queue_free()
	_layers.clear()
	anim = "" # las capas nuevas no tienen textura: el próximo play() las carga
	var parts: Dictionary = _load_parts()
	if not parts.has(character_id):
		push_error("parts.json no tiene el personaje %s" % character_id)
		return
	for capa: Dictionary in parts[character_id]["capas"]:
		var s := Sprite2D.new()
		s.name = capa["id"]
		s.set_meta("z", int(capa["z"]))
		s.set_meta("anims", capa["anims"])
		s.position = Vector2(0, -FEET_OFFSET)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		var rampa: Variant = capa.get("rampa")
		if rampa is Dictionary:
			mat.set_shader_parameter("ramp_from", _colors(rampa["de"]))
			mat.set_shader_parameter("ramp_to", _colors(rampa["a"]))
			mat.set_shader_parameter("ramp_size", mini(6, rampa["de"].size()))
		s.material = mat
		add_child(s)
		_layers.append(s)


## Cambia los colores de piel, pelo y ropa: {"piel": "olive", "pelo": "blonde", ...}. Cada grupo de
## data/art/apariencia.json pisa la rampa destino de las capas cuyas piezas empiezan con sus prefijos.
func apply_look(look: Dictionary) -> void:
	var groups: Dictionary = appearance()["grupos"]
	for g: String in look:
		if not groups.has(g):
			continue
		var ramp: Array = look_ramp(g, str(look[g]))
		if ramp.is_empty():
			continue
		for s: Sprite2D in _layers:
			if (groups[g]["piezas"] as Array).any(func(p: String) -> bool: return String(s.name).begins_with(p)):
				(s.material as ShaderMaterial).set_shader_parameter("ramp_to", _colors(ramp))


func layers() -> Array[Sprite2D]:
	return _layers


## El tono de la piel (para lo que se dibuja encima del cuerpo, como una mano que agarra una herramienta).
func skin_color() -> Color:
	for s: Sprite2D in _layers:
		if str(s.name).begins_with("body"):
			var ramp: Variant = (s.material as ShaderMaterial).get_shader_parameter("ramp_to")
			if ramp is PackedColorArray and (ramp as PackedColorArray).size() > 4:
				return (ramp as PackedColorArray)[4]
	return Color8(249, 213, 186)


func has_anim(name_: String) -> bool:
	var sheet: String = _sheet_of(name_)
	for s: Sprite2D in _layers:
		if (s.get_meta("anims") as Dictionary).has(sheet):
			return true
	return false


## Cambia de animación (si es la misma y sigue en loop, solo actualiza dirección y velocidad).
func play(name_: String, dir: Vector2 = Vector2.ZERO, speed_scale: float = 1.0, loop: bool = true) -> void:
	if dir != Vector2.ZERO:
		facing = dir_to_facing(dir)
	_speed = speed_scale
	if name_ != anim or not loop or _finished:
		anim = name_
		_time = 0.0
		_loop = loop
		_finished = false
		var sheet: String = _sheet_of(name_)
		for s: Sprite2D in _layers:
			var anims: Dictionary = s.get_meta("anims")
			var still: bool = not anims.has(sheet) and name_ in STILL and anims.has("walk")
			if anims.has(sheet) or still:
				var a: Dictionary = anims["walk" if still else sheet]
				s.texture = load(a["png"])
				s.hframes = int(a["frames"])
				s.vframes = int(a["filas"])
				s.visible = not _hidden.any(func(h: String) -> bool: return String(s.name).begins_with(h))
				s.set_meta("still", still)
			else:
				s.visible = false
	_apply_frame()


## La hoja de una animación (la suya o, si es prestada, la de BORROWED).
static func _sheet_of(name_: String) -> String:
	return str(BORROWED[name_]["hoja"]) if BORROWED.has(name_) else name_


## Reproduce una vez, a la velocidad justa para que dure `seconds`.
func play_for(name_: String, dir: Vector2, seconds: float) -> void:
	play(name_, dir, 1.0, false)
	_speed = frame_count() / (FPS.get(anim, 10.0) * maxf(0.01, seconds))


func frame_count() -> int:
	var most: int = 1
	for s: Sprite2D in _layers:
		if s.visible:
			most = maxi(most, s.hframes)
	return most


## Duración en segundos de la animación actual a la velocidad actual.
func duration() -> float:
	return frame_count() / (FPS.get(anim, 10.0) * maxf(0.01, _speed))


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if anim == "" or _finished:
		return
	_time += delta * _speed
	var n: int = frame_count()
	var fps: float = FPS.get(anim, 10.0)
	if fps <= 0.0:
		frame = clampi(hold_frame, 0, frame_count() - 1)
		_apply_frame()
		return
	var f: int = int(_time * fps)
	if BORROWED.has(anim):
		var seq: Array = BORROWED[anim]["cuadros"]
		frame = int(seq[f % seq.size()])
		_apply_frame()
		return
	if _loop:
		# El cuadro 0 de walk es "de pie": se muestra al arrancar y el ciclo sigue del 1 al último.
		var from: int = mini(LOOP_FROM.get(anim, 0), n - 1)
		frame = f if f < n else from + (f - from) % maxi(1, n - from)
	elif f >= n:
		frame = n - 1
		_finished = true
		_apply_frame()
		anim_finished.emit(anim)
		return
	else:
		frame = f
	_apply_frame()


func _apply_frame() -> void:
	for s: Sprite2D in _layers:
		if s.visible:
			var row: int = facing if s.vframes >= 4 else 0
			s.frame = row * s.hframes + (0 if s.get_meta("still", false) else mini(frame, s.hframes - 1))


func flash(seconds: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	if not flash_enabled:
		return
	_set_param("flash", 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float) -> void: _set_param("flash", v), 1.0, 0.0, seconds)


func set_tint(amount: float, color: Color = Color(1.0, 0.25, 0.2)) -> void:
	_set_param("tint", color)
	_set_param("tint_amount", amount)


## Capas escondidas por prefijo (R3.2: el arma mientras se pesca). play() las respeta.
var _hidden: Array[String] = []


func set_hidden(prefix: String, hidden: bool) -> void:
	_hidden.erase(prefix)
	if hidden:
		_hidden.append(prefix)
	for s: Sprite2D in _layers:
		if String(s.name).begins_with(prefix):
			s.visible = not hidden and s.texture != null and (s.get_meta("anims") as Dictionary).has(_sheet_of(anim))


## Brillo de las capas cuyo nombre empieza con `prefix` (`weapon` = el arma). 0 lo apaga.
func set_glow(prefix: String, amount: float, color: Color) -> void:
	for s: Sprite2D in _layers:
		if String(s.name).begins_with(prefix):
			(s.material as ShaderMaterial).set_shader_parameter("glow", color)
			(s.material as ShaderMaterial).set_shader_parameter("glow_amount", amount)


func glow_of(prefix: String) -> float:
	for s: Sprite2D in _layers:
		if String(s.name).begins_with(prefix):
			return float((s.material as ShaderMaterial).get_shader_parameter("glow_amount"))
	return 0.0


func _set_param(param: String, value: Variant) -> void:
	for s: Sprite2D in _layers:
		(s.material as ShaderMaterial).set_shader_parameter(param, value)


static func dir_to_facing(dir: Vector2) -> int:
	if absf(dir.x) >= absf(dir.y):
		return RIGHT if dir.x > 0 else LEFT
	return DOWN if dir.y > 0 else UP


static func appearance() -> Dictionary:
	if _look_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LOOK_PATH))
		_look_cache = parsed if parsed is Dictionary else {"cuerpos": [], "por_defecto": {}, "grupos": {}}
	return _look_cache


## Los 6 tonos de ese color ([[r, g, b], ...] de 0 a 255), o [] si no existe.
static func look_ramp(group: String, color: String) -> Array:
	var g: Dictionary = appearance()["grupos"].get(group, {})
	for c: Dictionary in g.get("colores", []):
		if c["id"] == color:
			return c["rampa"]
	return []


static func _load_parts() -> Dictionary:
	if _parts_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PARTS_PATH))
		_parts_cache = parsed if parsed is Dictionary else {}
	return _parts_cache


static func _colors(list: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Array in list:
		out.append(Vector3(c[0] / 255.0, c[1] / 255.0, c[2] / 255.0))
	while out.size() < 6:
		out.append(Vector3(-1, -1, -1))
	return out
