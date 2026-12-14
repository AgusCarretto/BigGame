extends "res://tests/test_base.gd"
## @lento
## R3.4a y R3.5: luz 2D en la mazmorra y los interiores (Lighting). La receta con "luz2d", los mapas de normales hechos de antemano, las
## texturas de las salas con sus normales, solo las luces de la sala que se ve y la calidad "baja" como antes.

const RECETAS: Array[String] = ["galerias", "gruta", "minas", "osario", "camara"]

var main: Main


func _initialize() -> void:
	_section("las recetas")
	for name: String in RECETAS:
		var rec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/zona1/recetas/%s.json" % name))
		_check(rec.has("luz2d"), "%s trae \"luz2d\"" % name)
		Lighting.forced = "baja"
		_check(Lighting.recipe(rec) == rec, "%s: con la calidad baja, la receta queda igual" % name)
		Lighting.forced = "alta"
		var r: Dictionary = Lighting.recipe(rec)
		_check(r.get("_luz2d", false) and r["luz"]["ambiente"] == rec["luz2d"]["luz"]["ambiente"], "%s: con la alta, toma el ambiente de luz2d" % name)
		_check_eq(float(r["antorcha"]["luz"]["altura"]), float(rec["luz2d"]["antorcha"]["altura"]), "%s: y la altura de las antorchas" % name)
		_check(not rec["antorcha"]["luz"].has("altura"), "%s: sin tocar la receta original" % name)
		var amb := Color(str(r["luz"]["ambiente"])) * float(r["luz"]["brillo"])
		_check(amb.get_luminance() >= 0.6, "%s: el ambiente no baja del 60%% (%.2f)" % [name, amb.get_luminance()])

	_section("los mapas de normales")
	var tex: Texture2D = load("res://assets/lpc/tiles/antorcha.png")
	var ct := Lighting.with_normals(tex) as CanvasTexture
	_check(ct != null and ct.normal_texture != null, "una textura con mapa en assets/normales/ vuelve como CanvasTexture")
	_check(ct != null and ct.normal_texture.get_size() == tex.get_size(), "del mismo tamaño que la textura")
	_check(Lighting.with_normals(tex) == ct, "y se reusa")

	_section("el piso 1 con luz 2D")
	Lighting.forced = "alta"
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	main.go_to("aldea")
	await _real(0.5)
	main.call("_new_incursion", 1)
	await _real(0.6)
	var df := main.room as DungeonFloor
	_check(df != null and df.light_2d(), "el piso usa la luz 2D")
	var dressed: int = 0
	for layer: Node in df.find_children("*", "TileMapLayer", true, false):
		var ts: TileSet = (layer as TileMapLayer).tile_set
		for i: int in ts.get_source_count():
			var src := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
			if src != null and src.texture is CanvasTexture:
				dressed += 1
	_check(dressed > 0, "los tiles llevan sus normales (%d fuentes)" % dressed)
	_check(_lights_outside(df) == 0, "solo se ven las luces de la sala actual")
	var other: String = ""
	for id: String in df.rooms:
		if id != df.current:
			other = id
			break
	main.player.global_position = df.room_rect(other).get_center()
	main.player.reset_physics_interpolation()
	await _real(0.8)
	_check_eq(df.current, other, "al pasar a otra sala")
	_check(_lights_outside(df) == 0, "se ven solo las de la sala nueva")
	_check(_lights_in(df, df.current) > 0 or df.rooms[df.current].find_children("*", "PointLight2D", true, false).is_empty(), "y las suyas se prenden")

	_section("R3.5: puertas y columnas con luz 2D")
	var flat: int = 0
	for d: Node in df.find_children("*", "", true, false):
		if d is CanvasItem and (d as CanvasItem).material == Lighting.flat_material():
			flat += 1
	_check(flat > 0, "lo dibujado de normal_plana (puertas, rejas) lleva la normal plana (%d)" % flat)
	var osario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/zona1/recetas/osario.json"))
	_check_eq(str(Lighting.recipe(osario)["columna"]["color"]), str(osario["luz2d"]["columna"]["color"]), "el tinte de las columnas sale de luz2d")

	_section("R3.5: interiores con luz 2D")
	Lighting.forced = "alta"
	main.travel("posada")
	await _real(1.4)
	var inside := main.room as Interior
	_check(inside != null, "estoy en la posada")
	if inside != null:
		var floor_layer := inside.get_node("Floor") as TileMapLayer
		var fsrc := floor_layer.tile_set.get_source(floor_layer.tile_set.get_source_id(0)) as TileSetAtlasSource
		_check(fsrc.texture is CanvasTexture, "el piso lleva su mapa de normales")
		_check((inside.get_node("BackWall") as CanvasItem).material == Lighting.flat_material(), "la pared de atrás, la normal plana")
		var lights: Array[Node] = inside.find_children("*", "PointLight2D", true, false)
		_check(not lights.is_empty() and (lights[0] as PointLight2D).height == float(Lighting.cfg()["interiores"]["altura"]), "las luces tienen altura")
		Lighting.show_lights_near(inside, Rect2(-2000, -2000, 10, 10))
		var lit: int = 0
		for l: Node in lights:
			lit += 1 if (l as PointLight2D).visible else 0
		_check_eq(lit, 0, "las luces fuera de la vista se apagan")
		await _real(0.4)
		lit = 0
		for l: Node in lights:
			lit += 1 if (l as PointLight2D).visible else 0
		_check(lit > 0, "y las que se ven vuelven a prenderse")
	Lighting.forced = "baja"
	main.travel("aldea")
	await _real(1.2)
	main.travel("posada")
	await _real(1.4)
	inside = main.room as Interior
	if inside != null:
		var any_flat: bool = (inside.get_node("BackWall") as CanvasItem).material != null
		_check(not any_flat, "con la calidad baja, el interior queda como antes")

	_section("la calidad baja")
	Lighting.forced = "baja"
	main.go_to("aldea")
	await _real(0.5)
	main.call("_new_incursion", 1)
	await _real(0.6)
	df = main.room as DungeonFloor
	_check(df != null and not df.light_2d(), "el piso queda como antes de la luz 2D")
	Lighting.forced = ""
	_finish()


## Luces prendidas que son de una sala que no es la actual.
func _lights_outside(df: DungeonFloor) -> int:
	var n: int = 0
	for id: String in df.rooms:
		if id != df.current:
			n += _lights_in(df, id)
	return n


func _lights_in(df: DungeonFloor, id: String) -> int:
	var n: int = 0
	for l: Node in (df.rooms[id] as Node).find_children("*", "PointLight2D", true, false):
		n += 1 if (l as PointLight2D).visible else 0
	return n


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
