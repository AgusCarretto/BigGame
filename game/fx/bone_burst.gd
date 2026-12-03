class_name BoneBurst
extends Node2D
## R2.4: el Capitán se desarma. Huesos, costillas y la calavera saltan en arco, giran, rebotan dos veces y quedan en
## el piso un rato antes de desvanecerse. Dibujados por código, con contorno (biblia §3.2) y sombra en el piso (§3.5).

const BONE: Color = Color("#ece2cc")
const BONE_DARK: Color = Color("#b9a98e")
const OUT: Color = Color("#3a2c28")
const GRAVITY: float = 520.0
const STAY: float = 7.0
const FADE: float = 1.0

var _bits: Array[Dictionary] = []
var _t: float = 0.0


## Lanza `count` pedazos desde el centro (los primeros son la calavera y dos costillas).
func burst(count: int) -> void:
	z_index = 1
	for i: int in count:
		var kind: int = 2 if i == 0 else (3 if i < 3 else (0 if i % 2 == 0 else 1))
		var ang: float = randf() * TAU
		_bits.append({
			"kind": kind,
			"pos": Vector2(randf_range(-4, 4), randf_range(-3, 3)),
			"h": randf_range(10.0, 22.0),
			"vel": Vector2.from_angle(ang) * randf_range(30.0, 85.0) * Vector2(1.0, 0.7),
			"vz": randf_range(110.0, 190.0),
			"rot": randf() * TAU,
			"spin": randf_range(-14.0, 14.0),
			"bounces": 0,
		})


func pieces() -> int:
	return _bits.size()


func _process(delta: float) -> void:
	_t += delta
	for b: Dictionary in _bits:
		if int(b["bounces"]) >= 3:
			continue
		b["pos"] += b["vel"] * delta
		b["rot"] += float(b["spin"]) * delta
		b["vz"] -= GRAVITY * delta
		b["h"] += float(b["vz"]) * delta
		if float(b["h"]) <= 0.0:
			b["h"] = 0.0
			b["bounces"] = int(b["bounces"]) + 1
			b["vz"] = -float(b["vz"]) * 0.38
			b["vel"] *= 0.55
			b["spin"] = float(b["spin"]) * 0.5
			if int(b["bounces"]) >= 3:
				# Queda acostado: los huesos de costado, la calavera derecha.
				b["rot"] = 0.0 if int(b["kind"]) == 2 else snappedf(float(b["rot"]), PI / 4.0)
	if _t > STAY:
		modulate.a = clampf(1.0 - (_t - STAY) / FADE, 0.0, 1.0)
		if _t > STAY + FADE:
			queue_free()
	queue_redraw()


func _draw() -> void:
	for b: Dictionary in _bits:
		var p: Vector2 = b["pos"]
		var h: float = b["h"]
		draw_set_transform(p.round())
		var sw: float = lerpf(7.0, 4.0, clampf(h / 30.0, 0.0, 1.0))
		draw_rect(Rect2(-sw / 2.0, -1.0, sw, 2.0), Color(0.05, 0.03, 0.03, 0.3))
		draw_set_transform((p - Vector2(0, h + 2.0)).round(), float(b["rot"]))
		match int(b["kind"]):
			0:
				_bone(4.0)
			1:
				_bone(2.5)
			2:
				_skull()
			3:
				_rib()
	draw_set_transform(Vector2.ZERO)


## Hueso largo: caña con dos nudos en cada punta.
func _bone(half: float) -> void:
	draw_rect(Rect2(-half - 1.0, -2.0, half * 2.0 + 2.0, 4.0), OUT)
	draw_rect(Rect2(-half - 2.0, -3.0, 3.0, 6.0), OUT)
	draw_rect(Rect2(half - 1.0, -3.0, 3.0, 6.0), OUT)
	draw_rect(Rect2(-half, -1.0, half * 2.0, 2.0), BONE)
	draw_rect(Rect2(-half - 1.0, -2.0, 1.0, 2.0), BONE)
	draw_rect(Rect2(-half - 1.0, 0.0, 1.0, 2.0), BONE_DARK)
	draw_rect(Rect2(half, -2.0, 1.0, 2.0), BONE)
	draw_rect(Rect2(half, 0.0, 1.0, 2.0), BONE_DARK)
	draw_rect(Rect2(-half, 0.0, half * 2.0, 1.0), BONE_DARK)


## Calavera: cabeza redonda, dos ojos y la mandíbula.
func _skull() -> void:
	draw_rect(Rect2(-4.0, -5.0, 8.0, 8.0), OUT)
	draw_rect(Rect2(-5.0, -4.0, 10.0, 5.0), OUT)
	draw_rect(Rect2(-3.0, -4.0, 6.0, 6.0), BONE)
	draw_rect(Rect2(-4.0, -3.0, 8.0, 3.0), BONE)
	draw_rect(Rect2(-3.0, 1.0, 6.0, 1.0), BONE_DARK)
	draw_rect(Rect2(-3.0, -2.0, 2.0, 2.0), OUT)
	draw_rect(Rect2(1.0, -2.0, 2.0, 2.0), OUT)
	draw_rect(Rect2(-1.0, 2.0, 1.0, 1.0), OUT)
	draw_rect(Rect2(1.0, 2.0, 1.0, 1.0), OUT)


## Costilla: un arco de tres tramos.
func _rib() -> void:
	for seg: Array in [[-4.0, 0.0], [-2.0, -2.0], [1.0, -2.0], [3.0, 0.0]]:
		draw_rect(Rect2(float(seg[0]) - 1.0, float(seg[1]) - 1.0, 4.0, 3.0), OUT)
	for seg: Array in [[-4.0, 0.0], [-2.0, -2.0], [1.0, -2.0], [3.0, 0.0]]:
		draw_rect(Rect2(float(seg[0]), float(seg[1]), 2.0, 1.0), BONE)
