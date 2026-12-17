class_name HeartArt
## R3.7a: los corazones del HUD, dibujados de a píxel por código (12×10, contorno oscuro, brillo arriba a la izquierda
## y sombra abajo, como el resto de la interfaz). Se arman una vez y quedan en caché:
## - `heart(q)`: el corazón con q cuartos (0 vacío, 4 lleno). Los cuartos se llenan en el sentido del reloj desde
##   abajo a la izquierda: con 2 queda la mitad izquierda, el medio corazón de siempre;
## - `flash(i)`: el cuarto i en blanco (se dibuja encima al perderlo);
## - `glow()`: un aro de 14×12 para el latido y al completar un corazón;
## - `piece(n)`: el ícono de los pedazos juntados (n de 4), un corazón partido en cruz;
## - `quarter(k)`: un solo pedazo (el cuarto k, con su contorno): el que se levanta al encontrarlo (R3.9b).
## Todo en enteros: nunca se escala (con escala suelta los píxeles quedan desparejos).

const W: int = 12
const H: int = 10
const MASK: Array[String] = [
	".XXX....XXX.",
	"XoooX..XoooX",
	"XooooXXooooX",
	"XooooooooooX",
	"XooooooooooX",
	".XooooooooX.",
	"..XooooooX..",
	"...XooooX...",
	"....XooX....",
	".....XX.....",
]
## Orden en que se llenan los cuartos: abajo-izquierda, arriba-izquierda, arriba-derecha, abajo-derecha.
const ORDER: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]
const OUTLINE: Color = Color(0.11, 0.04, 0.07)
const RED: Color = Color(0.87, 0.2, 0.26)
const RED_DARK: Color = Color(0.64, 0.11, 0.2)
const RED_LIGHT: Color = Color(1.0, 0.62, 0.62)
const EMPTY: Color = Color(0.22, 0.12, 0.17)
const EMPTY_DARK: Color = Color(0.16, 0.08, 0.12)
const GLOW: Color = Color(1.0, 0.55, 0.55)

static var _hearts: Array[ImageTexture] = []
static var _flash: Array[ImageTexture] = []
static var _glow: ImageTexture
static var _pieces: Array[ImageTexture] = []
static var _quarters: Array[ImageTexture] = []


## A qué cuarto (0..3 en el orden de llenado) pertenece un píxel de adentro.
static func quarter_of(x: int, y: int) -> int:
	var q := Vector2i(0 if x < W / 2 else 1, 0 if y < 4 else 1)
	return ORDER.find(q)


static func inside(x: int, y: int) -> bool:
	return MASK[y][x] == "o"


static func edge(x: int, y: int) -> bool:
	return MASK[y][x] == "X"


static func _fill(x: int, y: int) -> Color:
	if (x == 2 and y in [2, 3]) or (x == 3 and y == 2) or (x == 8 and y == 2):
		return RED_LIGHT
	return RED_DARK if y >= 6 else RED


static func heart(q: int) -> ImageTexture:
	if _hearts.is_empty():
		for n: int in 5:
			var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
			for y: int in H:
				for x: int in W:
					if edge(x, y):
						img.set_pixel(x, y, OUTLINE)
					elif inside(x, y):
						var full: bool = quarter_of(x, y) < n
						img.set_pixel(x, y, _fill(x, y) if full else (EMPTY_DARK if y >= 6 else EMPTY))
			_hearts.append(ImageTexture.create_from_image(img))
	return _hearts[clampi(q, 0, 4)]


static func flash(i: int) -> ImageTexture:
	if _flash.is_empty():
		for k: int in 4:
			var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
			for y: int in H:
				for x: int in W:
					if inside(x, y) and quarter_of(x, y) == k:
						img.set_pixel(x, y, Color.WHITE)
			_flash.append(ImageTexture.create_from_image(img))
	return _flash[clampi(i, 0, 3)]


## Aro de un píxel alrededor del corazón (14×12): se dibuja en (-1, -1).
static func glow() -> ImageTexture:
	if _glow == null:
		var img := Image.create(W + 2, H + 2, false, Image.FORMAT_RGBA8)
		for y: int in H + 2:
			for x: int in W + 2:
				if _solid(x - 1, y - 1):
					continue
				for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					if _solid(x - 1 + d.x, y - 1 + d.y):
						img.set_pixel(x, y, GLOW)
						break
		_glow = ImageTexture.create_from_image(img)
	return _glow


static func _solid(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H and MASK[y][x] != "."


## Ícono de los pedazos: el corazón con n de sus cuatro partes (las que faltan, apagadas) y la cruz de las juntas.
static func piece(n: int) -> ImageTexture:
	if _pieces.is_empty():
		for k: int in 5:
			var img: Image = heart(k).get_image()
			for y: int in H:
				for x: int in W:
					if inside(x, y) and (y == 4 or x == W / 2):
						img.set_pixel(x, y, OUTLINE.lightened(0.15))
			_pieces.append(ImageTexture.create_from_image(img))
	return _pieces[clampi(n, 0, 4)]


## Un pedazo suelto: el cuarto k relleno, con contorno donde toca el borde del corazón o la cruz de las juntas.
static func quarter(k: int) -> ImageTexture:
	if _quarters.is_empty():
		for q: int in 4:
			var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
			for y: int in H:
				for x: int in W:
					if inside(x, y) and quarter_of(x, y) == q:
						var cut: bool = (y == 4 or x == W / 2)
						img.set_pixel(x, y, OUTLINE if cut else _fill(x, y))
					elif edge(x, y):
						for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1)]:
							var nx: int = x + d.x
							var ny: int = y + d.y
							if nx >= 0 and ny >= 0 and nx < W and ny < H and inside(nx, ny) and quarter_of(nx, ny) == q:
								img.set_pixel(x, y, OUTLINE)
								break
			_quarters.append(ImageTexture.create_from_image(img))
	return _quarters[clampi(k, 0, 3)]
