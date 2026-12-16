class_name SpeechBubble
extends Node2D
## Globo con una frase sobre la cabeza de un NPC (en el mundo): fondo claro con borde y cola, texto oscuro de la
## letra del juego. Aparece, se queda unos segundos y se va. Se desvanece si queda debajo del HUD.

const WIDTH: float = 150.0
const PAD: Vector2 = Vector2(6, 4)
## R3.8a: aire mínimo contra los bordes de la pantalla.
const MARGIN: float = 4.0

var _panel: PanelContainer
var _label: Label
var _tween: Tween


func _ready() -> void:
	add_to_group(&"speech_bubbles")
	z_index = 55
	z_as_relative = false
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.95, 0.9, 0.94)
	sb.border_color = Color(0.16, 0.11, 0.14)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = PAD.x
	sb.content_margin_right = PAD.x
	sb.content_margin_top = PAD.y
	sb.content_margin_bottom = PAD.y
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_label = UiText.label("", UiText.SIZE, Color(0.16, 0.11, 0.14), 0)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size = Vector2(0, 0)
	_panel.add_child(_label)
	modulate.a = 0.0
	visible = false


## R3.6a: se va ya (al abrir un diálogo: que no hable dos veces a la vez).
func hide_now() -> void:
	if _tween:
		_tween.kill()
	modulate.a = 0.0
	visible = false


func is_showing() -> bool:
	return visible and modulate.a > 0.0


func text() -> String:
	return _label.text


## Muestra la frase `seconds` segundos.
func say(text: String, seconds: float = 3.2) -> void:
	_label.text = text
	var w: float = minf(WIDTH, UiText.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x + 4)
	_label.custom_minimum_size.x = w
	# Visible antes de medir: oculta, la etiqueta no recalcula sus renglones y el panel se medía con los de antes
	# (una palabra por renglón): el globo quedaba como un rectángulo claro enorme. Se vuelve a ajustar en el cuadro
	# siguiente, cuando la etiqueta ya cortó el texto a su ancho.
	visible = true
	_fit()
	_fit.call_deferred()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(seconds)
	_tween.tween_property(self, "modulate:a", 0.0, 0.3)
	_tween.tween_callback(func() -> void: visible = false)


## El panel justo del tamaño del texto (un contenedor no se achica solo), apoyado sobre la cabeza.
func _fit() -> void:
	_label.size = Vector2(_label.custom_minimum_size.x, 0)
	_panel.size = Vector2.ZERO
	_panel.reset_size()
	_place()


## R3.8a: siempre entero en pantalla y sin tapar el HUD. Arriba de la cabeza si entra; si no, se corre (de lado o
## hacia abajo) lo justo para quedar adentro y fuera del bloque del HUD, del "Ahora:" y de los botones de arriba.
func _place() -> void:
	var want := Vector2(-_panel.size.x / 2.0, -_panel.size.y)
	if not is_inside_tree():
		_panel.position = want
		return
	var xf: Transform2D = get_global_transform_with_canvas()
	var k: float = maxf(0.001, xf.get_scale().x)
	var sz: Vector2 = _panel.size * k
	var r := Rect2(xf * want, sz)
	r = fit_on_screen(r, get_viewport().get_visible_rect().size, _blockers())
	_panel.position = xf.affine_inverse() * r.position


## Lo que no tiene que tapar: el bloque del HUD, su "Ahora:" y los botones de arriba (Mapa, Menú).
func _blockers() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	if hud:
		out.append(hud.screen_rect())
		var g: Rect2 = hud.goal_rect()
		if g.has_area():
			out.append(g)
	for b: Node in get_tree().get_nodes_in_group(&"top_buttons"):
		if (b as Control).is_visible_in_tree():
			out.append((b as Control).get_global_rect())
	return out


## Corre el rectángulo (pantalla) lo mínimo para que quede entero en la pantalla y no pise ningún bloqueo: prueba
## hacia abajo, a la derecha y a la izquierda de cada uno y se queda con el que menos se mueve.
static func fit_on_screen(r: Rect2, screen: Vector2, blockers: Array[Rect2]) -> Rect2:
	var inside := func(x: Rect2) -> Rect2:
		x.position.x = clampf(x.position.x, MARGIN, maxf(MARGIN, screen.x - MARGIN - x.size.x))
		x.position.y = clampf(x.position.y, MARGIN, maxf(MARGIN, screen.y - MARGIN - x.size.y))
		return x
	var free := func(x: Rect2) -> bool:
		for b: Rect2 in blockers:
			if x.intersects(b.grow(1.0)):
				return false
		return true
	var base: Rect2 = inside.call(r)
	if free.call(base):
		return base
	var best: Rect2 = base
	var best_d: float = INF
	var tries: Array[Rect2] = []
	for b: Rect2 in blockers:
		tries.append(Rect2(Vector2(base.position.x, b.end.y + 2.0), base.size))
		tries.append(Rect2(Vector2(b.end.x + 2.0, base.position.y), base.size))
		tries.append(Rect2(Vector2(b.position.x - 2.0 - base.size.x, base.position.y), base.size))
	# Combinaciones: abajo de uno y al costado de otro.
	for a: Rect2 in tries.duplicate():
		for b: Rect2 in blockers:
			tries.append(Rect2(Vector2(a.position.x, b.end.y + 2.0), a.size))
	for t: Rect2 in tries:
		var c: Rect2 = inside.call(t)
		if free.call(c):
			var d: float = c.position.distance_to(r.position)
			if d < best_d:
				best = c
				best_d = d
	return best


func _process(delta: float) -> void:
	if visible:
		_place()
		Hud.fade_under_ui(_panel, delta)
