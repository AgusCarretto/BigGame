class_name DungeonBits
extends RefCounted
## Piezas chicas de la mazmorra dibujadas por código (arte propio): los íconos de la llave chica y la grande (HUD, cofres,
## mapa) y la palanca de los puzzles.

const OUT: Color = Color(0.13, 0.09, 0.08)
const KEY_SMALL: Array[String] = [
	".ooooo.",
	"ohhyyyo",
	"oyo.oyo",
	"oyo.oyo",
	"oyyyydo",
	".ooydo.",
	"..oydo.",
	"..oyyoo",
	"..oydyo",
	"..oyyoo",
	"..oydyo",
	"..oooo.",
]
const KEY_BIG: Array[String] = [
	"..ooooo..",
	".ohhyyyo.",
	"ohyoooydo",
	"oyorrroyo",
	"oyorwroyo",
	"oyyoooydo",
	".oyyyydo.",
	"..ooydoo.",
	"...oydo..",
	"...oyyooo",
	"...oydyyo",
	"...oyyooo",
	"...oydyyo",
	"...ooooo.",
]
const PALETTE: Dictionary = {
	"o": Color(0.13, 0.09, 0.08), "y": Color(0.98, 0.78, 0.32), "h": Color(1.0, 0.95, 0.7), "d": Color(0.7, 0.48, 0.16),
	"r": Color(0.9, 0.25, 0.25), "w": Color(1.0, 0.75, 0.75),
}

static var _cache: Dictionary = {}


## Ícono de la llave (chica o grande), con 1 px de borde oscuro.
static func key_texture(big: bool) -> Texture2D:
	var k: String = "big" if big else "small"
	if not _cache.has(k):
		_cache[k] = _from_pattern(KEY_BIG if big else KEY_SMALL)
	return _cache[k]


static func _from_pattern(rows: Array[String]) -> ImageTexture:
	var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in rows.size():
		for x: int in rows[y].length():
			var ch: String = rows[y][x]
			if PALETTE.has(ch):
				img.set_pixel(x, y, PALETTE[ch])
	return ImageTexture.create_from_image(img)


## Palanca de un puzzle: base de piedra, palo y una gema del color de su reja. Se usa con el botón de acción ("Tirar");
## tirada, queda del otro lado.
class Lever extends Node2D:
	signal pulled(lever: Lever)

	var color_id: String = "azul"
	var is_pulled: bool = false
	var room_id: String = ""
	var _p: float = 0.0
	var _use: Interactable

	func _ready() -> void:
		_p = 1.0 if is_pulled else 0.0
		var sh := GroundShadow.new()
		sh.size = Vector2(22, 7)
		sh.alpha = 0.4
		sh.moves = false
		add_child(sh)
		_use = Interactable.new()
		_use.verb = Interactable.Verb.PULL
		_use.reach = 30.0
		_use.bubble_offset = Vector2(0, -40)
		_use.enabled = not is_pulled
		_use.used.connect(pull)
		add_child(_use)

	func pull() -> void:
		if is_pulled:
			return
		is_pulled = true
		_use.enabled = false
		create_tween().tween_method(func(v: float) -> void:
			_p = v
			queue_redraw(), 0.0, 1.0, 0.25)
		pulled.emit(self)

	func _draw() -> void:
		var stone := Color(0.44, 0.42, 0.45)
		draw_rect(Rect2(-12, -10, 24, 10), OUT)
		draw_rect(Rect2(-11, -9, 22, 8), stone)
		draw_rect(Rect2(-11, -9, 22, 1), stone.lightened(0.3))
		draw_rect(Rect2(-3, -8, 6, 3), OUT)
		# Palo: de la izquierda a la derecha al tirarla.
		var tip := Vector2(lerpf(-10.0, 10.0, _p), -28.0)
		var base := Vector2(0, -7)
		draw_line(base, tip, OUT, 3.0)
		draw_line(base, tip, Color(0.5, 0.35, 0.2), 1.0)
		var gem: Color = Door.GEMS.get(color_id, Door.GEMS["azul"])
		draw_rect(Rect2((tip - Vector2(4, 4)).floor(), Vector2(8, 8)), OUT)
		draw_rect(Rect2((tip - Vector2(3, 3)).floor(), Vector2(6, 6)), gem)
		draw_rect(Rect2(tip - Vector2(2, 2), Vector2(2, 1)), gem.lightened(0.5))
