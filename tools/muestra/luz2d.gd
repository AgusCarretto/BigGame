extends RefCounted
## R3.3 (muestra gráfica, camino A): luz 2D en todo, aplicada en caliente sobre un lugar ya armado por el juego.
## No toca nada del juego: la usa solo tools/muestra/muestra_grafica.gd.
##
## Qué suma:
## - un mapa de normales sacado de cada dibujo (brillo y alfa como altura) para cada sprite y tile sin material
##   propio, con CanvasTexture (difusa + normales);
## - sol (DirectionalLight2D) con sombras desde la huella de lo grande (casas, árboles, columnas);
## - sombras en las luces que ya existen (faroles, ventanas) y luces nuevas en las antorchas de la mazmorra;
## - HDR 2D con brillo (glow) en lo que pasa de 1, y gradación de color (contraste, saturación, sombras frías);
## - haces de luz aditivos que se mecen y oclusión falsa (una banda oscura al pie de lo grande).

## Solo las huellas que suma la muestra hacen sombra: los oclusores del juego están dentro de las paredes, donde
## también están muchas luces (una luz dentro de un oclusor queda apagada).
const SHADOW_MASK: int = 2

## Texturas más grandes que esto no se procesan: tardaría demasiado en la CPU.
const MAX_SIDE: int = 2048

static var _canvas: Dictionary = {} # textura original -> CanvasTexture
static var _done_sources: Dictionary = {}


static func apply(main: Node, mode: String) -> Dictionary:
	var room: Node = main.get("room")
	var info: Dictionary = {"normales": 0, "oclusores": 0, "luces_con_sombra": 0, "luces_nuevas": 0, "haces": 0}
	var vp: Viewport = main.get_viewport()
	vp.use_hdr_2d = true
	_environment(main, mode)
	if OS.get_environment("MUESTRA_SIN_NORMALES") == "":
		_materials(room, info)
	_ambient(room, mode)
	for l: Node in room.find_children("*", "PointLight2D", true, false):
		var pl := l as PointLight2D
		pl.shadow_enabled = true
		pl.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		pl.shadow_filter_smooth = 1.5
		pl.shadow_color = Color(0.02, 0.02, 0.06, 0.6)
		pl.height = 48.0
		pl.shadow_item_cull_mask = SHADOW_MASK
		pl.energy *= 0.85
		info["luces_con_sombra"] += 1
	_footprints(room, info, mode)
	match mode:
		"dia":
			_sun(room, Color(1.0, 0.9, 0.72), 0.45, 0.35, -40.0)
			_beams(room, main, Color(1.0, 0.92, 0.7, 0.13), 4, -30.0, info)
		"atardecer":
			_sun(room, Color(1.0, 0.72, 0.42), 0.5, 0.2, -65.0)
			_beams(room, main, Color(1.0, 0.65, 0.35, 0.14), 3, -55.0, info)
		"noche":
			# R3.4b: luna fría y baja; las ventanas y los faroles hacen el resto.
			_sun(room, Color(0.62, 0.72, 1.0), 0.22, 0.3, -30.0)
		"mazmorra":
			_torches(room, info)
			_beams(room, main, Color(0.75, 0.85, 1.0, 0.1), 2, -12.0, info)
	_cull_far_lights(main, info)
	if OS.get_environment("MUESTRA_DEBUG") != "":
		var dl := PointLight2D.new()
		dl.texture = _radial()
		dl.energy = 2.0
		dl.height = 80.0
		dl.texture_scale = 1.5
		(main.get("player") as Node2D).add_child(dl)
		print("debug: luz en el jugador ", dl.global_position, " tex ", dl.texture.get_size())
	return info


