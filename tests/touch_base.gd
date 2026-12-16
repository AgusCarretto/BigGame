extends "res://tests/test_base.gd"
## Base de los tests de interfaz (R3.8): toques de verdad, como en el celular. Un InputEventScreenTouch por Input
## (que genera también el clic emulado) en la posición de pantalla del control: así se prueba lo que pasa con el dedo,
## no `pressed.emit()` (decisión del arreglo 0.19.3, docs/decisiones-r3.7.md).


func _real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


## El centro de un control, en píxeles de la ventana.
func _screen_of(c: Control) -> Vector2:
	return root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size / 2.0))


func _touch(at: Vector2, pressed: bool, index: int = 0) -> void:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = at
	t.pressed = pressed
	Input.parse_input_event(t)


## Apoya y levanta el dedo en el centro del control.
func _tap(c: Control, what: String) -> void:
	if c == null or not c.is_visible_in_tree():
		_check(false, "%s está a la vista" % what)
		return
	var at: Vector2 = _screen_of(c)
	_touch(at, true)
	await _real(0.05)
	_touch(at, false)
	await _real(0.08)


## Apoya el dedo en un punto de la pantalla (en píxeles del juego, 640×360), lo deja `seconds` y lo levanta.
func _hold_at(game_pos: Vector2, seconds: float, index: int = 0) -> void:
	var at: Vector2 = root.get_final_transform() * game_pos
	_touch(at, true, index)
	await _real(seconds)
	_touch(at, false, index)
	await _real(0.05)
