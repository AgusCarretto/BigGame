extends "res://tests/test_base.gd"
## @lento
## Sensación de golpe: la pausa vuelve sola (también con dos seguidas) y respeta la duración de cada paso,
## la cámara se sacude y se empuja (y "reducir efectos" lo apaga), hay chispas y números de daño.


func _initialize() -> void:
	var settings: Node = root.get_node("Settings")
	var world := Node2D.new()
	root.add_child(world)
	var target := Node2D.new()
	world.add_child(target)
	var cam := GameCamera.new()
	world.add_child(cam)
	cam.target = target

	var fx := HitFx.new()
	world.add_child(fx)
	fx.camera = cam
	await process_frame

	_section("pausa de impacto")
	fx.impact(target, 12, HitFx.ENEMY_DAMAGE, 0.05)
	_check(Engine.time_scale < 0.5, "el tiempo se frena")
	await _real(0.03)
	fx.impact(target, 7, HitFx.ENEMY_DAMAGE, 0.05)
	await _real(0.25)
	_check_eq(Engine.time_scale, 1.0, "vuelve a 1 después de dos pausas seguidas")
	fx.impact(target, 30, HitFx.ENEMY_DAMAGE, 0.15)
	await _real(0.09)
	_check(Engine.time_scale < 0.5, "la pausa del tercer golpe dura más (sigue a los 90 ms)")
	await _real(0.15)
	_check_eq(Engine.time_scale, 1.0, "y termina")
	_check(fx.get_children().filter(func(n: Node) -> bool: return n is Label).size() >= 1, "hay números de daño")

	_section("cámara")
	fx.impact(target, 5)
	await _real(0.02)
	_check(cam.offset != Vector2.ZERO, "la cámara se sacude")
	await _real(0.5)
	_check(cam.offset.length() < 0.5, "y vuelve al centro")
	cam.kick(Vector2(6, 0))
	await _real(0.02)
	_check(cam.offset.x > 2.0, "el empujón corre la cámara hacia el golpe")
	await _real(0.6)
	_check(cam.offset.length() < 0.5, "el empujón vuelve solo")
	fx.sparks(Vector2.ZERO, Vector2.RIGHT)
	_check(fx.get_children().filter(func(n: Node) -> bool: return n is CPUParticles2D).size() == 1, "chispas en el impacto")

	_section("reducir efectos")
	settings.reduce_effects = true
	await process_frame
	fx.impact(target, 5)
	cam.kick(Vector2(6, 0))
	await _real(0.02)
	_check(cam.offset.length() < 0.01, "sin sacudida ni empujón")
	_check(not CharacterVisual.flash_enabled, "sin destello")
	settings.reduce_effects = false
	await _real(0.3)
	_check(CharacterVisual.flash_enabled, "destello de vuelta")

	_section("números de daño sin amontonarse")
	await _real(0.7)
	_check_eq(fx.live_numbers(), 0, "los números anteriores ya se fueron")
	fx.number(target, "12", HitFx.ENEMY_DAMAGE)
	fx.number(target, "12", HitFx.ENEMY_DAMAGE)
	_check_eq(fx.live_numbers(), 1, "dos golpes seguidos al mismo blanco: un solo número")
	var merged: Label = fx.get_children().filter(func(n: Node) -> bool: return n is Label and not n.is_queued_for_deletion())[-1]
	_check_eq(merged.text, "24", "que suma los dos")
	var others: Array[Node2D] = []
	for i: int in 10:
		var o := Node2D.new()
		world.add_child(o)
		others.append(o)
		fx.number(o, "5", HitFx.ENEMY_DAMAGE)
	_check_eq(fx.live_numbers(), HitFx.MAX_NUMBERS, "con muchos enemigos, como mucho %d a la vez" % HitFx.MAX_NUMBERS)
	world.queue_free()
	await process_frame
	_finish()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
