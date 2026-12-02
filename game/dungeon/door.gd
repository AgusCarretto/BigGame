class_name Door
extends Node2D
## Una puerta entre dos salas de la mazmorra (docs/diseno/mazmorra-zona1.md, §3), dibujada por código en el hueco que
## FloorPlan talla en las dos salas. El origen es la esquina de arriba a la izquierda del hueco:
## - puertas de arriba y abajo (eje "N"): 64 × 128 px; la franja de arriba (32 px) es la pared de abajo de la sala de
##   arriba y el resto (96 px) son las tres filas de cara de pared de la sala de abajo, donde se ve el frente de la puerta;
## - puertas de los costados (eje "W"): 64 × 64 px; cada sala ve su mitad, con el frente de la puerta girado hacia ella.
## Tipos: abierta (arco), reja_combate (baja al entrar y sube al limpiar), reja_puzzle (con la gema de su palanca),
## cerrojo (madera y candado chico), grande (doble, candado grande y emblema), un_lado (reja con la manija de un solo
## lado), agrietada (pared con grietas; queda el escombro), muro_falso (igual a la pared) y bloqueada (pozo, oscuridad
## o agua honda, según el ítem que la abre).
## Cerrada, choca (capa de paredes). Los cerrojos, la grande y la de un lado se usan con el botón de acción: avisa
## `use_requested` y DungeonFloor decide si se abre (llaves).

signal use_requested(door: Door)
signal opened(door: Door)

const OUT: Color = Color(0.13, 0.09, 0.08)
## Colores pensados para la luz ámbar de la mazmorra (el ambiente multiplica y aclara: piedra gris, madera apagada).
const STONE: Color = Color(0.44, 0.42, 0.45)
const STONE_LIGHT: Color = Color(0.58, 0.56, 0.6)
const STONE_DARK: Color = Color(0.27, 0.25, 0.28)
const IRON: Color = Color(0.28, 0.28, 0.32)
const IRON_LIGHT: Color = Color(0.5, 0.5, 0.56)
const WOOD: Color = Color(0.36, 0.25, 0.18)
const WOOD_DARK: Color = Color(0.24, 0.16, 0.11)
const WOOD_LIGHT: Color = Color(0.46, 0.33, 0.23)
const GOLD: Color = Color(0.82, 0.68, 0.36)
const GOLD_DARK: Color = Color(0.56, 0.42, 0.2)
const GEMS: Dictionary = {"azul": Color(0.35, 0.65, 1.0), "rojo": Color(1.0, 0.35, 0.3), "verde": Color(0.4, 0.9, 0.45), "amarillo": Color(1.0, 0.88, 0.3)}
const ANIM: float = 0.45

var info: Dictionary = {}
var tipo: String = "abierta"
var eje: String = "N"
var is_open: bool = false
## Para las paredes (muro falso y agrietada): las caras de pared de la receta y el color de los topes.
var wall_faces: Array = [] # [[Texture2D, Rect2] fila de arriba, del medio, de abajo]
var wall_top: Color = Color(0.11, 0.08, 0.06)
var wall_edge: Color = Color(0.42, 0.32, 0.26)
var _p: float = 0.0 # 0 cerrada, 1 abierta
var _size: Vector2
var _body: StaticBody2D
var _shape: CollisionShape2D
var _uses: Array[Interactable] = []
var _tween: Tween


func setup(d: Dictionary, open_now: bool) -> void:
	info = d
	tipo = d["tipo"]
	eje = d["eje"]
	name = "Door_" + str(d["id"]).replace(",", "_")
	position = FloorPlan.gap_px(d).position
	_size = FloorPlan.gap_px(d).size
	is_open = open_now or tipo == "abierta"
	_p = 1.0 if is_open else 0.0


