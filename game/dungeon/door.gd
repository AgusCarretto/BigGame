class_name Door
extends Node2D
## Una puerta entre dos salas de la mazmorra (docs/diseno/mazmorra-zona1.md, §3), dibujada por código en el hueco que
## FloorPlan talla en las dos salas. El origen es la esquina de arriba a la izquierda del hueco:
## - puertas de arriba y abajo (eje "N"): 64 × 128 px; la franja de arriba (32 px) es la pared de abajo de la sala de
##   arriba y el resto (96 px) son las tres filas de cara de pared de la sala de abajo;
## - puertas de los costados (eje "W"): 64 × 64 px; la columna de la izquierda es la pared de una sala y la de la
##   derecha, la de la otra.
## Cada sala ve su puerta entera en su propia pared (marco, hoja, candado y gema); las dos comparten el estado.
## Tipos: abierta (arco), reja_combate (baja al entrar y sube al limpiar), reja_puzzle (con la gema de su palanca),
## cerrojo (madera y candado chico), grande (doble, candado grande y emblema), un_lado (reja con la manija de un solo
## lado), agrietada (pared con grietas; queda el escombro), muro_falso (igual a la pared) y bloqueada (pozo, oscuridad
## o agua honda, según el ítem que la abre).
## Cerrada, choca (capa de paredes). Los cerrojos, la grande y la de un lado se usan con el botón de acción: avisa
## `use_requested` y DungeonFloor decide si se abre (llaves).

signal use_requested(door: Door)
signal opened(door: Door)
## Un golpe de espada al muro falso o a la pared agrietada (DungeonFloor cuenta los golpes).
signal struck(door: Door)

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
## R3.8b: cómo se ve un muro falso o una pared agrietada cerrados ("pared" en la puerta del JSON del piso): "clara" (la
## primera obligatoria, que enseña), "visible" (las otras obligatorias) o "secreta" (solo un detalle fuera de lugar). La
## pared en sí la dibuja cada sala con su ladrillo, su tinte y su luz (Room.sealed).
var look: String = "secreta"
var _p: float = 0.0 # 0 cerrada, 1 abierta
var _size: Vector2
var _body: StaticBody2D
var _shape: CollisionShape2D
var _uses: Array[Interactable] = []
## R2.2: la llave que pide (chica o grande), flotando sobre el candado mientras está cerrada.
var key_sign: Sprite2D
var _tween: Tween
## Golpes recibidos (muro falso).
var hits: int = 0
var _last_from: Vector2
var _last_hit: int = -100000
var _wobble: float = 0.0
## R3.12a: lo que va sobre los topes de pared (Room.ON_TOPS_Z): el marco de la pared de abajo, el umbral de las puertas de
## los costados y las grietas que caen en un tope. El resto queda detrás del personaje que cruza.
var _front: Node2D


func setup(d: Dictionary, open_now: bool) -> void:
	info = d
	tipo = d["tipo"]
	eje = d["eje"]
	name = "Door_" + str(d["id"]).replace(",", "_")
	position = FloorPlan.gap_px(d).position
	_size = FloorPlan.gap_px(d).size
	is_open = open_now or tipo == "abierta"
	_p = 1.0 if is_open else 0.0
	if tipo in ["muro_falso", "agrietada"]:
		look = str((d.get("cfg", {}) as Dictionary).get("pared", "secreta"))


