extends "res://tests/test_base.gd"
## La escena principal carga y el proyecto está en 640×360 con pixel art nítido.


func _initialize() -> void:
	_section("proyecto")
	_check_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 640, "ancho 640")
	_check_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 360, "alto 360")
	_check_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "stretch canvas_items")
	_check_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer", "escala entera")
	_check(ProjectSettings.get_setting("physics/common/physics_interpolation"), "interpolación de física")
	_check_eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0, "filtro Nearest")
	_check(InputMap.has_action(&"attack") and InputMap.has_action(&"dodge") and InputMap.has_action(&"item"), "acciones de teclado")
	_section("escena principal")
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	_check(packed != null, "main.tscn carga")
	var main: Node = packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_check(main.is_inside_tree(), "main en el árbol")
	main.queue_free()
	await process_frame
	_finish()