func _ready() -> void:
	z_index = -14
	_body = StaticBody2D.new()
	_body.collision_layer = Room.WALL_LAYER
	_body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _size
	_shape.shape = rect
	_shape.position = _size / 2.0
	_body.add_child(_shape)
	add_child(_body)
	_shape.disabled = is_open
	if tipo in ["cerrojo", "grande", "un_lado"]:
		var sides: Array[String] = [info["a"], info["b"]]
		if tipo == "un_lado":
			sides = [str(info["cfg"].get("abre_desde", info["a"]))]
		for rid: String in sides:
			var it := Interactable.new()
			it.verb = Interactable.Verb.OPEN
			it.reach = 34.0
			it.position = _use_point(rid)
			it.bubble_offset = Vector2(0, -36)
			it.enabled = not is_open
			it.used.connect(func() -> void: use_requested.emit(self))
			add_child(it)
			_uses.append(it)


## Dónde se para el jugador para usarla desde esa sala (fuera del hueco, en el piso de la sala).
func _use_point(room_id: String) -> Vector2:
	var from_a: bool = room_id == info["a"]
	if eje == "N":
		return Vector2(_size.x / 2.0, -10.0 if from_a else _size.y + 14.0)
	return Vector2(-14.0 if from_a else _size.x + 14.0, _size.y / 2.0 + 14.0)


## Los puntos de uso (para los tests y la interacción).
func uses() -> Array[Interactable]:
	return _uses


func blocks() -> bool:
	return not is_open


func gem_color() -> Color:
	return GEMS.get(str(info.get("cfg", {}).get("gema", "azul")), GEMS["azul"])


func open(animate: bool = true) -> void:
	if is_open:
		return
	is_open = true
	for it: Interactable in _uses:
		it.enabled = false
	_shape.set_deferred("disabled", true)
	_animate(1.0, animate)
	opened.emit(self)


## Solo las rejas de combate se vuelven a cerrar (al entrar a la sala la primera vez).
func close(animate: bool = true) -> void:
	if not is_open:
		return
	is_open = false
	_shape.set_deferred("disabled", false)
	_animate(0.0, animate)


func _animate(to: float, animate: bool) -> void:
	if _tween:
		_tween.kill()
	if not animate or not is_inside_tree():
		_p = to
		queue_redraw()
		return
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void:
		_p = v
		queue_redraw(), _p, to, ANIM).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT if to > 0.5 else Tween.EASE_IN)


# --- Dibujo ---

func _draw() -> void:
	match tipo:
		"muro_falso", "agrietada":
			_draw_wall()
			return
		"bloqueada":
			_draw_blocked()
	_draw_frame()
	if tipo in ["abierta", "bloqueada"]:
		return
	if eje == "N":
		_draw_top_band()
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 1), Vector2(0, 32)))
		_face(64.0, 96.0, tipo != "un_lado" or info["cfg"].get("abre_desde", "") == info["b"])
	else:
		# Cada mitad ve el frente girado hacia su sala (u a lo largo de la pared, v de adentro de la pared hacia la sala).
		draw_set_transform_matrix(Transform2D(Vector2(0, 1), Vector2(-1, 0), Vector2(32, 0)))
		_face(64.0, 32.0, tipo != "un_lado" or info["cfg"].get("abre_desde", "") == info["a"])
		draw_set_transform_matrix(Transform2D(Vector2(0, 1), Vector2(1, 0), Vector2(32, 0)))
		_face(64.0, 32.0, tipo != "un_lado" or info["cfg"].get("abre_desde", "") == info["b"])
	draw_set_transform_matrix(Transform2D.IDENTITY)


## El marco de piedra: jambas a los costados del hueco (en la cara de pared o en los topes).
func _draw_frame() -> void:
	if eje == "N":
		for x: float in [-7.0, 64.0]:
			_block(Rect2(x, 26, 7, 102))
			draw_rect(Rect2(x + 1, 27, 5, 1), STONE_LIGHT)
			for y: float in [58.0, 92.0]:
				draw_rect(Rect2(x + 1, y, 5, 1), STONE_DARK)
		return
	for y: float in [-7.0, 64.0]:
		_block(Rect2(-4, y, 72, 7))
		for x: float in [12.0, 31.0, 50.0]:
			draw_rect(Rect2(x, y + 1, 1, 5), STONE_DARK)


