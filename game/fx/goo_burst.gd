class_name GooBurst
extends Node2D
## M5.1: la Baba Reina revienta. Gotas de baba saltan en arco y, al caer, quedan como charquitos que se achican; la
## corona sale volando, rebota dos veces, rueda y queda tirada un rato más. Dibujado por código, con contorno y sombra
## en el piso (biblia §3.2 y §3.5), como BoneBurst.

const GOO: Array[Color] = [Color("#1d4a4a"), Color("#3f9a7c"), Color("#66c296"), Color("#a6e8bf")]
const OUT: Color = Color("#0e2224")
const GOLD: Array[Color] = [Color("#6a4a12"), Color("#b8841e"), Color("#f0c040"), Color("#fff0a0")]
const GEM: Color = Color("#d8405a")
const GRAVITY: float = 480.0
const STAY: float = 6.0
const FADE: float = 1.0

var _drops: Array[Dictionary] = []
var _crown: Dictionary = {}
var _t: float = 0.0


func burst(count: int) -> void:
	z_index = 1
	for i: int in count:
		var ang: float = randf() * TAU
		_drops.append({
			"pos": Vector2(randf_range(-8, 8), randf_range(-4, 4)),
			"h": randf_range(12.0, 30.0),
			"vel": Vector2.from_angle(ang) * randf_range(35.0, 110.0) * Vector2(1.0, 0.7),
			"vz": randf_range(90.0, 200.0),
			"size": randf_range(2.0, 4.5),
			"landed": false,
			"puddle": 0.0,
		})
	_crown = {"pos": Vector2.ZERO, "h": 40.0, "vel": Vector2(randf_sign() * 45.0, 12.0), "vz": 230.0, "rot": 0.0,
		"spin": randf_sign() * 9.0, "bounces": 0}


func drops() -> int:
	return _drops.size()


func crown_resting() -> bool:
	return int(_crown.get("bounces", 0)) >= 3


static func randf_sign() -> float:
	return -1.0 if randf() < 0.5 else 1.0


func _process(delta: float) -> void:
	_t += delta
	for d: Dictionary in _drops:
		if bool(d["landed"]):
			d["puddle"] = minf(1.0, float(d["puddle"]) + delta * 6.0)
			continue
		d["pos"] += d["vel"] * delta
		d["vz"] -= GRAVITY * delta
		d["h"] += float(d["vz"]) * delta
		if float(d["h"]) <= 0.0:
			d["h"] = 0.0
			d["landed"] = true
	if not _crown.is_empty() and int(_crown["bounces"]) < 3:
		_crown["pos"] += _crown["vel"] * delta
		_crown["rot"] += float(_crown["spin"]) * delta
		_crown["vz"] -= GRAVITY * delta
		_crown["h"] += float(_crown["vz"]) * delta
		if float(_crown["h"]) <= 0.0:
			_crown["h"] = 0.0
			_crown["bounces"] = int(_crown["bounces"]) + 1
			_crown["vz"] = -float(_crown["vz"]) * 0.4
			_crown["vel"] *= 0.6
			_crown["spin"] = float(_crown["spin"]) * 0.5
			if int(_crown["bounces"]) >= 3:
				# Queda de costado, un poco torcida.
				_crown["rot"] = 0.35 * signf(float(_crown["spin"]) + 0.01)
	if _t > STAY:
		modulate.a = clampf(1.0 - (_t - STAY) / FADE, 0.0, 1.0)
		if _t > STAY + FADE:
			queue_free()
	queue_redraw()


func _draw() -> void:
	var shrink: float = clampf(1.0 - (_t - 2.0) / 4.0, 0.35, 1.0)
	for d: Dictionary in _drops:
		var p: Vector2 = (d["pos"] as Vector2).round()
		var r: float = float(d["size"])
		if bool(d["landed"]):
			# Charquito: elipse chata con brillo, que se achica con el tiempo.
			var w: float = r * (1.0 + float(d["puddle"])) * shrink
			draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
			# Charquito con tres tonos: borde oscuro, cuerpo, centro claro y un brillo de 1 px arriba a la izquierda.
			draw_circle(Vector2.ZERO, w + 1.0, OUT)
			draw_circle(Vector2.ZERO, w, GOO[0])
			draw_circle(Vector2(-w * 0.15, -w * 0.15), w * 0.7, GOO[1])
			draw_circle(Vector2(-w * 0.3, -w * 0.3), w * 0.35, GOO[2])
			draw_rect(Rect2(Vector2(-w * 0.5, -w * 0.6).round(), Vector2(1, 1)), GOO[3])
			draw_set_transform(Vector2.ZERO)
			continue
		var h: float = float(d["h"])
		draw_rect(Rect2(p + Vector2(-r / 2.0, -1), Vector2(r, 2)), Color(0.02, 0.05, 0.04, 0.3))
		var q: Vector2 = (p - Vector2(0, h)).round()
		draw_circle(q, r + 1.0, OUT)
		draw_circle(q, r, GOO[2])
		draw_rect(Rect2(q + Vector2(-r * 0.5, -r * 0.5), Vector2(1, 1)), GOO[3])
	if not _crown.is_empty():
		var p: Vector2 = (_crown["pos"] as Vector2).round()
		var h: float = float(_crown["h"])
		draw_rect(Rect2(p + Vector2(-6, -1), Vector2(12, 2)), Color(0.02, 0.05, 0.04, 0.35))
		draw_set_transform((p - Vector2(0, h + 4.0)).round(), float(_crown["rot"]))
		_draw_crown()
		draw_set_transform(Vector2.ZERO)
		# Ya quieta, la corona destella cada tanto (se lee como botín en el piso).
		if crown_resting() and fmod(_t, 1.2) < 0.25:
			var g: Vector2 = (p - Vector2(-4, h + 8.0)).round()
			var a: float = 1.0 - fmod(_t, 1.2) / 0.25
			draw_rect(Rect2(g + Vector2(-2, 0), Vector2(5, 1)), Color(GOLD[3], a))
			draw_rect(Rect2(g + Vector2(0, -2), Vector2(1, 5)), Color(GOLD[3], a))


## La corona de la hoja (baba.js --reina), en 15 × 7.
func _draw_crown() -> void:
	var rows: Array[String] = [
		".y.....y.....y.",
		"oyo...oyo...oyo",
		"oyyo.oyyyo.oyyo",
		"oyyyoyyyyyoyyyo",
		"ohhhhhhrhhhhhho",
		"ommmmmmrmmmmmmo",
		".ooooooooooooo.",
	]
	for y: int in rows.size():
		for x: int in rows[y].length():
			var ch: String = rows[y][x]
			var c: Color
			match ch:
				"o":
					c = GOLD[0]
				"m":
					c = GOLD[1]
				"h", "y":
					c = GOLD[3] if ch == "y" and y == 0 else GOLD[2]
				"r":
					c = GEM
				_:
					continue
			draw_rect(Rect2(x - 7, y - 4, 1, 1), c)
