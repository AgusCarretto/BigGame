class_name ShaderWarmup
extends SubViewport
## R3.11b: en la web, entrar a la casa al terminar el prólogo trababa ~1,5 s, y casi todo era compilar los shaders del
## primer dibujo (WebGL no los guarda entre sesiones; la PC sí, por eso ahí no se notaba). Mientras el logo del final
## está quieto, Boot arma esta vista que no se ve (no se muestra en ningún lado) y dibuja en ella, de a una por cuadro,
## las piezas de la casa: la casa con su luz 2D, el personaje, la viñeta y la interfaz. Cada tanda de shaders se compila
## en un cuadro distinto, con el logo quieto, y la casa de verdad arranca con los shaders listos. La casa se arma oculta
## y se muestra de a una pieza por cuadro (el piso, cada mueble con su luz, el ambiente), para repartir más.
## Cada paso avisa a la página (WebShell.step "calentar:<paso>"): tools/web/medir_prologo.js mide cuánto tarda cada uno.

const STEPS: Array[String] = ["casa", "personaje", "vineta", "interfaz", "fin"]

var _i: int = 0
## Las piezas de la casa que faltan mostrar (una por cuadro).
var _hidden: Array[CanvasItem] = []


func _init() -> void:
	size = Vector2i(640, 360)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	snap_2d_transforms_to_pixel = true


## Arma el paso que sigue (Boot lo llama una vez por cuadro). True cuando ya no queda nada.
func step() -> bool:
	if not _hidden.is_empty():
		var piece: CanvasItem = _hidden.pop_front()
		if is_instance_valid(piece):
			piece.visible = true
			WebShell.step("calentar:casa:" + String(piece.name))
		return false
	if _i >= STEPS.size():
		return true
	var id: String = STEPS[_i]
	_i += 1
	match id:
		"casa":
			var inside := Interior.new()
			inside.place = "casa"
			add_child(inside)
			for c: Node in inside.get_children():
				if c is CanvasItem and (c as CanvasItem).visible:
					(c as CanvasItem).visible = false
					_hidden.append(c)
			var cam := Camera2D.new()
			cam.position = inside.bounds().get_center()
			add_child(cam)
		"personaje":
			var hero := CharacterVisual.new()
			hero.position = Vector2(320, 200)
			add_child(hero)
		"vineta":
			var v := Vignette.new()
			add_child(v)
			v.configure({})
		"interfaz":
			add_child(_ui())
		"fin":
			for c: Node in get_children():
				c.queue_free()
	WebShell.step("calentar:" + id)
	return _i >= STEPS.size()


func done() -> bool:
	return _i >= STEPS.size()


## Lo que dibuja la interfaz de la casa: círculos, arcos y líneas (los botones táctiles y los corazones), un panel con
## borde y texto con contorno.
func _ui() -> Node:
	var layer := CanvasLayer.new()
	var shapes := Node2D.new()
	shapes.draw.connect(func() -> void:
		shapes.draw_circle(Vector2(560, 300), 36, Color(1, 1, 1, 0.16))
		shapes.draw_arc(Vector2(560, 300), 36, 0, TAU, 40, Color(1, 1, 1, 0.55), 1.0)
		shapes.draw_polyline(PackedVector2Array([Vector2(40, 40), Vector2(60, 50), Vector2(40, 60)]), Color.WHITE, 2.0)
		shapes.draw_line(Vector2(80, 40), Vector2(120, 60), Color.WHITE, 3.0)
		shapes.draw_rect(Rect2(10, 10, 100, 20), Color(0, 0, 0, 0.5))
		var font: Font = UiText.font()
		shapes.draw_string_outline(font, Vector2(20, 100), tr("NPC_SIMON"), HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, 4, UiText.OUTLINE)
		shapes.draw_string(font, Vector2(20, 100), tr("NPC_SIMON"), HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color.WHITE))
	layer.add_child(shapes)
	var panel := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.06, 0.1, 0.92)
	box.border_color = Color(0.8, 0.65, 0.35)
	box.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = Vector2(200, 200)
	panel.size = Vector2(200, 80)
	layer.add_child(panel)
	var label := UiText.label(tr("NPC_SIMON"), UiText.SIZE, Color(1, 0.9, 0.6))
	label.position = Vector2(210, 210)
	layer.add_child(label)
	return layer