func _block(r: Rect2) -> void:
	draw_rect(r, OUT)
	draw_rect(r.grow(-1), STONE)


## Vista desde la sala de arriba (la franja de su pared de abajo): el canto de la puerta.
func _draw_top_band() -> void:
	var y: float = 12.0
	match tipo:
		"cerrojo", "grande":
			var c: Color = WOOD if tipo == "cerrojo" else WOOD_DARK
			var w: float = 64.0 * (1.0 - _p)
			if w > 1.0:
				draw_rect(Rect2((64.0 - w) / 2.0, y, w, 12), OUT)
				draw_rect(Rect2((64.0 - w) / 2.0 + 1, y + 1, w - 2, 10), c)
				if _p < 0.05:
					_lock(Vector2(32, y + 6), tipo == "grande")
		_:
			draw_rect(Rect2(0, y + 2, 64, 6), OUT)
			draw_rect(Rect2(1, y + 3, 62, 4), IRON)
			if _p < 0.95:
				for x: int in range(4, 64, 8):
					draw_rect(Rect2(x, y + 3, 2, 4), IRON_LIGHT)
			if tipo == "un_lado" and info["cfg"].get("abre_desde", "") == info["a"]:
				draw_arc(Vector2(32, y + 12), 3.0, 0.0, TAU, 10, GOLD_DARK, 1.0)


## El frente de la puerta en coordenadas de frente: u a lo largo (0..w), v desde adentro de la pared (0) hasta el
## piso de la sala (h). `handle`: si de este lado se ve la manija (reja de un lado).
func _face(w: float, h: float, handle: bool) -> void:
	match tipo:
		"reja_combate", "reja_puzzle", "un_lado":
			# Barrotes que suben al abrirse.
			var bottom: float = lerpf(h, 4.0, _p)
			if bottom <= 4.5:
				return
			draw_rect(Rect2(0, 0, w, bottom), Color(0, 0, 0, 0.25))
			for ui: int in range(3, int(w) - 2, 8):
				var u: float = ui
				draw_rect(Rect2(u, 0, 4, bottom), OUT)
				draw_rect(Rect2(u + 1, 0, 2, bottom - 1), IRON)
				draw_rect(Rect2(u + 1, 0, 1, bottom - 1), IRON_LIGHT)
				# Punta abajo.
				draw_rect(Rect2(u + 1, bottom - 1, 2, 2), IRON_LIGHT)
			for frac: float in [0.3, 0.72]:
				var v: float = bottom - h * (1.0 - frac)
				if v > 0.0:
					draw_rect(Rect2(0, v, w, 4), OUT)
					draw_rect(Rect2(1, v + 1, w - 2, 2), IRON)
			if tipo == "reja_puzzle":
				var cv: float = bottom - h * 0.5
				if cv > 0.0:
					_gem(Vector2(w / 2.0, cv), gem_color())
			if tipo == "un_lado" and handle:
				var hv: float = bottom - h * 0.45
				if hv > 0.0:
					draw_rect(Rect2(w - 12, hv - 2, 6, 6), OUT)
					draw_rect(Rect2(w - 11, hv - 1, 4, 4), GOLD)
					draw_rect(Rect2(w - 10, hv, 2, 2), OUT)
		"cerrojo":
			var bottom: float = lerpf(h, 0.0, _p)
			if bottom < 1.0:
				return
			draw_rect(Rect2(0, 0, w, bottom), OUT)
			draw_rect(Rect2(1, 0, w - 2, bottom - 1), WOOD)
			for ui: int in range(12, int(w), 13):
				var u: float = ui
				draw_rect(Rect2(u, 0, 1, bottom - 1), WOOD_DARK)
				draw_rect(Rect2(u + 1, 0, 1, bottom - 1), WOOD_LIGHT)
			for frac: float in [0.25, 0.8]:
				var v: float = bottom - h * (1.0 - frac)
				if v > 0.0:
					draw_rect(Rect2(1, v, w - 2, 3), IRON)
					draw_rect(Rect2(1, v, w - 2, 1), IRON_LIGHT)
			if _p < 0.05:
				_lock(Vector2(w / 2.0, h * 0.55), false)
		"grande":
			# Dos hojas que se corren a los costados.
			var half: float = w / 2.0 * (1.0 - _p)
			if half < 1.0:
				return
			for left: bool in [true, false]:
				var x0: float = 0.0 if left else w - half
				draw_rect(Rect2(x0, 0, half, h), OUT)
				draw_rect(Rect2(x0 + 1, 0, half - 2, h - 1), WOOD_DARK)
				draw_rect(Rect2(x0 + 3, 2, half - 6, h - 5), WOOD)
				draw_rect(Rect2(x0 + 1, 0, half - 2, 2), GOLD_DARK)
				for frac: float in [0.2, 0.8]:
					draw_rect(Rect2(x0 + 1, h * frac, half - 2, 2), GOLD_DARK)
			if _p < 0.05:
				# Emblema de la zona (un sol de diez rayos) y el candado grande.
				var c := Vector2(w / 2.0, h * 0.32)
				if h > 40.0:
					draw_circle(c, 7.0, OUT)
					draw_circle(c, 6.0, GOLD_DARK)
					draw_circle(c, 4.0, GOLD)
					for i: int in 10:
						var dir := Vector2.from_angle(TAU * i / 10.0)
						draw_rect(Rect2((c + dir * 8.0).floor(), Vector2(1, 1)), GOLD)
				_lock(Vector2(w / 2.0, h * (0.62 if h > 40.0 else 0.5)), true)