## Apaga las luces lejos de lo que se ve: el 2D de Godot reparte un máximo de luces por pedazo de dibujo, y un piso
## con un centenar de luces (todas sus salas) deja de iluminar. En el juego, cada sala prendería solo las suyas.
static func _cull_far_lights(main: Node, info: Dictionary) -> void:
	var cam: Camera2D = main.get_viewport().get_camera_2d()
	if cam == null:
		return
	var view := Rect2(cam.get_screen_center_position() - Vector2(320, 180), Vector2(640, 360)).grow(160)
	var on: int = 0
	for l: Node in main.find_children("*", "PointLight2D", true, false):
		var pl := l as PointLight2D
		pl.enabled = view.has_point(pl.global_position)
		on += 1 if pl.enabled else 0
	info["luces_prendidas"] = on


## HDR, brillo y gradación (sombras un poco frías, luces cálidas, más contraste).
static func _environment(main: Node, mode: String) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.55 if mode == "mazmorra" else 0.4
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if mode == "dia" else Environment.GLOW_BLEND_MODE_ADDITIVE
	for i: int in 7:
		env.set_glow_level(i, 1.0 if i in [1, 2, 3] else 0.0)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12 if mode == "dia" else 1.05
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.03, 0.09))
	g.set_color(1, Color(1.0, 0.98, 0.93))
	g.add_point(0.35, Color(0.3, 0.3, 0.4) if mode == "mazmorra" else Color(0.34, 0.32, 0.33))
	g.add_point(0.75, Color(0.8, 0.76, 0.7))
	var lut := GradientTexture1D.new()
	lut.gradient = g
	env.adjustment_color_correction = lut
	var we := WorldEnvironment.new()
	we.name = "MuestraEntorno"
	we.environment = env
	main.add_child(we)


static func _materials(room: Node, info: Dictionary) -> void:
	for n: Node in room.find_children("*", "CanvasItem", true, false):
		var ci := n as CanvasItem
		if ci.material != null:
			continue
		if ci is Sprite2D:
			var sp := ci as Sprite2D
			var ct: Texture2D = _with_normals(sp.texture)
			if ct != sp.texture:
				sp.texture = ct
				info["normales"] += 1
		elif ci is TileMapLayer:
			var ts: TileSet = (ci as TileMapLayer).tile_set
			if ts == null:
				continue
			for i: int in ts.get_source_count():
				var src := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
				if src == null or _done_sources.has(src):
					continue
				_done_sources[src] = true
				var ct: Texture2D = _with_normals(src.texture)
				if ct != src.texture:
					src.texture = ct
					info["normales"] += 1


## La misma textura con su mapa de normales (CanvasTexture), o la original si no se puede.
static func _with_normals(tex: Texture2D) -> Texture2D:
	if tex == null or tex is CanvasTexture or tex is AtlasTexture:
		return tex
	if _canvas.has(tex):
		return _canvas[tex]
	if tex.get_width() > MAX_SIDE or tex.get_height() > MAX_SIDE:
		_canvas[tex] = tex
		return tex
	var img: Image = tex.get_image()
	if img == null:
		_canvas[tex] = tex
		return tex
	var ct := CanvasTexture.new()
	ct.diffuse_texture = tex
	ct.normal_texture = ImageTexture.create_from_image(normal_map(img, 2.0))
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas[tex] = ct
	return ct


