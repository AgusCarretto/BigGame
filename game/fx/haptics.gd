class_name Haptics
extends RefCounted
## Vibración corta del celular. Respeta las Opciones: "Vibración" y "Reducir efectos" la apagan.

const WebPlatformScript := preload("res://core/web_platform.gd")

static var _web: RefCounted = null


## True si las Opciones dejan vibrar.
static func allowed() -> bool:
	var s: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	if s == null:
		return true
	return bool(s.get("vibration")) and not bool(s.get("reduce_effects"))


static func vibrate(milliseconds: int) -> void:
	if not allowed() or DisplayServer.get_name() == "headless":
		return
	if _web == null:
		_web = WebPlatformScript.new()
	_web.call("vibrate", milliseconds)
