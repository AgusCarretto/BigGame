class_name GameTitle
## El nombre del juego (R3.10a), en los dos idiomas. El único lugar donde está escrito es
## i18n/textos.csv (GAME_NAME, y GAME_SHORT para debajo del ícono); de ahí lo leen el juego (por `tr`), el logo
## (tools/arte/logo.js), la página web y el manifest (tools/export_web.ps1, tools/publish_pages.ps1).
## BigGame queda solo como nombre interno, como el repo: `application/config/name` decide la carpeta del guardado
## y la clave del localStorage, así que no se cambia (si no, se perderían las opciones y la partida).

const LOGOS: Dictionary = {
	"es": "res://assets/propio/logo_es.png",
	"en": "res://assets/propio/logo_en.png",
}


## El idioma del logo: inglés si el juego está en inglés; si no, español.
static func language() -> String:
	return "en" if TranslationServer.get_locale().begins_with("en") else "es"


static func full_name() -> String:
	return TranslationServer.translate("GAME_NAME")


static func logo_path(lang: String = "") -> String:
	return LOGOS.get(lang if lang != "" else language(), LOGOS["es"])


## El logo del idioma actual (letras de piedra y la ronda de los diez sellos; tools/arte/logo.js).
static func logo() -> Texture2D:
	return load(logo_path())


## Un TextureRect con el logo, a 1× (nítido) y centrado arriba de `top`.
static func logo_rect(top: float) -> TextureRect:
	var r := TextureRect.new()
	r.name = "Logo"
	r.texture = logo()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var w: float = r.texture.get_width()
	r.offset_left = -floorf(w / 2.0)
	r.offset_right = r.offset_left + w
	r.offset_top = top
	r.offset_bottom = top + r.texture.get_height()
	return r


## El título de la ventana (en la web, el de la pestaña) en el idioma del juego.
static func apply_window_title() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_title(full_name())
