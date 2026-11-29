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


static func _is_dead(node: Node2D) -> bool:
	if node.has_method("get_health"):
		var h: Health = node.call("get_health")
		return h == null or h.is_dead()
	return false
