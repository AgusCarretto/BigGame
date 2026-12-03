class_name SheetVisual
extends Node2D
## Visual de una hoja suelta (murciélago, baba, muñeco) descrita en data/art/monstruos.json. Misma forma de uso
## que CharacterVisual: play / play_for / flash / set_tint / anim_finished, más show_frame para manejar el cuadro
## a mano (la baba elige el cuadro del salto según el avance del salto). El origen del nodo es el piso.

signal anim_finished(anim: String)

enum { UP, LEFT, DOWN, RIGHT }

const DEFS_PATH: String = "res://data/art/monstruos.json"
const SHADER: Shader = preload("res://game/character/palette_flash.gdshader")

static var _defs: Dictionary = {}

var anim: String = ""
var facing: int = DOWN
var frame: int = 0
var _def: Dictionary
var _sprite: Sprite2D
var _time: float = 0.0
var _speed: float = 1.0
var _loop: bool = true
var _finished: bool = false
var _manual: bool = false
var _flash_tween: Tween


func build(id: String) -> void:
	if _defs.is_empty():
		_defs = JSON.parse_string(FileAccess.get_file_as_string(DEFS_PATH))
	_def = _defs[id]
	var tex: Texture2D = load(_def["png"])
	var size := Vector2(_def["cuadro"][0], _def["cuadro"][1])
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.hframes = int(tex.get_width() / size.x)
	_sprite.vframes = int(tex.get_height() / size.y)
	_sprite.position = Vector2(0, size.y / 2.0 - float(_def["suelo"]))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	_sprite.material = mat
	add_child(_sprite)


## Contorno oscuro de 1 px alrededor del dibujo (0 lo saca).
func set_outline(amount: float, color: Color = Color(0.06, 0.03, 0.08)) -> void:
	(_sprite.material as ShaderMaterial).set_shader_parameter("outline", amount)
	(_sprite.material as ShaderMaterial).set_shader_parameter("outline_color", color)


func sprite() -> Sprite2D:
	return _sprite


func play(name_: String, dir: Vector2 = Vector2.ZERO, speed_scale: float = 1.0, loop: Variant = null) -> void:
	if dir != Vector2.ZERO:
		facing = CharacterVisual.dir_to_facing(dir)
	_speed = speed_scale
	_manual = false
	var a: Dictionary = _def["anims"][name_]
	var want_loop: bool = bool(a["loop"]) if loop == null else bool(loop)
	if name_ != anim or not want_loop or _finished:
		anim = name_
		_time = 0.0
		_loop = want_loop
		_finished = false
		frame = 0
	_apply()


func play_for(name_: String, dir: Vector2, seconds: float) -> void:
	play(name_, dir, 1.0, false)
	_speed = frame_count() / (float(_def["anims"][name_]["fps"]) * maxf(0.01, seconds))


## Muestra un cuadro fijo (sin avanzar solo).
func show_frame(name_: String, f: int, dir: Vector2 = Vector2.ZERO) -> void:
	if dir != Vector2.ZERO:
		facing = CharacterVisual.dir_to_facing(dir)
	anim = name_
	_manual = true
	frame = clampi(f, 0, frame_count() - 1)
	_apply()


func frame_count() -> int:
	return int(_def["anims"][anim]["cuadros"]) if anim != "" else 1


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if anim == "" or _finished or _manual:
		return
	_time += delta * _speed
	var n: int = frame_count()
	var f: int = int(_time * float(_def["anims"][anim]["fps"]))
	if _loop:
		frame = f % n
	elif f >= n:
		frame = n - 1
		_finished = true
		_apply()
		anim_finished.emit(anim)
		return
	else:
		frame = f
	_apply()


func _apply() -> void:
	var rows: Array = _def["anims"][anim]["filas"]
	var row: int = int(rows[facing]) if rows.size() >= 4 else int(rows[0])
	_sprite.frame = row * _sprite.hframes + mini(frame, _sprite.hframes - 1)


func flash(seconds: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	if not CharacterVisual.flash_enabled:
		return
	var mat := _sprite.material as ShaderMaterial
	mat.set_shader_parameter("flash", 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("flash", v), 1.0, 0.0, seconds)


func set_tint(amount: float, color: Color = Color(1.0, 0.25, 0.2)) -> void:
	var mat := _sprite.material as ShaderMaterial
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("tint_amount", amount)
