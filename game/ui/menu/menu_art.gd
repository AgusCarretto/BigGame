class_name MenuArt
## Las piezas dibujadas del menú del jugador (R3.6b, `assets/propio/menu.png`, de `tools/arte/menu.js`): marco de
## cuero con ribete dorado, huecos hundidos, tarjetas, pestañas, botones, el pedestal y los íconos. Las piezas se
## estiran por mosaico (el centro se repite, nunca se agranda), así el pixel art queda nítido a cualquier tamaño.

const SHEET: Texture2D = preload("res://assets/propio/menu.png")
const DATA_PATH: String = "res://data/menu.json"
## Región y borde (de 9 cortes) de cada pieza.
const PIECES: Dictionary = {
	"marco": [Rect2(0, 0, 48, 48), 12],
	"hueco": [Rect2(48, 0, 24, 24), 6],
	"hueco_sel": [Rect2(72, 0, 24, 24), 6],
	"tarjeta": [Rect2(48, 24, 24, 24), 6],
	"tarjeta_sel": [Rect2(72, 24, 24, 24), 6],
	"pestana": [Rect2(96, 0, 32, 32), 8],
	"pestana_sel": [Rect2(128, 0, 32, 32), 8],
	"boton": [Rect2(160, 0, 24, 24), 6],
	"boton_abajo": [Rect2(184, 0, 24, 24), 6],
	"boton_oro": [Rect2(208, 0, 24, 24), 6],
}
const PEDESTAL: Rect2 = Rect2(192, 24, 64, 20)
## R3.9a: de a 16 por fila (la segunda fila, desde y = 64, tiene los atributos).
const ICONS: Array[String] = ["equipo", "bolsa", "diario", "mapa", "coleccion", "opciones", "cana", "brujula", "accesorio", "arma", "armadura", "corazon", "cerrar", "estrella", "fuerza", "agilidad", "suerte"]
## Contorno dorado de lo que tiene el foco (mando o teclado).
const FOCUS: Color = Color(1.0, 0.9, 0.5)
const INK: Color = Color(0.08, 0.04, 0.07)
## Lo que todavía no tenés: silueta en ciruela apagado (se lee sobre el hueco oscuro, sin ser un agujero negro).
const MISSING: Color = Color(0.3, 0.22, 0.32, 0.95)

static var _data: Dictionary = {}
static var _icons: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return _data


## Pieza de 9 cortes como StyleBox. `pad`: margen de adentro (si es -1, el borde de la pieza).
static func style(id: String, pad: float = -1.0) -> StyleBoxTexture:
	var p: Array = PIECES[id]
	var sb := StyleBoxTexture.new()
	sb.texture = SHEET
	sb.region_rect = p[0]
	var m: float = float(p[1])
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.set_content_margin_all(m if pad < 0.0 else pad)
	return sb


static func focus_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = FOCUS
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.set_expand_margin_all(2)
	return sb


## R3.8a: lo que todavía no se descubrió: un "?" centrado en el hueco (sin silueta, nombre ni descripción). Grande
## si entra (huecos de 40 px o más), si no, en la letra chica. Se llama "Unknown" (los tests lo buscan).
static func unknown_mark(hole: Vector2) -> Label:
	var big: bool = minf(hole.x, hole.y) >= 40.0
	var l := UiText.label("?", UiText.BIG if big else UiText.SIZE, Color(0.62, 0.56, 0.62))
	l.name = "Unknown"
	l.size = hole
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func icon_texture(id: String) -> AtlasTexture:
	if not _icons.has(id):
		var at := AtlasTexture.new()
		at.atlas = SHEET
		var i: int = ICONS.find(id)
		at.region = Rect2((i % 16) * 16, 48 + (i / 16) * 16, 16, 16)
		_icons[id] = at
	return _icons[id]


static func pedestal_texture() -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = SHEET
	at.region = PEDESTAL
	return at


## Barra de desplazamiento angosta, del color del cuero, con la manija dorada.
static func style_scroll(sc: ScrollContainer) -> void:
	var bar: VScrollBar = sc.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.05, 0.09)
	track.content_margin_left = 3
	track.content_margin_right = 3
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.77, 0.61, 0.33)
	grab.border_color = Color(0.31, 0.21, 0.09)
	grab.set_border_width_all(1)
	var grab_hi: StyleBoxFlat = grab.duplicate()
	grab_hi.bg_color = Color(0.93, 0.82, 0.53)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_hi)
	bar.add_theme_stylebox_override("grabber_pressed", grab_hi)
	bar.custom_minimum_size.x = 6


## Estilo de los botones de arriba del juego (Menú, Mapa): la pieza del menú, un poco transparente.
static func style_top_button(b: Button) -> void:
	var up: StyleBoxTexture = style("boton", 4)
	up.modulate_color = Color(1, 1, 1, 0.88)
	var down: StyleBoxTexture = style("boton_abajo", 4)
	for st: String in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, up)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)
	UiText.style(b, UiText.SIZE, Color.WHITE, 4)


## Panel con una pieza de fondo.
static func panel(id: String, pad: float = -1.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(id, pad))
	return p


## Botón con las piezas del menú: en relieve, hundido al apretar y, si es `gold`, dorado (la acción principal).
static func button(text: String, min_size: Vector2 = Vector2(110, 36), gold: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	UiText.style(b, UiText.SIZE, UiKit.GOLD if gold else UiKit.TEXT, 4)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.46, 0.5))
	b.add_theme_color_override("font_pressed_color", UiKit.GOLD if gold else UiKit.TEXT)
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.75) if gold else Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color(1, 0.95, 0.75) if gold else Color.WHITE)
	var up: StyleBoxTexture = style("boton_oro" if gold else "boton", 6)
	b.add_theme_stylebox_override("normal", up)
	b.add_theme_stylebox_override("hover", up)
	b.add_theme_stylebox_override("focus", focus_style())
	var down: StyleBoxTexture = style("boton_abajo", 6)
	down.content_margin_top = 8
	down.content_margin_bottom = 4
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)
	var off: StyleBoxTexture = style("boton", 6)
	off.modulate_color = Color(0.7, 0.66, 0.7)
	b.add_theme_stylebox_override("disabled", off)
	return b


## Botón cuadrado con un ícono del menú al doble.
static func icon_button(icon_id: String, min_size: Vector2 = Vector2(40, 36)) -> Button:
	var b := button("", min_size)
	var ic := UiKit.icon(icon_texture(icon_id), 2)
	ic.set_anchors_preset(Control.PRESET_CENTER)
	ic.offset_left = -16
	ic.offset_right = 16
	ic.offset_top = -16
	ic.offset_bottom = 16
	b.add_child(ic)
	return b


## Línea dorada con un rombo en el medio (separa el título de la página).
class Divider extends Control:
	func _init(width: float) -> void:
		custom_minimum_size = Vector2(width, 5)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x
		draw_rect(Rect2(0, 2, w, 1), Color(0.77, 0.61, 0.33, 0.9))
		draw_rect(Rect2(0, 3, w, 1), Color(0.08, 0.04, 0.07, 0.8))
		var m: float = floorf(w / 2.0)
		for i: int in 5:
			var half: int = 2 - absi(i - 2)
			draw_rect(Rect2(m - half, i, half * 2 + 1, 1), Color(0.93, 0.82, 0.53) if i < 2 else Color(0.77, 0.61, 0.33) if i == 2 else Color(0.53, 0.38, 0.17))
