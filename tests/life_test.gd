extends "res://tests/test_base.gd"
## @lento
## La vida de la región (hito 4, data/vida.json): el viento mece árboles, arbustos, pasto alto, juncos y cultivos,
## pasa por el pasto y hace caer hojas cerca de los árboles (no en la plaza).


func _initialize() -> void:
	var cfg: Dictionary = {}
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/salas.json"))["salas"]:
		if r["id"] == "aldea":
			cfg = r
	Progress.hour = 11.0
	var v := Village.new()
	v.layout_path = cfg["plano"]
	v.recipe_path = cfg["receta"]
	root.add_child(v)
	await process_frame
	await process_frame

	_section("viento")
	_check(v.wind != null and v.wind.get_parent() == v, "la región tiene viento")
	# Los nodos con nombre repetido se renombran: se cuentan por el material del viento.
	var plan: String = FileAccess.get_file_as_string(cfg["plano"])
	var tree_mat: Material = Wind.sway_material(128, 1.0)
	var bush_mat: Material = Wind.sway_material(32, 0.5)
	var trees: int = 0
	var bushes: int = 0
	for n: Node in v.get_children():
		if n is StaticBody2D and n.get_child_count() > 0 and n.get_child(0) is Sprite2D:
			var m: Material = (n.get_child(0) as Sprite2D).material
			trees += 1 if m == tree_mat else 0
			bushes += 1 if m == bush_mat else 0
	_check_eq(trees, plan.count("A"), "todos los árboles se mecen")
	_check_eq(v.wind.trees.size(), plan.count("A"), "el viento sabe dónde está cada árbol")
	_check_eq(bushes, plan.count("a"), "y los arbustos")
	_check((v.get_node("Grass") as TileMapLayer).material != null, "el viento pasa por el pasto")
	_check(Wind.sway_material(128, 1.0) == Wind.sway_material(128, 1.0), "los árboles comparten material (se dibujan juntos)")
	_check(v.wind.trees_near(v.plaza_spawn(), 360.0) < int(Wind.cfg()["arboles_para_hojas"]), "en la plaza no caen hojas")
	_check(v.wind.trees_near(Vector2(60, 20) * 32.0, 360.0) >= int(Wind.cfg()["arboles_para_hojas"]), "en el bosque sí")

	v.queue_free()
	await process_frame
	_finish()
