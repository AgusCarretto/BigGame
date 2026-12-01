class_name HouseGen
extends RefCounted
## Casas armadas por partes (piezas de LPC Revised, OGA-BY), para que ninguna sea un clon: cada una con su ancho,
## uno o dos pisos, su pared (revestimiento de madera de color, ladrillo o piedra), su techo de tejas, su puerta, sus
## ventanas (con postigos o maceteros) y sus detalles (chimenea, toldo, farol, cimiento). Todo se compone en una sola
## imagen, sin suavizado, con la luz del estilo LPC.
## Devuelve la imagen y un "modelo" con el mismo formato que los de la receta (puerta, base, huellas, partes, ventanas,
## chimenea), así Village la trata como a cualquier otra casa (orden por profundidad, techo que se aclara, ventanas que
## se prenden de noche, choque y sombra).
##
## Parámetros (recipe["casas"][letra]["gen"]):
##   ancho (tiles, 4..7), pisos (1 o 2), puerta (columna de la puerta), pared: [material, color], techo (color),
##   color_puerta (0..7), ventanas ("simple", "postigos" o "maceteros"), postigos (color), chimenea (columna o -1),
##   toldo (color o ""), farol (bool), semilla.

const OV: int = 6 # alero: el techo sobresale de la pared
const T: int = 32

var atlas: Dictionary
var _src: Dictionary = {} # recorte -> Image


func _init(atlas_data: Dictionary) -> void:
	atlas = atlas_data


