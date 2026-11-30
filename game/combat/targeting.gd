class_name Targeting
## Apuntado automático: el candidato vivo más cercano dentro del radio.


static func nearest(origin: Vector2, candidates: Array[Node2D], radius: float) -> Node2D:
	var best: Node2D = null
	var best_d2: float = radius * radius
	for c: Node2D in candidates:
		if not is_instance_valid(c) or _is_dead(c):
			continue
		var d2: float = origin.distance_squared_to(c.global_position)
		if d2 <= best_d2:
			best_d2 = d2
			best = c
	return best


## Apuntado con prioridad al de enfrente: el más cercano dentro del cono hacia `facing`; si no hay nadie en el
## cono, el más cercano dentro del radio.
static func pick(origin: Vector2, facing: Vector2, candidates: Array[Node2D], radius: float, cone_deg: float) -> Node2D:
	var half: float = deg_to_rad(cone_deg) / 2.0
	var in_cone: Array[Node2D] = []
	for c: Node2D in candidates:
		if not is_instance_valid(c) or _is_dead(c):
			continue
		var to: Vector2 = c.global_position - origin
		if to.length() <= radius and (to.length() < 1.0 or absf(facing.angle_to(to)) <= half):
			in_cone.append(c)
	if not in_cone.is_empty():
		return nearest(origin, in_cone, radius)
	return nearest(origin, candidates, radius)


static func _is_dead(node: Node2D) -> bool:
	if node.has_method("get_health"):
		var h: Health = node.call("get_health")
		return h == null or h.is_dead()
	return false
