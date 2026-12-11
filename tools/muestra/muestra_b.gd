extends SceneTree
## R3.4b: muestra del camino B. Compara, con el mismo encuadre, el juego tal como está, el camino A solo y el camino B:
## la casa H de la aldea y un tramo de pared con columna del piso 1, modelados en Blender (tools/blender/muestra_b.py)
## y pasados a la paleta del juego (tools/blender/pixelar.js). Aldea de día, al atardecer y de noche (A con
## tools/muestra/luz2d.gd); mazmorra con la luz 2D del juego (R3.4a). No toca el juego ni la partida guardada.
## Uso:
##   godot --headless --path . --script res://tools/muestra/muestra_b.gd -- originales [carpeta]
##     (guarda la casa H tal como la arma el juego, para sacar su paleta)
##   godot --path . --windowed --resolution 1280x720 --script res://tools/muestra/muestra_b.gd -- [carpeta]
## Lado a lado: izquierda, el juego de hoy; en el medio, solo A; a la derecha, A con las piezas de B.

const Luz2D: GDScript = preload("res://tools/muestra/luz2d.gd")
const HOUSE: String = "H"

var out: String = "docs/capturas-muestra-grafica/camino_b"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var originals: bool = args.size() > 0 and args[0] == "originales"
	if originals:
		args = args.slice(1)
	if args.size() > 0:
		out = args[0]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Main.ask_for_hero = false
	Weather.forced = "despejado"
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	if originals:
		main.go_to("aldea")
		await _wait(1.0)
		var tex: Texture2D = (main.room.get("_textures") as Dictionary)["gen_casa_" + HOUSE]
		var img: Image = tex.get_image()
		img.save_png(ProjectSettings.globalize_path("res://%s/casa_original.png" % out))
		print("original: casa ", HOUSE, " ", img.get_size())
		quit()
		return
	for shot: Array in [["aldea_dia", "dia", 14.0], ["aldea_atardecer", "atardecer", 19.2], ["aldea_noche", "noche", 22.5], ["mazmorra", "mazmorra", 12.0]]:
		var id: String = shot[0]
		if OS.get_environment("MUESTRA_SOLO") != "" and OS.get_environment("MUESTRA_SOLO") != id:
			continue
		Progress.hour = float(shot[2])
		for pass_: String in ["antes", "solo_a", "b"]:
			_clear(main)
			if id == "mazmorra":
				Lighting.forced = "baja" if pass_ == "antes" else "alta"
				main.go_to("zona1_piso1")
				await _wait(1.5)
				var df := main.room as DungeonFloor
				var r: Rect2 = df.room_rect(df.current)
				main.player.global_position = r.position + Vector2(5.5 * 32.0, 5.6 * 32.0)
			else:
				Lighting.forced = ""
				main.go_to("aldea")
				await _wait(1.5)
				var door: Vector2 = (main.room.get("_doors") as Dictionary)[HOUSE]
				main.player.global_position = door + Vector2(46, 30)
			main.player.reset_physics_interpolation()
			main.player.facing = Vector2.DOWN
			main.camera.snap()
			await _wait(0.6)
			if pass_ != "antes" and id != "mazmorra":
				Luz2D.apply(main, shot[1])
				await _wait(0.4)
			if pass_ == "b":
				if id == "mazmorra":
					_wall_b(main)
				else:
					_house_b(main)
				await _wait(0.4)
			_ui(main, false)
			await _wait(0.3)
			_save("%s/%s_%s.png" % [out, pass_, id])
			_ui(main, true)
		_side_by_side(id)
	Lighting.forced = ""
	quit()


## La textura de B (difusa ya en la paleta + normales), cargada desde la carpeta de la muestra.
func _b_texture(piece: String) -> CanvasTexture:
	var ct := CanvasTexture.new()
	ct.diffuse_texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://%s/%s.png" % [out, piece])))
	ct.normal_texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://%s/%s_n.png" % [out, piece])))
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return ct


## La casa de B en el lugar de la casa H: mismo pie de puerta, mismo orden por profundidad, ventanas que se prenden.
func _house_b(main: Main) -> void:
	var village: Node = main.room
	var door: Vector2 = (village.get("_doors") as Dictionary)[HOUSE]
	var parent: Node = null
	var glow_alpha: float = 0.0
	for n: Node in village.get_children():
		if str(n.name).begins_with("House%s_" % HOUSE) and n is Node2D:
			parent = n.get_parent()
			(n as Node2D).visible = false
			for c: Node in n.get_children():
				if c is DayNight.WindowGlow:
					glow_alpha = maxf(glow_alpha, (c as CanvasItem).modulate.a)
	var tex := _b_texture("casa")
	var size: Vector2 = tex.get_size()
	var node := Node2D.new()
	node.name = "CasaB"
	node.position = door
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	# El pie del escalón queda 2 px arriba del borde del dibujo; la puerta, en el medio.
	s.position = Vector2(-size.x / 2.0, -size.y + 2.0)
	node.add_child(s)
	var glow := DayNight.WindowGlow.new()
	for sx: float in [-1.0, 1.0]:
		glow.rects.append(Rect2(sx * 62.4 - 10.2, -51.4, 20.4, 20.0)) # los vidrios (muestra_b.py: x = ±1,95, v de 0,67 a 1,27)
	node.add_child(glow)
	(parent if parent else village).add_child(node)
	glow.modulate.a = glow_alpha


## El tramo de pared de B sobre la pared norte de la sala, a la izquierda de la puerta.
func _wall_b(main: Main) -> void:
	var df := main.room as DungeonFloor
	var r: Rect2 = df.room_rect(df.current)
	var tex := _b_texture("pared")
	var size: Vector2 = tex.get_size()
	var s := Sprite2D.new()
	s.name = "ParedB"
	s.texture = tex
	s.centered = false
	# El pie del muro (v = 0) cae 30 px arriba del borde de abajo del dibujo; va sobre la línea del piso.
	var floor_y: float = r.position.y + float(OS.get_environment("MUESTRA_PISO_Y") if OS.get_environment("MUESTRA_PISO_Y") != "" else "96")
	s.position = Vector2(r.position.x + 6.0 * 32.0 - size.x / 2.0, floor_y - size.y + 30.0)
	s.z_index = 1
	df.add_child(s)


func _ui(main: Main, on: bool) -> void:
	for c: Node in main.get_children():
		if c is CanvasLayer and c.name != "Vignette":
			(c as CanvasLayer).visible = on


func _clear(main: Main) -> void:
	var we: Node = main.get_node_or_null("MuestraEntorno")
	if we:
		main.remove_child(we)
		we.free()
	root.use_hdr_2d = false


func _side_by_side(id: String) -> void:
	var imgs: Array[Image] = []
	for p: String in ["antes", "solo_a", "b"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://%s/%s_%s.png" % [out, p, id]))
		if img == null:
			return
		img.convert(Image.FORMAT_RGBA8)
		imgs.append(img)
	var gap: int = 8
	var w: int = imgs[0].get_width()
	var all := Image.create(w * 3 + gap * 2, imgs[0].get_height(), false, Image.FORMAT_RGBA8)
	all.fill(Color(0.08, 0.07, 0.1))
	for i: int in 3:
		all.blit_rect(imgs[i], Rect2i(Vector2i.ZERO, imgs[i].get_size()), Vector2i(i * (w + gap), 0))
	all.save_png(ProjectSettings.globalize_path("res://%s/lado_a_lado_%s.png" % [out, id]))


func _save(path: String) -> void:
	var img: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + path.get_base_dir()))
	img.save_png("res://" + path)
	print("captura: ", path)


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
