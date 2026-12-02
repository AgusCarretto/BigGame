class_name FirePiece
extends StaticBody2D
## Fuego de los puzzles de la mazmorra (docs/diseno/mazmorra-zona1.md, §6). El fuego es la fogata de LPC Revised
## (OGA-BY, cuatro cuadros); la base es propia, por código.
## - "brasero" (letra F): cuenco de hierro sobre tres patas, siempre prendido. Tocarlo o pegarle prende la espada.
## - "antorcha" (letra A): pedestal de piedra con un cuenco, apagada al empezar. Se prende con un golpe de la espada en
##   llamas o con una explosión cerca. Puede apagarse sola (`apagan`) y llevar grabado un símbolo (variante del orden).
## El origen es el pie (abajo, al medio del tile).

signal lit_changed(piece: FirePiece, on: bool)
signal touched(piece: FirePiece)

const FPS: float = 8.0
## Símbolos grabados (círculo, triángulo, cuadrado, rombo), para el orden que marca la pared.
const SYMBOLS: int = 4

var kind: String = "antorcha"
var tile: Vector2i
var lit: bool = false
var symbol: int = -1
## Segundos hasta apagarse (0: no se apaga).
var burn_left: float = 0.0
var sfx: Callable
var _frames: Array[Rect2] = []
var _off: Rect2
var _tex: Texture2D
var _t: float = 0.0
var _light: PointLight2D
var _last_hit: int = -100000


func _ready() -> void:
	collision_layer = Room.WALL_LAYER
	collision_mask = 0
	add_to_group(&"golpeables")
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 14) if kind == "brasero" else Vector2(18, 12)
	shape.shape = r
	shape.position = Vector2(0, -7)
	add_child(shape)
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Room.TILES_PATH))
	var entry: Dictionary = atlas["fogata"]
	_tex = load(entry["png"])
	for k: String in ["f0", "f1", "f2", "f3"]:
		var p: Array = entry["piezas"][k]
		_frames.append(Rect2(p[0], p[1], p[2], p[3]))
	var q: Array = entry["piezas"]["apagada"]
	_off = Rect2(q[0], q[1], q[2], q[3])
	var sh := GroundShadow.new()
	sh.size = Vector2(26, 8) if kind == "brasero" else Vector2(20, 7)
	sh.alpha = 0.35
	sh.moves = false
	add_child(sh)
	_light = PointLight2D.new()
	_light.texture = _glow()
	_light.color = Color(1.0, 0.62, 0.28)
	_light.texture_scale = 2.6 if kind == "brasero" else 2.0
	_light.position = Vector2(0, -30 if kind == "brasero" else -44)
	_light.shadow_enabled = false
	add_child(_light)
	_t = randf() * 3.0
	_apply_light()


func hit_point_for(_from: Vector2) -> Vector2:
	return global_position + Vector2(0, -20)


func sword_hit(_player: Node2D, _aim: Vector2, fire: bool) -> void:
	if Time.get_ticks_msec() - _last_hit < 300:
		return
	_last_hit = Time.get_ticks_msec()
	if kind == "brasero":
		touched.emit(self)
		return
	if fire and not lit:
		set_lit(true)
	elif not lit and sfx.is_valid():
		sfx.call("hollow", 1.5)


func set_lit(on: bool) -> void:
	if on == lit:
		return
	lit = on
	if sfx.is_valid():
		sfx.call("ignite", 1.0 if on else 0.6)
	_apply_light()
	lit_changed.emit(self, on)


func _apply_light() -> void:
	if _light:
		_light.enabled = lit
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if lit:
		var e: float = 1.1 if kind == "brasero" else 0.85
		_light.energy = e + sin(_t * 9.0) * 0.08 + sin(_t * 23.0) * 0.05
		# En los últimos 2 s antes de apagarse, la llama tiembla y baja.
		if burn_left > 0.0 and burn_left < 2.0:
			_light.energy *= 0.6 + 0.4 * absf(sin(_t * 12.0))
	queue_redraw()


func _physics_process(delta: float) -> void:
	if lit and burn_left > 0.0:
		burn_left -= delta
		if burn_left <= 0.0:
			burn_left = 0.0
			set_lit(false)


func _draw() -> void:
	if kind == "brasero":
		_draw_brazier()
	else:
		_draw_pedestal()


## Cuenco de hierro con tres patas; el fuego asoma por arriba.
func _draw_brazier() -> void:
	var out := Door.OUT
	for x: float in [-11.0, 9.0]:
		draw_rect(Rect2(x, -10, 3, 10), out)
		draw_rect(Rect2(x + 1, -10, 1, 9), Door.IRON)
	draw_rect(Rect2(-1, -9, 3, 9), out)
	draw_rect(Rect2(0, -9, 1, 8), Door.IRON_LIGHT)
	_fire(Vector2(0, -12), 1.0)
	# El cuenco tapa la base del fuego.
	draw_rect(Rect2(-15, -18, 30, 9), out)
	draw_rect(Rect2(-14, -17, 28, 7), Door.IRON)
	draw_rect(Rect2(-14, -17, 28, 1), Door.IRON_LIGHT)
	draw_rect(Rect2(-12, -11, 24, 1), Door.IRON.darkened(0.3))
	for x: float in [-10.0, -3.0, 4.0, 11.0]:
		draw_rect(Rect2(x, -15, 1, 3), Door.GOLD_DARK)


