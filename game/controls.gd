class_name Controls
extends Node
## Acciones de teclado y de mando del juego. Se registran en código para no serializar eventos en project.godot.
## R3.2: el ataque y la acción van separados (atacar siempre pega; la acción habla, abre, levanta, pesca).

const KEYS: Dictionary = {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"attack": [KEY_J, KEY_SPACE],
	&"action": [KEY_E, KEY_ENTER],
	&"dodge": [KEY_K, KEY_SHIFT],
	&"item": [KEY_L, KEY_R],
	&"bomb": [KEY_Q, KEY_B],
}
## Mando (disposición de Xbox): A acción, X ataque, B esquive, Y poción, RB bomba; cruceta y palanca izquierda.
const PAD_BUTTONS: Dictionary = {
	&"action": [JOY_BUTTON_A],
	&"attack": [JOY_BUTTON_X],
	&"dodge": [JOY_BUTTON_B],
	&"item": [JOY_BUTTON_Y],
	&"bomb": [JOY_BUTTON_RIGHT_SHOULDER],
	&"move_left": [JOY_BUTTON_DPAD_LEFT],
	&"move_right": [JOY_BUTTON_DPAD_RIGHT],
	&"move_up": [JOY_BUTTON_DPAD_UP],
	&"move_down": [JOY_BUTTON_DPAD_DOWN],
}
const PAD_AXES: Dictionary = {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0],
	&"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	&"move_down": [JOY_AXIS_LEFT_Y, 1.0],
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
	for action: StringName in PAD_BUTTONS:
		for button: int in PAD_BUTTONS[action]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = button as JoyButton
			InputMap.action_add_event(action, jb)
	# R3.9a: en los menús, A del mando aprieta el botón con el foco (ui_accept de Godot 4.7 trae Enter y Espacio, no
	# el A): así anda mantener el "+" de un atributo con el mando.
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	if InputMap.has_action(&"ui_accept") and not InputMap.action_has_event(&"ui_accept", accept):
		InputMap.action_add_event(&"ui_accept", accept)
	for action: StringName in PAD_AXES:
		var jm := InputEventJoypadMotion.new()
		jm.axis = PAD_AXES[action][0] as JoyAxis
		jm.axis_value = float(PAD_AXES[action][1])
		InputMap.action_set_deadzone(action, 0.25)
		InputMap.action_add_event(action, jm)


## Dirección de movimiento por teclado, normalizada.
static func keyboard_vector() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
