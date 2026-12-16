class_name WallDetail
extends Node2D
## R3.8b: un detalle fuera de lugar en una pared. Es lo único que delata una pared secreta: sin latido, brillo ni ícono.
## Para que no sea una regla fácil, unos pocos aparecen también en paredes macizas (DungeonFloor._wall_decoys).
## Se dibuja encima de la pared con colores semitransparentes, así toma el tono, el tinte y la luz del muro donde está.
## `area` es el pedazo de pared (en coordenadas del nodo); `face` dice si es una cara de pared (vista de frente) o un
## tope (visto de arriba).

enum Kind { BRICK, HAIRLINE, MOSS, TONE }

const DARK := Color(0.04, 0.03, 0.02, 0.62)
const LIGHT := Color(1.0, 0.95, 0.85, 0.28)
const MOSS_DARK := Color(0.2, 0.3, 0.13, 0.9)
const MOSS := Color(0.33, 0.45, 0.2, 0.9)

var kind: Kind = Kind.HAIRLINE
var area: Rect2 = Rect2(0, 0, 32, 32)
var face: bool = true
var seed_value: int = 0


func setup(k: Kind, a: Rect2, on_face: bool, s: int) -> WallDetail:
	kind = k
	area = a
	face = on_face
	seed_value = s
	queue_redraw()
	return self


## El tipo para una semilla (las paredes de un piso no repiten siempre el mismo).
static func kind_for(s: int) -> Kind:
	return [Kind.BRICK, Kind.HAIRLINE, Kind.MOSS, Kind.TONE][absi(s) % 4] as Kind


## El tipo por nombre ("ladrillo", "grieta", "musgo" o "tono"); otro nombre o vacío, el de la semilla.
static func kind_named(n: String, s: int) -> Kind:
	var names: Dictionary = {"ladrillo": Kind.BRICK, "grieta": Kind.HAIRLINE, "musgo": Kind.MOSS, "tono": Kind.TONE}
	return names[n] if names.has(n) else kind_for(s)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# Un lugar de la pared, ni en el borde ni en el medio exacto.
	var at := Vector2(area.position.x + roundf(area.size.x * rng.randf_range(0.3, 0.6)), area.position.y + roundf(area.size.y * rng.randf_range(0.35, 0.6)))
	match kind:
		Kind.BRICK:
			_brick(at)
		Kind.HAIRLINE:
			_hairline(at, rng)
		Kind.MOSS:
			_moss(at, rng)
		Kind.TONE:
			_tone(at)


## Un ladrillo corrido: asoma un poco (cara más clara, sombra de 2 px abajo y a la derecha) y cruza las juntas de al lado.
func _brick(at: Vector2) -> void:
	var r := Rect2((at + Vector2(-7, -3)).floor(), Vector2(14, 7))
	draw_rect(r, Color(1.0, 0.95, 0.85, 0.16))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y), Vector2(r.size.x + 2, 2)), DARK)
	draw_rect(Rect2(r.position + Vector2(r.size.x, 0), Vector2(2, r.size.y)), DARK)
	draw_rect(Rect2(r.position + Vector2(-1, -1), Vector2(r.size.x + 1, 1)), LIGHT)
	draw_rect(Rect2(r.position + Vector2(-1, 0), Vector2(1, r.size.y)), LIGHT)


## Una grieta fina: un hilo oscuro de un píxel con su borde claro, sin escombro.
func _hairline(at: Vector2, rng: RandomNumberGenerator) -> void:
	var p: Vector2 = at.floor()
	var down: bool = face
	for i: int in 7:
		var step := Vector2(rng.randi_range(-2, 2), 3) if down else Vector2(3, rng.randi_range(-2, 2))
		var q: Vector2 = p + step
		# Un borde claro al lado, para que se lea también sobre piedra oscura.
		draw_line(p + Vector2(1.5, 0.5), q + Vector2(1.5, 0.5), Color(LIGHT, 0.4), 1.0)
		draw_line(p + Vector2(0.5, 0.5), q + Vector2(0.5, 0.5), DARK, 1.0)
		p = q


## Musgo cortado: una mata que termina en una línea recta, como si la piedra de al lado se hubiera movido.
func _moss(at: Vector2, rng: RandomNumberGenerator) -> void:
	var cut: float = floorf(at.x)
	for i: int in 30:
		var o := Vector2(-float(rng.randi_range(0, 11)), float(rng.randi_range(-6, 6)))
		var c: Vector2 = (at + o).floor()
		if c.x >= cut:
			continue
		draw_rect(Rect2(c, Vector2(2, 1)), MOSS if i % 3 else MOSS_DARK)
	draw_rect(Rect2(Vector2(cut, at.y - 7).floor(), Vector2(1, 14)), DARK)


## Una piedra de otro tono: más gris y fría que las de al lado, con su junta de abajo un poco más marcada.
func _tone(at: Vector2) -> void:
	var r := Rect2((at + Vector2(-7, -3)).floor(), Vector2(14, 7))
	draw_rect(r, Color(0.62, 0.68, 0.78, 0.34))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y), Vector2(r.size.x, 1)), Color(DARK, 0.4))