func _lock(c: Vector2, big: bool) -> void:
	var s: Vector2 = Vector2(12, 10) if big else Vector2(8, 7)
	var r := Rect2((c - s / 2.0).floor(), s)
	# Arco del candado.
	draw_rect(Rect2(r.position + Vector2(2, -4), Vector2(s.x - 4, 5)), OUT)
	draw_rect(Rect2(r.position + Vector2(3, -3), Vector2(1, 4)), IRON_LIGHT)
	draw_rect(Rect2(r.position + Vector2(s.x - 4, -3), Vector2(1, 4)), IRON_LIGHT)
	draw_rect(r, OUT)
	draw_rect(r.grow(-1), GOLD if big else IRON_LIGHT)
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(s.x - 2, 1)), Color(1, 1, 0.9) if big else Color(0.85, 0.85, 0.85))
	draw_rect(Rect2(r.get_center().floor() - Vector2(0, 1), Vector2(1, 3)), OUT)


func _gem(c: Vector2, color: Color) -> void:
	var p := c.floor()
	draw_rect(Rect2(p - Vector2(7, 6), Vector2(14, 12)), OUT)
	draw_rect(Rect2(p - Vector2(6, 5), Vector2(12, 10)), IRON)
	draw_rect(Rect2(p - Vector2(2, 3), Vector2(4, 6)), color.darkened(0.25))
	draw_rect(Rect2(p - Vector2(3, 2), Vector2(6, 4)), color.darkened(0.25))
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(2, 2)), color.lightened(0.5))
	draw_rect(Rect2(p - Vector2(1, 3), Vector2(2, 1)), color)
	draw_rect(Rect2(p + Vector2(0, 1), Vector2(2, 1)), color)


## Muro falso y pared agrietada: se dibujan como la pared (caras de la receta y tope); la agrietada, con grietas.
## Abiertas: nada (el muro falso) o escombro a los costados (la agrietada).
func _draw_wall() -> void:
	if is_open and _p >= 1.0:
		if tipo == "agrietada":
			_rubble()
		return
	var a: float = 1.0 - _p
	if eje == "N":
		draw_rect(Rect2(0, 0, 64, 32), Color(wall_top, a))
		draw_rect(Rect2(0, 0, 64, 2), Color(wall_edge, a))
		for row: int in 3:
			for col: int in 2:
				var r := Rect2(col * 32, 32 + row * 32, 32, 32)
				if wall_faces.size() == 3:
					draw_texture_rect_region(wall_faces[row][0], r, wall_faces[row][1], Color(1, 1, 1, a))
				else:
					draw_rect(r, Color(STONE_DARK, a))
		if tipo == "agrietada":
			_cracks(Vector2(32, 84), a)
	else:
		draw_rect(Rect2(0, 0, 64, 64), Color(wall_top, a))
		draw_rect(Rect2(0, 0, 2, 64), Color(wall_edge, a))
		draw_rect(Rect2(62, 0, 2, 64), Color(wall_edge, a))
		if tipo == "agrietada":
			_cracks(Vector2(32, 32), a)