## Pedestal de piedra con un cuenco arriba, el símbolo grabado al frente y el fuego (o los leños apagados).
func _draw_pedestal() -> void:
	# Piedra tallada (pulido M4.5; antes, bloques de dos tonos): zócalo de dos escalones, fuste con cuatro tonos,
	# acanaladura, una rajadura y musgo al pie; arriba, el capitel con su moldura y el cuenco.
	var out := Door.OUT
	var st: Array[Color] = [Door.STONE_DARK.darkened(0.25), Door.STONE_DARK, Door.STONE, Door.STONE_LIGHT]
	draw_rect(Rect2(-10, -6, 20, 6), out)
	draw_rect(Rect2(-9, -5, 18, 4), st[1])
	draw_rect(Rect2(-9, -5, 18, 1), st[2])
	draw_rect(Rect2(-8, -9, 16, 4), out)
	draw_rect(Rect2(-7, -8, 14, 3), st[2])
	draw_rect(Rect2(-7, -8, 14, 1), st[3])
	draw_rect(Rect2(-6, -30, 12, 22), out)
	draw_rect(Rect2(-5, -29, 10, 21), st[2])
	draw_rect(Rect2(-5, -29, 2, 21), st[3])
	draw_rect(Rect2(3, -29, 2, 21), st[1])
	draw_rect(Rect2(-1, -27, 1, 17), st[1])
	draw_rect(Rect2(1, -27, 1, 17), st[3].darkened(0.1))
	draw_rect(Rect2(-4, -14, 1, 3), st[0])
	draw_rect(Rect2(-3, -12, 1, 2), st[0])
	draw_rect(Rect2(-9, -2, 3, 1), Color(0.36, 0.48, 0.28))
	draw_rect(Rect2(6, -3, 2, 1), Color(0.3, 0.42, 0.24))
	draw_rect(Rect2(8, -5, 1, 1), out)
	if symbol >= 0:
		draw_symbol(self, symbol, Vector2(0, -18), Color(0.95, 0.88, 0.7) if lit else Color(0.75, 0.7, 0.62))
	_fire(Vector2(0, -32), 0.75)
	draw_rect(Rect2(-11, -38, 22, 8), out)
	draw_rect(Rect2(-10, -37, 20, 6), Door.STONE)
	draw_rect(Rect2(-10, -37, 20, 1), Door.STONE_LIGHT)
	draw_rect(Rect2(-10, -33, 20, 1), Door.STONE_DARK)
	draw_rect(Rect2(-8, -32, 16, 2), Door.STONE_DARK.darkened(0.2))
	draw_rect(Rect2(-10, -37, 1, 4), Door.STONE_LIGHT)
	draw_rect(Rect2(9, -36, 1, 3), Door.STONE_DARK)


## La fogata de LPC Revised (prendida o los leños apagados), con su base en `base`; `s` la achica para el pedestal.
func _fire(base: Vector2, s: float) -> void:
	var r: Rect2 = _frames[int(_t * FPS) % _frames.size()] if lit else _off
	var size: Vector2 = (r.size * s).round()
	draw_texture_rect_region(_tex, Rect2((base - Vector2(size.x / 2.0, size.y - 4.0 * s)).round(), size), r)


## Un símbolo grabado de 7 px (0 círculo, 1 triángulo, 2 cuadrado, 3 rombo), centrado en c.
static func draw_symbol(ci: CanvasItem, id: int, c: Vector2, col: Color) -> void:
	c = c.floor()
	match id % SYMBOLS:
		0:
			for p: Vector2 in [Vector2(-1, -3), Vector2(0, -3), Vector2(1, -3), Vector2(-1, 3), Vector2(0, 3), Vector2(1, 3),
					Vector2(-3, -1), Vector2(-3, 0), Vector2(-3, 1), Vector2(3, -1), Vector2(3, 0), Vector2(3, 1),
					Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
				ci.draw_rect(Rect2(c + p, Vector2(1, 1)), col)
		1:
			for i: int in 7:
				ci.draw_rect(Rect2(c + Vector2(-3 + i, 3), Vector2(1, 1)), col)
			for i: int in 4:
				ci.draw_rect(Rect2(c + Vector2(-3 + i, 3 - i * 2), Vector2(1, 2)), col)
				ci.draw_rect(Rect2(c + Vector2(3 - i, 3 - i * 2), Vector2(1, 2)), col)
		2:
			ci.draw_rect(Rect2(c + Vector2(-3, -3), Vector2(7, 1)), col)
			ci.draw_rect(Rect2(c + Vector2(-3, 3), Vector2(7, 1)), col)
			ci.draw_rect(Rect2(c + Vector2(-3, -3), Vector2(1, 7)), col)
			ci.draw_rect(Rect2(c + Vector2(3, -3), Vector2(1, 7)), col)
		3:
			for i: int in 4:
				ci.draw_rect(Rect2(c + Vector2(-i, -3 + i), Vector2(1, 1)), col)
				ci.draw_rect(Rect2(c + Vector2(i, -3 + i), Vector2(1, 1)), col)
				ci.draw_rect(Rect2(c + Vector2(-i, 3 - i), Vector2(1, 1)), col)
				ci.draw_rect(Rect2(c + Vector2(i, 3 - i), Vector2(1, 1)), col)


static func _glow() -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 64
	g.height = 64
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	return g
