class_name DungeonBits
extends RefCounted
## Piezas chicas de la mazmorra dibujadas por código (arte propio): los íconos de la llave chica y la grande (HUD, cofres,
## mapa) y la palanca de los puzzles.

const OUT: Color = Color(0.13, 0.09, 0.08)
const KEY_SMALL: Array[String] = [
	".ooooo.",
	"ohhyyyo",
	"oyo.oyo",
	"oyo.oyo",
	"oyyyydo",
	".ooydo.",
	"..oydo.",
	"..oyyoo",
	"..oydyo",
	"..oyyoo",
	"..oydyo",
	"..oooo.",
]
const KEY_BIG: Array[String] = [
	"..ooooo..",
	".ohhyyyo.",
	"ohyoooydo",
	"oyorrroyo",
	"oyorwroyo",
	"oyyoooydo",
	".oyyyydo.",
	"..ooydoo.",
	"...oydo..",
	"...oyyooo",
	"...oydyyo",
	"...oyyooo",
	"...oydyyo",
	"...ooooo.",
]
const PALETTE: Dictionary = {
	"o": Color(0.13, 0.09, 0.08), "y": Color(0.98, 0.78, 0.32), "h": Color(1.0, 0.95, 0.7), "d": Color(0.7, 0.48, 0.16),
	"r": Color(0.9, 0.25, 0.25), "w": Color(1.0, 0.75, 0.75),
}

static var _cache: Dictionary = {}


## Ícono de la llave (chica o grande), con 1 px de borde oscuro.
static func key_texture(big: bool) -> Texture2D:
	var k: String = "big" if big else "small"
	if not _cache.has(k):
		_cache[k] = _from_pattern(KEY_BIG if big else KEY_SMALL)
	return _cache[k]


static func _from_pattern(rows: Array[String]) -> ImageTexture:
	var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in rows.size():
		for x: int in rows[y].length():
			var ch: String = rows[y][x]
			if PALETTE.has(ch):
				img.set_pixel(x, y, PALETTE[ch])
	return ImageTexture.create_from_image(img)


## La gema de una palanca o una reja: con luz propia (sin sombrear), para que el color se lea igual junto a una antorcha
## que en lo oscuro (R3.12a: la azul se veía blanca con la luz cálida).
static func gem_layer(parent: Node2D, painter: Callable) -> Node2D:
	var n := Node2D.new()
	n.name = "Gem"
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	n.material = mat
	n.draw.connect(func() -> void: painter.call(n))
	parent.add_child(n)
	return n


