class_name Arrow
extends Node2D
## M5.3: flecha del esqueleto arquero. Vuela recta; pasa entre los barrotes de las rejas (InnerGate), rompe las
## vasijas y se clava en las paredes, columnas y muebles (queda un rato y se apaga). Al jugador le pega si no está
## esquivando (Player.take_hit decide). La espada la parte (grupo golpeables): sale girando y cae.

signal parried(at: Vector2)

const LENGTH: float = 11.0
const STUCK_TIME: float = 1.2
## Cuánto más abajo está el piso que la flecha (vuela a la altura del pecho).
const GROUND_DROP: float = 14.0
const SHAFT: Color = Color("#8a6a44")
const HEAD: Color = Color("#c8ccd8")
const FLETCH: Color = Color("#d8d0c0")
const OUT: Color = Color("#1a1210")

var dir: Vector2 = Vector2.RIGHT
var speed: float = 200.0
var damage: int = 9
var reach: float = 420.0
var _travel: float = 0.0
var _stuck: float = -1.0
var _falling: float = -1.0
var _spin: float = 0.0
var _fall_vel: Vector2


func _ready() -> void:
	z_index = 2
	add_to_group(&"golpeables")
	add_to_group(&"flechas")
	rotation = dir.angle()


func hit_point_for(_from: Vector2) -> Vector2:
	return global_position


## La espada la parte: sale despedida girando y cae.
func sword_hit(player: Node2D, _aim: Vector2, _fire: bool) -> void:
	if _stuck >= 0.0 or _falling >= 0.0:
		return
	remove_from_group(&"golpeables")
	_falling = 0.0
	_fall_vel = (global_position - player.global_position).normalized() * 70.0 + Vector2(0, -90)
	_spin = 18.0 * (1.0 if randf() < 0.5 else -1.0)
	parried.emit(global_position)


func _physics_process(delta: float) -> void:
	if _falling >= 0.0:
		_falling += delta
		_fall_vel.y += 420.0 * delta
		position += _fall_vel * delta
		rotation += _spin * delta
		modulate.a = clampf(1.0 - (_falling - 0.4) / 0.3, 0.0, 1.0)
		if _falling > 0.7:
			queue_free()
		return
	if _stuck >= 0.0:
		_stuck += delta
		modulate.a = clampf(1.0 - (_stuck - STUCK_TIME + 0.3) / 0.3, 0.0, 1.0)
		if _stuck > STUCK_TIME:
			queue_free()
		return
	var step: Vector2 = dir * speed * delta
	var tip: Vector2 = global_position + step + dir * LENGTH * 0.5
	position += step
	_travel += step.length()
	if _travel > reach:
		queue_free()
		return
	# Esquivando (invulnerable), la flecha pasa de largo.
	var pl := get_tree().get_first_node_in_group(&"player") as Player
	if pl and (pl.global_position + Vector2(0, -10)).distance_to(global_position) < 10.0:
		if pl.take_hit(damage, global_position - dir * 8.0):
			queue_free()
			return
	var q := PhysicsPointQueryParameters2D.new()
	# La flecha vuela a la altura del pecho: choca con lo que está en el piso debajo de ella.
	q.position = tip + Vector2(0, GROUND_DROP)
	q.collision_mask = Room.WALL_LAYER
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_point(q, 8):
		var body: Object = hit["collider"]
		if body is InnerGate:
			continue
		if body is Pot:
			(body as Pot).shatter()
		_stuck = 0.0
		remove_from_group(&"golpeables")
		return


func _draw() -> void:
	var h: float = LENGTH / 2.0
	draw_line(Vector2(-h - 1, 0), Vector2(h + 1, 0), OUT, 3.0)
	draw_line(Vector2(-h, 0), Vector2(h - 2, 0), SHAFT, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(h + 2, 0), Vector2(h - 2, -2), Vector2(h - 2, 2)]), HEAD)
	draw_line(Vector2(-h, -1), Vector2(-h + 3, -1), FLETCH, 1.0)
	draw_line(Vector2(-h, 1), Vector2(-h + 3, 1), FLETCH, 1.0)
