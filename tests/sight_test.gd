extends "res://tests/touch_base.gd"
## @lento
## R3.8a: nada se usa a través de una reja, una pared o un desnivel (Interaction.in_sight y la capa SIGHT_LAYER).
## - El cofre con cerrojo de la encrucijada (piso 1) solo se abre entrando por la reja: con la reja cerrada, ningún
##   lugar donde se pueda parar el jugador lo deja abrir (antes se abría desde el costado, al lado de la columna).
## - En los cinco pisos: todo lo que se usa se puede usar desde algún lado (la vista no dejó nada inservible), y ningún
##   cofre se abre si entre el jugador y el cofre hay una reja cerrada o un pozo.

const FLOORS: Array[String] = ["zona1_piso1", "zona1_piso2", "zona1_piso3", "zona1_piso4", "zona1_piso5"]

var main: Main


func _initialize() -> void:
	Main.ask_for_hero = false
	Main.fresh_start = true
	Main.awakening = false
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	for fid: String in FLOORS:
		main.go_to(fid)
		await _real(0.5)
		var df := main.room as DungeonFloor
		_section("%s: todo se usa desde algún lado y ningún cofre a través de una reja o un pozo" % fid)
		_check_floor(df)
		if fid == "zona1_piso1":
			await _crossroads(df)
	main.queue_free()
	await _frames(2)
	_finish()


## Lugares donde se puede parar el jugador alrededor de algo (un círculo de 5 px sin nada sólido), hasta `reach`.
func _spots(at: Vector2, reach: float, world: World2D) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = Room.WALL_LAYER
	var r: float = 6.0
	while r <= reach:
		for k: int in 24:
			var p: Vector2 = at + Vector2.from_angle(TAU * k / 24.0) * r
			q.transform = Transform2D(0.0, p)
			if world.direct_space_state.intersect_shape(q, 1).is_empty():
				out.append(p)
		r += 4.0
	return out


func _check_floor(df: DungeonFloor) -> void:
	var useless: Array[String] = []
	var bad: Array[String] = []
	var blockers: Array[Rect2] = []
	for g: Node in df.find_children("*", "InnerGate", true, false):
		if not (g as InnerGate).is_open:
			blockers.append(_gate_rect(g as InnerGate))
	for p: Node in df.find_children("Pits_*", "", true, false):
		var pf := p as LightPuzzle.PitField
		if pf:
			for t: Vector2i in pf.tiles:
				blockers.append(Rect2(pf.to_global(Vector2(t * 32)), Vector2(32, 32)))
	var world: World2D = df.get_world_2d()
	for n: Node in df.find_children("*", "Interactable", true, false):
		var it := n as Interactable
		var spots: Array[Vector2] = _spots(it.global_position, it.reach, world)
		if not spots.any(func(s: Vector2) -> bool: return Interaction.in_sight(s, it)):
			useless.append(str(df.get_path_to(it)))
		if not it.get_parent() is Chest:
			continue
		for s: Vector2 in spots:
			if _crosses(s, it.global_position, blockers) and Interaction.in_sight(s, it):
				bad.append("%s desde %s" % [it.get_parent().name, s.round()])
				break
	_check(useless.is_empty(), "todo lo que se usa se puede usar desde algún lado%s" % ("" if useless.is_empty() else ": " + ", ".join(useless)))
	_check(bad.is_empty(), "ningún cofre se abre a través de una reja cerrada o un pozo%s" % ("" if bad.is_empty() else ": " + ", ".join(bad)))


func _gate_rect(g: InnerGate) -> Rect2:
	var span: float = g.tiles * 32.0
	var size: Vector2 = Vector2(32, span) if g.vertical else Vector2(span, 32)
	return Rect2(g.global_position + Vector2(0, -size.y), size)


## Si el segmento pasa por dentro de algún rectángulo (de a 1 px, sin las puntas).
func _crosses(a: Vector2, b: Vector2, rects: Array[Rect2]) -> bool:
	var n: int = ceili(a.distance_to(b))
	for i: int in range(2, n - 6):
		var p: Vector2 = a.lerp(b, float(i) / n)
		for r: Rect2 in rects:
			if r.grow(-1.0).has_point(p):
				return true
	return false


## El cofre con cerrojo de la encrucijada: con la reja cerrada, desde ningún lado de afuera; abierta, desde abajo.
func _crossroads(df: DungeonFloor) -> void:
	_section("el cofre con cerrojo de la encrucijada")
	var chest: Chest = df.chests.get("encrucijada:0")
	var gate: InnerGate = null
	for g: Node in df.find_children("Gate_encrucijada_*", "InnerGate", true, false):
		gate = g
	_check(chest != null and gate != null and gate.locked, "está, con su reja con cerrojo")
	if chest == null or gate == null:
		return
	var it: Interactable = chest.get_node("Use")
	var room: Rect2 = df.room_rect("encrucijada")
	# El hueco del cofre: las celdas (1, 3) y (2, 3) de la sala.
	var alcove := Rect2(room.position + Vector2(32, 96), Vector2(64, 32))
	gate.set_open(false, false)
	await _frames(3)
	var outside: Array[Vector2] = _spots(it.global_position, it.reach + 2.0, df.get_world_2d()).filter(func(s: Vector2) -> bool: return not alcove.grow(-4.0).has_point(s))
	var leaks: Array = outside.filter(func(s: Vector2) -> bool: return Interaction.in_sight(s, it))
	_check(not outside.is_empty() and leaks.is_empty(), "cerrada, ningún lugar de afuera deja abrirlo (%d probados%s)" % [outside.size(), "" if leaks.is_empty() else ", se abre desde " + str(leaks[0])])
	# Con el jugador de verdad, al costado (donde antes se abría): no hay globito ni "Abrir".
	main.player.global_position = room.position + Vector2(3.5 * 32, 4.6 * 32)
	main.player.reset_physics_interpolation()
	await _frames(3)
	var inter := get_first_node_in_group(&"interaction") as Interaction
	inter.refresh()
	_check(inter.focused != it, "al costado del hueco, el botón de acción no ofrece abrirlo")
	gate.set_open(true, false)
	await _frames(3)
	var below: Vector2 = chest.global_position + Vector2(0, 22)
	_check(Interaction.in_sight(below, it), "con la reja abierta, se abre desde abajo")