## Mapa de normales desde el dibujo: la altura de cada píxel es su brillo (vetas, grietas) más su alfa (el borde
## del dibujo queda biselado). Formato de Godot: rojo a la derecha, verde arriba.
static func normal_map(src: Image, strength: float) -> Image:
	var img: Image = src.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var data: PackedByteArray = img.get_data()
	var hgt := PackedFloat32Array()
	hgt.resize(w * h)
	for i: int in w * h:
		var a: float = data[i * 4 + 3] / 255.0
		var lum: float = (data[i * 4] * 0.299 + data[i * 4 + 1] * 0.587 + data[i * 4 + 2] * 0.114) / 255.0
		hgt[i] = (lum * 0.55 + 0.45) * a
	var out := PackedByteArray()
	out.resize(w * h * 4)
	for y: int in h:
		var y0: int = maxi(0, y - 1) * w
		var y1: int = mini(h - 1, y + 1) * w
		var row: int = y * w
		for x: int in w:
			var dx: float = (hgt[row + maxi(0, x - 1)] - hgt[row + mini(w - 1, x + 1)]) * strength
			var dy: float = (hgt[y1 + x] - hgt[y0 + x]) * strength
			var inv: float = 1.0 / sqrt(dx * dx + dy * dy + 1.0)
			var o: int = (row + x) * 4
			out[o] = int((dx * inv * 0.5 + 0.5) * 255.0)
			out[o + 1] = int((dy * inv * 0.5 + 0.5) * 255.0)
			out[o + 2] = int((inv * 0.5 + 0.5) * 255.0)
			out[o + 3] = data[o + 3]
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out)


## El ambiente más oscuro: la luz pasa a hacer el trabajo.
static func _ambient(room: Node, mode: String) -> void:
	var mods: Array = room.get_tree().root.find_children("*", "CanvasModulate", true, false)
	var k: Color = {"dia": Color(0.9, 0.92, 1.0), "atardecer": Color(0.86, 0.8, 0.78), "mazmorra": Color(0.5, 0.48, 0.58), "noche": Color(0.85, 0.85, 0.95)}[mode]
	for m: Node in mods:
		var cm := m as CanvasModulate
		cm.color = cm.color * k
		# DayNight y la receta lo pisarían en el próximo cuadro.
		if cm.get_parent() and cm.get_parent().has_method("set_process"):
			cm.get_parent().set_process(false)
		cm.set_process(false)
	for d: Node in room.find_children("*", "", true, false):
		if d.get_script() and str(d.get_script().resource_path).ends_with("day_night.gd"):
			d.set_process(false)


## Huella de todo lo grande (casas, árboles, columnas): un oclusor en el cuarto de abajo del dibujo, para que el
## sol y las luces proyecten sombra desde el pie; y una banda oscura al pie (oclusión falsa).
static func _footprints(room: Node, info: Dictionary, mode: String) -> void:
	var poly_cache: Dictionary = {}
	for n: Node in room.find_children("*", "Sprite2D", true, false):
		var s := n as Sprite2D
		if not s.is_visible_in_tree() or s.texture == null:
			continue
		var r: Rect2 = s.get_rect()
		if r.size.x < 40.0 or r.size.y < 48.0 or s.find_children("*", "LightOccluder2D", false, false).size() > 0:
			continue
		var foot := Rect2(r.position.x + r.size.x * 0.12, r.end.y - r.size.y * 0.2, r.size.x * 0.76, r.size.y * 0.16)
		var key: String = str(foot)
		var poly: OccluderPolygon2D = poly_cache.get(key)
		if poly == null:
			poly = OccluderPolygon2D.new()
			poly.polygon = PackedVector2Array([foot.position, Vector2(foot.end.x, foot.position.y), foot.end, Vector2(foot.position.x, foot.end.y)])
			poly_cache[key] = poly
		var occ := LightOccluder2D.new()
		occ.occluder = poly
		occ.occluder_light_mask = SHADOW_MASK
		s.add_child(occ)
		info["oclusores"] += 1
		if mode != "mazmorra":
			var ao := Sprite2D.new()
			ao.texture = _band()
			ao.centered = true
			ao.position = Vector2(r.get_center().x, r.end.y - 3.0)
			ao.scale = Vector2(r.size.x * 0.9 / 64.0, 1.0)
			ao.show_behind_parent = true
			s.add_child(ao)


static func _sun(room: Node, color: Color, energy: float, height: float, angle: float) -> void:
	var sun := DirectionalLight2D.new()
	sun.name = "MuestraSol"
	sun.color = color
	sun.energy = energy
	sun.height = height
	sun.rotation_degrees = angle
	sun.shadow_enabled = true
	sun.shadow_filter = Light2D.SHADOW_FILTER_PCF13
	sun.shadow_filter_smooth = 3.0
	sun.shadow_color = Color(0.12, 0.12, 0.3, 0.42)
	sun.max_distance = 3000.0
	sun.shadow_item_cull_mask = SHADOW_MASK
	room.add_child(sun)