func _ready() -> void:
	z_index = -14
	_front = Node2D.new()
	_front.name = "Front"
	_front.z_as_relative = false
	_front.z_index = Room.ON_TOPS_Z
	_front.draw.connect(_draw_front)
	add_child(_front)
	_body = StaticBody2D.new()
	_body.collision_layer = Room.WALL_LAYER | Interaction.SIGHT_LAYER
	_body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _size
	_shape.shape = rect
	_shape.position = _size / 2.0
	_body.add_child(_shape)
	add_child(_body)
	_shape.disabled = is_open
	if tipo in ["muro_falso", "agrietada"] and not is_open:
		add_to_group(&"golpeables")
		if look == "secreta":
			_add_details()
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
	if tipo in ["cerrojo", "grande"] and not is_open:
		key_sign = Sprite2D.new()
		key_sign.name = "KeySign"
		key_sign.texture = DungeonBits.key_texture(tipo == "grande")
		key_sign.position = (_size / 2.0 + Vector2(0, -6)).round()
		key_sign.z_index = 30
		key_sign.z_as_relative = false
		add_child(key_sign)
		var bob := key_sign.create_tween().set_loops()
		bob.tween_property(key_sign, "position:y", key_sign.position.y - 2.0, 0.6).set_trans(Tween.TRANS_SINE)
		bob.tween_property(key_sign, "position:y", key_sign.position.y, 0.6).set_trans(Tween.TRANS_SINE)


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


## Dónde recibe el golpe, del lado de la sala desde donde se pega: el pie de la cara de pared de esa sala.
func _faces() -> Array[Vector2]:
	if eje == "N":
		return [Vector2(32, 124), Vector2(32, 4)]
	return [Vector2(4, 40), Vector2(60, 40)]


func hit_point_for(from: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	for f: Vector2 in _faces():
		var g: Vector2 = global_position + f
		if best == Vector2.INF or g.distance_to(from) < best.distance_to(from):
			best = g
	return best


func sword_hit(player: Node2D, _aim: Vector2, _fire: bool) -> void:
	if is_open or Time.get_ticks_msec() - _last_hit < 300:
		return
	_last_hit = Time.get_ticks_msec()
	_last_from = player.global_position
	struck.emit(self)


## La cara de pared que recibió el último golpe (en el mundo), para el polvo.
func struck_face() -> Rect2:
	var near: Vector2 = hit_point_for(_last_from) - global_position
	var r: Rect2
	if eje == "N":
		r = Rect2(0, 32, 64, 96) if near.y > 64.0 else Rect2(0, 0, 64, 32)
	else:
		r = Rect2(0, 0, 32, 64) if near.x < 32.0 else Rect2(32, 0, 32, 64)
	return Rect2(global_position + r.position, r.size)


## Tiembla un poco (golpe a un muro falso).
func wobble() -> void:
	_wobble = 0.2
	var tw := create_tween()
	tw.tween_property(self, "_wobble", 0.0, 0.2)
	tw.parallel().tween_method(func(_v: float) -> void: _redraw(), 0.0, 1.0, 0.2)


func open(animate: bool = true) -> void:
	if is_open:
		return
	is_open = true
	remove_from_group(&"golpeables")
	for c: Node in get_children():
		if c is WallDetail:
			(c as WallDetail).visible = false
	for it: Interactable in _uses:
		it.enabled = false
	if key_sign:
		key_sign.queue_free()
		key_sign = null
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
		_redraw()
		return
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void:
		_p = v
		_redraw(), _p, to, ANIM).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT if to > 0.5 else Tween.EASE_IN)


# --- Dibujo ---

func _redraw() -> void:
	queue_redraw()
	if _front:
		_front.queue_redraw()


## Cada sala dibuja su puerta entera en su propia pared (nada cruza al lado de la otra sala, que la cámara no muestra):
## al cruzar, se sale por una y se entra por la otra. Las dos muestran el mismo estado (abierta o cerrada).
func _draw() -> void:
	match tipo:
		"muro_falso", "agrietada":
			_draw_wall()
			return
		"bloqueada":
			_draw_blocked()
	if eje == "N":
		# Sala de abajo: el frente en sus tres filas de cara de pared.
		_jambs(32.0, 128.0)
		if tipo in ["abierta", "bloqueada"]:
			return
		draw_set_transform_matrix(Transform2D(0.0, Vector2(0, 32)))
		_face(64.0, 96.0, _handle(info["b"]))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		_face(64.0, 32.0, _handle(info["a"]))
		return
	for left: bool in [true, false]:
		_side(left)


