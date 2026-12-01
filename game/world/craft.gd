class_name Craft
extends RefCounted
## Objetos de madera y paja compuestos por código, píxel a píxel y una sola vez (como las casas de HouseGen), al nivel
## del arte LPC: cada tabla con su tono, veta, nudos, clavos y desgaste; contorno oscuro, luz desde arriba a la
## izquierda y sombra. Siempre salen iguales (semilla fija).
## - dock: el piso del muelle (tablones cruzados, juntas, alguno roto o más corto) y su cara de adelante;
## - boat: un bote de remos visto desde arriba en 3/4 (popa, proa en punta, borda, bancos, tablas del piso y remos);
## - bale: un fardo de heno con volumen (cara de arriba clara, frente en sombra, hilos y paja suelta).

const OUT: Color = Color(0.13, 0.08, 0.06)


static func _wood(r: RandomNumberGenerator) -> Color:
	return Color(0.52, 0.35, 0.21).lightened(r.randf_range(-0.08, 0.1)).darkened(r.randf_range(0.0, 0.12))


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		if c.a >= 0.999:
			img.set_pixel(x, y, c)
		else:
			img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


static func _rect(img: Image, rx: int, ry: int, rw: int, rh: int, c: Color) -> void:
	for y: int in range(ry, ry + rh):
		for x: int in range(rx, rx + rw):
			_px(img, x, y, c)


## Piso del muelle de `w` × `h` píxeles más 8 de cara de adelante. Los tablones van cruzados (de arriba a abajo).
static func dock(w: int, h: int, seed_: int) -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var img := Image.create(w, h + 8, false, Image.FORMAT_RGBA8)
	var x: int = 0
	var i: int = 0
	while x < w:
		var pw: int = r.randi_range(7, 9)
		var base: Color = _wood(r)
		var short_top: int = 0
		var short_bottom: int = 0
		if r.randf() < 0.08:
			short_bottom = r.randi_range(6, 14) # tablón roto: falta un pedazo abajo
		elif r.randf() < 0.08:
			short_top = r.randi_range(4, 10)
		for px in range(x, mini(x + pw, w)):
			for py in range(short_top, h - short_bottom):
				var c: Color = base
				# Veta: rayas finas que corren a lo largo del tablón.
				var grain: float = sin(float(py) * 0.35 + float(px) * 2.1 + float(i)) * 0.5 + sin(float(py) * 0.11 + float(i) * 3.0) * 0.5
				if grain > 0.72:
					c = c.darkened(0.14)
				elif grain < -0.85:
					c = c.lightened(0.07)
				if px == x:
					c = c.lightened(0.12)
				_px(img, px, py, c)
		# Juntas, clavos, nudos y desgaste.
		_rect(img, x + pw - 1, short_top, 1, h - short_top - short_bottom, Color(0.12, 0.08, 0.06))
		for ny: int in [short_top + 3, h - short_bottom - 4]:
			_px(img, x + 2, ny, Color(0.72, 0.72, 0.7))
			_px(img, x + 2, ny + 1, Color(0.2, 0.18, 0.18))
			_px(img, x + pw - 4, ny, Color(0.72, 0.72, 0.7))
			_px(img, x + pw - 4, ny + 1, Color(0.2, 0.18, 0.18))
		if r.randf() < 0.35:
			var ky: int = r.randi_range(10, h - 12)
			_rect(img, x + pw / 2 - 1, ky, 2, 2, base.darkened(0.35))
			_px(img, x + pw / 2 - 1, ky - 1, base.lightened(0.15))
		for k: int in r.randi_range(1, 3):
			_rect(img, x + r.randi_range(1, pw - 3), r.randi_range(short_top + 4, h - short_bottom - 6), 1, r.randi_range(3, 7), base.lightened(0.18))
		if short_bottom > 0:
			# El pedazo que falta deja ver la oscuridad de abajo, con el borde astillado.
			_rect(img, x, h - short_bottom, pw - 1, short_bottom, Color(0.05, 0.05, 0.07, 0.85))
			for k: int in pw - 1:
				_px(img, x + k, h - short_bottom - (k % 2), base.darkened(0.3))
		x += pw
		i += 1
	# Cara de adelante: la viga, en sombra, con sus clavos.
	for px in w:
		for py in range(h, h + 8):
			var c := Color(0.34, 0.22, 0.14).darkened(float(py - h) * 0.04)
			_px(img, px, py, c)
		if px % 24 == 6:
			_px(img, px, h + 3, Color(0.6, 0.6, 0.58))
	_rect(img, 0, h, w, 1, Color(0.2, 0.13, 0.09))
	_rect(img, 0, h + 7, w, 1, OUT)
	_rect(img, 0, 0, w, 1, Color(1, 1, 1, 0.18))
	return img


