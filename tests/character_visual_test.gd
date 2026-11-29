extends "res://tests/test_base.gd"
## Paper doll: orden de capas, cuadros sincronizados, fin de animación y hojas grandes centradas.


func _initialize() -> void:
	var cv := CharacterVisual.new()
	root.add_child(cv)
	cv.build("chico")
	_section("capas")
	var zs: Array[int] = []
	for s: Node in cv.get_children():
		if s is Sprite2D:
			zs.append(s.get_meta("z"))
	var sorted := zs.duplicate()
	sorted.sort()
	_check(zs.size() > 5, "varias capas")
	_check_eq(zs, sorted, "los hijos siguen el orden de z")

	_section("cuadros sincronizados")
	cv.play("walk", Vector2.RIGHT)
	cv.advance(0.35)
	var frames: Dictionary = {}
	for s: Sprite2D in cv.layers():
		if s.visible:
			frames[s.frame] = true
	_check_eq(frames.size(), 1, "todas las capas visibles en el mismo cuadro")
	_check_eq(cv.facing, CharacterVisual.RIGHT, "mira a la derecha")

	_section("animación sin loop")
	var done: Array[int] = [0]
	cv.anim_finished.connect(func(_a: String) -> void: done[0] += 1)
	cv.play("slash", Vector2.DOWN, 1.0, false)
	for i in 40:
		cv.advance(0.05)
	_check_eq(done[0], 1, "anim_finished una vez")

	_section("hojas de 128 centradas")
	var small: Sprite2D = null
	var big: Sprite2D = null
	for s: Sprite2D in cv.layers():
		if s.visible and s.texture:
			if s.texture.get_width() / s.hframes == 128:
				big = s
			else:
				small = s
	_check(big != null and small != null, "en slash hay capas de 64 y de 128")
	if big and small:
		_check_eq(big.position, small.position, "mismo origen")
	_section("capa sin la animación se oculta")
	cv.play("jump", Vector2.DOWN)
	var sword_visible := false
	for s: Sprite2D in cv.layers():
		if str(s.name).begins_with("weapon") and s.visible:
			sword_visible = true
	_check(not sword_visible, "la espada no tiene jump: oculta")
	cv.queue_free()
	await process_frame
	_finish()