func _handle(room_id: String) -> bool:
	return tipo != "un_lado" or info["cfg"].get("abre_desde", "") == room_id


## Lo que va sobre los topes (nodo Front).
func _draw_front() -> void:
	if tipo in ["muro_falso", "agrietada"]:
		_draw_wall(_front)
		return
	if eje == "N":
		# Sala de arriba: la puerta en su fila de pared de abajo; el marco queda delante del que cruza.
		_jambs(-6.0, 32.0, _front)
		return
	for left: bool in [true, false]:
		_sill(left, 64.0, 7.0, _front)


## Jambas de piedra a los costados del hueco de una puerta de arriba o abajo, de y0 a y1.
func _jambs(y0: float, y1: float, on: CanvasItem = self) -> void:
	for x: float in [-7.0, 64.0]:
		_block(Rect2(x, y0, 7, y1 - y0), on)
		on.draw_rect(Rect2(x + 1, y0 + 1, 5, 1), STONE_LIGHT)
		var y: float = y0 + 31.0
		while y < y1 - 4.0:
			on.draw_rect(Rect2(x + 1, y, 5, 1), STONE_DARK)
			y += 32.0


func _block(r: Rect2, on: CanvasItem = self) -> void:
	on.draw_rect(r, OUT)
	on.draw_rect(r.grow(-1), STONE)


## Dintel (y -9) o umbral (y 64) de una puerta de un costado: un bloque de piedra que asoma 5 px al piso de la sala.
func _sill(left: bool, y: float, h: float, on: CanvasItem = self) -> void:
	var room_x: float = -5.0 if left else 32.0
	_block(Rect2(room_x, y, 37, h), on)
	on.draw_rect(Rect2(room_x + 1, y + 1, 35, 1), STONE_LIGHT)
	for x: float in [room_x + 12.0, room_x + 25.0]:
		on.draw_rect(Rect2(x, y + 2, 1, h - 3), STONE_DARK)


## Puerta de un costado vista desde una sala: dintel y umbral de piedra que asoman un poco al piso, la sombra del
## hueco y la hoja de pie en el medio de la pared, con el candado o la gema derechos. `left`: la sala de la izquierda
## (su pared es la columna 0..32 del hueco); si no, la de la derecha (32..64).
func _side(left: bool) -> void:
	var x0: float = 0.0 if left else 32.0
	# Hondura del hueco: sombra contra el lado de la otra sala.
	draw_rect(Rect2(28.0 if left else 32.0, 0, 4, 64), Color(0, 0, 0, 0.35))
	_sill(left, -9.0, 9.0) # el umbral de abajo va en el Front
	if tipo in ["abierta", "bloqueada"]:
		return
	draw_set_transform_matrix(Transform2D(0.0, Vector2(x0 + 6.0, 0)))
	_face(20.0, 64.0, _handle(info["a"] if left else info["b"]))
	draw_set_transform_matrix(Transform2D.IDENTITY)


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
			for ui: int in range(3 if w > 30.0 else 2, int(w) - 2, 8 if w > 30.0 else 6):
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
## Abiertas: nada (el muro falso) o escombro a los costados (la agrietada). `on`: el nodo donde dibuja: las grietas que
## caen en un tope (los costados y la pared de abajo de la sala de arriba) van en el Front; el resto, en la puerta.
func _draw_wall(on: CanvasItem = self) -> void:
	var front: bool = on != self
	if is_open:
		if tipo == "agrietada" and _p >= 1.0 and not front:
			_rubble()
		return
	if _wobble > 0.0:
		on.draw_set_transform(Vector2(roundf(sin(_wobble * 140.0)), 0))
	match look:
		"clara":
			# La primera obligatoria enseña: grietas grandes y cascote al pie, de los dos lados.
			if eje == "N" and front:
				_cracks(Vector2(30, 16), 1.0, 0.6, on)
			elif eje == "N":
				_cracks(Vector2(32, 84), 1.0, 1.3)
				_pebbles([Vector2(10, 131), Vector2(50, 133), Vector2(29, 135), Vector2(40, 130)])
			elif front:
				_cracks(Vector2(16, 30), 1.0, 1.25, on)
				_cracks(Vector2(48, 34), 1.0, 1.25, on)
			else:
				_pebbles([Vector2(-7, 54), Vector2(-11, 40), Vector2(71, 56), Vector2(75, 42)])
		"visible":
			# Las demás obligatorias: una grieta discreta pero legible, sin cascote.
			if eje == "N" and not front:
				_cracks(Vector2(32, 90), 1.0, 0.6)
			elif eje != "N" and front:
				_cracks(Vector2(16, 34), 1.0, 0.5, on)
				_cracks(Vector2(48, 30), 1.0, 0.5, on)
	if tipo == "muro_falso" and hits > 0:
		# Cada golpe agranda una rajadura en la cara de quien pega.
		var s: float = 0.35 * hits
		if eje == "N" and front:
			_cracks(Vector2(34, 16), 1.0, s * 0.6, on)
		elif eje == "N":
			_cracks(Vector2(30, 92), 1.0, s)
		elif front:
			_cracks(Vector2(16, 34), 1.0, s * 0.6, on)
			_cracks(Vector2(48, 30), 1.0, s * 0.6, on)
	on.draw_set_transform(Vector2.ZERO)


