class_name Controls
extends Node
## Acciones de teclado del juego. Se registran en código para no serializar eventos en project.godot.

const KEYS: Dictionary = {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"attack": [KEY_J, KEY_SPACE],
	&"dodge": [KEY_K, KEY_SHIFT],
	&"item": [KEY_L, KEY_E],
	&"bomb": [KEY_Q, KEY_B],
}


func _init() -> void:
	UiText.setup() # la letra sin suavizado, antes de cualquier pantalla
	for action: StringName in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key as Key
			InputMap.action_add_event(action, event)


## Dirección de movimiento por teclado, normalizada.
static func keyboard_vector() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