func _image(recorte: String) -> Image:
	if not _src.has(recorte):
		var img: Image = (load(atlas[recorte]["png"]) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		_src[recorte] = img
	return _src[recorte]


func _blit(dst: Image, recorte: String, pieza: String, at: Vector2i, width: int = -1) -> void:
	var p: Array = atlas[recorte]["piezas"][pieza]
	var r := Rect2i(int(p[0]), int(p[1]), int(p[2]) if width < 0 else width, int(p[3]))
	dst.blend_rect(_image(recorte), r, at)


func build(g: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = int(g.get("semilla", 1))
	var w: int = int(g["ancho"])
	var floors: int = int(g["pisos"])
	# Techo de 2 filas siempre: una casa de dos pisos mide lo mismo que las de ladrillo de LPC (no invade la calle).
	var roof_rows: int = 2
	var wall_h: int = 64 * floors
	var wall_y: int = roof_rows * T - 6
	var iw: int = w * T + OV * 2
	var ih: int = wall_y + wall_h + 4
	var img := Image.create(iw, ih, false, Image.FORMAT_RGBA8)
	var mat: String = g["pared"][0]
	var col: String = g["pared"][1]
	_walls(img, mat, col, w, floors, wall_y)
	_roof(img, str(g["techo"]), iw, roof_rows)
	var model := {"base": ih, "partes": [[0, iw, ih]], "ventanas": []}
	# Puerta (con dintel claro, marco oscuro y un escalón de piedra).
	var dc: int = int(g["puerta"])
	var door_x: int = OV + dc * T
	var door_y: int = ih - 4 - 64
	_blit(img, "gen_puerta", "p%d" % int(g.get("color_puerta", 0)), Vector2i(door_x, door_y))
	_rect(img, Rect2i(door_x - 2, door_y - 3, 36, 3), Color(0.78, 0.74, 0.66))
	_rect(img, Rect2i(door_x - 2, door_y - 1, 36, 1), Color(0.35, 0.3, 0.27))
	_rect(img, Rect2i(door_x - 3, ih - 4, 38, 4), Color(0.62, 0.6, 0.56))
	_rect(img, Rect2i(door_x - 3, ih - 1, 38, 1), Color(0.33, 0.31, 0.3))
	model["puerta"] = [door_x + 16, ih]
	# Ventanas por piso (nunca en la columna de la puerta en planta baja; nunca dos pegadas).
	var style: String = g.get("ventanas", "simple")
	var shutter := Color(str(g.get("postigos", "#4f6e8a")))
	for f: int in floors:
		var top: int = wall_y + (floors - 1 - f) * 64
		var last: int = -9
		for c: int in w:
			if (f == 0 and absi(c - dc) < 1) or c - last < 2:
				continue
			if r.randf() < (0.75 if f == 1 else 0.6):
				last = c
				var wx: int = OV + c * T
				var wy: int = top + 14
				_blit(img, "gen_ventana", "baja", Vector2i(wx, wy))
				(model["ventanas"] as Array).append([wx + 6, wy + 5, 20, 22])
				if style == "postigos":
					for sx: int in [wx - 3, wx + 30]:
						_rect(img, Rect2i(sx, wy + 2, 5, 28), shutter)
						_rect(img, Rect2i(sx, wy + 2, 5, 1), shutter.lightened(0.3))
						for k: int in range(wy + 6, wy + 28, 4):
							_rect(img, Rect2i(sx + 1, k, 3, 1), shutter.darkened(0.3))
						_outline(img, Rect2i(sx, wy + 2, 5, 28))
				elif style == "maceteros":
					_rect(img, Rect2i(wx + 2, wy + 30, 28, 5), Color(0.45, 0.28, 0.17))
					_rect(img, Rect2i(wx + 2, wy + 30, 28, 1), Color(0.6, 0.4, 0.25))
					_outline(img, Rect2i(wx + 2, wy + 30, 28, 5))
					var flower: Color = [Color(0.9, 0.3, 0.35), Color(0.95, 0.8, 0.3), Color(0.85, 0.5, 0.85), Color(0.95, 0.95, 0.9)][r.randi() % 4]
					for k: int in range(wx + 4, wx + 29, 3):
						_rect(img, Rect2i(k, wy + 28, 2, 2), Color(0.3, 0.55, 0.25))
						if r.randf() < 0.6:
							_rect(img, Rect2i(k, wy + 27, 1, 1), flower)
	# Chimenea de ladrillo sobre el techo.
	var chim: int = int(g.get("chimenea", -1))
	if chim >= 0:
		var cx: int = OV + chim * T + 10
		_chimney(img, cx, 2, r)
		model["chimenea"] = [cx + 7, 2]
	# Toldo a rayas sobre la puerta.
	var awning: String = str(g.get("toldo", ""))
	if awning != "":
		var ac := Color(awning)
		for x: int in range(door_x - 6, door_x + 38):
			var c: Color = ac if ((x - door_x) / 4) % 2 == 0 else Color(0.95, 0.92, 0.84)
			_rect(img, Rect2i(x, door_y - 12, 1, 8 + (1 if x % 4 == 1 else 0)), c)
		_rect(img, Rect2i(door_x - 6, door_y - 13, 44, 1), Color(0.25, 0.18, 0.15))
	# Farol al costado de la puerta.
	if bool(g.get("farol", false)):
		var lx: int = door_x + 36 if dc < w - 1 else door_x - 8
		_rect(img, Rect2i(lx, door_y + 8, 4, 2), Color(0.2, 0.18, 0.18))
		_rect(img, Rect2i(lx, door_y + 10, 5, 7), Color(0.95, 0.8, 0.45))
		_outline(img, Rect2i(lx, door_y + 10, 5, 7))
	# Huella: de la mitad de abajo del techo hasta el escalón (se camina por delante; por detrás, el techo se aclara).
	model["huellas"] = [[OV, wall_y - 8, OV + w * T, ih - 4]]
	return {"image": img, "model": model}


func _walls(img: Image, mat: String, col: String, w: int, floors: int, wall_y: int) -> void:
	var rows: Array = ["t", "b"] if floors == 1 else ["t", "m", "m", "b"]
	for row: int in rows.size():
		for c: int in w:
			var at := Vector2i(OV + c * T, wall_y + row * T)
			if mat == "madera":
				var cn: String = "l" if c == 0 else ("r" if c == w - 1 else "m")
				_blit(img, "gen_madera", "%s_%s%s" % [col, cn, rows[row]], at)
			else:
				_blit(img, "gen_" + mat, "%s_%s" % [col, rows[row]], at)
	var x0: int = OV
	var x1: int = OV + w * T
	var y1: int = wall_y + floors * 64
	if floors == 2:
		_rect(img, Rect2i(x0, wall_y + 64, w * T, 2), Color(0, 0, 0, 0.28))
		_rect(img, Rect2i(x0, wall_y + 63, w * T, 1), Color(1, 1, 1, 0.18))
	if mat != "madera":
		# Esquinas de piedra clara (alternadas) y cimiento de piedra.
		for y: int in range(wall_y + 2, y1 - 4, 8):
			var long: bool = ((y - wall_y) / 8) % 2 == 0
			for x: int in [x0, x1 - (8 if long else 5)]:
				var qr := Rect2i(x, y, 8 if long else 5, 7)
				_rect(img, qr, Color(0.8, 0.77, 0.7))
				_rect(img, Rect2i(qr.position.x, qr.position.y, qr.size.x, 1), Color(0.92, 0.9, 0.85))
				_outline(img, qr)
		_rect(img, Rect2i(x0, y1 - 5, w * T, 5), Color(0.55, 0.53, 0.5))
		for x: int in range(x0 + 3, x1, 9):
			_rect(img, Rect2i(x, y1 - 5, 1, 5), Color(0.33, 0.31, 0.3))
	else:
		_rect(img, Rect2i(x0, y1 - 4, w * T, 4), Color(0.36, 0.27, 0.2))
	_rect(img, Rect2i(x0, y1, w * T, 1), Color(0.15, 0.11, 0.1))


func _roof(img: Image, color: String, iw: int, rows: int) -> void:
	for row: int in rows:
		var rn: String = "t" if row == 0 else ("b" if row == rows - 1 else "m")
		var y: int = row * T
		_blit(img, "gen_techo", "%s_l%s" % [color, rn], Vector2i(0, y))
		var x: int = T
		while x < iw - T:
			_blit(img, "gen_techo", "%s_m%s" % [color, rn], Vector2i(x, y), mini(T, iw - T - x))
			x += T
		_blit(img, "gen_techo", "%s_r%s" % [color, rn], Vector2i(iw - T, y))


func _chimney(img: Image, x: int, y: int, r: RandomNumberGenerator) -> void:
	var brick: Color = [Color(0.62, 0.3, 0.22), Color(0.55, 0.52, 0.5), Color(0.5, 0.36, 0.26)][r.randi() % 3]
	_rect(img, Rect2i(x, y + 3, 14, 24), brick)
	for row: int in range(y + 3, y + 27, 4):
		_rect(img, Rect2i(x, row, 14, 1), brick.darkened(0.35))
		var off: int = 3 if ((row - y) / 4) % 2 == 0 else 7
		_rect(img, Rect2i(x + off, row, 1, 4), brick.darkened(0.35))
	_rect(img, Rect2i(x, y + 3, 2, 24), brick.lightened(0.15))
	_rect(img, Rect2i(x - 2, y, 18, 3), Color(0.3, 0.28, 0.27))
	_outline(img, Rect2i(x - 2, y, 18, 3))
	_outline(img, Rect2i(x, y + 3, 14, 24))


func _rect(img: Image, r: Rect2i, c: Color) -> void:
	var clip := r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if clip.has_area():
		if c.a >= 0.999:
			img.fill_rect(clip, c)
		else:
			for y: int in range(clip.position.y, clip.end.y):
				for x: int in range(clip.position.x, clip.end.x):
					img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


## Contorno oscuro de 1 px alrededor (estilo LPC).
func _outline(img: Image, r: Rect2i) -> void:
	var c := Color(0.16, 0.11, 0.1)
	_rect(img, Rect2i(r.position.x - 1, r.position.y - 1, r.size.x + 2, 1), c)
	_rect(img, Rect2i(r.position.x - 1, r.end.y, r.size.x + 2, 1), c)
	_rect(img, Rect2i(r.position.x - 1, r.position.y, 1, r.size.y), c)
	_rect(img, Rect2i(r.end.x, r.position.y, 1, r.size.y), c)