## R3.8b: una pared secreta solo tiene un detalle fuera de lugar en cada lado que se ve (WallDetail), el mismo tipo en los
## dos: "detalle" en la puerta del JSON ("ladrillo", "grieta", "musgo" o "tono") o uno por la semilla de la puerta.
func _add_details() -> void:
	var h: int = absi(hash(str(info["id"])))
	var kind: WallDetail.Kind = WallDetail.kind_named(str(info.get("cfg", {}).get("detalle", "")), h)
	var spots: Array = [[Rect2(0, 32, 64, 96), true], [Rect2(0, 0, 64, 32), false]] if eje == "N" \
		else [[Rect2(0, 0, 32, 64), false], [Rect2(32, 0, 32, 64), false]]
	for i: int in spots.size():
		var wd := WallDetail.new().setup(kind, spots[i][0], spots[i][1], h + i * 7919)
		wd.name = "Detail%d" % i
		if not spots[i][1]:
			wd.z_as_relative = false
			wd.z_index = Room.ON_TOPS_Z
		add_child(wd)


func _cracks(c: Vector2, a: float, s: float = 1.0, on: CanvasItem = self) -> void:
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
			var p0: Vector2 = (c + (path[i] as Vector2) * s).floor()
			var p1: Vector2 = (c + (path[i + 1] as Vector2) * s).floor()
			on.draw_line(p0 + Vector2(1, 1), p1 + Vector2(1, 1), light, 1.0)
			on.draw_line(p0, p1, dark, 1.0)
	on.draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), dark)


## Cascote chico al pie de la pared "clara".
func _pebbles(spots: Array) -> void:
	for p: Vector2 in spots:
		draw_rect(Rect2(p - Vector2(3, 2), Vector2(6, 4)), OUT)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 3)), STONE_DARK)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(2, 1)), STONE)


func _rubble() -> void:
	var spots: Array = [Vector2(6, 116), Vector2(52, 120), Vector2(14, 122), Vector2(8, 6), Vector2(56, 24)] if eje == "N" \
		else [Vector2(6, 6), Vector2(24, 58), Vector2(40, 8), Vector2(58, 56)]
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
	# Uno por sala: cada una ve el suyo entero.
	if eje == "N":
		_blocked_in(Rect2(4, 36, 56, 88))
		_blocked_in(Rect2(4, 2, 56, 28))
	else:
		_blocked_in(Rect2(-6, 4, 36, 56))
		_blocked_in(Rect2(34, 4, 36, 56))


func _blocked_in(r: Rect2) -> void:
	var a: float = 1.0 - _p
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
