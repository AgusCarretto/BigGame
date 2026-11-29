extends "res://tests/test_base.gd"
## @lento
## Sensación de golpe: la pausa vuelve sola (también con dos seguidas), la sacudida respeta "reducir efectos"
## y aparecen números de daño.


func _initialize() -> void:
	var settings: Node = root.get_node("Settings")
	var world := Node2D.new()
	root.add_child(world)
	var cam := Camera2D.new()
	world.add_child(cam)
	var fx := HitFx.new()
	world.add_child(fx)
	fx.camera = cam
	var target := Node2D.new()
	world.add_child(target)
	await process_frame

	_section("pausa del golpe")
	fx.impact(target, 12)
	_check(Engine.time_scale < 0.5, "el tiempo se frena")
	await _real(0.03)
	fx.impact(target, 7)
	await _real(0.25)
	_check_eq(Engine.time_scale, 1.0, "vuelve a 1 después de dos pausas seguidas")
	_check(fx.get_children().filter(func(n: Node) -> bool: return n is Label).size() >= 1, "hay números de daño")

	_section("sacudida")
	fx.impact(target, 5)
	await _real(0.02)
	_check(cam.offset != Vector2.ZERO, "la cámara se sacude")
	await _real(0.4)
	_check_eq(cam.offset, Vector2.ZERO, "y vuelve al centro")
	settings.reduce_effects = true
	fx.impact(target, 5)
	await _real(0.02)
	_check_eq(cam.offset, Vector2.ZERO, "reducir efectos: sin sacudida")
	_check(not CharacterVisual.flash_enabled, "reducir efectos: sin destello")
	settings.reduce_effects = false
	await _real(0.3)
	_check(CharacterVisual.flash_enabled, "destello de vuelta")
	world.queue_free()
	await process_frame
	_finish()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