## Bote de remos de 76 × 32: popa recta a la izquierda, proa en punta a la derecha.
static func boat() -> Image:
	var img := Image.create(76, 32, false, Image.FORMAT_RGBA8)
	var half := func(x: float) -> float:
		var t: float = x / 72.0
		return 12.5 * (1.0 - pow(t, 3.2)) if t > 0.0 else 0.0
	var cy: float = 15.0
	for x: int in 73:
		var hw: float = half.call(float(x)) if x > 1 else 11.0
		for y: int in 32:
			var d: float = absf(float(y) - cy)
			if d > hw + 1.0:
				continue
			var c: Color
			if d > hw:
				c = OUT
			elif d > hw - 2.0:
				c = Color(0.62, 0.43, 0.27) if y < cy else Color(0.42, 0.27, 0.16) # borda (arriba con luz)
			elif d > hw - 3.0:
				c = Color(0.25, 0.16, 0.1)
			else:
				# Adentro: tablas del piso a lo largo, en sombra.
				c = Color(0.36, 0.24, 0.15) if int(y) % 4 != 0 else Color(0.28, 0.18, 0.11)
				if y < cy - 2:
					c = c.lightened(0.06)
			_px(img, x + 2, y, c)
	# Popa: la tabla de atrás.
	_rect(img, 1, 3, 3, 25, OUT)
	_rect(img, 2, 4, 2, 23, Color(0.45, 0.3, 0.18))
	# Bancos cruzados.
	for bx: int in [18, 40]:
		var hw2: float = half.call(float(bx))
		_rect(img, bx, int(cy - hw2 + 3), 6, int(hw2 * 2.0 - 5), Color(0.6, 0.42, 0.26))
		_rect(img, bx, int(cy - hw2 + 3), 6, 1, Color(0.72, 0.53, 0.34))
		_rect(img, bx + 5, int(cy - hw2 + 3), 1, int(hw2 * 2.0 - 5), Color(0.3, 0.2, 0.12))
	# Remos: dos palos apoyados en la borda, con la pala afuera.
	for side: int in [-1, 1]:
		for k: int in 26:
			var px: int = 22 + k
			var py: int = int(cy) + side * (3 + k / 3)
			_px(img, px, py, Color(0.7, 0.55, 0.36))
			_px(img, px, py + 1, Color(0.4, 0.28, 0.17))
		var bx2: int = 48
		var by2: int = int(cy) + side * 12
		_rect(img, bx2, by2 - 1, 8, 3, Color(0.66, 0.5, 0.32))
		_rect(img, bx2, by2 - 2, 8, 1, OUT)
		_rect(img, bx2, by2 + 2, 8, 1, OUT)
	return img


## Fardo de heno de 32 × 28: cara de arriba con luz, frente en sombra, dos hilos y paja suelta alrededor.
static func bale(seed_: int) -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var img := Image.create(32, 28, false, Image.FORMAT_RGBA8)
	var top := Color(0.86, 0.72, 0.38)
	var front := Color(0.7, 0.55, 0.26)
	for y: int in range(4, 13):
		for x: int in range(3, 29):
			var c: Color = top.lightened(r.randf_range(-0.04, 0.06))
			if r.randf() < 0.2:
				c = c.darkened(0.12)
			_px(img, x, y, c)
	for y: int in range(13, 24):
		for x: int in range(3, 29):
			var c: Color = front.darkened(float(y - 13) * 0.018)
			if (x + r.randi_range(0, 1)) % 3 == 0:
				c = c.darkened(0.14)
			elif r.randf() < 0.12:
				c = c.lightened(0.12)
			_px(img, x, y, c)
	# Hilos.
	for tx: int in [10, 21]:
		_rect(img, tx, 4, 1, 20, Color(0.38, 0.22, 0.12))
		_rect(img, tx + 1, 4, 1, 9, Color(0.55, 0.36, 0.2))
	# Contorno, canto de luz y sombra.
	_rect(img, 3, 3, 26, 1, OUT)
	_rect(img, 3, 24, 26, 1, OUT)
	_rect(img, 2, 4, 1, 20, OUT)
	_rect(img, 29, 4, 1, 20, OUT)
	_rect(img, 3, 13, 26, 1, Color(0.95, 0.83, 0.5))
	# Paja suelta alrededor del pie y sobre el fardo.
	for k: int in 16:
		var x: int = r.randi_range(0, 31)
		var y: int = r.randi_range(23, 27)
		_px(img, x, y, Color(0.85, 0.7, 0.36))
		if r.randf() < 0.5:
			_px(img, x + 1, y - 1, Color(0.78, 0.62, 0.3))
	for k: int in 5:
		_px(img, r.randi_range(4, 27), r.randi_range(2, 4), Color(0.9, 0.76, 0.42))
	return img