## Luces cálidas con sombra en cada antorcha de la mazmorra (nodos con "ntorch" o "orch" en el nombre o la textura).
static func _torches(room: Node, info: Dictionary) -> void:
	var cam: Camera2D = room.get_viewport().get_camera_2d()
	var center: Vector2 = cam.get_screen_center_position() if cam else Vector2.ZERO
	for n: Node in room.find_children("*", "Node2D", true, false):
		var nm: String = String(n.name).to_lower()
		var tex_path: String = ""
		if n is Sprite2D and (n as Sprite2D).texture:
			var t: Texture2D = (n as Sprite2D).texture
			tex_path = (t as AtlasTexture).atlas.resource_path if t is AtlasTexture and (t as AtlasTexture).atlas else t.resource_path
		if not (nm.contains("antorch") or nm.contains("torch") or tex_path.to_lower().contains("torch") or tex_path.to_lower().contains("antorcha")):
			continue
		if n.find_children("*", "PointLight2D", false, false).size() > 0:
			continue
		var l := PointLight2D.new()
		l.texture = _radial()
		l.texture_scale = 1.0
		l.color = Color(1.0, 0.68, 0.38)
		l.energy = 1.2
		l.height = 40.0
		l.shadow_enabled = OS.get_environment("MUESTRA_SIN_SOMBRA") == ""
		l.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		l.shadow_color = Color(0.02, 0.01, 0.04, 0.7)
		l.shadow_item_cull_mask = SHADOW_MASK
		# Un poco hacia adentro de la sala, fuera de la pared.
		var into: Vector2 = (center - (n as Node2D).global_position).normalized() if center != Vector2.ZERO else Vector2.DOWN
		l.position = into * 18.0
		n.add_child(l)
		info["luces_nuevas"] += 1
		if OS.get_environment("MUESTRA_DEBUG") != "":
			print("antorcha ", n.get_path(), " ", l.global_position, " vis ", l.is_visible_in_tree(), " mask ", (n as CanvasItem).light_mask)


## Haces de luz: franjas aditivas, anchas arriba y que se desvanecen, que respiran despacio.
static func _beams(room: Node, main: Node, color: Color, count: int, angle: float, info: Dictionary) -> void:
	var cam: Camera2D = main.get_viewport().get_camera_2d()
	var center: Vector2 = cam.get_screen_center_position() if cam else Vector2.ZERO
	var tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.5, Color(1, 1, 1, 1))
	tex.gradient = g
	tex.width = 32
	tex.height = 256
	tex.fill_from = Vector2(0, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for i: int in count:
		var b := Sprite2D.new()
		b.texture = tex
		b.material = mat
		b.modulate = color
		b.z_index = 50
		b.rotation_degrees = angle
		b.scale = Vector2(1.2 + 0.7 * (i % 2), 1.5)
		b.position = center + Vector2(-170 + i * 110, -80 + (i % 2) * 20)
		room.add_child(b)
		var tw: Tween = b.create_tween().set_loops()
		tw.tween_property(b, "modulate:a", color.a * 0.45, 2.4 + i * 0.6).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "modulate:a", color.a, 2.4 + i * 0.6).set_trans(Tween.TRANS_SINE)
		info["haces"] += 1


static func _radial() -> Texture2D:
	var t := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.4, Color(1, 1, 1, 0.55))
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


## Banda de oclusión: oscura en el medio y suave a los costados (64 × 6).
static func _band() -> Texture2D:
	var t := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.04, 0.08, 0.45))
	g.set_color(1, Color(0.05, 0.04, 0.08, 0.0))
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 6
	return t
