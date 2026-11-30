class_name UiText
## La letra del juego: Pixel Operator HB (CC0), nítida solo a su tamaño de píxel (16) o al doble (32). Cualquier
## otro tamaño reparte los píxeles desparejos y los números se confunden, así que todo texto usa SIZE o BIG.
## assets/fonts/ui.tres le suma 1 px entre letras y aire entre líneas. setup() le saca el suavizado (lo llama el
## autoload ControlsSetup al arrancar, antes de cualquier pantalla).

const FONT_PATH: String = "res://assets/fonts/ui.tres"
const BASE_PATH: String = "res://assets/fonts/PixelOperatorHB.ttf"
## Flechas, tilde y cruz que le faltan a la base (tools/arte/simbolos.js), de respaldo en ui.tres.
const SYMBOLS_PATH: String = "res://assets/propio/simbolos.fnt"
## Tamaño normal (mínimo) y grande (títulos y números destacados).
const SIZE: int = 16
const BIG: int = 32
const OUTLINE: Color = Color(0.06, 0.03, 0.07)
const SIZES: Array[int] = [SIZE, BIG]


## Píxeles enteros: sin suavizado, sin hinting y sin posiciones de medio píxel.
static func setup() -> void:
	var base: FontFile = load(BASE_PATH)
	base.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	base.hinting = TextServer.HINTING_NONE
	base.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	base.generate_mipmaps = false
	base.multichannel_signed_distance_field = false
	# Los símbolos son de mapa de bits (16 px): a 32 se agrandan al doble, sin medios píxeles.
	var symbols: FontFile = load(SYMBOLS_PATH)
	symbols.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY


## Si la letra del juego (la base o sus respaldos) puede dibujar ese carácter.
static func has_char(code: int) -> bool:
	var f: Font = font()
	if (f as FontVariation).base_font.has_char(code):
		return true
	for fb: Font in f.fallbacks:
		if fb.has_char(code):
			return true
	return false


static func font() -> Font:
	return load(FONT_PATH)


## Un Label con la letra del juego, contorno oscuro y el tamaño dado (SIZE o BIG).
static func label(text: String, size: int = SIZE, color: Color = Color.WHITE, outline: int = 4) -> Label:
	var l := Label.new()
	l.text = text
	style(l, size, color, outline)
	return l


static func style(c: Control, size: int = SIZE, color: Color = Color.WHITE, outline: int = 4) -> void:
	c.add_theme_font_size_override("font_size", size)
	c.add_theme_color_override("font_color", color)
	if outline > 0:
		c.add_theme_color_override("font_outline_color", OUTLINE)
		c.add_theme_constant_override("outline_size", outline)
