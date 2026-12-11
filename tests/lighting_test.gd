extends "res://tests/test_base.gd"
## @lento
## R3.4a: luz 2D en la mazmorra (Lighting). La receta con "luz2d", los mapas de normales hechos de antemano, las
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