## Palanca de un puzzle (docs/diseno/mazmorra-zona1.md, §6): base de piedra, palo y una gema del color de su reja.
## Cambia de estado con un golpe de espada. Modos:
## - "fija": queda tirada para siempre (abre las rejas de su color);
## - "tiempo": abre por `seconds` (hay que correr) y vuelve sola; la base muestra lo que queda;
## - "alterna": cada golpe cambia cuál de sus dos colores (`alt`) está abierto; la gema muestra el abierto.
class Lever extends Node2D:
	signal pulled(lever: Lever)
	signal released(lever: Lever)

	var color_id: String = "azul"
	var mode: String = "fija"
	var seconds: float = 8.0
	var alt: Array = ["azul", "rojo"]
	var is_pulled: bool = false
	var room_id: String = ""
	var index: int = 0
	var time_left: float = 0.0
	var sfx: Callable
	var _p: float = 0.0
	var _last_hit: int = -100000
	var _gem: Node2D

	func _ready() -> void:
		add_to_group(&"golpeables")
		_p = 1.0 if is_pulled else 0.0
		_gem = DungeonBits.gem_layer(self, _draw_gem)
		var sh := GroundShadow.new()
		sh.size = Vector2(22, 7)
		sh.alpha = 0.4
		sh.moves = false
		add_child(sh)
		# R3.12a: la base de piedra choca (antes se le podía parar encima).
		var body := StaticBody2D.new()
		body.name = "Body"
		body.collision_layer = Room.WALL_LAYER
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(26, 11)
		shape.shape = r
		shape.position = Vector2(0, -5.5)
		body.add_child(shape)
		add_child(body)

	func hit_point_for(_from: Vector2) -> Vector2:
		return global_position + Vector2(0, -14)

	func sword_hit(_player: Node2D, _aim: Vector2, _fire: bool) -> void:
		if Time.get_ticks_msec() - _last_hit < 350:
			return
		_last_hit = Time.get_ticks_msec()
		pull()

	## Un golpe (o el disparador de los tests): tira, vuelve a tirar o alterna según el modo.
	func pull() -> void:
		match mode:
			"fija":
				if is_pulled:
					return
				_switch(true)
			"reinicio":
				if is_pulled:
					return
				_switch(true)
				get_tree().create_timer(0.6, false).timeout.connect(func() -> void: sync(false))
			"tiempo":
				time_left = seconds
				if not is_pulled:
					_switch(true)
				else:
					pulled.emit(self)
			_:
				_switch(not is_pulled)

	## Queda en ese estado sin avisar (otra palanca que alterna los mismos colores cambió).
	func sync(v: bool) -> void:
		is_pulled = v
		_p = 1.0 if v else 0.0
		queue_redraw()

	## El color que abre ahora (para "alterna", el de su estado).
	func open_color() -> String:
		if mode == "alterna":
			return str(alt[1] if is_pulled else alt[0])
		return color_id

	func _switch(v: bool) -> void:
		is_pulled = v
		if sfx.is_valid():
			sfx.call("lever", 1.0 if v else 0.85)
		var tw := create_tween()
		tw.tween_method(func(x: float) -> void:
			_p = x
			queue_redraw(), _p, 1.0 if v else 0.0, 0.2)
		if mode == "tiempo" and not v:
			released.emit(self)
		else:
			pulled.emit(self)

	func _physics_process(delta: float) -> void:
		if mode != "tiempo" or not is_pulled:
			return
		var before: float = time_left
		time_left -= delta
		if floori(before) != floori(time_left) and time_left > 0.0 and sfx.is_valid():
			sfx.call("click", 1.5 if time_left < 3.0 else 1.1)
		queue_redraw()
		if time_left <= 0.0:
			time_left = 0.0
			_switch(false)

	func _draw() -> void:
		# Base de piedra tallada (pulido M4.5; antes, un rectángulo liso): cuatro tonos, cara de arriba clara, borde
		# iluminado a la izquierda y sombra a la derecha, una rajadura, la esquina saltada y la ranura de hierro con
		# dos bulones.
		var st: Array[Color] = [Color(0.3, 0.26, 0.25), Color(0.46, 0.41, 0.38), Color(0.58, 0.52, 0.47), Color(0.72, 0.66, 0.58)]
		var stone: Color = st[1]
		draw_rect(Rect2(-13, -11, 26, 12), OUT)
		draw_rect(Rect2(-12, -10, 24, 10), st[1])
		draw_rect(Rect2(-12, -10, 24, 3), st[2])
		draw_rect(Rect2(-12, -10, 24, 1), st[3])
		draw_rect(Rect2(-12, -7, 1, 7), st[2])
		draw_rect(Rect2(11, -7, 1, 7), st[0])
		draw_rect(Rect2(-12, -1, 24, 1), st[0])
		draw_rect(Rect2(4, -6, 1, 3), st[0])
		draw_rect(Rect2(5, -4, 2, 1), st[0])
		draw_rect(Rect2(-9, -4, 2, 1), st[0])
		draw_rect(Rect2(11, -10, 1, 2), OUT)
		draw_rect(Rect2(-4, -9, 8, 4), OUT)
		draw_rect(Rect2(-3, -8, 6, 2), Color(0.32, 0.31, 0.37))
		draw_rect(Rect2(-7, -8, 1, 1), Color(0.78, 0.74, 0.7))
		draw_rect(Rect2(6, -8, 1, 1), Color(0.78, 0.74, 0.7))
		if mode == "tiempo":
			# Ocho marcas en la base: se apagan a medida que se acaba el tiempo.
			var on: int = ceili(time_left / seconds * 8.0) if is_pulled else 8
			for i: int in 8:
				var x: float = -10.0 + i * 2.6
				draw_rect(Rect2(floorf(x), -4, 1, 2), Color(1.0, 0.85, 0.4) if i < on and is_pulled else stone.darkened(0.35))
		if mode == "reinicio":
			# Flecha circular grabada en la base: vuelve a empezar la sala.
			draw_arc(Vector2(-6, -5), 3.0, 0.3, TAU - 0.6, 10, Color(1.0, 0.85, 0.4), 1.0)
			draw_rect(Rect2(-4, -9, 2, 2), Color(1.0, 0.85, 0.4))
		# Palo: de la izquierda a la derecha al tirarla.
		var tip := Vector2(lerpf(-10.0, 10.0, _p), -28.0)
		var base := Vector2(0, -7)
		draw_line(base, tip, OUT, 3.0)
		draw_line(base, tip, Color(0.5, 0.35, 0.2), 1.0)
		_gem.queue_redraw()

	func _draw_gem(n: Node2D) -> void:
		var tip := Vector2(lerpf(-10.0, 10.0, _p), -28.0)
		var gem: Color = Door.GEMS.get(open_color(), Door.GEMS["azul"])
		n.draw_rect(Rect2((tip - Vector2(4, 4)).floor(), Vector2(8, 8)), OUT)
		n.draw_rect(Rect2((tip - Vector2(3, 3)).floor(), Vector2(6, 6)), gem.darkened(0.12))
		n.draw_rect(Rect2((tip - Vector2(3, 3)).floor(), Vector2(5, 4)), gem)
		n.draw_rect(Rect2((tip - Vector2(2, 2)).floor(), Vector2(2, 1)), gem.lightened(0.5))
		if mode == "alterna":
			# La mitad de abajo de la gema, del otro color: se ve que alterna.
			var other: Color = Door.GEMS.get(str(alt[0] if is_pulled else alt[1]), Door.GEMS["rojo"])
			n.draw_rect(Rect2((tip + Vector2(-3, 1)).floor(), Vector2(6, 2)), other.darkened(0.15))


