class_name RockBurst
extends Node2D
## M5.2: el Gusano de Roca grande se desarma. Las placas de su cuerpo saltan en arco, rebotan una vez y quedan como
## piedras en el piso; los cristales del lomo salen girando, brillan al caer y quedan titilando un rato. Dibujado por
## código con contorno y sombra en el piso (biblia §3.2 y §3.5), como GooBurst y BoneBurst.

const ROCK: Array[Color] = [Color("#3e3430"), Color("#5c4c44"), Color("#7e6a5c"), Color("#a28a74")]
const OUT: Color = Color("#16100e")
const CRYSTAL: Array[Color] = [Color("#2e6a8a"), Color("#5ab4d8"), Color("#c4f2ff")]
const GRAVITY: float = 520.0
const STAY: float = 7.0
const FADE: float = 1.2

var _rocks: Array[Dictionary] = []
var _gems: Array[Dictionary] = []
var _t: float = 0.0


func burst(count: int) -> void:
	z_index = 1
	for i: int in count:
		var ang: float = randf() * TAU
		var r: Dictionary = _piece(ang, randf_range(30.0, 100.0), randf_range(2.5, 5.0))
		# Pulido M5.2: lajas de borde irregular que giran al volar (eran bolitas marrones).
		var pts := PackedVector2Array()
		var n: int = randi_range(5, 6)
		for k: int in n:
			pts.append(Vector2.from_angle(TAU * k / n + randf_range(-0.3, 0.3)) * float(r["size"]) * randf_range(0.7, 1.25))
		r["shape"] = pts
		r["ang"] = randf() * TAU
		r["turn"] = randf_range(-8.0, 8.0)
		_rocks.append(r)
	for i: int in 4:
		var g: Dictionary = _piece(TAU * i / 4.0 + randf_range(-0.4, 0.4), randf_range(50.0, 90.0), 3.0)
		g["vz"] = randf_range(220.0, 280.0)
		g["spin"] = randf_range(-10.0, 10.0)
		g["rot"] = 0.0
		_gems.append(g)


func _piece(ang: float, speed: float, size: float) -> Dictionary:
	return {
		"pos": Vector2(randf_range(-10, 10), randf_range(-4, 4)),
		"h": randf_range(20.0, 60.0),
		"vel": Vector2.from_angle(ang) * speed * Vector2(1.0, 0.7),
		"vz": randf_range(80.0, 190.0),
		"size": size,
		"bounces": 0,
	}


func pieces() -> int:
	return _rocks.size()


func gems_resting() -> bool:
	return _gems.all(func(g: Dictionary) -> bool: return int(g["bounces"]) >= 2)


func _process(delta: float) -> void:
	_t += delta
	for d: Dictionary in _rocks + _gems:
		if int(d["bounces"]) >= 2:
			continue
		d["pos"] += d["vel"] * delta
		d["vz"] -= GRAVITY * delta
		d["h"] += float(d["vz"]) * delta
		if d.has("rot"):
			d["rot"] += float(d["spin"]) * delta
		if float(d["h"]) <= 0.0:
			d["h"] = 0.0
			d["bounces"] += 1
			d["vz"] = absf(float(d["vz"])) * 0.3
			d["vel"] *= 0.35
			if int(d["bounces"]) >= 2:
				d["vel"] = Vector2.ZERO
				if d.has("rot"):
					d["rot"] = 0.0
	if _t > STAY:
		modulate.a = maxf(0.0, 1.0 - (_t - STAY) / FADE)
		if _t > STAY + FADE:
			queue_free()
	queue_redraw()


func _draw() -> void:
	for d: Dictionary in _rocks + _gems:
		var p: Vector2 = (d["pos"] as Vector2).round()
		var s: float = float(d["size"])
		draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, s + 1.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	for d: Dictionary in _rocks:
		var at: Vector2 = ((d["pos"] as Vector2) + Vector2(0, -float(d["h"]) - d["size"])).round()
		var s: float = float(d["size"])
		var ang: float = snappedf(float(d["ang"]), PI / 8.0)
		var shape: PackedVector2Array = Transform2D(ang, at) * (d["shape"] as PackedVector2Array)
		var lit: PackedVector2Array = Transform2D(ang, at + Vector2(-0.5, -0.5)) * (Transform2D.IDENTITY.scaled(Vector2(0.55, 0.55)) * (d["shape"] as PackedVector2Array))
		draw_colored_polygon(shape, ROCK[1])
		draw_colored_polygon(lit, ROCK[2])
		draw_polyline(shape + PackedVector2Array([shape[0]]), OUT, 1.0)
		draw_rect(Rect2(at + Vector2(-s * 0.4, -s * 0.5).round(), Vector2(2, 1)), ROCK[3])
	for g: Dictionary in _gems:
		var at: Vector2 = ((g["pos"] as Vector2) + Vector2(0, -float(g["h"]) - 4.0)).round()
		draw_set_transform(at, float(g["rot"]), Vector2.ONE)
		var pts := PackedVector2Array([Vector2(0, -5), Vector2(3, 0), Vector2(0, 5), Vector2(-3, 0)])
		draw_colored_polygon(pts, CRYSTAL[1])
		draw_polyline(pts + PackedVector2Array([pts[0]]), OUT, 1.0)
		draw_line(Vector2(-1, -3), Vector2(-1, 1), CRYSTAL[2], 1.0)
		draw_set_transform(Vector2.ZERO)
		if int(g["bounces"]) >= 2 and fmod(_t * 2.0 + float(g["size"]), 1.0) < 0.2:
			draw_rect(Rect2(at + Vector2(2, -8), Vector2(1, 1)), Color.WHITE)