func _cracks(c: Vector2, a: float) -> void:
	var dark := Color(0.06, 0.04, 0.03, a)
	var light := Color(0.75, 0.66, 0.55, a * 0.8)
	var paths: Array = [
		[Vector2(0, 0), Vector2(-3, -5), Vector2(-2, -10), Vector2(-6, -15), Vector2(-5, -20)],
		[Vector2(0, 0), Vector2(4, -3), Vector2(7, -2), Vector2(11, -6), Vector2(15, -5)],
		[Vector2(0, 0), Vector2(-2, 4), Vector2(1, 9), Vector2(-1, 14), Vector2(2, 19)],
		[Vector2(0, 0), Vector2(-5, 2), Vector2(-9, 1), Vector2(-13, 5)],
	]
	for path: Array in paths:
		for i: int in path.size() - 1:
			var p0: Vector2 = c + path[i]
			var p1: Vector2 = c + path[i + 1]
			draw_line(p0 + Vector2(1, 1), p1 + Vector2(1, 1), light, 1.0)
			draw_line(p0, p1, dark, 1.0)
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), dark)


func _rubble() -> void:
	var spots: Array = [Vector2(6, 116), Vector2(52, 120), Vector2(14, 122)] if eje == "N" else [Vector2(4, 6), Vector2(58, 56), Vector2(54, 8)]
	for i: int in spots.size():
		var p: Vector2 = spots[i]
		draw_rect(Rect2(p - Vector2(4, 3), Vector2(8, 6)), OUT)
		draw_rect(Rect2(p - Vector2(3, 2), Vector2(6, 4)), STONE)
		draw_rect(Rect2(p - Vector2(3, 2), Vector2(4, 1)), STONE_LIGHT)
		draw_rect(Rect2(p + Vector2(4, 0), Vector2(3, 3)), STONE_DARK)


## Bloqueada por un ítem futuro: pozo (gancho), oscuridad (farol) o agua honda (aletas). Abierta, no se dibuja.
func _draw_blocked() -> void:
	if _p >= 1.0:
		return
	var a: float = 1.0 - _p
	var r := Rect2(Vector2.ZERO, _size)
	if eje == "N":
		r = Rect2(4, 36, 56, 88)
	else:
		r = Rect2(-8, 4, 80, 56)
	match str(info.get("cfg", {}).get("item", "gancho")):
		"farol":
			for i: int in 5:
				draw_rect(r.grow(-i * 3), Color(0, 0, 0, a * (0.35 + i * 0.16)))
		"aletas":
			draw_rect(r, Color(0.05, 0.12, 0.2, a))
			draw_rect(r.grow(-2), Color(0.12, 0.3, 0.5, a))
			for i: int in 6:
				var y: float = r.position.y + 6 + i * (r.size.y - 12) / 5.0
				var x: float = r.position.x + 6 + float((i * 13) % 20)
				draw_rect(Rect2(x, y, 10, 1), Color(0.6, 0.85, 1.0, a * 0.7))
		_:
			# Pozo: borde de piedra y un fondo que se pierde.
			draw_rect(r, Color(OUT, a))
			draw_rect(r.grow(-1), Color(STONE_DARK, a))
			draw_rect(r.grow(-4), Color(0.08, 0.05, 0.04, a))
			draw_rect(r.grow(-8), Color(0.02, 0.01, 0.01, a))
			draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 2)), Color(STONE_LIGHT, a))