## Fuente del descanso (mazmorra-zona1.md, §9): cura toda la vida una vez por entrada al piso. Es la fuente de la plaza
## (LPC Revised, OGA-BY), con un brillo celeste mientras se puede usar. Se usa con el botón de acción ("Tocar").
class Fountain extends StaticBody2D:
	signal used(f: Fountain)
	## Distancia (px, desde los pies) a la que cura sola si te falta vida.
	const NEAR: float = 40.0

	var spent: bool = false
	var _tex: Texture2D
	var _region: Rect2
	var _pie: int = 0
	var _use: Interactable
	var _light: PointLight2D
	var _t: float = 0.0

	func _ready() -> void:
		collision_layer = Room.WALL_LAYER
		collision_mask = 0
		var shape := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(52, 22)
		shape.shape = r
		shape.position = Vector2(0, -11)
		add_child(shape)
		var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Room.TILES_PATH))
		var entry: Dictionary = atlas["fuente"]
		_tex = load(entry["png"])
		var p: Array = entry["piezas"]["fuente"]
		_region = Rect2(p[0], p[1], p[2], p[3])
		_pie = int(entry.get("pie", {}).get("fuente", 0))
		var sh := GroundShadow.new()
		sh.size = Vector2(60, 14)
		sh.alpha = 0.35
		sh.moves = false
		add_child(sh)
		_light = PointLight2D.new()
		_light.texture = FirePiece._glow()
		_light.color = Color(0.55, 0.85, 1.0)
		# Luz más chica y suave: con 2,2 la piedra blanca de la fuente se quemaba en blanco (pulido M4.5).
		_light.texture_scale = 1.5
		_light.position = Vector2(0, -36)
		_light.enabled = not spent
		add_child(_light)
		_use = Interactable.new()
		_use.verb = Interactable.Verb.TOUCH
		_use.reach = 46.0
		_use.position = Vector2(0, 14)
		_use.bubble_offset = Vector2(0, -70)
		_use.enabled = not spent
		_use.used.connect(func() -> void: used.emit(self))
		add_child(_use)

	func spend() -> void:
		spent = true
		_use.enabled = false
		_light.enabled = false
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if not spent:
			_light.energy = 0.42 + 0.08 * sin(_t * 2.5)
			queue_redraw()
			# R2.3: cura también al acercarse con la vida incompleta (en R1 nadie la tocaba y se iba con 66/100).
			var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
			if p and p.global_position.distance_to(global_position + Vector2(0, 14)) < NEAR and p.has_method("get_health"):
				var h: Health = p.call("get_health")
				if not h.is_full() and not h.is_dead():
					used.emit(self)

	func _draw() -> void:
		var pos := Vector2(-_region.size.x / 2.0, -_region.size.y + _pie)
		# La piedra de la plaza es casi blanca: en la mazmorra se tiñe tibia y un poco más oscura.
		draw_texture_rect_region(_tex, Rect2(pos, _region.size), _region, Color(0.8, 0.76, 0.7) if not spent else Color(0.66, 0.64, 0.64))
		if not spent:
			# Brillos que suben del agua.
			for i: int in 5:
				var y: float = fmod(_t * 12.0 + i * 9.0, 36.0)
				var x: float = sin(_t * 1.7 + i * 1.9) * 12.0
				draw_rect(Rect2(Vector2(x, -40.0 - y).floor(), Vector2(1, 1)), Color(0.8, 0.95, 1.0, 1.0 - y / 36.0))
